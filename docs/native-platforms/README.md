# Pebble Pal for Apple Watch and Apple Vision Pro

Development preview for the next Pebble Pal update. The existing iPhone release
remains unchanged. Both new targets are native applications, with the original
Swift pet and persistence model compiled directly on the target.

## Watch

![Apple Watch simulator](watch-simulator.png)

The watch interface is designed for short check-ins rather than a shrunken
phone interface. Tap Rocky to pet him, choose a snack, or open the polishing
screen and turn the Digital Crown. A normal button provides an alternative to
Crown input. Care actions have appropriate WatchKit haptic feedback. Nap/wake,
conversation, name, level, trophies and unlocked stone skins are also
available. The app installs independently and is embedded in the iOS app for
companion distribution.

Deployment target: watchOS 10. Local persistence uses the shared atomic save
and backup recovery. There are no reminders, advertisements or network services.

## Vision Pro

![Apple Vision Pro simulator](vision-simulator.jpg)

The habitat is a RealityKit scene with a modelled stone, facial expression,
lighting/materials and scenery. The control window offers care, food, nap,
polish, conversation, journal, name and unlocked skins. The pebble responds to its
sleep, happiness, cleanliness and selected skin states. Change between Meadow
(plants), Beach (shells and a tidepool) and Space (small planets). Rotate the
pebble for inspection. Gaze and pinch the RealityKit body to pet it, or use the
accessible Pet button.

![Separate spatial volume in the Vision simulator](vision-habitat-simulator.jpg)

Open Habitat creates a separate true volumetric window that can be moved and
viewed from different angles using visionOS window controls. It shares the
same in-process pet with the control window. It is not room-mapped, permanently
anchored to furniture, or a full immersive space. It does not request camera,
microphone, motion, surroundings or spatial-mapping permissions.

Deployment target: visionOS 2. The native target shares the iPhone bundle ID
for possible universal purchase under the existing App Store record. No
App Store record or submission has been changed.

## Local data

The phone, watch and headset maintain their own local pet saves. The shared
model and save format are common; the pet is not currently synchronized across
devices. There is no account, advertising, telemetry or external service.
Future optional work: a glanceable Watch face complication, explicit opt-in
state sharing with safe conflict resolution, and further physical spatial
interaction and accessibility checks. Do not claim those features are shipped.

## Build and verify

Use Xcode 27.3 or another compatible Xcode with the watchOS and visionOS SDKs.
Open `PebblePal.xcodeproj` and select `PebbleWatch` or `PebbleVision`.

```sh
swiftc PebblePal/Pet.swift Tests/main.swift -o /tmp/pebble-model-tests
/tmp/pebble-model-tests
swiftc PebblePal/Pet.swift Companion/CompanionStore.swift CompanionTests/CompanionTests.swift -o /tmp/pebble-companion-tests
/tmp/pebble-companion-tests
xcodebuild -project PebblePal.xcodeproj -scheme PebbleWatch \
  -destination 'generic/platform=watchOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project PebblePal.xcodeproj -scheme PebbleVision \
  -destination 'generic/platform=visionOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Vision smoke UI test: select a specific installed Vision Pro simulator as the
destination and run the PebbleVision scheme tests. The test exercised a real care interaction, checked the resulting message,
opened the separate habitat volume and checked its open-state feedback.
The final simulator UI test passed with zero failures; the simultaneous
Simulator capture shows the actual separate three-dimensional volume. Simulator screenshots above
are actual native app runs, not render mockups.

## Historical release gates (December 17; not V2 requalification)

Both simulator builds and unsigned native device builds passed on Xcode 27.3.
The iOS device build includes the watch app, and the original iOS model and
persistence tests still pass. Watch and Vision launched in the simulators.
Model tests also cover care behavior, skin locks, renamed pets, save
round-trip and corrupt-save preservation. Physical Apple Watch and Vision Pro
testing, signing/provisioning, older OS validation and App Store review are
not complete. Verify real Crown/haptic operation and real spatial gestures,
window repositioning, visual comfort, accessibility and battery behavior on
hardware before claiming those passed.
