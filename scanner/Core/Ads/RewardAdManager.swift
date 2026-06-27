//
//  RewardAdManager.swift
//  scanner
//
//  Created by Hevin Technoweb on 21/05/26.
//

import GoogleMobileAds
import UIKit
import Combine

final class RewardAdManager: NSObject, ObservableObject {

    static let shared = RewardAdManager()
    private override init() {}

    private var rewardedAd: RewardedAd?
    @Published var isAdReady = false
    private var isLoading    = false

    private var onRewarded: (() -> Void)?
    private var onSkipped:  (() -> Void)?
    private var didEarnReward = false

    // MARK: - Preload
    func loadAd() {
        let config = AdConfigManager.shared
        guard config.rewardAdFlag == .on,
              !config.rewardAdId.isEmpty,
              !isLoading,
              rewardedAd == nil
        else { return }

        isLoading = true
        RewardedAd.load(
            with: config.rewardAdId,
            request: Request()
        ) { [weak self] ad, error in
            guard let self else { return }
            self.isLoading = false
            if let error {
                print("⚠️ Reward ad load failed: \(error.localizedDescription)")
                return
            }
            DispatchQueue.main.async {
                self.rewardedAd = ad
                self.rewardedAd?.fullScreenContentDelegate = self
                self.isAdReady = true
                print("✅ Reward ad loaded")
            }
        }
    }

    // MARK: - Show
    func showAd(
        onRewarded: @escaping () -> Void,
        onSkipped:  @escaping () -> Void
    ) {
        let config = AdConfigManager.shared

        guard config.rewardAdFlag == .on else {
            onRewarded()
            return
        }

        guard let ad = rewardedAd,
              let vc = rootViewController()
        else {
            loadAd()
            onSkipped()
            return
        }

        self.onRewarded    = onRewarded
        self.onSkipped     = onSkipped
        self.didEarnReward = false

        ad.present(from: vc) { [weak self] in
            self?.didEarnReward = true
        }
    }

    // MARK: - Root VC
    private func rootViewController() -> UIViewController? {
        guard let root = UIApplication.shared
            .connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else { return nil }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        return top
    }
}

// MARK: - FullScreenContentDelegate
extension RewardAdManager: FullScreenContentDelegate {

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        rewardedAd = nil
        isAdReady  = false

        let rewarded = didEarnReward
        let rewardCb = onRewarded
        let skipCb   = onSkipped

        // Callbacks clear karo pehle
        onRewarded    = nil
        onSkipped     = nil
        didEarnReward = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if rewarded {
                rewardCb?()
            } else {
                skipCb?()
            }
        }

        loadAd() // agla ad preload
    }

    func ad(_ ad: FullScreenPresentingAd,
            didFailToPresentFullScreenContentWithError error: Error) {
        rewardedAd = nil
        isAdReady  = false
        print("⚠️ Reward ad present failed: \(error.localizedDescription)")

        let skipCb = onSkipped
        onRewarded = nil
        onSkipped  = nil

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            skipCb?()
        }
        loadAd()
    }
}
