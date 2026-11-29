// Part of MacsyZones; licensed under GPL-3.0. See LICENSE.
import Foundation

// Persist the native app-domain preference, but explicitly resolve language
// resources instead of relying on the system's cached Bundle.main choice.
enum AppLanguage: Hashable {
    case system
    case english
    case simplifiedChinese

    static let preferenceKey = "AppleLanguages"

    // One immutable language per process; the picker applies on next launch.
    static let active = current()
    static let resourceBundle = active.bundle(in: .main)

    func bundle(in applicationBundle: Bundle) -> Bundle {
        let code: String
        switch self {
        case .system: return applicationBundle
        case .english: code = "en"
        case .simplifiedChinese: code = "zh-Hans"
        }
        guard let url = applicationBundle.url(forResource: code, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return applicationBundle }
        return bundle
    }

    static func localized(_ key: String, comment: String = "") -> String {
        resourceBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    static func formatted(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: localized(key), arguments: arguments)
    }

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
