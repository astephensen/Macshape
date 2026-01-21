//
//  KeychainHelper.swift
//  Macshape
//
//  Created by Alan Stephensen on 21/1/2026.
//

import Foundation
import Security

enum KeychainHelper {
  static let service = "io.alan.Macshape"

  @discardableResult
  static func save(password: String, for account: String) -> Bool {
    guard let data = password.data(using: .utf8) else { return false }

    // Delete any existing item first
    delete(for: account)

    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecValueData as String: data,
    ]

    #if DEBUG
      // Less strict access control during development to avoid signature prompts
      query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
    #endif

    let status = SecItemAdd(query as CFDictionary, nil)
    return status == errSecSuccess
  }

  static func retrieve(for account: String) -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]

    var result: AnyObject?
    let status = SecItemCopyMatching(query as CFDictionary, &result)

    guard status == errSecSuccess,
          let data = result as? Data,
          let password = String(data: data, encoding: .utf8)
    else {
      return nil
    }

    return password
  }

  static func delete(for account: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]

    SecItemDelete(query as CFDictionary)
  }
}
