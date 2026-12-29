class_name ForecourtModels
extends RefCounted

# 역 앞 광장, 항구, 공항의 소품·차량·부속 건물 25종 (카드 D1).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 바닥 가운데(y = 0).
# 실제 상표·글자는 쓰지 않으며, 표지와 간판은 도형으로만 표현한다.


static func names() -> Array:
	return [
		"signal_box_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"signal_box_a": _signal_box_a(k)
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
