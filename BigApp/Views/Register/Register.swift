//
//  Register.swift
//  BigApp
//
//  Created by Hoang Do on 21/10/2026.
//

import SwiftUI

struct Register: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @Environment(\.dismiss) private var dismiss

    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var suburb = ""

    @State private var isLoading = false
    @State private var errorMessage: String?

    private let userService = UserAccountService()

    private var passwordRequirementsMet: Bool {
        password.count >= 8 &&
        password.contains(where: { $0.isLowercase }) &&
        password.contains(where: { $0.isUppercase }) &&
        password.contains(where: { $0.isNumber || $0.isPunctuation || $0.isSymbol })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                Text("Register")
                    .font(.largeTitle.bold())
                    .padding(.bottom, 4)

                requiredField(title: "Username") {
                    TextField("Enter Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                }

                requiredField(title: "Email") {
                    TextField("Enter Email", text: $email)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)
                        .multilineTextAlignment(.trailing)
                }

                requiredField(title: "Password") {
                    SecureField("Enter Password", text: $password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                }

                passwordRequirementsView

                requiredField(title: "Confirm Password") {
                    SecureField("Enter Password", text: $confirmPassword)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                }

                suburbField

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
                    Task { await registerAction() }
                } label: {
                    Text(isLoading ? "Creating..." : "Create Account")
                        .font(.title3.bold())
                        .foregroundStyle(Color("AppAccent"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color("AppPrimary"))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isLoading)
                .padding(.top, 20)

                HStack(spacing: 4) {
                    Text("Already have an account?")
                    Button("Sign In") {
                        dismiss()
                    }
                    .foregroundStyle(Color("AppPrimary"))
                    .underline()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 30)
            .padding(.bottom, 40)
        }
        .background(Color("AppBackground").ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }

    @ViewBuilder
    private func requiredField<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 2) {
                Text(title)
                    .font(.title3.bold())
                Text("*")
                    .font(.title3.bold())
                    .foregroundStyle(.red)
            }

            content()
                .textFieldStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color("AppSurface"))
                .clipShape(Capsule())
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

    private var suburbField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Suburb")
                .font(.title3.bold())

            Menu {
                ForEach(Suburbs.all, id: \.self) { option in
                    Button(option) { suburb = option }
                }
            } label: {
                HStack {
                    Spacer()
                    Text(suburb.isEmpty ? "Choose Suburb" : suburb)
                    Image(systemName: "chevron.down")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
                .background(Color("AppSurface"))
                .clipShape(Capsule())
                .foregroundStyle(Color("AppAccent"))
            }
        }
    }

    @MainActor
    private func registerAction() async {
        errorMessage = nil

        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard
            !trimmedUsername.isEmpty,
            !trimmedEmail.isEmpty,
            !password.isEmpty,
            !confirmPassword.isEmpty
        else {
            errorMessage = "Please fill in all required fields."
            Haptics.error()
            return
        }

        guard passwordRequirementsMet else {
            errorMessage = "Password does not meet the requirements."
            Haptics.error()
            return
        }

        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            Haptics.error()
            return
        }

        isLoading = true

        do {
            let account = try await userService.register(
                username: trimmedUsername,
                email: trimmedEmail,
                password: password,
                suburb: suburb
            )
            currentUsername = account.username
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }

        isLoading = false
    }
}
