import Foundation
func check(_ value: Bool, _ message: String) { precondition(value, message) }
enum InjectedFailure: Error { case write }
func exerciseJournal() throws {
    let fm = FileManager.default
    let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    let layout = dir.appendingPathComponent(LayoutPreferenceJournal.layoutsName)
    let prefs = dir.appendingPathComponent(LayoutPreferenceJournal.preferencesName)
    let intent = dir.appendingPathComponent(LayoutPreferenceJournal.fileName)
    func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }
    try LayoutPreferenceJournal.atomicWrite(Data("old layouts".utf8), to: layout)
    try LayoutPreferenceJournal.atomicWrite(Data("old prefs".utf8), to: prefs)
    let next = LayoutPreferenceJournal(layouts: "new layouts", preferences: "new prefs")
    do {
        _ = try next.commit(in: dir) { data, url in
            if url == intent { throw InjectedFailure.write }
            try LayoutPreferenceJournal.atomicWrite(data, to: url)
        }
        preconditionFailure("intent write must fail")
    } catch InjectedFailure.write {}
    check(try read(layout) == "old layouts" && read(prefs) == "old prefs", "pre-intent failure preserves files")
    check(try LayoutPreferenceJournal.pending(in: dir) == nil, "no intent after failure")
    let deferred = try next.commit(in: dir) { data, url in
        if url == prefs { throw InjectedFailure.write }
        try LayoutPreferenceJournal.atomicWrite(data, to: url)
    }
    check(deferred != nil, "post-intent failure is deferred")
    check(try read(layout) == "new layouts" && read(prefs) == "old prefs", "partial materialization fixture")
    let pending = try LayoutPreferenceJournal.pending(in: dir)
    check(pending?.payload(for: LayoutPreferenceJournal.layoutsName) == "new layouts", "layout logical view")
    check(pending?.payload(for: LayoutPreferenceJournal.preferencesName) == "new prefs", "preference logical view")
    let later = LayoutPreferenceJournal(layouts: "later layouts", preferences: "later prefs")
    do {
        _ = try later.commit(in: dir) { data, url in
            if url == prefs { throw InjectedFailure.write }
            try LayoutPreferenceJournal.atomicWrite(data, to: url)
        }
        preconditionFailure("unrecovered intent must block new commit")
    } catch InjectedFailure.write {}
    check(try LayoutPreferenceJournal.pending(in: dir)?.layouts == "new layouts", "original intent preserved")
    try LayoutPreferenceJournal.recover(in: dir)
    try LayoutPreferenceJournal.recover(in: dir)
    check(try read(layout) == "new layouts" && read(prefs) == "new prefs", "idempotent recovery")
    check(!fm.fileExists(atPath: intent.path), "intent removed after success")
    check(try later.commit(in: dir) == nil, "normal commit")
    check(try read(layout) == "later layouts" && read(prefs) == "later prefs", "normal snapshot")
    try Data("corrupt".utf8).write(to: intent, options: .atomic)
    do {
        _ = try next.commit(in: dir)
        preconditionFailure("corrupt journal must block writes")
    } catch is DecodingError {}
    check(try read(layout) == "later layouts" && read(prefs) == "later prefs", "corrupt intent preserves both files")
    print("PASS: 12 journal checks; pre-intent failure, partial materialization, replay, blocked overwrite and corrupt intent")
}
try exerciseJournal()
