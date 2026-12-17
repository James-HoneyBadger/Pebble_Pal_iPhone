# Pebble Pal for iPhone

A pocket pet rock by James Temple. Name your rock, care for it, play mini-games, unlock accessories and keep a journal.

The native SwiftUI edition is a personal project based on the separate MIT-licensed [PebblePal project](https://github.com/HoneyBadgerUniverseLLC/PebblePal). The original copyright and license remain in LICENSE.

## Build

Open `PebblePal.xcodeproj` in Xcode. Select the PebblePal scheme and an iPhone running iOS 17 or newer. The release bundle identifier is `com.jamestemple.pebblepal`. The older Capacitor baseline is retained for reference; it is not the native release target.

Run the model tests:

```sh
swiftc PebblePal/Pet.swift Tests/main.swift -o /tmp/pebble-tests
/tmp/pebble-tests
```

## Native Apple platform previews

The development branch adds native Watch and Vision Pro targets for the next update. See [platform features, simulator captures and qualification](docs/native-platforms/README.md). Each has its own local pet; synchronization is not implemented. The approved iPhone release remains unchanged.

## Distribution

Version 1.0 is being prepared for the App Store at a planned US price of $3.99, with no ads, subscriptions, accounts or in-app purchases. See PRIVACY.md and REVIEW.md. Approval and availability are pending.

[App support](https://honeybadgeruniverse.com/apps/pebble-pal/support.html) · [Privacy policy](https://honeybadgeruniverse.com/apps/pebble-pal/privacy.html)
