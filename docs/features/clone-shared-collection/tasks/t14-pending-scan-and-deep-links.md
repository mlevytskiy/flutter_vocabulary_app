---
id: T14
title: "Hand links and scans to a pending scan, and open the app from page links"
layer: "wiring"
deps: ["T08"]
acs: ["AC-04", "AC-05", "AC-28"]
files_hint: ["lib/core/clone/pending_scan.dart", "lib/router/routes.dart", "android/app/src/main/AndroidManifest.xml", "ios/Runner/Info.plist", "ios/Runner/Runner.entitlements", "ios/Runner.xcodeproj/project.pbxproj", "test/pending_scan_route_test.dart"]
owner: "Maksym"
estimate: "M"
status: "done"
---

# T14 — Hand links and scans to a pending scan, and open the app from page links

## Why

The camera path and the scanner path end in the same pending scan ([ADR-0005](../adr/0005-open-page-links-with-flutters-built-in-deep-linking.md), [sad §5](../sad.md) "A link or a scan hands a page id to a provider").

## What

`pendingScanProvider` holds one page id. A typed `/s/:id` route stores the id (checked with `shared_page_link`) and redirects to where the learner was, or to the Words screen on a cold start. Android: an `autoVerify` intent filter for the Worker host `/s/` and the `vocabapp` scheme. iOS: Associated Domains `applinks:<host>`, the `vocabapp` URL scheme, and Flutter deep linking switched on.

**Files:** `lib/core/clone/pending_scan.dart`, `lib/router/routes.dart`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `ios/Runner/Runner.entitlements`, `ios/Runner.xcodeproj/project.pbxproj`, `test/pending_scan_route_test.dart`

## Definition of Done

- [ ] Router test: `/s/<id>` and `vocabapp://open/s/<id>` set the pending id and land on the earlier screen (Words on a cold start)
- [ ] Router test: a link with a bad id or another path sets nothing
- [ ] Manifest/plist carry the filters and the entitlement; `flutter analyze` clean
- [ ] `flutter analyze` + `tool/worker_typecheck.sh` clean; `tool/test.sh -q changed` green (Worker files named per docs/testing.md)

## Notes

Device check pending (needs the owner's fingerprints and team id): camera → app on Android and iPhone, debug and release (AC-04). Shares `routes.dart` with T15 and T19.

Built: the `/s/:id` route hands the id over and redirects; whole-URI links (`vocabapp://open/s/<id>`) go through the router's top-level redirect. Android filters use the Worker host from `VocabApiConfig`; iOS entitlement `applinks:` uses the same host. Owner still supplies: the Apple team id and signing fingerprints (verification files on the Worker) and the entitlement needs a paid team to sign. The checked-off `tool/test.sh -q changed` was replaced by `feature` per the run instructions.
