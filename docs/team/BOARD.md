# 공유 상황판

두 AI가 일을 시작할 때 가장 먼저 읽는다. Claude만 고친다. Antigravity는 의견과 결과를 docs/team/inbox/에 남긴다.
마지막 갱신: 2026-12-29 11:10 (KST), 기준 브랜치 `c-T02-track`

## 한눈에
- 게임: TRANSIT APEX, Godot 4.7.2, iPad → PC → 휴대폰 순서
- 목표: 경쟁작(Transport Fever 3, Railway Empire 2) 옆에 놓을 수 있는 수준. 지금은 자가 평가 31/100
- 지금 단계: 0단계(통제·기준)와 1단계(선로)를 함께 진행. 2단계 '작은 완성품'이 계속할지 정하는 관문
- main은 2607774 그대로. 사용자만 병합을 정한다

## 지금 하는 일
| 카드 | 담당 | 브랜치 | 상태 |
| --- | --- | --- | --- |
| (모형 기준은 docs/plan/MODELS.md) | | | |
| A14 바다 다시 만들기 | Antigravity(Mac 명령줄) | ag-A14 | 1차 반려(55점). 고칠 점: cards/A14-r1.md |
| M1 도로 차량(버스, 트럭, 전차) | Antigravity | ag-M1 | 시작 |
| M2 배와 비행기 | Antigravity | ag-M2 | 시작 |
| M3 도시 건물 | Antigravity | ag-M3 | 시작 |
| M4 산업·항만·공항 | Antigravity | ag-M4 | 대기(M1 다음) |
| S1 하늘과 빛 | Antigravity | ag-S1 | 시작 |
| 철도 차량 모형, 큰 지도, 도시, 선로 | Claude | c-T02-track | 진행 |

## 최근 끝난 일
| 카드 | 결과 |
| --- | --- |
| R02 | 합격. 237개 중 107개 확인 필요. 질감 55개는 생성형 AI 산출물로 보여 사용자 결정 대기 |
| G12 | 노선에서 도로·바다를 고를 수 있다 |
| G01 | 승강장 하나에 열차 하나. 2~6개로 증설. 시험 85개 통과 |

## 건드리지 말 것 (지금 상대가 고치는 중)
- Claude 작업 중: scripts/engine/traffic.gd, route_system.gd, ops_system.gd, build_system.gd, scripts/world/world_builder_3d.gd의 역·선로 부분
- Antigravity 작업 중: shaders/water_ocean.gdshader, world_builder_3d.gd의 물 재질 함수

## 최근 결정 (Antigravity 검토 반영, 12-29)
| 지적 | 결정 |
| --- | --- |
| 문서마다 기준이 다르다 | 받아들임. CO-DEV.md가 우선. 대상 기기와 수치를 통일했다 |
| 축척을 바꾸기 전에 그림을 맞추면 다시 해야 한다 | 받아들임. 16m 전환과 지형 나누기를 2단계 앞으로 옮겼다. A14는 미터 단위로 만든다 |
| 웹 렌더러 셰이더를 확인할 방법이 없다 | 받아들임. shot.sh에 렌더러 선택을 넣었다 |
| 직접 만든 모델이 가장 큰 병목이다 | 받아들임. 기관차 1대와 화차 1량으로 먼저 채점한다. 무료 모델을 섞을지는 그때 사용자가 정한다 |
| 클라우드는 GPU가 없고 Godot이 4.3이다 | 받아들임. 클라우드는 코드·문서·헤드리스 시험만 맡고 4.7.2를 설치한다. 화면 카드는 Mac이 맡는다 |
| iPad 실측이 너무 늦다 | 받아들임. 2단계 전에 기준선을 잰다. 사용자 도움이 필요하다 |

## 알려진 함정
- 웹 클라우드는 GitHub 배포 파일 주소를 막아 Godot 4.7.2를 설치하지 못했다. 지금은 문서와 코드 검토만 맡긴다. 시험은 총괄이나 Mac이 돌린다.
- Mac의 git은 Xcode 약관 때문에 막힌다. tools/ag/env.sh를 거쳐 쓴다.
- 웹 렌더러는 화면 깊이 읽기 비용이 크고 메모리가 빠듯하다. 물 셰이더가 단순해진 이유다.
- class_name이나 번역 CSV를 새로 넣으면 가져오기(import)를 다시 해야 한다. tools/ag/test.sh가 해 준다.
- world_builder_3d.gd는 1,400줄이 넘는다. 분리(T03) 전에는 서로 다른 함수만 고친다.
- 화면 시험은 main.use_autosave = false로 사용자 저장을 건드리지 않는다.

## 사용자가 정한 것
3D 모델은 사지 않고 Claude가 만든다. 지도 한 변 150칸. 패드는 iPad. 열차는 느리게. 바다·차량·선로 그래픽 전면 개선. 실제 상표 금지.
