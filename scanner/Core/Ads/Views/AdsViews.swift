//
//  AdsViews.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import SwiftUI
import GoogleMobileAds

// MARK: ─────────────────────────────────────────
// MARK: BANNER ADS
// MARK: ─────────────────────────────────────────

struct FavoritesBannerAdView: View {
    private let config = AdConfigManager.shared
    var body: some View {
        let result = AdManager.shared.shouldShowBanner(flag: config.favBannerFlag, adId: config.favBannerId)
        if result.show {
            BannerAdView(adUnitId: result.adId)
                .frame(height: 60)
                .background(Color(.systemBackground))
        }
    }
}

struct SettingsBannerAdView: View {
    private let config = AdConfigManager.shared
    var body: some View {
        let result = AdManager.shared.shouldShowBanner(flag: config.settingsBannerFlag, adId: config.settingsBannerId)
        if result.show {
            BannerAdView(adUnitId: result.adId)
                .frame(height: 60)
                .background(Color(.systemBackground))
        }
    }
}

// MARK: ─────────────────────────────────────────
// MARK: NATIVE ADS
// MARK: ─────────────────────────────────────────

struct PDFToolsNativeAdView: View {
    private let config = AdConfigManager.shared
    var body: some View {
        let result = AdManager.shared.shouldShowNative(flag: config.pdfNativeFlag, adId: config.pdfNativeId)
        if result.show {
            AdNativeBannerView(adUnitId: result.adId)
                .padding(.horizontal, 12).padding(.vertical, 6).padding(.bottom, 8)
                .background(Color(.systemBackground))
        }
    }
}

struct FoldersNativeAdView: View {
    private let config = AdConfigManager.shared
    var body: some View {
        let result = AdManager.shared.shouldShowNative(flag: config.folderNativeFlag, adId: config.folderNativeId)
        if result.show {
            AdNativeBannerView(adUnitId: result.adId)
                .padding(.horizontal, 12).padding(.vertical, 6).padding(.bottom, 8)
                .background(Color(.systemBackground))
        }
    }
}

// MARK: ─────────────────────────────────────────
// MARK: INTERSTITIAL AD HELPER
// MARK: ─────────────────────────────────────────

struct ScreenInterAd {

    // MARK: - Settings
    struct settings {
        static func load(using loader: InterstitialAdLoader, onDismiss: @escaping () -> Void) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .settings, screenFlag: config.settingsAdFlag, screenId: config.settingsInterId)
            guard result.show else { return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .settings)
                DispatchQueue.main.async { onDismiss() }
            }
        }

        static func handleBack(using loader: InterstitialAdLoader, onDismiss: @escaping () -> Void) {
            if loader.isAdReady, let vc = rootVC() {
                loader.updateOnDismiss { onDismiss() }   // ✅ FIX
                loader.show(from: vc)
            } else {
                onDismiss()
            }
        }
    }

    // MARK: - Splash
    struct splash {
        static func load(using loader: InterstitialAdLoader, onDismiss: @escaping () -> Void) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .splash, screenFlag: config.splashInterFlag, screenId: config.splashInterId)
            guard result.show else { onDismiss(); return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .splash)
                onDismiss()
            }
        }

        static func show(using loader: InterstitialAdLoader) {
            guard loader.isAdReady, let vc = rootVC() else { return }
            loader.show(from: vc)
        }
    }

    // MARK: - PDF Tools
    struct pdfTools {
        static func load(using loader: InterstitialAdLoader) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .pdfTools, screenFlag: config.pdfInterFlag, screenId: config.pdfInterId)
            guard result.show else { return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .pdfTools)
            }
        }

        static func handleBack(using loader: InterstitialAdLoader, dismiss: DismissAction) {
            if loader.isAdReady, let vc = rootVC() {
                loader.updateOnDismiss { dismiss() }     // ✅ FIX
                loader.show(from: vc)
            } else {
                dismiss()
            }
        }
    }

    // MARK: - PDF Tools More Screen
    struct pdfToolsMore {
        static func load(using loader: InterstitialAdLoader) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .pdfToolsMore, screenFlag: config.moreInterFlag, screenId: config.moreInterId)
            guard result.show else { return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .pdfToolsMore)
            }
        }

        static func handleBack(using loader: InterstitialAdLoader, dismiss: DismissAction) {
            if loader.isAdReady, let vc = rootVC() {
                loader.updateOnDismiss { dismiss() }     // ✅ FIX
                loader.show(from: vc)
            } else {
                dismiss()
            }
        }
    }

    // MARK: - Favorites
    struct favorites {
        static func load(using loader: InterstitialAdLoader) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .favorites, screenFlag: config.favInterFlag, screenId: config.favInterId)
            guard result.show else { return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .favorites)
            }
        }

        static func handleBack(using loader: InterstitialAdLoader, dismiss: DismissAction) {
            if loader.isAdReady, let vc = rootVC() {
                loader.updateOnDismiss { dismiss() }     // ✅ FIX
                loader.show(from: vc)
            } else {
                dismiss()
            }
        }
    }

    // MARK: - Folders
    struct folders {
        static func load(using loader: InterstitialAdLoader, onDismiss: @escaping () -> Void) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .folders, screenFlag: config.folderInterFlag, screenId: config.folderInterId)
            guard result.show else { return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .folders)
                DispatchQueue.main.async { onDismiss() }
            }
        }

        static func handleBack(using loader: InterstitialAdLoader, dismiss: DismissAction) {
            if loader.isAdReady, let vc = rootVC() {
                loader.updateOnDismiss { dismiss() }     // ✅ FIX
                loader.show(from: vc)
            } else {
                dismiss()
            }
        }
    }

    // MARK: - App Open
    struct appOpen {
        static func load(using loader: InterstitialAdLoader, onDismiss: @escaping () -> Void) {
            let config = AdConfigManager.shared
            let result = AdManager.shared.shouldShowInter(screen: .appOpen, screenFlag: config.appOpenFlag, screenId: config.appOpenInterId)
            guard result.show else { onDismiss(); return }
            loader.load(adUnitId: result.adId) {
                AdManager.shared.markAdShown(screen: .appOpen)
                DispatchQueue.main.async { onDismiss() }
            }
        }

        static func show(using loader: InterstitialAdLoader) {
            guard loader.isAdReady, let vc = rootVC() else { return }
            loader.show(from: vc)
        }
    }

    // MARK: - Private Helper
    private static func rootVC() -> UIViewController? {
        guard let root = UIApplication.shared
            .connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else { return nil }
        var top: UIViewController = root
        while let presented = top.presentedViewController { top = presented }
        return top
    }
}
