//
//  BannerAdView.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import SwiftUI
import GoogleMobileAds

struct BannerAdView: UIViewRepresentable {
    let adUnitId: String

    func makeUIView(context: Context) -> GoogleMobileAds.BannerView {
        let banner = GoogleMobileAds.BannerView()
        banner.adUnitID = adUnitId
        banner.adSize = GoogleMobileAds.AdSizeBanner
        banner.rootViewController = UIApplication.shared
            .connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        banner.load(GoogleMobileAds.Request())
        return banner
    }

    func updateUIView(_ uiView: GoogleMobileAds.BannerView, context: Context) {}
}
