//
//  AdConfigManager.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import Foundation
import FirebaseRemoteConfig
import Combine

final class AdConfigManager: ObservableObject {
    static let shared = AdConfigManager()

    // MARK: - Floor Inter
    @Published var floorInterFlag: FloorAdFlag = .off
    @Published var floorInterId: String = ""

    // MARK: - Splash
    @Published var splashInterFlag: InterAdFlag = .off
    @Published var splashInterId: String = ""

    // MARK: - PDF Tools
    @Published var pdfInterFlag: InterAdFlag = .off
    @Published var pdfInterId: String = ""
    @Published var pdfNativeFlag: NativeAdFlag = .off
    @Published var pdfNativeId: String = ""

    // MARK: - PDF Tools More Screen
        @Published var moreInterFlag: InterAdFlag = .off
        @Published var moreInterId: String = ""
        @Published var rewardAdFlag: RewardAdFlag = .off
        @Published var rewardAdId: String = ""
     
    // MARK: - Favorites
    @Published var favBannerFlag: BannerAdFlag = .off
    @Published var favBannerId: String = ""
    @Published var favInterFlag: InterAdFlag = .off
    @Published var favInterId: String = ""

    // MARK: - Settings
    @Published var settingsAdFlag: InterAdFlag = .off
    @Published var settingsInterId: String = ""
    @Published var settingsBannerFlag: BannerAdFlag = .off
    @Published var settingsBannerId: String = ""
    
    // MARK: - Folders
    @Published var folderInterFlag: InterAdFlag = .off
    @Published var folderInterId: String = ""
    @Published var folderNativeFlag: NativeAdFlag = .off
    @Published var folderNativeId: String = ""
    
    // MARK: - App Open
    @Published var appOpenFlag: InterAdFlag = .off
    @Published var appOpenInterId: String = ""

    private init() {}

    func fetchConfig(completion: (() -> Void)? = nil) {
        let rc = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        settings.minimumFetchInterval = 0
        rc.configSettings = settings

        rc.fetchAndActivate { [weak self] _, error in
            guard let self, error == nil else {
                completion?()
                return
            }
            DispatchQueue.main.async {
                self.parseConfig(rc)
                completion?()
            }
        }
    }

    private func parseConfig(_ rc: RemoteConfig) {
        // Floor
        floorInterFlag = FloorAdFlag(rawValue: rc["inter_ads_flag"].numberValue.intValue) ?? .off
        floorInterId   = rc["inter_id"].stringValue ?? ""

        // Splash
        splashInterFlag = InterAdFlag(rawValue: rc["splash_inter_ads_flag"].numberValue.intValue) ?? .off
        splashInterId   = rc["splash_inter_id"].stringValue ?? ""

        // PDF Tools
        pdfInterFlag  = InterAdFlag(rawValue: rc["inter_ad_flag"].numberValue.intValue) ?? .off
        pdfInterId    = rc["inter_ad_id"].stringValue ?? ""
        pdfNativeFlag = NativeAdFlag(rawValue: rc["native_ad_flag"].numberValue.intValue) ?? .off
        pdfNativeId   = rc["native_ad_id"].stringValue ?? ""
        
        // PDF Tools More Screen ✅ NEW
        moreInterFlag = InterAdFlag(rawValue: rc["more_inter_ad_flag"].numberValue.intValue) ?? .off
        moreInterId   = rc["more_inter_ad_id"].stringValue ?? ""
        rewardAdFlag  = RewardAdFlag(rawValue: rc["reward_ad_flag"].numberValue.intValue) ?? .off
        rewardAdId    = rc["reward_ad_id"].stringValue ?? ""

        // Favorites
        favBannerFlag = BannerAdFlag(rawValue: rc["baner_ad_flag"].numberValue.intValue) ?? .off
        favBannerId   = rc["baner_ad_id"].stringValue ?? ""
        favInterFlag  = InterAdFlag(rawValue: rc["favourite_inter_flag"].numberValue.intValue) ?? .off
        favInterId    = rc["favorite_inter_id"].stringValue ?? ""

        // Settings
        settingsAdFlag  = InterAdFlag(rawValue: rc["ad_flag"].numberValue.intValue) ?? .off
        settingsInterId = rc["setting_inter_id"].stringValue ?? ""
        settingsBannerFlag = BannerAdFlag(rawValue: rc["baner_ads_flag"].numberValue.intValue) ?? .off
        settingsBannerId   = rc["baner_ads_id"].stringValue ?? ""
        
        // Folders
        folderInterFlag  = InterAdFlag(rawValue: rc["folder_inter_flag"].numberValue.intValue) ?? .off
        folderInterId    = rc["folder_inter_id"].stringValue ?? ""
        folderNativeFlag = NativeAdFlag(rawValue: rc["folder_native_flag"].numberValue.intValue) ?? .off
        folderNativeId   = rc["folder_native_id"].stringValue ?? ""
        
        // App Open
        appOpenFlag    = InterAdFlag(rawValue: rc["app_open_flag"].numberValue.intValue) ?? .off
        appOpenInterId = rc["app_open_inter_id"].stringValue ?? ""
        
        // Reward ad preload
        RewardAdManager.shared.loadAd()

    }
}
