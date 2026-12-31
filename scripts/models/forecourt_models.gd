class_name ForecourtModels
extends RefCounted

# 역 앞 광장, 항구, 공항의 소품·차량·부속 건물 25종 (카드 D1).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 바닥 가운데(y = 0).
# 실제 상표·글자는 쓰지 않으며, 표지와 간판은 도형으로만 표현한다.


static func names() -> Array:
	return [
		"luggage_cart_a",
		"porter_a",
		"newsstand_a",
		"clock_post_a",
		"flower_bed_a",
		"fountain_a",
		"bike_rack_a",
		"taxi_rank_a",
		"water_crane_a",
		"signal_box_a",
		"coal_stage_a",
		"container_stack_a",
		"container_stack_b",
		"forklift_a",
		"reach_truck_a",
		"barrel_stack_a",
		"crate_stack_a",
		"bollard_row_a",
		"gantry_small_a",
		"fuel_truck_a",
		"baggage_tug_a",
		"stairs_truck_a",
		"windsock_a",
		"radar_a",
		"hangar_small_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"luggage_cart_a": _luggage_cart_a(k)
		"porter_a": _porter_a(k)
		"newsstand_a": _newsstand_a(k)
		"clock_post_a": _clock_post_a(k)
		"flower_bed_a": _flower_bed_a(k)
		"fountain_a": _fountain_a(k)
		"bike_rack_a": _bike_rack_a(k)
		"taxi_rank_a": _taxi_rank_a(k)
		"water_crane_a": _water_crane_a(k)
		"signal_box_a": _signal_box_a(k)
		"coal_stage_a": _coal_stage_a(k)
		"container_stack_a": _container_stack_a(k)
		"container_stack_b": _container_stack_b(k)
		"forklift_a": _forklift_a(k)
		"reach_truck_a": _reach_truck_a(k)
		"barrel_stack_a": _barrel_stack_a(k)
		"crate_stack_a": _crate_stack_a(k)
		"bollard_row_a": _bollard_row_a(k)
		"gantry_small_a": _gantry_small_a(k)
		"fuel_truck_a": _fuel_truck_a(k)
		"baggage_tug_a": _baggage_tug_a(k)
		"stairs_truck_a": _stairs_truck_a(k)
		"windsock_a": _windsock_a(k)
		"radar_a": _radar_a(k)
		"hangar_small_a": _hangar_small_a(k)
	return k


# ==============================================================================
# 공통 기하·재질 도우미
# ==============================================================================

# 두 점 사이를 잇는 사각 보 (오른손 좌표계 유지, 뒤집힘 방지)
static func _beam(k: MeshKit, a: Vector3, b: Vector3, w: float, h: float, bevel: float = 0.0) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.UP if absf(dir.y) < 0.94 else Vector3.RIGHT
	var sx: Vector3 = ref.cross(dir).normalized()
	var sy: Vector3 = dir.cross(sx).normalized()
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis(sx, sy, dir), (a + b) * 0.5)
	k.box(Vector3(w, h, length), Vector3.ZERO, bevel)
	k.xf = keep


# 두 점 사이를 잇는 원통 봉 (tube 급꺾임 없이 안전하게 연결)
static func _rod(k: MeshKit, a: Vector3, b: Vector3, r: float, n: int = 8) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	k.cyl(r, length, Vector3.ZERO, "y", n)
	k.xf = keep


# 두 점 사이를 잇는 테이퍼 원통(팔다리·지주·테이퍼 기둥)
static func _taper_rod(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, n: int = 8) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	k.cone(r0, r1, length, Vector3.ZERO, "y", n)
	k.xf = keep


# 바깥 방향(outward)을 보장하는 사각형 면
static func _quad_out(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.dot(outward) < 0.0:
		k.quad(a, d, c, b)
	else:
		k.quad(a, b, c, d)


# 셰이더에서 벽돌/나무로 오인되지 않는 매끄러운 무광 도색(천·가죽·표지·적색 도장용)
static func _smooth_paint(k: MeshKit, c: Color, rough: float = 0.46, metal: float = 0.04, grime: float = 0.14) -> void:
	k.paint(c, minf(rough, 0.53), metal, grime)


# 벽면 안으로 0.18~0.24m 파고들어간 오목 창문 (벽 바깥면 좌표와 법선 방향을 받는다)
# 바깥쪽 벽판과 별도로 독립 배치할 때 쓰며, 유리 뒤로 어두운 배경 없이 앞쪽 돌출 창틀로 깊이감을 준다.
# 완전한 물리적 오목 개구부는 벽체를 좌우 기둥·상하 인방으로 나눠 감싸는 방식을 함께 쓴다.
static func _recessed_window(
	k: MeshKit,
	center: Vector3,
	w: float,
	h: float,
	depth: float,
	normal_dir: Vector3,
	frame_col: Color,
	sill_col: Color,
	lit: bool = true,
	cols: int = 2,
	rows: int = 2
) -> void:
	var n: Vector3 = normal_dir.normalized()
	var right: Vector3 = Vector3.UP.cross(n).normalized()
	var up := Vector3.UP
	var keep: Transform3D = k.xf
	# 로컬 좌표: +Z가 바깥(n), +X가 right, +Y가 up. center는 벽 외면 기준.
	k.xf = keep * Transform3D(Basis(right, up, n), center)

	var ft: float = 0.06
	var hw: float = w * 0.5
	var hh: float = h * 0.5

	# 창틀 테두리(벽 외면에서 안쪽으로 depth만큼 파인 깊은 우물)
	_smooth_paint(k, frame_col, 0.48, 0.05, 0.18)
	k.box(Vector3(ft, h + ft * 1.4, depth), Vector3(-hw - ft * 0.4, 0, -depth * 0.45), 0.0)
	k.box(Vector3(ft, h + ft * 1.4, depth), Vector3(hw + ft * 0.4, 0, -depth * 0.45), 0.0)
	k.box(Vector3(w + ft * 2.0, ft, depth), Vector3(0, hh + ft * 0.4, -depth * 0.45), 0.0)
	k.box(Vector3(w + ft * 2.0, ft, depth), Vector3(0, -hh - ft * 0.4, -depth * 0.45), 0.0)

	# 돌출 창턱(sill)과 상인방(lintel)
	k.paint(sill_col, 0.78, 0.0, 0.30)
	k.box(Vector3(w + ft * 3.2, 0.09, depth * 0.55 + 0.09), Vector3(0, -hh - ft - 0.025, 0.02), 0.0)
	if k.lod == 0:
		k.box(Vector3(w + ft * 2.8, 0.10, depth * 0.50 + 0.05), Vector3(0, hh + ft + 0.03, 0.01), 0.0)

	# 유리면(벽 외면보다 depth * 0.80 안쪽에 자리해 진짜 깊은 그림자를 만든다)
	if lit:
		k.lit_glass()
	else:
		k.glass()
	k.box(Vector3(w, h, 0.04), Vector3(0, 0, -depth * 0.80), 0.0)

	# 창살(LOD 0 전용)
	if k.lod == 0:
		_smooth_paint(k, frame_col, 0.48, 0.05, 0.16)
		for ci: int in range(1, cols):
			var mx: float = -hw + w * float(ci) / float(cols)
			k.box(Vector3(0.038, h, 0.05), Vector3(mx, 0, -depth * 0.68), 0.0)
		for ri: int in range(1, rows):
			var my: float = -hh + h * float(ri) / float(rows)
			k.box(Vector3(w, 0.036, 0.05), Vector3(0, my, -depth * 0.68), 0.0)

	k.xf = keep


# 오목하게 들어간 출입문 (center는 벽 외면 기준, 문판은 안쪽으로 depth * 0.80 후퇴)
static func _recessed_door(
	k: MeshKit,
	center: Vector3,
	w: float,
	h: float,
	depth: float,
	normal_dir: Vector3,
	door_col: Color,
	frame_col: Color,
	window_top: bool = true
) -> void:
	var n: Vector3 = normal_dir.normalized()
	var right: Vector3 = Vector3.UP.cross(n).normalized()
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis(right, Vector3.UP, n), center)

	var ft: float = 0.075
	var hw: float = w * 0.5
	var hh: float = h * 0.5

	_smooth_paint(k, frame_col, 0.50, 0.05, 0.22)
	k.box(Vector3(ft, h + ft, depth), Vector3(-hw - ft * 0.45, 0, -depth * 0.45), 0.0)
	k.box(Vector3(ft, h + ft, depth), Vector3(hw + ft * 0.45, 0, -depth * 0.45), 0.0)
	k.box(Vector3(w + ft * 2.0, ft, depth), Vector3(0, hh + ft * 0.45, -depth * 0.45), 0.0)

	k.wood(door_col)
	k.box(Vector3(w, h, 0.05), Vector3(0, 0, -depth * 0.80), 0.0)

	if window_top:
		k.lit_glass()
		k.box(Vector3(w * 0.64, h * 0.34, 0.04), Vector3(0, hh * 0.34, -depth * 0.72), 0.0)
		if k.lod == 0:
			_smooth_paint(k, frame_col, 0.48, 0.05, 0.16)
			k.box(Vector3(0.032, h * 0.36, 0.045), Vector3(0, hh * 0.34, -depth * 0.68), 0.0)
			k.box(Vector3(w * 0.66, 0.032, 0.045), Vector3(0, hh * 0.34, -depth * 0.68), 0.0)

	if k.lod == 0:
		k.wood(door_col.darkened(0.14))
		k.box(Vector3(w * 0.68, h * 0.34, 0.03), Vector3(0, -hh * 0.40, -depth * 0.73), 0.0)
		k.brass()
		k.box(Vector3(0.04, 0.14, 0.055), Vector3(hw - 0.14, -0.04, -depth * 0.68), 0.0)

	k.xf = keep


# 야간 발광 벽부등 (갓 + 전구)
static func _wall_lamp(k: MeshKit, pos: Vector3, outward: Vector3) -> void:
	if k.lod >= 2:
		return
	var n: Vector3 = outward.normalized()
	var arm_end: Vector3 = pos + n * 0.24
	k.iron()
	_rod(k, pos, arm_end, 0.018, 6)
	k.cone(0.14, 0.04, 0.09, arm_end + Vector3(0, -0.03, 0), "y", 10 if k.lod == 0 else 6)
	k.glow(Color("#ffdf9c"), 0.88, true)
	k.ball(0.065, arm_end + Vector3(0, -0.10, 0), 8 if k.lod == 0 else 5)


# ==============================================================================
# 1. signal_box_a : 이층 신호소 (6 x 4 m)
#    벽돌 1층 연동실 + 외부 계단 + 4면 파노라마 2층 조작실 + 슬레이트 박공지붕·굴뚝
#    삼각형 목표: LOD 0 3,500~5,500 / LOD 1 <= 25% / LOD 2 <= 300
# ==============================================================================
static func _signal_box_a(k: MeshKit) -> void:
	# 건물 본체(X: -2.85..+2.00 = 4.85m, Z: -1.80..+1.80 = 3.60m) + 우측(+X) 외부 계단(X: +2.00..+2.98)
	var x0: float = -2.85
	var x1: float = 2.00
	var cx: float = (x0 + x1) * 0.5   # -0.425
	var bw: float = x1 - x0           # 4.85
	var bd: float = 3.60              # Z: -1.80..+1.80
	var hz: float = bd * 0.5          # 1.80

	var y_plinth: float = 0.48
	var y_mid: float = 3.12
	var y_sill: float = 4.08
	var y_win_top: float = 5.26
	var y_eave: float = 5.54
	var y_ridge: float = 7.05

	var stone_col := Color("#8c877c")
	var brick_col := Color("#6d2b1d")   # 짙은 적갈색 벽돌 (rough 0.90 -> 벽돌 셰이더)
	var cream_col := Color("#e4dcc9")
	var trim_col := Color("#2a3b34")    # 철도 짙은 청록 트림
	var slate_col := Color("#353c44")

	# ----- LOD 2 (단순 덩어리, <= 300 tris) -----
	if k.lod >= 2:
		k.paint(stone_col, 0.85, 0.0, 0.45)
		k.box(Vector3(bw + 0.16, y_plinth, bd + 0.16), Vector3(cx, y_plinth * 0.5, 0), 0.0)
		k.paint(brick_col, 0.90, 0.0, 0.40)
		k.box(Vector3(bw, y_mid - y_plinth, bd), Vector3(cx, (y_plinth + y_mid) * 0.5, 0), 0.0)
		k.paint(cream_col, 0.48, 0.0, 0.22)
		k.box(Vector3(bw + 0.16, y_sill - y_mid, bd + 0.16), Vector3(cx, (y_mid + y_sill) * 0.5, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(bw + 0.06, y_win_top - y_sill, bd + 0.06), Vector3(cx, (y_sill + y_win_top) * 0.5, 0), 0.0)
		k.paint(trim_col, 0.48, 0.08, 0.24)
		k.box(Vector3(bw + 0.26, y_eave - y_win_top, bd + 0.26), Vector3(cx, (y_win_top + y_eave) * 0.5, 0), 0.0)
		k.paint(slate_col, 0.74, 0.0, 0.35)
		k.at(Vector3(cx, 0, 0), Vector3(0, PI * 0.5, 0))
		k.extrude([
			Vector2(-hz - 0.32, y_eave - 0.04),
			Vector2(hz + 0.32, y_eave - 0.04),
			Vector2(0.0, y_ridge),
		], -bw * 0.5 - 0.36, bw * 0.5 + 0.36, 0.3)
		k.home()
		k.paint(brick_col, 0.90, 0.0, 0.42)
		k.box(Vector3(0.55, 7.55, 0.80), Vector3(x0 - 0.12, 3.775, 0.65), 0.0)
		k.iron()
		_beam(k, Vector3(x1 + 0.48, 0.15, 1.55), Vector3(x1 + 0.48, y_mid, -0.70), 0.82, 0.24)
		k.box(Vector3(0.95, 0.18, 1.15), Vector3(x1 + 0.48, y_mid, -1.20), 0.0)
		return

	# ----- LOD 1 (중간 거리, <= 25% of LOD 0) -----
	if k.lod == 1:
		k.paint(stone_col, 0.86, 0.0, 0.48)
		k.box(Vector3(bw + 0.18, y_plinth, bd + 0.18), Vector3(cx, y_plinth * 0.5, 0), 0.0)
		k.paint(brick_col, 0.90, 0.0, 0.42)
		k.box(Vector3(bw, y_mid - y_plinth, bd), Vector3(cx, (y_plinth + y_mid) * 0.5, 0), 0.0)
		# 1층 창·문 (LOD 1: 얇은 외곽 틀 + 유리)
		k.iron()
		k.box(Vector3(2.85, 0.42, 0.24), Vector3(cx, y_plinth + 0.22, -hz - 0.08), 0.0)
		for wx: float in [cx - 1.20, cx + 1.20]:
			_smooth_paint(k, cream_col, 0.48, 0.0, 0.20)
			k.box(Vector3(1.12, 1.02, 0.08), Vector3(wx, 1.92, -hz - 0.01), 0.0)
			k.lit_glass()
			k.box(Vector3(0.96, 0.86, 0.06), Vector3(wx, 1.92, -hz - 0.03), 0.0)
		for wx: float in [cx + 0.12, cx + 1.48]:
			_smooth_paint(k, cream_col, 0.48, 0.0, 0.20)
			k.box(Vector3(1.00, 1.02, 0.08), Vector3(wx, 1.92, hz + 0.01), 0.0)
			k.lit_glass()
			k.box(Vector3(0.84, 0.86, 0.06), Vector3(wx, 1.92, hz + 0.03), 0.0)
		k.wood(Color("#583e2b"))
		k.box(Vector3(0.92, 2.08, 0.08), Vector3(cx - 1.35, 1.54, hz + 0.02), 0.0)
		k.lit_glass()
		k.box(Vector3(0.58, 0.72, 0.06), Vector3(cx - 1.35, 1.95, hz + 0.04), 0.0)
		k.paint(stone_col, 0.84, 0.0, 0.40)
		k.box(Vector3(1.20, 0.24, 0.40), Vector3(cx - 1.35, 0.12, hz + 0.18), 0.0)
		# 층간 띠 + 2층 허리벽 + 회사 색 띠 + 파노라마 유리 + 상부 처마
		var u_w1: float = bw + 0.20
		var u_d1: float = bd + 0.20
		var u_hz1: float = u_d1 * 0.5
		_smooth_paint(k, trim_col, 0.46, 0.08, 0.24)
		k.box(Vector3(bw + 0.28, 0.16, bd + 0.28), Vector3(cx, y_mid + 0.06, 0), 0.0)
		_smooth_paint(k, cream_col, 0.48, 0.0, 0.20)
		k.box(Vector3(u_w1, y_sill - (y_mid + 0.12), u_d1), Vector3(cx, (y_mid + 0.12 + y_sill) * 0.5, 0), 0.0)
		k.livery(1, 0.38, 0.04, 0.16)
		k.box(Vector3(u_w1 + 0.04, 0.13, u_d1 + 0.04), Vector3(cx, y_mid + 0.52, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(u_w1 - 0.34, y_win_top - y_sill, u_d1 - 0.34), Vector3(cx, (y_sill + y_win_top) * 0.5, 0), 0.0)
		_smooth_paint(k, cream_col, 0.48, 0.0, 0.18)
		for sx: float in [cx - u_w1 * 0.5 + 0.14, cx + u_w1 * 0.5 - 0.14]:
			for sz: float in [-u_hz1 + 0.14, u_hz1 - 0.14]:
				k.box(Vector3(0.28, y_win_top - y_sill + 0.04, 0.28), Vector3(sx, (y_sill + y_win_top) * 0.5, sz), 0.0)
		for mx: float in [cx - 0.80, cx + 0.80]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.12, y_win_top - y_sill, 0.18), Vector3(mx, (y_sill + y_win_top) * 0.5, sz * (u_hz1 - 0.09)), 0.0)
		_smooth_paint(k, trim_col, 0.46, 0.08, 0.22)
		k.box(Vector3(u_w1 + 0.10, y_eave - y_win_top + 0.04, u_d1 + 0.10), Vector3(cx, (y_win_top + y_eave) * 0.5, 0), 0.0)
		# 표지판
		_smooth_paint(k, Color("#f2ece0"), 0.42, 0.0, 0.12)
		k.box(Vector3(2.12, 0.32, 0.08), Vector3(cx, y_mid + 0.62, -u_hz1 - 0.04), 0.0)
		# 박공벽 + 양측 경사 지붕 슬래브 + 환기구 + 굴뚝
		_smooth_paint(k, cream_col, 0.48, 0.0, 0.22)
		k.at(Vector3(cx, 0, 0), Vector3(0, PI * 0.5, 0))
		k.extrude([Vector2(-u_hz1, y_eave - 0.02), Vector2(u_hz1, y_eave - 0.02), Vector2(0.0, y_ridge - 0.04)], -u_w1 * 0.5, u_w1 * 0.5, 0.3)
		k.home()
		var ex1: float = u_w1 * 0.5 + 0.42
		var ez1: float = u_hz1 + 0.42
		var slope_len1: float = Vector2(ez1, y_ridge - y_eave).length() + 0.12
		var slope_ang1: float = atan2(y_ridge - y_eave, ez1)
		k.paint(slate_col, 0.74, 0.0, 0.34)
		for sz: float in [-1.0, 1.0]:
			k.at(Vector3(cx, (y_eave + y_ridge) * 0.5 + 0.04, sz * ez1 * 0.5), Vector3(sz * slope_ang1, 0, 0))
			k.box(Vector3(ex1 * 2.0, 0.14, slope_len1), Vector3.ZERO, 0.0)
			k.home()
		_smooth_paint(k, Color("#2a2f35"), 0.50, 0.25, 0.28)
		k.box(Vector3(ex1 * 2.04, 0.14, 0.20), Vector3(cx, y_ridge + 0.08, 0), 0.0)
		_smooth_paint(k, trim_col, 0.48, 0.15, 0.25)
		k.box(Vector3(0.74, 0.36, 0.62), Vector3(cx + 0.45, y_ridge + 0.10, 0), 0.0)
		k.paint(brick_col, 0.90, 0.0, 0.44)
		k.box(Vector3(0.56, y_ridge + 0.42, 0.84), Vector3(x0 - 0.14, (y_ridge + 0.42) * 0.5, 0.72), 0.0)
		k.paint(stone_col, 0.82, 0.0, 0.36)
		k.box(Vector3(0.62, 0.14, 0.90), Vector3(x0 - 0.14, y_ridge + 0.45, 0.72), 0.0)
		# 외부 계단 + 참 + 단순 난간
		var st_x1: float = x1 + 0.50
		k.iron()
		k.box(Vector3(0.98, 0.16, 1.22), Vector3(st_x1, y_mid + 0.05, -1.17), 0.0)
		k.box(Vector3(0.09, y_mid, 0.09), Vector3(st_x1 + 0.42, y_mid * 0.5, -1.70), 0.0)
		k.box(Vector3(0.09, y_mid, 0.09), Vector3(st_x1 + 0.42, y_mid * 0.5, -0.64), 0.0)
		_beam(k, Vector3(st_x1, 0.10, 1.80), Vector3(st_x1, y_mid + 0.06, -0.56), 0.90, 0.18)
		_beam(k, Vector3(st_x1 + 0.43, 1.06, 1.80), Vector3(st_x1 + 0.43, y_mid + 1.06, -0.56), 0.04, 0.04)
		_beam(k, Vector3(st_x1 + 0.43, y_mid + 1.06, -0.56), Vector3(st_x1 + 0.43, y_mid + 1.06, -1.74), 0.04, 0.04)
		k.box(Vector3(0.04, 0.96, 0.04), Vector3(st_x1 + 0.43, 0.58, 1.80), 0.0)
		k.box(Vector3(0.04, 0.96, 0.04), Vector3(st_x1 + 0.43, y_mid + 0.58, -1.74), 0.0)
		return

	# ----- 1. 기초 석축 기단 및 1층 연동실 벽체 (창·문이 0.20m 실제로 패여 들어감) -----
	k.paint(stone_col, 0.86, 0.0, 0.48)
	k.box(Vector3(bw + 0.18, y_plinth, bd + 0.18), Vector3(cx, y_plinth * 0.5, 0), 0.02)
	k.paint(Color("#a6a194"), 0.80, 0.0, 0.35)
	k.box(Vector3(bw + 0.24, 0.10, bd + 0.24), Vector3(cx, y_plinth + 0.03, 0), 0.015)

	# 1층 내부 벽돌 코어 (외벽에서 0.22m 안쪽 — 모든 창문·문이 바깥 벽면 아래로 진짜 오목하게 패임)
	var recess: float = 0.22
	k.paint(brick_col, 0.90, 0.0, 0.42)
	k.box(Vector3(bw - recess * 2.0, y_mid - y_plinth, bd - recess * 2.0), Vector3(cx, (y_plinth + y_mid) * 0.5, 0), 0.0)

	# 1층 외벽을 창·문 개구부 주위 벽돌 피어와 상하 스팬드럴로 구성 (0.22m 두께)
	# 앞면(-Z): 창 2개(cx - 1.20, cx + 1.20, 폭 1.06, 높이 0.96, y: 1.44..2.40)
	var wf_y0: float = 1.44
	var wf_y1: float = 2.40
	k.box(Vector3(bw, wf_y0 - y_plinth, recess), Vector3(cx, (y_plinth + wf_y0) * 0.5, -hz + recess * 0.5), 0.0)
	k.box(Vector3(bw, y_mid - wf_y1, recess), Vector3(cx, (wf_y1 + y_mid) * 0.5, -hz + recess * 0.5), 0.0)
	# 앞면 창 사이 기둥 3개 (좌, 중, 우)
	k.box(Vector3(0.695, wf_y1 - wf_y0, recess), Vector3(x0 + 0.3475, (wf_y0 + wf_y1) * 0.5, -hz + recess * 0.5), 0.0)
	k.box(Vector3(1.34, wf_y1 - wf_y0, recess), Vector3(cx, (wf_y0 + wf_y1) * 0.5, -hz + recess * 0.5), 0.0)
	k.box(Vector3(0.695, wf_y1 - wf_y0, recess), Vector3(x1 - 0.3475, (wf_y0 + wf_y1) * 0.5, -hz + recess * 0.5), 0.0)

	# 뒷면(+Z): 좌측 출입문(cx - 1.35, 폭 0.96, y: y_plinth..2.60) + 우측 창 2개(cx + 0.12, cx + 1.48, 폭 0.94, y: 1.44..2.40)
	var door_x: float = cx - 1.35
	var door_y1: float = 2.60
	# 문 상부 벽돌
	k.box(Vector3(bw, y_mid - door_y1, recess), Vector3(cx, (door_y1 + y_mid) * 0.5, hz - recess * 0.5), 0.0)
	# 문 좌측 벽돌 기둥 (x0 .. door_x - 0.48)
	var dl_w: float = (door_x - 0.48) - x0
	k.box(Vector3(dl_w, door_y1 - y_plinth, recess), Vector3(x0 + dl_w * 0.5, (y_plinth + door_y1) * 0.5, hz - recess * 0.5), 0.0)
	# 문 우측~건물 우측 끝 창 하부·상부 벽돌 (door_x + 0.48 .. x1)
	var rw_x0: float = door_x + 0.48
	var rw_w: float = x1 - rw_x0
	k.box(Vector3(rw_w, wf_y0 - y_plinth, recess), Vector3(rw_x0 + rw_w * 0.5, (y_plinth + wf_y0) * 0.5, hz - recess * 0.5), 0.0)
	k.box(Vector3(rw_w, door_y1 - wf_y1, recess), Vector3(rw_x0 + rw_w * 0.5, (wf_y1 + door_y1) * 0.5, hz - recess * 0.5), 0.0)
	# 뒷면 창 사이 기둥 3개 (문과 창1 사이, 창1~창2 사이, 창2 우측)
	k.box(Vector3(0.52, wf_y1 - wf_y0, recess), Vector3(rw_x0 + 0.26, (wf_y0 + wf_y1) * 0.5, hz - recess * 0.5), 0.0)
	k.box(Vector3(0.42, wf_y1 - wf_y0, recess), Vector3(cx + 0.80, (wf_y0 + wf_y1) * 0.5, hz - recess * 0.5), 0.0)
	k.box(Vector3(0.475, wf_y1 - wf_y0, recess), Vector3(x1 - 0.2375, (wf_y0 + wf_y1) * 0.5, hz - recess * 0.5), 0.0)

	# 좌측(-X) 외벽: 창 1개(z = -0.82, 폭 0.84, y: 1.44..2.40) + 나머지 벽돌
	k.box(Vector3(recess, wf_y0 - y_plinth, bd), Vector3(x0 + recess * 0.5, (y_plinth + wf_y0) * 0.5, 0), 0.0)
	k.box(Vector3(recess, y_mid - wf_y1, bd), Vector3(x0 + recess * 0.5, (wf_y1 + y_mid) * 0.5, 0), 0.0)
	k.box(Vector3(recess, wf_y1 - wf_y0, 0.56), Vector3(x0 + recess * 0.5, (wf_y0 + wf_y1) * 0.5, -1.52), 0.0)
	k.box(Vector3(recess, wf_y1 - wf_y0, 2.20), Vector3(x0 + recess * 0.5, (wf_y0 + wf_y1) * 0.5, 0.70), 0.0)

	# 우측(+X) 외벽: 창 1개(z = -0.92, 폭 0.84, y: 1.44..2.40) + 나머지 벽돌
	k.box(Vector3(recess, wf_y0 - y_plinth, bd), Vector3(x1 - recess * 0.5, (y_plinth + wf_y0) * 0.5, 0), 0.0)
	k.box(Vector3(recess, y_mid - wf_y1, bd), Vector3(x1 - recess * 0.5, (wf_y1 + y_mid) * 0.5, 0), 0.0)
	k.box(Vector3(recess, wf_y1 - wf_y0, 0.46), Vector3(x1 - recess * 0.5, (wf_y0 + wf_y1) * 0.5, -1.57), 0.0)
	k.box(Vector3(recess, wf_y1 - wf_y0, 2.30), Vector3(x1 - recess * 0.5, (wf_y0 + wf_y1) * 0.5, 0.65), 0.0)

	# 모서리 석재 퀴인(Quoins, LOD 0)
	if k.lod == 0:
		k.paint(Color("#a9a396"), 0.80, 0.0, 0.34)
		for sx: float in [x0, x1]:
			var dx_sign: float = -1.0 if sx == x0 else 1.0
			for sz: float in [-hz, hz]:
				var dz_sign: float = -1.0 if sz == -hz else 1.0
				for qi: int in range(6):
					var qy: float = y_plinth + 0.24 + float(qi) * 0.42
					var long_x: float = 0.28 if qi % 2 == 0 else 0.18
					var long_z: float = 0.18 if qi % 2 == 0 else 0.28
					k.box(
						Vector3(long_x, 0.34, long_z),
						Vector3(sx - dx_sign * (long_x * 0.5 - 0.03), qy, sz - dz_sign * (long_z * 0.5 - 0.03)),
						0.0
					)

	# 1층 앞면(-Z, 선로 쪽): 포인트 로딩(연동 철봉) 인출구 + 오목 창 2개
	k.iron()
	k.box(Vector3(2.85, 0.42, 0.26), Vector3(cx, y_plinth + 0.22, -hz - 0.10), 0.0)
	k.paint(Color("#4c5156"), 0.60, 0.65, 0.40)
	k.box(Vector3(2.95, 0.07, 0.34), Vector3(cx, y_plinth + 0.45, -hz - 0.13), 0.0)
	if k.lod == 0:
		k.steel()
		for ri: int in range(6):
			var rx: float = cx - 1.15 + float(ri) * 0.46
			k.cyl(0.022, 0.36, Vector3(rx, y_plinth + 0.18, -hz - 0.22), "z", 6)
			k.box(Vector3(0.08, 0.10, 0.08), Vector3(rx, y_plinth + 0.18, -hz - 0.36), 0.0)

	for wx: float in [cx - 1.20, cx + 1.20]:
		_recessed_window(k, Vector3(wx, 1.92, -hz), 1.00, 0.90, 0.20, Vector3(0, 0, -1), cream_col, Color("#a9a396"), true, 2, 2)

	# 1층 뒷면(+Z): 연동실 출입문 + 오목 창 2개
	_recessed_door(k, Vector3(door_x, 1.54, hz), 0.90, 2.08, 0.20, Vector3(0, 0, 1), Color("#583e2b"), cream_col, true)
	k.paint(stone_col, 0.84, 0.0, 0.40)
	k.box(Vector3(1.22, 0.20, 0.44), Vector3(door_x, 0.10, hz + 0.21), 0.0)
	k.box(Vector3(1.14, 0.20, 0.24), Vector3(door_x, 0.30, hz + 0.11), 0.0)
	for wx: float in [cx + 0.12, cx + 1.48]:
		_recessed_window(k, Vector3(wx, 1.92, hz), 0.88, 0.90, 0.20, Vector3(0, 0, 1), cream_col, Color("#a9a396"), true, 2, 2)

	# 1층 좌·우측 오목 창
	_recessed_window(k, Vector3(x0, 1.92, -0.82), 0.78, 0.90, 0.20, Vector3(-1, 0, 0), cream_col, Color("#a9a396"), true, 2, 2)
	_recessed_window(k, Vector3(x1, 1.92, -0.92), 0.78, 0.90, 0.20, Vector3(1, 0, 0), cream_col, Color("#a9a396"), false, 2, 2)

	# ----- 2. 층간 코니스 + 받침 까치발(Corbels) -----
	_smooth_paint(k, trim_col, 0.46, 0.08, 0.24)
	k.box(Vector3(bw + 0.28, 0.16, bd + 0.28), Vector3(cx, y_mid + 0.06, 0), 0.015)
	if k.lod == 0:
		k.wood(Color("#4f3b2c"))
		for ci: int in range(7):
			var bx: float = x0 + 0.32 + float(ci) * ((bw - 0.64) / 6.0)
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.09, 0.20, 0.16), Vector3(bx, y_mid - 0.08, sz * (hz + 0.06)), 0.0)
		for ci: int in range(5):
			var bz: float = -hz + 0.35 + float(ci) * ((bd - 0.70) / 4.0)
			for sx: float in [-1.0, 1.0]:
				var px: float = x0 - 0.06 if sx < 0.0 else x1 + 0.06
				k.box(Vector3(0.16, 0.20, 0.09), Vector3(px, y_mid - 0.08, bz), 0.0)

	# ----- 3. 2층 조작실 (목재 하부벽 + 4면 깊은 파노라마 창) -----
	var u_w: float = bw + 0.20    # 5.05m
	var u_d: float = bd + 0.20    # 3.80m
	var u_hz: float = u_d * 0.5   # 1.90m
	var u_x0: float = cx - u_w * 0.5
	var u_x1: float = cx + u_w * 0.5

	# 2층 하부 목재 허리벽 (우측 +X 출입문 자리 z = -1.56..-0.68는 비워 문이 오목하게 열리도록)
	var waist_h: float = y_sill - (y_mid + 0.12)
	var waist_y: float = (y_mid + 0.12 + y_sill) * 0.5
	_smooth_paint(k, cream_col, 0.48, 0.0, 0.20)
	k.box(Vector3(u_w - 0.22, waist_h, u_d), Vector3(cx - 0.11, waist_y, 0), 0.0)
	# 우측(+X) 문 앞/뒤 허리벽 채움
	k.box(Vector3(0.24, waist_h, 0.36), Vector3(u_x1 - 0.12, waist_y, -1.72), 0.0)
	k.box(Vector3(0.24, waist_h, 2.58), Vector3(u_x1 - 0.12, waist_y, 0.61), 0.0)
	# 회사 색 띠(허리벽 상단 — 우측 문 구간 제외)
	k.livery(1, 0.38, 0.04, 0.16)
	k.box(Vector3(u_w - 0.16, 0.13, u_d + 0.05), Vector3(cx - 0.09, y_mid + 0.52, 0), 0.0)
	k.box(Vector3(0.22, 0.13, 2.60), Vector3(u_x1 - 0.08, y_mid + 0.52, 0.61), 0.0)
	# 창턱 몰딩
	_smooth_paint(k, trim_col, 0.46, 0.06, 0.20)
	k.box(Vector3(u_w - 0.10, 0.09, u_d + 0.12), Vector3(cx - 0.08, y_sill + 0.02, 0), 0.0)
	k.box(Vector3(0.28, 0.09, 2.64), Vector3(u_x1 - 0.08, y_sill + 0.02, 0.61), 0.0)

	# 2층 유리 코어(외벽보다 0.20m 안쪽으로 들어가 깊은 음영 생성)
	var win_h: float = y_win_top - y_sill
	var win_y: float = (y_sill + y_win_top) * 0.5
	var inset: float = 0.20
	k.lit_glass()
	k.box(Vector3(u_w - inset * 2.0, win_h, u_d - inset * 2.0), Vector3(cx, win_y, 0), 0.0)

	# 2층 네 모서리 굵은 기둥
	_smooth_paint(k, cream_col, 0.48, 0.0, 0.18)
	for sx: float in [u_x0 + 0.14, u_x1 - 0.14]:
		for sz: float in [-u_hz + 0.14, u_hz - 0.14]:
			k.box(Vector3(0.28, win_h + 0.04, 0.28), Vector3(sx, win_y, sz), 0.0)

	# 2층 창 중간 기둥(멀리언)
	var front_bays: int = 5 if k.lod == 0 else 2
	for i: int in range(1, front_bays):
		var mx: float = lerpf(u_x0 + 0.24, u_x1 - 0.24, float(i) / float(front_bays))
		for sz: float in [-1.0, 1.0]:
			_smooth_paint(k, cream_col, 0.48, 0.0, 0.18)
			k.box(Vector3(0.11, win_h, 0.20), Vector3(mx, win_y, sz * (u_hz - 0.10)), 0.0)
	var side_bays: int = 3 if k.lod == 0 else 2
	for i: int in range(1, side_bays):
		var mz: float = lerpf(-u_hz + 0.24, u_hz - 0.24, float(i) / float(side_bays))
		_smooth_paint(k, cream_col, 0.48, 0.0, 0.18)
		k.box(Vector3(0.20, win_h, 0.11), Vector3(u_x0 + 0.10, win_y, mz), 0.0)
		if mz > -0.25:
			k.box(Vector3(0.20, win_h, 0.11), Vector3(u_x1 - 0.10, win_y, mz), 0.0)

	# 우측(+X) 2층 출입문(문 좌/우 벽 기둥 + 실제 오목 출입문)
	_smooth_paint(k, cream_col, 0.48, 0.0, 0.20)
	k.box(Vector3(0.22, win_h + 0.04, 0.28), Vector3(u_x1 - 0.11, win_y, -0.56), 0.0)
	_recessed_door(k, Vector3(u_x1, y_mid + 1.15, -1.12), 0.82, 1.98, 0.20, Vector3(1, 0, 0), trim_col, cream_col, true)

	# 창문 세부 가로/세로 창살 (LOD 0 전용)
	if k.lod == 0:
		_smooth_paint(k, cream_col, 0.46, 0.0, 0.16)
		var ty: float = y_sill + win_h * 0.68
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(u_w - 0.28, 0.048, 0.06), Vector3(cx, ty, sz * (u_hz - 0.15)), 0.0)
			for bi: int in range(front_bays):
				var sx_m: float = lerpf(u_x0 + 0.24, u_x1 - 0.24, (float(bi) + 0.5) / float(front_bays))
				k.box(Vector3(0.032, win_h, 0.05), Vector3(sx_m, win_y, sz * (u_hz - 0.15)), 0.0)
		k.box(Vector3(0.06, 0.048, u_d - 0.28), Vector3(u_x0 + 0.15, ty, 0.0), 0.0)
		k.box(Vector3(0.06, 0.048, u_d * 0.52), Vector3(u_x1 - 0.15, ty, 0.72), 0.0)

	# 2층 상부 처마 띠
	_smooth_paint(k, trim_col, 0.46, 0.08, 0.22)
	k.box(Vector3(u_w + 0.10, y_eave - y_win_top + 0.04, u_d + 0.10), Vector3(cx, (y_win_top + y_eave) * 0.5, 0), 0.0)

	# 앞면(-Z) 신호소 표지판 (글자 대신 도형 바)
	_smooth_paint(k, trim_col, 0.44, 0.10, 0.18)
	k.box(Vector3(2.26, 0.42, 0.07), Vector3(cx, y_mid + 0.62, -u_hz - 0.04), 0.0)
	_smooth_paint(k, Color("#f2ece0"), 0.42, 0.0, 0.12)
	k.box(Vector3(2.12, 0.30, 0.08), Vector3(cx, y_mid + 0.62, -u_hz - 0.045), 0.0)
	k.livery(1, 0.36, 0.05, 0.12)
	k.box(Vector3(1.42, 0.09, 0.09), Vector3(cx, y_mid + 0.65, -u_hz - 0.05), 0.0)
	if k.lod == 0:
		k.paint(Color("#252a30"), 0.45, 0.1, 0.15)
		k.box(Vector3(0.86, 0.045, 0.09), Vector3(cx, y_mid + 0.55, -u_hz - 0.05), 0.0)

	# ----- 4. 슬레이트 박공 지붕 (양쪽 경사 슬래브로 진짜 깊은 처마 돌출) + 목재 트러스 박공벽 -----
	var eave_x: float = u_w * 0.5 + 0.42
	var eave_z: float = u_hz + 0.42
	var slope_len: float = Vector2(eave_z, y_ridge - y_eave).length() + 0.14
	var slope_ang: float = atan2(y_ridge - y_eave, eave_z)
	k.paint(slate_col, 0.74, 0.0, 0.34)
	for sz: float in [-1.0, 1.0]:
		k.at(Vector3(cx, (y_eave + y_ridge) * 0.5 + 0.04, sz * eave_z * 0.5), Vector3(sz * slope_ang, 0, 0))
		k.box(Vector3(eave_x * 2.0, 0.14, slope_len), Vector3.ZERO, 0.0)
		k.home()

	# 박공 삼각 벽면 (처마 안쪽으로 0.42m 들어가 깊은 음영과 하프팀버 장식이 드러남)
	_smooth_paint(k, cream_col, 0.48, 0.0, 0.22)
	k.at(Vector3(cx, 0, 0), Vector3(0, PI * 0.5, 0))
	k.extrude([
		Vector2(-u_hz, y_eave - 0.04),
		Vector2(u_hz, y_eave - 0.04),
		Vector2(0.0, y_ridge - 0.06),
	], -u_w * 0.5, u_w * 0.5, 0.3)
	k.home()

	# 박공 하프팀버 킹포스트 트러스 장식
	_smooth_paint(k, trim_col, 0.46, 0.06, 0.20)
	for sx: float in [-1.0, 1.0]:
		var gx: float = cx + sx * (u_w * 0.5 + 0.025)
		k.box(Vector3(0.06, y_ridge - y_eave - 0.10, 0.13), Vector3(gx, (y_eave + y_ridge) * 0.5 - 0.03, 0.0), 0.0)
		k.box(Vector3(0.06, 0.11, u_d * 0.52), Vector3(gx, y_eave + 0.58, 0.0), 0.0)
		_beam(k, Vector3(gx, y_eave + 0.06, 0.0), Vector3(gx, y_eave + 0.64, -0.80), 0.06, 0.09)
		_beam(k, Vector3(gx, y_eave + 0.06, 0.0), Vector3(gx, y_eave + 0.64, 0.80), 0.06, 0.09)

	# 용마루 기와 갓 + 양 끝 첨탑 피니얼 + 박공 처마 보드
	_smooth_paint(k, Color("#2a2f35"), 0.50, 0.25, 0.28)
	k.box(Vector3(eave_x * 2.04, 0.14, 0.20), Vector3(cx, y_ridge + 0.07, 0), 0.0)
	for sx: float in [-1.0, 1.0]:
		var fx: float = cx + sx * (eave_x - 0.05)
		if k.lod == 0:
			k.iron()
			k.cyl(0.032, 0.52, Vector3(fx, y_ridge + 0.32, 0), "y", 8)
			k.ball(0.072, Vector3(fx, y_ridge + 0.58, 0), 8)
			_smooth_paint(k, cream_col, 0.46, 0.0, 0.18)
			_beam(k, Vector3(fx, y_eave - 0.04, -eave_z), Vector3(fx, y_ridge + 0.04, 0.0), 0.07, 0.18)
			_beam(k, Vector3(fx, y_eave - 0.04, eave_z), Vector3(fx, y_ridge + 0.04, 0.0), 0.07, 0.18)

	# 지붕 중앙 환기 루버 + 빗물 홈통·선홈통
	_smooth_paint(k, trim_col, 0.48, 0.15, 0.25)
	k.box(Vector3(0.74, 0.36, 0.62), Vector3(cx + 0.45, y_ridge + 0.10, 0), 0.0)
	k.paint(slate_col, 0.72, 0.0, 0.30)
	k.box(Vector3(0.92, 0.07, 0.78), Vector3(cx + 0.45, y_ridge + 0.31, 0), 0.0)
	if k.lod == 0:
		k.iron()
		for sz: float in [-1.0, 1.0]:
			k.cyl(0.055, eave_x * 2.02, Vector3(cx, y_eave - 0.07, sz * (eave_z + 0.03)), "x", 8)
		for sz: float in [-1.0, 1.0]:
			k.cyl(0.042, y_eave - 0.12, Vector3(x0 + 0.06, (y_eave - 0.12) * 0.5, sz * (hz + 0.08)), "y", 8)
			k.cyl(0.042, y_eave - 0.12, Vector3(x1 - 0.06, (y_eave - 0.12) * 0.5, sz * (hz + 0.08)), "y", 8)

	# 좌측(-X) 뒤쪽(z = +0.72) 벽돌 굴뚝 — 박공 용마루 피니얼과 겹치지 않게 뒤로 배치
	var ch_x: float = x0 - 0.16
	var ch_z: float = 0.72
	k.paint(brick_col, 0.90, 0.0, 0.44)
	k.box(Vector3(0.56, y_mid + 0.10, 0.88), Vector3(ch_x, (y_mid + 0.10) * 0.5, ch_z), 0.0)
	k.box(Vector3(0.48, y_ridge + 0.42 - y_mid, 0.68), Vector3(ch_x + 0.04, (y_mid + y_ridge + 0.42) * 0.5, ch_z), 0.0)
	k.paint(stone_col, 0.82, 0.0, 0.36)
	k.box(Vector3(0.60, 0.14, 0.80), Vector3(ch_x + 0.04, y_ridge + 0.45, ch_z), 0.0)
	if k.lod == 0:
		_smooth_paint(k, Color("#9e4e34"), 0.50, 0.0, 0.28)
		for pz: float in [-0.15, 0.15]:
			k.lathe([[0.0, 0.11], [0.28, 0.085], [0.36, 0.11], [0.42, 0.095]], Vector3(ch_x + 0.04, y_ridge + 0.52, ch_z + pz), "y", 10)

	# ----- 5. 우측(+X) 외부 계단 + 2층 현관 참 + 안전 난간 -----
	var st_x: float = x1 + 0.50
	var st_w: float = 0.92
	var land_z0: float = -1.78
	var land_z1: float = -0.56
	var land_y: float = y_mid + 0.12

	k.iron()
	k.box(Vector3(st_w + 0.08, 0.14, land_z1 - land_z0), Vector3(st_x, land_y - 0.07, (land_z0 + land_z1) * 0.5), 0.0)
	for px: float in [x1 + 0.08, st_x + st_w * 0.46]:
		for pz: float in [land_z0 + 0.08, land_z1 - 0.08]:
			k.box(Vector3(0.09, land_y - 0.10, 0.09), Vector3(px, (land_y - 0.10) * 0.5, pz), 0.0)
	k.wood(Color("#6b523c"))
	k.box(Vector3(st_w, 0.05, land_z1 - land_z0 - 0.04), Vector3(st_x, land_y + 0.015, (land_z0 + land_z1) * 0.5), 0.0)

	var stair_z0: float = land_z1
	var stair_z1: float = 1.80
	k.iron()
	for sx: float in [-st_w * 0.46, st_w * 0.46]:
		_beam(k, Vector3(st_x + sx, 0.06, stair_z1), Vector3(st_x + sx, land_y - 0.04, stair_z0), 0.065, 0.22)
	k.paint(stone_col, 0.85, 0.0, 0.42)
	k.box(Vector3(st_w + 0.16, 0.10, 0.48), Vector3(st_x, 0.05, stair_z1 + 0.08), 0.0)

	if k.lod == 0:
		k.wood(Color("#73573f"))
		for i: int in range(13):
			var t: float = (float(i) + 0.5) / 13.0
			var sy: float = lerpf(0.14, land_y - 0.08, t)
			var sz: float = lerpf(stair_z1 - 0.06, stair_z0 + 0.06, t)
			k.box(Vector3(st_w - 0.06, 0.055, (stair_z1 - stair_z0) / 13.0 * 1.15), Vector3(st_x, sy, sz), 0.0)
	else:
		# LOD 1: 단순 경사 슬래브로 삼각형 대폭 절감
		k.wood(Color("#73573f"))
		_beam(k, Vector3(st_x, 0.10, stair_z1), Vector3(st_x, land_y - 0.04, stair_z0), st_w - 0.06, 0.14)

	# 계단·참 안전 난간
	k.iron()
	var rail_x: float = st_x + st_w * 0.46
	var rail_h: float = 0.96
	if k.lod == 0:
		_rod(k, Vector3(rail_x, 0.10 + rail_h, stair_z1), Vector3(rail_x, land_y + rail_h, stair_z0), 0.026, 6)
		_rod(k, Vector3(rail_x, 0.10 + rail_h * 0.5, stair_z1), Vector3(rail_x, land_y + rail_h * 0.5, stair_z0), 0.016, 6)
		_rod(k, Vector3(rail_x, land_y + rail_h, stair_z0), Vector3(rail_x, land_y + rail_h, land_z0 + 0.04), 0.026, 6)
		_rod(k, Vector3(rail_x, land_y + rail_h, land_z0 + 0.04), Vector3(x1 + 0.04, land_y + rail_h, land_z0 + 0.04), 0.026, 6)
		_rod(k, Vector3(rail_x, land_y + rail_h * 0.5, stair_z0), Vector3(rail_x, land_y + rail_h * 0.5, land_z0 + 0.04), 0.016, 6)
		_rod(k, Vector3(rail_x, land_y + rail_h * 0.5, land_z0 + 0.04), Vector3(x1 + 0.04, land_y + rail_h * 0.5, land_z0 + 0.04), 0.016, 6)
		for i: int in range(6):
			var t: float = float(i) / 5.0
			var py: float = lerpf(0.10, land_y, t)
			var pz: float = lerpf(stair_z1, stair_z0, t)
			k.cyl(0.022, rail_h, Vector3(rail_x, py + rail_h * 0.5, pz), "y", 6)
		k.cyl(0.022, rail_h, Vector3(rail_x, land_y + rail_h * 0.5, land_z0 + 0.04), "y", 6)
	else:
		# LOD 1: 각재 손잡이 + 기둥 3개
		_beam(k, Vector3(rail_x, 0.10 + rail_h, stair_z1), Vector3(rail_x, land_y + rail_h, stair_z0), 0.04, 0.04)
		_beam(k, Vector3(rail_x, land_y + rail_h, stair_z0), Vector3(rail_x, land_y + rail_h, land_z0 + 0.04), 0.04, 0.04)
		k.box(Vector3(0.04, rail_h, 0.04), Vector3(rail_x, 0.10 + rail_h * 0.5, stair_z1), 0.0)
		k.box(Vector3(0.04, rail_h, 0.04), Vector3(rail_x, land_y + rail_h * 0.5, stair_z0), 0.0)
		k.box(Vector3(0.04, rail_h, 0.04), Vector3(rail_x, land_y + rail_h * 0.5, land_z0 + 0.04), 0.0)

	# 야간 벽부등 2개
	_wall_lamp(k, Vector3(u_x1, y_win_top + 0.04, -1.12), Vector3(1, 0, 0))
	_wall_lamp(k, Vector3(door_x, 2.86, hz), Vector3(0, 0, 1))


# ==============================================================================
# 공통 가방·짐 도우미 (luggage_cart_a, porter_a, baggage_tug_a 공용)
# ==============================================================================
static func _suitcase(k: MeshKit, pos: Vector3, size: Vector3, rot_y: float, col: Color, with_detail: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, rot_y, 0)), pos)
	_smooth_paint(k, col, 0.48, 0.04, 0.14)
	k.box(size, Vector3.ZERO, 0.0)
	if with_detail and k.lod == 0:
		# 가죽 벨트 띠 2줄 + 황동 모서리 장식 + 윗면 손잡이
		_smooth_paint(k, col.darkened(0.28), 0.50, 0.05, 0.18)
		for sx: float in [-size.x * 0.28, size.x * 0.28]:
			k.box(Vector3(0.032, size.y + 0.012, size.z + 0.012), Vector3(sx, 0, 0), 0.0)
		k.brass()
		k.box(Vector3(0.14, 0.028, 0.028), Vector3(0, size.y * 0.5 + 0.025, 0), 0.0)
		for sx: float in [-0.06, 0.06]:
			k.box(Vector3(0.022, 0.032, 0.022), Vector3(sx, size.y * 0.5 + 0.012, 0), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.045, 0.045, 0.045), Vector3(sx * (size.x * 0.5 - 0.01), size.y * 0.5 - 0.01, sz * (size.z * 0.5 - 0.01)), 0.0)
	k.xf = keep


# 3개 관절을 부드럽게 잇는 팔/다리 로프트 (짐꾼용)
static func _bend_limb(k: MeshKit, p0: Vector3, p1: Vector3, p2: Vector3, r0: float, r1: float, r2: float, n: int = 6) -> void:
	var pts: Array = [p0, p1, p2]
	var rads: Array = [r0, r1, r2]
	var rings: Array = []
	for i: int in range(3):
		var d: Vector3 = (pts[mini(2, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var ref: Vector3 = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
		var sx: Vector3 = ref.cross(d).normalized()
		var sz: Vector3 = sx.cross(d).normalized()
		var ring: Array = []
		var r: float = rads[i]
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			ring.append(pts[i] + (sx * cos(a) + sz * sin(a)) * r)
		rings.append(ring)
	k.loft(rings, true, true, true, 1.1)


# ==============================================================================
# 2. luggage_cart_a : 역 앞 짐 쌓인 황동 수레 (약 0.78 x 1.85 x 1.38 m)
#    삼각형 목표: LOD 0 900~2,000 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _luggage_cart_a(k: MeshKit) -> void:
	var deck_w: float = 0.74
	var deck_l: float = 1.28
	var deck_y: float = 0.20

	if k.lod >= 2:
		# LOD 2 (<= 100 tris): 하부 대차 + 짐 덩어리 + 상부 아치 프레임
		k.rubber()
		k.box(Vector3(deck_w, 0.16, deck_l), Vector3(0, 0.16, 0), 0.0)
		_smooth_paint(k, Color("#734529"), 0.50, 0.0, 0.16)
		k.box(Vector3(0.62, 0.42, 0.94), Vector3(0, 0.45, 0.04), 0.0)
		_smooth_paint(k, Color("#30455c"), 0.50, 0.0, 0.14)
		k.box(Vector3(0.50, 0.34, 0.62), Vector3(0, 0.83, -0.05), 0.0)
		k.brass()
		k.box(Vector3(0.06, 1.56, 0.06), Vector3(0, 1.00, -0.56), 0.0)
		k.box(Vector3(0.06, 1.56, 0.06), Vector3(0, 1.00, 0.56), 0.0)
		k.box(Vector3(0.08, 0.08, 1.16), Vector3(0, 1.78, 0.0), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~280 tris)
		k.rubber()
		for sx: float in [-0.28, 0.28]:
			for sz: float in [-0.46, 0.46]:
				k.cyl(0.085, 0.05, Vector3(sx, 0.085, sz), "x", 6)
		k.box(Vector3(deck_w + 0.04, 0.07, deck_l + 0.04), Vector3(0, deck_y, 0), 0.0)
		k.livery(1, 0.50, 0.0, 0.14)
		k.box(Vector3(deck_w - 0.04, 0.03, deck_l - 0.04), Vector3(0, deck_y + 0.045, 0), 0.0)
		# 황동 프레임
		k.brass()
		for sz: float in [-0.54, 0.54]:
			for sx: float in [-0.30, 0.30]:
				k.box(Vector3(0.032, 1.44, 0.032), Vector3(sx, deck_y + 0.74, sz), 0.0)
			k.box(Vector3(0.64, 0.036, 0.036), Vector3(0, 1.66, sz), 0.0)
		k.box(Vector3(0.04, 0.04, 1.12), Vector3(0, 1.76, 0), 0.0)
		# 짐 4점
		_suitcase(k, Vector3(0.0, 0.41, 0.14), Vector3(0.58, 0.32, 0.72), 0.04, Color("#6e3f24"), false)
		_suitcase(k, Vector3(-0.04, 0.40, -0.36), Vector3(0.52, 0.30, 0.28), -0.05, Color("#2c4257"), false)
		_suitcase(k, Vector3(0.02, 0.71, 0.08), Vector3(0.48, 0.28, 0.58), -0.08, Color("#a07144"), false)
		_suitcase(k, Vector3(0.0, 0.96, 0.02), Vector3(0.36, 0.22, 0.40), 0.12, Color("#853430"), false)
		return

	# ----- LOD 0 (세밀한 황동 새장형 호텔·역 수레 + 가죽 트렁크·모자상자·더플백) -----
	# 바퀴 4개 + 철제 캐스터 포크
	for sx: float in [-0.27, 0.27]:
		for sz: float in [-0.46, 0.46]:
			k.rubber()
			k.cyl(0.088, 0.046, Vector3(sx, 0.088, sz), "x", 10)
			k.bright_steel()
			k.cyl(0.038, 0.052, Vector3(sx, 0.088, sz), "x", 8)
			k.steel()
			k.box(Vector3(0.072, 0.09, 0.048), Vector3(sx, 0.145, sz), 0.0)

	# 고무 충격 방지 테두리 + 금속 베이스 + 회사 색 카펫 깔개
	k.rubber()
	k.box(Vector3(deck_w + 0.05, 0.068, deck_l + 0.05), Vector3(0, deck_y, 0), 0.0)
	k.brass()
	k.box(Vector3(deck_w, 0.076, deck_l), Vector3(0, deck_y + 0.005, 0), 0.0)
	k.livery(1, 0.52, 0.0, 0.12)
	k.box(Vector3(deck_w - 0.06, 0.026, deck_l - 0.06), Vector3(0, deck_y + 0.050, 0), 0.0)

	# 황동 새장형 아치 기둥 (양 끝 X=±0.31, Z=±0.54에서 올라와 상부 중앙 둥근 아치로 합류)
	k.brass()
	var post_top_y: float = 1.46
	var apex_y: float = 1.80
	for sx: float in [-0.31, 0.31]:
		for sz: float in [-0.54, 0.54]:
			k.cyl(0.020, post_top_y - deck_y, Vector3(sx, (deck_y + post_top_y) * 0.5, sz), "y", 8)
			# 기둥과 정점을 잇는 부드러운 2단 아치 세그먼트
			var mid_p := Vector3(sx * 0.62, lerpf(post_top_y, apex_y, 0.68), sz * 0.84)
			var top_p := Vector3(0.0, apex_y, sz * 0.36)
			_rod(k, Vector3(sx, post_top_y, sz), mid_p, 0.019, 7)
			_rod(k, mid_p, top_p, 0.019, 7)
			k.ball(0.022, mid_p, 6)
	# 상단 중앙 옷걸이 가로봉 + 장식 구슬 피니얼
	_rod(k, Vector3(0, apex_y, -0.38), Vector3(0, apex_y, 0.38), 0.022, 8)
	k.ball(0.044, Vector3(0, apex_y + 0.05, 0.0), 8)
	# 앞뒤 수평 손잡이 막대 + 중간 보호대
	for sz: float in [-0.54, 0.54]:
		_rod(k, Vector3(-0.31, 1.04, sz), Vector3(0.31, 1.04, sz), 0.018, 8)
		_rod(k, Vector3(-0.31, 0.52, sz), Vector3(0.31, 0.52, sz), 0.014, 6)

	# 쌓인 여행 가방 6점 (큰 가죽 트렁크, 가방 3종, 둥근 모자 상자, 원통 더플백)
	_suitcase(k, Vector3(0.0, 0.41, 0.16), Vector3(0.58, 0.30, 0.72), 0.04, Color("#6b3c22"), true)
	_suitcase(k, Vector3(-0.03, 0.43, -0.35), Vector3(0.52, 0.34, 0.25), -0.06, Color("#2c4157"), true)
	_suitcase(k, Vector3(0.02, 0.69, 0.14), Vector3(0.48, 0.26, 0.58), -0.10, Color("#a37040"), true)
	_suitcase(k, Vector3(-0.02, 0.92, 0.18), Vector3(0.38, 0.20, 0.42), 0.14, Color("#7d2e2b"), true)
	# 둥근 모자 상자(hatbox) + 띠
	_smooth_paint(k, Color("#d4c39e"), 0.50, 0.0, 0.10)
	k.cyl(0.17, 0.20, Vector3(0.04, 0.70, -0.32), "y", 12)
	k.livery(1, 0.45, 0.0, 0.10)
	k.cyl(0.175, 0.045, Vector3(0.04, 0.76, -0.32), "y", 12)
	# 원통 더플백(위쪽 기대어 놓음)
	_smooth_paint(k, Color("#3a4d3b"), 0.52, 0.0, 0.14)
	k.cyl(0.125, 0.42, Vector3(-0.02, 1.13, 0.14), "x", 10)


# ==============================================================================
# 3. porter_a : 짐 수레를 미는 역 짐꾼 (키 1.78m + 손수레, 전체 길이 약 1.80m)
#    앞은 -Z(수레가 앞쪽, 짐꾼이 +Z에서 손잡이를 잡고 걸으며 민다)
#    삼각형 목표: LOD 0 1,100~2,100 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _porter_a(k: MeshKit) -> void:
	var uniform_pants := Color("#232936")
	var skin_col := Color("#dfa982")
	var hair_col := Color("#2c221c")
	var shoe_col := Color("#191716")

	# LOD 2 (<= 110 tris): 단순화된 수레 + 짐꾼 실루엣
	if k.lod >= 2:
		# 수레
		k.steel()
		k.box(Vector3(0.68, 0.12, 0.92), Vector3(0, 0.18, -0.36), 0.0)
		k.box(Vector3(0.66, 0.85, 0.08), Vector3(0, 0.62, 0.06), 0.0)
		_smooth_paint(k, Color("#734529"), 0.50, 0.0, 0.15)
		k.box(Vector3(0.56, 0.56, 0.68), Vector3(0, 0.52, -0.40), 0.0)
		# 짐꾼
		_smooth_paint(k, uniform_pants, 0.50, 0.0, 0.10)
		k.box(Vector3(0.32, 0.88, 0.24), Vector3(0, 0.44, 0.56), 0.0)
		k.livery(1, 0.48, 0.0, 0.08)
		k.box(Vector3(0.42, 0.62, 0.26), Vector3(0, 1.18, 0.50), 0.0)
		_smooth_paint(k, skin_col, 0.50, 0.0, 0.05)
		k.box(Vector3(0.20, 0.24, 0.20), Vector3(0, 1.62, 0.46), 0.0)
		return

	# LOD 1 (~280 tris): 간결한 짐꾼 + 수레
	if k.lod == 1:
		# 플랫폼 손수레
		k.rubber()
		for sx: float in [-0.26, 0.26]:
			for sz: float in [-0.74, -0.02]:
				k.cyl(0.085, 0.045, Vector3(sx, 0.085, sz), "x", 6)
		k.wood(Color("#7a5a3a"))
		k.box(Vector3(0.66, 0.07, 0.94), Vector3(0, 0.20, -0.38), 0.0)
		k.steel()
		for sx: float in [-0.28, 0.28]:
			k.box(Vector3(0.036, 0.88, 0.036), Vector3(sx, 0.66, 0.06), 0.0)
		k.box(Vector3(0.60, 0.04, 0.04), Vector3(0, 1.08, 0.06), 0.0)
		_suitcase(k, Vector3(0.0, 0.41, -0.42), Vector3(0.56, 0.34, 0.66), 0.02, Color("#6e4024"), false)
		_suitcase(k, Vector3(0.02, 0.72, -0.44), Vector3(0.46, 0.28, 0.50), -0.08, Color("#2c445c"), false)
		# 짐꾼(걷는 자세)
		for s: float in [-1.0, 1.0]:
			var hip := Vector3(s * 0.10, 0.89, 0.56)
			var foot := Vector3(s * 0.10, 0.06, 0.56 + s * 0.17)
			_smooth_paint(k, uniform_pants, 0.50, 0.0, 0.08)
			_beam(k, hip, foot, 0.10, 0.11)
			_smooth_paint(k, shoe_col, 0.48, 0.0, 0.10)
			k.box(Vector3(0.10, 0.07, 0.22), Vector3(foot.x, 0.035, foot.z - 0.04), 0.0)
		k.livery(1, 0.48, 0.0, 0.08)
		k.box(Vector3(0.42, 0.60, 0.24), Vector3(0, 1.18, 0.50), 0.0)
		for s: float in [-1.0, 1.0]:
			_beam(k, Vector3(s * 0.21, 1.40, 0.46), Vector3(s * 0.25, 1.09, 0.08), 0.075, 0.075)
		_smooth_paint(k, skin_col, 0.50, 0.0, 0.05)
		k.box(Vector3(0.18, 0.22, 0.19), Vector3(0, 1.61, 0.45), 0.0)
		k.livery(1, 0.46, 0.0, 0.08)
		k.box(Vector3(0.22, 0.09, 0.25), Vector3(0, 1.72, 0.43), 0.0)
		return

	# ----- LOD 0 : 수레 + 짐 + 제복 입은 짐꾼 -----
	# 1) 역 구내 4륜 목재·강철 짐 손수레 (Z: -0.88..+0.08)
	for sx: float in [-0.27, 0.27]:
		for sz: float in [-0.74, -0.02]:
			k.rubber()
			k.cyl(0.09, 0.046, Vector3(sx, 0.09, sz), "x", 10)
			k.steel()
			k.cyl(0.04, 0.052, Vector3(sx, 0.09, sz), "x", 8)
			k.box(Vector3(0.065, 0.085, 0.048), Vector3(sx, 0.145, sz), 0.0)
	k.iron()
	k.box(Vector3(0.70, 0.06, 0.98), Vector3(0, 0.20, -0.38), 0.0)
	k.wood(Color("#84603e"))
	k.box(Vector3(0.64, 0.045, 0.92), Vector3(0, 0.24, -0.38), 0.0)
	# 앞쪽 보호 난간 + 뒤쪽 미는 손잡이 프레임
	k.iron()
	for sx: float in [-0.30, 0.30]:
		k.cyl(0.018, 0.48, Vector3(sx, 0.46, -0.83), "y", 7)
		k.cyl(0.020, 0.88, Vector3(sx, 0.66, 0.06), "y", 8)
	_rod(k, Vector3(-0.30, 0.68, -0.83), Vector3(0.30, 0.68, -0.83), 0.018, 7)
	_rod(k, Vector3(-0.30, 0.46, -0.83), Vector3(0.30, 0.46, -0.83), 0.014, 6)
	_rod(k, Vector3(-0.30, 1.09, 0.06), Vector3(0.30, 1.09, 0.06), 0.022, 8)
	_rod(k, Vector3(-0.30, 0.66, 0.06), Vector3(0.30, 0.66, 0.06), 0.015, 6)
	# 수레 위 가방 3점 + 우편 자루
	_suitcase(k, Vector3(0.0, 0.42, -0.40), Vector3(0.56, 0.32, 0.68), 0.03, Color("#6b3c22"), true)
	_suitcase(k, Vector3(0.02, 0.71, -0.44), Vector3(0.46, 0.26, 0.52), -0.09, Color("#2c4257"), true)
	_suitcase(k, Vector3(-0.04, 0.94, -0.48), Vector3(0.34, 0.20, 0.36), 0.12, Color("#9c6d3e"), true)
	_smooth_paint(k, Color("#c4b28f"), 0.52, 0.0, 0.16)
	k.ball(0.15, Vector3(0.16, 0.96, -0.22), 8, Vector3(0.85, 0.72, 1.25))

	# 2) 제복 입은 짐꾼 (살짝 앞으로 숙여 두 손으로 수레 손잡이를 미는 역동적 자세)
	var pz: float = 0.58
	# 다리 2개(보폭 벌림) + 구두
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s
		var hip := Vector3(s * 0.10, 0.89, pz)
		var knee := Vector3(s * 0.10, 0.49, pz + fwd * 0.10 - 0.04)
		var ankle := Vector3(s * 0.10, 0.075, pz + fwd * 0.19)
		_smooth_paint(k, uniform_pants, 0.50, 0.0, 0.08)
		_bend_limb(k, hip, knee, ankle, 0.072, 0.056, 0.044, 6)
		_smooth_paint(k, shoe_col, 0.46, 0.0, 0.10)
		k.box(Vector3(0.095, 0.062, 0.22), Vector3(ankle.x, 0.035, ankle.z - 0.04), 0.0)
	_smooth_paint(k, uniform_pants, 0.50, 0.0, 0.08)
	k.box(Vector3(0.24, 0.13, 0.16), Vector3(0, 0.91, pz), 0.0)

	# 제복 상체(회사 색 livery(1), 앞으로 살짝 기울어진 8각 인체 단면) + 황동 단추·허리띠
	k.livery(1, 0.48, 0.0, 0.08)
	var torso_rings: Array = []
	for st: Array in [
		[0.88, pz + 0.00, 0.170, 0.125],
		[1.06, pz - 0.03, 0.165, 0.120],
		[1.26, pz - 0.07, 0.205, 0.132],
		[1.41, pz - 0.10, 0.220, 0.118],
		[1.48, pz - 0.11, 0.078, 0.072],
	]:
		var ring: Array = []
		for j: int in range(8):
			var a: float = TAU * float(j) / 8.0
			ring.append(Vector3(cos(a) * float(st[2]), float(st[0]), float(st[1]) + sin(a) * float(st[3])))
		torso_rings.append(ring)
	k.loft(torso_rings, true, true, true, 1.0)
	# 제복 검정 벨트 + 황동 버클 + 2열 황동 단추
	_smooth_paint(k, Color("#18191c"), 0.44, 0.08, 0.10)
	k.box(Vector3(0.34, 0.05, 0.25), Vector3(0, 1.02, pz - 0.025), 0.0)
	k.brass()
	k.box(Vector3(0.06, 0.055, 0.03), Vector3(0, 1.02, pz - 0.148), 0.0)
	for by: float in [1.14, 1.24, 1.34]:
		for bx: float in [-0.045, 0.045]:
			k.box(Vector3(0.018, 0.018, 0.018), Vector3(bx, by, pz - 0.185), 0.0)

	# 양팔(어깨→팔꿈치→수레 손잡이를 꽉 잡은 양손)
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(s * 0.205, 1.39, pz - 0.10)
		var elb := Vector3(s * 0.245, 1.19, pz - 0.27)
		var hand := Vector3(s * 0.24, 1.09, 0.065)
		k.livery(1, 0.48, 0.0, 0.08)
		k.ball(0.054, sh, 6)
		_bend_limb(k, sh, elb, hand, 0.048, 0.040, 0.034, 6)
		_smooth_paint(k, skin_col, 0.48, 0.0, 0.05)
		k.ball(0.038, hand, 6)

	# 목 + 머리 + 역무원 정모(챙 + 황동 모표)
	_smooth_paint(k, skin_col, 0.48, 0.0, 0.05)
	k.cyl(0.048, 0.08, Vector3(0, 1.50, pz - 0.12), "y", 7)
	k.ball(0.106, Vector3(0, 1.61, pz - 0.13), 8, Vector3(0.90, 1.12, 0.98))
	_smooth_paint(k, hair_col, 0.50, 0.0, 0.08)
	k.ball(0.104, Vector3(0, 1.62, pz - 0.10), 8, Vector3(0.94, 0.88, 0.96))
	# 역무원 정모(회사 색 + 검정 챙 + 황동 띠/배지)
	k.livery(1, 0.46, 0.0, 0.08)
	k.lathe([[0.0, 0.104], [0.055, 0.118], [0.085, 0.115], [0.098, 0.04]], Vector3(0, 1.685, pz - 0.13), "y", 10)
	_smooth_paint(k, Color("#151618"), 0.32, 0.10, 0.05)
	k.box(Vector3(0.19, 0.018, 0.11), Vector3(0, 1.69, pz - 0.23), 0.0)
	k.brass()
	k.box(Vector3(0.04, 0.036, 0.018), Vector3(0, 1.725, pz - 0.24), 0.0)


# ==============================================================================
# 4. newsstand_a : 역 앞 신문·잡지 가판대 (약 3.0 x 3.2 x 2.2 m)
#    팔각 모서리 목재·주철 부스 + 오목 판매창 + 줄무늬 차양 + 진열 잡지 + 계단식 지붕
#    삼각형 목표: LOD 0 1,400~2,400 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _newsstand_a(k: MeshKit) -> void:
	var bw: float = 2.60
	var bd: float = 1.90
	var y_plinth: float = 0.18
	var y_counter: float = 1.02
	var y_eave: float = 2.42
	var y_roof: float = 3.08

	var kiosk_col := Color("#233b33")    # 클래식 짙은 청록 가판대
	var cream_col := Color("#ece3ce")
	var roof_col := Color("#3d464d")
	var stone_col := Color("#8d8b83")

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(stone_col, 0.85, 0.0, 0.40)
		k.box(Vector3(bw + 0.24, y_plinth, bd + 0.24), Vector3(0, y_plinth * 0.5, 0), 0.0)
		_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
		k.box(Vector3(bw, y_counter - y_plinth, bd), Vector3(0, (y_plinth + y_counter) * 0.5, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(bw - 0.24, y_eave - y_counter, bd - 0.24), Vector3(0, (y_counter + y_eave) * 0.5, 0), 0.0)
		k.livery(1, 0.45, 0.0, 0.15)
		k.box(Vector3(bw + 0.26, 0.28, bd + 0.56), Vector3(0, y_eave - 0.05, -0.15), 0.0)
		k.paint(roof_col, 0.70, 0.15, 0.30)
		k.loft([
			[Vector3(-1.52, y_eave + 0.08, -1.16), Vector3(1.52, y_eave + 0.08, -1.16), Vector3(1.52, y_eave + 0.08, 1.16), Vector3(-1.52, y_eave + 0.08, 1.16)],
			[Vector3(-0.62, y_roof, -0.44), Vector3(0.62, y_roof, -0.44), Vector3(0.62, y_roof, 0.44), Vector3(-0.62, y_roof, 0.44)],
		], true, true, true, 0.4)
		return

	if k.lod == 1:
		# LOD 1 (~340 tris)
		k.paint(stone_col, 0.85, 0.0, 0.42)
		k.box(Vector3(bw + 0.26, y_plinth, bd + 0.26), Vector3(0, y_plinth * 0.5, 0), 0.0)
		_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
		k.box(Vector3(bw, y_counter - y_plinth, bd), Vector3(0, (y_plinth + y_counter) * 0.5, 0), 0.0)
		k.wood(Color("#7a5536"))
		k.box(Vector3(bw + 0.22, 0.08, bd + 0.42), Vector3(0, y_counter + 0.02, -0.10), 0.0)
		k.lit_glass()
		k.box(Vector3(bw - 0.34, y_eave - y_counter - 0.10, bd - 0.34), Vector3(0, (y_counter + y_eave) * 0.5, 0), 0.0)
		_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
		for sx: float in [-bw * 0.5 + 0.14, bw * 0.5 - 0.14]:
			for sz: float in [-bd * 0.5 + 0.14, bd * 0.5 - 0.14]:
				k.box(Vector3(0.24, y_eave - y_counter, 0.24), Vector3(sx, (y_counter + y_eave) * 0.5, sz), 0.0)
		k.box(Vector3(bw + 0.18, 0.24, bd + 0.18), Vector3(0, y_eave + 0.04, 0), 0.0)
		# 경사 차양 (앞쪽 -Z가 아래로 기울도록 X회전 음수)
		k.livery(1, 0.46, 0.0, 0.16)
		k.at(Vector3(0, y_eave - 0.18, -bd * 0.5 - 0.36), Vector3(-0.38, 0, 0))
		k.box(Vector3(bw + 0.16, 0.07, 0.88), Vector3.ZERO, 0.0)
		k.home()
		# 앞쪽 신문 진열대 덩어리
		_smooth_paint(k, Color("#e4dfd2"), 0.48, 0.0, 0.14)
		k.box(Vector3(2.20, 0.52, 0.26), Vector3(0, 0.62, -bd * 0.5 - 0.14), 0.0)
		# 모임 지붕 + 첨탑
		k.paint(roof_col, 0.70, 0.15, 0.32)
		k.loft([
			[Vector3(-1.56, y_eave + 0.14, -1.20), Vector3(1.56, y_eave + 0.14, -1.20), Vector3(1.56, y_eave + 0.14, 1.20), Vector3(-1.56, y_eave + 0.14, 1.20)],
			[Vector3(-0.74, y_roof, -0.50), Vector3(0.74, y_roof, -0.50), Vector3(0.74, y_roof, 0.50), Vector3(-0.74, y_roof, 0.50)],
		], true, true, true, 0.4)
		k.brass()
		k.cyl(0.03, 0.36, Vector3(0, y_roof + 0.18, 0), "y", 6)
		return

	# ----- LOD 0 -----
	# 1) 석재 기초 받침
	k.paint(stone_col, 0.85, 0.0, 0.44)
	k.box(Vector3(bw + 0.28, y_plinth, bd + 0.28), Vector3(0, y_plinth * 0.5, 0), 0.0)

	# 2) 하부 목재·주철 패널 벽체 (4면 모두 장식 몰딩 프레임)
	_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
	k.box(Vector3(bw, y_counter - y_plinth, bd), Vector3(0, (y_plinth + y_counter) * 0.5, 0), 0.0)
	_smooth_paint(k, kiosk_col.lightened(0.08), 0.46, 0.08, 0.18)
	for px: float in [-0.75, 0.0, 0.75]:
		k.box(Vector3(0.56, 0.54, 0.05), Vector3(px, 0.60, bd * 0.5 + 0.015), 0.0)
	for sx: float in [-1.0, 1.0]:
		for pz: float in [-0.46, 0.46]:
			k.box(Vector3(0.05, 0.54, 0.64), Vector3(sx * (bw * 0.5 + 0.015), 0.60, pz), 0.0)
	# 뒷면(+Z) 직원 출입문 윤곽 + 황동 손잡이
	_smooth_paint(k, Color("#1b2e28"), 0.48, 0.08, 0.22)
	k.box(Vector3(0.74, 1.88, 0.06), Vector3(0.0, 1.14, bd * 0.5 + 0.02), 0.0)
	k.brass()
	k.box(Vector3(0.035, 0.12, 0.05), Vector3(0.26, 1.05, bd * 0.5 + 0.05), 0.0)

	# 3) 판매 카운터 선반 + 앞면(-Z) 경사 신문·잡지 진열대 + 컬러 잡지 묶음(도형)
	k.wood(Color("#7c5636"))
	k.box(Vector3(bw + 0.20, 0.075, 0.44), Vector3(0, y_counter + 0.02, -bd * 0.5 - 0.14), 0.0)
	k.box(Vector3(bw + 0.16, 0.06, bd + 0.16), Vector3(0, y_counter + 0.01, 0), 0.0)
	# 2단 경사 진열 선반 + 신문·잡지 팩 10묶음
	k.iron()
	k.box(Vector3(2.36, 0.04, 0.30), Vector3(0, 0.42, -bd * 0.5 - 0.15), 0.0)
	k.box(Vector3(2.36, 0.04, 0.24), Vector3(0, 0.72, -bd * 0.5 - 0.12), 0.0)
	var mag_cols: Array = [
		Color("#e8e4d8"), Color("#c44234"), Color("#32628c"), Color("#d6a32e"), Color("#e8e4d8"),
		Color("#447852"), Color("#e5dfd2"), Color("#8c3e5a"), Color("#3e6e8a"), Color("#d98b32"),
	]
	for i: int in range(5):
		var mx: float = -0.96 + float(i) * 0.48
		# 하단 신문 뭉치
		_smooth_paint(k, mag_cols[i], 0.48, 0.0, 0.10)
		k.at(Vector3(mx, 0.56, -bd * 0.5 - 0.17), Vector3(-0.28, 0, 0))
		k.box(Vector3(0.36, 0.26, 0.09), Vector3.ZERO, 0.0)
		k.home()
		# 상단 잡지 뭉치
		_smooth_paint(k, mag_cols[i + 5], 0.46, 0.0, 0.10)
		k.at(Vector3(mx, 0.85, -bd * 0.5 - 0.13), Vector3(-0.24, 0, 0))
		k.box(Vector3(0.34, 0.24, 0.07), Vector3.ZERO, 0.0)
		k.home()
	# 좌·우측면에도 얇은 엽서/포스터 거치대
	for sx: float in [-1.0, 1.0]:
		k.iron()
		k.box(Vector3(0.06, 0.78, 0.82), Vector3(sx * (bw * 0.5 + 0.05), 1.48, -0.10), 0.0)
		for pz: float in [-0.36, -0.10, 0.16]:
			_smooth_paint(k, mag_cols[int(absf(pz * 10.0)) % mag_cols.size()], 0.46, 0.0, 0.08)
			k.box(Vector3(0.03, 0.26, 0.20), Vector3(sx * (bw * 0.5 + 0.09), 1.62, pz), 0.0)
			_smooth_paint(k, mag_cols[(int(absf(pz * 10.0)) + 3) % mag_cols.size()], 0.46, 0.0, 0.08)
			k.box(Vector3(0.03, 0.26, 0.20), Vector3(sx * (bw * 0.5 + 0.09), 1.32, pz), 0.0)

	# 4) 상부 오목 판매창 (앞·좌·우는 유리 판매창, 뒷면 +Z는 직원 출입문이 있는 막힌 판자벽)
	var glass_h: float = y_eave - y_counter - 0.08
	var glass_y: float = (y_counter + y_eave) * 0.5
	k.lit_glass()
	k.box(Vector3(bw - 0.36, glass_h, bd - 0.36), Vector3(0, glass_y, 0), 0.0)
	# 뒷면(+Z) 막힌 상부 벽체(직원 문 뒤쪽을 깔끔하게 마감)
	_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
	k.box(Vector3(bw - 0.10, glass_h + 0.08, 0.24), Vector3(0, glass_y, bd * 0.5 - 0.12), 0.0)
	# 뒷면 출입문 상단 작은 채광창
	k.lit_glass()
	k.box(Vector3(0.50, 0.46, 0.04), Vector3(0.0, 1.72, bd * 0.5 + 0.04), 0.0)
	# 네 모서리 기둥 + 판매창 좌우 프레임
	_smooth_paint(k, kiosk_col, 0.48, 0.08, 0.22)
	for sx: float in [-bw * 0.5 + 0.14, bw * 0.5 - 0.14]:
		for sz: float in [-bd * 0.5 + 0.14, bd * 0.5 - 0.14]:
			k.box(Vector3(0.28, glass_h + 0.08, 0.28), Vector3(sx, glass_y, sz), 0.0)
	# 앞면 판매창 중앙 상부 틀 + 가로 바
	_smooth_paint(k, cream_col, 0.46, 0.0, 0.14)
	for mx: float in [-0.55, 0.55]:
		k.box(Vector3(0.055, glass_h, 0.08), Vector3(mx, glass_y, -bd * 0.5 + 0.15), 0.0)
	k.box(Vector3(bw - 0.36, 0.05, 0.08), Vector3(0, y_eave - 0.42, -bd * 0.5 + 0.15), 0.0)
	# 야간 판매창 아래 밝은 카운터 조명 바
	k.glow(Color("#ffe2a8"), 0.85, true)
	k.box(Vector3(1.80, 0.05, 0.10), Vector3(0, y_eave - 0.16, -bd * 0.5 - 0.18), 0.0)

	# 5) 줄무늬 경사 차양 (회사 색 + 크림 줄무늬, 앞쪽 -Z가 아래로 자연스럽게 떨어짐)
	var n_stripes: int = 9
	var aw_w: float = bw + 0.18
	var sw: float = aw_w / float(n_stripes)
	for i: int in range(n_stripes):
		var sx: float = -aw_w * 0.5 + (float(i) + 0.5) * sw
		if i % 2 == 0:
			k.livery(1, 0.46, 0.0, 0.12)
		else:
			_smooth_paint(k, cream_col, 0.46, 0.0, 0.12)
		k.at(Vector3(sx, y_eave - 0.19, -bd * 0.5 - 0.38), Vector3(-0.38, 0, 0))
		k.box(Vector3(sw + 0.005, 0.055, 0.88), Vector3.ZERO, 0.0)
		k.home()
		# 차양 앞쪽 끝(-bd*0.5 - 0.78, y = y_eave - 0.35)에 딱 붙는 수직 레이스 자락
		k.box(Vector3(sw + 0.005, 0.17, 0.03), Vector3(sx, y_eave - 0.43, -bd * 0.5 - 0.78), 0.0)
	# 차양 철제 지지 암 2개
	k.iron()
	for sx: float in [-bw * 0.44, bw * 0.44]:
		_rod(k, Vector3(sx, y_eave - 0.56, -bd * 0.5), Vector3(sx, y_eave - 0.35, -bd * 0.5 - 0.76), 0.018, 6)

	# 6) 상부 처마 간판 띠 (글자 대신 도형 마크) + 2단 아연 모임지붕 + 황동 첨탑
	_smooth_paint(k, kiosk_col, 0.46, 0.08, 0.22)
	k.box(Vector3(bw + 0.22, 0.26, bd + 0.22), Vector3(0, y_eave + 0.06, 0), 0.0)
	# 4면 도형 간판 띠
	_smooth_paint(k, cream_col, 0.44, 0.0, 0.12)
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(1.85, 0.16, 0.04), Vector3(0, y_eave + 0.06, sz * (bd * 0.5 + 0.12)), 0.0)
	k.livery(1, 0.40, 0.05, 0.10)
	k.box(Vector3(1.10, 0.07, 0.05), Vector3(0, y_eave + 0.06, -bd * 0.5 - 0.13), 0.0)
	k.brass()
	for sx: float in [-0.72, 0.72]:
		k.cyl(0.05, 0.04, Vector3(sx, y_eave + 0.06, -bd * 0.5 - 0.13), "z", 8)

	# 2단 만사드/모임 아연 지붕 + 4각 리브 + 황동 피니얼
	k.paint(roof_col, 0.65, 0.35, 0.30)
	k.loft([
		[Vector3(-1.58, y_eave + 0.18, -1.22), Vector3(1.58, y_eave + 0.18, -1.22), Vector3(1.58, y_eave + 0.18, 1.22), Vector3(-1.58, y_eave + 0.18, 1.22)],
		[Vector3(-1.05, y_eave + 0.46, -0.78), Vector3(1.05, y_eave + 0.46, -0.78), Vector3(1.05, y_eave + 0.46, 0.78), Vector3(-1.05, y_eave + 0.46, 0.78)],
		[Vector3(-0.34, y_roof, -0.22), Vector3(0.34, y_roof, -0.22), Vector3(0.34, y_roof, 0.22), Vector3(-0.34, y_roof, 0.22)],
	], true, true, true, 0.4)
	k.brass()
	k.box(Vector3(0.76, 0.07, 0.50), Vector3(0, y_roof + 0.03, 0), 0.0)
	k.lathe([[0.0, 0.055], [0.10, 0.03], [0.20, 0.065], [0.30, 0.025], [0.46, 0.008]], Vector3(0, y_roof + 0.06, 0), "y", 10)


# ==============================================================================
# 5. clock_post_a : 역 광장 주철 기둥 시계 (약 1.0 x 4.7 x 1.0 m)
#    팔각 석재·주철 기단 + 홈 기둥 + 스크롤 브래킷 + 양면 야간 발광 시계 + 첨탑
#    삼각형 목표: LOD 0 900~1,800 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _clock_post_a(k: MeshKit) -> void:
	var iron_col := Color("#23302c")
	var clock_y: float = 3.72
	var clock_r: float = 0.44

	if k.lod >= 2:
		# LOD 2 (<= 100 tris)
		k.paint(Color("#8c8a82"), 0.85, 0.0, 0.40)
		k.box(Vector3(0.86, 0.28, 0.86), Vector3(0, 0.14, 0), 0.0)
		_smooth_paint(k, iron_col, 0.44, 0.55, 0.28)
		k.box(Vector3(0.36, 1.00, 0.36), Vector3(0, 0.78, 0), 0.0)
		k.box(Vector3(0.20, 2.15, 0.20), Vector3(0, 2.35, 0), 0.0)
		k.cyl(clock_r + 0.06, 0.34, Vector3(0, clock_y, 0), "z", 6)
		k.glow(Color("#fff2d4"), 0.72, true)
		k.cyl(clock_r - 0.03, 0.38, Vector3(0, clock_y, 0), "z", 6)
		return

	if k.lod == 1:
		# LOD 1 (~240 tris)
		k.paint(Color("#8c8a82"), 0.85, 0.0, 0.42)
		k.cyl(0.48, 0.24, Vector3(0, 0.12, 0), "y", 8)
		_smooth_paint(k, iron_col, 0.44, 0.55, 0.28)
		k.lathe([
			[0.24, 0.32], [0.42, 0.28], [1.05, 0.21], [1.22, 0.14],
			[3.05, 0.11], [3.22, 0.20], [3.32, 0.18],
		], Vector3.ZERO, "y", 8, 0.45)
		k.cyl(clock_r + 0.07, 0.30, Vector3(0, clock_y, 0), "z", 10)
		k.brass()
		k.cyl(clock_r + 0.04, 0.34, Vector3(0, clock_y, 0), "z", 10)
		k.glow(Color("#fff2d4"), 0.75, true)
		k.cyl(clock_r - 0.03, 0.37, Vector3(0, clock_y, 0), "z", 10)
		k.brass()
		k.cone(0.10, 0.01, 0.45, Vector3(0, clock_y + clock_r + 0.24, 0), "y", 6)
		return

	# ----- LOD 0 -----
	# 1) 팔각 2단 석재 기단
	k.paint(Color("#8e8c84"), 0.84, 0.0, 0.42)
	k.cyl(0.50, 0.16, Vector3(0, 0.08, 0), "y", 8)
	k.cyl(0.42, 0.12, Vector3(0, 0.22, 0), "y", 8)

	# 2) 주철 장식 기둥(받침-몸통-칼라-주두)
	_smooth_paint(k, iron_col, 0.42, 0.62, 0.28)
	k.lathe([
		[0.28, 0.34], [0.40, 0.32], [0.46, 0.25], [1.08, 0.22],
		[1.16, 0.26], [1.26, 0.16], [1.34, 0.14],
		[2.88, 0.108], [2.98, 0.15], [3.08, 0.12],
		[3.22, 0.22], [3.30, 0.26], [3.36, 0.20],
	], Vector3.ZERO, "y", 14, 0.45)
	# 기둥 장식 황동 띠 2줄 + 좌우 스크롤 브래킷
	k.brass()
	k.cyl(0.245, 0.05, Vector3(0, 1.16, 0), "y", 14)
	k.cyl(0.155, 0.045, Vector3(0, 2.98, 0), "y", 12)
	_smooth_paint(k, iron_col, 0.42, 0.62, 0.26)
	for sx: float in [-1.0, 1.0]:
		_rod(k, Vector3(sx * 0.12, 2.96, 0), Vector3(sx * 0.36, 3.22, 0), 0.022, 6)
		_rod(k, Vector3(sx * 0.36, 3.22, 0), Vector3(sx * 0.44, 3.55, 0), 0.020, 6)
		k.brass()
		k.ball(0.036, Vector3(sx * 0.36, 3.22, 0), 6)
		_smooth_paint(k, iron_col, 0.42, 0.62, 0.26)

	# 3) 양면 시계 드럼 + 황동 베젤 + 야간 발광 문자판 + 12 눈금·시침·분침
	k.cyl(clock_r + 0.075, 0.28, Vector3(0, clock_y, 0), "z", 18)
	k.brass()
	k.cyl(clock_r + 0.04, 0.32, Vector3(0, clock_y, 0), "z", 18)
	# 문자판 발광(야간 은은한 크림빛)
	k.glow(Color("#fff2d4"), 0.72, true)
	k.cyl(clock_r - 0.02, 0.34, Vector3(0, clock_y, 0), "z", 18)
	# 앞(-Z)·뒤(+Z) 눈금 12개 + 시침·분침 + 중앙 축
	for sz: float in [-1.0, 1.0]:
		var fz: float = sz * 0.178
		k.iron()
		for hi: int in range(12):
			var a: float = TAU * float(hi) / 12.0
			var major: bool = hi % 3 == 0
			var tick_len: float = 0.075 if major else 0.045
			var tick_w: float = 0.024 if major else 0.014
			var r_mid: float = clock_r - 0.08
			k.at(Vector3(sin(a) * r_mid, clock_y + cos(a) * r_mid, fz), Vector3(0, 0, -a))
			k.box(Vector3(tick_w, tick_len, 0.012), Vector3.ZERO, 0.0)
			k.home()
		# 시침(10시 방향) + 분침(2시 방향)
		k.at(Vector3(-0.07, clock_y + 0.07, fz + sz * 0.008), Vector3(0, 0, 0.78))
		k.box(Vector3(0.030, 0.22, 0.014), Vector3.ZERO, 0.0)
		k.home()
		k.at(Vector3(0.08, clock_y + 0.10, fz + sz * 0.012), Vector3(0, 0, -0.62))
		k.box(Vector3(0.022, 0.30, 0.014), Vector3.ZERO, 0.0)
		k.home()
		k.brass()
		k.cyl(0.032, 0.026, Vector3(0, clock_y, fz + sz * 0.012), "z", 8)

	# 4) 상부 장식 왕관 돔 + 첨탑 피니얼 + 양옆 작은 등불 2개
	_smooth_paint(k, iron_col, 0.42, 0.62, 0.26)
	k.lathe([
		[0.0, 0.16], [0.08, 0.14], [0.16, 0.07], [0.22, 0.10],
		[0.32, 0.04], [0.54, 0.01],
	], Vector3(0, clock_y + clock_r + 0.05, 0), "y", 10)
	k.brass()
	k.ball(0.055, Vector3(0, clock_y + clock_r + 0.30, 0), 8)
	# 시계 아래 양옆 작은 장식 랜턴 2구
	for sx: float in [-1.0, 1.0]:
		var lp := Vector3(sx * 0.48, 3.06, 0)
		_smooth_paint(k, iron_col, 0.42, 0.62, 0.26)
		_rod(k, Vector3(sx * 0.12, 2.86, 0), Vector3(sx * 0.48, 2.94, 0), 0.018, 6)
		k.cyl(0.05, 0.06, lp + Vector3(0, -0.10, 0), "y", 8)
		k.cone(0.11, 0.03, 0.08, lp + Vector3(0, 0.12, 0), "y", 8)
		k.glow(Color("#ffe2a2"), 0.82, true)
		k.ball(0.085, lp, 8)


# ==============================================================================
# 6. flower_bed_a : 역 광장 4 x 2 m 석재 화단
#    정확히 4.0 x 2.0 m 화강암 연석 + 회양목 경계 + 다색 꽃송이 군락 + 낮은 철제 울타리
#    삼각형 목표: LOD 0 1,100~2,100 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _flower_bed_a(k: MeshKit) -> void:
	var w: float = 4.00
	var d: float = 2.00
	var curb_h: float = 0.40
	var curb_t: float = 0.24
	var stone_col := Color("#9e9a90")
	var coping_col := Color("#b8b3a6")
	var soil_col := Color("#382b20")
	var leaf_col := Color("#2e5826")
	var hedge_col := Color("#264d21")

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(stone_col, 0.85, 0.0, 0.38)
		k.box(Vector3(w, curb_h, d), Vector3(0, curb_h * 0.5, 0), 0.0)
		k.paint(hedge_col, 0.90, 0.0, 0.20)
		k.box(Vector3(w - 0.36, 0.22, d - 0.36), Vector3(0, curb_h + 0.08, 0), 0.0)
		_smooth_paint(k, Color("#c83e48"), 0.48, 0.0, 0.08)
		k.box(Vector3(1.10, 0.18, 0.90), Vector3(-0.95, curb_h + 0.22, 0), 0.0)
		_smooth_paint(k, Color("#dfad2c"), 0.48, 0.0, 0.08)
		k.box(Vector3(0.95, 0.22, 0.95), Vector3(0.0, curb_h + 0.24, 0), 0.0)
		_smooth_paint(k, Color("#854e9c"), 0.48, 0.0, 0.08)
		k.box(Vector3(1.10, 0.18, 0.90), Vector3(0.95, curb_h + 0.22, 0), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~240 tris)
		k.paint(stone_col, 0.85, 0.0, 0.40)
		k.box(Vector3(w, curb_h, d), Vector3(0, curb_h * 0.5, 0), 0.0)
		k.paint(coping_col, 0.80, 0.0, 0.30)
		for sz: float in [-d * 0.5 + curb_t * 0.5, d * 0.5 - curb_t * 0.5]:
			k.box(Vector3(w + 0.06, 0.07, curb_t + 0.04), Vector3(0, curb_h + 0.02, sz), 0.0)
		for sx: float in [-w * 0.5 + curb_t * 0.5, w * 0.5 - curb_t * 0.5]:
			k.box(Vector3(curb_t + 0.04, 0.07, d - curb_t * 2.0 + 0.04), Vector3(sx, curb_h + 0.02, 0), 0.0)
		k.paint(soil_col, 0.96, 0.0, 0.45)
		k.box(Vector3(w - curb_t * 2.0, 0.08, d - curb_t * 2.0), Vector3(0, curb_h - 0.02, 0), 0.0)
		k.paint(hedge_col, 0.90, 0.0, 0.20)
		k.box(Vector3(w - 0.56, 0.20, d - 0.56), Vector3(0, curb_h + 0.09, 0), 0.0)
		var fcols1: Array = [Color("#c83e48"), Color("#e0af2c"), Color("#8650a0"), Color("#e86c3a")]
		for i: int in range(6):
			var fx: float = -1.25 + float(i) * 0.50
			for sz: float in [-0.34, 0.34]:
				_smooth_paint(k, fcols1[(i + (1 if sz > 0 else 0)) % fcols1.size()], 0.46, 0.0, 0.06)
				k.box(Vector3(0.32, 0.20, 0.32), Vector3(fx, curb_h + 0.24, sz), 0.0)
		return

	# ----- LOD 0 -----
	# 1) 4면 석재 화단 벽 + 모서리 볼라드형 코너석 + 돌출 두겁석(Coping)
	k.paint(stone_col, 0.85, 0.0, 0.42)
	for sz: float in [-d * 0.5 + curb_t * 0.5, d * 0.5 - curb_t * 0.5]:
		k.box(Vector3(w - 0.04, curb_h, curb_t), Vector3(0, curb_h * 0.5, sz), 0.0)
	for sx: float in [-w * 0.5 + curb_t * 0.5, w * 0.5 - curb_t * 0.5]:
		k.box(Vector3(curb_t, curb_h, d - curb_t * 2.0 + 0.02), Vector3(sx, curb_h * 0.5, 0), 0.0)
	k.paint(coping_col, 0.78, 0.0, 0.30)
	for sz: float in [-d * 0.5 + curb_t * 0.5, d * 0.5 - curb_t * 0.5]:
		k.box(Vector3(w, 0.075, curb_t + 0.05), Vector3(0, curb_h + 0.03, sz), 0.0)
	for sx: float in [-w * 0.5 + curb_t * 0.5, w * 0.5 - curb_t * 0.5]:
		k.box(Vector3(curb_t + 0.05, 0.075, d - curb_t * 2.0 + 0.04), Vector3(sx, curb_h + 0.03, 0), 0.0)
	# 네 모서리 볼록 기둥석
	for sx: float in [-w * 0.5 + 0.14, w * 0.5 - 0.14]:
		for sz: float in [-d * 0.5 + 0.14, d * 0.5 - 0.14]:
			k.paint(coping_col, 0.78, 0.0, 0.28)
			k.box(Vector3(0.30, curb_h + 0.12, 0.30), Vector3(sx, (curb_h + 0.12) * 0.5, sz), 0.0)

	# 2) 볼록하게 솟은 흙 마운드
	k.paint(soil_col, 0.96, 0.0, 0.45)
	k.loft([
		[Vector3(-1.76, curb_h - 0.06, -0.76), Vector3(1.76, curb_h - 0.06, -0.76), Vector3(1.76, curb_h - 0.06, 0.76), Vector3(-1.76, curb_h - 0.06, 0.76)],
		[Vector3(-1.35, curb_h + 0.10, -0.45), Vector3(1.35, curb_h + 0.10, -0.45), Vector3(1.35, curb_h + 0.10, 0.45), Vector3(-1.35, curb_h + 0.10, 0.45)],
	], true, true, true, 0.7)

	# 3) 낮은 전정 회양목 테두리 + 풍성한 잎 덤불 + 4색 꽃송이 군락
	k.paint(hedge_col, 0.90, 0.0, 0.18)
	for sz: float in [-0.60, 0.60]:
		k.box(Vector3(3.16, 0.18, 0.20), Vector3(0, curb_h + 0.09, sz), 0.0)
	for sx: float in [-1.52, 1.52]:
		k.box(Vector3(0.20, 0.18, 1.04), Vector3(sx, curb_h + 0.09, 0), 0.0)

	# 꽃 군락(결정적 난수 배치 — 풍성한 녹색 잎 덤불 위로 자잘한 자연 꽃송이 다발)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	var flower_cols: Array = [
		Color("#b82c36"), Color("#d49e20"), Color("#783e92"), Color("#d45c2a"), Color("#e8dcc2"),
	]
	# 녹색 잎 덤불 18개
	for i: int in range(18):
		var lx: float = lerpf(-1.32, 1.32, float(i) / 17.0)
		var lz: float = rng.randf_range(-0.44, 0.44)
		var r: float = rng.randf_range(0.18, 0.28)
		var arch: float = (1.0 - absf(lx) / 1.65) * 0.12
		k.paint(leaf_col.lightened(rng.randf_range(-0.05, 0.04)), 0.90, 0.0, 0.16)
		k.ball(r, Vector3(lx, curb_h + 0.17 + arch, lz), 7, Vector3(1.18, 0.72, 1.10))
	# 자잘하고 자연스러운 꽃송이 34개
	for i: int in range(34):
		var fx: float = rng.randf_range(-1.34, 1.34)
		var fz: float = rng.randf_range(-0.48, 0.48)
		var arch: float = (1.0 - absf(fx) / 1.65) * 0.12 + (1.0 - absf(fz) / 0.75) * 0.06
		var fr: float = rng.randf_range(0.058, 0.092)
		var ci: int = int(floor((fx + 1.5) * 1.4)) % flower_cols.size()
		if ci < 0:
			ci += flower_cols.size()
		_smooth_paint(k, flower_cols[(ci + (i % 2)) % flower_cols.size()], 0.48, 0.0, 0.06)
		k.ball(fr, Vector3(fx, curb_h + 0.25 + arch + rng.randf_range(0.0, 0.06), fz), 5, Vector3(1.15, 0.68, 1.15))

	# 4) 화단 연석 위 낮은 주철 장식 난간(보호 울타리)
	k.iron()
	var ry: float = curb_h + 0.26
	for sz: float in [-d * 0.5 + 0.12, d * 0.5 - 0.12]:
		_rod(k, Vector3(-w * 0.5 + 0.14, ry, sz), Vector3(w * 0.5 - 0.14, ry, sz), 0.014, 6)
		for px: float in [-1.20, -0.40, 0.40, 1.20]:
			k.cyl(0.015, 0.22, Vector3(px, curb_h + 0.15, sz), "y", 6)
	for sx: float in [-w * 0.5 + 0.12, w * 0.5 - 0.12]:
		_rod(k, Vector3(sx, ry, -d * 0.5 + 0.14), Vector3(sx, ry, d * 0.5 - 0.14), 0.014, 6)
		k.cyl(0.015, 0.22, Vector3(sx, curb_h + 0.15, 0.0), "y", 6)


# 원형 둘레를 따라 단면(prof_2d: Vector2(반지름, 높이))을 닫힌 고리로 로프트 (분수대 수조·링용)
static func _ring_loft(k: MeshKit, center: Vector3, prof_2d: Array, n_seg: int = 16, crease: float = 0.5) -> void:
	var rings: Array = []
	for i: int in range(n_seg + 1):
		var a: float = TAU * float(i % n_seg) / float(n_seg)
		var ca: float = cos(a)
		var sa: float = sin(a)
		var ring: Array = []
		for p: Vector2 in prof_2d:
			ring.append(center + Vector3(ca * p.x, p.y, sa * p.x))
		rings.append(ring)
	k.loft(rings, true, false, false, crease)


# ==============================================================================
# 7. fountain_a : 역 광장 지름 6 m 2단 석재 분수
#    정확히 지름 6.0m 수조 + 2단 조각 수반 + 8줄기 포물선 물줄기 + 야간 수중 조명
#    삼각형 목표: LOD 0 1,500~2,400 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _fountain_a(k: MeshKit) -> void:
	var stone_col := Color("#aba69a")
	var coping_col := Color("#c0bbb0")
	var water_col := Color("#236b82")
	var foam_col := Color("#d8ecf2")

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(stone_col, 0.82, 0.0, 0.35)
		k.cyl(3.00, 0.56, Vector3(0, 0.28, 0), "y", 8)
		k.paint(water_col, 0.09, 0.08, 0.0)
		k.cyl(2.68, 0.06, Vector3(0, 0.56, 0), "y", 8)
		k.paint(coping_col, 0.78, 0.0, 0.28)
		k.lathe([[0.52, 0.55], [1.45, 0.32], [1.62, 1.15], [1.80, 0.36], [2.45, 0.24], [2.62, 0.65], [3.15, 0.14]], Vector3.ZERO, "y", 6, 0.5)
		return

	if k.lod == 1:
		# LOD 1 (~360 tris)
		k.paint(stone_col, 0.82, 0.0, 0.36)
		k.cyl(3.00, 0.16, Vector3(0, 0.08, 0), "y", 10)
		_ring_loft(k, Vector3.ZERO, [
			Vector2(2.62, 0.14), Vector2(2.96, 0.14), Vector2(2.96, 0.52),
			Vector2(3.00, 0.60), Vector2(2.60, 0.60), Vector2(2.62, 0.50),
		], 10, 0.45)
		k.paint(water_col, 0.08, 0.08, 0.0)
		k.cyl(2.66, 0.08, Vector3(0, 0.44, 0), "y", 10)
		k.paint(coping_col, 0.78, 0.0, 0.28)
		k.lathe([
			[0.36, 0.68], [0.64, 0.58], [1.32, 0.36],
			[1.46, 1.18], [1.62, 1.24], [1.66, 0.96], [1.56, 0.34],
			[2.32, 0.24], [2.48, 0.70], [2.60, 0.72], [2.64, 0.54], [2.56, 0.18],
			[3.02, 0.16], [3.26, 0.05],
		], Vector3.ZERO, "y", 8, 0.5)
		k.glow(Color("#88e0f0"), 0.55, true)
		k.cyl(0.85, 0.04, Vector3(0, 0.50, 0), "y", 8)
		return

	# ----- LOD 0 -----
	# 1) 지름 6.0m 원형 기초판 + 조각된 석재 수조 외벽(두겁 턱 포함)
	k.paint(stone_col, 0.84, 0.0, 0.38)
	k.cyl(3.00, 0.16, Vector3(0, 0.08, 0), "y", 16)
	k.paint(coping_col, 0.78, 0.0, 0.30)
	_ring_loft(k, Vector3.ZERO, [
		Vector2(2.60, 0.14), Vector2(2.94, 0.14), Vector2(2.92, 0.50),
		Vector2(3.00, 0.56), Vector2(2.98, 0.64), Vector2(2.62, 0.64),
		Vector2(2.58, 0.56), Vector2(2.60, 0.46),
	], 16, 0.45)

	# 수조 안쪽 깊은 바닥 + 반짝이는 푸른 물 수면
	k.paint(Color("#32505c"), 0.75, 0.0, 0.35)
	k.cyl(2.62, 0.12, Vector3(0, 0.22, 0), "y", 14)
	k.paint(water_col, 0.07, 0.10, 0.0)
	k.cyl(2.62, 0.06, Vector3(0, 0.48, 0), "y", 16)

	# 2) 중앙 2단 고전 석재 기둥과 수반(Lathe)
	k.paint(coping_col, 0.78, 0.0, 0.28)
	k.lathe([
		[0.24, 0.82], [0.54, 0.74], [0.68, 0.58], [0.82, 0.42],
		[1.26, 0.36], [1.42, 0.58], [1.54, 1.18], [1.66, 1.28],
		[1.72, 1.24], [1.66, 1.08], [1.56, 0.42],
		[1.82, 0.34], [2.26, 0.26], [2.40, 0.44], [2.52, 0.72],
		[2.62, 0.76], [2.66, 0.72], [2.60, 0.58], [2.52, 0.20],
		[2.88, 0.18], [3.08, 0.12], [3.22, 0.16], [3.38, 0.04],
	], Vector3.ZERO, "y", 14, 0.55)
	# 1단·2단 수반 속 푸른 물면
	k.paint(water_col, 0.07, 0.10, 0.0)
	k.cyl(1.16, 0.04, Vector3(0, 1.66, 0), "y", 14)
	k.cyl(0.66, 0.04, Vector3(0, 2.60, 0), "y", 12)

	# 3) 포물선 물줄기 8줄기 (상단 분수구 + 1단 수반 바깥 8줄기) + 수면 물거품 링
	_smooth_paint(k, foam_col, 0.24, 0.04, 0.0)
	# 중앙 정상 분수 기둥
	k.cone(0.055, 0.025, 0.46, Vector3(0, 3.60, 0), "y", 7)
	# 8방향 부드러운 5단 포물선 물줄기 + 낙수 포말
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		var ca: float = cos(a)
		var sa: float = sin(a)
		var pts: Array = [
			Vector3(ca * 0.68, 2.58, sa * 0.68),
			Vector3(ca * 1.12, 2.66, sa * 1.12),
			Vector3(ca * 1.54, 2.34, sa * 1.54),
			Vector3(ca * 1.88, 1.66, sa * 1.88),
			Vector3(ca * 2.08, 0.96, sa * 2.08),
			Vector3(ca * 2.16, 0.50, sa * 2.16),
		]
		var rads: Array = [0.016, 0.019, 0.022, 0.025, 0.029, 0.034]
		for si: int in range(5):
			_taper_rod(k, pts[si], pts[si + 1], float(rads[si]), float(rads[si + 1]), 5)
		k.cyl(0.15, 0.022, Vector3(ca * 2.16, 0.514, sa * 2.16), "y", 6)

	# 4) 야간 수중 경관 조명 4구 (수면 아래서 중앙 기둥을 은은하게 비춤)
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		var lp := Vector3(cos(a) * 1.15, 0.46, sin(a) * 1.15)
		k.iron()
		k.cyl(0.10, 0.09, lp, "y", 7)
		k.glow(Color("#a8f0ff"), 0.85, true)
		k.cyl(0.075, 0.04, lp + Vector3(0, 0.05, 0), "y", 7)
	k.glow(Color("#fff0c8"), 0.70, true)
	k.cyl(0.11, 0.06, Vector3(0, 3.38, 0), "y", 8)


# ==============================================================================
# 8. bike_rack_a : 역 앞 자전거 거치대와 주차된 자전거 3대 (약 3.4 x 1.15 x 1.9 m)
#    삼각형 목표: LOD 0 1,200~2,300 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _parked_bike(k: MeshKit, pos: Vector3, yaw: float, frame_col: Color, use_livery: bool) -> void:
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)
	var wr: float = 0.31
	var zf: float = -0.52
	var zr: float = 0.52
	# 앞/뒤 바퀴 (타이어 + 림 + 허브)
	for wz: float in [zf, zr]:
		k.rubber()
		k.cyl(wr, 0.042, Vector3(0, wr, wz), "x", 10 if k.lod == 0 else 6)
		k.bright_steel()
		k.cyl(wr * 0.78, 0.048, Vector3(0, wr, wz), "x", 10 if k.lod == 0 else 6)
		k.paint(Color("#2a2e34"), 0.45, 0.65, 0.20)
		k.cyl(wr * 0.68, 0.052, Vector3(0, wr, wz), "x", 8 if k.lod == 0 else 6)
	# 다이아몬드 프레임
	if use_livery:
		k.livery(1, 0.32, 0.25, 0.12)
	else:
		_smooth_paint(k, frame_col, 0.34, 0.22, 0.12)
	var bb := Vector3(0, 0.32, 0.08)
	var seat_top := Vector3(0, 0.78, 0.20)
	var head_top := Vector3(0, 0.80, -0.36)
	var head_bot := Vector3(0, 0.66, -0.40)
	var rear_ax := Vector3(0, wr, zr)
	var front_ax := Vector3(0, wr, zf)
	_rod(k, bb, seat_top, 0.018, 6)
	_rod(k, bb, head_bot, 0.020, 6)
	_rod(k, seat_top, head_top, 0.018, 6)
	_rod(k, head_bot, head_top, 0.020, 6)
	_rod(k, rear_ax, bb, 0.014, 5)
	_rod(k, rear_ax, seat_top, 0.014, 5)
	_rod(k, front_ax, head_bot, 0.016, 6)
	# 핸들바 + 안장 + 앞 바구니(LOD 0)
	k.bright_steel()
	_rod(k, head_top, Vector3(0, 0.94, -0.34), 0.015, 6)
	_rod(k, Vector3(-0.24, 0.96, -0.30), Vector3(0.24, 0.96, -0.30), 0.015, 6)
	_rod(k, seat_top, Vector3(0, 0.90, 0.22), 0.014, 5)
	k.rubber()
	k.box(Vector3(0.14, 0.05, 0.24), Vector3(0, 0.93, 0.23), 0.0)
	if k.lod == 0:
		k.iron()
		k.box(Vector3(0.28, 0.20, 0.22), Vector3(0, 0.82, -0.50), 0.0)
		k.box(Vector3(0.14, 0.03, 0.34), Vector3(0, 0.68, 0.50), 0.0)
	k.xf = keep


static func _bike_rack_a(k: MeshKit) -> void:
	var pad_w: float = 3.40
	var pad_d: float = 1.90

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(Color("#96948c"), 0.86, 0.0, 0.38)
		k.box(Vector3(pad_w, 0.08, pad_d), Vector3(0, 0.04, 0), 0.0)
		k.steel()
		for rx: float in [-1.20, -0.60, 0.0, 0.60, 1.20]:
			k.box(Vector3(0.05, 0.72, 0.72), Vector3(rx, 0.44, 0.0), 0.0)
		k.livery(1, 0.38, 0.2, 0.12)
		k.box(Vector3(0.28, 0.82, 1.48), Vector3(-0.90, 0.49, 0.05), 0.0)
		_smooth_paint(k, Color("#2f688a"), 0.38, 0.2, 0.12)
		k.box(Vector3(0.28, 0.82, 1.48), Vector3(0.30, 0.49, -0.05), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~340 tris)
		k.paint(Color("#96948c"), 0.86, 0.0, 0.38)
		k.box(Vector3(pad_w, 0.08, pad_d), Vector3(0, 0.04, 0), 0.0)
		k.steel()
		k.box(Vector3(3.10, 0.04, 0.10), Vector3(0, 0.10, -0.34), 0.0)
		k.box(Vector3(3.10, 0.04, 0.10), Vector3(0, 0.10, 0.34), 0.0)
		for rx: float in [-1.24, -0.62, 0.0, 0.62, 1.24]:
			k.box(Vector3(0.04, 0.74, 0.04), Vector3(rx, 0.45, -0.34), 0.0)
			k.box(Vector3(0.04, 0.74, 0.04), Vector3(rx, 0.45, 0.34), 0.0)
			k.box(Vector3(0.04, 0.04, 0.72), Vector3(rx, 0.82, 0.0), 0.0)
		# 간략 자전거 3대
		for bp: Array in [[-0.92, 0.06, 0.08, Color("#c04032"), true], [0.28, -0.05, -0.06, Color("#2d6688"), false], [0.92, 0.04, 0.05, Color("#3a7a4a"), false]]:
			var keep: Transform3D = k.xf
			k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, float(bp[2]), 0)), Vector3(float(bp[0]), 0.08, float(bp[1])))
			k.rubber()
			k.cyl(0.30, 0.05, Vector3(0, 0.30, -0.50), "x", 6)
			k.cyl(0.30, 0.05, Vector3(0, 0.30, 0.50), "x", 6)
			if bool(bp[4]):
				k.livery(1, 0.35, 0.2, 0.12)
			else:
				_smooth_paint(k, bp[3], 0.35, 0.2, 0.12)
			k.box(Vector3(0.06, 0.46, 0.84), Vector3(0, 0.58, 0), 0.0)
			k.box(Vector3(0.42, 0.04, 0.06), Vector3(0, 0.92, -0.32), 0.0)
			k.xf = keep
		return

	# ----- LOD 0 -----
	# 1) 콘크리트 바닥 패드 + 볼트 고정 베이스 레일 + U자 강관 거치대 5조
	k.paint(Color("#96948c"), 0.86, 0.0, 0.40)
	k.box(Vector3(pad_w, 0.08, pad_d), Vector3(0, 0.04, 0), 0.0)
	k.iron()
	for sz: float in [-0.36, 0.36]:
		k.box(Vector3(3.04, 0.032, 0.09), Vector3(0, 0.096, sz), 0.0)
	k.steel()
	for rx: float in [-1.24, -0.62, 0.0, 0.62, 1.24]:
		for sz: float in [-0.36, 0.36]:
			k.cyl(0.022, 0.68, Vector3(rx, 0.44, sz), "y", 7)
			k.ball(0.023, Vector3(rx, 0.78, sz), 6)
		_rod(k, Vector3(rx, 0.78, -0.36), Vector3(rx, 0.78, 0.36), 0.022, 7)
		_rod(k, Vector3(rx, 0.44, -0.36), Vector3(rx, 0.44, 0.36), 0.015, 6)

	# 2) 주차된 자전거 3대 (자연스러운 각도와 위치)
	_parked_bike(k, Vector3(-0.92, 0.08, 0.06), 0.08, Color("#c04032"), true)
	_parked_bike(k, Vector3(0.28, 0.08, -0.05), -0.07, Color("#2c6486"), false)
	_parked_bike(k, Vector3(0.92, 0.08, 0.04), 0.06, Color("#3a7848"), false)


# ==============================================================================
# 9. taxi_rank_a : 역 앞 택시 승강장 지붕과 표지 (길이 6.0 m)
#    6.0m 보도 연석 + 곡면 유리·강철 캔틸레버 지붕 + 대기 벤치 + 야간 발광 택시 표지 기둥
#    삼각형 목표: LOD 0 1,200~2,300 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _taxi_rank_a(k: MeshKit) -> void:
	var w: float = 6.00
	var d: float = 2.30
	var y_slab: float = 0.14
	var y_roof: float = 2.74
	var frame_col := Color("#2a3138")
	var taxi_yellow := Color("#e0a61c")

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(Color("#9e9b93"), 0.85, 0.0, 0.38)
		k.box(Vector3(w, y_slab, d), Vector3(0, y_slab * 0.5, 0), 0.0)
		_smooth_paint(k, frame_col, 0.40, 0.65, 0.22)
		for sx: float in [-2.40, 0.0, 2.40]:
			k.box(Vector3(0.14, y_roof - y_slab, 0.14), Vector3(sx, (y_slab + y_roof) * 0.5, 0.82), 0.0)
		k.box(Vector3(5.60, 0.14, 1.90), Vector3(0, y_roof, 0.10), 0.0)
		k.glass()
		k.box(Vector3(5.10, 2.15, 0.06), Vector3(0, y_slab + 1.25, 0.86), 0.0)
		# 택시 표지 기둥
		k.glow(taxi_yellow, 0.72, true)
		k.box(Vector3(0.46, 0.72, 0.20), Vector3(-2.72, 3.05, -0.78), 0.0)
		_smooth_paint(k, frame_col, 0.40, 0.65, 0.22)
		k.box(Vector3(0.14, 2.80, 0.14), Vector3(-2.72, 1.45, -0.78), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~280 tris)
		k.paint(Color("#9e9b93"), 0.85, 0.0, 0.38)
		k.box(Vector3(w, y_slab, d), Vector3(0, y_slab * 0.5, 0), 0.0)
		_smooth_paint(k, taxi_yellow, 0.52, 0.0, 0.20)
		k.box(Vector3(w - 0.10, 0.025, 0.18), Vector3(0, y_slab + 0.01, -d * 0.5 + 0.14), 0.0)
		_smooth_paint(k, frame_col, 0.38, 0.68, 0.20)
		for sx: float in [-2.35, 0.0, 2.35]:
			k.box(Vector3(0.13, y_roof - y_slab, 0.13), Vector3(sx, (y_slab + y_roof) * 0.5, 0.80), 0.0)
			k.box(Vector3(0.10, 0.12, 1.85), Vector3(sx, y_roof - 0.05, 0.02), 0.0)
		k.glass()
		k.box(Vector3(5.20, 0.06, 1.80), Vector3(0, y_roof + 0.05, 0.02), 0.0)
		k.box(Vector3(4.80, 2.10, 0.05), Vector3(0, y_slab + 1.24, 0.82), 0.0)
		k.livery(1, 0.36, 0.1, 0.12)
		k.box(Vector3(5.30, 0.14, 0.08), Vector3(0, y_roof + 0.03, -0.88), 0.0)
		k.wood(Color("#8c6540"))
		k.box(Vector3(2.80, 0.07, 0.45), Vector3(0.45, y_slab + 0.46, 0.48), 0.0)
		# 택시 표지 기둥
		_smooth_paint(k, frame_col, 0.38, 0.68, 0.20)
		k.cyl(0.065, 2.90, Vector3(-2.70, 1.55, -0.76), "y", 7)
		k.box(Vector3(0.54, 0.78, 0.18), Vector3(-2.70, 3.05, -0.76), 0.0)
		k.glow(taxi_yellow, 0.75, true)
		k.box(Vector3(0.44, 0.64, 0.20), Vector3(-2.70, 3.05, -0.76), 0.0)
		return

	# ----- LOD 0 -----
	# 1) 6.0m 보도 연석 슬래브 + 앞쪽(-Z) 노란 승차 경계 띠 + 대기 유도 볼라드
	k.paint(Color("#a29f96"), 0.84, 0.0, 0.38)
	k.box(Vector3(w, y_slab, d), Vector3(0, y_slab * 0.5, 0), 0.0)
	k.paint(Color("#c0bbb0"), 0.76, 0.0, 0.30)
	k.box(Vector3(w, 0.06, 0.24), Vector3(0, y_slab - 0.02, -d * 0.5 + 0.12), 0.0)
	_smooth_paint(k, taxi_yellow, 0.50, 0.0, 0.18)
	k.box(Vector3(w - 0.20, 0.02, 0.14), Vector3(0, y_slab + 0.015, -d * 0.5 + 0.26), 0.0)

	# 2) 강철 기둥 3조 + 곡면 캔틸레버 아치 리브 + 유리 지붕 + 후면 방풍 유리벽
	_smooth_paint(k, frame_col, 0.36, 0.72, 0.20)
	for sx: float in [-2.35, 0.0, 2.35]:
		# 받침 플랜지 + 수직 기둥
		k.box(Vector3(0.26, 0.07, 0.26), Vector3(sx, y_slab + 0.035, 0.80), 0.0)
		k.box(Vector3(0.13, y_roof - y_slab - 0.10, 0.15), Vector3(sx, (y_slab + y_roof) * 0.5 - 0.04, 0.80), 0.0)
		# 경사 보강 브래킷 + 완만한 2단 곡면 지붕 팔
		_beam(k, Vector3(sx, y_roof - 0.58, 0.76), Vector3(sx, y_roof - 0.02, 0.12), 0.07, 0.08)
		_beam(k, Vector3(sx, y_roof - 0.06, 0.94), Vector3(sx, y_roof + 0.12, 0.05), 0.09, 0.10)
		_beam(k, Vector3(sx, y_roof + 0.12, 0.05), Vector3(sx, y_roof - 0.04, -0.94), 0.09, 0.09)
	# 가로 지붕 거터·앞쪽 회사 색 처마 띠 + 야간 천장 LED 조명 바
	k.box(Vector3(5.48, 0.11, 0.12), Vector3(0, y_roof - 0.06, 0.94), 0.0)
	k.box(Vector3(5.48, 0.10, 0.10), Vector3(0, y_roof - 0.04, -0.94), 0.0)
	k.livery(1, 0.34, 0.12, 0.10)
	k.box(Vector3(5.52, 0.10, 0.04), Vector3(0, y_roof - 0.03, -0.99), 0.0)
	# 곡면 유리 지붕(앞·뒤 2단 경사 유리판)
	k.glass()
	k.at(Vector3(0, y_roof + 0.07, 0.49), Vector3(0.18, 0, 0))
	k.box(Vector3(5.36, 0.04, 0.94), Vector3.ZERO, 0.0)
	k.home()
	k.at(Vector3(0, y_roof + 0.08, -0.44), Vector3(-0.16, 0, 0))
	k.box(Vector3(5.36, 0.04, 1.02), Vector3.ZERO, 0.0)
	k.home()
	# 야간 천장 LED 조명 2줄
	k.glow(Color("#f4f6ff"), 0.88, true)
	for sx: float in [-1.18, 1.18]:
		k.box(Vector3(1.85, 0.04, 0.10), Vector3(sx, y_roof + 0.02, 0.05), 0.0)

	# 후면 방풍 유리판 2개 + 측면 방풍 유리판 1개(+X) + 금속 프레임
	_smooth_paint(k, frame_col, 0.36, 0.72, 0.20)
	k.box(Vector3(4.84, 0.07, 0.07), Vector3(0, y_slab + 0.22, 0.82), 0.0)
	k.box(Vector3(4.84, 0.07, 0.07), Vector3(0, y_roof - 0.22, 0.82), 0.0)
	k.glass()
	k.box(Vector3(4.64, y_roof - y_slab - 0.50, 0.04), Vector3(0, (y_slab + y_roof) * 0.5, 0.82), 0.0)
	k.box(Vector3(0.04, y_roof - y_slab - 0.50, 1.24), Vector3(2.35, (y_slab + y_roof) * 0.5, 0.18), 0.0)
	_smooth_paint(k, frame_col, 0.36, 0.72, 0.20)
	k.box(Vector3(0.07, y_roof - y_slab - 0.24, 0.07), Vector3(2.35, (y_slab + y_roof) * 0.5, -0.46), 0.0)

	# 3) 내부 대기 목재 벤치 + 우측 대기열 유도 난간
	k.iron()
	for bx: float in [-0.70, 0.45, 1.60]:
		k.box(Vector3(0.06, 0.44, 0.44), Vector3(bx, y_slab + 0.22, 0.46), 0.0)
	k.wood(Color("#8c653e"))
	for bz: float in [0.32, 0.46, 0.60]:
		k.box(Vector3(2.70, 0.045, 0.11), Vector3(0.45, y_slab + 0.46, bz), 0.0)
	# 좌측 대기줄 유도 볼라드 3개 + 가로 바
	k.steel()
	for px: float in [-1.85, -1.05, -0.25]:
		k.cyl(0.036, 0.88, Vector3(px, y_slab + 0.44, -0.58), "y", 8)
		k.ball(0.040, Vector3(px, y_slab + 0.89, -0.58), 6)
	_rod(k, Vector3(-1.85, y_slab + 0.78, -0.58), Vector3(-0.25, y_slab + 0.78, -0.58), 0.018, 6)

	# 4) 택시 승강장 야간 발광 표지 기둥 (글자 없이 노란 빛 + 체커 띠 + 자동차 도형 아이콘)
	var px0: float = -2.68
	var pz0: float = -0.76
	_smooth_paint(k, frame_col, 0.36, 0.72, 0.20)
	k.cyl(0.14, 0.12, Vector3(px0, y_slab + 0.06, pz0), "y", 10)
	k.cyl(0.062, 2.70, Vector3(px0, y_slab + 1.42, pz0), "y", 10)
	# 상단 발광 표지 박스 (높이 y = 2.75..3.52)
	k.box(Vector3(0.56, 0.82, 0.18), Vector3(px0, 3.12, pz0), 0.0)
	k.glow(taxi_yellow, 0.78, true)
	k.box(Vector3(0.46, 0.70, 0.20), Vector3(px0, 3.12, pz0), 0.0)
	# 양면 검정 체커 도형 띠 + 간결한 택시 실루엣 아이콘(글자 없음)
	k.iron()
	for sz: float in [-1.0, 1.0]:
		var fz: float = pz0 + sz * 0.106
		for ci: int in range(5):
			var cx: float = px0 - 0.18 + float(ci) * 0.09
			var cy: float = 2.86 if ci % 2 == 0 else 2.93
			k.box(Vector3(0.08, 0.065, 0.012), Vector3(cx, cy, fz), 0.0)
		# 간결한 자동차 정면 도형(차체 + 캐빈 + 지붕 표시등)
		k.box(Vector3(0.28, 0.11, 0.012), Vector3(px0, 3.16, fz), 0.0)
		k.box(Vector3(0.18, 0.09, 0.012), Vector3(px0, 3.25, fz), 0.0)
		k.box(Vector3(0.08, 0.035, 0.012), Vector3(px0, 3.315, fz), 0.0)


# ==============================================================================
# 10. water_crane_a : 증기 기관차 급수탑(급수 기둥, 높이 약 5.4 m, 팔 길이 2.4 m)
#     석조 배수 피트 + 주철 스탠드파이프 + 밸브 핸들 + 회전 급수 팔 + 캔버스 호스 + 야간 위치등
#     삼각형 목표: LOD 0 1,200~2,300 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _water_crane_a(k: MeshKit) -> void:
	var iron_col := Color("#2c3438")
	var pipe_x: float = 0.0
	var pipe_z: float = 0.55
	var arm_y: float = 4.35
	var spout_z: float = -1.65

	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.paint(Color("#8c8880"), 0.86, 0.0, 0.45)
		k.box(Vector3(1.40, 0.24, 1.40), Vector3(pipe_x, 0.12, pipe_z), 0.0)
		_smooth_paint(k, iron_col, 0.46, 0.65, 0.35)
		k.cyl(0.22, 4.30, Vector3(pipe_x, 2.30, pipe_z), "y", 6)
		k.cyl(0.16, 2.30, Vector3(pipe_x, arm_y, (pipe_z + spout_z) * 0.5), "z", 6)
		_smooth_paint(k, Color("#b6aa92"), 0.52, 0.0, 0.25)
		k.cyl(0.14, 1.25, Vector3(pipe_x, arm_y - 0.68, spout_z), "y", 6)
		k.glow(Color("#ffe29a"), 0.80, true)
		k.box(Vector3(0.24, 0.28, 0.24), Vector3(pipe_x, arm_y + 0.72, pipe_z), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~280 tris)
		k.paint(Color("#8c8880"), 0.86, 0.0, 0.45)
		k.box(Vector3(1.50, 0.24, 1.50), Vector3(pipe_x, 0.12, pipe_z), 0.0)
		_smooth_paint(k, iron_col, 0.46, 0.65, 0.35)
		k.lathe([[0.22, 0.42], [0.45, 0.30], [3.95, 0.20], [4.50, 0.24], [4.75, 0.14]], Vector3(pipe_x, 0, pipe_z), "y", 8, 0.5)
		k.cyl(0.15, pipe_z - spout_z, Vector3(pipe_x, arm_y, (pipe_z + spout_z) * 0.5), "z", 8)
		_beam(k, Vector3(pipe_x, arm_y + 0.65, pipe_z), Vector3(pipe_x, arm_y + 0.08, spout_z + 0.22), 0.04, 0.04)
		_smooth_paint(k, Color("#b6aa92"), 0.52, 0.0, 0.26)
		k.cone(0.16, 0.12, 1.25, Vector3(pipe_x, arm_y - 0.68, spout_z), "y", 8)
		k.glow(Color("#ffe29a"), 0.85, true)
		k.cyl(0.12, 0.24, Vector3(pipe_x, arm_y + 0.88, pipe_z), "y", 6)
		return

	# ----- LOD 0 -----
	# 1) 석조/콘크리트 배수 피트 + 주철 배수 격자
	k.paint(Color("#8e8a80"), 0.86, 0.0, 0.46)
	k.box(Vector3(1.56, 0.22, 1.56), Vector3(pipe_x, 0.11, pipe_z), 0.0)
	k.iron()
	k.box(Vector3(1.14, 0.05, 1.14), Vector3(pipe_x, 0.23, pipe_z), 0.0)
	# 배수 그레이팅 바
	k.steel()
	for gx: float in [-0.42, -0.21, 0.0, 0.21, 0.42]:
		k.box(Vector3(0.03, 0.04, 1.04), Vector3(gx, 0.26, pipe_z), 0.0)

	# 2) 주철 수직 급수 본관 (플랜지 링·리브·회전 목부 포함)
	_smooth_paint(k, iron_col, 0.46, 0.68, 0.36)
	k.lathe([
		[0.24, 0.46], [0.36, 0.44], [0.46, 0.34], [0.95, 0.27],
		[1.04, 0.31], [1.14, 0.24], [2.42, 0.22], [2.50, 0.27],
		[2.58, 0.21], [3.86, 0.20], [3.98, 0.27], [4.16, 0.26],
		[4.54, 0.26], [4.66, 0.22], [4.95, 0.10],
	], Vector3(pipe_x, 0, pipe_z), "y", 14, 0.45)

	# 회전 급수 팔(수평 본관 + 45도 꺾임 엘보 + 선단 토출 노즐 + 상부 인장 타이로드)
	k.cyl(0.155, pipe_z - spout_z - 0.16, Vector3(pipe_x, arm_y, (pipe_z + spout_z) * 0.5 + 0.08), "z", 12)
	k.ball(0.175, Vector3(pipe_x, arm_y, spout_z + 0.06), 10)
	# 하부 보강 브래킷(수직관→팔)
	_beam(k, Vector3(pipe_x, arm_y - 0.78, pipe_z - 0.16), Vector3(pipe_x, arm_y - 0.10, pipe_z - 0.92), 0.09, 0.09)
	# 상부 인장 타이로드 + 후방 균형추(Counterweight)
	k.steel()
	_rod(k, Vector3(pipe_x, arm_y + 0.56, pipe_z), Vector3(pipe_x, arm_y + 0.10, spout_z + 0.20), 0.026, 6)
	k.iron()
	_rod(k, Vector3(pipe_x, arm_y, pipe_z + 0.20), Vector3(pipe_x, arm_y, pipe_z + 0.85), 0.045, 7)
	k.cyl(0.20, 0.38, Vector3(pipe_x, arm_y, pipe_z + 0.88), "z", 10)
	# 회사 색 식별 띠(팔 중앙 플랜지)
	k.livery(1, 0.40, 0.15, 0.22)
	k.cyl(0.175, 0.24, Vector3(pipe_x, arm_y, (pipe_z + spout_z) * 0.5), "z", 12)

	# 3) 늘어진 캔버스 급수 호스(주름 단면) + 하단 금속 테두리 + 당김 체인
	_smooth_paint(k, Color("#b9ad94"), 0.52, 0.0, 0.28)
	k.lathe([
		[0.0, 0.145], [-0.22, 0.16], [-0.42, 0.135], [-0.66, 0.155],
		[-0.90, 0.13], [-1.14, 0.145], [-1.32, 0.125],
	], Vector3(pipe_x, arm_y - 0.06, spout_z), "y", 12, 0.65)
	k.iron()
	k.cyl(0.138, 0.07, Vector3(pipe_x, arm_y - 1.38, spout_z), "y", 10)
	_rod(k, Vector3(pipe_x, arm_y - 1.35, spout_z + 0.15), Vector3(pipe_x, 1.55, pipe_z - 0.24), 0.012, 5)

	# 4) 측면 조작 밸브 핸들휠(빨강 도장) + 점검 사다리(+Z 뒤쪽)
	_smooth_paint(k, Color("#a82c26"), 0.42, 0.25, 0.22)
	_rod(k, Vector3(pipe_x + 0.20, 1.48, pipe_z), Vector3(pipe_x + 0.52, 1.48, pipe_z), 0.025, 6)
	# 밸브 휠 링(8각 림 + 십자 살)
	var vx: float = pipe_x + 0.52
	var vy: float = 1.48
	for i: int in range(8):
		var a0: float = TAU * float(i) / 8.0
		var a1: float = TAU * float(i + 1) / 8.0
		_rod(k, Vector3(vx, vy + cos(a0) * 0.24, pipe_z + sin(a0) * 0.24), Vector3(vx, vy + cos(a1) * 0.24, pipe_z + sin(a1) * 0.24), 0.020, 5)
	_rod(k, Vector3(vx, vy - 0.24, pipe_z), Vector3(vx, vy + 0.24, pipe_z), 0.016, 5)
	_rod(k, Vector3(vx, vy, pipe_z - 0.24), Vector3(vx, vy, pipe_z + 0.24), 0.016, 5)

	# 점검 사다리(뒤쪽 +Z)
	k.iron()
	for sx: float in [-0.18, 0.18]:
		k.cyl(0.018, 3.65, Vector3(pipe_x + sx, 2.08, pipe_z + 0.34), "y", 6)
	for ri: int in range(9):
		var ry: float = 0.55 + float(ri) * 0.38
		_rod(k, Vector3(pipe_x - 0.18, ry, pipe_z + 0.34), Vector3(pipe_x + 0.18, ry, pipe_z + 0.34), 0.013, 5)

	# 5) 정상 철도 위치등 (야간 발광 램프)
	k.iron()
	k.cyl(0.14, 0.06, Vector3(pipe_x, arm_y + 0.62, pipe_z), "y", 10)
	k.cone(0.18, 0.04, 0.14, Vector3(pipe_x, arm_y + 1.00, pipe_z), "y", 10)
	k.glow(Color("#ffe29a"), 0.86, true)
	k.cyl(0.105, 0.24, Vector3(pipe_x, arm_y + 0.78, pipe_z), "y", 10)


# ==============================================================================
# 11. coal_stage_a : 증기 기관차 석탄 적재대 (약 6.4 x 9.6 x 6.0 m)
#     콘크리트 기초 + X가새 철골 탑 + 고가 석탄 벙커·석탄 더미 + 경사 투입 슈트 + 스킵 호이스트
#     삼각형 목표: LOD 0 3,200~5,400 / LOD 1 <= 25% / LOD 2 <= 300
# ==============================================================================
static func _coal_stage_a(k: MeshKit) -> void:
	# 벙커 중심: x = -0.60, z = 0.20 (오른쪽 +X에 석탄 하역 피트와 경사 승강 호이스트)
	var bx: float = -0.60
	var bz: float = 0.20
	var bw: float = 3.80
	var bd: float = 3.60
	var y_hop_bot: float = 3.90
	var y_hop_mid: float = 5.10
	var y_hop_top: float = 7.30
	var y_house_top: float = 9.40

	var steel_dark := Color("#2e3338")
	var bunker_col := Color("#3d4349")
	var coal_col := Color("#141517")
	var concrete_col := Color("#8d8b84")

	# ----- LOD 2 (<= 260 tris) -----
	if k.lod >= 2:
		k.paint(concrete_col, 0.88, 0.0, 0.45)
		k.box(Vector3(5.80, 0.40, 4.40), Vector3(0.0, 0.20, bz), 0.0)
		_smooth_paint(k, steel_dark, 0.50, 0.65, 0.40)
		for sx: float in [-1.65, 1.65]:
			for sz: float in [-1.55, 1.55]:
				k.box(Vector3(0.32, y_hop_mid, 0.32), Vector3(bx + sx, y_hop_mid * 0.5, bz + sz), 0.0)
		# 석탄 호퍼 본체 + 윗면 석탄 + 상부 기계실 + 호이스트 타워
		k.paint(bunker_col, 0.62, 0.55, 0.48)
		k.box(Vector3(bw, y_hop_top - y_hop_mid, bd), Vector3(bx, (y_hop_mid + y_hop_top) * 0.5, bz), 0.0)
		k.paint(coal_col, 0.96, 0.0, 0.35)
		k.box(Vector3(bw - 0.40, 0.65, bd - 0.40), Vector3(bx, y_hop_top + 0.25, bz), 0.0)
		k.livery(1, 0.48, 0.20, 0.35)
		k.box(Vector3(2.40, 1.85, 2.50), Vector3(bx + 0.40, y_hop_top + 0.95, bz), 0.0)
		_smooth_paint(k, steel_dark, 0.50, 0.65, 0.40)
		_beam(k, Vector3(2.75, 0.30, bz), Vector3(bx + 1.40, y_house_top - 0.40, bz), 0.85, 0.70)
		# 투입 슈트
		_beam(k, Vector3(bx, y_hop_bot + 0.40, bz - 1.20), Vector3(bx, y_hop_bot - 0.65, bz - 2.65), 1.10, 0.55)
		return

	# ----- LOD 1 (~720 tris, <= 20% of LOD 0) -----
	if k.lod == 1:
		k.paint(concrete_col, 0.88, 0.0, 0.48)
		for sx: float in [-1.68, 1.68]:
			for sz: float in [-1.58, 1.58]:
				k.box(Vector3(0.72, 0.55, 0.72), Vector3(bx + sx, 0.275, bz + sz), 0.0)
		k.box(Vector3(2.00, 0.65, 2.80), Vector3(2.45, 0.325, bz), 0.0)
		_smooth_paint(k, steel_dark, 0.48, 0.68, 0.42)
		for sx: float in [-1.68, 1.68]:
			for sz: float in [-1.58, 1.58]:
				k.box(Vector3(0.28, y_hop_mid, 0.28), Vector3(bx + sx, y_hop_mid * 0.5, bz + sz), 0.0)
		# 수평 거더 4변 + 대각 가새
		for sz: float in [-1.58, 1.58]:
			k.box(Vector3(3.50, 0.24, 0.22), Vector3(bx, 2.55, bz + sz), 0.0)
			_beam(k, Vector3(bx - 1.68, 0.55, bz + sz), Vector3(bx + 1.68, y_hop_mid - 0.20, bz + sz), 0.10, 0.10)
		for sx: float in [-1.68, 1.68]:
			k.box(Vector3(0.22, 0.24, 3.30), Vector3(bx + sx, 2.55, bz), 0.0)
		# 호퍼 벙커(하단 깔때기 + 상단 직사각 통)
		k.paint(bunker_col, 0.60, 0.58, 0.48)
		k.loft([
			[Vector3(bx - 0.75, y_hop_bot, bz - 0.80), Vector3(bx + 0.75, y_hop_bot, bz - 0.80), Vector3(bx + 0.75, y_hop_bot, bz + 0.80), Vector3(bx - 0.75, y_hop_bot, bz + 0.80)],
			[Vector3(bx - bw * 0.5, y_hop_mid, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_mid, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_mid, bz + bd * 0.5), Vector3(bx - bw * 0.5, y_hop_mid, bz + bd * 0.5)],
			[Vector3(bx - bw * 0.5, y_hop_top, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_top, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_top, bz + bd * 0.5), Vector3(bx - bw * 0.5, y_hop_top, bz + bd * 0.5)],
		], true, true, true, 0.35)
		k.paint(coal_col, 0.96, 0.0, 0.35)
		k.loft([
			[Vector3(bx - 1.72, y_hop_top - 0.05, bz - 1.62), Vector3(bx + 1.72, y_hop_top - 0.05, bz - 1.62), Vector3(bx + 1.72, y_hop_top - 0.05, bz + 1.62), Vector3(bx - 1.72, y_hop_top - 0.05, bz + 1.62)],
			[Vector3(bx - 0.65, y_hop_top + 0.78, bz - 0.55), Vector3(bx + 0.65, y_hop_top + 0.78, bz - 0.55), Vector3(bx + 0.65, y_hop_top + 0.78, bz + 0.55), Vector3(bx - 0.65, y_hop_top + 0.78, bz + 0.55)],
		], true, true, true, 0.7)
		# 상부 권양 기계실 + 경사 호이스트 트러스 + 앞쪽 슈트
		k.paint(Color("#5b636a"), 0.56, 0.25, 0.42)
		k.box(Vector3(2.35, 1.95, 2.35), Vector3(bx + 0.55, y_hop_top + 0.98, bz), 0.0)
		k.livery(1, 0.42, 0.15, 0.25)
		k.box(Vector3(2.42, 0.28, 2.42), Vector3(bx + 0.55, y_hop_top + 1.55, bz), 0.0)
		_smooth_paint(k, steel_dark, 0.48, 0.68, 0.42)
		for sz: float in [-0.48, 0.48]:
			_beam(k, Vector3(2.55, 0.45, bz + sz), Vector3(bx + 1.45, y_house_top - 0.45, bz + sz), 0.16, 0.20)
		_beam(k, Vector3(bx, y_hop_bot + 0.25, bz - 0.75), Vector3(bx, y_hop_bot - 0.75, bz - 2.65), 1.12, 0.46)
		k.glow(Color("#ffe29a"), 0.85, true)
		k.box(Vector3(0.32, 0.18, 0.14), Vector3(bx, y_hop_mid + 0.15, bz - bd * 0.5 - 0.12), 0.0)
		return

	# ----- LOD 0 -----
	# 1) 콘크리트 기초 주각 4개 + 우측(+X) 지면 석탄 하역 피트와 석탄 더미
	k.paint(concrete_col, 0.88, 0.0, 0.48)
	for sx: float in [-1.68, 1.68]:
		for sz: float in [-1.58, 1.58]:
			k.box(Vector3(0.76, 0.52, 0.76), Vector3(bx + sx, 0.26, bz + sz), 0.0)
			k.iron()
			k.box(Vector3(0.50, 0.08, 0.50), Vector3(bx + sx, 0.56, bz + sz), 0.0)
			k.paint(concrete_col, 0.88, 0.0, 0.48)
	# 하역 피트 콘크리트 벽체(x: 1.45..3.30, z: -1.15..1.55)
	k.box(Vector3(1.90, 0.18, 2.76), Vector3(2.38, 0.09, bz), 0.0)
	for sz: float in [-1.25, 1.25]:
		k.box(Vector3(1.90, 0.72, 0.22), Vector3(2.38, 0.45, bz + sz), 0.0)
	k.box(Vector3(0.22, 0.72, 2.72), Vector3(3.22, 0.45, bz), 0.0)
	# 피트 속 석탄 더미(울퉁불퉁한 검은 덩어리)
	k.paint(coal_col, 0.96, 0.0, 0.30)
	k.loft([
		[Vector3(1.56, 0.18, bz - 1.12), Vector3(3.10, 0.18, bz - 1.12), Vector3(3.10, 0.18, bz + 1.12), Vector3(1.56, 0.18, bz + 1.12)],
		[Vector3(1.95, 0.88, bz - 0.52), Vector3(2.78, 0.88, bz - 0.52), Vector3(2.78, 0.88, bz + 0.52), Vector3(1.95, 0.88, bz + 0.52)],
	], true, true, true, 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8102
	for i: int in range(8):
		k.ball(rng.randf_range(0.16, 0.26), Vector3(rng.randf_range(1.85, 2.85), rng.randf_range(0.68, 0.96), bz + rng.randf_range(-0.65, 0.65)), 5)

	# 2) 강철 H-기둥 4개 + 2단 수평 거더 + 4면 X가새 트러스
	_smooth_paint(k, steel_dark, 0.48, 0.70, 0.42)
	for sx: float in [-1.68, 1.68]:
		for sz: float in [-1.58, 1.58]:
			var px: float = bx + sx
			var pz: float = bz + sz
			k.box(Vector3(0.28, y_hop_mid - 0.56, 0.08), Vector3(px, (0.56 + y_hop_mid) * 0.5, pz - 0.10), 0.0)
			k.box(Vector3(0.28, y_hop_mid - 0.56, 0.08), Vector3(px, (0.56 + y_hop_mid) * 0.5, pz + 0.10), 0.0)
			k.box(Vector3(0.08, y_hop_mid - 0.56, 0.22), Vector3(px, (0.56 + y_hop_mid) * 0.5, pz), 0.0)
	# 수평 링 거더 (중간 y=2.65 + 상단 y=4.95)
	for gy: float in [2.65, y_hop_mid - 0.10]:
		for sz: float in [-1.58, 1.58]:
			k.box(Vector3(3.56, 0.24, 0.22), Vector3(bx, gy, bz + sz), 0.0)
		for sx: float in [-1.68, 1.68]:
			k.box(Vector3(0.22, 0.24, 3.36), Vector3(bx + sx, gy, bz), 0.0)
	# X가새 (앞·뒤·좌·우, 단 앞면 -Z 하부는 기관차 통과/슈트 시야 확보를 위해 상단만 브레이싱)
	for sz: float in [-1.58, 1.58]:
		var y_lo: float = 2.65 if sz < 0.0 else 0.65
		_beam(k, Vector3(bx - 1.64, y_lo, bz + sz), Vector3(bx + 1.64, y_hop_mid - 0.16, bz + sz), 0.09, 0.09)
		_beam(k, Vector3(bx + 1.64, y_lo, bz + sz), Vector3(bx - 1.64, y_hop_mid - 0.16, bz + sz), 0.09, 0.09)
	for sx: float in [-1.68, 1.68]:
		for band: Array in [[0.65, 2.65], [2.65, y_hop_mid - 0.16]]:
			_beam(k, Vector3(bx + sx, float(band[0]), bz - 1.54), Vector3(bx + sx, float(band[1]), bz + 1.54), 0.085, 0.085)
			_beam(k, Vector3(bx + sx, float(band[0]), bz + 1.54), Vector3(bx + sx, float(band[1]), bz - 1.54), 0.085, 0.085)

	# 3) 리벳 보강 강판 석탄 호퍼 벙커 + 수북한 석탄 더미
	k.paint(bunker_col, 0.60, 0.58, 0.50)
	k.loft([
		[Vector3(bx - 0.72, y_hop_bot, bz - 0.75), Vector3(bx + 0.72, y_hop_bot, bz - 0.75), Vector3(bx + 0.72, y_hop_bot, bz + 0.75), Vector3(bx - 0.72, y_hop_bot, bz + 0.75)],
		[Vector3(bx - bw * 0.5, y_hop_mid, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_mid, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_mid, bz + bd * 0.5), Vector3(bx - bw * 0.5, y_hop_mid, bz + bd * 0.5)],
		[Vector3(bx - bw * 0.5, y_hop_top, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_top, bz - bd * 0.5), Vector3(bx + bw * 0.5, y_hop_top, bz + bd * 0.5), Vector3(bx - bw * 0.5, y_hop_top, bz + bd * 0.5)],
	], true, true, true, 0.32)
	# 벙커 외벽 세로·가로 보강 리브 + 회사 색 띠
	_smooth_paint(k, steel_dark, 0.48, 0.68, 0.40)
	for rx: float in [-1.50, -0.50, 0.50, 1.50]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.11, y_hop_top - y_hop_mid + 0.08, 0.14), Vector3(bx + rx, (y_hop_mid + y_hop_top) * 0.5, bz + sz * (bd * 0.5 + 0.04)), 0.0)
	for rz: float in [-1.20, 0.0, 1.20]:
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, y_hop_top - y_hop_mid + 0.08, 0.11), Vector3(bx + sx * (bw * 0.5 + 0.04), (y_hop_mid + y_hop_top) * 0.5, bz + rz), 0.0)
	k.livery(1, 0.44, 0.18, 0.30)
	k.box(Vector3(bw + 0.12, 0.26, bd + 0.12), Vector3(bx, y_hop_top - 0.24, bz), 0.0)

	# 벙커 위 수북하게 쌓인 석탄 더미
	k.paint(coal_col, 0.96, 0.0, 0.30)
	k.loft([
		[Vector3(bx - 1.75, y_hop_top - 0.06, bz - 1.65), Vector3(bx + 1.75, y_hop_top - 0.06, bz - 1.65), Vector3(bx + 1.75, y_hop_top - 0.06, bz + 1.65), Vector3(bx - 1.75, y_hop_top - 0.06, bz + 1.65)],
		[Vector3(bx - 0.90, y_hop_top + 0.65, bz - 0.80), Vector3(bx + 0.90, y_hop_top + 0.65, bz - 0.80), Vector3(bx + 0.90, y_hop_top + 0.65, bz + 0.80), Vector3(bx - 0.90, y_hop_top + 0.65, bz + 0.80)],
	], true, true, true, 0.7)
	for i: int in range(10):
		k.ball(rng.randf_range(0.18, 0.30), Vector3(bx + rng.randf_range(-1.15, 0.80), y_hop_top + rng.randf_range(0.42, 0.86), bz + rng.randf_range(-0.95, 0.95)), 5)

	# 4) 상부 골판 강철 권양기실(Winch House) + 박공 지붕 + 측면 채광창
	var hx: float = bx + 0.72
	k.paint(Color("#5d656c"), 0.55, 0.25, 0.42)
	k.box(Vector3(2.25, 1.85, 2.30), Vector3(hx, y_hop_top + 0.925, bz), 0.0)
	k.paint(Color("#3a4046"), 0.58, 0.35, 0.40)
	k.at(Vector3(hx, 0, bz), Vector3(0, PI * 0.5, 0))
	k.extrude([
		Vector2(-1.32, y_hop_top + 1.82), Vector2(1.32, y_hop_top + 1.82),
		Vector2(0.0, y_house_top + 0.18),
	], -1.28, 1.28, 0.3)
	k.home()
	# 권양기실 앞면(-Z) 작은 창(야간 점등)
	k.lit_glass()
	k.box(Vector3(0.86, 0.56, 0.06), Vector3(hx, y_hop_top + 1.15, bz - 1.16), 0.0)
	k.iron()
	k.box(Vector3(0.96, 0.06, 0.10), Vector3(hx, y_hop_top + 0.86, bz - 1.18), 0.0)

	# 5) 경사 스킵 호이스트(석탄 버킷 엘리베이터) 프레임 + 도르래 + 석탄 버킷
	_smooth_paint(k, steel_dark, 0.48, 0.70, 0.42)
	var h_bot := Vector3(2.45, 0.42, bz)
	var h_top := Vector3(hx + 0.90, y_hop_top + 1.55, bz)
	for sz: float in [-0.48, 0.48]:
		_beam(k, h_bot + Vector3(0, 0, sz), h_top + Vector3(0, 0, sz), 0.13, 0.16)
		_beam(k, h_bot + Vector3(-0.34, 0.25, sz), h_top + Vector3(-0.34, 0.25, sz), 0.09, 0.10)
	for i: int in range(6):
		var t: float = float(i) / 5.0
		var p: Vector3 = h_bot.lerp(h_top, t)
		_beam(k, p + Vector3(0, 0, -0.48), p + Vector3(0, 0, 0.48), 0.08, 0.08)
	# 중간에 올라가는 석탄 버킷(Skip Car)
	var b_pos: Vector3 = h_bot.lerp(h_top, 0.46) + Vector3(0.18, 0.18, 0)
	k.paint(Color("#4c3c34"), 0.65, 0.48, 0.52)
	k.box(Vector3(0.76, 0.74, 0.80), b_pos, 0.0)
	k.paint(coal_col, 0.96, 0.0, 0.30)
	k.ball(0.32, b_pos + Vector3(0, 0.34, 0), 6, Vector3(1.0, 0.65, 1.0))
	# 상부 권양 도르래 + 와이어 로프
	k.steel()
	k.cyl(0.28, 0.12, h_top + Vector3(0.16, 0.18, 0), "z", 10)
	_rod(k, b_pos + Vector3(0, 0.36, 0), h_top + Vector3(0.16, 0.18, 0), 0.022, 5)

	# 6) 앞면(-Z) 경사 석탄 투입 슈트 + 균형추·체인·조작 발판 캣워크 + 안전 난간 + 사다리
	var ch_top := Vector3(bx, y_hop_bot + 0.18, bz - 0.68)
	var ch_tip := Vector3(bx, y_hop_bot - 0.88, bz - 2.68)
	k.iron()
	# 슈트 바닥판 + 양쪽 측판 (U자 단면)
	_beam(k, ch_top, ch_tip, 1.06, 0.10)
	for sx: float in [-0.52, 0.52]:
		_beam(k, ch_top + Vector3(sx, 0.22, 0), ch_tip + Vector3(sx, 0.22, 0), 0.08, 0.44)
	# 슈트 내부 석탄 흐름
	k.paint(coal_col, 0.96, 0.0, 0.30)
	_beam(k, ch_top + Vector3(0, 0.12, 0), ch_tip + Vector3(0, 0.08, 0.20), 0.84, 0.16)
	# 슈트 개폐 체인·도르래·균형추 2개
	k.steel()
	for sx: float in [-0.56, 0.56]:
		var shv := Vector3(bx + sx, y_hop_mid + 0.55, bz - bd * 0.5 - 0.18)
		k.cyl(0.14, 0.07, shv, "x", 8)
		_rod(k, ch_tip + Vector3(sx, 0.36, 0.18), shv, 0.018, 5)
		_rod(k, shv, Vector3(bx + sx, 2.35, bz - bd * 0.5 - 0.18), 0.016, 5)
		k.iron()
		k.cyl(0.14, 0.46, Vector3(bx + sx, 2.12, bz - bd * 0.5 - 0.18), "y", 8)
		k.steel()

	# 상부 점검 캣워크(앞·좌측 둘레) + 난간 + 좌측(-X) 안전 케이지 사다리
	var cw_y: float = y_hop_mid - 0.04
	k.iron()
	k.box(Vector3(bw + 1.25, 0.10, 0.72), Vector3(bx - 0.28, cw_y, bz - bd * 0.5 - 0.40), 0.0)
	k.box(Vector3(0.72, 0.10, bd + 0.72), Vector3(bx - bw * 0.5 - 0.40, cw_y, bz - 0.04), 0.0)
	# 캣워크 난간
	var rail_y: float = cw_y + 0.95
	var front_rz: float = bz - bd * 0.5 - 0.72
	var left_rx: float = bx - bw * 0.5 - 0.72
	_rod(k, Vector3(left_rx, rail_y, front_rz), Vector3(bx + bw * 0.5 + 0.32, rail_y, front_rz), 0.022, 6)
	_rod(k, Vector3(left_rx, rail_y, front_rz), Vector3(left_rx, rail_y, bz + bd * 0.5 + 0.30), 0.022, 6)
	for rx: float in [left_rx, bx - 1.20, bx + 0.20, bx + 1.60, bx + bw * 0.5 + 0.32]:
		k.cyl(0.020, 0.95, Vector3(rx, cw_y + 0.475, front_rz), "y", 6)
	for rz: float in [bz - 0.90, bz + 0.40, bz + bd * 0.5 + 0.30]:
		k.cyl(0.020, 0.95, Vector3(left_rx, cw_y + 0.475, rz), "y", 6)
	# 좌측(-X) 등반 사다리 + 산업용 원형 안전 등반 케이지(후프 6개 + 세로대 3줄)
	var lad_x: float = bx - bw * 0.5 - 0.52
	var lad_z: float = bz + 1.05
	for sz: float in [-0.20, 0.20]:
		k.cyl(0.022, cw_y + 0.85, Vector3(lad_x, (cw_y + 0.85) * 0.5, lad_z + sz), "y", 6)
	for ri: int in range(13):
		_rod(k, Vector3(lad_x, 0.40 + float(ri) * 0.38, lad_z - 0.20), Vector3(lad_x, 0.40 + float(ri) * 0.38, lad_z + 0.20), 0.014, 5)
	# 안전 케이지 후프 5단 (y = 2.2 .. 5.0)
	var cage_cx: float = lad_x - 0.26
	for hi: int in range(5):
		var hy: float = 2.20 + float(hi) * 0.72
		for si: int in range(6):
			var a0: float = PI * 0.5 + PI * float(si) / 6.0
			var a1: float = PI * 0.5 + PI * float(si + 1) / 6.0
			_rod(k, Vector3(cage_cx + cos(a0) * 0.36, hy, lad_z + sin(a0) * 0.36), Vector3(cage_cx + cos(a1) * 0.36, hy, lad_z + sin(a1) * 0.36), 0.014, 5)
	for va: float in [PI * 0.75, PI, PI * 1.25]:
		k.cyl(0.014, 3.00, Vector3(cage_cx + cos(va) * 0.36, 3.65, lad_z + sin(va) * 0.36), "y", 5)

	# 권양기실 지붕 용마루 갓·배기관·후면 창 + 기둥 접합 거셋 보강판
	_smooth_paint(k, steel_dark, 0.48, 0.68, 0.40)
	k.box(Vector3(2.60, 0.12, 0.16), Vector3(hx, y_house_top + 0.20, bz), 0.0)
	k.cyl(0.09, 0.65, Vector3(hx - 0.70, y_house_top + 0.22, bz + 0.55), "y", 8)
	k.cone(0.14, 0.04, 0.10, Vector3(hx - 0.70, y_house_top + 0.58, bz + 0.55), "y", 8)
	k.lit_glass()
	k.box(Vector3(0.86, 0.56, 0.06), Vector3(hx, y_hop_top + 1.15, bz + 1.16), 0.0)
	# H-기둥 접합 거셋 브래킷 + 리벳 볼트 줄
	_smooth_paint(k, steel_dark, 0.48, 0.68, 0.40)
	for sx: float in [-1.68, 1.68]:
		for sz: float in [-1.58, 1.58]:
			k.box(Vector3(0.42, 0.42, 0.42), Vector3(bx + sx, 2.65, bz + sz), 0.0)
			k.box(Vector3(0.46, 0.46, 0.46), Vector3(bx + sx, y_hop_mid - 0.12, bz + sz), 0.0)
	# 7) 야간 작업 투광등 3구 (슈트 위 + 하역 피트 위 + 지붕 끝 경고등)
	_wall_lamp(k, Vector3(bx, y_hop_mid + 0.35, bz - bd * 0.5), Vector3(0, 0, -1))
	_wall_lamp(k, Vector3(bx + bw * 0.5, y_hop_mid + 0.20, bz), Vector3(1, 0, 0))
	k.glow(Color("#ff4a3a"), 0.85, true)
	k.ball(0.09, Vector3(hx + 1.18, y_house_top + 0.28, bz), 7)


# ==============================================================================
# 항구 공용 도우미 : 20ft ISO 컨테이너(6.06 x 2.59 x 2.44m) · 나무 팔레트 · 드럼통 · 상자
# ==============================================================================

# 20피트 표준 해상 컨테이너 1개 (길이 X=6.06, 높이 Y=2.59, 폭 Z=2.44, 원점: 바닥 가운데)
static func _iso_container(k: MeshKit, pos: Vector3, yaw: float, col: Color, use_livery: bool, detailed: bool = true) -> void:
	var cl: float = 6.06
	var ch: float = 2.59
	var cw: float = 2.44
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)

	# 골판 강판 본체(metal >= 0.12 & rough >= 0.45 -> 셰이더에서 세로 골판과 녹 표현)
	if use_livery:
		k.livery(1, 0.48, 0.18, 0.38)
	else:
		k.paint(col, 0.52, 0.22, 0.44)
	k.box(Vector3(cl - 0.12, ch - 0.14, cw - 0.10), Vector3(0, ch * 0.5, 0), 0.0)

	if k.lod == 0 and detailed:
		# 외곽 구조 강철 상·하 레일 및 네 모서리 코너 포스트(깊이감 있는 오목 패널 형성)
		var frame_c: Color = col.darkened(0.18)
		if use_livery:
			k.livery(1, 0.42, 0.30, 0.34, 0.85)
		else:
			k.paint(frame_c, 0.46, 0.32, 0.40)
		for sz: float in [-cw * 0.5 + 0.07, cw * 0.5 - 0.07]:
			k.box(Vector3(cl, 0.14, 0.14), Vector3(0, 0.07, sz), 0.0)
			k.box(Vector3(cl, 0.14, 0.14), Vector3(0, ch - 0.07, sz), 0.0)
		for sx: float in [-cl * 0.5 + 0.09, cl * 0.5 - 0.09]:
			for sz: float in [-cw * 0.5 + 0.09, cw * 0.5 - 0.09]:
				k.box(Vector3(0.18, ch, 0.18), Vector3(sx, ch * 0.5, sz), 0.0)
		# 모서리 트위스트록 주강 블록(Corner Castings) 8개
		k.iron()
		for sx: float in [-cl * 0.5 + 0.09, cl * 0.5 - 0.09]:
			for sy: float in [0.09, ch - 0.09]:
				for sz: float in [-cw * 0.5 + 0.09, cw * 0.5 - 0.09]:
					k.box(Vector3(0.20, 0.20, 0.20), Vector3(sx, sy, sz), 0.0)
		# 앞쪽 끝(-X) 양문형 화물문 이음선 + 잠금 봉 4줄(도형 식별 띠 포함)
		k.steel()
		for dz: float in [-0.72, -0.26, 0.26, 0.72]:
			k.box(Vector3(0.04, ch - 0.36, 0.04), Vector3(-cl * 0.5 - 0.01, ch * 0.5, dz), 0.0)
		# 옆면 도형 식별 마크(글자 없이 기하 띠)
		_smooth_paint(k, Color("#ece7da"), 0.46, 0.0, 0.20)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(1.15, 0.26, 0.03), Vector3(-1.40, ch - 0.62, sz * (cw * 0.5 - 0.035)), 0.0)
			k.box(Vector3(0.42, 0.42, 0.03), Vector3(1.85, ch - 0.68, sz * (cw * 0.5 - 0.035)), 0.0)
	elif k.lod == 0:
		# 밀집 12개 더미용 경량 디테일(상·하 레일 + 문 잠금봉 2줄 + 식별 도형)
		k.iron()
		for sx: float in [-cl * 0.5 + 0.08, cl * 0.5 - 0.08]:
			k.box(Vector3(0.16, ch, cw), Vector3(sx, ch * 0.5, 0), 0.0)
		k.steel()
		for dz: float in [-0.42, 0.42]:
			k.box(Vector3(0.04, ch - 0.36, 0.04), Vector3(-cl * 0.5 - 0.01, ch * 0.5, dz), 0.0)
		_smooth_paint(k, Color("#ece7da"), 0.46, 0.0, 0.22)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(1.05, 0.24, 0.03), Vector3(-1.35, ch - 0.62, sz * (cw * 0.5 - 0.035)), 0.0)

	k.xf = keep


# 나무 팔레트 (1.20 x 0.14 x 1.20m)
static func _pallet(k: MeshKit, pos: Vector3, yaw: float = 0.0, w: float = 1.20, d: float = 1.20) -> void:
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)
	k.wood(Color("#a88657"))
	if k.lod > 0:
		k.box(Vector3(w, 0.14, d), Vector3(0, 0.07, 0), 0.0)
	else:
		# 하부 각목 3개 + 상판 널빤지 5개
		for sx: float in [-w * 0.42, 0.0, w * 0.42]:
			k.box(Vector3(0.10, 0.10, d), Vector3(sx, 0.05, 0), 0.0)
		for i: int in range(5):
			var pz: float = lerpf(-d * 0.42, d * 0.42, float(i) / 4.0)
			k.box(Vector3(w, 0.032, d * 0.14), Vector3(0, 0.116, pz), 0.0)
	k.xf = keep


# ==============================================================================
# 12. container_stack_a : 항구 컨테이너 6개 더미 (3 + 2 + 1 단, 약 6.4 x 7.8 x 7.9 m)
#     삼각형 목표: LOD 0 1,200~2,400 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _container_stack_a(k: MeshKit) -> void:
	var ch: float = 2.59
	var gap_z: float = 2.66
	var items: Array = [
		[Vector3(-0.08, 0.0, -gap_z),  0.02, Color("#2c5f8a"), false],
		[Vector3(0.06,  0.0,  0.0),   -0.01, Color("#b0422e"), true],
		[Vector3(-0.04, 0.0,  gap_z),  0.03, Color("#3a6d4c"), false],
		[Vector3(0.04,  ch,  -gap_z), -0.02, Color("#c9942c"), false],
		[Vector3(-0.05, ch,   0.0),    0.01, Color("#6e757c"), false],
		[Vector3(0.02,  ch * 2.0, -gap_z), 0.01, Color("#a34730"), false],
	]
	if k.lod >= 2:
		# LOD 2 (72 tris): 컨테이너 6개 단순 박스
		for it: Array in items:
			_iso_container(k, it[0], float(it[1]), it[2], bool(it[3]), false)
		return
	if k.lod == 1:
		# LOD 1 (144 tris): 컨테이너 본체 + 모서리 띠
		for it: Array in items:
			_iso_container(k, it[0], float(it[1]), it[2], bool(it[3]), false)
			k.iron()
			k.box(Vector3(6.10, 0.12, 2.48), Vector3((it[0] as Vector3).x, (it[0] as Vector3).y + ch - 0.06, (it[0] as Vector3).z), 0.0)
		return
	# LOD 0 (~1,730 tris): 6개 모두 풀 디테일
	for it: Array in items:
		_iso_container(k, it[0], float(it[1]), it[2], bool(it[3]), true)


# ==============================================================================
# 13. container_stack_b : 항구 컨테이너 12개 더미 (2열 x 3+2+1단, 약 12.8 x 7.8 x 8.0 m)
#     삼각형 목표: LOD 0 1,200~2,450 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _container_stack_b(k: MeshKit) -> void:
	var ch: float = 2.59
	var gap_x: float = 6.36
	var gap_z: float = 2.66
	var items: Array = [
		# 좌측 열 (6개: 3 + 2 + 1)
		[Vector3(-gap_x * 0.5, 0.0, -gap_z),       0.01, Color("#2c5f8a"), false],
		[Vector3(-gap_x * 0.5, 0.0,  0.0),        -0.02, Color("#b0422e"), true],
		[Vector3(-gap_x * 0.5, 0.0,  gap_z),       0.02, Color("#3a6d4c"), false],
		[Vector3(-gap_x * 0.5, ch,  -gap_z),      -0.01, Color("#c9942c"), false],
		[Vector3(-gap_x * 0.5, ch,   0.0),         0.01, Color("#6e757c"), false],
		[Vector3(-gap_x * 0.5, ch * 2.0, -gap_z),  0.02, Color("#9e422e"), false],
		# 우측 열 (6개: 3 + 2 + 1, 계단 방향을 살짝 어긋나게)
		[Vector3(gap_x * 0.5, 0.0, -gap_z),       -0.02, Color("#4c6473"), false],
		[Vector3(gap_x * 0.5, 0.0,  0.0),          0.01, Color("#c9942c"), false],
		[Vector3(gap_x * 0.5, 0.0,  gap_z),       -0.01, Color("#8a4636"), false],
		[Vector3(gap_x * 0.5, ch,   0.0),          0.02, Color("#2c5f8a"), false],
		[Vector3(gap_x * 0.5, ch,   gap_z),       -0.01, Color("#b0422e"), true],
		[Vector3(gap_x * 0.5, ch * 2.0, gap_z),    0.01, Color("#3a6d4c"), false],
	]
	if k.lod >= 2:
		# LOD 2 (<= 120 tris): 층별 통합 덩어리 5개(60 tris)
		k.paint(Color("#2c5f8a"), 0.52, 0.22, 0.44)
		k.box(Vector3(12.5, ch, 2.50), Vector3(0, ch * 0.5, -gap_z), 0.0)
		k.livery(1, 0.48, 0.18, 0.38)
		k.box(Vector3(12.5, ch, 2.50), Vector3(0, ch * 0.5, 0.0), 0.0)
		k.paint(Color("#3a6d4c"), 0.52, 0.22, 0.44)
		k.box(Vector3(12.5, ch, 2.50), Vector3(0, ch * 0.5, gap_z), 0.0)
		k.paint(Color("#c9942c"), 0.52, 0.22, 0.44)
		k.box(Vector3(6.1, ch, 5.2), Vector3(-gap_x * 0.5, ch * 1.5, -gap_z * 0.5), 0.0)
		k.paint(Color("#2c5f8a"), 0.52, 0.22, 0.44)
		k.box(Vector3(6.1, ch, 5.2), Vector3(gap_x * 0.5, ch * 1.5, gap_z * 0.5), 0.0)
		k.paint(Color("#9e422e"), 0.52, 0.22, 0.44)
		k.box(Vector3(6.1, ch, 2.46), Vector3(-gap_x * 0.5, ch * 2.5, -gap_z), 0.0)
		k.paint(Color("#3a6d4c"), 0.52, 0.22, 0.44)
		k.box(Vector3(6.1, ch, 2.46), Vector3(gap_x * 0.5, ch * 2.5, gap_z), 0.0)
		return
	if k.lod == 1:
		# LOD 1 (144 tris)
		for it: Array in items:
			_iso_container(k, it[0], float(it[1]), it[2], bool(it[3]), false)
		return
	# LOD 0 (~1,720 tris): 바깥 노출이 큰 4개는 풀 디테일, 나머지는 경량 디테일로 예산 내 최고 밀도
	for idx: int in range(items.size()):
		var it: Array = items[idx]
		var hi: bool = (idx == 0 or idx == 5 or idx == 8 or idx == 11)
		_iso_container(k, it[0], float(it[1]), it[2], bool(it[3]), hi)


# ==============================================================================
# 14. barrel_stack_a : 항구 드럼통 더미 (팔레트 + 세운 200L 드럼 9개 + 눕힌 드럼 2개)
#     삼각형 목표: LOD 0 1,200~2,300 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _oil_drum(k: MeshKit, pos: Vector3, col: Color, use_livery: bool, horiz: bool = false, yaw: float = 0.0) -> void:
	var r: float = 0.295
	var h: float = 0.88
	var keep: Transform3D = k.xf
	var b := Basis.from_euler(Vector3(0, yaw, 0))
	if horiz:
		b = b * Basis.from_euler(Vector3(0, 0, PI * 0.5))
	k.xf = keep * Transform3D(b, pos)

	if use_livery:
		k.livery(1, 0.42, 0.35, 0.36)
	else:
		_smooth_paint(k, col, 0.44, 0.42, 0.38)
	if k.lod >= 2:
		k.cyl(r, h, Vector3.ZERO, "y", 6)
	elif k.lod == 1:
		k.cyl(r, h, Vector3.ZERO, "y", 8)
	else:
		# 리브(굴림 테두리) 2줄과 상단 마개가 살아 있는 200L 강철 드럼 (예산 최적화 8각 8단)
		var hh: float = h * 0.5
		k.lathe([
			[-hh, r * 0.98], [-0.15, r], [-0.12, r * 1.05], [-0.09, r],
			[0.09, r], [0.12, r * 1.05], [0.15, r], [hh, r * 0.98],
		], Vector3.ZERO, "y", 8, 0.45)
		k.steel()
		k.cyl(0.036, 0.025, Vector3(0.11, hh + 0.01, 0.06), "y", 5)
	k.xf = keep


static func _barrel_stack_a(k: MeshKit) -> void:
	if k.lod >= 2:
		# LOD 2 (<= 110 tris)
		k.wood(Color("#a88657"))
		k.box(Vector3(2.40, 0.14, 1.40), Vector3(0, 0.07, 0.15), 0.0)
		_oil_drum(k, Vector3(-0.62, 0.58, 0.15), Color("#2d587a"), false)
		_oil_drum(k, Vector3(0.0, 0.58, 0.15), Color("#a83e2c"), true)
		_oil_drum(k, Vector3(0.62, 0.58, 0.15), Color("#3c6642"), false)
		_oil_drum(k, Vector3(-0.32, 1.48, 0.15), Color("#cf9a28"), false)
		return

	if k.lod == 1:
		# LOD 1 (~280 tris)
		_pallet(k, Vector3(-0.64, 0.0, 0.22), 0.02)
		_pallet(k, Vector3(0.64, 0.0, 0.18), -0.03)
		for dp: Array in [
			[Vector3(-0.92, 0.58, -0.08), Color("#2d587a"), false],
			[Vector3(-0.32, 0.58, -0.08), Color("#a83e2c"), true],
			[Vector3(-0.92, 0.58, 0.52), Color("#3c6642"), false],
			[Vector3(-0.32, 0.58, 0.52), Color("#cf9a28"), false],
			[Vector3(0.36, 0.58, -0.10), Color("#4c5660"), false],
			[Vector3(0.94, 0.58, 0.46), Color("#2d587a"), false],
			[Vector3(-0.62, 1.50, 0.22), Color("#a83e2c"), true],
		]:
			_oil_drum(k, dp[0], dp[1], bool(dp[2]), false)
		_oil_drum(k, Vector3(0.30, 0.32, -0.82), Color("#cf9a28"), false, true, 0.15)
		return

	# ----- LOD 0 (~2,050 tris) -----
	# 하단 나무 팔레트 2개 + 상단 중간 팔레트 1개
	_pallet(k, Vector3(-0.64, 0.0, 0.22), 0.03)
	_pallet(k, Vector3(0.64, 0.0, 0.18), -0.04)
	_pallet(k, Vector3(-0.62, 1.02, 0.22), -0.02, 1.12, 1.12)

	# 1층 세운 드럼 7개 (좌측 팔레트 4개 + 우측 팔레트 3개)
	_oil_drum(k, Vector3(-0.94, 0.58, -0.08), Color("#2c587a"), false)
	_oil_drum(k, Vector3(-0.33, 0.58, -0.06), Color("#a83e2c"), true)
	_oil_drum(k, Vector3(-0.92, 0.58, 0.52), Color("#3a6642"), false)
	_oil_drum(k, Vector3(-0.31, 0.58, 0.54), Color("#cf9a28"), false)

	_oil_drum(k, Vector3(0.36, 0.58, -0.10), Color("#4c5660"), false)
	_oil_drum(k, Vector3(0.96, 0.58, -0.06), Color("#2c587a"), false)
	_oil_drum(k, Vector3(0.64, 0.58, 0.48), Color("#a83e2c"), false)

	# 2층 세운 드럼 2개
	_oil_drum(k, Vector3(-0.88, 1.60, 0.18), Color("#cf9a28"), false)
	_oil_drum(k, Vector3(-0.28, 1.60, 0.28), Color("#a83e2c"), true)

	# 앞쪽(-Z) 나무 고임목 위에 옆으로 눕혀 둔 드럼 2개
	k.wood(Color("#735334"))
	for cz: float in [-0.98, -0.64]:
		k.box(Vector3(1.60, 0.09, 0.08), Vector3(0.18, 0.045, cz), 0.0)
	_oil_drum(k, Vector3(-0.24, 0.34, -0.81), Color("#3a6642"), false, true, 0.08)
	_oil_drum(k, Vector3(0.78, 0.34, -0.80), Color("#2c587a"), false, true, -0.10)


# ==============================================================================
# 15. crate_stack_a : 항구 나무 화물 상자 더미 (팔레트 + 대각 보강 나무 상자 6개 + 방수포 짐)
#     삼각형 목표: LOD 0 900~2,000 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _wood_crate(k: MeshKit, pos: Vector3, size: Vector3, yaw: float, tone: Color, with_bracing: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pos)
	k.wood(tone)
	k.box(size, Vector3.ZERO, 0.0)
	if with_bracing and k.lod == 0:
		var bt: float = 0.045
		var bw: float = 0.085
		k.wood(tone.darkened(0.14))
		# 4면 둘레 각재 테두리 + 앞/뒤 대각 가새
		for sz: float in [-1.0, 1.0]:
			var fz: float = sz * (size.z * 0.5 + bt * 0.35)
			k.box(Vector3(size.x + 0.02, bw, bt), Vector3(0, size.y * 0.5 - bw * 0.5, fz), 0.0)
			k.box(Vector3(size.x + 0.02, bw, bt), Vector3(0, -size.y * 0.5 + bw * 0.5, fz), 0.0)
			k.box(Vector3(bw, size.y, bt), Vector3(-size.x * 0.5 + bw * 0.5, 0, fz), 0.0)
			k.box(Vector3(bw, size.y, bt), Vector3(size.x * 0.5 - bw * 0.5, 0, fz), 0.0)
			_beam(k, Vector3(-size.x * 0.44, -size.y * 0.42, fz), Vector3(size.x * 0.44, size.y * 0.42, fz), bw * 0.78, bt)
		for sx: float in [-1.0, 1.0]:
			var fx: float = sx * (size.x * 0.5 + bt * 0.35)
			k.box(Vector3(bt, bw, size.z + 0.02), Vector3(fx, size.y * 0.5 - bw * 0.5, 0), 0.0)
			k.box(Vector3(bt, bw, size.z + 0.02), Vector3(fx, -size.y * 0.5 + bw * 0.5, 0), 0.0)
			k.box(Vector3(bt, size.y, bw), Vector3(fx, 0, -size.z * 0.5 + bw * 0.5), 0.0)
			k.box(Vector3(bt, size.y, bw), Vector3(fx, 0, size.z * 0.5 - bw * 0.5), 0.0)
		# 철제 묶음 밴드 2줄
		k.iron()
		for sx: float in [-size.x * 0.28, size.x * 0.28]:
			k.box(Vector3(0.028, size.y + 0.04, size.z + 0.06), Vector3(sx, 0, 0), 0.0)
	k.xf = keep


static func _crate_stack_a(k: MeshKit) -> void:
	if k.lod >= 2:
		# LOD 2 (60 tris)
		k.wood(Color("#a88352"))
		k.box(Vector3(2.60, 0.14, 2.00), Vector3(0, 0.07, 0), 0.0)
		k.wood(Color("#b68f5c"))
		k.box(Vector3(1.28, 1.06, 1.08), Vector3(-0.56, 0.67, 0.18), 0.0)
		k.wood(Color("#9e7a4c"))
		k.box(Vector3(1.06, 0.94, 1.24), Vector3(0.68, 0.61, -0.10), 0.0)
		k.wood(Color("#be9864"))
		k.box(Vector3(0.92, 0.78, 0.86), Vector3(-0.42, 1.59, 0.15), 0.0)
		_smooth_paint(k, Color("#495e4c"), 0.52, 0.0, 0.22)
		k.box(Vector3(0.84, 0.54, 0.90), Vector3(0.62, 1.35, -0.12), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~140 tris)
		_pallet(k, Vector3(-0.62, 0.0, 0.20), 0.03, 1.34, 1.24)
		_pallet(k, Vector3(0.68, 0.0, -0.12), -0.04, 1.24, 1.36)
		_wood_crate(k, Vector3(-0.60, 0.68, 0.22), Vector3(1.24, 1.08, 1.06), 0.04, Color("#b58f5a"), false)
		_wood_crate(k, Vector3(0.68, 0.61, -0.10), Vector3(1.04, 0.94, 1.18), -0.05, Color("#9c784a"), false)
		_wood_crate(k, Vector3(-0.78, 0.44, -0.68), Vector3(0.76, 0.62, 0.62), 0.14, Color("#aa8454"), false)
		_wood_crate(k, Vector3(-0.44, 1.60, 0.18), Vector3(0.90, 0.76, 0.84), -0.12, Color("#c09a64"), false)
		_smooth_paint(k, Color("#485d4b"), 0.52, 0.0, 0.24)
		k.box(Vector3(0.86, 0.52, 0.92), Vector3(0.64, 1.34, -0.10), 0.0)
		return

	# ----- LOD 0 (~1,380 tris) -----
	_pallet(k, Vector3(-0.62, 0.0, 0.20), 0.03, 1.34, 1.24)
	_pallet(k, Vector3(0.68, 0.0, -0.12), -0.04, 1.24, 1.36)
	# 대각 가새 대형 목재 상자 4개 + 앞쪽 소형 상자 1개
	_wood_crate(k, Vector3(-0.60, 0.68, 0.22), Vector3(1.24, 1.08, 1.06), 0.04, Color("#b58f5a"), true)
	_wood_crate(k, Vector3(0.68, 0.61, -0.10), Vector3(1.04, 0.94, 1.18), -0.05, Color("#9c784a"), true)
	_wood_crate(k, Vector3(-0.78, 0.44, -0.68), Vector3(0.76, 0.62, 0.62), 0.14, Color("#aa8454"), true)
	_wood_crate(k, Vector3(-0.44, 1.60, 0.18), Vector3(0.90, 0.76, 0.84), -0.12, Color("#c09a64"), true)
	_wood_crate(k, Vector3(0.56, 0.34, 0.78), Vector3(0.68, 0.54, 0.54), -0.22, Color("#947044"), true)

	# 우측 상자 위 방수 천막(타포린)으로 덮어 끈으로 묶은 화물 뭉치
	var tp := Vector3(0.66, 1.08, -0.10)
	_smooth_paint(k, Color("#445b48"), 0.52, 0.0, 0.22)
	k.loft([
		[tp + Vector3(-0.46, 0.0, -0.48), tp + Vector3(0.46, 0.0, -0.48), tp + Vector3(0.46, 0.0, 0.48), tp + Vector3(-0.46, 0.0, 0.48)],
		[tp + Vector3(-0.42, 0.42, -0.44), tp + Vector3(0.42, 0.42, -0.44), tp + Vector3(0.42, 0.42, 0.44), tp + Vector3(-0.42, 0.42, 0.44)],
		[tp + Vector3(-0.28, 0.54, -0.32), tp + Vector3(0.28, 0.54, -0.32), tp + Vector3(0.28, 0.54, 0.32), tp + Vector3(-0.28, 0.54, 0.32)],
	], true, true, true, 0.7)
	# 로프 결박선 + 화물 표식 도형(글자 없음)
	_smooth_paint(k, Color("#cbb892"), 0.52, 0.0, 0.20)
	for rz: float in [-0.24, 0.24]:
		k.box(Vector3(0.90, 0.032, 0.032), tp + Vector3(0, 0.48, rz), 0.0)
	k.livery(1, 0.44, 0.0, 0.16)
	k.box(Vector3(0.32, 0.22, 0.03), Vector3(-0.60, 0.74, -0.34), 0.0)


# ==============================================================================
# 16. bollard_row_a : 항구 안벽 계선주 열 (길이 8.0 m, -Z 바다 쪽)
#     8.0m 콘크리트 안벽 연석 + 안전 줄무늬 + T형 주철 계선주 4기 + 감긴 굵은 밧줄 + 고무 방충재
#     삼각형 목표: LOD 0 1,100~2,300 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _bollard_row_a(k: MeshKit) -> void:
	var length: float = 8.00
	var curb_d: float = 1.10
	var curb_h: float = 0.24
	var concrete_col := Color("#98958d")
	var safety_yellow := Color("#d9a926")
	var rope_col := Color("#b89d72")

	if k.lod >= 2:
		# LOD 2 (<= 100 tris)
		k.paint(concrete_col, 0.88, 0.0, 0.46)
		k.box(Vector3(length, curb_h, curb_d), Vector3(0, curb_h * 0.5, 0), 0.0)
		k.iron()
		for bx: float in [-3.0, -1.0, 1.0, 3.0]:
			k.cyl(0.24, 0.56, Vector3(bx, curb_h + 0.28, 0.05), "y", 6)
		return

	if k.lod == 1:
		# LOD 1 (~240 tris)
		k.paint(concrete_col, 0.88, 0.0, 0.48)
		k.box(Vector3(length, curb_h, curb_d), Vector3(0, curb_h * 0.5, 0), 0.0)
		_smooth_paint(k, safety_yellow, 0.52, 0.0, 0.30)
		k.box(Vector3(length, 0.05, 0.22), Vector3(0, curb_h + 0.01, -curb_d * 0.5 + 0.11), 0.0)
		k.iron()
		for bx: float in [-3.0, -1.0, 1.0, 3.0]:
			k.box(Vector3(0.62, 0.08, 0.52), Vector3(bx, curb_h + 0.04, 0.08), 0.0)
			k.lathe([[0.08, 0.22], [0.44, 0.19], [0.54, 0.30], [0.64, 0.26]], Vector3(bx, curb_h, 0.08), "y", 8, 0.5)
		k.rubber()
		for fx: float in [-2.0, 0.0, 2.0]:
			k.cyl(0.18, 0.55, Vector3(fx, 0.06, -curb_d * 0.5 - 0.14), "x", 6)
		return

	# ----- LOD 0 (~1,680 tris) -----
	# 1) 8.0m 안벽 콘크리트 연석 + 바다쪽(-Z) 노랑/검정 안전 경고 띠
	k.paint(concrete_col, 0.88, 0.0, 0.50)
	k.box(Vector3(length, curb_h, curb_d), Vector3(0, curb_h * 0.5, 0), 0.0)
	# 노랑·검정 안전 경계 띠 (8등분)
	for i: int in range(8):
		var sx: float = -3.50 + float(i) * 1.00
		if i % 2 == 0:
			_smooth_paint(k, safety_yellow, 0.50, 0.0, 0.30)
		else:
			k.iron()
		k.box(Vector3(1.00, 0.04, 0.22), Vector3(sx, curb_h + 0.015, -curb_d * 0.5 + 0.11), 0.0)

	# 2) 주철 항만 계선주(T-Head Marine Bollards) 4기 + 앵커 볼트 + 측면 혼
	for idx: int in range(4):
		var bx: float = -3.0 + float(idx) * 2.0
		var bz: float = 0.08
		k.iron()
		# 볼트 체결 바닥 플랜지
		k.box(Vector3(0.68, 0.08, 0.56), Vector3(bx, curb_h + 0.04, bz), 0.0)
		k.steel()
		for dx: float in [-0.26, 0.26]:
			for dz: float in [-0.20, 0.20]:
				k.cyl(0.024, 0.04, Vector3(bx + dx, curb_h + 0.09, bz + dz), "y", 6)
		# 계선주 본체(Lathe: 밑둥-허리-돌출 버섯 머리)
		_smooth_paint(k, Color("#24292e"), 0.44, 0.65, 0.40)
		k.lathe([
			[0.08, 0.25], [0.16, 0.21], [0.46, 0.19], [0.54, 0.27],
			[0.62, 0.31], [0.68, 0.27], [0.71, 0.10],
		], Vector3(bx, curb_h, bz), "y", 12, 0.45)
		# 좌우 T-혼 돌기
		k.cyl(0.085, 0.68, Vector3(bx, curb_h + 0.56, bz), "x", 8)
		# 2번째·4번째 계선주에 감겨 있는 굵은 밧줄(Mooring Hawser)과 사선 바닥 줄
		if idx == 1 or idx == 3:
			_smooth_paint(k, rope_col, 0.52, 0.0, 0.28)
			for ry: float in [0.18, 0.29, 0.40]:
				_ring_loft(k, Vector3(bx, curb_h + ry, bz), [
					Vector2(0.19, -0.048), Vector2(0.28, -0.048),
					Vector2(0.30, 0.0), Vector2(0.28, 0.048), Vector2(0.19, 0.048),
				], 10, 0.8)
			# 바닥에 늘어져 감긴 여분 밧줄 고리
			var cx: float = bx + (0.48 if idx == 1 else -0.48)
			var cz: float = bz + 0.22
			_ring_loft(k, Vector3(cx, curb_h + 0.045, cz), [
				Vector2(0.16, -0.04), Vector2(0.26, -0.04),
				Vector2(0.28, 0.0), Vector2(0.26, 0.04), Vector2(0.16, 0.04),
			], 10, 0.8)
			_rod(k, Vector3(bx, curb_h + 0.18, bz + 0.20), Vector3(cx, curb_h + 0.06, cz), 0.042, 6)

	# 3) 바다 쪽(-Z) 측면 원통 고무 방충재 3개 + 쇠사슬 고리
	for fx: float in [-2.0, 0.0, 2.0]:
		k.rubber()
		k.cyl(0.16, 0.72, Vector3(fx, 0.08, -curb_d * 0.5 - 0.14), "x", 10)
		k.iron()
		for dx: float in [-0.30, 0.30]:
			k.box(Vector3(0.06, 0.22, 0.16), Vector3(fx + dx, 0.18, -curb_d * 0.5 - 0.04), 0.0)


# ==============================================================================
# 공용 산업·공항 차량 바퀴 도우미 (타이어·오목 림·허브·볼트)
# ==============================================================================
static func _ind_wheel(k: MeshKit, cx: float, cy: float, cz: float, r: float, w: float, side: float, rim_col: Color = Color("#b8bec4"), bolts: int = 6) -> void:
	var s: float = signf(side)
	if k.lod >= 2:
		k.paint(Color("#15161a"), 0.85, 0.0, 0.15)
		k.cyl(r, w, Vector3(cx, cy, cz), "x", 6)
		return
	var seg_n: int = 14 if k.lod == 0 else 8
	var rim_r: float = r * 0.56
	var hw: float = w * 0.5
	k.paint(Color("#141519"), 0.86, 0.0, 0.16)
	if k.lod == 0:
		k.lathe([
			[cx - hw * 0.86, rim_r * 0.96], [cx - hw, lerpf(rim_r, r, 0.55)],
			[cx - hw * 0.72, r], [cx + hw * 0.72, r],
			[cx + hw, lerpf(rim_r, r, 0.55)], [cx + hw * 0.86, rim_r * 0.96],
		], Vector3(0, cy, cz), "x", seg_n, 0.7, false)
	else:
		k.cyl(r, w, Vector3(cx, cy, cz), "x", seg_n)
	# 림 디시 + 허브
	_smooth_paint(k, rim_col, 0.36, 0.65, 0.22)
	var out_x: float = cx + s * (hw * 0.86)
	var in_x: float = cx - s * (hw * 0.70)
	if k.lod == 0:
		var rprof: Array = [
			[in_x, rim_r * 0.96], [out_x, rim_r * 0.96],
			[out_x - s * (w * 0.24), rim_r * 0.70], [out_x - s * (w * 0.16), rim_r * 0.34],
		]
		if s < 0.0:
			rprof.reverse()
		k.lathe(rprof, Vector3(0, cy, cz), "x", seg_n, 0.5, true)
		k.iron()
		k.cyl(rim_r * 0.34, w * 0.22, Vector3(out_x - s * (w * 0.08), cy, cz), "x", 8)
		for bi: int in range(bolts):
			var a: float = TAU * float(bi) / float(bolts)
			k.box(Vector3(w * 0.10, r * 0.06, r * 0.06), Vector3(out_x - s * (w * 0.16), cy + cos(a) * rim_r * 0.52, cz + sin(a) * rim_r * 0.52), 0.0)
	else:
		k.cyl(rim_r * 0.92, w * 1.02, Vector3(cx, cy, cz), "x", seg_n)


# ==============================================================================
# 17. forklift_a : 항구 산업용 카운터밸런스 지게차 (약 1.38 x 2.38 x 3.45 m, 앞 -Z)
#     삼각형 목표: LOD 0 3,000~5,000 / LOD 1 <= 25% / LOD 2 <= 200
# ==============================================================================
static func _forklift_a(k: MeshKit) -> void:
	var yellow := Color("#d89a18")
	var dark := Color("#23272c")
	var glass_tint := Color("#12202b")

	# LOD 2 (<= 180 tris)
	if k.lod >= 2:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 0.52, 0.34, -0.45, 0.34, 0.24, s)
			_ind_wheel(k, s * 0.48, 0.27, 0.96, 0.27, 0.20, s)
		k.livery(1, 0.36, 0.12, 0.22)
		k.box(Vector3(1.18, 0.78, 1.92), Vector3(0, 0.72, 0.32), 0.0)
		_smooth_paint(k, dark, 0.48, 0.55, 0.32)
		k.box(Vector3(1.12, 0.92, 1.18), Vector3(0, 1.56, 0.20), 0.0)
		k.box(Vector3(0.92, 2.25, 0.20), Vector3(0, 1.32, -0.82), 0.0)
		for sx: float in [-0.30, 0.30]:
			k.box(Vector3(0.12, 0.06, 1.15), Vector3(sx, 0.18, -1.44), 0.0)
		return

	# LOD 1 (~650 tris)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 0.52, 0.34, -0.45, 0.34, 0.25, s, Color("#c89a24"))
			_ind_wheel(k, s * 0.48, 0.27, 0.96, 0.27, 0.20, s, Color("#c89a24"))
		# 차체 + 곡면 후방 균형추 + 엔진 후드
		k.livery(1, 0.34, 0.12, 0.22)
		k.box(Vector3(1.18, 0.58, 1.72), Vector3(0, 0.62, 0.24), 0.0)
		_smooth_paint(k, dark, 0.48, 0.55, 0.35)
		k.box(Vector3(1.22, 0.74, 0.54), Vector3(0, 0.72, 1.24), 0.0)
		k.box(Vector3(0.92, 0.36, 0.96), Vector3(0, 1.05, 0.54), 0.0)
		# 운전석 안전 케이지(4기둥 + 지붕)
		for sx: float in [-0.48, 0.48]:
			_beam(k, Vector3(sx, 0.90, -0.46), Vector3(sx, 2.18, -0.14), 0.06, 0.06)
			_beam(k, Vector3(sx, 0.98, 1.06), Vector3(sx, 2.18, 0.86), 0.06, 0.06)
		k.box(Vector3(1.04, 0.07, 1.08), Vector3(0, 2.20, 0.36), 0.0)
		k.glow(Color("#ff9d18"), 0.85, true)
		k.cyl(0.07, 0.14, Vector3(0, 2.31, 0.78), "y", 6)
		# 2중 마스트 + 백레스트 + L자 포크 2개
		_smooth_paint(k, dark, 0.46, 0.65, 0.35)
		for sx: float in [-0.36, 0.36]:
			k.box(Vector3(0.11, 2.24, 0.16), Vector3(sx, 1.32, -0.80), 0.0)
		k.box(Vector3(0.84, 0.12, 0.14), Vector3(0, 2.38, -0.80), 0.0)
		k.box(Vector3(1.02, 0.62, 0.08), Vector3(0, 0.62, -0.94), 0.0)
		k.steel()
		for sx: float in [-0.30, 0.30]:
			k.box(Vector3(0.11, 0.50, 0.06), Vector3(sx, 0.42, -0.98), 0.0)
			k.box(Vector3(0.11, 0.055, 1.18), Vector3(sx, 0.19, -1.54), 0.0)
		return

	# ----- LOD 0 (~3,450 tris) -----
	# 1) 앞 대형 구동바퀴 2개 + 뒤 조향바퀴 2개 + 차축
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 0.54, 0.35, -0.46, 0.35, 0.26, s, yellow, 6)
		_ind_wheel(k, s * 0.48, 0.27, 0.96, 0.27, 0.20, s, yellow, 5)
	k.iron()
	k.cyl(0.08, 1.06, Vector3(0, 0.35, -0.46), "x", 8)
	k.cyl(0.065, 0.94, Vector3(0, 0.27, 0.96), "x", 8)

	# 2) 하부 강철 섀시 + 좌우 스텝·펜더 + 회사 색 측면 차체
	_smooth_paint(k, dark, 0.48, 0.60, 0.35)
	k.box(Vector3(0.96, 0.26, 1.88), Vector3(0, 0.36, 0.28), 0.0)
	k.livery(1, 0.32, 0.14, 0.20)
	# 좌우 측판(바퀴집 사이 계단 발판 포함) + 앞 대시보드 카울
	k.box(Vector3(1.20, 0.46, 0.88), Vector3(0, 0.62, 0.28), 0.015)
	k.box(Vector3(1.14, 0.56, 0.44), Vector3(0, 0.84, -0.34), 0.015)
	# 앞 바퀴 위 둥근 펜더 아치
	for s: float in [-1.0, 1.0]:
		_smooth_paint(k, dark, 0.46, 0.55, 0.30)
		k.box(Vector3(0.28, 0.05, 0.48), Vector3(s * 0.54, 0.75, -0.46), 0.0)
		_beam(k, Vector3(s * 0.54, 0.75, -0.22), Vector3(s * 0.54, 0.48, -0.06), 0.26, 0.05)
		# 탑승 발판(철제 논슬립 스텝)
		k.steel()
		k.box(Vector3(0.16, 0.04, 0.42), Vector3(s * 0.58, 0.44, 0.22), 0.0)

	# 3) 둥글게 조각된 후방 주철 균형추(Counterweight, Loft) + 견인 핀 + 배기관 + 안전 줄무늬
	var cw_rings: Array = []
	for st: Array in [
		[0.72, 0.60, 0.58, 0.38, 1.04],
		[1.18, 0.58, 0.56, 0.42, 1.06],
		[1.42, 0.44, 0.40, 0.48, 1.02],
		[1.54, 0.26, 0.22, 0.54, 0.94],
	]:
		var z: float = float(st[0])
		var wb: float = float(st[1])
		var wt: float = float(st[2])
		var yb: float = float(st[3])
		var yt: float = float(st[4])
		cw_rings.append([
			Vector3(-wb, yb, z), Vector3(wb, yb, z),
			Vector3(wb, lerpf(yb, yt, 0.55), z), Vector3(wt, yt, z),
			Vector3(-wt, yt, z), Vector3(-wb, lerpf(yb, yt, 0.55), z),
		])
	_smooth_paint(k, dark, 0.48, 0.60, 0.36)
	k.loft(cw_rings, true, true, true, 0.55)
	# 균형추 상단 회사 색 덮개 + 후방 노랑/검정 경고 띠 + 후미등
	k.livery(1, 0.34, 0.12, 0.20)
	k.box(Vector3(0.86, 0.14, 0.54), Vector3(0, 1.06, 1.04), 0.015)
	for i: int in range(5):
		var sx: float = -0.32 + float(i) * 0.16
		_smooth_paint(k, yellow if i % 2 == 0 else dark, 0.48, 0.08, 0.22)
		k.box(Vector3(0.15, 0.14, 0.04), Vector3(sx, 0.68, 1.54), 0.0)
	# 후미등 + 후진등 + 수직 머플러 배기관
	for sx: float in [-0.42, 0.42]:
		k.glow(Color("#d41818"), 0.32, false)
		k.box(Vector3(0.12, 0.08, 0.04), Vector3(sx, 0.96, 1.44), 0.0)
	k.steel()
	k.cyl(0.036, 0.92, Vector3(-0.46, 1.46, 1.24), "y", 8)
	_rod(k, Vector3(-0.46, 1.92, 1.24), Vector3(-0.56, 2.02, 1.32), 0.032, 7)

	# 4) 운전석(엔진 후드 + 버킷 시트 + 조향축·핸들 + 유압 레버 3개)
	_smooth_paint(k, Color("#2b3036"), 0.52, 0.25, 0.28)
	k.box(Vector3(0.76, 0.32, 0.72), Vector3(0, 0.98, 0.56), 0.015)
	# 운전석 가죽 시트 + 등받이 + 팔걸이
	_smooth_paint(k, Color("#1b1d22"), 0.50, 0.0, 0.18)
	k.box(Vector3(0.46, 0.11, 0.44), Vector3(0, 1.20, 0.44), 0.015)
	k.at(Vector3(0, 1.46, 0.66), Vector3(-0.18, 0, 0))
	k.box(Vector3(0.44, 0.46, 0.10), Vector3.ZERO, 0.015)
	k.home()
	# 조향 칼럼 + 틸트 스티어링 휠 + 유압 조작 레버 3개
	k.iron()
	_rod(k, Vector3(0, 0.78, -0.26), Vector3(0, 1.38, -0.04), 0.038, 7)
	var sw_c := Vector3(0, 1.41, -0.02)
	k.at(sw_c, Vector3(0.42, 0, 0))
	_ring_loft(k, Vector3.ZERO, [
		Vector2(0.15, -0.018), Vector2(0.18, -0.018),
		Vector2(0.18, 0.018), Vector2(0.15, 0.018),
	], 10, 0.8)
	k.box(Vector3(0.32, 0.025, 0.035), Vector3.ZERO, 0.0)
	k.home()
	for li: int in range(3):
		var lx: float = 0.20 + float(li) * 0.075
		_rod(k, Vector3(lx, 1.06, -0.20), Vector3(lx, 1.34, -0.10), 0.010, 5)
		k.ball(0.024, Vector3(lx, 1.35, -0.10), 6)

	# 5) ROPS 안전 캐빈 케이지(4개 경사 강관 기둥 + 지붕 보호 격자 + 앞유리 + 작업등·경광등)
	_smooth_paint(k, dark, 0.42, 0.68, 0.28)
	for s: float in [-1.0, 1.0]:
		var p_fb := Vector3(s * 0.48, 0.90, -0.50)
		var p_fm := Vector3(s * 0.48, 1.54, -0.34)
		var p_ft := Vector3(s * 0.46, 2.22, -0.10)
		var p_rt := Vector3(s * 0.46, 2.22, 0.94)
		var p_rb := Vector3(s * 0.48, 1.04, 1.08)
		_beam(k, p_fb, p_fm, 0.06, 0.06)
		_beam(k, p_fm, p_ft, 0.06, 0.06)
		_beam(k, p_ft, p_rt, 0.065, 0.065)
		_beam(k, p_rt, p_rb, 0.06, 0.06)
		# 탑승 보조 손잡이
		k.livery(1, 0.36, 0.15, 0.15)
		_rod(k, Vector3(s * 0.54, 1.12, -0.38), Vector3(s * 0.54, 1.50, -0.28), 0.016, 6)
		_smooth_paint(k, dark, 0.42, 0.68, 0.28)
	# 상부 보호 루프 가로 막대 6줄 + 상부 투명 빗물막이
	for zi: int in range(6):
		var rz: float = lerpf(-0.10, 0.94, float(zi) / 5.0)
		k.box(Vector3(0.96, 0.055, 0.045), Vector3(0, 2.22, rz), 0.0)
	_smooth_paint(k, glass_tint, 0.12, 0.15, 0.0)
	k.box(Vector3(0.84, 0.025, 0.96), Vector3(0, 2.26, 0.42), 0.0)
	# 앞 작업등 2구 + 지붕 주황 경광등(야간 발광)
	for s: float in [-1.0, 1.0]:
		k.iron()
		k.box(Vector3(0.11, 0.10, 0.09), Vector3(s * 0.53, 1.98, -0.22), 0.0)
		k.glow(Color("#fff2d4"), 0.90, true)
		k.box(Vector3(0.085, 0.075, 0.03), Vector3(s * 0.53, 1.98, -0.27), 0.0)
	k.iron()
	k.cyl(0.065, 0.05, Vector3(0, 2.28, 0.86), "y", 8)
	k.glow(Color("#ff9d18"), 0.88, true)
	k.cyl(0.058, 0.13, Vector3(0, 2.36, 0.86), "y", 10)

	# 6) 2중 텔레스코픽 유압 마스트 + 틸트 실린더 + 리프트 체인 + 백레스트 + 단조 L자 포크
	_smooth_paint(k, dark, 0.44, 0.68, 0.34)
	for s: float in [-1.0, 1.0]:
		# 외측·내측 C채널 마스트
		k.box(Vector3(0.10, 2.22, 0.16), Vector3(s * 0.37, 1.32, -0.78), 0.0)
		k.box(Vector3(0.07, 2.18, 0.12), Vector3(s * 0.29, 1.38, -0.84), 0.0)
		# 마스트 틸트 유압 실린더(차체→마스트)
		k.iron()
		_rod(k, Vector3(s * 0.38, 0.64, -0.18), Vector3(s * 0.38, 0.68, -0.56), 0.042, 7)
		k.bright_steel()
		_rod(k, Vector3(s * 0.38, 0.68, -0.56), Vector3(s * 0.38, 0.72, -0.76), 0.025, 7)
		_smooth_paint(k, dark, 0.44, 0.68, 0.34)
	# 마스트 가로 보강 바 3단
	for my: float in [0.42, 1.48, 2.38]:
		k.box(Vector3(0.84, 0.10, 0.12), Vector3(0, my, -0.78), 0.0)
	# 중앙 유압 리프트 실린더 + 크롬 피스톤 로드 + 체인 시브 2개
	k.iron()
	k.cyl(0.055, 1.72, Vector3(0, 1.18, -0.80), "y", 10)
	k.bright_steel()
	k.cyl(0.036, 0.56, Vector3(0, 2.15, -0.80), "y", 8)
	for sx: float in [-0.15, 0.15]:
		k.steel()
		k.cyl(0.072, 0.04, Vector3(sx, 2.26, -0.82), "x", 8)
		k.iron()
		k.box(Vector3(0.025, 1.55, 0.028), Vector3(sx, 1.48, -0.87), 0.0)
	# 포크 캐리지 + 격자형 로드 백레스트
	_smooth_paint(k, dark, 0.44, 0.68, 0.34)
	k.box(Vector3(1.06, 0.10, 0.09), Vector3(0, 0.34, -0.94), 0.0)
	k.box(Vector3(1.06, 0.10, 0.09), Vector3(0, 0.68, -0.94), 0.0)
	k.box(Vector3(1.06, 0.06, 0.06), Vector3(0, 1.02, -0.94), 0.0)
	for bx: float in [-0.50, -0.26, 0.0, 0.26, 0.50]:
		k.box(Vector3(0.045, 0.72, 0.045), Vector3(bx, 0.68, -0.94), 0.0)
	# 단조 강철 L자 포크 2개 (앞쪽으로 갈수록 얇아지는 테이퍼 끝단)
	k.steel()
	for sx: float in [-0.30, 0.30]:
		k.box(Vector3(0.115, 0.54, 0.055), Vector3(sx, 0.44, -1.00), 0.0)
		k.loft([
			[Vector3(sx - 0.058, 0.17, -0.98), Vector3(sx + 0.058, 0.17, -0.98), Vector3(sx + 0.058, 0.225, -0.98), Vector3(sx - 0.058, 0.225, -0.98)],
			[Vector3(sx - 0.058, 0.17, -1.78), Vector3(sx + 0.058, 0.17, -1.78), Vector3(sx + 0.058, 0.220, -1.78), Vector3(sx - 0.058, 0.220, -1.78)],
			[Vector3(sx - 0.052, 0.17, -2.14), Vector3(sx + 0.052, 0.17, -2.14), Vector3(sx + 0.052, 0.188, -2.14), Vector3(sx - 0.052, 0.188, -2.14)],
		], true, true, true, 0.3)


# ==============================================================================
# 18. reach_truck_a : 항구 컨테이너 리치스태커(Reach Stacker, 약 3.6 x 4.5 x 8.2 m, 앞 -Z)
#     대형 복륜 앞바퀴 + 전방 경사 유리 캐빈 + 경사 신축 유압 붐 + 컨테이너 스프레더
#     삼각형 목표: LOD 0 3,500~6,200 / LOD 1 <= 25% / LOD 2 <= 280
# ==============================================================================
static func _reach_truck_a(k: MeshKit) -> void:
	var dark := Color("#23282e")
	var safety_y := Color("#dca01c")
	var steel_col := Color("#464d54")

	# LOD 2 (<= 240 tris)
	if k.lod >= 2:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 1.28, 0.82, -1.78, 0.82, 0.72, s)
			_ind_wheel(k, s * 1.20, 0.74, 2.28, 0.74, 0.44, s)
		k.livery(1, 0.36, 0.15, 0.26)
		k.box(Vector3(2.80, 1.15, 5.40), Vector3(0, 1.38, 0.55), 0.0)
		k.glass()
		k.box(Vector3(1.55, 1.30, 1.75), Vector3(0, 2.55, -0.35), 0.0)
		_smooth_paint(k, dark, 0.46, 0.60, 0.35)
		_beam(k, Vector3(0, 2.20, 2.65), Vector3(0, 4.10, -2.70), 0.72, 0.78)
		_smooth_paint(k, safety_y, 0.42, 0.25, 0.28)
		k.box(Vector3(3.45, 0.46, 1.65), Vector3(0, 3.40, -3.15), 0.0)
		return

	# LOD 1 (~780 tris)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 1.10, 0.82, -1.78, 0.82, 0.36, s, safety_y)
			_ind_wheel(k, s * 1.50, 0.82, -1.78, 0.82, 0.36, s, safety_y)
			_ind_wheel(k, s * 1.24, 0.74, 2.28, 0.74, 0.44, s, safety_y)
		k.livery(1, 0.36, 0.15, 0.26)
		k.box(Vector3(2.65, 1.08, 5.20), Vector3(0, 1.34, 0.50), 0.0)
		_smooth_paint(k, dark, 0.48, 0.58, 0.36)
		k.box(Vector3(2.85, 1.30, 1.15), Vector3(0, 1.48, 2.95), 0.0)
		# 캐빈
		k.lit_glass()
		k.box(Vector3(1.48, 1.18, 1.65), Vector3(0, 2.54, -0.35), 0.0)
		_smooth_paint(k, dark, 0.46, 0.60, 0.34)
		k.box(Vector3(1.60, 0.14, 1.80), Vector3(0, 3.16, -0.35), 0.0)
		# 경사 붐 + 쌍둥이 유압 실린더 + 스프레더 헤드
		_beam(k, Vector3(0, 2.25, 2.75), Vector3(0, 4.15, -2.55), 0.68, 0.74)
		k.bright_steel()
		for s: float in [-0.52, 0.52]:
			_rod(k, Vector3(s, 1.65, 0.65), Vector3(s, 3.35, -0.85), 0.09, 6)
		_smooth_paint(k, safety_y, 0.42, 0.25, 0.26)
		k.box(Vector3(3.50, 0.44, 0.75), Vector3(0, 3.45, -3.10), 0.0)
		k.box(Vector3(0.65, 0.44, 1.95), Vector3(-1.55, 3.45, -3.10), 0.0)
		k.box(Vector3(0.65, 0.44, 1.95), Vector3(1.55, 3.45, -3.10), 0.0)
		k.glow(Color("#ff9d18"), 0.85, true)
		k.cyl(0.09, 0.16, Vector3(0, 3.32, -0.35), "y", 6)
		return

	# ----- LOD 0 (~4,350 tris) -----
	# 1) 앞 초대형 복륜 바퀴 4개 + 뒤 대형 조향 바퀴 2개 + 차축
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 1.06, 0.84, -1.78, 0.84, 0.38, s, safety_y, 8)
		_ind_wheel(k, s * 1.50, 0.84, -1.78, 0.84, 0.38, s, safety_y, 8)
		_ind_wheel(k, s * 1.24, 0.76, 2.28, 0.76, 0.46, s, safety_y, 8)
	k.iron()
	k.cyl(0.18, 2.60, Vector3(0, 0.84, -1.78), "x", 10)
	k.cyl(0.15, 2.40, Vector3(0, 0.76, 2.28), "x", 10)

	# 2) 중장비 섀시 본체 + 측면 연료·유압 탱크 + 경사 균형추 + 승강 사다리·난간
	_smooth_paint(k, dark, 0.48, 0.62, 0.36)
	k.box(Vector3(1.88, 0.62, 5.40), Vector3(0, 1.02, 0.42), 0.0)
	# 앞쪽 섀시 범퍼 + 견인고리 + 전조등
	k.box(Vector3(2.82, 0.48, 0.42), Vector3(0, 1.24, -2.35), 0.0)
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#fff2d4"), 0.88, true)
		k.box(Vector3(0.24, 0.14, 0.06), Vector3(s * 1.05, 1.28, -2.57), 0.0)
		# 앞바퀴 위 머드가드 펜더
		_smooth_paint(k, dark, 0.48, 0.60, 0.36)
		k.box(Vector3(0.88, 0.08, 1.15), Vector3(s * 1.28, 1.78, -1.78), 0.0)
		# 측면 연료·유압유 탱크 + 점검 발판
		k.livery(1, 0.36, 0.16, 0.24)
		k.box(Vector3(0.58, 0.82, 2.25), Vector3(s * 1.22, 1.26, 0.24), 0.015)
		k.steel()
		k.box(Vector3(0.46, 0.06, 2.30), Vector3(s * 1.26, 1.70, 0.24), 0.0)
		# 측면 승강 사다리(좌우)
		for sz: float in [-0.36, 0.04]:
			k.cyl(0.022, 1.18, Vector3(s * 1.54, 1.12, sz), "y", 6)
		for ry: float in [0.68, 0.98, 1.28, 1.56]:
			_rod(k, Vector3(s * 1.54, ry, -0.36), Vector3(s * 1.54, ry, 0.04), 0.016, 5)
		# 상부 데크 안전 손잡이 난간
		_smooth_paint(k, safety_y, 0.44, 0.20, 0.20)
		_rod(k, Vector3(s * 1.46, 2.52, -0.75), Vector3(s * 1.46, 2.52, 1.35), 0.022, 6)
		for pz: float in [-0.75, 0.30, 1.35]:
			k.cyl(0.020, 0.82, Vector3(s * 1.46, 2.11, pz), "y", 6)

	# 상부 엔진 커버(회사 색) + 후방 거대 균형추(노랑/검정 사선 띠 + 라디에이터 그릴 + 트윈 배기관)
	k.livery(1, 0.34, 0.15, 0.24)
	k.box(Vector3(2.42, 0.78, 3.65), Vector3(0, 1.72, 1.15), 0.02)
	# 후방 균형추(비스듬히 꺾인 중량 블록)
	_smooth_paint(k, dark, 0.48, 0.62, 0.38)
	k.loft([
		[Vector3(-1.42, 0.78, 2.72), Vector3(1.42, 0.78, 2.72), Vector3(1.42, 2.18, 2.72), Vector3(-1.42, 2.18, 2.72)],
		[Vector3(-1.38, 0.86, 3.48), Vector3(1.38, 0.86, 3.48), Vector3(1.30, 2.10, 3.48), Vector3(-1.30, 2.10, 3.48)],
	], true, true, true, 0.4)
	for i: int in range(7):
		var sx: float = -1.14 + float(i) * 0.38
		_smooth_paint(k, safety_y if i % 2 == 0 else dark, 0.48, 0.10, 0.24)
		k.box(Vector3(0.36, 0.24, 0.05), Vector3(sx, 1.12, 3.50), 0.0)
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#d41818"), 0.32, false)
		k.box(Vector3(0.24, 0.12, 0.05), Vector3(s * 1.02, 1.62, 3.49), 0.0)
		# 트윈 수직 배기관 + 에어클리너
		k.steel()
		k.cyl(0.065, 1.15, Vector3(s * 0.86, 2.55, 2.45), "y", 8)
		k.iron()
		k.cyl(0.16, 0.48, Vector3(s * 0.86, 2.34, 1.98), "z", 8)

	# 3) 전방 파노라마 슬라이딩 운전석 캐빈 (4면 깊은 창틀 + 와이퍼 + 지붕 경광등·작업등)
	var cab_z: float = -0.35
	_smooth_paint(k, dark, 0.42, 0.58, 0.28)
	k.box(Vector3(1.66, 0.34, 1.88), Vector3(0, 1.96, cab_z), 0.0)
	# 유리 코어 (안으로 0.14m 오목)
	k.lit_glass()
	k.box(Vector3(1.42, 1.12, 1.60), Vector3(0, 2.66, cab_z), 0.0)
	# 네 모서리 굵은 캐빈 기둥 + 지붕 덮개 + 채광창 프레임
	_smooth_paint(k, dark, 0.42, 0.58, 0.28)
	for sx: float in [-0.74, 0.74]:
		for sz: float in [-0.84, 0.84]:
			k.box(Vector3(0.16, 1.18, 0.16), Vector3(sx, 2.66, cab_z + sz), 0.0)
	k.box(Vector3(1.74, 0.14, 1.98), Vector3(0, 3.28, cab_z), 0.015)
	k.livery(1, 0.34, 0.15, 0.18)
	k.box(Vector3(1.78, 0.08, 1.90), Vector3(0, 3.36, cab_z), 0.0)
	# 앞유리 와이퍼 + 작업등 2구 + 주황 경광등
	k.iron()
	_rod(k, Vector3(-0.12, 2.18, cab_z - 0.84), Vector3(0.28, 2.72, cab_z - 0.84), 0.016, 5)
	for sx: float in [-0.58, 0.58]:
		k.glow(Color("#fff2d4"), 0.88, true)
		k.box(Vector3(0.18, 0.11, 0.05), Vector3(sx, 3.30, cab_z - 1.00), 0.0)
	k.glow(Color("#ff9d18"), 0.88, true)
	k.cyl(0.085, 0.16, Vector3(0, 3.48, cab_z + 0.55), "y", 8)

	# 4) 후방 피벗 힌지 타워 + 2단 신축 사각 박스 붐 + 초대형 쌍둥이 유압 리프트 실린더
	_smooth_paint(k, steel_col, 0.46, 0.65, 0.36)
	for sx: float in [-0.54, 0.54]:
		k.box(Vector3(0.24, 1.15, 1.05), Vector3(sx, 2.38, 2.55), 0.0)
	k.iron()
	k.cyl(0.16, 1.42, Vector3(0, 2.68, 2.55), "x", 10)
	# 외측 메인 붐 (후방 피벗 -> 앞쪽 상단)
	var b_start := Vector3(0, 2.68, 2.55)
	var b_mid := Vector3(0, 3.92, -0.75)
	var b_tip := Vector3(0, 4.42, -2.35)
	_smooth_paint(k, dark, 0.44, 0.64, 0.34)
	_beam(k, b_start, b_mid, 0.78, 0.82)
	k.livery(1, 0.36, 0.20, 0.24)
	_beam(k, b_start.lerp(b_mid, 0.15), b_start.lerp(b_mid, 0.85), 0.82, 0.24)
	# 내측 신축 붐(노란 안전색 포인트)
	_smooth_paint(k, steel_col, 0.44, 0.68, 0.32)
	_beam(k, b_mid, b_tip, 0.58, 0.62)
	# 쌍둥이 대형 유압 리프트 실린더 + 크롬 피스톤
	for sx: float in [-0.58, 0.58]:
		var c_base := Vector3(sx, 1.62, 0.72)
		var c_mid := Vector3(sx, 2.68, -0.22)
		var c_top := Vector3(sx, 3.48, -0.82)
		k.iron()
		_rod(k, c_base, c_mid, 0.14, 10)
		k.bright_steel()
		_rod(k, c_mid, c_top, 0.085, 8)

	# 5) 회전 터렛 + ISO 컨테이너 상부 스프레더 프레임 + 4개 트위스트록 플리퍼
	var sp_y: float = 3.56
	var sp_z: float = -2.85
	_smooth_paint(k, dark, 0.46, 0.65, 0.34)
	_beam(k, b_tip, Vector3(0, sp_y + 0.42, sp_z), 0.46, 0.50)
	k.cyl(0.46, 0.26, Vector3(0, sp_y + 0.36, sp_z), "y", 12)
	# 스프레더 메인 가로 빔(안전 노랑색, 폭 3.45m) + 좌우 엔드 빔(길이 2.48m)
	_smooth_paint(k, safety_y, 0.42, 0.25, 0.28)
	k.box(Vector3(3.48, 0.40, 0.56), Vector3(0, sp_y, sp_z), 0.0)
	for sx: float in [-1.58, 1.58]:
		k.box(Vector3(0.42, 0.38, 2.46), Vector3(sx, sp_y - 0.04, sp_z), 0.0)
		# 각 모서리 컨테이너 트위스트록 가이드 플리퍼 4개
		k.iron()
		for sz: float in [-1.14, 1.14]:
			k.box(Vector3(0.26, 0.28, 0.24), Vector3(sx, sp_y - 0.30, sp_z + sz), 0.0)
		_smooth_paint(k, safety_y, 0.42, 0.25, 0.28)
	# 스프레더 하향 야간 작업등 2구
	for sx: float in [-1.05, 1.05]:
		k.glow(Color("#fff2d4"), 0.85, true)
		k.box(Vector3(0.22, 0.08, 0.14), Vector3(sx, sp_y - 0.22, sp_z), 0.0)


# ==============================================================================
# 19. gantry_small_a : 항구 소형 문형 기중기 (폭 14.0 m, 높이 약 12.6 m)
#     레일 대차 보그 + A형 문형 철골 다리 + 14m 복거더 교량 + 호이스트 트롤리 + 매달린 운전실
#     삼각형 목표: LOD 0 3,800~6,800 / LOD 1 <= 25% / LOD 2 <= 320
# ==============================================================================
static func _gantry_small_a(k: MeshKit) -> void:
	var span_w: float = 14.00        # 전체 교량 폭 정확히 14.0m (x: -7.0..+7.0)
	var leg_x: float = 4.95          # 좌/우 문형 다리 중심 X
	var leg_dz: float = 2.65         # 앞/뒤 다리 바닥 벌림 반폭(Z: -2.65..+2.65)
	var bridge_y: float = 9.80       # 교량 거더 중심 높이
	var safety_y := Color("#dca01c")
	var dark := Color("#262b31")

	# ----- LOD 2 (<= 280 tris) -----
	if k.lod >= 2:
		k.iron()
		for sx: float in [-leg_x, leg_x]:
			k.box(Vector3(0.85, 0.72, 6.20), Vector3(sx, 0.44, 0), 0.0)
			for sz: float in [-1.0, 1.0]:
				_beam(k, Vector3(sx, 0.75, sz * leg_dz), Vector3(sx, bridge_y - 0.40, sz * 0.95), 0.56, 0.56)
		k.livery(1, 0.42, 0.25, 0.30)
		k.box(Vector3(span_w, 1.15, 2.20), Vector3(0, bridge_y, 0), 0.0)
		_smooth_paint(k, safety_y, 0.46, 0.25, 0.30)
		k.box(Vector3(2.40, 1.25, 2.60), Vector3(0.80, bridge_y + 1.10, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(1.50, 1.75, 1.70), Vector3(-2.60, bridge_y - 1.55, -0.50), 0.0)
		_smooth_paint(k, safety_y, 0.46, 0.25, 0.30)
		k.box(Vector3(3.20, 0.42, 1.60), Vector3(0.80, 4.80, 0), 0.0)
		return

	# ----- LOD 1 (~760 tris, <= 18% of LOD 0) -----
	if k.lod == 1:
		for sx: float in [-leg_x, leg_x]:
			# 레일 대차 빔 + 바퀴 4개
			_smooth_paint(k, dark, 0.48, 0.65, 0.36)
			k.box(Vector3(0.76, 0.62, 6.40), Vector3(sx, 0.58, 0), 0.0)
			k.steel()
			for wz: float in [-2.65, -1.75, 1.75, 2.65]:
				k.cyl(0.32, 0.36, Vector3(sx, 0.32, wz), "x", 7)
			# A자 경사 다리 + 중간 가로보
			k.livery(1, 0.42, 0.25, 0.30)
			for sz: float in [-1.0, 1.0]:
				_beam(k, Vector3(sx, 0.85, sz * leg_dz), Vector3(sx, bridge_y - 0.55, sz * 1.02), 0.54, 0.58)
			k.box(Vector3(0.46, 0.44, 3.80), Vector3(sx, 4.90, 0), 0.0)
			k.box(Vector3(0.66, 0.72, 2.65), Vector3(sx, bridge_y - 0.45, 0), 0.0)
		# 쌍둥이 14m 메인 박스 거더
		k.livery(1, 0.42, 0.25, 0.30)
		for sz: float in [-0.95, 0.95]:
			k.box(Vector3(span_w, 1.05, 0.54), Vector3(0, bridge_y, sz), 0.0)
		k.box(Vector3(0.48, 1.05, 2.40), Vector3(-span_w * 0.5 + 0.24, bridge_y, 0), 0.0)
		k.box(Vector3(0.48, 1.05, 2.40), Vector3(span_w * 0.5 - 0.24, bridge_y, 0), 0.0)
		# 상부 호이스트 트롤리 + 와이어 + 스프레더/후크
		var tx1: float = 0.85
		_smooth_paint(k, safety_y, 0.44, 0.25, 0.28)
		k.box(Vector3(2.40, 1.10, 2.45), Vector3(tx1, bridge_y + 1.08, 0), 0.0)
		k.iron()
		for rx: float in [-0.85, 0.85]:
			for rz: float in [-0.55, 0.55]:
				_rod(k, Vector3(tx1 + rx, bridge_y + 0.45, rz), Vector3(tx1 + rx, 4.85, rz), 0.028, 5)
		_smooth_paint(k, safety_y, 0.44, 0.25, 0.28)
		k.box(Vector3(3.10, 0.42, 1.70), Vector3(tx1, 4.68, 0), 0.0)
		# 매달린 운전실 + 야간 등
		k.paint(Color("#e2e5e8"), 0.44, 0.15, 0.22)
		k.box(Vector3(1.65, 1.85, 1.75), Vector3(-2.65, bridge_y - 1.55, -0.55), 0.0)
		k.lit_glass()
		k.box(Vector3(1.50, 0.98, 1.80), Vector3(-2.65, bridge_y - 1.48, -0.55), 0.0)
		k.glow(Color("#ff4838"), 0.85, true)
		k.ball(0.12, Vector3(0, bridge_y + 2.15, 0), 6)
		return

	# ----- LOD 0 (~4,650 tris) -----
	# 1) 좌/우 레일 주행 대차(End Trucks) + 플랜지 철제 바퀴 8개 + 구동 모터 + 노랑/검정 범퍼
	for sx: float in [-leg_x, leg_x]:
		_smooth_paint(k, dark, 0.46, 0.68, 0.36)
		k.box(Vector3(0.76, 0.58, 6.50), Vector3(sx, 0.62, 0), 0.0)
		# 노랑·검정 안전 하단 띠 + 레일 범퍼
		for sz: float in [-1.0, 1.0]:
			_smooth_paint(k, safety_y, 0.46, 0.20, 0.26)
			k.box(Vector3(0.80, 0.36, 0.26), Vector3(sx, 0.56, sz * 3.30), 0.0)
			k.rubber()
			k.cyl(0.11, 0.18, Vector3(sx, 0.54, sz * 3.50), "z", 8)
		# 주행 휠 4개(보그 2조) + 구동 모터 하우징
		for wz: float in [-2.68, -1.78, 1.78, 2.68]:
			k.steel()
			k.cyl(0.32, 0.22, Vector3(sx, 0.32, wz), "x", 10)
			k.iron()
			k.cyl(0.36, 0.05, Vector3(sx - 0.12, 0.32, wz), "x", 10)
			k.cyl(0.36, 0.05, Vector3(sx + 0.12, 0.32, wz), "x", 10)
		_smooth_paint(k, Color("#3a4b58"), 0.42, 0.55, 0.30)
		for mz: float in [-2.22, 2.22]:
			k.cyl(0.20, 0.52, Vector3(sx + signf(sx) * 0.52, 0.62, mz), "z", 8)

		# 2) A형 문형 철골 다리 (앞/뒤 경사 박스 거더 + 수평 보 + X가새 + 상부 안장 빔)
		k.livery(1, 0.40, 0.24, 0.30)
		for sz: float in [-1.0, 1.0]:
			var bot_p := Vector3(sx, 0.88, sz * leg_dz)
			var top_p := Vector3(sx, bridge_y - 0.55, sz * 1.02)
			_beam(k, bot_p, top_p, 0.54, 0.60)
			# 다리 하단 노랑/검정 경고 밴드
			_smooth_paint(k, safety_y, 0.46, 0.20, 0.26)
			_beam(k, bot_p, bot_p.lerp(top_p, 0.16), 0.58, 0.64)
			k.livery(1, 0.40, 0.24, 0.30)
		# 중간 수평 보 + 교차 X가새 + 상부 크로스헤드 안장
		k.box(Vector3(0.46, 0.42, 3.84), Vector3(sx, 5.10, 0), 0.0)
		_smooth_paint(k, dark, 0.46, 0.65, 0.35)
		_beam(k, Vector3(sx, 1.25, -2.50), Vector3(sx, 4.95, 1.78), 0.14, 0.14)
		_beam(k, Vector3(sx, 1.25, 2.50), Vector3(sx, 4.95, -1.78), 0.14, 0.14)
		_beam(k, Vector3(sx, 5.25, -1.72), Vector3(sx, bridge_y - 0.80, 1.00), 0.12, 0.12)
		_beam(k, Vector3(sx, 5.25, 1.72), Vector3(sx, bridge_y - 0.80, -1.00), 0.12, 0.12)
		k.livery(1, 0.40, 0.24, 0.30)
		k.box(Vector3(0.72, 0.78, 2.75), Vector3(sx, bridge_y - 0.42, 0), 0.0)
		# 안쪽 경사 니브레이스(다리→메인 교량)
		_beam(k, Vector3(sx, bridge_y - 2.35, -1.32), Vector3(sx - signf(sx) * 1.75, bridge_y - 0.45, -0.95), 0.24, 0.24)
		_beam(k, Vector3(sx, bridge_y - 2.35, 1.32), Vector3(sx - signf(sx) * 1.75, bridge_y - 0.45, 0.95), 0.24, 0.24)

	# 3) 14.0m 쌍둥이 박스 거더 메인 교량 + 리브 보강판 + 트롤리 레일 + 상부 점검 보행로·난간
	k.livery(1, 0.40, 0.24, 0.28)
	for sz: float in [-0.95, 0.95]:
		k.box(Vector3(span_w, 1.08, 0.52), Vector3(0, bridge_y, sz), 0.0)
		# 상단 트롤리 주행 레일
		k.steel()
		k.box(Vector3(span_w - 0.30, 0.11, 0.12), Vector3(0, bridge_y + 0.59, sz), 0.0)
		# 외측 수직 보강 리브 (2m 간격)
		k.livery(1, 0.40, 0.24, 0.28, 0.88)
		for ri: int in range(7):
			var rx: float = -6.0 + float(ri) * 2.0
			k.box(Vector3(0.09, 1.02, 0.09), Vector3(rx, bridge_y, sz + signf(sz) * 0.28), 0.0)
		k.livery(1, 0.40, 0.24, 0.28)
	# 양쪽 끝 마감 빔 + 완충 버퍼
	for sx: float in [-span_w * 0.5 + 0.22, span_w * 0.5 - 0.22]:
		k.box(Vector3(0.44, 1.12, 2.48), Vector3(sx, bridge_y, 0), 0.0)
		_smooth_paint(k, safety_y, 0.44, 0.20, 0.24)
		k.box(Vector3(0.10, 0.96, 2.52), Vector3(sx + signf(sx) * 0.20, bridge_y, 0), 0.0)
	# 거더 측면 도형 표식 띠(글자 없음)
	_smooth_paint(k, Color("#ece7da"), 0.44, 0.0, 0.18)
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(4.20, 0.22, 0.04), Vector3(0, bridge_y + 0.08, sz * 1.23), 0.0)

	# 뒤쪽(+Z) 교량 전 길이 점검 캣워크 + 안전 난간 + 좌측(-X) 등반 사다리·케이지
	var cw_z: float = 1.66
	var cw_y: float = bridge_y + 0.48
	k.iron()
	k.box(Vector3(span_w - 0.40, 0.09, 0.82), Vector3(0, cw_y, cw_z), 0.0)
	_smooth_paint(k, safety_y, 0.44, 0.20, 0.24)
	_rod(k, Vector3(-6.75, cw_y + 1.02, cw_z + 0.38), Vector3(6.75, cw_y + 1.02, cw_z + 0.38), 0.025, 6)
	_rod(k, Vector3(-6.75, cw_y + 0.52, cw_z + 0.38), Vector3(6.75, cw_y + 0.52, cw_z + 0.38), 0.018, 6)
	for pi: int in range(8):
		var px: float = lerpf(-6.75, 6.75, float(pi) / 7.0)
		k.cyl(0.022, 1.02, Vector3(px, cw_y + 0.51, cw_z + 0.38), "y", 6)

	# 좌측(-X) 다리 등반 사다리 + 보호 케이지 후프
	var lx_l: float = -leg_x - 0.38
	k.iron()
	for sz: float in [-0.20, 0.20]:
		_rod(k, Vector3(lx_l, 0.88, leg_dz + sz * 0.5), Vector3(lx_l, cw_y + 0.20, 1.15 + sz * 0.5), 0.022, 6)
	for ri: int in range(18):
		var t: float = float(ri) / 17.0
		var ry: float = lerpf(1.20, cw_y - 0.10, t)
		var rz: float = lerpf(leg_dz, 1.15, t)
		_rod(k, Vector3(lx_l, ry, rz - 0.18), Vector3(lx_l, ry, rz + 0.18), 0.014, 5)
	for hi: int in range(6):
		var t: float = 0.24 + float(hi) * 0.14
		var hy: float = lerpf(1.00, cw_y, t)
		var hz: float = lerpf(leg_dz, 1.15, t)
		for si: int in range(5):
			var a0: float = PI * 0.5 + PI * float(si) / 5.0
			var a1: float = PI * 0.5 + PI * float(si + 1) / 5.0
			_rod(k, Vector3(lx_l - 0.26 + cos(a0) * 0.36, hy, hz + sin(a0) * 0.36), Vector3(lx_l - 0.26 + cos(a1) * 0.36, hy, hz + sin(a1) * 0.36), 0.015, 5)
	# 안전 케이지 세로 지지대 3줄(후프를 단단히 연결)
	for va: float in [PI * 0.75, PI, PI * 1.25]:
		var ox: float = lx_l - 0.26 + cos(va) * 0.36
		var oz: float = sin(va) * 0.36
		_rod(k, Vector3(ox, lerpf(1.00, cw_y, 0.24), lerpf(leg_dz, 1.15, 0.24) + oz), Vector3(ox, lerpf(1.00, cw_y, 0.94), lerpf(leg_dz, 1.15, 0.94) + oz), 0.015, 5)

	# 4) 상부 주행 호이스트 트롤리(권양 드럼·모터·덮개) + 와이어 4줄 + 컨테이너/화물 스프레더 빔
	var tx: float = 0.90
	_smooth_paint(k, dark, 0.46, 0.65, 0.34)
	k.box(Vector3(2.55, 0.26, 2.38), Vector3(tx, bridge_y + 0.78, 0), 0.0)
	for sx: float in [-0.95, 0.95]:
		for sz: float in [-0.95, 0.95]:
			k.steel()
			k.cyl(0.18, 0.14, Vector3(tx + sx, bridge_y + 0.74, sz), "z", 8)
	# 권양기 드럼 + 구동 모터 + 방우 하우징(노란색)
	k.steel()
	k.cyl(0.36, 1.45, Vector3(tx, bridge_y + 1.24, 0), "x", 12)
	_smooth_paint(k, safety_y, 0.42, 0.25, 0.26)
	k.box(Vector3(2.25, 0.92, 1.65), Vector3(tx, bridge_y + 1.48, 0), 0.015)
	_smooth_paint(k, dark, 0.46, 0.60, 0.30)
	k.box(Vector3(2.45, 0.12, 1.85), Vector3(tx, bridge_y + 1.98, 0), 0.0)
	# 상단 적색 항공 경고등
	k.steel()
	k.cyl(0.03, 0.75, Vector3(tx, bridge_y + 2.38, 0), "y", 6)
	k.glow(Color("#ff4638"), 0.88, true)
	k.ball(0.11, Vector3(tx, bridge_y + 2.78, 0), 8)

	# 4줄 강철 와이어 로프 + 도르래 블록 + 매달린 화물 스프레더(높이 4.6m)
	var sp_y: float = 4.65
	k.iron()
	for rx: float in [-0.88, 0.88]:
		for rz: float in [-0.52, 0.52]:
			_rod(k, Vector3(tx + rx, bridge_y + 0.85, rz), Vector3(tx + rx, sp_y + 0.28, rz), 0.022, 5)
			k.steel()
			k.cyl(0.11, 0.08, Vector3(tx + rx, sp_y + 0.24, rz), "x", 7)
			k.iron()
	_smooth_paint(k, safety_y, 0.42, 0.25, 0.28)
	k.box(Vector3(3.40, 0.36, 0.52), Vector3(tx, sp_y, 0), 0.0)
	for sx: float in [-1.52, 1.52]:
		k.box(Vector3(0.38, 0.34, 1.98), Vector3(tx + sx, sp_y - 0.04, 0), 0.0)
		k.iron()
		for sz: float in [-0.90, 0.90]:
			k.box(Vector3(0.22, 0.26, 0.22), Vector3(tx + sx, sp_y - 0.28, sz), 0.0)
		_smooth_paint(k, safety_y, 0.42, 0.25, 0.28)
	# 중앙 대형 크레인 훅(보조 갈고리)
	k.iron()
	k.box(Vector3(0.42, 0.42, 0.34), Vector3(tx, sp_y - 0.36, 0), 0.0)
	k.steel()
	k.cyl(0.07, 0.24, Vector3(tx, sp_y - 0.65, 0), "y", 7)

	# 5) 교량 아래 매달린 유리 운전실 (야간 점등 + 하향 투광등 4구)
	var cab_x: float = -2.65
	var cab_y: float = bridge_y - 1.62
	var cab_z: float = -0.68
	k.iron()
	for sx: float in [-0.62, 0.62]:
		k.box(Vector3(0.14, 0.72, 0.14), Vector3(cab_x + sx, bridge_y - 0.56, cab_z + 0.20), 0.0)
	_smooth_paint(k, Color("#e4e7ea"), 0.42, 0.15, 0.22)
	k.box(Vector3(1.66, 0.52, 1.82), Vector3(cab_x, cab_y - 0.65, cab_z), 0.0)
	k.box(Vector3(1.74, 0.16, 1.92), Vector3(cab_x, cab_y + 0.86, cab_z), 0.0)
	k.lit_glass()
	k.box(Vector3(1.42, 1.16, 1.56), Vector3(cab_x, cab_y + 0.18, cab_z), 0.0)
	_smooth_paint(k, dark, 0.44, 0.55, 0.26)
	for sx: float in [-0.76, 0.76]:
		for sz: float in [-0.84, 0.84]:
			k.box(Vector3(0.14, 1.24, 0.14), Vector3(cab_x + sx, cab_y + 0.18, cab_z + sz), 0.0)

	# 교량 아래 4구 야간 작업 투광등
	for fx: float in [-5.60, -1.50, 2.50, 5.60]:
		k.iron()
		k.box(Vector3(0.32, 0.14, 0.24), Vector3(fx, bridge_y - 0.62, -0.95), 0.0)
		k.glow(Color("#fff2d4"), 0.90, true)
		k.box(Vector3(0.26, 0.06, 0.18), Vector3(fx, bridge_y - 0.70, -0.95), 0.0)


# ==============================================================================
# 20. fuel_truck_a : 공항 항공유 급유차 (약 2.55 x 2.95 x 8.15 m, 앞 -Z)
#     저상 캡오버 운전실 + 타원형 알루미늄 연료탱크 + 상부 점검로·난간 + 후방 호스·계량 모듈
#     삼각형 목표: LOD 0 3,400~5,500 / LOD 1 <= 25% / LOD 2 <= 240
# ==============================================================================
static func _fuel_truck_a(k: MeshKit) -> void:
	var white_col := Color("#e8eae6")
	var dark := Color("#23272e")
	var safety_y := Color("#e0a61c")
	var hazard_r := Color("#c62c24")

	# LOD 2 (<= 220 tris)
	if k.lod >= 2:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 1.02, 0.46, -2.55, 0.46, 0.30, s)
			_ind_wheel(k, s * 1.02, 0.46, 1.15, 0.46, 0.42, s)
			_ind_wheel(k, s * 1.02, 0.46, 2.35, 0.46, 0.42, s)
		_smooth_paint(k, white_col, 0.36, 0.08, 0.12)
		k.box(Vector3(2.38, 1.85, 1.95), Vector3(0, 1.48, -2.95), 0.0)
		k.glass()
		k.box(Vector3(2.22, 0.78, 1.05), Vector3(0, 1.92, -3.45), 0.0)
		# 타원형 탱크(8각)
		_smooth_paint(k, white_col, 0.28, 0.25, 0.14)
		var tprof2: Array = []
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			tprof2.append(Vector2(cos(a) * 1.18, 1.82 + sin(a) * 0.86))
		k.extrude(tprof2, -1.75, 3.15, 0.8)
		k.livery(1, 0.34, 0.12, 0.14)
		k.box(Vector3(2.40, 0.26, 4.80), Vector3(0, 1.82, 0.70), 0.0)
		_smooth_paint(k, dark, 0.46, 0.60, 0.28)
		k.box(Vector3(2.26, 1.45, 0.85), Vector3(0, 1.48, 3.60), 0.0)
		return

	# LOD 1 (~740 tris, <= 20% of LOD 0)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 1.04, 0.46, -2.55, 0.46, 0.30, s)
			_ind_wheel(k, s * 1.00, 0.46, 1.15, 0.46, 0.44, s)
			_ind_wheel(k, s * 1.00, 0.46, 2.35, 0.46, 0.44, s)
		# 섀시 + 운전실
		_smooth_paint(k, dark, 0.48, 0.62, 0.30)
		k.box(Vector3(1.85, 0.42, 7.60), Vector3(0, 0.66, 0.08), 0.0)
		_smooth_paint(k, white_col, 0.34, 0.08, 0.12)
		k.box(Vector3(2.38, 1.92, 1.98), Vector3(0, 1.54, -2.96), 0.0)
		k.livery(1, 0.32, 0.12, 0.12)
		k.box(Vector3(2.42, 0.32, 2.02), Vector3(0, 1.15, -2.96), 0.0)
		k.glass()
		k.box(Vector3(2.20, 0.82, 1.15), Vector3(0, 1.96, -3.40), 0.0)
		# 타원 연료탱크 + 회사 색 띠 + 상부 점검 돔
		_smooth_paint(k, Color("#dce2e6"), 0.24, 0.42, 0.14)
		var tprof1: Array = []
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0
			tprof1.append(Vector2(cos(a) * 1.18, 1.85 + sin(a) * 0.84))
		k.extrude(tprof1, -1.78, 3.12, 0.8)
		k.livery(1, 0.32, 0.14, 0.14)
		k.box(Vector3(2.40, 0.26, 4.82), Vector3(0, 1.85, 0.68), 0.0)
		k.steel()
		k.box(Vector3(1.15, 0.16, 4.45), Vector3(0, 2.74, 0.68), 0.0)
		# 후방 펌프·계량실
		_smooth_paint(k, Color("#cfd5da"), 0.32, 0.68, 0.20)
		k.box(Vector3(2.32, 1.56, 0.92), Vector3(0, 1.54, 3.60), 0.0)
		k.glow(Color("#ff9d18"), 0.88, true)
		k.box(Vector3(0.86, 0.12, 0.20), Vector3(0, 2.58, -3.10), 0.0)
		for s: float in [-0.88, 0.88]:
			k.glow(Color("#fff2d4"), 0.88, true)
			k.box(Vector3(0.28, 0.14, 0.05), Vector3(s, 0.88, -3.98), 0.0)
		return

	# ----- LOD 0 (~3,950 tris) -----
	# 1) 6륜 대형 트럭 타이어 (전륜 단륜 2 + 후륜 텐덤 복륜 4) + 섀시 레일 + 머드가드
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 1.05, 0.47, -2.55, 0.47, 0.30, s, Color("#c8cfd6"), 8)
		_ind_wheel(k, s * 0.88, 0.47, 1.15, 0.47, 0.22, s, Color("#c8cfd6"), 6)
		_ind_wheel(k, s * 1.12, 0.47, 1.15, 0.47, 0.22, s, Color("#c8cfd6"), 6)
		_ind_wheel(k, s * 0.88, 0.47, 2.35, 0.47, 0.22, s, Color("#c8cfd6"), 6)
		_ind_wheel(k, s * 1.12, 0.47, 2.35, 0.47, 0.22, s, Color("#c8cfd6"), 6)
	_smooth_paint(k, dark, 0.48, 0.65, 0.32)
	for sx: float in [-0.46, 0.46]:
		k.box(Vector3(0.18, 0.32, 7.80), Vector3(sx, 0.68, 0.05), 0.0)
	# 측면 언더런 보호 바 + 머드가드 펜더 + 소화기 함
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.56, 0.08, 2.46), Vector3(s * 0.98, 1.02, 1.75), 0.0)
		k.box(Vector3(0.06, 0.46, 0.56), Vector3(s * 1.18, 0.58, 2.98), 0.0)
		k.steel()
		k.box(Vector3(0.08, 0.09, 2.40), Vector3(s * 1.16, 0.58, -0.68), 0.0)
		k.box(Vector3(0.08, 0.09, 2.40), Vector3(s * 1.16, 0.82, -0.68), 0.0)
		# 측면 중앙 유압 계량기 캐비닛 (좌측 -X)
		_smooth_paint(k, Color("#b8c0c8"), 0.32, 0.72, 0.22)
		k.box(Vector3(0.46, 0.68, 1.48), Vector3(s * 0.96, 0.88, -0.68), 0.0)

	# 2) 저상 캡오버(COE) 운전실 (오목 앞유리 + 와이퍼 + 미러 + 그릴 + 범퍼 + 경광등 바)
	var cz0: float = -3.96
	var cz1: float = -1.96
	var cc: float = (cz0 + cz1) * 0.5
	_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
	# 운전실 하부 차체 + 지붕(둥근 상단 크라운)
	k.box(Vector3(2.38, 1.02, 2.00), Vector3(0, 1.10, cc), 0.02)
	k.box(Vector3(2.34, 0.30, 1.92), Vector3(0, 2.40, cc + 0.04), 0.02)
	# 운전실 유리 코어 (안으로 0.14m 오목, 차량 유리는 어두운 반사 유리) + A/B 필러 + 뒷벽
	k.glass()
	k.box(Vector3(2.14, 0.84, 1.66), Vector3(0, 1.98, cc - 0.04), 0.0)
	_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
	k.box(Vector3(2.36, 0.92, 0.42), Vector3(0, 1.98, cz1 - 0.21), 0.0)
	for sx: float in [-1.10, 1.10]:
		k.box(Vector3(0.18, 0.92, 0.22), Vector3(sx, 1.98, cz0 + 0.12), 0.0)
		k.box(Vector3(0.16, 0.92, 0.22), Vector3(sx, 1.98, cc + 0.30), 0.0)
	# 운전실 회사 색 허리 띠 + 앞 그릴 + 범퍼 + 전조등 + 와이퍼 + 대형 트럭 사이드미러
	k.livery(1, 0.30, 0.12, 0.12)
	k.box(Vector3(2.42, 0.26, 2.04), Vector3(0, 1.24, cc), 0.0)
	_smooth_paint(k, dark, 0.46, 0.45, 0.24)
	k.box(Vector3(1.56, 0.46, 0.08), Vector3(0, 1.12, cz0 - 0.02), 0.0)
	k.steel()
	for gy: float in [0.98, 1.12, 1.26]:
		k.box(Vector3(1.42, 0.04, 0.06), Vector3(0, gy, cz0 - 0.05), 0.0)
	# 앞 범퍼 + 전조등 + 지시등
	_smooth_paint(k, dark, 0.46, 0.40, 0.26)
	k.box(Vector3(2.46, 0.34, 0.22), Vector3(0, 0.72, cz0 - 0.08), 0.015)
	for sx: float in [-0.92, 0.92]:
		k.glow(Color("#fff2d4"), 0.90, true)
		k.box(Vector3(0.32, 0.14, 0.04), Vector3(sx, 0.74, cz0 - 0.20), 0.0)
		k.glow(Color("#f08c18"), 0.35, false)
		k.box(Vector3(0.12, 0.14, 0.04), Vector3(sx + signf(sx) * 0.22, 0.74, cz0 - 0.20), 0.0)
		# 대형 트럭 사이드 미러
		k.iron()
		_rod(k, Vector3(sx * 1.26, 2.26, cz0 + 0.12), Vector3(sx * 1.44, 2.26, cz0 - 0.04), 0.018, 6)
		_rod(k, Vector3(sx * 1.26, 1.66, cz0 + 0.12), Vector3(sx * 1.44, 1.66, cz0 - 0.04), 0.018, 6)
		k.box(Vector3(0.08, 0.48, 0.16), Vector3(sx * 1.44, 1.96, cz0 - 0.04), 0.0)
	# 앞유리 와이퍼 2개 + 지붕 주황 경광등 라이트바
	k.iron()
	for wx: float in [-0.52, 0.16]:
		_rod(k, Vector3(wx, 1.62, cz0 - 0.02), Vector3(wx + 0.34, 1.88, cz0 - 0.02), 0.014, 5)
	k.iron()
	k.box(Vector3(1.06, 0.06, 0.22), Vector3(0, 2.57, cc - 0.22), 0.0)
	k.glow(Color("#ff9d18"), 0.90, true)
	k.box(Vector3(0.96, 0.12, 0.18), Vector3(0, 2.66, cc - 0.22), 0.0)

	# 3) 대형 타원형 알루미늄 항공유 탱크 (볼록 양 끝 경판 + 회사 색 띠 + 맨홀 3개 + 상부 점검로·난간)
	var tank_prof: Array = []
	for i: int in range(16):
		var a: float = TAU * float(i) / 16.0
		tank_prof.append(Vector2(cos(a) * 1.18, 1.84 + sin(a) * 0.84))
	_smooth_paint(k, Color("#dfe4e8"), 0.22, 0.42, 0.12)
	k.extrude(tank_prof, -1.78, 3.12, 0.9, [
		[-1.82, 0.78, 0.78, 0.40],
		[-1.66, 0.98, 0.98, 0.04],
		[-1.50, 1.00, 1.00, 0.0],
		[2.86, 1.00, 1.00, 0.0],
		[3.02, 0.98, 0.98, 0.04],
		[3.18, 0.78, 0.78, 0.40],
	])
	# 탱크 하부 강철 안장 받침 4개 + 양옆 회사 색 띠 + 인화성 마름모 도형 표지(글자 없음)
	_smooth_paint(k, dark, 0.48, 0.62, 0.32)
	for sz: float in [-1.25, 0.0, 1.25, 2.50]:
		k.box(Vector3(1.56, 0.38, 0.22), Vector3(0, 0.98, sz), 0.0)
	k.livery(1, 0.30, 0.14, 0.12)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.28, 4.46), Vector3(s * 1.19, 1.84, 0.68), 0.0)
		# 인화성 위험물 빨강 마름모 도형(글자 없음)
		_smooth_paint(k, hazard_r, 0.44, 0.05, 0.12)
		k.at(Vector3(s * 1.21, 1.84, -0.95), Vector3(PI * 0.25, 0, 0))
		k.box(Vector3(0.04, 0.34, 0.34), Vector3.ZERO, 0.0)
		k.home()
	# 상부 맨홀 돔 3개 + 논슬립 점검 보행로 + 접이식 안전 난간
	k.steel()
	k.box(Vector3(0.96, 0.08, 4.35), Vector3(0, 2.71, 0.68), 0.0)
	for mz: float in [-0.75, 0.68, 2.10]:
		k.bright_steel()
		k.cyl(0.28, 0.14, Vector3(0, 2.78, mz), "y", 10)
	# 상부 안전 난간(양쪽)
	k.steel()
	for s: float in [-0.56, 0.56]:
		_rod(k, Vector3(s, 3.04, -1.45), Vector3(s, 3.04, 2.82), 0.018, 6)
		for pz: float in [-1.45, -0.02, 1.40, 2.82]:
			k.cyl(0.016, 0.34, Vector3(s, 2.87, pz), "y", 6)

	# 4) 후방 펌프·호스릴·급유 계량 모듈 + 빨강 소화기 + 후면 경고 줄무늬 + 등반 사다리
	_smooth_paint(k, Color("#cfd5da"), 0.28, 0.72, 0.18)
	k.box(Vector3(2.32, 1.54, 0.94), Vector3(0, 1.54, 3.64), 0.015)
	# 후면 오목 호스릴 격납실(어두운 내부 + 감긴 검은 급유 호스 드럼)
	_smooth_paint(k, dark, 0.50, 0.55, 0.30)
	k.box(Vector3(1.42, 0.92, 0.14), Vector3(-0.22, 1.52, 4.08), 0.0)
	k.rubber()
	k.cyl(0.34, 0.42, Vector3(-0.42, 1.48, 4.06), "x", 10)
	k.bright_steel()
	k.cyl(0.20, 0.46, Vector3(-0.42, 1.48, 4.06), "x", 8)
	# 빨강 대형 소화기 2통(후방 우측)
	_smooth_paint(k, hazard_r, 0.38, 0.25, 0.14)
	for fx: float in [0.76, 0.98]:
		k.cyl(0.09, 0.54, Vector3(fx, 1.38, 4.10), "y", 8)
	# 후면 등반 사다리(우측) + 후방 범퍼·후미등·노랑/빨강 경고 띠
	k.steel()
	for sx: float in [0.68, 1.04]:
		k.cyl(0.018, 2.15, Vector3(sx, 1.88, 4.16), "y", 6)
	for ri: int in range(6):
		_rod(k, Vector3(0.68, 0.98 + float(ri) * 0.36, 4.16), Vector3(1.04, 0.98 + float(ri) * 0.36, 4.16), 0.013, 5)
	for i: int in range(6):
		var bx: float = -0.95 + float(i) * 0.38
		_smooth_paint(k, safety_y if i % 2 == 0 else hazard_r, 0.44, 0.08, 0.18)
		k.box(Vector3(0.36, 0.18, 0.05), Vector3(bx, 0.78, 4.12), 0.0)
	for sx: float in [-0.96, 0.96]:
		k.glow(Color("#d41818"), 0.34, false)
		k.box(Vector3(0.24, 0.12, 0.05), Vector3(sx, 0.96, 4.13), 0.0)


# ==============================================================================
# 21. baggage_tug_a : 공항 수하물 견인차와 수레 3칸 편성 (약 1.75 x 1.92 x 11.8 m, 앞 -Z)
#     저상 공항 견인차(앞) + 연결봉 + 지붕 있는 수하물 수레 3칸(가방 가득 적재)
#     삼각형 목표: LOD 0 3,600~6,200 / LOD 1 <= 25% / LOD 2 <= 280
# ==============================================================================
static func _baggage_cart(k: MeshKit, cz: float, cart_idx: int) -> void:
	var cw: float = 1.56
	var cl: float = 2.38
	var y_deck: float = 0.36
	var y_roof: float = 1.78
	var dark := Color("#2a2f36")
	var steel_c := Color("#889098")

	if k.lod >= 2:
		k.iron()
		k.box(Vector3(cw, 0.24, cl), Vector3(0, 0.28, cz), 0.0)
		_smooth_paint(k, Color("#566674"), 0.48, 0.15, 0.18)
		k.box(Vector3(cw - 0.22, 0.88, cl - 0.30), Vector3(0, 0.84, cz), 0.0)
		_smooth_paint(k, Color("#cfd5da"), 0.42, 0.35, 0.18)
		k.box(Vector3(cw + 0.06, 0.10, cl + 0.08), Vector3(0, y_roof, cz), 0.0)
		return

	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 0.66, 0.19, cz - 0.78, 0.19, 0.14, s)
			_ind_wheel(k, s * 0.66, 0.19, cz + 0.78, 0.19, 0.14, s)
		_smooth_paint(k, steel_c, 0.42, 0.68, 0.26)
		k.box(Vector3(cw, 0.10, cl), Vector3(0, y_deck, cz), 0.0)
		for sx: float in [-0.72, 0.72]:
			for sz: float in [-1.08, 1.08]:
				k.box(Vector3(0.055, y_roof - y_deck, 0.055), Vector3(sx, (y_deck + y_roof) * 0.5, cz + sz), 0.0)
		_smooth_paint(k, Color("#dce0e4"), 0.36, 0.30, 0.16)
		k.box(Vector3(cw + 0.08, 0.08, cl + 0.10), Vector3(0, y_roof, cz), 0.0)
		k.livery(1, 0.42, 0.0, 0.14)
		k.box(Vector3(cw + 0.06, 0.18, cl + 0.04), Vector3(0, y_roof - 0.12, cz), 0.0)
		# 짐 덩어리 2개
		_suitcase(k, Vector3(-0.22, y_deck + 0.32, cz - 0.32), Vector3(0.86, 0.52, 1.08), 0.05, Color("#2f4c68"), false)
		_suitcase(k, Vector3(0.24, y_deck + 0.30, cz + 0.46), Vector3(0.82, 0.48, 0.96), -0.06, Color("#8c4434"), false)
		return

	# LOD 0
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 0.66, 0.19, cz - 0.78, 0.19, 0.14, s, Color("#b8bec4"), 5)
		_ind_wheel(k, s * 0.66, 0.19, cz + 0.78, 0.19, 0.14, s, Color("#b8bec4"), 5)
	# 강철 바닥 데크 + 앞·뒤 고무 완충 범퍼 + 측면 안전 턱
	_smooth_paint(k, dark, 0.48, 0.62, 0.32)
	k.box(Vector3(cw, 0.09, cl), Vector3(0, y_deck, cz), 0.0)
	k.steel()
	k.box(Vector3(cw - 0.10, 0.04, cl - 0.10), Vector3(0, y_deck + 0.06, cz), 0.0)
	# 네 모서리 기둥 + 앞/뒤 막힌 격벽 + 측면 낙하 방지 바 + 지붕 + 회사 색 비가림막 자락
	_smooth_paint(k, steel_c, 0.38, 0.72, 0.24)
	for sx: float in [-0.73, 0.73]:
		for sz: float in [-1.12, 1.12]:
			k.box(Vector3(0.055, y_roof - y_deck, 0.055), Vector3(sx, (y_deck + y_roof) * 0.5, cz + sz), 0.0)
		# 측면 낙하 방지 레일 2줄
		k.box(Vector3(0.03, 0.04, cl - 0.12), Vector3(sx, y_deck + 0.24, cz), 0.0)
		k.box(Vector3(0.03, 0.04, cl - 0.12), Vector3(sx, y_deck + 0.52, cz), 0.0)
	# 앞/뒤 단부 철판 격벽
	_smooth_paint(k, Color("#cfd5da"), 0.42, 0.38, 0.22)
	for sz: float in [-1.14, 1.14]:
		k.box(Vector3(cw - 0.08, y_roof - y_deck - 0.12, 0.05), Vector3(0, (y_deck + y_roof) * 0.5, cz + sz), 0.0)
	# 완만한 경사 아치형 지붕 + 회사 색 측면 커튼 띠
	_smooth_paint(k, Color("#dfe4e8"), 0.34, 0.30, 0.16)
	k.loft([
		[Vector3(-0.82, y_roof - 0.02, cz - 1.24), Vector3(0.82, y_roof - 0.02, cz - 1.24), Vector3(0.55, y_roof + 0.09, cz - 1.24), Vector3(-0.55, y_roof + 0.09, cz - 1.24)],
		[Vector3(-0.82, y_roof - 0.02, cz + 1.24), Vector3(0.82, y_roof - 0.02, cz + 1.24), Vector3(0.55, y_roof + 0.09, cz + 1.24), Vector3(-0.55, y_roof + 0.09, cz + 1.24)],
	], true, true, true, 0.5)
	k.livery(1, 0.44, 0.0, 0.14)
	for sx: float in [-0.79, 0.79]:
		k.box(Vector3(0.035, 0.24, cl + 0.02), Vector3(sx, y_roof - 0.14, cz), 0.0)

	# 수레 내부 가득 실린 다양한 색상의 여행 가방 5~6개(칸마다 배치 다르게)
	var bag_pal: Array = [
		Color("#2b4c6b"), Color("#943430"), Color("#44684a"),
		Color("#c48f2a"), Color("#56466b"), Color("#6d452c"),
	]
	var off: int = cart_idx * 2
	_suitcase(k, Vector3(-0.34, y_deck + 0.24, cz - 0.56), Vector3(0.62, 0.32, 0.78), 0.08, bag_pal[(off + 0) % 6], false)
	_suitcase(k, Vector3(0.32, y_deck + 0.24, cz - 0.44), Vector3(0.58, 0.34, 0.74), -0.10, bag_pal[(off + 1) % 6], false)
	_suitcase(k, Vector3(-0.28, y_deck + 0.25, cz + 0.48), Vector3(0.64, 0.34, 0.80), -0.06, bag_pal[(off + 2) % 6], false)
	_suitcase(k, Vector3(0.34, y_deck + 0.23, cz + 0.54), Vector3(0.56, 0.30, 0.72), 0.12, bag_pal[(off + 3) % 6], false)
	_suitcase(k, Vector3(0.04, y_deck + 0.56, cz - 0.18), Vector3(0.76, 0.32, 0.62), 0.14, bag_pal[(off + 4) % 6], true)
	if cart_idx != 1:
		_suitcase(k, Vector3(-0.14, y_deck + 0.56, cz + 0.52), Vector3(0.64, 0.28, 0.56), -0.16, bag_pal[(off + 5) % 6], true)


static func _baggage_tug_a(k: MeshKit) -> void:
	# 전체 중심 Z = 0 기준: 앞 견인차(Z: -5.85..-3.15), 수레 1(-1.45), 수레 2(+1.45), 수레 3(+4.35)
	var tug_z: float = -4.55
	var dark := Color("#22262c")
	var white_col := Color("#e6e8e4")
	var safety_y := Color("#dca01c")

	# LOD 2 (<= 240 tris)
	if k.lod >= 2:
		k.livery(1, 0.36, 0.12, 0.18)
		k.box(Vector3(1.56, 0.82, 2.55), Vector3(0, 0.62, tug_z), 0.0)
		k.glass()
		k.box(Vector3(1.42, 0.76, 1.32), Vector3(0, 1.38, tug_z + 0.10), 0.0)
		for ci: int in range(3):
			_baggage_cart(k, -1.45 + float(ci) * 2.90, ci)
		return

	# LOD 1 (~880 tris)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 0.66, 0.31, tug_z - 0.78, 0.31, 0.22, s)
			_ind_wheel(k, s * 0.68, 0.34, tug_z + 0.72, 0.34, 0.26, s)
		k.rubber()
		k.box(Vector3(1.66, 0.24, 2.74), Vector3(0, 0.42, tug_z), 0.0)
		k.livery(1, 0.34, 0.12, 0.18)
		k.box(Vector3(1.54, 0.62, 2.50), Vector3(0, 0.74, tug_z), 0.0)
		k.glass()
		k.box(Vector3(1.36, 0.72, 1.24), Vector3(0, 1.40, tug_z + 0.10), 0.0)
		_smooth_paint(k, white_col, 0.34, 0.08, 0.12)
		k.box(Vector3(1.46, 0.10, 1.36), Vector3(0, 1.80, tug_z + 0.10), 0.0)
		k.glow(Color("#ff9d18"), 0.88, true)
		k.cyl(0.07, 0.14, Vector3(0, 1.92, tug_z + 0.10), "y", 6)
		for ci: int in range(3):
			var cz: float = -1.45 + float(ci) * 2.90
			k.iron()
			k.box(Vector3(0.08, 0.06, 0.62), Vector3(0, 0.36, cz - 1.45), 0.0)
			_baggage_cart(k, cz, ci)
		return

	# ----- LOD 0 (~4,450 tris) -----
	# 1) 앞쪽 공항 수하물 견인 트랙터 (Tug)
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 0.68, 0.31, tug_z - 0.78, 0.31, 0.22, s, Color("#c2c8ce"), 6)
		_ind_wheel(k, s * 0.70, 0.34, tug_z + 0.74, 0.34, 0.26, s, Color("#c2c8ce"), 6)
	# 둘레 검정 중장비 고무 범퍼 + 낮은 섀시
	k.rubber()
	k.box(Vector3(1.68, 0.24, 2.78), Vector3(0, 0.42, tug_z), 0.015)
	# 경사 노즈 본넷 + 측면 차체(회사 색) + 흰색 상부 허리 띠
	k.livery(1, 0.32, 0.14, 0.18)
	k.loft([
		[Vector3(-0.76, 0.50, tug_z - 1.32), Vector3(0.76, 0.50, tug_z - 1.32), Vector3(0.70, 0.92, tug_z - 1.32), Vector3(-0.70, 0.92, tug_z - 1.32)],
		[Vector3(-0.78, 0.50, tug_z - 0.42), Vector3(0.78, 0.50, tug_z - 0.42), Vector3(0.76, 1.06, tug_z - 0.42), Vector3(-0.76, 1.06, tug_z - 0.42)],
		[Vector3(-0.78, 0.50, tug_z + 1.26), Vector3(0.78, 0.50, tug_z + 1.26), Vector3(0.76, 1.06, tug_z + 1.26), Vector3(-0.76, 1.06, tug_z + 1.26)],
	], true, true, true, 0.45)
	_smooth_paint(k, white_col, 0.34, 0.08, 0.12)
	k.box(Vector3(1.60, 0.12, 2.50), Vector3(0, 0.96, tug_z + 0.02), 0.0)
	# 앞면 전조등 + 그릴 + 뒤쪽 견인 히치 + 후미등
	_smooth_paint(k, dark, 0.48, 0.50, 0.26)
	k.box(Vector3(0.92, 0.24, 0.06), Vector3(0, 0.72, tug_z - 1.34), 0.0)
	for sx: float in [-0.56, 0.56]:
		k.glow(Color("#fff2d4"), 0.90, true)
		k.box(Vector3(0.20, 0.12, 0.05), Vector3(sx, 0.74, tug_z - 1.35), 0.0)
		k.glow(Color("#d41818"), 0.34, false)
		k.box(Vector3(0.18, 0.10, 0.05), Vector3(sx, 0.82, tug_z + 1.28), 0.0)

	# 견인차 반개방형 캐빈(오목 유리 + 4개 강철 기둥 + 흰 지붕 + 주황 경광등)
	k.glass()
	k.box(Vector3(1.26, 0.68, 1.18), Vector3(0, 1.40, tug_z + 0.14), 0.0)
	_smooth_paint(k, dark, 0.44, 0.55, 0.26)
	for sx: float in [-0.66, 0.66]:
		_beam(k, Vector3(sx, 1.04, tug_z - 0.50), Vector3(sx, 1.76, tug_z - 0.34), 0.09, 0.09)
		_beam(k, Vector3(sx, 1.04, tug_z + 0.80), Vector3(sx, 1.76, tug_z + 0.74), 0.09, 0.09)
	_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
	k.box(Vector3(1.48, 0.10, 1.32), Vector3(0, 1.79, tug_z + 0.18), 0.015)
	# 경광등 + 측면 안전 줄무늬
	k.iron()
	k.cyl(0.065, 0.04, Vector3(0, 1.86, tug_z + 0.18), "y", 8)
	k.glow(Color("#ff9d18"), 0.90, true)
	k.cyl(0.060, 0.13, Vector3(0, 1.94, tug_z + 0.18), "y", 8)
	for i: int in range(4):
		_smooth_paint(k, safety_y if i % 2 == 0 else dark, 0.46, 0.08, 0.20)
		k.box(Vector3(0.32, 0.14, 0.04), Vector3(-0.48 + float(i) * 0.32, 0.60, tug_z + 1.28), 0.0)

	# 2) 삼각 A자 견인 연결봉 3조 + 수하물 수레 3칸
	for ci: int in range(3):
		var cz: float = -1.45 + float(ci) * 2.90
		var z_prev: float = (tug_z + 1.32) if ci == 0 else (cz - 2.90 + 1.18)
		var z_curr: float = cz - 1.16
		k.iron()
		_rod(k, Vector3(0, 0.38, z_prev), Vector3(-0.34, 0.34, z_curr), 0.024, 6)
		_rod(k, Vector3(0, 0.38, z_prev), Vector3(0.34, 0.34, z_curr), 0.024, 6)
		k.steel()
		k.cyl(0.045, 0.12, Vector3(0, 0.38, z_prev), "y", 7)
		_baggage_cart(k, cz, ci)


# ==============================================================================
# 22. stairs_truck_a : 공항 자주식 승객 탑승 계단차 (약 2.48 x 4.95 x 7.55 m, 앞 -Z)
#     저상 섀시·유압 아우트리거 + 소형 운전석 + 경사 승객 계단 16단 + 상부 도킹 플랫폼·캐노피
#     삼각형 목표: LOD 0 3,500~5,800 / LOD 1 <= 25% / LOD 2 <= 250
# ==============================================================================
static func _stairs_truck_a(k: MeshKit) -> void:
	var white_col := Color("#eaede9")
	var dark := Color("#23272e")
	var safety_y := Color("#e0a61c")
	var step_col := Color("#464d54")

	var y_plat: float = 3.72       # 항공기 출입문 높이 탑승 플랫폼
	var z_plat_f: float = -3.65    # 앞쪽 항공기 접안 끝단(-Z)
	var z_plat_b: float = -2.15
	var z_foot: float = 3.55       # 뒤쪽 승객 탑승 입구(+Z)
	var st_w: float = 1.62         # 계단 폭

	# LOD 2 (<= 220 tris)
	if k.lod >= 2:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 0.98, 0.40, -1.90, 0.40, 0.28, s)
			_ind_wheel(k, s * 0.98, 0.40, 2.05, 0.40, 0.28, s)
		_smooth_paint(k, white_col, 0.38, 0.10, 0.14)
		k.box(Vector3(2.26, 0.65, 6.20), Vector3(0, 0.72, 0.05), 0.0)
		k.glass()
		k.box(Vector3(1.10, 0.85, 1.45), Vector3(-0.56, 1.48, -1.85), 0.0)
		# 경사 계단 본체 + 상부 플랫폼
		_smooth_paint(k, white_col, 0.36, 0.10, 0.14)
		_beam(k, Vector3(0, 0.55, z_foot), Vector3(0, y_plat - 0.10, z_plat_b), st_w + 0.16, 1.05)
		k.box(Vector3(st_w + 0.34, 1.05, z_plat_b - z_plat_f), Vector3(0, y_plat + 0.42, (z_plat_f + z_plat_b) * 0.5), 0.0)
		return

	# LOD 1 (~680 tris, <= 18% of LOD 0)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			_ind_wheel(k, s * 1.00, 0.40, -1.90, 0.40, 0.28, s)
			_ind_wheel(k, s * 1.00, 0.40, 2.05, 0.40, 0.28, s)
		_smooth_paint(k, dark, 0.48, 0.62, 0.30)
		k.box(Vector3(2.16, 0.42, 6.35), Vector3(0, 0.62, 0.05), 0.0)
		_smooth_paint(k, white_col, 0.34, 0.10, 0.12)
		k.box(Vector3(2.28, 0.48, 6.10), Vector3(0, 0.92, 0.05), 0.0)
		# 저상 운전석(전방 좌측 -X)
		k.box(Vector3(1.16, 1.06, 1.72), Vector3(-0.56, 1.56, -2.00), 0.0)
		k.glass()
		k.box(Vector3(1.04, 0.64, 1.15), Vector3(-0.56, 1.72, -2.30), 0.0)
		# 경사 계단 + 좌/우 측벽 + 회사 색 띠 + 상부 플랫폼 + 지붕 캐노피
		_smooth_paint(k, step_col, 0.62, 0.35, 0.24)
		_beam(k, Vector3(0, 0.28, z_foot), Vector3(0, y_plat - 0.08, z_plat_b), st_w, 0.24)
		for s: float in [-1.0, 1.0]:
			_smooth_paint(k, white_col, 0.34, 0.10, 0.12)
			_beam(k, Vector3(s * (st_w * 0.5 + 0.08), 0.80, z_foot), Vector3(s * (st_w * 0.5 + 0.08), y_plat + 0.48, z_plat_b), 0.14, 1.15)
			k.livery(1, 0.32, 0.12, 0.12)
			_beam(k, Vector3(s * (st_w * 0.5 + 0.16), 0.78, z_foot - 0.15), Vector3(s * (st_w * 0.5 + 0.16), y_plat + 0.45, z_plat_b + 0.10), 0.04, 0.26)
			k.box(Vector3(0.14, 1.12, z_plat_b - z_plat_f), Vector3(s * (st_w * 0.5 + 0.12), y_plat + 0.52, (z_plat_f + z_plat_b) * 0.5), 0.0)
		_smooth_paint(k, step_col, 0.62, 0.35, 0.24)
		k.box(Vector3(st_w + 0.22, 0.20, z_plat_b - z_plat_f), Vector3(0, y_plat - 0.04, (z_plat_f + z_plat_b) * 0.5), 0.0)
		k.glass()
		k.box(Vector3(st_w + 0.30, 0.10, 2.20), Vector3(0, y_plat + 1.18, -2.65), 0.0)
		k.glow(Color("#ff9d18"), 0.88, true)
		k.cyl(0.07, 0.14, Vector3(-0.56, 2.20, -2.05), "y", 6)
		return

	# ----- LOD 0 (~4,250 tris) -----
	# 1) 4륜 공항 섀시 + 4개 전개된 노란 유압 아우트리거 지지발 + 저상 측면 스커트
	for s: float in [-1.0, 1.0]:
		_ind_wheel(k, s * 1.02, 0.41, -1.92, 0.41, 0.28, s, Color("#c4cbd2"), 6)
		_ind_wheel(k, s * 1.02, 0.41, 2.08, 0.41, 0.28, s, Color("#c4cbd2"), 6)
	_smooth_paint(k, dark, 0.48, 0.62, 0.32)
	k.box(Vector3(2.10, 0.36, 6.45), Vector3(0, 0.64, 0.05), 0.0)
	# 앞/뒤 차체 흰색 스커트 + 노랑/검정 범퍼 + 전조등/후미등
	_smooth_paint(k, white_col, 0.34, 0.08, 0.12)
	k.box(Vector3(2.32, 0.46, 2.95), Vector3(0, 0.90, 0.08), 0.015)
	k.box(Vector3(2.32, 0.46, 1.35), Vector3(0, 0.90, -2.72), 0.015)
	# 전개된 유압 아우트리거(Stabilizer Jacks) 4개 (바닥에 단단히 닿음)
	for sx: float in [-1.14, 1.14]:
		for sz: float in [-2.85, 2.75]:
			_smooth_paint(k, safety_y, 0.42, 0.22, 0.22)
			k.box(Vector3(0.20, 0.64, 0.20), Vector3(sx, 0.44, sz), 0.0)
			k.bright_steel()
			k.cyl(0.055, 0.38, Vector3(sx, 0.22, sz), "y", 7)
			k.iron()
			k.box(Vector3(0.34, 0.05, 0.34), Vector3(sx, 0.025, sz), 0.0)

	# 2) 전방 좌측(-X) 저상 운전석 캐빈 (계단 아래로 낮게 들어가 기체와 충돌 방지)
	var cx: float = -0.60
	var cz: float = -2.18
	_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
	k.box(Vector3(1.12, 0.56, 1.88), Vector3(cx, 1.18, cz), 0.015)
	k.box(Vector3(1.12, 0.12, 1.80), Vector3(cx, 2.14, cz + 0.04), 0.015)
	k.glass()
	k.box(Vector3(0.96, 0.66, 1.54), Vector3(cx, 1.76, cz - 0.02), 0.0)
	_smooth_paint(k, dark, 0.44, 0.55, 0.26)
	for dx: float in [-0.50, 0.50]:
		for dz: float in [-0.82, 0.80]:
			k.box(Vector3(0.11, 0.70, 0.12), Vector3(cx + dx, 1.76, cz + dz), 0.0)
	# 운전석 전조등 + 경광등 + 우측 유압 리프트 지지 프레임(계단 받침)
	for sx: float in [-0.94, 0.94]:
		k.glow(Color("#fff2d4"), 0.90, true)
		k.box(Vector3(0.24, 0.12, 0.05), Vector3(sx, 0.86, -3.41), 0.0)
		k.glow(Color("#d41818"), 0.32, false)
		k.box(Vector3(0.20, 0.10, 0.05), Vector3(sx, 0.78, 3.28), 0.0)
	k.glow(Color("#ff9d18"), 0.88, true)
	k.cyl(0.065, 0.13, Vector3(cx, 2.27, cz + 0.32), "y", 8)

	# 3) 계단 지지 강철 트러스 기둥 + 유압 승강 실린더 2조
	_smooth_paint(k, dark, 0.46, 0.64, 0.32)
	for sx: float in [-0.76, 0.76]:
		var z_up: float = -1.65 if sx > 0.0 else -0.75
		var y_up: float = 3.20 if sx > 0.0 else 2.55
		_beam(k, Vector3(sx, 0.82, -0.35), Vector3(sx, y_up, z_up), 0.16, 0.18)
		_beam(k, Vector3(sx, 0.82, 1.55), Vector3(sx, 1.72, 1.55), 0.14, 0.14)
	# 대형 승강 유압 실린더 2개
	for sx: float in [-0.54, 0.54]:
		k.iron()
		_rod(k, Vector3(sx, 0.82, 0.35), Vector3(sx, 1.75, -0.45), 0.085, 8)
		k.bright_steel()
		_rod(k, Vector3(sx, 1.75, -0.45), Vector3(sx, 2.75, -1.35), 0.055, 8)

	# 4) 경사 승객 계단 (양쪽 경사 스트링어 + 16개 미끄럼방지 디딤판 + 야간 계단 LED)
	_smooth_paint(k, dark, 0.46, 0.62, 0.30)
	for sx: float in [-st_w * 0.5, st_w * 0.5]:
		_beam(k, Vector3(sx, 0.24, z_foot), Vector3(sx, y_plat - 0.12, z_plat_b), 0.10, 0.30)
	# 계단 바닥 판 + 16개 개별 디딤판 + 앞쪽 노란 미끄럼 방지 띠
	var n_steps: int = 16
	for i: int in range(n_steps):
		var t: float = (float(i) + 0.5) / float(n_steps)
		var sy: float = lerpf(0.28, y_plat - 0.10, t)
		var sz: float = lerpf(z_foot - 0.12, z_plat_b + 0.12, t)
		_smooth_paint(k, step_col, 0.60, 0.35, 0.22)
		k.box(Vector3(st_w - 0.06, 0.06, 0.38), Vector3(0, sy, sz), 0.0)
		_smooth_paint(k, safety_y, 0.48, 0.05, 0.16)
		k.box(Vector3(st_w - 0.10, 0.02, 0.05), Vector3(0, sy + 0.032, sz + 0.16), 0.0)
	# 입구 바닥 경사 발판
	k.steel()
	k.box(Vector3(st_w + 0.16, 0.08, 0.36), Vector3(0, 0.08, z_foot + 0.14), 0.0)

	# 5) 계단 좌/우 폐쇄형 안전 측벽(회사 색 사선 띠 + 상부 투명 방풍 유리 + 스테인리스 손잡이 + 야간 LED)
	for s: float in [-1.0, 1.0]:
		var wx: float = s * (st_w * 0.5 + 0.07)
		_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
		_beam(k, Vector3(wx, 0.72, z_foot), Vector3(wx, y_plat + 0.38, z_plat_b), 0.11, 0.96)
		k.livery(1, 0.32, 0.12, 0.12)
		_beam(k, Vector3(wx + s * 0.06, 0.72, z_foot - 0.12), Vector3(wx + s * 0.06, y_plat + 0.38, z_plat_b + 0.10), 0.03, 0.24)
		# 스테인리스 상부 손잡이 봉
		k.bright_steel()
		_rod(k, Vector3(wx - s * 0.08, 1.24, z_foot), Vector3(wx - s * 0.08, y_plat + 0.92, z_plat_b), 0.026, 7)
		# 야간 계단 안내 LED 띠(내벽 쪽)
		k.glow(Color("#fff0c4"), 0.85, true)
		_beam(k, Vector3(wx - s * 0.06, 0.54, z_foot - 0.15), Vector3(wx - s * 0.06, y_plat + 0.20, z_plat_b + 0.15), 0.025, 0.045)

	# 6) 상부 항공기 도킹 플랫폼 (미끄럼방지 데크 + 두꺼운 검정 고무 접안 범퍼 + 좌/우 가드벽 + 아치형 비가림 캐노피)
	var plat_zc: float = (z_plat_f + z_plat_b) * 0.5
	var plat_l: float = z_plat_b - z_plat_f
	_smooth_paint(k, step_col, 0.60, 0.35, 0.22)
	k.box(Vector3(st_w + 0.28, 0.18, plat_l), Vector3(0, y_plat - 0.05, plat_zc), 0.0)
	# 항공기 동체 접촉 보호용 두꺼운 검정 고무 범퍼(앞쪽 끝 -Z)
	k.rubber()
	k.box(Vector3(st_w + 0.42, 0.22, 0.18), Vector3(0, y_plat - 0.04, z_plat_f - 0.08), 0.015)
	for s: float in [-1.0, 1.0]:
		var px: float = s * (st_w * 0.5 + 0.12)
		_smooth_paint(k, white_col, 0.32, 0.08, 0.12)
		k.box(Vector3(0.11, 1.04, plat_l), Vector3(px, y_plat + 0.48, plat_zc), 0.0)
		k.livery(1, 0.32, 0.12, 0.12)
		k.box(Vector3(0.03, 0.24, plat_l - 0.08), Vector3(px + s * 0.06, y_plat + 0.48, plat_zc), 0.0)
		k.rubber()
		k.box(Vector3(0.14, 1.12, 0.16), Vector3(px, y_plat + 0.52, z_plat_f - 0.06), 0.0)
		# 캐노피 지지 기둥(상부 플랫폼 + 계단 상반부 — 계단 측벽 속까지 단단히 삽입)
		k.steel()
		k.cyl(0.032, 1.25, Vector3(px, y_plat + 1.56, z_plat_f + 0.16), "y", 6)
		k.cyl(0.032, 1.25, Vector3(px, y_plat + 1.56, z_plat_b - 0.08), "y", 6)
		k.cyl(0.032, 2.02, Vector3(px, y_plat + 0.22, -0.55), "y", 6)
		_rod(k, Vector3(px, y_plat + 2.16, z_plat_f + 0.16), Vector3(px, y_plat + 2.16, z_plat_b - 0.08), 0.030, 6)
		_rod(k, Vector3(px, y_plat + 2.16, z_plat_b - 0.08), Vector3(px, y_plat + 1.22, -0.55), 0.030, 6)
	# 상부 투명 비가림 캐노피 지붕 + 플랫폼 야간 천장등
	k.glass()
	k.box(Vector3(st_w + 0.36, 0.05, plat_l + 0.10), Vector3(0, y_plat + 2.18, plat_zc), 0.0)
	_beam(k, Vector3(0, y_plat + 2.16, z_plat_b - 0.04), Vector3(0, y_plat + 1.22, -0.55), st_w + 0.34, 0.05)
	k.glow(Color("#fff2d4"), 0.88, true)
	k.box(Vector3(1.10, 0.05, 0.14), Vector3(0, y_plat + 2.12, plat_zc), 0.0)


# ==============================================================================
# 23. windsock_a : 공항 활주로 풍향계 (높이 약 6.3 m, 지면 원형 표식 지름 2.5 m)
#     원형 항공 지상 표식 + 테이퍼 강철 마스트 + 5단 주황/흰 줄무늬 자루 + 야간 조명·항공등
#     삼각형 목표: LOD 0 700~1,500 / LOD 1 <= 25% / LOD 2 <= 120
# ==============================================================================
static func _windsock_a(k: MeshKit) -> void:
	var orange := Color("#e0561c")
	var white := Color("#ecebe4")
	var mast_h: float = 5.85

	if k.lod >= 2:
		# LOD 2 (<= 100 tris)
		k.paint(Color("#96948c"), 0.86, 0.0, 0.38)
		k.box(Vector3(0.90, 0.14, 0.90), Vector3(0, 0.07, 0), 0.0)
		k.steel()
		k.cyl(0.08, mast_h, Vector3(0, mast_h * 0.5, 0), "y", 5)
		_smooth_paint(k, orange, 0.48, 0.0, 0.14)
		k.cone(0.36, 0.18, 2.25, Vector3(1.30, mast_h - 0.42, 0), "x", 6)
		k.glow(Color("#ff4638"), 0.88, true)
		k.box(Vector3(0.16, 0.18, 0.16), Vector3(0, mast_h + 0.32, 0), 0.0)
		return

	if k.lod == 1:
		# LOD 1 (~210 tris)
		k.paint(Color("#96948c"), 0.86, 0.0, 0.40)
		k.cyl(0.46, 0.14, Vector3(0, 0.07, 0), "y", 8)
		# 지상 원형 표식 링
		_smooth_paint(k, white, 0.52, 0.0, 0.22)
		_ring_loft(k, Vector3.ZERO, [
			Vector2(1.02, 0.01), Vector2(1.26, 0.01),
			Vector2(1.26, 0.05), Vector2(1.02, 0.05),
		], 10, 0.4)
		k.steel()
		k.cone(0.095, 0.052, mast_h, Vector3(0, mast_h * 0.5 + 0.10, 0), "y", 7)
		# 5단 줄무늬 자루(약간 처짐)
		for bi: int in range(5):
			var t0: float = float(bi) / 5.0
			var t1: float = float(bi + 1) / 5.0
			var p0 := Vector3(0.38 + t0 * 2.15, mast_h - 0.18 - t0 * t0 * 0.45, 0)
			var p1 := Vector3(0.38 + t1 * 2.15, mast_h - 0.18 - t1 * t1 * 0.45, 0)
			_smooth_paint(k, orange if bi % 2 == 0 else white, 0.48, 0.0, 0.14)
			_taper_rod(k, p0, p1, lerpf(0.38, 0.16, t0), lerpf(0.38, 0.16, t1), 7)
		k.glow(Color("#ff4638"), 0.90, true)
		k.ball(0.09, Vector3(0, mast_h + 0.46, 0), 6)
		return

	# ----- LOD 0 (~1,280 tris) -----
	# 1) 콘크리트 기초 패드 + 12분할 지상 항공 원형 표식 링(흰/주황 교차)
	k.paint(Color("#96948c"), 0.86, 0.0, 0.42)
	k.cyl(0.46, 0.16, Vector3(0, 0.08, 0), "y", 10)
	for si: int in range(12):
		var a: float = TAU * float(si) / 12.0
		_smooth_paint(k, white if si % 2 == 0 else orange, 0.50, 0.0, 0.20)
		k.at(Vector3(cos(a) * 1.18, 0.03, sin(a) * 1.18), Vector3(0, -a, 0))
		k.box(Vector3(0.24, 0.06, 0.52), Vector3.ZERO, 0.0)
		k.home()

	# 2) 경첩 플랜지 밑받침 + 테이퍼 아연도금 강관 마스트 + 주황/흰 경고 띠
	k.iron()
	k.box(Vector3(0.42, 0.06, 0.42), Vector3(0, 0.19, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.36, 0.22), Vector3(s * 0.14, 0.36, 0), 0.0)
	# 마스트 본체(하단 주황/흰 2단 경고 줄무늬 + 상단 강관)
	for seg_i: int in range(6):
		var y0: float = 0.22 + float(seg_i) * 0.94
		var y1: float = y0 + 0.94
		var r0: float = lerpf(0.095, 0.048, float(seg_i) / 6.0)
		var r1: float = lerpf(0.095, 0.048, float(seg_i + 1) / 6.0)
		if seg_i % 2 == 0:
			_smooth_paint(k, orange, 0.46, 0.12, 0.18)
		else:
			_smooth_paint(k, white, 0.46, 0.12, 0.18)
		k.cone(r0, r1, y1 - y0, Vector3(0, (y0 + y1) * 0.5, 0), "y", 10)

	# 3) 회전 요크·금속 입구 후프·4줄 연결 와이어 + 바람에 완만히 처진 5단 줄무늬 천 자루
	k.steel()
	k.cyl(0.075, 0.24, Vector3(0, mast_h - 0.10, 0), "y", 10)
	_rod(k, Vector3(0, mast_h - 0.10, 0), Vector3(0.36, mast_h - 0.14, 0), 0.022, 6)
	# 금속 입구 원형 후프 + 4줄 지지 와이어
	var mouth_c := Vector3(0.42, mast_h - 0.16, 0)
	for i: int in range(10):
		var a0: float = TAU * float(i) / 10.0
		var a1: float = TAU * float(i + 1) / 10.0
		_rod(k, mouth_c + Vector3(0, cos(a0) * 0.39, sin(a0) * 0.39), mouth_c + Vector3(0, cos(a1) * 0.39, sin(a1) * 0.39), 0.016, 5)
	for wi: int in range(4):
		var a: float = TAU * float(wi) / 4.0 + PI * 0.25
		_rod(k, Vector3(0.06, mast_h - 0.10, 0), mouth_c + Vector3(0, cos(a) * 0.39, sin(a) * 0.39), 0.010, 5)

	# 5단 주황/흰 줄무늬 풍향 자루(약간 처진 곡선 + 끝단 열림)
	for bi: int in range(5):
		var t0: float = float(bi) / 5.0
		var t1: float = float(bi + 1) / 5.0
		var p0 := Vector3(0.42 + t0 * 2.18, mast_h - 0.16 - t0 * t0 * 0.44, 0)
		var p1 := Vector3(0.42 + t1 * 2.18, mast_h - 0.16 - t1 * t1 * 0.44, 0)
		var r0: float = lerpf(0.38, 0.16, t0)
		var r1: float = lerpf(0.38, 0.16, t1)
		_smooth_paint(k, orange if bi % 2 == 0 else white, 0.50, 0.0, 0.14)
		var dir: Vector3 = (p1 - p0).normalized()
		var side := Vector3(0, 0, 1)
		var up: Vector3 = side.cross(dir).normalized()
		var r_a: Array = []
		var r_b: Array = []
		for j: int in range(12):
			var a: float = TAU * float(j) / 12.0
			var ca: float = cos(a)
			var sa: float = sin(a)
			r_a.append(p0 + (up * ca + side * sa) * r0)
			r_b.append(p1 + (up * ca + side * sa) * r1)
		k.loft([r_a, r_b], true, false, false, 0.8)

	# 4) 상단 야간 투광등 2구(풍향 자루를 비춤) + 최정상 적색 항공 장애등
	k.steel()
	k.cyl(0.032, 0.62, Vector3(0, mast_h + 0.30, 0), "y", 8)
	for sz: float in [-0.36, 0.36]:
		_rod(k, Vector3(0, mast_h + 0.28, 0), Vector3(0.28, mast_h + 0.36, sz), 0.016, 5)
		k.iron()
		k.box(Vector3(0.14, 0.10, 0.12), Vector3(0.32, mast_h + 0.32, sz), 0.0)
		k.glow(Color("#fff2d4"), 0.88, true)
		k.box(Vector3(0.10, 0.05, 0.09), Vector3(0.34, mast_h + 0.26, sz), 0.0)
	k.glow(Color("#ff4638"), 0.92, true)
	k.ball(0.095, Vector3(0, mast_h + 0.64, 0), 8)


# ==============================================================================
# 24. radar_a : 공항 대형 감시 레이더 탑 (약 5.6 x 11.4 x 5.2 m)
#     지상 장비실 + X가새 철골 탑 + 원형 점검 데크·난간 + 대형 곡면 격자 레이더 접시 + IFF 바
#     삼각형 목표: LOD 0 3,500~6,200 / LOD 1 <= 25% / LOD 2 <= 300
# ==============================================================================
static func _radar_a(k: MeshKit) -> void:
	var white_col := Color("#e4e6e2")
	var orange_col := Color("#d8561e")
	var concrete_col := Color("#96948c")
	var steel_col := Color("#666e76")
	var dark := Color("#2a2f36")

	var y_sh_top: float = 2.65
	var y_deck: float = 7.35
	var y_dish: float = 9.45

	# ----- LOD 2 (<= 280 tris) -----
	if k.lod >= 2:
		k.paint(concrete_col, 0.86, 0.0, 0.40)
		k.box(Vector3(4.20, 0.22, 4.20), Vector3(0, 0.11, 0), 0.0)
		_smooth_paint(k, white_col, 0.46, 0.12, 0.22)
		k.box(Vector3(3.40, y_sh_top - 0.22, 3.40), Vector3(0, (0.22 + y_sh_top) * 0.5, 0), 0.0)
		_smooth_paint(k, orange_col, 0.48, 0.15, 0.24)
		k.cone(1.35, 0.92, y_deck - y_sh_top, Vector3(0, (y_sh_top + y_deck) * 0.5, 0), "y", 6)
		k.steel()
		k.cyl(2.05, 0.24, Vector3(0, y_deck, 0), "y", 8)
		_smooth_paint(k, white_col, 0.42, 0.20, 0.18)
		k.cyl(0.65, 1.25, Vector3(0, y_deck + 0.72, 0), "y", 6)
		# 대형 곡면 레이더 접시 단순화
		_smooth_paint(k, white_col, 0.40, 0.30, 0.18)
		k.box(Vector3(5.20, 2.25, 0.42), Vector3(0, y_dish, 0.25), 0.0)
		_smooth_paint(k, orange_col, 0.46, 0.15, 0.18)
		k.box(Vector3(3.60, 0.36, 0.24), Vector3(0, y_dish + 1.48, 0.10), 0.0)
		return

	# ----- LOD 1 (~780 tris, <= 20% of LOD 0) -----
	if k.lod == 1:
		k.paint(concrete_col, 0.86, 0.0, 0.42)
		k.box(Vector3(4.40, 0.22, 4.40), Vector3(0, 0.11, 0), 0.0)
		_smooth_paint(k, white_col, 0.46, 0.12, 0.22)
		k.box(Vector3(3.50, y_sh_top - 0.22, 3.50), Vector3(0, (0.22 + y_sh_top) * 0.5, 0), 0.0)
		k.livery(1, 0.40, 0.15, 0.18)
		k.box(Vector3(3.56, 0.24, 3.56), Vector3(0, y_sh_top - 0.24, 0), 0.0)
		# 4다리 격자 탑
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_smooth_paint(k, orange_col, 0.46, 0.25, 0.24)
				_beam(k, Vector3(sx * 1.28, y_sh_top, sz * 1.28), Vector3(sx * 0.82, y_deck, sz * 0.82), 0.18, 0.18)
		# 원형 데크 + 난간 링 + 회전 페데스탈
		k.steel()
		k.cyl(2.05, 0.18, Vector3(0, y_deck, 0), "y", 10)
		_ring_loft(k, Vector3(0, y_deck + 1.00, 0), [Vector2(1.96, -0.03), Vector2(2.02, -0.03), Vector2(2.02, 0.03), Vector2(1.96, 0.03)], 10, 0.5)
		_smooth_paint(k, white_col, 0.40, 0.22, 0.18)
		k.cyl(0.68, 1.15, Vector3(0, y_deck + 0.65, 0), "y", 10)
		# 대형 곡면 포물선 레이더 접시 (5단 꺾임) + IFF 바 + 피드혼
		var dx_pts: Array = [-2.65, -1.45, 0.0, 1.45, 2.65]
		var dz_pts: Array = [-0.55, 0.12, 0.36, 0.12, -0.55]
		_smooth_paint(k, white_col, 0.38, 0.32, 0.18)
		for i: int in range(4):
			_beam(k, Vector3(dx_pts[i], y_dish, dz_pts[i]), Vector3(dx_pts[i + 1], y_dish, dz_pts[i + 1]), 0.18, 2.25)
		k.iron()
		_rod(k, Vector3(0, y_dish - 0.55, 0.30), Vector3(0, y_dish, -1.45), 0.07, 6)
		k.box(Vector3(0.32, 0.32, 0.42), Vector3(0, y_dish, -1.55), 0.0)
		_smooth_paint(k, orange_col, 0.46, 0.18, 0.16)
		k.box(Vector3(3.80, 0.38, 0.26), Vector3(0, y_dish + 1.50, 0.15), 0.0)
		k.glow(Color("#ff4638"), 0.90, true)
		k.ball(0.11, Vector3(-1.85, y_dish + 1.82, 0.15), 6)
		k.ball(0.11, Vector3(1.85, y_dish + 1.82, 0.15), 6)
		return

	# ----- LOD 0 (~4,450 tris) -----
	# 1) 콘크리트 기초 패드 + 4모서리 안전 볼라드 + 지상 장비실(출입문·환기 루버·에어컨 실외기)
	k.paint(concrete_col, 0.86, 0.0, 0.44)
	k.box(Vector3(4.60, 0.22, 4.60), Vector3(0, 0.11, 0), 0.0)
	for sx: float in [-2.08, 2.08]:
		for sz: float in [-2.08, 2.08]:
			_smooth_paint(k, Color("#dca01c"), 0.46, 0.15, 0.22)
			k.cyl(0.08, 0.85, Vector3(sx, 0.64, sz), "y", 7)

	# 장비실 본체(3.5x2.45x3.5m) + 지붕 파라펫 + 회사 색 띠
	_smooth_paint(k, white_col, 0.46, 0.12, 0.22)
	k.box(Vector3(3.50, y_sh_top - 0.22, 3.50), Vector3(0, (0.22 + y_sh_top) * 0.5, 0), 0.0)
	_smooth_paint(k, dark, 0.46, 0.55, 0.28)
	k.box(Vector3(3.64, 0.14, 3.64), Vector3(0, y_sh_top + 0.05, 0), 0.0)
	k.livery(1, 0.38, 0.14, 0.18)
	k.box(Vector3(3.56, 0.22, 3.56), Vector3(0, y_sh_top - 0.26, 0), 0.0)
	# 앞면(-Z) 강철 보안 출입문 + 계단 + 벽부등
	k.iron()
	k.box(Vector3(1.06, 2.06, 0.10), Vector3(-0.65, 1.25, -1.75), 0.0)
	k.steel()
	k.box(Vector3(0.92, 1.94, 0.08), Vector3(-0.65, 1.25, -1.77), 0.0)
	k.lit_glass()
	k.box(Vector3(0.36, 0.42, 0.04), Vector3(-0.65, 1.78, -1.80), 0.0)
	_wall_lamp(k, Vector3(-0.65, 2.38, -1.75), Vector3(0, 0, -1))
	# 우측(+X) 대형 HVAC 냉각기 실외기 2기 + 좌측(-X) 환기 루버
	for hz: float in [-0.65, 0.65]:
		_smooth_paint(k, Color("#cfd5da"), 0.42, 0.35, 0.24)
		k.box(Vector3(0.54, 0.88, 0.92), Vector3(2.02, 0.88, hz), 0.0)
		k.iron()
		k.cyl(0.28, 0.06, Vector3(2.29, 0.92, hz), "x", 10)
	k.iron()
	for ly: float in [1.15, 1.45, 1.75]:
		k.box(Vector3(0.08, 0.14, 1.25), Vector3(-1.77, ly, 0.0), 0.0)

	# 2) 항공 장애 주황/흰 교차 도장 4다리 X가새 철골 탑 (y = 2.65..7.35) + 안전 케이지 사다리
	var t_bands: int = 3
	for bi: int in range(t_bands):
		var t0: float = float(bi) / float(t_bands)
		var t1: float = float(bi + 1) / float(t_bands)
		var y0: float = lerpf(y_sh_top, y_deck - 0.10, t0)
		var y1: float = lerpf(y_sh_top, y_deck - 0.10, t1)
		var r0: float = lerpf(1.32, 0.86, t0)
		var r1: float = lerpf(1.32, 0.86, t1)
		_smooth_paint(k, orange_col if bi % 2 == 0 else white_col, 0.44, 0.30, 0.22)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_beam(k, Vector3(sx * r0, y0, sz * r0), Vector3(sx * r1, y1, sz * r1), 0.16, 0.16)
		# 각 단 수평 보 + 4면 X가새
		for sz: float in [-1.0, 1.0]:
			_beam(k, Vector3(-r1, y1, sz * r1), Vector3(r1, y1, sz * r1), 0.11, 0.11)
			_beam(k, Vector3(-r0, y0, sz * r0), Vector3(r1, y1, sz * r1), 0.075, 0.075)
			_beam(k, Vector3(r0, y0, sz * r0), Vector3(-r1, y1, sz * r1), 0.075, 0.075)
		for sx: float in [-1.0, 1.0]:
			_beam(k, Vector3(sx * r1, y1, -r1), Vector3(sx * r1, y1, r1), 0.11, 0.11)
			_beam(k, Vector3(sx * r0, y0, -r0), Vector3(sx * r1, y1, r1), 0.075, 0.075)
			_beam(k, Vector3(sx * r0, y0, r0), Vector3(sx * r1, y1, -r1), 0.075, 0.075)
	# 중앙 원통 도파관 케이블 덕트 + 뒤쪽(+Z) 등반 사다리·케이지
	k.steel()
	k.cyl(0.22, y_deck - y_sh_top, Vector3(0, (y_sh_top + y_deck) * 0.5, 0), "y", 10)
	k.iron()
	var lad_z: float = 1.48
	for sx: float in [-0.20, 0.20]:
		k.cyl(0.020, y_deck - y_sh_top + 0.90, Vector3(sx, (y_sh_top + y_deck) * 0.5 + 0.45, lad_z), "y", 6)
	for ri: int in range(12):
		var ry: float = y_sh_top + 0.35 + float(ri) * 0.40
		_rod(k, Vector3(-0.20, ry, lad_z), Vector3(0.20, ry, lad_z), 0.014, 5)
	for hi: int in range(4):
		var hy: float = y_sh_top + 1.45 + float(hi) * 0.92
		for si: int in range(5):
			var a0: float = float(si) * PI / 5.0
			var a1: float = float(si + 1) * PI / 5.0
			_rod(k, Vector3(cos(a0) * 0.34, hy, lad_z + 0.24 + sin(a0) * 0.34), Vector3(cos(a1) * 0.34, hy, lad_z + 0.24 + sin(a1) * 0.34), 0.014, 5)

	# 3) 원형 상부 점검 갤러리 데크(반지름 2.1m) + 방사형 보강 브래킷 + 원형 2단 난간
	_smooth_paint(k, steel_col, 0.44, 0.68, 0.28)
	k.cyl(2.10, 0.16, Vector3(0, y_deck, 0), "y", 16)
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		_beam(k, Vector3(cos(a) * 0.90, y_deck - 0.85, sin(a) * 0.90), Vector3(cos(a) * 1.98, y_deck - 0.08, sin(a) * 1.98), 0.09, 0.09)
		k.cyl(0.024, 1.05, Vector3(cos(a) * 2.02, y_deck + 0.56, sin(a) * 2.02), "y", 6)
	_smooth_paint(k, Color("#dca01c"), 0.44, 0.20, 0.20)
	_ring_loft(k, Vector3(0, y_deck + 1.06, 0), [Vector2(1.98, -0.026), Vector2(2.05, -0.026), Vector2(2.05, 0.026), Vector2(1.98, 0.026)], 16, 0.6)
	_ring_loft(k, Vector3(0, y_deck + 0.56, 0), [Vector2(1.99, -0.018), Vector2(2.04, -0.018), Vector2(2.04, 0.018), Vector2(1.99, 0.018)], 16, 0.6)

	# 4) 회전 페데스탈 터렛 하우징(Lathe) + 대형 곡면 격자 포물선 레이더 접시(5.6m x 2.35m)
	_smooth_paint(k, white_col, 0.36, 0.20, 0.18)
	k.lathe([
		[y_deck + 0.08, 0.84], [y_deck + 0.26, 0.84], [y_deck + 0.36, 0.66],
		[y_deck + 1.08, 0.64], [y_deck + 1.24, 0.78], [y_deck + 1.48, 0.52],
	], Vector3.ZERO, "y", 14, 0.45)
	_smooth_paint(k, dark, 0.46, 0.62, 0.26)
	k.box(Vector3(1.45, 0.46, 0.92), Vector3(0, y_deck + 1.38, 0.12), 0.0)

	# 대형 포물선 곡면 반사경 접시 (가로 5.5m, 세로 2.35m, 앞쪽 -Z를 향해 오목하게 굽은 주황/흰 리브 격자)
	var cols: int = 12
	var rows: int = 5
	var dish_w: float = 5.50
	var dish_h: float = 2.35
	var dish_pt := func(u: float, v: float) -> Vector3:
		# u in [-1..1], v in [-1..1]
		var px: float = u * (dish_w * 0.5)
		var py: float = y_dish + v * (dish_h * 0.5)
		# 포물선 깊이: 중앙이 뒤(+0.42), 좌우·상하 끝단이 앞(-Z)으로 감싸짐
		var pz: float = 0.45 - 0.82 * (u * u) - 0.24 * (v * v)
		return Vector3(px, py, pz)

	# 세로 곡면 리브 13줄 (가장자리는 주황색, 내부는 흰색 격자)
	for ci: int in range(cols + 1):
		var u: float = -1.0 + 2.0 * float(ci) / float(cols)
		var is_edge: bool = (ci == 0 or ci == cols)
		_smooth_paint(k, orange_col if is_edge else white_col, 0.38, 0.35, 0.16)
		var thick: float = 0.085 if is_edge else 0.042
		for ri: int in range(rows):
			var v0: float = -1.0 + 2.0 * float(ri) / float(rows)
			var v1: float = -1.0 + 2.0 * float(ri + 1) / float(rows)
			_beam(k, dish_pt.call(u, v0), dish_pt.call(u, v1), thick, thick * 1.4)
	# 가로 곡면 레일 6줄 (상·하 외곽 테두리는 두껍고 주황색)
	for ri: int in range(rows + 1):
		var v: float = -1.0 + 2.0 * float(ri) / float(rows)
		var is_edge: bool = (ri == 0 or ri == rows)
		_smooth_paint(k, orange_col if is_edge else white_col, 0.38, 0.35, 0.16)
		var thick: float = 0.090 if is_edge else 0.040
		for ci: int in range(cols):
			var u0: float = -1.0 + 2.0 * float(ci) / float(cols)
			var u1: float = -1.0 + 2.0 * float(ci + 1) / float(cols)
			_beam(k, dish_pt.call(u0, v), dish_pt.call(u1, v), thick, thick * 1.3)

	# 접시 후면 삼각 지지 트러스 + 전방 3다리 피드혼(Feed Horn) 암
	_smooth_paint(k, steel_col, 0.42, 0.68, 0.24)
	var hub_back := Vector3(0, y_dish - 0.10, 0.92)
	k.box(Vector3(0.62, 0.56, 0.45), hub_back, 0.0)
	_beam(k, Vector3(0, y_deck + 1.45, 0.20), hub_back, 0.28, 0.28)
	for su: float in [-0.75, 0.0, 0.75]:
		for sv: float in [-0.75, 0.75]:
			_rod(k, hub_back, dish_pt.call(su, sv), 0.045, 6)
	# 전방 초점 피드혼(Feed Horn) + 3개 지지대
	var feed_p := Vector3(0, y_dish - 0.12, -1.68)
	k.iron()
	_rod(k, Vector3(0, y_deck + 1.48, -0.10), feed_p, 0.062, 7)
	_rod(k, dish_pt.call(-0.42, 0.75), feed_p, 0.036, 6)
	_rod(k, dish_pt.call(0.42, 0.75), feed_p, 0.036, 6)
	_smooth_paint(k, orange_col, 0.42, 0.25, 0.14)
	k.box(Vector3(0.38, 0.34, 0.46), feed_p, 0.0)
	k.bright_steel()
	k.cone(0.18, 0.10, 0.22, feed_p + Vector3(0, 0, 0.28), "z", 8)

	# 5) 상단 보조 감시 레이더(IFF 바 안테나) + 양 끝 적색 야간 항공 경고등
	_smooth_paint(k, dark, 0.46, 0.60, 0.24)
	for sx: float in [-0.85, 0.85]:
		k.box(Vector3(0.12, 0.56, 0.12), Vector3(sx, y_dish + 1.38, 0.22), 0.0)
	_smooth_paint(k, white_col, 0.34, 0.18, 0.14)
	k.box(Vector3(4.10, 0.40, 0.24), Vector3(0, y_dish + 1.72, 0.20), 0.0)
	_smooth_paint(k, orange_col, 0.44, 0.12, 0.14)
	for sx: float in [-1.65, 0.0, 1.65]:
		k.box(Vector3(0.55, 0.42, 0.26), Vector3(sx, y_dish + 1.72, 0.20), 0.0)
	# 양 끝 항공등 + 점검 데크 안전등
	for sx: float in [-1.96, 1.96]:
		k.iron()
		k.cyl(0.025, 0.32, Vector3(sx, y_dish + 2.04, 0.20), "y", 6)
		k.glow(Color("#ff4638"), 0.92, true)
		k.ball(0.105, Vector3(sx, y_dish + 2.24, 0.20), 8)


# ==============================================================================
# 25. hangar_small_a : 공항 소형 격납고 (정확히 16.0 x 14.0 m, 높이 약 7.8 m, 앞 -Z)
#     아치형 골판 강철 지붕 + 외측 아치 리브 + 부분 개방 미닫이 격납고 문 + 오목 내부 격납실
#     삼각형 목표: LOD 0 3,800~6,800 / LOD 1 <= 25% / LOD 2 <= 320
# ==============================================================================
static func _hangar_small_a(k: MeshKit) -> void:
	# 전체 부지 정확히 16.0 x 14.0 m (X: -8.0..+8.0, Z: -7.0..+7.0)
	# 건물 본체: 폭 14.2m(X: -7.1..+7.1), 깊이 12.0m(Z: -5.5..+6.5) -> 차양·설비함·처마 포함 정확히 16x14m 안!
	var bw: float = 14.20
	var hw: float = bw * 0.5          # 7.10
	var z0: float = -5.50             # 앞벽(-Z)
	var z1: float = 6.50              # 뒷벽(+Z)
	var zc: float = (z0 + z1) * 0.5   # +0.50
	var bd: float = z1 - z0           # 12.00

	var y_slab: float = 0.14
	var y_kick: float = 1.35
	var y_eave: float = 5.05
	var y_apex: float = 7.45

	var concrete_col := Color("#9b9991")
	var wall_col := Color("#b8c0c6")      # 골판 강판 (metal 0.26, rough 0.52)
	var roof_col := Color("#6b747c")      # 어두운 아연 골판 지붕
	var trim_col := Color("#2a323a")
	var safety_y := Color("#dca01c")

	# ----- LOD 2 (<= 280 tris) -----
	if k.lod >= 2:
		k.paint(concrete_col, 0.88, 0.0, 0.40)
		k.box(Vector3(16.00, y_slab, 14.00), Vector3(0, y_slab * 0.5, 0), 0.0)
		k.paint(wall_col, 0.52, 0.26, 0.34)
		k.box(Vector3(bw, y_eave - y_slab, bd), Vector3(0, (y_slab + y_eave) * 0.5, zc), 0.0)
		k.paint(roof_col, 0.52, 0.30, 0.36)
		k.extrude(MeshKit.arch_profile(bw + 0.40, y_eave - 0.08, y_eave + 0.08, y_apex, 6), z0 - 0.30, z1 + 0.30, 0.6)
		k.livery(1, 0.42, 0.18, 0.24)
		k.box(Vector3(bw + 0.16, 0.56, 0.14), Vector3(0, y_eave - 0.28, z0 - 0.04), 0.0)
		k.paint(Color("#191d22"), 0.86, 0.10, 0.45)
		k.box(Vector3(5.20, 4.40, 0.16), Vector3(0, y_slab + 2.20, z0 - 0.03), 0.0)
		return

	# ----- LOD 1 (~740 tris, <= 18% of LOD 0) -----
	if k.lod == 1:
		k.paint(concrete_col, 0.88, 0.0, 0.42)
		k.box(Vector3(16.00, y_slab, 14.00), Vector3(0, y_slab * 0.5, 0), 0.0)
		_smooth_paint(k, safety_y, 0.50, 0.0, 0.24)
		k.box(Vector3(0.24, 0.02, 2.20), Vector3(0, y_slab + 0.01, -5.90), 0.0)
		# 콘크리트 하부 벽 + 골판 상부 벽 + 측면 유리 띠
		k.paint(concrete_col, 0.86, 0.0, 0.44)
		k.box(Vector3(bw + 0.10, y_kick - y_slab, bd + 0.10), Vector3(0, (y_slab + y_kick) * 0.5, zc), 0.0)
		k.paint(wall_col, 0.52, 0.26, 0.34)
		k.box(Vector3(bw, y_eave - y_kick, bd), Vector3(0, (y_kick + y_eave) * 0.5, zc), 0.0)
		k.lit_glass()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.08, 1.15, bd - 2.00), Vector3(s * (hw + 0.01), y_eave - 0.92, zc), 0.0)
		# 앞면 오목 격납고 개구부 + 양쪽 미닫이 문
		k.paint(Color("#15191f"), 0.88, 0.08, 0.45)
		k.box(Vector3(11.40, 4.50, 0.16), Vector3(0, y_slab + 2.25, z0 - 0.02), 0.0)
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#cfd5da"), 0.48, 0.28, 0.28)
			k.box(Vector3(3.85, 4.42, 0.24), Vector3(s * 3.80, y_slab + 2.21, z0 - 0.12), 0.0)
			k.livery(1, 0.40, 0.18, 0.22)
			k.box(Vector3(3.88, 0.48, 0.27), Vector3(s * 3.80, y_slab + 2.45, z0 - 0.13), 0.0)
		k.livery(1, 0.40, 0.18, 0.22)
		k.box(Vector3(bw + 0.18, 0.46, 0.24), Vector3(0, y_eave - 0.22, z0 - 0.14), 0.0)
		# 아치 지붕 + 채광 띠 + 환기구 3개
		k.paint(roof_col, 0.52, 0.30, 0.36)
		k.extrude(MeshKit.arch_profile(bw + 0.48, y_eave - 0.06, y_eave + 0.10, y_apex, 10), z0 - 0.36, z1 + 0.36, 0.6)
		for rz: float in [-2.8, 0.5, 3.8]:
			k.steel()
			k.cyl(0.32, 0.48, Vector3(0, y_apex + 0.22, rz), "y", 7)
		k.glow(Color("#ff4638"), 0.90, true)
		k.ball(0.11, Vector3(0, y_apex + 0.52, z0 + 0.10), 6)
		for fx: float in [-4.0, 0.0, 4.0]:
			k.glow(Color("#fff2d4"), 0.90, true)
			k.box(Vector3(0.45, 0.10, 0.20), Vector3(fx, y_eave - 0.04, z0 - 0.38), 0.0)
		return

	# ----- LOD 0 (~4,850 tris) -----
	# 1) 정확히 16.0 x 14.0 m 콘크리트 주기장 기초판 + 노란 항공기 유도선·정지선
	k.paint(concrete_col, 0.88, 0.0, 0.44)
	k.box(Vector3(16.00, y_slab, 14.00), Vector3(0, y_slab * 0.5, 0), 0.0)
	_smooth_paint(k, safety_y, 0.50, 0.0, 0.24)
	k.box(Vector3(0.24, 0.02, 5.20), Vector3(0, y_slab + 0.01, -4.40), 0.0)
	k.box(Vector3(2.80, 0.02, 0.20), Vector3(0, y_slab + 0.01, -6.55), 0.0)

	# 2) 외벽 구조: 앞면(-Z)이 10.8m x 4.65m 실제로 움푹 파여 열린 진짜 격납실 공간(깊이 2.6m)
	var bay_w: float = 10.80
	var bay_h: float = 4.65
	var bay_depth: float = 2.60
	var jamb_w: float = (bw - bay_w) * 0.5    # 1.70m 좌/우 전면 기둥벽

	# 뒷벽 + 뒤쪽 주체 (z0 + bay_depth .. z1)
	k.paint(concrete_col, 0.86, 0.0, 0.44)
	k.box(Vector3(bw + 0.12, y_kick - y_slab, bd - bay_depth + 0.08), Vector3(0, (y_slab + y_kick) * 0.5, (z0 + bay_depth + z1) * 0.5), 0.0)
	k.paint(wall_col, 0.52, 0.26, 0.36)
	k.box(Vector3(bw, y_eave - y_kick, bd - bay_depth), Vector3(0, (y_kick + y_eave) * 0.5, (z0 + bay_depth + z1) * 0.5), 0.0)

	# 좌·우 앞쪽 측벽 기둥 (z0 .. z0 + bay_depth, 안쪽은 진짜 어두운 격납고 내부 공간!)
	for s: float in [-1.0, 1.0]:
		var jx: float = s * (hw - jamb_w * 0.5)
		k.paint(concrete_col, 0.86, 0.0, 0.44)
		k.box(Vector3(jamb_w + 0.08, y_kick - y_slab, bay_depth + 0.06), Vector3(jx, (y_slab + y_kick) * 0.5, z0 + bay_depth * 0.5), 0.0)
		k.paint(wall_col, 0.52, 0.26, 0.36)
		k.box(Vector3(jamb_w, y_eave - y_kick, bay_depth), Vector3(jx, (y_kick + y_eave) * 0.5, z0 + bay_depth * 0.5), 0.0)
		# 전면 문설주(개구부 양옆 노랑/검정 안전 경고 줄무늬 기둥)
		for hi: int in range(8):
			_smooth_paint(k, safety_y if hi % 2 == 0 else trim_col, 0.46, 0.12, 0.24)
			k.box(Vector3(0.24, 0.56, 0.26), Vector3(s * (bay_w * 0.5 + 0.12), y_slab + 0.28 + float(hi) * 0.56, z0 - 0.02), 0.0)

	# 개구부 안쪽 어두운 격납실 내벽 + 바닥 정비선 + 내부 천장 따뜻한 작업등 3구(밤에도 안쪽이 은은히 빛남)
	k.paint(Color("#252a30"), 0.82, 0.15, 0.42)
	k.box(Vector3(bay_w, bay_h, 0.12), Vector3(0, y_slab + bay_h * 0.5, z0 + bay_depth - 0.06), 0.0)
	k.box(Vector3(bay_w, 0.14, bay_depth), Vector3(0, y_slab + bay_h, z0 + bay_depth * 0.5), 0.0)
	for lx: float in [-3.4, 0.0, 3.4]:
		k.iron()
		k.box(Vector3(1.40, 0.08, 0.28), Vector3(lx, y_slab + bay_h - 0.12, z0 + 1.25), 0.0)
		k.glow(Color("#ffe4b2"), 0.90, true)
		k.box(Vector3(1.26, 0.05, 0.20), Vector3(lx, y_slab + bay_h - 0.18, z0 + 1.25), 0.0)

	# 3) 전면 대형 상부 레일 빔 + 부분 개방된 다중 슬라이딩 격납고 문(좌/우 각 2패널, 중앙 3.8m 개방)
	_smooth_paint(k, trim_col, 0.44, 0.65, 0.30)
	k.box(Vector3(bw + 0.36, 0.38, 0.44), Vector3(0, y_eave - 0.14, z0 - 0.16), 0.0)
	k.livery(1, 0.38, 0.18, 0.22)
	k.box(Vector3(bw + 0.42, 0.24, 0.06), Vector3(0, y_eave - 0.14, z0 - 0.40), 0.0)
	# 바닥 슬라이딩 도어 레일 홈
	k.steel()
	k.box(Vector3(bay_w + 1.40, 0.04, 0.24), Vector3(0, y_slab + 0.02, z0 - 0.12), 0.0)

	# 좌·우 각각 2단 겹침 슬라이딩 격납고 문 (중앙 -1.70..+1.70m 열림 -> 내부 격납실이 깊게 보임!)
	for s: float in [-1.0, 1.0]:
		for pi: int in range(2):
			var pw: float = 2.00
			var px: float = s * (4.70 if pi == 0 else 2.80)
			var pz: float = z0 - (0.06 if pi == 0 else 0.24)
			k.paint(Color("#cfd6dc"), 0.50, 0.28, 0.28)
			k.box(Vector3(pw, bay_h - 0.06, 0.14), Vector3(px, y_slab + bay_h * 0.5, pz), 0.0)
			# 문짝 테두리 강철 프레임 + 회사 색 가로 띠 + 상부 채광창 2칸
			_smooth_paint(k, trim_col, 0.46, 0.62, 0.28)
			k.box(Vector3(pw + 0.04, 0.12, 0.18), Vector3(px, y_slab + 0.08, pz), 0.0)
			k.box(Vector3(pw + 0.04, 0.12, 0.18), Vector3(px, y_slab + bay_h - 0.08, pz), 0.0)
			k.box(Vector3(0.10, bay_h, 0.18), Vector3(px - pw * 0.5 + 0.04, y_slab + bay_h * 0.5, pz), 0.0)
			k.box(Vector3(0.10, bay_h, 0.18), Vector3(px + pw * 0.5 - 0.04, y_slab + bay_h * 0.5, pz), 0.0)
			k.livery(1, 0.38, 0.16, 0.20)
			k.box(Vector3(pw - 0.12, 0.42, 0.17), Vector3(px, y_slab + 2.22, pz), 0.0)
			# 문짝 상부 유리 채광창
			k.lit_glass()
			k.box(Vector3(pw - 0.42, 0.72, 0.16), Vector3(px, y_slab + 3.68, pz), 0.0)

	# 4) 양 측면(±X) 고측창(Clerestory Windows: 돌출 창틀 4변 + 중앙 멀리언 + 선명한 야간 점등 유리) + 외부 버트레스
	for s: float in [-1.0, 1.0]:
		var wx: float = s * hw
		_smooth_paint(k, trim_col, 0.46, 0.65, 0.30)
		for zi: int in range(6):
			var bz: float = lerpf(z0 + 0.18, z1 - 0.18, float(zi) / 5.0)
			k.box(Vector3(0.24, y_eave - y_slab, 0.22), Vector3(wx + s * 0.06, (y_slab + y_eave) * 0.5, bz), 0.0)
		# 상부 연속 채광창 4베이 (기둥 사이에 배치, 테두리 4변으로 감싸 유리가 가려지지 않음)
		for bi: int in range(4):
			var cz: float = lerpf(z0 + 1.55, z1 - 1.55, float(bi) / 3.0)
			var cw: float = 1.96
			var ch: float = 1.04
			var cy: float = y_eave - 0.92
			k.lit_glass()
			k.box(Vector3(0.06, ch, cw), Vector3(wx + s * 0.03, cy, cz), 0.0)
			_smooth_paint(k, trim_col, 0.46, 0.60, 0.26)
			k.box(Vector3(0.18, 0.08, cw + 0.14), Vector3(wx + s * 0.06, cy + ch * 0.5 + 0.03, cz), 0.0)
			k.box(Vector3(0.18, 0.08, cw + 0.14), Vector3(wx + s * 0.06, cy - ch * 0.5 - 0.03, cz), 0.0)
			k.box(Vector3(0.18, ch + 0.08, 0.08), Vector3(wx + s * 0.06, cy, cz - cw * 0.5 - 0.03), 0.0)
			k.box(Vector3(0.18, ch + 0.08, 0.08), Vector3(wx + s * 0.06, cy, cz + cw * 0.5 + 0.03), 0.0)
			k.box(Vector3(0.12, ch, 0.06), Vector3(wx + s * 0.06, cy, cz), 0.0)
		k.livery(1, 0.38, 0.18, 0.22)
		k.box(Vector3(0.06, 0.26, bd + 0.04), Vector3(wx + s * 0.02, y_eave - 0.16, zc), 0.0)

	# 우측(+X) 직원 출입문 + 비가림 차양 + 벽부등 (X <= 7.90, 16m 안)
	_recessed_door(k, Vector3(hw + 0.12, y_slab + 1.08, -2.40), 0.98, 2.12, 0.16, Vector3(1, 0, 0), Color("#3c4650"), trim_col, true)
	_smooth_paint(k, trim_col, 0.46, 0.60, 0.26)
	k.box(Vector3(0.76, 0.08, 1.56), Vector3(hw + 0.38, y_slab + 2.38, -2.40), 0.0)
	_wall_lamp(k, Vector3(hw + 0.04, y_slab + 2.66, -2.40), Vector3(1, 0, 0))
	# 좌측(-X) 외부 공조 설비함 + 배관 (X >= -7.75, 16m 안)
	_smooth_paint(k, Color("#aeb6bc"), 0.44, 0.45, 0.30)
	k.box(Vector3(0.56, 1.65, 1.45), Vector3(-hw - 0.28, y_slab + 0.825, 2.80), 0.0)
	k.iron()
	k.cyl(0.14, 2.80, Vector3(-hw - 0.22, y_slab + 2.85, 3.30), "y", 8)

	# 뒷벽(+Z) 버트레스 기둥 4개(창과 겹치지 않는 기둥 간격) + 고측창 3개(4변 창틀 + 선명한 유리)
	_smooth_paint(k, trim_col, 0.46, 0.65, 0.30)
	for rx: float in [-5.6, -1.9, 1.9, 5.6]:
		k.box(Vector3(0.22, y_eave - y_slab, 0.22), Vector3(rx, (y_slab + y_eave) * 0.5, z1 + 0.06), 0.0)
	for wx: float in [-3.75, 0.0, 3.75]:
		var cw: float = 2.65
		var ch: float = 1.00
		var cy: float = y_eave - 0.96
		k.lit_glass()
		k.box(Vector3(cw, ch, 0.06), Vector3(wx, cy, z1 + 0.03), 0.0)
		_smooth_paint(k, trim_col, 0.46, 0.60, 0.26)
		k.box(Vector3(cw + 0.14, 0.08, 0.18), Vector3(wx, cy + ch * 0.5 + 0.03, z1 + 0.06), 0.0)
		k.box(Vector3(cw + 0.14, 0.08, 0.18), Vector3(wx, cy - ch * 0.5 - 0.03, z1 + 0.06), 0.0)
		k.box(Vector3(0.08, ch + 0.08, 0.18), Vector3(wx - cw * 0.5 - 0.03, cy, z1 + 0.06), 0.0)
		k.box(Vector3(0.08, ch + 0.08, 0.18), Vector3(wx + cw * 0.5 + 0.03, cy, z1 + 0.06), 0.0)
		k.box(Vector3(0.06, ch, 0.12), Vector3(wx, cy, z1 + 0.06), 0.0)

	# 5) 아치형 보우스트링(Bowstring) 골판 강철 지붕 + 외측 강철 아치 리브 6개 + 채광창 + 지붕 환기구 3기
	var roof_prof: Array = MeshKit.arch_profile(bw + 0.54, y_eave - 0.08, y_eave + 0.08, y_apex, 14)
	k.paint(roof_col, 0.52, 0.32, 0.38)
	k.extrude(roof_prof, z0 - 0.38, z1 + 0.38, 0.6)
	# 전면 아치 박공면 도형 엠블럼(글자 없이 날개/마름모 항공 도형)
	k.livery(1, 0.38, 0.18, 0.20)
	k.box(Vector3(5.60, 0.32, 0.08), Vector3(0, y_eave + 1.10, z0 - 0.40), 0.0)
	_smooth_paint(k, Color("#ece9e0"), 0.42, 0.05, 0.14)
	k.box(Vector3(2.80, 0.16, 0.10), Vector3(0, y_eave + 1.10, z0 - 0.41), 0.0)
	k.at(Vector3(0, y_eave + 1.10, z0 - 0.42), Vector3(0, 0, PI * 0.25))
	k.box(Vector3(0.56, 0.56, 0.10), Vector3.ZERO, 0.0)
	k.home()

	# 지붕 위 외측 구조 강철 아치 리브 6줄 + 양옆 빗물 홈통·선홈통
	_smooth_paint(k, trim_col, 0.46, 0.68, 0.32)
	for zi: int in range(6):
		var rz: float = lerpf(z0 - 0.16, z1 + 0.16, float(zi) / 5.0)
		var prev_p := Vector3.ZERO
		for ai: int in range(13):
			var a: float = PI * float(ai) / 12.0
			var p := Vector3(cos(a) * (hw + 0.30), y_eave + 0.08 + sin(a) * (y_apex - y_eave - 0.02), rz)
			if ai > 0:
				_beam(k, prev_p, p, 0.14, 0.18)
			prev_p = p
	# 지붕 위 2줄 채광창 띠(좌/우 사면)
	k.glass()
	for s: float in [-1.0, 1.0]:
		var ang: float = s * 0.30
		k.at(Vector3(s * 3.15, y_apex - 0.42, zc), Vector3(0, 0, -ang))
		k.box(Vector3(1.45, 0.08, bd - 1.80), Vector3.ZERO, 0.0)
		k.home()
	# 지붕 정상 회전식 환기 터빈(Whirlybird Vents) 3기 + 앞/뒤 적색 항공 장애등 2구
	for vz: float in [-3.0, 0.5, 4.0]:
		k.steel()
		k.cyl(0.24, 0.32, Vector3(0, y_apex + 0.14, vz), "y", 10)
		k.bright_steel()
		k.ball(0.32, Vector3(0, y_apex + 0.42, vz), 10, Vector3(1.0, 0.78, 1.0))
	for az: float in [z0 - 0.22, z1 + 0.22]:
		k.iron()
		k.cyl(0.03, 0.45, Vector3(0, y_apex + 0.24, az), "y", 6)
		k.glow(Color("#ff4638"), 0.92, true)
		k.ball(0.11, Vector3(0, y_apex + 0.50, az), 8)
	# 전면 에이프런 야간 투광등 3구 (격납고 앞을 환하게 비춤)
	for fx: float in [-4.4, 0.0, 4.4]:
		k.iron()
		_rod(k, Vector3(fx, y_eave + 0.16, z0 - 0.24), Vector3(fx, y_eave + 0.24, z0 - 0.72), 0.024, 6)
		k.box(Vector3(0.52, 0.14, 0.26), Vector3(fx, y_eave + 0.22, z0 - 0.76), 0.0)
		k.glow(Color("#fff2d4"), 0.92, true)
		k.box(Vector3(0.44, 0.06, 0.18), Vector3(fx, y_eave + 0.14, z0 - 0.76), 0.0)
