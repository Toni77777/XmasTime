#!/bin/bash
# Builds the Release app and packages it into a checked disk image in dist/.
#
# Usage: scripts/make-dmg.sh [--tag vX.Y.Z]
set -euo pipefail

usage() {
    echo "usage: make-dmg.sh [--tag vX.Y.Z]" >&2
    exit 2
}

tag=""
while [ $# -gt 0 ]; do
    case "$1" in
        --tag)
            [ $# -ge 2 ] && [ -n "$2" ] || usage
            tag="$2"
            shift 2
            ;;
        *) usage ;;
    esac
done

cd "$(dirname "$0")/.."

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The shipped app is sandboxed and carries no other entitlement. Ad-hoc signing
# would otherwise inject get-task-allow, which lets a debugger attach.
/usr/libexec/PlistBuddy -c "Add :com.apple.security.app-sandbox bool true" "$tmp/XmasTime.entitlements" >/dev/null

xcodegen generate
xcodebuild build -quiet \
    -project XmasTime.xcodeproj \
    -scheme XmasTime \
    -configuration Release \
    -destination 'platform=macOS,arch=arm64' \
    -derivedDataPath "$tmp/derived" \
    CODE_SIGN_ENTITLEMENTS="$tmp/XmasTime.entitlements" \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

built="$tmp/derived/Build/Products/Release/XmasTime.app"
version="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$built/Contents/Info.plist")"

# The image shows the app under its display name; the build product keeps its own.
mkdir "$tmp/stage"
ditto "$built" "$tmp/stage/X-mas Time.app"
ln -s /Applications "$tmp/stage/Applications"

mkdir -p dist
name="XmasTime-$version.dmg"
rm -f "dist/$name" "dist/$name.sha256"

# "Resource busy" is a known transient failure on hosted runners, so retry.
created=""
attempt=1
while [ "$attempt" -le 3 ]; do
    if hdiutil create -quiet -volname "X-mas Time" -srcfolder "$tmp/stage" -fs HFS+ -format UDZO -ov "dist/$name"; then
        created="yes"
        break
    fi
    echo "make-dmg: hdiutil create attempt $attempt failed" >&2
    if [ "$attempt" -lt 3 ]; then
        sleep 5
    fi
    attempt=$((attempt + 1))
done
if [ -z "$created" ]; then
    echo "make-dmg: hdiutil create failed three times" >&2
    exit 1
fi

# Written from inside dist so the file names the bare image name.
(cd dist && shasum -a 256 "$name" >"$name.sha256")

scripts/check-dmg.sh "dist/$name" ${tag:+--tag "$tag"}

echo "dist/$name"
