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
import CoreGraphics

private var lastFocusedDisplayID: Int?

func getFocusedScreen() -> NSScreen? {
    if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) {
        lastFocusedDisplayID = getScreenNumber(screen: screen)
        return screen
    }
    if let number = lastFocusedDisplayID, let screen = resolveScreen(screenNumber: number) { return screen }
    return NSScreen.main
}

// NSScreenNumber is the CGDirectDisplayID on supported macOS versions.
func getScreenNumber(screen: NSScreen) -> Int? {
    guard let value = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
          value.uint32Value != 0 else { return nil }
    return Int(value.uint32Value)
}

func displayUUID(for screenNumber: Int) -> String? {
    guard let id = UInt32(exactly: screenNumber),
          let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
    return CFUUIDCreateString(kCFAllocatorDefault, uuid) as String
}

func resolveScreen(screenNumber: Int) -> NSScreen? {
    if let screen = NSScreen.screens.first(where: { getScreenNumber(screen: $0) == screenNumber }) {
        return screen
    }

    return nil
}

func centerWindowOnFocusedScreen(_ window: NSWindow) {
    guard let screen = getFocusedScreen() else {
        window.center()
        return
    }
    
    let screenFrame = screen.visibleFrame
    let windowFrame = window.frame
    
    let x = screenFrame.origin.x + (screenFrame.width - windowFrame.width) / 2
    let y = screenFrame.origin.y + (screenFrame.height - windowFrame.height) / 2
    
    window.setFrameOrigin(NSPoint(x: x, y: y))
}
