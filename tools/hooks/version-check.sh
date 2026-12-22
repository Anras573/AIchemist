#!/usr/bin/env bash
#
# version-check.sh
#
# SessionStart hook: says so when a newer AIchemist release is on main than the
# one that is installed. Never updates anything.
#
# Fails open: no curl, no network or unreadable input exits 0 silently.

[ "${AICHEMIST_VERSION_CHECK_SKIP:-}" = "1" ] && exit 0
command -v curl >/dev/null 2>&1 || exit 0

root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}"
url="${AICHEMIST_VERSION_URL:-https://raw.githubusercontent.com/Anras573/AIchemist/main/.claude-plugin/plugin.json}"

# Only a plain X.Y.Z is accepted, so nothing else from the response reaches the output.
read_version() {
    sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([0-9]\{1,6\}\.[0-9]\{1,6\}\.[0-9]\{1,6\}\)".*/\1/p' | head -n 1
}

installed=$(read_version 2>/dev/null < "$root/.claude-plugin/plugin.json")
[ -n "$installed" ] || exit 0

latest=$(curl -fsSL --max-time 3 "$url" 2>/dev/null | read_version)
[ -n "$latest" ] || exit 0

# Succeeds when $1 is a higher version than $2.
newer() {
    local -a a b
    local i
    IFS=. read -r -a a <<< "$1"
    IFS=. read -r -a b <<< "$2"
    for i in 0 1 2; do
        (( 10#${a[i]} > 10#${b[i]} )) && return 0
        (( 10#${a[i]} < 10#${b[i]} )) && return 1
    done
    return 1
}

newer "$latest" "$installed" || exit 0

printf '{"systemMessage":"AIchemist %s is available (installed: %s). Claude Code: claude plugin marketplace update aichemist && claude plugin update aichemist@aichemist. Copilot CLI: copilot plugin update aichemist."}\n' "$latest" "$installed"
exit 0
