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

import SwiftUI
import ServiceManagement
import Combine

class PopoverState: ObservableObject {
    static let shared = PopoverState()
    @Published var shouldStopListening = false
}

struct ShortcutInputView: View {
    @Binding var shortcut: String
    var isFocused: Binding<Bool> = .constant(false)
    
    @State private var isListening = false
    @State private var flagsMonitor: Any?
    @State private var keyMonitor: Any?
    @State private var currentModifiers: NSEvent.ModifierFlags = []
    @ObservedObject private var popoverState = PopoverState.shared

    var body: some View {
        HStack(spacing: 4) {
            Button(action: {
                toggleListening()
            }) {
                VStack {
                    Text(isListening ? AppLanguage.localized("Listening for shortcut...", comment: "") : shortcut.isEmpty ? AppLanguage.localized("Click to set shortcut", comment: "") : presentingShortcut(shortcut))
                        .padding()
                        .frame(maxWidth: .infinity)
                        .cornerRadius(7)
                }
                .frame(height: 20)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isListening ? Color(NSColor.selectedTextBackgroundColor).opacity(0.2) : Color.gray.opacity(0.1))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isListening ? Color(NSColor.selectedTextBackgroundColor) : Color.gray, lineWidth: 1)
                )
            }
            .buttonStyle(PlainButtonStyle())

            if !shortcut.isEmpty {
                Button(action: {
                    stopListening()
                    shortcut = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                        .font(.system(size: 12))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .onDisappear {
            stopListening()
            isFocused.wrappedValue = false
        }
        .onChange(of: isListening) { newValue in
            isFocused.wrappedValue = newValue
        }
        .onChange(of: popoverState.shouldStopListening) { shouldStop in
            if shouldStop && isListening {
                stopListening()
            }
        }
    }
    
    private func toggleListening() {
        isListening.toggle()
        if isListening {
            startListening()
        } else {
            stopListening()
        }
    }

    private func startListening() {
        isListening = true
        
        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { event in
            self.currentModifiers = event.modifierFlags
            return event
        }
        
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let keyString: String
            switch event.keyCode {
            case 48: keyString = "Tab"
            case 36: keyString = "Return"
            case 51: keyString = "Delete"
            case 53: keyString = "Escape"
            case 123: keyString = "Left"
            case 124: keyString = "Right"
            case 125: keyString = "Down"
            case 126: keyString = "Up"
            case 49: keyString = "Space"
            default:
                keyString = event.charactersIgnoringModifiers?.uppercased() ?? ""
            }
            
            var components = [String]()
            
            if self.currentModifiers.contains(.command) {
                components.append("Command")
            }
            if self.currentModifiers.contains(.option) {
                components.append("Option")
            }
            if self.currentModifiers.contains(.control) {
                components.append("Control")
            }
            if self.currentModifiers.contains(.shift) {
                components.append("Shift")
            }
            
            if !keyString.isEmpty {
                components.append(keyString)
            }
            
            self.shortcut = components.joined(separator: "+")
            self.stopListening()
            return nil
        }
    }

    private func stopListening() {
        if let monitor = flagsMonitor {
            NSEvent.removeMonitor(monitor)
        }
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
        }
        flagsMonitor = nil
        keyMonitor = nil
        currentModifiers = []
        isListening = false
    }

    private func createShortcutString(from event: NSEvent) -> String {
        var components = [String]()

        if event.modifierFlags.contains(.command) {
            components.append("Command")
        }
        if event.modifierFlags.contains(.option) {
            components.append("Option")
        }
        if event.modifierFlags.contains(.control) {
            components.append("Control")
        }
        if event.modifierFlags.contains(.shift) {
            components.append("Shift")
        }

        if let characters = event.charactersIgnoringModifiers {
            components.append(characters.uppercased())
        }

        return components.joined(separator: "+")
    }
}

struct Main: View {
    
    @Binding var page: String
    
    @ObservedObject var settings = appSettings
    
    @ObservedObject var layouts = userLayouts
    
    @State var showAboutDialog = false
    @State var showResetToDefaultsDialog = false
    
    @State var showDialog = false
    @State var showLayoutHelpDialog = false
    @State var showModifierKeyHelpDialog = false
    @State var showSnapKeyHelpDialog = false
    @State var showQuickSnapperHelpDialog = false
    @State var showSnapResizeHelpDialog = false
    @State var showWindowCyclingHelpDialog = false
    @State var showSnapHighlightStrategyHelpDialog = false
    @State var showPerDesktopLayoutsHelpDialog = false
    @State var showLayoutSwitcherHelpDialog = false
    
    func resetDialogs() {
        showDialog = false
        showLayoutHelpDialog = false
        showModifierKeyHelpDialog = false
        showSnapKeyHelpDialog = false
        showQuickSnapperHelpDialog = false
        showSnapResizeHelpDialog = false
        showWindowCyclingHelpDialog = false
        showSnapHighlightStrategyHelpDialog = false
        showPerDesktopLayoutsHelpDialog = false
        showLayoutSwitcherHelpDialog = false
    }
    
    func sensitivityLabel(for threshold: CGFloat) -> String {
        let minSensitivity: CGFloat = 10000
        let maxSensitivty: CGFloat = 100000
        let levels = ["Very High", "High", "Medium", "Low"]
        
        let relative = threshold - minSensitivity
        let level = Int((relative / CGFloat(maxSensitivty - minSensitivity)) * CGFloat(levels.count))
        let index = max(0, min(level, levels.count - 1))
        
        return AppLanguage.localized(levels[index], comment: "Shake sensitivity")
    }
    
    @State private var appLanguage = AppLanguage.current()
    @State private var startAtLogin = false
    
    
    func updateStartAtLoginState() {
        if #available(macOS 13.0, *) {
            let actualState = SMAppService.mainApp.status == .enabled
            
            if startAtLogin != actualState {
                startAtLogin = actualState
                debugLog("Updated start at login state to: \(actualState)")
            }
        }
    }
    
    func toggleRunAtStartup() {
        if #available(macOS 13.0, *) {
            do {
                if startAtLogin {
                    try SMAppService.mainApp.register()
                    debugLog("Successfully registered app to start at login")
                } else {
                    try SMAppService.mainApp.unregister()
                    debugLog("Successfully unregistered app from start at login")
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.updateStartAtLoginState()
                }
                
            } catch {
                debugLog("Failed to toggle run at startup: \(error)")
                DispatchQueue.main.async {
                    self.updateStartAtLoginState()
                }
            }
        }
    }
    
    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            HStack(alignment: .center, spacing: 5) {
                Text("MacsyZones").font(.headline)
                Button(action: {
                    resetDialogs()
                    showDialog = true
                    showAboutDialog = true
                }) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14))
                        .imageScale(.small)
                        .contentShape(Circle())
                }
                .contentShape(Circle())
                .buttonStyle(BorderlessButtonStyle())
                .modifier {
                    if #available(macOS 14.0, *) {
                        $0.focusEffectDisabled(true)
                    } else { $0 }
                }
            }
            .padding(.bottom, 10)

            VStack(alignment: .leading, spacing: 3) {
                Picker(AppLanguage.localized("Language"), selection: Binding(
                    get: { appLanguage },
                    set: { language in
                        guard language != appLanguage else { return }
                        language.save()
                        appLanguage = language
                    }
                )) {
                    Text(verbatim: AppLanguage.localized("Follow System")).tag(AppLanguage.system)
                    Text(verbatim: "简体中文").tag(AppLanguage.simplifiedChinese)
                    Text(verbatim: "English").tag(AppLanguage.english)
                }
                .pickerStyle(MenuPickerStyle())
                .accessibilityIdentifier("app-language-picker")
                Text(verbatim: AppLanguage.localized("Language changes take effect after quitting and reopening MacsyZones."))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .onAppear { appLanguage = AppLanguage.current() }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Group {
                        HStack(spacing: 5) {
                            Text(verbatim: AppLanguage.localized("Layouts")).font(.subheadline)
                            Button(action: {
                                resetDialogs()
                                showDialog = true
                                showLayoutHelpDialog = true
                            }) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13))
                                    .imageScale(.small)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                        
                        Picker(AppLanguage.localized("Select Layout"), selection: Binding(
                            get: { layouts.currentLayoutName },
                            set: { layouts.selectLayout($0) }
                        )) {
                            ForEach(Array(layouts.layouts.keys), id: \.self) { name in
                                Text(name)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .labelsHidden()
                        .pickerStyle(MenuPickerStyle())
                        .onAppear {
                            if appSettings.selectPerDesktopLayout,
                               let preferedLayout = spaceLayoutPreferences.getCurrent() {
                                layouts.currentLayoutName = preferedLayout
                            }
                        }

                        
                        HStack(alignment: .center, spacing: 2) {
                            let buttonHeight: CGFloat = 25

                            Button(action: {
                                if layouts.currentLayout.layoutType == .grid {
                                    stopEditing()
                                    page = "editGrid"
                                } else {
                                    toggleEditing()
                                }
                            }) {
                                Image(systemName: "pencil")
                                    .frame(height: buttonHeight)
                            }

                            Button(action: { stopEditing(); page = "rename" }) {
                                Image(systemName: "rectangle.and.pencil.and.ellipsis")
                                    .frame(height: buttonHeight)
                            }

                            Button(action: { stopEditing(); page = "duplicate" }) {
                                Image(systemName: "plus.rectangle.on.rectangle")
                                    .frame(height: buttonHeight)
                            }

                            Button(action: { stopEditing(); page = "new" }) {
                                Image(systemName: "plus")
                                    .frame(height: buttonHeight)
                            }

                            Button(action: { layouts.removeCurrentLayout() }) {
                                Image(systemName: "trash")
                                    .frame(height: buttonHeight)
                            }
                            .disabled(layouts.layouts.count < 2)
                        }
                        .frame(maxWidth: .infinity)

                        if layouts.currentLayout.layoutType == .grid,
                           let gridConfig = layouts.currentLayout.gridConfig {
                            HStack(spacing: 4) {
                                Image(systemName: "grid")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                Text(verbatim: AppLanguage.formatted("Grid: %lld x %lld", Int64(gridConfig.rows), Int64(gridConfig.columns)))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.top, 2)
                        }
                    }

                    Divider().padding(.vertical, 2)

                    HStack {
                        Toggle(AppLanguage.localized("Layout Switcher & Snap w/ Ease"), isOn: $settings.enableLayoutSwitcher)
                            .toggleStyle(.checkbox)
                            .onChange(of: settings.enableLayoutSwitcher) { _ in appSettings.save() }
                        
                        Button(action: {
                            resetDialogs()
                            showDialog = true
                            showLayoutSwitcherHelpDialog = true
                        }) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 13))
                                .imageScale(.small)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }
                    
                    Divider().padding(.vertical, 2)
                    
                    Group {
                        HStack(spacing: 5) {
                            Text(verbatim: AppLanguage.localized("Snap Key")).font(.subheadline)
                            Button(action: {
                                resetDialogs()
                                showDialog = true
                                showSnapKeyHelpDialog = true
                            }) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13))
                                    .imageScale(.small)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                        
                        Picker(AppLanguage.localized("Snap Key"), selection: $settings.snapKey) {
                            Text(verbatim: AppLanguage.localized("None")).tag("None")
                            Text(verbatim: AppLanguage.localized("Shift")).tag("Shift")
                            Text(verbatim: AppLanguage.localized("Command")).tag("Command")
                            Text(verbatim: AppLanguage.localized("Option")).tag("Option")
                            Text(verbatim: AppLanguage.localized("Control")).tag("Control")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .labelsHidden()
                        .pickerStyle(MenuPickerStyle())
                        .onChange(of: settings.snapKey) { _ in appSettings.save() }
                        
                        Toggle(AppLanguage.localized("Snap with right click"), isOn: $settings.snapWithRightClick)
                            .toggleStyle(.checkbox)
                            .onChange(of: settings.snapWithRightClick) { _ in appSettings.save() }
                            .padding(.top, 4)
                    }
                    
                    Divider().padding(.vertical, 2)
                    
                    Group {
                        HStack(spacing: 5) {
                            Text(verbatim: AppLanguage.localized("Modifier Key")).font(.subheadline)
                            Button(action: {
                                resetDialogs()
                                showDialog = true
                                showModifierKeyHelpDialog = true
                            }) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13))
                                    .imageScale(.small)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                        
                        Picker(AppLanguage.localized("Modifier Key"), selection: $settings.modifierKey) {
                            Text(verbatim: AppLanguage.localized("None")).tag("None")
                            Text(verbatim: AppLanguage.localized("Command")).tag("Command")
                            Text(verbatim: AppLanguage.localized("Option")).tag("Option")
                            Text(verbatim: AppLanguage.localized("Control")).tag("Control")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .labelsHidden()
                        .pickerStyle(MenuPickerStyle())
                        .onChange(of: settings.modifierKey) { _ in appSettings.save() }
                        
                        Text(verbatim: AppLanguage.formatted("Delay: %@s", String(format: "%.2f", Double(settings.modifierKeyDelay) / 1000.0)))
                            .font(.caption2)
                        Slider(value: Binding(
                            get: { Double(settings.modifierKeyDelay) },
                            set: { settings.modifierKeyDelay = Int($0) }
                        ), in: 0...2000, step: 100)
                        .onChange(of: settings.modifierKeyDelay) { _ in appSettings.save() }
                    }
                    
                    Divider().padding(.vertical, 2)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 5) {
                            Text(verbatim: AppLanguage.localized("Window Cycling")).font(.subheadline)
                            Button(action: {
                                resetDialogs()
                                showDialog = true
                                showWindowCyclingHelpDialog = true
                            }) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13))
                                    .imageScale(.small)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 10) {
                            Group {
                                Text(verbatim: AppLanguage.localized("Cycle Forward")).font(.caption2)
                                ShortcutInputView(shortcut: $settings.cycleWindowsForwardShortcut)
                                    .onChange(of: settings.cycleWindowsForwardShortcut) { newShortcut in
                                        if #available(macOS 12.0, *) {
                                            cycleForwardHotkey.register(for: newShortcut)
                                        }
                                        
                                        appSettings.save()
                                    }
                            }
                            
                            Group {
                                Text(verbatim: AppLanguage.localized("Cycle Backward")).font(.caption2)
                                ShortcutInputView(shortcut: $settings.cycleWindowsBackwardShortcut)
                                    .onChange(of: settings.cycleWindowsBackwardShortcut) { newShortcut in
                                        if #available(macOS 12.0, *) {
                                            cycleBackwardHotkey.register(for: newShortcut)
                                        }
                                        
                                        appSettings.save()
                                    }
                            }
                        }
                    }
                }
                .frame(minWidth: 220)
                .fixedSize()
                
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading) {
                        VStack(alignment: .leading) {
                            HStack(spacing: 5) {
                                Text(verbatim: AppLanguage.localized("Quick Snapper")).font(.subheadline)
                                Button(action: {
                                    resetDialogs()
                                    showDialog = true
                                    showQuickSnapperHelpDialog = true
                                }) {
                                    Image(systemName: "info.circle")
                                        .font(.system(size: 13))
                                        .imageScale(.small)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                            ShortcutInputView(shortcut: $settings.quickSnapShortcut)
                                .onChange(of: settings.quickSnapShortcut) { _ in
                                    if #available(OSX 12.0, *) {
                                        quickSnapper.toggleHotkey?.register(for: settings.quickSnapShortcut)
                                    }
                                    
                                    appSettings.save()
                                }
                            
                            Toggle(AppLanguage.localized("Zone layouts only"), isOn: $settings.quickSnapperZoneLayoutsOnly)
                                .toggleStyle(.checkbox)
                                .padding(.top, 5)
                                .onChange(of: settings.quickSnapperZoneLayoutsOnly) { _ in appSettings.save() }
                        }
                        
                        Divider().padding(.vertical, 2)
                        
                        Toggle(AppLanguage.localized("Snap resize"), isOn: $settings.snapResize)
                            .toggleStyle(.checkbox)
                            .onChange(of: settings.snapResize) { _ in appSettings.save() }
                        
                        if settings.snapResize {
                            Text(verbatim: AppLanguage.formatted("Threshold: %lldpx", Int64(settings.snapResizeThreshold)))
                                .font(.caption2)
                                .padding(.top, 4)
                            
                            Slider(value: Binding(
                                get: { Double(settings.snapResizeThreshold) },
                                set: { settings.snapResizeThreshold = CGFloat($0) }
                            ), in: 5...67, step: 2)
                            .onChange(of: settings.snapResizeThreshold) { _ in appSettings.save() }
                            
                            Toggle(AppLanguage.localized("Show snap resizers on hover"), isOn: $settings.showSnapResizersOnHover)
                                .toggleStyle(.checkbox)
                                .onChange(of: settings.showSnapResizersOnHover) { _ in appSettings.save() }
                            
                            Divider().padding(.vertical, 2)
                        }
                        
                        Group {
                            Toggle(AppLanguage.localized("Prioritize zone center"), isOn: $settings.prioritizeCenterToSnap)
                                .toggleStyle(.checkbox)
                                .onChange(of: settings.prioritizeCenterToSnap) { _ in appSettings.save() }
                            
                            HStack(spacing: 5) {
                                Text(verbatim: AppLanguage.localized("Zone Highlighting Strategy")).font(.subheadline)
                                    .padding(.top, 4)
                                
                                Button(action: {
                                    resetDialogs()
                                    showDialog = true
                                    showSnapHighlightStrategyHelpDialog = true
                                }) {
                                    Image(systemName: "info.circle")
                                        .font(.system(size: 13))
                                        .imageScale(.small)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                            
                            Picker(AppLanguage.localized("Zone Highlighting Strategy"), selection: $settings.snapHighlightStrategy) {
                                Text(verbatim: AppLanguage.localized("Center Proximity")).tag(SnapHighlightStrategy.centerProximity)
                                Text(verbatim: AppLanguage.localized("Flat")).tag(SnapHighlightStrategy.flat)
                            }
                            .labelsHidden()
                            .pickerStyle(MenuPickerStyle())
                            .onChange(of: settings.snapKey) { _ in appSettings.save() }
                        }
                        
                        Divider().padding(.vertical, 2)
                        
                        Toggle(AppLanguage.localized("Fallback previous size when unsnapped"), isOn: $settings.fallbackToPreviousSize)
                            .toggleStyle(.checkbox)
                            .onChange(of: settings.fallbackToPreviousSize) { _ in appSettings.save() }
                        
                        if settings.fallbackToPreviousSize {
                            Toggle(AppLanguage.localized("Only with user event"), isOn: $settings.onlyFallbackToPreviousSizeWithUserEvent)
                                .toggleStyle(.checkbox)
                                .onChange(of: settings.onlyFallbackToPreviousSizeWithUserEvent) { _ in appSettings.save() }
                        }
                        
                        Divider().padding(.vertical, 2)
                        
                        HStack {
                            Toggle(AppLanguage.localized("Per-desktop layouts"), isOn: $settings.selectPerDesktopLayout)
                                .toggleStyle(.checkbox)
                                .onChange(of: settings.selectPerDesktopLayout) { _ in appSettings.save() }
                            
                            Button(action: {
                                resetDialogs()
                                showDialog = true
                                showPerDesktopLayoutsHelpDialog = true
                            }) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 13))
                                    .imageScale(.small)
                            }
                            .buttonStyle(BorderlessButtonStyle())
                        }
                        
                        Divider().padding(.vertical, 2)
                        
                        Toggle(AppLanguage.localized("Shake to snap"), isOn: $settings.shakeToSnap)
                            .toggleStyle(.checkbox)
                            .onChange(of: settings.shakeToSnap) { _ in appSettings.save() }
                        
                        if settings.shakeToSnap {
                            HStack {
                                Text(verbatim: AppLanguage.localized("Shake Power")).font(.caption2)
                                    .padding(.top, 4)
                                Spacer()
                                Text(sensitivityLabel(for: settings.shakeAccelerationThreshold)).font(.caption2).foregroundColor(.secondary)
                            }
                            Slider(value: Binding(
                                get: { Double(100000 - settings.shakeAccelerationThreshold) },
                                set: { settings.shakeAccelerationThreshold = CGFloat(100000 - $0) }
                            ), in: 10000...100000, step: 5000)
                            .onChange(of: settings.shakeAccelerationThreshold) { _ in appSettings.save() }
                        }
                    }
                    
                    if #available(macOS 13.0, *) {
                        Divider().padding(.vertical, 2)
                        
                        Toggle(AppLanguage.localized("Start at login"), isOn: $startAtLogin)
                            .toggleStyle(.checkbox)
                            .onChange(of: startAtLogin) { _ in
                                toggleRunAtStartup()
                            }
                            .onAppear { 
                                updateStartAtLoginState()
                            }
                            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                                updateStartAtLoginState()
                            }
                    }
                }
                .fixedSize()
            }
            
            HStack {
                Button(action: {
                    if let url = URL(string: "https://github.com/Lost0rz-Lab/MacsyZones/releases") {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise.circle")
                        Text(verbatim: AppLanguage.localized("Releases"))
                    }
                }
                Button(action: {
                    showResetToDefaultsDialog = true
                    showDialog = true
                }) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise.circle")
                        Text(verbatim: AppLanguage.localized("Reset"))
                    }
                }
                
                if #available(macOS 12.0, *) {
                    Button(action: { showOnboarding() }) {
                        Image(systemName: "questionmark.circle")
                        Text(verbatim: AppLanguage.localized("Help"))
                    }
                }
                
                Button(action: { NSApp.terminate(nil) }) {
                    HStack {
                        Image(systemName: "power")
                        Text(verbatim: AppLanguage.localized("Quit"))
                    }
                }
            }
            .fixedSize()
            .padding(.top, 5)
        }
        .frame(minWidth: 400)
        .fixedSize()
        .alert(isPresented: $showDialog) {
            if showResetToDefaultsDialog {
                return Alert(
                    title: Text(verbatim: AppLanguage.localized("Reset to Defaults")),
                    message: Text(verbatim: AppLanguage.localized("Are you sure you want to reset all settings to their default values? This action cannot be undone.")),
                    primaryButton: .destructive(Text(verbatim: AppLanguage.localized("Reset"))) {
                        Task { @MainActor in
                            appSettings.resetToDefaults()
                        }
                    },
                    secondaryButton: .cancel(Text(verbatim: AppLanguage.localized("Cancel")))
                )
            } else if showLayoutHelpDialog {
                return Alert(
                   title: Text(verbatim: AppLanguage.localized("Layouts")),
                   message: Text(verbatim: AppLanguage.localized("help.layouts")),
                   dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
            } else if showModifierKeyHelpDialog {
                return Alert(
                   title: Text(verbatim: AppLanguage.localized("Modifier Key")),
                   message: Text(verbatim: AppLanguage.localized("help.modifier")),
                   dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
            } else if showSnapKeyHelpDialog {
                return Alert(
                   title: Text(verbatim: AppLanguage.localized("Snap Key")),
                   message: Text(verbatim: AppLanguage.localized("help.snap")),
                   dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
           } else if showQuickSnapperHelpDialog {
               return Alert(
                   title: Text(verbatim: AppLanguage.localized("Quick Snap Shortcut")),
                   message: Text(verbatim: AppLanguage.localized("help.quick")),
                   dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
           } else if showSnapResizeHelpDialog {
               return Alert(
                  title: Text(verbatim: AppLanguage.localized("Snap Resize")),
                  message: Text(verbatim: AppLanguage.localized("help.resize")),
                  dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
               )
           } else if showWindowCyclingHelpDialog {
               return Alert(
                  title: Text(verbatim: AppLanguage.localized("Window Cycling")),
                  message: Text(verbatim: AppLanguage.localized("help.cycling")),
                  dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
               )
            } else if showSnapHighlightStrategyHelpDialog {
                return Alert(
                    title: Text(verbatim: AppLanguage.localized("Zone Highlighting Strategy")),
                    message: Text(verbatim: AppLanguage.localized("help.highlight")),
                    dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
            } else if showPerDesktopLayoutsHelpDialog {
                return Alert(
                    title: Text(verbatim: AppLanguage.localized("Per-desktop layouts")),
                    message: Text(verbatim: AppLanguage.localized("help.desktop")),
                    dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
            } else if showLayoutSwitcherHelpDialog {
                return Alert(
                    title: Text(verbatim: AppLanguage.localized("Layout Switcher & Snap w/ Ease")),
                    message: Text(verbatim: AppLanguage.localized("help.switcher")),
                    dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
                )
            } else {
                
                return Alert(
                    title: Text(verbatim: AppLanguage.localized("About MacsyZones")),
                    message: Text(String(format: AppLanguage.localized("about.message", comment: "About dialog"), appVersion, appBuild)),
                    primaryButton: .default(Text(verbatim: AppLanguage.localized("Source Code"))) {
                        if let url = URL(string: "https://github.com/Lost0rz-Lab/MacsyZones") {
                            NSWorkspace.shared.open(url)
                        }
                    },
                    secondaryButton: .cancel(Text(verbatim: AppLanguage.localized("OK")))
                )
            }
        }
    }
}

struct NewView: View {
    @Binding var page: String
    @ObservedObject var layouts = userLayouts

    @State var layoutName: String = "My Layout"
    @State var layoutType: LayoutType = .zone
    @State var gridRows: Int = 3
    @State var gridColumns: Int = 3

    @State var showAlreadyExistsAlert: Bool = false

    var body: some View {
        VStack {
            Text("MacsyZones").font(.headline).padding(.bottom, 10)

            Text(verbatim: AppLanguage.localized("Layout Name:")).font(.subheadline)

            VStack {
                TextField(AppLanguage.localized("Enter Layout Name"), text: $layoutName).cornerRadius(5)

                Picker(AppLanguage.localized("Layout Type"), selection: $layoutType) {
                    Text(verbatim: AppLanguage.localized("Zones")).tag(LayoutType.zone)
                    Text(verbatim: AppLanguage.localized("Grid")).tag(LayoutType.grid)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.vertical, 4)

                if layoutType == .grid {
                    VStack(spacing: 6) {
                        Stepper("Rows: \(gridRows)", value: $gridRows, in: 1...24)
                        Stepper("Columns: \(gridColumns)", value: $gridColumns, in: 1...24)
                    }
                    .padding(8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }

                HStack(alignment: .center) {
                    Button(action: {
                        page = "main"
                    }) {
                        Image(systemName: "xmark").foregroundColor(.red)
                        Text(verbatim: AppLanguage.localized("Cancel"))
                    }

                    Button(action: {
                        if layoutName.trimmingCharacters(in: .whitespaces).isEmpty {
                            return
                        }

                        if layouts.layouts.keys.contains(layoutName) {
                            showAlreadyExistsAlert = true
                            return
                        }

                        switch layoutType {
                        case .zone:
                            guard layouts.createLayout(name: layoutName) else { return }
                            startEditing()
                        case .grid:
                            guard layouts.createGridLayout(name: layoutName, rows: gridRows, columns: gridColumns) else { return }
                        }

                        page = "main"
                    }) {
                        Image(systemName: "checkmark").foregroundColor(.green)
                        Text(verbatim: AppLanguage.localized("Create"))
                    }
                    .disabled(layoutName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .alert(isPresented: $showAlreadyExistsAlert) {
            Alert(
                title: Text(verbatim: AppLanguage.localized("Omg!")),
                message: Text(verbatim: AppLanguage.localized("Another layout with this name already exists. Please choose another name.")),
                dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
            )
        }
    }
}

struct RenameView: View {
    @Binding var page: String
    @ObservedObject var layouts = userLayouts
    
    @State var layoutName: String = ""
    @State private var sourceLayout: UserLayout
    @State private var sourceName: String
    @State private var sourceRevision: UUID

    init(page: Binding<String>, layoutName: String) {
        _page = page
        _layoutName = State(initialValue: layoutName)
        let source = userLayouts.currentLayout
        _sourceLayout = State(initialValue: source)
        _sourceName = State(initialValue: source.name)
        _sourceRevision = State(initialValue: source.geometryRevision)
    }

    var body: some View {
        VStack {
            Text("MacsyZones").font(.headline).padding(.bottom, 10)
            
            Text(verbatim: AppLanguage.localized("Layout Name:")).font(.subheadline)
            
            VStack {
                TextField(AppLanguage.localized("Enter Layout Name"), text: $layoutName).cornerRadius(5)
                
                HStack(alignment: .center) {
                    Button(action: {
                        page = "main"
                    }) {
                        Image(systemName: "xmark").foregroundColor(.red)
                        Text(verbatim: AppLanguage.localized("Cancel"))
                    }
                    
                    Button(action: {
                        if layoutName.trimmingCharacters(in: .whitespaces).isEmpty {
                            return
                        }
                        
                        guard layouts.currentLayout === sourceLayout,
                              layouts.layouts[sourceName] === sourceLayout,
                              sourceLayout.geometryRevision == sourceRevision else { page = "main"; return }
                        guard layouts.renameCurrentLayout(to: layoutName) else {
                            sourceRevision = sourceLayout.geometryRevision
                            return
                        }
                        page = "main"
                    }) {
                        Image(systemName: "checkmark").foregroundColor(.green)
                        Text(verbatim: AppLanguage.localized("Rename"))
                    }
                    .disabled(layoutName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct DuplicateView: View {
    @Binding var page: String
    @ObservedObject var layouts = userLayouts
    
    @State var layoutName: String
    @State private var sourceLayout: UserLayout
    @State private var sourceName: String
    @State private var sourceRevision: UUID

    init(page: Binding<String>, layoutName: String) {
        _page = page
        _layoutName = State(initialValue: layoutName)
        let source = userLayouts.currentLayout
        _sourceLayout = State(initialValue: source)
        _sourceName = State(initialValue: source.name)
        _sourceRevision = State(initialValue: source.geometryRevision)
    }
    
    @State var showAlreadyExistsAlert: Bool = false
    
    var body: some View {
        VStack {
            Text("MacsyZones").font(.headline).padding(.bottom, 10)
            
            Text(verbatim: AppLanguage.localized("Layout Name:")).font(.subheadline)
            
            VStack {
                TextField(AppLanguage.localized("Enter Layout Name"), text: $layoutName).cornerRadius(5)
                
                HStack(alignment: .center) {
                    Button(action: {
                        page = "main"
                    }) {
                        Image(systemName: "xmark").foregroundColor(.red)
                        Text(verbatim: AppLanguage.localized("Cancel"))
                    }
                    
                    Button(action: {
                        if layoutName.trimmingCharacters(in: .whitespaces).isEmpty {
                            return
                        }
                        
                        if layouts.layouts.keys.contains(layoutName) {
                            showAlreadyExistsAlert = true
                            return
                        }
                        
                        guard layouts.currentLayout === sourceLayout,
                              layouts.layouts[sourceName] === sourceLayout,
                              sourceLayout.geometryRevision == sourceRevision else { page = "main"; return }
                        guard layouts.duplicateCurrentLayout(newName: layoutName) else { return }
                        if layouts.currentLayout.layoutType == .zone { startEditing() }
                        
                        page = "main"
                    }) {
                        Image(systemName: "checkmark").foregroundColor(.green)
                        Text(verbatim: AppLanguage.localized("Duplicate"))
                    }
                    .disabled(layoutName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .alert(isPresented: $showAlreadyExistsAlert) {
            Alert(
                title: Text(verbatim: AppLanguage.localized("Omg! 😊")),
                message: Text(verbatim: AppLanguage.localized("Another layout with this name already exists. Please choose another name.")),
                dismissButton: .default(Text(verbatim: AppLanguage.localized("OK")))
            )
        }
    }
}

struct GridPreview: View {
    let rows: Int
    let columns: Int

    var body: some View {
        GeometryReader { geometry in
            let cellWidth = geometry.size.width / CGFloat(columns)
            let cellHeight = geometry.size.height / CGFloat(rows)

            ForEach(0..<rows, id: \.self) { row in
                ForEach(0..<columns, id: \.self) { col in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.accentColor.opacity(0.15))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.accentColor.opacity(0.4), lineWidth: 1)
                        )
                        .frame(width: cellWidth - 3, height: cellHeight - 3)
                        .position(
                            x: CGFloat(col) * cellWidth + cellWidth / 2,
                            y: CGFloat(row) * cellHeight + cellHeight / 2
                        )
                }
            }
        }
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

struct GridEditorView: View {
    @Binding var page: String
    @ObservedObject var layouts = userLayouts

    @State var gridRows: Int
    @State var gridColumns: Int
    @State private var editingLayout: UserLayout
    @State private var editingRevision: UUID
    @State private var editingName: String

    init(page: Binding<String>) {
        _page = page
        let layout = userLayouts.currentLayout
        _editingLayout = State(initialValue: layout)
        _editingRevision = State(initialValue: layout.geometryRevision)
        _editingName = State(initialValue: layout.name)
        let config = layout.gridConfig ?? GridConfig.defaultGrid
        _gridRows = State(initialValue: config.rows)
        _gridColumns = State(initialValue: config.columns)
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("MacsyZones").font(.headline).padding(.bottom, 4)

            Text(verbatim: AppLanguage.formatted("Edit Grid: %@", editingName)).font(.subheadline)

            GridPreview(rows: gridRows, columns: gridColumns)
                .frame(width: 200, height: 130)
                .padding(.vertical, 4)

            VStack(spacing: 6) {
                Stepper("Rows: \(gridRows)", value: $gridRows, in: 1...24)
                Stepper("Columns: \(gridColumns)", value: $gridColumns, in: 1...24)
            }
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)

            HStack(spacing: 12) {
                Button(action: {
                    page = "main"
                }) {
                    Image(systemName: "xmark").foregroundColor(.red)
                    Text(verbatim: AppLanguage.localized("Cancel"))
                }

                Button(action: {
                    let newConfig = GridConfig(rows: gridRows, columns: gridColumns)
                    let layout = editingLayout
                    guard layouts.currentLayout === layout,
                          layouts.layouts[editingName] === layout,
                          layout.geometryRevision == editingRevision,
                          layout.layoutType == .grid else { page = "main"; return }
                    let previous = layout.gridConfig
                    let changed = previous?.rows != newConfig.rows || previous?.columns != newConfig.columns
                    guard changed else { page = "main"; return }
                    layout.gridConfig = newConfig
                    layouts.save()
                    guard layouts.lastSaveError == nil else {
                        layout.gridConfig = previous
                        editingRevision = layout.geometryRevision
                        layouts.reportSaveFailure()
                        return
                    }
                    reconcileLayoutAssignments(layoutName: layout.name, deleted: true)
                    layout.materializedGridLayoutWindow?.hide()
                    layout.materializedGridLayoutWindow?.gridConfig = newConfig
                    layout.materializedGridLayoutWindow?.updateView()
                    page = "main"
                }) {
                    Image(systemName: "checkmark").foregroundColor(.green)
                    Text(verbatim: AppLanguage.localized("Save"))
                }
            }
        }
    }
}

struct TrayPopupView: View {
    @ObservedObject var ready = macsyReady
    
    @State private var page = "main"
    @ObservedObject var layouts = userLayouts
    
    func generateUniqueDuplicateName() -> String {
        let baseName = layouts.currentLayoutName
        var copyName = baseName + " Copy"
        var counter = 2
        
        while layouts.layouts.keys.contains(copyName) {
            copyName = baseName + " Copy \(counter)"
            counter += 1
        }
        
        return copyName
    }
    
    var body: some View {
        if !ready.isReady {
            VStack {
                VStack(alignment: .center) {
                    Text(verbatim: AppLanguage.localized("MacsyZones is loading...")).padding(.bottom, 10).padding(.top, 25)
                    ProgressView().padding(.bottom, 25)
                }.frame(width: 240)
            }
        } else {
            VStack {
                switch page {
                case "new":
                    NewView(page: $page)
                case "rename":
                    RenameView(page: $page, layoutName: layouts.currentLayoutName)
                case "duplicate":
                    DuplicateView(page: $page, layoutName: generateUniqueDuplicateName())
                case "editGrid":
                    GridEditorView(page: $page)
                default:
                    Main(page: $page)
                }
            }
            .padding()
        }
    }
}

extension NSColor {
    func saturate(by factor: CGFloat) -> NSColor {
        guard let rgb = self.usingColorSpace(.deviceRGB) else { return self }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return NSColor(hue: h, saturation: min(s * factor, 1.0), brightness: b, alpha: a)
    }

    func enlighten(by factor: CGFloat) -> NSColor {
        guard let rgb = self.usingColorSpace(.deviceRGB) else { return self }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return NSColor(hue: h, saturation: s, brightness: min(b * factor, 1.0), alpha: a)
    }
}

#Preview {
    TrayPopupView(layouts: UserLayouts())
}
