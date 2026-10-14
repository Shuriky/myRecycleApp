//
//  FirestoreService.swift
//  BigApp
//
//  Created by Hoang Do on 7/10/2026.
//

import Foundation
import FirebaseFirestore

final class FirestoreService {

    private let db = Firestore.firestore()

    func fetchCategories() async throws -> [String] {

        let snapshot = try await db
            .collection("items")
            .getDocuments()

        let categories = snapshot.documents.compactMap { document in
            document.data()["category"] as? String
        }

        return Array(Set(categories)).sorted()
    }

    func fetchItems(in category: String) async throws -> [RecyclingItem] {

        let snapshot = try await db
            .collection("items")
            .whereField("category", isEqualTo: category)
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: RecyclingItem.self)
        }
    }
}
