//
//  ScannedItem.swift
//  BigApp
//
//  Created by Hoang Do on 21/10/2026.
//

import Foundation
import SwiftData

@Model
final class ScannedItem {
    var itemName: String
    var category: String
    var instructions: String
    var recycleDate: Date
    var imageData: Data?

    init(
        itemName: String,
        category: String,
        instructions: String,
        recycleDate: Date,
        imageData: Data?
    ) {
        self.itemName = itemName
        self.category = category
        self.instructions = instructions
        self.recycleDate = recycleDate
        self.imageData = imageData
    }
}
