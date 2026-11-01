//
//  Browse.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI

struct Browse: View {

    @State private var items: [RecyclingItem] = []
    @State private var searchText = ""
    @State private var isLoading = true

    private let firestoreService = FirestoreService()

    private var categories: [String] {
        Array(Set(items.map(\.category))).sorted()
    }

    private var matchingItems: [RecyclingItem] {

        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            return []
        }

        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(trimmed)
            ||
            item.searchKeywords.contains { keyword in
                keyword.localizedCaseInsensitiveContains(trimmed)
            }
        }
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(
                    alignment: .leading,
                    spacing: 24
                ) {

                    Text("Browse Item")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color("AppAccent"))

                    searchBar

                    if isLoading {

                        ProgressView()

                    } else if isSearching {

                        itemResults

                    } else {

                        categoryList
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 30)
                .padding(.bottom, 100)
            }
            .background(
                Color("AppBackground")
                    .ignoresSafeArea()
            )
            .task {
                await loadItems()
            }
        }
    }

    @ViewBuilder
    private var categoryList: some View {

        ForEach(categories, id: \.self) { category in

            NavigationLink {
                CategoryItemsView(category: category)
            } label: {

                CategoryCard(name: category)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var itemResults: some View {

        if matchingItems.isEmpty {

            Text("No items match your search.")
                .font(.title3)
                .foregroundStyle(Color("AppAccent"))
                .padding(.top, 20)

        } else {

            ForEach(matchingItems) { item in

                NavigationLink {
                    ItemDetailView(item: item)
                } label: {

                    RecyclingItemCard(item: item)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var searchBar: some View {

        HStack {

            Image(systemName: "magnifyingglass")
                .font(.title2)

            TextField(
                "Search for an item",
                text: $searchText
            )
            .font(.title3)
        }
        .foregroundStyle(Color("AppAccent"))
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Color("AppSurface"))
        .clipShape(
            RoundedRectangle(
                cornerRadius: 22
            )
        )
    }

    @MainActor
    private func loadItems() async {

        do {
            items = try await firestoreService
                .fetchAllItems()

            isLoading = false

        } catch {

            print(
                "Failed to load items:",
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
                .font(.title3.bold())
                .multilineTextAlignment(.leading)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.title2.bold())
        }
        .foregroundStyle(
            Color("AppAccent")
        )
        .padding(20)
        .frame(
            maxWidth: .infinity
        )
        .background(
            Color("AppSurface")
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
                .font(.title2.bold())

            RecycleScoreView(
                score: item.score
            )
        }
        .foregroundStyle(
            Color("AppAccent")
        )
        .padding(20)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color("AppSurface")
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
            Color("AppAccent")
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recycle score")
        .accessibilityValue("\(score) out of 5")
    }
}
