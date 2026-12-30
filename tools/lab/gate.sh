#!/bin/bash
# 품질 관문: 고친 뒤 이것 하나만 돌리고 마지막 줄만 읽는다. 합격이어야 커밋과 공개로 넘어간다.
# gate.sh <godot> [fast]   fast: 규칙 시험만
cd "$(dirname "$0")/../.." || exit 1
G="${1:?godot}"; L="${TMPDIR:-/tmp}/gate"; mkdir -p "$L"; bad=()
"$G" --headless --path . --import > "$L/import.log" 2>&1
grep -qE "SCRIPT ERROR|Parse Error|SHADER ERROR" "$L/import.log" && bad+=("가져오기 오류")
timeout 500 "$G" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > "$L/unit.log"
T=$(awk '/^Tests/{print $2}' "$L/unit.log"); P=$(awk '/^Passing Tests/{print $3}' "$L/unit.log")
[ -n "$T" ] && [ "$T" = "$P" ] && [ "$T" -ge "${MIN_TESTS:-184}" ] || bad+=("규칙 시험 $P/$T")
M="재지 않음"
if [ "$2" != fast ]; then
  timeout 700 xvfb-run -a -s "-screen 0 700x700x24" "$G" --path . --fixed-fps 30 --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 640x360 -s tests/visual/move_audit.gd -- --fresh --ui-scale=1 --only=old,isle --out="$L/a" > "$L/move.log" 2>&1
  grep -q "SCRIPT ERROR\|SHADER ERROR" "$L/move.log" && bad+=("움직임 검사 오류")
  # 멈춘 화면을 재고 '문제 없음'이라 하지 않도록 잰 걸음 수도 본다. 한도는 지금 값에서 조금 여유를 둔 것이다
  R=$(python3 - "$L/move.log" <<'P'
import re,sys
s=open(sys.argv[1],encoding='utf8',errors='ignore').read(); out=[]; bad=[]
lim={'old':{'road':16,'rail':6},'isle':{'sea':26,'road':4}}
for k in lim:
    m=re.search(r'LOG %s 떨림 ([\d.]+)%%, 잰 걸음 (\d+)'%k,s); c=re.search(r'LOG %s 차량 \d+대 겹침 (\{.*?\})'%k,s)
    if not m or not c: bad.append(k+' 결과 없음'); continue
    if int(m[2])<20000: bad.append(k+' 차가 거의 안 움직임')
    if float(m[1])>6: bad.append('%s 떨림 %s%%'%(k,m[1]))
    n=dict((a,int(b)) for a,b in re.findall(r'"(\w+)": (\d+)',c[1]))
    for a,b in n.items():
        if b>lim[k].get(a,3): bad.append('%s %s 겹침 %d'%(k,a,b))
    out.append('%s 떨림 %s%% 겹침 %s'%(k,m[1],n))
print('; '.join(out)+'|'+', '.join(bad))
P
)
  M="${R%%|*}"; [ -n "${R#*|}" ] && bad+=("${R#*|}")
fi
if [ ${#bad[@]} -eq 0 ]; then echo "관문 합격: 규칙 $P/$T, $M"; else echo "관문 불합격: ${bad[*]} (기록 $L)"; exit 1; fi
