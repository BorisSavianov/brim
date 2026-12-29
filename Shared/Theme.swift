import SwiftUI
import BrimCore

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

struct Theme {
    let background, ink, track, soft: Color

    static func of(_ scheme: ColorScheme) -> Theme {
        scheme == .dark
            ? Theme(background: Color(hex: 0x0E101C), ink: Color(hex: 0xEEF0FA),
                    track: Color(hex: 0x1B1E32), soft: Color(hex: 0x9A9FBD))
            : Theme(background: Color(hex: 0xF3F4F8), ink: Color(hex: 0x171A2B),
                    track: Color(hex: 0xE5E8F2), soft: Color(hex: 0x646A85))
    }
}

enum Measure {
    case calories, protein

    var colors: [Color] {
        switch self {
        case .calories: [Color(hex: 0xFA6B52), Color(hex: 0xE93A6E)]
        case .protein: [Color(hex: 0x568BFF), Color(hex: 0x5A41DB)]
        }
    }

    static let overColors = [Color(hex: 0xC8203F), Color(hex: 0x7E0F35)]

    func value(_ totals: Totals) -> Int { self == .calories ? totals.kcal : totals.protein }
    func goal(_ goal: Goal) -> Int { self == .calories ? goal.kcal : goal.protein }
    var unit: String { self == .calories ? "kcal" : "g protein" }
    var goalLabel: String { self == .calories ? "limit" : "goal" }

    func status(value: Int, goal: Int) -> String {
        switch self {
        case .calories: value > goal ? "\(value - goal) over" : "\(goal - value) left"
        case .protein: value >= goal ? "goal reached" : "\(goal - value) to go"
        }
    }

    func gradient(value: Int, goal: Int) -> LinearGradient {
        LinearGradient(colors: self == .calories && value > goal ? Self.overColors : colors,
                       startPoint: .top, endPoint: .bottom)
    }

    /// Share of the tank that is filled; the goal line sits at 0.8 so there is room to overflow.
    static func level(value: Int, goal: Int) -> CGFloat {
        min(0.97, CGFloat(value) / CGFloat(max(goal, 1)) * 0.8)
    }
}

struct Liquid: Shape {
    var level: CGFloat
    var phase: CGFloat = 0
    var amplitude: CGFloat = 4
    var tilt: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard level > 0.001, rect.width > 0 else { return path }
        let surface = rect.maxY - rect.height * level
        let height = min(amplitude, rect.width * 0.06, rect.height * level / 2)
        let lean = min(1, rect.width / 100) * tilt
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        for x in Array(stride(from: 0, to: rect.width, by: 3)) + [rect.width] {
            let u = x / rect.width
            let y = surface + sin(u * .pi * 2 + phase) * height + (u - 0.5) * lean
            path.addLine(to: CGPoint(x: rect.minX + x, y: y))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
