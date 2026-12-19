# Build 9 qualification — candidate, not approved for submission

The source tree includes additive local-save changes, sleep lockout, paced progression and an opt-in peer-to-peer feature. No App Store upload performed. Preserve the previous signed build 8 and its logs; do not confuse them with build 9.

## Reproduce model and transport verification on macOS

- swiftc -D DEBUG PebblePal/Pet.swift PebblePal/PebbleAudio.swift Tests/main.swift -o /tmp/pal-model; /tmp/pal-model
- swiftc -O PebblePal/Pet.swift AuditTests/main.swift -o /tmp/pal-audit; /tmp/pal-audit
- swiftc PebblePal/Pet.swift Companion/CompanionStore.swift CompanionTests/CompanionTests.swift -o /tmp/pal-companion; /tmp/pal-companion
- swiftc -O -assert-config Debug PebblePal/Pet.swift PebblePal/NearbyProtocol.swift NearbyProtocolTests/main.swift -o /tmp/pal-nearby; /tmp/pal-nearby
- bash scripts/test-nearby-transport.sh

## Required final gates

Check all native targets and simulator UI including sleeping controls and actual outing transitions; preserve 1.0/1.1 historical fixtures and in-place 1.1 upgrade evidence, repeat across the build 9 iPhone, Watch, and historical Vision simulator targets. Verify actual archives, export signatures, bundle identity, icons, audio resources, permissions, and store screenshots. Re-run on final exact source. Test nearby permissions (allow and deny), explicit accept/decline, disconnect and rejoin, turn ordering, two physical iPhones and user-facing feedback. Physical Watch/phone interactions and VoiceOver/large text remain gates; Vision Pro availability is limited. Verify updated live privacy policy and metadata before submission. Do not claim hardware tests from same-host macOS integration alone.

## Recorded interim results — December 18, 2026
- Build 9 Debug model suite and shared companion tests passed. The isolated core precursor passed 418,011 assertions/100,000 fuzz steps, 874 legal full/partial route cases across all four difficulties. The final optimized-build rerun is pending.
- Build 9 iPhone Simulator UI: 7/7 including the previously failing Home outing control, independent audio settings, sleep-only actions, nearby opt-in, and relaunch persistence (final-qa/ios-ui.xcresult).
- Same-host macOS transport: six complete cooperative sessions agreed on route, supplies and specimens; both pets unchanged. Two distinct negative scenarios (declined invite and peer disconnect) passed on both ends; reproduce with bash scripts/test-nearby-negative.sh. This is not two-device iOS qualification.
- Historical 1.0 build 2 was rebuilt from 48d6189, with a genuine model-generated fixture. Direct in-place skip-version simulator upgrade to build 9 is queued.
- Signed export is gated on all automated final-qa gates and the direct 1.0 upgrade test. No upload, submission, production-device installation or public privacy-policy change has been made.

## Completed automated gates (December 18, 2026, Central)
- Final optimized audit: 418,011 checks, 100,000 randomized steps, zero failures; 874 legal full/partial routes. Protocol: 1,099 checks, 176 legal shared path steps.
- Native UI: iPhone 7/7, Vision 1/1; all three Release simulator builds passed.
- Genuine skip-version 1.0 (build 2) and 1.1 (build 3) iPhone upgrades to 2.0 (build 9), and 1.1 Watch and historical Vision simulator upgrades passed. No uninstall. Relaunch state verified. Synthetic historical fixtures also compare 20 fields and byte-exact original backups.
- Signed local archives and exports passed. iPhone/Watch IPA SHA256 4a68737364758a411680acfa372d4d702fd93d7dce3a3a7c696273856378c571; Vision IPA SHA256 2783c93ecd103f88e1e9d5537030fb3834cd47ab95ce69989674787030608ac8. Codesign, privacy manifests, versions, identities, resource and Bonjour checks passed. Three AAC stereo tracks total 445.494 seconds.
- Physical device QA: a locally signed build using existing separate com.jamestemple.pebblepal.qa2 (app source identical, Watch embed omitted) was built and verified. The production iPhone app was observed at 1.0 build 2 and QA app at 2.0 build 8; neither was modified. Installation awaits user coordination.
- Public privacy/support page update prepared in isolated website clone (commit 4464cb2); not published, awaiting explicit approval.
- Remaining gates: physical-device opt-in, permission denial, invitation/acceptance, shared outing, disconnect; physical large text/VoiceOver and Watch interaction; final live privacy/support and store metadata checks. A maximum-text/high-contrast iPhone 16e Simulator run has been launched separately. No App Store upload.
