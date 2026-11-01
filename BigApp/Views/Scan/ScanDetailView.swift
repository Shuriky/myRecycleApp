//
//  ScanDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 14/10/2026.
//

import SwiftUI

struct ScanDetailView: View {

    let image: UIImage
    let detection: ScanDetection

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @Environment(\.dismiss)
    private var dismiss

    @State private var itemName: String
    @State private var recycleDate: Date = Date()
    @State private var category: String
    @State private var instructions: String
    @State private var isSaved = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let scannedItemService = ScannedItemService()

    init(image: UIImage, detection: ScanDetection) {
        self.image = image
        self.detection = detection
        _itemName = State(initialValue: detection.itemName)
        _category = State(initialValue: detection.category)
        _instructions = State(initialValue: detection.instructions)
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

                Label(
                    detection.source == .cloud
                        ? "Suggested by AI. Check the details before saving."
                        : "AI unavailable, detected with the on-device model.",
                    systemImage: detection.source == .cloud
                        ? "sparkles"
                        : "iphone"
                )
                .font(.footnote)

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

                if let errorMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .accessibilityHidden(true)
                        Text(errorMessage)
                    }
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .center)
                }

                Button {
                    Task { await saveItem() }
                } label: {
                    HStack(spacing: 8) {
                        if isSaving {
                            ProgressView()
                                .tint(Color("AppSurface"))
                        }
                        Image(systemName: isSaved ? "checkmark" : "square.and.arrow.down")
                            .font(.headline)
                        Text(isSaved ? "Saved" : (isSaving ? "Saving..." : "Save to History"))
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
                .disabled(isSaved || isSaving)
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
    private func saveItem() async {

        guard !currentUsername.isEmpty else {
            errorMessage = "You must be signed in to save."
            return
        }

        isSaving = true
        errorMessage = nil

        do {
            _ = try await scannedItemService.create(
                for: currentUsername,
                itemName: itemName,
                category: category,
                instructions: instructions,
                recycleDate: recycleDate,
                imageData: image.jpegData(compressionQuality: 0.7)
            )
            isSaved = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isSaving = false
    }
}
