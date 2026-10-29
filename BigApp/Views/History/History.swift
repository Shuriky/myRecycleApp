//
//  History.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftData
import SwiftUI

struct History: View {

    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScannedItem.recycleDate, order: .reverse)
    private var items: [ScannedItem]

    @State private var searchText = ""

    private var filteredItems: [ScannedItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return items }
        return items.filter {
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
                        HistoryItemRow(item: item)
                        NavigationLink(destination: HistoryDetailView(item: item)) {
                            EmptyView()
                        }
                        .opacity(0)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
                }
                .onDelete(perform: deleteItems)

                scanMoreFooter
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 12, leading: 18, bottom: 100, trailing: 18))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color("AppBackground").ignoresSafeArea())
        }
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredItems[index])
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
                    .foregroundStyle(Color("AppAccent").opacity(0.6))

                Text("Try scanning more items!")
                    .font(.subheadline)
                    .foregroundStyle(Color("AppAccent").opacity(0.6))
            }
            .padding(.horizontal, 12)

            Rectangle()
                .fill(Color("AppAccent").opacity(0.25))
                .frame(height: 1)
        }
        .padding(.top, 12)
    }
}

private struct HistoryItemRow: View {

    let item: ScannedItem

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d-M-yyyy"
        return f
    }()

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(item.itemName)
                    .font(.title3.bold())
                    .foregroundStyle(Color("AppAccent"))
                    .multilineTextAlignment(.leading)

                Text(Self.dateFormatter.string(from: item.recycleDate))
                    .font(.subheadline)
                    .foregroundStyle(Color("AppAccent"))
            }

            Spacer()

            if let data = item.imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color("AppBackground"))
                    .frame(width: 72, height: 72)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundStyle(Color("AppAccent").opacity(0.3))
                    )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("AppSurface"))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}
