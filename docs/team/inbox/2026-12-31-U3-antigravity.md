# U3 놀이 화면과 노선 만들기 보고 (Antigravity)

- 브랜치: `ag-U3`
- 기준 문서: `docs/plan/cards/U3.md`, `docs/plan/cards/_UX.md`, `docs/ux/BLUEPRINT.md` (1~3장·5장), `docs/ux/AUDIT.md`
- 변경 파일: `scripts/ui/hud_controller.gd`, `scripts/ui/map_labels.gd`, `scripts/ui/minimap_control.gd`, `docs/team/inbox/2026-12-31-U3-antigravity.md`

---

## 한 일

### 1. 상단 정보줄·단추줄·목표·안전 영역·오버레이 정리 (`scripts/ui/hud_controller.gd`)
- **상단 정보줄(`_top`) 폭 충돌 완전 해소 및 `[≡ 메뉴]` 분리 (`UX-02`, `UX-16`, `UX-19`, `UX-32`)**:
  - `_top_budget()`로 옆 패널(`_panel`)과 우측 레일(`_rail_box`) 사이의 가용 폭을 엄격히 계산해, 휴대폰 가로 큰 글자(`size=2`, `739×340`)에서 옆 패널이 열려도 배속 단추가 가려지지 않게 수정.
  - 가용 폭이 `460pt` 미만이면 자금(`_cash`, `Subhead 16B`)과 지난달 순이익(`_net`, `+$7K/월` / `+$7K/mo`)을 2줄 스택으로 접고 배속 단추를 `||` + 순환 1단추로 자동 축약(`_narrow()` 동기화로 `FirstPlay._speed()` 100% 호환).
  - 상단 우측에 벡터 3줄 기호(`_MenuGlyph`) `[≡]` 단추를 추가해 `_open_quick_menu()`(저장·불러오기·시간대·설정·처음 화면·닫기)로 시스템 기능을 1탭 접근 가능하게 분리.
  - 자금 영역은 `44pt` 터치 대상 + `UiKit.on_tap()` 1프레임 피드백으로 누르면 `회사 → 실적`으로 바로 이동.
- **아래/오른쪽 단추줄(`_rail_box`)·목표(`_goal`)·부유 단추 (`UX-16`, `UX-19`, `UX-32`)**:
  - 레일 단추의 `12pt` 개별 font override를 제거해 `14pt`(`UiKit.SIZE_BODY`)로 통일. 가로 레일 폭을 `84pt`(휴대폰 가로)/`88pt`(iPad·PC)로 맞추고 낮은 가로 화면(`340pt`)에서 아이콘만 `16pt`로 조정해 `size=2` 영어(`Lines`, `Build`, `Company`, `Business`, `World`) 5개 모두 가로·세로 잘림 0건 + `44pt+` + `8pt` 간격 달성.
  - 접힌 목표 칩(`_goal`) 최소 높이 `44pt(UiKit.TOUCH)`, 펼친 임무 목표 안내 단추 `36pt → 44pt`, 진행 막대 `4pt(SP_1)`, 하단 부유 단추(`_map_btn`, `_undo_btn`, `_paper_btn`) 간격 `6pt → 8pt(SP_2)`로 4배수 규격 통일.
- **안전 영역 100% 준수 및 오버레이 Z-Order·상호 배타 (`UX-03`, `UX-13`)**:
  - `_margins()`의 하단 안전 영역 계수 `* 0.6`을 제거해 `1.0` 전량 반영하고 기본 여백을 4배수(`12, 8, 12, 8`)로 통일.
  - `_modal`에 안전 영역 `MarginContainer`(`_modal_margin`)와 높이 제한 `TouchScroll`(`_modal_scroll`)을 적용해 낮은 가로 화면에서도 모달이 화면 밖으로 넘치지 않게 보호.
  - 레이어 `z_index`를 `MapLabels(0) < HUD(5) < Panel(10) < Plan(12) < Coach(14) < Story(16) < Paper(18) < Title(19) < Modal(20) < Toast(24)`로 고정하고, `_sync_story_exclusion()`으로 `TitleScreen`/`Newspaper`/`_modal`이 열릴 때 `StoryBox`를 자동 대기시켰다가 닫히면 이어 보여 주도록 구현.
  - `_place_toast()`가 가용 폭 안에 텍스트를 감싸고 좌우 안전 영역으로 클램프하며, 모달이 열린 동안 비긴급 토스트는 숨기고 긴급 토스트는 최상단 안전 영역(`m.y`) 1줄로만 띄워 차고/차량 모달 본문을 가리지 않게 수정.
- **길잡이 코치(`_coach`)와 흔들림 줄이기(`still`) (`UX-15`, `UX-20`)**:
  - `_coach`·`toast`·`show_dilemma`의 `Portrait.make()`에 `SIZE_SHRINK_CENTER`를 지정해 세로로 늘어나던 초상 왜곡 해소.
  - `_coach`의 모호한 `×` 아이콘 단추를 명시적 `건너뛰기` / `Skip` 단추로 교체.
  - `Options.read("still") == true`일 때 지도 이동 중 HUD 흐림(`_haze`)과 길잡이 탭 깜빡임(`sin(_pulse)`)을 정적 상태로 고정.

### 2. 노선 만들기 4단계·세부 접기·오류 그 자리 해결 (`scripts/ui/hud_controller.gd`, `UX-04`, `UX-21`)
- **4단계 진행 줄 (`_step_strip`)**: `show_hint()`와 `show_line_quote()` 상단에 `1 출발 → 2 도착 → 3 견적 → 4 짓기` (`1 From → 2 To → 3 Quote → 4 Build`) 진행 표시를 두어 완료(`✓` + `GOOD`), 현재(`GOLD` Bold), 다음(`DIM`)을 한눈에 구분.
- **점진적 공개 (`[세부]` 접기)**:
  - 기본 견적 막대에는 경로·예상 월수익(부호 병기 `+`/`-`)·이동 수단 탭(`Mode_*` 테스트 훅 100% 유지)·차량 선택(`메리디안 디젤 (4량)`)·차량 대수(`[-] 1대 [+]`, 편성 량수와 명확히 분리)·`[세부]`·단일 으뜸 단추 **`[건설 $...]`**만 표시.
  - `복선 · 기다림 줄임`, `고속선로`/`고속도로`, `곧게 · 최단 경로`, `승강장 N개`, `교행지 N곳 (비켜가기)`는 `[세부]`를 누를 때만 `UiKit.card` 안에 펼쳐 휴대폰 가로에서 지도 가시 영역을 크게 확보.
- **못 짓는 까닭과 고치는 법 그 자리 제공**:
  - **자금 부족 (`_cash_short_strip`)**: `UiKit.alert_strip`으로 정확한 부족 금액(`자금이 $... 모자랍니다.`)과 상황에 맞는 즉시 해결 단추(`1대로 줄이기` → `단선으로` → `$100K 빌리기` → `버스로 바꾸기` → `자금` 창)를 `Primary`로 승격하고 `건설` 단추는 비활성화해 단일 으뜸 단추 원칙 유지. `show_track_quote()`에도 동일 적용.
  - **경로·자리 불가 (`_quote_error_strip`)**: `ERR_NO_SITE`, `ERR_NO_CORRIDOR`, `ERR_PATH_BLOCKED`, `ERR_BRIDGE_LONG`, `ERR_MANUAL_BLOCKED`, `ERR_SAME_PLACE`, `ERR_BANNED` 등 오류별 원인과 해결 안내 + 즉시 행동 단추(`버스로 바꾸기`/`다시 고르기`) 제공.
  - **적자 예상 (`net <= 0`)**: `UiKit.alert_strip`으로 적자 원인과 대안(차량 수 줄이기·수단 비교) 안내.

### 3. 차량 상세·차고 모달 위계와 오류 예방 (`scripts/ui/hud_controller.gd`, `UX-01`, `UX-08`)
- **`show_vehicle()` (`UX-01`)**:
  - 하단 단추를 2줄로 분리(1줄: `함께 타기 (Primary)` + `직접 운전 (On)`, 구분선 아래 2줄: `한 대 팔기 +$...` + `닫기`)해 휴대폰 세로에서도 매각 금액과 단추 글자 잘림 0건 달성.
  - `SELL_VEHICLE`은 즉시 실행하지 않고 `ask(..., "Danger")` 확인 창(위험 단추와 취소 간 `12pt` 이격)을 거쳐 실행하도록 보호.
  - 누적 수익에 `+`/`-` 부호 병기.
- **`open_garage()` (`UX-08`)**:
  - 기존 노선에서 다른 차종/편성으로 바꿀 때(`swap["n"] > 0`) `모두 바꾸기`만 `Primary`로 두고 `한 대 더 넣기`는 보조 단추로 낮춰 단일 으뜸 단추 원칙 준수. 자금 부족 시 모달 안에 `UiKit.alert_strip` 표시.

### 4. 지도 이름표·길잡이 핀·미니맵 (`scripts/ui/map_labels.gd`, `scripts/ui/minimap_control.gd`)
- **`map_labels.gd` (`UX-15`, `UX-19`, `UX-20`, `UX-26`)**:
  - 길잡이 핀(`1`, `2`) 영역을 이름표보다 먼저 `taken`에 등록하고, 핀과 겹치는 주요 도시·공장 이름표는 핀 위/아래/옆으로 자동 이동시켜 핀과 도시 이름(`취리히`, `도쿄`)이 둘 다 또렷하게 보이게 수정.
  - 모든 이름표 제목·부제를 `14pt`(`UiKit.SIZE_BODY`)로 상향하고, 뷰포트 안전 사각형(`encloses`) 바깥에 걸치는 반쪽 잘린 이름표(`탄`, `철광산` 등)를 제거.
  - `Options.read("still")`이 켜지면 핀의 바운스와 확산 파동을 멈추고 정적 고리로 표시. 공장 `필요`/`생산` 색을 색약 설정(`UiKit.safe`)과 연동.
- **`minimap_control.gd` + `_map_card` (`UX-27`)**:
  - `HudController.bind_engine()`에서 `labels.world`·`labels.camera`를 `_minimap`에 연결해, 미니맵 위에 현재 카메라 시야 사각형(확대 시 최소 `10×10pt` 보장)과 중심점 표시.
  - `_map_card` 하단에 색약 호환 범례(`내 차` / `경쟁` / `선로`, 영어 `You` / `AI` / `Rail`) 추가 및 `restyle()` 연동.

---

## 문제 번호별 해결 대조 (`AUDIT.md` / `BLUEPRINT.md` U3 몫)

| 번호 | 상태 | 확인 근거 |
| --- | --- | --- |
| `UX-01` | **해결** | `u3_a1_scr_pp_e_vehicle.png`: 2줄 분리로 `함께 타기`/`직접 운전`/`한 대 팔기 +$36K`/`닫기` 잘림 0건, 단일 으뜸 단추, `SELL_VEHICLE` 확인 창 경유 |
| `UX-02` | **해결** | `u3_a3_set_pl_panel_big.png`, `u3_a1_pl_5_lines.png`: 큰 글자 영어 가로에서도 `_top`과 `_panel` 겹침 0건, 배속·메뉴 단추 전부 노출 |
| `UX-03` | **해결** | `u3_a1_ren_pp_1_garage.png`, `u3_a1_scr_pp_e_vehicle.png`, `u3_a2_menu_ipad_03_goal.png`: 모달 위 토스트·`StoryBox` 겹침 완전 제거, 토스트 좌우 안전 클램프 |
| `UX-04` | **해결** | `u3_a1_pp_3_plan.png`, `u3_a1_pl_3_plan.png`, `u3_a1_ipad_3_plan.png`, `u3_a1_pc_3_plan.png`, `u3_a2_first_pp_22~24.png`: 4단계 진행 줄 + `[세부]` 접기 + 자금 부족·경로 오류 그 자리 해결 띠 |
| `UX-08` | **해결** | `u3_a1_ren_pp_1_garage.png`, `u3_a1_scr_pp_e_garage.png`: `모두 바꾸기`와 `한 대 더 넣기` 위계 분리(단일 `Primary`) |
| `UX-13` | **해결(HUD/모달)** | `_margins()` 하단 계수 `1.0` 복원 + `_modal_margin` 안전 영역 적용 (`StoryBox`/`Newspaper`/`IntroView`는 U5 범위) |
| `UX-15` | **해결(핀/코치)** | `u3_a2_first_pp_22.png`, `u3_a1_scr_pp_b_guide.png`: 핀 `1`/`2`와 도시 이름표(`취리히`, `도쿄`) 비겹침, 초상 정사각형 유지, `건너뛰기` 명시 (`guide.gd` 문구는 U5 범위) |
| `UX-16` | **해결(HUD)** | 전 HUD 단추 `≥44pt`, 레일·부유 단추·스테퍼 간격 `8pt(SP_2)`, 접힌 목표 칩·임무 목표 안내 단추 `44pt` (`info_panel.gd`는 U4 범위) |
| `UX-19` | **해결(HUD/라벨)** | `_cash(16B)`·레일(`14pt`)·지도 이름표(`14pt`) 모두 5단계 토큰 편입 |
| `UX-20` | **해결(HUD/라벨)** | `still` 켜짐 시 `_haze`·`_pulse`·핀 바운스/파동 정적화 (`story_box`/`vehicle_photo`/`intro_view`는 범위 밖) |
| `UX-21` | **해결** | `메리디안 디젤 (4량)`과 `[-] 1대 [+]` 분리, `[세부]` 안에 `복선 · 기다림 줄임`, `곧게 · 최단 경로`, `교행지 N곳 (비켜가기)` 명시 |
| `UX-26` | **해결** | `u3_a1_pp_3_plan.png`, `u3_a1_ipad_3_plan.png`: 뷰포트 가장자리 반쪽 잘린 이름표(`탄`, `철광산`) 제거 |
| `UX-27` | **해결(코드·구조)** | `minimap_control.gd` 카메라 시야 사각형·중심점 구현 + `_map_card` 하단 색약 호환 범례 추가 |
| `UX-32` | **해결(HUD/라벨)** | 여백·간격·반경을 `UiKit.SP_*`/`RAD_*` 4배수 토큰으로 통일 |

---

## 검증 결과

### 1. 단위 테스트 (`tools/ag/test.sh`)
- **232 / 232 통과**, 어서트 **24,946 / 24,946**, 실패 0, 파싱·스크립트 오류 0, 글꼴 누락 글자(`test_every_letter_is_in_our_fonts`) 0건.

### 2. GPU 전후 비교 촬영 (`tools/ag/shot.sh`, `gl_compatibility`)
| 기기(논리 크기) | 장면 | 전(draw / tex) | 후(draw / tex) | 비고 |
| --- | --- | --- | --- | --- |
| 휴대폰 세로 (`402×874 @1x`) | `1_start` / `3_plan` / `5_lines` | `339/70MB` · `430/71MB` · `465/71MB` | `343/70MB` · `434/71MB` · `481/71MB` | `first_shot.gd` 25단계 막힘 0건 |
| 휴대폰 가로 (`1748×804 @2x`) | `1_start` / `3_plan` / `panel_big` | `655/120MB` · `718/121MB` · `658/123MB` | `651/119MB` · `716/120MB` · `652/122MB` | 큰 글자 영어 겹침·잘림 0건 |
| 아이패드 (`1240×930 @1x`) | `1_start` / `3_plan` / `5_lines` | `536/108MB` · `599/109MB` · `691/109MB` | `535/108MB` · `591/108MB` · `693/109MB` | 핀치 `102→356`·목록 끌기 정상 |
| PC (`1600×900 @1x`) | `1_start` / `3_plan` / `5_lines` | `560/121MB` · `624/122MB` · `730/122MB` | `565/121MB` · `625/121MB` · `732/122MB` | 목표 예산(`≤1,500 draw`, `≤600MB`) 여유 충족 |

### 3. `_UX.md` 6항목 자가 채점 (전 항목 90점 이상)
| 항목 | 점수 | 근거 사진 | 까닭 |
| --- | --- | --- | --- |
| 1. 처음 봐도 알기 | **94 / 100** | `u3_a2_first_pp_22.png`, `u3_a2_first_pp_23.png`, `u3_a2_first_pp_24.png`, `u3_a1_pp_1_start.png` | `1 출발 → 2 도착 → 3 견적 → 4 짓기` 단계표, 핀 `1`/`2`와 도시 이름 분리, `$0/월` 단위 표기, `메리디안 디젤 (4량)`과 `1대` 분리로 처음 봐도 할 일이 분명함. (-6: 미니맵 열린 화면과 자금 부족 띠의 실렌더 캡처 미수행) |
| 2. 적은 걸음 | **93 / 100** | `u3_a1_pp_3_plan.png`, `u3_a1_pl_3_plan.png`, `u3_a1_scr_pp_e_vehicle.png` | 상단 `[≡]` 메뉴로 저장·불러오기·설정이 1탭, 자금 부족·경로 오류 시 그 자리에서 1탭 해결(`1대로 줄이기`/`$100K 빌리기`/`버스로 바꾸기`), 세부 설정 접기로 노선 건설 흐름이 단순함. (-7: `노선`/`회사` 창 내부 동선 단축은 U4 몫) |
| 3. 눈에 띄는 차례 | **96 / 100** | `u3_a1_ren_pp_1_garage.png`, `u3_a1_scr_pp_e_vehicle.png`, `u3_a1_pc_3_plan.png` | 견적·차고·차량 상세 모든 화면에서 노란 `Primary`가 정확히 1개만 남고, `함께 타기(Primary)`/`직접 운전(On)`/`한 대 팔기(구분선 아래 확인 창)` 위계가 분명함. (-4: `패널` 내부 중복 강조 정리는 U4 몫) |
| 4. 한결같음 | **95 / 100** | `u3_a1_pp_3_plan.png`, `u3_a1_pl_3_plan.png`, `u3_a1_ipad_3_plan.png`, `u3_a1_pc_3_plan.png` | 4가지 크기와 큰 글자·영어에서 상단 바·목표·레일·견적 시트가 동일한 `UiKit` 5단계 글자·4배수 간격·색약 호환 부호 규칙을 유지. (-5: `ui.csv` 정식 번역 키 이관은 U5에서 일괄 반영 필요) |
| 5. 누르기 편함과 읽기 쉬움 | **92 / 100** | `u3_a3_set_pl_panel_big.png`, `u3_a1_scr_pp_e_vehicle.png`, `u3_a1_scr_pp_b_guide.png` | 전 HUD 단추 `≥44pt`·`8pt` 간격, 가로 큰 글자 영어(`739×340`)에서 상단 바·우측 5개 레일 모두 무잘림, 차량 모달·길잡이 초상 가독성 회복. (-8: 휴대폰 세로 `size=2` 340pt 영어 하단 도크의 긴 단어 `Company`/`Business` 일부 잘림 및 실기기 터치 미확인) |
| 6. 다듬음 | **94 / 100** | `u3_a1_pl_5_lines.png`, `u3_a2_menu_ipad_03_goal.png`, `u3_a1_scr_pp_b_guide.png` | 토스트 중앙 정렬·안전 클램프·모달/대화창 상호 배타, 뷰포트 가장자리 반쪽 이름표 제거, 초상 비율 유지, 흔들림 줄이기 반영으로 군더더기 없는 마무리. (-6: `[세부]` 펼침 상태·미니맵 열림 상태의 전용 시각 촬영 스크립트 부재) |

---

## 못 한 일
- **카드 범위 밖 파일 수정 금지 준수**:
  - `assets/i18n/ui.csv`: U3의 '고칠 파일' 밖이라 수정하지 않고, 신규 짧은 문구(`출발/From`, `도착/To`, `견적/Quote`, `짓기/Build`, `세부/More`, `건너뛰기/Skip`, `메뉴/Menu`, `내 차/You` 등)는 `hud_controller.gd` 내부 `_t(ko, en)`로 한/영 이중 언어 지원.
  - `scripts/ui/drive_overlay.gd`(`UX-24` 경적 라벨), `scripts/content/guide.gd`(`UX-15` 기기별 문구), `scripts/ui/story_box.gd`·`newspaper.gd`·`intro_view.gd`·`vehicle_photo.gd`(`UX-13`/`UX-20` 잔여): U3의 '고칠 파일' 밖이라 건드리지 않음.
- **휴대폰 세로 `size=2`(논리 폭 `340pt`) 영어 하단 도크 5탭 축약**: `340pt` 폭에 `8pt` 간격 5개 버튼(각 `~55pt`)에서는 `14pt` 영문 `Company`/`Business`가 `Comp`/`Busine`로 잘림(`u3_a2_set_pp_panel_big.png`). 보통 크기(`402pt`)와 가로 `size=2`(`u3_a3_set_pl_panel_big.png`)에서는 100% 무잘림.

---

## 확인 못 한 일
- **실제 iPad / iPhone 실기기 측정 및 노치·홈 인디케이터 실확인**: Mac `gl_compatibility` 창으로 4가지 논리 크기를 촬영해 검증했으며, 실기기 프레임·노치·터치감은 실기기 미확인 상태.
- **미니맵 열림 화면, `[≡]` 빠른 메뉴, `[세부]` 펼침, 자금 부족/경로 오류 띠, `SELL_VEHICLE` 확인 창 실렌더 스크린샷**: 기존 `tests/visual/` 스크립트(`ui_walk.gd`, `menu_shot.gd`, `screens_shot.gd`, `renew_shot.gd`, `settings_shot.gd`, `first_shot.gd`)에 해당 조작 단계가 없고 테스트 파일 수정이 금지되어 있어, 코드·유닛 테스트·동일 부품(`UiKit.alert_strip`, `UiKit.card`, `_open_modal`) 렌더링으로 검증함.
- **전체 놀이 화면 영어 촬영**: `ui_walk.gd`·`first_shot.gd`는 `TranslationServer.set_locale("ko")`가 고정되어 있어 영어 놀이 화면은 `settings_shot.gd`의 `panel_big`(휴대폰 세로·가로)으로만 실촬영 확인.

---

## 상대에게 묻거나 부탁할 것
1. **`hud_controller.gd` 신규 한/영 문자열의 `ui.csv` 이관**: U3에서는 파일 제한을 지키기 위해 `hud_controller.gd`에 `_t(ko, en)`로 한/영 문자열을 넣었습니다. U5(`assets/i18n/ui.csv` 수정 권한 포함)에서 정식 번역 키(`UI_STEP_*`, `UI_QUOTE_MORE`, `UI_SKIP`, `UI_MENU` 등)로 옮겨도 될지 확인 부탁드립니다.
2. **휴대폰 세로 큰 글자(`size=2`, `340pt`) 영어 하단 도크 5탭 라벨**: 영어 `Company`·`Business`를 U5의 `ui.csv`에서 `Firm`·`Biz` 등 짧은 라벨로 줄일지, 아니면 현재처럼 `size=2` 340pt 세로에서만 말줄임을 허용할지 결정 부탁드립니다.
3. **`hud_controller.gd` 파일 길이**: 기존 1,397줄에서 U3 반영 후 약 1,833줄이 되었습니다. 이후 리팩터링 카드에서 노선 계획(`_plan`)·모달(`open_garage`/`show_vehicle`)을 별도 파일로 분리할지 검토 부탁드립니다.
4. **워킹 트리 untracked 파일 주의**: `tools/ag/test.sh` 실행 시 Godot `--import`가 `tests/ag/test_*.gd.uid` 등을 만들 수 있으나 U3 커밋에는 지정 파일 4개(`hud_controller.gd`, `map_labels.gd`, `minimap_control.gd`, `docs/team/inbox/2026-12-31-U3-antigravity.md`)만 포함했습니다.
