//
//  ScanDetectionService.swift
//  BigApp
//
//  Created by Hoang Do on 31/10/2026.
//

import Foundation
import FirebaseAI
import UIKit

// The result of scanning a still photo, ready to prefill Scan Detail.
nonisolated struct ScanDetection: Sendable {

    enum Source: Sendable {
        // Identified by Gemini through Firebase AI Logic.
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
// Gemini (via Firebase AI Logic) is tried first; if the request fails
// (no internet, timeout, quota) it falls back to the on-device YOLO model.
// The Gemini API key is held by Firebase, never inside the app.
final class ScanDetectionService {

    // Check the model list in Firebase console > AI Logic if this name is retired.
    private let modelName = "gemini-2.5-flash"

    // Seconds to wait for Gemini before falling back to the on-device model.
    private let requestTimeout: TimeInterval = 15

    // Longest image edge sent to Gemini. Smaller uploads are faster and cheaper.
    private let maxUploadDimension: CGFloat = 1024

    private let firestoreService = FirestoreService()

    // Returns nil when no recyclable object could be found in the photo.
    func detect(
        in image: UIImage,
        catalogue: [RecyclingItem]
    ) async -> ScanDetection? {

        let categories = Array(Set(catalogue.map(\.category))).sorted()

        do {
            return try await detectWithGemini(
                in: image,
                categories: categories
            )
        } catch {
            print(
                "Gemini detection failed, using on-device model:",
                error.localizedDescription
            )
            return await detectOnDevice(
                in: image,
                catalogue: catalogue
            )
        }
    }

    // MARK: - Gemini

    // Shape of the JSON Gemini is asked to return.
    private nonisolated struct GeminiResult: Decodable {
        let objectFound: Bool
        let itemName: String
        let category: String
        let instructions: String
    }

    private func detectWithGemini(
        in image: UIImage,
        categories: [String]
    ) async throws -> ScanDetection? {

        // Restrict the category to the ones Browse already shows, so History
        // and Browse stay consistent. If the catalogue failed to load, any
        // short category name is allowed.
        let categorySchema: Schema = categories.isEmpty
            ? .string(description: "A short recycling category, e.g. Plastic, Paper, Glass.")
            : .enumeration(
                values: categories,
                description: "The best matching recycling category."
            )

        let schema = Schema.object(properties: [
            "objectFound": .boolean(
                description: "False if no single physical item can be identified in the photo."
            ),
            "itemName": .string(
                description: "Short everyday name of the main item, e.g. Plastic water bottle."
            ),
            "category": categorySchema,
            "instructions": .string(
                description: "Two or three short sentences on how to dispose of or recycle it."
            )
        ])

        let model = FirebaseAI
            .firebaseAI(backend: .googleAI())
            .generativeModel(
                modelName: modelName,
                generationConfig: GenerationConfig(
                    temperature: 0.2,
                    responseMIMEType: "application/json",
                    responseSchema: schema
                ),
                requestOptions: RequestOptions(timeout: requestTimeout)
            )

        let prompt = """
            You help people in Victoria, Australia recycle correctly.
            Identify the main physical item in this photo (ignore the background \
            and any hands holding it). Give its everyday name, its recycling \
            category, and practical disposal instructions that follow Australian \
            kerbside recycling rules (for example: rinse containers, remove lids, \
            soft plastics do not go in the yellow bin). If there is no clear item, \
            set objectFound to false.
            """

        let response = try await model.generateContent(
            downscaled(image),
            prompt
        )

        guard
            let text = response.text,
            let data = text.data(using: .utf8)
        else {
            throw URLError(.cannotParseResponse)
        }

        let result = try JSONDecoder().decode(GeminiResult.self, from: data)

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
