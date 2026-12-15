#!/bin/sh
# Colored tracing fields, handle reuse, and synthetic Metal IDs.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
score="$(dirname "$0")/../score-compute.py"
{
    printf 'program first seen \033[3mstage\033[0m="compute" hash="abcd" program=Shade\n'
    printf 'metal: compute pipeline made \033[3mhandle\033[0m=0x10 shaders=[compute abcd] threads=[8, 8, 1]\n'
    echo 'winmac_metal: gpu times (5 s, 10 submits):'
    echo 'winmac_metal:   by pipeline 0x10: 30 ms in 10 encoders (0 with other pipelines too), 10 dispatches'
    echo 'winmac_metal:   by pipeline 0xa8b102: 20 ms in 10 encoders (0 with other pipelines too), 10 dispatches'
    echo 'winmac_metal: compute pipeline 0x10 dxil 12 bytes fnv 0123456789abcdef'
    echo 'winmac_metal: gpu times (5 s, 10 submits):'
    echo 'winmac_metal:   by pipeline 0x10: 15 ms in 10 encoders (0 with other pipelines too), 10 dispatches'
} > "$d/profile.log"
out=$("$score" --reports 2 "$d/profile.log")
echo "$out" | grep -E '30\.0 .* Shade$'
echo "$out" | grep -E '20\.0 .* ambient_place$'
echo "$out" | grep -E '15\.0 .* 0x10$'
"$score" --details --reports 1 --skip-last 1 --frame-marker Shade "$d/profile.log" | grep -E '3\.0000 .*8x8x1 .*Shade$'
if "$score" --reports 3 "$d/profile.log" 2>/dev/null; then exit 1; fi
