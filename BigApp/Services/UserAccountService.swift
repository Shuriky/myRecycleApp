//
//  UserAccountService.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation
import FirebaseFirestore
import CryptoKit

enum UserAccountError: LocalizedError {
    case usernameTaken
    case notFound
    case invalidPassword

    var errorDescription: String? {
        switch self {
        case .usernameTaken:
            return "This username is already taken."
        case .notFound:
            return "No account found for that username."
        case .invalidPassword:
            return "Incorrect password."
        }
    }
}

final class UserAccountService {

    private let db = Firestore.firestore()
    private let collectionName = "user-accounts"

    static func hash(password: String) -> String {
        let data = Data(password.utf8)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    func register(
        username: String,
        email: String,
        password: String,
        suburb: String
    ) async throws -> UserAccount {

        if try await fetch(username: username) != nil {
            throw UserAccountError.usernameTaken
        }

        let account = UserAccount(
            id: username,
            username: username,
            email: email,
            passwordHash: Self.hash(password: password),
            suburb: suburb
        )

        try db.collection(collectionName)
            .document(username)
            .setData(from: account)

        return account
    }

    func fetch(username: String) async throws -> UserAccount? {

        let doc = try await db.collection(collectionName)
            .document(username)
            .getDocument()

        guard doc.exists else { return nil }
        return try doc.data(as: UserAccount.self)
    }

    func fetch(email: String) async throws -> UserAccount? {

        let snapshot = try await db.collection(collectionName)
            .whereField("email", isEqualTo: email)
            .limit(to: 1)
            .getDocuments()

        return try snapshot.documents.first?.data(as: UserAccount.self)
    }

    func login(
        identifier: String,
        password: String
    ) async throws -> UserAccount {

        let account: UserAccount?
        if identifier.contains("@") {
            account = try await fetch(email: identifier)
        } else {
            account = try await fetch(username: identifier)
        }

        guard let account else {
            throw UserAccountError.notFound
        }

        guard account.passwordHash == Self.hash(password: password) else {
            throw UserAccountError.invalidPassword
        }

        return account
    }

    func update(_ account: UserAccount) async throws {
        guard let id = account.id else { return }

        try db.collection(collectionName)
            .document(id)
            .setData(from: account)
    }
}
