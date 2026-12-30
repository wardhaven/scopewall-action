#!/usr/bin/env bash
# Build the app image from the repository's own Dockerfile (#286).
#
# Usage: build.sh <repository-dir> <dockerfile> <context> <tag>
#
# <dockerfile> and <context> are relative to <repository-dir> and must stay inside it. There are
# no build arguments, no secrets and no custom build commands. The Docker CLI runs with an empty
# environment (only PATH, HOME and DOCKER_HOST), so no token of the job (GITHUB_TOKEN, the OIDC
# request token, the runtime token) and no registry credentials reach the build: base images and
# packages come from public sources only.
set -euo pipefail

if [ $# -ne 4 ]; then
  echo "usage: $0 <repository-dir> <dockerfile> <context> <tag>" >&2
  exit 2
fi
repo=$1 dockerfile=$2 context=$3 tag=$4

# A path relative to the repository, with no "..", that resolves (symbolic links included) to a
# file or directory inside it.
inside() {
  local path=$1 kind=$2 resolved root
  if ! [[ "$path" =~ ^[A-Za-z0-9._/-]+$ ]] || [[ "$path" == /* ]] || [[ "/$path/" == */../* ]]; then
    echo "error: invalid path: $path" >&2
    return 1
  fi
  root="$(cd "$repo" && pwd -P)"
  if ! resolved="$(realpath -e -- "$repo/$path" 2>/dev/null)"; then
    echo "error: not found: $path" >&2
    return 1
  fi
  if [ "$resolved" != "$root" ] && [[ "$resolved" != "$root"/* ]]; then
    echo "error: path leaves the repository: $path" >&2
    return 1
  fi
  if [ "$kind" = file ] && [ ! -f "$resolved" ]; then
    echo "error: not a file: $path" >&2
    return 1
  fi
  if [ "$kind" = dir ] && [ ! -d "$resolved" ]; then
    echo "error: not a directory: $path" >&2
    return 1
  fi
}
inside "$dockerfile" file
inside "$context" dir

exec env -i PATH="$PATH" HOME="$HOME" ${DOCKER_HOST:+DOCKER_HOST="$DOCKER_HOST"} \
  docker build --tag "$tag" --file "$repo/$dockerfile" "$repo/$context"
