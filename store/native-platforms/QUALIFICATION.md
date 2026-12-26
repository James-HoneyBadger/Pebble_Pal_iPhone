# Release qualification — 2026-12-17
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
