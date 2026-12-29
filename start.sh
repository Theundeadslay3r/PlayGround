#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIST_DIR="$PROJECT_DIR/dist"
PORT="${PORT:-3000}"
OPENCODE_WEB_DIR="${OPENCODE_WEB_DIR:-${RUNNER_TEMP:-/tmp}/omgithub-web}"

# This is a dependency-free static project. Build a fresh deployable tree from app/.
/usr/bin/time -p mkdir -p "$DIST_DIR" "$OPENCODE_WEB_DIR"
/usr/bin/time -p find "$DIST_DIR" -mindepth 1 -delete
/usr/bin/time -p cp -a "$PROJECT_DIR/app/." "$DIST_DIR/"
PROJECT_DIR="$PROJECT_DIR" DIST_DIR="$DIST_DIR" OPENCODE_WEB_DIR="$OPENCODE_WEB_DIR" \
  /usr/bin/time -p python3 -c 'import json,os; p=os.environ["PROJECT_DIR"]; d=os.environ["DIST_DIR"]; out=os.path.join(os.environ["OPENCODE_WEB_DIR"],"deployment-output.json"); open(out,"w").write(json.dumps({"project":p,"directory":d}))'

[[ -f "$DIST_DIR/index.html" ]] || { echo "Build did not produce $DIST_DIR/index.html" >&2; exit 1; }
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be numeric" >&2; exit 1; }
export PORT
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$DIST_DIR"
