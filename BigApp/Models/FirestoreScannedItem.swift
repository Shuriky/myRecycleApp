//
//  FirestoreScannedItem.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation
import FirebaseFirestore

struct FirestoreScannedItem: Identifiable, Codable, Hashable {

    @DocumentID var id: String?

    var itemName: String
    var category: String
    var instructions: String
    var recycleDate: Date
}
