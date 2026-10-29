//
//  ScannedItemService.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation
import FirebaseFirestore

final class ScannedItemService {

    private let db = Firestore.firestore()

    func collection(for username: String) -> CollectionReference {
        db.collection("user-accounts")
            .document(username)
            .collection("scanned-items")
    }

    func create(
        for username: String,
        itemName: String,
        category: String,
        instructions: String,
        recycleDate: Date,
        imageData: Data?
    ) async throws -> FirestoreScannedItem {

        let docRef = collection(for: username).document()
        let id = docRef.documentID

        // Save the image locally first, so by the time the Firestore snapshot
        // listener fires there is already an image on disk to render.
        if let imageData {
            try LocalImageStore.save(imageData, for: username, id: id)
        }

        let item = FirestoreScannedItem(
            id: id,
            itemName: itemName,
            category: category,
            instructions: instructions,
            recycleDate: recycleDate
        )

        try docRef.setData(from: item)
        return item
    }

    func update(
        for username: String,
        _ item: FirestoreScannedItem
    ) async throws {
        guard let id = item.id else { return }

        try collection(for: username)
            .document(id)
            .setData(from: item)
    }

    func delete(
        for username: String,
        _ item: FirestoreScannedItem
    ) async throws {
        guard let id = item.id else { return }

        try await collection(for: username)
            .document(id)
            .delete()

        LocalImageStore.delete(for: username, id: id)
    }
}
