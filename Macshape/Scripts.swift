//
//  Scripts.swift
//  Macshape
//
//  JavaScript and CSS injection scripts for Onshape customization.
//

import Foundation

enum Scripts {
    /// CSS to add padding for the native toolbar
    static let customCSS = """
        .navbar { padding-left: 170px !important; }
        """

    /// Injects custom CSS into the page
    static var injectStyles: String {
        """
        (function() {
            if (document.getElementById('macshape-custom-styles')) return;
            var style = document.createElement('style');
            style.id = 'macshape-custom-styles';
            style.textContent = `\(customCSS)`;
            document.head.appendChild(style);
        })();
        """
    }

    /// Fills an input field and triggers events for React compatibility
    static func fillField(selector: String, value: String, buttonSelector: String?, buttonDelay: Int = 500) -> String {
        let buttonClick = buttonSelector.map { selector in
            """
            setTimeout(function() {
                var btn = document.querySelector('\(selector)');
                if (btn && !btn.disabled) btn.click();
            }, \(buttonDelay));
            """
        } ?? ""

        return """
        (function() {
            var field = document.querySelector('\(selector)');
            if (field) {
                field.focus();
                field.value = '\(value)';
                field.dispatchEvent(new Event('input', { bubbles: true }));
                field.dispatchEvent(new Event('change', { bubbles: true }));
                field.dispatchEvent(new KeyboardEvent('keydown', { bubbles: true }));
                field.dispatchEvent(new KeyboardEvent('keyup', { bubbles: true }));
                \(buttonClick)
                return 'filled';
            }
            return 'not_found';
        })();
        """
    }

    /// Escapes a string for safe use in JavaScript
    static func escapeForJS(_ string: String) -> String {
        string
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
}
