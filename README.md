# Pebble Pal for iPhone

<!-- hbu-portfolio-badges -->
[![Apple build](https://github.com/James-HoneyBadger/Pebble_Pal_iPhone/actions/workflows/apple-build.yml/badge.svg?branch=main)](https://github.com/James-HoneyBadger/Pebble_Pal_iPhone/actions/workflows/apple-build.yml) [![License](https://img.shields.io/github/license/James-HoneyBadger/Pebble_Pal_iPhone)](https://github.com/James-HoneyBadger/Pebble_Pal_iPhone/blob/main/LICENSE)
<!-- /hbu-portfolio-badges -->

A pocket pet rock by James Temple. Name your rock, care for it, play mini-games, unlock accessories and keep a journal.

The native SwiftUI edition is a personal project based on the separate MIT-licensed PebblePal project (the original upstream repository is not currently listed publicly). The original upstream LLC copyright and MIT grant remain in [LICENSE](LICENSE). James Temple's independently authored Apple-edition contributions are also MIT-licensed; see [NOTICE.md](NOTICE.md).

## Build

Open `PebblePal.xcodeproj` in Xcode. Select the PebblePal scheme and an iPhone running iOS 17 or newer. The release bundle identifier is `com.jamestemple.pebblepal`. The older Capacitor baseline (in `www/`) is retained for reference; it is not the native release target. GitHub language statistics exclude only this legacy web tree so they describe the native application; the legacy source and its tests remain in the repository.

Run the model tests:

```sh
swiftc PebblePal/Pet.swift Tests/main.swift -o /tmp/pebble-tests
/tmp/pebble-tests
```

## Native Apple platform previews

The development branch adds native Watch and Vision Pro targets for the next update. See [platform features, simulator captures and qualification](docs/native-platforms/README.md). Each has its own local pet; synchronization is not implemented. The approved iPhone release remains unchanged.

## Distribution

[Available on the App Store](https://apps.apple.com/us/app/pebble-pal/id6847649774). Store availability and release details are maintained by Apple. See [PRIVACY.md](PRIVACY.md) and [REVIEW.md](REVIEW.md) for project documentation.

[App support](https://honeybadgeruniverse.com/apps/pebble-pal/support.html) · [Privacy policy](https://honeybadgeruniverse.com/apps/pebble-pal/privacy.html)
