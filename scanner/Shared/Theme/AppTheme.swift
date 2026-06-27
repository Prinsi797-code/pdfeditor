//
//  AppTheme.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI

// MARK: - App Colors (SwiftUI)
extension Color {

    // MARK: Primary Brand Colors
    static let appRed      = Color(red: 0.89, green: 0.11, blue: 0.14)
    static let appRedDark  = Color(red: 0.70, green: 0.05, blue: 0.08)
    static let appRedLight = Color(red: 0.95, green: 0.25, blue: 0.25)

    // MARK: Gradient
    static let appGradient = LinearGradient(
        colors: [.appRed, .appRedDark],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - App Colors (UIKit)
extension UIColor {
    static let appRed = UIColor(red: 0.89, green: 0.11, blue: 0.14, alpha: 1.0)
}

// MARK: - App Color Namespace (for cleaner call sites)
enum AppColors {
    static let primary   = Color.appRed
    static let dark      = Color.appRedDark
    static let light     = Color.appRedLight
    static let gradient  = Color.appGradient
}

// MARK: - App Font Namespace
enum AppFonts {
    static func regular(_ size: CGFloat) -> Font { .system(size: size, weight: .regular) }
    static func medium(_ size: CGFloat)  -> Font { .system(size: size, weight: .medium) }
    static func semibold(_ size: CGFloat)-> Font { .system(size: size, weight: .semibold) }
    static func bold(_ size: CGFloat)    -> Font { .system(size: size, weight: .bold) }
}

// MARK: - App Spacing
enum AppSpacing {
    static let xs:  CGFloat = 4
    static let sm:  CGFloat = 8
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 24
    static let xl:  CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - App Corner Radius
enum AppRadius {
    static let sm:  CGFloat = 8
    static let md:  CGFloat = 12
    static let lg:  CGFloat = 16
    static let xl:  CGFloat = 24
    static let pill:CGFloat = 100
}
