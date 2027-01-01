# TRANSIT APEX UI·UX 재진단 보고서 (REVIEW)

작성일: 2026-12-31  
대상 브랜치: `ag-U6` (`2e783d5` 모음: U5 기준, 코드 수정 없음)  
기준 문서: `docs/plan/cards/_UX.md`, `docs/plan/cards/U6.md`, `docs/ux/AUDIT.md`, `docs/ux/BLUEPRINT.md`

> [!NOTE]
> 본 보고서는 실제 사용자 설문이나 실기기 테스트 결과가 아니다. `AUDIT.md`와 동일한 방법으로 `tools/ag/shot.sh`(`gl_compatibility`) GPU 화면을 새로 촬영해 육안 점검하고, `scripts/ui/`·`scripts/content/guide.gd`·`scripts/main.gd`·`assets/i18n/ui.csv` 코드를 전수 대조해 **만든 사람 편을 들지 않고** 재평가한 결과다.

---

## 1. 결론 요약 (앞뒤 한눈에 보기)

| 지표 | 변경 전 (`AUDIT.md`, `ag-U1`) | 변경 후 (`ag-U6` 실측) | 변화 |
| --- | --- | --- | --- |
| **심각도 4 (치명)** | **5건** | **0건** | **전량 해소/경감** |
| **심각도 3 (높음)** | **11건** | **8건** (기존 덜 풀림 3 + 신규 5) | 감소했으나 합격선 미달 |
| **심각도 2 (보통)** | **9건** | **7건** (기존 6 + 신규 1) | 소규모 범위 밖 파일 잔존 |
| **심각도 1 (낮음)** | **7건** | **5건** (기존 3 + 신규 2) | 다듬음 잔여 |
| **기존 32개 문제 판정** | 32건 미해결 | **풀림 21 · 덜 풀림 10 · 안 풀림 1** | 핵심 흐름 대폭 개선 |
| **신규 발견 문제** | — | **8건 (`UX-33` ~ `UX-40`)** | 5건이 심각도 3 |
| **`_UX.md` 6항목 점수** | (참고) 48~58점대 | **84 ~ 91점** (평균 **86.8점**) | **5개 항목 90점 미만 → 추가 마감 필요** |

- **판정**: U2~U5 작업으로 치명 결함(심각도 4) 5건이 모두 사라졌고, `회사 → 실적`(1걸음), `문제 노선·역 해결`(2~3걸음), `차량 상세 모달`, `신문`, `잠금 대비`, `가로 큰 글자 상단 바`의 완성도가 크게 올라갔다. 그러나 **심각도 3이 8건**(기존 덜 풀림 `UX-03`·`UX-10`·`UX-14` 3건 + 새로 발견된 `UX-33`~`UX-37` 5건) 남아 있어 `_UX.md`의 전 항목 90점 기준을 아직 통과하지 못한다.

---

## 2. 촬영 환경과 점검 범위

### 2.1 촬영 해상도 (`AUDIT.md`와 동일 4크기, `gl_compatibility`)
- **휴대폰 세로**: `402×874 @1x` (물리 `1206×2622 @3x`와 동일 논리)
- **휴대폰 가로**: `1748×804 @2x` (물리 `2622×1206 @3x`와 동일 논리 `874×402`)
- **아이패드**: `1240×930 @1x` (물리 `2752×2064 @2x`와 동일 논리 `933×700`)
- **PC**: `1600×900 @1x` (물리 `1920×1080 @1x`와 동일 논리 `1244×700`)

### 2.2 새로 촬영·검수한 화면 (`builds/shots/u6_*`)
- `tests/visual/ui_walk.gd` (4크기): `u6_walk_{pp,pl,ipad,pc}_*.png`
- `tests/visual/settings_shot.gd` (4크기, 보통·큰 글자·색 구분·영어 설정·영어 큰 글자 회사 창): `u6_set_{pp,pl,ipad,pc}_*.png`
- `tests/visual/screens_shot.gd` (휴대폰 세로·아이패드): `u6_scr_{pp,ipad}_*.png`
- `tests/visual/menu_shot.gd` (휴대폰 세로·가로·아이패드): `u6_menu_{pp,pl,ipad}_*.png`
- `tests/visual/title_shot.gd` (4크기): `u6_title_{pp,pl,ipad,pc}_*.png`
- `tests/visual/paper_shot.gd` (휴대폰 세로·아이패드), `renew_shot.gd` (휴대폰 세로), `first_shot.gd` (휴대폰 세로 27단계 완주)
- 단위 시험 (`tools/ag/test.sh`): **232 / 232 통과**, 어서트 **25,023 / 25,023**, 스크립트·파싱 오류 0건.

### 2.3 성능 예산 확인 (목표: draw call ≤ 1,500, 텍스처 메모리 ≤ 600MB)
| 기기 | 주요 장면 | draw call | 텍스처 메모리 | 판정 |
| --- | --- | --- | --- | --- |
| 휴대폰 세로 (`402×874`) | `1_start` / `3_plan` / `5_lines` / `7_drive` | `369` / `475` / `465` / `758` | `70~79MB` | 예산 이내 (단, 끝까지 축소 `first_pp_08` `1,321` — iPhone 800 예산 초과, 3D 세계 범위) |
| 휴대폰 가로 (`1748×804 @2x`) | `1_start` / `3_plan` / `5_lines` / `7_drive` | `650` / `715` / `786` / `1,052` | `119~130MB` | 예산 이내 |
| 아이패드 (`1240×930`) | `1_start` / `3_plan` / `5_lines` / `11_fare` | `534` / `590` / `709` / `1,011` | `108~126MB` | 예산 이내 (≤1,500) |
| PC (`1600×900`) | `1_start` / `3_plan` / `5_lines` / `7_drive` | `564` / `624` / `755` / `931` | `121~138MB` | 예산 이내 (≤1,500) |

### 2.4 확인하지 못한 항목
- **실제 iPhone / iPad 실기기 렌더링·노치·홈 인디케이터·터치감·프레임/발열**: 실기기 미확인(Mac 창 촬영과 `DisplayServer.get_display_safe_area()` 코드 대조로만 점검).
- **전체 놀이·자료실·사업·신문·노선 견적의 영어 실촬영**: `ui_walk.gd`, `menu_shot.gd`, `screens_shot.gd`, `paper_shot.gd`, `renew_shot.gd`, `title_shot.gd`, `first_shot.gd`는 모두 `TranslationServer.set_locale("ko")`가 고정되어 있어, 영어 실렌더 확인은 `settings_shot.gd` 4크기(설정 + 시작 화면 + 놀이 화면 회사 창)로 수행하고 나머지 화면의 영어 넘침은 코드 고정 폭(`76pt` 등)과 `assets/i18n/ui.csv` 문자열 길이로 점검함.
- **미니맵 열림 화면, 상단 `[≡]` 메뉴, 노선 견적 `[세부]` 펼침, 자금 부족/경로 오류 띠, `SELL_VEHICLE` 확인 창, 역·공장 카드(`PlaceCard`), `계정 동기화` 로그인 화면, `IntroView`, 미니게임 3종(`arcade_*.gd`)**: 기존 `tests/visual/` 스크립트에 해당 촬영 단계가 없고 테스트 코드 수정이 금지되어 있어 코드와 동일 부품 렌더링 기준으로 점검함.
- **PC 키보드 Tab 초점 순회 및 `still=true` 동적 애니메이션 정지 실측**: 코드 검증만 수행함.

---

## 3. 다섯 가지 핵심 과업 걸음 수 앞뒤 비교 (Cognitive Walkthrough)

| 과업 | 변경 전 (`AUDIT.md`) | 변경 후 (`ag-U6`) | 목표 | 판정과 남은 마찰 |
| --- | --- | --- | --- | --- |
| **1. 첫 노선 놓기** | **7~9걸음** (대화 포함 10+걸음) | **5~7걸음** (`첫 임무 시작하기` 1 → 대화 `건너뛰기` 1 → 길잡이 지도 끌기 1 → `노선`→`새 노선` 2 → 핀1·핀2 2 → `건설` 1; 길잡이 건너뛰면 6걸음) | 4~5걸음 | **크게 개선(목표 근접)**. `첫 임무 시작하기` 1탭, 다중 대화 `건너뛰기` 1탭, 핀 `1`/`2` 비겹침, 4단계 진행 줄·`[세부]` 접기로 인지 부하가 크게 줄었음(`u6_first_pp_01~24.png`). 다만 첫 임무 진입 직후 대화와 1단계 지도 끌기가 남아 순수 최단 4~5걸음에는 1~2걸음 못 미침. |
| **2. 돈이 왜 줄었는지 알기** | **4~6걸음** (원인 못 찾음) | **1걸음** (상단 자금 탭 → `회사 → 실적` 맨 위 한 줄 진단 답 + 건설비·부속사업·임원급여·실제 현금 변동 + 적자 노선 TOP3) | **1~2걸음** | **목표 완전 달성** (`u6_menu_ipad_07_co_report.png`). `회사 정보`와 부호·색 규칙도 100% 일치(`u6_menu_ipad_11_firms_아래.png`). |
| **3. 막힌 노선 고치기** | **5~7걸음** | **2~3걸음** (`노선` 탭 → 최상단 `손볼 역`/`문제 노선` → `승강장 추가` 1탭 또는 노선 펼침 → `복선`/`교행지`/`보기`) | **2~3걸음** | **목표 완전 달성** (`u6_walk_pl_5_lines.png`, `u6_menu_pl_04_lines.png`). |
| **4. 차 바꾸기** | **5~6걸음** | **4~5걸음** (`노선` → 노선 펼침 → `추가·교체`(또는 혼성 `한 종류로 맞추기`) → 차종 선택 → 노란 `모두 바꾸기`) | **3~4걸음** | **개선(위계 해소, 방어 미흡)**. 단일 `Primary`로 실수 구매 위험은 풀렸으나(`u6_renew_pp_1_garage.png`), 자금 부족 시 버튼이 비활성화되지 않는 결함(`UX-35`)이 남음. |
| **5. 이어 하기** | **1~4걸음** (3가지 명칭 혼란) | **1걸음**(로컬 재개: 상단 유일 `이어서 하기`) / **3걸음**(계정 동기화: `설정`→`계정 동기화`→`동기화`) | **1걸음 / 2걸음** | **명칭 혼란 해소, 연도 버그 존재**. `이어서 하기`/`계정 동기화`/`회사 이어서 도전` 분리 완료(`u6_menu_pl_10_title_campaign.png`). 단, 요약 연도가 항상 `1950년`으로 잘못 찍히는 버그(`UX-33`) 때문에 저장 판 식별이 어긋남. |

---

## 4. 정량 기준 재검증 (`_UX.md` 기준 대조)

| 기준 | 목표 | 변경 전 (`AUDIT.md`) | 변경 후 (`ag-U6` 실측) | 판정 |
| --- | --- | --- | --- | --- |
| 누르는 자리 크기 | `≥ 44×44pt` | 미달 5곳 | 전 버튼·탭 `44pt`, `Primary` `48pt`, 목표 칩/안내 `44pt`, 운임 화물 행 `44pt` | **충족** |
| 단추 사이 간격 | `≥ 8pt`, 4의 배수 | 미달 9곳+ | 전 버튼 간격 `8pt(SP_2)` 충족. 단, 비-4배수 수치 소수 잔존(`14/6/3/10/26/30/34`, `UX-32`) | **대체로 충족(경미 잔여)** |
| 글자 크기·단계 | 본문 `≥ 14pt`, `≤ 5단계` | 12단계(`10~26pt`) | 대부분 5단계(`14M/14B/16B/18B/22B`) 통합. 단, **`TrendChart` `11pt`**(`UX-10`), **`IntroView` `26pt`**(`UX-19`) 잔존 | **미달 (2곳)** |
| 대비 (WCAG AA) | 본문 `≥ 4.5:1` | 잠금 카드 `1.9~3.1:1` | `TEXT` `16.3:1`, `DIM` `8.75:1`, `DIM_LOCKED` on `SURFACE_LOCKED` **`5.97:1`**, `GOLD_DISABLED` `5.1:1`, `badge` 최소 `4.65:1`, `PAPER_FADE` `6.1:1` | **충족** |
| 영어 넘침·잘림 | 4크기·큰 글자 0건 | `Achievements`, `In and out` 등 잘림 | 설정 화면 잘림 해소(`u6_set_pp_english.png`). 단, **휴대폰 세로 큰 글자 영어 하단 도크 `Comp`/`Busine` 잘림**(`u6_set_pp_panel_big.png`, `UX-14`) 및 **운임표 `76pt` 고정 폭 영어 화물명 잘림 구조**(`UX-10`) 잔존 | **미달 (2곳)** |
| 으뜸 단추 수 | 화면당 `≤ 1개` | 중복 5화면 | 기본 화면 해소. 단, **음소거 시 시작 화면 `설정` 2개(`UX-34`)**, **임원 2명+ 만료 임박 시 N개(`UX-36`)** 잔존 | **미달 (2곳)** |
| 0.1초 내 반응 | 모든 누름 상태 변화 | 투명 변형·`on_tap` 반응 0 | `GHOST_HOVER(0.08)`/`GHOST_PRESSED(0.16)`, `on_tap()` 1프레임 피드백, `focus` 2pt 링 구현 | **충족** |
| 움직임 줄이기(`still`) | 전 화면 반영 | 6곳 미반영 | `HudController`·`MapLabels`·`StoryBox` 반영 완료. 단, **`IntroView` 깜빡임**, **`VehiclePhoto` 3D 회전** 미반영(`UX-20`) | **미달 (2곳)** |
| 안전 영역(노치) | 전 화면 준수 | 하단 `* 0.6`, 오버레이 4곳 누락 | `HudController`(`1.0`), `_modal`, `StoryBox`, `Newspaper` 반영 완료. 단, **`IntroView`** 미반영(`UX-13`) | **미달 (1곳, 실기기 미확인)** |
| 지도 가림 비율 | 창 닫힘 시 `< 60%` | 견적 가로 58~75%+ | 일반 놀이 11~19%, 노선 견적 가로(`874×402`) 기본 접힘 시 약 50~55%로 60% 하한 확보 | **충족** |
| 다국어 CSV 규격 | 문구는 `assets/i18n/ui.csv` | 준수 | **166곳의 임시 `_l`/`_t` 하드코딩 문자열이 코드에 잔존** (`UX-37`) | **미달** |

---

## 5. 기존 문제 번호별 대조 (`UX-01` ~ `UX-32`)

| 번호 | 이전 심각도 | 현재 상태 | 잔여 심각도 | 확인 근거 (사진 / 코드) |
| --- | :---: | :---: | :---: | --- |
| **UX-01** | 4 | **풀림** | 0 | `u6_scr_pp_e_vehicle.png`, `u6_first_pp_27.png`: 2줄 분리로 `함께 타기`/`직접 운전`/`한 대 팔기 +$36K`/`닫기` 잘림 0건, 단일 `Primary`, `SELL_VEHICLE` `Danger` 확인 창 경유(`hud_controller.gd:1742-1748`). |
| **UX-02** | 4 | **풀림** | 0 | `u6_set_pl_panel_big.png`, `u6_walk_pl_5_lines.png`: 휴대폰 가로 큰 글자 영어에서도 상단 바·패널·우측 레일 겹침 0건, 배속·메뉴 단추 전부 노출. |
| **UX-03** | 4 | **덜 풀림** | **3** | 차고/차량 모달 위 토스트·`StoryBox` 겹침은 해소됐으나(`u6_renew_pp_1_garage.png`), ① **`TitleScreen` 상단 탭 위로 `_toast`가 다시 떠올라 탭을 가림**(`u6_scr_ipad_a_album.png`, `hud_controller.gd:845-851`에 `title.visible` 누락), ② **무역·주식·제조·사업 패널 열림 중 `StoryBox`가 패널 하단을 덮음**(`u6_scr_pp_d_trade.png`, `u6_scr_pp_d_stock.png`, `u6_scr_ipad_d_biz.png`, `hud_controller.gd:828-837`). |
| **UX-04** | 4 | **풀림** | 0 | `u6_walk_pp_3_plan.png`~`pc_3_plan.png`, `u6_first_pp_24.png`: 4단계 진행 줄 + `[세부]` 접기 + 4크기 무잘림 + 자금 부족/경로 오류 그 자리 해결 띠 구현(`hud_controller.gd:1098-1147`). *(오류 띠 실렌더는 스크립트 부재로 코드 확인)* |
| **UX-05** | 4 | **풀림** | 0 | `u6_menu_ipad_07_co_report.png`, `u6_menu_ipad_11_firms_아래.png`: 한 줄 진단 답 + 건설비·부속사업·임원급여·실제 현금 변동 + 적자 노선 TOP3 + `build_ledger_rows()` 부호·색 100% 통일. |
| **UX-06** | 3 | **풀림** | 0 | `u6_title_pp_campaign.png`, `u6_set_pp_english.png`, `u6_first_pp_01.png`: 3묶음+내부탭, `이어서 하기`/`계정 동기화`/`회사 이어서 도전` 분리, 영어 `Achievements` 잘림 해소. *(신규 부작용은 `UX-33`, `UX-34`, `UX-40`으로 분리)* |
| **UX-07** | 3 | **풀림** | 0 | `u6_walk_pl_5_lines.png`, `u6_renew_pp_0_line.png`: 문제 노선·붐비는 역 최상단 정렬, 승강장 증설 1탭, 혼성 펼침 단일 `Primary`, `추가·교체` 2열 무잘림. |
| **UX-08** | 3 | **풀림** | 0 | `u6_renew_pp_1_garage.png`, `u6_scr_pp_e_garage.png`: 차고 모달 `모두 바꾸기` vs `한 대 더 넣기` 단일 `Primary` 위계 분리 완료. *(자금 부족 비활성 누락은 `UX-35`로 분리)* |
| **UX-09** | 3 | **풀림** | 0 | `ui_kit.gd:48-255, 366-423`: 투명 버튼 `GHOST_HOVER`/`GHOST_PRESSED`, `on_tap()` 1프레임 피드백, PC `focus` 2pt 초점 링 복구. |
| **UX-10** | 3 | **덜 풀림** | **3** | `u6_menu_pp_11_fare.png`: 운임표 열 제목과 `44pt` 행은 해결됐으나, ① **`TrendChart` 축 라벨이 여전히 `11pt`**(`trend_chart.gd:33-36`), ② 화물 열 폭이 `76pt` 고정(`info_panel.gd:266, 299`)이라 영어 긴 화물명(`Consumer goods`, `Passengers`, `Electronics`)이 잘리는 구조임. |
| **UX-11** | 3 | **풀림** | 0 | `u6_scr_pp_d_trade.png`, `u6_menu_ipad_08_biz_stock.png`, `u6_scr_pp_d_mfg.png`: 무역 `항구 짓기` 단일 `Primary`·잠금 주문·`개당 $...`, 주식 금액 표기·0주 매도 비활성, 제조 빈 화면 공장 동선 구현. |
| **UX-12** | 3 | **풀림** | 0 | `u6_scr_ipad_a_album.png`, `u6_first_pp_01.png`, `u6_title_pp_career.png`: `modulate.a` 제거 → `SURFACE_LOCKED` + `DIM_LOCKED` (5.2~6.3:1 AA+ 대비). |
| **UX-13** | 3 | **덜 풀림** | **2** | `HudController`, `_modal`, `StoryBox`, `Newspaper`는 안전 영역 100% 반영 완료. 단, **`IntroView`가 안전 영역 미적용**(`intro_view.gd:46-59`, `s.y * 0.9` 고정). |
| **UX-14** | 3 | **덜 풀림** | **3** | 설정 화면 `In and out` 2×2 격자는 해결됐으나(`u6_set_pp_english.png`), **휴대폰 세로 큰 글자(`size=2`, `340pt`) 영어 하단 도크에서 `Company`→`Comp`, `Business`→`Busine`로 잘림**(`u6_set_pp_panel_big.png`, `hud_controller.gd:311-319`). |
| **UX-15** | 3 | **풀림** | 0 | `u6_first_pp_21.png`, `22.png`, `u6_scr_pp_b_guide.png`: 핀 `1`/`2`와 도시 이름(`취리히`, `도쿄`) 비겹침, 1단계 마우스 휠 문구 제거, `건너뛰기` 명시, 초상 정사각형 유지. |
| **UX-16** | 3 | **풀림** | 0 | 전 HUD·패널·설정·운임표 단추 `≥44pt` 및 인접 단추 간격 `8pt(SP_2)` 충족(`ui_kit.gd`, `hud_controller.gd`, `info_panel.gd`). |
| **UX-17** | 2 | **풀림** | 0 | `u6_menu_ipad_09_world.png`, `u6_menu_ipad_07_co_report.png`: 상단 `[≡]` 메뉴로 시스템 승격, `회사 → 실적`에 `회사 정보` 바로가기 추가, `DEBUG` 단추 `--debug-ui` 제한. |
| **UX-18** | 2 | **덜 풀림** | **1** | `u6_scr_ipad_d_biz.png`, `u6_menu_ipad_09_info.png`: 자료실 8종 아이콘은 모두 분리됐으나, 사업부 `은행`에 플로피 디스크(`save`) 아이콘을 써 의미가 어색하며(`business_panel.gd:7`), `사업`·`제조와 기술`·`산업 사슬`이 여전히 같은 `plant` 아이콘을 공유함. |
| **UX-19** | 2 | **덜 풀림** | **2** | 대부분 5단계(≥14pt)로 통합됐으나 **`TrendChart` `11pt`**(`trend_chart.gd:33-36`)와 **`IntroView` `26pt`**(`intro_view.gd:59`) 2곳이 남음. |
| **UX-20** | 2 | **덜 풀림** | **2** | `HudController`·`MapLabels`·`StoryBox`는 `still` 반영 완료. 단, **`IntroView` 문구 깜빡임**(`intro_view.gd:79`)과 **`VehiclePhoto` 3D 회전**(`vehicle_photo.gd:102-104`)은 미반영. |
| **UX-21** | 2 | **풀림** | 0 | `u6_walk_pp_3_plan.png`, `hud_controller.gd:1202-1215`: 차량 편성 `(4량)`과 대수 `1대` 분리, `[세부]` 안에 `복선 · 기다림 줄임`, `곧게 · 최단 경로`, `교행지 (비켜가기)` 명시. |
| **UX-22** | 2 | **덜 풀림** | **1** | `Panels`, `InfoPanel`, `BusinessPanel`, `PlaceCard`는 3단 구조 통일 완료. 단, **`MusicPanel`**(`music_panel.gd:11-44`)은 3단 구조 미적용 및 재즈 장르 라벨 길이에 따라 곡 버튼 우측 끝선이 들쭉날쭉함(`u6_menu_ipad_11_music.png`). |
| **UX-23** | 2 | **풀림** | 0 | `u6_menu_pl_10_title_campaign.png`, `u6_set_ipad_english.png`: 휴대폰 가로 시작 화면 좌측 3메뉴·우측 승계 토글 카드 무스크롤 완결, 아이패드 큰 글자 영어 제목 상단 고정. |
| **UX-24** | 2 | **안 풀림** | **2** | `u6_walk_pp_7_drive.png`: 1인칭 운전 화면 경적 단추가 여전히 **스피커 아이콘(`horn`) 단독**으로 표시되어 소리 끄기 단추로 오해됨(`drive_overlay.gd:36, 81-82`). |
| **UX-25** | 2 | **덜 풀림** | **2** | 캠페인·도전 과제·산업 사슬 장식 번호(`1. `)는 제거됨(`u6_menu_pp_11_industry.png`, `u6_title_pp_trials.png`). 그러나 ① **`main.gd:46`에 `company_name` 누락으로 한국어 경쟁사 표에 `Newway Transport` 영문 회사명 잔존**(`u6_menu_pp_07_co_rivals.png`), ② 게임명 **`Trans Empire`** 불일치 잔존(`assets/i18n/ui.csv:353`). |
| **UX-26** | 1 | **풀림** | 0 | `u6_menu_ipad_00_pinching.png`, `u6_walk_pp_3_plan.png`: `safe_rect.encloses(cand)` 판정으로 가장자리 반쪽 잘린 이름표 0건. |
| **UX-27** | 1 | **풀림** | 0 | `minimap_control.gd:85-115`, `hud_controller.gd:301-315`: 카메라 시야 사각형·중심점 구현 및 하단 색약 호환 범례 추가. *(열린 미니맵 실렌더 미촬영)* |
| **UX-28** | 1 | **풀림** | 0 | `u6_menu_ipad_07_co_report.png`, `u6_menu_pp_11_fare.png`: `UiKit.stat()` 및 재무·운임 표 수치 우측 정렬 통일. |
| **UX-29** | 1 | **풀림** | 0 | `u6_paper_pp_page0.png`, `u6_paper_ipad_page0.png`: 신문 전 문구 `14pt+` 5단계 편입 + `PAPER_FADE`(6.1:1) 고대비. |
| **UX-30** | 1 | **풀림** | 0 | `u6_menu_pp_07_co_money.png`: 대출·채권 단추 아래 예상 월 이자·연이율·만기 명시. |
| **UX-31** | 1 | **풀림** | 0 | `u6_set_ipad_panel_big.png`, `u6_scr_pp_d_mfg.png`: 빈 노선·첫 달 전 실적·미보유 공장·빈 회사 노선에 `UiKit.empty` CTA 제공. |
| **UX-32** | 1 | **덜 풀림** | **1** | 대부분 `SP_*`/`RAD_*` 4배수로 정리됐으나 `hud_controller.gd:1593`(`14`, `6`), `hud_controller.gd:1630`(`3`), `info_panel.gd:246`(`10`), 차트 높이(`26`, `30`, `34`, `130`) 등 소수 비-4배수 잔존. |

---

## 6. 새로 생긴 문제 (`UX-33` ~ `UX-40`)

U2~U5 변경 과정에서 새로 유입되었거나 검수 중 새로 적발된 결함이다.

| 번호 | 심각도 | 어긴 원칙 | 현상과 근거 | 고치는 방법 | 파일과 줄 |
| --- | :---: | --- | --- | --- | --- |
| **UX-33** | **3** | H1 상태 가시성 (정확성 버그) | 시작 화면 `이어서 하기` 아래 요약(`_resume_summary`)이 엔진 상태에 존재하지 않는 `hud.engine.state.get("date", {})`를 읽어 **`year`가 항상 기본값 `1950`으로 고정**됨(엔진은 `state["year"]`에 직접 저장). 1975년·2020년 저장 파일도 `1950년`으로 잘못 표시됨. | `int(hud.engine.state.get("year", 1950))`으로 수정. | `scripts/ui/title_screen.gd:186-187` |
| **UX-34** | **3** | `_UX.md` 으뜸 단추 1개 | 음소거 상태(`muted == true`)에서 시작 화면 `설정` 장을 열면, 상단/좌측 **`이어서 하기`(또는 `첫 임무 시작하기`)**와 `SettingsView` 내부 `MusicPanel.fill()`의 **`소리 켜기`(`UI_MUSIC_UNMUTE`)**가 둘 다 노란 `Primary`로 동시에 표시됨. | `MusicPanel.fill()`에 `in_title: bool = false` 인자를 두거나 `UI_MUSIC_UNMUTE`를 `On`(파란 강조)으로 낮춰 단일 `Primary` 유지. | `scripts/ui/music_panel.gd:18-23`, `scripts/ui/settings_view.gd:59-61`, `scripts/ui/title_screen.gd:100-104` |
| **UX-35** | **3** | H5 오류 예방 | 차고 모달(`open_garage`)에서 교체 자금(`swap_cost > cash`) 또는 구입 자금(`buy_cost > cash`)이 모자랄 때 경고 띠만 띄우고 **`모두 바꾸기`(`Primary`)와 `한 대 더 넣기` 단추를 `.disabled = true`로 막지 않음**. 누르면 모달이 닫히며 오류 토스트만 뜸. | `swap_cost > cash`이면 `LINE_RENEW` 단추를 비활성화 + 일반 모양으로 낮추고 경고 띠에 대출 바로가기 제공; `buy_cost > cash`이면 `BUY_VEHICLE` 비활성화. | `scripts/ui/hud_controller.gd:1678-1699` |
| **UX-36** | **3** | `_UX.md` 으뜸 단추 1개 | `BusinessPanel._staff()`에서 계약 만료 임박(`left <= 3`, `auto == false`)인 임원이 2명 이상이면 **각 임원 카드의 `연장` 단추가 모두 노란 `Primary`로 중복** 생성됨. | 만료가 가장 임박한 1명(또는 상단 요약 띠)만 `Primary`로 두고 나머지 카드의 `연장`은 `On`으로 낮춤. | `scripts/ui/business_panel.gd:515-516` |
| **UX-37** | **3** | `_UX.md` 다국어 CSV 규격 | U3·U4에서 파일 제한 때문에 코드 안에 넣은 임시 한/영 문자열(`_l`/`_t` 2인자) **166곳**이 `assets/i18n/ui.csv`로 이관되지 않고 그대로 남음(`panels.gd` 50, `place_card.gd` 33, `business_panel.gd` 32, `hud_controller.gd` 32, `info_panel.gd` 19). | 166곳 문자열을 정식 번역 키로 `assets/i18n/ui.csv`에 등록하고 `tr()`로 일괄 치환. | `scripts/ui/panels.gd:15`, `scripts/ui/place_card.gd:12`, `scripts/ui/business_panel.gd:14`, `scripts/ui/hud_controller.gd:131`, `scripts/ui/info_panel.gd:19` 외 166곳 |
| **UX-38** | **2** | `AGENTS.md` 800줄 기준 | `hud_controller.gd`가 U3 이후 **1,833줄**까지 비대해져 800줄 분리 기준의 2.3배를 초과함. | 노선 계획 막대(`_plan`), 차량/차고 모달(`open_garage`/`show_vehicle`), 길잡이 코치를 별도 모듈로 분리. | `scripts/ui/hud_controller.gd:1-1833` |
| **UX-39** | **1** | H8 미학·다듬음 | ① 유지비 0원일 때 `Monthly upkeep: -$0`처럼 0원에 `-` 부호가 붙음(`u6_set_ipad_panel_big.png`, `u6_set_pc_panel_big.png`). ② `사업 → 제조와 기술` 빈 화면에서 `summary_card`와 `empty`가 같은 뜻("보유 중인 공장이 없습니다")을 2번 반복해 휴대폰 46% 시트에서 CTA 단추가 아래로 밀림(`u6_scr_pp_d_mfg.png`). | ① 유지비 `0`이면 `"-" ` 생략(`"$0"`). ② 제조 빈 화면은 `empty` 카드 1개로 통합해 CTA를 첫 화면에 노출. | `scripts/ui/panels.gd:433`, `scripts/ui/info_panel.gd:431`, `scripts/ui/business_panel.gd:147-153` |
| **UX-40** | **1** | H4 일관성 | 시작 화면 3묶음의 `설정`(`Settings`)을 고르면 바로 아래 내부 탭 첫 번째도 `설정`(`Settings`)으로 같은 단어가 연속 반복됨(`u6_title_pp_settings.png`, `u6_set_pp_english.png`). `BLUEPRINT.md` 1.1의 `화면·소리`가 미반영됨. | 내부 탭 라벨을 `화면·소리` / `Display & audio`로 분리. | `scripts/ui/title_screen.gd:17, 257-263`, `assets/i18n/ui.csv:426, 725` |

---

## 7. 심각도 3 이상 잔여 항목 고칠 곳 목록 (우선 수정 대상 8건)

U6 완료 기준에 따라 심각도 3 이상으로 남은 8건의 정확한 파일과 줄을 정리한다.

1. **`UX-03` (심각도 3) — 시작 화면 토스트 침범 & 패널 위 `StoryBox` 겹침**
   - `scripts/ui/hud_controller.gd:828-837` (`_sync_story_exclusion`): `_panel.visible` 열린 상태에서 `StoryBox`가 패널을 덮지 않도록 패널 닫기 또는 배타 정책 확정.
   - `scripts/ui/hud_controller.gd:845-851` (`_process`): `_toast_left > 0` 조건에 `title.visible` 배타 조건을 추가해 시작 화면 위에 토스트가 다시 켜지지 않게 차단.
2. **`UX-10` (심각도 3) — `TrendChart` 11pt 축 글자 & 운임표 영어 화물명 76pt 잘림 구조**
   - `scripts/ui/trend_chart.gd:33-36`: `draw_string` 글자 크기 `11` → `UiKit.SIZE_BODY` (`14`), `left` 여백 `50.0` → `64.0` 상향.
   - `scripts/ui/info_panel.gd:266, 299`: 화물 열 폭 `76pt`를 영어 환경(`not locale.begins_with("ko")`) 또는 넓은 화면에서 `104~120pt`로 확장(또는 좁은 세로 화면 2줄 카드형 전환).
3. **`UX-14` (심각도 3) — 휴대폰 세로 큰 글자(`size=2`, `340pt`) 영어 하단 도크 `Comp`/`Busine` 잘림**
   - `scripts/ui/hud_controller.gd:311-319, 412-417`: 세로 `size=2` 좁은 폭(`s.x < 370`)에서 `Rail` 가로 여백·간격 조정 또는 짧은 영어 탭 라벨(`Firm`, `Biz`) 적용.
   - `assets/i18n/ui.csv:4, 150`: 짧은 영어 탭 라벨 검토(`Company`→`Firm`, `Business`→`Biz` 또는 축약 키 추가).
4. **`UX-33` (심각도 3) — 시작 화면 `이어서 하기` 연도 항상 `1950년` 버그**
   - `scripts/ui/title_screen.gd:186-187`: `hud.engine.state.get("date", {})` 제거 → `int(hud.engine.state.get("year", 1950))`.
5. **`UX-34` (심각도 3) — 음소거 시 시작 화면 `설정` `Primary` 단추 2개 중복**
   - `scripts/ui/music_panel.gd:18-23`: `UI_MUSIC_UNMUTE` 단추 변형을 `"On"`으로 낮추거나 호출처 문맥(`in_title`)에 따라 분기.
   - `scripts/ui/settings_view.gd:59-61`: `MusicPanel.fill()` 호출 시 시작 화면 내 단일 `Primary` 보장.
6. **`UX-35` (심각도 3) — 차고 모달 자금 부족 시 교체·구입 단추 비활성화 누락**
   - `scripts/ui/hud_controller.gd:1678-1699`: `swap_cost > cash` 시 `LINE_RENEW` 단추 `.disabled = true` 및 비-Primary 전환, `buy_cost > cash` 시 `BUY_VEHICLE` 단추 `.disabled = true`.
7. **`UX-36` (심각도 3) — 임원 2명+ 만료 임박 시 `연장` `Primary` 다중 중복**
   - `scripts/ui/business_panel.gd:515-516`: 가장 급한 1명만 `Primary` 허용(`primary_used` 플래그)하고 나머지는 `"On"`으로 낮춤.
8. **`UX-37` (심각도 3) — 임시 `_l`/`_t` 하드코딩 한/영 문자열 166곳 `ui.csv` 미이관**
   - `scripts/ui/panels.gd` (50곳), `scripts/ui/place_card.gd` (33곳), `scripts/ui/business_panel.gd` (32곳), `scripts/ui/hud_controller.gd` (32곳), `scripts/ui/info_panel.gd` (19곳) → `assets/i18n/ui.csv` 정식 키 이관.

*(심각도 2 이하 범위 밖 잔여 항목도 함께 정리 권장: `scripts/ui/drive_overlay.gd:36, 81-82` 경적 라벨 `UX-24`, `scripts/ui/intro_view.gd:46-59, 79` 안전 영역·26pt·`still` `UX-13/19/20`, `scripts/ui/vehicle_photo.gd:102-104` `still` `UX-20`, `scripts/main.gd:46` `company_name` `UX-25`, `scripts/ui/music_panel.gd:11-44` 3단·정렬 `UX-22`.)*

---

## 8. `_UX.md` 6항목 냉정 채점 (독립 재평가)

> `_UX.md` 기준: 하나라도 **90점 아래**면 찍고 고치기를 되풀이한다. 후하게 주지 않고, 실제 촬영 사진과 코드 결함을 그대로 감점했다.

| 항목 | 점수 | 판정 | 근거 사진 | 냉정한 까닭 |
| --- | :---: | :---: | --- | --- |
| **1. 처음 봐도 알기** | **87 / 100** | **미달 (<90)** | `u6_first_pp_01.png`, `u6_first_pp_21.png`, `u6_menu_ipad_07_co_report.png`, `u6_walk_pp_7_drive.png`, `u6_menu_pp_07_co_rivals.png` | 4단계 노선 줄, 핀 `1`/`2` 비겹침, 실적 한 줄 진단, 운임 열 제목, 명칭 분리로 초보자 이해도가 크게 올라감. **감점(-13)**: `UX-33` 이어 하기 연도 1950 고정 버그(-4), `UX-24` 운전 경적 스피커 단독 아이콘(-3), `UX-25` 한국어 경쟁사 `Newway Transport`·`Trans Empire` 잔존(-3), `UX-18`/`UX-40` 은행=디스켓 아이콘·`설정→설정` 이중 탭(-3). |
| **2. 적은 걸음** | **91 / 100** | **충족 (≥90)** | `u6_menu_pl_10_title_campaign.png`, `u6_walk_pl_5_lines.png`, `u6_menu_ipad_07_co_report.png`, `u6_first_pp_24.png` | 돈 감소 원인 1걸음, 문제 역·노선 2~3걸음, 재방문·첫 임무 1탭, 다중 대화 건너뛰기 1탭, 승계 토글 무스크롤 달성. **감점(-9)**: `UX-35` 차고 자금 부족 방어·즉시 해결 부재(-4), 첫 임무 1단계 지도 끌기 포함 6~7걸음(-3), `UX-39` 제조 빈 화면 문구 중복으로 46% 시트 CTA 가림(-2). |
| **3. 눈에 띄는 차례** | **86 / 100** | **미달 (<90)** | `u6_scr_pp_e_vehicle.png`, `u6_renew_pp_1_garage.png`, `u6_scr_ipad_a_album.png`, `u6_scr_pp_d_trade.png` | 차량 상세·차고·노선·시작 화면 기본 상태의 단일 `Primary`와 3단 정보 위계가 매우 선명함. **감점(-14)**: `UX-03` 시작 화면 상단 탭 위 토스트 침범(`u6_scr_ipad_a_album.png`) 및 패널 하단 `StoryBox` 겹침(`u6_scr_pp_d_trade.png`)(-6), `UX-34` 음소거 시 시작 화면 `설정` `Primary` 2개 중복(-4), `UX-36` 임원 다중 만료 임박 `Primary` 중복(-4). |
| **4. 한결같음** | **84 / 100** | **미달 (<90)** | `u6_menu_ipad_07_co_report.png`, `u6_menu_ipad_11_firms_아래.png`, `u6_menu_pp_11_fare.png`, `u6_menu_ipad_11_music.png` | `UiKit` 5단계·6상태·4배수 토큰과 `Panels`↔`InfoPanel` 수지 통일은 탄탄함. **감점(-16)**: `UX-37` 임시 `_l`/`_t` 166곳 `ui.csv` 미이관(-6), `UX-19`/`UX-10` `TrendChart` 11pt·`IntroView` 26pt 미통합(-4), `UX-22` `MusicPanel` 3단 구조 미적용(-3), `UX-25`/`UX-32` `Trans Empire`·`Newway Transport`·비-4배수(`14/6/3/10`) 잔존(-3). |
| **5. 누르기 편함과 읽기 쉬움** | **85 / 100** | **미달 (<90)** | `u6_set_pp_panel_big.png`, `u6_set_pl_panel_big.png`, `u6_menu_pp_11_fare.png`, `u6_paper_pp_page0.png`, `u6_scr_ipad_a_album.png` | 전 단추 `≥44pt`·`8pt` 간격, 잠금 카드 `5.2:1+` 대비, 신문 14pt+·6.1:1 대비, 가로 큰 글자 영어 무잘림 달성. **감점(-15)**: `UX-14` 휴대폰 세로 큰 글자 영어 하단 도크 `Comp`/`Busine` 잘림(`u6_set_pp_panel_big.png`)(-5), `UX-10` `TrendChart` 11pt 및 운임표 `76pt` 영어 화물명 잘림 구조(-4), `UX-13`/`UX-20` `IntroView` 안전 영역·`still` 및 `VehiclePhoto` `still` 미반영(-3), 실기기 노치·터치감 미실측(-3). |
| **6. 다듬음** | **88 / 100** | **미달 (<90)** | `u6_paper_ipad_page0.png`, `u6_set_ipad_panel_big.png`, `u6_menu_ipad_11_music.png`, `u6_scr_pp_d_mfg.png` | 1px 정렬, 둥근 4배수 카드, 신문·차량 모달·핀치/스크롤 품질이 높음. **감점(-12)**: `UX-39` `Monthly upkeep: -$0` 음수 0원 표기 및 제조 빈 화면 문구 중복(-3), `UX-22` `MusicPanel` 재즈 곡 버튼 우측 끝선 불일치(-3), `UX-20` `IntroView`·`VehiclePhoto` `still` 미반영(-3), `UX-38` `hud_controller.gd` 1,833줄 비대화 및 종료 시 폰트 RID/리소스 누수 로그(-3). |

---

## 9. 다음 권장 행동

- **단기 마감 패치 카드(권장: U6-fix 또는 U7 앞단)**에서 7장의 심각도 3 항목 8건(`UX-03`, `UX-10`, `UX-14`, `UX-33`, `UX-34`, `UX-35`, `UX-36`, `UX-37`)과 소규모 범위 밖 파일 5개(`trend_chart.gd`, `drive_overlay.gd`, `intro_view.gd`, `vehicle_photo.gd`, `music_panel.gd`, `main.gd:46`)를 한 번에 정리한 뒤 재촬영하면 6개 항목 모두 90점 이상 합격이 가능하다.
- 영어 전 화면 육안 검증을 위해 `tests/visual/` 쪽에 영어 로케일 옵션(`--lang=en`)을 Claude 측에서 추가해 주면, 운임표·노선 견적·사업·신문까지 영어 실렌더 검증이 완결된다.
- 실기기(iPhone/iPad) 노치·홈 인디케이터·터치감·30분 발열은 사용자 실기기 점검 체크리스트로 남겨 확인한다.
