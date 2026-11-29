// Part of MacsyZones; licensed under GPL-3.0. See LICENSE.
import Foundation

// Use the native per-application AppleLanguages preference so SwiftUI,
// AppKit and NSLocalizedString all select the same bundle language on launch.
enum AppLanguage: Hashable {
    case system
    case english
    case simplifiedChinese

    static let preferenceKey = "AppleLanguages"

    static func current(defaults: UserDefaults = .standard,
                        domain: String = Bundle.main.bundleIdentifier ?? "MeowingCat.MacsyZones") -> Self {
        // Do not read the inherited system domain as an explicit app override.
        let languages = defaults.persistentDomain(forName: domain)?[preferenceKey] as? [String]
        guard let language = languages?.first?.lowercased().replacingOccurrences(of: "_", with: "-") else {
            return .system
        }
        if language == "en" || language.hasPrefix("en-") { return .english }
        if language == "zh-hans" || language.hasPrefix("zh-hans-")
            || language == "zh-cn" || language == "zh-sg" { return .simplifiedChinese }
        return .system
    }

    func save(defaults: UserDefaults = .standard) {
        switch self {
        case .system:
            defaults.removeObject(forKey: Self.preferenceKey)
        case .english:
            defaults.set(["en"], forKey: Self.preferenceKey)
        case .simplifiedChinese:
            defaults.set(["zh-Hans"], forKey: Self.preferenceKey)
        }
    }
}
