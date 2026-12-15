#!/bin/sh
# Exercise the actual cut policy without a game or a Metal device.
set -eu
root="$(cd "$(dirname "$0")/../../.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/winmac-history.XXXXXX")"
trap 'rm -f "$tmp/check.c" "$tmp/check"; rmdir "$tmp"' EXIT
{
    printf '%s\n' '#include <assert.h>' '#include <math.h>' '#include <stdint.h>' '#include <stdlib.h>' '#include <string.h>'
    sed -n '/^struct history_view {/,/^\/\/ End history policy/p' "$root/tools/macos/metal-bridge.sh"
    cat <<'C'
int main(void) {
    struct history_view city = {1120,624,1920,1080,60,0.1f,10000,1};
    struct history_view phone = {512,512,1920,1080,40,0.1f,10000,1};
    struct history_view last = {0};
    int enabled = getenv("WINMAC_HISTORY_CUT")[0] == '1';
    assert(history_cut(&last, city) == enabled);
    assert(!history_cut(&last, city));
    for (int i = 0; i < 20; ++i) {
        assert(history_cut(&last, phone) == enabled);
        assert(!history_cut(&last, phone));
        assert(history_cut(&last, city) == enabled);
        assert(!history_cut(&last, city));
    }
    struct history_view dynamic = city;
    dynamic.w = 1280; dynamic.h = 720; dynamic.fov += 0.5f;
    assert(!history_cut(&last, dynamic));
    assert(!history_cut(&last, city));
#define CHANGE(field, value) do { struct history_view other = city; other.field = value; \
    assert(history_cut(&last, other) == enabled); assert(history_cut(&last, city) == enabled); } while (0)
    CHANGE(w, 680); CHANGE(out_h, 1440); CHANGE(reversed, 0);
    CHANGE(fov, 80); CHANGE(znear, 1); CHANGE(zfar, 100);
    CHANGE(fov, NAN); CHANGE(h, 0);
}
C
} > "$tmp/check.c"
/usr/bin/clang -Wall -Wextra -Werror "$tmp/check.c" -o "$tmp/check"
WINMAC_HISTORY_CUT=1 "$tmp/check"
WINMAC_HISTORY_CUT=0 "$tmp/check"
echo 'History cut tests passed'
