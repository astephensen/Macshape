//
//  MacshapeApp.swift
//  Macshape
//

import SwiftUI

@main
struct MacshapeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(after: .toolbar) {
                ReloadCommand()
            }
        }

        Settings {
            SettingsView()
        }
    }
}

struct ReloadCommand: View {
    @FocusedValue(\.reloadAction) var reloadAction

    var body: some View {
        Button("Reload Page") {
            reloadAction?()
        }
        .keyboardShortcut("r", modifiers: .command)
        .disabled(reloadAction == nil)
    }
}
