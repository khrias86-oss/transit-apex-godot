#!/bin/bash
# 맥에서 기기별 시험을 차례로 돌린다: tools/lab/run_mac.sh [주소]
# 휴대폰, 태블릿, 맥 사파리는 WebKit 시험대로, PC는 따로 만든 빈 크롬으로 연다.
cd "$(dirname "$0")/../.." || exit 1
export DEVELOPER_DIR=/Library/Developer/CommandLineTools
URL="${1:-https://khrias86-oss.github.io/transit-apex-godot/}?soak$EXTRA"
L=/tmp/lsm-lab; mkdir -p $L
swiftc -O tools/lab/webkit_lab.swift -o $L/webkit_lab 2>&1 | grep error:
for d in "iphone 402 700" "iphone 760 360" "ipad 1032 700" "mac 1280 760"; do
	set -- $d
	n="$1_$2"
	CEIL=${CEIL:-1800} $L/webkit_lab "$URL" $1 $2 $3 420 $L/$n > $L/$n.log 2>&1
	echo "== $n"; grep "SOAK {\|SOAK 끝\|!!!\|결과\|ERROR\|X:\|R:\|GLLOST" $L/$n.log | cut -c1-330
	awk '/웹 [0-9]+MB/{for(i=1;i<=NF;i++){if($i=="웹")w=$(i+1);if($i=="그래픽")g=$(i+1)}} /SOAK 시작/{s=$0;sub(/.*시작 /,"",s)} /SOAK \{/{print "   메모리",s,"웹",w,"그래픽",g}' $L/$n.log
done
C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$C" ]; then
	rm -rf $L/chrome
	"$C" --user-data-dir=$L/chrome --no-first-run --no-default-browser-check --window-size=1280,800 --disable-backgrounding-occluded-windows --autoplay-policy=no-user-gesture-required --enable-logging=stderr --app="$URL" > $L/chrome.log 2>&1 &
	P=$!
	for _ in $(seq 1 210); do sleep 2; grep -q "SOAK 끝" $L/chrome.log && break; done
	echo "== chrome"; grep -o "SOAK {[^}]*}\|SOAK 끝 [0-9/]*\|ERROR:.*" $L/chrome.log | head -30
	kill $P
fi
