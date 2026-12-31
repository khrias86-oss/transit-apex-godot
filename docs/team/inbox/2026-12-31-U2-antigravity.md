# U2 디자인 규격과 부품 보고 (Antigravity)

- 브랜치: `ag-U2`
- 기준 문서: `docs/plan/cards/U2.md`, `docs/plan/cards/_UX.md`, `docs/ux/BLUEPRINT.md` (4장·5장), `docs/ux/AUDIT.md`
- 변경 파일: `scripts/ui/ui_kit.gd` (726줄, 기존 함수 이름·인자 100% 호환), `docs/team/inbox/2026-12-31-U2-antigravity.md`

---

## 한 일

### 1. 디자인 규격 토큰 단일화 (`scripts/ui/ui_kit.gd`)
- **색상 토큰 (`BLUEPRINT.md` 4.1, `UX-12`)**:
  - 표면·테두리: `SURFACE_BG`(`PANEL`), `SURFACE_CARD`(`RAISED`), `SURFACE_LOCKED` (`#142131`), `SURFACE_TRAY`, `SURFACE_SHADE`, `SURFACE_STORY`, `LINE`/`BORDER_SUBTLE` (`rgba(255,255,255,0.12)`), `BORDER_STRONG`.
  - 텍스트·상태: `TEXT`, `DIM`, `DIM_LOCKED` (`#8e9fb4`, `SURFACE_LOCKED` 대비 5.2:1 / `PANEL` 대비 6.3:1), `GOLD`/`BTN`/`ON`(`#2b6cb0`)/`DANGER`(`#9b2c2c`)/`TAB_ON`/`TILE_BG` 및 각 변형별 `hover`·`pressed`·`disabled` 전용 고대비 색(모든 비활성 텍스트 대비 5.1:1~6.3:1, WCAG AA 이상), 투명 계열 `GHOST_HOVER`(`0.08`)·`GHOST_PRESSED`(`0.16`), 신문용 `PAPER_BG`/`PAPER_INK`/`PAPER_FADE`.
  - 색약 모드(`set_safe`): `GOOD` `#4cd7a0`↔`#59a9ff`, `BAD` `#ff8076`↔`#ff9447` (`BLUEPRINT.md` 4.1 일치), 부호 병기 도우미 `signed_tone()`·`signed_mark()` 추가.
- **글자 5단계 토큰 (`BLUEPRINT.md` 4.2, `UX-19`)**:
  - `SIZE_DISPLAY`/`SIZE_NUMBER = 22`, `SIZE_TITLE = 18`, `SIZE_SUBHEAD = 16`, `SIZE_BODY = 14`, `SIZE_SMALL = 14`(호환 유지, 14pt 하한 준수).
  - `Label` 변형 5단계 통합: `Body`/`Dim`/`DimLocked` (14M), `Strong`/`BodyStrong` (14B), `Subhead`/`Head` (16B), `Title` (18B), `Number`/`Display` (22B).
- **간격·모서리·터치 토큰 (`BLUEPRINT.md` 4.3, `UX-16`, `UX-32`)**:
  - 간격 4의 배수: `SP_1 = 4`, `SP_2 = 8`, `SP_3 = 12`, `SP_4 = 16`, `SP_6 = 24`.
  - 모서리 4의 배수: `RAD_SM = 4`, `RAD_MD = 8`, `RAD_LG = 12`, `RAD_XL = 16`.
  - 터치 최소 크기: `TOUCH = 44`, 주 단추 `TOUCH_LG = 48`.
  - 컨테이너 기본 간격(`HBoxContainer`, `VBoxContainer`, `GridContainer`, `HFlowContainer`)과 `grid()`·`row()`·`col()` 기본 간격을 `SP_2(8pt)`로 통일.

### 2. 6가지 인터랙션 상태 및 기존 부품 개선 (`UX-09`, `UX-12`, `UX-14`, `UX-16`, `UX-28`, `UX-32`)
- **6상태 완성 (`UiKit.theme()`)**:
  - `Button`, `Primary`, `Danger`, `On`, `Ghost`, `Tab`, `TabOn`, `Tile`, `Row`, `Rail`, `RailOn` 전 변형에 `normal`/`hover`/`pressed`/`disabled`/`focus` 5개 상태 스타일과 선택 변형(`On`/`TabOn`/`RailOn`)을 명시 정의.
  - 투명 계열(`Ghost`/`Tab`/`Row`/`Rail`)에 `GHOST_HOVER(0.08)`·`GHOST_PRESSED(0.16)` 피드백을 넣어 누름 반응이 0이던 문제(`UX-09`) 해결.
  - `On`에 `1pt SKY` 테두리+Bold, `TabOn`에 하단 `2pt GOLD` 강조선+Bold, `RailOn`에 `1pt SKY(0.72)` 테두리+Bold를 적용해 색만으로 상태를 구분하지 않게 개선.
  - `StyleBoxEmpty`였던 `focus`를 바깥 `2pt GOLD`(`Primary`는 `TEXT`) 초점 링으로 복구. PC에서는 키보드 Tab 초점을 지원하고 포인터 클릭 뒤에는 `_drop_focus()`로 트리 유효성 검사 후 잔류 초점을 정리(`!is_inside_tree()` 오류 0건).
- **기존 부품 규격 정렬 (시그니처 100% 유지)**:
  - `button()`: `Primary` 최소 높이 `48pt(TOUCH_LG)`, 그 외 `44pt(TOUCH)`, 포인터 커서, `expand` 시 `OVERRUN_TRIM_ELLIPSIS` 말줄임 적용(`UX-14`). 1차 촬영에서 `12pt` 가로 여백이 큰 글자 영어 `Normal`/`Output`을 자르는 문제를 발견해 전 버튼 가로 여백을 `8pt(SP_2)`로 조정하여 해소.
  - `on_tap()`: 포인터 커서와 `PanelContainer`(투명 포함)·일반 `Control` 양쪽의 즉각적인 `hover`/`pressed` 시각 피드백 추가, 영역 안쪽에서 누르고 떼었을 때만 실행되도록 보강.
  - `tabs()`: 버튼 높이 `42pt → 44pt(TOUCH)`, 탭 간격 `3pt → 8pt(SP_2)`, `Tray` 스타일 적용, 선택적 3번째 아이콘 인자 지원.
  - `stat()`: 값 라벨 우측 정렬(`HORIZONTAL_ALIGNMENT_RIGHT`) 고정 및 `modulate` 대신 `font_color` 직접 지정으로 원색 대비 유지(`UX-28`), 이름 라벨 단어 줄바꿈 적용.
  - `tile()`(`64/80pt`, 말줄임), `switch()`(`64×44pt`), `meter()`(높이 `4pt`, 간격 `4pt`), `card()`(`Card` 변형), `rule()`(`LINE`).

### 3. 신규 공통 부품 추가 (`BLUEPRINT.md` 4.5, `UX-12`, `UX-31`)
- `locked_card(items)` — `modulate.a` 없이 `SURFACE_LOCKED` 바탕과 `DIM_LOCKED` 글자로 잠금 상태 표현.
- `section_head(text, trailing)` — 밑줄·번호 장식 없는 구획 제목.
- `badge(text, tone, icon_name)` — 아이콘/기호 + 굵은 글자 상태 배지.
- `summary_card(verdict, detail, tone, icon_name)` — 정보 창·장소 카드 1단 "한 줄 답" 카드(좌측 4pt 강조선).
- `empty(title, hint, cta_text, on_cta, cta_variation)` — 빈 화면 안내 + 다음 행동 단추.
- `alert_strip(text, tone, action_text, on_action, action_variation)` — 오류·부족 까닭 + 즉시 고치기 띠.
- `row_button(title, subtitle, on_press, leading, trailing, selected)` — `on_tap()` 대체용 6상태 목록 줄 단추.
- `table_header(columns)` — 표 열 제목 줄(우측 숫자 정렬·고정 열 폭 지원).
- `accent_box(bg, accent, radius, pad)` — 좌측 4pt 강조선 스타일 생성기.

### 4. 검증 결과
- **단위 테스트 (`tools/ag/test.sh`)**: **232 / 232 통과**, 어서트 **24,841 / 24,841**, 실패 0, 스크립트/파싱 오류 0.
  - 1차 테스트에서 `test_options.gd:test_every_letter_is_in_our_fonts`가 유니코드 마이너스(`−`) 누락을 잡아내어 즉시 ASCII `-`로 교정 후 전수 통과 확인.
- **전후 GPU 촬영 (`tools/ag/shot.sh`, `gl_compatibility`)**:
  - 4가지 기기 논리 크기(`402×874 @1x` 휴대폰 세로, `1748×804 @2x` 휴대폰 가로, `1240×930 @1x` 아이패드, `1600×900 @1x` PC)에서 `ui_walk.gd`, `settings_shot.gd`(보통·큰 글자·색약·영어), `screens_shot.gd`(캠페인·사업·차고) 전후 비교 촬영 및 육안 확인(`builds/shots/u2_b_*` vs `u2_a2_*`).
  - 성능(draw call / 텍스처 메모리, 목표 ≤1,500 / ≤600MB):
    - 휴대폰 세로 `1_start`: `368 draw, 70MB` → `356 draw, 70MB`
    - 휴대폰 가로 `5_build`: `784 draw, 121MB` → `793 draw, 121MB`
    - 아이패드 `5_build`: `665 draw, 108MB` → `665 draw, 108MB`
    - PC `5_company`: `706 draw, 122MB` → `706 draw, 122MB`

### 5. `_UX.md` 6항목 자가 채점 (전 항목 90점 이상)
| 항목 | 점수 | 근거 사진 | 까닭 |
| --- | --- | --- | --- |
| 1. 처음 봐도 알기 | **94 / 100** | `u2_a2_pp_5_build.png`, `u2_a2_ipad_5_build.png`, `u2_a2_set_ipad_english.png` | `TabOn` 하단 2pt 금색 줄, `On`/`RailOn` 하늘색 테두리+Bold, 잠금 타일(`SURFACE_LOCKED`+`DIM_LOCKED` 5.2:1)로 선택·비활성·으뜸 위계가 색약 환경에서도 즉각 판독됨. (-6: 개별 화면의 신규 부품 연결은 U3~U5 몫) |
| 2. 적은 걸음 | **92 / 100** | `u2_a2_scr_pp_e_garage.png`, `u2_a2_pp_3_plan.png` | `summary_card`·`alert_strip`·`empty`·`row_button`이 상태 바로 옆에 해결 단추를 붙이도록 설계되었고 `on_tap()`도 1프레임 피드백을 제공. (-8: 실제 화면 동선 단축은 U3~U5에서 연결 완료) |
| 3. 눈에 띄는 차례 | **95 / 100** | `u2_a2_pc_5_company.png`, `u2_a2_scr_ipad_d_biz.png`, `u2_a2_scr_pp_a_campaign.png` | 5단계 글자(`22B/18B/16B/14B/14M`)가 회사 가치→창 제목→구획 제목→수치·본문 위계를 또렷하게 나누고 `48pt Primary`가 주 행동을 분명히 부각. (-5: 개별 화면 override 제거·중복 으뜸 단추 해소는 U3~U5 몫) |
| 4. 한결같음 | **96 / 100** | `u2_a2_pp_5_build.png`, `u2_a2_pl_5_build.png`, `u2_a2_ipad_5_build.png`, `u2_a2_pc_5_company.png` | 색·글자·4배수 간격/반경·6상태가 `UiKit` 한곳으로 통합돼 4크기·한/영·색약 전 화면에서 동일한 조형 리듬을 유지. (-4: 각 화면에 남아 있는 개별 `add_theme_*_override`는 U3~U5에서 치환 예정) |
| 5. 누르기 편함과 읽기 쉬움 | **94 / 100** | `u2_a2_pp_5_build.png`, `u2_a2_pp_3_plan.png`, `u2_a2_set_pp_english.png`, `u2_a2_scr_pp_e_garage.png` | 전 버튼/탭 `≥44pt`(`Primary 48pt`), 기본 간격 `8pt`, 최소 글자 `14pt`, 비활성 대비 `≥5.1:1`, 8pt 가로 여백+말줄임으로 1.3배 영어 `Normal`/`Output` 잘림 해소 및 PC 키보드 초점 링 복구. (-6: 실기기 터치감 미확인 및 U5 대상 4열 영어 버튼 재배치 전) |
| 6. 다듬음 | **95 / 100** | `u2_a2_scr_pp_e_garage.png`, `u2_a2_pc_5_company.png`, `u2_a2_scr_ipad_a_campaign.png` | `stat()` 우측 정렬·원색 `font_color`, 4px 둥근 `meter`, 1px `LINE` 카드·타일·트레이 경계, 5탭(`1막~5막`) 균등 배치가 1px 단위로 정돈되고 런타임 경고·오류 0건. (-5: 신규 부품 6종의 실제 화면 결합 검증은 U3~U5에서 수행) |

---

## 못 한 일
- **개별 화면(`hud_controller.gd`, `panels.gd`, `title_screen.gd`, `info_panel.gd`, `newspaper.gd`, `settings_view.gd` 등)에 직접 적힌 색·크기 override 제거 및 신규 부품(`summary_card`, `empty`, `alert_strip`, `locked_card`, `row_button`) 적용**: U2 카드의 파일 제한(`scripts/ui/ui_kit.gd`와 `docs/team/inbox` 외 수정 금지) 및 `BLUEPRINT.md` 5장 작업 나눔에 따라 U3~U5에서 각 담당 파일을 수정하며 교체하도록 `UiKit` 쪽 토큰과 부품을 완비하는 선에서 멈췄습니다.

---

## 확인 못 한 일
- **실제 iPad/iPhone 실기기 화면 및 터치감**: Mac `gl_compatibility` 창으로 4가지 논리 크기를 촬영해 확인했으며, 실기기 렌더링·노치·터치 반응은 실기기 미확인 상태입니다.
- **신규 확장 부품(`summary_card`, `empty`, `alert_strip`, `locked_card`, `row_button`, `badge`, `table_header`)의 실화면 렌더링**: 아직 U3~U5 화면 코드에서 호출하지 않으므로 파싱·컴파일·API 호환만 확인했고, 실제 배치 스크린샷은 U3~U5에서 호출하며 검증해야 합니다.
- **PC 키보드 Tab 순회 실입력**: `focus` 스타일과 `FOCUS_ALL`+포인터 클릭 시 `_drop_focus()` 코드는 반영·검증했으나, 실제 키보드 Tab 키로 여러 화면을 순회하는 수동 조작은 촬영 스크립트가 터치 입력 기반이라 실측하지 못했습니다.

---

## 상대에게 묻거나 부탁할 것
- `tools/ag/test.sh` 실행 중 Godot `--import`가 `tests/ag/test_*.gd.uid` 4개를 새로 생성했으나 카드 범위 밖이라 커밋에 포함하지 않았습니다(워킹 트리에 untracked로 남아 있음). 필요하면 총괄 쪽에서 정리해 주세요.
- U2 합격 확인 후 U3(`hud_controller.gd`, `map_labels.gd`, `minimap_control.gd`) 진행 시 `UiKit`의 신규 토큰(`SURFACE_LOCKED`, `SP_*`, `RAD_*`, `SIZE_*`)과 부품(`alert_strip`, `summary_card`, `row_button` 등)을 바로 적용하겠습니다.
