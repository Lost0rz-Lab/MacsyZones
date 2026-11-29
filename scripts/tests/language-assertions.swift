// Run with the production AppLanguage.swift in the same Swift script.
let domain = "MacsyZones.language-test." + UUID().uuidString
let defaults = UserDefaults(suiteName: domain)!
defer { defaults.removePersistentDomain(forName: domain) }
defaults.removePersistentDomain(forName: domain)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .system)
defaults.set("preserved", forKey: "Unrelated")
AppLanguage.simplifiedChinese.save(defaults: defaults)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .simplifiedChinese)
precondition(defaults.persistentDomain(forName: domain)?[AppLanguage.preferenceKey] as? [String] == ["zh-Hans"])
AppLanguage.english.save(defaults: defaults)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .english)
precondition(defaults.persistentDomain(forName: domain)?[AppLanguage.preferenceKey] as? [String] == ["en"])
AppLanguage.system.save(defaults: defaults)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .system)
precondition(defaults.persistentDomain(forName: domain)?[AppLanguage.preferenceKey] == nil)
precondition(defaults.string(forKey: "Unrelated") == "preserved")
defaults.set(["en-GB"], forKey: AppLanguage.preferenceKey)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .english)
defaults.set(["zh_Hans_CN"], forKey: AppLanguage.preferenceKey)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .simplifiedChinese)
defaults.set(["fr"], forKey: AppLanguage.preferenceKey)
precondition(AppLanguage.current(defaults: defaults, domain: domain) == .system)
print("PASS: 11 app language preference assertions")
