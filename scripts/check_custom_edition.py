#!/usr/bin/env python3
"""Check the customized edition source and optionally its built macOS bundle."""
import json
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app = root / "MacsyZones"
entry = re.compile(r'^("(?:\\.|[^"\\])*") = ("(?:\\.|[^"\\])*");$')
formats = re.compile(r"%(?:@|lld|d)")

def read_strings(path):
    entries = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        match = entry.fullmatch(line)
        assert match, f"Malformed localization entry: {path}: {line}"
        key, value = map(json.loads, match.groups())
        assert key not in entries, f"Duplicate key: {key}"
        entries[key] = value
    return entries

en = read_strings(app / "en.lproj/Localizable.strings")
zh = read_strings(app / "zh-Hans.lproj/Localizable.strings")
assert en.keys() == zh.keys(), "English and Chinese localization keys differ"
for key in en:
    assert formats.findall(en[key]) == formats.findall(zh[key]), f"Format mismatch: {key}"
    assert zh[key], f"Empty translation: {key}"

commercial = re.compile(r"DonationReminder|donationReminder|ProLock|macsyProLock|UnlockProView|showNotProDialog|You must buy MacsyZones Pro")
for path in app.glob("*.swift"):
    assert not commercial.search(path.read_text(encoding="utf-8")), f"Commercial reference: {path}"
for name in ("DonationReminder.swift", "ProLock.swift", "PubKey.swift"):
    assert not (app / name).exists(), f"Unexpected commercial source: {name}"
main = (app / "App.swift").read_text(encoding="utf-8")
popover = (app / "Popover.swift").read_text(encoding="utf-8")
assert not re.search(r"^\s*checkUpdateState\(\)\s*$", main, re.MULTILINE), "Automatic startup update enabled"
assert "updater.checkForUpdates()" not in popover, "Automatic update from menu enabled"
assert "https://github.com/Lost0rz-Lab/MacsyZones/releases" in popover
assert 'Picker(AppLanguage.localized("Language"), selection:' in popover
assert 'AppLanguage.localized("help.layouts")' in popover
assert 'AppLanguage.localized("help.snap")' in popover
for filename in ("Popover.swift", "Layout.swift", "Onboarding.swift", "QuickSnapper.swift", "App.swift", "Switcher.swift", "Updater.swift", "Info.swift"):
    source = (app / filename).read_text(encoding="utf-8")
    assert "NSLocalizedString(" not in source, f"Bypassed selected app language: {filename}"
assert 'language.save()' in popover
assert 'AppLanguage.current()' in popover
for key in ("Language", "Follow System", "Language changes take effect after quitting and reopening MacsyZones."):
    assert key in en and key in zh
language_source = (app / "AppLanguage.swift").read_text(encoding="utf-8")
language_tests = (root / "scripts/tests/language-assertions.swift").read_text(encoding="utf-8")
subprocess.run(["swift", "-"] + sys.argv[1:], input=language_source + "\n" + language_tests, text=True, check=True)
project = (root / "MacsyZones.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
assert '"zh-Hans",' in project
if len(sys.argv) > 1:
    resources = Path(sys.argv[1]) / "Contents/Resources"
    for language in ("en", "zh-Hans"):
        assert (resources / (language + ".lproj") / "Localizable.strings").is_file(), f"Missing bundled {language} resource"
print(f"PASS: {len(en)} matching localization keys, commercial entry points removed")
