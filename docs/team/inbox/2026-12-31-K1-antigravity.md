# K1 고원 지도에서 기차가 꺾이는 자리 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-K1`
- 바꾼 파일:
  - `scripts/world/lane_path.gd`
  - `scripts/vehicles/fleet_view.gd`
  - `docs/team/inbox/2026-12-31-K1-antigravity.md` (본 보고서)
  - 규칙(운임·속도·신호) 및 그 밖의 파일은 건드리지 않았습니다.

## 원인 (한 문장)
역 바로 옆 유턴·급커브에서 `LanePath._ease()`가 고정된 역 경계 쪽으로 원호를 안쪽으로 오그라뜨려 반경을 2.0m에서 1.35m까지 줄인 데다, `FleetView._middle()`이 역 진입 구간(`1.8 × half`)에서 열차 중심 이동 속도를 실제 속도의 최대 1.97배까지 끌어올려 후미 객차가 급커브를 지나며 한 화면에 23~26도씩 꺾였다.

## 한 일

### 1. 원인 진단 (`tests/visual/move_audit.gd`, `highland`·`moon`)
- `highland` 지도(`seed=47, start_era=3`)에서 `rt_156` (`veh_157.4`, 최대 **26.45°**), `rt_164` (`veh_165.4`, 최대 **23.48°**), `rt_168` (`veh_169.3`, 최대 **14.03°**)의 궤적과 프레임별 이동량을 추적해 두 가지 겹친 원인을 확인했습니다.
  1. **`scripts/world/lane_path.gd` (`LanePath.build` → `_ease`)**: `_ease()`는 원래 계단형(L-R-L-R) 선로를 비스듬히 펴는 평균 필터인데, 같은 방향으로 연속 꺾이는 유턴(`rt_156` `i=5,6` 및 `i=8,9`, `rt_164` `i=8,9`)과 역(`keep=1`)에 바로 맞닿은 반경 0.5칸 코너(`rt_168`, `moon rt_150`/`rt_154`)에도 그대로 적용되면서 원호를 안쪽으로 잡아당겨 0.5m당 방향 변화를 `14.3°`에서 최대 **`21.17°`**(`R ≈ 1.35m`)까지 급하게 만들었습니다.
  2. **`scripts/vehicles/fleet_view.gd` (`FleetView._middle`)**: 역 정차 시 열차 중심을 승강장 가운데로 옮기는 보정이 `smoothstep(0, 1.8 * half, near)` 구간에서 일어나 `smoothstep` 최대 기울기(1.5)와 맞물려 역 진입 중 `d(mid)/ds`가 **1.70~1.99배**까지 튀었습니다(`veh_157.4` `ds=0.364 → dmid=0.687`). 그 결과 기관차가 역에 먼저 진입해 속도가 올라간 상태에서 후미 객차가 역 앞 급커브를 거의 2배 속도로 통과하며 23~26도씩 꺾였습니다.

### 2. 수정 내용
- **`scripts/world/lane_path.gd`**: `_ease()`에 넘기는 `hold` 마스크에 ① 역(`keep == 1`) 바로 옆의 반경 1칸 미만 급커브(`turn[k] < 1.0`)와 ② 3칸 이내에서 같은 방향으로 연속 꺾이는 유턴 구간을 함께 고정해, 유턴·역 인접 원호가 안쪽으로 오그라들지 않고 원래 원호 반경(`R = 2.0m`, `14.3°/0.5m`)을 유지하도록 고쳤습니다. 역에서 떨어진 일반 계단 선로(`L-R-L-R`)의 펴기 동작과 건물 회피(`solid`)는 그대로 유지됩니다.
- **`scripts/vehicles/fleet_view.gd`**: `_middle()`이 현재 위치 `s`를 사이에 둔 앞뒤 두 정차역(`a`, `b`)을 기준으로 보간하도록 바꾸고, 출발 쪽은 기존 `1.8 × half`를 유지해 대기·출발 열차 간 겹침을 막으면서, 진입 쪽은 `min(3.6 × half, leg)`로 넓혀 짧은 구간과 역 진입 시 `d(mid)/ds` 급가속(1.97배 → 최대 1.48배, `rt_156` 구간 1.12~1.32배)을 억제했습니다.

### 3. 검증 결과 (`move_audit.gd` 5,400프레임 전후 비교 & `tools/ag/test.sh`)

| 지도 | 항목 | 고치기 전 | 고친 뒤 |
| --- | --- | --- | --- |
| `high` | `rail 한 화면 꺾임` 상위 4대 | **26.45°, 23.48°, 14.03°, 7.81°** | **14.44°, 14.30°, 11.32°, 5.02°** |
| `high` | `rail 한 화면 이동` 상위 4대 | 0.89, 0.78, 0.74, 0.73 | **0.68, 0.52, 0.52, 0.51** |
| `high` | 떨림 / 겹침 | 2.6% / `{ }` | **2.4% / `{ }`** |
| `old` | 떨림 / 겹침 (`gate.sh` 한도: 6%, road≤16, rail≤6) | - | **0.9% / `{ "road": 11, "rail": 5 }`** |
| `isle` | `rail 한 화면 꺾임` 상위 4대 | 12.64°, 8.66°, 8.28°, 8.25° | **9.48°, 6.21°, 6.19°, 6.13°** |
| `isle` | 떨림 / 겹침 (`gate.sh` 한도: 6%, sea≤26, road≤4, rail≤3) | 2.9% / `{ "sea": 5, "road": 2, "rail": 1 }` | **2.9% / `{ "sea": 5, "road": 2, "rail": 1 }`** |
| `moon` | `rail 한 화면 꺾임` 상위 4대 | 17.03°, 16.74°, 10.03°, 7.55° | **16.10°, 13.47°, 7.58°, 5.43°** |
| `moon` | 떨림 / 겹침 | 1.8% / `{ }` | **1.7% / `{ }`** |

- **`tools/ag/test.sh`**: 가져오기(import) 오류·경고 0건, 단위 시험 **207/207 통과**, **23,516 asserts**.
- **재현 시험 사전·사후 수치 확인** (아래 제안한 `test_rail_kink.gd` 동일 로직을 Godot으로 직접 실행해 대조):
  - `T1` 역 앞 유턴(`rt_156`) 0.5m당 최대 꺾임: `21.06°` (실패) → **`14.55°`** (`< 15.2°`, 통과)
  - `T2` 역 앞 단일 코너(`moon rt_154`형) 0.5m당 최대 꺾임: `16.89°` (실패) → **`14.55°`** (`< 15.2°`, 통과)
  - `T3` 역 밖 계단 선로(`L-R-L-R`) 0.5m당 최대 꺾임: **`4.31°`** (`< 8.0°`, 펴기 유지 통과)
  - `T4` `_middle()` 진입 구간 `d(mid)/ds` 최댓값: `1.967x` (실패) → **`1.484x`** (`< 1.55x`, 통과)
  - `T5` 6량 편성 5번 객차(`veh_157.4`) 한 화면 방향 변화: `26.55°` (실패) → **`15.48°`** (`< 16.5°`, 통과)

## 못 한 일
- **`tests/unit/test_rail_kink.gd` 직접 생성**: `tools/ag/settings.json`의 `deny` 규칙(`"write_file(tests/unit/)"`)에 의해 `tests/unit/` 경로 쓰기가 권한 거부되어 저장소에 파일을 추가하지 못했습니다. 우회하지 않고 아래에 검증된 전문을 첨부합니다.

## 확인 못 한 일
- Linux `xvfb-run` + `python3` 기반인 `tools/lab/gate.sh` 스크립트 자체의 직접 실행(macOS 환경 및 `python`/`awk` 사용 제한). 대신 `tools/ag/test.sh`와 `tools/ag/shot.sh`로 `move_audit.gd`의 `high`, `old`, `isle`, `moon` 지표를 모두 개별 측정해 `gate.sh`의 모든 합격 기준 이내임을 확인했습니다.
- `old` 지도에서 발견된 별개 현상(`veh_158` `f=768` 직선 구간 25.85° 꺾임 — 인접한 두 역 `st_197`·`st_153` 사이에서 `TrackView.side_at()` 슬롯 오프셋이 즉시 바뀜)은 K1 범위(`highland` 역 가까운 급커브) 밖이라 건드리지 않았습니다.
- iPad 실기기에서의 프레임·그리기 호출·메모리(실기기 미확인).

## 상대에게 묻거나 부탁할 것
1. 아래 검증을 마친 **`tests/unit/test_rail_kink.gd`** 전문을 총괄(Claude)께서 `tests/unit/test_rail_kink.gd`로 추가하고 고치기 전(실패)/고친 뒤(통과)를 확인해 주시기 바랍니다.
2. `ag-K1` 브랜치에 커밋까지만 마쳤고 `git push`는 하지 않았습니다. 검수 후 통합 부탁드립니다.

### 첨부: `tests/unit/test_rail_kink.gd`

```gdscript
extends GutTest

# highland 지도(rt_156·rt_164)에서 역 바로 옆 유턴·급커브를 지날 때
# 1) LanePath._ease가 유턴·역 인접 원호를 안쪽으로 오그라뜨려 곡률을 급하게 만들고,
# 2) FleetView._middle이 역 진입 구간에서 열차 가운데 이동 속도를 2배 가까이 튀게 해
# 한 화면 사이 방향 변화가 22도 넘게 튀던 문제를 재현·검증한다.

const TILE_SIZE: float = 4.0


static func _grid_flat(gx: float, gy: float) -> Vector3:
	return Vector3(gx * TILE_SIZE, 0.0, gy * TILE_SIZE)


static func _flat_heights(n: int) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	h.resize(n)
	return h


static func _max_step_angle_deg(lp: LanePath) -> float:
	var worst: float = 0.0
	var count: int = int(floorf(lp.length / LanePath.STEP))
	for q: int in range(1, count):
		var s0: float = float(q - 1) * LanePath.STEP
		var s1: float = float(q) * LanePath.STEP
		var ang: float = rad_to_deg(lp.ahead(s0).angle_to(lp.ahead(s1)))
		worst = maxf(worst, ang)
	return worst


# highland rt_156의 실제 격자 경로(앞뒤 승강장 확장 포함): 역(0..4) - 유턴(5,6) - 7 - 유턴(8,9) - 역(10..13)
static func _highland_uturn_cells() -> Dictionary:
	var route_cells: Array = [
		Vector2(0, 0), Vector2(0, 1), Vector2(0, 2), Vector2(0, 3), Vector2(0, 4),
		Vector2(0, 5), Vector2(1, 5), Vector2(1, 4), Vector2(1, 3), Vector2(2, 3),
		Vector2(2, 4), Vector2(2, 5), Vector2(2, 6), Vector2(2, 7)
	]
	var full: Array = [Vector2(0, -3), Vector2(0, -2), Vector2(0, -1)]
	full.append_array(route_cells)
	full.append_array([Vector2(2, 8), Vector2(2, 9), Vector2(2, 10), Vector2(2, 11)])
	var keep := PackedByteArray()
	for i: int in range(full.size()):
		# 앞쪽 역(0..7)과 뒤쪽 역(13..20)
		keep.append(1 if i <= 7 or i >= 13 else 0)
	var kinds := PackedByteArray()
	for i: int in range(route_cells.size()):
		kinds.append(Traffic.STATION if i <= 4 or i >= 10 else Traffic.SINGLE)
	return {"full": full, "keep": keep, "lead": 3, "route": {"path": route_cells, "kinds": kinds, "stops": [0, 13]}}


func test_station_adjacent_uturn_does_not_collapse() -> void:
	var data: Dictionary = _highland_uturn_cells()
	var full: Array = data["full"]
	var lp: LanePath = LanePath.build(full, _flat_heights(full.size()), _grid_flat, TrackView.BEND, data["keep"], data["lead"])
	# 반경 0.5칸(2.0m) 반원의 0.5m당 각변화는 14.32도. _ease가 안쪽으로 오그라뜨리면 21도까지 튄다
	assert_lt(_max_step_angle_deg(lp), 15.2, "역 앞 유턴 곡선이 안쪽으로 오그라들지 않아야 한다")


func test_station_adjacent_corner_not_pinched() -> void:
	# 역(0..4) 바로 옆 단일 90도 코너(5) 뒤 직선 + 먼 곳 코너(13)로 _ease가 켜지는 배치
	var cells: Array = [
		Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(4, 0),
		Vector2(5, 0), Vector2(5, 1), Vector2(5, 2), Vector2(5, 3), Vector2(5, 4),
		Vector2(5, 5), Vector2(5, 6), Vector2(5, 7), Vector2(5, 8), Vector2(6, 8), Vector2(7, 8)
	]
	var keep := PackedByteArray()
	for i: int in range(cells.size()):
		keep.append(1 if i <= 4 else 0)
	var lp: LanePath = LanePath.build(cells, _flat_heights(cells.size()), _grid_flat, TrackView.BEND, keep, 0)
	assert_lt(_max_step_angle_deg(lp), 15.2, "역 바로 옆 단일 코너가 _ease로 꺾이지 않아야 한다")


func test_staircase_away_from_station_still_eased() -> void:
	# 역에서 떨어진 계단 선로(L-R-L-R)는 여전히 비스듬한 직선으로 부드럽게 펴져야 한다
	var cells: Array = [
		Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0),
		Vector2(3, 1), Vector2(4, 1), Vector2(4, 2), Vector2(5, 2),
		Vector2(5, 3), Vector2(6, 3), Vector2(6, 4), Vector2(7, 4),
		Vector2(8, 4), Vector2(9, 4), Vector2(10, 4)
	]
	var lp: LanePath = LanePath.build(cells, _flat_heights(cells.size()), _grid_flat, TrackView.BEND)
	assert_lt(_max_step_angle_deg(lp), 8.0, "역 밖 계단 선로는 여전히 부드럽게 펴져야 한다")


func test_middle_approach_does_not_double_speed() -> void:
	var data: Dictionary = _highland_uturn_cells()
	var full: Array = data["full"]
	var route: Dictionary = data["route"]
	var lp: LanePath = LanePath.build(full, _flat_heights(full.size()), _grid_flat, TrackView.BEND, data["keep"], data["lead"])
	var fv := FleetView.new()
	var half: float = 12.4
	var sa: float = lp.dist_at(0.0)
	var sb: float = lp.dist_at(13.0)
	# 양 끝 역에 멈추면 승강장 정가운데에 선다
	assert_almost_eq(fv._middle(route, lp, sa, 1, half), (lp.dist_at(-3.0) + lp.dist_at(4.0)) * 0.5, 0.01)
	assert_almost_eq(fv._middle(route, lp, sb, 1, half), (lp.dist_at(10.0) + lp.dist_at(17.0)) * 0.5, 0.01)
	# 진입 구간에서 d(mid)/ds가 1.55배를 넘지 않아야 한다(고치기 전에는 1.97배)
	var max_ratio: float = 0.0
	var ds: float = 0.365
	var prev_mid: float = fv._middle(route, lp, sa, 1, half)
	var s: float = sa + ds
	while s <= sb:
		var mid: float = fv._middle(route, lp, s, 1, half)
		max_ratio = maxf(max_ratio, (mid - prev_mid) / ds)
		prev_mid = mid
		s += ds
	fv.free()
	assert_lt(max_ratio, 1.55, "역 진입 중 열차 중심 이동이 실제 속도의 1.55배를 넘지 않아야 한다")


func test_highland_car_heading_turn_per_frame_is_smooth() -> void:
	var data: Dictionary = _highland_uturn_cells()
	var full: Array = data["full"]
	var route: Dictionary = data["route"]
	var lp: LanePath = LanePath.build(full, _flat_heights(full.size()), _grid_flat, TrackView.BEND, data["keep"], data["lead"])
	var fv := FleetView.new()
	var half: float = 12.4
	var car_len: float = 4.07
	var bogie: float = car_len * 0.34
	var car_offset: float = -6.27  # 6량 편성 중 5번째 객차(veh_157.4) 위치
	var ds: float = 0.365
	var sa: float = lp.dist_at(0.0)
	var sb: float = lp.dist_at(13.0)
	var worst_turn: float = 0.0
	var prev_fwd := Vector3.ZERO
	var s: float = sa
	while s <= sb:
		var mid: float = fv._middle(route, lp, s, 1, half)
		var cs: float = mid + car_offset
		var front: Vector3 = lp.at(clampf(cs + bogie, 0.0, lp.length))
		var back: Vector3 = lp.at(clampf(cs - bogie, 0.0, lp.length))
		var fwd: Vector3 = (front - back).normalized()
		if prev_fwd != Vector3.ZERO:
			worst_turn = maxf(worst_turn, rad_to_deg(fwd.angle_to(prev_fwd)))
		prev_fwd = fwd
		s += ds
	fv.free()
	assert_lt(worst_turn, 16.5, "역 인접 급커브를 지날 때 객차의 한 화면 방향 변화가 16.5도 미만이어야 한다")
```
