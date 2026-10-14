//
//  Browse.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI

struct Browse: View {

    @State private var categories: [String] = []
    @State private var searchText = ""
    @State private var isLoading = true

    private let firestoreService = FirestoreService()

    private var filteredCategories: [String] {

        if searchText.isEmpty {
            return categories
        }

        return categories.filter { category in
            category.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(
                    alignment: .leading,
                    spacing: 24
                ) {

                    Text("Browse Categories")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(Color(hex: "597226"))

                    searchBar

                    if isLoading {

                        ProgressView()

                    } else {

                        ForEach(filteredCategories, id: \.self) { category in

                            NavigationLink {
                                CategoryItemsView(category: category)
                            } label: {

                                CategoryCard(name: category)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 30)
                .padding(.bottom, 100)
            }
            .background(
                Color(hex: "FFFBCF")
                    .ignoresSafeArea()
            )
            .task {
                await loadCategories()
            }
        }
    }

    private var searchBar: some View {

        HStack {

            Image(systemName: "magnifyingglass")
                .font(.title2)

            TextField(
                "Search for a category",
                text: $searchText
            )
            .font(.title3)
        }
        .foregroundStyle(Color(hex: "597226"))
        .padding(.horizontal, 18)
        .frame(height: 55)
        .background(Color(hex: "CADCBF"))
        .clipShape(
            RoundedRectangle(
                cornerRadius: 22
            )
        )
    }

    @MainActor
    private func loadCategories() async {

        do {
            categories = try await firestoreService
                .fetchCategories()

            isLoading = false

        } catch {

            print(
                "Failed to load categories:",
                error.localizedDescription
            )

            isLoading = false
        }
    }
}

private struct CategoryCard: View {

    let name: String

    var body: some View {

        HStack {

            Text(name)
                .font(
                    .system(
                        size: 23,
                        weight: .bold
                    )
                )
                .multilineTextAlignment(.leading)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.title2.bold())
        }
        .foregroundStyle(
            Color(hex: "597226")
        )
        .padding(20)
        .frame(
            maxWidth: .infinity
        )
        .background(
            Color(hex: "CADCBF")
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 22
            )
        )
    }
}

struct RecyclingItemCard: View {

    let item: RecyclingItem

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Text(item.name)
                .font(
                    .system(
                        size: 27,
                        weight: .bold
                    )
                )

            RecycleScoreView(
                score: item.score
            )
        }
        .foregroundStyle(
            Color(hex: "597226")
        )
        .padding(20)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color(hex: "CADCBF")
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 22
            )
        )
    }
}

struct RecycleScoreView: View {

    let score: Int

    var body: some View {

        HStack(spacing: 4) {

            ForEach(1...5, id: \.self) { star in

                Image(
                    systemName:
                        star <= score
                        ? "star.fill"
                        : "star"
                )
                .font(.title2)
            }
        }
        .foregroundStyle(
            Color(hex: "597226")
        )
    }
}
