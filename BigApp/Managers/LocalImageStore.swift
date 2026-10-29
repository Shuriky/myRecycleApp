//
//  LocalImageStore.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation

enum LocalImageStore {

    private static let fileManager = FileManager.default

    static func directory(for username: String) throws -> URL {

        let documents = try fileManager.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let directory = documents
            .appending(path: "scans/\(username)", directoryHint: .isDirectory)

        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
        }

        return directory
    }

    static func url(for username: String, id: String) -> URL? {
        guard let directory = try? directory(for: username) else { return nil }
        return directory.appending(path: "\(id).jpg")
    }

    static func save(_ data: Data, for username: String, id: String) throws {
        let directory = try directory(for: username)
        let fileURL = directory.appending(path: "\(id).jpg")
        try data.write(to: fileURL, options: .atomic)
    }

    static func delete(for username: String, id: String) {
        guard let url = url(for: username, id: id) else { return }
        try? fileManager.removeItem(at: url)
    }
}
