//
//  AnalyticsManager.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/05/26.
//

import FirebaseAnalytics

final class AnalyticsManager {
    static let shared = AnalyticsManager()
    private init() {}

    // MARK: - Screen View
    func logScreen(_ name: String) {
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: name,
            AnalyticsParameterScreenClass: name
        ])
    }

    // MARK: - Custom Event
    func logEvent(_ name: String, params: [String: Any]? = nil) {
        Analytics.logEvent(name, parameters: params)
    }
}
