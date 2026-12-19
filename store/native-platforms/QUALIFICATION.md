# Historical release qualification — 2026-12-17 (not V2 qualification)
- Native Watch and Vision simulator/device builds: pass.
- Shared pet model and companion save tests: pass.
- Vision simulator UI tests: care and separate volume pass.
- Watch 46 mm simulator: launch and screenshot pass (416 × 496).
- Vision simulator screenshots: 3840 × 2160.
- Xcode App Store archives/export: iPhone/Watch and native Vision pass.
- ZIP integrity, deep strict code signature verification, version/build, bundle IDs and privacy manifest presence: pass for all three app bundles.
- Watch machine code: arm64 + arm64_32; Vision/iPhone: arm64.
- Distribution identity: Apple Distribution, team U5R4K53S93.
- Export succeeded with system PATH=/usr/bin:/bin:/usr/sbin:/sbin; Homebrew rsync had caused an extended-attribute incompatibility. No system changes.

Release files are on Mac Studio: build/submission-qa/Ready (untracked). Do not commit signed archives or IPAs. Existing iPhone 1.0 release stays unchanged.
Remaining: physical device testing if available; publish privacy/support update; verify App Store Connect settings and metadata; upload/server validation and processing; submit with owner's approval. No submission performed.

## Integrated 2.0 build 8 candidate — 2026-12-18

- Shared Swift model and companion persistence tests: PASS (including expanded historical save disk round trip).
- Debug iPhone UI tests: 5/5 passed (audio settings, care/navigation, outings/resume/keepsakes, rename/relaunch, DEBUG-only session isolation).
- Vision simulator UI: previous integrated candidate test passed.
- Actual in-place simulator upgrade from native 1.1 build 3 to 2.0 build 8: iPhone, Watch and Vision all passed 14 stable-field assertions and relaunch without uninstalling.
- Unsigned device Release and simulator Release builds: all three targets passed.
- Signed iOS/embedded Watch archive and native Vision archive: succeeded using existing signing configuration.
- Exported signed App Store packages (iOS/Watch and visionOS): ZIP integrity, deep strict signatures, bundle identifiers, 2.0/8 version/build, privacy manifest validity and SHA-256 recording all passed.
- Release-configuration in-place migration: iPhone and Watch passed. Vision test in progress.
- Current 16e screenshots exported from successful Debug UI test; large-screen Release UI and store screenshots in progress.
- Remaining: final Vision Release migration, large-screen Release UI/screenshot verification, App Store Connect build availability/metadata verification, owner acceptance on physical iPhone and Watch. Simulator qualification authorized for Vision; physical hardware unavailable. No upload, submission, or publication.

Evidence directory: Mac Studio `PebblePalV2-Native-Final-Aider.haypKY/release-qa` and `upgrade-1.1-to-2.0-qa`.
