#!/bin/bash
# 플레이 영상 만들기: tools/lab/reel.sh <결과.mp4> [장면 목록]
# 게임을 30장/초로 녹화한 뒤, 검은 준비 구간(CUT)을 잘라 붙인다. 소리는 게임에서 나는 그대로다.
source "$(dirname "$0")/../ag/env.sh"; cd "$ROOT" || exit 1
OUT="${1:-/tmp/reel.mp4}"; T=/tmp/lsm-reel; mkdir -p $T; rm -f $T/raw.avi
"$GODOT" --path . --fixed-fps 30 --disable-vsync --write-movie $T/raw.avi --rendering-method "${METHOD:-forward_plus}" --resolution "${SIZE:-1920x1080}" -s tests/visual/reel.gd -- --fresh --ui-scale="${UI:-2}" ${2:+--only=$2} > $T/log.txt 2>&1
grep -E "SCRIPT ERROR|LOG|SCENE|CUT|at: .*res" $T/log.txt | sort | uniq -c | sort -k2,3 | head -60
python3 - "$T" <<'P'
import re,sys
t=sys.argv[1]
cuts=[tuple(map(int,m)) for m in re.findall(r'^CUT (\d+) (\d+)',open(t+'/log.txt',errors='ignore').read(),re.M)]
keep=[]
for i,(a,b) in enumerate(cuts):
    end=cuts[i+1][0] if i+1<len(cuts) else 10**7
    keep.append((b/30,end/30))
f=[]
for i,(s,e) in enumerate(keep):
    f.append(f"[0:v]trim={s:.3f}:{e:.3f},setpts=PTS-STARTPTS[v{i}];[0:a]atrim={s:.3f}:{e:.3f},asetpts=PTS-STARTPTS,afade=t=in:d=0.5,areverse,afade=t=in:d=0.5,areverse[a{i}]")
f.append(''.join(f'[v{i}][a{i}]' for i in range(len(keep)))+f'concat=n={len(keep)}:v=1:a=1[v][a]')
open(t+'/filter.txt','w').write(';'.join(f))
P
ls -la $T
