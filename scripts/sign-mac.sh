#!/bin/bash
# Signs the Mac apps as iComm and has Apple check ("notarise") them. Run on iComm's own Mac.
#
# Before the first run:
#   1. A "Developer ID Application" certificate in this Mac's keychain (Xcode makes it).
#   2. Apple's checking service set up once, under the name icomm-notary:
#        xcrun notarytool store-credentials icomm-notary --apple-id EMAIL --team-id TEAM
#      It asks for an app-specific password and keeps it in the keychain. It is never in this file.
#
# Usage: sign-mac.sh [folder with the iCommDesk-mac-*-unsigned downloads] [output folder]
set -euo pipefail
from="${1:-$HOME/Downloads}"
out="${2:-$HOME/Documents/iComm-Backups/iCommDesk-mac-signed}"
work=$(mktemp -d)
mounted=""
trap '[ -n "$mounted" ] && hdiutil detach "$mounted" -quiet || true; rm -rf "$work"' EXIT
stop() { echo; echo "STOPPED: $1"; exit 1; }

ids=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | sort -u)
[ -n "$ids" ] || stop "there is no Developer ID Application certificate on this Mac yet."
id=$(echo "$ids" | grep -i icomm | head -1 || true)
[ -n "$id" ] || stop "the Developer ID certificate here is not iComm's: $ids"
echo "Signing as: $id"
xcrun notarytool history --keychain-profile icomm-notary >/dev/null 2>&1 || stop "Apple's checking service is not set up (icomm-notary)."

# Without this macOS asks for the password again for every one of the ~200 files signed.
# It lets Apple's own tools (and nothing else) use the signing key. macOS asks for the password itself.
keychain="$HOME/Library/Keychains/login.keychain-db"
echo; echo "Type your Mac login password and press Return. Nothing shows as you type."
until security set-key-partition-list -S apple-tool:,apple: -s "$keychain" >/dev/null; do
  tries=$((${tries:-0} + 1))
  [ "$tries" -lt 3 ] || stop "the Mac login password was not accepted."
  echo "That did not work. Try again."
done
echo "Password accepted. If a box still appears, type the same password and click Always Allow."

cat > "$work/app.entitlements" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.cs.allow-jit</key><true/>
<key>com.apple.security.device.audio-input</key><true/>
<key>com.apple.security.network.client</key><true/>
</dict></plist>
P

sign() { codesign --force --options runtime --timestamp --sign "$id" "$@"; }

# Only the final builds, known by their fingerprints, so that an older download is never signed.
mkdir -p "$work/in" "$out"
get() {
  local arch=$1 want=$2 link=$3 z found=""
  while IFS= read -r -d '' z; do
    if [ "$(shasum -a 256 "$z" | cut -d' ' -f1)" = "$want" ]; then found=$z; break; fi
  done < <(find "$from" -maxdepth 1 -name "iCommDesk-mac-$arch-unsigned*.zip" -print0)
  [ -n "$found" ] || stop "the final $arch build is not in $from. Download it here: $link"
  echo "Using: $(basename "$found")"
  unzip -oq "$found" "iCommDesk-$arch.dmg" "iCommDesk-Tech-$arch.dmg" -d "$work/in"
}
runs=https://github.com/iCommSolutions/icomm-desk/actions/runs
get aarch64 9dde252960c58940f47ed5400386fc57dbbd9a281781f492f4ba0b35fdd5a41c "$runs/52398343737/artifacts/18093613508"
get x86_64 5b561cc0607784abf1495d2dbb2326716de416b6489c1a763cf3b1ff2c5850a7 "$runs/52390312137/artifacts/18091309877"

for dmg in "$work"/in/*.dmg; do
  file=$(basename "$dmg"); name=${file%-*}
  echo; echo "== $file"
  mounted="$work/mnt"; mkdir -p "$mounted"
  hdiutil attach "$dmg" -nobrowse -readonly -quiet -mountpoint "$mounted"
  stage="$work/stage-$file"; mkdir -p "$stage"
  ditto "$mounted/$name.app" "$stage/$name.app"
  hdiutil detach "$mounted" -quiet; mounted=""
  app="$stage/$name.app"

  # From the inside out: libraries, then frameworks, then the background program, then the app.
  find "$app/Contents/Frameworks" -type f -print0 | while IFS= read -r -d '' code; do
    if file -b "$code" | grep -q Mach-O; then sign "$code"; fi
  done
  find "$app/Contents/Frameworks" -depth -type d -name '*.framework' -print0 | while IFS= read -r -d '' fw; do sign "$fw"; done
  [ -f "$app/Contents/MacOS/service" ] && sign "$app/Contents/MacOS/service"
  sign --entitlements "$work/app.entitlements" "$app"
  codesign --verify --deep --strict "$app"

  ln -s /Applications "$stage/Applications"
  done_="$work/$file.done.dmg"
  hdiutil create -volname "$name" -srcfolder "$stage" -ov -format UDZO -quiet "$done_"
  codesign --force --timestamp --sign "$id" "$done_"
  echo "Sent to Apple to check. This usually takes a few minutes."
  xcrun notarytool submit "$done_" --keychain-profile icomm-notary --wait | tee "$work/notary.txt"
  if ! grep -q "status: Accepted" "$work/notary.txt"; then
    sub=$(sed -n 's/^ *id: //p' "$work/notary.txt" | head -1)
    [ -n "$sub" ] && xcrun notarytool log "$sub" --keychain-profile icomm-notary "$out/apple-said-no-$name.json" || true
    stop "Apple did not accept $file. Its reasons are in $out."
  fi
  xcrun stapler staple -q "$done_"
  spctl --assess --type open --context context:primary-signature -v "$done_"
  mv -f "$done_" "$out/$file"
done
(cd "$out" && shasum -a 256 *.dmg | tee SHA256SUMS.txt)
echo; echo "FINISHED. The signed apps are in $out"
