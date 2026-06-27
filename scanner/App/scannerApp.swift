//
//  scannerApp.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import GoogleMobileAds
import FirebaseCore
import FirebaseAnalytics
import StoreKit

@main
struct ScannerApp: App {

    @StateObject private var settings = SettingsModel()
    @State private var showSplash     = true
    @Environment(\.scenePhase) private var scenePhase

    init() {
        FirebaseApp.configure()
        
        MobileAds.shared.start { _ in }
        
        AdConfigManager.shared.fetchConfig()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(settings)
                    .preferredColorScheme(settings.theme.colorScheme)

                if showSplash {
                    SplashScreenView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .onAppear {
                AnalyticsManager.shared.logEvent("app_launched")

                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation(.easeOut(duration: 0.5)) {
                        showSplash = false
                    }
                }
                AnalyticsManager.shared.logScreen("splash_screen")
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 50) {
                    if let scene = UIApplication.shared.connectedScenes
                        .first(where: { $0.activationState == .foregroundActive })
                        as? UIWindowScene {
                        SKStoreReviewController.requestReview(in: scene)
                    }
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    AppOpenAdManager.shared.showAdIfAvailable()
                    AnalyticsManager.shared.logEvent("app_foregrounded")
                }
                if phase == .background {
                    AdManager.shared.appDidEnterBackground()
                    AnalyticsManager.shared.logEvent("app_backgrounded")
                }
            }
        }
    }
}
