//
//  PasswordManager.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//
import Foundation
import Security

// MARK: - Password Manager
final class PasswordManager {

    private init() {}

    // MARK: - Save
    @discardableResult
    static func save(_ password: String, docID: String) -> Bool {
        guard let data = password.data(using: .utf8) else { return false }
        delete(docID: docID) // Remove old entry first
        let query: [CFString: Any] = [
            kSecClass:          kSecClassGenericPassword,
            kSecAttrAccount:    key(for: docID),
            kSecValueData:      data,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    // MARK: - Verify
    static func verify(_ input: String, docID: String) -> Bool {
        stored(docID: docID) == input
    }

    // MARK: - Is Protected
    static func isProtected(docID: String) -> Bool {
        stored(docID: docID) != nil
    }

    // MARK: - Delete
    @discardableResult
    static func delete(docID: String) -> Bool {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: key(for: docID)
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }

    // MARK: - Private Helpers
    private static func key(for docID: String) -> String {
        "com.scanner.doc.\(docID)"
    }

    private static func stored(docID: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: key(for: docID),
            kSecReturnData:  true,
            kSecMatchLimit:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
