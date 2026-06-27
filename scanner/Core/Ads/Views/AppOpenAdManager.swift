//
//  AppOpenAdManager.swift
//  scanner
//
//  Created by Hevin Technoweb on 04/05/26.
//

import GoogleMobileAds
import UIKit

final class AppOpenAdManager: NSObject {

    static let shared = AppOpenAdManager()
    private override init() {}

    private var appOpenAd: AppOpenAd?
    private var isLoadingAd  = false
    private var isShowingAd  = false

    // MARK: - Load Ad
    func loadAd() {
        let config = AdConfigManager.shared

        // Flag check
        guard config.appOpenFlag != .off,
              !config.appOpenInterId.isEmpty else { return }

        // Frequency check
        guard AdManager.shared.checkAppOpenFrequency() else { return }

        guard !isLoadingAd, appOpenAd == nil else { return }
        isLoadingAd = true

        AppOpenAd.load(
            with: config.appOpenInterId,
            request: Request()
        ) { [weak self] ad, error in
            guard let self else { return }
            self.isLoadingAd = false
            if let error {
                print("App Open Ad load failed: \(error.localizedDescription)")
                return
            }
            self.appOpenAd = ad
            self.appOpenAd?.fullScreenContentDelegate = self
        }
    }

    // MARK: - Show Ad
    func showAdIfAvailable() {
        let config = AdConfigManager.shared
        guard config.appOpenFlag != .off else { return }
        guard AdManager.shared.checkAppOpenFrequency() else { return }
        guard !isShowingAd else { return }
        guard let ad = appOpenAd else { loadAd(); return }
        guard let rootVC = rootViewController() else { return }

        isShowingAd = true
        ad.present(from: rootVC)
        AdManager.shared.markAdShown(screen: .appOpen)
        AdManager.shared.markInterShown()
        appOpenAd = nil
    }

    // MARK: - Root VC
    private func rootViewController() -> UIViewController? {
        guard let root = UIApplication.shared
            .connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else { return nil }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
    
}

// MARK: - Delegate
extension AppOpenAdManager: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        isShowingAd = false
        appOpenAd   = nil
        loadAd()
    }

    func ad(_ ad: FullScreenPresentingAd,
            didFailToPresentFullScreenContentWithError error: Error) {
        isShowingAd = false
        appOpenAd   = nil
        print("App Open Ad present failed: \(error.localizedDescription)")
    }
}

func applicationDidEnterBackground(_ application: UIApplication) {
    AdManager.shared.appDidEnterBackground()
}
