#!/usr/bin/env bash
# Remove the app container and its closed network (#286). Safe to run more than once.
#
# Usage: stop.sh   (SCOPEWALL_NETWORK and SCOPEWALL_APP as for start.sh)
set -uo pipefail

network="${SCOPEWALL_NETWORK:-scopewall-net}"
app="${SCOPEWALL_APP:-scopewall-app}"
docker rm --force "$app" > /dev/null 2>&1
docker network rm "$network" > /dev/null 2>&1
exit 0
