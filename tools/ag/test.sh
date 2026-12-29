#!/bin/bash
# 가져오기 + 단위 시험 전체. 실패가 있으면 0이 아닌 값으로 끝난다.
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
LOG="$(mktemp)"
"$GODOT" --headless --path . --import --quit >"$LOG" 2>&1
grep -E "SCRIPT ERROR|Parse Error" "$LOG" | sort -u | head -20
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit >"$LOG" 2>&1
CODE=$?
grep -E "^(Tests|Passing|Failing|Asserts)|SCRIPT ERROR|\[Failed\]" "$LOG" | sort | uniq -c | head -40
exit $CODE
