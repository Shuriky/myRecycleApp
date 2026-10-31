//
//  CloudScanConsent.swift
//  BigApp
//

import Foundation

// Whether the user has agreed to send scanned photos to Anthropic for
// identification. Stored in @AppStorage via the raw string value.
enum CloudScanConsent: String {
    case unknown
    case granted
    case denied
}

extension CloudScanConsent {
    static let storageKey = "cloudScanConsent"
}
