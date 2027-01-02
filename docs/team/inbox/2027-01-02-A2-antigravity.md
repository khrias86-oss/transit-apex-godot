# A2 완료 보고 (Antigravity)
- 한 일: `traffic.gd`에서 추종 간격(`GAP_TILES=3`), 다중 칸 역 출구 경합 방지(`_throat_busy`), 장기 대기 열차 양보(`_senior_at_stop`), 만석 역·앞차 감속 거리(`signal_room`) 추가. `ops_system.gd`에 수단별 1배속 기본 정차(버스 4초·트럭 6초·기차 8초·비행기 12초·배 15초, 짐 최대 1.6배, 60칸 이하 옛 단위 시험 지도는 기존 규칙 유지), 기차 종점 회차(+3초·완속 출발 1.5초), 수단별 운임 보정 상수(`DWELL_FARE_MULT`) 추가. `fleet_view.gd`에서 회차 `soft` 지연 버그·만석 역 진입 보정·차량기지 출고 게이트를 고치고, 종점 회차 후반 기관등/미등 전환(2 draw call)과 정차 시간에 맞춘 순차 하역·적재를 적용. `tests/ag/test_a2_dwell.gd` 8개 시험 추가(커밋 `993583f`).
- 검사: `tools/ag/test.sh` 전체 통과(278/278, Asserts 26,127, 오류 0). `tools/ag/shot.sh`로 `tests/visual/move_audit.gd`(`isle`) 재측정 결과 철도 겹침 5 → 0(한도 3, `(68,64)` 겹침 0, 전체 겹침 `{road:1, air:1, sea:1}`, 오류 0).
- 못 한 일: `scripts/engine/line_planner.gd`와 `balance.gd`는 카드의 '고칠 파일' 범위 밖이라 수정하지 않았음(추천 차량 수 공식 `LinePlanner.estimate`는 미변경, 대신 `ops_system.gd`의 `DWELL_FARE_MULT`로 5개 수단 1년 수입 ±8% 이내 보정).
- 확인 못 한 일: `move_audit.gd`의 `isle` 외 다른 세트(`high`, `old`, `port`, `moon`), iPad/PC 전후 스크린샷 육안 확인, iPad 실기기 프레임·메모리 실측.
- 부탁할 것: `LinePlanner.estimate`의 추천 차량 수·예상 매출에 새 정차 시간과 `OpsSystem.DWELL_FARE_MULT`를 반영할지 검토 부탁드립니다.
