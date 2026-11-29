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

if CommandLine.arguments.count > 1 {
    let applicationPath = CommandLine.arguments[1]
    guard let applicationBundle = Bundle(path: applicationPath) else {
        fatalError("Unable to load built application bundle")
    }
    let chinese = AppLanguage.simplifiedChinese.bundle(in: applicationBundle)
    let english = AppLanguage.english.bundle(in: applicationBundle)
    precondition(chinese.bundleURL.lastPathComponent == "zh-Hans.lproj")
    precondition(english.bundleURL.lastPathComponent == "en.lproj")
    let cases = [
        ("Language", "语言", "Language"),
        ("Layouts", "布局", "Layouts"),
        ("New Zone", "新建分区", "New Zone"),
        ("Nothing to snap", "没有可吸附的窗口", "Nothing to snap"),
        ("Left Half", "左半屏", "Left Half"),
        ("onboarding.welcome.title", "欢迎使用 MacsyZones", "Welcome to MacsyZones"),
        ("Accessibility Permissions Required", "需要辅助功能权限", "Accessibility Permissions Required")
    ]
    for (key, zh, en) in cases {
        precondition(chinese.localizedString(forKey: key, value: nil, table: nil) == zh, "Chinese lookup: " + key)
        precondition(english.localizedString(forKey: key, value: nil, table: nil) == en, "English lookup: " + key)
    }
    for key in ["help.layouts", "help.snap", "help.quick", "help.resize", "help.desktop", "onboarding.quick.description"] {
        let zh = chinese.localizedString(forKey: key, value: nil, table: nil)
        let en = english.localizedString(forKey: key, value: nil, table: nil)
        precondition(zh != key && en != key && zh != en, "Help lookup: " + key)
    }
    precondition(AppLanguage.system.bundle(in: applicationBundle) == applicationBundle)
    print("PASS: actual built bundle Chinese/English UI and help resource lookup")
}
