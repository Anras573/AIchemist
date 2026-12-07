#!/usr/bin/env bash
# Start, stop, check or export the Excalidraw canvas server (Docker).
#
# The `excalidraw` MCP server in .mcp.json is a stdio container that talks to
# this canvas over the shared Docker network below. Start the canvas first,
# then open http://127.0.0.1:${EXCALIDRAW_PORT:-3000} to watch Claude draw.
#
# Usage: canvas.sh start|stop|status
#        canvas.sh export <file.png|file.svg>   save the canvas to a file on this machine
#                                               (replaces an existing file)
# Env:   EXCALIDRAW_PORT  host port for the canvas UI (default 3000; bound to 127.0.0.1 only)

set -euo pipefail

CANVAS_IMAGE="ghcr.io/yctimlin/mcp_excalidraw-canvas@sha256:9aa7adaabc049bcdc75c27feed20d1d5f89ef15ae9fe8c5346f8fa8269e1ee13"
CONTAINER="aichemist-excalidraw-canvas"
NETWORK="aichemist-excalidraw"
PORT="${EXCALIDRAW_PORT:-3000}"
URL="http://127.0.0.1:${PORT}"

usage() {
  echo "Usage: $(basename "$0") start|stop|status | export <file.png|file.svg>" >&2
  exit 1
}

case "${1:-}" in
  export) [[ $# -eq 2 ]] || usage ;;
  *) [[ $# -eq 1 ]] || usage ;;
esac

if ! command -v docker &>/dev/null; then
  echo "Error: docker is not installed or not in PATH" >&2
  exit 1
fi

if ! command -v curl &>/dev/null; then
  echo "Error: curl is not installed or not in PATH (required for the canvas health check)" >&2
  exit 1
fi

is_running() {
  [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null || true)" == "true" ]]
}

healthy() {
  curl -fsS -m 3 "${URL}/health" &>/dev/null
}

# The MCP server runs in a container without a volume mount, so its export tool cannot write
# here. Ask the canvas server for the image instead and write the file ourselves.
export_canvas() {
  local target="$1" format python="" candidate parent
  case "$target" in
    *.[Pp][Nn][Gg]) format=png ;;
    *.[Ss][Vv][Gg]) format=svg ;;
    *) echo "Error: export file must end in .png or .svg: ${target}" >&2; exit 1 ;;
  esac
  parent="$(dirname -- "$target")"
  if [[ ! -d "$parent" ]]; then
    echo "Error: folder not found: ${parent}" >&2
    exit 1
  fi
  # Probe by running it: on Windows `python3` can be a Store stub that only prints a hint.
  for candidate in python3 python; do
    if "$candidate" -c 'import sys; sys.exit(sys.version_info[0] != 3)' &>/dev/null; then
      python="$candidate"
      break
    fi
  done
  if [[ -z "$python" ]]; then
    echo "Error: Python 3 is not installed or not in PATH (required to save the export)" >&2
    exit 1
  fi
  if ! healthy; then
    echo "Error: canvas not reachable at ${URL} (start it with: $(basename "$0") start)" >&2
    exit 1
  fi
  # An empty canvas (e.g. after a restart) exports as a blank image: do not replace a good file with it.
  if curl -fsS -m 10 "${URL}/api/elements" | grep -Eq '"count":[[:space:]]*0[,}]'; then
    echo "Error: the canvas is empty, nothing to export" >&2
    exit 1
  fi
  curl -sS -m 60 -X POST "${URL}/api/export/image" -H 'Content-Type: application/json' \
    -d"{\"format\":\"${format}\",\"scale\":2}" |
    "$python" -c '
import base64, io, json, sys
target, image_format = sys.argv[1], sys.argv[2]
try:
    reply = json.loads(sys.stdin.buffer.read().decode("utf-8"))
except ValueError:
    sys.exit("Error: the canvas did not answer with JSON")
if not reply.get("success") or not reply.get("data"):
    sys.exit("Error: export failed: %s" % reply.get("error", "no image data"))
data = reply["data"]
data = base64.b64decode(data) if image_format == "png" else data.encode("utf-8")
with io.open(target, "wb") as handle:
    handle.write(data)
print("Exported %d bytes to %s" % (len(data), target))
' "$target" "$format"
}

case "$1" in
  export)
    export_canvas "$2"
    ;;
  start)
    if is_running; then
      echo "Canvas already running: ${URL}"
      exit 0
    fi
    docker rm -f "$CONTAINER" &>/dev/null || true
    docker network inspect "$NETWORK" &>/dev/null || docker network create "$NETWORK" >/dev/null
    docker run -d --name "$CONTAINER" --network "$NETWORK" \
      -p "127.0.0.1:${PORT}:3000" "$CANVAS_IMAGE" >/dev/null
    for _ in $(seq 1 20); do
      if healthy; then
        echo "Canvas running: ${URL}"
        exit 0
      fi
      sleep 1
    done
    echo "Error: canvas did not become healthy at ${URL}. Last logs:" >&2
    docker logs --tail 20 "$CONTAINER" >&2 || true
    exit 1
    ;;
  stop)
    docker rm -f "$CONTAINER" &>/dev/null || true
    echo "Canvas stopped"
    ;;
  status)
    if is_running && healthy; then
      echo "Canvas running: ${URL}"
    elif is_running; then
      echo "Canvas container is running but not healthy at ${URL}" >&2
      exit 1
    else
      echo "Canvas not running (start it with: $(basename "$0") start)" >&2
      exit 1
    fi
    ;;
  *)
    usage
    ;;
esac
