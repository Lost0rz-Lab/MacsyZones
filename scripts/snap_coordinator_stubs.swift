// Deterministic test-only AX and dispatch collaborators. No real windows.
import Foundation

typealias CFTypeRef = AnyObject
typealias CFString = String
enum AXError { case success, failure }
enum AXValueType { case cgPoint, cgSize }
struct AXValue {
    var point: CGPoint?
    var size: CGSize?
}
struct DarwinBoolean: ExpressibleByBooleanLiteral {
    var boolValue: Bool
    init(_ value: Bool) { boolValue = value }
    init(booleanLiteral value: Bool) { boolValue = value }
}
let kAXWindowsAttribute = "windows"
let kAXSizeAttribute = "size"
let kAXPositionAttribute = "position"
final class AXUIElement: NSObject {
    let pid: pid_t
    let id: UInt32
    var rect: CGRect
    var alive = true
    var resizable = true
    var minimumWidth: CGFloat = 0
    var ignoreWrites = 0
    var rejectPosition = false
    var positionWrites = 0
    var sizeWrites = 0
    init(_ pid: pid_t, _ id: UInt32, _ rect: CGRect) {
        self.pid = pid
        self.id = id
        self.rect = rect
    }
}
var fakeWindows: [AXUIElement] = []
func AXUIElementCreateApplication(_ pid: pid_t) -> AXUIElement {
    AXUIElement(pid, 0, .zero)
}
func AXUIElementGetPid(_ element: AXUIElement, _ pid: inout pid_t) -> AXError {
    guard element.alive else { return .failure }
    pid = element.pid
    return .success
}
func getWindowID(from element: AXUIElement) -> UInt32? { element.alive ? element.id : nil }
func AXUIElementCopyAttributeValue(_ element: AXUIElement, _ attribute: CFString, _ value: inout CFTypeRef?) -> AXError {
    guard attribute == kAXWindowsAttribute else { return .failure }
    value = fakeWindows.filter { $0.pid == element.pid && $0.alive } as NSArray
    return .success
}
func AXUIElementIsAttributeSettable(_ element: AXUIElement, _ attribute: CFString, _ value: inout DarwinBoolean) -> AXError {
    guard element.alive else { return .failure }
    value = DarwinBoolean(element.resizable)
    return .success
}
func AXValueCreate(_ type: AXValueType, _ point: inout CGPoint) -> AXValue? {
    AXValue(point: point, size: nil)
}
func AXValueCreate(_ type: AXValueType, _ size: inout CGSize) -> AXValue? {
    AXValue(point: nil, size: size)
}
func AXUIElementSetAttributeValue(_ element: AXUIElement, _ attribute: CFString, _ value: AXValue) -> AXError {
    guard element.alive else { return .failure }
    if attribute == kAXPositionAttribute {
        element.positionWrites += 1
        if element.rejectPosition { return .failure }
    } else {
        element.sizeWrites += 1
        if !element.resizable { return .failure }
    }
    if element.ignoreWrites > 0 {
        element.ignoreWrites -= 1
        return .success
    }
    if let point = value.point { element.rect.origin = point }
    if let size = value.size {
        element.rect.size = CGSize(width: max(size.width, element.minimumWidth), height: size.height)
    }
    return .success
}
func getElementSizeAndPosition(element: AXUIElement) -> (size: CGSize, position: CGPoint)? {
    element.alive ? (element.rect.size, element.rect.origin) : nil
}
func debugLog(_ message: String) {}
enum NSEvent { static var pressedMouseButtons = 0 }
struct FakeDeadline {
    static func now() -> Self { Self() }
    static func + (lhs: Self, rhs: TimeInterval) -> Self { lhs }
}
final class DispatchQueue {
    static let main = DispatchQueue()
    var pending: [() -> Void] = []
    func asyncAfter(deadline: FakeDeadline, execute: @escaping () -> Void) {
        pending.append(execute)
    }
    func next() { pending.removeFirst()() }
    func drain() {
        var count = 0
        while !pending.isEmpty {
            count += 1
            precondition(count < 100, "unbounded retries")
            next()
        }
    }
}

enum LayoutType { case zone, grid }
final class FakeLayout {
    var layoutType: LayoutType = .zone
    var sectionConfigs: [Int: Int] = [1: 1, 2: 2]
    var geometryRevision = UUID()
}
final class FakeLayouts { var layouts: [String: FakeLayout] = ["Test": FakeLayout()] }
let userLayouts = FakeLayouts()
final class NSScreen {
    static var screens = [NSScreen()]
    var frame = CGRect(x: 0, y: 0, width: 1600, height: 1000)
    var visibleFrame = CGRect(x: 0, y: 0, width: 1600, height: 975)
}
func resolveScreen(screenNumber: Int) -> NSScreen? { screenNumber == 1 ? NSScreen.screens.first : nil }
final class OriginalWindowProperties {
    static var windowSizeMap: [UInt32: CGSize] = [:]
    static var windowPositionMap: [UInt32: CGPoint] = [:]
    static func getWindowSize(for windowID: UInt32) -> CGSize? { windowSizeMap[windowID] }
    static func getWindowPosition(for windowID: UInt32) -> CGPoint? { windowPositionMap[windowID] }
}
struct FakeDonation { func count() {} }
let donationReminder = FakeDonation()

final class SpaceLayoutPreferences {
    static var context: (number: Int, id: UInt64)? = (1, 101)
    static func getSpaceContext(on screen: NSScreen) -> (number: Int, id: UInt64)? { context }
}

struct CGWindowListOption: OptionSet {
    let rawValue: Int
    static let optionOnScreenOnly = Self(rawValue: 1)
    static let excludeDesktopElements = Self(rawValue: 2)
}
let kCGNullWindowID: UInt32 = 0
let kCGWindowNumber = "number"
let kCGWindowOwnerPID = "pid"
var hiddenWindowIDs: Set<UInt32> = []
func CGWindowListCopyWindowInfo(_ options: CGWindowListOption, _ id: UInt32) -> [[String: Any]]? {
    fakeWindows.filter { $0.alive && !hiddenWindowIDs.contains($0.id) }.map {
        [kCGWindowNumber: $0.id, kCGWindowOwnerPID: $0.pid]
    }
}
