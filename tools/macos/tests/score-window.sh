#!/bin/sh
# A synthetic log checks that score-window.py reads worst_ms and hitches: tools/macos/tests/score-window.sh
set -eu
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
cat > "$d/run.log" <<LOG
2026-01-01T00:00:00Z metal frame summary frame=100 gpu_ms=20.0 gpu_errors=0 worst_ms=900 hitches=9
2026-01-01T00:00:05Z metal frame summary frame=200 gpu_ms=20.0 gpu_errors=0 worst_ms=70 hitches=2
2026-01-01T00:00:10Z metal frame summary frame=300 gpu_ms=30.0 gpu_errors=0 worst_ms=120 hitches=1
LOG
out=$("$(dirname "$0")/../score-window.py" 0 10 "$d/run.log")
echo "$out"
# The first summary belongs to the interval before the window: its 900 ms and 9 hitches are left out.
case "$out" in *"worst frame 120 ms  hitches 3"*) ;; *) echo "FAIL" >&2; exit 1 ;; esac
echo "score-window test passed"
