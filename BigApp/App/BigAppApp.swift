//
//  BigAppApp.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI
import FirebaseCore

@main
struct BigAppApp: App {

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
