#!/bin/bash
# 플레이 영상 만들기: tools/lab/reel.sh <결과.mp4> [장면 목록]
# 게임을 30장/초로 녹화한 뒤, 검은 준비 구간(CUT)을 잘라 붙인다. 소리는 게임에서 나는 그대로다.
source "$(dirname "$0")/../ag/env.sh"; cd "$ROOT" || exit 1
OUT="${1:-/tmp/reel.mp4}"; T=/tmp/lsm-reel; mkdir -p $T; rm -f $T/raw.avi
"$GODOT" --path . --fixed-fps 30 --write-movie $T/raw.avi --rendering-method "${METHOD:-forward_plus}" --resolution "${SIZE:-1920x1080}" -s tests/visual/reel.gd -- --fresh --ui-scale="${UI:-2}" ${2:+--only=$2} > $T/log.txt 2>&1
grep -E "SCRIPT ERROR|LOG|SCENE|CUT|at: .*res" $T/log.txt | sort | uniq -c | sort -k2,3 | head -60
swiftc -O tools/lab/avi2mp4.swift -o $T/avi2mp4 2>&1 | grep error:
$T/avi2mp4 $T/raw.avi $T/log.txt "$OUT" "${BITS:-9000000}"
ls -la $T/raw.avi "$OUT"
rm -f $T/raw.avi
