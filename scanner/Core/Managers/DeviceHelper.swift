//
//  DeviceHelper.swift
//  scanner
//
//  Created by Hevin Technoweb on 25/05/26.
//

import SwiftUI

// MARK: - Device Helper
struct DS {

    // MARK: - iPad check
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    // MARK: - Font Size Tokens
    enum FontToken {
        case largeTitle   // Screen heading
        case title        // Section heading
        case headline     // Card title
        case body         // Normal text
        case subheadline  // Secondary text
        case caption      // Tiny labels
    }

    static func fontSize(_ token: FontToken) -> CGFloat {
        switch token {
        case .largeTitle:   return isIPad ? 38 : 28
        case .title:        return isIPad ? 30 : 22
        case .headline:     return isIPad ? 22 : 17
        case .body:         return isIPad ? 19 : 15
        case .subheadline:  return isIPad ? 17 : 13
        case .caption:      return isIPad ? 14 : 11
        }
    }

    // MARK: - Icon / Image Size Tokens
    enum IconToken {
        case navBar        // Top bar icons
        case tabBar        // Bottom tab icons
        case actionButton  // FAB / main action
        case listRow       // Row leading icon
        case thumbnail     // Document thumbnail
        case emptyState    // Empty state illustration
    }

    static func iconSize(_ token: IconToken) -> CGFloat {
        switch token {
        case .navBar:        return isIPad ? 30 : 22
        case .tabBar:        return isIPad ? 30 : 24
        case .actionButton:  return isIPad ? 36 : 26
        case .listRow:       return isIPad ? 40 : 30
        case .thumbnail:     return isIPad ? 90 : 60
        case .emptyState:    return isIPad ? 120 : 80
        }
    }

    // MARK: - Button Size Tokens
    enum ButtonToken {
        case primary      // Full-width CTA button
        case secondary    // Outline / ghost button
        case icon         // Icon-only circular button
        case fab          // Floating action button
    }

    static func buttonHeight(_ token: ButtonToken) -> CGFloat {
        switch token {
        case .primary:   return isIPad ? 60 : 50
        case .secondary: return isIPad ? 54 : 44
        case .icon:      return isIPad ? 52 : 40
        case .fab:       return isIPad ? 72 : 56
        }
    }

    // MARK: - Spacing / Padding Tokens
    enum SpacingToken {
        case xs     // 4 / 6
        case sm     // 8 / 12
        case md     // 16 / 22
        case lg     // 24 / 32
        case xl     // 32 / 44
    }

    static func spacing(_ token: SpacingToken) -> CGFloat {
        switch token {
        case .xs: return isIPad ? 6  : 4
        case .sm: return isIPad ? 12 : 8
        case .md: return isIPad ? 22 : 16
        case .lg: return isIPad ? 32 : 24
        case .xl: return isIPad ? 44 : 32
        }
    }

    // MARK: - Corner Radius Tokens
    static func cornerRadius(_ token: SpacingToken) -> CGFloat {
        switch token {
        case .xs: return isIPad ? 6  : 4
        case .sm: return isIPad ? 10 : 8
        case .md: return isIPad ? 16 : 12
        case .lg: return isIPad ? 22 : 16
        case .xl: return isIPad ? 30 : 22
        }
    }

    // MARK: - Grid Columns (for LazyVGrid)
    /// Document grid mein kitne columns aayenge
    static var gridColumns: Int {
        isIPad ? 4 : 2
    }

    /// Folder grid mein kitne columns aayenge
    static var folderColumns: Int {
        isIPad ? 5 : 3
    }
}


// MARK: - SwiftUI View Modifiers (Optional Convenience)

extension View {

    /// Adaptive font shortcut
    /// Usage: Text("Title").adaptiveFont(.title, weight: .semibold)
    func adaptiveFont(_ token: DS.FontToken, weight: Font.Weight = .regular) -> some View {
        self.font(.system(size: DS.fontSize(token), weight: weight))
    }

    /// Adaptive padding shortcut
    /// Usage: myView.adaptivePadding(.md)
    func adaptivePadding(_ token: DS.SpacingToken) -> some View {
        self.padding(DS.spacing(token))
    }

    /// Adaptive horizontal + vertical padding
    func adaptivePadding(h: DS.SpacingToken, v: DS.SpacingToken) -> some View {
        self
            .padding(.horizontal, DS.spacing(h))
            .padding(.vertical, DS.spacing(v))
    }
}
