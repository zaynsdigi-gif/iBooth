#!/bin/bash
set -euo pipefail

PLIST="ios/App/App/Info.plist"
DERIVED_DATA="builds/DerivedData"
LOG_FILE="builds/xcodebuild.log"

if [[ ! -f "$PLIST" ]]; then
  echo "Missing $PLIST. Create the iOS project first." >&2
  exit 1
fi

mkdir -p builds

set_plist_string() {
  local key="$1"
  local value="$2"
  if /usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Set :$key \"$value\"" "$PLIST"
  else
    /usr/libexec/PlistBuddy -c "Add :$key string \"$value\"" "$PLIST"
  fi
}

set_plist_string NSCameraUsageDescription "iBooth uses the camera to take photobooth pictures."
set_plist_string NSPhotoLibraryUsageDescription "iBooth lets you choose reference photos and designs from your photo library."
set_plist_string NSPhotoLibraryAddUsageDescription "iBooth can save finished photobooth pictures to your photo library when you choose to do so."

xcodebuild \
  -project ios/App/App.xcodeproj \
  -scheme App \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  build 2>&1 | tee "$LOG_FILE"

APP_PATH="$DERIVED_DATA/Build/Products/Release-iphoneos/App.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Xcode did not produce $APP_PATH." >&2
  exit 1
fi

rm -rf builds/Payload
mkdir -p builds/Payload
cp -R "$APP_PATH" builds/Payload/App.app
(cd builds && ditto -c -k --sequesterRsrc --keepParent Payload iBooth-unsigned.ipa)
unzip -t builds/iBooth-unsigned.ipa
echo "Created builds/iBooth-unsigned.ipa"