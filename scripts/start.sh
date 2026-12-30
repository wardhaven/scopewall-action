#!/usr/bin/env bash
# Start the app image in a closed network and wait until it is healthy (#286).
#
# Usage: start.sh <image> <port> <health-path>
#
# Environment (set by the workflow, never by its caller):
#   SCOPEWALL_PROBE_IMAGE      the pinned image of the health probe and the checker (required)
#   SCOPEWALL_NETWORK          the network name (default scopewall-net)
#   SCOPEWALL_APP              the app container name (default scopewall-app)
#   SCOPEWALL_HEALTH_TIMEOUT   seconds to wait for the health check (default 120)
#
# The app runs on an internal Docker network, which has no route out: it can reach neither the
# internet nor the runner. It gets no environment variables, secrets, mounts or published ports
# of ours. On that network it is reachable as `app`; the checker joins the app's network namespace,
# so for it the app is also `localhost`. The health check runs from inside the network. The app's
# logs are never printed or uploaded (#48): they may hold data of the app.
set -euo pipefail

if [ $# -ne 3 ]; then
  echo "usage: $0 <image> <port> <health-path>" >&2
  exit 2
fi
image=$1 port=$2 health_path=$3
probe="${SCOPEWALL_PROBE_IMAGE:?SCOPEWALL_PROBE_IMAGE must name the pinned probe image}"
network="${SCOPEWALL_NETWORK:-scopewall-net}"
app="${SCOPEWALL_APP:-scopewall-app}"
timeout="${SCOPEWALL_HEALTH_TIMEOUT:-120}"

if ! [[ "$port" =~ ^[0-9]{1,5}$ ]] || [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
  echo "error: invalid port: $port" >&2
  exit 2
fi
if ! [[ "$health_path" =~ ^/[A-Za-z0-9._~/-]*$ ]]; then
  echo "error: invalid health path: $health_path" >&2
  exit 2
fi
if ! [[ "$timeout" =~ ^[0-9]+$ ]]; then
  echo "error: invalid health timeout: $timeout" >&2
  exit 2
fi

# The Docker CLI gets an empty environment, so nothing of the job can leak into the container.
docker_clean() {
  env -i PATH="$PATH" HOME="$HOME" ${DOCKER_HOST:+DOCKER_HOST="$DOCKER_HOST"} docker "$@"
}

docker_clean network create --internal "$network" > /dev/null
docker_clean run --detach --name "$app" --network "$network" --network-alias app \
  --security-opt no-new-privileges "$image" > /dev/null

url="http://app:$port$health_path"
deadline=$((SECONDS + timeout))
while :; do
  if docker_clean run --rm --network "$network" --cap-drop ALL "$probe" wget -q -T 2 -O /dev/null "$url" \
    > /dev/null 2>&1; then
    echo "the app is healthy at $url"
    exit 0
  fi
  if [ "$(docker_clean inspect --format '{{.State.Running}}' "$app")" != "true" ]; then
    code="$(docker_clean inspect --format '{{.State.ExitCode}}' "$app")"
    echo "error: the app exited with code $code before it was healthy (logs are not shown)" >&2
    exit 1
  fi
  if [ "$SECONDS" -ge "$deadline" ]; then
    echo "error: the app did not answer $url within $timeout seconds" >&2
    exit 1
  fi
  sleep 2
done
