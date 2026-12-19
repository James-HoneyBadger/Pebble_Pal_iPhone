#!/bin/bash
# macOS same-host two-process transport integration; does not replace hardware testing.
set -eu
cd "$(dirname "$0")/.."
D=$(mktemp -d)
trap 'echo "Transport evidence: $D"' EXIT
swiftc -target "$(uname -m)-apple-macosx14.0" PebblePal/Pet.swift PebblePal/NearbyProtocol.swift PebblePal/NearbyView.swift NearbyTransportTests/PairCheck.swift -o "$D/pair"
SERVICE=ppqa-$(uuidgen | cut -c1-8 | tr A-Z a-z)
"$D/pair" host "$SERVICE" > "$D/host.log" 2>&1 &
host=$!
sleep 1
guest_status=0
"$D/pair" guest "$SERVICE" > "$D/guest.log" 2>&1 || guest_status=$?
host_status=0
wait "$host" || host_status=$?
cat "$D/host.log" "$D/guest.log"
test "$guest_status" = 0 && test "$host_status" = 0
test "$(grep '^OUTING ' "$D/host.log")" = "$(grep '^OUTING ' "$D/guest.log")"
