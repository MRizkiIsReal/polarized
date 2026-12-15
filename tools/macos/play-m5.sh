#!/bin/sh
# Starts the title on a 16 GB M5 MacBook Pro with the Series S profile and the m5-16gb-seriess set.
#   tools/macos/play-m5.sh "/path/to/<title executable>.exe"
# The M5 profile forces rays off. Series X is refused on 16 GB (out of memory, GPU fault).
[ -n "${1:-}" ] || { echo "usage: $0 <full path of the title's executable>" >&2; exit 2; }
[ "${WINMAC_CONSOLE:-series-s}" = series-s ] || [ "$(sysctl -n hw.memsize)" -gt $((17 << 30)) ] || {
    echo "WINMAC_CONSOLE=${WINMAC_CONSOLE} is not for 16 GB: use series-s" >&2; exit 2; }
export WINMAC_CONSOLE="${WINMAC_CONSOLE:-series-s}" WINMAC_SET="${WINMAC_SET:-m5-16gb-seriess}"
export RAYS=0
# Default to FSR 4 Lite + MetalFX FG 2x (repro-native.sh falls back cleanly to MetalFX temporal if the FSR 4 bridge is absent).
export WINMAC_FSR4="${WINMAC_FSR4:-1}" WINMAC_FSR4_MODE="${WINMAC_FSR4_MODE:-lite}"
export WINMAC_METALFX_FG="${WINMAC_METALFX_FG:-1}"
# Split ring/voice locks + 2 partitioned XMA workers paired with AVX2+FMA XMA FFT.
export WINMAC_XMA_TUNED="${WINMAC_XMA_TUNED:-1}"
exec "$(dirname "$0")/repro-native.sh" "$@"
