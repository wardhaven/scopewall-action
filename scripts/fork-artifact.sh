#!/usr/bin/env bash
# Validate the untrusted data of a fork pull request's stage 1 before stage 2 uses it (#287).
#
# Stage 1 runs the fork's own code (the fork can change the caller's workflow too), so everything
# it uploads is untrusted: this script only reads it, with strict formats and size limits, and
# never executes anything from it. It needs bash, jq, tar, gzip, head and wc (and runs on macOS
# too, for its tests).
#
# Usage:
#   fork-artifact.sh artifact <dir> <head-sha>
#       <dir> is the downloaded artifact. It must hold exactly two regular files, pr.json and
#       image.tar.gz. pr.json must be exactly {"pr_number": <positive integer>, "head_sha": "<40
#       lowercase hex>"} with head_sha equal to <head-sha> (the workflow_run's head SHA, from
#       GitHub, not from the artifact). The image archive is unpacked, with a size limit, to
#       <dir>/image.tar, and its manifest must name exactly one image, tagged scopewall-app:ci and
#       nothing else. Prints the PR number.
#   fork-artifact.sh pull <pull.json> <pr-number> <head-sha> <head-repo> <base-repo>
#       <pull.json> is GitHub's answer to GET /repos/<base-repo>/pulls/<pr-number>. The pull
#       request must be open, have that number, target <base-repo>, and have the head commit
#       <head-sha> from <head-repo> (both from the workflow_run event). This binds the number
#       read from the artifact to the run that built the image.
#
# Limits (overridable only to test the limits themselves):
#   SCOPEWALL_FORK_MAX_ARCHIVE  bytes of image.tar.gz (default 2 GiB)
#   SCOPEWALL_FORK_MAX_IMAGE    bytes of the unpacked image.tar (default 6 GiB)
set -euo pipefail

readonly TAG="scopewall-app:ci"
max_archive="${SCOPEWALL_FORK_MAX_ARCHIVE:-2147483648}"
max_image="${SCOPEWALL_FORK_MAX_IMAGE:-6442450944}"
readonly max_json=1024 max_manifest=65536 max_pull=1048576

fail() {
  echo "error: $1" >&2
  exit 1
}

usage() {
  echo "usage: $0 artifact <dir> <head-sha> | pull <pull.json> <pr-number> <head-sha> <head-repo> <base-repo>" >&2
  exit 2
}

is_sha() { [[ "$1" =~ ^[0-9a-f]{40}$ ]]; }
# A positive integer without sign, leading zero or exponent, at most 2^31 - 1.
is_pr() { [[ "$1" =~ ^[1-9][0-9]{0,9}$ ]] && [ "$1" -le 2147483647 ]; }
is_repo() { [[ "$1" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; }

# Size of a regular file (not a link), or failure.
size_of() {
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
  wc -c < "$1" | tr -d ' '

}

artifact() {
  local dir=$1 head_sha=$2 entries size pr sha
  is_sha "$head_sha" || fail "invalid expected head SHA"
  [[ "$max_archive" =~ ^[0-9]+$ ]] && [[ "$max_image" =~ ^[0-9]+$ ]] || fail "invalid limits"
  [ -d "$dir" ] && [ ! -L "$dir" ] || fail "artifact directory not found"

  # Exactly the two expected entries, nothing else (no hidden files, no directories, no links).
  entries="$(cd "$dir" && find . -mindepth 1 -maxdepth 1 | LC_ALL=C sort | tr '\n' ' ')"
  [ "$entries" = "./image.tar.gz ./pr.json " ] || fail "unexpected artifact content"

  size="$(size_of "$dir/pr.json")" || fail "pr.json is not a regular file"
  [ "$size" -le "$max_json" ] || fail "pr.json is too large"
  # One JSON object with exactly the two keys; the number is printed as written in the file, so
  # 1.0, 1e3 or -1 fail the strict check of is_pr below.
  pr="$(jq -er 'select(type == "object" and (keys == ["head_sha", "pr_number"]))
    | .pr_number | select(type == "number") | tojson' "$dir/pr.json" 2>/dev/null)" ||
    fail "pr.json is not the expected object"
  is_pr "$pr" || fail "invalid PR number in pr.json"
  # The format is checked inside jq too: the shell would drop a trailing newline.
  sha="$(jq -er '.head_sha | select(type == "string" and test("\\A[0-9a-f]{40}\\z"))' \
    "$dir/pr.json" 2>/dev/null)" ||
    fail "invalid head SHA in pr.json"
  is_sha "$sha" || fail "invalid head SHA in pr.json"
  [ "$sha" = "$head_sha" ] || fail "the head SHA in pr.json does not match the run"

  size="$(size_of "$dir/image.tar.gz")" || fail "image.tar.gz is not a regular file"
  [ "$size" -le "$max_archive" ] || fail "image.tar.gz is too large"
  # Unpack with a hard limit on the output, so a compression bomb cannot fill the disk.
  { gzip -dc -- "$dir/image.tar.gz" 2>/dev/null || true; } |
    head -c "$((max_image + 1))" > "$dir/image.tar"
  size="$(size_of "$dir/image.tar")"
  [ "$size" -le "$max_image" ] || fail "the unpacked image is too large"
  gzip -t -- "$dir/image.tar.gz" 2>/dev/null || fail "image.tar.gz is not a valid gzip file"

  # The image archive must name exactly one image, tagged only with our tag, so loading it can
  # create or replace no other tag. The archive is only listed and read, never extracted to disk.
  tar -tf "$dir/image.tar" > /dev/null 2>&1 || fail "image.tar is not a valid tar archive"
  { tar -xOf "$dir/image.tar" manifest.json 2>/dev/null || true; } |
    head -c "$((max_manifest + 1))" > "$dir/manifest.json"
  size="$(size_of "$dir/manifest.json")"
  [ "$size" -gt 0 ] && [ "$size" -le "$max_manifest" ] || fail "image manifest missing or too large"
  jq -e --arg tag "$TAG" 'type == "array" and length == 1 and (.[0] | type == "object")
    and .[0].RepoTags == [$tag]' "$dir/manifest.json" > /dev/null 2>&1 ||
    fail "the image must be exactly one image tagged $TAG"
  # Newer archives (OCI layout) also carry index.json, whose name annotations the containerd
  # image store uses: they may name only our tag.
  if tar -tf "$dir/image.tar" index.json > /dev/null 2>&1; then
    { tar -xOf "$dir/image.tar" index.json 2>/dev/null || true; } |
      head -c "$((max_manifest + 1))" > "$dir/index.json"
    size="$(size_of "$dir/index.json")"
    [ "$size" -le "$max_manifest" ] || fail "image index too large"
    jq -e --arg tag "$TAG" '
      (.manifests | type == "array" and length == 1) and
      ([.manifests[] | (.annotations // {}) | to_entries[]
        | select(.key == "io.containerd.image.name" or .key == "org.opencontainers.image.ref.name")
        | .value] | all(. == "docker.io/library/" + $tag or . == ($tag | split(":")[1])))
    ' "$dir/index.json" > /dev/null 2>&1 || fail "the image index must name only $TAG"
  fi
  rm -f "$dir/manifest.json" "$dir/index.json"
  echo "$pr"
}

pull() {
  local file=$1 pr=$2 head_sha=$3 head_repo=$4 base_repo=$5 size
  is_pr "$pr" || fail "invalid PR number"
  is_sha "$head_sha" || fail "invalid expected head SHA"
  is_repo "$head_repo" || fail "invalid head repository"
  is_repo "$base_repo" || fail "invalid base repository"
  size="$(size_of "$file")" || fail "pull request data not found"
  [ "$size" -le "$max_pull" ] || fail "pull request data too large"
  jq -e --argjson pr "$pr" --arg sha "$head_sha" --arg head "$head_repo" --arg base "$base_repo" '
    .number == $pr and .state == "open" and .head.sha == $sha
    and .head.repo.full_name == $head and .base.repo.full_name == $base
  ' "$file" > /dev/null 2>&1 ||
    fail "pull request #$pr is not the open pull request of this run (head moved or wrong number)"
  echo "$pr"
}

[ $# -ge 1 ] || usage
case "$1" in
  artifact)
    [ $# -eq 3 ] || usage
    artifact "$2" "$3"
    ;;
  pull)
    [ $# -eq 6 ] || usage
    pull "$2" "$3" "$4" "$5" "$6"
    ;;
  *) usage ;;
esac
