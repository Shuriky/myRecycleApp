//
//  UserAccount.swift
//  BigApp
//
//  Created by Hoang Do on 29/10/2026.
//

import Foundation
import FirebaseFirestore

struct UserAccount: Identifiable, Codable {

    @DocumentID var id: String?

    var username: String
    var email: String
    var passwordHash: String
    var suburb: String
}

enum Suburbs {
    static let all: [String] = [
        "Chadstone 3148",
        "Clayton 3168",
        "Caulfield 3162",
        "Oakleigh 3166",
        "Malvern 3144",
        "Toorak 3142",
        "Richmond 3121",
        "Carnegie 3163",
        "Glen Waverley 3150"
    ]
}
