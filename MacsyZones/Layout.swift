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

import Cocoa
import SwiftUI
import AppKit

struct SectionView: View {
    @ObservedObject var sectionWindow: SectionWindow
    @Environment(\.colorScheme) var colorScheme
    
    var backgroundColor: Color {
        sectionWindow.isHovered ? Color.accentColor.opacity(0.1) : Color.black.opacity(0.1)
    }
    
    var borderColor: Color {
        sectionWindow.isHovered ? Color.accentColor.opacity(0.4) : Color.white.opacity(0.4)
    }
    
    var centerCircleBckground: AnyView {
        AnyView(
            Circle()
                .fill((sectionWindow.isHovered ? Color.accentColor : Color.black).opacity(sectionWindow.isHovered ? 0.15 : 0.075))
                .background(
                    Circle()
                        .stroke((sectionWindow.isHovered ? Color.accentColor : Color.white).opacity(sectionWindow.isHovered ? 0.6 : (colorScheme == .light ? 0.4 : 0.2)), lineWidth: 2)
                )
        )
    }
    
    var body: some View {
        GeometryReader { geometry in
            VStack {
                Group {
                    Text(String(sectionWindow.number))
                        .frame(width: 100, height: 100)
                        .font(.system(size: 50))
                        .foregroundColor((sectionWindow.isHovered ? Color.accentColor: Color.white).opacity(0.5))
                        .blendMode(.difference)
                }
                .fixedSize()
                .shadow(color: (sectionWindow.isHovered ? Color.accentColor: Color.black), radius: 8, x: 0, y: 0)
                .background(centerCircleBckground)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .modifier {
                if #available(macOS 14.0, *) {
                    $0
                        .background(
                            RoundedRectangle(cornerRadius: 26)
                                .fill(backgroundColor)
                                .stroke(borderColor, lineWidth: 4)
                                .shadow(color: .black.opacity(sectionWindow.isHovered ? 0.2 : 0.1), radius: sectionWindow.isHovered ? 8 : 4, x: 0, y: 4)
                        )
                        .cornerRadius(26)
                } else {
                    $0
                        .background(BlurredSectionBackground(opacity: sectionWindow.isHovered ? 0.5 : 0.35))
                        .border(borderColor, width: 5)
                        .cornerRadius(26)
                }
            }
        }
    }
}

enum PositioningPreset: Hashable {
    case leftHalf, rightHalf
    case topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThirdVertical, rightThird
    case topThird, centerThirdHorizontal, bottomThird
    case center
    case fullScreen
    
    var iconName: String {
        switch self {
        case .leftHalf: return "left-half"
        case .rightHalf: return "right-half"
        case .topHalf: return "top-half"
        case .bottomHalf: return "bottom-half"
        case .topLeft: return "top-left"
        case .topRight: return "top-right"
        case .bottomLeft: return "bottom-left"
        case .bottomRight: return "bottom-right"
        case .leftThird: return "left-third"
        case .centerThirdVertical: return "center-third-vertical"
        case .rightThird: return "right-third"
        case .topThird: return "top-third"
        case .centerThirdHorizontal: return "center-third-horizontal"
        case .bottomThird: return "bottom-third"
        case .center: return "center"
        case .fullScreen: return "fullscreen"
        }
    }
    
    var tooltip: String {
        switch self {
        case .leftHalf: return AppLanguage.localized("Left Half", comment: "Positioning preset")
        case .rightHalf: return AppLanguage.localized("Right Half", comment: "Positioning preset")
        case .topHalf: return AppLanguage.localized("Top Half", comment: "Positioning preset")
        case .bottomHalf: return AppLanguage.localized("Bottom Half", comment: "Positioning preset")
        case .topLeft: return AppLanguage.localized("Top Left Quarter", comment: "Positioning preset")
        case .topRight: return AppLanguage.localized("Top Right Quarter", comment: "Positioning preset")
        case .bottomLeft: return AppLanguage.localized("Bottom Left Quarter", comment: "Positioning preset")
        case .bottomRight: return AppLanguage.localized("Bottom Right Quarter", comment: "Positioning preset")
        case .leftThird: return AppLanguage.localized("Left Third", comment: "Positioning preset")
        case .centerThirdVertical: return AppLanguage.localized("Center Third (Vertical)", comment: "Positioning preset")
        case .rightThird: return AppLanguage.localized("Right Third", comment: "Positioning preset")
        case .topThird: return AppLanguage.localized("Top Third", comment: "Positioning preset")
        case .centerThirdHorizontal: return AppLanguage.localized("Center Third (Horizontal)", comment: "Positioning preset")
        case .bottomThird: return AppLanguage.localized("Bottom Third", comment: "Positioning preset")
        case .center: return AppLanguage.localized("Center", comment: "Positioning preset")
        case .fullScreen: return AppLanguage.localized("Full Screen", comment: "Positioning preset")
        }
    }
    
    func calculateFrame(for screenFrame: NSRect) -> NSRect {
        let x = screenFrame.origin.x
        let y = screenFrame.origin.y
        let width = screenFrame.width
        let height = screenFrame.height
        
        switch self {
        case .leftHalf:
            return NSRect(x: x, y: y, width: width / 2, height: height)
        case .rightHalf:
            return NSRect(x: x + width / 2, y: y, width: width / 2, height: height)
        case .topHalf:
            return NSRect(x: x, y: y + height / 2, width: width, height: height / 2)
        case .bottomHalf:
            return NSRect(x: x, y: y, width: width, height: height / 2)
        case .topLeft:
            return NSRect(x: x, y: y + height / 2, width: width / 2, height: height / 2)
        case .topRight:
            return NSRect(x: x + width / 2, y: y + height / 2, width: width / 2, height: height / 2)
        case .bottomLeft:
            return NSRect(x: x, y: y, width: width / 2, height: height / 2)
        case .bottomRight:
            return NSRect(x: x + width / 2, y: y, width: width / 2, height: height / 2)
        case .leftThird:
            return NSRect(x: x, y: y, width: width / 3, height: height)
        case .centerThirdVertical:
            return NSRect(x: x + width / 3, y: y, width: width / 3, height: height)
        case .rightThird:
            return NSRect(x: x + width * 2 / 3, y: y, width: width / 3, height: height)
        case .topThird:
            return NSRect(x: x, y: y + height * 2 / 3, width: width, height: height / 3)
        case .centerThirdHorizontal:
            return NSRect(x: x, y: y + height / 3, width: width, height: height / 3)
        case .bottomThird:
            return NSRect(x: x, y: y, width: width, height: height / 3)
        case .center:
            let centerWidth = width * 0.5
            let centerHeight = height * 0.5
            return NSRect(x: x + (width - centerWidth) / 2, y: y + (height - centerHeight) / 2, width: centerWidth, height: centerHeight)
        case .fullScreen:
            return screenFrame
        }
    }
}

struct ViewSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        value = nextValue()
    }
}

struct EditorSectionView: View {
    var onDelete: (() -> Void)?
    @ObservedObject var sectionWindow: SectionWindow
    var number: Int
    
    private let buttonGroups: [[PositioningPreset]] = [
        [.leftHalf, .rightHalf, .topHalf, .bottomHalf, .topLeft, .topRight, .bottomLeft, .bottomRight],
        [.leftThird, .centerThirdVertical, .rightThird, .topThird, .centerThirdHorizontal, .bottomThird, .center, .fullScreen]
    ]
    
    private let baseButtonSize: CGFloat = 32
    private let baseSpacing: CGFloat = 6
    private let baseGroupSpacing: CGFloat = 12
    private let basePadding: CGFloat = 10
    private let baseRowSpacing: CGFloat = 8
    private let baseCircleSize: CGFloat = 150
    private let baseNumberFontSize: CGFloat = 50
    private let baseSizeFontSize: CGFloat = 20
    private let baseSizeTopPadding: CGFloat = 110
    private let baseButtonsTopPadding: CGFloat = 20
    
    private func scaleFactor(for size: CGSize) -> CGFloat {
        let widthScale = size.width / 320
        let heightScale = size.height / 440
        return min(min(widthScale, heightScale), 1.0)
    }
    
    private func isCompact(size: CGSize) -> Bool {
        return size.width < 320 || size.height < 440
    }
    
    private func isVeryCompact(size: CGSize) -> Bool {
        return size.width < 200 || size.height < 280
    }
    
    private func isTiny(size: CGSize) -> Bool {
        return size.width < 140 || size.height < 180
    }
    
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let scale = scaleFactor(for: size)
            let compact = isCompact(size: size)
            let veryCompact = isVeryCompact(size: size)
            let tiny = isTiny(size: size)
            
            let buttonSize = max(16, baseButtonSize * scale)
            let spacing = max(2, baseSpacing * scale)
            let groupSpacing = max(4, baseGroupSpacing * scale)
            let padding = max(4, basePadding * scale)
            let rowSpacing = max(2, baseRowSpacing * scale)
            let circleSize = max(40, baseCircleSize * scale)
            let numberFontSize = max(16, baseNumberFontSize * scale)
            let sizeFontSize = max(10, baseSizeFontSize * scale)
            let sizeTopPadding = max(20, baseSizeTopPadding * scale)
            let buttonsTopPadding = max(8, baseButtonsTopPadding * scale)
            
            ZStack {
                RoundedRectangle(cornerRadius: 26)
                    .strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 3)
                    .background(
                        RoundedRectangle(cornerRadius: 26)
                            .fill(Color.accentColor.opacity(0.1))
                    )
                
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    
                    if !tiny {
                        ZStack {
                            Circle()
                                .strokeBorder(Color.accentColor, lineWidth: compact ? 1 : 2)
                                .background(
                                    Circle()
                                        .fill(Color.accentColor.opacity(0.5))
                                )
                                .frame(width: circleSize, height: circleSize)
                            
                            Text("\(number)")
                                .font(.system(size: numberFontSize, weight: .light))
                                .foregroundColor(Color.accentColor)
                                .shadow(color: Color.black.opacity(0.4), radius: 2, x: 0, y: -1)
                        }
                        
                        if !veryCompact {
                            let screenWidth = sectionWindow.layoutWindow.window.frame.width
                            let screenHeight = sectionWindow.layoutWindow.window.frame.height
                            let widthPct = screenWidth > 0 ? sectionWindow.windowSize.width / screenWidth : 0
                            let heightPct = screenHeight > 0 ? sectionWindow.windowSize.height / screenHeight : 0
                            let widthRatio = screenRatioString(for: widthPct)
                            let heightRatio = screenRatioString(for: heightPct)
                            let widthLabel = widthRatio.map { "\(Int(sectionWindow.windowSize.width)) px (\($0))" } ?? "\(Int(sectionWindow.windowSize.width)) px"
                            let heightLabel = heightRatio.map { "\(Int(sectionWindow.windowSize.height)) px (\($0))" } ?? "\(Int(sectionWindow.windowSize.height)) px"
                            Text("\(widthLabel) × \(heightLabel)")
                                .font(.system(size: sizeFontSize, weight: .light))
                                .foregroundColor(Color.accentColor.opacity(0.85))
                                .shadow(color: Color.black.opacity(0.4), radius: 2, x: 0, y: -1)
                                .padding(.top, sizeTopPadding)
                        }
                    } else {
                        Text("\(number)")
                            .font(.system(size: max(14, numberFontSize), weight: .light))
                            .foregroundColor(Color.accentColor)
                            .shadow(color: Color.black.opacity(0.4), radius: 2, x: 0, y: -1)
                    }
                    
                    if !veryCompact {
                        VStack(spacing: rowSpacing) {
                            ForEach(Array(buttonGroups.enumerated()), id: \.offset) { groupIndex, group in
                                HStack(spacing: spacing) {
                                    ForEach(group, id: \.self) { preset in
                                        PositioningButton(preset: preset) {
                                            applyPositioningPreset(preset)
                                        }
                                        .frame(width: buttonSize, height: buttonSize)
                                    }
                                }
                                
                                if groupIndex < buttonGroups.count - 1 {
                                    Spacer()
                                        .frame(height: max(1, groupSpacing - rowSpacing))
                                }
                            }
                        }
                        .padding(padding)
                        .background(
                            RoundedRectangle(cornerRadius: compact ? 8 : 12)
                                .fill(Color.accentColor.opacity(0.15))
                        )
                        .padding(.top, buttonsTopPadding)
                    }
                    
                    Spacer(minLength: 0)
                }
                
                VStack {
                    HStack {
                        Spacer()
                        
                        Button(action: {
                            onDelete?()
                        }) {
                            Image(systemName: "trash")
                                .font(.system(size: compact ? 14 : 18, weight: .regular))
                                .foregroundColor(.white)
                                .frame(width: compact ? 22 : 28, height: compact ? 22 : 28)
                                .background(
                                    RoundedRectangle(cornerRadius: compact ? 4 : 6)
                                        .fill(Color.accentColor.opacity(0.25))
                                )
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.top, compact ? 10 : 20)
                        .padding(.trailing, compact ? 10 : 20)
                    }
                    
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            setCursorInBackground()
        }
    }
    
    private func applyPositioningPreset(_ preset: PositioningPreset) {
        let screenFrame = sectionWindow.layoutWindow.window.frame
        
        let newFrame = preset.calculateFrame(for: screenFrame)
        
        sectionWindow.editorWindow.setFrame(newFrame, display: true, animate: true)
        sectionWindow.window.setFrame(newFrame, display: true, animate: true)
    }
    
    private func setCursorInBackground() {
        let cursorInBg = CFStringCreateWithCString(kCFAllocatorDefault, "SetsCursorInBackground", 0)
        if let cursorInBg = cursorInBg {
            _ = CGSSetConnectionProperty(_CGSDefaultConnection(), _CGSDefaultConnection(), cursorInBg, kCFBooleanTrue)
        }
    }
}

struct PositioningButton: View {
    let preset: PositioningPreset
    let action: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: action) {
            if let image = NSImage(named: preset.iconName) {
                Image(nsImage: image)
                    .resizable()
                    .renderingMode(.template)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.accentColor.opacity(isHovered ? 0.5 : 0.35))
        )
        .help(preset.tooltip)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

struct BlurredWindowBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.state = .active
        return visualEffectView
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

struct BlurredSectionBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var opacity: CGFloat = 0.35
    
    init(opacity: CGFloat = 0.35) {
        material = .hudWindow
        blendingMode = .behindWindow
        self.opacity = opacity
    }

    func makeNSView(context: Context) -> NSVisualEffectView {
        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.state = .active
        visualEffectView.material = .hudWindow
        visualEffectView.state = .active
        visualEffectView.wantsLayer = true
        visualEffectView.layer?.cornerRadius = 7
        visualEffectView.layer?.opacity = Float(opacity)
        visualEffectView.layer?.borderWidth = 5
        visualEffectView.layer?.backgroundColor = NSColor.selectedTextBackgroundColor.withAlphaComponent(0.7).cgColor
        visualEffectView.layer?.borderColor = NSColor.selectedTextBackgroundColor.withAlphaComponent(1).cgColor
        return visualEffectView
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.layer?.opacity = Float(opacity)
        nsView.layer?.backgroundColor = NSColor.selectedTextBackgroundColor.withAlphaComponent(0.7).cgColor
    }
}

struct ScreenChangeWarningView: View {
    var onDismiss: (() -> Void)?
    
    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            Image(systemName: "display.2")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 60, height: 60)
                .foregroundColor(.accentColor)
            
            VStack(alignment: .center, spacing: 2) {
                Text(verbatim: AppLanguage.localized("Layout Design"))
                    .lineSpacing(6)
                    .font(.title2)
                
                Spacer().frame(height: 16)
                
                Text(verbatim: AppLanguage.localized("A layout can be designed on one screen."))
                    .font(.system(size: 13))
                    .lineSpacing(5)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer().frame(height: 8)
                
                Text(verbatim: AppLanguage.localized("You can select your preferred layouts for each screen and workspace."))
                    .font(.system(size: 13))
                    .lineSpacing(5)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer().frame(height: 20)
                
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.accentColor)
                        Text(verbatim: AppLanguage.localized("Tip: Design different layouts for each screen and workspace for your workflow."))
                            .font(.system(size: 12))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding()
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(12)
                
                Spacer().frame(height: 20)
                
                Button(action: {
                    onDismiss?()
                }) {
                    Text(verbatim: AppLanguage.localized("Got It"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 25)
        .padding(.vertical, 20)
        .background(BlurredWindowBackground(material: .hudWindow,
                                            blendingMode: .behindWindow)
            .cornerRadius(16).padding(.horizontal, 10))
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .multilineTextAlignment(.center)
    }
}

class ScreenChangeWarningPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    
    init(contentRect: NSRect) {
        super.init(contentRect: contentRect,
                  styleMask: [.fullSizeContentView, .hudWindow, .nonactivatingPanel],
                  backing: .buffered,
                  defer: false)
        
        self.level = .statusBar + 1
        self.isMovableByWindowBackground = true
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
        self.isFloatingPanel = true
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        self.becomesKeyOnlyIfNeeded = true
    }
}

class ScreenChangeWarningDialog {
    private var panel: ScreenChangeWarningPanel
    var onDismiss: (() -> Void)?
    
    init() {
        panel = ScreenChangeWarningPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 340))
        
        let view = ScreenChangeWarningView(
            onDismiss: { [weak self] in
                self?.dismiss()
            }
        )
        panel.contentView = NSHostingView(rootView: view)
        
        panel.level = .statusBar + 1
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.backgroundColor = .clear
        panel.orderOut(nil)
    }
    
    private func positionOnScreen(_ screen: NSScreen) {
        let screenFrame = screen.visibleFrame
        let panelFrame = panel.frame
        
        let centerX = screenFrame.origin.x + (screenFrame.width - panelFrame.width) / 2
        let centerY = screenFrame.origin.y + (screenFrame.height - panelFrame.height) / 2
        
        panel.setFrameOrigin(NSPoint(x: centerX, y: centerY))
    }
    
    func show(on screen: NSScreen?) {
        if let screen = screen {
            positionOnScreen(screen)
        } else {
            panel.center()
        }
        panel.orderFrontRegardless()
        NSApplication.shared.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }
    
    func dismiss() {
        panel.orderOut(nil)
        onDismiss?()
    }
}

class EditorSectionWindowDelegate: NSObject, NSWindowDelegate {
    weak var sectionWindow: SectionWindow?
    var originalScreen: NSScreen?
    var hasShownWarning = false
    var warningDialog: ScreenChangeWarningDialog?
    
    init(sectionWindow: SectionWindow?) {
        self.sectionWindow = sectionWindow
        self.originalScreen = sectionWindow?.editorWindow.screen
        super.init()
    }
    
    func showScreenChangeWarning() {
        if warningDialog == nil {
            let warningDialog = ScreenChangeWarningDialog()
            warningDialog.onDismiss = { [weak self] in
                self?.hasShownWarning = false
            }
            self.warningDialog = warningDialog
        }

        warningDialog?.show(on: originalScreen)
    }
    
    func windowDidChangeScreen(_ notification: Notification) {
        guard isEditing else { return }
        guard let window = notification.object as? NSWindow else { return }
        guard let currentScreen = window.screen else { return }
        guard let originalScreen = originalScreen else { return }
        
        if currentScreen != originalScreen {
            debugLog("EditorSectionWindow moved to another screen, bringing it back")
            
            if !hasShownWarning {
                hasShownWarning = true
                showScreenChangeWarning()
            }
            
            let currentFrame = window.frame
            let relativeX = currentFrame.origin.x - currentScreen.frame.origin.x
            let relativeY = currentFrame.origin.y - currentScreen.frame.origin.y
            
            let newX = originalScreen.frame.origin.x + relativeX
            let newY = originalScreen.frame.origin.y + relativeY
            
            window.setFrameOrigin(NSPoint(x: newX, y: newY))
        }
    }
    
    func windowDidResize(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        sectionWindow?.windowSize = window.frame.size
        sectionWindow?.layoutWindow?.refreshEditorBarState()
    }
    
    func windowDidMove(_ notification: Notification) {
        sectionWindow?.layoutWindow?.refreshEditorBarState()
    }
}

class EditorSectionWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override var areCursorRectsEnabled: Bool { true }
}

class SectionWindow: Hashable, ObservableObject {
    @Published var number: Int = 0
    @Published var isHovered: Bool = false
    @Published var windowSize: CGSize = .zero
    
    var editorWindow: NSWindow!
    weak var layoutWindow: LayoutWindow!
    var window: NSWindow!
    var sectionConfig: SectionConfig
    var editorWindowDelegate: EditorSectionWindowDelegate?
    
    var isEditing: Bool { layoutWindow?.isEditing ?? false }
    
    private var disposed = false

    init(number: Int, layoutWindow: LayoutWindow, sectionConfig: SectionConfig, onDelete: @escaping ((SectionWindow) -> Void)) {
        self.number = number
        self.sectionConfig = sectionConfig
        self.layoutWindow = layoutWindow
        
        let contentRect = sectionConfig.getRect()
        self.windowSize = contentRect.size

        window = NSWindow(contentRect: contentRect,
                          styleMask: [.borderless],
                          backing: .buffered,
                          defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.title = "Macsy Section"
        window.contentView = NSHostingView(rootView: SectionView(sectionWindow: self))
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .statusBar - 2

        layoutWindow.window.addChildWindow(window, ordered: .above)
        
        editorWindow = EditorSectionWindow(contentRect: contentRect,
                                           styleMask: [.resizable, .fullSizeContentView, .titled, .unifiedTitleAndToolbar],
                                           backing: .buffered,
                                           defer: false)
        editorWindow.title = ""
        editorWindow.isOpaque = true
        editorWindow.backgroundColor = .clear
        editorWindow.titlebarAppearsTransparent = true
        editorWindow.isMovableByWindowBackground = true
        editorWindow.level = .statusBar - 1
        editorWindow.hasShadow = true
        editorWindow.acceptsMouseMovedEvents = true
        
        editorWindow.contentView?.wantsLayer = true
        editorWindow.contentView?.layer?.cornerRadius = 7
        
        editorWindow.standardWindowButton(.closeButton)?.isEnabled = false
        editorWindow.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        editorWindow.standardWindowButton(.zoomButton)?.isEnabled = true
        
        editorWindow.standardWindowButton(.closeButton)?.isHidden = false
        editorWindow.standardWindowButton(.miniaturizeButton)?.isHidden = false
        editorWindow.standardWindowButton(.zoomButton)?.isHidden = false
        
        let editorSectionView = EditorSectionView(
            onDelete: { [weak self] in
                guard let self, !self.disposed else { return }
                onDelete(self)
            },
            sectionWindow: self,
            number: number
        )
        editorWindow.contentView = NSHostingView(rootView: editorSectionView)
        
        editorWindowDelegate = EditorSectionWindowDelegate(sectionWindow: self)
        editorWindow.delegate = editorWindowDelegate
        
        layoutWindow.window.addChildWindow(editorWindow, ordered: .above)
        
        window.orderOut(nil)
        editorWindow.orderOut(nil)
    }
    
    func dispose() {
        guard !disposed else { return }
        disposed = true
        editorWindow.delegate = nil
        editorWindowDelegate = nil
        for child in [window, editorWindow].compactMap({ $0 }) {
            child.parent?.removeChildWindow(child)
            child.orderOut(nil)
            child.contentView = nil
            child.isReleasedWhenClosed = false
            child.close()
        }
        layoutWindow = nil
    }

    func reset(sectionConfig: SectionConfig) {
        guard !disposed else { return }
        number = sectionConfig.number!
        self.sectionConfig = sectionConfig
        
        let contentRect = sectionConfig.getRect()
        window.setFrame(contentRect, display: true, animate: false)
        editorWindow.setFrame(contentRect, display: true, animate: false)
        windowSize = contentRect.size
        
        editorWindowDelegate?.originalScreen = editorWindow.screen
    }
    
    func getBounds(for screen: NSScreen? = nil) -> SectionBounds {
        let screenSize = (screen ?? NSScreen.main)!.frame
        let screenOrigin = (screen ?? NSScreen.main)!.frame.origin
        
        return SectionBounds(
            widthPercentage: window.frame.width / screenSize.width,
            heightPercentage: window.frame.height / screenSize.height,
            xPercentage: (window.frame.minX - screenOrigin.x) / screenSize.width,
            yPercentage: (window.frame.minY - screenOrigin.y) / screenSize.height
        )
    }
    
    func startEditing() {
        editorWindowDelegate?.originalScreen = editorWindow.screen
        editorWindow.orderFront(nil)
        editorWindow.level = .statusBar - 1
        window.orderOut(nil)
    }
    
    func stopEditing() {
        editorWindow.orderOut(nil)
    }
    
    static func == (lhs: SectionWindow, rhs: SectionWindow) -> Bool {
        lhs.number == rhs.number
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(number)
    }
}

private extension View {
    @ViewBuilder
    func accessoryBarButtonStyleIfAvailable() -> some View {
        if #available(macOS 14.0, *) {
            self.buttonStyle(AccessoryBarButtonStyle())
        } else {
            self
        }
    }
}

struct EditorBarView: View {
    @ObservedObject var layoutWindow: LayoutWindow
    
    var onNewSection: () -> Void
    var onSmartPadding: () -> Void
    var onSave: () -> Void
    var onCancel: () -> Void
    
    
    var isSmartGapEnabled: Bool {
        _ = layoutWindow.zoneLayoutVersion
        return layoutWindow.hasAnyAdjacentZones()
    }
    
    var body: some View {
        HStack {
            Spacer()
            Button(action: {
                onNewSection()
            }) {
                HStack {
                    Image(systemName: "plus")
                    Text(verbatim: AppLanguage.localized("New Zone"))
                }
            }
            .frame(maxHeight: .infinity)
            .accessoryBarButtonStyleIfAvailable()
            Divider()
            Button(action: {
                onSmartPadding()
            }) {
                HStack {
                    if let image = NSImage(named: "smart-padding") {
                        Image(nsImage: image)
                            .renderingMode(.template)
                    }
                    Text(verbatim: AppLanguage.localized("Add Smart Gap"))
                }
            }
            .frame(maxHeight: .infinity)
            .accessoryBarButtonStyleIfAvailable()
            .disabled(!isSmartGapEnabled)
            Divider()
            Button(action: onSave) {
                HStack {
                    Image(systemName: "checkmark")
                    Text(verbatim: AppLanguage.localized("Save"))
                }
            }
            .frame(maxHeight: .infinity)
            .accessoryBarButtonStyleIfAvailable()
            Divider()
            Button(action: onCancel) {
                HStack {
                    Image(systemName: "xmark")
                    Text(verbatim: AppLanguage.localized("Cancel"))
                }
            }
            .frame(maxHeight: .infinity)
            .accessoryBarButtonStyleIfAvailable()
            Spacer()
        }
        .frame(height: 50)
        .padding(.horizontal, 15)
        .fixedSize(horizontal: false, vertical: true)
        .background(BlurredWindowBackground(material: .hudWindow, blendingMode: .behindWindow).cornerRadius(26).padding(.horizontal, 7))

    }
}

struct LayoutView: View {
    var sections: [SectionView]

    var body: some View {
        ZStack {
            ForEach(0..<sections.count, id: \.self) { index in
                sections[index]
            }
        }
    }
}

func macssyStartEditing() { startEditing() }
func macsyStopEditing() { stopEditing() }

class LayoutWindow: ObservableObject {
    var name: String
    var sectionConfigs: [Int:SectionConfig] = [:]
    
    var window: NSWindow
    var sectionWindows: [SectionWindow] = []
    var editorBarWindow: NSWindow
    var editorBarHostingView: NSHostingView<EditorBarView>?
    
    var isEditing: Bool = false
    
    var unsavedNewSectionWindows: [SectionWindow] = []
    var unsavedNewSectionConfigs: [Int:SectionConfig] = [:]
    var unsavedRemovedSectionWindows: [SectionWindow] = []
    
    var sectionResizers: [SnapResizer] = []
    
    var mouseMonitor: Any?
    var snapResizerProximityThreshold: CGFloat { appSettings.snapResizeThreshold }
    
    var activeSnapResizers: [String: SnapResizer] = [:]
    
    @Published var zoneLayoutVersion: Int = 0

    var nextNumber: Int {
        // Never recycle a committed zone's number during the same edit.
        let occupied = Array(sectionConfigs.keys) + Array(unsavedNewSectionConfigs.keys)
            + unsavedRemovedSectionWindows.map { $0.number }
        return (occupied.max() ?? 0) + 1
    }
    
    var isShown = false
    private var visibilityRevision = UUID()
    private var editingRevision: UUID?

    init(name: String, sectionConfigs: [SectionConfig]) {
        self.name = name
        
        let focusedScreen = getFocusedScreen()
        let screenSize = focusedScreen?.frame ?? NSRect(x: 0, y: 0, width: 800, height: 600)

        window = NSWindow(contentRect: screenSize,
                          styleMask: [.borderless],
                          backing: .buffered,
                          defer: false)
        window.title = "Macsy Layout"
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.isMovableByWindowBackground = false
        
        editorBarWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 100),
                                         styleMask: [.resizable, .fullSizeContentView],
                                         backing: .buffered,
                                         defer: false)
        editorBarWindow.title = "Macsy Seciton Editor Bar"
        editorBarWindow.isOpaque = false
        editorBarWindow.backgroundColor = .clear
        editorBarWindow.titlebarAppearsTransparent = true
        editorBarWindow.isMovableByWindowBackground = true
        
        let hostingView = NSHostingView(rootView: EditorBarView(
            layoutWindow: self, 
            onNewSection: { [weak self] in self?.onNewSection() },
            onSmartPadding: { [weak self] in
                self?.applySmartPadding()
            },
            onSave: { [weak self] in self?.onSave() },
            onCancel: { [weak self] in self?.onCancel() }
        ))
        editorBarWindow.contentView = hostingView
        editorBarHostingView = hostingView
        
        let fittingSize = hostingView.fittingSize
        editorBarWindow.setContentSize(fittingSize)
        
        editorBarWindow.orderOut(nil)
        editorBarWindow.level = .statusBar + 1
        
        var numberI = 1
        
        for i in 0..<sectionConfigs.count {
            let sectionConfig = sectionConfigs[i]
            let sectionWindow = SectionWindow(number: sectionConfig.number!, layoutWindow: self, sectionConfig: sectionConfig, onDelete: { [weak self] section in self?.onSectionDelete(unowned: section) })
            
            self.sectionConfigs[sectionConfig.number!] = sectionConfig
            sectionWindows.append(sectionWindow)
            
            if sectionConfig.number! > numberI {
                numberI = sectionConfig.number!
            }
        }
        
        window.orderOut(nil)
        editorBarWindow.orderOut(nil)
        
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMoved(event: event)
        }
    }
    
    deinit {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
    
    func hasAnyAdjacentZones() -> Bool {
        let adjacencyThreshold: CGFloat = 10
        let screenFrame = window.frame
        
        for sectionWindow in sectionWindows {
            let originalFrame = sectionWindow.editorWindow.frame
            
            let left = originalFrame.minX
            let right = originalFrame.maxX
            let top = originalFrame.maxY
            let bottom = originalFrame.minY
            
            if abs(left - screenFrame.minX) <= adjacencyThreshold ||
               abs(right - screenFrame.maxX) <= adjacencyThreshold ||
               abs(top - screenFrame.maxY) <= adjacencyThreshold ||
               abs(bottom - screenFrame.minY) <= adjacencyThreshold {
                return true
            }
            
            for otherWindow in sectionWindows {
                guard otherWindow !== sectionWindow else { continue }
                
                let otherFrame = otherWindow.editorWindow.frame
                let otherLeft = otherFrame.minX
                let otherRight = otherFrame.maxX
                let otherTop = otherFrame.maxY
                let otherBottom = otherFrame.minY
                
                if abs(left - otherRight) <= adjacencyThreshold {
                    let overlapTop = min(top, otherTop)
                    let overlapBottom = max(bottom, otherBottom)
                    if overlapTop > overlapBottom {
                        return true
                    }
                }
                
                if abs(right - otherLeft) <= adjacencyThreshold {
                    let overlapTop = min(top, otherTop)
                    let overlapBottom = max(bottom, otherBottom)
                    if overlapTop > overlapBottom {
                        return true
                    }
                }
                
                if abs(top - otherBottom) <= adjacencyThreshold {
                    let overlapLeft = max(left, otherLeft)
                    let overlapRight = min(right, otherRight)
                    if overlapRight > overlapLeft {
                        return true
                    }
                }
                
                if abs(bottom - otherTop) <= adjacencyThreshold {
                    let overlapLeft = max(left, otherLeft)
                    let overlapRight = min(right, otherRight)
                    if overlapRight > overlapLeft {
                        return true
                    }
                }
            }
        }
        
        return false
    }
    
    func applySmartPadding() {
        let padding: CGFloat = 4
        let adjacencyThreshold: CGFloat = 10
        
        let screenFrame = window.frame
        
        for sectionWindow in sectionWindows {
            let originalFrame = sectionWindow.editorWindow.frame
            var newFrame = originalFrame
            
            
            let left = originalFrame.minX
            let right = originalFrame.maxX
            let top = originalFrame.maxY
            let bottom = originalFrame.minY
            
            let isAtScreenLeft = abs(left - screenFrame.minX) <= adjacencyThreshold
            let isAtScreenRight = abs(right - screenFrame.maxX) <= adjacencyThreshold
            let isAtScreenTop = abs(top - screenFrame.maxY) <= adjacencyThreshold
            let isAtScreenBottom = abs(bottom - screenFrame.minY) <= adjacencyThreshold
            
            var hasAdjacentLeft = isAtScreenLeft
            var hasAdjacentRight = isAtScreenRight
            var hasAdjacentTop = isAtScreenTop
            var hasAdjacentBottom = isAtScreenBottom
            
            for otherWindow in sectionWindows {
                guard otherWindow !== sectionWindow else { continue }
                
                let otherFrame = otherWindow.editorWindow.frame
                let otherLeft = otherFrame.minX
                let otherRight = otherFrame.maxX
                let otherTop = otherFrame.maxY
                let otherBottom = otherFrame.minY
                
                if !hasAdjacentLeft && abs(left - otherRight) <= adjacencyThreshold {
                    let overlapTop = min(top, otherTop)
                    let overlapBottom = max(bottom, otherBottom)
                    if overlapTop > overlapBottom {
                        hasAdjacentLeft = true
                    }
                }
                
                if !hasAdjacentRight && abs(right - otherLeft) <= adjacencyThreshold {
                    let overlapTop = min(top, otherTop)
                    let overlapBottom = max(bottom, otherBottom)
                    if overlapTop > overlapBottom {
                        hasAdjacentRight = true
                    }
                }
                
                if !hasAdjacentTop && abs(top - otherBottom) <= adjacencyThreshold {
                    let overlapLeft = max(left, otherLeft)
                    let overlapRight = min(right, otherRight)
                    if overlapRight > overlapLeft {
                        hasAdjacentTop = true
                    }
                }
                
                if !hasAdjacentBottom && abs(bottom - otherTop) <= adjacencyThreshold {
                    let overlapLeft = max(left, otherLeft)
                    let overlapRight = min(right, otherRight)
                    if overlapRight > overlapLeft {
                        hasAdjacentBottom = true
                    }
                }
            }
            
            let leftPadding: CGFloat = hasAdjacentLeft ? padding : 0
            let rightPadding: CGFloat = hasAdjacentRight ? padding : 0
            let topPadding: CGFloat = hasAdjacentTop ? padding : 0
            let bottomPadding: CGFloat = hasAdjacentBottom ? padding : 0
            
            newFrame.origin.x += leftPadding
            newFrame.origin.y += bottomPadding
            newFrame.size.width -= (leftPadding + rightPadding)
            newFrame.size.height -= (bottomPadding + topPadding)
            
            sectionWindow.editorWindow.setFrame(newFrame, display: true, animate: true)
            sectionWindow.window.setFrame(newFrame, display: true, animate: true)
        }
    }
    
    func updateEditorBarWindowSize() {
        guard let hostingView = editorBarHostingView else { return }
        let fittingSize = hostingView.fittingSize
        editorBarWindow.setContentSize(fittingSize)
    }
    
    func refreshEditorBarState() {
        zoneLayoutVersion += 1
    }
    
    func handleMouseMoved(event: NSEvent) {
        guard appSettings.showSnapResizersOnHover,
              appSettings.snapResize,
              !isFitting, !isEditing, !isSnapResizing,
              userLayouts.currentLayout.materializedLayoutWindow === self
        else { return }

        debugLog("LayoutWindow.handleMouseMoved(): currentLayout: \(userLayouts.currentLayout.name)")
        
        let mouseLocation = NSEvent.mouseLocation
        guard let screen = getFocusedScreen(), screen.frame.contains(mouseLocation) else {
            if !isShown { hideImmediately() }
            return
        }
        // Hidden overlays can retain frames from another display. Derive
        // hover geometry from committed normalized zones on this display.
        let resizerRectsWithInfo = calculateSnapResizerRectsWithInfo(on: screen)

        debugLog("resizerRectsWithInfo: \(resizerRectsWithInfo.map { rectKey($0.rect) })")

        let proximityRects = resizerRectsWithInfo.filter {
            $0.rect.insetBy(dx: -snapResizerProximityThreshold,
                            dy: -snapResizerProximityThreshold)
                .contains(mouseLocation) && hasVisibleSnappedWindow(in: $0.relatedSections)
        }
        var newActiveKeys: Set<String> = []
        
        for info in proximityRects {
            let key = rectKey(info.rect)
            
            newActiveKeys.insert(key)
            
            if activeSnapResizers[key] == nil {
                let snapResizer = SnapResizer(width: info.rect.width,
                                              height: info.rect.height,
                                              relatedSections: info.relatedSections,
                                              mode: info.mode,
                                              isMouseOverResizer: true)
                
                snapResizer.setFrame(info.rect, display: true, animate: false)
                snapResizer.alphaValue = 0
                snapResizer.orderFront(nil)

                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.35
                    snapResizer.animator().alphaValue = 1
                }
                
                sectionResizers.append(snapResizer)
                activeSnapResizers[key] = snapResizer
            }
        }
        
        for (key, snapResizer) in activeSnapResizers {
            if !newActiveKeys.contains(key) {
                snapResizer.retire()
            } else if !snapResizer.isVisible {
                snapResizer.alphaValue = 1
                snapResizer.orderFront(nil)
            }
        }
        
        activeSnapResizers = activeSnapResizers.filter { newActiveKeys.contains($0.key) }
        for resizer in sectionResizers where !activeSnapResizers.values.contains(where: { $0 === resizer }) {
            resizer.retire()
        }
        sectionResizers = sectionResizers.filter { resizer in
            activeSnapResizers.values.contains(where: { $0 === resizer })
        }
    }

    func rectKey(_ rect: NSRect) -> String {
        return String(format: "%.1f,%.1f,%.1f,%.1f", rect.origin.x, rect.origin.y, rect.size.width, rect.size.height)
    }

    func hasVisibleSnappedWindow(in relatedSections: [RelatedSection]) -> Bool {
        guard let screen = getFocusedScreen(), let screenNumber = getScreenNumber(screen: screen),
              let space = SpaceLayoutPreferences.getSpaceContext(on: screen) else { return false }
        let onScreenWindowIDs: Set<UInt32> = {
            guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
                return []
            }
            var ids = Set<UInt32>()
            for info in windowList {
                if let windowId = info[kCGWindowNumber as String] as? UInt32 {
                    ids.insert(windowId)
                }
            }
            return ids
        }()

        debugLog("onScreenWindowIDs: \(onScreenWindowIDs)")

        let sectionNumbers = Set(relatedSections.map { $0.sectionWindow.number })

        for (windowId, sectionNumber) in PlacedWindows.windows {
            guard sectionNumbers.contains(sectionNumber), PlacedWindows.canLinkedResize(windowId: windowId) else { continue }
            guard PlacedWindows.layouts[windowId] == name,
                  PlacedWindows.screens[windowId] == screenNumber,
                  PlacedWindows.spaceIDs[windowId] == space.id,
                  PlacedWindows.isVerifiedMember(windowId: windowId),
                  onScreenWindowIDs.contains(windowId),
                  let element = assignedWindowInActiveScope(windowId: windowId, screenNumber: screenNumber, spaceID: space.id),
                  let geometry = getElementSizeAndPosition(element: element),
                  SnapFitPolicy.usableTarget(CGRect(origin: geometry.position, size: geometry.size), within: visibleAXRect(on: screen)) != nil else { continue }

            do {
                var minimizedValue: AnyObject?
                if AXUIElementCopyAttributeValue(element, kAXMinimizedAttribute as CFString, &minimizedValue) == .success,
                   let isMinimized = minimizedValue as? Bool, isMinimized {
                    continue
                }

                var pidValue: pid_t = 0
                AXUIElementGetPid(element, &pidValue)
                if let app = NSRunningApplication(processIdentifier: pidValue), app.isHidden {
                    continue
                }
            }

            if let wList = CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(windowId)) as? [[String: Any]],
               let wInfo = wList.first,
               let alpha = wInfo[kCGWindowAlpha as String] as? CGFloat,
               alpha <= 0 {
                continue
            }

            return true
        }

        return false
    }

    func calculateSnapResizerRectsWithInfo(on screen: NSScreen) -> [(rect: NSRect, relatedSections: [RelatedSection], mode: SnapResizerMode)] {
        var result: [(rect: NSRect, relatedSections: [RelatedSection], mode: SnapResizerMode)] = []
        let verticalButtonWidth: CGFloat = 8
        let verticalButtonHeight: CGFloat = 50
        let horizontalButtonWidth: CGFloat = 50
        let horizontalButtonHeight: CGFloat = 8
        
        for sectionWindow in sectionWindows {
            let sectionFrame = (SnapFitPolicy.usableTarget(sectionWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) ?? .zero)
            guard SnapFitPolicy.valid(sectionFrame) else { continue }
            for otherSectionWindow in sectionWindows where otherSectionWindow !== sectionWindow {
                let otherSectionFrame = (SnapFitPolicy.usableTarget(otherSectionWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) ?? .zero)
                guard SnapFitPolicy.valid(otherSectionFrame) else { continue }
                let sectionRight = sectionFrame.maxX
                let sectionTop = sectionFrame.minY
                let sectionBottom = sectionFrame.maxY
                let otherLeft = otherSectionFrame.minX
                let otherTop = otherSectionFrame.minY
                let otherBottom = otherSectionFrame.maxY
                
                if abs(sectionRight - otherLeft) <= appSettings.snapResizeThreshold &&
                    (abs(sectionTop - otherTop) <= appSettings.snapResizeThreshold || abs(sectionBottom - otherBottom) <= appSettings.snapResizeThreshold)
                {
                    let buttonX = ((sectionRight + otherLeft) / 2) - (verticalButtonWidth / 2)
                    let topY = min(sectionFrame.maxY, otherSectionFrame.maxY)
                    let bottomY = max(sectionFrame.minY, otherSectionFrame.minY)
                    let buttonY = ((topY + bottomY) / 2) - (verticalButtonHeight / 2)
                    let xGap = abs(sectionRight - otherLeft)
                    let xGapToButton: CGFloat = xGap / 2
                    var relatedSections: [RelatedSection] = []
                    for possibleRelatedWindow in sectionWindows {
                        let possibleFrame = (SnapFitPolicy.usableTarget(possibleRelatedWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) ?? .zero)
                        guard SnapFitPolicy.valid(possibleFrame) else { continue }
                        if abs(sectionRight - possibleFrame.minX) <= appSettings.snapResizeThreshold ||
                            abs(otherLeft - possibleFrame.maxX) <= appSettings.snapResizeThreshold {
                            relatedSections.append(.init(sectionWindow: possibleRelatedWindow,
                                                         direction: (possibleFrame.minX + (possibleFrame.width / 2)) < buttonX ? .left : .right,
                                                         gapToButton: xGapToButton))
                        }
                    }
                    let rect = NSRect(x: buttonX, y: buttonY, width: verticalButtonWidth, height: verticalButtonHeight)
                    result.append((rect, relatedSections, .vertical))
                }
            }
            for otherSectionWindow in sectionWindows where otherSectionWindow !== sectionWindow {
                let otherSectionFrame = (SnapFitPolicy.usableTarget(otherSectionWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) ?? .zero)
                guard SnapFitPolicy.valid(otherSectionFrame) else { continue }
                let sectionLeft = sectionFrame.minX
                let sectionRight = sectionFrame.maxX
                let sectionBottom = sectionFrame.minY
                let otherLeft = otherSectionFrame.minX
                let otherRight = otherSectionFrame.maxX
                let otherTop = otherSectionFrame.maxY
                
                if abs(sectionBottom - otherTop) <= appSettings.snapResizeThreshold &&
                   (abs(sectionLeft - otherLeft) <= appSettings.snapResizeThreshold || abs(sectionRight - otherRight) <= appSettings.snapResizeThreshold)
                {
                    let buttonY = ((sectionBottom + otherTop) / 2) - (horizontalButtonHeight / 2)
                    let leftX = min(sectionFrame.maxX, otherSectionFrame.maxX)
                    let rightX = max(sectionFrame.minX, otherSectionFrame.minX)
                    let buttonX = ((leftX + rightX) / 2) - (horizontalButtonWidth / 2)
                    let yGap = abs(sectionBottom - otherTop)
                    let yGapToButton: CGFloat = yGap / 2
                    var relatedSections: [RelatedSection] = []
                    for possibleRelatedWindow in sectionWindows {
                        let possibleFrame = (SnapFitPolicy.usableTarget(possibleRelatedWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) ?? .zero)
                        guard SnapFitPolicy.valid(possibleFrame) else { continue }
                        if abs(sectionBottom - possibleFrame.maxY) <= appSettings.snapResizeThreshold ||
                           abs(otherTop - possibleFrame.minY) <= appSettings.snapResizeThreshold
                        {
                            relatedSections.append(.init(sectionWindow: possibleRelatedWindow,
                                                         direction: (possibleFrame.minY + (possibleFrame.height / 2)) < buttonY ? .bottom : .top,
                                                         gapToButton: yGapToButton))
                        }
                    }
                    let rect = NSRect(x: buttonX, y: buttonY, width: horizontalButtonWidth, height: horizontalButtonHeight)
                    result.append((rect, relatedSections, .horizontal))
                }
            }
        }
        return result
    }
    
    func onSectionDelete(unowned sectionWindow: SectionWindow) {
        let number = sectionWindow.number
        
        sectionWindow.window.orderOut(nil)
        sectionWindow.editorWindow.orderOut(nil)
        
        let isUnsaved = unsavedNewSectionWindows.contains(where: { $0.number == number })
        
        if !isUnsaved {
            unsavedRemovedSectionWindows.append(sectionWindow)
        } else {
            sectionWindow.dispose()
        }
        
        sectionConfigs.removeValue(forKey: number)
        unsavedNewSectionConfigs.removeValue(forKey: number)
        
        sectionWindows.removeAll { $0.number == number }
        unsavedNewSectionWindows.removeAll { $0.number == number }
        
        refreshEditorBarState()
    }
    
    func onNewSection() {
        let number = nextNumber
        var newSectionConfig = SectionConfig.defaultSection
        newSectionConfig.number = number
        let sectionWindow = SectionWindow(number: number, layoutWindow: self, sectionConfig: newSectionConfig, onDelete: { [weak self] section in self?.onSectionDelete(unowned: section) })
        sectionWindows.append(sectionWindow)
        
        sectionWindow.editorWindow.orderFront(nil)
        
        unsavedNewSectionWindows.append(sectionWindow)
        unsavedNewSectionConfigs[sectionWindow.number] = newSectionConfig
        
        refreshEditorBarState()
    }
    
    func onSave() {
        guard isEditing, let layout = userLayouts.layouts[name],
              layout === userLayouts.currentLayout, layout.materializedLayoutWindow === self,
              layout.geometryRevision == editingRevision,
              !sectionWindows.isEmpty else { return }

        // Stage a complete numbered snapshot; no mutation of the committed
        // layout, assignment ledger or draft until persistence succeeds.
        var configs: [Int: SectionConfig] = [:]
        var mapping: [Int: Int] = [:]
        let ordered = sectionWindows.sorted { $0.number < $1.number }
        for (index, section) in ordered.enumerated() {
            let oldNumber = section.number
            let frame = section.editorWindow.frame
            guard let screen = section.editorWindow.screen,
                  SnapFitPolicy.valid(frame), SnapFitPolicy.valid(screen.frame),
                  var config = unsavedNewSectionConfigs[oldNumber] ?? sectionConfigs[oldNumber],
                  mapping[oldNumber] == nil else { return }
            let number = index + 1
            config.number = number
            config.widthPercentage = frame.width / screen.frame.width
            config.heightPercentage = frame.height / screen.frame.height
            config.xPercentage = (frame.minX - screen.frame.minX) / screen.frame.width
            config.yPercentage = (frame.minY - screen.frame.minY) / screen.frame.height
            configs[number] = config
            mapping[oldNumber] = number
        }
        guard userLayouts.persistZoneEdit(name: name, configs: configs) else { return }
        for section in ordered {
            if let number = mapping[section.number], let config = configs[number] {
                section.reset(sectionConfig: config)
            }
        }
        layout.sectionConfigs = configs
        reconcileLayoutAssignments(layoutName: name, sectionMapping: mapping)
        for removed in unsavedRemovedSectionWindows {
            removed.dispose()
        }
        unsavedNewSectionConfigs.removeAll()
        unsavedNewSectionWindows.removeAll()
        unsavedRemovedSectionWindows.removeAll()
        macsyStopEditing()
    }

    func onCancel() {
        macsyStopEditing()
    }
    
    func show(showLayouts: Bool = true, showSnapResizers: Bool = false, showSwitcher: Bool = true) {
        let wasShwon = isShown
        visibilityRevision = UUID()
        isShown = true

        if appSettings.enableLayoutSwitcher && showLayouts && showSwitcher,
           let snapScreen = getFocusedScreen() {
            layoutSwitcherPanel.show(on: snapScreen)
        }
        
        if !wasShwon {
            window.alphaValue = 0
            window.orderFront(nil)
            
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                window.animator().alphaValue = 1
            }
        } else {
            window.alphaValue = 1
            window.orderFront(nil)
        }
        
        editorBarWindow.orderOut(nil)
        
        if showLayouts {
            if let focusedScreen = getFocusedScreen() {
                window.setFrame(focusedScreen.visibleFrame, display: true, animate: false)
            }
            
            let sortedSectionWindows = sectionWindows.sorted { 
                let frame1 = $0.window.frame
                let frame2 = $1.window.frame
                return (frame1.width * frame1.height) > (frame2.width * frame2.height)
            }
            
            for sectionWindow in sortedSectionWindows {
                sectionWindow.editorWindow.orderOut(nil)
                sectionWindow.reset(sectionConfig: sectionWindow.sectionConfig)
                // Use the same usable area as the AX snap target; editor geometry remains raw.
                if let screen = getFocusedScreen() {
                    guard let shown = SnapFitPolicy.usableTarget(sectionWindow.sectionConfig.getRect(on: screen), within: screen.visibleFrame) else {
                        sectionWindow.window.orderOut(nil)
                        continue
                    }
                    sectionWindow.window.setFrame(shown, display: true, animate: false)
                }
                sectionWindow.window.alphaValue = 0
                
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.35
                    sectionWindow.window.animator().alphaValue = 1
                }
                
                sectionWindow.window.orderFrontRegardless()
            }
            
            for sectionResizer in sectionResizers {
                sectionResizer.alphaValue = 0
                sectionResizer.orderFront(nil)
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.35
                    sectionResizer.animator().alphaValue = 1
                }
            }
        }
        
        if appSettings.snapResize && showSnapResizers {
            let verticalButtonWidth: CGFloat = 8
            let verticalButtonHeight: CGFloat = 50
            let horizontalButtonWidth: CGFloat = 50
            let horizontalButtonHeight: CGFloat = 8
            
            for resizer in sectionResizers where !resizer.isMouseOverResizer { resizer.retire() }
            sectionResizers = sectionResizers.filter { $0.isMouseOverResizer }
            
            for sectionWindow in sectionWindows {
                let sectionFrame = sectionWindow.window.frame
                for otherSectionWindow in sectionWindows where otherSectionWindow !== sectionWindow {
                    let otherSectionFrame = otherSectionWindow.window.frame
                    let sectionRight = sectionFrame.maxX
                    let sectionTop = sectionFrame.minY
                    let sectionBottom = sectionFrame.maxY
                    let otherLeft = otherSectionFrame.minX
                    let otherTop = otherSectionFrame.minY
                    let otherBottom = otherSectionFrame.maxY
                    
                    if abs(sectionRight - otherLeft) <= appSettings.snapResizeThreshold &&
                        (abs(sectionTop - otherTop) <= appSettings.snapResizeThreshold || abs(sectionBottom - otherBottom) <= appSettings.snapResizeThreshold)
                    {
                        let buttonX = ((sectionRight + otherLeft) / 2) - (verticalButtonWidth / 2)
                        let topY = min(sectionFrame.maxY, otherSectionFrame.maxY)
                        let bottomY = max(sectionFrame.minY, otherSectionFrame.minY)
                        let buttonY = ((topY + bottomY) / 2) - (verticalButtonHeight / 2)
                        let xGap = abs(sectionRight - otherLeft)
                        let xGapToButton: CGFloat = xGap / 2
                        var relatedSections: [RelatedSection] = []
                        for possibleRelatedWindow in sectionWindows {
                            let possibleFrame = possibleRelatedWindow.window.frame
                            if abs(sectionRight - possibleFrame.minX) <= appSettings.snapResizeThreshold ||
                                abs(otherLeft - possibleFrame.maxX) <= appSettings.snapResizeThreshold {
                                relatedSections.append(.init(sectionWindow: possibleRelatedWindow,
                                                             direction: (possibleFrame.minX + (possibleFrame.width / 2)) < buttonX ? .left : .right,
                                                             gapToButton: xGapToButton))
                            }
                        }
                        
                        guard hasVisibleSnappedWindow(in: relatedSections) else { continue }
                        
                        let sectionResizer = SnapResizer(width: verticalButtonWidth,
                                                         height: verticalButtonHeight,
                                                         relatedSections: relatedSections,
                                                         mode: .vertical)
                        sectionResizer.setFrame(NSRect(x: buttonX, y: buttonY, width: verticalButtonWidth, height: verticalButtonHeight), display: true, animate: false)
                        sectionResizer.alphaValue = 0
                        sectionResizer.orderFront(nil)
                        
                        NSAnimationContext.runAnimationGroup { context in
                            context.duration = 0.35
                            sectionResizer.animator().alphaValue = 1
                        }
                        
                        sectionResizers.append(sectionResizer)
                    }
                }
                
                for otherSectionWindow in sectionWindows where otherSectionWindow !== sectionWindow {
                    let otherSectionFrame = otherSectionWindow.window.frame
                    let sectionLeft = sectionFrame.minX
                    let sectionRight = sectionFrame.maxX
                    let sectionBottom = sectionFrame.minY
                    let otherLeft = otherSectionFrame.minX
                    let otherRight = otherSectionFrame.maxX
                    let otherTop = otherSectionFrame.maxY
                    
                    if abs(sectionBottom - otherTop) <= appSettings.snapResizeThreshold &&
                       (abs(sectionLeft - otherLeft) <= appSettings.snapResizeThreshold || abs(sectionRight - otherRight) <= appSettings.snapResizeThreshold)
                    {
                        let buttonY = ((sectionBottom + otherTop) / 2) - (horizontalButtonHeight / 2)
                        let leftX = min(sectionFrame.maxX, otherSectionFrame.maxX)
                        let rightX = max(sectionFrame.minX, otherSectionFrame.minX)
                        let buttonX = ((leftX + rightX) / 2) - (horizontalButtonWidth / 2)
                        let yGap = abs(sectionBottom - otherTop)
                        let yGapToButton: CGFloat = yGap / 2
                        var relatedSections: [RelatedSection] = []
                        
                        for possibleRelatedWindow in sectionWindows {
                            let possibleFrame = possibleRelatedWindow.window.frame
                            if abs(sectionBottom - possibleFrame.maxY) <= appSettings.snapResizeThreshold ||
                               abs(otherTop - possibleFrame.minY) <= appSettings.snapResizeThreshold
                            {
                                relatedSections.append(.init(sectionWindow: possibleRelatedWindow,
                                                             direction: (possibleFrame.minY + (possibleFrame.height / 2)) < buttonY ? .bottom : .top,
                                                             gapToButton: yGapToButton))
                            }
                        }
                        
                        guard hasVisibleSnappedWindow(in: relatedSections) else { continue }
                        
                        let sectionResizer = SnapResizer(width: horizontalButtonWidth, height: horizontalButtonHeight, relatedSections: relatedSections, mode: .horizontal)
                        sectionResizer.setFrame(NSRect(x: buttonX, y: buttonY, width: horizontalButtonWidth, height: horizontalButtonHeight), display: true, animate: false)
                        sectionResizer.alphaValue = 0
                        sectionResizer.orderFront(nil)
                        
                        NSAnimationContext.runAnimationGroup { context in
                            context.duration = 0.35
                            sectionResizer.animator().alphaValue = 1
                        }
                        
                        sectionResizers.append(sectionResizer)
                    }
                }
            }
        }
    }

    // Synchronous hard hide for selection/topology changes. Unlike the
    // animated hide, this also invalidates every tracked hover control.
    func hideImmediately() {
        cancelLinkedResize(for: self)
        visibilityRevision = UUID()
        isShown = false
        let controls = sectionResizers + Array(activeSnapResizers.values)
        sectionResizers.removeAll()
        activeSnapResizers.removeAll()
        for control in controls { control.retire() }
        for section in sectionWindows {
            section.isHovered = false
            section.window.orderOut(nil)
            section.editorWindow.orderOut(nil)
        }
        window.orderOut(nil)
        editorBarWindow.orderOut(nil)
    }

    func hide() {
        cancelLinkedResize(for: self)
        let revision = UUID()
        visibilityRevision = revision
        isShown = false
        layoutSwitcherPanel.hide()
        
        // Dispose synchronously before removing tracking.
        for sectionResizer in sectionResizers {
            if sectionResizer.isMouseOverResizer {
                sectionResizer.orderOut(nil)
            } else {
                sectionResizer.retire()
            }
        }
        sectionResizers = sectionResizers.filter { $0.isMouseOverResizer }
        
        for sectionWindow in sectionWindows {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.35
                sectionWindow.window.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self, self.visibilityRevision == revision, !self.isShown else { return }
                sectionWindow.window.orderOut(nil)
                sectionWindow.editorWindow.orderOut(nil)
            })
        }
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.35
            window.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, self.visibilityRevision == revision, !self.isShown else { return }
            self.window.orderOut(nil)
        })
        
        editorBarWindow.orderOut(nil)
    }
    
    func startEditing() {
        cancelLinkedResize(for: self)
        visibilityRevision = UUID()
        editingRevision = userLayouts.layouts[name]?.geometryRevision
        isEditing = true
        
        sectionWindows.sort {
            let frame1 = $0.window.frame
            let frame2 = $1.window.frame
            return (frame1.width * frame1.height) > (frame2.width * frame2.height)
        }
        
        window.orderFront(nil)
        
        if let focusedScreen = getFocusedScreen() {
            window.setFrame(focusedScreen.visibleFrame, display: true, animate: false)
            
            for sectionWindow in sectionWindows {
                sectionWindow.startEditing()
                sectionWindow.reset(sectionConfig: sectionWindow.sectionConfig)
            }
        } else {
            for sectionWindow in sectionWindows {
                sectionWindow.startEditing()
                sectionWindow.reset(sectionConfig: sectionWindow.sectionConfig)
            }
        }
        
        editorBarWindow.orderFront(nil)
        editorBarWindow.level = .statusBar + 1
        editorBarWindow.center()
    }
    
    func stopEditing() {
        isEditing = false
        editingRevision = nil
        
        for sectionWindow in sectionWindows {
            sectionWindow.stopEditing()
        }
        
        window.orderOut(nil)
        editorBarWindow.orderOut(nil)
        
        for sectionWindow in unsavedRemovedSectionWindows {
            let number = sectionWindow.number
            let sectionConfig = sectionWindow.sectionConfig
            
            sectionConfigs[number] = sectionConfig
            sectionWindows.append(sectionWindow)
        }
        
        unsavedRemovedSectionWindows.removeAll()
        
        for number in sectionConfigs.keys {
            let sectionConfig = sectionConfigs[number]
            guard let sectionConfig else { continue }
            let sectionWindow = sectionWindows.first(where: { $0.number == number })
            guard let sectionWindow else { continue }
            
            sectionWindow.reset(sectionConfig: sectionConfig)
        }
        
        for unsavedSectionWindow in unsavedNewSectionWindows {
            sectionWindows.removeAll(where: { $0 === unsavedSectionWindow })
            unsavedSectionWindow.dispose()
        }
        
        unsavedNewSectionConfigs.removeAll()
        unsavedNewSectionWindows.removeAll()
    }
    
    @discardableResult
    func toggleEditing() -> Bool {
        if !isEditing {
            macssyStartEditing()
        } else {
            macsyStopEditing()
        }
        return isEditing
    }
    
    func closeAllWindows() {
        cancelLinkedResize(for: self)
        visibilityRevision = UUID()
        isShown = false
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
            mouseMonitor = nil
        }
        let resizers = sectionResizers + Array(activeSnapResizers.values)
        sectionResizers.removeAll()
        activeSnapResizers.removeAll()
        for resizer in resizers { resizer.retire() }
        let sections = sectionWindows + unsavedNewSectionWindows + unsavedRemovedSectionWindows
        sectionWindows.removeAll()
        unsavedNewSectionWindows.removeAll()
        unsavedRemovedSectionWindows.removeAll()
        unsavedNewSectionConfigs.removeAll()
        for section in sections { section.dispose() }
        editorBarHostingView = nil
        editorBarWindow.contentView = nil
        window.contentView = nil
        window.isReleasedWhenClosed = false
        editorBarWindow.isReleasedWhenClosed = false
        window.close()
        editorBarWindow.close()
    }
}

enum RelatedSectionDirection {
    case left
    case right
    case top
    case bottom
}

class RelatedSection {
    let sectionWindow: SectionWindow
    let direction: RelatedSectionDirection
    let gapToButton: CGFloat
    
    init(sectionWindow: SectionWindow, direction: RelatedSectionDirection, gapToButton: CGFloat) {
        self.sectionWindow = sectionWindow
        self.direction = direction
        self.gapToButton = gapToButton
    }
}

enum SnapResizerMode {
    case vertical
    case horizontal
}

private weak var activeLinkedResizer: SnapResizer?

func cancelLinkedResize(for overlay: LayoutWindow? = nil) {
    guard let resizer = activeLinkedResizer else {
        if overlay == nil { isSnapResizing = false }
        return
    }
    if let overlay, !resizer.belongs(to: overlay) { return }
    resizer.cancelResizeSession(hideOverlay: overlay == nil)
}

class SnapResizer: NSWindow {
    var relatedSections: [RelatedSection] = []
    var mode: SnapResizerMode = .vertical
    
    var resizerX: CGFloat = 0
    var resizerY: CGFloat = 0
    
    var draggedOnce = false
    
    var resizeDelay = 0.1
    var resizeTask: DispatchWorkItem? = nil
    private var resizeSession: UUID?
    private var resizeLayout: UserLayout?
    private var resizeRevision: UUID?
    private var resizeScreenNumber: Int?
    private var resizeVisibleFrame: CGRect?
    private var resizeScreenFrame: CGRect?
    private var liveResizedIDs: Set<UInt32> = []
    private var resizeSpaceNumber: Int?
    private var resizeSpaceID: UInt64?
    private var retired = false

    func retire() {
        guard !retired else { return }
        retired = true
        cancelResizeSession(hideOverlay: false)
        orderOut(nil)
        contentView = nil
        relatedSections.removeAll()
        isReleasedWhenClosed = false
        close()
    }

    func belongs(to overlay: LayoutWindow) -> Bool {
        resizeLayout?.materializedLayoutWindow === overlay
    }

    func cancelResizeSession(hideOverlay: Bool) {
        guard resizeSession != nil else { return }
        let overlay = resizeLayout?.materializedLayoutWindow
        finishResizeSession()
        if hideOverlay { overlay?.hide() }
    }

    private func validResizeContext() -> (UserLayout, NSScreen)? {
        guard let layout = resizeLayout, let revision = resizeRevision,
              let number = resizeScreenNumber, let visible = resizeVisibleFrame,
              let full = resizeScreenFrame,
              userLayouts.layouts[layout.name] === layout,
              userLayouts.currentLayout === layout, layout.geometryRevision == revision,
              let screen = resolveScreen(screenNumber: number),
              let space = resizeSpaceID, SpaceLayoutPreferences.getSpaceContext(on: screen)?.id == space,
              activeLinkedResizer === self,
              SnapFitPolicy.matches(screen.visibleFrame, visible),
              SnapFitPolicy.matches(screen.frame, full) else { return nil }
        return (layout, screen)
    }

    private func finishResizeSession() {
        resizeTask?.cancel()
        resizeTask = nil
        // Immediate live writes have no completion. Never leave abandoned
        // windows marked pending or verified against an uncommitted layout.
        for id in liveResizedIDs where PlacedWindows.fitResults[id] == .pending && !hasPendingWindowSnap(windowId: id) {
            PlacedWindows.fitResults[id] = .failed
            PlacedWindows.verifiedFrames.removeValue(forKey: id)
        }
        liveResizedIDs.removeAll()
        resizeSession = nil
        resizeLayout = nil
        resizeRevision = nil
        resizeScreenNumber = nil
        resizeVisibleFrame = nil
        resizeScreenFrame = nil
        resizeSpaceNumber = nil
        resizeSpaceID = nil
        if activeLinkedResizer === self {
            activeLinkedResizer = nil
            isSnapResizing = false
        }
    }
    
    var isMouseOverResizer = false

    
    init(width: CGFloat, height: CGFloat, relatedSections: [RelatedSection], mode: SnapResizerMode, isMouseOverResizer: Bool = false) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                   styleMask: [.borderless],
                   backing: .buffered,
                   defer: false)
        
        self.mode = mode
        self.isMouseOverResizer = isMouseOverResizer
        
        isOpaque = false
        backgroundColor = .clear
        title = "Macsy Live Snap Resizer"
        hasShadow = true
        ignoresMouseEvents = false
        level = .statusBar + 1
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = false

        contentView = NSHostingView(rootView: SnapResizerView(relatedSections: relatedSections,
                                                              isMouseOverResizer: isMouseOverResizer,
                                                              mode: mode))
        
        self.relatedSections = relatedSections
    }
    
    override func mouseDown(with event: NSEvent) {
        guard !retired else { return }
        cancelLinkedResize()
        finishResizeSession()
        draggedOnce = false
        let layout = userLayouts.currentLayout
        guard layout.layoutType == .zone,
              let overlay = layout.materializedLayoutWindow,
              !relatedSections.isEmpty,
              relatedSections.allSatisfy({ $0.sectionWindow.layoutWindow === overlay && layout.sectionConfigs[$0.sectionWindow.number] != nil }),
              let screen = getFocusedScreen(), let number = getScreenNumber(screen: screen),
              let space = SpaceLayoutPreferences.getSpaceContext(on: screen),
              self.screen == screen else { return }
        resizeLayout = layout
        resizeRevision = layout.geometryRevision
        resizeScreenNumber = number
        resizeVisibleFrame = screen.visibleFrame
        resizeScreenFrame = screen.frame
        resizeSpaceNumber = space.number
        resizeSpaceID = space.id
        resizeSession = UUID()
        activeLinkedResizer = self
        isSnapResizing = true
        
        for sectionResizer in overlay.sectionResizers
        where sectionResizer !== self {
            sectionResizer.orderOut(nil)
        }
        
        resizerX = frame.origin.x
        resizerY = frame.origin.y
        
        if isSnapResizing && isMouseOverResizer {
            userLayouts.currentLayout.layoutWindow.show(showSwitcher: false)
        }
        
        for sectionWindow in (userLayouts.currentLayout.layoutWindow.sectionWindows.filter { sectionWindow in
            !relatedSections.contains(where: { $0.sectionWindow === sectionWindow })
        }) {
            sectionWindow.window.orderOut(nil)
        }
        
        layoutSwitcherPanel.hide()
    }
    
    override func mouseUp(with event: NSEvent) {
        guard resizeSession != nil else { return }
        resizeTask?.cancel()
        resizeTask = nil
        let overlay = resizeLayout?.materializedLayoutWindow
        defer {
            finishResizeSession()
            overlay?.hide()
        }
        guard draggedOnce, let (layout, screen) = validResizeContext(),
              let scopeScreen = resizeScreenNumber, let scopeSpace = resizeSpaceID,
              let scopeNumber = SpaceLayoutPreferences.getSpaceContext(on: screen)?.number else { return }

        // Compute every new zone from the same captured display before
        // mutating layout revision or resetting any overlay.
        let originalConfigs = layout.sectionConfigs
        var configs = originalConfigs
        for related in relatedSections {
            let section = related.sectionWindow
            guard let config = configs[section.number],
                  SnapFitPolicy.valid(section.window.frame) else { return }
            configs[section.number] = config.getUpdated(for: section.window, on: screen)
        }
        layout.sectionConfigs = configs
        userLayouts.save()
        guard userLayouts.lastSaveError == nil else {
            layout.sectionConfigs = originalConfigs
            for related in relatedSections {
                if let config = originalConfigs[related.sectionWindow.number] {
                    related.sectionWindow.reset(sectionConfig: config)
                }
            }
            userLayouts.reportSaveFailure()
            return
        }

        let placed = PlacedWindows.windows
        let layoutName = layout.name
        for related in relatedSections {
            let number = related.sectionWindow.number
            guard let config = configs[number] else { continue }
            related.sectionWindow.reset(sectionConfig: config)
            for (windowId, sectionNumber) in placed where sectionNumber == number {
                guard PlacedWindows.canLinkedResize(windowId: windowId),
                      PlacedWindows.layouts[windowId] == layoutName else { continue }
                // Shared template changes invalidate all affected members;
                // only this gesture's visible display/Space receives writes.
                let element = assignedWindowInActiveScope(windowId: windowId, screenNumber: scopeScreen, spaceID: scopeSpace)
                let eligible = PlacedWindows.isVerifiedMember(windowId: windowId) || liveResizedIDs.contains(windowId)
                invalidateAssignedFit(windowId: windowId)
                guard eligible, let element else { continue }
                snapAssignedWindow(element: element, windowId: windowId, target: config.getAXRect(on: screen),
                                   screenNumber: scopeScreen, workspaceNumber: scopeNumber,
                                   layoutName: layoutName, sectionNumber: number)
            }
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let session = resizeSession else { return }
        guard let (layout, screen) = validResizeContext() else {
            let overlay = resizeLayout?.materializedLayoutWindow
            finishResizeSession()
            overlay?.hide()
            return
        }
        let horizontalAxis = mode == .vertical
        let growing = relatedSections.filter { horizontalAxis ? $0.direction == .left : $0.direction == .bottom }
        let shrinking = relatedSections.filter { horizontalAxis ? $0.direction == .right : $0.direction == .top }
        guard growing.count + shrinking.count == relatedSections.count else { return }
        let dimension: (RelatedSection) -> CGFloat = {
            horizontalAxis ? $0.sectionWindow.window.frame.width : $0.sectionWindow.window.frame.height
        }
        guard let delta = SnapFitPolicy.linkedResizeDelta(
            requested: horizontalAxis ? event.deltaX : -event.deltaY,
            growing: growing.map(dimension), shrinking: shrinking.map(dimension)),
            delta != 0 else { return }

        draggedOnce = true
        if horizontalAxis {
            resizerX += delta
            setFrameOrigin(NSPoint(x: resizerX, y: frame.origin.y))
        } else {
            resizerY += delta
            setFrameOrigin(NSPoint(x: frame.origin.x, y: resizerY))
        }
        for related in relatedSections {
            var rect = related.sectionWindow.window.frame
            switch related.direction {
            case .left: rect.size.width += delta
            case .right: rect.origin.x += delta; rect.size.width -= delta
            case .top: rect.origin.y += delta; rect.size.height -= delta
            case .bottom: rect.size.height += delta
            }
            related.sectionWindow.window.setFrame(rect, display: true, animate: false)
        }

        resizeTask?.cancel()
        resizeTask = DispatchWorkItem { [weak self] in
            guard let self, isSnapResizing, self.resizeSession == session,
                  self.validResizeContext() != nil else { return }
            for related in self.relatedSections {
                let section = related.sectionWindow
                let config = section.sectionConfig.getUpdated(for: section.window, on: screen)
                for (windowId, sectionNumber) in PlacedWindows.windows {
                    guard sectionNumber == section.number,
                          PlacedWindows.layouts[windowId] == layout.name,
                          PlacedWindows.canLinkedResize(windowId: windowId),
                          PlacedWindows.isVerifiedMember(windowId: windowId) || self.liveResizedIDs.contains(windowId),
                          let screenNumber = self.resizeScreenNumber,
                          let spaceID = self.resizeSpaceID,
                          let element = assignedWindowInActiveScope(windowId: windowId, screenNumber: screenNumber, spaceID: spaceID),
                          let target = SnapFitPolicy.usableTarget(config.getAXRect(on: screen), within: visibleAXRect(on: screen)) else { continue }
                    self.liveResizedIDs.insert(windowId)
                    PlacedWindows.fitResults[windowId] = .pending
                    resizeAndMoveWindow(element: element, newPosition: target.origin, newSize: target.size, retries: 1)
                }
            }
        }
        if let resizeTask {
            DispatchQueue.main.asyncAfter(deadline: .now() + resizeDelay, execute: resizeTask)
        }
    }
}

struct SnapResizerView: View {
    var relatedSections: [RelatedSection] = []
    var isMouseOverResizer = false
    var mode: SnapResizerMode = .vertical

    @State private var hoverToken: UUID?
    @State private var hoverWorkItem: DispatchWorkItem?
    @State private var cursorPushed = false
    @State private var previewShown = false
    let hoverDelay: TimeInterval = 0.3

    private func endHover(hidePreview: Bool) {
        hoverToken = nil
        hoverWorkItem?.cancel()
        hoverWorkItem = nil
        if cursorPushed {
            NSCursor.pop()
            cursorPushed = false
        }
        if previewShown && hidePreview && !isSnapResizing,
           let overlay = relatedSections.first?.sectionWindow.layoutWindow,
           userLayouts.currentLayout.materializedLayoutWindow === overlay {
            overlay.hide()
        }
        previewShown = false
    }

    var body: some View {
        GeometryReader { geometry in
            Rectangle().fill(Color.white.opacity(0.2))
                .frame(width: geometry.size.width, height: geometry.size.height)
                .background(BlurredWindowBackground(material: .hudWindow, blendingMode: .behindWindow).cornerRadius(10))
                .cornerRadius(.infinity)
                .contentShape(.rect)
                .onHover { hovering in
                    guard isMouseOverResizer else { return }
                    endHover(hidePreview: !hovering)
                    guard hovering, let overlay = relatedSections.first?.sectionWindow.layoutWindow,
                          userLayouts.currentLayout.materializedLayoutWindow === overlay else { return }
                    let layout = userLayouts.currentLayout
                    let revision = layout.geometryRevision
                    let token = UUID()
                    hoverToken = token
                    let work = DispatchWorkItem {
                        guard hoverToken == token, !isSnapResizing, !isEditing,
                              userLayouts.currentLayout === layout,
                              layout.geometryRevision == revision,
                              layout.materializedLayoutWindow === overlay else { return }
                        if mode == .vertical { NSCursor.resizeLeftRight.push() }
                        else { NSCursor.resizeUpDown.push() }
                        cursorPushed = true
                        overlay.show(showSwitcher: false)
                        previewShown = true
                        for section in overlay.sectionWindows where !relatedSections.contains(where: { $0.sectionWindow === section }) {
                            section.window.orderOut(nil)
                        }
                    }
                    hoverWorkItem = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + hoverDelay, execute: work)
                }
                .onDisappear { endHover(hidePreview: false) }
        }
    }
}

// MARK: - Grid Layout

struct GridCell: Hashable {
    var row: Int
    var col: Int
}

class GridSelectionState: ObservableObject {
    @Published var anchorCell: GridCell?
    @Published var currentCell: GridCell?
    @Published var isSelecting: Bool = false

    var selectionBounds: (minRow: Int, maxRow: Int, minCol: Int, maxCol: Int)? {
        guard let anchor = anchorCell, let current = currentCell else { return nil }
        return (minRow: min(anchor.row, current.row),
                maxRow: max(anchor.row, current.row),
                minCol: min(anchor.col, current.col),
                maxCol: max(anchor.col, current.col))
    }

    func reset() {
        anchorCell = nil
        currentCell = nil
        isSelecting = false
    }
}

struct GridOverlayView: View {
    let width: CGFloat
    let height: CGFloat
    let rows: Int
    let columns: Int
    @ObservedObject var selectionState: GridSelectionState

    private func isCellSelected(row: Int, col: Int) -> Bool {
        guard let bounds = selectionState.selectionBounds else { return false }
        return row >= bounds.minRow && row <= bounds.maxRow &&
               col >= bounds.minCol && col <= bounds.maxCol
    }

    var body: some View {
        let cellWidth = width / CGFloat(columns)
        let cellHeight = height / CGFloat(rows)

        ZStack {
            ForEach(0..<rows, id: \.self) { row in
                ForEach(0..<columns, id: \.self) { col in
                    let isSelected = isCellSelected(row: row, col: col)

                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Color.accentColor.opacity(0.25) : Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Color.accentColor.opacity(0.5) : Color.white.opacity(0.15), lineWidth: isSelected ? 2 : 1))
                        .frame(width: cellWidth - 4, height: cellHeight - 4)
                        .position(x: CGFloat(col) * cellWidth + cellWidth / 2,
                                  y: CGFloat(row) * cellHeight + cellHeight / 2)
                }
            }

            if let bounds = selectionState.selectionBounds {
                let x = CGFloat(bounds.minCol) * cellWidth
                let y = CGFloat(bounds.minRow) * cellHeight
                let width = CGFloat(bounds.maxCol - bounds.minCol + 1) * cellWidth
                let height = CGFloat(bounds.maxRow - bounds.minRow + 1) * cellHeight

                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.accentColor, lineWidth: 3)
                    .shadow(color: Color.accentColor.opacity(0.4), radius: 8, x: 0, y: 0)
                    .frame(width: width - 2, height: height - 2)
                    .position(x: x + width / 2, y: y + height / 2)
            }
        }
        .frame(width: width, height: height)
    }
}

class GridLayoutWindow {
    var name: String
    var gridConfig: GridConfig
    var window: NSWindow
    var selectionState = GridSelectionState()
    var isShown = false
    private var visibilityRevision = UUID()
    private var shownScreenNumber: Int?

    init(name: String, gridConfig: GridConfig) {
        self.name = name
        self.gridConfig = gridConfig

        let screenSize = getFocusedScreen()?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        window = NSWindow(
            contentRect: screenSize,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.title = "Macsy Grid Layout"
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.isMovableByWindowBackground = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        window.hasShadow = false

        updateView()
        window.orderOut(nil)
    }

    func updateView() {
        let view = GridOverlayView(width: window.frame.width,
                                                    height: window.frame.height,
                                                    rows: gridConfig.rows,
                                                    columns: gridConfig.columns,
                                                    selectionState: selectionState)
        window.contentView = NSHostingView(rootView: view)
    }

    func show() {
        guard let focusedScreen = getFocusedScreen(),
              let screenNumber = getScreenNumber(screen: focusedScreen) else { hide(); return }
        let wasShown = isShown
        visibilityRevision = UUID()
        isShown = true
        shownScreenNumber = screenNumber
        window.setFrame(focusedScreen.visibleFrame, display: true, animate: false)
        if appSettings.enableLayoutSwitcher {
            layoutSwitcherPanel.show(on: focusedScreen)
        }

        selectionState.reset()
        updateView()

        if !wasShown {
            window.alphaValue = 0
            window.orderFront(nil)

            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                window.animator().alphaValue = 1
            }
        } else {
            window.alphaValue = 1
            window.orderFront(nil)
        }
    }

    func hide() {
        let revision = UUID()
        visibilityRevision = revision
        isShown = false
        shownScreenNumber = nil
        selectionState.reset()
        layoutSwitcherPanel.hide()

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.35
            self.window.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, self.visibilityRevision == revision, !self.isShown else { return }
            self.window.orderOut(nil)
        })
    }

    func close() {
        visibilityRevision = UUID()
        isShown = false
        shownScreenNumber = nil
        selectionState.reset()
        window.orderOut(nil)
        window.contentView = nil
        window.isReleasedWhenClosed = false
        window.close()
    }

    private func selectionScreen() -> NSScreen? {
        guard isShown, let number = shownScreenNumber,
              let screen = resolveScreen(screenNumber: number),
              let focused = getFocusedScreen(), getScreenNumber(screen: focused) == number,
              SnapFitPolicy.matches(window.frame, screen.visibleFrame) else { return nil }
        return screen
    }

    func setAnchorAtMousePosition() {
        guard let screen = selectionScreen() else { return }
        let mouseLocation = NSEvent.mouseLocation

        if let cell = gridConfig.cellAt(point: mouseLocation, on: screen) {
            selectionState.anchorCell = GridCell(row: cell.row, col: cell.col)
            selectionState.currentCell = GridCell(row: cell.row, col: cell.col)
            selectionState.isSelecting = true
        }
    }

    func updateSelectionToMousePosition() {
        guard selectionState.isSelecting else { return }
        guard let screen = selectionScreen() else { return }
        let mouseLocation = NSEvent.mouseLocation

        if let cell = gridConfig.cellAt(point: mouseLocation, on: screen) {
            selectionState.currentCell = GridCell(row: cell.row, col: cell.col)
        }
    }

    func getSelectionRect() -> NSRect? {
        guard let bounds = selectionState.selectionBounds,
              let screen = selectionScreen() else { return nil }

        return gridConfig.getSelectionRect(
            fromRow: bounds.minRow,
            fromCol: bounds.minCol,
            toRow: bounds.maxRow,
            toCol: bounds.maxCol,
            on: screen
        )
    }

    func getSelectionAXRect() -> NSRect? {
        guard let bounds = selectionState.selectionBounds,
              let screen = selectionScreen() else { return nil }

        return gridConfig.getSelectionAXRect(
            fromRow: bounds.minRow,
            fromCol: bounds.minCol,
            toRow: bounds.maxRow,
            toCol: bounds.maxCol,
            on: screen
        )
    }
}

#Preview {
}
