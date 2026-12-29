import Foundation

/// Sunrise and sunset (NOAA approximation), so dark mode follows the sky without location access.
public enum Sun {
    public static let sofia = (latitude: 42.70, longitude: 23.32)

    public static func times(on date: Date, latitude: Double = sofia.latitude,
                             longitude: Double = sofia.longitude) -> (rise: Date, set: Date) {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let n = Double(utc.ordinality(of: .day, in: .year, for: date)!)
        let g = 2 * Double.pi / 365 * (n - 1)
        let equation = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g)
            - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let declination = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g)
            + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let lat = latitude * .pi / 180
        let cosine = cos(90.833 * .pi / 180) / (cos(lat) * cos(declination)) - tan(lat) * tan(declination)
        let hourAngle = acos(min(1, max(-1, cosine))) * 180 / .pi
        let start = utc.startOfDay(for: date)
        return (start.addingTimeInterval((720 - 4 * (longitude + hourAngle) - equation) * 60),
                start.addingTimeInterval((720 - 4 * (longitude - hourAngle) - equation) * 60))
    }

    public static func isDark(_ date: Date) -> Bool {
        let t = times(on: date)
        return date < t.rise || date >= t.set
    }

    public static func nextChange(after date: Date) -> Date {
        let today = times(on: date)
        if date < today.rise { return today.rise }
        if date < today.set { return today.set }
        return times(on: date.addingTimeInterval(86_400)).rise
    }
}
