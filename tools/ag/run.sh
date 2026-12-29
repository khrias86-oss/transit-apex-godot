#!/bin/bash
# 총괄(Claude)이 Antigravity에 카드를 맡긴다. run.sh <카드ID> [모델] [추가 지시]
# 카드: docs/plan/cards/<ID>.md, 작업 폴더: ../transit-apex-ag, 브랜치: ag-<ID>, 결과: builds/ag/<ID>.json
source "$(dirname "$0")/env.sh"
ID="$1"; MODEL="$2"; EXTRA="$3"
WT="$ROOT/../transit-apex-ag"; OUT="$ROOT/builds/ag"; mkdir -p "$OUT"
cd "$ROOT" || exit 1
[ -f "docs/plan/cards/$ID.md" ] || { echo "카드가 없다: $ID"; exit 2; }
if [ -d "$WT" ]; then git -C "$WT" switch "ag-$ID" 2>/dev/null || git -C "$WT" switch -c "ag-$ID" "$(git rev-parse HEAD)"; else git worktree add -B "ag-$ID" "$WT" HEAD; fi || exit 3
cd "$WT" || exit 1
agy -p "AGENTS.md, docs/plan/CO-DEV.md, docs/plan/cards/$ID.md를 읽고 카드를 수행하라. 카드의 '고칠 파일' 밖은 바꾸지 않는다. tools/ag/test.sh가 통과한 뒤 git add와 commit까지만 하고 push하지 않는다. 끝나면 한 일, 못 한 일, 확인 못 한 일을 보고한다. $EXTRA" \
  --settings "$ROOT/tools/ag/settings.json" --mode accept-edits --output-format json --print-timeout "${LIMIT:-40m}" ${MODEL:+--model "$MODEL"} >"$OUT/$ID.json" 2>"$OUT/$ID.err" </dev/null
echo "종료 코드 $?"; git log --oneline "$(git -C "$ROOT" rev-parse HEAD)..HEAD"; git status --short | head
