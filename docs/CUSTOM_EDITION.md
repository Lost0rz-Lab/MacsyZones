# MacsyZones customized edition

Fork of rohanrhu/MacsyZones. Original copyright and GPL-3.0 license retained. This edition removes donation and purchase reminders and uses manual updates from the fork's Releases page. It does not modify saved layout names, shortcut identifiers, bundle ID or the window management engine.

## Language

English remains the development language; Simplified Chinese is provided by native localized resources. Select the app language in macOS System Settings > General > Language & Region > Applications, or use the system language. Restart the app after changing language. No custom runtime language selector is introduced.

## Validation on macOS

- Run `python3 scripts/check_custom_edition.py` for source checks; pass the built .app path to also check resource packaging.
- Build the app with Xcode and check that both en.lproj and zh-Hans.lproj resources are bundled.
- Run the existing scripts/check_lazy_lifecycle.sh and scripts/check_quicksnapper_lifecycle.sh.
- Launch in English and Simplified Chinese; verify menus, layout editing, onboarding, help dialogs, accessibility prompts and shortcut capture.
- Exercise window placement/unplacement repeatedly and verify no purchase or donation dialog; confirm Releases opens this fork and no automatic installer runs.
- Confirm layout CRUD, multi-screen/workspace layouts, grid, right-click snapping, smart gaps and Quick Snapper still work. Quit the original app before launching this build (same bundle identifier).
