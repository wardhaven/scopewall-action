#!/usr/bin/env bash
# Run the engine against the app started by start.sh (#284, #286, #287).
#
# Usage: run-check.sh <dir> <work> <spec> <safety>
#
# <dir> holds the grant and the engine (engine.sh); results go to <dir>/out. <work> is the
# checkout that holds the spec (read-only for the checker); <spec> is relative to it.
# SCOPEWALL_CHECKER_IMAGE is the pinned checker image; SCOPEWALL_APP the app container (default
# scopewall-app). The checker shares the app's network namespace, so the spec's
# `localhost:<port>` is the app and it can reach nothing but the app. The grant is removed after
# the run. Prints `status=<exit code of the engine>`; exits 0 itself unless it could not run.
#
# The checker's environment is an allowlist: the grant file (SCOPEWALL_GRANT_FILE) and the three
# values the grant is bound to (#283, #285), GITHUB_REPOSITORY_ID, GITHUB_RUN_ID and
# GITHUB_RUN_ATTEMPT, each checked to be a decimal number. Nothing else of the runner's
# environment reaches it (the Docker CLI itself runs with an empty environment).
set -euo pipefail

if [ $# -ne 4 ]; then
  echo "usage: $0 <dir> <work> <spec> <safety>" >&2
  exit 2
fi
dir=$1 work=$2 spec=$3 safety=$4
image="${SCOPEWALL_CHECKER_IMAGE:?SCOPEWALL_CHECKER_IMAGE must name the pinned checker image}"
app="${SCOPEWALL_APP:-scopewall-app}"
if ! [[ "$spec" =~ ^[A-Za-z0-9._/-]+$ ]] || [[ "$spec" == /* ]] || [[ "/$spec/" == */../* ]]; then
  echo "error: invalid spec path: $spec" >&2
  exit 2
fi
case "$safety" in
  safe | intrusive | destructive) ;;
  *)
    echo "error: invalid safety level: $safety" >&2
    exit 2
    ;;
esac

for name in GITHUB_REPOSITORY_ID GITHUB_RUN_ID GITHUB_RUN_ATTEMPT; do
  value="${!name:-}"
  if ! [[ "$value" =~ ^[1-9][0-9]{0,19}$ ]]; then
    echo "error: $name must be a positive decimal number" >&2
    exit 2
  fi
done

mkdir -p "$dir/out"
status=0
env -i PATH="$PATH" HOME="$HOME" ${DOCKER_HOST:+DOCKER_HOST="$DOCKER_HOST"} \
  docker run --rm --network "container:$app" \
  --read-only --cap-drop ALL --security-opt no-new-privileges \
  --user "$(id -u):$(id -g)" \
  -v "$dir/engine:/opt/scopewall:ro" -v "$dir/grant:/run/scopewall/grant:ro" \
  -v "$work:/work:ro" -v "$dir/out:/out" \
  -e SCOPEWALL_GRANT_FILE=/run/scopewall/grant \
  -e GITHUB_REPOSITORY_ID="$GITHUB_REPOSITORY_ID" -e GITHUB_RUN_ID="$GITHUB_RUN_ID" \
  -e GITHUB_RUN_ATTEMPT="$GITHUB_RUN_ATTEMPT" \
  "$image" \
  /opt/scopewall/scopewall check "/work/$spec" --level "$safety" --out-dir /out ||
  status=$?
rm -f "$dir/grant"
echo "status=$status"
