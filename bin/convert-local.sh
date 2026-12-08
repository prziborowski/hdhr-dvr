#!/bin/bash
# convert-local.sh — convert a single .ts recording to .mp4 locally, without
# going through the server (useful for stale/orphaned files whose title no
# longer matches the DB and that the server therefore can't find).
#
# Usage:
#   bin/convert-local.sh <file.ts> [output.mp4]
#
# If no output is given, the .ts extension is replaced with .mp4.
# The source .ts is kept; delete it manually once you've verified the mp4.

set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <file.ts> [output.mp4]" >&2
    exit 1
fi

ts_file="$1"

if [[ ! -f "$ts_file" ]]; then
    echo "Error: file not found: $ts_file" >&2
    exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "Error: ffmpeg is not installed or not on PATH" >&2
    exit 1
fi

if [[ $# -ge 2 ]]; then
    mp4_file="$2"
else
    mp4_file="${ts_file%.ts}.mp4"
fi

echo "Converting: $ts_file"
echo "        to: $mp4_file"

# Fast path: stream copy. Falls back to a more tolerant re-mux on failure.
if ! ffmpeg -hide_banner -i "$ts_file" -c copy -movflags +faststart -y "$mp4_file"; then
    echo "Fast copy failed, retrying with error tolerance..." >&2
    ffmpeg -hide_banner -err_detect ignore_err -fflags +genpts+discardcorrupt \
        -i "$ts_file" -c copy -map 0 -f matroska -y "$mp4_file"
fi

echo "Done: $mp4_file"