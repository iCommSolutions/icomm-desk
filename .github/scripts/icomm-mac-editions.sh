#!/usr/bin/env bash
# Turns the built RustDesk.app into iCommDesk.app and iCommDesk-Tech.app, each in a disk image.
# Usage: icomm-mac-editions.sh <built app> <output folder> <arch>
# The signature put on here is a local one ("-"), only so that the apps can start for testing.
set -euo pipefail
built=$1 out=$2 arch=$3
here=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$out"

for name in iCommDesk iCommDesk-Tech; do
  app="$out/$name.app"
  lower=$(echo "$name" | tr '[:upper:]' '[:lower:]')
  plist="$app/Contents/Info.plist"
  rm -rf "$app"
  ditto "$built" "$app"
  mv "$app/Contents/MacOS/RustDesk" "$app/Contents/MacOS/$name"
  plutil -replace CFBundleExecutable -string "$name" "$plist"
  plutil -replace CFBundleName -string "$name" "$plist"
  plutil -replace CFBundleDisplayName -string "$name" "$plist"
  plutil -replace CFBundleIdentifier -string "uk.co.icommsolutions.$lower" "$plist"
  plutil -replace CFBundleURLTypes.0.CFBundleURLName -string "uk.co.icommsolutions.$lower" "$plist"
  plutil -replace CFBundleURLTypes.0.CFBundleURLSchemes.0 -string "$lower" "$plist"
  plutil -replace NSHumanReadableCopyright -string "Copyright © 2026 Purslane Tech Pte. Ltd. Changes © 2026 iComm Solutions. AGPL-3.0." "$plist"
  cp "$here/LICENCE" "$app/Contents/Resources/LICENCE.txt"
  bash "$here/.github/scripts/sign-macos-app.sh" "$app" - "$here/flutter/macos/Runner/Release.entitlements"

  stage=$(mktemp -d)
  ditto "$app" "$stage/$name.app"
  ln -s /Applications "$stage/Applications"
  for try in 1 2 3 4 5; do
    hdiutil create -volname "$name" -srcfolder "$stage" -ov -format UDZO "$out/$name-$arch.dmg" && break
    [ "$try" = 5 ] && exit 1
    sleep 5
  done
done
ls -l "$out"
