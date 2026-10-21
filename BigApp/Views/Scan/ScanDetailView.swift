//
//  ScanDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 14/10/2026.
//

import SwiftData
import SwiftUI

struct ScanDetailView: View {

    let image: UIImage
    let detectedLabel: String

    @Environment(\.dismiss)
    private var dismiss

    @Environment(\.modelContext)
    private var modelContext

    @State private var itemName: String
    @State private var recycleDate: Date = Date()
    @State private var category: String = ""
    @State private var instructions: String = ""
    @State private var isSaved = false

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

                Button {
                    saveItem()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isSaved ? "checkmark" : "square.and.arrow.down")
                            .font(.headline)
                        Text(isSaved ? "Saved" : "Save to History")
                            .font(.headline)
                    }
                    .foregroundStyle(Color("AppSurface"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color("AppAccent"))
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSaved)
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

    private func saveItem() {
        let entry = ScannedItem(
            itemName: itemName,
            category: category,
            instructions: instructions,
            recycleDate: recycleDate,
            imageData: image.jpegData(compressionQuality: 0.7)
        )
        modelContext.insert(entry)
        isSaved = true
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
