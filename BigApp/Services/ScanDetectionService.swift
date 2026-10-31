//
//  ScanDetectionService.swift
//  BigApp
//
//  Created by Hoang Do on 31/10/2026.
//

import Foundation
import UIKit

// The result of scanning a still photo, ready to prefill Scan Detail.
nonisolated struct ScanDetection: Sendable {

    enum Source: Sendable {
        // Identified by Claude through the Anthropic Messages API.
        case cloud
        // Identified by the bundled YOLO model (offline fallback).
        case onDevice
    }

    let itemName: String
    let category: String
    let instructions: String
    let source: Source
}

// Identifies the item in a captured or uploaded photo.
// Claude (via the Anthropic Messages API) is tried first; if the request fails
// (no internet, timeout, bad key, quota) it falls back to the on-device YOLO
// model. The API key is read from Info.plist at runtime, which the xcconfig
// populates — the key is never baked into source.
final class ScanDetectionService {

    private let modelName = "claude-opus-4-7"
    private let requestTimeout: TimeInterval = 20
    private let maxUploadDimension: CGFloat = 1024
    private let jpegQuality: CGFloat = 0.85

    private let firestoreService = FirestoreService()

    // Returns nil when no recyclable object could be found in the photo.
    func detect(
        in image: UIImage,
        catalogue: [RecyclingItem],
        allowCloud: Bool
    ) async -> ScanDetection? {

        guard allowCloud else {
            return await detectOnDevice(
                in: image,
                catalogue: catalogue
            )
        }

        let categories = Array(Set(catalogue.map(\.category))).sorted()

        do {
            return try await detectWithClaude(
                in: image,
                categories: categories
            )
        } catch {
            print(
                "Claude detection failed, using on-device model:",
                error.localizedDescription
            )
            return await detectOnDevice(
                in: image,
                catalogue: catalogue
            )
        }
    }

    // MARK: - Claude

    private struct ClaudeResult: Decodable {
        let objectFound: Bool
        let itemName: String
        let category: String
        let instructions: String
    }

    private struct ClaudeResponse: Decodable {
        struct ContentBlock: Decodable {
            let type: String
            let text: String?
        }
        let content: [ContentBlock]
    }

    private struct ClaudeErrorEnvelope: Decodable {
        struct Detail: Decodable { let message: String }
        let error: Detail
    }

    private func detectWithClaude(
        in image: UIImage,
        categories: [String]
    ) async throws -> ScanDetection? {

        let apiKey = Secrets.anthropicAPIKey
        guard !apiKey.isEmpty, apiKey != "YOUR_KEY_HERE" else {
            throw URLError(.userAuthenticationRequired)
        }

        guard
            let jpegData = downscaled(image).jpegData(compressionQuality: jpegQuality)
        else {
            throw URLError(.cannotCreateFile)
        }

        let base64Image = jpegData.base64EncodedString()

        // Restrict the category to the ones Browse already shows, so History
        // and Browse stay consistent. If the catalogue failed to load, any
        // short category name is allowed.
        let categorySchema: [String: Any]
        if categories.isEmpty {
            categorySchema = [
                "type": "string",
                "description": "A short recycling category, e.g. Plastic, Paper, Glass."
            ]
        } else {
            categorySchema = [
                "type": "string",
                "enum": categories,
                "description": "The best matching recycling category."
            ]
        }

        let schema: [String: Any] = [
            "type": "object",
            "properties": [
                "objectFound": [
                    "type": "boolean",
                    "description": "False if no single physical item can be identified in the photo."
                ],
                "itemName": [
                    "type": "string",
                    "description": "Short everyday name of the main item, e.g. Plastic water bottle."
                ],
                "category": categorySchema,
                "instructions": [
                    "type": "string",
                    "description": "Two or three short sentences on how to dispose of or recycle it."
                ]
            ],
            "required": ["objectFound", "itemName", "category", "instructions"],
            "additionalProperties": false
        ]

        let systemPrompt = """
            You help people in Victoria, Australia recycle correctly. \
            Identify the main physical item in a photo (ignore the background \
            and any hands holding it). Give its everyday name, its recycling \
            category, and practical disposal instructions that follow \
            Australian kerbside recycling rules (for example: rinse containers, \
            remove lids, soft plastics do not go in the yellow bin). If there \
            is no clear item, set objectFound to false.
            """

        let body: [String: Any] = [
            "model": modelName,
            "max_tokens": 1024,
            "system": [[
                "type": "text",
                "text": systemPrompt,
                "cache_control": ["type": "ephemeral"]
            ]],
            "output_config": [
                "format": [
                    "type": "json_schema",
                    "schema": schema
                ]
            ],
            "messages": [[
                "role": "user",
                "content": [
                    [
                        "type": "image",
                        "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": base64Image
                        ]
                    ],
                    [
                        "type": "text",
                        "text": "Identify this item for recycling."
                    ]
                ]
            ]]
        ]

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = requestTimeout
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard
            let http = response as? HTTPURLResponse,
            (200..<300).contains(http.statusCode)
        else {
            if let envelope = try? JSONDecoder().decode(ClaudeErrorEnvelope.self, from: data) {
                print("Claude API error:", envelope.error.message)
            }
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(ClaudeResponse.self, from: data)

        guard
            let text = decoded.content.first(where: { $0.type == "text" })?.text,
            let jsonData = text.data(using: .utf8)
        else {
            throw URLError(.cannotParseResponse)
        }

        let result = try JSONDecoder().decode(ClaudeResult.self, from: jsonData)
        let name = result.itemName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard result.objectFound, !name.isEmpty else {
            return nil
        }

        return ScanDetection(
            itemName: name,
            category: result.category,
            instructions: result.instructions,
            source: .cloud
        )
    }

    private func downscaled(_ image: UIImage) -> UIImage {

        let longestEdge = max(image.size.width, image.size.height)

        guard longestEdge > maxUploadDimension else {
            return image
        }

        let scale = maxUploadDimension / longestEdge
        let targetSize = CGSize(
            width: image.size.width * scale,
            height: image.size.height * scale
        )

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        return UIGraphicsImageRenderer(size: targetSize, format: format)
            .image { _ in
                image.draw(in: CGRect(origin: .zero, size: targetSize))
            }
    }

    // MARK: - On-device fallback

    // The original behaviour: top-1 YOLO label, matched against the catalogue.
    private func detectOnDevice(
        in image: UIImage,
        catalogue: [RecyclingItem]
    ) async -> ScanDetection? {

        let label = await Task.detached {
            FrameAnalyzer.detectHighestConfidenceLabel(in: image)
        }.value

        guard let label else {
            return nil
        }

        let match: RecyclingItem?

        if catalogue.isEmpty {
            match = try? await firestoreService.findItem(matching: label)
        } else {
            let needle = label.lowercased()
            match = catalogue.first { item in
                item.name.lowercased() == needle
                ||
                item.searchKeywords.contains { keyword in
                    keyword.lowercased() == needle
                }
            }
        }

        return ScanDetection(
            itemName: match?.name ?? label,
            category: match?.category ?? "",
            instructions: match?.instructions ?? "",
            source: .onDevice
        )
    }
}
