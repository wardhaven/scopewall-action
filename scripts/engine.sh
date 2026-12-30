#!/usr/bin/env bash
# Exchange the job's GitHub OIDC token for a grant and download the engine (#284, #285, #287).
#
# Usage: engine.sh <dir>
#
# Environment (set by the workflow, never by its caller): ACTIONS_ID_TOKEN_REQUEST_TOKEN and
# ACTIONS_ID_TOKEN_REQUEST_URL (GitHub, with `id-token: write`) and SCOPEWALL_OIDC_AUDIENCE (a
# constant of the workflow).
#
# The OIDC token is requested, used once and dropped here; only the grant (in <dir>/grant) and the
# verified engine (in <dir>/engine/scopewall) leave this script, readable by this user only. The
# grant file holds the gate's grant envelope exactly as issued (JSON, version 1, hybrid
# ECDSA P-256 + ML-DSA-65; docs/wiki/Engine-Grant.md of #285), which the engine reads through
# SCOPEWALL_GRANT_FILE and verifies with `scopewall_core::grant::verify` (#283, #304).
set -euo pipefail

# The engine gate's host: the ONLY place it is written in action/ (scripts/test-engine.sh fails if
# another file names it). Decided by the owner on 2026-12-30; the gate is deployed as `api.<zone>`
# (infra/modules/stack). The answer names the engine and its SHA-256, so this host must always be
# in a domain CloudBCP owns. Change it here only, never make it an input.
readonly GATE_HOST="api.scopewall.wardhaven.dev"
readonly GATE_ENDPOINT="https://$GATE_HOST/v1/grant"
# Limits of the gate's answer: the grant envelope is at most 32 KiB (Engine-Grant.md).
readonly MAX_RESPONSE=65536 MAX_GRANT=32768

if [ $# -ne 1 ]; then
  echo "usage: $0 <dir>" >&2
  exit 2
fi
dir=$1
: "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:?the job needs the id-token: write permission}"
: "${ACTIONS_ID_TOKEN_REQUEST_URL:?the job needs the id-token: write permission}"
: "${SCOPEWALL_OIDC_AUDIENCE:?}"

fail() {
  echo "::error::$1"
  rm -f "$dir/grant.json" "$dir/grant"
  exit 1
}

umask 077
mkdir -p "$dir/engine"
token="$(curl -fsS --proto '=https' \
  -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$SCOPEWALL_OIDC_AUDIENCE" | jq -r .value)"
echo "::add-mask::$token"
curl -fsS --proto '=https' --tlsv1.2 --max-filesize "$MAX_RESPONSE" -X POST \
  -H "Authorization: Bearer $token" \
  -o "$dir/grant.json" "$GATE_ENDPOINT"
unset token

# The gate's answer (crates/scopewall-gate/src/handler.rs of #304): exactly the four fields
# `grant` (the envelope as one JSON string), `engine_url`, `engine_sha256` and
# `engine_url_expires_at`, with strict types and formats.
size="$(wc -c < "$dir/grant.json" | tr -d ' ')"
[ "$size" -le "$MAX_RESPONSE" ] || fail "the gate's answer is too large"
jq -e --argjson max "$MAX_GRANT" '
  type == "object"
  and (keys == ["engine_sha256", "engine_url", "engine_url_expires_at", "grant"])
  and (.grant | type == "string" and length > 0 and length <= $max
       and (fromjson? | type == "object" and .format == "scopewall-engine-grant" and .version == 1))
  and (.engine_url | type == "string" and test("\\Ahttps://[^\\s]+\\z"))
  and (.engine_sha256 | type == "string" and test("\\A[0-9a-f]{64}\\z"))
  and (.engine_url_expires_at | type == "number" and . == floor and . > 0)
' "$dir/grant.json" > /dev/null 2>&1 || fail "unexpected answer from the engine gate"
expires="$(jq -r '.engine_url_expires_at | tostring' "$dir/grant.json")"
[[ "$expires" =~ ^[1-9][0-9]{0,11}$ ]] && [ "$expires" -gt "$(date +%s)" ] ||
  fail "the engine download URL has expired"

grant="$(jq -j .grant "$dir/grant.json")"
echo "::add-mask::$grant"
printf '%s' "$grant" > "$dir/grant"
unset grant
url="$(jq -j .engine_url "$dir/grant.json")"
sha="$(jq -j .engine_sha256 "$dir/grant.json")"
rm "$dir/grant.json"

curl -fsS --proto '=https' --tlsv1.2 -o "$dir/engine/scopewall" "$url"
# Compare the hex digests as strings: GNU `sha256sum --check` options differ from the BSD
# `sha256sum` of macOS, where the tests also run.
if command -v sha256sum > /dev/null; then
  actual="$(sha256sum < "$dir/engine/scopewall")"
else
  actual="$(shasum -a 256 < "$dir/engine/scopewall")"
fi
[ "${actual%% *}" = "$sha" ] || fail "the engine does not match its SHA-256"
chmod 0555 "$dir/engine/scopewall"
