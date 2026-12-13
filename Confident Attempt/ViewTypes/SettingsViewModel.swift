import Confident_Attempt_Model
import OSLog
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

extension SettingsView {
    @Observable
    class ViewModel {
        var badgingWarning: LocalizedStringKey?

        var preferences: Preferences
        var ioErrorShown = false
        var ioError: LocalizedStringKey = ""
        var notifications: Bool

        init(_ prefs: Preferences) {
            badgingWarning = .none
            preferences = prefs
            notifications = prefs.notifications
        }

        private var dayStart: DateComponents {
            get {
                preferences.dayStart.val
            }
            set {
                preferences.dayStart.val = newValue
            }
        }

        var dayStartDate: Binding<Date> {
            Binding {
                self.dayStart.asDate ?? .now
            }
            set: { newVal in
                self.dayStart = Calendar.current.dateComponents([.hour, .minute, .second], from: newVal)
            }
        }

        func reloadNotifications() {
            if notifications != notificationsPreferences {
                notifications = notificationsPreferences
            }
        }

        func checkAndSetBadges() {
            guard notifications else {
                if notificationsPreferences {
                    notificationsPreferences = false
                }
                return
            }
            badgingWarning = .none
            let notificationCentre = UNUserNotificationCenter.current()
            Task {
                do {
                    let authorized = try await notificationCentre.requestAuthorization(options: [.badge, .alert])

                    if !authorized {
                        notifications = false
                    }
                } catch {
                    notifications = false
                }

                if !notifications {
                    badgingWarning = "settings.notification-acceptance-needed"
                }

                notificationsPreferences = notifications
            }
        }

        var periodAmount: Int {
            get {
                preferences.periodAmount
            }
            set {
                preferences.periodAmount = newValue
            }
        }

        var redZone: Double {
            get {
                preferences.redZone
            }
            set {
                preferences.redZone = newValue
            }
        }

        var redZonePercentage: UInt {
            UInt(redZone * 100.0)
        }

        var periodScale: TimeScale {
            get {
                preferences.periodScale
            }
            set {
                preferences.periodScale = newValue
            }
        }

        var notificationsPreferences: Bool {
            get {
                preferences.notifications
            }
            set {
                preferences.notifications = newValue
            }
        }

        var passiveNotifications: Bool {
            get {
                !preferences.activeNotifications
            }
            set {
                preferences.activeNotifications = !newValue
            }
        }

        var achievedHabitsInBadge: Bool {
            get {
                preferences.achievedHabitsInBadge
            }
            set {
                preferences.achievedHabitsInBadge = newValue
            }
        }

        func getAsFile(context: ModelContext) -> HabitListFile? {
            let descriptor = FetchDescriptor<Habit>()
            var habits = [Habit]()

            do {
                habits = try context.fetch(descriptor)
            } catch let e {
                logger().error("Error when fetching habits before converting: \(sen(e))")
                ioError = "settings.export.fail.fetch-\(e.localizedDescription)"
                ioErrorShown = true
                return nil
            }
            
            do {
                return try HabitListFile(values: habits)
            } catch let e {
                logger().error("Error when converting habits to JSON: \(sen(e))")
                ioError = "settings.export.fail.encoding-\(e.localizedDescription)"
                ioErrorShown = true
                return nil
            }
        }

        func loadFromFile(_ url: URL, context: ModelContext, markHabits: Bool) {
            var data = Data()
            var habits = [Habit]()
            do {
                data = try Data(contentsOf: url)
            } catch let e {
                logger().error("Can't load file: \(sen(e))")
                ioError = "settings.import.fail.load-\(e.localizedDescription)"
                ioErrorShown = true
                return
            }
            do {
                habits = try JSONDecoder().decode([Habit].self, from: data)
            } catch let e {
                logger().error("Can't decode habits: \(sen(e))")
                ioError = "settings.import.fail.decode-\(e.localizedDescription)"
                ioErrorShown = true
                return
            }
                
            var illegalValues = 0

            for habit in habits {
                if !Habit.testValues(limit: habit.limit, goal: habit.goal) {
                    illegalValues += 1
                }
                if markHabits {
                    habit.name += " (Imported)"
                }
                context.insert(habit)
            }

            do {
                try context.save()
            } catch let e {
                logger().error("Can't store habits: \(sen(e))")
                ioError = "settings.import.fail.store-\(e.localizedDescription)"
                ioErrorShown = true
                return
            }

            logger().info("\(habits.count) habits have been imported successfully - illegal values: \(illegalValues)")
            
            if illegalValues == 0 {
                ioError = "settings.import.success-\(habits.count)"
            } else {
                ioError = "settings.import.success-\(habits.count)-\(illegalValues)"
            }
            ioErrorShown = true
        }
    }

    struct HabitListFile: FileDocument {
        static var readableContentTypes = [UTType.json]
        let data: Data

        init(values: [Habit]) throws {
            data = try JSONEncoder().encode(values)
        }

        init(configuration: ReadConfiguration) throws {
            if let data = configuration.file.regularFileContents {
                self.data = data
            } else {
                data = Data()
            }
        }

        func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
            return FileWrapper(regularFileWithContents: data)
        }
    }
}
