//
//  History.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI

struct History: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @Environment(ScannedItemStore.self) private var store

    @State private var searchText = ""

    @State private var pendingDeletion: IndexSet?

    private let service = ScannedItemService()

    private var filteredItems: [FirestoreScannedItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return store.items }
        return store.items.filter {
            $0.itemName.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Text("Scan History")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color("AppAccent"))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 30, leading: 18, bottom: 12, trailing: 18))

                searchBar
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 18, bottom: 12, trailing: 18))

                ForEach(filteredItems) { item in
                    ZStack {
                        HistoryItemRow(item: item, username: currentUsername)
                        NavigationLink(destination: HistoryDetailView(item: item)) {
                            EmptyView()
                        }
                        .opacity(0)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
                }
                .onDelete { offsets in
                    pendingDeletion = offsets
                    Haptics.warning()
                }

                scanMoreFooter
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 12, leading: 18, bottom: 100, trailing: 18))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color("AppBackground").ignoresSafeArea())
            .confirmationDialog(
                "Delete this item?",
                isPresented: Binding(
                    get: { pendingDeletion != nil },
                    set: { if !$0 { pendingDeletion = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let offsets = pendingDeletion {
                        deleteItems(at: offsets)
                    }
                    pendingDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingDeletion = nil
                }
            } message: {
                Text("This will remove the scan from your history.")
            }
        }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .font(.title2)
            TextField("Search History", text: $searchText)
                .font(.title3)
        }
        .foregroundStyle(Color("AppAccent"))
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Color("AppSurface"))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var scanMoreFooter: some View {
        HStack {
            Rectangle()
                .fill(Color("AppAccent").opacity(0.25))
                .frame(height: 1)

            VStack(spacing: 8) {
                Image(systemName: "camera")
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(Color("AppAccentSecondary"))

                Text("Try scanning more items!")
                    .font(.subheadline)
                    .foregroundStyle(Color("AppAccentSecondary"))
            }
            .padding(.horizontal, 12)

            Rectangle()
                .fill(Color("AppAccent").opacity(0.25))
                .frame(height: 1)
        }
        .padding(.top, 12)
    }

    private func deleteItems(at offsets: IndexSet) {
        let targets = offsets.map { filteredItems[$0] }
        let username = currentUsername
        Task {
            for item in targets {
                try? await service.delete(for: username, item)
            }
            await MainActor.run { Haptics.success() }
        }
    }
}

private struct HistoryItemRow: View {

    let item: FirestoreScannedItem
    let username: String

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d-M-yyyy"
        return f
    }()

    private var dateLabel: String {
        let prefix = item.recycleDate < Date()
            ? "Recycled on: "
            : "Schedule recycle date: "
        return prefix + Self.dateFormatter.string(from: item.recycleDate)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(item.itemName)
                    .font(.title3.bold())
                    .foregroundStyle(Color("AppAccent"))
                    .multilineTextAlignment(.leading)

                Text(dateLabel)
                    .font(.subheadline)
                    .foregroundStyle(Color("AppAccent"))
            }

            Spacer()

            thumbnail
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("AppSurface"))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens details for this scanned item")
    }

    @ViewBuilder
    private var thumbnail: some View {
        if
            let id = item.id,
            let url = LocalImageStore.url(for: username, id: id),
            let uiImage = UIImage(contentsOfFile: url.path)
        {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color("AppBackground"))
            .frame(width: 72, height: 72)
            .overlay(
                Image(systemName: "photo")
                    .foregroundStyle(Color("AppAccent").opacity(0.3))
            )
    }
}
