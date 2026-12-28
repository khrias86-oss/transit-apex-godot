#!/bin/bash
# iPhone용 Xcode 프로젝트를 만들고 빌드한다. macOS에서 실행한다.
set -euo pipefail
VERSION="4.7.2"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CACHE="$HOME/.transit-apex"
GODOT="$CACHE/Godot.app/Contents/MacOS/Godot"
TPL="$HOME/Library/Application Support/Godot/export_templates/$VERSION.stable"
BASE="https://github.com/godotengine/godot/releases/download/$VERSION-stable"
: "${TEAM_ID:?TEAM_ID=팀ID 를 앞에 붙여 실행하세요}"

xcodebuild -version >/dev/null 2>&1 || { echo "먼저 'sudo xcodebuild -license accept' 를 실행하세요."; exit 1; }
mkdir -p "$CACHE"
if [ ! -x "$GODOT" ]; then
  curl -fL -o "$CACHE/godot.zip" "$BASE/Godot_v$VERSION-stable_macos.universal.zip"
  unzip -qo "$CACHE/godot.zip" -d "$CACHE" && rm "$CACHE/godot.zip"
fi
if [ ! -f "$TPL/ios.zip" ]; then
  mkdir -p "$TPL"
  curl -fL -o "$CACHE/tpl.tpz" "$BASE/Godot_v$VERSION-stable_export_templates.tpz"
  unzip -qjo "$CACHE/tpl.tpz" templates/ios.zip templates/version.txt -d "$TPL" && rm "$CACHE/tpl.tpz"
fi

# 팀 ID는 임시 사본에만 넣는다
WORK="$(mktemp -d)/project"
mkdir -p "$WORK" "$ROOT/builds/ios"
(cd "$ROOT" && git ls-files -z | xargs -0 tar cf - ) | tar xf - -C "$WORK"
sed -i '' "s/application\/app_store_team_id=\"\"/application\/app_store_team_id=\"$TEAM_ID\"/" "$WORK/export_presets.cfg"
"$GODOT" --headless --path "$WORK" --import --quit
"$GODOT" --headless --path "$WORK" --export-release "iOS" "$ROOT/builds/ios/TransitApex.xcodeproj"

xcodebuild -project "$ROOT/builds/ios/TransitApex.xcodeproj" -scheme TransitApex -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$ROOT/builds/ios/dd" \
  -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic build
APP="$(find "$ROOT/builds/ios/dd/Build/Products" -name '*.app' -maxdepth 2 | head -1)"
echo "빌드 완료: $APP"
if [ "${1:-}" = "install" ]; then
  DEVICE="$(xcrun devicectl list devices --json-output - 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin)["result"]["devices"]; print(next((x["identifier"] for x in d if x["hardwareProperties"].get("platform")=="iOS"), ""))')"
  [ -n "$DEVICE" ] || { echo "연결된 iPhone을 찾지 못했습니다."; exit 1; }
  xcrun devicectl device install app --device "$DEVICE" "$APP"
fi
