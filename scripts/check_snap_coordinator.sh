#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
{
  cat "$root/scripts/snap_coordinator_stubs.swift"
  cat "$root/MacsyZones/SnapFitPolicy.swift"
  awk '/^private struct SnapWindowIdentity:/ { active=1; found=1 } /^func isElementResizable\(/ { active=0; ended=1 } active { print } END { if (!found || !ended) exit 1 }' "$root/MacsyZones/Macsy.swift"
  cat "$root/scripts/snap_coordinator_assertions.swift"
} | swift -
