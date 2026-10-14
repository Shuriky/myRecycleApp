//
//  RecyclingItem.swift
//  BigApp
//
//  Created by Hoang Do on 7/10/2026.
//

import Foundation
import FirebaseFirestore

struct RecyclingItem: Identifiable, Codable {

    @DocumentID var id: String?

    let name: String
    let score: Int
    let instructions: String
    let imageURL: String
    let searchKeywords: [String]
}
