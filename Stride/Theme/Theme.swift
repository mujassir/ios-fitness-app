import SwiftUI

enum Palette {
    /// Emerald in light mode, bright green in dark mode.
    static let accent = Color("AccentColor")
    /// Text and icons on top of `accent`: white on the emerald, black on the
    /// bright green, which is too light for white text.
    static let onAccent = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? .black : .white })
    static let walk = Color("WalkColor")
    static let jog = Color("JogColor")
    static let run = Color("RunColor")
    static let steps = Color.cyan
    static let energy = Color.purple
    static let sleep = Color.indigo
    static let race = Color.pink
    static let ringTrack = Color.primary.opacity(0.08)
}

enum Formatters {
    /// Numbers follow the person's locale: digits (Western or Arabic-Indic,
    /// as set on the iPhone) and separators. Units come from the string
    /// catalog so they can be translated.
    private static func number(_ value: Double, fractionDigits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)).grouping(.automatic))
    }

    static func duration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let duration = Duration.seconds(total)
        if total >= 3600 {
            return duration.formatted(.time(pattern: .hourMinuteSecond))
        }
        return duration.formatted(.time(pattern: .minuteSecond))
    }

    static func distanceValue(_ meters: Double, metric: Bool) -> String {
        if metric {
            if meters < 1000 {
                return number(meters, fractionDigits: 0)
            }
            return number(meters / 1000, fractionDigits: 2)
        }
        let miles = meters / 1609.344
        if miles < 0.1 {
            return number(meters * 3.28084, fractionDigits: 0)
        }
        return number(miles, fractionDigits: 2)
    }

    static func distanceUnit(_ meters: Double, metric: Bool) -> String {
        if metric {
            return meters < 1000 ? String(localized: "m", comment: "Unit: metres") : String(localized: "km", comment: "Unit: kilometres")
        }
        let miles = meters / 1609.344
        return miles < 0.1 ? String(localized: "ft", comment: "Unit: feet") : String(localized: "mi", comment: "Unit: miles")
    }

    static func distance(_ meters: Double, metric: Bool) -> String {
        let value = distanceValue(meters, metric: metric)
        let unit = distanceUnit(meters, metric: metric)
        return String(localized: "\(value) \(unit)", comment: "A value and its unit, e.g. 3.20 km")
    }

    static func bodyWeight(_ kilograms: Double, metric: Bool) -> String {
        metric
            ? String(localized: "\(Int(kilograms.rounded())) kg")
            : String(localized: "\(Int((kilograms * 2.20462).rounded())) lb")
    }

    static func stepLength(_ meters: Double, metric: Bool) -> String {
        metric
            ? String(localized: "\(Int((meters * 100).rounded())) cm")
            : String(localized: "\(Int((meters / 0.0254).rounded())) in")
    }

    /// A planned distance, without the decimals of a measured one ("30 km").
    static func plannedDistance(_ meters: Double, metric: Bool) -> String {
        let value = (meters / (metric ? 1000 : 1609.344)).formatted(.number.precision(.fractionLength(0...1)))
        let unit = metric ? String(localized: "km", comment: "Unit: kilometres") : String(localized: "mi", comment: "Unit: miles")
        return String(localized: "\(value) \(unit)", comment: "A value and its unit, e.g. 3.20 km")
    }

    static func pace(secondsPerMeter: Double?, metric: Bool) -> String {
        let value = paceValue(secondsPerMeter: secondsPerMeter, metric: metric)
        guard value != "—" else { return value }
        let unit = paceUnit(metric: metric)
        return String(localized: "\(value) \(unit)", comment: "A value and its unit, e.g. 3.20 km")
    }

    static func paceUnit(metric: Bool) -> String {
        metric ? String(localized: "/km", comment: "Pace unit: per kilometre") : String(localized: "/mi", comment: "Pace unit: per mile")
    }

    static func steps(_ count: Int) -> String {
        count.formatted()
    }

    static func calories(_ value: Double) -> String {
        number(max(0, value), fractionDigits: 0)
    }

    /// Sleep time as hours and minutes, e.g. "7h 32m" ("٧س ٣٢د" in Arabic).
    static func sleepDuration(_ interval: TimeInterval) -> String {
        let minutes = max(0, Int((interval / 60).rounded()))
        return Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow, zeroValueUnits: .hide))
            .ifEmpty("0m")
    }

    /// A clock time such as "10:45 PM".
    static func clock(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    static var energyUnit: String { String(localized: "kcal", comment: "Unit: kilocalories") }

    static func weekday(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }

    static func speed(_ kmh: Double?, metric: Bool) -> String {
        let value = speedValue(kmh, metric: metric)
        guard value != "—" else { return value }
        let unit = speedUnit(metric: metric)
        return String(localized: "\(value) \(unit)", comment: "A value and its unit, e.g. 3.20 km")
    }

    /// Speed number without its unit, for cards that show the unit once.
    static func speedValue(_ kmh: Double?, metric: Bool) -> String {
        guard let kmh, kmh.isFinite, kmh > 0 else { return "—" }
        return number(metric ? kmh : kmh * 0.621371, fractionDigits: 1)
    }

    /// Pace (m:ss) without its unit.
    static func paceValue(secondsPerMeter: Double?, metric: Bool) -> String {
        guard let secondsPerMeter, secondsPerMeter.isFinite, secondsPerMeter > 0 else {
            return "—"
        }
        let seconds = metric ? secondsPerMeter * 1000 : secondsPerMeter * 1609.344
        guard seconds.isFinite, seconds > 0, seconds < 3600 else { return "—" }
        return Duration.seconds(Int(seconds.rounded())).formatted(.time(pattern: .minuteSecond))
    }

    /// Steps per minute without its unit.
    static func tempoValue(_ stepsPerMinute: Double?) -> String {
        guard let stepsPerMinute, stepsPerMinute.isFinite, stepsPerMinute > 0 else { return "—" }
        return number(stepsPerMinute, fractionDigits: 0)
    }

    static func speedUnit(metric: Bool) -> String {
        metric ? String(localized: "km/h", comment: "Unit: kilometres per hour") : String(localized: "mph", comment: "Unit: miles per hour")
    }

    static var tempoUnit: String { String(localized: "spm", comment: "Unit: steps per minute") }

    static func tempo(_ stepsPerMinute: Double?) -> String {
        let value = tempoValue(stepsPerMinute)
        guard value != "—" else { return value }
        let unit = tempoUnit
        return String(localized: "\(value) \(unit)", comment: "A value and its unit, e.g. 3.20 km")
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        isEmpty ? fallback : self
    }
}

extension View {
    /// Alert and confirmation-dialog buttons take the tint of the view they
    /// are attached to, so they'd be the green accent. Put `.tint(Palette.accent)`
    /// just before `.alert` (keeping the view green) and this just after it,
    /// so the buttons use the text colour: black in light mode, white in dark.
    func neutralAlertTint() -> some View {
        tint(.primary)
    }
}
