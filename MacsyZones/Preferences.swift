//
// MacsyZones, macOS system utility for managing windows on your Mac.
// 
// https://macsyzones.com
// 
// Copyright © 2024, Oğuzhan Eroğlu <meowingcate@gmail.com> (https://meowingcat.io)
// 
// This file is part of MacsyZones.
// Licensed under GNU General Public License v3.0
// See LICENSE file.
//

import Foundation
import Cocoa

struct ScreenSpacePair: Hashable, Codable {
    let screen: Int
    let space: Int
    // Old index-based keys remain stored but cannot establish display identity.
    var displayUUID: String? = nil
}

class SpaceLayoutPreferences: UserData {
    var spaces: [ScreenSpacePair: String] = [:]
    static let defaultConfigFileName = "SpaceLayoutPreferences.json"

    override init(name: String = "SpaceLayoutPreferences", data: String = "{}", fileName: String = SpaceLayoutPreferences.defaultConfigFileName) {
        super.init(name: name, data: data, fileName: fileName)
    }

    func set(screenNumber: Int, spaceNumber: Int, layoutName: String) {
        lastSaveError = nil
        let previous = spaces
        let previousData = data
        guard updateReference(screenNumber: screenNumber, spaceNumber: spaceNumber, layoutName: layoutName) else {
            lastSaveError = CocoaError(.fileWriteUnknown)
            return
        }
        save()
        if lastSaveError != nil { spaces = previous; data = previousData }
    }

    @discardableResult
    private func updateReference(screenNumber: Int, spaceNumber: Int, layoutName: String) -> Bool {
        guard let uuid = displayUUID(for: screenNumber) else { return false }
        let matching = spaces.keys.filter { $0.displayUUID == uuid && $0.space == spaceNumber }
        for key in matching { spaces.removeValue(forKey: key) }
        spaces[ScreenSpacePair(screen: screenNumber, space: spaceNumber, displayUUID: uuid)] = layoutName
        return true
    }

    func get(screenNumber: Int, spaceNumber: Int) -> String? {
        guard let uuid = displayUUID(for: screenNumber) else { return nil }
        let matches = spaces.filter { $0.key.displayUUID == uuid && $0.key.space == spaceNumber }
        guard matches.count == 1, let name = matches.first?.value,
              userLayouts.layouts[name] != nil else { return nil }
        return name
    }

    func reconciledReferences(oldName: String, renamedTo: String? = nil,
                              currentReplacement: String) -> [ScreenSpacePair: String] {
        var snapshot = spaces
        for key in spaces.keys where spaces[key] == oldName {
            snapshot[key] = renamedTo
        }
        if let (screen, space) = Self.getCurrentScreenAndSpace(), let uuid = displayUUID(for: screen) {
            for key in snapshot.keys.filter({ $0.displayUUID == uuid && $0.space == space }) {
                snapshot.removeValue(forKey: key)
            }
            snapshot[ScreenSpacePair(screen: screen, space: space, displayUUID: uuid)] = currentReplacement
        }
        return snapshot
    }

    func setCurrent(layoutName: String) {
        guard let (screenNumber, spaceNumber) = SpaceLayoutPreferences.getCurrentScreenAndSpace() else {
            lastSaveError = CocoaError(.fileWriteUnknown)
            debugLog("Unable to get the current screen and space")
            return
        }

        set(screenNumber: screenNumber, spaceNumber: spaceNumber, layoutName: layoutName)
    }

    func getCurrent() -> String? {
        guard let (screenNumber, spaceNumber) = SpaceLayoutPreferences.getCurrentScreenAndSpace() else {
            debugLog("Unable to get the current screen and space")
            return nil
        }

        debugLog("Getting layout for screen \(screenNumber) and space \(spaceNumber)")

        return get(screenNumber: screenNumber, spaceNumber: spaceNumber)
    }

    static func getCurrentScreenAndSpace() -> (Int, Int)? {
        guard let focusedScreen = getFocusedScreen() else { return nil }

        let screenIndex = getScreenNumber(screen: focusedScreen)

        guard let screenIndex else { return nil }
        guard let spaceNumber = getSpaceNumber(on: focusedScreen) else { return nil }

        debugLog("getCurrentScreenAndSpace(): screenIndex: \(screenIndex), spaceNumber: \(spaceNumber)")

        return (screenIndex, spaceNumber)
    }

    static func getCurrentSpaceNumber() -> Int? {
        guard let screen = getFocusedScreen() else { return nil }
        return getSpaceNumber(on: screen)
    }

    static func getSpaceNumber(on screen: NSScreen) -> Int? {
        getSpaceContext(on: screen)?.number
    }

    static func getSpaceContext(on screen: NSScreen) -> (number: Int, id: UInt64)? {
        let connection = CGSMainConnectionID()
        guard let managed = CGSCopyManagedDisplaySpaces(connection)?.takeRetainedValue() as? [[String: Any]] else { return nil }
        if !NSScreen.screensHaveSeparateSpaces {
            let activeID = CGSGetActiveSpace(connection)
            for display in managed {
                if let spaces = display["Spaces"] as? [[String: Any]],
                   let index = spaces.firstIndex(where: { ($0["ManagedSpaceID"] as? UInt64) == activeID }) {
                    return (index + 1, activeID)
                }
            }
            return nil
        }
        guard let number = getScreenNumber(screen: screen), let uuid = displayUUID(for: number) else { return nil }
        let candidates = managed.filter { display in
            guard let identifier = display["Display Identifier"] as? String else { return false }
            return identifier.caseInsensitiveCompare(uuid) == .orderedSame
                || (identifier == "Main" && UInt32(exactly: number) == CGMainDisplayID())
        }
        guard candidates.count == 1, let display = candidates.first,
              let current = display["Current Space"] as? [String: Any],
              let activeID = current["ManagedSpaceID"] as? UInt64,
              let spaces = display["Spaces"] as? [[String: Any]],
              let index = spaces.firstIndex(where: { ($0["ManagedSpaceID"] as? UInt64) == activeID }) else { return nil }
        return (index + 1, activeID)
    }

    override func save() {
        lastSaveError = nil
        do {
            let jsonData = try JSONEncoder().encode(spaces)
            let jsonString = String(data: jsonData, encoding: .utf8) ?? "{}"
            data = jsonString
            super.save()
        } catch {
            lastSaveError = error
            debugLog("Error saving SpaceLayoutPreferences: \(error)")
        }
    }

    override func load() {
        super.load()
        do {
            if let jsonData = data.data(using: .utf8) {
                spaces = try JSONDecoder().decode([ScreenSpacePair: String].self, from: jsonData)
                debugLog("Preferences loaded successfully.")
            }
        } catch {
            debugLog("Error loading SpaceLayoutPreferences: \(error)")
        }
    }
    
    func switchToCurrent() {
        guard appSettings.selectPerDesktopLayout else { return }
        if let layoutName = self.getCurrent() {
            userLayouts.currentLayoutName = layoutName
            
            for (_, layout) in userLayouts.layouts {
                layout.hideAllWindows()
            }

            stopEditing()
            
            debugLog("Switched to layout: \(userLayouts.currentLayoutName) for current space")
        }
    }
    
    func startObserving() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main,
            using: { notification in
                cancelLinkedResize()
                invalidatePendingSnapsForSpaceChange()
                stopEditing()
                setIsFitting(false)
                userLayouts.hideAllSectionWindows()
                if #available(macOS 12.0, *) { quickSnapper.close() }
                
                if !appSettings.selectPerDesktopLayout { return }
                
                self.switchToCurrent()
            }
        )
        
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main,
            using: { _ in
                cancelLinkedResize()
                invalidateAssignmentsForScreenChange()
                stopEditing()
                setIsFitting(false)
                userLayouts.hideAllSectionWindows()
                if #available(macOS 12.0, *) { quickSnapper.close() }
                if !appSettings.selectPerDesktopLayout { return }
                
                if let layoutName = self.getCurrent() {
                    userLayouts.currentLayoutName = layoutName
                    
                    for (_, layout) in userLayouts.layouts {
                        layout.hideAllWindows()
                    }
                }
            }
        )
    }
}
