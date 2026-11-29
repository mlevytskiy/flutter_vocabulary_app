---
id: T15
title: "Add \"Scan QR code\" to the menu and build the scanner page"
layer: "ui"
deps: ["T08", "T14"]
acs: ["AC-06", "AC-07", "AC-08"]
files_hint: ["pubspec.yaml", "lib/features/clone/scan_qr_screen.dart", "lib/features/app_menu/app_drawer.dart", "lib/router/routes.dart", "android/app/src/main/kotlin/com/unique/androidvocabularyapp/MainActivity.kt", "ios/Runner/AppDelegate.swift", "test/scan_qr_screen_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T15 — Add "Scan QR code" to the menu and build the scanner page

## Why

The learner can scan from inside the app ([screens SCR-04, SCR-05](../screens.md), [sad §5](../sad.md) scanner package and settings channel).

## What

Add `mobile_scanner` at one exact version (approved in `docs/approved-changes.md`). `ScanQrRoute` is a full page: AppBar "Scan QR code", the `MobileScanner` view and its hint. A foreign code shows a `MaterialBanner` "This QR code is not a shared word list" and the page stays open. A shared link sets the pending scan and closes the page. A refused camera shows the message and "Open settings" through a small `MethodChannel` in `MainActivity`/`AppDelegate`. Add the `AppDrawer` `ListTile` "Scan QR code".

**Screens:** SCR-04 (default), SCR-05 (default, no permission, not ours, scanned) — the manifest [screens.md](../screens.md) is this task's screen contract.

**Files:** `pubspec.yaml`, `lib/features/clone/scan_qr_screen.dart`, `lib/features/app_menu/app_drawer.dart`, `lib/router/routes.dart`, `android/app/src/main/kotlin/com/unique/androidvocabularyapp/MainActivity.kt`, `ios/Runner/AppDelegate.swift`, `test/scan_qr_screen_test.dart`

## Definition of Done

- [ ] Widget test with a fake scan source: a shared link closes the page and sets the pending id
- [ ] Widget test: a foreign code shows the banner, keeps the page and adds nothing; the next scan clears it
- [ ] Widget test: a refused permission shows no camera, the message and Open settings, which calls the channel
- [ ] Widget test: the drawer item opens `ScanQrRoute`; SCR-04 and SCR-05 states built as in [screens.md](../screens.md)
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Tag the scanner test `@Tags(['smoke'])`: it is a new screen and route (docs/testing.md rule 7). Camera pixels are a device check.

- Built with `mobile_scanner` 7.4.1 (exact pin). The `vocab/app_settings` channel already existed in `MainActivity` and `openAppSettings()` covers iOS (`app-settings:`), so no native file changed. The drawer item pushes `ScanQrRoute` over the current screen. Camera pixels are a device check.
