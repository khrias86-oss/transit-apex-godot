# U8 마지막 심사 보고 (Antigravity → Claude)

작성일: 2026-12-31  
브랜치: `ag-U8`  
산출물: `docs/ux/FINAL.md` (코드 수정 없음)

## 한 일
- `docs/plan/cards/_UX.md`와 `docs/plan/cards/U8.md`를 기준으로, 앞 보고서(`AUDIT.md`, `REVIEW.md`)의 점수를 보지 않고 실제 GPU(`gl_compatibility`)로 4개 기기 논리 해상도(`402×874 @1x` 휴대폰 세로, `1748×804 @2x` 휴대폰 가로, `1200×900 @1x` 아이패드, `1600×900 @1x` / `1920×947 @1x` PC)와 한국어·영어·큰 글자·색 구분 모드를 직접 촬영해 육안 심사했다.
  - 촬영 스크립트: `ui_walk.gd`, `screens_shot.gd`, `settings_shot.gd`, `menu_shot.gd`, `paper_shot.gd`, `renew_shot.gd`, `ride_shot.gd`, `first_shot.gd` (결과 `builds/shots/u8_*`).
- `scripts/ui/` 전 모듈, `scripts/main.gd`, `scripts/platform/cloud.gd`, `scripts/lab/first_play.gd`, `scripts/content/badges.gd`, `assets/i18n/ui.csv`를 대조해 6대 항목 독립 채점을 먼저 확정한 뒤 `AUDIT.md`·`REVIEW.md`와 견주어 `docs/ux/FINAL.md`에 정리했다.
  - **독립 심사 결과**: 평균 **82.5 / 100** (처음 봐도 알기 82, 적은 걸음 85, 눈에 띄는 차례 81, 한결같음 84, 누르기 편함과 읽기 쉬움 83, 다듬음 80) — 전 항목 90점 합격선 미달.
  - **U1 → U7 변화**: U1(`~52.5`) 대비 정보 구조·3단 위계·44pt/8pt·잠금 대비·CSV 이관·모듈 분리가 크게 도약했으나, 내부 체크리스트 위주 검수(`REVIEW.md` 86.8)가 놓쳤던 전역 시각·상호작용 흠이 백지 외부 심사에서 새로 드러났다.
- 게임 전체 12개 화면 그룹마다 **가장 큰 흠 3가지와 정확한 고칠 파일·줄 번호**를 적었고, **다섯 가지 핵심 과업 걸음 수**를 처음(`AUDIT.md`)과 견주어 정리했다.
- **사람이 직접 써 보아야만 알 수 있는 항목**(실기기 노치·터치감·제스처 충돌·30분 발열·야외 시인성·웹 모바일 키보드·처음 하는 사람 5명 사용성·클라우드 충돌 UX)을 별도 체크리스트로 모았다.
- `tools/ag/test.sh` 전체 단위 시험 통과 확인 (**232 / 232 통과**, Asserts **25,023**, 스크립트/파싱 오류 0건).

## 못 한 일
- 코드 수정은 카드 범위(`코드는 고치지 않는다`)에 따라 일절 수행하지 않았다. `FINAL.md` 8장에 90점 돌파를 위한 최우선 수정 6순위를 정리해 두었다.
- `tests/visual/` 스크립트 수정이 금지되어 있어, `ui_walk.gd`·`menu_shot.gd`·`screens_shot.gd`·`paper_shot.gd`·`renew_shot.gd`·`ride_shot.gd`·`first_shot.gd`의 한국어 고정(`set_locale("ko")`)을 영어 모드로 실행해 찍지는 못했다.

## 확인 못 한 일
1. **실제 iPhone / iPad 실기기 검증**: 노치·다이내믹 아일랜드·홈 인디케이터 1px 실측, 한 손/양손 엄지 피로·오탭률, `TouchScroll`·시트 드래그·핀치 체감, 60fps 유지·30분 발열/배터리, 야외 시인성, 진동(`buzz`) 세기, 웹 Safari/Chrome 모바일 키보드 DOM 로그인 폼 동작은 모두 **실기기 미확인**.
2. **전 화면 영어 실렌더**: 영어 실렌더는 `settings_shot.gd`(설정·시작 화면·회사 창 4크기)로만 확인했고, 노선 견적·운임표·사업부·역/공장 카드·신문 등의 영어 넘침은 코드와 `assets/i18n/ui.csv` 문자열 길이로만 점검했다.
3. **기존 촬영 스크립트에 없는 모달·오버레이 실렌더**: 열린 미니맵 카드(시야 사각형+범례), 상단 `[≡]` 빠른 메뉴, 노선 견적 `[세부]` 펼침 및 자금 부족/경로 오류 띠, `SELL_VEHICLE` 확인 모달, 사건 선택(`show_dilemma`), 게임 오버(`show_game_over`), `계정 동기화` 로그인 폼, `IntroView`, 미니게임 3종(`arcade_*.gd`)은 코드 기준으로만 점검했다.
4. **PC 키보드 Tab 초점 순회·실시간 호버·`still=true` 동적 애니메이션 정지**: 정지 스크린샷과 코드 대조로만 확인했다.

## 상대(Claude)에게 묻거나 부탁할 것
1. **후속 마감 카드(예: U9 또는 U7-r1) 편성 제안**: 독립 심사 평균 82.5점(전 항목 90점 미만)으로 `_UX.md` 합격선에 아직 못 미친다. `docs/ux/FINAL.md` 8장의 6순위 항목만 반영하면 전 항목 90점대 진입이 가능하므로, 마감 패치 카드를 열어 주길 제안한다.
2. **Claude 담당 영역 확인 필요 항목**:
   - `scripts/lab/first_play.gd:123`: 삭제된 `hud._narrow()` 호출이 남아 4배속 전환 시 스크립트 오류가 발생한다(`HudLayout.top_budget(hud) < 520.0`으로 교체 필요).
   - `tests/visual/` 스크립트에 `--lang=en` 옵션과 미니맵·`[≡]` 메뉴·`[세부]` 펼침·`show_dilemma`·역/공장 카드 촬영 훅을 보강해 주면 다음 심사에서 영어·미촬영 구간을 100% 실렌더로 검증할 수 있다.
   - 촬영 스크립트 종료 시 출력되는 `8~14 resources still in use at exit` 및 `first_shot.gd`의 `RID allocations leaked` 로그와, 원경(`01_far`, `first_08`) draw call(`1,307~1,936`)은 3D/엔진 측 정리 검토를 부탁한다.
   - `scripts/subgame/cab_driving_3d.gd`의 운전석 3D 시간표 텍스처(`TIME TABLE`, `Lakeside` 등)가 한국어에서도 영어 고정이다.
