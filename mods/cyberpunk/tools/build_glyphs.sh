#!/usr/bin/env bash
set -euo pipefail

WKIT="$1"
GAME="$2"
WORK="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
MODS="$HERE/.."
PY="${PYTHON:-python}"

"$PY" -u "$HERE/build_glyphs.py" --wolvenkit "$WKIT" --game "$GAME" --work "$WORK" \
    --lua "$MODS/bin/x64/plugins/cyber_engine_tweaks/mods/FollowTheLyrics/glyphs.lua"

OUT_FILES="$WORK/mod/FollowTheCyber/ftl/cyber/g"
mkdir -p "$OUT_FILES"
"$WKIT" import "$WORK/raw" -o "$WORK/mod/FollowTheCyber" | grep -E "Oodle|Error|Imported" || true
"$WKIT" convert d "$WORK/json" -o "$OUT_FILES" | grep -E "Oodle|Error|files to process" || true
rm -f "$WORK/out/FollowTheCyber.archive"
"$WKIT" pack "$WORK/mod/FollowTheCyber" -o "$WORK/out" | grep -E "Oodle|Error|Finished" || true
mkdir -p "$MODS/archive/pc/mod"
cp "$WORK/out/FollowTheCyber.archive" "$MODS/archive/pc/mod/FollowTheCyber.archive"
ls -l "$MODS/archive/pc/mod/FollowTheCyber.archive"
