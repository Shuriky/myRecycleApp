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

    // Tries to match a raw detector label (e.g. "Bottle") against a Firestore
    // item by name or searchKeywords, so Scan Detail can prefill category and
    // instructions. Returns nil when nothing matches.
    func findItem(matching label: String) async throws -> RecyclingItem? {

        let items = try await fetchAllItems()
        let needle = label.lowercased()

        return items.first { item in
            item.name.lowercased() == needle
            ||
            item.searchKeywords.contains { keyword in
                keyword.lowercased() == needle
            }
        }
    }
}
