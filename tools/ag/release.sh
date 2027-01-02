#!/bin/bash
# 모음 가지(ag-next)를 시험해서 공개한다. AI를 쓰지 않는다. release.sh <카드ID>
# 차례: release 가지로 올림 → GitHub이 관문과 빌드 → /next/에 올림 → 맥에서 다섯 조건 시험 → 모두 합격이면 공개
# 하나라도 떨어지면 공개하지 않고 까닭을 ag-work/release-<ID>.fail에 적는다. main은 건드리지 않는다
source "$(dirname "$0")/env.sh"; cd "$ROOT" || exit 1
W="$ROOT/../ag-work"; N="$W/next"; P="$W/pages"; ID="$1"; F="$W/release-$ID.fail"; rm -f "$F" "$W/release-$ID.ok"
say() { echo "$(date +%H:%M) 공개 $ID: $*"; }
fail() { say "멈춤 - $1"; { echo "$1"; [ -n "$2" ] && echo "$2"; } > "$F"; exit 1; }
up() { git -C "$1" -c credential.helper= -c credential.helper="!$HOME/local_bin/gh auth git-credential" push -q origin "$2"; }
SITE=https://khrias86-oss.github.io/transit-apex-godot
SHA=$(git -C "$N" rev-parse "${SRC:-HEAD}")   # SRC=커밋: 그 커밋까지만 공개
up "$N" "+$SHA:refs/heads/release" || fail "release 가지를 올리지 못함"
say "빌드 기다림 ${SHA:0:7}"
for _ in $(seq 1 160); do
  sleep 30; git fetch -q origin "+web-build:refs/remotes/origin/web-build" 2>/dev/null
  [ "$(git show origin/web-build:STATUS 2>/dev/null | head -1)" = "$SHA" ] && break
done
ST=$(git show origin/web-build:STATUS 2>/dev/null)
[ "$(echo "$ST" | head -1)" = "$SHA" ] || fail "GitHub 빌드가 끝나지 않음"
echo "$ST" | sed -n 2p | grep -q "^관문 합격" || fail "$(echo "$ST" | sed -n 2p)" "$(echo "$ST" | tail -n +3)"
say "$(echo "$ST" | sed -n 2,3p | tr '\n' ' ')"
V=$(git show origin/web-build:index.html | grep -o "v=[0-9]\{8,\}" | head -1)
git fetch -q origin "+gh-pages:refs/remotes/origin/gh-pages"
if [ -d "$P" ]; then git -C "$P" checkout -q --detach origin/gh-pages; else git worktree add -f --detach "$P" origin/gh-pages >/dev/null 2>&1; fi || fail "공개 폴더를 열지 못함"
put() { mkdir -p "$P/$1" && git archive origin/web-build | tar -x -C "$P/$1" && rm -f "$P/$1/STATUS"; }
live() { for _ in $(seq 1 40); do curl -s "$1?$RANDOM" | grep -q "$V" && return 0; sleep 15; done; return 1; }
git -C "$P" rm -rqf --ignore-unmatch next >/dev/null; rm -rf "$P/next"; put next
git -C "$P" add -A; git -C "$P" commit -qm "next $V"; up "$P" "HEAD:refs/heads/gh-pages" || fail "시험 자리에 올리지 못함"
live "$SITE/next/" || fail "시험 자리가 열리지 않음"
say "기기 시험 시작 $V"
L="$W/release-$ID.log"
# 화면이 잠겼거나 꺼져 시험이 아예 돌지 않은 것은 게임 탓이 아니다. 30분 뒤 다시 한다
for _ in $(seq 1 24); do
  (caffeinate -u -d -t 2700 >/dev/null 2>&1 &)
  bash tools/lab/run_mac.sh "$SITE/next/" > "$L" 2>&1
  [ "$(grep -c "SOAK 끝" "$L")" -ge 5 ] || [ "$(grep -c "SOAK {" "$L")" -ge 20 ] && break
  say "맥 화면이 꺼져 있어 시험이 돌지 않음. 30분 뒤 다시"; sleep 1800
done
OK=$(grep -c "SOAK 끝 10/10" "$L"); CR=$(grep "결과" "$L" | grep -vc '"crash":0')
[ "$OK" -ge 5 ] && [ "$CR" = 0 ] || fail "기기 시험 불합격: 다섯 조건 중 $OK개 합격, 꺼짐이 있던 조건 $CR개" "$(grep '^==\|"ok":false\|결과\|X:\|GLLOST' "$L" | cut -c1-900)"
find "$P" -mindepth 1 -maxdepth 1 ! -name .git ! -name next -exec rm -rf {} +
put .; touch "$P/.nojekyll"
git -C "$P" add -A; git -C "$P" commit -qm "web $V"; up "$P" "HEAD:refs/heads/gh-pages" || fail "공개하지 못함"
live "$SITE/" || fail "공개 주소가 바뀌지 않음"
echo "$SHA $V $(date '+%m-%d %H:%M')" | tee "$W/release-$ID.ok" >> "$W/released"; say "공개함 $V"
