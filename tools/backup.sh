#!/bin/bash
# 저장소(영상, 시험용 앱, 웹 배포 가지를 뺀 모든 가지와 이력)를 파일 하나로 묶어 날짜별로 남긴다. 오래된 묶음도 지우지 않는다.
set -e
cd "$(dirname "$0")/.."
D="${1:-$HOME/claude/backups}"; mkdir -p "$D"
git fetch -q --all || true
F="$D/transit-apex-$(date +%Y%m%d-%H%M).bundle"
git bundle create "$F" --exclude=refs/heads/media --exclude=refs/remotes/origin/media --exclude=refs/heads/builds-test --exclude=refs/remotes/origin/builds-test --exclude=refs/heads/gh-pages --exclude=refs/remotes/origin/gh-pages --all 2>/dev/null
git bundle verify "$F" >/dev/null 2>&1 && echo "백업 확인: $F ($(du -h "$F" | cut -f1))"
