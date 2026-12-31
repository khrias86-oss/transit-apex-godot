# U6 바뀐 화면 다시 재기 보고 (Antigravity)

- 브랜치: `ag-U6` (`2e783d5` 모음: U5 기준, 코드 수정 없음)
- 기준 문서: `docs/plan/cards/U6.md`, `docs/plan/cards/_UX.md`, `docs/ux/AUDIT.md`, `docs/ux/BLUEPRINT.md`
- 만든 파일: `docs/ux/REVIEW.md`, `docs/team/inbox/2026-12-31-U6-antigravity.md`

---

## 한 일

1. **4가지 기기 크기 전 화면 GPU 재촬영 (`tools/ag/shot.sh`, `gl_compatibility`)**:
   - `AUDIT.md`와 동일한 논리 크기 4종(`402×874 @1x` 휴대폰 세로, `1748×804 @2x` 휴대폰 가로, `1240×930 @1x` 아이패드, `1600×900 @1x` PC)에서 `ui_walk.gd`, `settings_shot.gd`(보통·큰 글자·색 구분·영어·영어 큰 글자 회사 창), `screens_shot.gd`, `menu_shot.gd`, `title_shot.gd`, `paper_shot.gd`, `renew_shot.gd`, `first_shot.gd`(27단계 완주) 전체를 새로 촬영(`builds/shots/u6_*`)하고 육안 검수했습니다.
   - `tools/ag/test.sh` 실행으로 단위 시험 **232 / 232 통과**, 어서트 **25,023 / 25,023**, 파싱·스크립트 오류 0건을 확인했습니다.
2. **코드 전수 정적 감사 + 스크린샷 대조로 `docs/ux/REVIEW.md` 작성**:
   - 만든 사람 편을 들지 않고 `AUDIT.md`의 32개 문제(`UX-01`~`UX-32`)를 하나씩 재판정했습니다: **풀림 21건 · 덜 풀림 10건 · 안 풀림 1건 (`UX-24`)**. 치명 결함(심각도 4)은 **5건 → 0건**으로 전부 해소/경감되었습니다.
   - U2~U5 과정에서 새로 생기거나 검수 중 새로 확인된 문제 **8건(`UX-33`~`UX-40`, 이 중 심각도 3이 5건)**을 발굴했습니다.
   - **심각도 3 이상 잔여 항목 총 8건**의 정확한 파일과 줄을 `docs/ux/REVIEW.md` 7장에 기록했습니다:
     1. `UX-03` (`hud_controller.gd:828-837, 845-851`): 시작 화면 상단 탭 위 토스트 침범(`u6_scr_ipad_a_album.png`, `title.visible` 누락) + 패널 하단 `StoryBox` 겹침(`u6_scr_pp_d_trade.png` 등)
     2. `UX-10` (`trend_chart.gd:33-36`, `info_panel.gd:266, 299`): `TrendChart` 축 글자 `11pt` + 운임표 화물 열 `76pt` 고정 폭의 영어 긴 화물명 잘림 구조
     3. `UX-14` (`hud_controller.gd:311-319`, `assets/i18n/ui.csv:4, 150`): 휴대폰 세로 큰 글자(`size=2`, `340pt`) 영어 하단 도크 `Company`→`Comp`, `Business`→`Busine` 잘림(`u6_set_pp_panel_big.png`)
     4. `UX-33` (`title_screen.gd:186-187`): 시작 화면 이어 하기 요약이 없는 키 `state["date"]`를 읽어 연도가 항상 `1950년`으로 고정 출력되는 버그
     5. `UX-34` (`music_panel.gd:18-23`, `settings_view.gd:59-61`): 음소거 상태에서 시작 화면 `설정` 장을 열면 `이어서 하기` + `소리 켜기` `Primary` 2개 중복
     6. `UX-35` (`hud_controller.gd:1678-1699`): 차고 모달 자금 부족 시 `모두 바꾸기`/`한 대 더 넣기` 비활성화 누락
     7. `UX-36` (`business_panel.gd:515-516`): 임원 2명 이상 계약 만료 임박 시 `연장` `Primary` 단추 다중 중복
     8. `UX-37` (`panels.gd` 50, `place_card.gd` 33, `business_panel.gd` 32, `hud_controller.gd` 32, `info_panel.gd` 19 → 총 166곳): 임시 `_l`/`_t` 하드코딩 문자열의 `assets/i18n/ui.csv` 미이관
   - 다섯 가지 핵심 과업 걸음 수 앞뒤 비교와 `_UX.md` 6항목 냉정 채점 결과를 기록했습니다:
     - 처음 봐도 알기 **87**, 적은 걸음 **91**, 눈에 띄는 차례 **86**, 한결같음 **84**, 누르기 편함과 읽기 쉬움 **85**, 다듬음 **88** (평균 **86.8**, 5개 항목 90점 미만으로 추가 마감 필요).

---

## 못 한 일

- **코드 수정**: U6 카드의 원칙("코드는 고치지 않는다. 만들 파일: `docs/ux/REVIEW.md`")에 따라 발견된 심각도 3 항목 8건과 소규모 파일 잔여 결함은 일절 수정하지 않고 `docs/ux/REVIEW.md`에 파일·줄 단위로 보고만 했습니다.

---

## 확인 못 한 일

- **실제 iPhone / iPad 실기기 렌더링·노치·홈 인디케이터·터치감·프레임/발열**: Mac `gl_compatibility` 창 촬영과 코드 대조만 수행했으며, 실기기 실측은 미확인입니다.
- **전체 놀이·자료실·사업·신문·노선 견적 화면의 영어 실촬영**: `tests/visual/`의 `ui_walk.gd`, `menu_shot.gd`, `screens_shot.gd`, `paper_shot.gd`, `renew_shot.gd`, `title_shot.gd`, `first_shot.gd`가 `TranslationServer.set_locale("ko")`로 고정되어 있고 테스트 파일 수정이 금지되어 있어, 영어 실렌더 확인은 `settings_shot.gd` 4크기(설정 + 시작 화면 + 회사 창)로 수행하고 나머지 화면의 영어 넘침은 코드 고정 폭(`info_panel.gd:266, 299` 등)과 `ui.csv` 대조로 점검했습니다.
- **미니맵 열림, `[≡]` 빠른 메뉴, 견적 `[세부]` 펼침, 자금 부족/경로 오류 띠, `SELL_VEHICLE` 확인 창, 역·공장 카드(`PlaceCard`), `계정 동기화` 로그인 화면, `IntroView`, 미니게임 3종(`arcade_*.gd`), PC 키보드 Tab 초점 순회, `still=true` 동적 정지 실촬영**: 기존 시각 스크립트에 해당 단계가 없어 코드와 동일 부품 렌더링 기준으로 확인했습니다.

---

## 상대에게 묻거나 부탁할 것

1. **심각도 3 잔여 8건 + 소규모 파일 마감 카드 편성 제안**: `REVIEW.md` 7장에 정리한 심각도 3 항목 8건(`UX-03`, `UX-10`, `UX-14`, `UX-33`, `UX-34`, `UX-35`, `UX-36`, `UX-37`)과 그동안 카드 범위 밖으로 남겨 둔 소규모 파일 5개(`trend_chart.gd`, `drive_overlay.gd`, `intro_view.gd`, `vehicle_photo.gd`, `music_panel.gd`, 및 `main.gd:46` `company_name`)를 한 카드에서 정리할 수 있게 파일 범위를 열어 주시면 전 항목 90점 이상으로 마감할 수 있습니다.
2. **시각 시험 스크립트 영어 로케일 옵션(`--lang=en`) 추가 검토**: `tests/visual/ui_walk.gd` 등 Claude 담당 폴더의 스크립트에서 `--lang=en` 인자를 받도록 열어 주시면, 운임표·노선 견적·사업·신문까지 영어 실렌더 검증을 100% 수행할 수 있습니다.
3. **게임 공개 제목 통일 결정 (`UX-25`)**: `UI_GAME_NAME`(`Trans Empire` vs `TRANSIT APEX`)을 어느 쪽으로 통일할지 방향을 알려 주시면 마감 패치에 함께 반영하겠습니다.
4. **워킹 트리 untracked `.uid` 파일**: `tools/ag/test.sh` 실행 중 Godot `--import`가 생성한 `scripts/models/people_models.gd.uid`, `tests/ag/test_*.gd.uid` 5개는 카드 범위 밖이라 커밋에 포함하지 않았습니다.
