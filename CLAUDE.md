# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Macshape is a native macOS wrapper for Onshape, the browser-based CAD platform. It embeds the Onshape web app (https://cad.onshape.com) in a sandboxed WKWebView with native macOS integration.

## Build Commands

```bash
# Build via Xcode command line
xcodebuild -project Macshape.xcodeproj -scheme Macshape build

# Format code (requires swiftformat)
swiftformat .
```

Open `Macshape.xcodeproj` in Xcode to build (Cmd+B) and run (Cmd+R).

## Architecture

**6 Swift files in `Macshape/` directory:**

- **MacshapeApp.swift** - App entry point, window configuration, menu commands (Reload with Cmd+R)
- **ContentView.swift** - Main UI container with WebView, navigation toolbar, and custom draggable window chrome
- **WebView.swift** - Core component: WKWebView integration, view model, navigation/UI delegates, download handling, auto-login injection
- **SettingsView.swift** - User preferences UI (auto-login, mouse behavior, downloads) using @AppStorage
- **KeychainHelper.swift** - macOS Keychain wrapper for secure credential storage
- **Scripts.swift** - JavaScript/CSS injection utilities for web app customization

**Key Patterns:**

- MVVM: `WebViewModel` manages web view state, views observe via @StateObject
- NSViewRepresentable bridges WKWebView to SwiftUI
- `WebViewCoordinator` handles WKNavigationDelegate/WKUIDelegate for page events and auto-login
- `DownloadDelegate` manages file downloads with notifications
- `ClickThroughWebView` subclass enables Command+Click right-click simulation and proper mouse event forwarding

**Auto-Login Flow:**
1. Coordinator detects signin page URL
2. Retrieves credentials from Keychain
3. Fills fields via JavaScript with retry logic (React compatibility)
4. Uses event simulation for form field changes

## Code Style

SwiftFormat enforced: 2-space indent, 120 char max width, Swift 5.9 syntax.
