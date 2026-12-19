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
