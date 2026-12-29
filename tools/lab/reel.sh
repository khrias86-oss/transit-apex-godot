#!/bin/bash
# 플레이 영상 만들기: tools/lab/reel.sh <결과.mp4> [장면 목록]
# 게임을 30장/초로 녹화한 뒤, 검은 준비 구간(CUT)을 잘라 붙인다. 소리는 게임에서 나는 그대로다.
source "$(dirname "$0")/../ag/env.sh"; cd "$ROOT" || exit 1
SIZE="${SIZE:-1920x1080}"
OUT="${1:-/tmp/reel.mp4}"; T=/tmp/lsm-reel; mkdir -p $T; rm -f $T/raw.avi
# 녹화 크기는 창 크기가 아니라 프로젝트 설정을 따른다. 녹화하는 동안만 덮어쓴다
trap 'rm -f override.cfg' EXIT
printf '[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n' "${SIZE%x*}" "${SIZE#*x}" > override.cfg
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --path . --fixed-fps 30 --write-movie $T/raw.avi --rendering-method "${METHOD:-forward_plus}" --resolution "$SIZE" -s tests/visual/reel.gd -- --fresh --ui-scale="${UI:-2}" ${2:+--only=$2} > $T/log.txt 2>&1
grep -E "SCRIPT ERROR|LOG|SCENE|CUT|at: .*res" $T/log.txt | sort | uniq -c | sort -k2,3 | head -60
swiftc -O tools/lab/avi2mp4.swift -o $T/avi2mp4 2>&1 | grep error:
$T/avi2mp4 $T/raw.avi $T/log.txt "$OUT" "${BITS:-5500000}"
ls -la $T/raw.avi "$OUT"
rm -f $T/raw.avi
