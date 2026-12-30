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
const SAND_WARM := Color("#b59866")
const ROCK_DARK := Color("#4c4c4a")
const ROCK_LIGHT := Color("#6d6a62")


static func names() -> Array:
	return [
		"tug_a",
		"yacht_a",
		"yacht_b",
		"trawler_a",
		"barge_a",
		"steamer_a",
		"cruise_a",
		"oldship_a",
		"rowers_a",
		"buoy_red_a",
		"buoy_green_a",
		"pier_wood_a",
		"marina_a",
		"fishfarm_a",
		"beach_a",
		"breakwater_a",
		"lighthouse_b",
		"oilrig_a",
		"offshore_wind_a",
		"offshore_rotor_a",
		"dolphin_a",
		"whale_a",
		"swan_a",
		"duck_a",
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
		"barge_a": _barge_a(k)
		"steamer_a": _steamer_a(k)
		"cruise_a": _cruise_a(k)
		"oldship_a": _oldship_a(k)
		"rowers_a": _rowers_a(k)
		"buoy_red_a": _buoy(k, true)
		"buoy_green_a": _buoy(k, false)
		"pier_wood_a": _pier_wood_a(k)
		"marina_a": _marina_a(k)
		"fishfarm_a": _fishfarm_a(k)
		"beach_a": _beach_a(k)
		"breakwater_a": _breakwater_a(k)
		"lighthouse_b": _lighthouse_b(k)
		"oilrig_a": _oilrig_a(k)
		"offshore_wind_a": _offshore_wind_a(k)
		"offshore_rotor_a": _offshore_rotor_a(k)
		"dolphin_a": _dolphin_a(k)
		"whale_a": _whale_a(k)
		"swan_a": _swan_a(k)
		"duck_a": _duck_a(k)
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


# ==============================================================================
# 공용 추가 도우미 (구명정, 울퉁불퉁 암반/화물 더미)
# ==============================================================================

# 구명정 + 대빗 1기 (외륜선·크루즈선 공용)
static func _lifeboat(k: MeshKit, side: float, x: float, y: float, z: float, length: float = 6.4, beam: float = 2.2, hull_col: Color = ORANGE_MARINE, cover_col: Color = Color("#e86830")) -> void:
	if k.lod >= 2:
		return
	var half_l: float = length * 0.5
	var half_b: float = beam * 0.5
	if k.lod == 0:
		k.paint(HULL_WHITE, 0.42, 0.08, 0.22)
		for dz: float in [-length * 0.36, length * 0.36]:
			_pipe(k, [
				Vector3(side * (x - 0.60), y - 0.08, z + dz),
				Vector3(side * (x - 0.45), y + 1.45, z + dz),
				Vector3(side * (x + 0.18), y + 2.05, z + dz),
			], 0.075, 4)
	var bx: float = side * (x + 0.06)
	var by: float = y + 0.85
	var stations: Array = [
		[-half_l, 0.06, 0.14], [-half_l * 0.65, half_b * 0.78, 0.0],
		[0.0, half_b, -0.05], [half_l * 0.65, half_b * 0.78, 0.0], [half_l, 0.06, 0.14],
	]
	var rings: Array = []
	for st: Array in stations:
		var zz: float = z + float(st[0])
		var w: float = float(st[1])
		var dy: float = float(st[2])
		rings.append([
			Vector3(bx, by - 0.44 + dy * 0.4, zz),
			Vector3(bx + w * 0.82, by - 0.20 + dy * 0.4, zz),
			Vector3(bx + w, by + 0.22 + dy, zz),
			Vector3(bx + w * 0.55, by + 0.44 + dy, zz),
			Vector3(bx - w * 0.55, by + 0.44 + dy, zz),
			Vector3(bx - w, by + 0.22 + dy, zz),
			Vector3(bx - w * 0.82, by - 0.20 + dy * 0.4, zz),
		])
	k.paint(hull_col, 0.36, 0.0, 0.16)
	k.loft(rings, true, true, true, 0.7)
	if k.lod == 0:
		k.paint(cover_col, 0.40, 0.0, 0.14)
		k.box(Vector3(beam * 0.82, 0.22, length * 0.66), Vector3(bx, by + 0.46, z), 0.0)


# 울퉁불퉁한 닫힌 3D 바위/벌크 화물 덩어리 (등대 바위섬·방파제 사석·바지선 화물 공용)
static func _rock_mound(k: MeshKit, center: Vector3, radii: Vector3, seed_val: int, col: Color, rough: float = 0.94, flat_bottom: bool = true, n_lon: int = 10, n_lat: int = 6) -> void:
	var slon: int = n_lon if k.lod == 0 else (maxi(5, n_lon / 2) if k.lod == 1 else 5)
	var slat: int = n_lat if k.lod == 0 else (maxi(3, n_lat / 2) if k.lod == 1 else 3)
	var s1: float = float(seed_val) * 1.37
	var s2: float = float(seed_val) * 2.91
	var rings: Array = []
	for li: int in range(slat + 1):
		var v: float = float(li) / float(slat)
		var phi: float = lerpf(-PI * 0.48 if not flat_bottom else 0.0, PI * 0.48, v)
		var cy: float = sin(phi)
		var cr: float = maxf(0.04, cos(phi))
		var ring: Array = []
		for ji: int in range(slon):
			var th: float = TAU * float(ji) / float(slon)
			var dx: float = cos(th) * cr
			var dz: float = sin(th) * cr
			var n1: float = sin(dx * 3.7 + s1) * cos(dz * 3.1 + s2) * 0.18
			var n2: float = sin((dx + dz) * 6.3 + s2) * cos(cy * 5.2 + s1) * 0.10
			var ridge: float = (1.0 - absf(sin(dx * 4.5 - dz * 3.8 + s1))) * 0.14
			var bump: float = 1.0 + (n1 + n2 + ridge) * (0.25 if (flat_bottom and li == 0) else 1.0)
			var px: float = dx * radii.x * bump
			var py: float = (0.0 if (flat_bottom and li == 0) else cy * radii.y * (1.0 + n1 * 0.7 + ridge * 0.8))
			var pz: float = dz * radii.z * bump
			ring.append(center + Vector3(px, py, pz))
		rings.append(ring)
	k.paint(col, rough, 0.0, 0.45)
	k.loft(rings, true, true, true, 0.42)


# ==============================================================================
# 5. barge_a — 대형 벌크 바지선 (50m × 12.6m, 큰 배 예산 8,000~18,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _barge_a(k: MeshKit) -> void:
	var L: float = 50.0
	var B: float = 12.6
	var fb: float = 2.45

	# 1) 스푼형 평저 강철 바지선 선체
	_build_hull(k, {
		"length": L, "beam": B, "draft": -1.85, "freeboard": fb,
		"bow_sheer": 0.45, "stern_sheer": 0.30, "bow_rake": 4.2,
		"flat_barge": true, "camber": 0.04,
		"hull_color": HULL_DARK, "hull_rough": 0.44, "hull_metal": 0.07, "hull_grime": 0.48,
		"antifoul_color": ANTIFOUL, "boot_color": BOOT_BLACK,
		"deck_wood": false, "deck_color": DECK_STEEL, "deck_grime": 0.34,
		"bulwark_h": 0.0, "rudder": false,
		"n_long": 18 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 2) 대형 개방 화물창 코밍(coaming) + 외벽 수직 보강 리브 브래킷 + 회사색 띠
	var coam_w: float = 9.4
	var coam_l: float = 34.0
	var coam_h: float = 1.85
	var coam_z: float = -2.2
	var wy: float = fb + 0.04
	var wall_t: float = 0.45
	# 코밍 4면 벽 (속이 파인 개방형 화물창 — 위에서 벌크 화물 산이 시원하게 보임!)
	k.paint(Color("#2d343b"), 0.44, 0.07, 0.42)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(wall_t, coam_h, coam_l), Vector3(s * (coam_w * 0.5 - wall_t * 0.5), wy + coam_h * 0.5, coam_z), 0.0)
		k.box(Vector3(coam_w, coam_h, wall_t), Vector3(0.0, wy + coam_h * 0.5, coam_z + s * (coam_l * 0.5 - wall_t * 0.5)), 0.0)
	# 화물창 바닥판
	k.paint(Color("#24292e"), 0.52, 0.06, 0.50)
	k.box(Vector3(coam_w - 0.8, 0.25, coam_l - 0.8), Vector3(0.0, wy + 0.14, coam_z), 0.0)
	# 코밍 상단 테두리 회사색 띠
	k.livery(1, 0.36, 0.06, 0.32)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.54, 0.26, coam_l + 0.12), Vector3(s * (coam_w * 0.5 - 0.22), wy + coam_h + 0.12, coam_z), 0.0)
		k.box(Vector3(coam_w + 0.12, 0.26, 0.54), Vector3(0.0, wy + coam_h + 0.12, coam_z + s * (coam_l * 0.5 - 0.22)), 0.0)

	# 화물창 외벽 보강 리브 브래킷 (양현 15쌍 -> 바지선 특유의 묵직한 강철 구조미)
	if k.lod == 0:
		k.paint(Color("#363e47"), 0.44, 0.07, 0.44)
		for i: int in range(15):
			var bz: float = lerpf(coam_z - coam_l * 0.47, coam_z + coam_l * 0.47, float(i) / 14.0)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.52, coam_h * 0.88, 0.16), Vector3(s * (coam_w * 0.5 + 0.22), wy + coam_h * 0.44, bz), 0.0)
				_pipe(k, [
					Vector3(s * (coam_w * 0.5 + 0.02), wy + coam_h * 0.88, bz),
					Vector3(s * (coam_w * 0.5 + 0.65), wy + 0.06, bz),
				], 0.08, 4)
		# 앞·뒤 벽 보강 리브 5쌍
		for j: int in range(5):
			var bx: float = lerpf(-3.4, 3.4, float(j) / 4.0)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.16, coam_h * 0.86, 0.48), Vector3(bx, wy + coam_h * 0.43, coam_z + s * (coam_l * 0.5 + 0.20)), 0.0)
		# 선수 쪽에 적층 보관된 접이식 철제 해치 커버 패널 2장
		k.paint(Color("#6b4430"), 0.48, 0.07, 0.48)
		for hi: int in range(2):
			k.box(Vector3(coam_w + 0.15, 0.22, 3.4), Vector3(0.0, wy + coam_h + 0.36 + float(hi) * 0.26, coam_z - coam_l * 0.5 + 1.8), 0.0)

	# 3) 화물창 안 벌크 화물 더미 (자갈/광석 3개 봉우리 다면체 산 — 깊고 사실적인 톤)
	var cargo_col := Color("#4c4034")
	var cargo_specs: Array = [
		[Vector3(0.0, wy + 0.20, coam_z - 7.8), Vector3(4.15, 3.05, 6.2), 101],
		[Vector3(0.2, wy + 0.20, coam_z + 1.2), Vector3(4.20, 3.35, 6.8), 202],
		[Vector3(-0.2, wy + 0.20, coam_z + 9.8), Vector3(4.10, 2.90, 6.0), 303],
	]
	for cs: Array in cargo_specs:
		_rock_mound(k, cs[0], cs[1], int(cs[2]), cargo_col, 0.95, true, 18, 9)
	# 화물 위 작은 흩어진 바위·광석 덩어리들 & 갑판 배관/호스 릴 (LOD 0)
	if k.lod == 0:
		for ri: int in range(14):
			var rz: float = lerpf(coam_z - 11.5, coam_z + 12.5, float(ri) / 13.0)
			var rx: float = sin(float(ri) * 2.3) * 2.5
			_rock_mound(k, Vector3(rx, wy + 1.85, rz), Vector3(1.15, 0.72, 1.05), 400 + ri * 17, cargo_col.darkened(0.10), 0.95, true, 10, 5)
		# 양현 갑판 연료·배수 배관 파이프 및 소형 크레인 다빗
		k.steel()
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 5.25, wy + 0.24, -18.5), Vector3(s * 5.25, wy + 0.24, 16.5)], 0.10, 6)
			for vz: float in [-12.0, 0.0, 12.0]:
				k.cyl(0.16, 0.45, Vector3(s * 5.25, wy + 0.45, vz), "y", 6)

	# 4) 양현 측면 고무 방현재, 쌍주 볼라드, 안전 난간, 닻 윈치
	if k.lod == 0:
		# 측면 고무 방현재 블록 10쌍 + 외측 럽레일 파이프
		k.rubber()
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * (B * 0.5 + 0.10), fb - 0.18, -L * 0.44), Vector3(s * (B * 0.5 + 0.10), fb - 0.18, L * 0.44)], 0.16, 6)
			for fi: int in range(10):
				var fz: float = lerpf(-20.0, 20.0, float(fi) / 9.0)
				_tire_fender(k, Vector3(s * (B * 0.5 + 0.16), fb - 0.82, fz), "x", 0.46, 0.24)
			# 계류 쌍주 볼라드 5쌍
			for bi: int in range(5):
				var bz: float = lerpf(-21.0, 21.0, float(bi) / 4.0)
				_bollard(k, Vector3(s * 5.65, wy, bz), 1.15)
		# 양측 보행로 외곽 안전 난간
		for s: float in [-1.0, 1.0]:
			_railing(k, [
				Vector3(s * 6.08, wy, -19.5), Vector3(s * 6.08, wy, 20.5),
			], 1.02, 2.5, YELLOW_SAFETY)
		# 선수 닻 윈치 + 체인 롤러 + 선수 표지 마스트
		k.iron()
		k.box(Vector3(3.2, 1.05, 1.9), Vector3(0.0, wy + 0.55, -21.6), 0.0)
		k.steel()
		k.cyl(0.42, 2.4, Vector3(0.0, wy + 0.78, -21.6), "x", 10)
		k.paint(HULL_WHITE, 0.40, 0.06, 0.22)
		k.cone(0.14, 0.06, 5.2, Vector3(0.0, wy + 2.6, -23.4), "y", 6)
		k.glow(Color("#ffe2a0"), 0.55, false)
		k.ball(0.15, Vector3(0.0, wy + 5.25, -23.4), 6)

	# 5) 선미 조타·기관실 선실 (높은 시야 확보용 하우스 + 배기관 + 야간 작업등)
	var hz: float = 19.6
	k.paint(HULL_CREAM, 0.40, 0.04, 0.24)
	k.box(Vector3(7.4, 2.75, 6.2), Vector3(0.0, wy + 1.38, hz), 0.08 if k.lod == 0 else 0.0)
	k.livery(1, 0.36, 0.06, 0.22)
	k.box(Vector3(7.52, 0.36, 6.32), Vector3(0.0, wy + 2.58, hz), 0.0)
	# 2층 조타실 (화물 너머를 볼 수 있게 올라선 박스형 휠하우스)
	var wh_y: float = wy + 2.75
	k.paint(HULL_WHITE, 0.38, 0.04, 0.20)
	k.box(Vector3(4.6, 2.35, 3.8), Vector3(0.0, wh_y + 1.18, hz - 0.6), 0.06 if k.lod == 0 else 0.0)
	k.paint(Color("#363e46"), 0.44, 0.08, 0.28)
	k.box(Vector3(5.1, 0.22, 4.35), Vector3(0.0, wh_y + 2.40, hz - 0.65), 0.0)
	_window_row_z(k, -1.0, hz - 2.50, wh_y + 1.48, -1.65, 1.65, 4, 0.72, 0.86, true)
	if k.lod < 2:
		_window_row_x(k, -1.0, 2.30, wh_y + 1.48, hz - 1.7, hz + 0.5, 2, 0.90, 0.86, true)
		_window_row_x(k, 1.0, 2.30, wh_y + 1.48, hz - 1.7, hz + 0.5, 2, 0.90, 0.86, true)
		_porthole_row(k, -1.0, 3.70, wy + 1.45, hz - 1.8, hz + 1.8, 3, 0.24, true)
		_porthole_row(k, 1.0, 3.70, wy + 1.45, hz - 1.8, hz + 1.8, 3, 0.24, true)
		# 선미 기관실 배기관 2개 + 레이더 마스트 + 야간 작업 투광등
		k.iron()
		for sx: float in [-2.75, 2.75]:
			k.cyl(0.24, 3.4, Vector3(sx, wh_y + 1.70, hz + 1.85), "y", 8 if k.lod == 0 else 5)
		k.paint(HULL_WHITE, 0.40, 0.06, 0.20)
		k.cone(0.14, 0.07, 4.2, Vector3(0.0, wh_y + 4.5, hz - 0.4), "y", 6)
		if k.lod == 0:
			_rect_railing(k, 0.0, wh_y + 0.06, hz, 7.2, 6.0, 0.98, 2.2)
			k.bright_steel()
			k.box(Vector3(1.8, 0.16, 0.22), Vector3(0.0, wh_y + 5.8, hz - 0.4), 0.0)
			k.glow(Color("#ffe2a0"), 0.72, true)
			for lx: float in [-1.4, 1.4]:
				k.box(Vector3(0.45, 0.16, 0.14), Vector3(lx, wh_y + 2.58, hz - 2.75), 0.0)
		_nav_lights(k, 2.45, wh_y + 2.15, hz - 2.2, wy + 1.8, 23.2, 0.16)


# ==============================================================================
# 6. steamer_a — 1950년 외륜 유람선 (45m × 13.8m, 큰 배 예산 8,000~18,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _steamer_a(k: MeshKit) -> void:
	var L: float = 45.0
	var B: float = 9.4
	var fb: float = 1.90
	var bow_sh: float = 0.85
	var stn_sh: float = 0.45
	var bow_rake: float = 2.85

	# 1) 우아한 클래식 외륜선 선체 (흰색 상부 + 짙은 남색 수선 하부 + 티크 갑판)
	_build_hull(k, {
		"length": L, "beam": B, "draft": -1.25, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.36, "stern_fullness": 0.24, "transom": false, "mid_full": 2.0,
		"camber": 0.14, "hull_color": HULL_CREAM, "hull_rough": 0.34, "hull_metal": 0.04,
		"hull_grime": 0.22, "antifoul_color": ANTIFOUL, "boot_color": HULL_NAVY,
		"deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 0.82, "bulwark_color": HULL_WHITE, "rail_cap_color": WOOD_OAK,
		"bulwark_close_stern": false,
		"n_long": 18 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 2) 핵심 실루엣 1: 좌우 중앙 반원형 외륜 박스(paddle box) + 내부 회전 목재/철제 외륜 바퀴!
	var pw_r: float = 2.85
	var pw_y: float = 0.55
	var pw_z: float = 0.2
	for s: float in [-1.0, 1.0]:
		var px_in: float = s * (B * 0.5 - 0.15)
		var px_mid: float = s * (B * 0.5 + 1.05)
		var px_out: float = s * (B * 0.5 + 2.15)
		# 내부 회전 외륜 바퀴 (붉은 강철 림 + 스포크 + 12개 목재 패들 날개)
		if k.lod < 2:
			k.iron()
			k.cyl(0.32, 2.35, Vector3(px_mid, pw_y, pw_z), "x", 8 if k.lod == 0 else 5)
			var n_pad: int = 12 if k.lod == 0 else 6
			# 바퀴 이중 림 링 (LOD 0)
			if k.lod == 0:
				k.paint(RED_BUOY, 0.38, 0.08, 0.28)
				for rx_off: float in [-0.72, 0.72]:
					var rim_pts: Array = []
					for ri: int in range(17):
						var ra: float = TAU * float(ri) / 16.0
						rim_pts.append(Vector3(px_mid + rx_off, pw_y + sin(ra) * (pw_r - 0.35), pw_z + cos(ra) * (pw_r - 0.35)))
					_pipe(k, rim_pts, 0.075, 4)
			# 방사형 스포크 + 패들 블레이드
			for pi: int in range(n_pad):
				var pa: float = TAU * float(pi) / float(n_pad)
				var py_e: float = pw_y + sin(pa) * (pw_r - 0.12)
				var pz_e: float = pw_z + cos(pa) * (pw_r - 0.12)
				if k.lod == 0:
					k.paint(RED_BUOY, 0.38, 0.08, 0.25)
					_pipe(k, [Vector3(px_mid - 0.70, pw_y, pw_z), Vector3(px_mid - 0.70, py_e, pz_e)], 0.055, 4)
					_pipe(k, [Vector3(px_mid + 0.70, pw_y, pw_z), Vector3(px_mid + 0.70, py_e, pz_e)], 0.055, 4)
				k.wood(WOOD_OAK)
				var pk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -pa), Vector3(px_mid, py_e, pz_e))
				k.box(Vector3(1.85, 0.52, 0.12), Vector3.ZERO, 0.0)
				k.xf = pk

		# 반원형 외륜 덮개(paddle box) — 오목한 아치 캡 뒤집힘을 막기 위해 볼록한 호 조각으로 나눠 잇는다
		var box_r: float = pw_r + 0.42
		var inner_r: float = box_r - 0.34
		var n_arc: int = 12 if k.lod == 0 else (6 if k.lod == 1 else 3)
		k.paint(HULL_WHITE, 0.34, 0.04, 0.16)
		for ai: int in range(n_arc):
			var a0: float = lerpf(-0.04, PI + 0.04, float(ai) / float(n_arc))
			var a1: float = lerpf(-0.04, PI + 0.04, float(ai + 1) / float(n_arc))
			var r0: Array = [
				Vector3(px_in, pw_y + sin(a0) * inner_r, pw_z + cos(a0) * inner_r),
				Vector3(px_in, pw_y + sin(a0) * box_r, pw_z + cos(a0) * box_r),
				Vector3(px_in, pw_y + sin(a1) * box_r, pw_z + cos(a1) * box_r),
				Vector3(px_in, pw_y + sin(a1) * inner_r, pw_z + cos(a1) * inner_r),
			]
			var r1: Array = [
				Vector3(px_out, pw_y + sin(a0) * inner_r, pw_z + cos(a0) * inner_r),
				Vector3(px_out, pw_y + sin(a0) * box_r, pw_z + cos(a0) * box_r),
				Vector3(px_out, pw_y + sin(a1) * box_r, pw_z + cos(a1) * box_r),
				Vector3(px_out, pw_y + sin(a1) * inner_r, pw_z + cos(a1) * inner_r),
			]
			k.loft([r0, r1], true, true, true, 0.35)

		# 외륜 덮개 바깥면 부채살 장식 (클래식 1950 외륜선의 화려한 시그니처!)
		if k.lod == 0:
			k.livery(1, 0.32, 0.06, 0.16)
			k.cyl(0.68, 0.14, Vector3(px_out + s * 0.04, pw_y + 0.45, pw_z), "x", 12)
			for fi: int in range(9):
				var fa: float = lerpf(0.18, PI - 0.18, float(fi) / 8.0)
				_pipe(k, [
					Vector3(px_out + s * 0.04, pw_y + 0.45, pw_z),
					Vector3(px_out + s * 0.04, pw_y + sin(fa) * (box_r - 0.18), pw_z + cos(fa) * (box_r - 0.18)),
				], 0.075, 4)
			# 외륜 앞·뒤 경사 스폰슨 데크(sponson guard) — 선체에서 외륜 덮개로 부드럽게 이어짐
			k.paint(HULL_WHITE, 0.36, 0.04, 0.18)
			for dz_s: float in [-1.0, 1.0]:
				k.box(Vector3(2.1, 0.24, 3.6), Vector3(px_mid, fb + 0.12, pw_z + dz_s * (box_r + 1.5)), 0.0)

	# 3) 1층 메인 객실 + 개방 산책갑판(하얀 기둥 열주 + 창문 행)
	var d1_y: float = fb + 0.12
	var d1_h: float = 2.65
	k.paint(HULL_WHITE, 0.34, 0.04, 0.16)
	k.box(Vector3(6.6, d1_h, 29.5), Vector3(0.0, d1_y + d1_h * 0.5, 0.8), 0.08 if k.lod == 0 else 0.0)
	_window_row_x(k, -1.0, 3.30, d1_y + 1.55, -11.5, 13.0, 12, 1.05, 1.15, true, WOOD_OAK)
	_window_row_x(k, 1.0, 3.30, d1_y + 1.55, -11.5, 13.0, 12, 1.05, 1.15, true, WOOD_OAK)
	if k.lod < 2:
		_window_row_z(k, -1.0, -13.95, d1_y + 1.55, -2.2, 2.2, 4, 0.82, 1.12, true, WOOD_OAK)
		_window_row_z(k, 1.0, 15.55, d1_y + 1.55, -2.2, 2.2, 4, 0.82, 1.12, true, WOOD_OAK)

	# 4) 2층 산책갑판(프로메나드) + 열주 기둥 + 2층 객실 + 난간 + 야간 전구 줄
	var d2_y: float = d1_y + d1_h
	var d2_h: float = 2.55
	k.wood(WOOD_TEAK)
	k.box(Vector3(9.8, 0.24, 33.0), Vector3(0.0, d2_y + 0.12, 0.6), 0.0)
	k.livery(1, 0.32, 0.06, 0.16)
	k.box(Vector3(9.95, 0.18, 33.15), Vector3(0.0, d2_y + 0.14, 0.6), 0.0)
	# 1층 외곽 하얀 열주 기둥(좌우 12개씩)
	if k.lod == 0:
		k.paint(HULL_WHITE, 0.36, 0.04, 0.16)
		for s: float in [-1.0, 1.0]:
			for ci: int in range(12):
				var cz: float = lerpf(-14.2, 15.6, float(ci) / 11.0)
				if absf(cz - pw_z) < 3.4:
					continue
				k.cyl(0.085, d1_h, Vector3(s * 4.55, d1_y + d1_h * 0.5, cz), "y", 6)
		_rect_railing(k, 0.0, d2_y + 0.24, 0.6, 9.5, 32.6, 1.02, 2.1, HULL_WHITE)

	# 2층 상부 객실
	k.paint(HULL_WHITE, 0.32, 0.04, 0.14)
	k.box(Vector3(6.2, d2_h, 24.5), Vector3(0.0, d2_y + 0.24 + d2_h * 0.5, 0.4), 0.08 if k.lod == 0 else 0.0)
	_window_row_x(k, -1.0, 3.10, d2_y + 1.65, -9.5, 10.2, 10, 1.02, 1.12, true, WOOD_OAK)
	_window_row_x(k, 1.0, 3.10, d2_y + 1.65, -9.5, 10.2, 10, 1.02, 1.12, true, WOOD_OAK)
	if k.lod < 2:
		_window_row_z(k, -1.0, -11.85, d2_y + 1.65, -2.0, 2.0, 4, 0.80, 1.08, true, WOOD_OAK)
		_window_row_z(k, 1.0, 12.65, d2_y + 1.65, -2.0, 2.0, 4, 0.80, 1.08, true, WOOD_OAK)

	# 5) 3층 선데크 지붕 + 둥근 클래식 조타실 + 높고 가는 쌍연돌 + 구명정 2척
	var d3_y: float = d2_y + 0.24 + d2_h
	k.wood(WOOD_TEAK)
	k.box(Vector3(9.2, 0.22, 27.5), Vector3(0.0, d3_y + 0.11, 0.4), 0.0)
	if k.lod == 0:
		k.paint(HULL_WHITE, 0.34, 0.04, 0.14)
		for s: float in [-1.0, 1.0]:
			for ci: int in range(11):
				var cz: float = lerpf(-12.2, 13.0, float(ci) / 10.0)
				k.cyl(0.08, d2_h, Vector3(s * 4.35, d2_y + 0.24 + d2_h * 0.5, cz), "y", 6)
		_rect_railing(k, 0.0, d3_y + 0.22, 0.4, 8.9, 27.1, 0.98, 2.2, HULL_WHITE)
		# 야간 산책갑판 따뜻한 전구 장식 줄 (1950 유람선의 백미!)
		k.glow(Color("#ffe098"), 0.65, true)
		for s: float in [-1.0, 1.0]:
			for li: int in range(10):
				var lz: float = lerpf(-13.2, 14.2, float(li) / 9.0)
				k.ball(0.11, Vector3(s * 4.72, d2_y + 2.55, lz), 5)
		# 구명정 2척
		for s: float in [-1.0, 1.0]:
			_lifeboat(k, s, 3.65, d3_y + 0.22, 7.6, 5.2, 1.85, HULL_CREAM, Color("#c8b694"))

	# 3층 클래식 조타실 (필하우스)
	var ph_z: float = -7.2
	k.paint(HULL_WHITE, 0.32, 0.04, 0.14)
	k.box(Vector3(4.6, 2.35, 5.0), Vector3(0.0, d3_y + 1.38, ph_z), 0.10 if k.lod == 0 else 0.0)
	k.paint(WOOD_OAK, 0.45, 0.0, 0.22)
	k.box(Vector3(5.2, 0.24, 5.6), Vector3(0.0, d3_y + 2.62, ph_z), 0.0)
	_window_row_z(k, -1.0, ph_z - 2.50, d3_y + 1.65, -1.65, 1.65, 4, 0.72, 0.88, true, WOOD_OAK)
	if k.lod < 2:
		_window_row_x(k, -1.0, 2.30, d3_y + 1.65, ph_z - 1.5, ph_z + 1.5, 3, 0.82, 0.88, true, WOOD_OAK)
		_window_row_x(k, 1.0, 2.30, d3_y + 1.65, ph_z - 1.5, ph_z + 1.5, 3, 0.82, 0.88, true, WOOD_OAK)
		_nav_lights(k, 2.55, d3_y + 2.35, ph_z - 2.1, d2_y + 1.5, 16.0, 0.14)

	# 높고 우아한 1950년 클래식 외륜선 쌍연돌 (뒤로 살짝 기운 각도 + 크라운 링)
	for fz: float in [-1.4, 2.6]:
		var fk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0.0, d3_y + 0.22, fz))
		k.livery(1, 0.34, 0.06, 0.22)
		k.cyl(0.76, 5.6, Vector3(0.0, 2.8, 0.0), "y", 14 if k.lod == 0 else (8 if k.lod == 1 else 6))
		k.livery(2, 0.32, 0.06, 0.18)
		k.cyl(0.79, 0.85, Vector3(0.0, 4.4, 0.0), "y", 14 if k.lod == 0 else 6)
		k.paint(HULL_DARK, 0.40, 0.08, 0.38)
		k.cyl(0.78, 1.25, Vector3(0.0, 6.2, 0.0), "y", 14 if k.lod == 0 else 6)
		if k.lod == 0:
			k.brass()
			k.cyl(0.84, 0.18, Vector3(0.0, 6.82, 0.0), "y", 14)
			k.cyl(0.09, 3.6, Vector3(0.0, 2.8, -0.84), "y", 6)
		k.xf = fk

	# 선수·선미 깃대 & 전방 신호 마스트
	k.paint(HULL_CREAM, 0.38, 0.04, 0.16)
	k.cone(0.16, 0.07, 8.8, Vector3(0.0, d3_y + 4.4, -13.2), "y", 8 if k.lod == 0 else 5)
	if k.lod < 2:
		k.cyl(0.05, 3.2, Vector3(0.0, d3_y + 6.4, -13.2), "x", 5)
		k.glow(Color("#fff4d6"), 0.50, false)
		k.ball(0.15, Vector3(0.0, d3_y + 8.95, -13.2), 6)
		if k.lod == 0:
			k.wood(WOOD_OAK)
			k.cone(0.09, 0.04, 4.2, Vector3(0.0, fb + bow_sh + 2.1, -L * 0.47), "y", 6)
			k.cone(0.09, 0.04, 4.4, Vector3(0.0, fb + stn_sh + 2.2, L * 0.46), "y", 6)
			# 갑판 벤치 6개
			for s: float in [-1.0, 1.0]:
				for bz: float in [-8.0, 4.8, 10.6]:
					k.wood(WOOD_OAK)
					k.box(Vector3(0.55, 0.42, 2.2), Vector3(s * 3.85, d2_y + 0.45, bz), 0.0)


# ==============================================================================
# 7. cruise_a — 2000년 대형 유람선 (180m × 26m, 큰 배 예산 8,000~18,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _cruise_a(k: MeshKit) -> void:
	var L: float = 180.0
	var B: float = 26.0
	var fb: float = 8.0
	var bow_sh: float = 2.6
	var stn_sh: float = 0.6
	var bow_rake: float = 11.5

	# 1) 웅장한 180m 크루즈 선체 (짙은 남색 하부 + 순백 상부 + 구상선수)
	_build_hull(k, {
		"length": L, "beam": B, "draft": -2.6, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.42, "stern_fullness": 0.72, "transom": true, "mid_full": 2.6,
		"camber": 0.28, "hull_color": HULL_NAVY, "hull_rough": 0.30, "hull_metal": 0.06,
		"hull_grime": 0.16, "antifoul_color": ANTIFOUL, "boot_color": Color("#132030"),
		"deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 0.0, "rudder": true,
		"n_long": 20 if k.lod == 0 else (8 if k.lod == 1 else 4),
	})
	# 구상선수 (LOD 0/1, bow_rake로 후퇴한 선수재 하단에 단단히 접합)
	if k.lod < 2:
		k.paint(ANTIFOUL, 0.44, 0.04, 0.25)
		k.lathe([[-4.8, 0.25], [-3.2, 1.55], [-0.4, 1.85], [4.6, 1.65]], Vector3(0.0, -1.65, -L * 0.5 + bow_rake * 0.88), "z", 10 if k.lod == 0 else 6)
	# 선체 하부 현창 줄 (LOD 0)
	if k.lod == 0:
		_porthole_row(k, -1.0, B * 0.5 - 0.15, fb - 2.4, -46.0, 52.0, 18, 0.42, true)
		_porthole_row(k, 1.0, B * 0.5 - 0.15, fb - 2.4, -46.0, 52.0, 18, 0.42, true)

	# 2) 프로메나드(산책) 데크 + 양현 주황 구명정 12척 (6척 × 2현)
	var p_y: float = fb + 0.15
	k.paint(HULL_WHITE, 0.28, 0.04, 0.10)
	k.box(Vector3(24.6, 3.8, 134.0), Vector3(0.0, p_y + 1.9, 6.0), 0.0)
	k.livery(1, 0.28, 0.06, 0.10)
	k.box(Vector3(25.1, 0.95, 136.0), Vector3(0.0, p_y + 0.55, 6.0), 0.0)
	if k.lod < 2:
		for s: float in [-1.0, 1.0]:
			# 산책갑판 파노라마 레스토랑 유리창 띠
			k.lit_glass()
			k.box(Vector3(0.16, 1.85, 118.0), Vector3(s * 12.35, p_y + 2.35, 6.0), 0.0)
			# 양현 주황색 구명정 열 (크루즈선 시그니처 실루엣!)
			var lb_cnt: int = 6 if k.lod == 0 else 3
			for li: int in range(lb_cnt):
				var lz: float = lerpf(-34.0, 46.0, float(li) / float(lb_cnt - 1))
				_lifeboat(k, s, 12.75, p_y + 1.05, lz, 9.2, 2.8, ORANGE_MARINE, Color("#f2ede2"))
	else:
		for s: float in [-1.0, 1.0]:
			k.paint(ORANGE_MARINE, 0.36, 0.0, 0.14)
			k.box(Vector3(1.6, 1.6, 86.0), Vector3(s * 12.9, p_y + 2.0, 6.0), 0.0)

	# 3) 5층 계단식 발코니 객실 상부구조 (층마다 깊이감 있는 발코니 + 수백 개 객실 창)
	var cur_y: float = p_y + 3.8
	var floor_h: float = 3.1
	var decks: Array = [
		[24.4, -64.0, 76.0],
		[24.0, -60.0, 73.0],
		[23.6, -55.0, 70.0],
		[23.2, -50.0, 66.0],
		[22.6, -44.0, 62.0],
	]
	if k.lod >= 2:
		k.paint(HULL_WHITE, 0.28, 0.04, 0.10)
		k.box(Vector3(23.6, floor_h * 5.0, 130.0), Vector3(0.0, cur_y + floor_h * 2.5, 6.0), 0.0)
		for s: float in [-1.0, 1.0]:
			for di: int in range(5):
				k.lit_glass()
				k.box(Vector3(0.18, 1.35, 118.0 - float(di) * 6.0), Vector3(s * 11.88, cur_y + (float(di) + 0.5) * floor_h, 6.0), 0.0)
		cur_y += floor_h * 5.0
	else:
		for di: int in range(decks.size()):
			var dw: float = float(decks[di][0])
			var z0: float = float(decks[di][1])
			var z1: float = float(decks[di][2])
			var dl: float = z1 - z0
			var dz: float = (z0 + z1) * 0.5
			# 발코니 바닥 슬래브 (벽보다 1.2m 밖으로 돌출 -> 발코니 음영!)
			k.paint(HULL_WHITE, 0.28, 0.04, 0.08)
			k.box(Vector3(dw + 1.4, 0.34, dl + 0.6), Vector3(0.0, cur_y + 0.17, dz), 0.0)
			# 안쪽으로 들어간 객실 코어 벽 + 발코니 유리창 띠 (밤에 눈부시게 반짝임!)
			k.paint(Color("#e4e6e8"), 0.34, 0.04, 0.10)
			k.box(Vector3(dw - 1.2, floor_h - 0.34, dl - 1.2), Vector3(0.0, cur_y + floor_h * 0.5 + 0.16, dz), 0.0)
			for s: float in [-1.0, 1.0]:
				k.lit_glass()
				k.box(Vector3(0.14, floor_h - 0.85, dl - 3.6), Vector3(s * (dw * 0.5 - 0.56), cur_y + floor_h * 0.56, dz), 0.0)
				# 발코니 유리 난간(반투명 어두운 유리 띠)
				k.glass()
				k.box(Vector3(0.08, 0.92, dl - 0.8), Vector3(s * (dw * 0.5 + 0.62), cur_y + 0.78, dz), 0.0)
				# 객실 발코니 칸막이(LOD 0, 층당 18개씩 -> 정밀한 크루즈선 발코니 그리드!)
				if k.lod == 0:
					k.paint(HULL_WHITE, 0.30, 0.04, 0.08)
					var n_bal: int = 18 - di
					for bi: int in range(n_bal):
						var bz: float = lerpf(z0 + 2.5, z1 - 2.5, float(bi) / float(n_bal - 1))
						k.box(Vector3(1.25, floor_h - 0.36, 0.14), Vector3(s * (dw * 0.5 + 0.02), cur_y + floor_h * 0.5 + 0.16, bz), 0.0)
			# 선수 전면 계단식 라운지 유리창 & 선미 계단식 테라스
			k.lit_glass()
			k.box(Vector3(dw - 3.2, floor_h - 1.0, 0.16), Vector3(0.0, cur_y + floor_h * 0.56, z0 + 0.52), 0.0)
			k.box(Vector3(dw - 4.0, floor_h - 1.0, 0.16), Vector3(0.0, cur_y + floor_h * 0.56, z1 - 0.52), 0.0)
			cur_y += floor_h

	# 4) 선수 대형 돌출 윙 브리지 (폭 33m! 크루즈선 앞모습의 카리스마)
	var br_y: float = p_y + 3.8 + floor_h * 3.0
	var br_z: float = -54.5
	k.paint(HULL_WHITE, 0.26, 0.04, 0.08)
	k.box(Vector3(33.0, 3.2, 7.6), Vector3(0.0, br_y + 1.6, br_z), 0.0)
	k.lit_glass()
	k.box(Vector3(31.8, 1.55, 0.20), Vector3(0.0, br_y + 1.95, br_z - 3.82), 0.0)
	if k.lod < 2:
		for s: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(0.18, 1.55, 5.4), Vector3(s * 16.52, br_y + 1.95, br_z - 0.4), 0.0)
			k.paint(HULL_WHITE, 0.30, 0.04, 0.10)
			_pipe(k, [Vector3(s * 11.4, br_y - 3.4, br_z), Vector3(s * 15.6, br_y + 0.1, br_z)], 0.45, 5)
		_nav_lights(k, 16.65, br_y + 2.6, br_z - 3.2, p_y + 2.5, 76.0, 0.34)

	# 5) 최상층 리도 선데크 (수영장 2개 + 유리 아트리움 돔 + 선베드 + 대형 날개형 연돌 + 레이더 마스트)
	k.paint(HULL_WHITE, 0.28, 0.04, 0.08)
	k.box(Vector3(23.0, 0.42, 108.0), Vector3(0.0, cur_y + 0.21, 9.0), 0.0)
	# 야외 수영장 2개 (에메랄드 푸른 수면 + 백색 테두리)
	for pz: float in [-14.0, 26.0]:
		k.paint(HULL_WHITE, 0.30, 0.04, 0.08)
		k.box(Vector3(11.5, 0.65, 16.5), Vector3(0.0, cur_y + 0.65, pz), 0.0)
		k.paint(Color("#249ac4"), 0.12, 0.04, 0.02)
		k.box(Vector3(9.8, 0.14, 14.8), Vector3(0.0, cur_y + 0.98, pz), 0.0)
		if k.lod == 0:
			# 수영장 야간 수중 조명 + 양옆 선베드 열
			k.glow(Color("#4be4ff"), 0.48, true)
			k.box(Vector3(9.2, 0.06, 0.35), Vector3(0.0, cur_y + 1.04, pz - 6.8), 0.0)
			k.box(Vector3(9.2, 0.06, 0.35), Vector3(0.0, cur_y + 1.04, pz + 6.8), 0.0)
			for s: float in [-1.0, 1.0]:
				for si: int in range(6):
					var sz: float = lerpf(pz - 6.5, pz + 6.5, float(si) / 5.0)
					k.paint(Color("#f2eee4"), 0.42, 0.0, 0.06)
					k.box(Vector3(1.85, 0.36, 0.72), Vector3(s * 7.8, cur_y + 0.60, sz), 0.0)
	# 중앙 반구형 유리 아트리움 라운지(앞쪽 전망대)
	k.paint(HULL_WHITE, 0.28, 0.04, 0.08)
	k.box(Vector3(16.5, 2.8, 18.0), Vector3(0.0, cur_y + 1.8, -32.0), 0.0)
	k.lit_glass()
	k.ball(6.4, Vector3(0.0, cur_y + 3.0, -32.0), 12 if k.lod == 0 else 6, Vector3(1.15, 0.55, 1.25))

	# 상징적 크루즈 날개형 연돌 (winged funnel, 회사색 1+2!)
	var fn_z: float = 8.5
	var fn_y: float = cur_y + 0.4
	k.livery(1, 0.28, 0.06, 0.12)
	if k.lod >= 2:
		k.box(Vector3(6.8, 10.5, 14.0), Vector3(0.0, fn_y + 5.2, fn_z), 0.0)
		k.livery(2, 0.26, 0.06, 0.10)
		k.box(Vector3(14.5, 1.4, 5.2), Vector3(0.0, fn_y + 9.2, fn_z + 2.5), 0.0)
	else:
		k.extrude(MeshKit.body_profile(6.8, 0.0, 10.8, 1.6, 0.4, 4), -7.0, 7.0, 0.55, [
			[fn_z - 8.2, 0.68, 0.85, fn_y],
			[fn_z - 2.0, 1.0, 1.0, fn_y],
			[fn_z + 6.5, 0.86, 0.96, fn_y],
			[fn_z + 9.2, 0.55, 0.72, fn_y + 2.4],
		])
		# 좌우로 우아하게 뻗은 날개핀 (whale-tail wing)
		k.livery(2, 0.26, 0.06, 0.10)
		for s: float in [-1.0, 1.0]:
			var wk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, s * 0.22), Vector3(s * 5.2, fn_y + 9.4, fn_z + 2.8))
			k.box(Vector3(6.8, 0.95, 5.4), Vector3.ZERO, 0.0)
			k.xf = wk
		k.paint(HULL_DARK, 0.40, 0.08, 0.35)
		k.box(Vector3(5.6, 1.2, 8.8), Vector3(0.0, fn_y + 11.1, fn_z + 1.2), 0.0)
		if k.lod == 0:
			k.iron()
			for ez: float in [-1.8, 1.0, 3.8]:
				k.cyl(0.65, 2.2, Vector3(0.0, fn_y + 11.9, fn_z + ez), "y", 8)

	# 레이더 마스트 + 위성통신 돔 3기 + 선데크 난간
	k.paint(HULL_WHITE, 0.26, 0.04, 0.06)
	k.box(Vector3(3.2, 9.5, 2.4), Vector3(0.0, cur_y + 7.2, -32.0), 0.0)
	if k.lod < 2:
		k.box(Vector3(11.0, 0.45, 0.95), Vector3(0.0, cur_y + 10.6, -32.0), 0.0)
		for sx: float in [-4.5, 0.0, 4.5]:
			k.ball(1.35, Vector3(sx, cur_y + 5.8, -22.0), 8 if k.lod == 0 else 5)
		k.glow(Color("#ff3a2c"), 0.65, false)
		k.ball(0.35, Vector3(0.0, cur_y + 12.2, -32.0), 6)
		if k.lod == 0:
			_rect_railing(k, 0.0, cur_y + 0.42, 9.0, 22.4, 107.0, 1.15, 5.5, HULL_WHITE)


# ==============================================================================
# 8. oldship_a — 돛대 셋 범선 (50m × 10.6m, 큰 배 예산 8,000~18,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _oldship_a(k: MeshKit) -> void:
	var L: float = 50.0
	var B: float = 10.6
	var fb: float = 3.8
	var bow_sh: float = 2.2
	var stn_sh: float = 2.8
	var bow_rake: float = 4.6

	# 1) 클래식 오크 목재 범선 선체 (높은 선수·선미 시어, 나무판 질감)
	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -2.2, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.28, "stern_fullness": 0.56, "transom": true, "mid_full": 2.2,
		"camber": 0.22, "hull_wood": true, "hull_color": WOOD_OAK,
		"antifoul_color": Color("#4a2d20"), "boot_color": Color("#1d1612"),
		"deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 1.15, "bulwark_color": WOOD_DARK, "rail_cap_color": WOOD_OAK,
		"bulwark_close_stern": true,
		"n_long": 18 if k.lod == 0 else (7 if k.lod == 1 else 4),
	})

	# 현측 회사색/크림색 포문 띠 + 포문(gunports) + 선수 장식
	if k.lod == 0:
		var us: Array[float] = hull["us"]
		for side: float in [-1.0, 1.0]:
			var band_pts: Array = []
			for i: int in range(1, us.size() - 1):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.72, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.72, B * 0.5, 2.2, 0.28, 0.56, true, false)
				band_pts.append(Vector3(side * (hw + 0.05), yd - 1.25, z))
			k.livery(1, 0.42, 0.04, 0.30)
			_pipe(k, band_pts, 0.32, 5)
			# 양현 포문 10쌍 (어두운 사각 포문 + 위쪽 열린 목재 덮개)
			for gi: int in range(10):
				var ug: float = lerpf(0.18, 0.80, float(gi) / 9.0)
				var yg: float = _hull_sheer_y(ug, fb, bow_sh, stn_sh) - 1.25
				var zg: float = _hull_station_z(ug, 0.72, L, bow_rake, false)
				var hwg: float = _hull_half_width(ug, 0.72, B * 0.5, 2.2, 0.28, 0.56, true, false)
				k.paint(Color("#121010"), 0.75, 0.0, 0.50)
				k.box(Vector3(0.16, 0.62, 0.66), Vector3(side * (hwg + 0.14), yg, zg), 0.0)
				k.wood(WOOD_DARK)
				k.box(Vector3(0.45, 0.10, 0.68), Vector3(side * (hwg + 0.28), yg + 0.40, zg), 0.0)

	# 2) 선미 누각(Quarterdeck / Poop Deck) + 황금 테두리 선미 갤러리 유리창 + 선미 랜턴 3개
	var poop_y: float = fb + stn_sh - 0.15
	k.wood(WOOD_OAK)
	k.box(Vector3(6.8, 2.6, 10.5), Vector3(0.0, poop_y + 0.95, 18.8), 0.0)
	k.wood(WOOD_TEAK)
	k.box(Vector3(7.2, 0.20, 10.9), Vector3(0.0, poop_y + 2.30, 18.8), 0.0)
	# 선미 갤러리 대형 격자 유리창 (황동 틀 + 따뜻한 야간 불빛!)
	_window_row_z(k, 1.0, 24.08, poop_y + 1.15, -2.5, 2.5, 5, 0.85, 1.28, true, Color("#c49a45"))
	if k.lod < 2:
		_window_row_x(k, -1.0, 3.42, poop_y + 1.15, 16.5, 22.0, 3, 0.95, 1.08, true, Color("#c49a45"))
		_window_row_x(k, 1.0, 3.42, poop_y + 1.15, 16.5, 22.0, 3, 0.95, 1.08, true, Color("#c49a45"))
		# 황금 선미 랜턴 3개 (밤에 고풍스럽게 빛남!)
		for lx: float in [-2.0, 0.0, 2.0]:
			var ly: float = poop_y + (3.25 if lx == 0.0 else 2.85)
			k.brass()
			k.cyl(0.06, 0.85, Vector3(lx, ly - 0.55, 24.25), "y", 5)
			k.cone(0.32, 0.06, 0.42, Vector3(lx, ly + 0.42, 24.25), "y", 6)
			k.glow(Color("#ffcf70"), 0.85, false)
			k.cyl(0.24, 0.48, Vector3(lx, ly, 24.25), "y", 6)
		if k.lod == 0:
			_rect_railing(k, 0.0, poop_y + 2.40, 18.8, 6.9, 10.6, 1.05, 2.2, WOOD_DARK)
			# 선미 조타 휠 + 중앙 갑판 목재 보트 + 격자 해치 + 닻 2개
			k.wood(WOOD_DARK)
			k.box(Vector3(0.45, 1.1, 0.45), Vector3(0.0, poop_y + 2.9, 15.2), 0.0)
			var wpts: Array = []
			for wi: int in range(11):
				var wa: float = TAU * float(wi) / 10.0
				wpts.append(Vector3(cos(wa) * 0.65, poop_y + 3.45 + sin(wa) * 0.65, 14.95))
			_pipe(k, wpts, 0.04, 4)
			# 중앙 갑판 보트
			_lifeboat(k, 1.0, -0.06, fb + 0.05, -4.5, 6.6, 2.2, WOOD_OAK, WOOD_TEAK)
			# 선수 황금 선수상(기하학적 곡선 조각)
			k.brass()
			_taper_tube(k, [
				Vector3(0.0, fb + 0.4, -L * 0.47),
				Vector3(0.0, fb + 1.4, -L * 0.50 - 1.0),
				Vector3(0.0, fb + 2.2, -L * 0.50 - 1.8),
			], [0.35, 0.28, 0.14], 6)

	# 3) 경사진 선수사장(Bowsprit) + 삼각 지브세일 2장
	var bs_root := Vector3(0.0, fb + bow_sh - 0.1, -L * 0.43)
	var bs_tip := Vector3(0.0, fb + bow_sh + 3.8, -L * 0.50 - 10.5)
	k.wood(WOOD_OAK)
	_taper_tube(k, [bs_root, bs_tip], [0.34, 0.12], 8 if k.lod == 0 else 4)

	# 4) 3개의 돛대 (앞돛대 fore, 주돛대 main, 뒤돛대 mizzen) + 망루 + 가로 활대 + 9장의 3D 횡범!
	var mast_specs: Array = [
		[-12.5, fb + 0.35, 25.5, 10.8, 0.36],
		[1.0,   fb + 0.25, 29.8, 12.6, 0.42],
		[13.5,  poop_y + 2.2, 20.5, 8.8, 0.30],
	]
	var wind_dir := Vector3(0.28, 0.04, -0.96).normalized()
	for mi: int in range(mast_specs.size()):
		var mz: float = float(mast_specs[mi][0])
		var my0: float = float(mast_specs[mi][1])
		var mh: float = float(mast_specs[mi][2])
		var yw: float = float(mast_specs[mi][3])
		var mr: float = float(mast_specs[mi][4])

		# 목재 돛대 + 망루(crow's nest)
		k.wood(WOOD_OAK)
		k.cone(mr, mr * 0.38, mh, Vector3(0.0, my0 + mh * 0.5, mz), "y", 10 if k.lod == 0 else 5)
		var top_y: float = my0 + mh * 0.50
		if k.lod < 2:
			k.wood(WOOD_DARK)
			k.box(Vector3(yw * 0.26, 0.35, 1.85), Vector3(0.0, top_y, mz), 0.0)
			if k.lod == 0:
				_rect_railing(k, 0.0, top_y + 0.18, mz, yw * 0.25, 1.75, 0.72, 1.5, WOOD_DARK)
				# 돛대 꼭대기 회사색 삼각 깃발(페넌트)
				k.livery(1, 0.44, 0.0, 0.08)
				_sail_3d(
					k,
					Vector3(0.0, my0 + mh - 0.8, mz), Vector3(0.0, my0 + mh - 0.1, mz),
					Vector3(0.6, my0 + mh - 0.55, mz + 3.2), Vector3(0.6, my0 + mh - 0.45, mz + 3.2),
					Vector3.RIGHT, 0.35, 0.04, 2, 2
				)

		# 3단 가로 활대(yards) + 바람에 둥글게 부푼 3D 횡범 3장 (하단 큰 돛, 중단, 상단)
		var tiers: Array = [
			[0.24, 0.48, 1.00, 0.88],
			[0.52, 0.74, 0.78, 0.64],
			[0.77, 0.94, 0.54, 0.40],
		]
		for ti: int in range(tiers.size()):
			var f0: float = float(tiers[ti][0])
			var f1: float = float(tiers[ti][1])
			var w0: float = yw * float(tiers[ti][2])
			var w1: float = yw * float(tiers[ti][3])
			var y_bot: float = my0 + mh * f0
			var y_top: float = my0 + mh * f1
			# 상단 가로 활대 (LOD 2에서는 경량 박스)
			k.wood(WOOD_DARK)
			if k.lod >= 2:
				k.box(Vector3(w1 * 1.05, 0.28, 0.28), Vector3(0.0, y_top, mz - 0.32), 0.0)
			else:
				_pipe(k, [Vector3(-w1 * 0.54, y_top, mz - 0.32), Vector3(w1 * 0.54, y_top, mz - 0.32)], mr * (0.44 - float(ti) * 0.08), 6 if k.lod == 0 else 4)
			# 부푼 3D 횡범 (LOD 2에서는 단일 판 박스)
			k.paint(SAIL_WHITE.darkened(float(ti) * 0.02), 0.46, 0.0, 0.14)
			if k.lod >= 2:
				k.box(Vector3((w0 + w1) * 0.5, y_top - y_bot, 0.35), Vector3(0.0, (y_bot + y_top) * 0.5, mz - 0.8), 0.0)
			else:
				_sail_3d(
					k,
					Vector3(-w0 * 0.5, y_bot, mz - 0.36), Vector3(w0 * 0.5, y_bot, mz - 0.36),
					Vector3(-w1 * 0.5, y_top, mz - 0.32), Vector3(w1 * 0.5, y_top, mz - 0.32),
					wind_dir, (1.65 - float(ti) * 0.35), 0.06, 6 if k.lod == 0 else 2, 6 if k.lod == 0 else 2
				)

		# 좌우 슈라우드(밧줄 사다리 + 가로 랫라인 5단) 삭구 (LOD 0)
		if k.lod == 0:
			k.paint(Color("#2b241c"), 0.80, 0.0, 0.40)
			for s: float in [-1.0, 1.0]:
				var deck_x: float = s * (B * 0.46 if mi < 2 else 3.3)
				var deck_y: float = fb + 0.9 if mi < 2 else poop_y + 2.3
				for dz_r: float in [-1.3, 0.0, 1.3]:
					_pipe(k, [Vector3(deck_x, deck_y, mz + dz_r), Vector3(s * 0.65, top_y, mz + dz_r * 0.25)], 0.042, 4)
				# 가로 사다리 발판(ratlines) 5단
				for ri: int in range(5):
					var tf: float = lerpf(0.18, 0.85, float(ri) / 4.0)
					var ry: float = lerpf(deck_y, top_y, tf)
					var rx: float = lerpf(deck_x, s * 0.65, tf)
					var rdz: float = lerpf(1.3, 0.35, tf)
					_pipe(k, [Vector3(rx, ry, mz - rdz), Vector3(rx, ry, mz + rdz)], 0.025, 4)
				# 상부 마스트 슈라우드
				_pipe(k, [Vector3(s * 0.85, top_y, mz), Vector3(s * 0.20, my0 + mh * 0.86, mz)], 0.032, 4)

	# 선수 삼각 지브세일 2장 (선수사장 -> 앞돛대) + 선미 종범(Spanker) + 돛대 간 스테이 + 선수 닻 2개
	var fm_z: float = -12.5
	var fm_top: float = fb + 0.35 + 25.5
	k.paint(SAIL_WHITE, 0.46, 0.0, 0.12)
	if k.lod >= 2:
		_sail_3d(
			k,
			bs_root.lerp(bs_tip, 0.72), Vector3(0.4, fb + bow_sh + 2.4, fm_z - 2.0),
			Vector3(0.0, fm_top * 0.85, fm_z - 0.2), Vector3(0.15, fm_top * 0.83, fm_z - 0.2),
			Vector3(0.88, 0.05, -0.46), 0.75, 0.06, 1, 1
		)
	else:
		_sail_3d(
			k,
			bs_root.lerp(bs_tip, 0.42), Vector3(0.5, fb + bow_sh + 1.8, fm_z - 1.4),
			Vector3(0.0, fm_top * 0.72, fm_z - 0.2), Vector3(0.15, fm_top * 0.70, fm_z - 0.2),
			Vector3(0.88, 0.05, -0.46), 1.05, 0.05, 4, 3
		)
		_sail_3d(
			k,
			bs_root.lerp(bs_tip, 0.88), Vector3(0.4, fb + bow_sh + 3.2, fm_z - 3.8),
			Vector3(0.0, fm_top * 0.90, fm_z - 0.2), Vector3(0.15, fm_top * 0.88, fm_z - 0.2),
			Vector3(0.88, 0.05, -0.46), 1.15, 0.05, 4, 3
		)
	# 선미 종범 (Spanker, 뒤돛대 뒤쪽으로 뻗은 사다리꼴 세일)
	var miz_z: float = 13.5
	var miz_y: float = poop_y + 2.2
	k.paint(SAIL_WHITE.darkened(0.03), 0.46, 0.0, 0.14)
	if k.lod >= 2:
		k.box(Vector3(0.30, 8.5, 7.5), Vector3(0.3, miz_y + 7.2, miz_z + 4.0), 0.0)
	else:
		_sail_3d(
			k,
			Vector3(0.0, miz_y + 2.4, miz_z + 0.3), Vector3(0.8, miz_y + 2.8, miz_z + 9.2),
			Vector3(0.0, miz_y + 10.6, miz_z + 0.3), Vector3(0.7, miz_y + 12.2, miz_z + 6.8),
			Vector3(0.92, 0.0, -0.38), 1.10, 0.05, 4, 4
		)
	if k.lod == 0:
		k.paint(Color("#2b241c"), 0.80, 0.0, 0.40)
		_pipe(k, [bs_tip, Vector3(0.0, fm_top - 1.5, fm_z)], 0.045, 4)
		_pipe(k, [Vector3(0.0, fm_top - 2.0, fm_z), Vector3(0.0, fb + 0.25 + 28.0, 1.0)], 0.045, 4)
		_pipe(k, [Vector3(0.0, fb + 0.25 + 27.5, 1.0), Vector3(0.0, miz_y + 18.5, miz_z)], 0.042, 4)
		# 좌우 현측 철제 닻 2개 + 중앙 갑판 격자 승강구 2개
		k.iron()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, 1.9, 0.24), Vector3(s * 3.85, fb + 0.4, -18.5), 0.0)
			k.box(Vector3(0.28, 0.35, 1.35), Vector3(s * 3.92, fb - 0.55, -18.5), 0.0)
		k.wood(WOOD_DARK)
		for hz: float in [-16.5, 6.2]:
			k.box(Vector3(3.4, 0.45, 3.2), Vector3(0.0, fb + 0.35, hz), 0.0)
		# 갑판 중앙 닻 캡스턴(권양기) & 현측 닻 체인 + 포신(6쌍)
		k.wood(WOOD_OAK)
		k.cyl(0.62, 1.25, Vector3(0.0, fb + 0.65, -7.2), "y", 8)
		k.cyl(0.80, 0.28, Vector3(0.0, fb + 1.28, -7.2), "y", 8)
		k.iron()
		for pi: int in range(6):
			var pz: float = lerpf(-10.5, 9.5, float(pi) / 5.0)
			for s: float in [-1.0, 1.0]:
				k.cyl(0.14, 1.25, Vector3(s * 4.95, fb - 1.15, pz), "x", 6)


# ==============================================================================
# 9. rowers_a — 여덟 명 조정 배 (8+ 에이트 경기정, 17.5m, 작은 배 예산 1,500~5,000)
#    원점: 흘수선(Y = 0) 가운데, 앞 = -Z
# ==============================================================================
static func _rowers_a(k: MeshKit) -> void:
	var L: float = 17.5
	var B: float = 0.66
	var fb: float = 0.24

	# 1) 초슬림 침형 카본 조정 경기정 선체
	_build_hull(k, {
		"length": L, "beam": B, "draft": -0.18, "freeboard": fb,
		"bow_sheer": 0.05, "stern_sheer": 0.04, "bow_rake": 0.45,
		"bow_flare": 0.06, "stern_fullness": 0.06, "transom": false, "mid_full": 1.35,
		"camber": 0.02, "hull_color": HULL_WHITE, "hull_rough": 0.22, "hull_metal": 0.04,
		"hull_grime": 0.05, "antifoul_color": Color("#e4e6ea"), "boot_color": HULL_NAVY,
		"deck_wood": false, "deck_color": Color("#2a313a"), "deck_grime": 0.06,
		"bulwark_h": 0.0, "rudder": false,
		"n_long": 14 if k.lod == 0 else (6 if k.lod == 1 else 4),
	})
	# 선수·선미 회사색 포인트 도장 + 뱃머리 안전 고무공(bow ball)
	k.livery(1, 0.24, 0.06, 0.05)
	k.box(Vector3(0.38, 0.14, 2.4), Vector3(0.0, fb + 0.02, -6.5), 0.0)
	k.box(Vector3(0.38, 0.14, 2.0), Vector3(0.0, fb + 0.02, 6.8), 0.0)
	if k.lod == 0:
		k.paint(HULL_WHITE, 0.30, 0.0, 0.05)
		k.ball(0.06, Vector3(0.0, fb + 0.06, -L * 0.5 - 0.02), 6)

	# 2) 여덟 명의 조정 선수 + 8개의 아웃리거 + 8개의 긴 조정 노 (좌우 교차)
	var skin_col := Color("#d8a484")
	var shorts_col := Color("#1c2430")
	var cap_col := Color("#f2efe6")
	for i: int in range(8):
		var rz: float = lerpf(-4.65, 4.45, float(i) / 7.0)
		var side: float = 1.0 if (i % 2 == 0) else -1.0  # 좌우 교차 스위프 노
		var sy: float = fb + 0.06
		var lock_pos := Vector3(side * 0.92, sy + 0.18, rz + 0.15)
		var grip_pos := Vector3(-side * 0.18, sy + 0.54, rz + 0.18)
		var tip_pos := Vector3(side * 3.35, 0.06, rz + 0.42)

		if k.lod >= 1:
			# LOD 1/2 경량 노 & 선수 (LOD 1 <= 25%, LOD 2 <= 300 엄수)
			if k.lod == 1 or (i % 2 == 0):
				k.paint(Color("#24282e"), 0.36, 0.08, 0.08)
				k.box(Vector3(3.15, 0.06, 0.07), Vector3(side * 1.62, 0.24, rz + 0.28), 0.0)
				if k.lod == 1:
					k.livery(1, 0.28, 0.04, 0.05)
					k.box(Vector3(0.52, 0.18, 0.06), tip_pos, 0.0)
			if k.lod == 1:
				k.livery(1, 0.42, 0.0, 0.08)
				k.box(Vector3(0.32, 0.58, 0.26), Vector3(0.0, sy + 0.38, rz - 0.12), 0.0)
				k.paint(skin_col, 0.48, 0.0, 0.05)
				k.box(Vector3(0.18, 0.20, 0.18), Vector3(0.0, sy + 0.80, rz - 0.18), 0.0)
			continue

		# LOD 0: 정밀 아웃리거 + 둥근 노 + 8명 선수 + 양팔 + 모자
		k.bright_steel()
		_pipe(k, [Vector3(side * 0.28, sy + 0.02, rz - 0.32), lock_pos], 0.024, 4)
		_pipe(k, [Vector3(side * 0.28, sy + 0.02, rz + 0.45), lock_pos], 0.024, 4)
		k.paint(Color("#24282e"), 0.34, 0.08, 0.08)
		_pipe(k, [grip_pos, lock_pos, tip_pos], 0.026, 4)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -side * 0.08), tip_pos)
		k.livery(1, 0.26, 0.04, 0.05)
		k.box(Vector3(0.54, 0.20, 0.035), Vector3(side * 0.16, 0.0, 0.0), 0.0)
		k.livery(2, 0.24, 0.04, 0.04)
		k.box(Vector3(0.18, 0.205, 0.04), Vector3(side * 0.24, 0.0, 0.0), 0.0)
		k.xf = bk

		k.paint(shorts_col, 0.48, 0.0, 0.08)
		k.box(Vector3(0.34, 0.18, 0.42), Vector3(0.0, sy + 0.14, rz + 0.08), 0.0)
		var torso_top := Vector3(0.0, sy + 0.68, rz - 0.16)
		k.livery(1, 0.42, 0.0, 0.08)
		_taper_tube(k, [Vector3(0.0, sy + 0.18, rz - 0.02), torso_top], [0.16, 0.19], 6)
		k.paint(skin_col, 0.48, 0.0, 0.05)
		k.ball(0.12, torso_top + Vector3(0.0, 0.18, -0.02), 6)
		k.paint(cap_col, 0.44, 0.0, 0.06)
		k.ball(0.126, torso_top + Vector3(0.0, 0.22, -0.02), 6, Vector3(1.0, 0.65, 1.15))
		k.paint(skin_col, 0.48, 0.0, 0.05)
		_pipe(k, [torso_top + Vector3(-0.17, -0.04, 0.0), grip_pos + Vector3(0.0, 0.0, -0.04)], 0.048, 4)
		_pipe(k, [torso_top + Vector3(0.17, -0.04, 0.0), grip_pos + Vector3(side * 0.16, 0.0, 0.04)], 0.048, 4)
	if k.lod >= 2:
		k.livery(1, 0.42, 0.0, 0.08)
		k.box(Vector3(0.34, 0.56, 9.4), Vector3(0.0, fb + 0.42, -0.1), 0.0)

	# 3) 선미 키잡이(Coxswain)
	var cz: float = 5.65
	var cy: float = fb + 0.04
	if k.lod == 0:
		k.livery(2, 0.42, 0.0, 0.08)
		_taper_tube(k, [Vector3(0.0, cy + 0.12, cz), Vector3(0.0, cy + 0.56, cz + 0.06)], [0.15, 0.17], 5)
		k.paint(skin_col, 0.48, 0.0, 0.05)
		k.ball(0.115, Vector3(0.0, cy + 0.72, cz + 0.06), 6)
		k.paint(HULL_NAVY, 0.42, 0.0, 0.06)
		k.ball(0.12, Vector3(0.0, cy + 0.76, cz + 0.06), 6, Vector3(1.0, 0.65, 1.15))


# ==============================================================================
# 10 & 11. buoy_red_a / buoy_green_a — 항로 표지 부표 (시설 예산 1,000~9,000, LOD 2 <= 120)
#    원점: 물 높이(Y = 0) 가운데. 붉은 부표는 4각 격자+원뿔 두표, 초록 부표는 3각 격자+원통 두표.
# ==============================================================================
static func _buoy(k: MeshKit, is_red: bool) -> void:
	var main_col: Color = RED_BUOY if is_red else GREEN_BUOY
	var light_col: Color = Color("#ff2418") if is_red else Color("#18f060")

	# LOD 2 (<= 120 삼각형 엄수!)
	if k.lod >= 2:
		k.paint(main_col, 0.38, 0.06, 0.25)
		k.cyl(1.18, 1.35, Vector3(0.0, 0.12, 0.0), "y", 6)
		k.cone(0.75, 0.22, 2.85, Vector3(0.0, 2.20, 0.0), "y", 5)
		if is_red:
			k.cone(0.32, 0.02, 0.55, Vector3(0.0, 3.85, 0.0), "y", 5)
		else:
			k.cyl(0.28, 0.48, Vector3(0.0, 3.82, 0.0), "y", 5)
		k.glow(light_col, 0.90, false)
		k.box(Vector3(0.32, 0.34, 0.32), Vector3(0.0, 4.32, 0.0), 0.0)
		return

	var seg_f: int = 16 if k.lod == 0 else 8
	# 1) 수중 균형추 관 + 원통/원추 부유체 플로트 + 수선 고무 방현재 링
	k.paint(ANTIFOUL.darkened(0.22), 0.46, 0.04, 0.45)
	k.cone(0.35, 0.88, 1.15, Vector3(0.0, -0.95, 0.0), "y", seg_f)
	if k.lod == 0:
		k.iron()
		k.cyl(0.22, 0.95, Vector3(0.0, -1.75, 0.0), "y", 8)
		k.cyl(0.42, 0.22, Vector3(0.0, -2.25, 0.0), "y", 8)
	# 주 부유체 (붉은 부표는 둥근 플레어형, 초록 부표는 각진 평두 원통형)
	k.paint(main_col, 0.36, 0.06, 0.24)
	if is_red:
		k.lathe([
			[-0.45, 0.86], [-0.15, 1.16], [0.42, 1.24],
			[0.74, 1.16], [0.92, 0.82],
		], Vector3.ZERO, "y", seg_f, 0.65)
	else:
		k.lathe([
			[-0.45, 0.90], [-0.10, 1.18], [0.68, 1.18],
			[0.82, 1.06], [0.88, 0.88],
		], Vector3.ZERO, "y", seg_f, 0.45)
	# 수면 바로 위 검은 고무 방현재 링 + 볼트 플랜지
	k.rubber()
	k.cyl(1.30, 0.22, Vector3(0.0, 0.38, 0.0), "y", seg_f)
	if k.lod == 0:
		k.paint(HULL_WHITE, 0.36, 0.04, 0.16)
		k.cyl(1.22, 0.12, Vector3(0.0, 0.62, 0.0), "y", seg_f)
		# 계류 고리 & 갑판 핸드그립 4개
		k.iron()
		for i: int in range(4):
			var a: float = TAU * float(i) / 4.0 + PI * 0.25
			k.box(Vector3(0.16, 0.16, 0.16), Vector3(cos(a) * 1.18, 0.72, sin(a) * 1.18), 0.0)

	# 2) 강철 격자 탑 (붉은 부표 = 4기둥, 초록 부표 = 3기둥)
	var n_legs: int = 4 if is_red else 3
	var t_y0: float = 0.84
	var t_y1: float = 3.55
	var r0: float = 0.72
	var r1: float = 0.28
	k.paint(main_col, 0.36, 0.06, 0.20)
	if k.lod == 1:
		for i: int in range(n_legs):
			var a: float = TAU * float(i) / float(n_legs)
			_pipe(k, [Vector3(cos(a) * r0, t_y0, sin(a) * r0), Vector3(cos(a) * r1, t_y1, sin(a) * r1)], 0.065, 4)
		k.cyl(0.36, 0.16, Vector3(0.0, t_y1, 0.0), "y", 6)
	else:
		# 기둥 + 3단 수평 링 + X자 대각 브레이싱 + 도형 반사 표지판
		for i: int in range(n_legs):
			var a: float = TAU * float(i) / float(n_legs)
			var a_next: float = TAU * float((i + 1) % n_legs) / float(n_legs)
			var p_bot := Vector3(cos(a) * r0, t_y0, sin(a) * r0)
			var p_top := Vector3(cos(a) * r1, t_y1, sin(a) * r1)
			_pipe(k, [p_bot, p_top], 0.065, 6)
			for tier: int in range(3):
				var f0: float = float(tier) / 3.0
				var f1: float = float(tier + 1) / 3.0
				var ra: float = lerpf(r0, r1, f0)
				var rb: float = lerpf(r0, r1, f1)
				var ya: float = lerpf(t_y0, t_y1, f0)
				var yb: float = lerpf(t_y0, t_y1, f1)
				var pa0 := Vector3(cos(a) * ra, ya, sin(a) * ra)
				var pb0 := Vector3(cos(a_next) * ra, ya, sin(a_next) * ra)
				var pa1 := Vector3(cos(a) * rb, yb, sin(a) * rb)
				var pb1 := Vector3(cos(a_next) * rb, yb, sin(a_next) * rb)
				_pipe(k, [pa1, pb1], 0.042, 5)
				_pipe(k, [pa0, pb1], 0.032, 4)
				if tier < 2:
					_pipe(k, [pb0, pa1], 0.032, 4)
		# 상단 작업 발판 원판 + 중앙 배터리 튜브 + 태양광 패널 2장
		k.paint(main_col, 0.36, 0.06, 0.18)
		k.cyl(0.42, 0.12, Vector3(0.0, t_y1, 0.0), "y", 12)
		k.cyl(0.24, 1.35, Vector3(0.0, t_y0 + 0.65, 0.0), "y", 10)
		# 태양광 패널 (양쪽 경사)
		for s: float in [-1.0, 1.0]:
			var sk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, s * 0.45), Vector3(s * 0.56, t_y1 - 0.55, 0.0))
			k.paint(Color("#162844"), 0.16, 0.40, 0.05)
			k.box(Vector3(0.06, 0.42, 0.54), Vector3.ZERO, 0.0)
			k.bright_steel()
			k.box(Vector3(0.04, 0.46, 0.58), Vector3(-s * 0.03, 0.0, 0.0), 0.0)
			k.xf = sk
		# 흰색 기하 반사 도형 표지판 (글자 대신 마름모/원 도형)
		k.paint(HULL_WHITE, 0.30, 0.0, 0.08)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.42, 0.52, 0.06), Vector3(0.0, t_y0 + 1.45, s * 0.48), 0.0)

	# 3) 항로표지 두표(Topmark) + 발광 등명기(Lantern) + 조류 방지 스파이크
	k.paint(main_col, 0.36, 0.06, 0.16)
	if is_red:
		# 붉은 원뿔 두표
		k.cone(0.32, 0.02, 0.58, Vector3(0.0, t_y1 + 0.36, 0.0), "y", 10 if k.lod == 0 else 6)
	else:
		# 초록 원통(Can) 두표
		k.cyl(0.28, 0.52, Vector3(0.0, t_y1 + 0.34, 0.0), "y", 10 if k.lod == 0 else 6)
	# 최상단 등명기 (낮에도 선명하고 밤에 밝게 점등)
	k.iron()
	k.cyl(0.18, 0.14, Vector3(0.0, t_y1 + 0.72, 0.0), "y", 8 if k.lod == 0 else 5)
	k.glow(light_col, 0.90, false)
	k.cyl(0.16, 0.32, Vector3(0.0, t_y1 + 0.95, 0.0), "y", 10 if k.lod == 0 else 6)
	k.paint(main_col, 0.36, 0.06, 0.15)
	k.cone(0.20, 0.04, 0.18, Vector3(0.0, t_y1 + 1.18, 0.0), "y", 8 if k.lod == 0 else 5)


# ==============================================================================
# 12. pier_wood_a — 나무 부두 (길이 16m × 폭 5.2m, 시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 길이 방향 Z (-8 ~ +8m)
# ==============================================================================
static func _pier_wood_a(k: MeshKit) -> void:
	var L: float = 16.0
	var W: float = 5.2
	var deck_y: float = 1.48

	# LOD 2 (<= 220 삼각형)
	if k.lod >= 2:
		k.wood(WOOD_WEATHERED)
		k.box(Vector3(W, 0.28, L), Vector3(0.0, deck_y, 0.0), 0.0)
		k.wood(WOOD_DARK)
		for z: float in [-6.5, -2.2, 2.2, 6.5]:
			for s: float in [-1.0, 1.0]:
				k.cyl(0.20, 4.4, Vector3(s * 2.15, -0.55, z), "y", 5)
		k.iron()
		for z: float in [-4.0, 4.0]:
			k.box(Vector3(0.14, 3.6, 0.14), Vector3(-2.15, deck_y + 1.8, z), 0.0)
			k.glow(Color("#ffe2a0"), 0.85, true)
			k.box(Vector3(0.32, 0.32, 0.32), Vector3(-2.15, deck_y + 3.6, z), 0.0)
		return

	# 1) 수중 원목 파일(말뚝) 5쌍 + 횡보 + 종보 + X자 가새 (물속 Y=-2.8m까지 견고히 박힘)
	var n_bents: int = 5
	for bi: int in range(n_bents):
		var bz: float = lerpf(-6.8, 6.8, float(bi) / float(n_bents - 1))
		var is_tall: bool = (bi == 0 or bi == 2 or bi == 4)
		var top_y: float = deck_y + (1.05 if is_tall else -0.05)
		var pile_h: float = top_y + 2.85
		for s: float in [-1.0, 1.0]:
			k.wood(WOOD_DARK)
			k.cyl(0.20, pile_h, Vector3(s * 2.15, -2.85 + pile_h * 0.5, bz), "y", 8 if k.lod == 0 else 5)
			if k.lod == 0 and is_tall:
				# 계류 말뚝(돌핀) 꼭대기 밧줄 감김 & 쇠고리 캡
				k.paint(Color("#c4a872"), 0.52, 0.0, 0.32)
				k.cyl(0.24, 0.28, Vector3(s * 2.15, deck_y + 0.52, bz), "y", 8)
				k.iron()
				k.cyl(0.21, 0.06, Vector3(s * 2.15, top_y + 0.02, bz), "y", 8)
		# 수평 횡보(pile cap)
		k.wood(WOOD_OAK)
		k.box(Vector3(W - 0.2, 0.24, 0.26), Vector3(0.0, deck_y - 0.22, bz), 0.0)
		# X자 수중/수면 가새 (LOD 0)
		if k.lod == 0:
			k.wood(WOOD_DARK)
			_pipe(k, [Vector3(-2.15, deck_y - 0.25, bz), Vector3(2.15, -0.35, bz)], 0.08, 4)
			_pipe(k, [Vector3(2.15, deck_y - 0.25, bz), Vector3(-2.15, -0.35, bz)], 0.08, 4)
	# 세로 종보(stringers) 4줄
	k.wood(WOOD_OAK)
	for sx: float in [-1.95, -0.65, 0.65, 1.95]:
		k.box(Vector3(0.20, 0.22, L - 0.1), Vector3(sx, deck_y - 0.10, 0.0), 0.0)

	# 2) 나무 널빤지 상판 (LOD 0은 판재 사이 틈과 미세한 색 편차로 생동감 있게!)
	if k.lod == 1:
		k.wood(WOOD_WEATHERED)
		k.box(Vector3(W, 0.16, L), Vector3(0.0, deck_y + 0.08, 0.0), 0.0)
	else:
		var n_planks: int = 32
		var pw: float = L / float(n_planks)
		for pi: int in range(n_planks):
			var pz: float = -L * 0.5 + (float(pi) + 0.5) * pw
			var tone: float = 0.90 + 0.18 * sin(float(pi) * 2.13)
			k.wood(WOOD_WEATHERED * Color(tone, tone, tone))
			k.box(Vector3(W, 0.12, pw - 0.045), Vector3(0.0, deck_y + 0.06, pz), 0.0)
	# 좌우 가장자리 목재 안전 턱(curb rail)
	k.wood(WOOD_OAK)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.22, 0.18, L), Vector3(s * (W * 0.5 - 0.14), deck_y + 0.20, 0.0), 0.0)

	# 3) 목재 부두 가로등 2기 (따뜻한 야간 랜턴) + 타이어 방현재 + 철제 승강 사다리 + 부두 소품
	for lz: float in [-4.5, 4.5]:
		var lx: float = -2.05
		k.wood(WOOD_DARK)
		k.cyl(0.10, 3.65, Vector3(lx, deck_y + 1.82, lz), "y", 7 if k.lod == 0 else 5)
		k.iron()
		k.box(Vector3(0.65, 0.08, 0.08), Vector3(lx + 0.28, deck_y + 3.55, lz), 0.0)
		k.cone(0.28, 0.08, 0.22, Vector3(lx + 0.52, deck_y + 3.45, lz), "y", 8 if k.lod == 0 else 5)
		k.glow(Color("#ffdf9a"), 0.85, true)
		k.cyl(0.14, 0.28, Vector3(lx + 0.52, deck_y + 3.22, lz), "y", 8 if k.lod == 0 else 5)

	if k.lod == 0:
		# 우현 타이어 방현재 4개 + 물가 철제 사다리
		for tz: float in [-5.1, -1.7, 1.7, 5.1]:
			_tire_fender(k, Vector3(W * 0.5 + 0.12, 0.65, tz), "x", 0.42, 0.22)
		k.iron()
		for sz: float in [-0.28, 0.28]:
			_pipe(k, [Vector3(W * 0.5 + 0.08, -0.6, -0.2 + sz), Vector3(W * 0.5 + 0.08, deck_y + 0.72, -0.2 + sz)], 0.032, 4)
		for ri: int in range(6):
			var ry: float = lerpf(-0.35, deck_y + 0.15, float(ri) / 5.0)
			_pipe(k, [Vector3(W * 0.5 + 0.08, ry, -0.48), Vector3(W * 0.5 + 0.08, ry, 0.08)], 0.024, 4)
		# 부두 위 목재 화물 상자, 오크통, 밧줄 코일, 구명환 2개
		k.wood(WOOD_TEAK)
		k.box(Vector3(0.95, 0.78, 0.95), Vector3(-1.35, deck_y + 0.51, -1.6), 0.0)
		k.box(Vector3(0.82, 0.66, 0.82), Vector3(-1.42, deck_y + 0.45, -0.5), 0.0)
		k.box(Vector3(0.70, 0.56, 0.70), Vector3(-1.38, deck_y + 1.18, -1.45), 0.0)
		k.wood(WOOD_OAK)
		for bz: float in [1.4, 2.2]:
			k.cyl(0.32, 0.86, Vector3(-1.45, deck_y + 0.55, bz), "y", 8)
		# 감아 둔 밧줄 코일 + 붉은 구명환
		k.paint(Color("#c4a872"), 0.52, 0.0, 0.30)
		k.cyl(0.42, 0.18, Vector3(1.35, deck_y + 0.21, 5.4), "y", 8)
		k.paint(ORANGE_MARINE, 0.38, 0.0, 0.12)
		k.cyl(0.32, 0.10, Vector3(-1.90, deck_y + 1.72, -4.5), "x", 8)
		k.cyl(0.32, 0.10, Vector3(-1.90, deck_y + 1.72, 4.5), "x", 8)
		# 좌현(-X) 안전 난간 (물 반대편·보행로 측)
		_railing(k, [Vector3(-2.35, deck_y + 0.12, -7.6), Vector3(-2.35, deck_y + 0.12, 7.6)], 0.95, 2.6, WOOD_DARK)


# ==============================================================================
# 13. marina_a — 16×16m 요트 정박지 (시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 범위 ±7.8m 안
# ==============================================================================
static func _marina_a(k: MeshKit) -> void:
	var py: float = 0.58  # 부유 폰툰 상판 높이

	# LOD 2 (<= 300 삼각형)
	if k.lod >= 2:
		k.wood(WOOD_TEAK)
		k.box(Vector3(15.2, 0.36, 2.4), Vector3(0.0, py, 6.2), 0.0)
		for fx: float in [-5.4, 0.0, 5.4]:
			k.box(Vector3(1.3, 0.32, 9.6), Vector3(fx, py, 0.2), 0.0)
		# 정박 보트 2척 단순 실루엣
		k.paint(HULL_WHITE, 0.28, 0.04, 0.10)
		k.box(Vector3(2.4, 1.1, 7.6), Vector3(-2.7, 0.55, 0.4), 0.0)
		k.box(Vector3(2.2, 0.9, 6.8), Vector3(2.7, 0.45, 0.8), 0.0)
		k.bright_steel()
		k.cyl(0.09, 7.5, Vector3(2.7, 4.6, 0.8), "y", 5)
		return

	# 1) 주 부유 폰툰 (+Z 쪽 횡단 산책로: X -7.6~+7.6, Z +5.0~+7.4) + 하부 검은 플로트
	k.rubber()
	k.box(Vector3(15.2, 0.72, 2.2), Vector3(0.0, 0.08, 6.2), 0.0)
	k.bright_steel()
	k.box(Vector3(15.4, 0.24, 2.45), Vector3(0.0, py - 0.06, 6.2), 0.0)
	k.wood(WOOD_TEAK)
	k.box(Vector3(15.2, 0.12, 2.28), Vector3(0.0, py + 0.08, 6.2), 0.0)

	# 2) 수직으로 뻗은 핑거 피어(finger piers) 3개 (슬립 2개 구획) + 강철 가이드 파일 6개
	var finger_xs: Array = [-5.4, 0.0, 5.4]
	for fx: float in finger_xs:
		k.rubber()
		k.box(Vector3(1.18, 0.65, 9.6), Vector3(fx, 0.06, 0.2), 0.0)
		k.bright_steel()
		k.box(Vector3(1.36, 0.20, 9.8), Vector3(fx, py - 0.06, 0.2), 0.0)
		k.wood(WOOD_TEAK)
		k.box(Vector3(1.22, 0.10, 9.65), Vector3(fx, py + 0.07, 0.2), 0.0)
		# 강철 가이드 파일 (앞·뒤 2개씩, 물속 -2.4m까지 연장)
		k.paint(Color("#3a434c"), 0.40, 0.55, 0.30)
		for fz: float in [-4.5, 5.0]:
			if k.lod == 0:
				k.cyl(0.18, 5.2, Vector3(fx, 0.2, fz), "y", 8)
				k.paint(HULL_WHITE, 0.34, 0.04, 0.10)
				k.cyl(0.20, 0.22, Vector3(fx, 2.68, fz), "y", 8)
				k.paint(Color("#3a434c"), 0.40, 0.55, 0.30)
			else:
				k.box(Vector3(0.32, 5.0, 0.32), Vector3(fx, 0.2, fz), 0.0)
		# 전기·수도 공급 페데스탈 (마리나 상징 소품 + 야간 램프!)
		k.paint(HULL_WHITE, 0.34, 0.04, 0.12)
		k.box(Vector3(0.32, 0.96, 0.26), Vector3(fx, py + 0.56, 4.2), 0.0)
		k.livery(1, 0.32, 0.06, 0.10)
		k.box(Vector3(0.34, 0.24, 0.28), Vector3(fx, py + 0.85, 4.2), 0.0)
		k.glow(Color("#ffe2a4"), 0.80, true)
		k.box(Vector3(0.24, 0.18, 0.22), Vector3(fx, py + 1.12, 4.2), 0.0)
		if k.lod == 0:
			# 정박 클리트 4개 + 흰색 방현재
			k.bright_steel()
			for cz: float in [-3.4, -0.8, 1.8]:
				k.box(Vector3(0.10, 0.10, 0.32), Vector3(fx + 0.52, py + 0.16, cz), 0.0)
				k.box(Vector3(0.10, 0.10, 0.32), Vector3(fx - 0.52, py + 0.16, cz), 0.0)
			# 핑거 끝단 야간 초록/빨강 표지등
			k.glow(Color("#ffe49e"), 0.65, true)
			k.ball(0.12, Vector3(fx, 2.86, -4.5), 6)

	# 3) 슬립 1(-2.7m): 정박 중인 소형 레저 모터보트 (길이 7.6m)
	_marina_boat(k, -2.7, 0.4, false)
	# 4) 슬립 2(+2.7m): 정박 중인 소형 세일보트 (길이 7.2m, 접힌 돛 + 돛대)
	_marina_boat(k, 2.7, 0.6, true)

	# 주 폰툰 뒤쪽 구명환 함 + 안전 난간 (LOD 0)
	if k.lod == 0:
		k.paint(ORANGE_MARINE, 0.36, 0.0, 0.12)
		k.box(Vector3(0.82, 0.88, 0.26), Vector3(-6.4, py + 0.96, 7.15), 0.0)
		k.paint(HULL_WHITE, 0.34, 0.04, 0.12)
		k.box(Vector3(0.62, 0.62, 0.06), Vector3(-6.4, py + 0.96, 7.00), 0.0)
		_railing(k, [Vector3(-7.4, py + 0.12, 7.3), Vector3(7.4, py + 0.12, 7.3)], 0.95, 2.5, Color("#d4dae0"))
		# 정박 밧줄 (보트 -> 핑거 피어 클리트)
		k.paint(Color("#c4a872"), 0.52, 0.0, 0.25)
		_pipe(k, [Vector3(-2.7, 0.85, 4.1), Vector3(-0.52, py + 0.16, 4.1)], 0.03, 4)
		_pipe(k, [Vector3(-2.7, 0.85, -3.2), Vector3(-4.88, py + 0.16, -3.4)], 0.03, 4)
		_pipe(k, [Vector3(2.7, 0.82, 4.1), Vector3(0.52, py + 0.16, 4.1)], 0.03, 4)
		_pipe(k, [Vector3(2.7, 0.82, -2.8), Vector3(4.88, py + 0.16, -3.4)], 0.03, 4)


# 마리나 정박용 소형 레저보트 / 세일보트 도우미
static func _marina_boat(k: MeshKit, cx: float, cz: float, with_mast: bool) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz))
	var L: float = 7.2 if with_mast else 7.6
	var B: float = 2.35 if with_mast else 2.55
	if k.lod == 1:
		k.paint(HULL_WHITE, 0.24, 0.04, 0.08)
		k.box(Vector3(B, 1.15, L), Vector3(0.0, 0.35, 0.0), 0.0)
		k.livery(1 if not with_mast else 2, 0.28, 0.06, 0.08)
		k.box(Vector3(B + 0.04, 0.16, L * 0.78), Vector3(0.0, 0.66, 0.1), 0.0)
		k.paint(HULL_WHITE, 0.26, 0.04, 0.08)
		k.box(Vector3(B * 0.72, 0.65 if with_mast else 0.90, 3.2), Vector3(0.0, 1.15 if with_mast else 1.28, -0.3), 0.0)
		k.lit_glass()
		k.box(Vector3(B * 0.74, 0.34, 2.2), Vector3(0.0, 1.22 if with_mast else 1.44, -0.3), 0.0)
		if with_mast:
			k.bright_steel()
			k.cyl(0.07, 8.2, Vector3(0.0, 5.4, -0.4), "y", 4)
		k.xf = keep
		return
	_build_hull(k, {
		"length": L, "beam": B, "draft": -0.55, "freeboard": 0.82,
		"bow_sheer": 0.26, "stern_sheer": 0.08, "bow_rake": 0.85,
		"bow_flare": 0.22, "stern_fullness": 0.72, "transom": true, "mid_full": 1.8,
		"camber": 0.06, "hull_color": HULL_WHITE, "hull_rough": 0.24, "hull_metal": 0.04,
		"hull_grime": 0.08, "antifoul_color": HULL_NAVY if with_mast else ANTIFOUL,
		"boot_color": HULL_NAVY, "deck_wood": true, "deck_color": WOOD_TEAK,
		"bulwark_h": 0.0, "rudder": false,
		"n_long": 8 if k.lod == 0 else 4,
	})
	# 소형 선실 + 창문
	k.paint(HULL_WHITE, 0.26, 0.04, 0.08)
	k.box(Vector3(B * 0.72, 0.65 if with_mast else 0.92, 3.2), Vector3(0.0, 1.15 if with_mast else 1.28, -0.3), 0.0)
	k.lit_glass()
	k.box(Vector3(B * 0.74, 0.34, 2.2), Vector3(0.0, 1.22 if with_mast else 1.44, -0.3), 0.0)
	k.livery(1 if not with_mast else 2, 0.28, 0.06, 0.08)
	k.box(Vector3(B + 0.04, 0.14, L * 0.72), Vector3(0.0, 0.66, 0.2), 0.0)
	if with_mast:
		# 접힌 돛 커버 + 알루미늄 마스트
		k.bright_steel()
		k.cone(0.09, 0.05, 8.2, Vector3(0.0, 5.4, -0.4), "y", 6 if k.lod == 0 else 4)
		k.paint(HULL_NAVY, 0.44, 0.0, 0.15)
		k.cyl(0.14, 3.0, Vector3(0.0, 2.15, 1.15), "z", 6)
		if k.lod == 0:
			k.steel()
			_pipe(k, [Vector3(-0.75, 5.0, -0.4), Vector3(0.75, 5.0, -0.4)], 0.025, 4)
			_pipe(k, [Vector3(0.0, 1.1, -3.5), Vector3(0.0, 9.2, -0.4)], 0.016, 4)
	else:
		# 모터보트 아치 & 선미 외장엔진
		k.paint(HULL_WHITE, 0.26, 0.04, 0.08)
		k.box(Vector3(1.85, 0.16, 0.55), Vector3(0.0, 2.38, 1.1), 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.16, 0.92, 0.22), Vector3(s * 0.85, 1.92, 1.1), 0.0)
		k.paint(HULL_DARK, 0.36, 0.10, 0.18)
		k.box(Vector3(0.42, 0.78, 0.52), Vector3(0.0, 0.65, 3.92), 0.0)
	k.xf = keep


# ==============================================================================
# 14. fishfarm_a — 16×16m 해상 양식장 (시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 범위 ±7.6m 안
# ==============================================================================
static func _fishfarm_a(k: MeshKit) -> void:
	var ring_cx: float = -1.6
	var ring_cz: float = -0.8
	var r_in: float = 4.65
	var r_out: float = 5.35

	# LOD 2 (<= 280 삼각형)
	if k.lod >= 2:
		k.rubber()
		k.cyl(r_out, 0.45, Vector3(ring_cx, 0.12, ring_cz), "y", 10)
		k.paint(NET_GREEN, 0.94, 0.0, 0.45)
		k.cyl(r_in, 2.2, Vector3(ring_cx, -1.1, ring_cz), "y", 8)
		k.wood(WOOD_WEATHERED)
		k.box(Vector3(3.6, 0.55, 8.8), Vector3(5.6, 0.35, 1.4), 0.0)
		k.livery(1, 0.40, 0.06, 0.25)
		k.box(Vector3(2.4, 2.2, 2.8), Vector3(5.6, 1.65, 3.8), 0.0)
		k.paint(HULL_WHITE, 0.38, 0.06, 0.20)
		k.cyl(0.85, 2.4, Vector3(5.6, 1.8, -0.4), "y", 6)
		return

	# 1) 대형 원형 HDPE 이중 부유 링(가두리 양식장 핵심 실루엣!) + 연결 브래킷 + 원형 난간
	var n_seg: int = 24 if k.lod == 0 else 10
	var pts_in: Array = []
	var pts_out: Array = []
	var pts_rail: Array = []
	for i: int in range(n_seg + 1):
		var a: float = TAU * float(i) / float(n_seg)
		pts_in.append(Vector3(ring_cx + cos(a) * r_in, 0.12, ring_cz + sin(a) * r_in))
		pts_out.append(Vector3(ring_cx + cos(a) * r_out, 0.12, ring_cz + sin(a) * r_out))
		pts_rail.append(Vector3(ring_cx + cos(a) * (r_in + 0.35), 1.15, ring_cz + sin(a) * (r_in + 0.35)))
	k.rubber()
	_pipe(k, pts_out, 0.24 if k.lod == 1 else 0.20, 6 if k.lod == 0 else 4, false, false)
	if k.lod == 0:
		_pipe(k, pts_in, 0.20, 6, false, false)
	# 원형 안전 난간 상부 링 + 방사형 브래킷/기둥
	k.paint(Color("#252a30"), 0.42, 0.08, 0.25)
	_pipe(k, pts_rail, 0.055, 5 if k.lod == 0 else 4, false, false)
	var n_br: int = 12 if k.lod == 0 else 4
	for bi: int in range(n_br):
		var a: float = TAU * float(bi) / float(n_br)
		var ca: float = cos(a)
		var sa: float = sin(a)
		var mid_r: float = (r_in + r_out) * 0.5
		k.paint(Color("#363d45"), 0.42, 0.10, 0.28)
		if k.lod == 0:
			var bk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), Vector3(ring_cx + ca * mid_r, 0.24, ring_cz + sa * mid_r))
			k.box(Vector3(1.15, 0.18, 0.24), Vector3.ZERO, 0.0)
			k.xf = bk
		k.box(Vector3(0.09, 1.05, 0.09), Vector3(ring_cx + ca * mid_r, 0.68, ring_cz + sa * mid_r), 0.0)
		if k.lod == 0:
			# 새 방지망 방사형 지지 로프(중앙 폴대 -> 외곽 난간)
			k.paint(Color("#b8b2a2"), 0.50, 0.0, 0.20)
			_pipe(k, [
				Vector3(ring_cx, 2.85, ring_cz),
				Vector3(ring_cx + ca * mid_r, 1.15, ring_cz + sa * mid_r),
			], 0.022, 4)

	# 중앙 조류 방지망 지지 기둥 + 수면 아래 원통형 양식 어망 케이지 (Y = -2.6 ~ +0.18m)
	k.paint(ORANGE_MARINE, 0.36, 0.04, 0.16)
	k.cyl(0.45, 0.52, Vector3(ring_cx, 0.08, ring_cz), "y", 8 if k.lod == 0 else 5)
	k.bright_steel()
	k.cyl(0.075, 2.75, Vector3(ring_cx, 1.50, ring_cz), "y", 6 if k.lod == 0 else 4)
	k.paint(NET_GREEN, 0.95, 0.0, 0.48)
	k.cyl(r_in - 0.15, 2.75, Vector3(ring_cx, -1.25, ring_cz), "y", 16 if k.lod == 0 else 8)
	# 외곽 4개 주황색 계류 부표
	if k.lod == 0:
		k.paint(ORANGE_MARINE, 0.34, 0.0, 0.14)
		for a_b: float in [0.6, 2.2, 3.8, 5.4]:
			var bx: float = ring_cx + cos(a_b) * (r_out + 0.95)
			var bz: float = ring_cz + sin(a_b) * (r_out + 0.95)
			k.ball(0.36, Vector3(bx, 0.08, bz), 7)
			k.paint(Color("#c4a872"), 0.52, 0.0, 0.25)
			_pipe(k, [Vector3(ring_cx + cos(a_b) * r_out, 0.12, ring_cz + sin(a_b) * r_out), Vector3(bx, 0.12, bz)], 0.032, 4)
			k.paint(ORANGE_MARINE, 0.34, 0.0, 0.14)

	# 2) 옆쪽 사각 작업 부교 (자동 사료통 호퍼 2기 + 소형 작업장 + 사료 공급 파이프 + 경고등)
	var dx: float = 5.55
	var dz: float = 1.4
	k.rubber()
	k.box(Vector3(3.4, 0.65, 8.8), Vector3(dx, 0.04, dz), 0.0)
	k.wood(WOOD_WEATHERED)
	k.box(Vector3(3.6, 0.18, 9.0), Vector3(dx, 0.44, dz), 0.0)
	# 가두리와 작업 부교 연결 다리(갱웨이)
	k.bright_steel()
	k.box(Vector3(2.2, 0.14, 1.35), Vector3(3.15, 0.52, -0.4), 0.0)
	# 소형 작업장 창고 (회사색 지붕 + 창고 벽면에 정확히 부착된 창문)
	k.paint(HULL_CREAM, 0.42, 0.04, 0.24)
	k.box(Vector3(2.4, 2.25, 2.9), Vector3(dx, 1.65, 4.0), 0.0)
	k.livery(1, 0.38, 0.06, 0.22)
	k.box(Vector3(2.75, 0.22, 3.25), Vector3(dx, 2.84, 4.0), 0.0)
	var wk_f: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(dx, 0.0, 0.0))
	_window_row_x(k, -1.0, 1.20, 1.85, 3.4, 4.6, 2, 0.72, 0.68, true)
	_window_row_z(k, -1.0, 2.55, 1.85, -0.5, 0.5, 2, 0.65, 0.68, true)
	k.xf = wk_f
	# 자동 사료통 호퍼(원통 + 원추 하부) 2기
	for fz: float in [-1.6, 0.2]:
		k.paint(HULL_WHITE, 0.36, 0.06, 0.18)
		k.cyl(0.68, 1.45, Vector3(dx, 1.85, fz), "y", 10 if k.lod == 0 else 5)
		if k.lod == 0:
			k.cone(0.18, 0.68, 0.65, Vector3(dx, 0.85, fz), "y", 10)
			k.cone(0.72, 0.08, 0.38, Vector3(dx, 2.75, fz), "y", 10)
			k.iron()
			for a_l: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				k.cyl(0.05, 1.2, Vector3(dx + cos(a_l) * 0.52, 1.05, fz + sin(a_l) * 0.52), "y", 4)
		else:
			k.cone(0.70, 0.10, 0.38, Vector3(dx, 2.75, fz), "y", 5)
	# 사료 분사 파이프 (호퍼 -> 양식장 중앙) + 야간 황색 해상 경고등
	if k.lod == 0:
		k.paint(Color("#252a30"), 0.42, 0.06, 0.22)
		_pipe(k, [
			Vector3(dx - 0.6, 1.1, -0.7), Vector3(2.8, 0.85, -0.7),
			Vector3(ring_cx + 0.5, 0.65, ring_cz),
		], 0.075, 5)
		k.iron()
		k.cyl(0.05, 1.5, Vector3(dx + 1.4, 3.5, 5.2), "y", 5)
		k.glow(Color("#ffbe24"), 0.85, false)
		k.ball(0.16, Vector3(dx + 1.4, 4.32, 5.2), 6)
		# 사료 포대 더미 & 크레이트
		k.paint(Color("#286496"), 0.42, 0.0, 0.18)
		k.box(Vector3(0.95, 0.55, 0.85), Vector3(dx - 0.8, 0.80, 1.65), 0.0)
		k.paint(Color("#d4c8a8"), 0.52, 0.0, 0.25)
		k.box(Vector3(0.82, 0.34, 0.64), Vector3(dx + 0.6, 0.70, 1.75), 0.0)


# ==============================================================================
# 15. beach_a — 16×8m 해변 파라솔과 수건 (시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 범위 X ±7.8m × Z ±3.8m
# ==============================================================================
static func _beach_a(k: MeshKit) -> void:
	# 1) 완만한 모래사장 기반 (물가 경사에 자연스럽게 묻히도록 Y=-0.38 ~ +0.26m)
	var sand_rings: Array = [
		[Vector3(-7.8, -0.38, -3.8), Vector3(7.8, -0.38, -3.8), Vector3(7.8, -0.38, 3.8), Vector3(-7.8, -0.38, 3.8)],
		[Vector3(-7.4, 0.08, -3.4), Vector3(7.4, 0.08, -3.4), Vector3(7.4, 0.22, 3.4), Vector3(-7.4, 0.22, 3.4)],
	]
	k.paint(SAND_WARM, 0.96, 0.0, 0.18)
	k.loft(sand_rings, true, true, true, 0.6)

	# 2) 줄무늬 비치 파라솔 5개 + 비치 타월 7장 + 나무 선베드 4개 + 서핑보드 + 감시 의자
	var parasols: Array = [
		[Vector3(-5.6, 0.14, -1.2), Color("#d63a2e"), Color("#f4f0e4"), 0.10, -0.06],
		[Vector3(-2.4, 0.18, 1.1),  Color("#2268a8"), Color("#f4f0e4"), -0.08, 0.08],
		[Vector3(0.8,  0.14, -1.4), Color("#e09822"), Color("#f4f0e4"), 0.06, 0.09],
		[Vector3(4.2,  0.18, 0.9),  Color("#248864"), Color("#f4f0e4"), -0.09, -0.05],
		[Vector3(6.0,  0.14, -1.6), Color("#c84274"), Color("#f4f0e4"), 0.08, -0.08],
	]
	for pi: int in range(parasols.size()):
		if k.lod >= 2 and (pi % 2 == 1):
			continue
		var pos: Vector3 = parasols[pi][0]
		var col_a: Color = parasols[pi][1]
		var col_b: Color = parasols[pi][2]
		var rx: float = float(parasols[pi][3])
		var rz: float = float(parasols[pi][4])
		_parasol(k, pos, col_a, col_b, rx, rz)

	# 비치 타월 7장 (알록달록 줄무늬 + 끝단 흰 테두리)
	var towels: Array = [
		[Vector3(-5.3, 0.16, -0.2), 0.15,  Color("#2c7eb8"), Color("#f2eee4")],
		[Vector3(-3.8, 0.17, -1.5), -0.22, Color("#e2623a"), Color("#f5d664")],
		[Vector3(-1.5, 0.20, 1.4),  0.08,  Color("#389678"), Color("#f2eee4")],
		[Vector3(0.6,  0.16, -0.4), -0.10, Color("#d4445c"), Color("#f2eee4")],
		[Vector3(2.2,  0.17, -1.2), 0.28,  Color("#e6a228"), Color("#24588c")],
		[Vector3(3.8,  0.20, 1.8),  -0.14, Color("#6e52a8"), Color("#f2eee4")],
		[Vector3(5.6,  0.16, -0.6), 0.12,  Color("#2a8c96"), Color("#f4e288")],
	]
	for ti: int in range(towels.size()):
		if k.lod >= 2 and (ti % 2 == 1):
			continue
		var tp: Vector3 = towels[ti][0]
		var ang: float = float(towels[ti][1])
		var ca: Color = towels[ti][2]
		var cb: Color = towels[ti][3]
		var tk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), tp)
		k.paint(ca, 0.50, 0.0, 0.06)
		k.box(Vector3(0.95, 0.04, 1.88), Vector3.ZERO, 0.0)
		if k.lod == 0:
			k.paint(cb, 0.50, 0.0, 0.05)
			for sz: float in [-0.62, 0.0, 0.62]:
				k.box(Vector3(0.96, 0.046, 0.18), Vector3(0.0, 0.005, sz), 0.0)
		k.xf = tk

	# 나무 선베드(라운저) 4개 (LOD 0/1)
	if k.lod < 2:
		var loungers: Array = [
			[Vector3(-6.2, 0.16, 0.9), 0.12],
			[Vector3(-3.0, 0.20, 0.3), -0.08],
			[Vector3(1.5,  0.16, 0.6), 0.05],
			[Vector3(4.9,  0.20, 0.2), -0.14],
		]
		for li: int in range(loungers.size()):
			if k.lod == 1 and (li % 2 == 1):
				continue
			var lp: Vector3 = loungers[li][0]
			var la: float = float(loungers[li][1])
			var lk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, la), lp)
			k.wood(WOOD_TEAK)
			k.box(Vector3(0.76, 0.08, 1.85), Vector3(0.0, 0.28, 0.0), 0.0)
			if k.lod == 0:
				for lx: float in [-0.32, 0.32]:
					for lz: float in [-0.72, 0.72]:
						k.box(Vector3(0.07, 0.28, 0.07), Vector3(lx, 0.14, lz), 0.0)
			# 흰색 쿠션 + 세워진 등받이
			k.paint(Color("#f4f0e6"), 0.48, 0.0, 0.06)
			k.box(Vector3(0.68, 0.08, 1.22), Vector3(0.0, 0.36, -0.26), 0.0)
			var bk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0.0, 0.56, 0.56))
			k.box(Vector3(0.68, 0.09, 0.68), Vector3.ZERO, 0.0)
			k.xf = bk
			k.xf = lk

	# 해변 인명구조 감시 의자 (오른쪽 뒤쪽 X = -0.5, Z = 2.4) + 서핑보드 2개 + 비치볼 & 아이스박스
	var gx: float = -0.5
	var gz: float = 2.35
	k.paint(HULL_WHITE, 0.40, 0.04, 0.12)
	if k.lod >= 2:
		k.box(Vector3(1.4, 2.3, 1.4), Vector3(gx, 1.30, gz), 0.0)
		k.paint(RED_BUOY, 0.38, 0.04, 0.10)
		k.box(Vector3(1.6, 0.18, 1.6), Vector3(gx, 3.25, gz), 0.0)
	else:
		# 4개 경사 다리 + 플랫폼 + 의자 + 그늘 차양 지붕
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_pipe(k, [Vector3(gx + sx * 0.78, 0.14, gz + sz * 0.78), Vector3(gx + sx * 0.56, 2.05, gz + sz * 0.56)], 0.055, 4)
		k.wood(WOOD_TEAK)
		k.box(Vector3(1.38, 0.12, 1.42), Vector3(gx, 2.08, gz), 0.0)
		k.paint(HULL_WHITE, 0.38, 0.04, 0.10)
		k.box(Vector3(0.88, 0.12, 0.66), Vector3(gx, 2.52, gz + 0.12), 0.0)
		k.box(Vector3(0.88, 0.78, 0.10), Vector3(gx, 2.92, gz + 0.42), 0.0)
		for sx: float in [-0.62, 0.62]:
			k.box(Vector3(0.08, 1.35, 0.08), Vector3(gx + sx, 2.75, gz + 0.55), 0.0)
			k.box(Vector3(0.08, 1.45, 0.08), Vector3(gx + sx, 2.80, gz - 0.55), 0.0)
		k.paint(RED_BUOY, 0.38, 0.04, 0.10)
		k.box(Vector3(1.68, 0.12, 1.68), Vector3(gx, 3.52, gz), 0.0)
		if k.lod == 0:
			# 앞쪽 사다리 발판 4단 + 붉은 구명튜브 + 야간 구조대 랜턴
			k.paint(HULL_WHITE, 0.40, 0.04, 0.12)
			for st: int in range(4):
				var ty: float = lerpf(0.55, 1.72, float(st) / 3.0)
				var tz: float = lerpf(gz - 0.72, gz - 0.58, float(st) / 3.0)
				k.box(Vector3(0.82, 0.06, 0.12), Vector3(gx, ty, tz), 0.0)
			k.paint(ORANGE_MARINE, 0.34, 0.0, 0.10)
			k.cyl(0.28, 0.10, Vector3(gx + 0.74, 2.35, gz), "x", 8)
			k.glow(Color("#ffe2a0"), 0.70, true)
			k.ball(0.11, Vector3(gx, 3.38, gz - 0.55), 6)
			# 모래에 비스듬히 꽂힌 서핑보드 2개 + 비치볼 + 아이스박스
			var boards: Array = [
				[Vector3(2.4, 1.05, 2.5), Vector3(0.12, 0.25, -0.18), Color("#2698c4")],
				[Vector3(3.0, 1.02, 2.7), Vector3(-0.10, -0.15, 0.14), Color("#e8a224")],
			]
			for bd: Array in boards:
				var bdk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis.from_euler(bd[1]), bd[0])
				k.paint(bd[2], 0.24, 0.04, 0.05)
				k.ball(0.55, Vector3.ZERO, 8, Vector3(0.52, 1.95, 0.14))
				k.xf = bdk
			k.paint(Color("#e84236"), 0.26, 0.0, 0.04)
			k.ball(0.22, Vector3(-3.2, 0.36, -0.2), 8)
			k.paint(Color("#2878c4"), 0.32, 0.0, 0.08)
			k.box(Vector3(0.58, 0.38, 0.38), Vector3(-4.5, 0.35, 0.2), 0.0)
			k.paint(HULL_WHITE, 0.30, 0.0, 0.06)
			k.box(Vector3(0.60, 0.08, 0.40), Vector3(-4.5, 0.56, 0.2), 0.0)


# 팔각형 줄무늬 3D 비치 파라솔 도우미
static func _parasol(k: MeshKit, base: Vector3, col_a: Color, col_b: Color, tilt_x: float, tilt_z: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(tilt_x, 0.0, tilt_z)), base)
	var h: float = 2.35
	var r: float = 1.48
	k.wood(WOOD_TEAK)
	k.cyl(0.042, h, Vector3(0.0, h * 0.5, 0.0), "y", 6 if k.lod == 0 else 4)
	if k.lod >= 1:
		k.paint(col_a, 0.44, 0.0, 0.06)
		k.cone(r, 0.05, 0.56, Vector3(0.0, h + 0.04, 0.0), "y", 8 if k.lod == 1 else 6)
		k.xf = keep
		return
	# LOD 0: 8조각 교차 2색 줄무늬 곡면 갓 (각 조각이 두께 있는 닫힌 볼록 쐐기!)
	var n_seg: int = 8
	var top_p := Vector3(0.0, h + 0.36, 0.0)
	var top_in := Vector3(0.0, h + 0.28, 0.0)
	for i: int in range(n_seg):
		var a0: float = TAU * float(i) / float(n_seg)
		var a1: float = TAU * float(i + 1) / float(n_seg)
		var m0 := Vector3(cos(a0) * r * 0.55, h + 0.16, sin(a0) * r * 0.55)
		var m1 := Vector3(cos(a1) * r * 0.55, h + 0.16, sin(a1) * r * 0.55)
		var e0 := Vector3(cos(a0) * r, h - 0.18, sin(a0) * r)
		var e1 := Vector3(cos(a1) * r, h - 0.18, sin(a1) * r)
		k.paint(col_a if (i % 2 == 0) else col_b, 0.44, 0.0, 0.06)
		# 상부 삼각 쐐기 + 하부 사각 쐐기 (닫힌 3D 조각)
		k.loft([
			[top_p, m0, m1],
			[top_in, m0 + Vector3(0.0, -0.06, 0.0), m1 + Vector3(0.0, -0.06, 0.0)],
		], true, true, true, 0.4)
		k.loft([
			[m0, e0, e1, m1],
			[m0 + Vector3(0.0, -0.06, 0.0), e0 + Vector3(0.0, -0.05, 0.0), e1 + Vector3(0.0, -0.05, 0.0), m1 + Vector3(0.0, -0.06, 0.0)],
		], true, true, true, 0.4)
	k.wood(WOOD_DARK)
	k.cyl(0.055, 0.14, Vector3(0.0, h + 0.40, 0.0), "y", 6)
	k.xf = keep


# ==============================================================================
# 16. breakwater_a — 테트라포드 방파제 (길이 16m × 폭 9.4m, 시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 길이 X (-8 ~ +8m), 외해 -Z, 내해 +Z
# ==============================================================================
static func _tetrapod(k: MeshKit, center: Vector3, rot: Vector3, scale_f: float = 1.0) -> void:
	# 정사면체 4방향으로 뻗는 실제 테트라포드(4발 콘크리트 소파블록)
	var dirs: Array = [
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.9428, -0.3333, 0.0),
		Vector3(-0.4714, -0.3333, 0.8165),
		Vector3(-0.4714, -0.3333, -0.8165),
	]
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.from_euler(rot), center)
	k.paint(CONCRETE_DRY, 0.88, 0.0, 0.52)
	var n: int = 7 if k.lod == 0 else 4
	for d: Vector3 in dirs:
		_taper_tube(k, [Vector3.ZERO, d * (1.28 * scale_f)], [0.46 * scale_f, 0.28 * scale_f], n, false, true)
	k.xf = keep


static func _breakwater_a(k: MeshKit) -> void:
	var L: float = 16.0
	var deck_y: float = 2.45

	# LOD 2 (<= 260 삼각형)
	if k.lod >= 2:
		k.paint(CONCRETE_WET, 0.90, 0.0, 0.62)
		k.box(Vector3(L, 5.2, 5.4), Vector3(0.0, -0.15, 1.2), 0.0)
		k.paint(CONCRETE_DRY, 0.86, 0.0, 0.45)
		k.box(Vector3(L, 1.65, 1.4), Vector3(0.0, deck_y + 0.82, -0.8), 0.0)
		# 외해 사석/테트라포드 경사 덩어리 (X축 길이 16m 정렬)
		var kb2: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		k.paint(ROCK_LIGHT, 0.94, 0.0, 0.55)
		k.extrude([Vector2(-4.6, -2.6), Vector2(-1.4, -2.6), Vector2(-1.4, 2.1), Vector2(-3.2, 1.4)], -L * 0.5, L * 0.5, 0.4)
		k.xf = kb2
		# 끝단 소형 표지등
		k.paint(RED_BUOY, 0.38, 0.06, 0.20)
		k.cyl(0.45, 2.2, Vector3(6.8, deck_y + 2.75, -0.8), "y", 5)
		k.glow(Color("#ff2418"), 0.90, false)
		k.box(Vector3(0.35, 0.35, 0.35), Vector3(6.8, deck_y + 4.0, -0.8), 0.0)
		return

	# 1) 수중 사석 기초 + 콘크리트 케이슨 벽체 + 외해(-Z) 곡선 파도막이 흉벽(parapet)
	k.paint(CONCRETE_WET, 0.90, 0.0, 0.68)
	k.box(Vector3(L, 3.2, 5.8), Vector3(0.0, -1.4, 1.3), 0.0)
	k.paint(CONCRETE_DRY, 0.86, 0.0, 0.44)
	k.box(Vector3(L, 2.25, 5.2), Vector3(0.0, 1.32, 1.3), 0.0)
	# 내해(+Z) 콘크리트 안벽 턱 + 황색 안전 띠
	k.paint(YELLOW_SAFETY, 0.46, 0.0, 0.32)
	k.box(Vector3(L, 0.14, 0.35), Vector3(0.0, deck_y + 0.04, 3.72), 0.0)
	# 외해(-Z) 곡선형 파도막이 흉벽(Wave Wall) — 파도를 바깥으로 되돌리는 방파제 특유의 단면!
	var keep_bw: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	k.paint(CONCRETE_DRY.lightened(0.04), 0.85, 0.0, 0.42)
	k.extrude([
		Vector2(-1.45, deck_y - 0.1), Vector2(-0.15, deck_y - 0.1),
		Vector2(-0.15, deck_y + 1.65), Vector2(-1.25, deck_y + 1.65),
		Vector2(-1.55, deck_y + 1.48), Vector2(-1.18, deck_y + 0.85),
	], -L * 0.5, L * 0.5, 0.45)
	k.xf = keep_bw

	# 2) 외해(-Z) 거친 자연 사석(armor rock) 마운드 + 4발 콘크리트 테트라포드 소파블록!
	var rock_xs: Array = [-6.0, -3.0, 0.0, 3.0, 6.0] if k.lod == 0 else [-4.8, 0.0, 4.8]
	for ri: int in range(rock_xs.size()):
		var rx: float = float(rock_xs[ri])
		_rock_mound(k, Vector3(rx, -1.8, -2.5), Vector3(2.4, 3.1, 2.5), 610 + ri * 23, ROCK_DARK if ri % 2 == 0 else ROCK_LIGHT, 0.94, true, 8, 4)

	# 4발 테트라포드 12개 (LOD 0) / 5개 (LOD 1) — 외해 사면에 불규칙하게 맞물려 쌓인 실제 방파제 모습!
	var pods: Array = [
		[Vector3(-6.8, 0.85, -2.2), Vector3(0.3, 0.5, -0.2), 0.95],
		[Vector3(-4.6, 0.35, -3.4), Vector3(-0.4, 1.2, 0.3), 1.02],
		[Vector3(-3.1, 1.35, -2.1), Vector3(0.5, 2.1, -0.3), 0.92],
		[Vector3(-1.4, 0.25, -3.5), Vector3(0.2, 0.9, 0.4), 1.00],
		[Vector3(0.2,  1.25, -2.2), Vector3(-0.3, 1.8, -0.4), 0.96],
		[Vector3(1.8,  0.40, -3.3), Vector3(0.4, 2.6, 0.2), 1.04],
		[Vector3(3.3,  1.30, -2.1), Vector3(-0.2, 0.4, 0.3), 0.94],
		[Vector3(4.9,  0.30, -3.4), Vector3(0.3, 1.5, -0.2), 1.00],
		[Vector3(6.6,  1.10, -2.2), Vector3(-0.4, 2.4, 0.2), 0.96],
		[Vector3(-5.6, 1.45, -2.0), Vector3(0.6, 1.1, 0.4), 0.88],
		[Vector3(-0.6, 1.65, -1.9), Vector3(-0.5, 0.3, -0.3), 0.88],
		[Vector3(4.2,  1.58, -1.9), Vector3(0.2, 2.9, 0.5), 0.88],
	]
	for pi: int in range(pods.size()):
		if k.lod == 1 and (pi % 4 != 0):
			continue
		_tetrapod(k, pods[pi][0], pods[pi][1], float(pods[pi][2]))

	# 3) 내해 보행로 볼라드 3개, 흉벽 끝단 소형 항로 표지등(붉은 등대 기둥 + 야간 발광), 안전 난간
	if k.lod == 0:
		for bx: float in [-5.2, 0.0, 5.2]:
			_bollard(k, Vector3(bx, deck_y, 3.05), 1.10)
			# 내해 수선 고무 방현재
			k.rubber()
			k.cyl(0.32, 1.35, Vector3(bx, 0.85, 4.02), "y", 7)
		_railing(k, [Vector3(-7.6, deck_y + 1.65, -0.75), Vector3(5.6, deck_y + 1.65, -0.75)], 0.95, 2.8, HULL_WHITE)
	# 끝단 소형 적색 방파제 표지등 (X = +6.8)
	var lx: float = 6.8
	var ly: float = deck_y + 1.65
	k.paint(RED_BUOY, 0.38, 0.06, 0.22)
	k.cone(0.55, 0.42, 2.35, Vector3(lx, ly + 1.18, -0.75), "y", 10 if k.lod == 0 else 6)
	k.paint(HULL_WHITE, 0.36, 0.04, 0.14)
	k.cyl(0.58, 0.14, Vector3(lx, ly + 2.35, -0.75), "y", 10 if k.lod == 0 else 6)
	k.glow(Color("#ff2418"), 0.92, false)
	k.cyl(0.24, 0.42, Vector3(lx, ly + 2.65, -0.75), "y", 8 if k.lod == 0 else 5)
	k.paint(RED_BUOY, 0.38, 0.06, 0.18)
	k.cone(0.32, 0.04, 0.24, Vector3(lx, ly + 2.98, -0.75), "y", 8 if k.lod == 0 else 5)


# ==============================================================================
# 17. lighthouse_b — 바위섬 등대 (16×16m 안, 높이 ~25m, 시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데
# ==============================================================================
static func _lighthouse_b(k: MeshKit) -> void:
	# LOD 2 (<= 320 삼각형)
	if k.lod >= 2:
		_rock_mound(k, Vector3(0.0, -2.2, 0.0), Vector3(7.6, 5.4, 7.4), 701, ROCK_DARK, 0.94, true, 7, 3)
		k.paint(HULL_WHITE, 0.42, 0.04, 0.22)
		k.cone(2.55, 1.55, 16.5, Vector3(-0.6, 11.2, -0.4), "y", 7)
		k.paint(RED_BUOY, 0.40, 0.04, 0.20)
		k.cone(2.22, 1.98, 4.2, Vector3(-0.6, 9.6, -0.4), "y", 7)
		k.cone(1.88, 1.66, 3.8, Vector3(-0.6, 16.2, -0.4), "y", 7)
		k.glow(Color("#fff2b8"), 1.0, false)
		k.cyl(1.35, 2.4, Vector3(-0.6, 20.8, -0.4), "y", 6)
		k.paint(Color("#8c2d24"), 0.42, 0.15, 0.22)
		k.cone(1.75, 0.15, 2.1, Vector3(-0.6, 23.0, -0.4), "y", 6)
		# 등대지기 집 단순 실루엣
		k.paint(HULL_CREAM, 0.78, 0.0, 0.32)
		k.box(Vector3(4.6, 2.8, 3.8), Vector3(2.8, 4.4, 1.8), 0.0)
		k.paint(Color("#7c3328"), 0.75, 0.0, 0.35)
		k.box(Vector3(4.9, 1.1, 4.1), Vector3(2.8, 6.2, 1.8), 0.0)
		return

	# 1) 다층 해안 바위섬 암반 (16x16m 터 안, 수중 Y=-2.8m에서 솟은 거친 암초 + 작은 돌 선착장)
	var rocks: Array = [
		[Vector3(0.0, -2.5, 0.0),   Vector3(6.6, 5.8, 6.5),  701, ROCK_DARK],
		[Vector3(-2.9, -1.8, -2.4), Vector3(3.8, 4.4, 3.6),  702, ROCK_LIGHT],
		[Vector3(3.1, -1.6, 2.0),   Vector3(4.0, 4.8, 3.9),  703, ROCK_LIGHT],
		[Vector3(-2.4, -1.4, 3.1),  Vector3(3.5, 3.8, 3.4),  704, ROCK_DARK],
		[Vector3(2.5, -1.8, -2.9),  Vector3(3.4, 3.6, 3.2),  705, ROCK_DARK],
	]
	for ri: int in range(rocks.size()):
		if k.lod == 1 and ri >= 3:
			continue
		_rock_mound(k, rocks[ri][0], rocks[ri][1], int(rocks[ri][2]), rocks[ri][3], 0.94, true, 12 if k.lod == 0 else 6, 5 if k.lod == 0 else 3)

	# 등대 터 평탄 석축 기단(Y = 2.8 ~ 3.4m) + 작은 돌 선착장 & 계단
	var plat_y: float = 3.25
	k.paint(CONCRETE_WET, 0.90, 0.0, 0.55)
	k.cyl(5.2, 1.6, Vector3(0.4, plat_y - 0.8, 0.4), "y", 14 if k.lod == 0 else 7)
	# 바위섬 앞(-Z) 소형 돌 접안 부두와 계단
	k.paint(CONCRETE_DRY, 0.88, 0.0, 0.52)
	k.box(Vector3(2.4, 2.2, 3.6), Vector3(0.8, 0.1, -5.8), 0.0)
	if k.lod == 0:
		for st: int in range(7):
			var tf: float = float(st) / 6.0
			k.box(Vector3(1.6, 0.34, 0.58), Vector3(0.8, lerpf(1.15, plat_y - 0.05, tf), lerpf(-5.0, -2.6, tf)), 0.0)
		_bollard(k, Vector3(1.6, 1.20, -6.8), 0.75)

	# 2) 흰·빨강 가로 줄무늬 원추형 등대 탑 (중심 X=-0.8, Z=-0.5, 높이 Y=3.25 ~ 19.8m)
	var tx: float = -0.8
	var tz: float = -0.5
	var n_t: int = 18 if k.lod == 0 else 9
	# 육중한 8각/원형 석조 받침대
	k.paint(CONCRETE_WET.darkened(0.08), 0.88, 0.0, 0.50)
	k.cone(2.95, 2.65, 1.6, Vector3(tx, plat_y + 0.8, tz), "y", n_t)
	# 흰·빨강 5단 교차 테이퍼 등대 탑신 (rough 0.42 -> 벽돌 오인 방지, 깔끔한 회벽/도장)
	var bands: Array = [
		[0.0,  3.1, 2.60, 2.38, HULL_WHITE],
		[3.1,  6.2, 2.38, 2.16, RED_BUOY],
		[6.2,  9.5, 2.16, 1.94, HULL_WHITE],
		[9.5, 12.6, 1.94, 1.72, RED_BUOY],
		[12.6, 15.6, 1.72, 1.52, HULL_WHITE],
	]
	var t_y0: float = plat_y + 1.55
	for bd: Array in bands:
		var y0: float = t_y0 + float(bd[0])
		var y1: float = t_y0 + float(bd[1])
		k.paint(bd[4], 0.42, 0.04, 0.22)
		k.cone(float(bd[2]), float(bd[3]), y1 - y0, Vector3(tx, (y0 + y1) * 0.5, tz), "y", n_t)

	# 탑신 입체 창문 3단 (앞·옆) + 현관 아치문 (LOD 0)
	if k.lod == 0:
		for wi: int in range(3):
			var wy: float = t_y0 + 3.8 + float(wi) * 4.2
			var wr: float = lerpf(2.35, 1.75, float(wi) / 2.0)
			var ang_w: float = float(wi) * 1.15 - 0.4
			var wk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang_w), Vector3(tx, wy, tz))
			k.paint(Color("#2a3036"), 0.42, 0.35, 0.20)
			k.box(Vector3(0.76, 1.15, 0.28), Vector3(0.0, 0.0, -wr - 0.02), 0.0)
			k.lit_glass()
			k.box(Vector3(0.56, 0.92, 0.16), Vector3(0.0, 0.0, -wr - 0.08), 0.0)
			k.xf = wk
		# 등대 입구 현관 돌출 포치
		k.paint(HULL_WHITE, 0.44, 0.04, 0.25)
		k.box(Vector3(1.5, 2.3, 1.1), Vector3(tx, plat_y + 1.15, tz - 2.65), 0.0)
		k.wood(WOOD_DARK)
		k.box(Vector3(0.92, 1.85, 0.12), Vector3(tx, plat_y + 0.95, tz - 3.22), 0.0)

	# 3) 상부 돌출 원형 전망 발코니(Gallery) + 철제 난간 + 12각 유리 랜턴실 + 프레넬 렌즈 발광 + 구리 돔!
	var gal_y: float = t_y0 + 15.6
	k.paint(CONCRETE_DRY, 0.85, 0.0, 0.38)
	k.cone(1.55, 2.35, 0.65, Vector3(tx, gal_y + 0.32, tz), "y", n_t)
	k.cyl(2.42, 0.24, Vector3(tx, gal_y + 0.76, tz), "y", n_t)
	# 원형 발코니 안전 난간 (LOD 0)
	if k.lod == 0:
		var gal_pts: Array = []
		for gi: int in range(17):
			var ga: float = TAU * float(gi) / 16.0
			gal_pts.append(Vector3(tx + cos(ga) * 2.28, gal_y + 0.88, tz + sin(ga) * 2.28))
		_railing(k, gal_pts, 1.05, 0.95, Color("#242a30"))
	# 랜턴실 하부 기단 + 유리창 + 내부 강력 발광 프레넬 렌즈 + 세로 창살
	var lan_y: float = gal_y + 0.88
	k.paint(RED_BUOY, 0.38, 0.06, 0.18)
	k.cyl(1.48, 0.85, Vector3(tx, lan_y + 0.42, tz), "y", 12 if k.lod == 0 else 7)
	# 내부 황백색 프레넬 렌즈(낮에도 빛나고 밤에 등대 본연의 강렬한 광원!)
	k.glow(Color("#fff2b8"), 1.0, false)
	k.cyl(1.08, 1.85, Vector3(tx, lan_y + 1.78, tz), "y", 12 if k.lod == 0 else 6)
	# 바깥쪽 어두운 금속 프레임 기둥(12개) + 지붕 링
	if k.lod == 0:
		k.iron()
		for li: int in range(12):
			var la: float = TAU * float(li) / 12.0
			k.cyl(0.05, 2.05, Vector3(tx + cos(la) * 1.42, lan_y + 1.82, tz + sin(la) * 1.42), "y", 4)
		k.cyl(1.52, 0.14, Vector3(tx, lan_y + 2.86, tz), "y", 12)
	# 붉은 구리 돔 지붕 + 통풍구 볼 + 피뢰침
	k.paint(Color("#8c2d24"), 0.36, 0.25, 0.22)
	k.lathe([
		[0.0, 1.62], [0.45, 1.48], [1.15, 1.05], [1.75, 0.42], [2.05, 0.10],
	], Vector3(tx, lan_y + 2.90, tz), "y", 14 if k.lod == 0 else 7, 0.85)
	k.brass()
	k.ball(0.28, Vector3(tx, lan_y + 5.15, tz), 8 if k.lod == 0 else 5)
	k.cyl(0.045, 1.35, Vector3(tx, lan_y + 5.95, tz), "y", 5)

	# 4) 바위섬 위 등대지기 돌집 (박공지붕 + 굴뚝 + 따뜻한 야간 창문)
	var hx: float = 2.65
	var hz: float = 1.85
	var hw: float = 4.6
	var hd: float = 3.8
	var hh: float = 2.85
	k.paint(HULL_CREAM, 0.78, 0.0, 0.34)
	k.box(Vector3(hw, hh, hd), Vector3(hx, plat_y + hh * 0.5, hz), 0.0)
	# 박공지붕 (붉은 기와/슬레이트)
	var rk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx, plat_y + hh, hz))
	k.paint(Color("#7c3328"), 0.44, 0.04, 0.32)
	k.extrude([Vector2(-hd * 0.56, 0.0), Vector2(hd * 0.56, 0.0), Vector2(0.0, 1.65)], -hw * 0.55, hw * 0.55, 0.35)
	k.xf = rk
	# 굴뚝
	k.paint(Color("#6b4c3e"), 0.86, 0.0, 0.48)
	k.box(Vector3(0.68, 2.2, 0.68), Vector3(hx + 1.5, plat_y + hh + 1.25, hz + 0.6), 0.0)
	# 등대지기 집 창문 & 문
	var hk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(hx, 0.0, hz))
	_window_row_z(k, -1.0, -hd * 0.5, plat_y + 1.55, -1.25, 1.25, 2, 0.82, 0.92, true, Color("#4a3a2e"))
	_window_row_x(k, 1.0, hw * 0.5, plat_y + 1.55, -0.75, 0.75, 2, 0.78, 0.92, true, Color("#4a3a2e"))
	_window_row_z(k, 1.0, hd * 0.5, plat_y + 1.55, -1.0, 1.0, 2, 0.78, 0.92, true, Color("#4a3a2e"))
	k.xf = hk


# ==============================================================================
# 18. oilrig_a — 해상 시추대 (높이 45m, 풋프린트 ~22×20m, 시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 수중 -7.0m까지 다리 연장
# ==============================================================================
static func _oilrig_a(k: MeshKit) -> void:
	var deck_y: float = 12.6
	var leg_x: float = 8.4
	var leg_z: float = 7.4

	# LOD 2 (<= 420 삼각형)
	if k.lod >= 2:
		k.paint(YELLOW_SAFETY, 0.42, 0.08, 0.35)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.cyl(1.35, 19.8, Vector3(sx * leg_x, 2.8, sz * leg_z), "y", 5)
		k.paint(Color("#4c555e"), 0.46, 0.08, 0.38)
		k.box(Vector3(21.5, 4.4, 19.5), Vector3(0.0, deck_y + 2.2, 0.0), 0.0)
		k.paint(HULL_WHITE, 0.40, 0.04, 0.22)
		k.box(Vector3(8.5, 6.2, 13.0), Vector3(-6.0, deck_y + 7.5, 0.0), 0.0)
		k.lit_glass()
		k.box(Vector3(8.7, 3.8, 10.0), Vector3(-6.0, deck_y + 7.8, 0.0), 0.0)
		# 시추 데릭 단순 피라미드
		k.paint(Color("#a83424"), 0.42, 0.08, 0.32)
		k.cone(3.6, 1.1, 26.5, Vector3(2.2, deck_y + 17.6, 0.0), "y", 4)
		# 헬기장 & 플레어 붐
		k.paint(Color("#366248"), 0.46, 0.04, 0.24)
		k.cyl(5.2, 0.5, Vector3(-11.8, deck_y + 11.2, -5.5), "y", 6)
		k.iron()
		_pipe(k, [Vector3(9.5, deck_y + 4.4, 4.5), Vector3(21.0, deck_y + 17.5, 8.5)], 0.45, 4)
		k.glow(Color("#ff8a20"), 1.0, false)
		k.ball(1.1, Vector3(21.5, deck_y + 18.5, 8.7), 5)
		return

	# 1) 4개의 거대한 황색 강철/콘크리트 자켓 다리 + 수면/수중 X자 튜브 브레이싱
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			# 수중 콘크리트 기초 다리(Y = -7.0 ~ +2.0) + 해상 노란 스플래시존 강관(Y = +2.0 ~ +12.6)
			k.paint(CONCRETE_WET, 0.88, 0.0, 0.65)
			k.cyl(1.45, 9.2, Vector3(sx * leg_x, -2.4, sz * leg_z), "y", 10 if k.lod == 0 else 6)
			k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.36)
			k.cyl(1.38, 10.8, Vector3(sx * leg_x, 7.2, sz * leg_z), "y", 10 if k.lod == 0 else 6)
			if k.lod == 0:
				k.paint(HULL_DARK, 0.44, 0.08, 0.45)
				k.cyl(1.52, 0.65, Vector3(sx * leg_x, 1.8, sz * leg_z), "y", 10)
	# 자켓 수평·대각 브레이싱 튜브 (4면)
	k.paint(YELLOW_SAFETY.darkened(0.08), 0.42, 0.08, 0.38)
	var b_ys: Array = [2.2, 7.4, 12.2]
	for yi: int in range(b_ys.size()):
		var by: float = float(b_ys[yi])
		_pipe(k, [Vector3(-leg_x, by, -leg_z), Vector3(leg_x, by, -leg_z)], 0.42, 6 if k.lod == 0 else 4)
		_pipe(k, [Vector3(-leg_x, by, leg_z), Vector3(leg_x, by, leg_z)], 0.42, 6 if k.lod == 0 else 4)
		_pipe(k, [Vector3(-leg_x, by, -leg_z), Vector3(-leg_x, by, leg_z)], 0.42, 6 if k.lod == 0 else 4)
		_pipe(k, [Vector3(leg_x, by, -leg_z), Vector3(leg_x, by, leg_z)], 0.42, 6 if k.lod == 0 else 4)
		if yi < 2 and k.lod == 0:
			var ny: float = float(b_ys[yi + 1])
			for sz: float in [-leg_z, leg_z]:
				_pipe(k, [Vector3(-leg_x, by, sz), Vector3(leg_x, ny, sz)], 0.32, 5)
				_pipe(k, [Vector3(leg_x, by, sz), Vector3(-leg_x, ny, sz)], 0.32, 5)
			for sx: float in [-leg_x, leg_x]:
				_pipe(k, [Vector3(sx, by, -leg_z), Vector3(sx, ny, leg_z)], 0.32, 5)
				_pipe(k, [Vector3(sx, by, leg_z), Vector3(sx, ny, -leg_z)], 0.32, 5)
	# 중앙 시추 라이저 파이프 다발 (해저 -7m -> 플랫폼 중앙)
	k.iron()
	k.cyl(0.65, 20.0, Vector3(2.2, 3.0, 0.0), "y", 8 if k.lod == 0 else 5)
	if k.lod == 0:
		for rz: float in [-1.2, 1.2]:
			k.cyl(0.32, 20.0, Vector3(2.2, 3.0, rz), "y", 6)

	# 2) 2층 주 작업 플랫폼 (철골 트러스 + 하부 설비실 + 상부 메인 데크)
	var top_y: float = deck_y + 4.4
	k.paint(Color("#444d56"), 0.46, 0.08, 0.38)
	k.box(Vector3(21.6, 0.65, 19.6), Vector3(0.0, deck_y + 0.32, 0.0), 0.0)
	k.box(Vector3(22.2, 0.65, 20.2), Vector3(0.0, top_y - 0.32, 0.0), 0.0)
	# 하부 설비 모듈 덩어리
	k.paint(Color("#545e68"), 0.46, 0.08, 0.36)
	k.box(Vector3(18.8, 3.2, 16.4), Vector3(0.0, deck_y + 2.2, 0.0), 0.0)
	# 외곽 안전 난간 (LOD 0)
	if k.lod == 0:
		_rect_railing(k, 0.0, top_y, 0.0, 21.8, 19.8, 1.15, 2.8, YELLOW_SAFETY)
		# 하부 외곽 수직 철골 기둥 14개
		k.paint(YELLOW_SAFETY, 0.42, 0.08, 0.34)
		for sx: float in [-10.4, -5.2, 0.0, 5.2, 10.4]:
			for sz: float in [-9.4, 9.4]:
				k.box(Vector3(0.45, 3.8, 0.45), Vector3(sx, deck_y + 2.2, sz), 0.0)

	# 3) 좌측 다층 거주·제어동 (3층, 흰색 + 회사색 띠 + 따뜻한 야간 창문 행렬)
	var qx: float = -6.2
	var qy: float = top_y
	k.paint(HULL_WHITE, 0.38, 0.04, 0.22)
	k.box(Vector3(7.6, 7.2, 13.6), Vector3(qx, qy + 3.6, 0.6), 0.0)
	k.livery(1, 0.36, 0.06, 0.22)
	k.box(Vector3(7.75, 0.72, 13.75), Vector3(qx, qy + 6.65, 0.6), 0.0)
	var qk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(qx, 0.0, 0.6))
	for fl: int in range(3):
		var fy: float = qy + 1.3 + float(fl) * 2.25
		_window_row_x(k, -1.0, 3.80, fy, -5.2, 5.2, 6 if k.lod == 0 else 3, 1.05, 0.92, true)
		_window_row_z(k, -1.0, -6.80, fy, -2.5, 2.5, 4 if k.lod == 0 else 2, 0.92, 0.92, true)
		_window_row_z(k, 1.0, 6.80, fy, -2.5, 2.5, 4 if k.lod == 0 else 2, 0.92, 0.92, true)
	k.xf = qk

	# 4) 핵심 실루엣 1: 중앙 높은 4각 격자 시추 데릭 (Y = 17.0 ~ 44.6m -> 총 높이 ~45m!)
	var dx: float = 2.4
	var dz: float = -0.2
	var d_y0: float = top_y
	var d_y1: float = 43.8
	var w0: float = 3.6
	var w1: float = 1.05
	# 시추 하부 작업실(드립플로어)
	k.paint(Color("#3a424a"), 0.44, 0.08, 0.36)
	k.box(Vector3(8.2, 3.2, 8.2), Vector3(dx, d_y0 + 1.6, dz), 0.0)
	# 4개 경사 데릭 주 기둥 + 6단 수평/X자 격자 (붉은 산업 도장)
	k.paint(Color("#a83424"), 0.40, 0.08, 0.30)
	var tiers: int = 6 if k.lod == 0 else 3
	for ci: int in range(4):
		var sx: float = 1.0 if (ci == 0 or ci == 3) else -1.0
		var sz: float = 1.0 if (ci == 0 or ci == 1) else -1.0
		_pipe(k, [
			Vector3(dx + sx * w0, d_y0 + 3.0, dz + sz * w0),
			Vector3(dx + sx * w1, d_y1, dz + sz * w1),
		], 0.24, 6 if k.lod == 0 else 4)
	for ti: int in range(tiers):
		var f0: float = float(ti) / float(tiers)
		var f1: float = float(ti + 1) / float(tiers)
		var ya: float = lerpf(d_y0 + 3.0, d_y1, f0)
		var yb: float = lerpf(d_y0 + 3.0, d_y1, f1)
		var wa: float = lerpf(w0, w1, f0)
		var wb: float = lerpf(w0, w1, f1)
		var ca: Array = [
			Vector3(dx - wa, ya, dz - wa), Vector3(dx + wa, ya, dz - wa),
			Vector3(dx + wa, ya, dz + wa), Vector3(dx - wa, ya, dz + wa),
		]
		var cb: Array = [
			Vector3(dx - wb, yb, dz - wb), Vector3(dx + wb, yb, dz - wb),
			Vector3(dx + wb, yb, dz + wb), Vector3(dx - wb, yb, dz + wb),
		]
		for si: int in range(4):
			var sn: int = (si + 1) % 4
			_pipe(k, [cb[si], cb[sn]], 0.14, 4)
			_pipe(k, [ca[si], cb[sn]], 0.10, 4)
			if k.lod == 0:
				_pipe(k, [ca[sn], cb[si]], 0.10, 4)
	# 데릭 꼭대기 크라운 블록 + 항공장애 적색 경고등 (높이 ~45.0m!)
	k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.26)
	k.box(Vector3(2.8, 1.1, 2.8), Vector3(dx, d_y1 + 0.55, dz), 0.0)
	k.glow(Color("#ff2418"), 0.95, false)
	k.ball(0.38, Vector3(dx, d_y1 + 1.45, dz), 6)

	# 5) 핵심 실루엣 2: 돌출 팔각형 헬기 착륙장 (Helipad — 거주동 상부 바깥쪽, 노란 원 & H 도형 + 녹색 유도등)
	var hx: float = -10.8
	var hy: float = qy + 8.6
	var hz: float = -4.2
	# 지지 트러스 스트럿 4개
	k.paint(YELLOW_SAFETY, 0.42, 0.08, 0.30)
	for sz: float in [-2.6, 2.6]:
		_pipe(k, [Vector3(-9.8, top_y + 0.5, hz + sz), Vector3(hx - 2.6, hy - 0.3, hz + sz)], 0.28, 5 if k.lod == 0 else 4)
		_pipe(k, [Vector3(-6.2, qy + 7.1, hz + sz), Vector3(hx + 2.2, hy - 0.3, hz + sz)], 0.28, 5 if k.lod == 0 else 4)
	# 팔각형 녹색 착륙판 + 노란 안전 테두리 + H 마크 도형
	k.paint(Color("#2c5840"), 0.46, 0.04, 0.24)
	k.cyl(5.2, 0.45, Vector3(hx, hy, hz), "y", 8)
	k.paint(YELLOW_SAFETY, 0.40, 0.0, 0.14)
	k.cyl(3.8, 0.06, Vector3(hx, hy + 0.24, hz), "y", 16 if k.lod == 0 else 8)
	k.paint(Color("#2c5840"), 0.46, 0.04, 0.24)
	k.cyl(3.3, 0.08, Vector3(hx, hy + 0.25, hz), "y", 16 if k.lod == 0 else 8)
	# 노란 H 도형 (세 막대)
	k.paint(YELLOW_SAFETY, 0.38, 0.0, 0.12)
	k.box(Vector3(0.45, 0.09, 3.2), Vector3(hx - 1.05, hy + 0.27, hz), 0.0)
	k.box(Vector3(0.45, 0.09, 3.2), Vector3(hx + 1.05, hy + 0.27, hz), 0.0)
	k.box(Vector3(2.1, 0.09, 0.45), Vector3(hx, hy + 0.27, hz), 0.0)
	# 외곽 녹색 야간 헬기장 유도등 8개
	if k.lod == 0:
		k.glow(Color("#24f06c"), 0.85, true)
		for hi: int in range(8):
			var ha: float = TAU * float(hi) / 8.0 + PI * 0.125
			k.ball(0.18, Vector3(hx + cos(ha) * 4.85, hy + 0.36, hz + sin(ha) * 4.85), 5)

	# 6) 핵심 실루엣 3: 경사 플레어 붐 (Flare Boom — 끝단에서 타오르는 주황 가스 불꽃!)
	var fb_root := Vector3(9.6, top_y + 0.6, 5.2)
	var fb_tip := Vector3(20.5, top_y + 13.8, 9.2)
	k.iron()
	_pipe(k, [fb_root + Vector3(0.0, 0.0, -0.7), fb_tip], 0.22, 5 if k.lod == 0 else 4)
	_pipe(k, [fb_root + Vector3(0.0, 0.0, 0.7), fb_tip], 0.22, 5 if k.lod == 0 else 4)
	_pipe(k, [fb_root + Vector3(0.0, 1.4, 0.0), fb_tip], 0.18, 5 if k.lod == 0 else 4)
	k.cyl(0.28, 2.2, fb_tip + Vector3(0.0, 1.1, 0.0), "y", 6)
	# 타오르는 플레어 불꽃 (안쪽 밝은 노랑 + 바깥 주황 3D 불꽃)
	k.glow(Color("#ff7c1a"), 1.0, false)
	k.cone(0.75, 0.08, 2.8, fb_tip + Vector3(0.35, 3.3, 0.15), "y", 8 if k.lod == 0 else 5)
	k.glow(Color("#ffe268"), 1.0, false)
	k.ball(0.55, fb_tip + Vector3(0.12, 2.35, 0.06), 7 if k.lod == 0 else 5)

	# 7) 갑판 페데스탈 크레인 1기 + 저장 탱크 3기 + 야간 작업 투광등
	var cx: float = 8.4
	var cz: float = -7.0
	k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.28)
	k.cyl(0.95, 3.2, Vector3(cx, top_y + 1.6, cz), "y", 8 if k.lod == 0 else 5)
	k.box(Vector3(2.4, 2.2, 2.6), Vector3(cx, top_y + 4.1, cz), 0.0)
	_pipe(k, [Vector3(cx, top_y + 4.2, cz - 1.0), Vector3(cx + 4.5, top_y + 13.5, cz - 10.5)], 0.34, 5 if k.lod == 0 else 4)
	if k.lod == 0:
		# 저장 탱크 3기 + 야간 작업등 4개
		k.paint(HULL_WHITE, 0.38, 0.06, 0.22)
		for ti: int in range(3):
			k.cyl(1.15, 4.4, Vector3(7.6, top_y + 2.2, -1.5 + float(ti) * 2.7), "y", 8)
		k.glow(Color("#ffe6a8"), 0.85, true)
		for lx: float in [-8.5, 8.5]:
			for lz: float in [-8.5, 8.5]:
				k.ball(0.32, Vector3(lx, top_y + 3.2, lz), 5)


# ==============================================================================
# 19. offshore_wind_a — 해상 풍력 발전기 기둥·나셀만 (날개는 offshore_rotor_a, 시설 예산 1,000~9,000)
#     원점: 물 높이(Y = 0) 가운데, 허브 축 위치 = SPIN["offshore_wind_a"]["at"] = (0, 64.0, -4.35)
# ==============================================================================
static func _offshore_wind_a(k: MeshKit) -> void:
	var hub_y: float = 64.0

	# LOD 2 (<= 220 삼각형)
	if k.lod >= 2:
		k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.32)
		k.cyl(2.85, 18.0, Vector3(0.0, 4.0, 0.0), "y", 6)
		k.paint(HULL_WHITE, 0.28, 0.06, 0.10)
		k.cone(2.65, 1.45, 50.0, Vector3(0.0, 38.0, 0.0), "y", 6)
		k.box(Vector3(4.2, 4.2, 9.6), Vector3(0.0, hub_y, 0.6), 0.0)
		k.glow(Color("#ff2418"), 0.90, false)
		k.box(Vector3(0.55, 0.55, 0.55), Vector3(0.0, hub_y + 2.8, 3.8), 0.0)
		return

	var seg_t: int = 20 if k.lod == 0 else 10
	# 1) 수중 모노파일 강관 (Y = -6.0 ~ 0.0) + 해상 노란색 트랜지션 피스 (Y = 0.0 ~ 13.0)
	k.paint(Color("#484f56"), 0.50, 0.12, 0.62)
	k.cyl(2.95, 6.2, Vector3(0.0, -3.1, 0.0), "y", seg_t)
	k.paint(YELLOW_SAFETY, 0.38, 0.08, 0.30)
	k.cyl(2.85, 13.0, Vector3(0.0, 6.5, 0.0), "y", seg_t)
	# 원형 작업 플랫폼(Y = 12.2m) + 선박 접안 보트 랜딩 범퍼 튜브 2줄 + 사다리 + 안전 난간 + 황색 경고등
	k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.26)
	k.cyl(4.25, 0.36, Vector3(0.0, 12.2, 0.0), "y", seg_t)
	if k.lod == 0:
		# 원형 플랫폼 외곽 노란 안전 난간
		var p_pts: Array = []
		for pi: int in range(19):
			var pa: float = TAU * float(pi) / 18.0
			p_pts.append(Vector3(cos(pa) * 4.10, 12.38, sin(pa) * 4.10))
		_railing(k, p_pts, 1.15, 1.45, YELLOW_SAFETY)
		# 전면(-Z) 선박 접안용 보트 랜딩 범퍼 기둥 2개 + 접근 사다리
		k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.32)
		for sx: float in [-1.15, 1.15]:
			_pipe(k, [
				Vector3(sx, -1.5, -3.65), Vector3(sx, 12.1, -3.65),
			], 0.22, 6)
			for by: float in [0.5, 5.5, 10.5]:
				_pipe(k, [Vector3(sx, by, -2.75), Vector3(sx, by, -3.65)], 0.18, 5)
		# 사다리 발판
		k.iron()
		for sx: float in [-0.32, 0.32]:
			_pipe(k, [Vector3(sx, 0.2, -3.45), Vector3(sx, 12.8, -3.45)], 0.04, 4)
		for ri: int in range(14):
			var ry: float = lerpf(0.8, 12.0, float(ri) / 13.0)
			_pipe(k, [Vector3(-0.32, ry, -3.45), Vector3(0.32, ry, -3.45)], 0.025, 4)
		# 소형 작업용 다빗 크레인 + 출입문 + 해상 황색 경고등 2개
		k.paint(HULL_WHITE, 0.36, 0.06, 0.18)
		k.box(Vector3(0.95, 2.0, 0.18), Vector3(0.0, 13.4, -2.72), 0.0)
		k.paint(YELLOW_SAFETY, 0.40, 0.08, 0.24)
		_pipe(k, [Vector3(3.3, 12.3, -1.2), Vector3(3.3, 15.8, -1.2), Vector3(4.8, 16.5, -2.4)], 0.14, 5)
		k.glow(Color("#ffbe24"), 0.85, false)
		for sx: float in [-4.05, 4.05]:
			k.ball(0.24, Vector3(sx, 13.7, 0.0), 6)

	# 2) 순백색 테이퍼 강철 타워 (Y = 13.0 ~ 62.6m) + 4단 볼트 플랜지 이음 링
	k.paint(HULL_WHITE, 0.28, 0.06, 0.08)
	k.cone(2.68, 1.48, 49.6, Vector3(0.0, 37.8, 0.0), "y", seg_t)
	if k.lod == 0:
		k.paint(Color("#d4d8dc"), 0.34, 0.10, 0.12)
		for fi: int in range(4):
			var fy: float = lerpf(21.0, 53.0, float(fi) / 3.0)
			var fr: float = lerpf(2.68, 1.48, (fy - 13.0) / 49.6) + 0.06
			k.cyl(fr, 0.26, Vector3(0.0, fy, 0.0), "y", seg_t)

	# 3) 최상단 유선형 나셀 (중심 Y = 64.0m, 앞 -Z, 로터 결합 축 Z = -4.35m)
	k.paint(HULL_WHITE, 0.26, 0.06, 0.08)
	if k.lod == 1:
		k.box(Vector3(4.3, 4.2, 9.4), Vector3(0.0, hub_y, 0.8), 0.0)
		k.paint(Color("#d2d6dc"), 0.34, 0.12, 0.12)
		k.cyl(1.42, 1.0, Vector3(0.0, hub_y, -4.05), "z", 8)
		k.glow(Color("#ff2418"), 0.90, false)
		k.ball(0.32, Vector3(0.0, hub_y + 2.6, 3.8), 5)
	else:
		# 둥근 유선형 나셀 동체 (Y 중심 0 단면 + ends 세로 이동 hub_y로 정확히 배치)
		k.extrude(MeshKit.body_profile(4.5, -2.1, 2.1, 0.85, 0.65, 4), -3.8, 5.8, 0.5, [
			[-3.8, 0.84, 0.86, hub_y], [-2.0, 1.0, 1.0, hub_y],
			[4.5, 1.0, 1.0, hub_y], [5.8, 0.88, 0.90, hub_y],
		])
		# 전면 로터 결합부 주축 하우징 (Z = -4.35m에서 offshore_rotor_a와 완벽 결합!)
		k.paint(Color("#cfd4da"), 0.34, 0.45, 0.12)
		k.cyl(1.45, 1.15, Vector3(0.0, hub_y, -3.95), "z", 14)
		# 회사색 측면 악센트 띠
		k.livery(1, 0.28, 0.06, 0.08)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.10, 0.55, 7.6), Vector3(s * 2.26, hub_y, 1.2), 0.0)
		# 상부 냉각 라디에이터 + 뒤쪽 노란 헬기 호이스트 플랫폼 + 난간 + 항공장애 적색등 2개 + 풍향계
		k.paint(Color("#c4cad0"), 0.36, 0.30, 0.12)
		k.box(Vector3(3.4, 0.85, 2.8), Vector3(0.0, hub_y + 2.45, 1.0), 0.0)
		k.paint(YELLOW_SAFETY, 0.38, 0.06, 0.14)
		k.box(Vector3(3.8, 0.18, 2.6), Vector3(0.0, hub_y + 2.20, 4.1), 0.0)
		_rect_railing(k, 0.0, hub_y + 2.28, 4.1, 3.6, 2.4, 1.1, 1.8, YELLOW_SAFETY)
		k.bright_steel()
		for sx: float in [-1.4, 1.4]:
			k.cyl(0.06, 1.4, Vector3(sx, hub_y + 3.1, 5.1), "y", 5)
		k.glow(Color("#ff2418"), 0.95, false)
		for sx: float in [-1.4, 1.4]:
			k.ball(0.28, Vector3(sx, hub_y + 3.85, 5.1), 6)


# ==============================================================================
# 20. offshore_rotor_a — 해상 풍력 3날개 회전체 (원점 회전축 가운데, 축 Z, 반경 34m)
#     시설 예산 1,000~9,000, SPIN["offshore_wind_a"]["at"]에 정확히 결합
# ==============================================================================
static func _offshore_rotor_a(k: MeshKit) -> void:
	var blade_len: float = 34.0

	# LOD 2 (<= 160 삼각형)
	if k.lod >= 2:
		k.paint(HULL_WHITE, 0.26, 0.04, 0.06)
		k.cone(1.65, 0.25, 4.6, Vector3(0.0, 0.0, -1.6), "z", 6)
		for i: int in range(3):
			var ang: float = float(i) * (TAU / 3.0)
			var bk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3.ZERO)
			k.paint(HULL_WHITE, 0.26, 0.04, 0.06)
			k.box(Vector3(1.6, blade_len * 0.85, 0.42), Vector3(0.0, blade_len * 0.46, 0.0), 0.0)
			k.paint(RED_BUOY, 0.34, 0.04, 0.08)
			k.box(Vector3(0.9, blade_len * 0.14, 0.34), Vector3(0.0, blade_len * 0.93, 0.0), 0.0)
			k.xf = bk
		return

	# 1) 유선형 원추 허브 스피너(Nose Cone) + 회사색 링 띠
	var seg_h: int = 16 if k.lod == 0 else 8
	k.paint(HULL_WHITE, 0.24, 0.04, 0.06)
	k.lathe([
		[-3.95, 0.08], [-3.40, 0.82], [-2.20, 1.48],
		[-0.60, 1.85], [0.85, 1.82], [1.15, 1.55],
	], Vector3.ZERO, "z", seg_h, 0.85)
	if k.lod == 0:
		k.livery(1, 0.28, 0.06, 0.08)
		k.cyl(1.88, 0.45, Vector3(0.0, 0.0, 0.25), "z", seg_h)

	# 2) 120도 간격 3개의 대형 비틀린 에어포일 날개 (반경 34m, 끝단 붉은 항공경고 띠!)
	# 단면: 뿌리 원통 -> 최대 익현(r=7.8m, chord=3.25m) -> 날씬한 팁(r=34m)으로 트위스트+테이퍼
	var foil_pts: Array = [
		Vector2(0.0, -0.35), Vector2(0.11, -0.28), Vector2(0.16, -0.10),
		Vector2(0.15, 0.12), Vector2(0.10, 0.34), Vector2(0.05, 0.52),
		Vector2(0.02, 0.65), Vector2(-0.02, 0.65), Vector2(-0.05, 0.50),
		Vector2(-0.08, 0.28), Vector2(-0.10, 0.04), Vector2(-0.09, -0.18),
		Vector2(-0.06, -0.30),
	] if k.lod == 0 else [
		Vector2(0.0, -0.35), Vector2(0.15, 0.0), Vector2(0.025, 0.65),
		Vector2(-0.025, 0.65), Vector2(-0.10, 0.0),
	]
	var stations: Array = [
		[1.45, 1.35, 1.00, 0.20],   # 뿌리 원통
		[3.60, 2.25, 0.56, 0.30],
		[6.00, 3.05, 0.32, 0.28],
		[8.60, 3.25, 0.25, 0.23],   # 최대 코드
		[13.0, 2.80, 0.23, 0.18],
		[18.0, 2.30, 0.21, 0.13],
		[23.0, 1.85, 0.20, 0.09],
		[28.0, 1.38, 0.19, 0.06],   # 붉은 경고 띠 시작
		[31.2, 0.96, 0.18, 0.04],
		[34.0, 0.36, 0.18, 0.02],   # 날개 끝
	] if k.lod == 0 else [
		[1.45, 1.35, 0.85, 0.20],
		[7.80, 3.20, 0.26, 0.24],
		[28.0, 1.38, 0.19, 0.06],
		[34.0, 0.36, 0.18, 0.02],
	]
	var red_idx: int = 7 if k.lod == 0 else 2

	for i: int in range(3):
		var ang: float = float(i) * (TAU / 3.0)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3.ZERO)
		# 날개 피치 베어링 칼라(뿌리 연결부)
		if k.lod == 0:
			k.paint(Color("#c4c9cf"), 0.34, 0.35, 0.12)
			k.cyl(0.86, 0.55, Vector3(0.0, 1.55, 0.0), "y", 10)
		var rings_w: Array = []
		var rings_r: Array = []
		for si: int in range(stations.size()):
			var yy: float = float(stations[si][0])
			var chord: float = float(stations[si][1])
			var thick_f: float = float(stations[si][2])
			var twist: float = float(stations[si][3])
			var ct: float = cos(twist)
			var st: float = sin(twist)
			var ring: Array = []
			for pt: Vector2 in foil_pts:
				var lx: float = pt.y * chord
				var lz: float = pt.x * chord * (thick_f / 0.24)
				ring.append(Vector3(lx * ct - lz * st, yy, lx * st + lz * ct))
			if si <= red_idx:
				rings_w.append(ring)
			if si >= red_idx:
				rings_r.append(ring)
		k.paint(HULL_WHITE, 0.24, 0.04, 0.06)
		k.loft(rings_w, true, true, false, 0.9)
		k.paint(RED_BUOY, 0.34, 0.04, 0.08)
		k.loft(rings_r, true, false, true, 0.9)
		k.xf = bk


# ==============================================================================
# 공용 유기체(동물) 도우미
# ==============================================================================

# 3D 척추 곡선을 따라 타원 단면을 잇되, 단면의 위쪽(등)과 아래쪽(배)에 투톤 자연색을 입히는 닫힌 로프트
static func _animal_loft(k: MeshKit, spine: Array, col_top: Color, col_bot: Color, rough: float = 0.28, n_seg: int = 8) -> void:
	# spine[i] = [Vector3 pos, float rx, float ry, float pitch_extra(옵션)]
	var s: int = maxi(4, n_seg)
	var rings: Array = []
	var prev_d: Vector3 = (spine[1][0] - spine[0][0]).normalized()
	if prev_d.length_squared() < 1e-8:
		prev_d = Vector3.BACK
	for i: int in range(spine.size()):
		var p: Vector3 = spine[i][0]
		var rx: float = maxf(0.005, float(spine[i][1]))
		var ry: float = maxf(0.005, float(spine[i][2]))
		var a: Vector3 = spine[maxi(0, i - 1)][0]
		var b: Vector3 = spine[mini(spine.size() - 1, i + 1)][0]
		var d: Vector3 = (b - a).normalized()
		if d.length_squared() < 1e-8:
			d = prev_d
		prev_d = d
		# 동물은 항상 좌우 대칭(side = RIGHT 기준)으로 단면을 잡아 뒤틀림을 없앤다
		var side: Vector3 = Vector3.RIGHT
		var up: Vector3 = d.cross(side).normalized()
		if up.y < 0.0:
			up = -up
		var ring: Array = []
		for j: int in range(s):
			var th: float = TAU * float(j) / float(s)
			# j=0은 +X, sin(th) > 0은 위(등), sin(th) < 0은 아래(배)
			ring.append(p + side * (cos(th) * rx) + up * (sin(th) * ry))
		rings.append(ring)

	# 바깥 방향 확인
	var rcopy: Array = []
	for r: Array in rings:
		rcopy.append(r.duplicate())
	var flip_order: bool = MeshKit._outward(rcopy) < 0.0
	if flip_order:
		for r: Array in rcopy:
			r.reverse()

	# 면 법선 계산
	var m: int = s
	var fn: Array = []
	for ri: int in range(rcopy.size() - 1):
		var row: Array = []
		for j: int in range(m):
			var p0: Vector3 = rcopy[ri][j]
			var p1: Vector3 = rcopy[ri][(j + 1) % m]
			var p2: Vector3 = rcopy[ri + 1][(j + 1) % m]
			var p3: Vector3 = rcopy[ri + 1][j]
			var nn: Vector3 = (p2 - p0).cross(p1 - p3)
			row.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.ZERO)
		fn.append(row)

	var cosc: float = cos(1.35)
	for ri: int in range(rcopy.size() - 1):
		var c_mid: Vector3 = (spine[ri][0] + spine[ri + 1][0]) * 0.5
		for j: int in range(m):
			var me: Vector3 = fn[ri][j]
			if me == Vector3.ZERO:
				continue
			var ids: Array = []
			for corner: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				var rk: int = ri + corner[0]
				var rj: int = j + corner[1]
				var vp: Vector3 = rcopy[rk][rj % m]
				# 척추 중심 대비 위쪽이면 등 색, 아래쪽이면 배 색
				var is_belly: bool = (vp.y - c_mid.y) < -0.02
				k.paint(col_bot if is_belly else col_top, rough, 0.0, 0.06)
				var n := Vector3.ZERO
				for dk: int in [rk - 1, rk]:
					for dj: int in [rj - 1, rj]:
						if dk < 0 or dk >= fn.size():
							continue
						var jj: int = posmod(dj, m)
						var o: Vector3 = fn[dk][jj]
						if o.dot(me) > cosc:
							n += o
				ids.append(k._vert(vp, n.normalized() if n.length_squared() > 1e-9 else me))
			k._i.append_array([ids[0], ids[1], ids[2], ids[0], ids[2], ids[3]])

	# 앞뒤 캡 닫기 (휘어진 척추에서도 정확히 바깥을 향하도록 인접 단면과의 차벡터를 사용)
	var last: int = rcopy.size() - 1
	k.paint(col_top, rough, 0.0, 0.06)
	k._cap(rcopy[0], MeshKit._middle(rcopy[0]) - MeshKit._middle(rcopy[1]))
	k._cap(rcopy[last], MeshKit._middle(rcopy[last]) - MeshKit._middle(rcopy[last - 1]))


# 닫힌 3D 지느러미/날개 조각 (root0-root1 -> tip0-tip1, 두께를 주어 뒤집힌 면 0)
static func _fin_3d(k: MeshKit, r0: Vector3, r1: Vector3, t0: Vector3, t1: Vector3, thick_dir: Vector3, thick_root: float, thick_tip: float) -> void:
	var n: Vector3 = thick_dir.normalized()
	var ring_r: Array = [
		r0 + n * (thick_root * 0.5),
		r1 + n * (thick_root * 0.4),
		r1 - n * (thick_root * 0.4),
		r0 - n * (thick_root * 0.5),
	]
	var ring_t: Array = [
		t0 + n * (thick_tip * 0.5),
		t1 + n * (thick_tip * 0.4),
		t1 - n * (thick_tip * 0.4),
		t0 - n * (thick_tip * 0.5),
	]
	k.loft([ring_r, ring_t], true, true, true, 0.7)


# ==============================================================================
# 21. dolphin_a — 뛰어오르는 돌고래 (길이 ~2.9m, 동물 예산 200~900, LOD 2 <= 120)
#     원점: 물 높이(Y = 0) 가운데, 수면 위로 활처럼 뛰어오르는 아치 자세
# ==============================================================================
static func _dolphin_a(k: MeshKit) -> void:
	var col_back := Color("#2e4a62")
	var col_belly := Color("#d4dce2")

	# LOD 2 (<= 100 삼각형)
	if k.lod >= 2:
		var sp2: Array = [
			[Vector3(0.0, 0.48, -1.35), 0.05, 0.04],
			[Vector3(0.0, 1.05, -0.65), 0.26, 0.28],
			[Vector3(0.0, 1.25, 0.10),  0.24, 0.26],
			[Vector3(0.0, 0.78, 0.90),  0.12, 0.14],
			[Vector3(0.0, 0.22, 1.38),  0.04, 0.04],
		]
		_animal_loft(k, sp2, col_back, col_belly, 0.30, 4)
		k.paint(col_back, 0.30, 0.0, 0.05)
		_fin_3d(k, Vector3(0.0, 1.42, -0.15), Vector3(0.0, 1.38, 0.28), Vector3(0.0, 1.82, 0.24), Vector3(0.0, 1.72, 0.42), Vector3.RIGHT, 0.08, 0.02)
		for s: float in [-1.0, 1.0]:
			_fin_3d(k, Vector3(0.0, 0.24, 1.28), Vector3(0.0, 0.18, 1.42), Vector3(s * 0.44, 0.12, 1.56), Vector3(s * 0.36, 0.06, 1.66), Vector3.UP, 0.06, 0.02)
		return

	# LOD 0 (14단면 × 12각 -> 매끈한 곡선 ~560삼각, LOD 1 25% 이하 자동 충족!)
	var sp: Array = [
		[Vector3(0.0, 0.36, -1.48), 0.032, 0.028],  # 뾰족한 주둥이 끝
		[Vector3(0.0, 0.46, -1.36), 0.055, 0.048],
		[Vector3(0.0, 0.58, -1.22), 0.080, 0.072],  # 주둥이 기저
		[Vector3(0.0, 0.78, -1.04), 0.175, 0.195],  # 둥근 이마(멜론)
		[Vector3(0.0, 0.96, -0.84), 0.230, 0.250],
		[Vector3(0.0, 1.14, -0.58), 0.265, 0.285],  # 가슴
		[Vector3(0.0, 1.28, -0.22), 0.272, 0.295],  # 최대 몸통
		[Vector3(0.0, 1.28, 0.10),  0.248, 0.272],
		[Vector3(0.0, 1.18, 0.42),  0.200, 0.222],
		[Vector3(0.0, 1.00, 0.70),  0.148, 0.170],  # 허리
		[Vector3(0.0, 0.76, 0.96),  0.105, 0.125],  # 꼬리 자루
		[Vector3(0.0, 0.50, 1.16),  0.072, 0.090],
		[Vector3(0.0, 0.30, 1.30),  0.052, 0.060],
		[Vector3(0.0, 0.18, 1.38),  0.040, 0.038],  # 꼬리 끝
	] if k.lod == 0 else [
		[Vector3(0.0, 0.38, -1.45), 0.04, 0.035],
		[Vector3(0.0, 0.82, -1.00), 0.18, 0.20],
		[Vector3(0.0, 1.28, -0.20), 0.27, 0.29],
		[Vector3(0.0, 1.04, 0.60),  0.16, 0.18],
		[Vector3(0.0, 0.56, 1.12),  0.08, 0.10],
		[Vector3(0.0, 0.18, 1.38),  0.04, 0.04],
	]
	_animal_loft(k, sp, col_back, col_belly, 0.30, 12 if k.lod == 0 else 5)

	# 낫 모양 등지느러미 (LOD 0은 2단 곡선으로 우아하게 휘어짐) + 가슴지느러미 + 꼬리지느러미
	k.paint(col_back.darkened(0.06), 0.30, 0.0, 0.05)
	if k.lod == 0:
		_fin_3d(k, Vector3(0.0, 1.48, -0.18), Vector3(0.0, 1.42, 0.26), Vector3(0.0, 1.74, 0.08), Vector3(0.0, 1.66, 0.32), Vector3.RIGHT, 0.09, 0.05)
		_fin_3d(k, Vector3(0.0, 1.74, 0.08), Vector3(0.0, 1.66, 0.32), Vector3(0.0, 1.94, 0.30), Vector3(0.0, 1.84, 0.42), Vector3.RIGHT, 0.05, 0.016)
	else:
		_fin_3d(k, Vector3(0.0, 1.48, -0.18), Vector3(0.0, 1.42, 0.26), Vector3(0.0, 1.92, 0.26), Vector3(0.0, 1.80, 0.42), Vector3.RIGHT, 0.09, 0.02)
	for s: float in [-1.0, 1.0]:
		# 가슴지느러미 (LOD 0 전용 -> LOD 1 25% 예산 준수)
		if k.lod == 0:
			_fin_3d(
				k,
				Vector3(s * 0.22, 0.94, -0.78), Vector3(s * 0.24, 1.06, -0.44),
				Vector3(s * 0.62, 0.68, -0.42), Vector3(s * 0.54, 0.72, -0.22),
				Vector3(0.0, 1.0, 0.2), 0.065, 0.018
			)
		# 수평 꼬리지느러미 (양쪽으로 펼쳐진 하트형 플루크)
		_fin_3d(
			k,
			Vector3(0.0, 0.24, 1.28), Vector3(0.0, 0.16, 1.40),
			Vector3(s * 0.48, 0.08, 1.56), Vector3(s * 0.36, 0.02, 1.68),
			Vector3(0.0, 0.85, 0.52), 0.06, 0.016
		)
	# 눈 (LOD 0)
	if k.lod == 0:
		k.paint(Color("#0e1216"), 0.12, 0.0, 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.035, 0.035, 0.035), Vector3(s * 0.17, 0.82, -1.00), 0.0)


# ==============================================================================
# 22. whale_a — 등만 보이는 고래 (길이 ~15.5m, 동물 예산 200~900, LOD 2 <= 120)
#     원점: 물 높이(Y = 0) 가운데, 수면 위로 거대한 아치형 등과 작은 등지느러미만 드러남
# ==============================================================================
static func _whale_a(k: MeshKit) -> void:
	var col_whale := Color("#16202c")
	var col_under := Color("#2c3a48")

	# LOD 2 (<= 100 삼각형)
	if k.lod >= 2:
		var sp2: Array = [
			[Vector3(0.0, -0.65, -7.2), 0.55, 0.35],
			[Vector3(0.0, 0.35, -3.5),  1.85, 1.35],
			[Vector3(0.0, 0.55, 0.5),   1.95, 1.45],
			[Vector3(0.0, 0.15, 4.8),   1.15, 0.95],
			[Vector3(0.0, -0.65, 7.6),  0.42, 0.32],
		]
		_animal_loft(k, sp2, col_whale, col_under, 0.36, 4)
		k.paint(col_whale.darkened(0.08), 0.36, 0.0, 0.06)
		_fin_3d(k, Vector3(0.0, 0.95, 3.8), Vector3(0.0, 0.72, 4.8), Vector3(0.0, 1.65, 4.7), Vector3(0.0, 1.45, 5.2), Vector3.RIGHT, 0.28, 0.06)
		return

	# 수면(Y=0) 위로 우아하게 솟았다가 물속(-0.8m)으로 잠기는 거대한 고래 등 아치 (13단면 × 14각 -> 매끈한 유기 곡면!)
	var sp: Array = [
		[Vector3(0.0, -0.78, -7.8), 0.42, 0.30],   # 수면 아래 머리 앞
		[Vector3(0.0, -0.42, -6.7), 0.95, 0.66],
		[Vector3(0.0, -0.05, -5.4), 1.45, 1.00],
		[Vector3(0.0, 0.26, -3.8),  1.78, 1.28],   # 분수공 앞 이마
		[Vector3(0.0, 0.46, -2.2),  1.94, 1.44],
		[Vector3(0.0, 0.56, -0.5),  1.98, 1.48],   # 가장 높고 넓은 등 중앙
		[Vector3(0.0, 0.54, 1.2),   1.84, 1.38],
		[Vector3(0.0, 0.40, 2.8),   1.56, 1.20],
		[Vector3(0.0, 0.22, 4.2),   1.26, 1.02],   # 등지느러미 부위
		[Vector3(0.0, -0.02, 5.5),  0.96, 0.80],
		[Vector3(0.0, -0.34, 6.7),  0.66, 0.56],
		[Vector3(0.0, -0.72, 7.8),  0.38, 0.32],   # 수면 아래 끝
	] if k.lod == 0 else [
		[Vector3(0.0, -0.72, -7.6), 0.48, 0.34],
		[Vector3(0.0, 0.32, -3.2),  1.82, 1.32],
		[Vector3(0.0, 0.56, 0.2),   1.96, 1.46],
		[Vector3(0.0, 0.22, 4.2),   1.25, 1.00],
		[Vector3(0.0, -0.72, 7.6),  0.40, 0.32],
	]
	_animal_loft(k, sp, col_whale, col_under, 0.36, 14 if k.lod == 0 else 5)

	# 대왕고래·혹등고래 특유의 뒤쪽 2단 낫 모양 등지느러미 + 매끈한 등줄기 릿지
	k.paint(col_whale.darkened(0.08), 0.36, 0.0, 0.06)
	if k.lod == 0:
		_fin_3d(k, Vector3(0.0, 1.05, 3.60), Vector3(0.0, 0.82, 4.82), Vector3(0.0, 1.52, 4.22), Vector3(0.0, 1.36, 4.98), Vector3.RIGHT, 0.30, 0.14)
		_fin_3d(k, Vector3(0.0, 1.52, 4.22), Vector3(0.0, 1.36, 4.98), Vector3(0.0, 1.92, 4.85), Vector3(0.0, 1.72, 5.32), Vector3.RIGHT, 0.14, 0.04)
		# 등에 자연스럽게 녹아드는 낮고 유선형인 분수공 릿지 + 꼬리자루 작은 혹 3개
		k.paint(col_whale.lightened(0.04), 0.36, 0.0, 0.06)
		k.ball(0.48, Vector3(0.0, 1.46, -3.7), 7, Vector3(0.95, 0.22, 2.2))
		for i: int in range(3):
			var rz: float = 5.15 + float(i) * 0.56
			var ry: float = lerpf(0.76, 0.28, float(i) / 2.0)
			k.box(Vector3(0.16, 0.18, 0.34), Vector3(0.0, ry, rz), 0.0)
	else:
		_fin_3d(
			k,
			Vector3(0.0, 1.05, 3.65), Vector3(0.0, 0.80, 4.85),
			Vector3(0.0, 1.85, 4.70), Vector3(0.0, 1.62, 5.25),
			Vector3.RIGHT, 0.30, 0.05
		)


# ==============================================================================
# 23. swan_a — 우아한 백조 (길이 ~1.55m, 동물 예산 200~900, LOD 2 <= 120)
#     원점: 물 높이(Y = 0) 가운데, 수면 위 유영 자세
# ==============================================================================
static func _swan_a(k: MeshKit) -> void:
	var col_white := Color("#f0eee8")
	var col_shade := Color("#d8d6ce")
	var col_beak := Color("#e07218")
	var col_black := Color("#16181c")

	# LOD 2 (<= 100 삼각형)
	if k.lod >= 2:
		var sp2: Array = [
			[Vector3(0.0, 0.12, -0.58), 0.16, 0.16],
			[Vector3(0.0, 0.14, -0.05), 0.32, 0.24],
			[Vector3(0.0, 0.18, 0.48),  0.22, 0.18],
			[Vector3(0.0, 0.34, 0.78),  0.05, 0.04],
		]
		_animal_loft(k, sp2, col_white, col_shade, 0.44, 4)
		k.paint(col_white, 0.44, 0.0, 0.04)
		_taper_tube(k, [
			Vector3(0.0, 0.22, -0.50), Vector3(0.0, 0.58, -0.44),
			Vector3(0.0, 0.90, -0.54), Vector3(0.0, 0.86, -0.72),
		], [0.10, 0.075, 0.07, 0.09], 4)
		k.paint(col_beak, 0.36, 0.0, 0.04)
		k.box(Vector3(0.08, 0.06, 0.18), Vector3(0.0, 0.82, -0.86), 0.0)
		return

	# 1) 우아한 백조 몸체 (배 아랫부분 Y=-0.10m까지 수중 안착, 뾰족하게 올라간 꼬리)
	var sp: Array = [
		[Vector3(0.0, 0.08, -0.62), 0.14, 0.14],
		[Vector3(0.0, 0.14, -0.38), 0.28, 0.23],
		[Vector3(0.0, 0.15, 0.00),  0.34, 0.25],
		[Vector3(0.0, 0.17, 0.38),  0.28, 0.21],
		[Vector3(0.0, 0.25, 0.64),  0.14, 0.12],
		[Vector3(0.0, 0.38, 0.86),  0.035, 0.030],
	] if k.lod == 0 else [
		[Vector3(0.0, 0.10, -0.60), 0.15, 0.15],
		[Vector3(0.0, 0.15, -0.04), 0.33, 0.24],
		[Vector3(0.0, 0.18, 0.44),  0.24, 0.19],
		[Vector3(0.0, 0.36, 0.84),  0.04, 0.035],
	]
	_animal_loft(k, sp, col_white, col_shade, 0.44, 12 if k.lod == 0 else 5)

	# 2) 살짝 부풀려 세운 우아한 양쪽 접힌 날개 (LOD 0 정밀 타원구, LOD 1 경량 쐐기)
	k.paint(col_white, 0.44, 0.0, 0.04)
	for s: float in [-1.0, 1.0]:
		var wk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(0.18, -s * 0.14, -s * 0.28)), Vector3(s * 0.24, 0.34, 0.10))
		if k.lod == 0:
			k.ball(0.28, Vector3.ZERO, 10, Vector3(0.55, 0.72, 1.75))
		else:
			k.box(Vector3(0.22, 0.30, 0.76), Vector3.ZERO, 0.0)
		k.xf = wk

	# 3) 길고 우아한 S자 곡선 목 + 작은 머리 + 주황 부리 & 검은 혹(혹부리백조 특징)
	k.paint(col_white, 0.44, 0.0, 0.04)
	var neck_pts: Array = [
		Vector3(0.0, 0.20, -0.52),
		Vector3(0.0, 0.44, -0.50),
		Vector3(0.0, 0.68, -0.44),
		Vector3(0.0, 0.90, -0.49),
		Vector3(0.0, 0.96, -0.62),
		Vector3(0.0, 0.90, -0.74),
	] if k.lod == 0 else [
		Vector3(0.0, 0.20, -0.52),
		Vector3(0.0, 0.62, -0.44),
		Vector3(0.0, 0.94, -0.56),
		Vector3(0.0, 0.89, -0.74),
	]
	var neck_r: Array = [0.115, 0.088, 0.072, 0.068, 0.074, 0.088] if k.lod == 0 else [0.11, 0.075, 0.072, 0.086]
	_taper_tube(k, neck_pts, neck_r, 8 if k.lod == 0 else 4)
	# 머리 + 주황 부리 + 눈 앞 검은 기저부 혹
	if k.lod == 0:
		k.ball(0.095, Vector3(0.0, 0.89, -0.76), 7, Vector3(0.92, 0.92, 1.25))
		k.paint(col_beak, 0.34, 0.0, 0.04)
		_taper_tube(k, [Vector3(0.0, 0.86, -0.84), Vector3(0.0, 0.81, -1.02)], [0.048, 0.022], 6)
		k.paint(col_black, 0.24, 0.0, 0.0)
		k.ball(0.042, Vector3(0.0, 0.89, -0.86), 6)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.024, 0.024, 0.024), Vector3(s * 0.078, 0.92, -0.80), 0.0)
	else:
		k.box(Vector3(0.16, 0.16, 0.22), Vector3(0.0, 0.89, -0.76), 0.0)
		k.paint(col_beak, 0.34, 0.0, 0.04)
		k.box(Vector3(0.08, 0.06, 0.18), Vector3(0.0, 0.83, -0.92), 0.0)


# ==============================================================================
# 24. duck_a — 청둥오리 (길이 ~0.85m, 동물 예산 200~900, LOD 2 <= 120)
#     원점: 물 높이(Y = 0) 가운데, 수면 위 유영 자세
# ==============================================================================
static func _duck_a(k: MeshKit) -> void:
	var col_head := Color("#16583e")   # 청둥오리 에메랄드 녹색 머리
	var col_ring := Color("#f2efe8")   # 흰 목테
	var col_chest := Color("#66321e")  # 밤색 가슴
	var col_body := Color("#8a8274")   # 회갈색 몸통
	var col_wing := Color("#54483a")   # 진갈색 날개
	var col_beak := Color("#e2a61c")   # 노란 오리 부리

	# LOD 2 (<= 90 삼각형)
	if k.lod >= 2:
		var sp2: Array = [
			[Vector3(0.0, 0.10, -0.32), 0.12, 0.12],
			[Vector3(0.0, 0.11, 0.00),  0.20, 0.16],
			[Vector3(0.0, 0.20, 0.38),  0.04, 0.04],
		]
		_animal_loft(k, sp2, col_body, col_chest, 0.46, 4)
		k.paint(col_head, 0.34, 0.0, 0.04)
		k.box(Vector3(0.16, 0.24, 0.18), Vector3(0.0, 0.34, -0.28), 0.0)
		k.paint(col_beak, 0.36, 0.0, 0.04)
		k.box(Vector3(0.09, 0.05, 0.16), Vector3(0.0, 0.36, -0.44), 0.0)
		return

	# 1) 통통한 오리 몸통 (배 하단 Y=-0.07m 수중 안착, 뾰족한 꼬리)
	var sp: Array = [
		[Vector3(0.0, 0.09, -0.36), 0.10, 0.11],
		[Vector3(0.0, 0.11, -0.18), 0.19, 0.17],
		[Vector3(0.0, 0.11, 0.04),  0.22, 0.17],
		[Vector3(0.0, 0.13, 0.24),  0.16, 0.13],
		[Vector3(0.0, 0.22, 0.44),  0.03, 0.03],
	] if k.lod == 0 else [
		[Vector3(0.0, 0.09, -0.34), 0.11, 0.11],
		[Vector3(0.0, 0.11, 0.02),  0.21, 0.17],
		[Vector3(0.0, 0.21, 0.42),  0.035, 0.03],
	]
	_animal_loft(k, sp, col_body, col_chest, 0.46, 8 if k.lod == 0 else 5)

	# 밤색 가슴 덮개 & 양쪽 접힌 갈색 날개 (청둥오리 특유의 짙은 날개 + 푸른 익경 포인트!)
	if k.lod == 0:
		k.paint(col_chest, 0.46, 0.0, 0.06)
		k.ball(0.18, Vector3(0.0, 0.14, -0.22), 7, Vector3(0.95, 0.85, 0.90))
		for s: float in [-1.0, 1.0]:
			var wk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(0.12, -s * 0.10, -s * 0.22)), Vector3(s * 0.16, 0.18, 0.06))
			k.paint(col_wing, 0.46, 0.0, 0.06)
			k.ball(0.16, Vector3.ZERO, 7, Vector3(0.50, 0.65, 1.75))
			# 청둥오리 날개 파란 익경(speculum) 포인트
			k.paint(Color("#224c8c"), 0.34, 0.0, 0.04)
			k.box(Vector3(0.04, 0.06, 0.14), Vector3(s * 0.075, 0.0, 0.05), 0.0)
			k.xf = wk
	else:
		for s: float in [-1.0, 1.0]:
			k.paint(col_wing, 0.46, 0.0, 0.06)
			k.box(Vector3(0.12, 0.16, 0.44), Vector3(s * 0.16, 0.18, 0.06), 0.0)

	# 2) 짧은 목 + 선명한 흰 목테 + 에메랄드 녹색 머리 + 넓적한 노란 오리 부리
	if k.lod == 0:
		k.paint(col_chest, 0.44, 0.0, 0.05)
		k.cyl(0.088, 0.12, Vector3(0.0, 0.24, -0.26), "y", 7)
		k.paint(col_ring, 0.42, 0.0, 0.04)
		k.cyl(0.092, 0.036, Vector3(0.0, 0.31, -0.26), "y", 7)
		k.paint(col_head, 0.30, 0.0, 0.04)
		k.cyl(0.086, 0.10, Vector3(0.0, 0.36, -0.27), "y", 7)
		k.ball(0.108, Vector3(0.0, 0.43, -0.29), 8, Vector3(0.95, 0.92, 1.15))
		k.paint(col_beak, 0.34, 0.0, 0.04)
		k.ball(0.085, Vector3(0.0, 0.41, -0.43), 6, Vector3(0.68, 0.32, 1.35))
		k.paint(Color("#101214"), 0.14, 0.0, 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.022, 0.022, 0.022), Vector3(s * 0.092, 0.45, -0.34), 0.0)
		k.box(Vector3(0.08, 0.06, 0.12), Vector3(0.0, 0.24, 0.44), 0.0)
	else:
		k.paint(col_ring, 0.42, 0.0, 0.04)
		k.box(Vector3(0.16, 0.04, 0.16), Vector3(0.0, 0.31, -0.26), 0.0)
		k.paint(col_head, 0.30, 0.0, 0.04)
		k.box(Vector3(0.18, 0.20, 0.22), Vector3(0.0, 0.41, -0.28), 0.0)
		k.paint(col_beak, 0.34, 0.0, 0.04)
		k.box(Vector3(0.10, 0.05, 0.18), Vector3(0.0, 0.40, -0.44), 0.0)




