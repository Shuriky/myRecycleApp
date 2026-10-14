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

    func fetchAllItems() async throws -> [RecyclingItem] {

        let snapshot = try await db
            .collection("items")
            .getDocuments()

        return try snapshot.documents.map { document in
            try document.data(as: RecyclingItem.self)
        }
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
