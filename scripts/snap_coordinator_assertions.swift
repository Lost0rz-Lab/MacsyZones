// Execute the production coordinator against the deterministic collaborators.
let goal = CGRect(x: 100, y: 50, width: 500, height: 700)
let original = CGRect(x: 20, y: 10, width: 800, height: 500)
var results: [SnapFitResult] = []
func window(_ id: UInt32, pid: pid_t = 10) -> AXUIElement {
    let item = AXUIElement(pid, id, original)
    fakeWindows.append(item)
    return item
}
func start(_ item: AXUIElement, target: CGRect = goal) {
    VerifiedSnap.start(element: item, target: target, attempts: 10) { result, _ in results.append(result) }
}
func reset() {
    VerifiedSnap.cancelAll()
    DispatchQueue.main.drain()
    NSEvent.pressedMouseButtons = 0
    results = []
    fakeWindows = []
}

let first = window(1)
start(first)
precondition(results.isEmpty && VerifiedSnap.pending(windowId: 1))
precondition(VerifiedSnap.suppressMove(element: first, position: first.rect.origin))
DispatchQueue.main.drain()
precondition(results == [.exact] && first.rect == goal && first.positionWrites == 1)
precondition(!VerifiedSnap.pending(windowId: 1))

reset()
let delayed = window(2)
delayed.ignoreWrites = 2
start(delayed)
DispatchQueue.main.drain()
precondition(results == [.exact] && delayed.positionWrites == 2 && delayed.rect == goal)

reset()
let limited = window(3)
limited.minimumWidth = 650
start(limited)
DispatchQueue.main.drain()
precondition(results == [.limited] && limited.rect.width == 650 && limited.rect.origin == goal.origin)
precondition(limited.positionWrites == 4 && limited.sizeWrites == 4)

reset()
let fixed = window(4)
fixed.resizable = false
start(fixed)
DispatchQueue.main.drain()
precondition(results == [.limited] && fixed.sizeWrites == 0)

reset()
let denied = window(5)
denied.rejectPosition = true
start(denied)
DispatchQueue.main.drain()
precondition(results == [.failed] && denied.positionWrites == 4)

reset()
let repeated = window(6)
let secondGoal = CGRect(x: 700, y: 100, width: 550, height: 600)
start(repeated)
start(repeated, target: secondGoal)
DispatchQueue.main.drain()
precondition(results == [.exact] && repeated.rect == secondGoal && repeated.positionWrites == 2)

reset()
let cancelled = window(7)
start(cancelled)
let writes = cancelled.positionWrites
VerifiedSnap.cancelAll()
DispatchQueue.main.drain()
precondition(results.isEmpty && cancelled.positionWrites == writes)

reset()
let pressed = window(8)
start(pressed)
NSEvent.pressedMouseButtons = 1
DispatchQueue.main.drain()
precondition(results == [.exact] && pressed.positionWrites == 1)

reset()
let old = window(9)
old.ignoreWrites = 2
start(old)
old.alive = false
let wrong = window(9, pid: 11)
let replacement = window(9)
DispatchQueue.main.drain()
precondition(results == [.exact] && replacement.rect == goal && wrong.positionWrites == 0)

reset()
let closed = window(10)
start(closed)
closed.alive = false
let other = window(11, pid: 20)
DispatchQueue.main.drain()
precondition(results == [.failed] && other.positionWrites == 0)

reset()
let a = window(12)
let b = window(13)
start(a)
start(b, target: secondGoal)
DispatchQueue.main.drain()
precondition(results == [.exact, .exact] && a.rect == goal && b.rect == secondGoal)

reset()
let invalid = window(14)
start(invalid)
start(invalid, target: .zero)
DispatchQueue.main.drain()
precondition(results == [.failed] && invalid.positionWrites == 1)

reset()
let live = window(15)
start(live)
VerifiedSnap.immediate(element: live, target: original)
DispatchQueue.main.drain()
precondition(results.isEmpty && live.rect == original && live.positionWrites == 2)

reset()
let revisionChanged = window(16)
var revisionCurrent = true
VerifiedSnap.start(element: revisionChanged, target: goal, attempts: 4, isCurrent: { revisionCurrent }) { result, _ in results.append(result) }
revisionCurrent = false
DispatchQueue.main.drain()
precondition(results == [.cancelled] && revisionChanged.positionWrites == 1)

reset()
let dragged = window(17)
let unaffected = window(18)
start(dragged)
start(unaffected)
VerifiedSnap.cancel(SnapWindowIdentity(dragged)!)
DispatchQueue.main.drain()
precondition(results == [.exact] && unaffected.rect == goal && dragged.positionWrites == 1)
reset()
let staleNotice = window(19)
start(staleNotice)
DispatchQueue.main.drain()
precondition(VerifiedSnap.suppressMove(element: staleNotice, position: goal.origin))
staleNotice.rect.origin.x += 100
precondition(!VerifiedSnap.suppressMove(element: staleNotice, position: goal.origin))
print("PASS: 16 production coordinator scenarios")
