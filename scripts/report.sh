#!/usr/bin/env bash
# Report a check (#284, #287): job summary, PR comment and, when allowed, SARIF to code scanning.
#
# Usage: report.sh <dir> <status>
#
# <dir>/out holds the engine's results.json and results.sarif (run-check.sh); <status> is the
# engine's exit code. Environment (set by the workflow): GH_TOKEN, REPO, and optionally PR (the
# pull request to comment on, already validated), SARIF_SHA and SARIF_REF (upload SARIF for that
# commit and ref; left unset where the caller grants no `security-events: write`), NOTE (one more
# line for the summary).
#
# The job summary and the PR comment of a public repository are public: they carry counts only.
# The findings themselves go only to code scanning (#48): its alert list needs write access, but
# GitHub shows a new alert on a line a pull request changes to anyone who can read the repository
# (accepted for public repositories). Exits with <status>: 1 means failures were found, 3 that the
# check could not run or finish (#279; an incomplete results.json is reported as such), anything
# else non-zero an error.
set -euo pipefail

if [ $# -ne 2 ] || ! [[ "$2" =~ ^[0-9]{1,3}$ ]]; then
  echo "usage: $0 <dir> <status>" >&2
  exit 2
fi
dir=$1 status=$2
: "${GH_TOKEN:?}" "${REPO:?}"
pr="${PR:-}"
if [ -n "$pr" ] && ! [[ "$pr" =~ ^[1-9][0-9]{0,9}$ ]]; then
  echo "error: invalid pull request number" >&2
  exit 2
fi

out="$dir/out"
summary="$dir/summary.md"
if [ -f "$out/results.json" ]; then
  jq -r '
    def count(v): map(select(.verdict == v)) | length;
    (.results + (.checks // [])) as $all |
    "<!-- scopewall -->\n## Scopewall\n\n| Passed | Failed | Errors |\n| --- | --- | --- |\n" +
    "| \($all | count("pass")) | \($all | count("fail")) | \($all | count("error")) |\n" +
    (if .complete == false then "\nThe check did not finish, so these counts are incomplete.\n" else "" end)
  ' "$out/results.json" > "$summary"
else
  printf '<!-- scopewall -->\n## Scopewall\n\nThe check did not produce results (exit code %s).\n' \
    "$status" > "$summary"
fi
if [ -n "${SARIF_SHA:-}" ]; then
  printf '\nDetails of failures are in code scanning. The list of alerts (Security tab) needs write access; GitHub shows new alerts on lines changed by a pull request to everyone who can read the repository.\n' >> "$summary"
fi
if [ -n "${NOTE:-}" ]; then
  printf '\n%s\n' "$NOTE" >> "$summary"
fi
cat "$summary" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"

if [ -n "${SARIF_SHA:-}" ] && [ -f "$out/results.sarif" ]; then
  gzip -c "$out/results.sarif" | base64 -w0 > "$dir/sarif.b64"
  gh api --method POST "repos/$REPO/code-scanning/sarifs" \
    -f commit_sha="$SARIF_SHA" -f ref="${SARIF_REF:?}" -f tool_name=Scopewall \
    -F sarif=@"$dir/sarif.b64" > /dev/null
fi
if [ -n "$pr" ]; then
  existing="$(gh api --paginate "repos/$REPO/issues/$pr/comments" \
    --jq '.[] | select(.user.login == "github-actions[bot]" and (.body | startswith("<!-- scopewall -->"))) | .id' | head -n1)"
  if [ -n "$existing" ]; then
    gh api --method PATCH "repos/$REPO/issues/comments/$existing" -F body=@"$summary" > /dev/null
  else
    gh api --method POST "repos/$REPO/issues/$pr/comments" -F body=@"$summary" > /dev/null
  fi
fi
exit "$status"
