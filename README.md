# Pebble Pal for iPhone

<!-- hbu-portfolio-badges -->
[![License](https://img.shields.io/github/license/James-HoneyBadger/Pebble_Pal_iPhone)](https://github.com/James-HoneyBadger/Pebble_Pal_iPhone/blob/main/LICENSE)
<!-- /hbu-portfolio-badges -->

A pocket pet rock by James Temple. Name your rock, care for it, play mini-games, unlock accessories and keep a journal.

The native SwiftUI edition is a personal project based on the separate MIT-licensed PebblePal project (the original upstream repository is not currently listed publicly). The original upstream LLC copyright and MIT grant remain in [LICENSE](LICENSE). James Temple's independently authored Apple-edition contributions are also MIT-licensed; see [NOTICE.md](NOTICE.md).

## Build

Open `PebblePal.xcodeproj` in Xcode. Select the PebblePal scheme and an iPhone running iOS 17 or newer. The release bundle identifier is `com.jamestemple.pebblepal`. The older Capacitor baseline is retained for reference; it is not the native release target.

Run the model tests:

```sh
swiftc PebblePal/Pet.swift Tests/main.swift -o /tmp/pebble-tests
/tmp/pebble-tests
```

## Distribution

Version 1.0 is being prepared for the App Store at a planned US price of $3.99, with no ads, subscriptions, accounts or in-app purchases. See PRIVACY.md and REVIEW.md. Approval and availability are pending.

[App support](https://honeybadgeruniverse.com/apps/pebble-pal/support.html) · [Privacy policy](https://honeybadgeruniverse.com/apps/pebble-pal/privacy.html)
