//
//  ContentView.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI

struct ContentView: View {
    // Profile is the home screen shown when the app first opens.
    @State private var selectedTab: AppTab = .profile

    var body: some View {
        ZStack(alignment: .bottom) {
            selectedTab.screen
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppColor.background.ignoresSafeArea())

            AppTabBar(selectedTab: $selectedTab)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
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

    @ViewBuilder
    var screen: some View {
        switch self {
        case .profile:
            Profile()
        case .history:
            History()
        case .scan:
            Scan()
        case .browse:
            Browse()
        case .map:
            CenterMap()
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
            .background(AppColor.primary)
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
                    .foregroundStyle(AppColor.darkGreen)
                    .frame(width: 56, height: 34)
                    .background {
                        if selectedTab == tab {
                            Capsule()
                                .fill(AppColor.secondary)
                        }
                    }

                Text(tab.rawValue)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(AppColor.darkGreen)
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
                .foregroundStyle(AppColor.secondary)
                .frame(width: 80, height: 80)
                .background(AppColor.darkGreen)
                .clipShape(Circle())
                .accessibilityLabel(AppTab.scan.rawValue)
        }
        .buttonStyle(.plain)
    }
}

private enum AppColor {
    static let background = Color(hex: "FFFBCF")
    static let darkGreen = Color(hex: "597226")
    static let primary = Color(hex: "93BC3F")
    static let secondary = Color(hex: "CADCBF")
    static let iconTile = Color(hex: "333333")
}

extension Color {
    // Converts design hex values into SwiftUI colors.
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

#Preview {
    ContentView()
}
