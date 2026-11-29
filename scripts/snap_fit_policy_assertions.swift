import Foundation

func check(_ value: @autoclosure () -> Bool, _ message: String) {
    precondition(value(), message)
}
let target = CGRect(x: 100, y: 50, width: 500, height: 700)
let near = CGRect(x: 101, y: 49, width: 499, height: 701)
let farEdge = CGRect(x: 102, y: 50, width: 502, height: 700)
let limited = CGRect(x: 100, y: 50, width: 650, height: 700)
let shifted = CGRect(x: 120, y: 50, width: 650, height: 700)
let invalid = CGRect(x: CGFloat.nan, y: 0, width: 500, height: 700)
func decision(_ actual: CGRect?, previous: CGRect? = nil, attempts: Int = 4,
              accepted: Bool = true, resizable: Bool? = true) -> SnapFitResult? {
    SnapFitPolicy.terminalResult(target: target, actual: actual, previous: previous,
                                 attempts: attempts, limit: 4, accepted: accepted, resizable: resizable)
}
check(SnapFitPolicy.matches(target, target), "exact")
check(SnapFitPolicy.matches(near, target), "rounding tolerance")
check(!SnapFitPolicy.matches(farEdge, target), "far edge drift")
check(!SnapFitPolicy.valid(invalid), "non-finite geometry")
check(decision(near, attempts: 1) == .exact, "early success")
check(decision(limited, attempts: 1) == nil, "do not classify before retries")
check(decision(limited, previous: limited) == .limited, "stable constraint")
check(decision(limited, previous: limited, accepted: false) == .failed, "rejected writes")
check(decision(limited, resizable: false) == .limited, "fixed size")
check(decision(shifted, previous: shifted) == .failed, "position mismatch")
check(decision(nil) == .failed, "unreadable")
check(decision(invalid) == .failed, "invalid")
check(decision(limited, previous: target) == .failed, "unstable mismatch")
check(decision(target, accepted: false) == .exact, "actual result wins")
let visible = CGRect(x: 0, y: 25, width: 1200, height: 775)
check(SnapFitPolicy.usableTarget(CGRect(x: 0, y: 0, width: 600, height: 800), within: visible) == CGRect(x: 0, y: 25, width: 600, height: 775), "menu bar clipping")
check(SnapFitPolicy.usableTarget(goalOutside(), within: visible) == nil, "fully outside usable screen")
check(SnapFitPolicy.usableTarget(target, within: visible) == target, "in-bounds region unchanged")
func goalOutside() -> CGRect { CGRect(x: 1300, y: 0, width: 100, height: 100) }
let raw = CGRect(x: 0, y: 0, width: 600, height: 800)
let edited = CGRect(x: 0, y: 25, width: 680, height: 775)
check(SnapFitPolicy.preserveClippedEdges(raw: raw, visible: visible, edited: edited) == CGRect(x: 0, y: 0, width: 680, height: 800), "preserve hidden edge while adjusting boundary")
let movedEdge = CGRect(x: 0, y: 45, width: 600, height: 755)
check(SnapFitPolicy.preserveClippedEdges(raw: raw, visible: visible, edited: movedEdge) == movedEdge, "honor intentional movement of clipped edge")
check(SnapFitPolicy.linkedResizeDelta(requested: 20, growing: [100], shrinking: [50]) == 20, "shared delta")
check(SnapFitPolicy.linkedResizeDelta(requested: 100, growing: [100], shrinking: [50, 10]) == 9, "clamp to smallest shrinking region")
check(SnapFitPolicy.linkedResizeDelta(requested: -100, growing: [12, 50], shrinking: [100]) == -11, "clamp reverse direction")
check(SnapFitPolicy.linkedResizeDelta(requested: 1, growing: [100], shrinking: [1]) == 0, "never collapse a region")
check(SnapFitPolicy.linkedResizeDelta(requested: 1, growing: [], shrinking: [50]) == nil, "both sides required")
check(SnapFitPolicy.linkedResizeDelta(requested: .nan, growing: [100], shrinking: [50]) == nil, "reject invalid delta")
print("PASS: 25 snap geometry and decision assertions")
