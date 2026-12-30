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
# 엔진은 소리를 틀 때마다 소리 전체를 복사한다. 같은 것을 나눠 쓰게 고친다(여러 곳에서 동시에 틀어도 된다)
grep -q 'getAudioBuffer(){return this._duplicateAudioBuffer()}' "$OUT/index.js" || { echo "소리 복사 자리를 찾지 못함"; exit 1; }
sed -i.bak 's/getAudioBuffer(){return this._duplicateAudioBuffer()}/getAudioBuffer(){return this._audioBuffer}/' "$OUT/index.js" && rm -f "$OUT/index.js.bak"
cp "$HERE"/assets/intro/*.jpg "$HERE"/assets/intro/logo.png "$OUT/"
# 음악은 게임 데이터에 넣지 않고 따로 둔다. 모든 브라우저가 트는 mp3로 바꾼다
mkdir -p "$OUT/music"
for f in "$HERE"/assets/audio/jazz_*.ogg "$HERE"/assets/audio/music_*.ogg; do
	m="$OUT/music/$(basename "$f" .ogg).mp3"
	[ "$m" -nt "$f" ] || ffmpeg -y -v error -i "$f" -c:a libmp3lame -b:a 112k "$m"
done
W=$(wc -c < "$RAW/index.wasm" | tr -d ' '); P=$(wc -c < "$RAW/index.pck" | tr -d ' ')
G=$(cd "$OUT" && ls game*.bin | sed "s/.*/'&'/" | paste -sd, -)
T=$(cat "$OUT/engine.bin" "$OUT"/game*.bin | wc -c | tr -d ' ')
V=$(cat "$OUT"/index.js "$OUT/engine.bin" "$OUT"/game*.bin "$HERE/tools/web/index.html" | cksum | cut -d' ' -f1)
sed -e "s/__VER__/$V/g" -e "s/__WASM__/$W/g" -e "s/__PCK__/$P/g" -e "s/__TOTAL__/$T/g" -e "s/'__GAME__'/$G/g" "$HERE/tools/web/index.html" > "$OUT/index.html"
# 쪽지 코드에 틀린 곳이 있으면 게임이 켜지지 않는다. 내보내기 전에 본다
if command -v node > /dev/null; then
	python3 -c "import re,sys; print(re.findall(r'<script>(.*?)</script>', open(sys.argv[1], encoding='utf8').read(), re.S)[-1])" "$OUT/index.html" > "$RAW/page.js" && node --check "$RAW/page.js" || exit 1
fi
echo "완료: $OUT 판 $V (내려받는 크기 $((T / 1048576))MB)"
