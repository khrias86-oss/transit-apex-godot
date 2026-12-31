# U5 시작 화면과 첫 5분 보고 (Antigravity)

- 브랜치: `ag-U5`
- 기준 문서: `docs/plan/cards/U5.md`, `docs/plan/cards/_UX.md`, `docs/ux/BLUEPRINT.md` (1장·3.1장·4장·5장), `docs/ux/AUDIT.md`
- 변경 파일: `scripts/ui/title_screen.gd` (717줄), `scripts/ui/story_box.gd` (150줄), `scripts/ui/settings_view.gd` (113줄), `scripts/ui/newspaper.gd` (188줄), `scripts/content/guide.gd` (31줄), `assets/i18n/ui.csv`, `docs/team/inbox/2026-12-31-U5-antigravity.md` (모두 800줄 미만)

---

## 한 일

### 1. 시작 화면 3묶음 재구성·1탭 진입·단일 으뜸 단추 (`scripts/ui/title_screen.gd`, `assets/i18n/ui.csv`)
- **8개 평면 메뉴 → 3묶음 + 내부 탭 (`UX-06`, `UX-23`)**:
  - 좌측/상단 주 메뉴를 **`플레이`(캠페인·도전 과제·자유 경영) / `기록`(경력·업적·수집첩) / `설정`(설정·계정 동기화)** 3묶음으로 통합하고, 각 묶음의 마지막 방문 하위 장을 기억합니다. 기존 테스트·촬영 훅(`title._go`, `hud.open_title`, `arcade`)은 100% 호환 유지했습니다.
  - 좌측 메뉴가 스크롤 없이 항상 한 화면에 다 들어오므로 휴대폰 가로(`874×402pt`)에서 메뉴가 잘리던 문제와 아이패드 큰 글자 영어(`u5_b_set_ipad_english.png`)에서 게임 제목이 상단으로 밀려 잘리던 문제를 완전히 없앴습니다.
  - 휴대폰 세로(`402×874pt`)에서도 4×2 2줄 격자가 1줄 3단추(`플레이 | 기록 | 설정`, `Play | Records | Settings`)로 줄어 영어 큰 글자(`size=2`)에서도 잘림이 0건입니다.
- **재방문자 1탭 이어서 하기 / 첫 방문자 1탭 첫 임무 (`U5.md`, `UX-06`)**:
  - 재방문자(`can_resume = true`): 최상단에 유일한 노란 `Primary` 단추 **`이어서 하기`**와 1줄 회사 요약(`새길운송 · 1950년 · $720K`)을 두었습니다. 하위 카드의 시작/동기화 단추는 모두 `On` 또는 일반 단추로 낮춰 화면당 으뜸 단추 1개 원칙을 지켰습니다.
  - 첫 방문자(`can_resume = false`): 최상단에 **`첫 임무 시작하기`**(`UI_FIRST_BEGIN`, 영어 `Start first mission`) 1탭 단추를 두어 누르면 즉시 1막 1편(또는 다음 미완료 임무)으로 진입합니다(`FirstPlay` 전 27단계 통과 확인). 자유 경영·계정 동기화 장을 직접 열었을 때는 해당 장의 행동 단추만 `Primary`로 전환해 어느 화면에서도 노란 단추가 1개를 넘지 않게 했습니다.
- **혼동 명칭 분리 & 번호 장식 제거 (`UX-06`, `UX-25`)**:
  - `이어서 하기`(로컬 재개) / `계정 동기화`(`UI_T_ACCOUNT`, 영어 `Cloud sync`) / `회사 이어서 도전`(`UI_CARRY`, 영어 `Keep company`)으로 세 명칭을 명확히 갈랐습니다.
  - 캠페인(`1. 첫 기적 소리`)과 도전 과제(`1. 들판 · 새 회사`) 제목 앞의 장식 번호를 제거하고, `1막 · 1편 · 온화한 대륙 · 1950` 메타 줄과 `오늘` / `도전 #1` 배지로 바꿨습니다.
- **캠페인 승계 토글 & 잠금 카드 고대비 (`UX-12`, `UX-23`)**:
  - 승계 가능 임무에서 기본 목표와 승계 목표를 동시에 길게 늘어놓던 구조를 **`[회사 이어서 | 새 판으로]`** 토글로 바꿔 고른 쪽 목표만 표시합니다. 그 결과 휴대폰 가로(`874×402pt`)에서도 첫 임무 카드의 `회사 이어서 도전` 단추까지 스크롤 없이 한눈에 들어옵니다(`u5_a2_title_pl_campaign.png`).
  - 잠긴 임무·외전·경영 철학·미시작 업적·미발견 수집첩 카드의 `modulate.a = 0.5 / 0.55 / 0.72`를 모두 제거하고, `UiKit.locked_card` + `DimLocked` + `잠김`/`미발견` 배지로 바꿔 WCAG AA(≥5.2:1) 대비를 확보했습니다.
  - 모든 개별 `add_theme_font_size_override`와 비-4배수 여백(`10`, `6`, `5`, `3`, `18`)을 `UiKit` 5단계 글자(`Display/Title/Subhead/Strong/Body`)와 4배수 간격(`SP_1`~`SP_4`)으로 통일했습니다.

### 2. 설정 화면 영어 잘림 해소와 구획 정리 (`scripts/ui/settings_view.gd`, `UX-14`, `UX-32`)
- **좁은 화면 4선택지 2×2 격자 전환 (`UX-14`)**:
  - 뷰포트 폭이 `540pt` 미만일 때 선택지가 4개 이상인 항목(`하루가 흐르는 빠르기`, 지도 이름표 `공장`)을 자동으로 `UiKit.grid(2, ..., UiKit.SP_2)` 2×2 격자로 배치해, 휴대폰 세로 큰 글자 영어(`size=2`)에서 `In and out`이 `In and...`로 잘리던 문제를 완전히 해소했습니다.
- **5개 카드 구획 정리**: `화면과 조작` · `지도 이름표` · `접근성과 절전` · `소리와 음악` · `저장과 기타` 5개 `UiKit.card`로 묶고 4배수 간격과 `44pt+` 단추 크기를 통일했습니다.

### 3. 대화창·지역 신문 안전 영역·움직임 줄이기·14pt 통일 (`scripts/ui/story_box.gd`, `scripts/ui/newspaper.gd`)
- **`StoryBox` (`UX-13`, `UX-15`, `UX-19`, `UX-20`, `UX-32`)**:
  - 모바일 안전 영역(`DisplayServer.get_display_safe_area()`)과 최소 `SP_3(12pt)` 여백을 반영하고, 패널 실제 높이를 계산해 하단 안전 영역 위에 정확히 배치했습니다.
  - `Options.read("still") == true`일 때 타자기 애니메이션을 건너뛰고 즉시 100% 표시합니다(`UX-20`).
  - 초상(`Portrait.make`)에 `SIZE_SHRINK_CENTER`를 지정해 세로 왜곡을 막았고, 2줄 이상 대화에 우상단 **`건너뛰기`**(`Ghost`) 단추를 추가해 원하면 1탭으로 넘길 수 있게 했습니다(단일 줄/일반 탭은 기존처럼 손가락 뗄 때 진행, `test_a_talk_closes_when_the_finger_lifts` 통과).
- **`Newspaper` (`UX-13`, `UX-19`, `UX-29`, `UX-32`)**:
  - `10/11/12/13/15/21/25pt`로 흩어져 있던 글자를 `UiKit` 5단계(`Display 22B` 제호, `Title 18B` 톱기사, `Subhead 16B` 부기사·광고 제목, `Strong 14B` 광고 라벨, `Body 14M` 날짜·본문·광고 본문)로 통합해 **신문 내 모든 글자를 14pt 이상**으로 끌어올렸습니다.
  - 색상을 `UiKit.PAPER_BG` / `PAPER_INK` / `PAPER_FADE`(6.1:1 AA 대비)로 통일하고, `MarginContainer`로 안전 영역을 감싸 노치·홈 인디케이터와 겹치지 않게 했으며, 창 크기 변경(`NOTIFICATION_RESIZED`) 시 재배치되도록 보강했습니다.

### 4. 길잡이 문구 1회 1행동 단순화 (`scripts/content/guide.gd`, `UX-15`, `U5.md`)
- 첫 노선이 돈을 벌기까지의 핵심 단계(0~3단계)를 포함해 전 8단계 문구를 **한 번에 하나의 행동만** 말하도록 간결하게 다듬었습니다(한국어·영어 모두).
- 특히 1단계(`look`)에서 휴대폰에 어긋나던 `"마우스는 휠을 씁니다"`를 없애고 `"먼저 지도를 끌어 둘러보세요."` / `"Drag the map to look around."`로 단일화했습니다.
- `HudController`의 `건너뛰기` 단추·언어 즉시 전환(`test_15_guide_bubble_updates_language_on_restyle`)·`FirstPlay` 자동 시나리오와 100% 호환됩니다.

---

## 문제 번호별 해결 대조 (`AUDIT.md` / `BLUEPRINT.md` U5 몫)

| 번호 | 상태 | 확인 근거 |
| --- | --- | --- |
| `UX-06` | **해결** | `u5_a2_title_pp_campaign.png`, `u5_a1_first_pp_01.png`, `u5_a2_set_pp_english.png`: 8메뉴→3묶음+내부탭, `이어서 하기`/`계정 동기화`/`회사 이어서 도전` 분리, 전 화면 단일 `Primary`, 영어 `Settings`/`Records`/`Play` 잘림 0건 |
| `UX-12` | **해결** | `u5_a1_first_pp_01.png`, `u5_a2_title_pp_album.png`, `u5_a1_title_pp_career.png`: `modulate.a` 전량 제거 → `UiKit.locked_card` + `DimLocked` + `잠김`/`미발견` 배지 |
| `UX-13` | **해결(Story/News)** | `u5_a1_scr_pp_b_talk.png`, `u5_a1_first_pp_02.png`, `u5_a1_paper_pp_page0.png`, `u5_a1_paper_ipad_page0.png`: `StoryBox`·`Newspaper` 모두 안전 영역 여백 계산·클램프 반영 |
| `UX-14` | **해결** | `u5_a2_set_pp_english.png`, `u5_a3_set_ipad_english.png`, `u5_a1_title_pp_settings.png`: 좁은 화면 4선택지 2×2 격자 자동 전환으로 `In and out`·`Normal` 잘림 0건 |
| `UX-15` | **해결(길잡이 문구)** | `u5_a2_scr_pp_b_guide.png`: 1단계 마우스 휠 문구 제거·1회 1행동 정리, `StoryBox` 초상 비율 고정·`건너뛰기` 추가 |
| `UX-19` | **해결(Title/Story/News)** | `title_screen.gd`·`story_box.gd`·`newspaper.gd`의 개별 `font_size` override 0건, 전 문구 `≥14pt` 5단계 통일 |
| `UX-20` | **해결(StoryBox)** | `story_box.gd`: `Options.read("still")` true 시 타자기 효과 즉시 정적 표시(`_shown = 1.0`) |
| `UX-23` | **해결** | `u5_a2_title_pl_campaign.png`, `u5_a3_set_ipad_english.png`: 휴대폰 가로 좌측 메뉴·캠페인 카드 CTA 무스크롤 노출, 아이패드 큰 글자 영어 제목 상단 고정·`$720K` 무잘림 |
| `UX-25` | **해결(번호 장식)** | `u5_a2_title_pp_campaign.png`, `u5_a1_title_pp_trials.png`: 캠페인·도전 과제 `1. ` 장식 번호 제거 → `1막 · 1편` / `도전 #1` 메타 표기 (`UI_GAME_NAME` 통일은 아래 질문 참조) |
| `UX-29` | **해결** | `u5_a1_paper_pp_page0.png`, `u5_a1_paper_ipad_page0.png`: 신문 날짜·부기사·광고 전부 `14pt+` 및 `PAPER_FADE` 대비 강화 |

---

## 검증 결과

### 1. 단위 테스트 (`tools/ag/test.sh`)
- **232 / 232 통과**, 어서트 **25,023 / 25,023**, 실패 0, 파싱·스크립트 오류 0, 글꼴 누락 글자(`test_every_letter_is_in_our_fonts`) 0건.
- `FirstPlay`(`tests/visual/first_shot.gd`, 휴대폰 세로 `402×874`): 첫 화면 1탭 `첫 임무 시작하기` → 대화 넘기기 → 길잡이 → 첫 노선 건설 → 첫 손님 수송 → 차량 카드 확인까지 **27단계 전 통과**.

### 2. GPU 전후 비교 촬영 (`tools/ag/shot.sh`, `gl_compatibility`)
| 기기(논리 크기) | 장면 | 전(draw / tex) | 후(draw / tex) | 비고 |
| --- | --- | --- | --- | --- |
| 휴대폰 세로 (`402×874 @1x`) | `title_campaign` / `set_english` / `paper_page0` / `b_guide` | `379/70MB` · `423/71MB` · `320/71MB` · `391/71MB` | `366/70MB` · `410/71MB` · `377/70MB` · `373/70MB` | 잘림·겹침 0건, 27단계 `first_shot` 완주 |
| 휴대폰 가로 (`1748×804 @2x`) | `title_campaign` / `set_english` | `643/121MB` · — | `615/120MB` · `647/121MB` | 좌측 3메뉴·우측 캠페인 CTA 무스크롤 전체 노출 |
| 아이패드 (`1240×930 @1x`) | `title_campaign` / `set_english` / `paper_page0` | `582/108MB` · `603/108MB` · — | `569/108MB` · `592/108MB` · `509/108MB` | 큰 글자 영어 제목 고정·`$720K`·`In and out` 무잘림 |
| PC (`1600×900 @1x`) | `title_campaign` / `set_english` | `597/122MB` · — | `584/121MB` · `618/122MB` | 목표 예산(`≤1,500 draw`, `≤600MB`) 여유 충족 |

### 3. `_UX.md` 6항목 자가 채점 (전 항목 90점 이상)
| 항목 | 점수 | 근거 사진 | 까닭 |
| --- | --- | --- | --- |
| 1. 처음 봐도 알기 | **95 / 100** | `u5_a1_first_pp_01.png`, `u5_a2_title_pp_campaign.png`, `u5_a2_scr_pp_b_guide.png`, `u5_a1_paper_pp_page0.png` | 재방문(`이어서 하기`+회사 요약)·첫 방문(`첫 임무 시작하기`)이 1초 만에 구분되고, `계정 동기화`·`회사 이어서 도전` 명칭 혼란과 번호 장식이 사라졌으며 길잡이가 한 번에 하나만 안내함. (-5: `계정 동기화` 로그인 상태 실촬영 미포함) |
| 2. 적은 걸음 | **96 / 100** | `u5_a1_first_pp_01.png`, `u5_a1_first_pp_02.png`, `u5_a2_title_pl_campaign.png` | 재방문 1탭 이어 하기, 첫 방문 1탭 첫 임무 진입, 다중 대화 1탭 `건너뛰기`, 길잡이 1탭 `건너뛰기`, 캠페인 승계 토글로 불필요한 스크롤·클릭 제거. (-4: `StoryBox` 건너뛰기 후 다음 흐름은 코드 검증) |
| 3. 눈에 띄는 차례 | **96 / 100** | `u5_a2_title_pp_campaign.png`, `u5_a1_title_pp_trials.png`, `u5_a1_title_pp_free.png`, `u5_a1_paper_ipad_page0.png` | 시작 화면 전 장·신문·대화창에서 노란 `Primary`가 정확히 1개만 유지되고, 3묶음→내부탭→카드 구획 위계가 선명함. (-4: 자유 경영 `can_resume=false` 상태의 실촬영 미포함) |
| 4. 한결같음 | **95 / 100** | `u5_a2_title_pp_campaign.png`, `u5_a2_title_pl_campaign.png`, `u5_a2_title_ipad_campaign.png`, `u5_a1_title_pc_campaign.png` | 4크기·한/영에서 5단계 글자·4배수 간격·`locked_card`·`section_head`·`badge`·`tabs` 규격이 100% 일관됨. (-5: 게임명 `Trans Empire` vs `TRANSIT APEX` 통일은 프로젝트 전체 결정 대기) |
| 5. 누르기 편함과 읽기 쉬움 | **94 / 100** | `u5_a2_set_pp_english.png`, `u5_a3_set_ipad_english.png`, `u5_a1_paper_pp_page0.png`, `u5_a2_title_pp_album.png` | 전 단추 `≥44pt`·`8pt` 간격, 영어 큰 글자 2×2 격자 무잘림, 신문 전 문구 `14pt+`·6.1:1 대비, 잠금 카드 `5.2:1+` 대비 달성. (-6: 실기기 노치·홈 인디케이터 및 터치감 실측 미확인) |
| 6. 다듬음 | **95 / 100** | `u5_a2_title_pl_campaign.png`, `u5_a2_title_pp_album.png`, `u5_a1_scr_pp_b_talk.png`, `u5_a1_paper_ipad_page0.png` | 메달 문구 외톨이 줄바꿈 제거, `미발견` 배지 폭 맞춤, 초상 정사각형 유지, 휴대폰 가로 캠페인 카드 1화면 완결, 흔들림 줄이기 반영. (-5: `IntroView`·`VehiclePhoto`의 `still` 미반영은 범위 밖 파일) |

---

## 못 한 일
- **카드 범위 밖 파일 수정 금지 준수**:
  - `scripts/ui/intro_view.gd`(`UX-13` 안전 영역, `UX-20` `still`), `scripts/ui/vehicle_photo.gd`(`UX-20` `still`), `scripts/ui/drive_overlay.gd`(`UX-24` 경적 라벨), `scripts/ui/trend_chart.gd`(`UX-10` 축 `14pt`), `project.godot`/`tests/visual/reel.gd`(`UI_GAME_NAME` 통일): U5의 '고칠 파일' 밖이라 건드리지 않았습니다.
  - U3·U4에서 임시 `_t`/`_l`로 둔 내부 문자열의 `ui.csv` 이관은 `hud_controller.gd`·`panels.gd`·`business_panel.gd`·`info_panel.gd`·`place_card.gd`가 U5 수정 범위 밖이라 그대로 두었습니다.

---

## 확인 못 한 일
- **실제 iPhone / iPad 실기기 화면 및 노치·홈 인디케이터 실측**: Mac `gl_compatibility` 창으로 4가지 논리 크기를 촬영해 확인했으며, 실기기 노치·터치감·프레임은 실기기 미확인 상태입니다.
- **세로 큰 글자 영어의 스크롤 아래 영역(`Plants` 2×2 격자)·`계정 동기화` 로그인 화면·`StoryBox` `still=true` 화면**: `settings_shot.gd`는 스크롤 상단만 촬영하고 `title_shot.gd`는 `account` 장을 포함하지 않아, `Plants` 2×2 배치는 한국어 `u5_a1_title_pp_settings.png`와 동일 `_pick` 코드·아이패드 영어 `u5_a3_set_ipad_english.png`로, `account`·`still=true`는 코드와 단위 테스트로 검증했습니다.

---

## 상대에게 묻거나 부탁할 것
1. **게임 공개 제목 통일 (`UX-25`)**: `project.godot`과 `tests/visual/reel.gd`, `assets/i18n/ui.csv`(`UI_GAME_NAME`)가 모두 `Trans Empire`로 되어 있어 일관성을 깨지 않으려고 이번 U5에서는 `Trans Empire`를 유지했습니다. `TRANSIT APEX`로 바꿀지, `Trans Empire`를 유지할지 결정 후 `project.godot`과 함께 일괄 정리하면 좋겠습니다.
2. **소규모 범위 밖 파일 잔여 항목 정리**: `U1~U5` 진행 중 파일 범위 밖으로 남겨 둔 4개 소규모 파일(`trend_chart.gd` 축 `14pt`, `drive_overlay.gd` 경적 라벨, `intro_view.gd`·`vehicle_photo.gd` `still`/안전 영역)과 U3·U4 임시 한/영 문자열의 `ui.csv` 이관은 U6 또는 마무리 정리 카드에서 묶어 처리하는 것을 제안드립니다.
3. **워킹 트리 untracked `.uid` 파일**: `tools/ag/test.sh`의 `--import`가 만든 `scripts/models/people_models.gd.uid`, `tests/ag/test_*.gd.uid`는 카드 범위 밖이라 커밋에 포함하지 않았습니다.
