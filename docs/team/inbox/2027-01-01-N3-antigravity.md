# N3 완료 보고 (Antigravity)
- 한 일: `tests/ag/test_n3_ground.gd` 7개 시험(굽은 길·계단 길·1칸·2칸·역 인접·도시/공장 보호·철거 복원)과 `test_n1_tunnel.gd` 최소 이동 시험 추가. `way_view.gd` 입구 이동을 거리순(접선→현) 최소 탐색·상한(안쪽 3.0, 바깥 1.25)으로 줄이고 굴 밖 선로 좌우 ±0.45 표본 수집. `terrain_view.gd`에서 구멍 제외 표본 기준으로 이웃 높이 점을 필요한 만큼만 낮추고(도시·공장·역·바다 제외) `_open_saved`로 철거 시 원복.
- 검사: `tools/ag/test.sh` 전체 통과(255/255, Asserts 25380, 오류 0). `shot.sh` `n1_look.gd` 실행 후 `look_diag0~2.png` 육안 확인(입구 앞 땅 침범 없음).
- 못 한 일: 없음.
- 확인 못 한 일: 현재 `ag-N3`의 `line_planner`에서는 `n1_look.gd`(seed 47)가 입구 6개·깎은칸 0개를 생성해 `open0~1` 사진이 나오지 않음(`diag0~2`만 촬영, 깎은 길·이웃 절개지·역 인접은 `test_n3_ground.gd`로 검증).
- 부탁할 것: `c-T02-track` 기준 `n1_look.gd`에서 `open1` 재촬영 확인 부탁드립니다.
