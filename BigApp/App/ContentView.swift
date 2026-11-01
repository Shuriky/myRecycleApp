//
//  ContentView.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI
import UIKit

struct ContentView: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @State private var scannedItemStore = ScannedItemStore()

    // Profile is the home screen shown when the app first opens.
    @State private var selectedTab: AppTab = .profile

    var body: some View {
        Group {
            if currentUsername.isEmpty {
                Login()
            } else {
                ZStack(alignment: .bottom) {
                    screen(for: selectedTab)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color("AppBackground").ignoresSafeArea())

                    if selectedTab != .scan {
                        AppTabBar(selectedTab: $selectedTab)
                            .padding(.horizontal, 8)
                            .padding(.bottom, 6)
                    }
                }
            }
        }
        .environment(scannedItemStore)
        .task(id: currentUsername) {
            if currentUsername.isEmpty {
                scannedItemStore.stop()
            } else {
                scannedItemStore.start(for: currentUsername)
            }
        }
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .profile:
            Profile()
        case .history:
            History()
        case .scan:
            Scan(onClose: { selectedTab = .profile })
        case .browse:
            Browse()
        case .map:
            CenterMap()
        }
    }
}

// Defines the main screens available from the bottom navigation bar.
private enum AppTab: String, CaseIterable, Identifiable {
    case profile = "Profile"
    case history = "History"
    case scan = "Scan"
    case browse = "Browse"
    case map = "Map"

    var id: Self { self }

    var iconName: String {
        switch self {
        case .profile:
            "person"
        case .history:
            "list.bullet"
        case .scan:
            "camera.fill"
        case .browse:
            "magnifyingglass"
        case .map:
            "map"
        }
    }
}

// Custom tab bar so the scan action can stay visually prominent.
private struct AppTabBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        ZStack(alignment: .center) {
            HStack(alignment: .center, spacing: 0) {
                tabButton(.profile)
                tabButton(.history)
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                tabButton(.browse)
                tabButton(.map)
            }
            .frame(height: 64)
            .background(Color("AppPrimary"))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            scanButton
                .zIndex(1)
        }
        .frame(height: 80)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Color("AppAccent"))
                    .frame(width: 56, height: 34)
                    .background {
                        if selectedTab == tab {
                            Capsule()
                                .fill(Color("AppSurface"))
                        }
                    }

                Text(tab.rawValue)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Color("AppAccent"))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var scanButton: some View {
        Button {
            selectedTab = .scan
        } label: {
            Image(systemName: AppTab.scan.iconName)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(Color("AppSurface"))
                .frame(width: 80, height: 80)
                .background(Color("AppAccent"))
                .clipShape(Circle())
                .accessibilityLabel(AppTab.scan.rawValue)
                .accessibilityHint("Opens the camera to identify a recyclable item")
        }
        .buttonStyle(.plain)
    }
}

extension Color {
    // Keeps a lightweight hex initializer for fixed overlay colors that
    // must look identical regardless of system appearance (e.g. the chip
    // drawn over the live camera feed in Scan).
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var hexNumber: UInt64 = 0
        scanner.scanHexInt64(&hexNumber)

        let red = Double((hexNumber & 0xFF0000) >> 16) / 255
        let green = Double((hexNumber & 0x00FF00) >> 8) / 255
        let blue = Double(hexNumber & 0x0000FF) / 255

        self.init(red: red, green: green, blue: blue)
    }
}

// Shared navigation header buttons used across detail screens so every
// back/close affordance has the same tap target (44pt) and VoiceOver label.
struct BackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.title)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Back")
        .accessibilityHint("Returns to the previous screen")
    }
}

struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.title)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Close")
        .accessibilityHint("Dismisses this screen")
    }
}

// Haptic feedback helper — HIG recommends pairing success/error states with
// a tactile cue so users get confirmation beyond visual changes.
enum Haptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

#Preview {
    ContentView()
}
