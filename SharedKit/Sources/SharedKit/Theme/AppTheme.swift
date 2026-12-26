import SwiftUI
import Combine

public enum AppTheme: String, CaseIterable, Sendable {
    case light
    case dark
    case system

    public var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

@MainActor
public final class ThemeManager: ObservableObject {
    public static let shared = ThemeManager()

    private static let storageKey = "faceaiid.theme"

    @Published public var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: Self.storageKey) }
    }

    private init() {
        if let stored = UserDefaults.standard.string(forKey: Self.storageKey),
           let theme = AppTheme(rawValue: stored) {
            self.theme = theme
        } else {
            self.theme = .system
        }
    }
}

/// The colours of both apps, the same as the web's (globals.css).
enum Palette {
    static let background = adaptive(light: 0xF5F4F2, dark: 0x0A0908)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x181513)
    static let surfaceMuted = adaptive(light: 0xEBE9E5, dark: 0x24201D)
    static let foreground = adaptive(light: 0x16130F, dark: 0xF7F4F0)
    static let foregroundMuted = adaptive(light: 0x625C54, dark: 0xAAA39B)
    static let border = adaptive(light: 0xDCD9D3, dark: 0x2E2A26)
    static let accent = adaptive(light: 0xFF7A1A, dark: 0xFF7A1A)
    /// The accent is too light to read as text on the light background.
    static let accentText = adaptive(light: 0xB3400F, dark: 0xFF9A4D)
    /// Text on the accent.
    static let ink = adaptive(light: 0x16100A, dark: 0x16100A)
    /// The stage is a viewfinder: dark in both themes.
    static let stage = adaptive(light: 0x100E0C, dark: 0x141210)

    #if os(iOS)
    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(components(dark)) : UIColor(components(light)) })
    }
    #else
    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) {
            $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(components(dark)) : NSColor(components(light))
        })
    }
    #endif

    private static func components(_ hex: UInt32) -> Color {
        Color(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
