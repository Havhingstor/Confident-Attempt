import Foundation
import SwiftUI

@Observable
class Preferences {
    let defaults = NSUbiquitousKeyValueStore.default
    let localDefaults = UserDefaults.standard

    var periodScale: TimeScale {
        didSet {
            guard oldValue != periodScale else { return }
            defaults.set(periodScale.rawValue, forKey: "periodScale")
            defaults.synchronize()
        }
    }

    var periodAmount: Int {
        didSet {
            guard oldValue != periodAmount else { return }
            defaults.set(periodAmount, forKey: "periodAmount")
            defaults.synchronize()
        }
    }

    var redZone: Double {
        didSet {
            guard oldValue != redZone else { return }
            defaults.set(redZone, forKey: "redZone")
            defaults.synchronize()
        }
    }

    var dayStart: RawDateComponents {
        didSet {
            guard oldValue != dayStart else { return }
            defaults.set(dayStart.rawValue, forKey: "dayStart")
            defaults.synchronize()
        }
    }

    var notifications: Bool {
        didSet {
            guard oldValue != notifications else { return }
            localDefaults.set(notifications, forKey: "notifications")
        }
    }

    var activeNotifications: Bool {
        didSet {
            guard oldValue != activeNotifications else { return }
            localDefaults.set(activeNotifications, forKey: "activeNotifications")
        }
    }

    var achievedHabitsInBadge: Bool {
        didSet {
            guard oldValue != achievedHabitsInBadge else { return }
            localDefaults.set(achievedHabitsInBadge, forKey: "achievedHabitsInBadge")
        }
    }

    func retrieveShouldReloadTips() -> Bool {
        let result = localDefaults.bool(forKey: "shouldReloadTips")
        localDefaults.removeObject(forKey: "shouldReloadTips")
        return result
    }

    func storeTipsReload() {
        localDefaults.set(true, forKey: "shouldReloadTips")
    }

    init() {
        periodScale = .month
        periodAmount = 1
        redZone = 0.75
        dayStart = RawDateComponents()
        notifications = false
        activeNotifications = true
        achievedHabitsInBadge = false

        loadValues()
        NotificationCenter.default.addObserver(self, selector: #selector(receiveNotification), name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: defaults)
    }

    private func loadValues() {
        if let periodScale = TimeScale(rawValue: defaults.string(forKey: "periodScale") ?? "") {
            self.periodScale = periodScale
        }
        if let periodAmount = defaults.object(forKey: "periodAmount") as? Int {
            self.periodAmount = periodAmount
        }
        if let redZone = defaults.object(forKey: "redZone") as? Double, redZone <= 1.0, redZone >= 0.0 {
            self.redZone = redZone
        }
        if let dayStart = RawDateComponents(rawValue: defaults.string(forKey: "dayStart") ?? "") {
            self.dayStart = dayStart
        }
        if let notifications = localDefaults.value(forKey: "notifications") as? Bool {
            self.notifications = notifications
        }
        if let activeNotifications = localDefaults.value(forKey: "activeNotifications") as? Bool {
            self.activeNotifications = activeNotifications
        }
        if let achievedHabitsInBadge = localDefaults.value(forKey: "achievedHabitsInBadge") as? Bool {
            self.achievedHabitsInBadge = achievedHabitsInBadge
        }
    }

    @objc private func receiveNotification(_: NSNotification) {
        loadValues()
    }
}
