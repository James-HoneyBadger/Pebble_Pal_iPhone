# Pebble Pal for iPhone

A pocket pet rock by James Temple. Name your rock, care for it, play mini-games and keep a journal.

This personal iPhone project starts from [PebblePal 1.2.1](https://github.com/HoneyBadgerUniverseLLC/PebblePal/tree/6ccf73d1ceb214d0c1fba89ce579b42d1827293f). The original MIT license and copyright are in [LICENSE](LICENSE). Version 1.2.1 build 1 is the development baseline.

## Run on an iPhone

Use a Mac with Xcode, Node.js 22 or newer and npm.

```sh
npm ci
npm test
npm run sync
open ios/App/App.xcodeproj
```

Choose the App scheme and an iPhone simulator. For a physical iPhone, choose your signing team in Xcode and verify the bundle ID `com.jamestemple.pebblepal`. The minimum deployment target is iOS 15. Both configurations use portrait orientation and device family 1.

Edit the game in `www/` and run `npm run sync` before rebuilding. The game uses the same save format as 1.2.1. The new bundle ID gives this app separate storage, so an existing rock from another installation will not appear automatically.

## Phone checks

Complete the tutorial, name the rock, feed it, background the app and reopen it. Check the name and journal after a cold launch. Check haptics, reminder permission, notification delivery and rock card saving on a physical iPhone before distribution.
