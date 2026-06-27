//
//  AdConfig.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import Foundation

// MARK: - Ad Flag Enums

enum InterAdFlag: Int {
    case off          = 0
    case onceLifttime = 1
    case onceADay     = 2
    case everyTime    = 3
}

enum BannerAdFlag: Int {
    case off      = 0
    case everyTime = 1
}

enum NativeAdFlag: Int {
    case off      = 0
    case everyTime = 1
}

enum FloorAdFlag: Int {
    case off = 0
    case on  = 1
}

enum RewardAdFlag: Int {
    case off = 0
    case on  = 1
}

// MARK: - Ad Screen Identifier

enum AdScreen: String {
    case splash    = "splash_screen"
    case pdfTools  = "pdf_tools_screen"
    case pdfToolsMore = "pdf_tools_more_screen"
    case favorites = "favorites_screen"
    case settings  = "setting_screen_ads"
    case folders   = "folders_screen"
    case appOpen   = "app_open"
}
