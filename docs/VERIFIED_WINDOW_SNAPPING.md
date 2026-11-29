# Verified window snapping (P1 + P2, audit remediation)

## Scope and invariants
Keep stored layouts, percentage geometry, shortcuts and UI. Existing PlacedWindows owns requested membership, with explicit pending/exact/limited/failed fit status and owner PID. Only exact and limited members are eligible for cycling; pending/failed members retain recovery and linked-resize eligibility. Capture original AX frame once per assignment lifecycle, release it on detach, successful restore or confirmed window destruction. Failed restores retain the snapshot. No persistent state migration.

## Execution
One bounded coordinator per (PID, Window ID), max four attempts, 120 ms between verification, 2 logical point geometry tolerance. Same-identity AX refresh only. New operations supersede previous tokens. Ordinary clicks do not cancel. A real drag binds the CG window under the initial mouse-down to a matching AX movement notification and pointer displacement; no focus fallback. Confirmed drag cancels only that identity. Layout revision and usable screen bounds are checked before retries and commit; removed/changed layouts cannot commit old exact-fit results. On mouse-up final linked-resize targets come from saved geometry, not queued drag work. Live resize remains immediate.
Clip executed target rectangles to the current screen visibleFrame in AX coordinates; do not rewrite stored zone proportions. Zone overlay, hover hit-test and AX target use the same clipped visible region; linked-resize persistence preserves untouched raw edges that were clipped only for presentation. Main-thread AX calls remain synchronous; retry count does not bound wall-clock time.

## Checks
Run scripts/check_snap_fit_policy.sh and scripts/check_snap_coordinator.sh. The latter extracts production coordinator, assignment/restore methods and PlacedWindows with deterministic AX/queue/layout collaborators. Existing lifecycle checks, real Xcode build and macOS GUI tests still required: fast drag, focus switch, click during verification, repeated linked resize, constrained window recovery, layout edit/delete, mixed displays and app window closure. The strict drag heuristic intentionally fails closed if the matching movement notification is missing; real-world drag acceptance needs testing. No CI or release claim.

## Layout and restore lifecycle
Layout save remaps surviving section numbers before renumbering and detaches deleted zones. Rename migrates membership; deletion retains recovery ownership without membership. Restore has a separate restoring status and is excluded from linked resizing; layout edits do not cancel restoration. A resize notification invalidates stale measured fit without writing geometry. Optional resize notification registration must not disable move/destroy observation. Apps lacking resize notifications still require real GUI validation.

Zone numbers are reserved for the duration of an edit (including deleted committed zones), so delete-and-add cannot accidentally transfer old membership to a new zone. Surviving members are conservatively invalidated after a geometry edit until the next verified adjustment.

## Integration and safety follow-up
The custom edition and verified snapping are integrated without reintroducing commercial entry points. Linked resize resolves the stored PID/window ID before writing, cycling excludes unkeyed grid selections rather than treating every grid rectangle as a single zone, and layout rename refuses an occupied name. Grid-region cycling would require explicit region identity and is not claimed here. Added a stale-element assignment regression. All runtime and combined build gates remain pending.

External moves with user-only fallback enabled now invalidate measured fit without performing fallback AX writes or discarding recovery ownership. Added an external-position regression for the shared geometry reconciler; notification routing still needs real UI acceptance.

## Linked resize transaction follow-up
A resize session pins the initiating layout object, revision, display number, full frame and visible frame; stale mouse-up or delayed writes cannot commit into a different layout. A common delta is clamped before any zone is resized, keeping opposing edges together and every region at least one logical point wide/high. Abandoned immediate writes are marked failed rather than left pending; the recovery snapshot remains available. No automatic rollback writes on a stale context. Six new pure geometry assertions; real AppKit gesture, monitor-change and layout-switch acceptance remains required.

## Notification and final commit follow-up
Moved AX notifications reject unreadable, wrong-type and nonfinite positions rather than treating missing geometry as zero. Recent self-write suppression checks the current measured position, not a stale queued event. Final linked resize invalidates previous fit for each affected member before attempting a fresh snap, including members whose AX reference or display has become unavailable. Recovery is retained. Added one coordinator and one assignment scenario. Runtime notification routing still requires macOS acceptance.

## Observer lifecycle follow-up (R1)
Window observation records the exact PID/window identity and AX element at registration, removes the title fallback, and handles destruction on the main actor using the observer/element record. Reconcile only retires absent identities after successful typed AX enumeration and an all-window CG snapshot, with an additional identity lookup. All move callbacks are serialized on the main actor without global dropping; per-window coalescing is deferred until real AX throughput can be measured. macOS destruction, Space and event throughput tests remain required.

## Display and resize cancellation follow-up (R2)
Live assignments use NSScreenNumber/CGDirectDisplayID, not a mutable array index. Preferences add an optional UUID namespace; historic keys decode and remain stored, but ambiguous legacy keys are not automatically rebound to a display. Explicitly select a layout on each display/Space to save the new UUID mapping. With separate Spaces enabled, match the focused display's managed-space record by UUID (or Main for the primary display); unknown mappings fail closed. With shared Spaces, use the global active Space. Display topology changes cancel linked resizing, detach stale assignments while retaining recovery, and clear overlays. One active resizer is canceled by layout changes, hide/edit/close paths and Space changes. No Xcode or real multi-display evidence yet; validate private CGS dictionary keys, supported macOS versions, migration and interruption behavior.

## Layout references and recovery follow-up (R3a)
Rename/delete migrate every saved desktop reference. Changed grid geometry detaches old unkeyed selections but retains recovery. Drag-detach uses immediate size restoration without delayed writes; failed or unconfirmed restores retain the snapshot. Added topology, failed detach and successful detach assignment scenarios, and a no-op collaborator for the extracted lazy lifecycle test. Full GUI and macOS validation pending.

## Interaction follow-up (R3b)
Zone overlay hide completions are fenced by visibility generation; hover work is tied to the originating layout object/revision and cursor push/pop is balanced per view. Hover resizer eligibility requires a matching display and Space plus measured frame intersection. Hover discovery is suspended during an active resize. Real AppKit animation and cursor tests remain required.

## Final source review follow-up
Compensating retirement requires a fresh successful typed AX enumeration and a fresh CG absence, rather than treating refresh failure as closure. Replacing a registered AX element removes old registrations; a late destroy callback preserves a live replacement. Global resize cancellation also hides its old overlay. Assignment completion requires a fresh readable frame and rejects exact/limited state if the new measurement no longer supports it. Real AppKit/AX behavior and full compile still pending.

## WP01 scope isolation
Runtime membership records managed Space ID in addition to ordinal. Snap retries stop if the original Space is no longer active. Linked resize writes only to visible assigned windows in the initiating display/Space; other affected members are invalidated without writes. Cycling rechecks current scope and geometry. Busy interaction move callbacks still reconcile measured state. Destroy cleanup requires fresh absence evidence and retries once under the same registration. Added three assignment scenarios; no macOS execution yet.

## WP02/WP03 editor and resource isolation
Grid visibility transitions use generation checks; selection is pinned to the displayed screen. Grid editing pins the original layout/revision and saves before invalidating assignments, with rollback on a failed file write. UserData writes individual files atomically and explicit editor rename/delete/save failures surface an alert. Layout rename/delete persist the layout file before migrating preferences; cross-file crash atomicity is not yet provided (dangling references fail closed). Deleted layouts close resizers and Grid windows. Separate monitor handles are released on termination, and QuickSnap uses typed AX arrays and verified owner identity. GUI and save-failure acceptance still pending.

## WP follow-up review
Explicit create/duplicate persist the layout before saving preferences; rename/delete update current desktop and all affected references in one preference-file write. Linked resize rolls its template back on failed persistence without new AX writes; existing live writes are invalidated and recovery retained. Active-scope access verifies measured fit for verified members, including hover; Space notifications proactively cancel stale pending snaps and restores even if the user quickly switches back. Restore completion rechecks the full measured frame before deleting recovery. Added switch-away/back scenario. Cross-file crash atomicity and macOS execution remain open.

## Persistence closure
Rename/delete now stage both versioned layout and desktop preference snapshots in a durable atomic journal, replay both files idempotently, and remove the journal only after both writes succeed. A post-intent replay failure keeps the new snapshot authoritative and blocks subsequent writes until recovery succeeds. Both file readers consult pending intent. Zone editor stages numbered geometry, persists before mutating live layout or assignment maps, and retains draft on write failure. Creation/duplication keep ordered single-file writes (a failed preference write cannot point to an absent layout). Full macOS integration remains pending.

## Persistence and scope regression coverage
Added a standalone production journal extraction runner `bash scripts/check_layout_journal.sh` with 12 filesystem assertions covering pre-intent failure, partial materialization, logical reads, blocked overwrite, replay, normal commit and corrupt journal. The coordinator extraction now includes actual scope/cycling methods with deterministic visibility stubs; two new assignment scenarios cover mismatched display/Space, hidden or moved windows and cycling exclusion. These are not AppKit integration tests.

## C01 editor ownership
The global editing coordinator retains a weak reference to its originating overlay; switching selection cancels the old session and Grid cannot open a Zone editor. Create/duplicate/rename return explicit success; dialogs pin source layout identity and revision, and only successful creation/duplication starts editing. Picker selection uses an explicit setter instead of a global onChange that rewrote automatic desktop selections. Layout serialized data rolls back on failed writes. Added extracted lifecycle assertions for duplicate start, owner switching and Grid rejection.

## C02/C03 lifecycle closure
QuickSnap refocus is tied to panel generation and fresh window identity. Section disposal clears hosting views, delegates, child relationships and weak owner links; layout deletion removes monitor and editor hosting references explicitly. Retired resizers close synchronously before tracking is removed; duplicate retirement is harmless. Failed desktop preference writes restore the serialized cache and report missing screen context. Persistent desktop preferences intentionally remain keyed by display UUID plus desktop ordinal for compatibility across login/reboot; runtime AX operations use ManagedSpaceID. Desktop reordering therefore follows ordinal, not a guaranteed persistent private Space identity. Native GUI and integration validation remain pending.

QuickSnap list selection also validates bounds and fresh window identity and shares the panel generation-gated refocus. Hidden tracked hover resizers can be shown again; nontracked controls are retired before removal.

## D-WP01
Correct both labeled deletion callbacks. Hard-hide previous layout on selection changes and on display/Space cleanup; synchronous teardown cancels controls and invalidates animation generations. Display topology changes stop the actual editing owner. Hover geometry derives from committed section geometry on the current screen, not stale overlay frames. Popover automatic preference restoration and switchToCurrent respect the feature flag. Native validation pending.

## D-WP02
Observer entries retain their originating running application; retries, activation scans, and termination delivery check application lifetime; move/resize callbacks require the current observer and registered element. Consolidated activation scan into one path. Assignment start and retry require visible CG owner/window identity in addition to target display and active ManagedSpaceID. This is a conservative on-screen gate, not proof of exact private per-window Space membership; cross-active-display explicit snaps remain allowed. Added hidden-before-start and hidden-during-retry scenarios. Native verification pending.

## D-WP03 regression and build gate
QuickSnapper extraction now includes the production refocusAfterSnap method, with four new assertions for active delivery, close-before-delivery, closed invocation and close/reopen generation. Hidden window start/retry scenarios were added to assignment coverage (26 scenarios). Both directions of hover geometry reject invalid projected frames. Before merge, run the actual checkout test scripts and full native Xcode build; Linux fragment checks alone are not acceptance. No automated workflow triggered by this change.

## Native acceptance bootstrap
The repository previously had no workflow. `.github/workflows/macos-acceptance.yml` runs both an unsigned Debug Xcode build (including bundle localization checks) and all six existing source regression entry points on GitHub-hosted macOS for every PR update, including Draft. Both jobs verify the checked-out PR head. This is a temporary full-check bootstrap gate, not a trusted-base Engineering Governance router, signed release, or actual GUI acceptance. No secrets, publishing, self-hosted runner or write token is needed. Runner image/toolchain are recorded in logs. Any failure blocks acceptance; successful build alone does not establish actual AX/Space behavior.
