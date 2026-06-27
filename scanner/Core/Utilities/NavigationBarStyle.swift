//
//  NavigationBarStyle.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI
import UIKit

// MARK: - Navigation Bar Modifier
struct NavigationBarModifier: ViewModifier {

    let backgroundColor: UIColor
    let foregroundColor: UIColor

    init(
        backgroundColor: UIColor = .appRed,
        foregroundColor: UIColor = .white
    ) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        applyAppearance()
    }

    // MARK: Body
    func body(content: Content) -> some View {
        content
    }

    // MARK: Private
    private func applyAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = backgroundColor
        appearance.titleTextAttributes      = [.foregroundColor: foregroundColor]
        appearance.largeTitleTextAttributes = [.foregroundColor: foregroundColor]

        UINavigationBar.appearance().standardAppearance    = appearance
        UINavigationBar.appearance().scrollEdgeAppearance  = appearance
        UINavigationBar.appearance().compactAppearance     = appearance
        UINavigationBar.appearance().tintColor             = foregroundColor
    }
}

// MARK: - View Extension
extension View {
    func appNavigationBar() -> some View {
        self.modifier(NavigationBarModifier())
    }
}
