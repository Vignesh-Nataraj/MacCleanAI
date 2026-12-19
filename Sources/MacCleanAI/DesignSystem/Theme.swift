import SwiftUI

enum Theme {
    static let canvasTop = Color(hex: 0x13111C)
    static let canvasBottom = Color(hex: 0x1B1728)
    static let card = Color.white.opacity(0.06)
    static let border = Color.white.opacity(0.12)
    static let muted = Color(hex: 0xA8A4B6)
    static let text = Color(hex: 0xF8F7FB)

    static let smartCare: [Color] = [.init(hex: 0xFF4D94), .init(hex: 0xA855F7), .init(hex: 0x3B82F6)]
    static let cleanup: [Color] = [.init(hex: 0x38BDF8), .init(hex: 0x2563EB)]
    static let protection: [Color] = [.init(hex: 0x34D399), .init(hex: 0x059669)]
    static let performance: [Color] = [.init(hex: 0xFBBF24), .init(hex: 0xEA580C)]
    static let applications: [Color] = [.init(hex: 0xC084FC), .init(hex: 0x7C3AED)]
    static let clutter: [Color] = [.init(hex: 0xFB7185), .init(hex: 0xE11D48)]
    static let assistant: [Color] = [.init(hex: 0x2DD4BF), .init(hex: 0x8B5CF6)]
    static let homebrew: [Color] = [.init(hex: 0xA8D98A), .init(hex: 0x4F8A3C)]
}

extension Color {
    init(hex: UInt, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

enum AppSection: String, CaseIterable, Identifiable {
    case smartCare = "Smart Care"
    case cleanup = "Cleanup"
    case protection = "Protection"
    case performance = "Performance"
    case applications = "Applications"
    case homebrew = "Homebrew"
    case clutter = "My Clutter"
    case copilot = "AI Copilot"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .smartCare: "sparkles"
        case .cleanup: "wind"
        case .protection: "shield.lefthalf.filled"
        case .performance: "gauge.with.dots.needle.67percent"
        case .applications: "square.stack.3d.up.fill"
        case .homebrew: "shippingbox.fill"
        case .clutter: "doc.text.magnifyingglass"
        case .copilot: "sparkle"
        }
    }
    var colors: [Color] {
        switch self {
        case .smartCare: Theme.smartCare
        case .cleanup: Theme.cleanup
        case .protection: Theme.protection
        case .performance: Theme.performance
        case .applications: Theme.applications
        case .homebrew: Theme.homebrew
        case .clutter: Theme.clutter
        case .copilot: Theme.assistant
        }
    }
}
