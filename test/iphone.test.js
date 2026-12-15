const test = require('node:test');
const assert = require('node:assert/strict');
const read = name => require('node:fs').readFileSync(name, 'utf8');
const project = read('ios/App/App.xcodeproj/project.pbxproj');
const info = read('ios/App/App/Info.plist');
const config = require('../capacitor.config.json');

test('Debug and Release target portrait iPhone', () => {
  for (const key of ['TARGETED_DEVICE_FAMILY', 'SUPPORTS_MACCATALYST',
    'SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD', 'SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD',
    'PRODUCT_BUNDLE_IDENTIFIER', 'MARKETING_VERSION']) {
    const value = { TARGETED_DEVICE_FAMILY: '1', PRODUCT_BUNDLE_IDENTIFIER: config.appId,
      MARKETING_VERSION: require('../package.json').version }[key] || 'NO';
    const lines = project.split('\n').map(s => s.trim()).filter(s => s.startsWith(key + ' ='));
    assert.deepEqual(lines, Array(2).fill(key + ' = ' + value + ';'));
  }
  assert.equal(config.appId, 'com.jamestemple.pebblepal');
  assert.doesNotMatch(info, /~ipad/i);
  assert.deepEqual(info.match(/UIInterfaceOrientation\w+/g), ['UIInterfaceOrientationPortrait']);
});

test('game keeps the 1.2.1 save key and iOS scene startup', () => {
  assert.match(read('www/game.js'), /pebblePalState2/);
  assert.match(info, /UIApplicationSceneManifest/);
  assert.match(read('ios/App/App/AppDelegate.swift'), /class SceneDelegate/);
});
