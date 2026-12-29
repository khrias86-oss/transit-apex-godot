#!/bin/bash
# 실제 GPU로 화면을 찍는다. shot.sh <이름> [가로x세로] [배율] [장면 목록] [렌더러: mobile|gl_compatibility|forward_plus] [스크립트]
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
mkdir -p builds/shots
"$GODOT" --path . --fixed-fps 30 --rendering-method "${5:-mobile}" $([ "$5" = gl_compatibility ] && echo --rendering-driver opengl3) --audio-driver Dummy --resolution "${2:-1376x1032}" \
  -s "${6:-tests/visual/ui_walk.gd}" -- --fresh --ui-scale="${3:-1}" --out="$ROOT/builds/shots/$1" ${4:+--only=$4} 2>&1 | grep -E "ERROR|LOG" | sort | uniq -c | head -30
ls builds/shots | grep "^$1"
