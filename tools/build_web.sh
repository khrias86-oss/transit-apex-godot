#!/bin/bash
# 웹 빌드: 휴대폰 브라우저에서 바로 여는 한 폴더를 만든다.
# 사용법: tools/build_web.sh <godot 실행 파일> <결과 폴더>
set -euo pipefail
GODOT="${1:?godot 경로가 필요합니다}"; OUT="${2:?결과 폴더가 필요합니다}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
RAW="$OUT-raw"
mkdir -p "$OUT" "$RAW"
"$GODOT" --headless --path "$HERE" --export-release Web "$RAW/index.html" > "$RAW/export.log" 2>&1 || { tail -20 "$RAW/export.log"; exit 1; }
[ -s "$RAW/index.pck" ] || { tail -20 "$RAW/export.log"; exit 1; }
gzip -9 -n -c "$RAW/index.wasm" > "$OUT/engine.bin"
# 한 파일이 32MB를 넘으면 올릴 수 없는 곳이 있어 24MB씩 나눈다. 받는 쪽에서 이어 붙인다
rm -f "$OUT"/game*.bin
gzip -9 -n -c "$RAW/index.pck" | split -b 24m -d -a 1 --additional-suffix=.bin - "$OUT/game"
"$GODOT" --headless --path "$HERE" -s tools/pack_hd.gd -- "$OUT/hd.bin" | grep "정밀" || true
cp "$RAW"/index.js "$RAW"/index.audio*.js "$OUT/"
cp "$HERE/tools/web/poster.jpg" "$OUT/"
W=$(wc -c < "$RAW/index.wasm" | tr -d ' '); P=$(wc -c < "$RAW/index.pck" | tr -d ' ')
G=$(cd "$OUT" && ls game*.bin | sed "s/.*/'&'/" | paste -sd, -)
T=$(cat "$OUT/engine.bin" "$OUT"/game*.bin | wc -c | tr -d ' ')
sed -e "s/__WASM__/$W/g" -e "s/__PCK__/$P/g" -e "s/__TOTAL__/$T/g" -e "s/'__GAME__'/$G/g" "$HERE/tools/web/index.html" > "$OUT/index.html"
echo "완료: $OUT (내려받는 크기 $((T / 1048576))MB)"
