#!/bin/bash
# 모형을 스튜디오 조명에서 찍는다. studio.sh <이름> "모형1,모형2" [보기: side,front,back,top,close,far] [lod] [night] [rails 0|1]
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
mkdir -p builds/shots
"$GODOT" --path . --fixed-fps 30 --rendering-method mobile --audio-driver Dummy --resolution 1376x1032 -s tests/visual/model_studio.gd -- \
  --models="$2" --out="$ROOT/builds/shots/$1" --views="${3:-side,front,back}" --lod="${4:-0}" $([ "$5" = night ] && echo --night) --rails="${6:-0}" --gap="${GAP:-1.5}" 2>&1 | grep -E "SCRIPT ERROR|Parse|LOG|res://" | sort -u | head -30
ls builds/shots | grep "^$1"
