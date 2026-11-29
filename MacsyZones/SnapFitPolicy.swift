// Part of MacsyZones; licensed under GPL-3.0. See LICENSE.
import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

enum SnapFitResult: String {
    case pending, exact, limited, failed, restoring, cancelled
}

enum SnapFitPolicy {
    static let tolerance: CGFloat = 2
    static let maximumAttempts = 4
    static let verificationDelay: TimeInterval = 0.12

    static func valid(_ rect: CGRect) -> Bool {
        [rect.origin.x, rect.origin.y, rect.size.width, rect.size.height].allSatisfy { $0.isFinite }
            && rect.size.width > 0 && rect.size.height > 0
    }

    static func usableTarget(_ requested: CGRect, within visible: CGRect) -> CGRect? {
        guard valid(requested), valid(visible) else { return nil }
        let clipped = requested.intersection(visible)
        return valid(clipped) ? clipped : nil
    }

    static func preserveClippedEdges(raw: CGRect, visible: CGRect, edited: CGRect) -> CGRect? {
        guard let shown = usableTarget(raw, within: visible), valid(edited) else { return nil }
        let minX = raw.minX < shown.minX && abs(edited.minX - shown.minX) <= tolerance ? raw.minX : edited.minX
        let minY = raw.minY < shown.minY && abs(edited.minY - shown.minY) <= tolerance ? raw.minY : edited.minY
        let maxX = raw.maxX > shown.maxX && abs(edited.maxX - shown.maxX) <= tolerance ? raw.maxX : edited.maxX
        let maxY = raw.maxY > shown.maxY && abs(edited.maxY - shown.maxY) <= tolerance ? raw.maxY : edited.maxY
        let result = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        return valid(result) ? result : nil
    }

    // A shared delta keeps both edges moving together, even when one
    // region reaches its minimum geometric size. App-specific constraints
    // are measured separately by verified snapping.
    static func linkedResizeDelta(requested: CGFloat, growing: [CGFloat], shrinking: [CGFloat]) -> CGFloat? {
        guard requested.isFinite, !growing.isEmpty, !shrinking.isEmpty,
              (growing + shrinking).allSatisfy({ $0.isFinite && $0 >= 1 }),
              let smallestGrowing = growing.min(), let smallestShrinking = shrinking.min() else { return nil }
        return min(max(requested, 1 - smallestGrowing), smallestShrinking - 1)
    }

    static func samePosition(_ a: CGPoint, _ b: CGPoint) -> Bool {
        abs(a.x - b.x) <= tolerance && abs(a.y - b.y) <= tolerance
    }

    static func sameSize(_ a: CGSize, _ b: CGSize) -> Bool {
        abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }

    static func matches(_ actual: CGRect, _ target: CGRect) -> Bool {
        valid(actual) && valid(target)
            && samePosition(actual.origin, target.origin)
            && sameSize(actual.size, target.size)
            && abs(actual.maxX - target.maxX) <= tolerance
            && abs(actual.maxY - target.maxY) <= tolerance
    }

    // A persistent size mismatch suggests a constraint; it does not prove a
    // specific minimum size. Never call a position mismatch an exact fit.
    static func terminalResult(target: CGRect, actual: CGRect?, previous: CGRect?,
                               attempts: Int, limit: Int, accepted: Bool,
                               resizable: Bool?) -> SnapFitResult? {
        guard valid(target) else { return .failed }
        if let actual, matches(actual, target) { return .exact }
        guard attempts >= limit else { return nil }
        guard let actual, valid(actual), samePosition(actual.origin, target.origin),
              !sameSize(actual.size, target.size) else { return .failed }
        if resizable == false && accepted { return .limited }
        if accepted, let previous, matches(actual, previous) { return .limited }
        return .failed
    }
}
