#!/bin/bash
# 큰 결과물(영상)을 media 가지에 올린다. 본 작업 가지에는 섞지 않는다. send_media.sh <파일> [이름]
source "$(dirname "$0")/../ag/env.sh"; cd "$ROOT" || exit 1
M="$ROOT/../ag-work/media"
[ -d "$M" ] || { git worktree add --detach "$M" HEAD -f >/dev/null && git -C "$M" switch --orphan media; }
cp "$1" "$M/${2:-$(basename "$1")}"; cd "$M" || exit 1
git add -A; git commit -qm "결과물 ${2:-$(basename "$1")}"
git -c credential.helper= -c credential.helper="!$HOME/local_bin/gh auth git-credential" push -q -u origin media 2>&1 | tail -2
git log --oneline -1
