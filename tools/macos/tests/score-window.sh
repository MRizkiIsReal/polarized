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
case "$out" in *"1% low n/a"*) ;; *) exit 1 ;; esac
score="$(dirname "$0")/../score-window.py"
python3 - "$d/run.log" > "$d/trace.log" <<'PY'
import sys
for i, line in enumerate(open(sys.argv[1])):
    times = [49_000_000] * 99 + [100_000_000 + i * 20_000_000]
    print(line.strip(), "intervals_ns=" + str(times))
PY
"$score" 0 10 "$d/trace.log" | grep -F '1% low 7.69 fps  frame p99 49.00 ms'
sed '2s/ intervals_ns=.*//' "$d/trace.log" > "$d/partial.log"
if "$score" 0 10 "$d/partial.log" 2>/dev/null; then exit 1; fi
sed 's/ worst_ms=.*//' "$d/run.log" > "$d/old.log"
"$score" 0 10 "$d/old.log" | grep -F 'worst frame n/a  hitches n/a'
# B4 pacing analysis: steady 33 ms vs bimodal 25/42 ms alternation
python3 - "$d/run.log" > "$d/steady.log" <<'PY'
import sys
for line in open(sys.argv[1]):
    print(line.strip(), "intervals_ns=" + str([33_333_333] * 100))
PY
"$score" --pacing 0 10 "$d/steady.log" | grep -F 'judder p95 0.00 ms  bimodal no  hist [<=17ms:0 17-25ms:0 25-34ms:200 34-42ms:0 42-50ms:0 >50ms:0]'
python3 - "$d/run.log" > "$d/judder.log" <<'PY'
import sys
for line in open(sys.argv[1]):
    times = [25_000_000 if j % 2 == 0 else 42_000_000 for j in range(100)]
    print(line.strip(), "intervals_ns=" + str(times))
PY
"$score" --pacing 0 10 "$d/judder.log" | grep -F 'judder p95 17.00 ms  bimodal yes  hist [<=17ms:0 17-25ms:100 25-34ms:0 34-42ms:100 42-50ms:0 >50ms:0]'
echo "score-window test passed"
