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

    private var filteredItems: [RecyclingItem] {

        if searchText.isEmpty {
            return items
        }

        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(searchText)
            ||
            item.searchKeywords.contains { keyword in
                keyword.localizedCaseInsensitiveContains(searchText)
            }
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

                        ForEach(filteredItems) { item in

                            NavigationLink {
                                ItemDetailView(item: item)
                            } label: {

                                RecyclingItemCard(item: item)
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
                await loadItems()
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
    private func loadItems() async {

        do {
            items = try await firestoreService
                .fetchRecyclingItems()

            isLoading = false

        } catch {

            print(
                "Failed to load recycling items:",
                error.localizedDescription
            )

            isLoading = false
        }
    }
}

private struct RecyclingItemCard: View {

    let item: RecyclingItem

    var body: some View {

        HStack {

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

            Spacer()

            AsyncImage(
                url: URL(string: item.imageURL)
            ) { image in

                image
                    .resizable()
                    .scaledToFit()

            } placeholder: {

                ProgressView()
            }
            .frame(
                width: 90,
                height: 90
            )
            .background(.white)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 22
                )
            )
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
