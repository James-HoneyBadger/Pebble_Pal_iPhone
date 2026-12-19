#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
D=$(mktemp -d)
trap 'echo "Negative transport evidence: $D"' EXIT
swiftc -target "$(uname -m)-apple-macosx14.0" PebblePal/Pet.swift PebblePal/NearbyProtocol.swift PebblePal/NearbyView.swift NearbyTransportTests/NegativeCheck.swift -o "$D/run"
for mode in decline disconnect; do
  service=ppqa-$(uuidgen | cut -c1-8 | tr A-Z a-z)
  "$D/run" host "$service" "$mode" > "$D/$mode-host.log" 2>&1 &
  host=$!
  sleep 1
  guest_result=0
  "$D/run" guest "$service" "$mode" > "$D/$mode-guest.log" 2>&1 || guest_result=$?
  host_result=0
  wait "$host" || host_result=$?
  cat "$D/$mode-host.log" "$D/$mode-guest.log"
  test "$host_result" = 0 && test "$guest_result" = 0
done
