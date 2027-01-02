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
# 합치지 못한 카드는 모음을 카드 쪽에 끌어온 뒤 같은 대화로 두 번까지 고치게 한다
again() {
  local n; n=$(cat "$W/conv/$1.n" 2>/dev/null || echo 0); [ "$n" -lt 2 ] || { grep -qx "$1" "$DONE" || echo "$1" >> "$DONE"; say "$1 두 번 고쳐도 안 됨. 사람이 볼 것"; return; }
  echo $((n + 1)) > "$W/conv/$1.n"; echo "$2" > "$W/conv/$1.why"
  /usr/bin/plutil -extract conversation_id raw -o - "$OUT/$1.json" > "$W/conv/$1" 2>/dev/null
  [ -n "$(git -C "$W/$1" status --porcelain --untracked-files=no)" ] || git -C "$W/$1" merge -q --no-edit ag-next >/dev/null 2>&1
  grep -vx "$1" "$DONE" > "$DONE.n"; mv "$DONE.n" "$DONE"; forget "$1"; say "$1 다시 고치게 함: $(echo "$2" | head -1 | cut -c1-80)"
}
forget() { grep -vx "$1" "$ST" > "$ST.n"; mv "$ST.n" "$ST"; }

# 끝난 카드를 ag-next에 모은다. 합친 뒤 시험에 붙을 때만 남기고, 떨어지거나 부딪치면 되돌리고 적어 둔다. main과 개발 가지는 건드리지 않는다
N="$W/next"; DONE="$W/gathered"; touch "$DONE"
[ -d "$N" ] || git worktree add -B ag-next "$N" HEAD >/dev/null 2>&1
gather() {
  grep -qx "$1" "$DONE" && return
  [ -n "$(git -C "$W/$1" status --porcelain --untracked-files=no 2>/dev/null)" ] && { again "$1" "커밋하지 않은 것이 남아 있다. 시험하고 커밋까지 끝낸다."; return; }
  git -C "$N" merge-base --is-ancestor "ag-$1" HEAD && { again "$1" "커밋이 하나도 없다. 카드를 끝까지 한다."; return; }
  echo "$1" >> "$DONE"
  # 모형 파일과 보고만 바꾼 카드는 새로 늘린 쪽을 고른다
  side=""; git -C "$N" diff --name-only "HEAD...ag-$1" | grep -qv "^scripts/models/\|^docs/" || side="-X theirs"
  if ! git -C "$N" merge -q --no-ff --no-commit $side "ag-$1" >/dev/null 2>&1; then git -C "$N" merge --abort 2>/dev/null; again "$1" "모음 가지와 부딪쳤다. 작업 폴더에 모음을 끌어와 두었으니 부딪친 표시(<<<<<<<)를 양쪽 뜻을 살려 풀고, 시험하고 커밋한다."; return; fi
  if (cd "$N" && bash tools/ag/test.sh > "/tmp/ag-next-$1.log" 2>&1) && ! grep -q "SCRIPT ERROR\|Parse Error" "/tmp/ag-next-$1.log"; then
    git -C "$N" commit -qm "모음: $1" && push next && say "$1 합침"
  else git -C "$N" merge --abort; again "$1" "모음과 합치면 시험에 떨어진다. 모음을 끌어와 두었으니 고친다. 떨어진 것: $(grep "Failed\|ERROR" "/tmp/ag-next-$1.log" | head -8 | cut -c1-200)"; fi
}

# 안티그래비티의 사용량은 두 몫이다. g: 제미나이, c: Claude와 GPT. 서로 따로 줄고 채워지는 때도 다르다
pool() { case "$1" in claude-*|gpt-*) echo c;; *) echo g;; esac; }
name() { [ "$1" = c ] && echo "Claude 몫" || echo "제미나이 몫"; }
model_of() { grep "^$1 " docs/plan/cards/QUEUE | head -1 | cut -d" " -f2; }
# 남겨 둘 양(%). 늘 10이고, 사용자가 남은 것을 쓰라고 한 때만 ag-work/FLOOR에 적는다. 그 주가 지나면 지운다
floor() { cat "$W/FLOOR" 2>/dev/null || echo 10; }
# 일꾼과 그 아래 agy까지 함께 끝낸다. 껍데기만 끝내면 agy가 남아 사용량을 계속 쓴다
tree() { local c; for c in $(pgrep -P "$1"); do tree "$c"; done; kill "$1" 2>/dev/null; return 0; }
# 그 몫으로 지금 돌고 있는 카드 수
going() { pgrep -fl "^bash tools/ag/run.sh" | while read -r _ _ _ _ m _; do [ "$(pool "$m")" = "$1" ] && echo x; done | wc -l; }
measure() {
  [ -n "$(find "$W/USAGE" -mmin -5 2>/dev/null)" ] && return
  perl -e 'alarm 60; exec @ARGV' agy -p /usage --print-timeout 50s 2>/dev/null </dev/null | grep "Weekly" > "$W/USAGE.n"
  [ -s "$W/USAGE.n" ] && mv "$W/USAGE.n" "$W/USAGE" || sleep 60
}
# 30분 안에 잰 주간 남은 양(%). 모르면 0
left() {
  local k="^Gemini"; [ "$1" = c ] && k="^Claude"
  local v=""; [ -n "$(find "$W/USAGE" -mmin -30 2>/dev/null)" ] && v=$(grep "$k" "$W/USAGE" | grep -o "[0-9]*%" | head -1 | tr -d %)
  echo "${v:-0}"
}

# "Resets in 2d3h4m40s"를 초로
wait_of() {
  local t d=0 h=0 m=0; t=$(grep -o "Resets in [0-9dhms]*" "$1" | tail -1 | sed 's/Resets in //')
  case "$t" in *d*) d=${t%%d*}; t=${t#*d};; esac
  case "$t" in *h*) h=${t%%h*}; t=${t#*h};; esac
  case "$t" in *m*) m=${t%%m*};; esac
  echo $((d * 86400 + h * 3600 + m * 60 + 90))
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
      U="$W/UNTIL-$(pool "$(model_of "$id")")"
      until=$((now + $(wait_of "$OUT/$id.err") - (now - $(stat -f %m "$OUT/$id.err")))); [ "$until" -gt "$(cat "$U" 2>/dev/null || echo 0)" ] && echo "$until" > "$U"
      /usr/bin/plutil -extract conversation_id raw -o - "$OUT/$id.json" > "$W/conv/$id" 2>/dev/null
      mv "$OUT/$id.err" "$OUT/$id.err.old"; forget "$id"; say "$id 한도에 걸려 쉼. 다시 시작: $(date -r "$until" +%H:%M)"; continue
    fi
    here=$(git -C "$W/$id" rev-parse HEAD 2>/dev/null); there=$(git rev-parse -q --verify "refs/remotes/origin/ag-$id" || echo none)
    [ "$here" = "$there" ] || git merge-base --is-ancestor "$here" HEAD || { push "$id"; git fetch -q origin "ag-$id:refs/remotes/origin/ag-$id"; say "$id 올림"; }
    gather "$id"
  done
  # REL 카드가 합쳐지면 공개 줄을 돌린다. 떨어지면 그 카드에 까닭을 주어 고치게 하고, 합쳐지면 다시 해 본다(네 번까지)
  for id in $(grep "^REL" "$DONE"); do
    [ -f "$W/release-$id.ok" ] || pgrep -f "tools/ag/release.sh" >/dev/null && continue
    at=$(git -C "$N" log -1 --format=%h --grep="모음: $id\$"); [ -n "$at" ] || continue
    if [ "$(cat "$W/release-$id.at" 2>/dev/null)" != "$at" ]; then
      echo "$at" > "$W/release-$id.at"; (bash tools/ag/release.sh "$id" >> "$W/queue.log" 2>&1 &); sleep 2; continue
    fi
    [ -f "$W/release-$id.fail" ] || continue
    k=$(cat "$W/release-$id.k" 2>/dev/null || echo 0); [ "$k" -lt 4 ] || continue
    echo $((k + 1)) > "$W/release-$id.k"; echo 0 > "$W/conv/$id.n"
    again "$id" "공개 시험에서 떨어졌다. 이번에는 게임 코드 어디든 고쳐도 된다. 기준과 시험은 바꾸지 않는다. 원인을 고치고 시험하고 커밋한다. 결과: $(head -c 3500 "$W/release-$id.fail")"
    mv "$W/release-$id.fail" "$W/release-$id.fail.$k"
  done
  # 새 카드 맡기기
  run=$(pgrep -f "^bash tools/ag/run.sh" | wc -l); SLOTS=$(cat "$W/SLOTS" 2>/dev/null || echo 4)
  # 두 몫 모두 저마다 10%를 남긴다. 한 몫이 모자라면 그 몫을 쓰는 카드만 멈추고 다른 몫은 계속 쓴다. 모르면 맡기지 않는다
  measure; open=""
  for p in g c; do
    if [ "$(left $p)" -gt "$(floor)" ]; then open="$open$p"; held=${held//$p/}; continue; fi
    case "$held" in *$p*) ;; *) say "$(name $p)이 남길 양 이하이거나 확인되지 않아 맡기지 않음"; held="$held$p";; esac
    pgrep -fl "^bash tools/ag/run.sh" | while read -r pid _ _ id model _; do
      [ "$(pool "$model")" = $p ] && tree "$pid" && say "$id 멈춤($(name $p))"
    done
  done
  [ -n "$open" ] || { sleep 60; continue; }
  if [ "$run" -lt "$SLOTS" ]; then
    while read -r id model limit need; do
      case "$id" in ""|"#"*) continue;; esac
      grep -qx "$id" "$ST" && continue
      p=$(pool "$model"); case "$open" in *$p*) ;; *) continue;; esac
      [ "$now" -ge "$(cat "$W/UNTIL-$p" 2>/dev/null || echo 0)" ] || continue
      # 카드 한 장에 5%쯤 든다(2027-01-01에 두 장으로 9%). 돌고 있는 것까지 마쳐도 10%가 남을 때만 맡긴다
      [ "$(left "$p")" -gt $(($(floor) + ($(floor) ? 5 : 1) * ($(going "$p") + 1))) ] || continue
      wait=""; for n in ${need//,/ }; do git merge-base --is-ancestor "refs/heads/ag-$n" ag-next 2>/dev/null && grep -qx "$n" "$DONE" || wait=1; done
      [ -z "$wait" ] || continue
      conv=$(cat "$W/conv/$id" 2>/dev/null); more="$(cat "$W/conv/$id.why" 2>/dev/null)"; rm -f "$W/conv/$id.why"; [ -n "$conv" ] && [ -z "$more" ] && more="한도가 차서 끊겼다가 다시 풀렸다. 작업 폴더에 남은 것을 확인하고 하던 일을 끝까지 이어서 한다."
      echo "$id" >> "$ST"; say "$id 시작 ($model)${conv:+ 이어서}"
      (CONV="$conv" LIMIT="$limit" bash tools/ag/run.sh "$id" "$model" "$more" > "/tmp/ag-$id.log" 2>&1 &)
      break
    done < docs/plan/cards/QUEUE
  fi
  sleep 25
done
