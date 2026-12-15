#!/bin/sh
# Starts the title on a 16 GB M5 MacBook Pro with the Series S profile and the m5-16gb-seriess set.
#   tools/macos/play-m5.sh "/path/to/<title executable>.exe"
# Any WINMAC_* switch you set yourself wins. Series X is refused on 16 GB (out of memory, GPU fault).
[ -n "${1:-}" ] || { echo "usage: $0 <full path of the title's executable>" >&2; exit 2; }
[ "${WINMAC_CONSOLE:-series-s}" = series-s ] || [ "$(sysctl -n hw.memsize)" -gt $((17 << 30)) ] || {
    echo "WINMAC_CONSOLE=${WINMAC_CONSOLE} is not for 16 GB: use series-s" >&2; exit 2; }
export WINMAC_CONSOLE="${WINMAC_CONSOLE:-series-s}" WINMAC_SET="${WINMAC_SET:-m5-16gb-seriess}"
exec "$(dirname "$0")/repro-native.sh" "$@"
