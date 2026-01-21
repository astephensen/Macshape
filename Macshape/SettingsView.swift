//
//  SettingsView.swift
//  Macshape
//

import SwiftUI

struct SettingsView: View {
  @AppStorage("autoLoginEnabled") private var autoLoginEnabled = false
  @AppStorage("onshapeEmail") private var email = ""
  @AppStorage("commandClickAsRightClick") private var commandClickAsRightClick = false
  @AppStorage("automaticDownloads") private var automaticDownloads = false
  @AppStorage("downloadFolderPath") private var downloadFolderPath = ""
  @State private var password = ""
  @State private var showingAutoLoginHelp = false

  private var downloadFolderURL: URL {
    if downloadFolderPath.isEmpty {
      return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
    }
    return URL(fileURLWithPath: downloadFolderPath)
  }

  private var downloadFolderName: String {
    downloadFolderURL.lastPathComponent
  }

  var body: some View {
    Form {
      Section {
        Toggle("Enable Auto Login", isOn: $autoLoginEnabled)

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
        HStack {
          Text("Auto Login")
          Button {
            showingAutoLoginHelp.toggle()
          } label: {
            Image(systemName: "questionmark.circle")
              .foregroundStyle(.secondary)
          }
          .focusable(false)
          .buttonStyle(.plain)
          .popover(isPresented: $showingAutoLoginHelp) {
            Text("When enabled, Macshape will automatically fill in your Onshape credentials on the sign-in page.")
              .padding()
              .frame(width: 250)
          }
        }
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

      Section {
        Toggle("Automatic Downloads", isOn: $automaticDownloads)

        HStack {
          Text("Download Folder")
          Spacer()
          Button(downloadFolderName) {
            chooseDownloadFolder()
          }
          .disabled(!automaticDownloads)
        }
      } header: {
        Text("Downloads")
      } footer: {
        Text("Files will be saved automatically, replacing existing files.")
      }
    }
    .formStyle(.grouped)
    .frame(width: 400)
    .fixedSize(horizontal: false, vertical: true)
    .onAppear {
      password = KeychainHelper.retrieve(for: "onshapePassword") ?? ""
    }
  }

  private func chooseDownloadFolder() {
    let panel = NSOpenPanel()
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    panel.allowsMultipleSelection = false
    panel.directoryURL = downloadFolderURL

    if panel.runModal() == .OK, let url = panel.url {
      downloadFolderPath = url.path
    }
  }
}

#Preview {
  SettingsView()
}
