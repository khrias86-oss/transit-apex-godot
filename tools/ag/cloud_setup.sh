#!/bin/bash
# Antigravity 웹 클라우드 환경 준비: 프로젝트와 같은 Godot 4.7.2를 공식 배포처에서 받아 체크섬을 확인하고 설치한다.
set -euo pipefail
V=4.7.2-stable; F="Godot_v${V}_linux.x86_64"; B="https://github.com/godotengine/godot/releases/download/$V"
DEST="$HOME/.local/bin"; mkdir -p "$DEST"
if [ -x "$DEST/godot" ] && "$DEST/godot" --version | grep -q '^4\.7\.2'; then echo "Godot 준비됨"; exit 0; fi
T="$(mktemp -d)"; cd "$T"
curl -fsSLO "$B/$F.zip"; curl -fsSLO "$B/SHA512-SUMS.txt"
grep " $F.zip\$" SHA512-SUMS.txt | sha512sum -c -
unzip -q "$F.zip"; install -m 755 "$F" "$DEST/godot"
"$DEST/godot" --version
