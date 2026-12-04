#!/bin/bash
# Verifies a release disk image: its name, checksum, contents, signature,
# entitlements, architecture, Info.plist keys and resources.
#
# Usage: scripts/check-dmg.sh <image> [--tag vX.Y.Z]
set -euo pipefail

usage() {
    echo "usage: check-dmg.sh <image> [--tag vX.Y.Z]" >&2
    exit 2
}

image=""
tag=""
while [ $# -gt 0 ]; do
    case "$1" in
        --tag)
            [ $# -ge 2 ] && [ -n "$2" ] || usage
            tag="$2"
            shift 2
            ;;
        -*) usage ;;
        *)
            [ -z "$image" ] || usage
            image="$1"
            shift
            ;;
    esac
done
[ -n "$image" ] || usage

tmp=""
mnt=""
mounted=""

cleanup() {
    if [ -n "$mounted" ]; then
        hdiutil detach -quiet -force "$mounted" 2>/dev/null || true
    fi
    if [ -n "$tmp" ]; then
        # A volume that is still mounted lives on another device; never remove into it.
        if [ -n "$mnt" ] && [ "$(stat -f %d "$mnt")" != "$(stat -f %d "$tmp")" ]; then
            echo "check-dmg: left $tmp behind, the image is still mounted" >&2
        else
            rm -rf "$tmp"
        fi
    fi
}
trap cleanup EXIT

fail() {
    echo "check-dmg: $*" >&2
    exit 1
}

# 1. The file exists and is named XmasTime-<version>.dmg.
name_pattern='^XmasTime-([0-9]+\.[0-9]+\.[0-9]+)\.dmg$'
base="$(basename "$image")"
if [ ! -f "$image" ] || ! [[ $base =~ $name_pattern ]]; then
    fail "$image is not an XmasTime-<version>.dmg"
fi
version="${BASH_REMATCH[1]}"

# 2. The checksum file exists and matches.
dir="$(cd "$(dirname "$image")" && pwd)"
# The file must verify and must be exactly the line shasum prints for the bare
# image name, so a checksum for another file or a path never passes.
checksum_ok=""
if [ -f "$dir/$base.sha256" ] && (cd "$dir" && shasum -a 256 -c --status "$base.sha256"); then
    expected="$(cd "$dir" && shasum -a 256 "$base" || true)"
    actual="$(cat "$dir/$base.sha256" || true)"
    if [ -n "$expected" ] && [ "$actual" = "$expected" ]; then
        checksum_ok="yes"
    fi
fi
if [ -z "$checksum_ok" ]; then
    fail "checksum file missing or wrong"
fi

# 3. The tag, when given, is v<version>.
if [ -n "$tag" ] && [ "$tag" != "v$version" ]; then
    fail "tag $tag does not match version $version"
fi

# 4. The image verifies.
if ! hdiutil verify -quiet "$dir/$base"; then
    fail "the image does not verify"
fi

tmp="$(mktemp -d)"
mnt="$tmp/mnt"
mkdir "$mnt"
if ! hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$mnt" "$dir/$base"; then
    fail "the image does not mount"
fi
mounted="$mnt"

# 5. The visible entries are exactly Applications and X-mas Time.app.
entries="$(ls "$mnt")"
if [ "$entries" != "$(printf 'Applications\nX-mas Time.app')" ]; then
    fail "the image holds $(printf '%s' "${entries:-nothing}" | paste -s -d ',' - | sed 's/,/, /g')"
fi

# 6. Applications is a link to /Applications.
if [ ! -L "$mnt/Applications" ] || [ "$(readlink "$mnt/Applications")" != "/Applications" ]; then
    fail "no link to /Applications"
fi

app="$mnt/X-mas Time.app"

# 7. The signature is a valid ad-hoc signature with the hardened runtime.
signature_message="the app's signature is not a valid ad-hoc signature with the hardened runtime"
if ! codesign --verify --strict --deep "$app" 2>/dev/null; then
    fail "$signature_message"
fi
details="$(codesign -dv "$app" 2>&1 || true)"
if ! printf '%s\n' "$details" | grep -q '^Signature=adhoc$' ||
    ! printf '%s\n' "$details" | grep -E '^CodeDirectory .*flags=[^ ]*\([^)]*runtime' >/dev/null; then
    fail "$signature_message"
fi

# 8. The entitlements are the App Sandbox alone.
codesign -d --entitlements - --xml "$app" >"$tmp/entitlements.plist" 2>/dev/null || true
entitlements="$(plutil -convert json -o - "$tmp/entitlements.plist" 2>/dev/null || true)"
if [ "$entitlements" != '{"com.apple.security.app-sandbox":true}' ]; then
    fail "entitlements are not the App Sandbox alone"
fi

# 9. The executable is arm64 only.
if [ "$(lipo -archs "$app/Contents/MacOS/XmasTime" 2>/dev/null || true)" != "arm64" ]; then
    fail "the app is not arm64 only"
fi

# 10. Info.plist keys.
plist="$app/Contents/Info.plist"
check_key() {
    local key="$1" expected="$2" value
    value="$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist" 2>/dev/null || true)"
    if [ "$value" != "$expected" ]; then
        fail "Info.plist: $key is ${value:-missing}"
    fi
}
check_key CFBundleName "X-mas Time"
check_key CFBundleIdentifier "pl.winter.time.XmasTime"
check_key CFBundleShortVersionString "$version"
check_key LSMinimumSystemVersion "26.0"
check_key CFBundleIconName "AppIcon"

# 11. The resources the app needs are present.
resources="$app/Contents/Resources"
for item in Metadata.appintents Assets.car default.metallib \
    be.lproj de.lproj en.lproj es.lproj fr.lproj it.lproj nl.lproj pl.lproj pt-PT.lproj ru.lproj; do
    if [ ! -e "$resources/$item" ]; then
        fail "missing resource $item"
    fi
done

hdiutil detach -quiet "$mnt" || hdiutil detach -quiet -force "$mnt" || fail "the image does not detach"
mounted=""

echo "check-dmg: $image passed"
