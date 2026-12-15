#!/bin/sh
# Starts the title on a 16 GB M5 MacBook Pro with the Series S profile and the m5-16gb-seriess set.
#   tools/macos/play-m5.sh "/path/to/<title executable>.exe"
# Every switch below can be overridden in the calling environment, except RAYS=0 and Series S on <=16 GB.
# Series X is refused on 16 GB (out of memory, GPU fault).
[ -n "${1:-}" ] || { echo "usage: $0 <full path of the title's executable>" >&2; exit 2; }
[ "${WINMAC_CONSOLE:-series-s}" = series-s ] || [ "$(sysctl -n hw.memsize)" -gt $((17 << 30)) ] || {
    echo "WINMAC_CONSOLE=${WINMAC_CONSOLE} is not for 16 GB: use series-s" >&2; exit 2; }
export WINMAC_CONSOLE="${WINMAC_CONSOLE:-series-s}" WINMAC_SET="${WINMAC_SET:-m5-16gb-seriess}"
export RAYS=0
# Default to FSR 4 Lite + MetalFX FG (repro-native.sh falls back cleanly to MetalFX temporal if the FSR 4 bridge is absent).
# If the caller selects an explicit MVFG mode (e.g. WINMAC_FG_MODE=mvfg2x), enable GPU-cadence pacing and leave MetalFX FG off.
export WINMAC_FSR4="${WINMAC_FSR4:-1}" WINMAC_FSR4_MODE="${WINMAC_FSR4_MODE:-lite}"
if [ -n "${WINMAC_FG_MODE:-}" ] && [ "${WINMAC_FG_MODE}" != "0" ] && [ "${WINMAC_FG_MODE}" != "off" ] && [ "${WINMAC_FG_MODE}" != "metalfx" ]; then
    export WINMAC_METALFX_FG="${WINMAC_METALFX_FG:-0}"
    export WINMAC_FG_PACE_GPU="${WINMAC_FG_PACE_GPU:-1}"
else
    export WINMAC_METALFX_FG="${WINMAC_METALFX_FG:-1}"
fi
# Fase 4 pacing and input latency defaults (B4/B5):
# - DISPLAY_SYNC=1 prevents tearing on the 120 Hz ProMotion panel.
# - PRESENT_DEPTH=1 keeps present queue minimal for lowest input-to-present latency (override =2 for encode/GPU overlap A/B).
# - INPUT_POLL_MS=4 polls host input at 250 Hz instead of 125 Hz (8 ms).
export WINMAC_METAL_DISPLAY_SYNC="${WINMAC_METAL_DISPLAY_SYNC:-1}"
export WINMAC_METAL_PRESENT_DEPTH="${WINMAC_METAL_PRESENT_DEPTH:-1}"
export WINMAC_INPUT_POLL_MS="${WINMAC_INPUT_POLL_MS:-4}"
# Split ring/voice locks + 2 partitioned XMA workers paired with AVX2+FMA XMA FFT.
export WINMAC_XMA_TUNED="${WINMAC_XMA_TUNED:-1}"
exec "$(dirname "$0")/repro-native.sh" "$@"
