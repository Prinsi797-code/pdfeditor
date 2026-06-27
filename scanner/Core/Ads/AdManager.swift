import Foundation

final class AdManager {
    static let shared = AdManager()
    private init() {}

    // MARK: - Cooldown (seconds)
    private let interCooldown: TimeInterval   = 10
    private let appOpenCooldown: TimeInterval = 10

    // MARK: - In-Memory Timers
    private var lastInterShownDate: Date? = nil
    private var lastBackgroundDate: Date? = nil

    // MARK: - UserDefaults Keys
    private func lifetimeKey(_ screen: AdScreen) -> String { "ad_shown_lifetime_\(screen.rawValue)" }
    private func dayKey(_ screen: AdScreen) -> String      { "ad_shown_day_\(screen.rawValue)"      }

    // MARK: - Background Tracking
    func appDidEnterBackground() {
        lastBackgroundDate = Date()
    }

    // MARK: - Inter Ad Cooldown Check
    private func isInterCooldownOver() -> Bool {
        guard let last = lastInterShownDate else { return true }
        return Date().timeIntervalSince(last) >= interCooldown
    }

    func markInterShown() {
        lastInterShownDate = Date()
    }

    // MARK: - Should Show Inter Ad?
    func shouldShowInter(
        screen: AdScreen,
        screenFlag: InterAdFlag,
        screenId: String
    ) -> (show: Bool, adId: String) {

        let config = AdConfigManager.shared
        guard screenFlag != .off else { return (false, "") }

        guard isInterCooldownOver() else { return (false, "") }

        let useFloor = config.floorInterFlag == .on && !config.floorInterId.isEmpty
        let adId     = useFloor ? config.floorInterId : screenId

        let canShow = checkFrequency(flag: screenFlag, screen: screen)
        return (canShow, adId)
    }

    func shouldShowBanner(flag: BannerAdFlag, adId: String) -> (show: Bool, adId: String) {
        guard flag == .everyTime, !adId.isEmpty else { return (false, "") }
        return (true, adId)
    }

    func shouldShowNative(flag: NativeAdFlag, adId: String) -> (show: Bool, adId: String) {
        guard flag == .everyTime, !adId.isEmpty else { return (false, "") }
        return (true, adId)
    }

    // MARK: - Mark Ad Shown (frequency tracking)
    func markAdShown(screen: AdScreen) {
        UserDefaults.standard.set(true, forKey: lifetimeKey(screen))
        UserDefaults.standard.set(Date(), forKey: dayKey(screen))
    }

    // MARK: - Frequency Logic
    private func checkFrequency(flag: InterAdFlag, screen: AdScreen) -> Bool {
        switch flag {
        case .off:          return false
        case .everyTime:    return true
        case .onceLifttime: return !UserDefaults.standard.bool(forKey: lifetimeKey(screen))
        case .onceADay:
            guard let last = UserDefaults.standard.object(forKey: dayKey(screen)) as? Date
            else { return true }
            return !Calendar.current.isDateInToday(last)
        }
    }

    // MARK: - App Open Frequency
    func checkAppOpenFrequency() -> Bool {
        let config = AdConfigManager.shared
        switch config.appOpenFlag {
        case .off:
            return false

        case .everyTime:
            return hasBeenBackgroundedLongEnough()

        case .onceLifttime:
            guard !UserDefaults.standard.bool(forKey: lifetimeKey(.appOpen))
            else { return false }
            return hasBeenBackgroundedLongEnough()

        case .onceADay:
            guard let last = UserDefaults.standard.object(forKey: dayKey(.appOpen)) as? Date
            else { return hasBeenBackgroundedLongEnough() }
            let dayPassed = !Calendar.current.isDateInToday(last)
            return dayPassed && hasBeenBackgroundedLongEnough()
        }
    }

    private func hasBeenBackgroundedLongEnough() -> Bool {
        guard let bgDate = lastBackgroundDate else {
            return true
        }
        return Date().timeIntervalSince(bgDate) >= appOpenCooldown
    }
}
