//
//  HistoryDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 21/10/2026.
//

import SwiftUI

struct HistoryDetailView: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @Environment(\.dismiss) private var dismiss

    let item: FirestoreScannedItem

    @State private var showDeleteConfirmation = false
    @State private var isEditing = false
    @State private var editedItemName: String = ""
    @State private var editedCategory: String = ""
    @State private var editedInstructions: String = ""
    @State private var editedRecycleDate: Date = Date()
    @State private var errorMessage: String?

    private let service = ScannedItemService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                HStack {
                    BackButton { dismiss() }

                    Spacer()

                    Button {
                        if isEditing {
                            Task { await saveChanges() }
                        } else {
                            startEditing()
                        }
                    } label: {
                        Label(
                            isEditing ? "Save" : "Edit",
                            systemImage: isEditing ? "checkmark" : "pencil"
                        )
                        .font(.title3.bold())
                    }
                    .accessibilityHint(isEditing
                        ? "Saves your changes to this item"
                        : "Lets you edit this scanned item")
                }

                if isEditing {
                    TextField("Item name", text: $editedItemName)
                        .font(.largeTitle.bold())
                        .textFieldStyle(.plain)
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
                } else {
                    Text(item.itemName)
                        .font(.largeTitle.bold())
                }

                imageSection

                infoSection(title: "Recycle Date", showsEditingBox: false) {
                    if isEditing {
                        DatePicker(
                            "",
                            selection: $editedRecycleDate,
                            displayedComponents: .date
                        )
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .tint(Color("AppAccent"))
                    } else {
                        Text(
                            item.recycleDate.formatted(
                                date: .long,
                                time: .omitted
                            )
                        )
                    }
                }

                infoSection(title: "Category") {
                    if isEditing {
                        TextField("Category", text: $editedCategory)
                            .textFieldStyle(.plain)
                    } else {
                        Text(item.category.isEmpty ? "—" : item.category)
                    }
                }

                infoSection(title: "Recycle Instructions") {
                    if isEditing {
                        TextField(
                            "Instructions",
                            text: $editedInstructions,
                            axis: .vertical
                        )
                        .lineLimit(3...8)
                        .textFieldStyle(.plain)
                    } else {
                        Text(item.instructions.isEmpty ? "—" : item.instructions)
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

                if !isEditing {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Item", systemImage: "trash")
                            .font(.body.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.12))
                            .foregroundStyle(.red)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.top, 8)
                }
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 60)
        }
        .background(Color("AppBackground").ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .confirmationDialog(
            "Delete \"\(item.itemName)\"?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task { await deleteItem() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This item will be permanently removed from your history.")
        }
    }

    @ViewBuilder
    private var imageSection: some View {
        if
            let id = item.id,
            let url = LocalImageStore.url(for: currentUsername, id: id),
            let uiImage = UIImage(contentsOfFile: url.path)
        {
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
    }

    @ViewBuilder
    private func infoSection<Content: View>(
        title: String,
        showsEditingBox: Bool = true,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {

            Text(title)
                .font(.title3.bold())

            if isEditing && showsEditingBox {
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
            } else {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func startEditing() {
        editedItemName = item.itemName
        editedCategory = item.category
        editedInstructions = item.instructions
        editedRecycleDate = item.recycleDate
        isEditing = true
    }

    @MainActor
    private func saveChanges() async {
        var updated = item
        updated.itemName = editedItemName
        updated.category = editedCategory
        updated.instructions = editedInstructions
        updated.recycleDate = editedRecycleDate

        do {
            try await service.update(for: currentUsername, updated)
            isEditing = false
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    @MainActor
    private func deleteItem() async {
        do {
            try await service.delete(for: currentUsername, item)
            Haptics.success()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}
