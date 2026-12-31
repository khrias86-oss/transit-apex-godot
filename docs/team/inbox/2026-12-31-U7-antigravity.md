# U7 남은 흠 고치기 보고 (Antigravity)

- 브랜치: `ag-U7`
- 기준 문서: `docs/plan/cards/U7.md`, `docs/plan/cards/_UX.md`, `docs/ux/REVIEW.md`
- 고친 범위: `scripts/ui/`, `assets/i18n/ui.csv`, `docs/team/inbox/2026-12-31-U7-antigravity.md` (카드 범위 밖 파일 수정 없음)

---

## 한 일

`docs/ux/REVIEW.md`에 남아 있던 **20건의 모든 잔여 문제(심각도 3 8건 · 심각도 2 7건 · 심각도 1 5건)**를 심각한 차례로 전량 해결했습니다. 새 기능은 넣지 않았습니다.

### 1. 심각도 3 잔여 문제 8건 해결
1. **`UX-03` (시작 화면 토스트 침범 & 패널 위 `StoryBox` 겹침)** — `scripts/ui/hud_controller.gd`:
   - `_sync_story_exclusion()`에 `_panel.visible`과 `_plan.visible` 배타 조건을 추가하고, `toggle_panel()`/`close_panel()`/`_open_plan()`/`hide_plan()`에서 즉시 호출해 무역·주식·제조·사업 패널 위를 대화창이 덮지 않도록 막았습니다(`u7_post_scr_pp_d_trade.png`, `u7_post_scr_ipad_d_biz.png`).
   - `toast()`와 `_process()`에 `title.visible` 배타 조건을 추가해 시작 화면 상단 탭 위로 토스트가 다시 떠오르지 않도록 차단했습니다(`u7_post_scr_ipad_a_album.png`).
2. **`UX-10` (`TrendChart` 11pt 축 글자 & 운임표 영어 화물명 76pt 잘림)** — `scripts/ui/trend_chart.gd`, `scripts/ui/info_panel.gd`:
   - `TrendChart` 축 글자 크기를 `11` → `UiKit.SIZE_BODY`(`14pt`)로 올리고, 왼쪽 여백 `64pt`·위 `12pt`·아래 `36pt`·최소 높이 `152pt`로 4의 배수에 맞췄습니다.
   - `InfoPanel._fare()`에서 영어 환경 좁은 폭(`< 420pt`)이나 4개 이상 수단의 좁은 화면(`< 380pt`)에서는 화물명 전체를 1줄(`44pt` 단추) + 수단별 운임을 2줄 카드형으로 전환하고, 상단 수단 열 제목에 카드 안쪽과 같은 `SP_3`(`12pt`) 좌우 여백을 맞춰 1px까지 정렬했습니다(`u7_post2_menu_pp_11_fare.png`, `u7_post2_menu_ipad_11_fare.png`). 넓은 표에서는 화물 열 폭을 `120pt`(영) / `88pt`(한)로 확장했습니다.
3. **`UX-14` (휴대폰 세로 큰 글자 영어 하단 도크 `Comp`/`Busine` 잘림)** — `scripts/ui/hud_layout.gd`, `assets/i18n/ui.csv`:
   - `UI_TAB_COMPANY_SHORT`(`회사`/`Firm`), `UI_TAB_BIZ_SHORT`(`사업`/`Biz`) 키를 추가하고, 세로 좁은 폭(`s.x < 420pt`)에서 하단 도크 라벨에 적용해 큰 글자(`size=2`, `340pt`) 영어에서도 `Lines | Build | Firm | Biz | World`가 잘림 없이 표시됩니다(`u7_post_set_pp_panel_big.png`).
   - 추가 검수 중 확인된 아이패드 패널 열림 시 상단 바 `[≡]` 경계 근접 문제도 `HudLayout.sync_top_density()`의 `compact` 전환 임계값을 `460 → 520pt`로 조정해 해소했습니다(`u7_post2_menu_ipad_11_fare.png`, `u7_post2_menu_ipad_09_info.png`).
4. **`UX-33` (시작 화면 `이어서 하기` 연도 항상 `1950년` 고정 버그)** — `scripts/ui/title_screen.gd`:
   - 존재하지 않는 `state.get("date", {})` 대신 `int(hud.engine.state.get("year", 1950))`을 직접 읽도록 수정했습니다.
5. **`UX-34` (음소거 시 시작 화면 `설정` `Primary` 2개 중복)** — `scripts/ui/music_panel.gd`, `scripts/ui/settings_view.gd`:
   - `MusicPanel.fill()`에 `in_title: bool = false`를 추가하고 시작 화면 내부에서는 `UI_MUSIC_UNMUTE`를 `"On"`으로 낮춰 단일 `Primary` 원칙을 지켰습니다.
6. **`UX-35` (차고 모달 자금 부족 시 교체·구입 단추 비활성화 누락)** — `scripts/ui/hud_modals.gd`:
   - `open_garage()`에서 `swap_cost > cash`면 `LINE_RENEW` 단추를 `.disabled = true` 및 일반 변형으로 내리고, `buy_cost > cash`면 `BUY_VEHICLE` 단추를 `.disabled = true`로 막았습니다.
   - 부족 경고 띠에 즉시 `$100K 빌리기`(한도 충분 시, 빌린 뒤 차고 모달 즉시 갱신) 또는 `자금` 창 바로가기 단일 `Primary` 단추를 붙여 막힘 없이 해결하도록 보강했습니다.
7. **`UX-36` (임원 2명+ 계약 만료 임박 시 `연장` `Primary` 다중 중복)** — `scripts/ui/business_panel.gd`:
   - 만료 임박순 정렬된 임원 목록에서 가장 급한 1명만 `Primary`(`primary_used` 플래그)를 주고 나머지 `연장` 단추는 `"On"`으로 낮췄습니다.
8. **`UX-37` (임시 `_l`/`_t` 하드코딩 한/영 문자열 166곳 `assets/i18n/ui.csv` 이관)** — `assets/i18n/ui.csv`, `panels.gd`, `place_card.gd`, `business_panel.gd`, `info_panel.gd`, `hud_controller.gd`, `plan_bar.gd`, `hud_modals.gd`, `goal_hud.gd`:
   - 5개 파일에 남아 있던 임시 `_l()`/`_t(ko, en)` 헬퍼를 모두 제거하고 정식 번역 키로 `assets/i18n/ui.csv`에 등록해 `tr()`로 통일했습니다.
   - 이관 중 `info_panel.gd`의 영어 인자 순서 뒤바뀜 2곳(`UI_INFO_CHAIN_MAP`, `UI_INFO_TOWNS_LINKED`)도 함께 교정했습니다.

### 2. 심각도 2 잔여 문제 7건 해결
- **`UX-13` / `UX-19` / `UX-20` (`IntroView`, `VehiclePhoto`)** — `scripts/ui/intro_view.gd`, `scripts/ui/vehicle_photo.gd`:
  - `IntroView`에 모바일 안전 영역(`_margins()`)을 적용하고, 하드코딩 `26pt`를 5단계 규격 `"Display"`(`22B`)로 통합했으며, `Options.read("still")` 켜짐 시 문구 깜빡임·배경 확대·전환 모션을 정지했습니다.
  - `VehiclePhoto._process()`에 `not bool(Options.read("still"))` 조건을 추가해 흔들림 줄이기 시 3D 회전을 멈춥니다.
- **`UX-24` (1인칭 운전 경적 스피커 단독 아이콘)** — `scripts/ui/drive_overlay.gd`, `assets/i18n/ui.csv`:
  - `UI_HORN`(`경적`/`Horn`) 라벨을 아이콘과 함께 표시하고 `제동` 위 우측 열(`112×48pt`, 8pt 간격)에 정렬했습니다(`u7_post_walk_pp_7_drive.png`). 언어 변경 시 라벨도 갱신되도록 `DriveOverlay.restyle()`을 연결했습니다.
- **`UX-25` (한국어 경쟁사 `Newway Transport` 영문 잔존 & `Trans Empire` 불일치)** — `assets/i18n/ui.csv`, `scripts/ui/title_screen.gd`:
  - `assets/i18n/ui.csv`에 `Newway Transport,새길운송,Newway Transport` 키를 추가해 `scripts/main.gd`를 건드리지 않고도 `Names.company()`를 통해 전 화면(경쟁사·회사 정보·연혁·신문·시작 화면)에서 한국어 회사명이 일관 표시되게 해결했습니다(`u7_post_menu_pp_07_co_rivals.png`).
  - `UI_GAME_NAME`을 `TRANSIT APEX`로 통일했습니다(`u7_post_set_pp_english.png`, `u7_post_scr_ipad_a_album.png`).
- **`UX-38` (`hud_controller.gd` 1,833줄 → 800줄 이하 분리)** — `scripts/ui/hud_controller.gd`, `hud_layout.gd`, `plan_bar.gd`, `hud_modals.gd`, `goal_hud.gd`:
  - 기존 공개 메서드·시그널·필드 이름을 100% 유지하면서 4개 모듈로 분리해 `hud_controller.gd`를 **1,833줄 → 770줄**로 줄였습니다. 현재 `scripts/ui/`의 모든 파일이 786줄 이하입니다.

### 3. 심각도 1 잔여 문제 5건 해결
- **`UX-18` (아이콘 의미 중복/부자연스러움)** — `scripts/ui/business_panel.gd`, `scripts/ui/info_panel.gd`, `scripts/ui/hud_layout.gd`:
  - `은행`을 플로피 디스크(`save`) 대신 고전 건물(`station`), `상품 거래`를 `truck`, `산업 사슬`을 연결 기호(`line`), 하단/우측 `사업` 레일을 `station`으로 구분해 `건설`·`사업`·`제조와 기술`·`산업 사슬`이 서로 다른 아이콘을 씁니다(`u7_post_scr_ipad_d_biz.png`, `u7_post_menu_ipad_09_info.png`).
- **`UX-22` (`MusicPanel` 3단 구조 & 재즈 곡 버튼 우측 정렬)** — `scripts/ui/music_panel.gd`:
  - `[1단 summary_card → 2단 재생·방식 카드 → 3단 section_head + 카드 곡 목록]`으로 통일하고, 재즈 장르 라벨 폭을 `112pt` 우측 정렬로 고정해 모든 곡 버튼 우측 끝선을 1px까지 맞췄습니다(`u7_post_menu_pp_11_music.png`, `u7_post_menu_ipad_11_music.png`).
- **`UX-32` (비-4배수 잔존 정리)** — `trend_chart.gd`, `info_panel.gd`, `business_panel.gd`, `hud_modals.gd`, `title_screen.gd`, `drive_overlay.gd`, `medal_dot.gd`, `line_mark.gd`:
  - `150→152`, `130→132`, `14/6→12/8`, `3→4`, `10→12`, `34→36`, `30→32`, `26→28`, `50/54→52/56`, `78→80`, `290×214→288×216` 등 남은 비-4배수를 모두 4배수로 통일했습니다.
- **`UX-39` (`-$0` 음수 0원 표기 & 제조 빈 화면 중복)** — `scripts/ui/panels.gd`, `scripts/ui/info_panel.gd`, `scripts/ui/business_panel.gd`:
  - 유지비·이자·월급 합계가 `0`일 때 `-$0` 대신 `$0`을 출력합니다(`u7_post_set_ipad_panel_big.png`, `u7_post_set_pc_panel_big.png`).
  - `제조와 기술` 빈 화면의 중복 `summary_card`를 제거해 단일 `empty` 카드와 `공장 세우기` CTA·`지도에서 공장 찾아보기`가 휴대폰 46% 시트 첫 화면에 모두 보이게 정리했습니다(`u7_post_scr_pp_d_mfg.png`).
- **`UX-40` (시작 화면 `설정 → 설정` 이중 탭)** — `scripts/ui/title_screen.gd`, `assets/i18n/ui.csv`:
  - `UI_T_DISPLAY_AUDIO`(`화면·소리`/`Display & audio`)를 추가해 `설정` 묶음 내부 첫 탭의 단어 반복을 없앴습니다(`u7_post_set_pp_english.png`).

### 4. 검증 결과
- **단위 시험 (`tools/ag/test.sh`)**: **232 / 232 통과**, 어서트 **25,023 / 25,023**, 스크립트·파싱 오류 **0건** (`test_every_letter_is_in_our_fonts` 포함 전량 통과).
- **4크기·2언어 GPU 전후 촬영 (`tools/ag/shot.sh`, `gl_compatibility`)**:
  - 변경 전: `builds/shots/u7_pre_set_{pp,pl,ipad,pc}_*.png`
  - 변경 후: `builds/shots/u7_post_set_{pp,pl,ipad,pc}_*.png`, `u7_post_scr_{pp,ipad}_*.png`, `u7_post_walk_{pp,pl,ipad,pc}_*.png`, `u7_post_menu_{pp,ipad}_*.png`, `u7_post_renew_pp_*.png`, 1px 다듬음 최종 확인 `u7_post2_menu_{pp,ipad}_*.png`, `u7_post2_set_ipad_*.png`.
  - 주요 장면 draw call: 휴대폰 세로 `294~882`, 휴대폰 가로 `494~661`, 아이패드 `468~1,026`, PC `492~652`, 텍스처 메모리 `70~126MB` (예산 `draw ≤ 1,500`, `tex ≤ 600MB` 이내. `menu_shot`의 끝까지 축소 `00_pinching`/`01_far`는 3D 세계 범위로 기존과 동일).

---

## 못 한 일

- `tests/visual/reel.gd:210, 586`의 영상용 `"Trans Empire"` 문자열 및 `scripts/main.gd:46`의 초기 `company_name` 전달은 카드의 허용 파일 범위(`scripts/ui/`, `assets/i18n/ui.csv`) 밖이라 수정하지 않았습니다. 다만 `assets/i18n/ui.csv`에 `Newway Transport` 번역 키를 등록해 실제 게임 화면의 한국어 표기 문제(`UX-25`)는 완전히 해소했습니다.

---

## 확인 못 한 일

- **실제 iPhone / iPad 실기기 렌더링·노치·홈 인디케이터·터치감·프레임/발열**: Mac 창 촬영(`402×874 @1x`, `1748×804 @2x`, `1240×930 @1x`, `1600×900 @1x`)과 코드 대조만 수행했으며 실기기 미확인입니다.
- **운임표·노선 견적·사업·신문·차고의 영어 실렌더 촬영**: 기존 `tests/visual/`의 `ui_walk.gd`·`menu_shot.gd`·`screens_shot.gd`·`renew_shot.gd`는 `TranslationServer.set_locale("ko")`가 고정되어 있고 테스트 파일 수정이 금지되어 있어, 영어 실렌더는 `settings_shot.gd` 4크기(설정·시작 화면·회사 창·하단/우측 도크)로 확인하고 나머지 화면은 코드 및 `ui.csv` 길이 대조로 검증했습니다.
- **`IntroView` 실렌더 및 `still=true` 동적 정지 실촬영, 음소거 상태 시작 화면 `설정`, 임원 2명+ 만료 임박 상태, 자금 부족 차고 모달 실촬영**: 기존 시각 스크립트에 해당 상태 전이 단계가 없어 코드 정적 검수와 단위 시험으로 검증했습니다.

---

## 상대에게 묻거나 부탁할 것

1. `ag-U7` 변경분을 기준으로 독립 재채점(U6과 동일 6항목)과 `integration` 병합 여부를 판단해 주세요.
2. 원하시면 `tests/visual/` 스크립트에 `--lang=en` 옵션과 자금 부족 차고·음소거 설정·임원 만료 장면을 추가해 주시면 다음 검수에서 100% 실렌더 검증이 가능합니다.
3. `tools/ag/test.sh` 실행 중 `--import`가 생성한 범위 밖 untracked `.uid` 파일 5개(`scripts/models/people_models.gd.uid`, `tests/ag/test_*.gd.uid`)는 커밋에서 제외했습니다.
