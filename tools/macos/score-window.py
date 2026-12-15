#!/usr/bin/env python3
"""Count rendered frames in whole Metal reporting intervals in a fixed scene.

    tools/macos/score-window.py 75 100 bench-logs/run-a.log bench-logs/run-b.log

Seconds are relative to the first timestamp in each log. Use a separate file per launch.
The first selected frame summary sets the starting count. Its timing belongs to the prior
interval, so only subsequent summaries contribute to the frame-weighted GPU average, the
worst frame (worst_ms) and the hitch count (hitches, frames past WINMAC_METAL_HITCH_MS, 50 ms
unless set). WINMAC_METAL_FRAME_TIMES=1 records title present intervals, excluding generated
frames. The 1% low is the reciprocal of the mean of the slowest ceil(N/100) intervals.
"""
import argparse
import datetime
import re
from pathlib import Path


def measure(lines, start, end):
    origin = None
    rows = []
    intervals = []
    for line in lines:
        if origin is not None and "metal frame summary" not in line:
            continue
        line = re.sub(r"\x1b\[[0-9;]*m", "", line)
        stamp = re.match(r"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?)Z", line)
        if not stamp:
            continue
        now = datetime.datetime.fromisoformat(stamp[1])
        if origin is None:
            origin = now
        seconds = (now - origin).total_seconds()
        if start <= seconds <= end and "metal frame summary" in line:
            fields = dict(re.findall(r"\b(frame|gpu_ms|gpu_errors|worst_ms|hitches)=([0-9.]+)", line))
            if rows and "intervals_ns=" in line:
                match = re.search(r"\bintervals_ns=\[([\d, ]+)\]", line)
                samples = [int(v) for v in match[1].split(",")] if match else []
                if not samples or min(samples) <= 0 or len(samples) != int(fields["frame"]) - rows[-1][1]:
                    raise ValueError("invalid or incomplete frame intervals")
                intervals.extend(samples)
            # Older summaries may lack both counters.
            rows.append((seconds, int(fields["frame"]), float(fields["gpu_ms"]), int(fields["gpu_errors"]),
                         float(fields["worst_ms"]) if "worst_ms" in fields else None,
                         int(fields["hitches"]) if "hitches" in fields else None))

    if len(rows) < 2:
        raise ValueError("need at least two frame summaries in the window")
    gpu_time = 0.0
    worst = [row[4] for row in rows[1:]]
    hitches = [row[5] for row in rows[1:]]
    for prev, row in zip(rows, rows[1:]):
        if row[0] <= prev[0] or row[1] <= prev[1]:
            raise ValueError("timestamps and frame counts must increase within a launch")
        gpu_time += (row[1] - prev[1]) * row[2]
    lo, hi = rows[0][0], rows[-1][0]
    frames = rows[-1][1] - rows[0][1]
    tail = "1% low n/a  frame p99 n/a"
    if intervals and len(intervals) != frames:
        raise ValueError("missing frame intervals in selected window")
    if len(intervals) >= 100:
        intervals.sort()
        slow = intervals[-((frames + 99) // 100):]
        p99 = intervals[(frames * 99 - 1) // 100]
        tail = f"1% low {1e9 * len(slow) / sum(slow):.2f} fps  frame p99 {p99 / 1e6:.2f} ms"
    peak = "n/a" if None in worst else f"{max(worst):.0f} ms"
    count = "n/a" if None in hitches else str(sum(hitches))
    return (f"{lo:.2f}–{hi:.2f} s  {frames} frames  {frames / (hi - lo):.2f} fps  "
            f"GPU {gpu_time / frames:.2f} ms/frame  cumulative GPU errors {rows[-1][3]}  "
            f"worst frame {peak}  hitches {count}  {tail}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("start", type=float)
    parser.add_argument("end", type=float)
    parser.add_argument("logs", type=Path, nargs="+")
    args = parser.parse_args()
    if not 0 <= args.start < args.end:
        parser.error("expected 0 <= start < end")
    for path in args.logs:
        try:
            with path.open(errors="replace") as log:
                print(path.name, measure(log, args.start, args.end))
        except (KeyError, ValueError, OSError) as error:
            parser.error(f"{path}  {error}")
