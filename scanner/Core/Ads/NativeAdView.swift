//
//  NativeAdView.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import SwiftUI
import GoogleMobileAds
import Combine

// MARK: - SwiftUI Wrapper (naam change kiya conflict avoid karne ke liye)
struct AdNativeView: View {
    let adUnitId: String
    @StateObject private var loader = AdNativeLoader()

    var body: some View {
        Group {
            if let nativeAd = loader.nativeAd {
                AdNativeContentView(nativeAd: nativeAd)
                    .frame(height: 250)
                    .cornerRadius(1)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
                    .frame(height: 250)
                    .overlay(ProgressView())
            }
        }
        .onAppear {
            loader.load(adUnitId: adUnitId)
        }
    }
}

// MARK: - Loader
final class AdNativeLoader: NSObject, ObservableObject, NativeAdLoaderDelegate {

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
        print("Native ad failed: \(error.localizedDescription)")
    }
}

// MARK: - UIKit Bridge
struct AdNativeContentView: UIViewRepresentable {
    let nativeAd: NativeAd

    func makeUIView(context: Context) -> GoogleMobileAds.NativeAdView {
        let adView = GoogleMobileAds.NativeAdView()
        setupAdView(adView)
        populateAdView(adView, with: nativeAd)
        return adView
    }

    func updateUIView(_ adView: GoogleMobileAds.NativeAdView, context: Context) {
        populateAdView(adView, with: nativeAd)
    }

    // MARK: - Setup
    private func setupAdView(_ adView: GoogleMobileAds.NativeAdView) {
        adView.backgroundColor = UIColor.secondarySystemBackground
        adView.layer.cornerRadius = 12
        adView.clipsToBounds = true

        // Icon
        let iconView = UIImageView()
        iconView.contentMode = .scaleAspectFill
        iconView.clipsToBounds = true
        iconView.layer.cornerRadius = 8
        iconView.translatesAutoresizingMaskIntoConstraints = false
        adView.iconView = iconView
        adView.addSubview(iconView)

        // Headline
        let headlineLabel = UILabel()
        headlineLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        headlineLabel.numberOfLines = 2
        headlineLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.headlineView = headlineLabel
        adView.addSubview(headlineLabel)

        // Body
        let bodyLabel = UILabel()
        bodyLabel.font = .systemFont(ofSize: 12)
        bodyLabel.textColor = .secondaryLabel
        bodyLabel.numberOfLines = 2
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.bodyView = bodyLabel
        adView.addSubview(bodyLabel)

        // Media
        let mediaView = GoogleMobileAds.MediaView()
        mediaView.contentMode = .scaleAspectFill
        mediaView.clipsToBounds = true
        mediaView.translatesAutoresizingMaskIntoConstraints = false
        adView.mediaView = mediaView
        adView.addSubview(mediaView)

        // CTA Button
        let ctaButton = UIButton(type: .system)
        ctaButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        ctaButton.backgroundColor = .systemBlue
        ctaButton.setTitleColor(.white, for: .normal)
        ctaButton.layer.cornerRadius = 8
        ctaButton.isUserInteractionEnabled = false
        ctaButton.translatesAutoresizingMaskIntoConstraints = false
        adView.callToActionView = ctaButton
        adView.addSubview(ctaButton)

        // Ad Label
        let adLabel = UILabel()
        adLabel.text = "Ad"
        adLabel.font = .systemFont(ofSize: 10, weight: .bold)
        adLabel.textColor = .white
        adLabel.backgroundColor = .systemGreen
        adLabel.textAlignment = .center
        adLabel.layer.cornerRadius = 4
        adLabel.clipsToBounds = true
        adLabel.translatesAutoresizingMaskIntoConstraints = false
        adView.addSubview(adLabel)

        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: adView.topAnchor, constant: 12),
            iconView.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 12),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44),

            adLabel.topAnchor.constraint(equalTo: iconView.topAnchor),
            adLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            adLabel.widthAnchor.constraint(equalToConstant: 24),
            adLabel.heightAnchor.constraint(equalToConstant: 16),

            headlineLabel.topAnchor.constraint(equalTo: adLabel.bottomAnchor, constant: 2),
            headlineLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            headlineLabel.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -12),

            bodyLabel.topAnchor.constraint(equalTo: headlineLabel.bottomAnchor, constant: 2),
            bodyLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            bodyLabel.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -12),

            mediaView.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
            mediaView.leadingAnchor.constraint(equalTo: adView.leadingAnchor),
            mediaView.trailingAnchor.constraint(equalTo: adView.trailingAnchor),
            mediaView.heightAnchor.constraint(equalToConstant: 160),

            ctaButton.topAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: 10),
            ctaButton.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -12),
            ctaButton.heightAnchor.constraint(equalToConstant: 34),
            ctaButton.widthAnchor.constraint(equalToConstant: 100),
            ctaButton.bottomAnchor.constraint(equalTo: adView.bottomAnchor, constant: -12)
        ])
    }

    // MARK: - Populate
    private func populateAdView(_ adView: GoogleMobileAds.NativeAdView, with nativeAd: NativeAd) {
        (adView.headlineView as? UILabel)?.text = nativeAd.headline
        (adView.bodyView as? UILabel)?.text = nativeAd.body
        (adView.iconView as? UIImageView)?.image = nativeAd.icon?.image
        (adView.callToActionView as? UIButton)?.setTitle(nativeAd.callToAction, for: .normal)
        adView.mediaView?.mediaContent = nativeAd.mediaContent
        adView.nativeAd = nativeAd
    }
}
