# Verified window snapping (P1 + P2)

## Scope
Keep existing layouts, coordinates, preferences and UI. Unify verification for zone drag, grid drag, Quick Snapper and final linked resizing. Live resize and drag restoration remain immediate. Based on upstream main, independently of localization PR.

## Ownership and contract
Macsy.swift owns transient per-(PID, window ID) operation tokens and AX writes. SnapFitPolicy owns geometry decisions (2 logical points on origin, size and far edges; at most four attempts, 120 ms verification delay). PlacedWindows remains the sole authoritative exact-fit zone membership map. Capture original size before first placement, not on repeated snaps. Capture layout/screen/workspace/section at request time. Record membership only after exact verification; constrained/failed windows stay untracked and do not participate in linked resizing or zone cycling. A persistent mismatch suggests a constraint, not proof of a minimum size.

## Execution
Validate target and identity; write once; read actual AX size and position after delay. If not exact, try a bounded next attempt, alternating write ordering. Recover an invalid AX reference only within its original process and exact window ID. Never retry the current focused window or title match. Known non-resizable windows receive only position writes. New operations supersede old tokens; mouse-down cancels pending corrections. Ignore observer notifications from pending operations; short-lived final-position suppression avoids self-generated unplacement. No recurring timer or popup. Existing multi-display coordinates are not redesigned.

## Acceptance
- Exact, tolerance, far-edge mismatch, delayed success, stable size constraint, rejected writes, unreadable/invalid frames and non-resizable windows.
- Rapid re-snap A→B, focus switch, drag during retry, close target, equal titles across apps, quick unsnap during retry; no stale or wrong-window writes.
- Drag, grid, keyboard, linked resize with fast mouse-up (final targets use saved layout), restore original size and cycling.
- Real macOS: Chrome, native AppKit/SwiftUI, Electron, fixed-size windows; mixed-scale displays and menu bar/Dock boundaries.
- Existing lifecycle checks plus scripts/check_snap_fit_policy.sh and scripts/check_snap_coordinator.sh (actual production coordinator with deterministic AX/queue stubs), Xcode build, UI smoke tests. Pure policy tests are not evidence of real AX integration.

## Scope caveats
The existing initial drag-window resolution is retained; identity safety applies after a target is resolved. New mouse-down cancels all pending verification transactions conservatively. AX writes are synchronous system calls; four attempts bound retries, not wall-clock duration. Limited or failed windows are not placed and cannot be cycled/linked-resized as exact members. Full GUI compatibility requires macOS testing.
