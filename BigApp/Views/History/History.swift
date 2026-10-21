//
//  History.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftData
import SwiftUI

struct History: View {

    @Query(sort: \ScannedItem.recycleDate, order: .reverse)
    private var items: [ScannedItem]

    var body: some View {
        NavigationStack {
            ScrollView {
                if items.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(destination: HistoryDetailView(item: item)) {
                                HistoryItemRow(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("History")
            .background(Color("AppBackground").ignoresSafeArea())
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(Color("AppAccent"))
            Text("No scanned items yet")
                .font(.headline)
                .foregroundStyle(Color("AppAccent"))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 120)
    }
}

private struct HistoryItemRow: View {
    let item: ScannedItem

    var body: some View {
        HStack(spacing: 14) {
            if let data = item.imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color("AppSurface"))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundStyle(Color("AppAccent").opacity(0.4))
                    )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.itemName)
                    .font(.headline)
                    .foregroundStyle(Color("AppAccent"))
                Text(item.category.isEmpty ? "Unknown category" : item.category)
                    .font(.subheadline)
                    .foregroundStyle(Color("AppAccent").opacity(0.6))
                Text(
                    item.recycleDate.formatted(
                        date: .abbreviated,
                        time: .omitted
                    )
                )
                .font(.caption)
                .foregroundStyle(Color("AppAccent").opacity(0.5))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(Color("AppAccent").opacity(0.4))
        }
        .padding(14)
        .background(Color("AppSurface"))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
