class_name HarborProps
extends RefCounted

# 물 위와 물가의 것들 (W1, 24종).
# 좌표 규약: 단위 미터, 앞 = -Z, 위 = +Y, 오른쪽(우현) = +X, 왼쪽(좌현) = -X.
# - 배 9종: 원점은 물에 잠기는 선(Y = 0) 가운데, 선체 하단은 흘수 깊이까지 수중 연장.
# - 시설 11종: 원점은 물 높이(Y = 0) 가운데, 수중 기둥·기초 포함.
#   단 offshore_rotor_a는 회전축 가운데(축 Z)가 원점이며 SPIN["offshore_wind_a"] 자리에 결합한다.
# - 동물 4종: 원점은 물 높이(Y = 0) 가운데.

# 회전 부품 결합 정보 (MotionModels.SPIN 규약과 동일)
const SPIN: Dictionary = {
	"offshore_wind_a": {
		"part": "offshore_rotor_a",
		"at": Vector3(0.0, 64.0, -4.35),
		"tilt": Vector3.ZERO,
		"rpm": 10.0,
	},
}

# ===== 공통 해양 팔레트 =====
# 주의(model_pbr.gdshader): metal >= 0.09 && rough >= 0.40 -> 골판 철판(stuff 3).
# 매끈한 선체·도장면은 metal <= 0.07 또는 rough <= 0.38을 사용해 골판 오인을 막는다.
const HULL_NAVY := Color("#1c2b3c")
const HULL_DARK := Color("#1e242b")
const HULL_RED := Color("#7d261e")
const HULL_TEAL := Color("#214c54")
const HULL_WHITE := Color("#eceae2")
const HULL_CREAM := Color("#e8dfc9")
const ANTIFOUL := Color("#6e221b")
const BOOT_BLACK := Color("#181c20")
const DECK_STEEL := Color("#464f57")
const DECK_GREEN := Color("#3a5948")
const WOOD_TEAK := Color("#8a643d")
const WOOD_OAK := Color("#6b492b")
const WOOD_WEATHERED := Color("#7a6852")
const WOOD_DARK := Color("#45301f")
const CONCRETE_WET := Color("#7d7c75")
const CONCRETE_DRY := Color("#a8a59b")
const YELLOW_SAFETY := Color("#d89f22")
const ORANGE_MARINE := Color("#d85220")
const RED_BUOY := Color("#b82820")
const GREEN_BUOY := Color("#1f7a44")
const SAIL_WHITE := Color("#eee8d8")
const NET_GREEN := Color("#1c2e24")
const SAND_WARM := Color("#cfb98e")
const ROCK_DARK := Color("#4c4c4a")
const ROCK_LIGHT := Color("#6d6a62")


static func names() -> Array:
	return [
		"tug_a",
		"yacht_a",
		"yacht_b",
		"trawler_a",
	]


static func anchors(id: String) -> Dictionary:
	if id == "offshore_wind_a":
		return {"rotor": SPIN["offshore_wind_a"]["at"]}
	return {}


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"tug_a": _tug_a(k)
		"yacht_a": _yacht_a(k)
		"yacht_b": _yacht_b(k)
		"trawler_a": _trawler_a(k)
	return k


# ==============================================================================
# 공용 지오메트리 도우미
# ==============================================================================

# 평행이동 프레임(parallel transport) 기반 3D 관 — 꺾이는 배관·난간·삭구에서 꼬임을 방지한다
static func _pipe(k: MeshKit, points: Array, radius: float, n: int = 6, cap_a: bool = true, cap_b: bool = true) -> void:
	if points.size() < 2:
		return
	var radii: Array = []
	for _i: int in range(points.size()):
		radii.append(radius)
	_taper_tube(k, points, radii, n, cap_a, cap_b)


# 반지름이 점마다 변하는 3D 관 (돛대, 붐, 백조 목, 돌고래 등)
static func _taper_tube(k: MeshKit, points: Array, radii: Array, n: int = 6, cap_a: bool = true, cap_b: bool = true) -> void:
	if points.size() < 2:
		return
	var s: int = maxi(4, k.segs(n)) if k.lod < 2 else 4
	var rings: Array = []
	var prev_d: Vector3 = (points[1] - points[0]).normalized()
	if prev_d.length_squared() < 1e-8:
		prev_d = Vector3.UP
	var ref: Vector3 = Vector3.UP if absf(prev_d.y) < 0.9 else Vector3.RIGHT
	var side: Vector3 = prev_d.cross(ref).normalized()
	var top: Vector3 = side.cross(prev_d).normalized()
	for i: int in range(points.size()):
		var a: Vector3 = points[maxi(0, i - 1)]
		var b: Vector3 = points[mini(points.size() - 1, i + 1)]
		var d: Vector3 = (b - a).normalized()
		if d.length_squared() < 1e-8:
			d = prev_d
		if i > 0:
			var axis: Vector3 = prev_d.cross(d)
			if axis.length_squared() > 1e-10:
				var ang: float = acos(clampf(prev_d.dot(d), -1.0, 1.0))
				var rot := Basis(axis.normalized(), ang)
				side = (rot * side).normalized()
				top = (rot * top).normalized()
			side = (side - d * side.dot(d)).normalized()
			top = side.cross(d).normalized()
			prev_d = d
		var r: float = maxf(0.004, float(radii[mini(i, radii.size() - 1)]))
		var ring: Array = []
		for j: int in range(s):
			var t: float = TAU * float(j) / float(s)
			ring.append(points[i] + (side * cos(t) + top * sin(t)) * r)
		rings.append(ring)
	k.loft(rings, true, cap_a, cap_b, 1.2)


# 바람에 부푼 닫힌 3D 곡면 돛 (삼각 돛 및 사각 횡범 공용, 양면 두께로 뒤집힌 면 0)
# a0-b0: 아래변(풋), a1-b1: 윗변(헤드, 삼각돛이면 a1 == b1 가까이)
static func _sail_3d(k: MeshKit, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, bulge_dir: Vector3, bulge: float, thick: float = 0.05, rows: int = 5, cols: int = 5) -> void:
	var nr: int = rows if k.lod == 0 else (maxi(2, rows / 2) if k.lod == 1 else 2)
	var nc: int = cols if k.lod == 0 else (maxi(2, cols / 2) if k.lod == 1 else 2)
	var bdir: Vector3 = bulge_dir.normalized()
	var rings: Array = []
	for ri: int in range(nr + 1):
		var v: float = float(ri) / float(nr)
		var left: Vector3 = a0.lerp(a1, v)
		var right: Vector3 = b0.lerp(b1, v)
		var v_bulge: float = sin(v * PI)
		var ring: Array = []
		# 앞면(바람 불룩 방향) 왼쪽 -> 오른쪽
		for ci: int in range(nc + 1):
			var u: float = float(ci) / float(nc)
			var p: Vector3 = left.lerp(right, u)
			var bell: float = sin(u * PI) * v_bulge * bulge
			ring.append(p + bdir * (bell + thick * 0.5))
		# 뒷면 오른쪽 -> 왼쪽 (닫힌 고리 형성)
		for ci: int in range(nc, -1, -1):
			var u: float = float(ci) / float(nc)
			var p: Vector3 = left.lerp(right, u)
			var bell: float = sin(u * PI) * v_bulge * bulge
			ring.append(p + bdir * (bell - thick * 0.5))
		rings.append(ring)
	k.loft(rings, true, true, true, 1.0)


# 공용 선체 빌더: 방오도료 하부 + 수선 띠 + 상부 선체 + 갑판 + 불워크 + 러더
static func _build_hull(k: MeshKit, spec: Dictionary) -> Dictionary:
	var L: float = float(spec.get("length", 24.0))
	var B: float = float(spec.get("beam", 8.0))
	var draft: float = float(spec.get("draft", -1.6))
	var fb: float = float(spec.get("freeboard", 2.0))
	var bow_sh: float = float(spec.get("bow_sheer", 0.9))
	var stn_sh: float = float(spec.get("stern_sheer", 0.25))
	var bow_rake: float = float(spec.get("bow_rake", 1.8))
	var bow_flare: float = float(spec.get("bow_flare", 0.30))
	var stn_full: float = float(spec.get("stern_fullness", 0.65))
	var mid_full: float = float(spec.get("mid_full", 2.2))
	var camber: float = float(spec.get("camber", 0.14))
	var transom: bool = bool(spec.get("transom", true))
	var flat_barge: bool = bool(spec.get("flat_barge", false))
	var x_offset: float = float(spec.get("x_offset", 0.0))

	var n_long: int = int(spec.get("n_long", 14 if k.lod == 0 else (6 if k.lod == 1 else 4)))
	var us: Array[float] = []
	for i: int in range(n_long + 1):
		var t: float = float(i) / float(n_long)
		us.append(0.5 - 0.5 * cos(t * PI))

	var make_ring := func(ty: float) -> Array:
		var pts: Array = []
		var stbd: Array[Vector3] = []
		var port: Array[Vector3] = []
		for i: int in range(us.size()):
			var u: float = us[i]
			var y_deck: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
			var y: float = lerpf(draft, y_deck, ty)
			var z: float = _hull_station_z(u, ty, L, bow_rake, flat_barge)
			var hw: float = _hull_half_width(u, ty, B * 0.5, mid_full, bow_flare, stn_full, transom, flat_barge)
			if i == 0 and not flat_barge:
				hw = maxf(0.03, B * 0.008)
			elif i == us.size() - 1:
				hw = maxf(0.05, hw)
			stbd.append(Vector3(x_offset + hw, y, z))
			port.append(Vector3(x_offset - hw, y, z))
		for p: Vector3 in stbd:
			pts.append(p)
		for idx: int in range(port.size() - 1, -1, -1):
			pts.append(port[idx])
		return pts

	var ty_wl: float = clampf((0.12 - draft) / (fb - draft), 0.14, 0.45)
	var ty_boot: float = clampf((0.46 - draft) / (fb - draft), ty_wl + 0.05, 0.58)
	var af_col: Color = spec.get("antifoul_color", ANTIFOUL)
	var boot_col: Color = spec.get("boot_color", BOOT_BLACK)
	var hull_rough: float = float(spec.get("hull_rough", 0.38))
	var hull_metal: float = float(spec.get("hull_metal", 0.06))
	var hull_grime: float = float(spec.get("hull_grime", 0.30))

	if k.lod >= 1:
		k.paint(af_col, 0.46, 0.04, 0.30)
		k.loft([make_ring.call(0.0), make_ring.call(ty_wl)], true, true, false, 0.85)
		if bool(spec.get("hull_wood", false)):
			k.wood(spec.get("hull_color", WOOD_OAK))
		elif bool(spec.get("hull_livery", false)):
			k.livery(1, hull_rough, hull_metal, hull_grime, float(spec.get("hull_shade", 0.85)))
		else:
			k.paint(spec.get("hull_color", HULL_NAVY), hull_rough, hull_metal, hull_grime)
		k.loft([make_ring.call(ty_wl), make_ring.call(1.0)], true, false, false, 0.85)
	else:
		# 방오도료 하부 (rough 0.46, metal 0.04 -> 매끈한 도장, 벽돌/골판 오인 방지)
		k.paint(af_col, 0.46, 0.04, float(spec.get("wl_grime", 0.40)))
		var r_bot: Array = [make_ring.call(0.0), make_ring.call(ty_wl)]
		k.loft(r_bot, true, true, false, 0.85)

		k.paint(boot_col, 0.42, 0.05, float(spec.get("boot_grime", 0.38)))
		k.loft([make_ring.call(ty_wl), make_ring.call(ty_boot)], true, false, false, 0.85)

		if bool(spec.get("hull_wood", false)):
			k.wood(spec.get("hull_color", WOOD_OAK))
		elif bool(spec.get("hull_livery", false)):
			k.livery(1, hull_rough, hull_metal, hull_grime, float(spec.get("hull_shade", 0.85)))
		else:
			k.paint(spec.get("hull_color", HULL_NAVY), hull_rough, hull_metal, hull_grime)
		var r_top: Array = [make_ring.call(ty_boot)]
		if k.lod == 0:
			r_top.append(make_ring.call(lerpf(ty_boot, 1.0, 0.48)))
		r_top.append(make_ring.call(1.0))
		k.loft(r_top, true, false, false, 0.85)

	# 갑판
	if bool(spec.get("deck_wood", false)):
		k.wood(spec.get("deck_color", WOOD_TEAK))
	else:
		k.paint(spec.get("deck_color", DECK_STEEL), 0.50, 0.05, float(spec.get("deck_grime", 0.22)))
	var stbd_e: Array[Vector3] = []
	var port_e: Array[Vector3] = []
	var mid_e: Array[Vector3] = []
	for i: int in range(us.size()):
		var u: float = us[i]
		var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
		var z: float = _hull_station_z(u, 1.0, L, bow_rake, flat_barge)
		var hw: float = _hull_half_width(u, 1.0, B * 0.5, mid_full, bow_flare, stn_full, transom, flat_barge)
		if i == 0 and not flat_barge:
			hw = maxf(0.03, B * 0.008)
		elif i == us.size() - 1:
			hw = maxf(0.05, hw)
		stbd_e.append(Vector3(x_offset + hw, yd, z))
		port_e.append(Vector3(x_offset - hw, yd, z))
		mid_e.append(Vector3(x_offset, yd + camber * sin(u * PI), z))
	for i: int in range(us.size() - 1):
		k.quad(mid_e[i], stbd_e[i], stbd_e[i + 1], mid_e[i + 1])
		k.quad(port_e[i], mid_e[i], mid_e[i + 1], port_e[i + 1])

	# 불워크(현측 난간벽) — LOD 1/2는 경량화(25% 예산 준수)
	var bw_h: float = float(spec.get("bulwark_h", 0.0))
	if bw_h > 0.05 and k.lod == 0:
		_build_bulwark(k, stbd_e, port_e, bw_h, spec)

	# 수중 러더 & 프로펠러
	if k.lod == 0 and bool(spec.get("rudder", true)):
		k.paint(af_col.darkened(0.22), 0.46, 0.06, 0.40)
		k.box(Vector3(maxf(0.14, B * 0.024), minf(1.2, absf(draft) * 0.70), maxf(0.8, L * 0.038)), Vector3(x_offset, draft + absf(draft) * 0.42, L * 0.42), 0.0)
		k.brass()
		k.cyl(maxf(0.16, B * 0.025), maxf(0.40, L * 0.015), Vector3(x_offset, draft + absf(draft) * 0.35, L * 0.39), "z", 6)

	return {
		"us": us, "stbd": stbd_e, "port": port_e, "mid": mid_e,
		"length": L, "beam": B, "draft": draft, "fb": fb,
		"bow_sh": bow_sh, "stn_sh": stn_sh, "bow_rake": bow_rake,
		"bow_flare": bow_flare, "stn_full": stn_full, "mid_full": mid_full,
		"transom": transom, "flat_barge": flat_barge,
	}


static func _hull_sheer_y(u: float, fb: float, bow_sh: float, stn_sh: float) -> float:
	if u < 0.5:
		var t: float = (0.5 - u) * 2.0
		return fb + bow_sh * (t * t * 0.8 + t * t * t * 0.2)
	var t2: float = (u - 0.5) * 2.0
	return fb + stn_sh * (t2 * t2)


static func _hull_station_z(u: float, ty: float, L: float, bow_rake: float, flat_barge: bool) -> float:
	var z_base: float = (u - 0.5) * L
	if flat_barge:
		var end_b: float = maxf(0.0, 1.0 - u / 0.16)
		var end_s: float = maxf(0.0, (u - 0.84) / 0.16)
		return z_base + end_b * end_b * (1.0 - ty) * bow_rake - end_s * end_s * (1.0 - ty) * bow_rake * 0.8
	var bow_w: float = maxf(0.0, 1.0 - u / 0.30)
	var stn_w: float = maxf(0.0, (u - 0.78) / 0.22)
	return z_base + bow_w * bow_w * (1.0 - ty) * bow_rake - stn_w * stn_w * (1.0 - ty) * (L * 0.025)


static func _hull_half_width(u: float, ty: float, half_b: float, mid_full: float, bow_flare: float, stn_full: float, transom: bool, flat_barge: bool) -> float:
	if flat_barge:
		var plan_b: float = 1.0
		if u < 0.12:
			plan_b = lerpf(0.86, 1.0, sin((u / 0.12) * PI * 0.5))
		elif u > 0.88:
			plan_b = lerpf(0.88, 1.0, sin(((1.0 - u) / 0.12) * PI * 0.5))
		var vert_b: float = lerpf(0.92, 1.0, pow(clampf(ty, 0.0, 1.0), 0.35))
		return maxf(0.08, half_b * plan_b * vert_b)
	var plan: float = 1.0
	if u < 0.36:
		var t: float = u / 0.36
		plan = pow(sin(t * PI * 0.5), 1.0 / maxf(0.85, mid_full * 0.45))
	elif u > 0.66:
		var t2: float = (1.0 - u) / 0.34
		if transom:
			var raw_t: float = pow(sin(t2 * PI * 0.5), 0.62)
			plan = lerpf(raw_t, maxf(raw_t, stn_full), pow(1.0 - t2, 1.25))
		else:
			plan = pow(sin(t2 * PI * 0.5), 0.58)
	var vert: float = 0.72 + 0.28 * pow(clampf(ty, 0.0, 1.0), 0.38)
	if u < 0.30:
		var bf: float = pow(1.0 - u / 0.30, 1.3)
		var v_pinch: float = lerpf(0.28, 1.0 + bow_flare * 0.50, pow(ty, 0.85))
		vert *= lerpf(1.0, v_pinch, bf)
	elif u > 0.76:
		var sf: float = pow((u - 0.76) / 0.24, 1.25)
		vert *= lerpf(1.0, lerpf(0.36, 1.02, pow(ty, 0.72)), sf)
	return maxf(0.03, half_b * plan * vert)


static func _build_bulwark(k: MeshKit, stbd: Array[Vector3], port: Array[Vector3], h: float, spec: Dictionary) -> void:
	var thick: float = float(spec.get("bulwark_thick", 0.22))
	var wall_col: Color = spec.get("bulwark_color", HULL_NAVY)
	var rail_col: Color = spec.get("rail_cap_color", HULL_WHITE)
	var close_stern: bool = bool(spec.get("bulwark_close_stern", true))
	var cnt: int = stbd.size()
	for side_idx: int in range(2):
		var edge: Array[Vector3] = stbd if side_idx == 0 else port
		var s: float = 1.0 if side_idx == 0 else -1.0
		var rings: Array = []
		for i: int in range(cnt):
			var p: Vector3 = edge[i]
			var in_x: float = s * minf(thick, absf(p.x) * 0.55)
			rings.append([
				Vector3(p.x, p.y - 0.06, p.z),
				Vector3(p.x, p.y + h, p.z),
				Vector3(p.x - in_x, p.y + h, p.z),
				Vector3(p.x - in_x, p.y - 0.02, p.z),
			])
		k.paint(wall_col, 0.38, 0.06, 0.28)
		k.loft(rings, true, true, true, 0.35)
		if k.lod == 0:
			var cap_pts: Array = []
			for i: int in range(cnt):
				var p: Vector3 = edge[i]
				cap_pts.append(Vector3(p.x - s * thick * 0.45, p.y + h + 0.04, p.z))
			k.paint(rail_col, 0.42, 0.04, 0.20)
			_pipe(k, cap_pts, 0.075, 4)
	# 선미 횡방향 불워크(트랜섬 턱) 닫기
	if close_stern and cnt > 1:
		var ps: Vector3 = stbd[cnt - 1]
		var pp: Vector3 = port[cnt - 1]
		var sw: float = maxf(0.2, ps.x - pp.x)
		var sy: float = (ps.y + pp.y) * 0.5
		var sz: float = (ps.z + pp.z) * 0.5
		k.paint(wall_col, 0.38, 0.06, 0.28)
		k.box(Vector3(sw, h * 0.65, thick), Vector3(0.0, sy + h * 0.32, sz - thick * 0.45), 0.0)
		k.paint(rail_col, 0.42, 0.04, 0.20)
		k.box(Vector3(sw + 0.06, 0.12, thick + 0.08), Vector3(0.0, sy + h * 0.65, sz - thick * 0.45), 0.0)


# 난간 (LOD 0 전용 — LOD 1은 25% 예산 준수를 위해 생략)
static func _railing(k: MeshKit, pts: Array, height: float = 1.0, post_step: float = 2.4, col: Color = Color("#e8e6de")) -> void:
	if k.lod >= 1 or pts.size() < 2:
		return
	var step: float = post_step if k.lod == 0 else post_step * 3.0
	k.paint(col, 0.36, 0.40, 0.12)
	for i: int in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		_pipe(k, [a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0)], 0.032, 4)
		if k.lod == 0:
			_pipe(k, [a + Vector3(0.0, height * 0.50, 0.0), b + Vector3(0.0, height * 0.50, 0.0)], 0.020, 4)
		var dist: float = a.distance_to(b)
		var n: int = maxi(1, int(dist / step))
		for j: int in range(n + (1 if i == pts.size() - 2 else 0)):
			var p: Vector3 = a.lerp(b, float(j) / float(n))
			k.box(Vector3(0.045, height, 0.045), p + Vector3(0.0, height * 0.5, 0.0), 0.0)


static func _rect_railing(k: MeshKit, cx: float, y: float, cz: float, w: float, l: float, height: float = 1.0, post_step: float = 2.4, col: Color = Color("#e8e6de")) -> void:
	var hw: float = w * 0.5
	var hl: float = l * 0.5
	_railing(k, [
		Vector3(cx - hw, y, cz - hl), Vector3(cx + hw, y, cz - hl),
		Vector3(cx + hw, y, cz + hl), Vector3(cx - hw, y, cz + hl),
		Vector3(cx - hw, y, cz - hl),
	], height, post_step, col)


# 벽면에서 깊이감 있는 창문 행 (X 면)
static func _window_row_x(k: MeshKit, side: float, x: float, y: float, z0: float, z1: float, count: int, w: float, h: float, lit: bool = true, frame_col: Color = Color("#363d44")) -> void:
	if count <= 0:
		return
	if k.lod >= 2:
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(0.08, h, absf(z1 - z0) + w), Vector3(side * (x + 0.02), y, (z0 + z1) * 0.5), 0.0)
		return
	var step_inc: int = 1 if k.lod == 0 else 2
	for i: int in range(0, count, step_inc):
		var t: float = 0.5 if count == 1 else float(i) / float(count - 1)
		var z: float = lerpf(z0, z1, t)
		if k.lod == 0:
			# 상·하·좌·우 0.16m 돌출 프레임으로 창이 안으로 들어간 음영을 형성한다
			k.paint(frame_col, 0.36, 0.35, 0.16)
			k.box(Vector3(0.16, 0.08, w + 0.16), Vector3(side * (x + 0.06), y + h * 0.5 + 0.04, z), 0.0)
			k.box(Vector3(0.18, 0.08, w + 0.18), Vector3(side * (x + 0.07), y - h * 0.5 - 0.04, z), 0.0)
			k.box(Vector3(0.16, h + 0.02, 0.07), Vector3(side * (x + 0.06), y, z - w * 0.5 - 0.035), 0.0)
			k.box(Vector3(0.16, h + 0.02, 0.07), Vector3(side * (x + 0.06), y, z + w * 0.5 + 0.035), 0.0)
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(0.06, h, w), Vector3(side * (x + 0.02), y, z), 0.0)


# 벽면에서 깊이감 있는 창문 행 (Z 면)
static func _window_row_z(k: MeshKit, face_dir: float, z: float, y: float, x0: float, x1: float, count: int, w: float, h: float, lit: bool = true, frame_col: Color = Color("#363d44")) -> void:
	if count <= 0:
		return
	if k.lod >= 2:
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(absf(x1 - x0) + w, h, 0.08), Vector3((x0 + x1) * 0.5, y, z + face_dir * 0.02), 0.0)
		return
	var step_inc: int = 1 if k.lod == 0 else 2
	for i: int in range(0, count, step_inc):
		var t: float = 0.5 if count == 1 else float(i) / float(count - 1)
		var x: float = lerpf(x0, x1, t)
		if k.lod == 0:
			k.paint(frame_col, 0.36, 0.35, 0.16)
			k.box(Vector3(w + 0.16, 0.08, 0.16), Vector3(x, y + h * 0.5 + 0.04, z + face_dir * 0.06), 0.0)
			k.box(Vector3(w + 0.18, 0.08, 0.18), Vector3(x, y - h * 0.5 - 0.04, z + face_dir * 0.07), 0.0)
			k.box(Vector3(0.07, h + 0.02, 0.16), Vector3(x - w * 0.5 - 0.035, y, z + face_dir * 0.06), 0.0)
			k.box(Vector3(0.07, h + 0.02, 0.16), Vector3(x + w * 0.5 + 0.035, y, z + face_dir * 0.06), 0.0)
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(w, h, 0.06), Vector3(x, y, z + face_dir * 0.02), 0.0)


# 원형 현창 행 (황동 테두리 바깥으로 유리가 정확히 드러나 밤에 따뜻하게 점등된다)
static func _porthole_row(k: MeshKit, side: float, x: float, y: float, z0: float, z1: float, count: int, radius: float = 0.22, lit: bool = true) -> void:
	if k.lod >= 2 or count <= 0:
		return
	var inc: int = 1 if k.lod == 0 else 2
	for i: int in range(0, count, inc):
		var t: float = 0.5 if count == 1 else float(i) / float(count - 1)
		var z: float = lerpf(z0, z1, t)
		if k.lod == 0:
			k.brass()
			k.cyl(radius + 0.055, 0.05, Vector3(side * (x + 0.02), y, z), "x", 8)
		if lit: k.lit_glass()
		else: k.glass()
		k.cyl(radius, 0.06, Vector3(side * (x + 0.035), y, z), "x", 8 if k.lod == 0 else 5)


# 선박 항해등 (좌현 적색, 우현 녹색, 선미 백색)
static func _nav_lights(k: MeshKit, bx: float, by: float, bz: float, stern_y: float, stern_z: float, sz: float = 0.14) -> void:
	if k.lod >= 2:
		return
	if k.lod == 0:
		k.iron()
		k.box(Vector3(sz * 1.5, sz * 1.8, sz * 2.0), Vector3(-bx, by, bz), 0.0)
		k.box(Vector3(sz * 1.5, sz * 1.8, sz * 2.0), Vector3(bx, by, bz), 0.0)
	k.glow(Color("#ff2218"), 0.55, false)
	k.ball(sz, Vector3(-bx - sz * 0.65, by, bz - sz * 0.45), 6)
	k.glow(Color("#18f052"), 0.55, false)
	k.ball(sz, Vector3(bx + sz * 0.65, by, bz - sz * 0.45), 6)
	k.glow(Color("#f4f8ff"), 0.45, false)
	k.ball(sz * 0.88, Vector3(0.0, stern_y, stern_z), 6)


# 현측 타이어 고무 방현재
static func _tire_fender(k: MeshKit, pos: Vector3, axis: String = "x", outer_r: float = 0.42, thick: float = 0.24) -> void:
	if k.lod >= 2:
		return
	k.rubber()
	var n: int = 8 if k.lod == 0 else 5
	k.cyl(outer_r, thick, pos, axis, n)
	if k.lod == 0:
		k.paint(Color("#0c0d0f"), 0.94, 0.0, 0.3)
		var off := Vector3(thick * 0.28, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, thick * 0.28)
		k.cyl(outer_r * 0.46, thick * 0.65, pos + (off if pos.x >= 0.0 else -off), axis, 6)


# 쌍주 계류 볼라드
static func _bollard(k: MeshKit, pos: Vector3, scale_f: float = 1.0) -> void:
	if k.lod >= 2:
		return
	k.iron()
	k.box(Vector3(0.74, 0.10, 0.34) * scale_f, pos + Vector3(0.0, 0.05 * scale_f, 0.0), 0.0)
	for sx: float in [-0.20, 0.20]:
		k.cyl(0.10 * scale_f, 0.46 * scale_f, pos + Vector3(sx * scale_f, 0.28 * scale_f, 0.0), "y", 5)


# ==============================================================================
# 1. tug_a — 항만 예인선 (24m × 8.2m, 작은 배 예산 1,500~5,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _tug_a(k: MeshKit) -> void:
	var L: float = 24.0
	var B: float = 8.2
	var fb: float = 2.05
	var bow_sh: float = 1.15
	var stn_sh: float = 0.18
	var bow_rake: float = 1.75

	# 1) 묵직한 예인선 선체 (높은 선수 시어, 넓고 낮은 후방 예인갑판, 골판 오인 방지 도장)
	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.75, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.42, "stern_fullness": 0.78, "transom": true, "mid_full": 2.6,
		"camber": 0.12, "hull_color": HULL_DARK, "hull_rough": 0.38, "hull_metal": 0.06,
		"hull_grime": 0.36, "antifoul_color": ANTIFOUL, "boot_color": Color("#14171a"),
		"deck_wood": false, "deck_color": DECK_GREEN, "deck_grime": 0.22,
		"bulwark_h": 0.86, "bulwark_color": HULL_DARK, "rail_cap_color": HULL_CREAM,
		"bulwark_close_stern": true,
		"n_long": 14 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 현측 회사색 띠 + 고무 럽레일 + 타이어 방현재 + 선수 대형 푸셔 범퍼
	if k.lod == 0:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var stripe_pts: Array = []
			var rub_pts: Array = []
			for i: int in range(1, us.size() - 1):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.90, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.90, B * 0.5, 2.6, 0.42, 0.78, true, false)
				stripe_pts.append(Vector3(side * (hw + 0.04), yd - 0.35, z))
				rub_pts.append(Vector3(side * (hw + 0.12), yd - 0.08, z))
			k.livery(1, 0.34, 0.06, 0.25)
			_pipe(k, stripe_pts, 0.14, 5)
			k.rubber()
			_pipe(k, rub_pts, 0.15, 5)
		var f_us: Array = [0.22, 0.42, 0.62, 0.80]
		for u_f: float in f_us:
			var y_f: float = _hull_sheer_y(u_f, fb, bow_sh, stn_sh) - 0.62
			var z_f: float = _hull_station_z(u_f, 0.78, L, bow_rake, false)
			var hw_f: float = _hull_half_width(u_f, 0.78, B * 0.5, 2.6, 0.42, 0.78, true, false)
			for side: float in [-1.0, 1.0]:
				_tire_fender(k, Vector3(side * (hw_f + 0.16), y_f, z_f), "x", 0.44, 0.24)
		# 선수 대형 원통형 고무 푸셔 범퍼
		k.rubber()
		var bow_y: float = fb + bow_sh - 0.14
		var bow_pts: Array = []
		for bi: int in range(7):
			var frac: float = float(bi) / 6.0
			var ang: float = lerpf(-1.05, 1.05, frac)
			bow_pts.append(Vector3(sin(ang) * 2.25, bow_y - absf(sin(ang)) * 0.25, -L * 0.5 - 0.18 + (1.0 - cos(ang)) * 2.45))
		_pipe(k, bow_pts, 0.36, 6)
		for bx: float in [-0.72, 0.0, 0.72]:
			var bz: float = -L * 0.5 - 0.02 + absf(bx) * 0.34
			k.box(Vector3(0.32, 1.45, 0.26), Vector3(bx, bow_y - 0.85, bz), 0.0)
	elif k.lod == 1:
		k.rubber()
		k.box(Vector3(3.2, 0.72, 0.72), Vector3(0.0, fb + bow_sh - 0.18, -L * 0.5 - 0.15), 0.0)

	# 2) 1층 갑판실 (선원실·기관실 케이싱)
	var d1_y: float = fb + 0.12
	var c1_w: float = 5.4
	var c1_h: float = 2.45
	var c1_l: float = 9.4
	var c1_z: float = -1.6
	k.paint(HULL_WHITE, 0.38, 0.04, 0.18)
	k.box(Vector3(c1_w, c1_h, c1_l), Vector3(0.0, d1_y + c1_h * 0.5, c1_z), 0.08 if k.lod == 0 else 0.0)
	k.livery(1, 0.34, 0.06, 0.20)
	k.box(Vector3(c1_w + 0.10, 0.36, c1_l + 0.10), Vector3(0.0, d1_y + c1_h - 0.18, c1_z), 0.0)
	if k.lod < 2:
		_porthole_row(k, -1.0, c1_w * 0.5, d1_y + 1.38, c1_z - 3.0, c1_z + 3.0, 4, 0.23, true)
		_porthole_row(k, 1.0, c1_w * 0.5, d1_y + 1.38, c1_z - 3.0, c1_z + 3.0, 4, 0.23, true)
		_window_row_z(k, -1.0, c1_z - c1_l * 0.5, d1_y + 1.42, -1.5, 1.5, 3, 0.66, 0.72, true)
		if k.lod == 0:
			k.paint(Color("#c4beb0"), 0.42, 0.06, 0.22)
			k.box(Vector3(0.88, 1.85, 0.12), Vector3(-1.3, d1_y + 0.96, c1_z + c1_l * 0.5 + 0.04), 0.0)
			k.steel()
			for st: int in range(6):
				var tf: float = float(st) / 5.0
				k.box(Vector3(0.75, 0.06, 0.24), Vector3(1.6, d1_y + 0.35 + tf * 2.0, c1_z + c1_l * 0.5 + 1.15 - tf * 1.0), 0.0)
			for sx: float in [1.2, 2.0]:
				_pipe(k, [Vector3(sx, d1_y + 0.2, c1_z + c1_l * 0.5 + 1.3), Vector3(sx, d1_y + c1_h + 0.8, c1_z + c1_l * 0.5 + 0.1)], 0.03, 4)
			for s: float in [-1.0, 1.0]:
				k.paint(ORANGE_MARINE, 0.40, 0.0, 0.12)
				k.cyl(0.34, 0.12, Vector3(s * (c1_w * 0.5 + 0.07), d1_y + 1.35, c1_z + 3.9), "x", 8)

	# 3) 2층 전방위 파노라마 조타실
	var d2_y: float = d1_y + c1_h
	var br_w: float = 4.3
	var br_h: float = 2.35
	var br_l: float = 4.6
	var br_z: float = -3.1
	if k.lod < 2:
		k.paint(DECK_STEEL, 0.48, 0.06, 0.22)
		k.box(Vector3(c1_w + 0.30, 0.16, c1_l + 0.30), Vector3(0.0, d2_y + 0.08, c1_z), 0.0)
		_rect_railing(k, 0.0, d2_y + 0.16, c1_z, c1_w + 0.12, c1_l + 0.12, 0.96, 2.4)
	k.paint(HULL_WHITE, 0.36, 0.04, 0.16)
	k.box(Vector3(br_w, 1.02, br_l), Vector3(0.0, d2_y + 0.60, br_z), 0.0)
	if k.lod >= 2:
		k.lit_glass()
		k.box(Vector3(br_w - 0.16, 1.05, br_l - 0.16), Vector3(0.0, d2_y + 1.62, br_z), 0.0)
	else:
		k.lit_glass()
		k.box(Vector3(br_w - 0.24, 1.02, br_l - 0.24), Vector3(0.0, d2_y + 1.62, br_z), 0.0)
		k.paint(HULL_WHITE, 0.38, 0.05, 0.16)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.24, 1.15, 0.24), Vector3(sx * (br_w * 0.5 - 0.06), d2_y + 1.62, br_z + sz * (br_l * 0.5 - 0.06)), 0.0)
		if k.lod == 0:
			k.paint(Color("#363d44"), 0.36, 0.35, 0.14)
			for mx: float in [-0.75, 0.75]:
				k.box(Vector3(0.10, 1.06, 0.16), Vector3(mx, d2_y + 1.62, br_z - br_l * 0.5 + 0.02), 0.0)
				k.box(Vector3(0.10, 1.06, 0.16), Vector3(mx, d2_y + 1.62, br_z + br_l * 0.5 - 0.02), 0.0)
			for mz: float in [-0.8, 0.8]:
				k.box(Vector3(0.16, 1.06, 0.10), Vector3(-br_w * 0.5 + 0.02, d2_y + 1.62, br_z + mz), 0.0)
				k.box(Vector3(0.16, 1.06, 0.10), Vector3(br_w * 0.5 - 0.02, d2_y + 1.62, br_z + mz), 0.0)
	var roof_y: float = d2_y + br_h
	k.paint(HULL_WHITE, 0.38, 0.04, 0.16)
	k.box(Vector3(br_w + 0.65, 0.24, br_l + 0.85), Vector3(0.0, roof_y - 0.05, br_z - 0.08), 0.0)
	k.livery(2, 0.34, 0.06, 0.16)
	k.box(Vector3(br_w + 0.72, 0.12, br_l + 0.90), Vector3(0.0, roof_y + 0.08, br_z - 0.08), 0.0)

	# 4) 쌍연돌
	var fn_z: float = 1.25
	for s: float in [-1.0, 1.0]:
		var fx: float = s * 1.48
		k.livery(1, 0.34, 0.06, 0.22)
		k.box(Vector3(0.92, 2.95, 1.45), Vector3(fx, d2_y + 1.55, fn_z), 0.06 if k.lod == 0 else 0.0)
		k.paint(HULL_DARK, 0.38, 0.08, 0.35)
		k.box(Vector3(0.84, 0.62, 1.32), Vector3(fx, d2_y + 3.25, fn_z + 0.08), 0.0)
		if k.lod < 2:
			k.iron()
			k.cyl(0.18, 0.95, Vector3(fx, d2_y + 3.85, fn_z + 0.12), "y", 6 if k.lod == 0 else 5)
			if k.lod == 0:
				k.livery(2, 0.34, 0.06, 0.16)
				k.box(Vector3(0.96, 0.28, 1.49), Vector3(fx, d2_y + 2.55, fn_z), 0.0)

	# 5) 지붕 마스트 + 레이더 + 소화포 + 탐조등 + 항해등
	k.paint(HULL_WHITE, 0.38, 0.06, 0.18)
	if k.lod >= 2:
		k.cyl(0.14, 4.4, Vector3(0.0, roof_y + 2.2, br_z + 0.6), "y", 5)
		k.box(Vector3(2.4, 0.18, 0.22), Vector3(0.0, roof_y + 3.4, br_z + 0.6), 0.0)
	else:
		for s: float in [-1.0, 1.0]:
			_pipe(k, [
				Vector3(s * 0.95, roof_y + 0.1, br_z + 0.9),
				Vector3(s * 0.28, roof_y + 4.3, br_z + 1.5),
			], 0.09, 5 if k.lod == 0 else 4)
		_pipe(k, [Vector3(-1.35, roof_y + 2.9, br_z + 1.3), Vector3(1.35, roof_y + 2.9, br_z + 1.3)], 0.055, 4)
		_pipe(k, [Vector3(-0.75, roof_y + 4.2, br_z + 1.5), Vector3(0.75, roof_y + 4.2, br_z + 1.5)], 0.045, 4)
		k.bright_steel()
		k.cyl(0.22, 0.28, Vector3(0.0, roof_y + 3.10, br_z + 1.1), "y", 6)
		k.box(Vector3(1.85, 0.16, 0.24), Vector3(0.0, roof_y + 3.32, br_z + 1.1), 0.0)
		k.glow(Color("#fff2cc"), 0.55, false)
		k.ball(0.14, Vector3(0.0, roof_y + 3.75, br_z + 1.42), 6)
		k.ball(0.14, Vector3(0.0, roof_y + 4.55, br_z + 1.52), 6)
		if k.lod == 0:
			for s: float in [-1.0, 1.0]:
				k.paint(HULL_WHITE, 0.34, 0.04, 0.10)
				k.cyl(0.32, 1.10, Vector3(s * 2.15, d2_y + 0.55, 0.0), "z", 8)
				k.paint(RED_BUOY, 0.36, 0.08, 0.14)
				k.cyl(0.11, 0.72, Vector3(s * 1.45, roof_y + 0.45, br_z - 1.55), "y", 6)
				_pipe(k, [
					Vector3(s * 1.45, roof_y + 0.80, br_z - 1.55),
					Vector3(s * 1.45, roof_y + 1.05, br_z - 2.25),
				], 0.085, 5)
			k.iron()
			k.cyl(0.16, 0.24, Vector3(0.0, roof_y + 0.36, br_z - 2.10), "z", 6)
			k.glow(Color("#fff4d6"), 0.75, true)
			k.ball(0.15, Vector3(0.0, roof_y + 0.36, br_z - 2.24), 6)
			k.glow(Color("#ffe2a0"), 0.65, true)
			k.box(Vector3(0.60, 0.16, 0.14), Vector3(0.0, roof_y + 0.22, br_z + br_l * 0.5 + 0.42), 0.0)
	_nav_lights(k, br_w * 0.5 + 0.18, roof_y - 0.18, br_z - 1.6, fb + 1.0, L * 0.48, 0.13)

	# 6) 후방 예인 작업갑판: 윈치 + 예인 아치 + 선미 롤러 페어리드 + 로프 + 볼라드
	if k.lod < 2:
		var wy: float = fb + 0.12
		k.iron()
		k.box(Vector3(2.8, 0.95, 1.85), Vector3(0.0, wy + 0.48, 4.8), 0.0)
		k.paint(Color("#545b62"), 0.44, 0.60, 0.35)
		k.cyl(0.58, 1.95, Vector3(0.0, wy + 0.72, 4.8), "x", 10 if k.lod == 0 else 6)
		k.paint(HULL_CREAM, 0.40, 0.06, 0.22)
		for az: float in [7.2, 9.6]:
			var hw_a: float = 2.60 if az < 8.5 else 2.20
			var arch_pts: Array = []
			var ac: int = 7 if k.lod == 0 else 5
			for ai: int in range(ac):
				var a: float = lerpf(0.0, PI, float(ai) / float(ac - 1))
				arch_pts.append(Vector3(cos(a) * hw_a, wy + 0.08 + sin(a) * 1.12, az))
			_pipe(k, arch_pts, 0.10, 5 if k.lod == 0 else 4)
		# 선수 윈치
		k.iron()
		k.box(Vector3(2.0, 0.75, 1.4), Vector3(0.0, fb + 0.75, -8.8), 0.0)
		k.steel()
		k.cyl(0.35, 1.5, Vector3(0.0, fb + 0.92, -8.8), "x", 6)
		if k.lod == 0:
			# 선미 중앙 페어리드(예인 로프 고정구) + 예인 로프
			k.iron()
			k.box(Vector3(0.75, 0.55, 0.45), Vector3(0.0, wy + 0.35, 11.45), 0.0)
			k.paint(Color("#c4a872"), 0.50, 0.0, 0.30)
			_pipe(k, [
				Vector3(0.0, wy + 0.85, 5.4), Vector3(0.0, wy + 1.24, 7.2),
				Vector3(0.0, wy + 1.24, 9.6), Vector3(0.0, wy + 0.55, 11.45),
			], 0.06, 4)
			for s: float in [-1.0, 1.0]:
				_bollard(k, Vector3(s * 3.15, wy, 6.2), 0.95)
				_bollard(k, Vector3(s * 2.75, fb + 0.55, -7.8), 0.85)


# ==============================================================================
# 2. yacht_a — 14m 세일 요트 (길이 14m × 폭 4.1m, 작은 배 예산 1,500~5,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _yacht_a(k: MeshKit) -> void:
	var L: float = 14.0
	var B: float = 4.1
	var fb: float = 1.18
	var bow_sh: float = 0.42
	var stn_sh: float = 0.14
	var bow_rake: float = 1.45

	# 1) 날렵한 순백색 요트 선체 + 티크 데크
	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -0.78, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.20, "stern_fullness": 0.58, "transom": true, "mid_full": 1.65,
		"camber": 0.10, "hull_color": HULL_WHITE, "hull_rough": 0.24, "hull_metal": 0.04,
		"hull_grime": 0.12, "antifoul_color": HULL_NAVY, "boot_color": Color("#2a5578"),
		"wl_grime": 0.18, "boot_grime": 0.15, "deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 0.0, "rudder": false,
		"n_long": 14 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 수중 핀 킬 + 벌브 추 + 스페이드 러더
	if k.lod < 2:
		k.paint(HULL_NAVY, 0.36, 0.06, 0.18)
		k.box(Vector3(0.20, 1.35, 1.85), Vector3(0.0, -1.35, -0.35), 0.0)
		k.paint(Color("#25303c"), 0.38, 0.15, 0.20)
		k.cyl(0.24, 2.25, Vector3(0.0, -1.95, -0.25), "z", 8 if k.lod == 0 else 5)
		k.paint(HULL_NAVY, 0.38, 0.06, 0.18)
		k.box(Vector3(0.14, 1.15, 0.68), Vector3(0.0, -1.15, 5.15), 0.0)

	# 현측 회사색 스트라이프 (LOD 0 전용)
	if k.lod == 0:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var sp: Array = []
			for i: int in range(1, us.size() - 1):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.85, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.85, B * 0.5, 1.65, 0.20, 0.58, true, false)
				sp.append(Vector3(side * (hw + 0.03), yd - 0.22, z))
			k.livery(1, 0.28, 0.06, 0.10)
			_pipe(k, sp, 0.075, 4)

	# 2) 코치루프(선실 지붕) + 측면 틸트 유리창 + 콕핏 벤치 & 조타 휠
	var dy: float = fb + 0.08
	k.paint(HULL_WHITE, 0.26, 0.04, 0.10)
	if k.lod >= 1:
		k.box(Vector3(2.55, 0.72, 6.2), Vector3(0.0, dy + 0.36, -0.8), 0.0)
		if k.lod == 1:
			for s: float in [-1.0, 1.0]:
				k.lit_glass()
				k.box(Vector3(0.08, 0.28, 3.85), Vector3(s * 1.31, dy + 0.42, -0.45), 0.0)
	else:
		k.extrude(MeshKit.body_profile(2.65, dy - 0.05, dy + 0.76, 0.26, 0.06, 3), -4.2, 2.5, 0.5, [
			[-4.3, 0.62, 0.65, 0.22], [-2.5, 0.96, 1.0, 0.0],
			[2.2, 1.0, 1.0, 0.0], [2.6, 0.95, 0.92, 0.04],
		])
		# 코치루프 측면 길쭉한 유리창 (밤에 따뜻하게 점등)
		for s: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(0.08, 0.28, 3.85), Vector3(s * 1.31, dy + 0.42, -0.45), 0.0)
		# 선미 콕핏 코밍 벽 + 티크 벤치 + 조타 스탠드와 쌍 휠
		k.paint(HULL_WHITE, 0.28, 0.04, 0.10)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.28, 0.46, 3.8), Vector3(s * 1.35, dy + 0.23, 4.55), 0.0)
			k.wood(WOOD_TEAK)
			k.box(Vector3(0.42, 0.12, 3.4), Vector3(s * 1.05, dy + 0.20, 4.45), 0.0)
		if k.lod == 0:
			# 조타 콘솔 + 휠 링
			k.paint(HULL_WHITE, 0.30, 0.04, 0.10)
			k.box(Vector3(0.55, 0.78, 0.42), Vector3(0.0, dy + 0.39, 5.10), 0.0)
			k.bright_steel()
			var wh_pts: Array = []
			for wi: int in range(13):
				var wa: float = TAU * float(wi) / 12.0
				wh_pts.append(Vector3(cos(wa) * 0.44, dy + 0.85 + sin(wa) * 0.44, 5.36))
			_pipe(k, wh_pts, 0.025, 4)
			# 선실 입구 슬라이딩 해치 + 콕핏 야간 무드등
			k.wood(WOOD_DARK)
			k.box(Vector3(0.76, 0.56, 0.12), Vector3(0.0, dy + 0.36, 2.62), 0.0)
			k.glow(Color("#ffe2a8"), 0.55, true)
			k.ball(0.09, Vector3(0.0, dy + 0.84, 5.10), 6)
			# 선수·선미 스테인리스 펄핏 난간
			_railing(k, [
				Vector3(-1.82, dy + 0.04, 2.8), Vector3(-1.90, dy + 0.06, -1.5),
				Vector3(-1.25, dy + 0.18, -4.8), Vector3(0.0, fb + bow_sh + 0.05, -6.75),
				Vector3(1.25, dy + 0.18, -4.8), Vector3(1.90, dy + 0.06, -1.5),
				Vector3(1.82, dy + 0.04, 2.8),
			], 0.68, 2.6, Color("#d4dae0"))

	# 3) 알루미늄 마스트(높이 16.5m) + 스프레더 2단 + 메인 붐 + 삭구(스테이/슈라우드)
	var mz: float = -1.15
	var m_base_y: float = dy + 0.72
	var m_h: float = 15.8
	var m_top_y: float = m_base_y + m_h
	k.bright_steel()
	k.cone(0.15, 0.08, m_h, Vector3(0.0, m_base_y + m_h * 0.5, mz), "y", 8 if k.lod == 0 else 5)
	# 메인 붐 (살짝 우현으로 틀어진 항해 자세)
	var boom_y: float = m_base_y + 1.15
	var boom_end := Vector3(1.45, boom_y + 0.25, mz + 5.65)
	_pipe(k, [Vector3(0.0, boom_y, mz + 0.12), boom_end], 0.09, 6 if k.lod == 0 else 4)
	if k.lod == 0:
		# 스프레더 2단
		for sp_h: Array in [[m_base_y + 5.8, 1.55], [m_base_y + 10.6, 1.10]]:
			_pipe(k, [Vector3(-float(sp_h[1]), float(sp_h[0]), mz), Vector3(float(sp_h[1]), float(sp_h[0]), mz)], 0.045, 4)
		# 포어스테이, 백스테이, 좌우 슈라우드
		k.steel()
		_pipe(k, [Vector3(0.0, fb + bow_sh, -L * 0.49), Vector3(0.0, m_top_y - 0.3, mz)], 0.024, 4)
		_pipe(k, [Vector3(0.0, fb + stn_sh + 0.1, L * 0.48), Vector3(0.0, m_top_y - 0.2, mz)], 0.024, 4)
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 1.82, dy + 0.05, mz + 0.35), Vector3(s * 1.50, m_base_y + 5.8, mz), Vector3(0.0, m_top_y - 0.4, mz)], 0.022, 4)
		# 마스트 톱 백등 + 뱃머리 항해등
		k.glow(Color("#f4f8ff"), 0.50, false)
		k.ball(0.11, Vector3(0.0, m_top_y + 0.16, mz), 6)
		_nav_lights(k, 1.20, dy + 0.65, -4.4, dy + 0.42, L * 0.49, 0.09)
	elif k.lod == 1:
		k.glow(Color("#f4f8ff"), 0.50, false)
		k.box(Vector3(0.18, 0.18, 0.18), Vector3(0.0, m_top_y + 0.16, mz), 0.0)

	# 4) 바람을 가득 머금은 3D 곡면 메인세일 & 지브세일 (양면 닫힌 loft)
	var bdir := Vector3(0.92, 0.0, -0.38).normalized()
	k.paint(SAIL_WHITE, 0.44, 0.0, 0.08)
	_sail_3d(
		k,
		Vector3(0.05, boom_y + 0.08, mz + 0.16),
		boom_end + Vector3(0.0, 0.08, -0.10),
		Vector3(0.0, m_top_y - 0.35, mz + 0.10),
		Vector3(0.18, m_top_y - 0.40, mz + 0.48),
		bdir, 1.05, 0.05, 6, 5
	)
	# 메인세일 상부 회사색 장식 띠 (LOD 0 전용)
	if k.lod == 0:
		k.livery(1, 0.42, 0.0, 0.06)
		_sail_3d(
			k,
			Vector3(0.02, lerpf(boom_y, m_top_y, 0.58), mz + 0.14),
			Vector3(0.66, lerpf(boom_y, m_top_y, 0.58), mz + 2.42),
			Vector3(0.01, lerpf(boom_y, m_top_y, 0.68), mz + 0.13),
			Vector3(0.52, lerpf(boom_y, m_top_y, 0.68), mz + 1.92),
			bdir, 0.92, 0.08, 2, 4
		)
	# 선수 삼각 지브세일
	k.paint(SAIL_WHITE.darkened(0.03), 0.44, 0.0, 0.08)
	_sail_3d(
		k,
		Vector3(0.0, fb + bow_sh + 0.25, -L * 0.48),
		Vector3(1.45, dy + 0.95, mz + 0.75),
		Vector3(0.0, m_top_y - 0.65, mz - 0.12),
		Vector3(0.08, m_top_y - 0.72, mz - 0.04),
		bdir, 0.88, 0.045, 5, 4
	)


# ==============================================================================
# 3. yacht_b — 24m 럭셔리 모터 요트 (길이 24m × 폭 6.0m, 작은 배 예산 1,500~5,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _yacht_b(k: MeshKit) -> void:
	var L: float = 24.0
	var B: float = 6.0
	var fb: float = 2.05
	var bow_sh: float = 0.75
	var stn_sh: float = -0.35
	var bow_rake: float = 2.95

	# 1) 날렵한 유선형 고속 모터요트 선체 + 티크 선수·선미 갑판
	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.35, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.34, "stern_fullness": 0.84, "transom": true, "mid_full": 2.0,
		"camber": 0.08, "hull_color": HULL_WHITE, "hull_rough": 0.22, "hull_metal": 0.04,
		"hull_grime": 0.08, "antifoul_color": HULL_NAVY, "boot_color": Color("#1d3b5c"),
		"wl_grime": 0.16, "boot_grime": 0.14, "deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 0.0, "rudder": true,
		"n_long": 14 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 선미 수영 플랫폼(낮은 티크 데크) + 선체 측면 객실 파노라마 창 + 회사색 유선 띠
	k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
	k.box(Vector3(4.9, 0.42, 1.85), Vector3(0.0, 0.48, L * 0.5 + 0.72), 0.0)
	k.wood(WOOD_TEAK)
	k.box(Vector3(4.7, 0.08, 1.72), Vector3(0.0, 0.72, L * 0.5 + 0.70), 0.0)
	if k.lod == 0:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var st_pts: Array = []
			for i: int in range(1, us.size() - 1):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.88, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.88, B * 0.5, 2.0, 0.34, 0.84, true, false)
				st_pts.append(Vector3(side * (hw + 0.04), yd - 0.16, z))
			k.livery(1, 0.26, 0.06, 0.08)
			_pipe(k, st_pts, 0.09, 4)
			# 선체 측면 하부 선실 대형 유리창 (밤에 은은하게 점등)
			k.lit_glass()
			k.box(Vector3(0.10, 0.54, 4.4), Vector3(side * 2.94, 1.18, 0.6), 0.0)
			k.box(Vector3(0.10, 0.42, 2.4), Vector3(side * 2.66, 1.32, -4.6), 0.0)
		# 선미 수영 플랫폼 좌우 계단 + 수중 야간 LED
		k.paint(HULL_WHITE, 0.26, 0.04, 0.08)
		for s: float in [-1.0, 1.0]:
			for st: int in range(4):
				var tf: float = float(st) / 3.0
				k.box(Vector3(0.92, 0.16, 0.32), Vector3(s * 2.05, lerpf(0.82, 1.66, tf), lerpf(11.95, 11.05, tf)), 0.0)
		k.glow(Color("#3ce8ff"), 0.50, true)
		for ux: float in [-1.6, 0.0, 1.6]:
			k.box(Vector3(0.55, 0.08, 0.08), Vector3(ux, 0.22, L * 0.5 + 1.64), 0.0)
	elif k.lod == 1:
		for side: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(0.10, 0.52, 4.2), Vector3(side * 2.94, 1.18, 0.6), 0.0)

	# 2) 유선형 1층 메인 살롱 (앞으로 매끈하게 누운 블랙 파노라마 윈드실드)
	var d1_y: float = fb - 0.05
	k.paint(HULL_WHITE, 0.22, 0.04, 0.08)
	if k.lod >= 1:
		k.box(Vector3(4.8, 2.2, 12.6), Vector3(0.0, d1_y + 1.1, 1.6), 0.0)
		for s: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(0.10, 1.02, 9.2), Vector3(s * 2.42, d1_y + 1.22, 1.8), 0.0)
	else:
		k.extrude(MeshKit.body_profile(4.95, d1_y, d1_y + 2.25, 0.42, 0.10, 4), -4.8, 8.2, 0.5, [
			[-5.4, 0.72, 0.78, 0.38], [-2.2, 0.98, 1.0, 0.0],
			[6.8, 1.0, 1.0, 0.0], [8.4, 0.94, 0.92, 0.12],
		])
		# 살롱 측면 길고 날렵한 파노라마 유리창 + 수직 블랙 필러
		for s: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(0.10, 1.05, 9.2), Vector3(s * 2.45, d1_y + 1.24, 1.9), 0.0)
			if k.lod == 0:
				k.paint(Color("#1a2028"), 0.28, 0.30, 0.06)
				k.box(Vector3(0.14, 0.09, 9.4), Vector3(s * 2.48, d1_y + 1.78, 1.9), 0.0)
				k.box(Vector3(0.14, 0.09, 9.4), Vector3(s * 2.48, d1_y + 0.70, 1.9), 0.0)
				for mz: float in [-1.2, 1.8, 4.8]:
					k.box(Vector3(0.14, 1.08, 0.16), Vector3(s * 2.48, d1_y + 1.24, mz), 0.0)
		# 전면 경사 대형 윈드실드 (앞쪽으로 시원하게 눕힌 파노라마 유리)
		var wk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.54), Vector3(0.0, d1_y + 1.25, -4.45))
		k.lit_glass()
		k.box(Vector3(3.85, 1.25, 0.12), Vector3.ZERO, 0.0)
		if k.lod == 0:
			k.paint(Color("#1a2028"), 0.28, 0.30, 0.06)
			for wx: float in [-1.92, -0.65, 0.65, 1.92]:
				k.box(Vector3(0.10, 1.28, 0.16), Vector3(wx, 0.0, -0.02), 0.0)
		k.xf = wk
		# 후방 살롱 유리 슬라이딩 도어 + 차양 지지 기둥 + 선미 라운지 소파
		k.lit_glass()
		k.box(Vector3(3.2, 1.72, 0.10), Vector3(0.0, d1_y + 1.05, 8.24), 0.0)
		k.paint(Color("#1a2028"), 0.28, 0.30, 0.06)
		for dx: float in [-1.62, 0.0, 1.62]:
			k.box(Vector3(0.10, 1.76, 0.14), Vector3(dx, d1_y + 1.05, 8.26), 0.0)
		# 플라이브리지 후방 연장 지붕 지지 기둥 2개
		k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, 2.25, 0.28), Vector3(s * 2.15, d1_y + 1.12, 10.2), 0.0)
		k.box(Vector3(4.5, 0.24, 2.6), Vector3(0.0, d1_y + 2.25, 9.2), 0.0)
		k.paint(Color("#ece6d8"), 0.45, 0.0, 0.08)
		k.box(Vector3(3.2, 0.45, 0.72), Vector3(0.0, fb + 0.08, 10.2), 0.0)
		k.box(Vector3(3.2, 0.55, 0.20), Vector3(0.0, fb + 0.52, 10.52), 0.0)
		k.wood(WOOD_TEAK)
		k.box(Vector3(1.65, 0.08, 0.85), Vector3(0.0, fb + 0.55, 9.25), 0.0)
		k.bright_steel()
		k.cyl(0.06, 0.65, Vector3(0.0, fb + 0.22, 9.25), "y", 6)

	# 3) 2층 오픈 플라이브리지 + 스포티 후퇴형 레이더 아치 + 위성 돔
	var d2_y: float = d1_y + 2.25
	k.paint(HULL_WHITE, 0.22, 0.04, 0.08)
	k.box(Vector3(4.3, 0.22, 9.4), Vector3(0.0, d2_y + 0.11, 2.5), 0.0)
	if k.lod >= 1:
		k.box(Vector3(3.9, 0.85, 4.2), Vector3(0.0, d2_y + 0.52, 0.2), 0.0)
		k.livery(1, 0.26, 0.06, 0.08)
		k.box(Vector3(4.2, 0.22, 9.2), Vector3(0.0, d2_y + 0.26, 2.5), 0.0)
		# LOD 1/2에서도 레이더 아치 기둥 2개를 바닥에 단단히 연결 (떠 보이지 않게!)
		k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, 2.2, 0.45), Vector3(s * 1.85, d2_y + 1.25, 3.6), 0.0)
		k.box(Vector3(4.0, 0.30, 1.05), Vector3(0.0, d2_y + 2.38, 3.6), 0.0)
		if k.lod == 1:
			k.paint(Color("#f7f8fa"), 0.18, 0.0, 0.04)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.60, 0.55, 0.60), Vector3(s * 1.18, d2_y + 2.75, 3.6), 0.0)
	else:
		# 전면 곡선 윙 코밍 + 경사 방풍 유리
		k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
		k.box(Vector3(4.1, 0.72, 2.6), Vector3(0.0, d2_y + 0.48, -0.6), 0.0)
		k.livery(1, 0.26, 0.06, 0.08)
		k.box(Vector3(4.24, 0.24, 9.2), Vector3(0.0, d2_y + 0.28, 2.5), 0.0)
		var fk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.68), Vector3(0.0, d2_y + 1.05, -1.75))
		k.glass()
		k.box(Vector3(3.4, 0.72, 0.08), Vector3.ZERO, 0.0)
		k.xf = fk
		# 후퇴형 스포티 레이더 아치 윙 (모터요트의 핵심 아이콘!)
		k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
		for s: float in [-1.0, 1.0]:
			_pipe(k, [
				Vector3(s * 2.02, d2_y + 0.22, 1.4),
				Vector3(s * 1.88, d2_y + 1.85, 3.1),
				Vector3(s * 1.62, d2_y + 2.38, 3.85),
			], 0.20, 6 if k.lod == 0 else 4)
		k.box(Vector3(3.75, 0.28, 1.10), Vector3(0.0, d2_y + 2.42, 3.85), 0.0)
		# 위성통신 돔 2기 + 레이더 바 + 마스트 백등
		k.paint(Color("#f7f8fa"), 0.18, 0.0, 0.04)
		for s: float in [-1.0, 1.0]:
			k.ball(0.36, Vector3(s * 1.18, d2_y + 2.86, 3.85), 8 if k.lod == 0 else 5)
		k.bright_steel()
		k.cyl(0.06, 1.35, Vector3(0.0, d2_y + 3.15, 3.90), "y", 5)
		k.box(Vector3(1.15, 0.12, 0.18), Vector3(0.0, d2_y + 3.22, 3.85), 0.0)
		k.glow(Color("#f4f8ff"), 0.48, false)
		k.ball(0.11, Vector3(0.0, d2_y + 3.88, 3.90), 6)
		if k.lod == 0:
			# 플라이브리지 라운지 소파 + 조타 의자 + 선베드 쿠션(선수) + 난간 + 야간 데크 조명
			k.paint(Color("#efeae0"), 0.44, 0.0, 0.06)
			k.box(Vector3(2.8, 0.36, 0.65), Vector3(0.0, d2_y + 0.40, 5.65), 0.0)
			k.box(Vector3(0.65, 0.36, 2.4), Vector3(1.32, d2_y + 0.40, 4.45), 0.0)
			k.box(Vector3(0.65, 0.36, 2.4), Vector3(-1.32, d2_y + 0.40, 4.45), 0.0)
			k.wood(WOOD_TEAK)
			k.box(Vector3(1.35, 0.08, 1.25), Vector3(0.0, d2_y + 0.65, 4.45), 0.0)
			# 선수 선베드 쿠션
			k.paint(Color("#f2eee4"), 0.44, 0.0, 0.06)
			k.box(Vector3(2.35, 0.24, 2.65), Vector3(0.0, fb + 0.38, -7.25), 0.0)
			# 선수 스테인리스 난간
			_railing(k, [
				Vector3(-2.55, fb + 0.14, -4.5), Vector3(-1.95, fb + 0.32, -8.2),
				Vector3(0.0, fb + bow_sh + 0.04, -11.5),
				Vector3(1.95, fb + 0.32, -8.2), Vector3(2.55, fb + 0.14, -4.5),
			], 0.72, 2.6, Color("#d4dae0"))
			# 아치 하부 따뜻한 야간 조명
			k.glow(Color("#ffe2a6"), 0.60, true)
			k.box(Vector3(2.2, 0.08, 0.18), Vector3(0.0, d2_y + 2.24, 3.85), 0.0)
		_nav_lights(k, 2.52, d1_y + 2.02, -3.2, d1_y + 1.1, 8.4, 0.11)


# ==============================================================================
# 4. trawler_a — 그물 단 어선 (22m × 6.8m, 작은 배 예산 1,500~5,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _trawler_a(k: MeshKit) -> void:
	var L: float = 22.0
	var B: float = 6.8
	var fb: float = 1.90
	var bow_sh: float = 1.25
	var stn_sh: float = 0.12
	var bow_rake: float = 2.05

	# 1) 높은 선수 시어와 넓고 낮은 어로 갑판을 가진 실용적 어선 선체
	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.55, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.44, "stern_fullness": 0.76, "transom": true, "mid_full": 2.35,
		"camber": 0.12, "hull_color": HULL_TEAL, "hull_rough": 0.40, "hull_metal": 0.06,
		"hull_grime": 0.42, "antifoul_color": ANTIFOUL, "boot_color": BOOT_BLACK,
		"deck_wood": true, "deck_color": WOOD_WEATHERED,
		"bulwark_h": 0.92, "bulwark_color": HULL_TEAL, "rail_cap_color": HULL_CREAM,
		"bulwark_close_stern": false,
		"n_long": 14 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 현측 흰색 줄무늬 + 타이어 방현재 + 선미 트롤 램프 (LOD 0 전용으로 LOD 1 25% 준수)
	if k.lod == 0:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var sp: Array = []
			for i: int in range(1, us.size() - 1):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.92, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.92, B * 0.5, 2.35, 0.44, 0.76, true, false)
				sp.append(Vector3(side * (hw + 0.04), yd - 0.18, z))
			k.paint(HULL_CREAM, 0.42, 0.04, 0.30)
			_pipe(k, sp, 0.11, 4)
		for uf: float in [0.28, 0.54, 0.78]:
			var yf: float = _hull_sheer_y(uf, fb, bow_sh, stn_sh) - 0.55
			var zf: float = _hull_station_z(uf, 0.80, L, bow_rake, false)
			var hwf: float = _hull_half_width(uf, 0.80, B * 0.5, 2.35, 0.44, 0.76, true, false)
			for side: float in [-1.0, 1.0]:
				_tire_fender(k, Vector3(side * (hwf + 0.14), yf, zf), "x", 0.38, 0.20)
		k.paint(HULL_TEAL, 0.42, 0.06, 0.38)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, 0.95, 2.2), Vector3(s * 1.65, fb + 0.50, 9.65), 0.0)

	# 2) 전방 배치 선실 + 2층 조타실 + 연돌 + 집어등(야간 점등)
	var d1_y: float = fb + 0.16
	var c_z: float = -3.8
	k.paint(HULL_CREAM, 0.42, 0.04, 0.26)
	k.box(Vector3(4.5, 2.35, 6.2), Vector3(0.0, d1_y + 1.18, c_z), 0.0)
	k.livery(1, 0.36, 0.06, 0.24)
	k.box(Vector3(4.58, 0.36, 6.28), Vector3(0.0, d1_y + 2.15, c_z), 0.0)
	if k.lod < 2:
		_porthole_row(k, -1.0, 2.25, d1_y + 1.32, c_z - 1.8, c_z + 1.8, 3, 0.20, true)
		_porthole_row(k, 1.0, 2.25, d1_y + 1.32, c_z - 1.8, c_z + 1.8, 3, 0.20, true)
	# 2층 조타실 (앞면 창이 살짝 앞으로 기울어진 전형적 북해/원양 어선 조타실)
	var d2_y: float = d1_y + 2.35
	k.paint(HULL_WHITE, 0.40, 0.04, 0.22)
	k.box(Vector3(3.6, 2.15, 3.8), Vector3(0.0, d2_y + 1.08, c_z - 0.35), 0.0)
	k.paint(Color("#c4422a"), 0.40, 0.06, 0.24)
	k.box(Vector3(4.05, 0.22, 4.35), Vector3(0.0, d2_y + 2.22, c_z - 0.42), 0.0)
	_window_row_z(k, -1.0, c_z - 2.25, d2_y + 1.42, -1.25, 1.25, 3, 0.72, 0.80, true)
	if k.lod < 2:
		_window_row_x(k, -1.0, 1.80, d2_y + 1.42, c_z - 1.35, c_z + 0.55, 2, 0.82, 0.80, true)
		_window_row_x(k, 1.0, 1.80, d2_y + 1.42, c_z - 1.35, c_z + 0.55, 2, 0.82, 0.80, true)
		_window_row_z(k, 1.0, c_z + 1.55, d2_y + 1.42, -1.05, 1.05, 2, 0.76, 0.76, true)
	# 후방 연돌 (조타실 바로 뒤)
	k.livery(1, 0.38, 0.06, 0.28)
	k.cyl(0.55, 3.25, Vector3(0.0, d2_y + 1.62, c_z + 2.25), "y", 10 if k.lod == 0 else 6)
	k.paint(HULL_DARK, 0.42, 0.08, 0.38)
	k.cyl(0.57, 0.65, Vector3(0.0, d2_y + 3.25, c_z + 2.25), "y", 10 if k.lod == 0 else 6)
	if k.lod < 2:
		k.iron()
		k.cyl(0.16, 0.75, Vector3(0.0, d2_y + 3.80, c_z + 2.25), "y", 6)

	# 3) 전방 마스트 + 좌우 아웃리거 붐 + 집어등
	var mast_y: float = d2_y + 2.25
	k.paint(HULL_CREAM, 0.42, 0.06, 0.24)
	k.cone(0.20, 0.09, 6.2, Vector3(0.0, mast_y + 3.1, c_z - 0.1), "y", 8 if k.lod == 0 else 5)
	if k.lod < 2:
		# 좌우 아웃리거(트롤 붐) 2개 — 비스듬히 바깥으로 뻗어 어선 실루엣을 완성
		k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.28)
		for s: float in [-1.0, 1.0]:
			var b_root := Vector3(s * 1.95, d1_y + 1.4, c_z + 1.8)
			var b_tip := Vector3(s * 5.85, d2_y + 4.4, c_z + 4.6)
			_pipe(k, [b_root, b_tip], 0.10, 5 if k.lod == 0 else 4)
			if k.lod == 0:
				k.iron()
				_pipe(k, [Vector3(0.0, mast_y + 5.2, c_z - 0.1), b_tip], 0.025, 4)
				_pipe(k, [b_tip, Vector3(b_tip.x, fb + 0.5, b_tip.z + 1.5)], 0.022, 4)
		# 조타실 앞·뒤 집어등 / 작업 투광등 (야간 점등)
		k.glow(Color("#fff2c8"), 0.72, true)
		for lx: float in [-1.2, 0.0, 1.2]:
			k.ball(0.15, Vector3(lx, mast_y + 0.35, c_z + 1.75), 5)
		k.glow(Color("#f4f8ff"), 0.50, false)
		k.ball(0.14, Vector3(0.0, mast_y + 6.3, c_z - 0.1), 6)
		_nav_lights(k, 1.92, d2_y + 2.05, c_z - 1.9, fb + 1.2, 9.8, 0.12)

	# 4) 핵심 어선 실루엣: 후방 대형 A-프레임 트롤 갠트리 + 어망 드럼 + 드리운 그물과 부표
	var wy: float = fb + 0.10
	# A-프레임 트롤 문주(선미 z = 8.4)
	k.paint(YELLOW_SAFETY, 0.42, 0.08, 0.32)
	var g_top_y: float = wy + 6.2
	for s: float in [-1.0, 1.0]:
		_pipe(k, [Vector3(s * 2.55, wy - 0.1, 7.2), Vector3(s * 1.95, g_top_y, 8.8)], 0.19, 6 if k.lod == 0 else 4)
		if k.lod < 2:
			_pipe(k, [Vector3(s * 2.55, wy - 0.1, 9.8), Vector3(s * 1.95, g_top_y, 8.8)], 0.15, 5 if k.lod == 0 else 4)
	_pipe(k, [Vector3(-2.10, g_top_y, 8.8), Vector3(2.10, g_top_y, 8.8)], 0.18, 6 if k.lod == 0 else 4)
	if k.lod == 0:
		# 갠트리 상부 도르래 블록 + 야간 작업등
		k.iron()
		for sx: float in [-1.15, 1.15]:
			k.box(Vector3(0.32, 0.48, 0.38), Vector3(sx, g_top_y - 0.35, 8.8), 0.0)
		k.glow(Color("#ffe2a4"), 0.65, true)
		k.box(Vector3(0.75, 0.18, 0.16), Vector3(0.0, g_top_y + 0.28, 8.6), 0.0)

	# 유압 어망 윈치 드럼 (말린 녹갈색 어망 코일)
	k.iron()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.32, 1.45, 1.45), Vector3(s * 1.75, wy + 0.72, 4.4), 0.0)
	k.paint(NET_GREEN, 0.94, 0.0, 0.45)
	k.cyl(0.86, 3.15, Vector3(0.0, wy + 0.95, 4.4), "x", 10 if k.lod == 0 else 6)

	# 어망 드럼에서 선미 트롤 램프를 넘어 수면 쪽으로 드리워진 짙은 3D 어망 + 주황 부표 줄
	k.paint(NET_GREEN, 0.95, 0.0, 0.55)
	var net_rings: Array = []
	var net_st: Array = [
		[Vector3(0.0, wy + 0.85, 5.2), 1.35, 0.28],
		[Vector3(0.0, wy + 0.45, 7.6), 1.42, 0.34],
		[Vector3(0.0, wy + 0.20, 10.0), 1.25, 0.36],
		[Vector3(0.0, 0.72, 11.4), 0.92, 0.44],
		[Vector3(0.0, -0.25, 12.6), 0.55, 0.38],
	]
	var ns: int = 8 if k.lod == 0 else 4
	for st: Array in net_st:
		var c: Vector3 = st[0]
		var rx: float = float(st[1])
		var ry: float = float(st[2])
		var ring: Array = []
		for j: int in range(ns):
			var a: float = TAU * float(j) / float(ns)
			ring.append(c + Vector3(cos(a) * rx, sin(a) * ry, 0.0))
		net_rings.append(ring)
	k.loft(net_rings, true, true, true, 0.9)

	# 주황색 그물 부표 줄 + 갑판 어획 상자
	if k.lod == 0:
		k.paint(ORANGE_MARINE, 0.34, 0.0, 0.14)
		for bi: int in range(5):
			var fx: float = lerpf(-1.05, 1.05, float(bi) / 4.0)
			k.ball(0.22, Vector3(fx, wy + 0.58, 9.6 + absf(fx) * 0.25), 6)
		for bz: float in [10.6, 11.5]:
			for s: float in [-1.0, 1.0]:
				k.ball(0.18, Vector3(s * 0.88, lerpf(1.45, 0.72, (bz - 10.2) / 1.5), bz), 6)
		# 갑판 어획 상자 6개 (파랑/주황)
		var crates: Array = [
			[Vector3(-1.8, wy + 0.28, 1.2), Color("#286496")],
			[Vector3(-1.8, wy + 0.28, 2.2), Color("#286496")],
			[Vector3(-1.8, wy + 0.80, 1.7), ORANGE_MARINE],
			[Vector3(1.8, wy + 0.28, 1.4), Color("#286496")],
			[Vector3(1.8, wy + 0.28, 2.4), ORANGE_MARINE],
			[Vector3(1.8, wy + 0.80, 1.9), Color("#286496")],
		]
		for cr: Array in crates:
			k.paint(cr[1], 0.42, 0.0, 0.18)
			k.box(Vector3(0.95, 0.50, 0.78), cr[0], 0.0)
		# 양현 트롤 케이블 (갠트리 상단 -> 수중 그물)
		k.iron()
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 1.15, g_top_y - 0.35, 8.8), Vector3(s * 0.95, 0.35, 11.8)], 0.032, 4)
