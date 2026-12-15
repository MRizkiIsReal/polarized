#!/bin/sh
# Inspect the native launcher's lighting switches without starting Wine.
set -eu
root="$(cd "$(dirname "$0")/../../.." && pwd)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/winmac-lighting.XXXXXX")"
trap 'rm -rf "$fixture"' EXIT
dir="$fixture/tools/macos"
mkdir -p "$dir" "$fixture/shaders/replace"
ln -s "$root/shaders/replace/rt" "$fixture/shaders/replace/rt"
for name in repro-native play-main-mac rays rays-compute; do
    cp "$root/tools/macos/$name.sh" "$dir/"
done
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
printf '%s/%s/%s/%s/%s/%s\n' "${WINMAC_METAL_AMBIENT_DEPTH_CACHE-unset}" "$WINMAC_AMBIENT" "${WINMAC_METAL_AMBIENT_RECIP-unset}" "${WINMAC_METAL_AMBIENT_SHADE-unset}" "${WINMAC_METAL_AMBIENT_LARGE_GROUPS-unset}" "${WINMAC_METAL_AMBIENT_UNROLL-unset}"
STUB
chmod +x "$dir/winmac.sh"

check() {
    expected=$1
    shift
    actual=$(env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin "$@" bash "$dir/repro-native.sh" test.exe)
    if [ "$actual" != "$expected" ]; then
        echo "Expected $expected for $*, got $actual" >&2
        exit 1
    fi
}
check 1/estimate/1/1/1/1
check 1/estimate/1/1/1/1 RAYS=0
check 0/estimate/1/1/1/1 RAYS=0 WINMAC_METAL_AMBIENT_DEPTH_CACHE=0
check 1/estimate/1/1/1/0 WINMAC_METAL_AMBIENT_UNROLL=0
check 1/estimate/1/1/0/1 WINMAC_METAL_AMBIENT_LARGE_GROUPS=0
check 1/estimate/0/1/1/1 WINMAC_METAL_AMBIENT_RECIP=0
check 1/estimate/1/0/1/1 WINMAC_METAL_AMBIENT_SHADE=0
check 1/estimate/0/0/1/1 WINMAC_METAL_AMBIENT_RECIP=0 WINMAC_METAL_AMBIENT_SHADE=0
check unset//unset/unset/unset/unset WINMAC_AMBIENT=
check unset//unset/unset/unset/unset RAYS=compute
check unset//unset/unset/unset/unset RAYS=1 WINMAC_SHADER_REPLACE_DIR="$fixture"
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
printf '%s/%s/%s\n' "${WINMAC_BVH_BRANCH-unset}" "${WINMAC_SHADER_REPLACE-unset}" "${WINMAC_METAL_RT-unset}"
STUB
pack=34fb51b8a0312e82,2dc364df5d3278b8,940c2635dc1312f4,f0c91b4d2578f5bf,0908c3a85098c08c,a25ed0e3d4d521ba,eae3498e6553afa8,b1317a69b11072be
for hash in $(echo "$pack" | tr ',' ' '); do
    test -s "$root/shaders/replace/$hash.compute.hlsl"
    ln -s "$root/shaders/replace/$hash.compute.hlsl" "$fixture/shaders/replace/"
done
check "3/$pack/unset" RAYS=compute
check "2/$pack/unset" RAYS=compute WINMAC_BVH_BRANCH=2
check "4/$pack/unset" RAYS=compute WINMAC_BVH_BRANCH=4
check 3/unset/unset RAYS=compute WINMAC_COMPUTE_PACK=0
check unset/unset/unset
check unset/0/0 RAYS=0 WINMAC_COMPUTE_PACK=1
check 3/0123456789abcdef/unset RAYS=compute WINMAC_SHADER_REPLACE=0123456789abcdef
check 3/0/unset RAYS=compute WINMAC_SHADER_REPLACE=0
check "3/$pack/unset" RAYS=compute WINMAC_COMPUTE_PACK=1
tracing=$(for source in "$root"/shaders/replace/rt/*.compute.views; do
    test -s "$source" && test -s "${source%.views}.hlsl" || exit 1
    name=${source##*/}
    printf '%s\n' "${name%%.*}"
done | sort -u | paste -sd, -)
test "$(echo "$tracing" | tr ',' '\n' | wc -l)" -eq 64
check "unset/$tracing,$pack/only" RAYS=1
check "unset/0123456789abcdef/only" RAYS=1 WINMAC_SHADER_REPLACE=0123456789abcdef
probe=f22a76fcb967ee59
hybrid=$(echo "$tracing" | tr ',' '\n' | grep -vx "$probe" | paste -sd, -)
test "$(echo "$hybrid" | tr ',' '\n' | wc -l)" -eq 63
check "3/$hybrid,$pack/1" RAYS=hybrid
plus=$(echo "$hybrid,$pack" | tr ',' '\n' | sort -u | paste -sd, -)
check "3/$plus/1" RAYS=hybrid RAYS_PLUS=1
check "2/$probe/1" RAYS=hybrid WINMAC_BVH_BRANCH=2 WINMAC_SHADER_REPLACE="$probe"
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
printf '%s/%s/%s/%s/%s\n' "$WINMAC_BVH_BUILDER" "$WINMAC_STRUCTURE_VIEWS" "$WINMAC_RAY_SKIP" "$WINMAC_AMBIENT" "$WINMAC_ALPHA_LIGHT"
STUB
check 1/1/0// RAYS=hybrid
for conflict in WINMAC_METAL_RT=only WINMAC_BVH_BUILDER=0 WINMAC_STRUCTURE_VIEWS=0; do
    if env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin RAYS=hybrid "$conflict" bash "$dir/repro-native.sh" test.exe 2>"$fixture/error"; then
        exit 1
    fi
    grep -q 'requires both BVH builders' "$fixture/error"
done
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
echo "$WINMAC_UPSCALER_MODE"
STUB
check balanced
for rays in 0 compute 1 hybrid; do
    check balanced RAYS="$rays"
    check quality RAYS="$rays" WINMAC_UPSCALER_MODE=quality
    check 62% RAYS="$rays" WINMAC_UPSCALER_MODE=62%
done
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
echo "$WINMAC_METALFX_FG/$WINMAC_METALFX_FG_CLEAN/$WINMAC_METALFX_FG_PRESERVE/$WINMAC_METALFX_FG_GUARD"
STUB
for rays in 0 compute 1 hybrid; do
    check 1/1/1/1 RAYS="$rays"
    check 1/1/1/0 RAYS="$rays" WINMAC_METALFX_FG_GUARD=0
    check 1/1/0/1 RAYS="$rays" WINMAC_METALFX_FG_PRESERVE=0
done
# Exercise the M5 launcher with a stub Wine entry point and a two-part bridge.
cp "$root/tools/macos/play-m5.sh" "$dir/"
mkdir -p "$dir/fsr4" "$fixture/target/metal-fsr4/x86_64-unix" "$fixture/target/metal-fsr4/x86_64-windows"
touch "$dir/metal-bridge.sh" "$dir/fsr4/build.sh"
so="$fixture/target/metal-fsr4/x86_64-unix/winmac_metal.so"
dll="$fixture/target/metal-fsr4/x86_64-windows/winmac_metal.dll"
echo stub > "$dll"
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
printf '%s/%s/%s/%s/%s/%s/%s\n' "${WINEDLLPATH%%:*}" "$WINMAC_SET" "$WINMAC_CONSOLE" "$WINMAC_FSR4_MODE" "$WINMAC_METALFX_FG" "$WINMAC_XMA_TUNED" "$WINMAC_SUBRENDER_WORKERS"
STUB
m5() {
    env -i HOME="$fixture" PATH=/usr/bin:/bin:/usr/sbin:/sbin "$@" "$dir/play-m5.sh" test.exe
}
base="$(cd "$fixture" && pwd)/target/metal"
defaults=m5-16gb-seriess/series-s/lite/1/1/auto
test "$(m5)" = "$base/$defaults"
echo stub > "$so"
test "$(m5)" = "$base-fsr4/$defaults"
test "$(m5 WINMAC_FSR4=0 WINMAC_METALFX_FG=0 WINMAC_XMA_TUNED=0 WINMAC_SUBRENDER_WORKERS=5)" = "$base/m5-16gb-seriess/series-s/lite/0/0/5"
touch -t 200001010000 "$so"
test "$(m5)" = "$base/$defaults"
echo 'Lighting, M5 bridge selection, render scale and frame generation defaults and overrides passed'
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
echo "$RAYS/$WINMAC_METAL_RT/$WINMAC_BVH_BUILDER/$WINMAC_STRUCTURE_VIEWS/$WINMAC_RAY_SKIP/$WINMAC_SHADER_REPLACE/${WINMAC_SHADER_REPLACE_DIR-unset}/$WINMAC_AMBIENT"
STUB
for mode in 1 compute hybrid; do
    test "$(m5 RAYS="$mode" WINMAC_METAL_RT=only WINMAC_BVH_BUILDER=keep WINMAC_STRUCTURE_VIEWS=1 WINMAC_RAY_SKIP=0 WINMAC_SHADER_REPLACE_DIR=/tmp WINMAC_SHADER_REPLACE=0123456789abcdef)" = "0/0/0/0/resolve,activate,shadow/0/unset/estimate"
done
# Fase 4 pacing & input latency defaults and MVFG 2x auto-pacing
cat >"$dir/winmac.sh" <<'STUB'
#!/bin/sh
printf '%s/%s/%s/%s/%s\n' "$WINMAC_METAL_DISPLAY_SYNC" "$WINMAC_METAL_PRESENT_DEPTH" "$WINMAC_INPUT_POLL_MS" "$WINMAC_METALFX_FG" "${WINMAC_FG_PACE_GPU-unset}"
STUB
test "$(m5)" = "1/1/4/1/unset"
test "$(m5 WINMAC_FG_MODE=mvfg2x)" = "1/1/4/0/1"
test "$(m5 WINMAC_FG_MODE=mvfg2x WINMAC_FG_PACE_GPU=0 WINMAC_METAL_PRESENT_DEPTH=2 WINMAC_INPUT_POLL_MS=8 WINMAC_METAL_DISPLAY_SYNC=0)" = "0/2/8/0/0"
echo 'Fase 4 pacing and input latency defaults passed'
