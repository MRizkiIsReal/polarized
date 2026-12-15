#!/bin/sh
# Exercise the launcher's signature checks without running Wine or Cargo.
set -eu
root="$(cd "$(dirname "$0")/../../.." && pwd)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/winmac-signing.XXXXXX")"
trap 'rm -rf "$fixture"' EXIT
prefix="$fixture/target/wine-cx"
loader="$prefix/lib/wine/x86_64-unix"
mkdir -p "$fixture/tools/macos" "$fixture/bin" "$prefix/bin" "$loader" \
    "$prefix/lib/external/D3DMetal.framework"

# Keep the fixture's Cargo shim ahead of the system tools.
sed '/^export PATH=.*rustup\/bin:/d' "$root/tools/macos/winmac.sh" > "$fixture/tools/macos/winmac.sh"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "${WINMAC_MSC_LIB:-}"' > "$prefix/bin/wine"
touch "$loader/wine" "$loader/wine-preloader"
cat > "$fixture/bin/cargo" <<'CARGO'
#!/bin/sh
if [ "$1" = metadata ]; then
    printf '%s\n' '{"target_directory":"target"}'
fi
CARGO
cat > "$fixture/bin/codesign" <<'CODESIGN'
#!/bin/sh
case "$1" in
    --verify) test -f "$2.signed" ;;
    -f) touch "$4.signed"; printf '%s\n' "$4" >> "$SIGNING_LOG" ;;
    *) exit 1 ;;
esac
CODESIGN
chmod +x "$prefix/bin/wine" "$fixture/bin/cargo" "$fixture/bin/codesign"

launch() {
    WINE="${1:-$prefix/bin/wine}" PATH="$fixture/bin:/usr/bin:/bin" \
        WINMAC_GPU=metal WINMAC_SET= SIGNING_LOG="$fixture/signing.log" \
        sh "$fixture/tools/macos/winmac.sh" --version
}

unset WINMAC_MSC_LIB
msc=lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib
test "$(launch)" = "$prefix/bin/../$msc"
test -f "$loader/wine-preloader.signed"
cp "$fixture/signing.log" "$fixture/first-launch.log"
test "$(WINMAC_MSC_LIB=/custom launch)" = /custom
cmp "$fixture/first-launch.log" "$fixture/signing.log"
mv "$prefix" "$fixture/other wine"
test "$(launch "$fixture/other wine/bin/wine")" = "$fixture/other wine/bin/../$msc"
printf '%s\n' 'Wine signing: preloader signed once'
