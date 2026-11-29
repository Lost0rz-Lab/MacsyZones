#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
{
  cat "$root/MacsyZones/SnapFitPolicy.swift"
  cat "$root/scripts/snap_fit_policy_assertions.swift"
} | swift -
