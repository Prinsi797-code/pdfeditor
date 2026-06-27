//
//  AdNativeBannerView.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import SwiftUI
import GoogleMobileAds
import Combine

// MARK: - Compact Banner Style Native Ad (100px height)
struct AdNativeBannerView: View {
    let adUnitId: String
    @StateObject private var loader = AdNativeBannerLoader()

    var body: some View {
        Group {
            if let nativeAd = loader.nativeAd {
                AdNativeBannerContent(nativeAd: nativeAd)
                    .frame(height: 100)
                    .cornerRadius(8)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray6))
                    .frame(height: 100)
                    .overlay(ProgressView())
            }
        }
        .onAppear { loader.load(adUnitId: adUnitId) }
    }
}

// MARK: - Loader
final class AdNativeBannerLoader: NSObject, ObservableObject, NativeAdLoaderDelegate {
    @Published var nativeAd: NativeAd?
    private var adLoader: AdLoader?

    func load(adUnitId: String) {
        guard !adUnitId.isEmpty else { return }
        let options = MultipleAdsAdLoaderOptions()
        options.numberOfAds = 1
        adLoader = AdLoader(
            adUnitID: adUnitId,
            rootViewController: UIApplication.shared
                .connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
                .first,
            adTypes: [.native],
            options: [options]
        )
        adLoader?.delegate = self
        adLoader?.load(Request())
    }

    func adLoader(_ adLoader: AdLoader, didReceive nativeAd: NativeAd) {
        DispatchQueue.main.async { self.nativeAd = nativeAd }
    }

    func adLoader(_ adLoader: AdLoader, didFailToReceiveAdWithError error: Error) {
        print("Native banner ad failed: \(error.localizedDescription)")
    }
}

// MARK: - UIKit Bridge
struct AdNativeBannerContent: UIViewRepresentable {
    let nativeAd: NativeAd

    func makeUIView(context: Context) -> GoogleMobileAds.NativeAdView {
        let adView = GoogleMobileAds.NativeAdView()
        setupBannerLayout(adView)
        populateAdView(adView, with: nativeAd)
        return adView
    }

    func updateUIView(_ adView: GoogleMobileAds.NativeAdView, context: Context) {
        populateAdView(adView, with: nativeAd)
    }

    private func setupBannerLayout(_ adView: GoogleMobileAds.NativeAdView) {
        adView.backgroundColor = UIColor.secondarySystemBackground
        adView.layer.cornerRadius = 8
        adView.clipsToBounds = true

        // Icon
        let iconView = UIImageView()
        iconView.contentMode = .scaleAspectFill
        iconView.clipsToBounds = true
        iconView.layer.cornerRadius = 6
        iconView.translatesAutoresizingMaskIntoConstraints = false
        adView.iconView = iconView
        adView.addSubview(iconView)

        // Ad Label
        let adLabel = UILabel()
        adLabel.text = "Ad"
        adLabel.font = .systemFont(ofSize: 9, weight: .bold)
        adLabel.textColor = .white
        adLabel.backgroundColor = .systemGreen
        adLabel.textAlignment = .center
        adLabel.layer.cornerRadius = 3
        adLabel.clipsToBounds = true
        adLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.addSubview(adLabel)

        // Headline
        let headlineLabel = UILabel()
        headlineLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        headlineLabel.numberOfLines = 1
        headlineLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.headlineView = headlineLabel
        adView.addSubview(headlineLabel)

        // Body
        let bodyLabel = UILabel()
        bodyLabel.font = .systemFont(ofSize: 11)
        bodyLabel.textColor = .secondaryLabel
        bodyLabel.numberOfLines = 2
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.bodyView = bodyLabel
        adView.addSubview(bodyLabel)

        // CTA Button
        let ctaButton = UIButton(type: .system)
        ctaButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .semibold)
        ctaButton.backgroundColor = .systemBlue
        ctaButton.setTitleColor(.white, for: .normal)
        ctaButton.layer.cornerRadius = 6
        ctaButton.isUserInteractionEnabled = false
        ctaButton.translatesAutoresizingMaskIntoConstraints = false
        adView.callToActionView = ctaButton
        adView.addSubview(ctaButton)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 10),
            iconView.centerYAnchor.constraint(equalTo: adView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 48),
            iconView.heightAnchor.constraint(equalToConstant: 48),

            adLabel.topAnchor.constraint(equalTo: adView.topAnchor, constant: 6),
            adLabel.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 6),
            adLabel.widthAnchor.constraint(equalToConstant: 20),
            adLabel.heightAnchor.constraint(equalToConstant: 13),

            headlineLabel.topAnchor.constraint(equalTo: adView.topAnchor, constant: 18),
            headlineLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            headlineLabel.trailingAnchor.constraint(equalTo: ctaButton.leadingAnchor, constant: -8),

            bodyLabel.topAnchor.constraint(equalTo: headlineLabel.bottomAnchor, constant: 4),
            bodyLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            bodyLabel.trailingAnchor.constraint(equalTo: ctaButton.leadingAnchor, constant: -8),

            ctaButton.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -10),
            ctaButton.centerYAnchor.constraint(equalTo: adView.centerYAnchor),
            ctaButton.widthAnchor.constraint(equalToConstant: 72),
            ctaButton.heightAnchor.constraint(equalToConstant: 30),
        ])
    }

    private func populateAdView(_ adView: GoogleMobileAds.NativeAdView, with nativeAd: NativeAd) {
        (adView.headlineView as? UILabel)?.text = nativeAd.headline
        (adView.bodyView as? UILabel)?.text = nativeAd.body
        (adView.iconView as? UIImageView)?.image = nativeAd.icon?.image
        (adView.callToActionView as? UIButton)?.setTitle(nativeAd.callToAction, for: .normal)
        adView.nativeAd = nativeAd
    }
}
