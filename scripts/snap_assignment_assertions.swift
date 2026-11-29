// Actual production assignment/restore methods and PlacedWindows map.
func assign(_ item: AXUIElement, _ target: CGRect = goal, section: Int = 1) {
    snapAssignedWindow(element: item, windowId: item.id, target: target, screenNumber: 1,
                       workspaceNumber: 1, layoutName: "Test", sectionNumber: section)
}
func clearAssignments() {
    reset()
    for (id, pid) in Array(PlacedWindows.ownerPIDs) { forgetAssignedWindow(pid: pid, windowId: id) }
    userLayouts.layouts = ["Test": FakeLayout()]
}
clearAssignments()
let constrained = window(101)
constrained.minimumWidth = 650
assign(constrained)
precondition(PlacedWindows.fitResults[101] == .pending && PlacedWindows.windows[101] == 1)
DispatchQueue.main.drain()
precondition(PlacedWindows.fitResults[101] == .limited && PlacedWindows.isVerifiedMember(windowId: 101))
assign(constrained, secondGoal, section: 2)
DispatchQueue.main.drain()
precondition(PlacedWindows.windows[101] == 2 && OriginalWindowProperties.getWindowSize(for: 101) == original.size)
restoreAssignedWindow(element: constrained, windowId: 101)
DispatchQueue.main.drain()
precondition(constrained.rect == original && !PlacedWindows.isPlaced(windowId: 101))
precondition(OriginalWindowProperties.getWindowSize(for: 101) == nil)

clearAssignments()
let rapid = window(102)
assign(rapid)
NSEvent.pressedMouseButtons = 1
assign(rapid, secondGoal)
DispatchQueue.main.drain()
precondition(PlacedWindows.fitResults[102] == .exact && rapid.rect == secondGoal)
precondition(OriginalWindowProperties.getWindowPosition(for: 102) == original.origin)

clearAssignments()
let edited = window(103)
edited.ignoreWrites = 2
assign(edited)
userLayouts.layouts["Test"]!.geometryRevision = UUID()
DispatchQueue.main.drain()
precondition(PlacedWindows.fitResults[103] == .failed && edited.positionWrites == 1)
restoreAssignedWindow(element: edited, windowId: 103)
DispatchQueue.main.drain()
precondition(!PlacedWindows.isPlaced(windowId: 103))

clearAssignments()
let rejected = window(104)
rejected.rejectPosition = true
assign(rejected)
DispatchQueue.main.drain()
precondition(PlacedWindows.fitResults[104] == .failed && !PlacedWindows.isVerifiedMember(windowId: 104))
rejected.rejectPosition = false
restoreAssignedWindow(element: rejected, windowId: 104)
DispatchQueue.main.drain()
precondition(rejected.rect == original && !PlacedWindows.isPlaced(windowId: 104))

clearAssignments()
let previousOwner = window(105)
assign(previousOwner)
forgetAssignedWindow(pid: 11, windowId: 105)
precondition(PlacedWindows.isPlaced(windowId: 105))
forgetAssignedWindow(pid: 10, windowId: 105)
DispatchQueue.main.drain()
precondition(!PlacedWindows.isPlaced(windowId: 105) && OriginalWindowProperties.getWindowSize(for: 105) == nil)
let nextOwner = window(105, pid: 11)
nextOwner.rect = CGRect(x: 40, y: 50, width: 700, height: 400)
let nextOriginal = nextOwner.rect
assign(nextOwner)
DispatchQueue.main.drain()
precondition(PlacedWindows.ownerPIDs[105] == 11 && OriginalWindowProperties.getWindowSize(for: 105) == nextOriginal.size)

clearAssignments()
let pendingRestore = window(106)
assign(pendingRestore)
restoreAssignedWindow(element: pendingRestore, windowId: 106)
DispatchQueue.main.drain()
precondition(pendingRestore.rect == original && !PlacedWindows.isPlaced(windowId: 106))

clearAssignments()
let clipped = window(107)
assign(clipped, CGRect(x: 0, y: 0, width: 600, height: 1000))
DispatchQueue.main.drain()
precondition(clipped.rect == CGRect(x: 0, y: 25, width: 600, height: 975) && PlacedWindows.fitResults[107] == .exact)
print("PASS: 7 assignment lifecycle scenarios")
