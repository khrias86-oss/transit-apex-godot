#!/bin/bash
# 카드 줄 세우기: 저장소의 docs/plan/cards/QUEUE를 읽어 동시에 정한 장수(ag-work/SLOTS)까지 맡긴다. 끝낸 카드는 바로 가지(ag-<ID>)를 올린다.
# 멈추기: touch ~/claude/ag-work/STOP
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
W="$ROOT/../ag-work"; ST="$W/started"; touch "$ST"; rm -f "$W/STOP"
push() { git -C "$W/$1" -c credential.helper= -c credential.helper="!$HOME/local_bin/gh auth git-credential" push -q origin "HEAD:refs/heads/ag-$1" 2>/dev/null; }
one() {
  local id=$1 model=$2 limit=$3 t0=$SECONDS
  LIMIT=$limit bash tools/ag/run.sh "$id" "$model" > "/tmp/ag-$id.log" 2>&1
  local took=$((SECONDS - t0)) made; made=$(git -C "$W/$id" log --oneline "origin/$BR..HEAD" 2>/dev/null | wc -l)
  if [ "$made" -eq 0 ] && [ $took -lt 240 ]; then
    # 거의 바로 끝나고 남긴 것도 없으면 한도가 찬 것으로 보고 다시 줄에 세운다
    grep -v "^$id\$" "$ST" > "$ST.n"; mv "$ST.n" "$ST"; date +%s > "$W/COOL"; echo "$(date +%H:%M) $id 되돌림 ($took초)"
  else push "$id"; echo "$(date +%H:%M) $id 끝 $((took / 60))분 커밋 $made"; fi
}
BR="$(git branch --show-current)"
while [ ! -f "$W/STOP" ]; do
  git fetch -q origin "$BR" 2>/dev/null; git merge -q --ff-only "origin/$BR" 2>/dev/null
  now=$(date +%s); cool=$(cat "$W/COOL" 2>/dev/null || echo 0)
  run=$(pgrep -f "^bash tools/ag/run.sh" | wc -l); SLOTS=$(cat "$W/SLOTS" 2>/dev/null || echo 4)
  if [ "$run" -lt "$SLOTS" ] && [ $((now - cool)) -gt 1200 ]; then
    while read -r id model limit; do
      case "$id" in ""|"#"*) continue;; esac
      grep -qx "$id" "$ST" && continue
      echo "$id" >> "$ST"; echo "$(date +%H:%M) $id 시작 ($model)"; one "$id" "$model" "$limit" &
      break
    done < docs/plan/cards/QUEUE
  fi
  # 줄 세우기를 다시 켠 사이에 끝난 카드도 빠뜨리지 않고 올린다
  while read -r id; do
    [ -d "$W/$id" ] || continue
    pgrep -f "^bash tools/ag/run.sh $id " >/dev/null && continue
    here=$(git -C "$W/$id" rev-parse HEAD 2>/dev/null); there=$(git rev-parse -q --verify "refs/remotes/origin/ag-$id" || echo none)
    [ "$here" = "$there" ] || git merge-base --is-ancestor "$here" HEAD || { push "$id"; git fetch -q origin "ag-$id:refs/remotes/origin/ag-$id"; echo "$(date +%H:%M) $id 올림"; }
  done < "$ST"
  sleep 25
done
