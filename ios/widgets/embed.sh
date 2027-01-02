#!/bin/bash
# Builds the widget extension into <app>/PlugIns. Usage: embed.sh <app dir> <web dir>
set -euo pipefail
cd "$(dirname "$0")"
python3 -m pip install -q --break-system-packages pillow
python3 prep.py "$2" res
brew install -q xcodegen
xcodegen -q
xcodebuild -project W.xcodeproj -target YGOWidgets -configuration Release -sdk iphoneos build CODE_SIGNING_ALLOWED=NO > log 2>&1 || { grep -E "error:" log | sort -u | head -8 | sed 's/^/::error::/'; exit 1; }
mkdir -p "$1/PlugIns"
cp -R build/Release-iphoneos/YGOWidgets.appex "$1/PlugIns/"
codesign -f -s - --entitlements ent.plist "$1/PlugIns/YGOWidgets.appex"
