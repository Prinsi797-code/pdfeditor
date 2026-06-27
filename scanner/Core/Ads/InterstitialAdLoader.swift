//
//  InterstitialAdLoader.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import GoogleMobileAds
import SwiftUI
import Combine

final class InterstitialAdLoader: NSObject, ObservableObject, FullScreenContentDelegate {

    @Published var isAdReady = false
    private var interstitial: InterstitialAd?
    private var onDismiss: (() -> Void)?

    private var hasShownAd = false

    func load(adUnitId: String, onDismiss: @escaping () -> Void) {
        guard !adUnitId.isEmpty else { return }
        guard !hasShownAd else { return }
        self.onDismiss = onDismiss
        InterstitialAd.load(with: adUnitId, request: Request()) { [weak self] ad, error in
            guard let self, error == nil, let ad else { return }
            guard !self.hasShownAd else { return }
            self.interstitial = ad
            self.interstitial?.fullScreenContentDelegate = self
            DispatchQueue.main.async { self.isAdReady = true }
        }
    }

    func updateOnDismiss(_ block: @escaping () -> Void) {
        onDismiss = block
    }

    func show(from vc: UIViewController) {
        guard let ad = interstitial else { return }
        hasShownAd   = true
        isAdReady    = false
        interstitial = nil
        ad.present(from: vc)
    }

    // MARK: - Delegate
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        AdManager.shared.markInterShown()

        let callback = onDismiss
        onDismiss = nil

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            callback?()
        }
    }

    func ad(_ ad: FullScreenPresentingAd,
            didFailToPresentFullScreenContentWithError error: Error) {
        isAdReady    = false
        interstitial = nil
        hasShownAd   = false
        print("⚠️ Inter ad present failed: \(error.localizedDescription)")

        let callback = onDismiss
        onDismiss = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            callback?()
        }
    }
}
