//
//  SettingsModel.swift
//  scanner
//
//  Core/Models/SettingsModel.swift
//

import SwiftUI
import Combine

// MARK: - App Constants

enum AppConstants {
    static let appStoreID        = "YOUR_APP_ID"
    static let appStoreURL       = URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    static let appStoreReviewURL = URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")!
}

// MARK: - App Theme

enum AppTheme: String, CaseIterable, Identifiable {
    case light  = "Light"
    case dark   = "Dark"
    case system = "System"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .light:  return .light
        case .dark:   return .dark
        case .system: return nil
        }
    }

    var icon: String {
        switch self {
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

// MARK: - App Accent Color

enum AppAccentColor: String, CaseIterable, Identifiable {
    case red    = "Red"
    case blue   = "Blue"
    case teal   = "Teal"
    case orange = "Orange"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red:    return Color(red: 1.00, green: 0.35, blue: 0.35)
        case .blue:   return Color(red: 0.20, green: 0.40, blue: 0.85)
        case .teal:   return Color(red: 0.05, green: 0.65, blue: 0.55)
        case .orange: return Color(red: 0.95, green: 0.45, blue: 0.10)
        }
    }
}

// MARK: - Settings Model

final class SettingsModel: ObservableObject {

    // MARK: - Persisted via AppStorage
    @AppStorage("appTheme")    private var storedTheme:  String = AppTheme.system.rawValue
    @AppStorage("accentColor") private var storedAccent: String = AppAccentColor.red.rawValue

    // MARK: - Published
    @Published var theme:       AppTheme       = .system
    @Published var accentColor: AppAccentColor = .red

    // MARK: - Init
    init() {
        theme       = AppTheme(rawValue: storedTheme)        ?? .system
        accentColor = AppAccentColor(rawValue: storedAccent) ?? .red
    }

    // MARK: - Update Methods

    func setTheme(_ newTheme: AppTheme) {
        withAnimation(.easeInOut(duration: 0.3)) {
            theme       = newTheme
            storedTheme = newTheme.rawValue
        }
    }

    func setAccentColor(_ newColor: AppAccentColor) {
        accentColor  = newColor
        storedAccent = newColor.rawValue
    }
}
