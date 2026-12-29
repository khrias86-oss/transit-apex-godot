#!/bin/bash
# 카드 없이 Antigravity와 의논한다. 파일을 바꾸지 않는다. talk.sh "할 말" [대화ID] [모델]
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
mkdir -p builds/ag; OUT="builds/ag/talk-$(date +%H%M%S).json"
agy -p "$1" --settings "$ROOT/tools/ag/settings.json" --mode plan --output-format json --print-timeout "${LIMIT:-10m}" ${3:+--model "$3"} ${2:+--conversation "$2"} >"$OUT" 2>"$OUT.err" </dev/null
/usr/bin/plutil -extract conversation_id raw -o - "$OUT"; /usr/bin/plutil -extract response raw -o - "$OUT"
/usr/bin/plutil -extract denied_actions json -o - "$OUT" 2>/dev/null
