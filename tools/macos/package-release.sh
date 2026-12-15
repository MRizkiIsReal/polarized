#!/bin/bash
# Build only committed sources and the launcher. Never copy a local game or Wine prefix.
set -euo pipefail
cd "$(dirname "$0")/../.."
tag=${1:?Usage: tools/macos/package-release.sh vMAJOR.MINOR.PATCH}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid release tag: $tag" >&2; exit 1; }

out="$PWD/target/release-assets"
mkdir -p "$out"
work=$(mktemp -d "$PWD/target/package.XXXXXX")
trap 'rm -rf "$work"' EXIT
git archive --format=tar --prefix=Polarized/ HEAD | tar -xf - -C "$work"
cd "$work/Polarized"
version=$(awk -F'"' '/^version = "/ {print $2; exit}' Cargo.toml)
[[ $tag == "v$version" ]] || { echo "Expected tag v$version, got $tag" >&2; exit 1; }

# The personal icon (target/Polarized.icns, not in git) ships in the release app when present.
[ -f "$OLDPWD/target/Polarized.icns" ] && mkdir -p target && cp "$OLDPWD/target/Polarized.icns" target/
bash "./Build Launcher.command"
mv target "$work/build"
[[ $(plutil -extract CFBundleShortVersionString raw Polarized.app/Contents/Info.plist) == "$version" ]]
lipo Polarized.app/Contents/MacOS/WinMac -verify_arch arm64
cd "$work"
zip="Polarized-$tag-macOS-arm64.zip"
ditto -c -k --norsrc --noextattr --noqtn --keepParent Polarized "$zip"
ditto -x -k "$zip" unpacked
(
    cd unpacked/Polarized
    codesign --verify --strict Polarized.app
    test -x setup.sh && test -x tools/macos/repro-native.sh || exit 1
    test -f 'START HERE.txt'
    test -f .cargo/config.toml
    test ! -e target
    test ! -e winmac.toml
    test ! -e bench-logs
    test ! -e .git
    tools/macos/tests/picture-viewport.sh
    tools/macos/tests/ambient-defaults.sh
    swiftc -module-cache-path "$work/build/launcher-cache" tools/macos/launcher/Launch.swift \
        tools/macos/tests/Launcher.swift -o "$work/test-launcher"
    "$work/test-launcher"
    # Two files named Maintenance.swift cannot share one swiftc invocation.
    cp tools/macos/tests/Maintenance.swift "$work/MaintenanceTests.swift"
    swiftc -module-cache-path "$work/build/launcher-cache" tools/macos/launcher/Maintenance.swift \
        "$work/MaintenanceTests.swift" -o "$work/test-maintenance"
    "$work/test-maintenance"
)
shasum -a 256 "$zip" > "$zip.sha256"
mv "$zip" "$zip.sha256" "$out/"
echo "Verified $out/$zip"
