//
//  Profile.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI

struct Profile: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""
    @AppStorage(CloudScanConsent.storageKey)
    private var consentRaw: String = CloudScanConsent.unknown.rawValue

    @Environment(ScannedItemStore.self) private var scannedItemStore

    @State private var account: UserAccount?
    @State private var isLoading = true
    @State private var isEditing = false

    @State private var editedEmail = ""
    @State private var editedPassword = ""
    @State private var editedSuburb = ""

    @State private var errorMessage: String?
    @State private var showAbout = false

    private let userService = UserAccountService()

    private var passwordRequirementsMet: Bool {
        editedPassword.count >= 8 &&
        editedPassword.contains(where: { $0.isLowercase }) &&
        editedPassword.contains(where: { $0.isUppercase }) &&
        editedPassword.contains(where: { $0.isNumber || $0.isPunctuation || $0.isSymbol })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                headerSection

                Rectangle()
                    .fill(Color("AppAccent").opacity(0.25))
                    .frame(height: 0.67)

                HStack {
                    Text("Profile Details")
                        .font(.title2.bold())
                    Spacer()
                    Button {
                        if isEditing {
                            Task { await save() }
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
                        ? "Saves your changes to this profile"
                        : "Lets you edit your profile details")
                }

                detailField(title: "Username") {
                    Text(account?.username ?? currentUsername)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                detailField(title: "Email") {
                    if isEditing {
                        TextField("Email", text: $editedEmail)
                            .textFieldStyle(.plain)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.emailAddress)
                            .multilineTextAlignment(.trailing)
                    } else {
                        Text(account?.email ?? "")
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }

                detailField(title: "Password") {
                    if isEditing {
                        SecureField("New password", text: $editedPassword)
                            .textFieldStyle(.plain)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.trailing)
                    } else {
                        Text(String(repeating: "*", count: 18))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }

                if isEditing {
                    passwordRequirementsView
                }

                detailField(title: "Suburb") {
                    if isEditing {
                        Menu {
                            ForEach(Suburbs.all, id: \.self) { option in
                                Button(option) { editedSuburb = option }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Spacer()
                                Text(editedSuburb.isEmpty ? "Choose Suburb" : editedSuburb)
                                Image(systemName: "chevron.down")
                            }
                            .foregroundStyle(Color("AppAccent"))
                        }
                    } else {
                        Text(account?.suburb ?? "")
                            .frame(maxWidth: .infinity, alignment: .trailing)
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

                Rectangle()
                    .fill(Color("AppAccent").opacity(0.25))
                    .frame(height: 0.67)

                cloudScanningSection

                Button {
                    showAbout = true
                } label: {
                    Label("About myRecycleApp", systemImage: "info.circle")
                        .font(.body.bold())
                        .foregroundStyle(Color("AppAccent"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color("AppSurface"))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 20)
                .accessibilityHint("Shows app, developer, and acknowledgement information")

                Button {
                    signOut()
                } label: {
                    Text("Sign Out")
                        .font(.body.bold())
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.red.opacity(0.12))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 30)
            .padding(.bottom, 120)
        }
        .background(Color("AppBackground").ignoresSafeArea())
        .task {
            await loadAccount()
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
    }

    private var passwordRequirementsView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Password must contain:")
                .font(.footnote.bold())

            Text("• At least 8 characters")
            Text("• At least 1 lowercase character")
            Text("• At least 1 uppercase character")
            Text("• At least 1 number/special character")
        }
        .font(.footnote)
    }

    private var cloudScanningSection: some View {

        VStack(alignment: .leading, spacing: 24) {

            Text("Privacy")
                .font(.title2.bold())

            Toggle(isOn: Binding(
                get: { consentRaw == CloudScanConsent.granted.rawValue },
                set: { newValue in
                    consentRaw = newValue
                        ? CloudScanConsent.granted.rawValue
                        : CloudScanConsent.denied.rawValue
                }
            )) {
                Text("Use cloud scanning")
                    .font(.title3.bold())
            }
            .tint(Color("AppPrimary"))

            Text(
                "Sends scanned photos to Anthropic (makers of Claude) for a more accurate identification. If off, only the on-device model is used."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 10)
    }

    private var headerSection: some View {
        HStack(spacing: 16) {

            Circle()
                .fill(Color("AppSurface"))
                .frame(width: 120, height: 120)
                .overlay {
                    Image(systemName: "person.fill")
                        .font(.system(size: 60, weight: .semibold))
                        .foregroundStyle(Color("AppAccent"))
                }

            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome back,")
                    .font(.title3)

                Text(account?.username ?? currentUsername)
                    .font(.largeTitle.bold())

                Text("Scanned Item(s): \(scannedItemStore.items.count)")
                    .font(.title3)
            }

            Spacer()
        }
    }

    @ViewBuilder
    private func detailField<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title3.bold())

            if isEditing {
                content()
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .background(Color("AppSurface"))
                    .clipShape(Capsule())
            } else {
                content()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    @MainActor
    private func loadAccount() async {
        guard !currentUsername.isEmpty else {
            isLoading = false
            return
        }
        do {
            account = try await userService.fetch(username: currentUsername)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func startEditing() {
        guard let a = account else { return }
        editedEmail = a.email
        editedPassword = ""
        editedSuburb = a.suburb
        isEditing = true
    }

    @MainActor
    private func save() async {
        guard var a = account else { return }

        if !editedPassword.isEmpty && !passwordRequirementsMet {
            errorMessage = "Password does not meet the requirements."
            Haptics.error()
            return
        }

        a.email = editedEmail
        a.suburb = editedSuburb
        if !editedPassword.isEmpty {
            a.passwordHash = UserAccountService.hash(password: editedPassword)
        }

        do {
            try await userService.update(a)
            account = a
            isEditing = false
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    private func signOut() {
        currentUsername = ""
    }
}

