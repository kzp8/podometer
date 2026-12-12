#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

echo "=== Compilando AuraSteps (iOS 26 Liquid Glass + ARM64) ==="
rm -rf build AuraSteps.ipa
mkdir -p build/Payload/AuraSteps.app build/actool
SDK_PATH=$(xcrun --sdk iphoneos --show-sdk-path)

xcrun -sdk iphoneos swiftc \
  -target arm64-apple-ios16.0 \
  -sdk "$SDK_PATH" \
  -O \
  -framework UIKit \
  -framework SwiftUI \
  -framework Foundation \
  -framework Combine \
  -framework CoreMotion \
  -framework HealthKit \
  -framework AVFoundation \
  -framework AVKit \
  -framework Charts \
  -framework PhotosUI \
  -framework Security \
  -framework UserNotifications \
  -parse-as-library \
  AuraSteps/*.swift \
  -o build/Payload/AuraSteps.app/AuraSteps

xcrun actool "$PWD/AppIcon.icon" --compile "$PWD/build/actool" --app-icon AppIcon \
  --enable-on-demand-resources NO --output-partial-info-plist "$PWD/build/actool/partial.plist" \
  --platform iphoneos --minimum-deployment-target 16.0 --target-device iphone --target-device ipad

python3 - <<'PY'
import plistlib
with open("AuraSteps/Info.plist", "rb") as f:
    pl = plistlib.load(f)
pl["CFBundleDisplayName"] = "AuraSteps"
pl["CFBundleExecutable"] = "AuraSteps"
pl["CFBundleIdentifier"] = "com.aurasteps.app"
pl["CFBundleName"] = "AuraSteps"
pl["CFBundlePackageType"] = "APPL"
pl["MinimumOSVersion"] = "16.0"
pl["CFBundleSupportedPlatforms"] = ["iPhoneOS"]
pl["UIDeviceFamily"] = [1, 2]
pl["ITSAppUsesNonExemptEncryption"] = False
with open("build/actool/partial.plist", "rb") as pf:
    ppl = plistlib.load(pf)
for k, v in ppl.items():
    pl[k] = v
with open("build/Payload/AuraSteps.app/Info.plist", "wb") as out:
    plistlib.dump(pl, out)
PY
plutil -lint build/Payload/AuraSteps.app/Info.plist
cp -f AppIcons/* build/Payload/AuraSteps.app/
cp -f build/actool/Assets.car build/Payload/AuraSteps.app/Assets.car
codesign -f -s - --entitlements Entitlements.plist build/Payload/AuraSteps.app

(cd build && zip -qr ../AuraSteps.ipa Payload)
ls -lh AuraSteps.ipa
