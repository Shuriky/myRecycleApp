//
//  Login.swift
//  BigApp
//
//  Created by Hoang Do on 21/10/2026.
//

import SwiftUI

struct Login: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @State private var username = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingRegister = false

    private let userService = UserAccountService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    logoHeader
                        .padding(.top, 30)
                        .padding(.bottom, 20)

                    Text("Sign In")
                        .font(.largeTitle.bold())

                    labeledField(title: "Email or Username") {
                        TextField("Enter Email/Username", text: $username)
                            .textFieldStyle(.plain)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.trailing)
                    }

                    passwordSection

                    HStack {
                        Spacer()
                        Button("Forgot Password?") {
                            // Not implemented yet.
                        }
                        .font(.body)
                        .foregroundStyle(Color("AppPrimary"))
                        .underline()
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
                        Task { await loginAction() }
                    } label: {
                        Text(isLoading ? "Logging in..." : "Login")
                            .font(.title3.bold())
                            .foregroundStyle(Color("AppAccent"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color("AppPrimary"))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoading)
                    .padding(.top, 30)

                    HStack(spacing: 4) {
                        Text("Doesn't have an account?")
                        Button("Create one") {
                            showingRegister = true
                        }
                        .foregroundStyle(Color("AppPrimary"))
                        .underline()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .foregroundStyle(Color("AppAccent"))
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color("AppBackground").ignoresSafeArea())
            .navigationDestination(isPresented: $showingRegister) {
                Register()
            }
        }
    }

    private var logoHeader: some View {
        VStack(spacing: 8) {
            Image(uiImage: UIImage(named: "logo") ?? UIImage())
                .resizable()
                .scaledToFit()
                .frame(height: 180)

            HStack(spacing: 0) {
                Text("my")
                    .foregroundStyle(Color("AppAccent"))
                Text("Recycle")
                    .foregroundStyle(Color("AppPrimary"))
                Text("App")
                    .foregroundStyle(Color("AppAccent"))
            }
            .font(.system(size: 34, weight: .heavy))
        }
        .frame(maxWidth: .infinity)
    }

    private var passwordSection: some View {
        VStack(alignment: .leading, spacing: 8) {

            HStack {
                Text("Password")
                    .font(.title3.bold())
                Spacer()
                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye" : "eye.slash")
                        .font(.title2)
                }
                .buttonStyle(.plain)
            }

            Group {
                if showPassword {
                    TextField("Password", text: $password)
                } else {
                    SecureField("Enter Password", text: $password)
                }
            }
            .textFieldStyle(.plain)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .multilineTextAlignment(.trailing)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color("AppSurface"))
            .clipShape(Capsule())
        }
    }

    @ViewBuilder
    private func labeledField<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title3.bold())
            content()
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color("AppSurface"))
                .clipShape(Capsule())
        }
    }

    @MainActor
    private func loginAction() async {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedUsername.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter your username and password."
            Haptics.error()
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let account = try await userService.login(
                identifier: trimmedUsername,
                password: password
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
