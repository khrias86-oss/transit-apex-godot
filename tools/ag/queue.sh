#!/bin/bash
# 카드 줄 세우기: 저장소의 docs/plan/cards/QUEUE를 읽어 동시에 정한 장수(ag-work/SLOTS)까지 맡긴다.
# 끝난 카드는 가지(ag-<ID>)를 올리고, 한도가 차서 끊긴 카드는 한도가 풀리는 시각에 같은 대화를 이어 다시 시작한다.
# 멈추기: touch ~/claude/ag-work/STOP
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
W="$ROOT/../ag-work"; ST="$W/started"; OUT="$ROOT/builds/ag"; mkdir -p "$W/conv"; touch "$ST"; rm -f "$W/STOP"
BR="$(git branch --show-current)"
say() { echo "$(date +%H:%M) $*"; }
busy() { pgrep -f "^bash tools/ag/run.sh $1 " >/dev/null; }
push() { git -C "$W/$1" -c credential.helper= -c credential.helper="!$HOME/local_bin/gh auth git-credential" push -q origin "HEAD:refs/heads/ag-$1" 2>/dev/null; }
forget() { grep -vx "$1" "$ST" > "$ST.n"; mv "$ST.n" "$ST"; }

# 끝난 카드를 ag-next에 모은다. 합친 뒤 시험에 붙을 때만 남기고, 떨어지거나 부딪치면 되돌리고 적어 둔다. main과 개발 가지는 건드리지 않는다
N="$W/next"; DONE="$W/gathered"; touch "$DONE"
[ -d "$N" ] || git worktree add -B ag-next "$N" HEAD >/dev/null 2>&1
gather() {
  grep -qx "$1" "$DONE" && return
  [ -n "$(git -C "$W/$1" status --porcelain --untracked-files=no 2>/dev/null)" ] && return
  git -C "$N" merge-base --is-ancestor "ag-$1" HEAD && return
  echo "$1" >> "$DONE"
  # 모형 파일과 보고만 바꾼 카드는 새로 늘린 쪽을 고른다
  side=""; git -C "$N" diff --name-only "HEAD...ag-$1" | grep -qv "^scripts/models/\|^docs/" || side="-X theirs"
  if ! git -C "$N" merge -q --no-ff --no-commit $side "ag-$1" >/dev/null 2>&1; then git -C "$N" merge --abort 2>/dev/null; say "$1 합치지 못함(부딪침)"; return; fi
  if (cd "$N" && bash tools/ag/test.sh > "/tmp/ag-next-$1.log" 2>&1) && ! grep -q "SCRIPT ERROR\|Parse Error" "/tmp/ag-next-$1.log"; then
    git -C "$N" commit -qm "모음: $1" && push next && say "$1 합침"
  else git -C "$N" merge --abort; say "$1 시험에 떨어져 합치지 않음"; fi
}

# "Resets in 3h4m40s"를 초로
wait_of() {
  local t h=0 m=0; t=$(grep -o "Resets in [0-9hms]*" "$1" | tail -1 | sed 's/Resets in //')
  case "$t" in *h*) h=${t%%h*}; t=${t#*h};; esac
  case "$t" in *m*) m=${t%%m*};; esac
  echo $((h * 3600 + m * 60 + 90))
}

while [ ! -f "$W/STOP" ]; do
  git fetch -q origin "$BR" 2>/dev/null; git merge -q --ff-only "origin/$BR" 2>/dev/null
  # 새 카드 글이 모음 가지에도 있어야 일꾼이 읽는다
  git -C "$N" merge-base --is-ancestor "$BR" HEAD || git -C "$N" merge -q --no-edit "$BR" >/dev/null 2>&1 || { git -C "$N" merge --abort 2>/dev/null; say "개발 가지를 모음에 넣지 못함"; }
  now=$(date +%s)
  # 끝난 카드 거두기
  for id in $(cat "$ST"); do
    [ -d "$W/$id" ] || continue
    busy "$id" && continue
    if grep -q "quota reached" "$OUT/$id.err" 2>/dev/null; then
      until=$((now + $(wait_of "$OUT/$id.err") - (now - $(stat -f %m "$OUT/$id.err")))); [ "$until" -gt "$(cat "$W/UNTIL" 2>/dev/null || echo 0)" ] && echo "$until" > "$W/UNTIL"
      /usr/bin/plutil -extract conversation_id raw -o - "$OUT/$id.json" > "$W/conv/$id" 2>/dev/null
      mv "$OUT/$id.err" "$OUT/$id.err.old"; forget "$id"; say "$id 한도에 걸려 쉼. 다시 시작: $(date -r "$until" +%H:%M)"; continue
    fi
    here=$(git -C "$W/$id" rev-parse HEAD 2>/dev/null); there=$(git rev-parse -q --verify "refs/remotes/origin/ag-$id" || echo none)
    [ "$here" = "$there" ] || git merge-base --is-ancestor "$here" HEAD || { push "$id"; git fetch -q origin "ag-$id:refs/remotes/origin/ag-$id"; say "$id 올림"; }
    gather "$id"
  done
  # 새 카드 맡기기
  run=$(pgrep -f "^bash tools/ag/run.sh" | wc -l); SLOTS=$(cat "$W/SLOTS" 2>/dev/null || echo 4)
  # 남은 사용량을 10% 아래로 쓰지 않는다. LEFT에 적힌 값(%)이 30분 안의 것이고 10보다 클 때만 새 카드를 맡긴다. 모르면 맡기지 않는다
  # 값은 agy가 알려 주는 주간 남은 양이다. 5분에 한 번만 묻는다
  if [ -z "$(find "$W/LEFT" -mmin -5 2>/dev/null)" ]; then
    got=$(perl -e 'alarm 60; exec @ARGV' agy -p /usage --print-timeout 50s 2>/dev/null </dev/null | grep "Gemini Models.*Weekly" | grep -o "[0-9]*%" | head -1 | tr -d %)
    if [ -n "$got" ]; then echo "$got" > "$W/LEFT"; else rm -f "$W/LEFT"; sleep 60; fi
  fi
  left=0; [ -n "$(find "$W/LEFT" -mmin -30 2>/dev/null)" ] && left=$(tr -dc 0-9 < "$W/LEFT")
  if [ "${left:-0}" -le 10 ]; then
    [ -n "$held" ] || say "남은 사용량이 10% 이하이거나 확인되지 않아 새 카드를 맡기지 않음"; held=1
    pkill -f "^bash tools/ag/run.sh" && say "돌던 카드도 멈춤"
    sleep 60; continue
  fi
  held=""
  if [ "$run" -lt "$SLOTS" ] && [ "$now" -ge "$(cat "$W/UNTIL" 2>/dev/null || echo 0)" ]; then
    while read -r id model limit need; do
      case "$id" in ""|"#"*) continue;; esac
      grep -qx "$id" "$ST" && continue
      wait=""; for n in ${need//,/ }; do git merge-base --is-ancestor "refs/heads/ag-$n" ag-next 2>/dev/null && grep -qx "$n" "$DONE" || wait=1; done
      [ -z "$wait" ] || continue
      conv=$(cat "$W/conv/$id" 2>/dev/null); more=""; [ -n "$conv" ] && more="한도가 차서 끊겼다가 다시 풀렸다. 작업 폴더에 남은 것을 확인하고 하던 일을 끝까지 이어서 한다."
      echo "$id" >> "$ST"; say "$id 시작 ($model)${conv:+ 이어서}"
      (CONV="$conv" LIMIT="$limit" bash tools/ag/run.sh "$id" "$model" "$more" > "/tmp/ag-$id.log" 2>&1 &)
      break
    done < docs/plan/cards/QUEUE
  fi
  sleep 25
done
