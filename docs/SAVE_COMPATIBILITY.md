# Permanent save compatibility requirement

Owner requirement, December 18, 2026: Pebble Pal 2.0 is an in-place upgrade, not a new app. Every future public release must preserve existing pets and their progress from every previously released native save format, including skipped-version upgrades.

- Keep the existing app identity and local storage location (or explicitly migrate without destructive resets).
- Preserve name, age/creation date, level, XP, bond, care and dated visit history, journal entries and identifiers, appearance, accessories, habitat, unlocks, achievements and historical counters (including removed games). Preserve existing sound preferences. New features must start with safe defaults.
- Natural elapsed-time care and streak calculations may continue normally; upgrades must not impose an extra penalty or reset.
- Prefer additive optional fields and explicit versioned migrations when necessary. Preserve an untouched recoverable copy before destructive conversions; writes must remain atomic. Unreadable data must not be silently overwritten. A fresh pet is not successful migration.
- Preserve fixtures produced by each released version. For each candidate, test old-format decoding, load/save/reload, recovery from a valid backup, and direct in-place Simulator installation over each supported historical save format without uninstalling. Check identity, progress and appearance before and after launch and relaunch; add tests for all affected platforms.
- Keep iPhone, Watch and native Vision pets in their existing respective local sandboxes. Do not imply cross-device sync. Test installed updates on physical devices where available.
- **Release blocker:** any reproducible pet/progress loss, unexplained reset, or missing required compatibility evidence must be resolved before App Store submission. Do not weaken assertions or delete historical fixtures. Keep logs and the release candidate version/build with the qualification evidence.

The in-place iPhone upgrade test is distinct from the model-level legacy JSON regression in Tests/main.swift.

## 2.0 qualification evidence (December 18, 2026)

- iPhone simulator: installed native 1.1 build 3, seeded a populated save using the 1.1 model, launched and terminated the app, installed 2.0 build 8 over it without uninstalling, then launched and relaunched. All 14 checked stable fields matched exactly. Care meters remained valid. Exit 0. Expanded historical save disk round-trip regression and existing model suite also passed.
- Evidence on the Mac Studio: `PebblePalV2-Native-Final-Aider.haypKY/upgrade-1.1-to-2.0-qa/` (run script, logs, before/after/relaunch JSON).
- This is simulator qualification, not evidence of upgrading an App Store-installed copy on physical iPhone, Watch or Vision Pro. Re-run on the final release build and qualify other applicable platforms before submission.

- Watch and Vision: 1.1 build 3 to 2.0 build 8 in-place simulator installation and relaunch also passed, preserving all 14 stable fields from separate local saves. Logs: `release-qa/watch-upgrade` and `release-qa/vision-upgrade`. Vision 1.1 is a historical simulator build, not proof of public distribution.

Build 9 adds only optional reward timestamps, difficulty, outfits, permanent trophy IDs and narrative state. No existing key is removed. A save is validated before it is written and invalid data cannot replace a valid primary or backup. The final build 9 gates are in progress; build 8 evidence is not a substitute for those gates.
