#!/bin/sh
# Renders the popup (tea list, running session, finished session) to a PNG,
# without Plasma: python3 -I with the system PySide6 (same Qt as Plasma).
#   tools/preview/preview.sh [out.png]
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 -I "$here/build.py" "$here/../../package" "$work/pkg"
QT_QPA_PLATFORMTHEME=kde python3 -I "$here/run.py" "$work/pkg/contents/ui/Preview.qml" "$(realpath -m "${1:-preview.png}")"
