#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAPTURE_URL="${CAPTURE_URL:?Set CAPTURE_URL to the preview URL}"
CAPTURE_DIR="${CAPTURE_DIR:?Set CAPTURE_DIR outside the project for capture evidence}"
RUNTIME_DIR="${RUNTIME_DIR:?RUNTIME_DIR must point to the installed runtime}"

case "$CAPTURE_DIR/" in
  "$PROJECT_DIR/"*) echo "CAPTURE_DIR must be outside the project: $CAPTURE_DIR" >&2; exit 1 ;;
esac
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"

# The runtime capture opens CAPTURE_URL, waits for document/body/fonts, takes both
# viewports, and closes the browser in a finally block. Strict mode treats page
# errors and failed preview requests as rendering defects.
set +e
CAPTURE_AUTO_START=false CAPTURE_STRICT=1 \
  /usr/bin/time -p node "$RUNTIME_DIR/scripts/default-capture.mjs"
status=$?
set -e
if [[ "$status" -ne 0 ]]; then
  exit "$status"
fi

# Ensure both artifacts were actually produced as valid PNGs at the requested sizes.
/usr/bin/time -p python3 - "$CAPTURE_DIR" <<'PY'
import os
import struct
import sys

root = sys.argv[1]
expected = {"final-desktop.png": (1440, 900), "final-mobile.png": (390, 844)}
for name, size in expected.items():
    path = os.path.join(root, name)
    data = open(path, "rb").read(24) if os.path.isfile(path) else b""
    valid = len(data) >= 24 and data[:8] == b"\x89PNG\r\n\x1a\n" and struct.unpack(">II", data[16:24]) == size
    if not valid:
        raise SystemExit("Missing, invalid, or incorrectly sized capture: " + path)
PY
