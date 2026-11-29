#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
{
  cat "$root/scripts/snap_coordinator_stubs.swift"
  cat "$root/MacsyZones/SnapFitPolicy.swift"
  awk '/^struct SnapWindowIdentity:/ { active=1; found=1 } /^func isElementResizable\(/ { active=0; ended=1 } active { print } END { if (!found || !ended) exit 1 }' "$root/MacsyZones/Macsy.swift"
  awk '/^func resizeAndMoveWindow\(/ { active=1; found=1 } /^func getElementSizeAndPosition\(/ { active=0; ended=1 } active { print } END { if (!found || !ended) exit 1 }' "$root/MacsyZones/Macsy.swift"
  awk '/^func snapAssignedWindow\(/ { active=1; found=1 } /^func retrieveFreshWindowElement\(/ { active=0; ended=1 } active { print } END { if (!found || !ended) exit 1 }' "$root/MacsyZones/Macsy.swift"
  awk '/^func assignedWindowInActiveScope\(/ { active=1; found=1 } /^func activateWindow\(/ { active=0; ended=1 } active { print } END { if (!found || !ended) exit 1 }' "$root/MacsyZones/Macsy.swift"
  sed -n '/^class PlacedWindows/,$p' "$root/MacsyZones/States.swift"
  printf "\\n"
  cat "$root/scripts/snap_coordinator_assertions.swift"
  cat "$root/scripts/snap_assignment_assertions.swift"
} | swift -
