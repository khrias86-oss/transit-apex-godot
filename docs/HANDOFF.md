# TRANSIT APEX 작업 인계 브리프 (타 AI용)

Godot 4.7.2 기반 3D 교통 타이쿤(macOS / iPhone 17 Pro 대상). 2026-12-28 외부 심사 30/100점 → 34카드 개선 로드맵 진행 중.

## 현재 상태 (2026-12-29)
- 저장소: https://github.com/khrias86-oss/transit-apex-godot (Public), 엔진 Godot 4.7.2
- `main` = `2607774` 그대로. 병합은 사용자가 정한다
- 브랜치는 차례로 쌓여 있다: `f-01-test-runner` → `f-02-engine-ios` → `q-03-command-validation` → `e-04-ownership-refund` → `s-03-lines-and-traffic` → `e-06-balance-sim` → `u-01-mobile-ui` → `g-12-line-modes`(최신)
- 사용자가 계획 승인을 위임해 여러 카드를 이어서 처리했다. 카드별 상태는 ROADMAP, 근거는 docs/plan/reports
- 웹 버전은 비공개로 올려 두었다. iPhone 실기기 확인은 없다

## 먼저 읽을 문서 (순서대로)
0. [docs/plan/CO-DEV.md](plan/CO-DEV.md) — Claude와 Antigravity의 분담, 순서, 합격 기준
1. [AGENTS.md](../AGENTS.md) — 작업 규칙(카드 1개 단위, 계획 승인 후 구현, main 병합·force push 금지)
2. [.agents/skills/transit-card/SKILL.md](../.agents/skills/transit-card/SKILL.md) — 카드 진행 절차
3. [.agents/rules/quality-and-performance.md](../.agents/rules/quality-and-performance.md) — 허용 애드온·성능 예산
4. [docs/plan/ROADMAP.md](plan/ROADMAP.md) — 전체 카드 상태
5. [docs/plan/p0-foundation.md](plan/p0-foundation.md) — 다음 카드 정의
6. [docs/plan/reports/F-01.md](plan/reports/F-01.md) — 직전 완료 보고서

## 테스트 실행 (한 줄)
```bash
godot4 --headless --path . --import --quit   # 최초 1회
godot4 --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
```
GUT 9.7.1(MIT), 테스트: `tests/unit/`, 픽스처: `tests/fixtures/world_fixture.gd`. 실패 시 종료 코드 1.

## CI 증적
- 의도적 실패(빨강): https://github.com/khrias86-oss/transit-apex-godot/actions/runs/52245637905
- 통과(초록): https://github.com/khrias86-oss/transit-apex-godot/actions/runs/52246210489

## 이어서 할 일
1. 사용자의 iPhone에서 웹 버전 확인(열림, 속도, 발열)
2. 다른 AI에게 냉정한 채점을 맡긴다. 프롬프트: docs/prompts/01-quality.md의 4번
3. 다음 카드 추천: S-01 선로 그래프 → S-02 신호, 그리고 E-06 200판
4. iPhone 앱: docs/build-ios.md의 사용자 단계 → docs/prompts/02-mobile-publish.md (나)
