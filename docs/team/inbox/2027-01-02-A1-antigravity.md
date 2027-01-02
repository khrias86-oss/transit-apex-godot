# A1 완료 보고 (Antigravity)
- 한 일: `ui_kit.gd`에 `DRAG_SLOP = 8.0`을 두고 `let_go()`가 화면 밖 `MouseMotion`으로 hover를 먼저 푼 뒤 release를 보내도록 수정했으며, 모든 `button()`·`on_tap()`(카드·접는 줄)과 `touch_scroll.gd`가 8px 초과 끌기 시 누름을 취소하고 끌기 끝 에뮬레이션 release를 차단하게 변경. `hud_layout.gd`·`goal_hud.gd`에서 `_coach`를 `z_index=4`·메뉴 앞 트리 순서와 최소 높이 기반 배치로 고정해 말풍선 중에도 메뉴 5개가 모두 열리게 했고, 낮은 가로 화면(`avail_h < 380`, 760x360 포함)에서 오른쪽 메뉴 5개를 아이콘+글자 한 줄 배치로 전환해 안전 영역 안(44pt+, 간격 8pt)에 수용. `main.gd`에 `_input()`과 `VEHICLE_TAP_RADIUS = 44.0` 화면 거리 탐색을 추가. `tests/ag/test_a1_touch.gd` 5개 시험 추가.
- 검사: `tools/ag/test.sh` 전체 통과(275/275, Asserts 26085, 오류·경고 0). `tools/ag/shot.sh`로 402x700·760x360·1376x1032·1920x1080 화면 촬영 확인 및 `first_shot.gd` 402x700 25단계 이상 진행 로그 확인(목록 끌기·갈래 9종·새 노선 짓기 통과).
- 못 한 일: 없음.
- 확인 못 한 일: 실기기 아이폰 사파리 터치와 실제 모바일 노치 안전 영역(`OS.has_feature("mobile")`) 수치는 Mac 환경이라 미실측. `first_shot.gd`는 `shot.sh`의 출력 30줄 제한으로 26~27단계 로그 문자열 전체는 잘려 단위 시험(`test_05_vehicle_tap_radius_44pt`)으로 44pt 반지름을 검증.
- 부탁할 것: 총괄에서 402x700·760x360 `first_play` 전체 완주(27/27)와 아이폰 실기기 터치 확인 후 `integration` 병합 검토 부탁드립니다.
