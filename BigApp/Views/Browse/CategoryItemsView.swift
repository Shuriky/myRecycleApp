//
//  CategoryItemsView.swift
//  BigApp
//
//  Created by Hoang Do on 14/10/2026.
//

import SwiftUI

struct CategoryItemsView: View {

    let category: String

    @State private var items: [RecyclingItem] = []
    @State private var isLoading = true

    @Environment(\.dismiss)
    private var dismiss

    private let firestoreService = FirestoreService()

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 24
            ) {

                HStack {

                    Button {
                        dismiss()
                    } label: {

                        Image(systemName: "chevron.left")
                            .font(.title)
                    }

                    Spacer()
                }

                Text(category)
                    .font(.system(size: 38, weight: .bold))

                if isLoading {

                    HStack {

                        Spacer()

                        ProgressView()

                        Spacer()
                    }
                    .padding(.top, 40)

                } else if items.isEmpty {

                    Text("No items in this category yet.")
                        .font(.title3)
                        .padding(.top, 20)

                } else {

                    ForEach(items) { item in

                        NavigationLink {
                            ItemDetailView(item: item)
                        } label: {

                            RecyclingItemCard(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 18)
            .padding(.top, 30)
            .padding(.bottom, 100)
        }
        .background(
            Color("AppBackground")
                .ignoresSafeArea()
        )
        .navigationBarBackButtonHidden(true)
        .task {
            await loadItems()
        }
    }

    @MainActor
    private func loadItems() async {

        do {
            items = try await firestoreService
                .fetchItems(in: category)

            isLoading = false

        } catch {

            print(
                "Failed to load items for \(category):",
                error.localizedDescription
            )

            isLoading = false
        }
    }
}
