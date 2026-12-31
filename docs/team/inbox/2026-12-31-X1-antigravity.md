# X1 기차가 서로 막혀 멈추는 문제 보고 (Antigravity)

브랜치: `ag-X1` (push 안 함)

## 번호별 결과 요약

| 번호 | 판정 | 커밋 | 요약 |
| --- | --- | --- | --- |
| #1 | **고침** | `4be53dd` | 다중 칸 역 대기선 탈출(`waited > KNOT_AFTER`) 열차가 둘째 역 칸(`leaving == false`)에서 멈추던 문제 수정 |
| #2 | **고침** | `140c1c4` | 1칸 역(및 정차 없이 통과하는 역)에서 바로 복선으로 진입할 때도 `_room_beyond()`를 호출하도록 수정 |
| #3 | **틀린 지적** | `2d42f9f` | `_way_out()`에 `_crosses` 예외가 없어도 교착하지 않음(코드 미수정, 검증 시험만 추가) |
| #12 | **고침** | `8de1742` | `Traffic.rebuild()`에서 `bend`·`fast`가 없는 옛 저장(v2 및 도입 전 v3)의 노선 값을 경로·타일에서 복원 |

---

## 한 일

### 1. 수정 전 재현 확인 (`tests/ag/test_x1_traffic.gd` 작성 후 `tools/ag/test.sh` 선실행)
- 수정 전 전체 시험 결과: **209/212 통과, 3건 실패**(#1, #2, #12 실패 확인, #3 통과 확인).
  - `#1` 실패: 단선(`double=false`)·복선(`double=true`) 모두 대기선 탈출 열차가 역 안 둘째 칸(`path_index=1, state=waiting`)에 갇힘.
  - `#2` 실패: 1칸 역 사이 5칸 복선에서 B 역이 만석인데도 `Traffic.request(eng, v_a1, route, 1, 1)`가 `true`를 반환해 짧은 복선으로 미리 진입.
  - `#12` 실패: `bend`·`fast`를 제거한 옛 v3/v2 저장을 불러왔을 때 두 키가 복원되지 않았고, 1,000틱 뒤 `state_hash()`가 원본과 불일치.

### 2. 번호별 상세 조치

- **#1 (고침, `4be53dd`)** — `scripts/engine/traffic.gd`, `tests/ag/test_x1_traffic.gd`
  - **원인**: 정차 칸에서 대기선 탈출(`leaving and waited > KNOT_AFTER`)로 첫 역 칸(`j`)을 통과한 뒤 `waited`가 0으로 초기화되고, 다음 역 칸(`j + dir`)에서는 `leaving == false`가 되어 `_claim`을 다시 요구하며 역 안에 갇힘. R2 보고서가 제안한 `not v["run"].is_empty()` 조건은 복선(긴 복선에서 `run`이 비어 있음)을 놓치므로 상태 없는 판정으로 설계함.
  - **수정**: `_past_stop(route, at, dir)`(첫 커밋 `_exiting_station` → #2에서 통합)를 추가해, 같은 역의 정차 칸을 이미 지나 남은 승강장 칸을 빠져나가는 중(`exiting == true`)이면 `_claim`을 다시 요구하지 않게 함. 새 차량 필드를 늘리지 않아 저장 호환성과 결정성을 유지함.
  - **시험**: `test_1_multi_tile_station_yard_escape_exits_single_and_double` — 단선·복선 모두 충돌·승강장 정원 초과 없이 바깥 선로로 정상 탈출 확인.

- **#2 (고침, `140c1c4`)** — `scripts/engine/traffic.gd`, `tests/ag/test_x1_traffic.gd`
  - **원인**: `_room_beyond()`가 `kinds[j] == STATION` 안의 `_way_out()`에서만 불려, 1칸 역처럼 정차 칸 다음 칸(`j`)이 바로 `DOUBLE`인 경우 짧은 복선 여유 검사를 건너뜀.
  - **수정**: `Traffic.request()`에서 `kinds[j] == DOUBLE and kinds[j - dir] == STATION and not _past_stop(route, j - dir, dir)`일 때 `_room_beyond(eng, v, route, j, dir)`를 호출하도록 추가. 다중 칸 역은 이미 정차 칸을 떠날 때 `_way_out()`에서 `_room_beyond()`를 거쳤으므로 `_past_stop`으로 중복 호출(후속 `DOUBLE_WISH`에 의한 역 출구 정체)을 방지함.
  - **시험**: `test_2_one_tile_stations_short_double_track_respects_room_beyond` — 1칸 역 사이 5칸 복선·5칸 열차 4대에서 만석 시 진입 차단 및 3,000틱 동안 충돌 0·`Unstick` 후진 0·최장 대기 300틱 미만·전 열차 수익 발생 확인.

- **#3 (틀린 지적, `2d42f9f`)** — `tests/ag/test_x1_traffic.gd` (코드 미수정)
  - **까닭**:
    1. 다중 칸 역 정차 칸(`leaving == true`)에서 `_way_out()` 194줄의 `who != ""`에 막혀 반환한 열차 `v1`은 `body == []`, `run == []`, `ahead == []`이며 `_reserve_run`·`_room_beyond`에 진입하지 않아 새 `wish`도 세우지 않음(설령 이전에 `wish`가 있었더라도 선로 위 열차는 `from_station == false`라 `wishes`에 양보하지 않음).
    2. `v1`이 쥔 유일한 자원인 역 A 승강장도 역이 만석이면 `YARD_AFTER`(40틱) 뒤 `yield_platform()`이 즉시 비우므로, 교차 칸 `e`에 걸쳐 역 A 진입을 기다리는 열차 `v2`를 `v1`이 영영 막는 상호 교착이 성립하지 않음.
    3. 반대로 `_way_out()`에 `waited > KNOT_AFTER and _crosses(...)`를 넣으면, `v1`이 역 안 첫 칸으로 움직이며 `waited`가 0으로 초기화되어 바깥 단선·상대 승강장을 미리 점유한 채 역 출구에서 또 300틱 멈추고, 끝내 `v2`가 서 있는 `e` 칸에 진입해 두 열차가 같은 `_body_key`에 겹치며 `occ_body`를 덮어쓰게 됨(카드의 "기차끼리 겹치지 않는다" 위반).
  - **시험**: `test_3_station_exit_crossing_yields_without_deadlock_or_overlap` — 역 A(5칸, 승강장 1개) 출구 직전 직교 교차 칸 `(9,10)`에 `v2`가 걸쳐 있고 `v1`이 `KNOT_AFTER` 넘게 대기한 강제 상태에서, `v1`이 겹쳐 출발하거나 바깥 단선을 선점하지 않으며 `yield_platform`으로 승강장을 즉시 비우고 이어진 2,500틱 운행이 교착·겹침 없이 정상 진행함을 검증.

- **#12 (고침, `8de1742`)** — `scripts/engine/traffic.gd`, `tests/ag/test_x1_traffic.gd`
  - **원인**: `SaveCodec.read()`는 모든 버전에서 `Traffic.rebuild(eng)`를 부르지만, `Traffic.rebuild()`는 `not route.has("halts")`일 때만 `describe_path()`를 부르고 `bend`·`fast`는 복원하지 않아 옛 저장(v2 및 `bend` 도입 이전 v3)에서 굽이 감속과 고속선로 표시가 사라짐.
  - **수정**: `Traffic.rebuild()`에서 `route["status"] == "ok"`인 노선에 `bend`(철도·진공관)나 `fast`가 없으면 `RouteSystem.bend_caps()`와 타일 `fast_<mode>` 플래그로 `RouteSystem._trace()`와 동일하게 복원함. 기존 v3 저장은 이미 키를 갖고 있어 변경 없음(`save_codec.gd` 수정 불필요).
  - **시험**: `test_12_legacy_save_restores_bend_and_fast` — `bend`·`fast`가 없는 v3·v2 저장 모두 원본과 동일한 `bend`·`fast` 복원 및 1,000틱 뒤 원본과 `state_hash()` 완전 일치 확인.

### 3. 최종 시험 결과
- `tools/ag/test.sh` 전체 통과: **212/212 Tests, 24,474 Asserts, 새 경고·오류 0건**.
- 수정한 파일: `scripts/engine/traffic.gd`, `tests/ag/test_x1_traffic.gd`, `docs/team/inbox/2026-12-31-X1-antigravity.md` (기존 시험 파일 및 범위 밖 파일 미수정).

## 못 한 일
- 없음. (배정된 1, 2, 3, 12번 모두 코드 재현·조치·시험·번호별 커밋을 완료했습니다.)

## 확인 못 한 일
- 실제 Mac GPU 화면 실행이나 iPad 실기기 플레이 확인은 수행하지 않았습니다(시뮬레이션 엔진 로직 카드 범위).
- Godot `--import` 실행 시 자동 생성된 `tests/ag/test_ag_ready.gd.uid`, `tests/ag/test_x1_traffic.gd.uid`는 카드 범위 밖 미추적 파일로 두고 스테이징·커밋하지 않았습니다.

## 상대에게 묻거나 부탁할 것
- 병렬로 여러 카드의 `tools/ag/test.sh`가 동시에 돌 때 `tests/unit/test_save_codec.gd`가 고정 경로 `user://gut_test_slot.save`를 써서 일시 충돌이 한 차례 발생했습니다(재실행 시 212/212 통과). 추후 병렬 시험 시 테스트별 임시 저장 파일명을 분리해 두면 안전할 것 같습니다.
- `ag-X1` 브랜치의 커밋(`4be53dd`, `140c1c4`, `2d42f9f`, `8de1742` 및 이 보고서 커밋)을 검토·통합 부탁드립니다.
