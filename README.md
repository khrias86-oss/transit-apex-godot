# TRANSIT APEX

도시와 공장을 철도·도로·바다·하늘로 잇고 회사를 키우는 3D 교통 경영 게임. Godot 4.7.2, GDScript. 휴대폰(가로·세로)과 데스크톱.

개발 중인 버전이다. App Store에는 아직 없다.

## 하는 법
1. **노선 → 새 노선**을 누르고 지도에서 두 곳을 고른다.
2. 비용, 예상 수익, 회수 기간을 보고 **건설**을 누른다. 경로를 끌면 경유지가 생긴다.
3. 돈이 모이면 차량을 더하고, 막히면 복선을 놓는다.

빨리, 멀리 나를수록 많이 번다. 단선에서는 열차가 서로 기다리고, 역 평가가 낮으면 손님이 줄어든다.

## 들어 있는 것
- 1950년부터 다섯 시대, 철도·트럭·배·비행기·하이퍼루프
- 두 역 이상을 잇는 노선(최대 8개 역), 여러 화물 함께 싣기, 단선 신호 대기와 복선 교행
- 원료를 대면 생산이 느는 공장, 공장 지분·증설·신설
- 대출, 채권, 상장, 주식 매매, 경쟁사 인수, 파산
- AI 경쟁사, 날씨·재해·선택 사건, 단계별 목표
- 열차 직접 운전, 자동 저장, 한국어·영어

## 아직 없는 것
갈림길 신호 설계, 차량기지와 정비, 터널·교량의 지형 변형, 128칸 넘는 지도, 배경 음악, 외부 제작 3D 모델. iPhone 앱 빌드와 실기기 성능은 확인 전이다. 전체 상태는 [로드맵](docs/plan/ROADMAP.md).

## 실행과 테스트
```bash
godot --headless --path . --import --quit      # 처음 한 번
godot --path .                                 # 실행
godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
```
웹 빌드 `tools/build_web.sh`, iPhone 빌드 [docs/build-ios.md](docs/build-ios.md), 화면 검사 `tests/visual/ui_walk.gd`, 밸런스 시뮬레이션 `tests/sim/balance_sim.gd`.

## 사용권
글꼴은 Pretendard를 줄여 만든 Transit Sans(SIL OFL 1.1), 테스트는 GUT(MIT). 아이콘과 소리는 직접 만들었다. 질감은 이 프로젝트에서 구운 것으로 적혀 있으나 원본 기록이 없어 출시 전에 확인이 필요하다.
