//
//  SettingsView.swift
//  Macshape
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("autoLoginEnabled") private var autoLoginEnabled = false
    @AppStorage("onshapeEmail") private var email = ""
    @AppStorage("commandClickAsRightClick") private var commandClickAsRightClick = false
    @State private var password = ""

    var body: some View {
        Form {
            Section {
                Toggle("Enable Auto-Login", isOn: $autoLoginEnabled)
            }

            Section {
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .disabled(!autoLoginEnabled)

                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .disabled(!autoLoginEnabled)
                    .onChange(of: password) { _, newValue in
                        if !newValue.isEmpty {
                            KeychainHelper.save(password: newValue, for: "onshapePassword")
                        }
                    }
            } header: {
                Text("Onshape Credentials")
            } footer: {
                Text("Your password is stored securely in the macOS Keychain.")
            }

            Section {
                Toggle("Command + Left Click as Right Click", isOn: $commandClickAsRightClick)
            } header: {
                Text("Mouse")
            } footer: {
                Text("Hold Command while clicking or dragging to simulate right-click behavior.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            password = KeychainHelper.retrieve(for: "onshapePassword") ?? ""
        }
    }
}

#Preview {
    SettingsView()
}
