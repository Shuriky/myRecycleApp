//
//  ScannedItemStore.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation
import FirebaseFirestore

@Observable
final class ScannedItemStore {

    var items: [FirestoreScannedItem] = []

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    private var currentUsername: String?

    func start(for username: String) {
        guard !username.isEmpty else {
            stop()
            return
        }

        if currentUsername == username, listener != nil {
            return
        }

        stop()
        currentUsername = username

        listener = db.collection("user-accounts")
            .document(username)
            .collection("scanned-items")
            .order(by: "recycleDate", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in

                guard let self else { return }

                if let error {
                    print(
                        "Scanned items listener failed:",
                        error.localizedDescription
                    )
                    return
                }

                guard let documents = snapshot?.documents else {
                    items = []
                    return
                }

                items = documents.compactMap { document in
                    try? document.data(as: FirestoreScannedItem.self)
                }
            }
    }

    func stop() {
        listener?.remove()
        listener = nil
        currentUsername = nil
        items = []
    }
}
