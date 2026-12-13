import Foundation
import OSLog

public extension Date {
    var dc: DateComponents {
        Calendar.current.dateComponents([.year, .month, .day], from: self)
    }
}

extension DateComponents: @retroactive Comparable {
    /// Cleans the date components to be used in the date components dict
    public var cleaned: DateComponents {
        DateComponents(year: year, month: month, day: day)
    }

    public static func < (lhs: DateComponents, rhs: DateComponents) -> Bool {
        if let distance = lhs.daysSince(rhs), distance < 0 {
            return true
        } else {
            return false
        }
    }

    public func daysSince(_ other: DateComponents) -> Int? {
        let result = Calendar.current.dateComponents([.day], from: other, to: self).day

        if result == nil {
            logger("Util").error("Can't calculate days between \(other) and \(self)!")
        }

        return result
    }

    public func addingDays(_ number: Int) -> DateComponents? {
        guard let date = asDate else { return .none }
        let result = Calendar.current.date(byAdding: .day, value: number, to: date)?.dc

        if result == nil {
            logger("Util").error("Can't add \(number) days to \(self)!")
        }

        return result
    }

    func daysInMonth() -> Int {
        guard let date = asDate else { return 30 }
        return Calendar.current.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    func daysInYear() -> Int {
        guard let date = asDate else { return 365 }
        return Calendar.current.range(of: .day, in: .year, for: date)?.count ?? 365
    }

    public var asDate: Date? {
        let result = Calendar.current.date(from: self)

        if result == nil {
            logger("Util").error("Can't convert \(self) to Date!")
        }

        return result
    }

    public var invertedTime: DateComponents {
        DateComponents(hour: hour.inverted(), minute: minute.inverted())
    }

    public var time: DateComponents {
        DateComponents(hour: hour, minute: minute)
    }

    public static var now: DateComponents {
        Date.now.dc
    }

    func cleanEq(_ other: DateComponents) -> Bool {
        cleaned == other.cleaned
    }
}

public extension FixedWidthInteger {
    func addWithoutOverflow(_ other: Self) -> Self {
        let result = addingReportingOverflow(other)

        if result.overflow {
            return self
        } else {
            return result.partialValue
        }
    }

    func subWithoutOverflow(_ other: Self) -> Self {
        let result = subtractingReportingOverflow(other)

        if result.overflow {
            return self
        } else {
            return result.partialValue
        }
    }

    func addSat(_ other: Self) -> Self {
        let result = addingReportingOverflow(other)

        if result.overflow {
            if other > 0 {
                return Self.max
            } else {
                return Self.min
            }
        } else {
            return result.partialValue
        }
    }

    mutating func addSatInt(_ other: Self) {
        self = addSat(other)
    }

    func subSat(_ other: Self) -> Self {
        let result = subtractingReportingOverflow(other)

        if result.overflow {
            if other > 0 {
                return Self.min
            } else {
                return Self.max
            }
        } else {
            return result.partialValue
        }
    }

    mutating func subSatInt(_ other: Self) {
        self = subSat(other)
    }

    func mulSat(_ other: Self) -> Self {
        let result = multipliedReportingOverflow(by: other)

        if result.overflow {
            if (other > 0) == (self > 0) {
                return Self.max
            } else {
                return Self.min
            }
        } else {
            return result.partialValue
        }
    }

    mutating func mulSatInt(_ other: Self) {
        self = mulSat(other)
    }

    static func clamped(_ input: Double) -> Self {
        guard input.isFinite else {
            if input > 0 {
                return .max
            } else {
                return .min
            }
        }
        guard input < Double(.max) else { return .max }
        guard input > Double(.min) else { return .min }
        return Self(input)
    }
}

extension Int? {
    func inverted() -> Int? {
        guard let self else { return nil }

        return -self
    }
}

func logger(_ category: String = "Habit") -> Logger {
    Logger(subsystem: "de.pschuetz.ConfidentAttempt", category: category)
}

public struct SensitiveString: CustomStringConvertible {
    fileprivate var value: any CustomStringConvertible

    public var description: String {
#if DEBUG
        value.description
#else
        "*Sensitive Information*"
#endif
    }
}

public func sen(_ str: any CustomStringConvertible) -> some CustomStringConvertible {
    SensitiveString(value: str)
}

public func sen(_ err: any Error) -> some CustomStringConvertible {
    sen(err as CustomStringConvertible)
}
