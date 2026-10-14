//
//  ScanDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 14/10/2026.
//

import SwiftUI

struct ScanDetailView: View {

    let image: UIImage
    let detectedLabel: String

    @Environment(\.dismiss)
    private var dismiss

    @State private var itemName: String
    @State private var recycleDate: Date = Date()
    @State private var category: String = ""
    @State private var instructions: String = ""

    private let firestoreService = FirestoreService()

    init(image: UIImage, detectedLabel: String) {
        self.image = image
        self.detectedLabel = detectedLabel
        _itemName = State(initialValue: detectedLabel)
    }

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 20
            ) {

                HStack {

                    Button {
                        dismiss()
                    } label: {

                        Image(systemName: "xmark")
                            .font(.title)
                    }

                    Spacer()
                }

                Text(itemName)
                    .font(.largeTitle.bold())

                Image(uiImage: image)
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

                fieldSection(title: "Item Name") {

                    TextField(
                        "Item name",
                        text: $itemName
                    )
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color("AppSurface"))
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                    )
                }

                fieldSection(title: "Recycle Date") {

                    DatePicker(
                        "",
                        selection: $recycleDate,
                        displayedComponents: .date
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                }

                fieldSection(title: "Recycle Instructions") {

                    VStack(
                        alignment: .leading,
                        spacing: 10
                    ) {

                        TextField(
                            "Category",
                            text: $category
                        )
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color("AppSurface"))
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 14,
                                style: .continuous
                            )
                        )

                        TextField(
                            "Instructions",
                            text: $instructions,
                            axis: .vertical
                        )
                        .lineLimit(3...8)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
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
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 60)
        }
        .background(
            Color("AppBackground")
                .ignoresSafeArea()
        )
        .task {
            await prefillFromFirestore()
        }
    }

    @ViewBuilder
    private func fieldSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {

        VStack(
            alignment: .leading,
            spacing: 8
        ) {

            Text(title)
                .font(.title3.bold())

            content()
        }
    }

    @MainActor
    private func prefillFromFirestore() async {

        do {
            guard
                let match = try await firestoreService
                    .findItem(matching: detectedLabel)
            else {
                return
            }

            itemName = match.name
            category = match.category
            instructions = match.instructions

        } catch {

            print(
                "Failed to prefill scan detail:",
                error.localizedDescription
            )
        }
    }
}
