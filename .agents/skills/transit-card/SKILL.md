---
name: transit-card
description: "TRANSIT APEX 개선 계획의 작업 카드 하나(F-xx, E-xx, U-xx, Q-xx, S-xx, R-xx)를 계획부터 구현·검증·보고까지 진행한다. 사용자가 카드 ID를 말하거나 '다음 카드 진행해 줘'라고 할 때 쓴다."
---

# TRANSIT APEX 작업 카드 진행

## 입력
- 카드 ID(예: F-01). 없으면 docs/plan/ROADMAP.md 에서 상태가 '대기'이고 선행 카드가 모두 '완료'인 첫 카드를 고르고, 그 카드로 진행할지 사용자에게 한 줄로 확인한다.

## 진행
1. 카드 찾기: ID 앞 글자로 파일을 고른다. F → docs/plan/p0-foundation.md, E → docs/plan/p1-economy.md, U → docs/plan/p2-mobile-ux.md, Q → docs/plan/p3-architecture.md, S → docs/plan/p4-sim-core.md, R → docs/plan/p5-rendering.md. 목표·이유·범위·완료 기준·확인 방법·선행 작업을 읽는다.
2. 선행 작업 확인: ROADMAP.md 에서 선행 카드가 '완료'가 아니면 멈추고 알린다.
3. 계획: 범위의 파일을 읽고 Implementation Plan 아티팩트를 만든다. 바꿀 파일, 접근 방법, 완료 기준별 확인 방법, 위험 요소, 사용자에게 물을 선택지를 넣는다. 사용자 승인 전에는 코드를 바꾸지 않는다.
4. 구현: 카드 ID로 시작하는 브랜치에서 작업한다. AGENTS.md 의 작업 방식을 따른다. 버그 수정 카드는 재현 테스트를 먼저 쓴다.
5. 검증: 헤드리스 테스트를 실행하고, Mac(1920x1080)·iPhone 해상도(2622x1206) 창에서 전후 스크린샷을 남긴다. 성능 영향이 있으면 프레임 시간·draw call을 잰다. 완료 기준을 하나씩 대조한다. 실패한 항목만 고치고 다시 확인한다(최대 3회). 그래도 안 되면 멈추고 이유를 보고한다.
6. 사용자 단계: 실기기 실행·측정, 서명처럼 사용자만 할 수 있는 단계는 보고서에 체크리스트로 남기고 결과를 기다린다. 그 항목은 '미충족(사용자 확인 대기)'로 적는다.
7. 보고: docs/plan/reports/<카드ID>.md 를 AGENTS.md 의 '결과 보고' 항목으로 작성하고, Walkthrough 아티팩트로도 요약한다.
8. 상태 갱신: ROADMAP.md 의 해당 카드 상태를 '완료' 또는 '보류(이유)'로 바꾼다. 다른 카드의 항목은 바꾸지 않는다.
9. 커밋까지만 하고, main 병합과 배포는 사용자에게 묻는다.
