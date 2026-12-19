# Pebble Pal for iPhone

A pocket pet rock by James Temple. Name your rock, care for it, take little outings together, unlock accessories and keep a journal.

The native SwiftUI edition is a personal project based on the separate MIT-licensed [PebblePal project](https://github.com/HoneyBadgerUniverseLLC/PebblePal). The original copyright and license remain in LICENSE.

## Build

Open `PebblePal.xcodeproj` in Xcode. Select the PebblePal scheme and an iPhone running iOS 17 or newer. The release bundle identifier is `com.jamestemple.pebblepal`. The older Capacitor baseline is retained for reference; it is not the native release target.

Run the model tests:

```sh
swiftc PebblePal/Pet.swift PebblePal/PebbleAudio.swift Tests/main.swift -o /tmp/pebble-tests
/tmp/pebble-tests
```

## Save compatibility

[Backward compatibility and upgrade release gates](docs/SAVE_COMPATIBILITY.md) are mandatory for every release.

## Distribution

The released iPhone edition is on the [App Store](https://apps.apple.com/us/app/pebble-pal/id6847649774). This branch is the [v2 iPhone development candidate](docs/V2.md), not an App Store release. The app has no ads, subscriptions, accounts or in-app purchases. See PRIVACY.md and REVIEW.md.

[App support](https://honeybadgeruniverse.com/apps/pebble-pal/support.html) · [Privacy policy](https://honeybadgeruniverse.com/apps/pebble-pal/privacy.html)
