//
//  HistoryDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 21/10/2026.
//

import SwiftUI

struct HistoryDetailView: View {

    let item: ScannedItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                if let data = item.imageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(height: 320)
                        .background(.white)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 24,
                                style: .continuous
                            )
                        )
                }

                infoSection(title: "Recycle Date") {
                    Text(
                        item.recycleDate.formatted(
                            date: .long,
                            time: .omitted
                        )
                    )
                }

                infoSection(title: "Category") {
                    Text(item.category.isEmpty ? "—" : item.category)
                }

                infoSection(title: "Recycle Instructions") {
                    Text(item.instructions.isEmpty ? "—" : item.instructions)
                }
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 60)
        }
        .background(Color("AppBackground").ignoresSafeArea())
        .navigationTitle(item.itemName)
        .navigationBarTitleDisplayMode(.large)
    }

    @ViewBuilder
    private func infoSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {

            Text(title)
                .font(.title3.bold())

            content()
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color("AppSurface"))
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 14,
                        style: .continuous
                    )
                )
        }
    }
}
