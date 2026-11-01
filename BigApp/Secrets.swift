//
//  Secrets.swift
//  BigApp
//
//  Reads the Anthropic API key injected by Secrets.xcconfig via Info.plist.
//  The actual key lives in BigApp/Secrets.xcconfig (gitignored).
//

import Foundation

enum Secrets {
    static var anthropicAPIKey: String {
        guard
            let key = Bundle.main.object(forInfoDictionaryKey: "ANTHROPIC_API_KEY") as? String,
            !key.isEmpty,
            key != "PASTE_YOUR_KEY_HERE"
        else {
            fatalError("ANTHROPIC_API_KEY missing — set it in BigApp/Secrets.xcconfig and rebuild.")
        }
        return key
    }
}
