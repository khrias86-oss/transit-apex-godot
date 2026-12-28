# TRANSIT APEX 작업 인계 브리프 (타 AI용)

Godot 4.3 기반 3D 교통 타이쿤(macOS / iPhone 17 Pro 대상). 2026-12-28 외부 심사 30/100점 → 34카드 개선 로드맵 진행 중.

## 현재 상태
- 저장소: https://github.com/khrias86-oss/transit-apex-godot (Public)
- `main` = `2607774` (평가 기준 커밋)
- `f-01-test-runner` = 카드 F-01 완료, CI 초록(20/20). **main 병합은 사용자 승인 대기**
- 완료: F-01 / 다음 후보: F-02(엔진 버전 고정·iPhone 실기기), F-03(상표·허위 문구 제거·번역 기반)

## 먼저 읽을 문서 (순서대로)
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
GUT v9.4.0(MIT), 테스트: `tests/unit/`, 픽스처: `tests/fixtures/world_fixture.gd`. 실패 시 종료 코드 1.

## CI 증적
- 의도적 실패(빨강): https://github.com/khrias86-oss/transit-apex-godot/actions/runs/52245637905
- 통과(초록): https://github.com/khrias86-oss/transit-apex-godot/actions/runs/52246210489

## 이어서 할 일
1. 사용자에게 `f-01-test-runner` → `main` 병합 여부 확인
2. 사용자가 고른 다음 카드의 Implementation Plan 작성 → 승인 후 구현
3. 완료 시 `docs/plan/reports/<ID>.md` 작성, ROADMAP 해당 카드만 상태 갱신, 전후 스크린샷(1920x1080, 2622x1206) 첨부
