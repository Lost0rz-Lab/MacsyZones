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
import CoreGraphics

class OriginalWindowProperties {
    static var windowSizeMap: [UInt32: CGSize] = [:]
    static var windowPositionMap: [UInt32: CGPoint] = [:]
    
    static func update(windowID: UInt32) {
        let windowList = CGWindowListCopyWindowInfo(.optionIncludingWindow, windowID) as NSArray?
        
        guard let windowInfoList = windowList as? [[String: AnyObject]], let windowInfo = windowInfoList.first else {
            debugLog("Failed to retrieve window info")
            return
        }
        
        if let boundsDict = windowInfo[kCGWindowBounds as String] as? [String: CGFloat] {
            let width = boundsDict["Width"] ?? 0
            let height = boundsDict["Height"] ?? 0
            let size = CGSize(width: width, height: height)
            windowSizeMap[windowID] = size
            
            let x = boundsDict["X"] ?? 0
            let y = boundsDict["Y"] ?? 0
            let position = CGPoint(x: x, y: y)
            windowPositionMap[windowID] = position
        } else {
            debugLog("Failed to retrieve window bounds")
        }
    }
    
    static func getWindowSize(for windowID: UInt32) -> CGSize? {
        return windowSizeMap[windowID]
    }
    
    static func getWindowPosition(for windowID: UInt32) -> CGPoint? {
        return windowPositionMap[windowID]
    }
}

class PlacedWindows {
    static var windows: [UInt32: Int] = [:]
    static var elements: [UInt32: AXUIElement] = [:]
    static var layouts: [UInt32: String] = [:]
    static var workspaces: [UInt32: Int] = [:]
    static var spaceIDs: [UInt32: UInt64] = [:]
    static var screens: [UInt32: Int] = [:]
    static var ownerPIDs: [UInt32: pid_t] = [:]
    static var fitResults: [UInt32: SnapFitResult] = [:]
    static var verifiedFrames: [UInt32: CGRect] = [:]
    
    static func place(windowId: UInt32, screenNumber: Int, workspaceNumber: Int, spaceID: UInt64, layoutName: String, sectionNumber: Int, element: AXUIElement, ownerPID: pid_t, fit: SnapFitResult = .pending) {
        windows[windowId] = sectionNumber
        elements[windowId] = element
        layouts[windowId] = layoutName
        screens[windowId] = screenNumber
        workspaces[windowId] = workspaceNumber
        spaceIDs[windowId] = spaceID
        ownerPIDs[windowId] = ownerPID
        fitResults[windowId] = fit
        verifiedFrames.removeValue(forKey: windowId)
    }
    
    static func unplace(windowId: UInt32) {
        windows.removeValue(forKey: windowId)
        elements.removeValue(forKey: windowId)
        layouts.removeValue(forKey: windowId)
        screens.removeValue(forKey: windowId)
        workspaces.removeValue(forKey: windowId)
        spaceIDs.removeValue(forKey: windowId)
        ownerPIDs.removeValue(forKey: windowId)
        fitResults.removeValue(forKey: windowId)
        verifiedFrames.removeValue(forKey: windowId)
    }
    
    // Recovery ownership outlives membership if the layout/zone is deleted.
    static func detachMembership(windowId: UInt32) {
        windows.removeValue(forKey: windowId)
        layouts.removeValue(forKey: windowId)
        screens.removeValue(forKey: windowId)
        workspaces.removeValue(forKey: windowId)
        spaceIDs.removeValue(forKey: windowId)
    }

    static func canLinkedResize(windowId: UInt32) -> Bool {
        isPlaced(windowId: windowId) && ownerPIDs[windowId] != nil
            && fitResults[windowId] != .restoring
    }

    static func isVerifiedMember(windowId: UInt32) -> Bool {
        isPlaced(windowId: windowId)
            && (fitResults[windowId] == .exact || fitResults[windowId] == .limited)
    }

    static func isPlaced(windowId: UInt32) -> Bool {
        return windows.keys.contains(windowId)
    }
    
    static func isPlaced(layoutName: String, windowId: UInt32) -> Bool {
        return layouts.keys.contains(windowId) && layouts[windowId] == layoutName
    }
}
