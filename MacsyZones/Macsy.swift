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
import ApplicationServices
import SwiftUI
import Accessibility
import CoreGraphics

var userLayouts: UserLayouts = .init()
var layoutSwitcherPanel: LayoutSwitcherPanel = .init()
var updateState: UpdateState = .init()
var toLeaveElement: AXUIElement?
var toLeaveSectionWindow: SectionWindow?
var toLeaveGridRect: NSRect?

var isFitting = false
var isEditing = false
var isQuickSnapping = false
var isSnapResizing = false
var isSwitcherUsed = false

var movingWindowInfo: (element: AXUIElement, windowId: UInt32)?
var isMovingAWindow = false
var draggedWindowElement: AXUIElement?
var draggedWindowInitialPosition: CGPoint?
private var dragCandidate: (identity: SnapWindowIdentity, origin: CGPoint, mouse: CGPoint)?
private var dragMouseMoved = false

var windowMovingOnScreen: NSScreen? = nil

func setIsFitting(_ fitting: Bool) {
    isFitting = fitting
}

func isSnapKeyPressed() -> Bool {
    guard appSettings.snapKey != "None" else { return false }
    
    let currentFlags = NSEvent.modifierFlags
    
    switch appSettings.snapKey {
    case "Shift":
        return currentFlags.contains(.shift)
    case "Control":
        return currentFlags.contains(.control)
    case "Command":
        return currentFlags.contains(.command)
    case "Option":
        return currentFlags.contains(.option)
    default:
        return false
    }
}

func checkSnapKeyOnWindowMoveStart() {
    if !macsyReady.isReady { return }

    if isSnapKeyPressed() && !isFitting {
        if appSettings.selectPerDesktopLayout {
            if let layoutName = spaceLayoutPreferences.getCurrent() {
                userLayouts.setCurrentLayout(name: layoutName)
            }
        }

        setIsFitting(true)

        let currentLayout = userLayouts.currentLayout

        switch currentLayout.layoutType {
            case .zone:
                currentLayout.layoutWindow.show()
            case .grid:
                currentLayout.gridLayoutWindow?.show()
                currentLayout.gridLayoutWindow?.setAnchorAtMousePosition()
        }
    }
}

let spaceLayoutPreferences = SpaceLayoutPreferences()

private func mouseAXPosition() -> CGPoint? {
    guard let primary = NSScreen.screens.first else { return nil }
    let mouse = NSEvent.mouseLocation
    return CGPoint(x: mouse.x, y: primary.frame.maxY - mouse.y)
}

private func windowCandidateUnderMouse() -> (identity: SnapWindowIdentity, origin: CGPoint, mouse: CGPoint)? {
    guard let mouse = mouseAXPosition(),
          let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
    else { return nil }
    for info in list {
        guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
              let pid = info[kCGWindowOwnerPID as String] as? Int32, pid > 0,
              let id = info[kCGWindowNumber as String] as? UInt32, id != 0,
              let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
              let x = bounds["X"], let y = bounds["Y"], let w = bounds["Width"], let h = bounds["Height"]
        else { continue }
        let rect = CGRect(x: x, y: y, width: w, height: h)
        if SnapFitPolicy.valid(rect), rect.contains(mouse) {
            guard pid != ProcessInfo.processInfo.processIdentifier else { return nil }
            return (SnapWindowIdentity(pid: pid, windowId: id), rect.origin, mouse)
        }
    }
    return nil
}

func getWindowUnderMouse() -> (element: AXUIElement, windowId: UInt32)? {
    guard let candidate = windowCandidateUnderMouse(), let element = candidate.identity.refresh() else { return nil }
    return (element, candidate.identity.windowId)
}

func onMouseDown(event: NSEvent) {
    windowMovingOnScreen = nil
    toLeaveElement = nil
    toLeaveSectionWindow = nil
    toLeaveGridRect = nil
    draggedWindowElement = nil
    draggedWindowInitialPosition = nil
    dragMouseMoved = false
    dragCandidate = windowCandidateUnderMouse()
    if !isEditing, !isQuickSnapping, !isSnapResizing, appSettings.selectPerDesktopLayout,
       let preferredLayoutName = spaceLayoutPreferences.getCurrent() {
        userLayouts.currentLayoutName = preferredLayoutName
    }
}

private weak var editingLayoutWindow: LayoutWindow?

func startEditing() {
    let layout = userLayouts.currentLayout
    guard layout.layoutType == .zone else { stopEditing(); return }
    let overlay = layout.layoutWindow
    if editingLayoutWindow === overlay && isEditing { return }
    stopEditing()
    editingLayoutWindow = overlay
    isEditing = true
    overlay.startEditing()
}

func stopEditing() {
    setIsFitting(false)
    let owner = editingLayoutWindow
    editingLayoutWindow = nil
    isEditing = false
    owner?.stopEditing()
}

@discardableResult
func toggleEditing() -> Bool {
    if isEditing { stopEditing() } else { startEditing() }
    return isEditing
}

func getMenuBarHeight() -> CGFloat? {
    if let screen = NSScreen.main {
        let fullHeight = screen.frame.height
        let visibleHeight = screen.visibleFrame.height
        let menuBarHeight = fullHeight - visibleHeight
        return menuBarHeight
    }
    return nil
}

func getWindowSizeAndPosition(from windowID: UInt32) -> (CGSize?, CGPoint?) {
    let windowList = CGWindowListCopyWindowInfo(.optionIncludingWindow, windowID) as NSArray?
    
    guard let windowInfoList = windowList as? [[String: AnyObject]], let windowInfo = windowInfoList.first else {
        debugLog("Failed to retrieve window info")
        return (nil, nil)
    }
    
    if let boundsDict = windowInfo[kCGWindowBounds as String] as? [String: CGFloat] {
        let x = boundsDict["X"] ?? 0
        let y = boundsDict["Y"] ?? 0
        let width = boundsDict["Width"] ?? 0
        let height = boundsDict["Height"] ?? 0
        
        let size = CGSize(width: width, height: height)
        let position = CGPoint(x: x, y: y)
        return (size, position)
    } else {
        debugLog("Failed to retrieve window bounds")
        return (nil, nil)
    }
}

func getWindowID(from axElement: AXUIElement) -> UInt32? {
    var windowID: UInt32 = 0
    let result = _AXUIElementGetWindow(axElement, &windowID)

    if result == .success {
        return windowID
    } else {
        debugLog("Failed to get window ID, error code: \(result.rawValue)")
        return nil
    }
}

// AX callbacks originate on a dedicated observer run loop. All state reads
// and writes are serialized on the main actor. Do not drop the sole move
// notification for a second window through a global time throttle.
func onObserverNotification(observer: AXObserver, element: AXUIElement, notification: CFString, refcon: UnsafeMutableRawPointer?) {
    let name = notification as String
    Task { @MainActor in
        let requiresWindow = name == kAXWindowMovedNotification || name == kAXWindowResizedNotification
        guard WindowObserverManager.shared.acceptsCallback(observer: observer, element: element,
                                                            requiresWindow: requiresWindow) else { return }
        switch name {
        case kAXWindowMovedNotification:
            if isEditing || isSnapResizing || isQuickSnapping {
                reconcileAssignedGeometry(element: element)
                return
            }
            guard let geometry = getElementSizeAndPosition(element: element),
                  geometry.position.x.isFinite, geometry.position.y.isFinite else { return }
            onWindowMoved(observer: observer, element: element, notification: notification,
                          title: "", position: geometry.position)
        case kAXWindowResizedNotification:
            reconcileAssignedGeometry(element: element)
        case kAXWindowCreatedNotification:
            var pid: pid_t = 0
            guard AXUIElementGetPid(element, &pid) == .success else { return }
            WindowObserverManager.shared.observeWindow(pid: pid, element: element)
        case kAXUIElementDestroyedNotification:
            WindowObserverManager.shared.handleDestroyedWindow(observer: observer, element: element)
        default:
            break
        }
    }
}

let shakeCoolDown: TimeInterval = 0.75

var previousPosition: CGPoint?
var previousVelocity: CGPoint?
var previousTime: TimeInterval?
var lastShakeTime: TimeInterval = 0

let shakeClearInterval: TimeInterval = 0.25
var lastShakeClearTime: TimeInterval = 0

var shakeMagnitudeCount: CGFloat = 0


func getHoveredSectionWindow() -> SectionWindow? {
    debugLog("getHoveredSectionWindow(): isFitting = \(isFitting)")
    var hoveredSectionWindow: SectionWindow?
    
    guard let focusedScreen = getFocusedScreen() else {
        for layout in userLayouts.layouts.values {
            for sectionWindow in layout.materializedLayoutWindow?.sectionWindows ?? [] {
                sectionWindow.isHovered = false
            }
        }
        
        return nil
    }
    
    let mouseLocation = NSEvent.mouseLocation
    
    if isFitting {
        let candidates = userLayouts.currentLayout.layoutWindow.sectionWindows.compactMap { section -> (section: SectionWindow, frame: CGRect)? in
            guard let frame = SnapFitPolicy.usableTarget(section.sectionConfig.getRect(on: focusedScreen), within: focusedScreen.visibleFrame),
                  frame.contains(mouseLocation) else { return nil }
            return (section, frame)
        }
        func distance(_ frame: CGRect) -> CGFloat {
            hypot(mouseLocation.x - frame.midX, mouseLocation.y - frame.midY)
        }
        if appSettings.snapHighlightStrategy != .centerProximity && appSettings.prioritizeCenterToSnap {
            hoveredSectionWindow = candidates.first {
                abs(mouseLocation.x - $0.frame.midX) <= 50 && abs(mouseLocation.y - $0.frame.midY) <= 50
            }?.section
        }
        if hoveredSectionWindow == nil {
            if appSettings.snapHighlightStrategy == .centerProximity {
                hoveredSectionWindow = candidates.min { distance($0.frame) < distance($1.frame) }?.section
            } else {
                hoveredSectionWindow = candidates.min { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }?.section
            }
        }
    }

    for sectionWindow in userLayouts.currentLayout.layoutWindow.sectionWindows {
        sectionWindow.isHovered = (sectionWindow === hoveredSectionWindow)
    }
    
    if let hoveredSectionWindow = hoveredSectionWindow {
        hoveredSectionWindow.window.orderFront(nil)
    }
    
    return hoveredSectionWindow
}

func onWindowMoved(observer: AXObserver, element: AXUIElement, notification: CFString, title: String, position: CGPoint) {
    guard macsyReady.isReady, !isEditing, !isSnapResizing, !isQuickSnapping else { return }
    let leftDown = NSEvent.pressedMouseButtons & 1 != 0
    if leftDown, let candidate = dragCandidate,
       candidate.identity.matches(element), draggedWindowElement == nil,
       let mouse = mouseAXPosition() {
        var role: CFTypeRef?
        var subrole: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role) == .success,
              AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subrole) == .success,
              (role as? String) == kAXWindowRole, (subrole as? String) == kAXStandardWindowSubrole else { return }
        let dx = mouse.x - candidate.mouse.x, dy = mouse.y - candidate.mouse.y
        let wx = position.x - candidate.origin.x, wy = position.y - candidate.origin.y
        // A movement notification alone is not proof of a drag: AX writes also emit it.
        let pointerDistance = hypot(dx, dy)
        let windowDistance = hypot(wx, wy)
        let sameDirection = dx * wx + dy * wy > 0
        let pending = VerifiedSnap.pending(windowId: candidate.identity.windowId)
        if (dragMouseMoved || pointerDistance >= 5), pointerDistance >= 3, windowDistance >= 2,
           sameDirection, (!pending || hypot(dx - wx, dy - wy) <= 20) {
            draggedWindowElement = element
            draggedWindowInitialPosition = candidate.origin
            VerifiedSnap.cancel(candidate.identity)
            if PlacedWindows.fitResults[candidate.identity.windowId] == .pending || PlacedWindows.fitResults[candidate.identity.windowId] == .restoring {
                PlacedWindows.fitResults[candidate.identity.windowId] = .failed
                PlacedWindows.verifiedFrames[candidate.identity.windowId] = CGRect(origin: candidate.origin, size: VerifiedSnap.frame(element)?.size ?? .zero)
            }
        }
    }
    guard !VerifiedSnap.suppressMove(element: element, position: position) else { return }
    // An external move must invalidate measured fit even when user-only
    // fallback is enabled; it must not trigger a size-restoring AX write.
    if !leftDown && appSettings.onlyFallbackToPreviousSizeWithUserEvent {
        reconcileAssignedGeometry(element: element)
        return
    }
    if leftDown {
        guard let draggedWindowElement, let identity = SnapWindowIdentity(draggedWindowElement),
              identity.matches(element) else {
            reconcileAssignedGeometry(element: element)
            return
        }
    }

    if let movingOnScreen = windowMovingOnScreen {
        if let screen = getFocusedScreen(), screen != movingOnScreen {
            movingWindowInfo = (element: element, windowId: getWindowID(from: element) ?? 0)
            windowMovingOnScreen = screen
            
            for layout in userLayouts.layouts.values {
                if layout.layoutType == .zone {
                    layout.materializedLayoutWindow?.isShown = false

                    for sectionWindow in layout.materializedLayoutWindow?.sectionWindows ?? [] {
                        sectionWindow.isHovered = false
                        sectionWindow.window.orderOut(nil)
                    }
                } else {
                    layout.materializedGridLayoutWindow?.hide()
                }
            }
            
            if appSettings.selectPerDesktopLayout {
                if let layoutName = spaceLayoutPreferences.getCurrent() {
                    userLayouts.currentLayoutName = layoutName
                }
            }
            
            if isFitting {
                let currentLayout = userLayouts.currentLayout
                switch currentLayout.layoutType {
                    case .zone:
                        currentLayout.layoutWindow.show()
                    case .grid:
                        isFitting = false
                    }
            } else if appSettings.enableLayoutSwitcher {
                layoutSwitcherPanel.move(to: screen)
            }

            toLeaveElement = nil
            toLeaveSectionWindow = nil
            toLeaveGridRect = nil

            return
        }
    }
    
    windowMovingOnScreen = getFocusedScreen()
    
    if appSettings.shakeToSnap && !isSwitcherUsed {
        let currentTime = Date().timeIntervalSince1970
        
        if lastShakeClearTime + shakeClearInterval >= currentTime {
            lastShakeTime = currentTime
            shakeMagnitudeCount = 0
        }
    }
    
    guard !isEditing,
          !isSnapResizing,
          !isQuickSnapping
    else { return }
    
    var subroleRef: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subroleRef)
    
    let subrole = subroleRef as? String ?? "Unknown"
    
    if subrole != kAXStandardWindowSubrole {
        return
    }
    
    var roleRef: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleRef)
    
    let role = roleRef as? String ?? "Unknown"
    
    if role != kAXWindowRole {
        debugLog("Element is not a window! Role: \(role), Subrole: \(subrole)")
        return
    }
    
    if leftDown {
        isMovingAWindow = true
        checkSnapKeyOnWindowMoveStart()
        
        if appSettings.enableLayoutSwitcher && !isFitting,
           let screen = getFocusedScreen() {
            layoutSwitcherPanel.showActualMode(on: screen)
        }
    }

    let currentLayout = userLayouts.currentLayout

    if leftDown { switch currentLayout.layoutType {
        case .zone:
            if let hoveredSectionWindow = getHoveredSectionWindow() {
                toLeaveElement = element
                toLeaveSectionWindow = hoveredSectionWindow
            }
        case .grid:
            if isFitting {
                currentLayout.gridLayoutWindow?.updateSelectionToMousePosition()
                toLeaveElement = element
                toLeaveGridRect = currentLayout.gridLayoutWindow?.getSelectionAXRect()
            }
    } }
    
    guard let windowId = getWindowID(from: element) else {
        debugLog("Failed to get window ID")
        return
    }
    
    let isPlaced = PlacedWindows.isPlaced(windowId: windowId)
    if isPlaced, let owner = PlacedWindows.ownerPIDs[windowId],
       SnapWindowIdentity(element)?.pid != owner { return }
    if isPlaced &&
        (!appSettings.onlyFallbackToPreviousSizeWithUserEvent || (NSEvent.pressedMouseButtons & 0x1) != 0)
    {
        let startPosition = (leftDown ? draggedWindowInitialPosition : nil)
            ?? PlacedWindows.verifiedFrames[windowId]?.origin
        if let startPosition {
            let distanceMoved = hypot(position.x - startPosition.x, position.y - startPosition.y)
            if distanceMoved > 10 {
                detachAssignedWindowAfterMove(element: element, windowId: windowId,
                                              restoreSize: appSettings.fallbackToPreviousSize,
                                              mouseX: leftDown ? NSEvent.mouseLocation.x : nil)
            } else {
                reconcileAssignedGeometry(element: element)
                return
            }
        }
    }
    
    if PlacedWindows.isPlaced(windowId: windowId) {
        reconcileAssignedGeometry(element: element)
        return
    }
    
    if leftDown && appSettings.shakeToSnap && !isSwitcherUsed {
        let isSnapKeyPressed = isSnapKeyPressed()

        guard !isSnapKeyPressed else { return }
        
        let dependingPosition = NSEvent.mouseLocation
        let currentTime = Date().timeIntervalSince1970

        if let previousPosition = previousPosition, let previousTime = previousTime {
            let deltaTime = currentTime - previousTime
            let deltaPosition = CGPoint(x: dependingPosition.x - previousPosition.x, y: dependingPosition.y - previousPosition.y)
            let currentVelocity = CGPoint(x: deltaPosition.x / CGFloat(deltaTime), y: deltaPosition.y / CGFloat(deltaTime))

            if let previousVelocity = previousVelocity {
                let oppositeDirectionOnX = (currentVelocity.x > 0 && previousVelocity.x < 0) || (currentVelocity.x < 0 && previousVelocity.x > 0)
                let oppositeDirectionOnY = (currentVelocity.y > 0 && previousVelocity.y < 0) || (currentVelocity.y < 0 && previousVelocity.y > 0)
                
                let deltaVelocity = CGPoint(x: currentVelocity.x - previousVelocity.x, y: currentVelocity.y - previousVelocity.y)
                let acceleration = CGPoint(x: deltaVelocity.x / CGFloat(deltaTime), y: deltaVelocity.y / CGFloat(deltaTime))
                let accelerationMagnitude = sqrt(pow(acceleration.x, 2) + pow(acceleration.y, 2))

                if (oppositeDirectionOnX || oppositeDirectionOnY) && accelerationMagnitude > appSettings.shakeAccelerationThreshold && currentTime - lastShakeTime > shakeCoolDown {
                    shakeMagnitudeCount += 1
                    
                    if shakeMagnitudeCount >= ((100000 - appSettings.shakeAccelerationThreshold) / 10000) {
                        lastShakeTime = currentTime
                        
                        if appSettings.selectPerDesktopLayout {
                            if let layoutName = spaceLayoutPreferences.getCurrent() {
                                userLayouts.setCurrentLayout(name: layoutName)
                            }
                        }
                        
                        isFitting = !isFitting
                        if isFitting {
                            userLayouts.currentLayout.show()
                        } else {
                            userLayouts.currentLayout.hide()
                        }
                        
                        shakeMagnitudeCount = 0
                        lastShakeTime = currentTime
                        lastShakeClearTime = currentTime
                    }
                }
            }

            previousVelocity = currentVelocity
        }

        previousPosition = dependingPosition
        previousTime = currentTime
    }
}

func getWindowTitle(from axElement: AXUIElement?) -> String? {
    guard let axElement = axElement else {
        return nil
    }
    
    var titleRef: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(axElement, kAXTitleAttribute as CFString, &titleRef)
    
    guard result == .success, let title = titleRef as? String else {
        debugLog("Failed to get window title, error code: \(result.rawValue)")
        return nil
    }
    
    return title
}

func getWindowDetails(element: AXUIElement) -> String {
    var details = "Window details: "
    
    var title: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title)
    if let windowTitle = title as? String {
        details += "Title: \(windowTitle)"
    } else {
        details += "Title: Unknown"
    }
    
    return details
}

// Called by main-thread mouse, shortcut and observer-delivery paths.
struct SnapWindowIdentity: Hashable {
    let pid: pid_t
    let windowId: UInt32

    init(pid: pid_t, windowId: UInt32) {
        self.pid = pid
        self.windowId = windowId
    }

    init?(_ element: AXUIElement) {
        var pid: pid_t = 0
        guard AXUIElementGetPid(element, &pid) == .success, pid > 0,
              let windowId = getWindowID(from: element), windowId != 0 else { return nil }
        self.pid = pid
        self.windowId = windowId
    }

    func matches(_ element: AXUIElement) -> Bool { SnapWindowIdentity(element) == self }

    func refresh() -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else { return nil }
        return windows.first(where: { matches($0) })
    }
}

private enum VerifiedSnap {
    private struct Recent {
        let position: CGPoint
        let expires: TimeInterval
    }
    private static var active: [SnapWindowIdentity: UUID] = [:]
    private static var recent: [SnapWindowIdentity: Recent] = [:]

    static func pending(windowId: UInt32) -> Bool {
        active.keys.contains { $0.windowId == windowId }
    }

    static func cancelAll() {
        active.removeAll()
        recent.removeAll()
    }

    static func cancel(_ identity: SnapWindowIdentity) {
        active.removeValue(forKey: identity)
        recent.removeValue(forKey: identity)
    }

    static func suppressMove(element: AXUIElement, position: CGPoint) -> Bool {
        guard !active.isEmpty || !recent.isEmpty else { return false }
        let now = ProcessInfo.processInfo.systemUptime
        recent = recent.filter { $0.value.expires > now }
        guard let identity = SnapWindowIdentity(element) else { return false }
        if active[identity] != nil { return true }
        guard NSEvent.pressedMouseButtons & 1 == 0, let last = recent[identity] else { return false }
        // An old notification may still carry the just-completed position
        // even though an external move already happened. Prefer the current
        // measured frame, and fail open if it cannot be read.
        guard let actual = frame(element) else { return false }
        return SnapFitPolicy.samePosition(last.position, actual.origin)
    }

    static func resizable(_ element: AXUIElement) -> Bool? {
        var value: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, kAXSizeAttribute as CFString, &value) == .success
        else { return nil }
        return value.boolValue
    }

    static func frame(_ element: AXUIElement) -> CGRect? {
        guard let geometry = getElementSizeAndPosition(element: element) else { return nil }
        let rect = CGRect(origin: geometry.position, size: geometry.size)
        return SnapFitPolicy.valid(rect) ? rect : nil
    }

    static func writePosition(_ element: AXUIElement, _ position: CGPoint) -> Bool {
        var point = position
        guard let value = AXValueCreate(.cgPoint, &point) else { return false }
        return AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value) == .success
    }

    static func writeSize(_ element: AXUIElement, _ size: CGSize) -> Bool {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return false }
        return AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value) == .success
    }

    // Live resize and drag restore do not schedule delayed writes.
    static func immediate(element: AXUIElement, target: CGRect) {
        guard let identity = SnapWindowIdentity(element) else { return }
        cancel(identity)
        guard SnapFitPolicy.valid(target) else { return }
        let positioned = writePosition(element, target.origin)
        let sized = resizable(element) == false || writeSize(element, target.size)
        if !positioned || !sized, let fresh = identity.refresh() {
            _ = writePosition(fresh, target.origin)
            if resizable(fresh) != false { _ = writeSize(fresh, target.size) }
        }
    }

    static func start(element: AXUIElement, target: CGRect, attempts: Int,
                      isCurrent: @escaping () -> Bool = { true },
                      completion: ((SnapFitResult, AXUIElement) -> Void)?) {
        guard let identity = SnapWindowIdentity(element) else {
            completion?(.failed, element)
            return
        }
        cancel(identity)
        guard SnapFitPolicy.valid(target) else {
            completion?(.failed, element)
            return
        }
        let token = UUID()
        active[identity] = token
        let limit = min(max(attempts, 1), SnapFitPolicy.maximumAttempts)
        var current = element
        var previous: CGRect?
        var count = 0

        func finish(_ result: SnapFitResult, actual: CGRect?) {
            guard active[identity] == token else { return }
            active.removeValue(forKey: identity)
            if let actual {
                recent[identity] = Recent(position: actual.origin,
                    expires: ProcessInfo.processInfo.systemUptime + 0.35)
            }
            debugLog("Verified snap: window=\(identity.windowId) result=\(result.rawValue) attempts=\(count) target=\(target) actual=\(String(describing: actual))")
            completion?(result, current)
        }

        func attempt() {
            guard active[identity] == token else { return }
            guard isCurrent() else { finish(.cancelled, actual: frame(current)); return }
            if !identity.matches(current) {
                guard let fresh = identity.refresh() else { finish(.failed, actual: nil); return }
                current = fresh
            }
            if let actual = frame(current), SnapFitPolicy.matches(actual, target) {
                finish(.exact, actual: actual)
                return
            }
            count += 1
            let canResize = resizable(current)
            let positioned: Bool
            let sized: Bool
            // Alternate ordering for applications clamped at the old location.
            if count.isMultiple(of: 2) {
                sized = canResize == false || writeSize(current, target.size)
                positioned = writePosition(current, target.origin)
            } else {
                positioned = writePosition(current, target.origin)
                sized = canResize == false || writeSize(current, target.size)
            }
            let accepted = positioned && sized
            DispatchQueue.main.asyncAfter(deadline: .now() + SnapFitPolicy.verificationDelay) {
                guard active[identity] == token else { return }
                guard isCurrent() else { finish(.cancelled, actual: frame(current)); return }
                if !identity.matches(current) {
                    guard let fresh = identity.refresh() else { finish(.failed, actual: nil); return }
                    current = fresh
                }
                let actual = frame(current)
                if let result = SnapFitPolicy.terminalResult(target: target, actual: actual,
                    previous: previous, attempts: count, limit: limit,
                    accepted: accepted, resizable: canResize) {
                    finish(result, actual: actual)
                    return
                }
                previous = actual
                if !accepted || actual == nil {
                    if let fresh = identity.refresh() { current = fresh }
                }
                attempt()
            }
        }

        attempt()
    }
}

func isElementResizable(element: AXUIElement) -> Bool {
    VerifiedSnap.resizable(element) == true
}

func hasPendingWindowSnap(windowId: UInt32) -> Bool {
    VerifiedSnap.pending(windowId: windowId)
}

func cancelPendingWindowSnaps() {
    VerifiedSnap.cancelAll()
}

func resizeAndMoveWindow(element: AXUIElement, newPosition: CGPoint, newSize: CGSize,
                         retries: Int = 0, isCurrent: @escaping () -> Bool = { true }, completion: ((SnapFitResult, AXUIElement) -> Void)? = nil) {
    let target = CGRect(origin: newPosition, size: newSize)
    if retries <= 1 && completion == nil {
        VerifiedSnap.immediate(element: element, target: target)
    } else {
        VerifiedSnap.start(element: element, target: target, attempts: retries, isCurrent: isCurrent, completion: completion)
    }
}

func getElementSizeAndPosition(element: AXUIElement) -> (size: CGSize, position: CGPoint)? {
    var sizeRef: CFTypeRef?
    var positionRef: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef) == .success,
          AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionRef) == .success,
          let sizeRef, let positionRef,
          CFGetTypeID(sizeRef) == AXValueGetTypeID(),
          CFGetTypeID(positionRef) == AXValueGetTypeID() else { return nil }
    let sizeValue = sizeRef as! AXValue
    let positionValue = positionRef as! AXValue
    var size = CGSize.zero
    var position = CGPoint.zero
    guard AXValueGetType(sizeValue) == .cgSize,
          AXValueGetType(positionValue) == .cgPoint,
          AXValueGetValue(sizeValue, .cgSize, &size),
          AXValueGetValue(positionValue, .cgPoint, &position) else { return nil }
    return (size, position)
}

func getAXPosition(for window: NSWindow) -> CGPoint? {
    let windowId = CGWindowID(window.windowNumber)
    
    let windowList = CGWindowListCopyWindowInfo(.optionIncludingWindow, windowId) as NSArray?
    
    guard let windowInfoList = windowList as? [[String: AnyObject]], let windowInfo = windowInfoList.first else {
        debugLog("Failed to retrieve window info")
        return nil
    }
    
    if let boundsDict = windowInfo[kCGWindowBounds as String] as? [String: CGFloat] {
        guard let x = boundsDict["X"], let y = boundsDict["Y"] else {
            debugLog("Failed to retrieve window bounds from bounds dict")
            return nil
        }
        
        let position = CGPoint(x: x, y: y)
        
        return position
    } else {
        debugLog("Failed to retrieve window bounds")
    }
    
    return nil
}

extension NSScreen {
    var axY: CGFloat {
        let toppestY = NSScreen.screens.first!.frame.origin.y + NSScreen.screens.first!.frame.height
        return toppestY - (frame.origin.y + frame.height)
    }
}

func moveWindowToMatch(element: AXUIElement, targetWindow: NSWindow, targetScreen: NSScreen? = nil,
                       sectionConfig: SectionConfig? = nil, retries: Int = 4,
                       completion: ((SnapFitResult, AXUIElement) -> Void)? = nil) {
    let target: CGRect
    if let targetScreen, let sectionConfig {
        target = sectionConfig.getAXRect(on: targetScreen)
    } else if let position = getAXPosition(for: targetWindow) {
        target = CGRect(origin: position, size: targetWindow.frame.size)
    } else {
        if let identity = SnapWindowIdentity(element) { VerifiedSnap.cancel(identity) }
        completion?(.failed, element)
        return
    }
    resizeAndMoveWindow(element: element, newPosition: target.origin, newSize: target.size,
                        retries: retries, completion: completion)
}

func resizeWindow(element: AXUIElement, newSize: CGSize) {
    guard let identity = SnapWindowIdentity(element), newSize.width.isFinite,
          newSize.height.isFinite, newSize.width > 0, newSize.height > 0 else { return }
    VerifiedSnap.cancel(identity)
    if !VerifiedSnap.writeSize(element, newSize), let fresh = identity.refresh() {
        _ = VerifiedSnap.writeSize(fresh, newSize)
    }
}

// A layout's assignment is separate from the measured fit. Capture once per
// assignment lifecycle, and retain it even when a constrained resize fails.
func snapAssignedWindow(element: AXUIElement, windowId: UInt32,
                        target: CGRect, screenNumber: Int, workspaceNumber: Int,
                        layoutName: String, sectionNumber: Int) {
    guard let identity = SnapWindowIdentity(element), identity.windowId == windowId,
          let layout = userLayouts.layouts[layoutName],
          let screen = resolveScreen(screenNumber: screenNumber),
          let space = SpaceLayoutPreferences.getSpaceContext(on: screen),
          space.number == workspaceNumber,
          isWindowVisibleForSnap(identity),
          let goal = SnapFitPolicy.usableTarget(target, within: visibleAXRect(on: screen)) else { return }
    if sectionNumber >= 0 {
        guard layout.layoutType == .zone, layout.sectionConfigs[sectionNumber] != nil else { return }
    } else {
        guard layout.layoutType == .grid else { return }
    }
    if let previousOwner = PlacedWindows.ownerPIDs[windowId], previousOwner != identity.pid {
        forgetAssignedWindow(pid: previousOwner, windowId: windowId)
    }
    if PlacedWindows.ownerPIDs[windowId] == nil {
        guard let original = VerifiedSnap.frame(element) else { return }
        OriginalWindowProperties.windowSizeMap[windowId] = original.size
        OriginalWindowProperties.windowPositionMap[windowId] = original.origin
    }
    let revision = layout.geometryRevision
    let visible = visibleAXRect(on: screen)
    let assignmentIsCurrent = {
        guard let currentScreen = resolveScreen(screenNumber: screenNumber),
              SpaceLayoutPreferences.getSpaceContext(on: currentScreen)?.id == space.id,
              isWindowVisibleForSnap(identity) else { return false }
        return userLayouts.layouts[layoutName] === layout && layout.geometryRevision == revision
            && SnapFitPolicy.matches(visibleAXRect(on: currentScreen), visible)
    }
    PlacedWindows.place(windowId: windowId, screenNumber: screenNumber, workspaceNumber: workspaceNumber,
                        spaceID: space.id, layoutName: layoutName, sectionNumber: sectionNumber, element: element, ownerPID: identity.pid, fit: .pending)
    resizeAndMoveWindow(element: element, newPosition: goal.origin, newSize: goal.size,
                        retries: 4, isCurrent: assignmentIsCurrent) { result, resolved in
        guard PlacedWindows.ownerPIDs[windowId] == identity.pid else { return }
        guard identity.matches(resolved) else {
            PlacedWindows.fitResults[windowId] = .failed
            return
        }
        guard assignmentIsCurrent() else {
            PlacedWindows.fitResults[windowId] = .failed
            PlacedWindows.verifiedFrames[windowId] = VerifiedSnap.frame(resolved)
            return
        }
        PlacedWindows.elements[windowId] = resolved
        guard let actual = VerifiedSnap.frame(resolved) else {
            PlacedWindows.fitResults[windowId] = .failed
            PlacedWindows.verifiedFrames.removeValue(forKey: windowId)
            return
        }
        PlacedWindows.verifiedFrames[windowId] = actual
        if result == .exact && !SnapFitPolicy.matches(actual, goal) {
            PlacedWindows.fitResults[windowId] = .failed
        } else if result == .limited && !SnapFitPolicy.samePosition(actual.origin, goal.origin) {
            PlacedWindows.fitResults[windowId] = .failed
        } else {
            PlacedWindows.fitResults[windowId] = result == .cancelled ? .failed : result
        }
    }
}

// CG on-screen identity is a conservative visibility gate. It permits
// intentional moves across active displays, but not writes after a window
// disappears onto an inactive Space. It is not a private per-window Space API.
func isWindowVisibleForSnap(_ identity: SnapWindowIdentity) -> Bool {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let visible = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return false }
    return visible.contains {
        ($0[kCGWindowNumber as String] as? UInt32) == identity.windowId &&
        ($0[kCGWindowOwnerPID as String] as? Int32) == identity.pid
    }
}

func visibleAXRect(on screen: NSScreen) -> CGRect {
    let visible = screen.visibleFrame
    let primaryTop = NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY
    return CGRect(x: visible.minX, y: primaryTop - visible.maxY, width: visible.width, height: visible.height)
}

// Resolve only the recorded owner; never move a stale AX element belonging to another window.
func assignedWindowElement(windowId: UInt32) -> AXUIElement? {
    guard let pid = PlacedWindows.ownerPIDs[windowId] else { return nil }
    let identity = SnapWindowIdentity(pid: pid, windowId: windowId)
    if let element = PlacedWindows.elements[windowId], identity.matches(element) {
        return element
    }
    guard let fresh = identity.refresh() else { return nil }
    PlacedWindows.elements[windowId] = fresh
    return fresh
}

// Detach membership immediately, but keep recovery if the best-effort
// size restore does not actually succeed. Never issue delayed drag writes.
func detachAssignedWindowAfterMove(element: AXUIElement, windowId: UInt32,
                                  restoreSize: Bool, mouseX: CGFloat?) {
    guard let identity = SnapWindowIdentity(element), identity.windowId == windowId,
          PlacedWindows.ownerPIDs[windowId] == identity.pid else { return }
    VerifiedSnap.cancel(identity)
    PlacedWindows.detachMembership(windowId: windowId)
    PlacedWindows.fitResults[windowId] = .failed
    PlacedWindows.verifiedFrames.removeValue(forKey: windowId)
    guard restoreSize else {
        forgetAssignedWindow(pid: identity.pid, windowId: windowId)
        return
    }
    guard let originalSize = OriginalWindowProperties.getWindowSize(for: windowId),
          let current = VerifiedSnap.frame(element) else { return }
    if !SnapFitPolicy.sameSize(current.size, originalSize) {
        var origin = current.origin
        if let mouseX, mouseX.isFinite {
            let fraction = min(max((mouseX - current.minX) / max(current.width, 1), 0), 1)
            origin.x = mouseX - originalSize.width * fraction
        }
        let target = CGRect(origin: origin, size: originalSize)
        guard SnapFitPolicy.valid(target) else { return }
        VerifiedSnap.immediate(element: element, target: target)
    }
    if let actual = VerifiedSnap.frame(element), SnapFitPolicy.sameSize(actual.size, originalSize) {
        forgetAssignedWindow(pid: identity.pid, windowId: windowId)
    }
}

func restoreAssignedWindow(element: AXUIElement, windowId: UInt32) {
    guard let identity = SnapWindowIdentity(element), identity.windowId == windowId,
          PlacedWindows.ownerPIDs[windowId] == identity.pid,
          let size = OriginalWindowProperties.getWindowSize(for: windowId),
          let position = OriginalWindowProperties.getWindowPosition(for: windowId) else { return }
    PlacedWindows.fitResults[windowId] = .restoring
    resizeAndMoveWindow(element: element, newPosition: position, newSize: size, retries: 4) { result, resolved in
        guard PlacedWindows.ownerPIDs[windowId] == identity.pid else { return }
        if result == .exact, identity.matches(resolved),
           let actual = VerifiedSnap.frame(resolved),
           SnapFitPolicy.matches(actual, CGRect(origin: position, size: size)) {
            PlacedWindows.unplace(windowId: windowId)
            OriginalWindowProperties.windowSizeMap.removeValue(forKey: windowId)
            OriginalWindowProperties.windowPositionMap.removeValue(forKey: windowId)
        } else {
            PlacedWindows.fitResults[windowId] = .failed
            if identity.matches(resolved), let actual = VerifiedSnap.frame(resolved) {
                PlacedWindows.verifiedFrames[windowId] = actual
            }
        }
    }
}

// Do not let an old numeric section silently refer to a different zone.
// A missing mapping detaches membership but leaves the recovery snapshot alive.
// A restore is independent of layout geometry and must not be cancelled here.
func reconcileLayoutAssignments(layoutName: String, renamedTo: String? = nil,
                                sectionMapping: [Int: Int]? = nil, deleted: Bool = false) {
    let affected = PlacedWindows.layouts.filter { $0.value == layoutName }.map { $0.key }
    for id in affected {
        guard let pid = PlacedWindows.ownerPIDs[id],
              let section = PlacedWindows.windows[id] else { continue }
        let restoring = PlacedWindows.fitResults[id] == .restoring
        if !restoring {
            VerifiedSnap.cancel(SnapWindowIdentity(pid: pid, windowId: id))
            if sectionMapping != nil || deleted || PlacedWindows.fitResults[id] == .pending {
                PlacedWindows.fitResults[id] = .failed
            }
            if let element = PlacedWindows.elements[id],
               SnapWindowIdentity(element) == SnapWindowIdentity(pid: pid, windowId: id),
               let frame = VerifiedSnap.frame(element) {
                PlacedWindows.verifiedFrames[id] = frame
            }
        }
        if deleted {
            PlacedWindows.detachMembership(windowId: id)
        } else if let sectionMapping {
            if let updated = sectionMapping[section] {
                PlacedWindows.windows[id] = updated
            } else {
                PlacedWindows.detachMembership(windowId: id)
            }
        }
        if let renamedTo, PlacedWindows.isPlaced(windowId: id) {
            PlacedWindows.layouts[id] = renamedTo
        }
    }
}

// Invalidate affected membership before applying a committed geometry change.
// A missing AX element or display must not leave an old exact fit eligible for cycling.
func invalidateAssignedFit(windowId: UInt32) {
    guard PlacedWindows.canLinkedResize(windowId: windowId),
          let pid = PlacedWindows.ownerPIDs[windowId] else { return }
    VerifiedSnap.cancel(SnapWindowIdentity(pid: pid, windowId: windowId))
    PlacedWindows.fitResults[windowId] = .failed
    if let element = assignedWindowElement(windowId: windowId), let actual = VerifiedSnap.frame(element) {
        PlacedWindows.verifiedFrames[windowId] = actual
    } else {
        PlacedWindows.verifiedFrames.removeValue(forKey: windowId)
    }
}

// Resize events only invalidate measured fit, never launch another AX write.
func reconcileAssignedGeometry(element: AXUIElement) {
    guard let identity = SnapWindowIdentity(element),
          PlacedWindows.ownerPIDs[identity.windowId] == identity.pid,
          PlacedWindows.isVerifiedMember(windowId: identity.windowId),
          !VerifiedSnap.pending(windowId: identity.windowId),
          let previous = PlacedWindows.verifiedFrames[identity.windowId] else { return }
    let actual = VerifiedSnap.frame(element)
    if let actual, SnapFitPolicy.matches(actual, previous) { return }
    PlacedWindows.fitResults[identity.windowId] = .failed
    PlacedWindows.verifiedFrames[identity.windowId] = actual
}

// Never let an old delayed snap continue after leaving its bound Space.
// Explicit restores can lack membership; conservatively cancel in-flight
// restore writes on any Space switch, keeping the recovery snapshot.
func invalidatePendingSnapsForSpaceChange() {
    for (id, pid) in Array(PlacedWindows.ownerPIDs) {
        let fit = PlacedWindows.fitResults[id]
        guard fit == .pending || fit == .restoring else { continue }
        if fit == .pending,
           let screenNumber = PlacedWindows.screens[id], let spaceID = PlacedWindows.spaceIDs[id],
           let screen = resolveScreen(screenNumber: screenNumber),
           SpaceLayoutPreferences.getSpaceContext(on: screen)?.id == spaceID { continue }
        VerifiedSnap.cancel(SnapWindowIdentity(pid: pid, windowId: id))
        PlacedWindows.fitResults[id] = .failed
        PlacedWindows.verifiedFrames.removeValue(forKey: id)
    }
}

// Display topology changes may move windows independently of MacsyZones.
func invalidateAssignmentsForScreenChange() {
    for (id, pid) in Array(PlacedWindows.ownerPIDs) {
        VerifiedSnap.cancel(SnapWindowIdentity(pid: pid, windowId: id))
        PlacedWindows.fitResults[id] = .failed
        PlacedWindows.verifiedFrames.removeValue(forKey: id)
        PlacedWindows.detachMembership(windowId: id)
    }
}

func forgetAssignedWindow(pid: pid_t, windowId: UInt32) {
    VerifiedSnap.cancel(SnapWindowIdentity(pid: pid, windowId: windowId))
    guard PlacedWindows.ownerPIDs[windowId] == pid else { return }
    PlacedWindows.unplace(windowId: windowId)
    OriginalWindowProperties.windowSizeMap.removeValue(forKey: windowId)
    OriginalWindowProperties.windowPositionMap.removeValue(forKey: windowId)
}

func forgetAssignedWindows(pid: pid_t) {
    let ids = PlacedWindows.ownerPIDs.filter { $0.value == pid }.map { $0.key }
    for id in ids { forgetAssignedWindow(pid: pid, windowId: id) }
}

func retrieveFreshWindowElement(for windowId: UInt32) -> AXUIElement? {
    debugLog("Attempting to retrieve fresh window element for window ID: \(windowId)")
    
    let runningApps = NSWorkspace.shared.runningApplications.filter {
        $0.activationPolicy == .regular
    }
    
    for app in runningApps {
        let pid = app.processIdentifier as pid_t
        let appElement = AXUIElementCreateApplication(pid)
        
        var windowListRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowListRef)
        
        if result != .success { continue }
        
        guard let windowList = windowListRef as? [AXUIElement] else { continue }
        
        for window in windowList {
            if let currentWindowId = getWindowID(from: window), currentWindowId == windowId {
                debugLog("Successfully retrieved fresh window element for window ID: \(windowId)")
                return window
            }
        }
    }
    
    debugLog("Failed to retrieve fresh window element for window ID: \(windowId)")
    
    return nil
}

func retrieveFreshWindowElementByTitle(title: String, approximatePosition: CGPoint? = nil) -> (element: AXUIElement, windowId: UInt32)? {
    debugLog("Attempting to retrieve fresh window element by title: \(title)")
    
    let runningApps = NSWorkspace.shared.runningApplications.filter {
        $0.activationPolicy == .regular
    }
    
    var candidates: [(element: AXUIElement, windowId: UInt32, position: CGPoint?)] = []
    
    for app in runningApps {
        let pid = app.processIdentifier as pid_t
        let appElement = AXUIElementCreateApplication(pid)
        
        var windowListRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowListRef)
        
        if result != .success { continue }
        
        guard let windowList = windowListRef as? [AXUIElement] else { continue }
        
        for window in windowList {
            var titleValue: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleValue)
            
            if let windowTitle = titleValue as? String, windowTitle == title {
                if let windowId = getWindowID(from: window) {
                    var positionRef: CFTypeRef?
                    var windowPosition: CGPoint?
                    if AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionRef) == .success {
                        var position: CGPoint = .zero
                        AXValueGetValue(positionRef as! AXValue, AXValueType.cgPoint, &position)
                        windowPosition = position
                    }
                    
                    candidates.append((element: window, windowId: windowId, position: windowPosition))
                }
            }
        }
    }
    
    if let approximatePosition = approximatePosition, !candidates.isEmpty {
        let closest = candidates.min { candidate1, candidate2 in
            guard let pos1 = candidate1.position, let pos2 = candidate2.position else {
                return candidate1.position != nil
            }
            let dist1 = sqrt(pow(pos1.x - approximatePosition.x, 2) + pow(pos1.y - approximatePosition.y, 2))
            let dist2 = sqrt(pow(pos2.x - approximatePosition.x, 2) + pow(pos2.y - approximatePosition.y, 2))
            return dist1 < dist2
        }
        
        if let match = closest {
            debugLog("Successfully retrieved fresh window element by title and position for: \(title)")
            return (element: match.element, windowId: match.windowId)
        }
    }
    
    if let first = candidates.first {
        debugLog("Successfully retrieved fresh window element by title for: \(title)")
        return (element: first.element, windowId: first.windowId)
    }
    
    debugLog("Failed to retrieve fresh window element by title: \(title)")
    
    return nil
}

func getFocusedWindowAXUIElement() -> AXUIElement? {
    guard let frontmostApp = NSWorkspace.shared.frontmostApplication else { return nil }
    
    let pid = frontmostApp.processIdentifier
    let focusedApp = AXUIElementCreateApplication(pid)
    
    var focusedWindow: AnyObject?
    let windowResult = AXUIElementCopyAttributeValue(focusedApp, kAXFocusedWindowAttribute as CFString, &focusedWindow)
    
    guard windowResult == .success else {
        debugLog("Failed to get focused window!")
        return nil
    }
    
    return focusedWindow as! AXUIElement?
}

func onMouseDragged(event: NSEvent) {
    dragMouseMoved = true
}

func onMouseUp(event: NSEvent) {
    guard macsyReady.isReady else { return }
    defer {
        draggedWindowElement = nil
        draggedWindowInitialPosition = nil
        dragCandidate = nil
        dragMouseMoved = false
        toLeaveElement = nil
        toLeaveSectionWindow = nil
        toLeaveGridRect = nil
    }

    // Hide the layout switcher regardless of mode (actualMode or directMode).
    layoutSwitcherPanel.hide()

    movingWindowInfo = nil
    windowMovingOnScreen = nil
    isMovingAWindow = false
    previousPosition = nil
    previousVelocity = nil
    previousTime = nil
    lastShakeTime = Date().timeIntervalSince1970 + 0.75

    guard !isQuickSnapping,
          isFitting
    else { return }

    if isEditing || isSnapResizing || isQuickSnapping || draggedWindowElement == nil {
        setIsFitting(false)
        userLayouts.currentLayout.hide()
        return
    }

    let currentLayout = userLayouts.currentLayout

    switch currentLayout.layoutType {
    case .zone:
        handleZoneMouseUp()
    case .grid:
        handleGridMouseUp()
    }

    draggedWindowElement = nil
    draggedWindowInitialPosition = nil
}

private func handleZoneMouseUp() {
    toLeaveSectionWindow = getHoveredSectionWindow()
    toLeaveElement = draggedWindowElement

    guard let window = toLeaveElement else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveSectionWindow = nil
        userLayouts.currentLayout.materializedLayoutWindow?.hide()
        return
    }
    guard let windowId = getWindowID(from: window) else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveSectionWindow = nil
        userLayouts.currentLayout.materializedLayoutWindow?.hide()
        return
    }

    if let sectionWindow = toLeaveSectionWindow {
        if isFitting {
            if let (screenNumber, workspaceNumber) = SpaceLayoutPreferences.getCurrentScreenAndSpace(),
               let screen = resolveScreen(screenNumber: screenNumber) {
                snapAssignedWindow(element: window, windowId: windowId,
                                   target: sectionWindow.sectionConfig.getAXRect(on: screen),
                                   screenNumber: screenNumber, workspaceNumber: workspaceNumber,
                                   layoutName: userLayouts.currentLayoutName, sectionNumber: sectionWindow.number)
            }
        }

        setIsFitting(false)
        toLeaveElement = nil
        toLeaveSectionWindow = nil
        userLayouts.currentLayout.materializedLayoutWindow?.hide()
    } else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveSectionWindow = nil
        userLayouts.currentLayout.materializedLayoutWindow?.hide()
    }
}

private func handleGridMouseUp() {
    let gridLayoutWindow = userLayouts.currentLayout.gridLayoutWindow

    gridLayoutWindow?.updateSelectionToMousePosition()
    toLeaveElement = draggedWindowElement
    toLeaveGridRect = gridLayoutWindow?.getSelectionAXRect()

    guard let window = toLeaveElement else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveGridRect = nil
        gridLayoutWindow?.hide()
        return
    }
    guard let windowId = getWindowID(from: window) else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveGridRect = nil
        gridLayoutWindow?.hide()
        return
    }
    guard let snapRect = toLeaveGridRect else {
        setIsFitting(false)
        toLeaveElement = nil
        toLeaveGridRect = nil
        gridLayoutWindow?.hide()
        return
    }

    if isFitting {
        if let (screenNumber, workspaceNumber) = SpaceLayoutPreferences.getCurrentScreenAndSpace() {
            snapAssignedWindow(element: window, windowId: windowId, target: snapRect,
                               screenNumber: screenNumber, workspaceNumber: workspaceNumber,
                               layoutName: userLayouts.currentLayoutName, sectionNumber: -1)
        }
    }

    setIsFitting(false)
    toLeaveElement = nil
    toLeaveGridRect = nil
    gridLayoutWindow?.hide()
}

// MARK: - Window Cycling Functions

func cycleWindowsInZone(forward: Bool) {
    guard let focusedElement = getFocusedWindowAXUIElement(),
          let focusedWindowId = getWindowID(from: focusedElement) else {
        debugLog("No focused window found for cycling")
        return
    }
    
    // Check if the focused window is placed in a zone
    guard PlacedWindows.isVerifiedMember(windowId: focusedWindowId),
          let focusedIdentity = SnapWindowIdentity(focusedElement),
          PlacedWindows.ownerPIDs[focusedWindowId] == focusedIdentity.pid else {
        debugLog("Focused window is not placed in any zone")
        return
    }
    
    let windowsInZone = getWindowsInSameZone(as: focusedWindowId)
    
    // Need at least 2 windows to cycle
    guard windowsInZone.count > 1 else {
        debugLog("Not enough windows in zone to cycle (found \(windowsInZone.count))")
        return
    }
    
    // Find current window index
    guard let currentIndex = windowsInZone.firstIndex(where: { $0.windowId == focusedWindowId }) else {
        debugLog("Could not find current window in zone list")
        return
    }
    
    // Calculate next index
    let nextIndex: Int
    if forward {
        nextIndex = (currentIndex + 1) % windowsInZone.count
    } else {
        nextIndex = (currentIndex - 1 + windowsInZone.count) % windowsInZone.count
    }
    
    let targetWindow = windowsInZone[nextIndex]
    
    // Activate the target window
    activateWindow(element: targetWindow.element, windowId: targetWindow.windowId)
    
    debugLog("Cycled \(forward ? "forward" : "backward") to window \(targetWindow.windowId)")
}

// A historical assignment is not authority to move/raise a window on a
// different desktop. Require a current display/Space and visible CG identity.
func assignedWindowInActiveScope(windowId: UInt32, screenNumber: Int, spaceID: UInt64) -> AXUIElement? {
    guard PlacedWindows.screens[windowId] == screenNumber,
          PlacedWindows.spaceIDs[windowId] == spaceID,
          let screen = resolveScreen(screenNumber: screenNumber),
          SpaceLayoutPreferences.getSpaceContext(on: screen)?.id == spaceID,
          let pid = PlacedWindows.ownerPIDs[windowId],
          let element = assignedWindowElement(windowId: windowId),
          let actual = VerifiedSnap.frame(element),
          SnapFitPolicy.usableTarget(actual, within: visibleAXRect(on: screen)) != nil,
          isWindowVisibleForSnap(SnapWindowIdentity(pid: pid, windowId: windowId)) else { return nil }
    if PlacedWindows.isVerifiedMember(windowId: windowId) {
        reconcileAssignedGeometry(element: element)
        guard PlacedWindows.isVerifiedMember(windowId: windowId) else { return nil }
    }
    return element
}

func getWindowsInSameZone(as windowId: UInt32) -> [(windowId: UInt32, element: AXUIElement)] {
    guard let sectionNumber = PlacedWindows.windows[windowId], sectionNumber >= 0,
          let layoutName = PlacedWindows.layouts[windowId],
          let screenNumber = PlacedWindows.screens[windowId],
          let spaceID = PlacedWindows.spaceIDs[windowId] else {
        return []
    }
    
    var windowsInZone: [(windowId: UInt32, element: AXUIElement)] = []
    
    for (otherWindowId, otherSectionNumber) in PlacedWindows.windows {
        // Check if window is in the same zone (section, layout, screen, workspace)
        if PlacedWindows.isVerifiedMember(windowId: otherWindowId), otherSectionNumber == sectionNumber,
           PlacedWindows.layouts[otherWindowId] == layoutName,
           PlacedWindows.screens[otherWindowId] == screenNumber,
           let element = assignedWindowInActiveScope(windowId: otherWindowId, screenNumber: screenNumber, spaceID: spaceID) {
            reconcileAssignedGeometry(element: element)
            guard PlacedWindows.isVerifiedMember(windowId: otherWindowId) else { continue }
            windowsInZone.append((windowId: otherWindowId, element: element))
        }
    }
    
    // Sort by window ID for consistent ordering
    windowsInZone.sort { $0.windowId < $1.windowId }
    
    return windowsInZone
}

func activateWindow(element: AXUIElement, windowId: UInt32) {
    // Get the application from the window element
    var pid: pid_t = 0
    let result = AXUIElementGetPid(element, &pid)
    
    guard result == .success else {
        debugLog("Failed to get PID for window \(windowId)")
        return
    }
    
    guard let app = NSRunningApplication(processIdentifier: pid) else {
        debugLog("Failed to get running application for PID \(pid)")
        return
    }
    
    // Activate the application and bring the window to front
    app.activate()
    
    // Use AX API to raise the specific window
    AXUIElementPerformAction(element, kAXRaiseAction as CFString)
    
    debugLog("Activated window \(windowId) in application \(app.localizedName ?? "Unknown")")
}

func presentingShortcut(_ shortcut: String) -> String {
    let formattedShortcut = shortcut
        .replacingOccurrences(of: "Command", with: "⌘")
        .replacingOccurrences(of: "Control", with: "⌃")
        .replacingOccurrences(of: "Option", with: "⌥")
        .replacingOccurrences(of: "Shift", with: "⇧")
    
    return formattedShortcut
}
