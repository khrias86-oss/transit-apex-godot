#!/bin/bash
# 총괄(Claude)이 Antigravity에 카드를 맡긴다. run.sh <카드ID> [모델] [추가 지시]
# 카드: docs/plan/cards/<ID>.md, 작업 폴더: ../ag-work/<ID>, 브랜치: ag-<ID>, 결과: builds/ag/<ID>.json
source "$(dirname "$0")/env.sh"
# CONV=대화ID 를 주면 지난 대화를 이어 고칠 점을 전한다.
ID="$1"; MODEL="$2"; EXTRA="$3"
WT="$ROOT/../ag-work/$ID"; OUT="$ROOT/builds/ag"; mkdir -p "$OUT" "$ROOT/../ag-work"
cd "$ROOT" || exit 1
[ -f "docs/plan/cards/$ID.md" ] || { echo "카드가 없다: $ID"; exit 2; }
# 앞 카드들이 모인 ag-next가 있으면 거기서 시작한다
BASE="$(git rev-parse -q --verify refs/heads/ag-next || git rev-parse HEAD)"
if [ -d "$WT" ]; then [ "$(git -C "$WT" branch --show-current)" = "ag-$ID" ] || git -C "$WT" switch "ag-$ID" 2>/dev/null || git -C "$WT" switch -c "ag-$ID" "$BASE"; else git worktree add -B "ag-$ID" "$WT" "$BASE"; fi || exit 3
cd "$WT" || exit 1
RULE="셸 명령은 tools/ag/settings.json의 allow에 있는 것만 쓴다. 파일 읽기와 수정은 전용 도구로 한다. python, awk, curl은 쓸 수 없다. tools/ag/env.sh가 git과 Godot 경로를 이미 맞춰 두었다."
ask() { agy -p "$1" --settings "$ROOT/tools/ag/settings.json" --mode accept-edits --output-format json --print-timeout "${LIMIT:-40m}" ${MODEL:+--model "$MODEL"} ${2:+--conversation "$2"} >"$OUT/$ID.json" 2>>"$OUT/$ID.err" </dev/null; }
field() { /usr/bin/plutil -extract "$1" raw -o - "$OUT/$ID.json" 2>/dev/null; }
: >"$OUT/$ID.err"
ask "AGENTS.md, docs/plan/CO-DEV.md, docs/plan/cards/$ID.md를 읽고 카드를 수행하라. 계획 승인은 총괄이 이미 했으니 바로 구현한다. 카드의 '고칠 파일'과 docs/team/inbox 밖은 바꾸지 않는다. 끝나면 docs/team/README.md 형식으로 inbox에 보고를 쓴다. $RULE tools/ag/test.sh가 통과한 뒤 git add와 commit까지만 하고 push하지 않는다. 끝나면 한 일, 못 한 일, 확인 못 한 일을 보고한다. $EXTRA" "$CONV"
# 막힌 명령 때문에 답 없이 끝나면 같은 대화를 이어 다시 시킨다
for TRY in 1 2 3 4 5 6; do
  CID="$(field conversation_id)"
  if [ -n "$CID" ] && field denied_actions.0.action >/dev/null; then
    echo "[$TRY] 막힌 행동이 있어 이어서 지시: $CID"
    ask "방금 명령은 허용 목록에 없어 거절됐다. $RULE 허용된 방법으로 카드를 끝까지 이어서 수행하라." "$CID"
  else break; fi
done
echo "대화 $(field conversation_id) 상태 $(field status)"; field response
git log --oneline "$BASE..HEAD"; git status --short | head
