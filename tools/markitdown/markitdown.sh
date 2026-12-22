#!/usr/bin/env bash
# Convert a URL, data URI or local file to markdown using the markitdown
# Docker image. A local file's parent directory is mounted into the container
# so markitdown can access it via a file:// URI.
#
# Usage: markitdown.sh <file-path | http(s)://url | data:uri>
# Output: markdown printed to stdout
#
# Note: for a local file, the entire parent directory is mounted into the
# container as /data (read-only). Avoid pointing this script at files in
# sensitive directories (e.g. ~, ~/.ssh). Only URLs get network access.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <file-path | http(s)://url | data:uri>" >&2
  exit 1
fi

IMAGE="mcp/markitdown@sha256:9cb5f26d30b609a1d5560a090371cb9dba84fc32e7df10e5496aa22aa7b52658"

require_docker() {
  if ! command -v docker &>/dev/null; then
    echo "Error: docker is not installed or not in PATH" >&2
    exit 1
  fi
}

# URLs and data URIs need no file access, so nothing is mounted.
case "$1" in
  [Hh][Tt][Tt][Pp]://* | [Hh][Tt][Tt][Pp][Ss]://*)
    require_docker
    exec docker run --rm -i --entrypoint markitdown "$IMAGE" "$1"
    ;;
  [Dd][Aa][Tt][Aa]:*)
    require_docker
    exec docker run --rm -i --network none --entrypoint markitdown "$IMAGE" "$1"
    ;;
  [Ff][Ii][Ll][Ee]:*)
    echo "Error: pass a plain file path instead of a file: URI" >&2
    exit 1
    ;;
  *://*)
    echo "Error: unsupported URI scheme (use http, https, data or a file path): $1" >&2
    exit 1
    ;;
esac

# Check existence before resolving to avoid set -e killing the process before
# our own error message runs.
if [[ ! -e "$1" ]]; then
  echo "Error: file not found: $1" >&2
  exit 1
fi

# Resolve to absolute path. realpath(1) is not available on stock macOS
# (requires GNU coreutils), so fall back to a POSIX-compatible alternative.
if command -v realpath &>/dev/null; then
  FILE_PATH="$(realpath "$1")"
else
  FILE_PATH="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
fi

if [[ ! -f "$FILE_PATH" ]]; then
  echo "Error: not a regular file: $FILE_PATH" >&2
  exit 1
fi

require_docker

if ! command -v python3 &>/dev/null; then
  echo "Error: python3 is not installed or not in PATH (required for percent-encoding filenames)" >&2
  exit 1
fi

FILE_DIR="$(dirname "$FILE_PATH")"
FILE_NAME="$(basename "$FILE_PATH")"

# Percent-encode the filename for safe embedding in a file:// URI.
# Characters like spaces, #, ?, and & are special in URIs and must be encoded.
# Unreserved characters (RFC 3986: A-Z a-z 0-9 - . _ ~) are left unencoded so
# the container sees a filename that matches the on-disk name exactly.
FILE_NAME_ENCODED="$(python3 -c "import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe='-_.~'))" "$FILE_NAME")"

docker run --rm -i \
  --network none \
  --entrypoint markitdown \
  -v "${FILE_DIR}:/data:ro" \
  "$IMAGE" \
  "file:///data/${FILE_NAME_ENCODED}"
