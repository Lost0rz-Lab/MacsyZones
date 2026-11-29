#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
{
  printf 'import Foundation\n'
  awk '/^struct LayoutPreferenceJournal:/ { if (found++) exit 1; active=1 } /^class UserData \{/ { active=0; ended++ } active { print } END { if (found != 1 || ended != 1) exit 1 }' "$root/MacsyZones/UserData.swift"
  cat "$root/scripts/tests/layout-journal-assertions.swift"
} | swift -
