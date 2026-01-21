//
//  ContentView.swift
//  Macshape
//

import SwiftUI
import AppKit
import WebKit

// MARK: - Focused Value for Reload Action

struct ReloadActionKey: FocusedValueKey {
    typealias Value = () -> Void
}

extension FocusedValues {
    var reloadAction: (() -> Void)? {
        get { self[ReloadActionKey.self] }
        set { self[ReloadActionKey.self] = newValue }
    }
}

// MARK: - Draggable Area

/// A transparent overlay that enables window dragging while passing clicks through to the webview
struct DraggableArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = DraggableView()
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private class DraggableView: NSView {
    private var mouseDownLocation: NSPoint?
    private var isDragging = false
    private let dragThreshold: CGFloat = 3.0

    override var mouseDownCanMoveWindow: Bool { false }

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownLocation = event.locationInWindow
        isDragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownLocation else { return }
        let current = event.locationInWindow

        if abs(current.x - start.x) > dragThreshold || abs(current.y - start.y) > dragThreshold {
            isDragging = true
            window?.performDrag(with: event)
        }
    }

    override func mouseUp(with event: NSEvent) {
        if !isDragging {
            forwardClickToWebView(event)
        }
        mouseDownLocation = nil
        isDragging = false
    }

    private func forwardClickToWebView(_ event: NSEvent) {
        guard let window, let webView = findWebView(in: window.contentView) else { return }

        let location = event.locationInWindow

        // Synthesize mouse down/up events
        for (type, pressure) in [(.leftMouseDown, 1.0), (.leftMouseUp, 0.0)] as [(NSEvent.EventType, Float)] {
            if let syntheticEvent = NSEvent.mouseEvent(
                with: type,
                location: location,
                modifierFlags: event.modifierFlags,
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: 0,
                clickCount: 1,
                pressure: pressure
            ) {
                if type == .leftMouseDown {
                    webView.mouseDown(with: syntheticEvent)
                } else {
                    webView.mouseUp(with: syntheticEvent)
                }
            }
        }
    }

    private func findWebView(in view: NSView?) -> WKWebView? {
        guard let view else { return nil }
        if let webView = view as? WKWebView { return webView }
        for subview in view.subviews {
            if let found = findWebView(in: subview) { return found }
        }
        return nil
    }
}

// MARK: - Content View

struct ContentView: View {
    @StateObject private var viewModel = WebViewModel()
    private let onshapeURL = URL(string: "https://cad.onshape.com")!

    var body: some View {
        ZStack(alignment: .top) {
            WebView(url: onshapeURL, viewModel: viewModel)
                .ignoresSafeArea()

            DraggableArea()
                .frame(height: 40)
                .frame(maxWidth: .infinity)
                .ignoresSafeArea()
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button(action: viewModel.goBack) {
                    Image(systemName: "chevron.left")
                }
                .disabled(!viewModel.canGoBack)
                .help("Go Back")

                Button(action: viewModel.goForward) {
                    Image(systemName: "chevron.right")
                }
                .disabled(!viewModel.canGoForward)
                .help("Go Forward")
            }
        }
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .focusedSceneValue(\.reloadAction, viewModel.reload)
    }
}

#Preview {
    ContentView()
}
