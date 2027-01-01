# N4 완료 보고 (Antigravity)
- 한 일: `scripts/engine/pressure_system.gd` 신설(모든 수치 맨 위 상수)로 세기(`state["pressure"]`), 경쟁사 정면 대결(상위 5노선·최대 2사·24개월 쿨다운·소식), 화물 포화(`state["glut"]`·실제 운임과 견적 일치·최초 1회 소식), 25대 초과 차량 관리비(수입 12% 상한·결산 `run` 합산)를 구현하고 `ai_system.gd`, `ops_system.gd`, `line_planner.gd`, `calendar_system.gd`에 호출부만 연결. `assets/i18n/engine.csv` 한·영 소식 2종 추가, `tests/ag/test_n4_pressure.gd` 5개 시험 추가.
- 검사: `tools/ag/test.sh` 전체 통과(260/260, Asserts 25573, 오류 0).
- 못 한 일: 없음.
- 확인 못 한 일: 장기 모의 운영에서의 수치 밸런스(설계대로 상수만 모아 두었으며 추후 모의 운영으로 재조정 예정).
- 부탁할 것: `ag-N4` 커밋 검토 및 모의 운영 기준 상수 조정 부탁드립니다.
