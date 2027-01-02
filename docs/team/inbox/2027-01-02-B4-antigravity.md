# B4 완료 보고 (Antigravity)
- 한 일: 300×300 대륙 단위 스트리밍(`terrain_view`, `world_builder_3d`, `city_view`, `road_view`, `track_view`, `station_view`, `wildlife`) 구현 — 활성 대륙과 경계만 프레임 예산(6ms)으로 분할 생성하고, 비활성 대륙은 언로드하며 4대륙 먼 모습(땅 덩어리 프록시+도시 점) 표시. `camera_rig_3d` 최대 축소(가로 1850/세로 2850, `far` 확장) 및 광역 대륙 이름 단추, `minimap_control` 바닷길(청색 점선)·하늘길(금색 호)·4대륙 이름 클릭 이동 및 바이트 배열 고속 굽기, 3막 열림 장면(7.2초<8초, 건너뛰기, `still` 움직임 줄이기, 2막→3막 자동 발동), `assets/i18n/ui.csv` 한/영 번역 12건 추가. 병목 3종(`Wildlife` 50×50 구역 부분 무효화, `Spinner` 원거리 구 경계 휴면+`still` 정지, `StationView` 둘레 변화 감지) 수정 및 `tests/ag/test_b4_view.gd` 4종 추가(`tools/ag/test.sh` 316/316 통과, Asserts 42,779, 경고·오류 0).
- 300×300 앞뒤 측정(seed 4201, 헤드리스):
| 항목 | 변경 전 | 변경 후 | 비고 |
| --- | ---: | ---: | --- |
| 초기 `rebuild_all` / 건설 `rebuild_infra` | 2,205.0 ms / 193.9 ms | 513.1 ms / 99.4 ms | -76.7% / -48.7% (1.5초 기준 충족) |
| 건설 후 `Wildlife` / 대륙 이동 최대 프레임 | 395.5 ms / — | 29.9 ms / 43.7 ms | -92.4% / 0.5초(500ms) 미만 |
| 초기 3D 노드 / 대기 자연 청크 | 2,656 / 1,849 | 218 / 484 | -91.8% / -73.8% |
| 정적 메모리 증분 / 빌드 직후 | 211.16 MB / 429.16 MB | 151.91 MB / 374.52 MB | -59.25 MB / -54.64 MB |
- 못 한 일: 항목 4의 `LinePlanner.quote` 중복 길찾기 최적화는 `scripts/engine/line_planner.gd`가 B4의 '고칠 파일' 범위 밖(총괄 폴더)이라 수정하지 않음.
- 확인 못 한 일: `tests/visual/`이 범위 밖이라 300×300 네 대륙 축소·3막 열림 장면의 실제 GPU 스크린샷 촬영 및 아이폰 사파리/아이패드 실기기 프레임(50fps)·웹 메모리(1100MB)·그리기 호출 실측은 미확인.
- 부탁할 것: `scripts/engine/line_planner.gd`의 `_find_layout` 중복 길찾기 캐싱을 엔진 쪽 카드에서 처리해 주시고, `ag-B4` 검증 및 300×300 실화면 점검 후 `integration` 병합 검토 부탁드립니다.
