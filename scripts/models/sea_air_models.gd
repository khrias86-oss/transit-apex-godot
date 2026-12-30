class_name SeaAirModels
extends RefCounted

# 선박(7종)과 항공기(5종) 정밀 모형.
# 좌표 규약: 1단위 = 1m, 앞 = -Z, 위 = +Y, 오른쪽(우현) = +X, 왼쪽(좌현) = -X.
# 선박 원점: 흘수선(Y = 0) 가운데, 선체 하단은 Y = -1.5m까지.
# 항공기 원점: 착륙 바퀴가 닿는 지면(Y = 0) 가운데.

const PART2 = preload("res://scripts/models/sea_air_models_2.gd")
const PART3 = preload("res://scripts/models/sea_air_models_3.gd")


static func names() -> Array:
	return [
		"ship_1950_cargo",
		"ship_1975_bulk",
		"ship_1975_container",
		"ship_1975_stack",
		"ship_2000_container",
		"ship_2035_h2",
		"ferry_1950",
		"ferry_2000",
		"plane_1950_prop",
		"plane_1975_narrow",
		"plane_1975_wide",
		"plane_2000_cargo",
		"plane_2035_vtol",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"ship_1950_cargo": return ship_1950_cargo(lod)
		"ship_1975_bulk": return ship_1975_bulk(lod)
		"ship_1975_container": return ship_1975_container(lod)
		"ship_1975_stack": return ship_1975_stack(lod)
		"ship_2000_container": return ship_2000_container(lod)
		"ship_2035_h2": return PART2.ship_2035_h2(lod)
		"ferry_1950": return PART2.ferry_1950(lod)
		"ferry_2000": return PART2.ferry_2000(lod)
		"plane_1950_prop": return PART3.plane_1950_prop(lod)
		"plane_1975_narrow": return PART3.plane_1975_narrow(lod)
		"plane_1975_wide": return PART3.plane_1975_wide(lod)
		"plane_2000_cargo": return PART3.plane_2000_cargo(lod)
		"plane_2035_vtol": return PART3.plane_2035_vtol(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공용 선박 지오메트리 도우미
# ==============================================================================

# 흘수선 아래(-1.5m)부터 시어 갑판선까지 방오도료 하부·수선 띠·상부 외판을 loft로 잇는다
static func _build_hull(k: MeshKit, spec: Dictionary) -> Dictionary:
	var L: float = float(spec.get("length", 95.0))
	var B: float = float(spec.get("beam", 14.2))
	var draft: float = float(spec.get("draft", -1.5))
	var fb: float = float(spec.get("freeboard", 4.2))
	var bow_sh: float = float(spec.get("bow_sheer", 2.1))
	var stn_sh: float = float(spec.get("stern_sheer", 0.9))
	var bow_rake: float = float(spec.get("bow_rake", 3.8))
	var bow_flare: float = float(spec.get("bow_flare", 0.38))
	var stn_full: float = float(spec.get("stern_fullness", 0.20))
	var mid_full: float = float(spec.get("mid_full", 2.2))
	var camber: float = float(spec.get("camber", 0.25))
	var x_bow: bool = bool(spec.get("x_bow", false))
	var transom: bool = bool(spec.get("transom", false))
	var x_offset: float = float(spec.get("x_offset", 0.0))

	var n_long: int = 30 if k.lod == 0 else (14 if k.lod == 1 else 6)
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
			var z: float = _hull_station_z(u, ty, L, bow_rake, x_bow)
			var hw: float = _hull_half_width(u, ty, B * 0.5, mid_full, bow_flare, stn_full, x_bow, transom)
			if i == 0:
				hw = maxf(0.05, B * 0.007)
			elif i == us.size() - 1:
				hw = maxf(0.08, hw)
			stbd.append(Vector3(x_offset + hw, y, z))
			port.append(Vector3(x_offset - hw, y, z))
		for p: Vector3 in stbd: pts.append(p)
		for idx: int in range(port.size() - 1, -1, -1): pts.append(port[idx])
		return pts

	var ty_wl: float = clampf((0.15 - draft) / (fb - draft), 0.12, 0.36)
	var ty_boot: float = clampf((0.75 - draft) / (fb - draft), ty_wl + 0.05, 0.48)
	var af_col: Color = spec.get("antifoul_color", Color("#72231b"))
	var boot_col: Color = spec.get("boot_color", Color("#181c20"))

	if k.lod >= 2:
		k.paint(af_col, 0.68, 0.05, 0.7)
		k.loft([make_ring.call(0.0), make_ring.call(ty_wl)], true, true, false, 0.85)
		if bool(spec.get("hull_livery", false)):
			k.livery(1, 0.42, 0.12, 0.45, float(spec.get("hull_shade", 0.82)))
		else:
			k.paint(spec.get("hull_color", Color("#222830")), 0.52, 0.18, 0.55)
		k.loft([make_ring.call(ty_wl), make_ring.call(1.0)], true, false, false, 0.85)
	else:
		k.paint(af_col, 0.68, 0.05, float(spec.get("wl_grime", 0.85)))
		var r_bot: Array = [make_ring.call(0.0)]
		if k.lod == 0:
			r_bot.append(make_ring.call(ty_wl * 0.48))
		r_bot.append(make_ring.call(ty_wl))
		k.loft(r_bot, true, true, false, 0.85)

		k.paint(boot_col, 0.62, 0.08, float(spec.get("boot_grime", 0.90)))
		k.loft([make_ring.call(ty_wl), make_ring.call(ty_boot)], true, false, false, 0.85)

		if bool(spec.get("hull_livery", false)):
			k.livery(1, float(spec.get("hull_rough", 0.42)), float(spec.get("hull_metal", 0.12)), float(spec.get("hull_grime", 0.52)), float(spec.get("hull_shade", 0.82)))
		else:
			k.paint(spec.get("hull_color", Color("#222830")), float(spec.get("hull_rough", 0.52)), float(spec.get("hull_metal", 0.18)), float(spec.get("hull_grime", 0.62)))
		var r_top: Array = [make_ring.call(ty_boot)]
		if k.lod == 0:
			r_top.append(make_ring.call(lerpf(ty_boot, 1.0, 0.34)))
			r_top.append(make_ring.call(lerpf(ty_boot, 1.0, 0.68)))
		else:
			r_top.append(make_ring.call(lerpf(ty_boot, 1.0, 0.50)))
		r_top.append(make_ring.call(1.0))
		k.loft(r_top, true, false, false, 0.85)

	if bool(spec.get("deck_wood", false)):
		k.wood(spec.get("deck_color", Color("#876a49")))
	else:
		k.paint(spec.get("deck_color", Color("#475058")), 0.72, 0.15, float(spec.get("deck_grime", 0.40)))
	var deck_edge_stbd: Array[Vector3] = []
	var deck_edge_port: Array[Vector3] = []
	var deck_mid: Array[Vector3] = []
	for i: int in range(us.size()):
		var u: float = us[i]
		var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
		var z: float = _hull_station_z(u, 1.0, L, bow_rake, x_bow)
		var hw: float = _hull_half_width(u, 1.0, B * 0.5, mid_full, bow_flare, stn_full, x_bow, transom)
		if i == 0: hw = maxf(0.05, B * 0.007)
		elif i == us.size() - 1: hw = maxf(0.08, hw)
		deck_edge_stbd.append(Vector3(x_offset + hw, yd, z))
		deck_edge_port.append(Vector3(x_offset - hw, yd, z))
		deck_mid.append(Vector3(x_offset, yd + camber * sin(u * PI), z))
	for i: int in range(us.size() - 1):
		k.quad(deck_mid[i], deck_edge_stbd[i], deck_edge_stbd[i + 1], deck_mid[i + 1])
		k.quad(deck_edge_port[i], deck_mid[i], deck_mid[i + 1], deck_edge_port[i + 1])

	var bw_h: float = float(spec.get("bulwark_h", 0.0))
	if bw_h > 0.05 and k.lod < 2:
		_build_bulwark(k, deck_edge_stbd, deck_edge_port, bw_h, spec)

	if k.lod < 2 and bool(spec.get("rudder", true)):
		k.paint(af_col.darkened(0.25), 0.65, 0.25, 0.6)
		k.box(Vector3(maxf(0.24, B * 0.022), 1.35, maxf(1.6, L * 0.024)), Vector3(x_offset, draft + 0.72, L * 0.44), 0.04)
		k.brass()
		k.cyl(maxf(0.22, B * 0.02), maxf(0.7, L * 0.01), Vector3(x_offset, draft + 0.55, L * 0.415), "z", 10)

	# 구상선수(Bulbous Bow): 짙은 방오도료 색으로 선수재 하단에 자연스럽게 접합
	if bool(spec.get("bulbous_bow", false)) and k.lod < 2:
		var b_len: float = float(spec.get("bulb_len", L * 0.028))
		var b_rad: float = float(spec.get("bulb_rad", B * 0.068))
		var z_stem: float = _hull_station_z(0.0, ty_wl * 0.35, L, bow_rake, x_bow) + b_len * 0.28
		k.paint(af_col.darkened(0.22), 0.72, 0.06, 0.94)
		k.lathe([
			[-b_len, 0.08], [-b_len * 0.76, b_rad * 0.74], [-b_len * 0.32, b_rad],
			[b_len * 0.45, b_rad * 0.94], [b_len * 1.15, b_rad * 0.50],
		], Vector3(x_offset, draft + 0.62, z_stem), "z", 14 if k.lod == 0 else 8, 1.0)

	return {
		"us": us, "stbd": deck_edge_stbd, "port": deck_edge_port, "mid": deck_mid,
		"length": L, "beam": B, "fb": fb, "bow_sh": bow_sh, "stn_sh": stn_sh,
		"bow_rake": bow_rake, "x_bow": x_bow, "transom": transom,
		"mid_full": mid_full, "bow_flare": bow_flare, "stn_full": stn_full, "camber": camber,
	}


static func _hull_sheer_y(u: float, fb: float, bow_sh: float, stn_sh: float) -> float:
	if u < 0.5:
		var t: float = (0.5 - u) * 2.0
		return fb + bow_sh * (t * t * 0.82 + t * t * t * 0.18)
	var t2: float = (u - 0.5) * 2.0
	return fb + stn_sh * (t2 * t2)


static func _hull_station_z(u: float, ty: float, L: float, bow_rake: float, x_bow: bool) -> float:
	var z_base: float = (u - 0.5) * L
	var bow_w: float = maxf(0.0, 1.0 - u / 0.28)
	bow_w = bow_w * bow_w
	if x_bow:
		var bulge: float = sin(ty * PI) * bow_rake * 0.75 - ty * ty * bow_rake * 1.05
		return z_base - bow_w * (bulge - bow_rake * 0.25)
	var rake_back: float = (1.0 - ty) * bow_rake
	var stn_w: float = maxf(0.0, (u - 0.78) / 0.22)
	var stn_in: float = (1.0 - ty) * (L * 0.028) * stn_w * stn_w
	return z_base + bow_w * rake_back - stn_in


static func _hull_half_width(u: float, ty: float, half_b: float, mid_full: float, bow_flare: float, stn_full: float, x_bow: bool, transom: bool) -> float:
	var plan: float = 1.0
	if u < 0.34:
		var t: float = u / 0.34
		plan = pow(sin(t * PI * 0.5), 1.0 / maxf(0.85, mid_full * 0.45))
	elif u > 0.68:
		var t2: float = (1.0 - u) / 0.32
		if transom:
			var raw_t: float = pow(sin(t2 * PI * 0.5), 0.65)
			plan = lerpf(raw_t, maxf(raw_t, stn_full), pow(1.0 - t2, 1.3))
		else:
			plan = pow(sin(t2 * PI * 0.5), 0.58)
	var vert: float = 0.74 + 0.26 * pow(clampf(ty, 0.0, 1.0), 0.38)
	if u < 0.30:
		var bf: float = pow(1.0 - u / 0.30, 1.3)
		if x_bow:
			vert *= (1.0 - 0.28 * ty * ty * bf)
		else:
			var v_pinch: float = lerpf(0.30, 1.0 + bow_flare * 0.52, pow(ty, 0.85))
			vert *= lerpf(1.0, v_pinch, bf)
	elif u > 0.76:
		var sf: float = pow((u - 0.76) / 0.24, 1.25)
		vert *= lerpf(1.0, lerpf(0.32, 1.02, pow(ty, 0.72)), sf)
	return maxf(0.05, half_b * plan * vert)


static func _build_raised_deck(k: MeshKit, hull: Dictionary, u0: float, u1: float, add_h: float, wall_col: Color, deck_col: Color, wood_deck: bool, grime: float = 0.42) -> void:
	var L: float = float(hull["length"])
	var B: float = float(hull["beam"])
	var fb: float = float(hull["fb"])
	var bow_sh: float = float(hull["bow_sh"])
	var stn_sh: float = float(hull["stn_sh"])
	var bow_rake: float = float(hull["bow_rake"])
	var x_bow: bool = bool(hull["x_bow"])
	var transom: bool = bool(hull["transom"])
	var mid_full: float = float(hull["mid_full"])
	var bow_flare: float = float(hull["bow_flare"])
	var stn_full: float = float(hull["stn_full"])
	var steps: int = 8 if k.lod == 0 else (5 if k.lod == 1 else 2)

	var bot_stbd: Array[Vector3] = []
	var bot_port: Array[Vector3] = []
	var top_stbd: Array[Vector3] = []
	var top_port: Array[Vector3] = []
	var top_mid: Array[Vector3] = []
	for i: int in range(steps + 1):
		var u: float = lerpf(u0, u1, float(i) / float(steps))
		var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
		var z: float = _hull_station_z(u, 1.0, L, bow_rake, x_bow)
		var hw: float = _hull_half_width(u, 1.0, B * 0.5, mid_full, bow_flare, stn_full, x_bow, transom)
		var inset_b: float = maxf(0.08, hw - 0.14)
		var inset_t: float = maxf(0.08, hw - 0.06)
		bot_stbd.append(Vector3(inset_b, yd - 0.12, z))
		bot_port.append(Vector3(-inset_b, yd - 0.12, z))
		top_stbd.append(Vector3(inset_t, yd + add_h, z))
		top_port.append(Vector3(-inset_t, yd + add_h, z))
		top_mid.append(Vector3(0.0, yd + add_h + 0.12, z))

	var ring_b: Array = []
	var ring_t: Array = []
	for p: Vector3 in bot_stbd: ring_b.append(p)
	for i: int in range(bot_port.size() - 1, -1, -1): ring_b.append(bot_port[i])
	for p: Vector3 in top_stbd: ring_t.append(p)
	for i: int in range(top_port.size() - 1, -1, -1): ring_t.append(top_port[i])

	k.paint(wall_col, 0.50, 0.10, grime)
	k.loft([ring_b, ring_t], true, false, false, 0.45)

	if wood_deck: k.wood(deck_col)
	else: k.paint(deck_col, 0.72, 0.15, 0.35)
	for i: int in range(steps):
		k.quad(top_mid[i], top_stbd[i], top_stbd[i + 1], top_mid[i + 1])
		k.quad(top_port[i], top_mid[i], top_mid[i + 1], top_port[i + 1])


# 꼬임 없는(평행이동 프레임) 3D 관
static func _pipe(k: MeshKit, points: Array, radius: float, n: int = 8, cap_a: bool = true, cap_b: bool = true) -> void:
	if points.size() < 2:
		return
	var s: int = maxi(4, k.segs(n)) if k.lod < 2 else 4
	var rings: Array = []
	var prev_d: Vector3 = (points[1] - points[0]).normalized()
	var ref: Vector3 = Vector3.UP if absf(prev_d.y) < 0.9 else Vector3.RIGHT
	var side: Vector3 = prev_d.cross(ref).normalized()
	var top: Vector3 = side.cross(prev_d).normalized()
	for i: int in range(points.size()):
		var a: Vector3 = points[maxi(0, i - 1)]
		var b: Vector3 = points[mini(points.size() - 1, i + 1)]
		var d: Vector3 = (b - a).normalized()
		if d.length_squared() < 1e-8: d = prev_d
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
		var ring: Array = []
		for j: int in range(s):
			var t: float = TAU * float(j) / float(s)
			ring.append(points[i] + (side * cos(t) + top * sin(t)) * radius)
		rings.append(ring)
	k.loft(rings, true, cap_a, cap_b, 1.2)


static func _build_bulwark(k: MeshKit, stbd: Array[Vector3], port: Array[Vector3], h: float, spec: Dictionary) -> void:
	var thick: float = 0.24
	var wall_col: Color = spec.get("bulwark_color", Color("#d8d5cc"))
	var rail_col: Color = spec.get("rail_cap_color", Color("#6b492b"))
	for side_idx: int in range(2):
		var edge: Array[Vector3] = stbd if side_idx == 0 else port
		var s: float = 1.0 if side_idx == 0 else -1.0
		var rings: Array = []
		for i: int in range(edge.size()):
			var p: Vector3 = edge[i]
			var in_x: float = s * minf(thick, absf(p.x) * 0.55)
			rings.append([
				Vector3(p.x, p.y - 0.06, p.z), Vector3(p.x, p.y + h, p.z),
				Vector3(p.x - in_x, p.y + h, p.z), Vector3(p.x - in_x, p.y - 0.02, p.z),
			])
		k.paint(wall_col, 0.55, 0.05, 0.35)
		k.loft(rings, true, true, true, 0.35)
		var cap_pts: Array = []
		for p: Vector3 in edge:
			cap_pts.append(Vector3(p.x - s * thick * 0.45, p.y + h + 0.05, p.z))
		k.wood(rail_col)
		_pipe(k, cap_pts, 0.09, 6)


static func _ship_railing(k: MeshKit, pts: Array, height: float = 1.05, post_step: float = 2.4, color: Color = Color("#e8e6de")) -> void:
	if k.lod >= 2 or pts.size() < 2:
		return
	var step: float = post_step if k.lod == 0 else post_step * 3.0
	k.paint(color, 0.42, 0.2, 0.18)
	for i: int in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		_pipe(k, [a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0)], 0.045, 5)
		if k.lod == 0:
			_pipe(k, [a + Vector3(0.0, height * 0.52, 0.0), b + Vector3(0.0, height * 0.52, 0.0)], 0.028, 4)
		var dist: float = a.distance_to(b)
		var n: int = maxi(1, int(dist / step))
		for j: int in range(n + (1 if i == pts.size() - 2 else 0)):
			var p: Vector3 = a.lerp(b, float(j) / float(n))
			k.cyl(0.032, height, p + Vector3(0.0, height * 0.5, 0.0), "y", 5)


static func _rect_railing(k: MeshKit, cx: float, y: float, cz: float, w: float, l: float, height: float = 1.05, post_step: float = 2.4) -> void:
	var hw: float = w * 0.5
	var hl: float = l * 0.5
	_ship_railing(k, [
		Vector3(cx - hw, y, cz - hl), Vector3(cx + hw, y, cz - hl),
		Vector3(cx + hw, y, cz + hl), Vector3(cx - hw, y, cz + hl),
		Vector3(cx - hw, y, cz - hl),
	], height, post_step)


static func _porthole_row(k: MeshKit, side: float, x: float, y: float, z0: float, z1: float, count: int, radius: float = 0.24, lit: bool = true) -> void:
	if k.lod >= 2 or count <= 0:
		return
	var inc: int = 1 if k.lod == 0 else 2
	for i: int in range(0, count, inc):
		var t: float = 0.5 if count == 1 else float(i) / float(count - 1)
		var z: float = lerpf(z0, z1, t)
		if k.lod == 0:
			k.brass()
			k.cyl(radius + 0.055, 0.06, Vector3(side * x, y, z), "x", 12)
		if lit: k.lit_glass()
		else: k.glass()
		k.cyl(radius, 0.075, Vector3(side * (x + 0.015), y, z), "x", 10 if k.lod == 0 else 6)


static func _window_row_x(k: MeshKit, side: float, x: float, y: float, z0: float, z1: float, count: int, w: float, h: float, lit: bool = true) -> void:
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
			k.paint(Color("#c4c7ca"), 0.35, 0.4, 0.15)
			k.box(Vector3(0.08, h + 0.14, w + 0.14), Vector3(side * x, y, z), 0.02)
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(0.10, h, w), Vector3(side * (x + 0.02), y, z), 0.0)


static func _window_row_z(k: MeshKit, face_dir: float, z: float, y: float, x0: float, x1: float, count: int, w: float, h: float, lit: bool = true) -> void:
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
			k.paint(Color("#c4c7ca"), 0.35, 0.4, 0.15)
			k.box(Vector3(w + 0.14, h + 0.14, 0.08), Vector3(x, y, z), 0.02)
		if lit: k.lit_glass()
		else: k.glass()
		k.box(Vector3(w, h, 0.10), Vector3(x, y, z + face_dir * 0.02), 0.0)


static func _lifeboat_with_davits(k: MeshKit, side: float, x: float, y: float, z: float, length: float = 6.2, beam: float = 2.1, hull_col: Color = Color("#efeae0"), cover_col: Color = Color("#d4c3a3")) -> void:
	if k.lod >= 2:
		return
	k.paint(Color("#d8d8d4"), 0.45, 0.35, 0.28)
	for dz: float in [-length * 0.38, length * 0.38]:
		_pipe(k, [
			Vector3(side * (x - 0.65), y - 0.1, z + dz),
			Vector3(side * (x - 0.55), y + 1.55, z + dz),
			Vector3(side * (x + 0.05), y + 2.35, z + dz),
			Vector3(side * (x + 0.35), y + 2.15, z + dz),
		], 0.085, 6)
		if k.lod == 0:
			k.steel()
			k.cyl(0.022, 0.95, Vector3(side * (x + 0.18), y + 1.65, z + dz), "y", 5)
	var half_l: float = length * 0.5
	var half_b: float = beam * 0.5
	var stations: Array = [
		[-half_l, 0.06, 0.15], [-half_l * 0.68, half_b * 0.72, 0.0],
		[0.0, half_b, -0.06], [half_l * 0.68, half_b * 0.72, 0.0], [half_l, 0.06, 0.15],
	]
	var boat_rings: Array = []
	var bx: float = side * (x + 0.08)
	var by: float = y + 0.92
	for st: Array in stations:
		var zz: float = z + float(st[0])
		var w: float = float(st[1])
		var dy: float = float(st[2])
		boat_rings.append([
			Vector3(bx, by - 0.48 + dy * 0.4, zz), Vector3(bx + w * 0.78, by - 0.25 + dy * 0.4, zz),
			Vector3(bx + w, by + 0.25 + dy, zz), Vector3(bx + w * 0.5, by + 0.36 + dy, zz),
			Vector3(bx - w * 0.5, by + 0.36 + dy, zz), Vector3(bx - w, by + 0.25 + dy, zz),
			Vector3(bx - w * 0.78, by - 0.25 + dy * 0.4, zz),
		])
	k.paint(hull_col, 0.38, 0.0, 0.20)
	k.loft(boat_rings, true, true, true, 0.7)
	k.paint(cover_col, 0.75, 0.0, 0.30)
	k.box(Vector3(beam * 0.88, 0.22, length * 0.72), Vector3(bx, by + 0.34, z), 0.08)


static func _cargo_mast_and_derricks(k: MeshKit, base: Vector3, mast_h: float, boom_len: float, fwd_booms: bool, aft_booms: bool) -> void:
	k.paint(Color("#dcd8cc"), 0.52, 0.05, 0.38)
	k.box(Vector3(4.2, 2.3, 3.6), base + Vector3(0.0, 1.15, 0.0), 0.08)
	k.paint(Color("#b89152"), 0.46, 0.12, 0.34)
	k.cone(0.42, 0.16, mast_h, base + Vector3(0.0, 2.1 + mast_h * 0.5, 0.0), "y", 14 if k.lod == 0 else (8 if k.lod == 1 else 5))
	var ct_y: float = base.y + 2.1 + mast_h * 0.62
	if k.lod < 2:
		k.paint(Color("#b89152"), 0.5, 0.1, 0.3)
		k.box(Vector3(4.8, 0.22, 1.35), Vector3(base.x, ct_y, base.z), 0.04)
	if k.lod == 0:
		k.iron()
		for sx: float in [-2.0, -1.0, 1.0, 2.0]:
			_pipe(k, [Vector3(sx, ct_y - 0.1, base.z), Vector3(sx * 0.25, ct_y - 1.5, base.z)], 0.05, 5)
		k.glow(Color("#f4f8ff"), 0.42, false)
		k.ball(0.18, Vector3(base.x, base.y + 2.1 + mast_h + 0.15, base.z), 8)
	if k.lod >= 2:
		return
	var dirs: Array[float] = []
	if fwd_booms: dirs.append(-1.0)
	if aft_booms: dirs.append(1.0)
	for d: float in dirs:
		for s: float in [-1.0, 1.0]:
			var pivot := Vector3(s * 1.45, base.y + 2.65, base.z + d * 1.1)
			var tip := Vector3(s * 2.15, base.y + 2.65 + boom_len * 0.52, base.z + d * (1.1 + boom_len * 0.82))
			k.paint(Color("#b58c4d"), 0.46, 0.15, 0.34)
			_pipe(k, [pivot, tip], 0.16, 7)
			if k.lod == 0:
				k.iron()
				k.box(Vector3(0.45, 0.45, 0.45), pivot, 0.04)
				_pipe(k, [Vector3(s * 1.7, ct_y + 0.1, base.z), tip], 0.032, 4)
				_pipe(k, [tip, Vector3(tip.x, base.y + 2.1, tip.z)], 0.025, 4)
				k.box(Vector3(0.32, 0.45, 0.32), Vector3(tip.x, base.y + 2.05, tip.z), 0.04)
			k.iron()
			var wp := Vector3(s * 1.4, base.y + 0.55, base.z + d * 2.55)
			k.box(Vector3(1.15, 0.85, 1.05), wp, 0.04)
			if k.lod == 0:
				k.steel()
				k.cyl(0.32, 1.35, wp + Vector3(0.0, 0.15, 0.0), "x", 10)
	if k.lod == 0:
		k.iron()
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 0.24, ct_y, base.z), Vector3(s * 5.8, base.y + 0.2, base.z + 1.8)], 0.032, 4)
			_pipe(k, [Vector3(s * 0.24, ct_y, base.z), Vector3(s * 5.8, base.y + 0.2, base.z - 1.8)], 0.032, 4)


# 현대 벌크선 갑판 페데스탈 기중기(항해 중 전방 정렬 거치 자세)
static func _deck_crane(k: MeshKit, base: Vector3, post_h: float, jib_len: float, dir_z: float) -> void:
	k.paint(Color("#c4973c"), 0.44, 0.25, 0.38)
	if k.lod >= 2:
		k.box(Vector3(2.8, post_h + 2.6, 2.8), base + Vector3(0.0, (post_h + 2.6) * 0.5, 0.0), 0.0)
		return
	k.cyl(1.45, post_h, base + Vector3(0.0, post_h * 0.5, 0.0), "y", 14 if k.lod == 0 else 8)
	var cab_y: float = base.y + post_h + 1.65
	k.paint(Color("#c99c40"), 0.42, 0.22, 0.32)
	k.box(Vector3(3.1, 3.3, 3.6), Vector3(base.x, cab_y, base.z), 0.10 if k.lod == 0 else 0.0)
	k.lit_glass()
	k.box(Vector3(1.1, 1.4, 1.4), Vector3(base.x + 1.65, cab_y - 0.1, base.z + dir_z * 1.1), 0.02)
	var p0 := Vector3(base.x, cab_y - 0.4, base.z + dir_z * 1.6)
	var p1 := Vector3(base.x, cab_y + jib_len * 0.46, base.z + dir_z * (1.6 + jib_len * 0.84))
	k.paint(Color("#b58932"), 0.48, 0.25, 0.38)
	_pipe(k, [p0, p1], 0.48, 6)
	if k.lod == 0:
		k.iron()
		var top_a := Vector3(base.x, cab_y + 4.2, base.z - dir_z * 1.1)
		_pipe(k, [Vector3(base.x - 1.1, cab_y + 1.5, base.z - dir_z * 1.1), top_a], 0.14, 5)
		_pipe(k, [Vector3(base.x + 1.1, cab_y + 1.5, base.z - dir_z * 1.1), top_a], 0.14, 5)
		_pipe(k, [top_a, p1], 0.06, 4)
		_pipe(k, [p1, Vector3(p1.x, base.y + 3.2, p1.z)], 0.05, 4)
		k.box(Vector3(0.65, 0.9, 0.65), Vector3(p1.x, base.y + 2.9, p1.z), 0.04)
		k.glow(Color("#ffe5a6"), 0.50, true)
		k.ball(0.28, Vector3(base.x, cab_y + 3.6, base.z + dir_z * 1.7), 6)


static func _ship_nav_lights(k: MeshKit, bridge_x: float, bridge_y: float, bridge_z: float, stern_y: float, stern_z: float, sz: float = 0.18) -> void:
	if k.lod >= 2:
		return
	k.iron()
	k.box(Vector3(sz * 1.9, sz * 2.3, sz * 2.5), Vector3(-bridge_x, bridge_y, bridge_z), 0.02)
	k.box(Vector3(sz * 1.9, sz * 2.3, sz * 2.5), Vector3(bridge_x, bridge_y, bridge_z), 0.02)
	k.glow(Color("#ff1c14"), 0.48, false)
	k.ball(sz, Vector3(-bridge_x - sz * 0.8, bridge_y, bridge_z - sz * 0.6), 8)
	k.glow(Color("#12f048"), 0.48, false)
	k.ball(sz, Vector3(bridge_x + sz * 0.8, bridge_y, bridge_z - sz * 0.6), 8)
	k.glow(Color("#f4f8ff"), 0.40, false)
	k.ball(sz * 0.95, Vector3(0.0, stern_y, stern_z), 8)


static func _bow_anchor(k: MeshKit, side: float, pos: Vector3, scale_f: float = 1.0) -> void:
	if k.lod >= 2:
		return
	k.paint(Color("#3a2b24"), 0.88, 0.1, 0.95)
	k.box(Vector3(0.06, 1.5 * scale_f, 0.62 * scale_f), pos + Vector3(-side * 0.04, -0.45 * scale_f, 0.0), 0.0)
	k.paint(Color("#25282c"), 0.72, 0.45, 0.88)
	k.cyl(0.44 * scale_f, 0.28 * scale_f, pos + Vector3(-side * 0.04, 0.24 * scale_f, 0.0), "x", 10)
	k.iron()
	k.box(Vector3(0.22, 1.32, 0.24) * scale_f, pos + Vector3(side * 0.12 * scale_f, -0.34 * scale_f, 0.0), 0.03)
	k.box(Vector3(0.26, 0.36, 1.12) * scale_f, pos + Vector3(side * 0.14 * scale_f, -1.02 * scale_f, 0.0), 0.04)
	for dz: float in [-0.45 * scale_f, 0.45 * scale_f]:
		k.box(Vector3(0.22, 0.82, 0.28) * scale_f, pos + Vector3(side * 0.14 * scale_f, -0.66 * scale_f, dz), 0.04)


static func _hull_scuppers(k: MeshKit, hull: Dictionary, count: int) -> void:
	if k.lod > 0:
		return
	var L: float = float(hull["length"])
	var B: float = float(hull["beam"])
	var fb: float = float(hull["fb"])
	var bow_sh: float = float(hull["bow_sh"])
	var stn_sh: float = float(hull["stn_sh"])
	var bow_rake: float = float(hull["bow_rake"])
	var x_bow: bool = bool(hull["x_bow"])
	var transom: bool = bool(hull["transom"])
	var mid_full: float = float(hull["mid_full"])
	var bow_flare: float = float(hull["bow_flare"])
	var stn_full: float = float(hull["stn_full"])
	for i: int in range(count):
		var u: float = lerpf(0.18, 0.82, float(i) / float(maxi(1, count - 1)))
		var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
		var z: float = _hull_station_z(u, 0.86, L, bow_rake, x_bow)
		var hw: float = _hull_half_width(u, 0.86, B * 0.5, mid_full, bow_flare, stn_full, x_bow, transom)
		var streak_h: float = 0.75 + 0.45 * sin(float(i) * 2.3)
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#121519"), 0.82, 0.2, 0.92)
			k.box(Vector3(0.08, 0.18, 0.28), Vector3(s * (hw + 0.02), yd - 0.34, z), 0.0)
			k.paint(Color("#2c2623"), 0.92, 0.05, 0.98)
			k.box(Vector3(0.03, streak_h, 0.14), Vector3(s * (hw + 0.015), yd - 0.34 - streak_h * 0.55, z), 0.0)


# 컨테이너 한 베이(40ft = 12.1m) 적재 블록
static func _container_bay(k: MeshKit, bay_z: float, base_y: float, cols: int, tiers: int, seed_idx: int) -> void:
	var cw: float = 2.46
	var ch: float = 2.62
	var cl: float = 12.1
	var gap_x: float = 0.14
	var total_w: float = float(cols) * (cw + gap_x) - gap_x
	var palette: Array[Color] = [
		Color("#24527a"), Color("#b84b27"), Color("#2c6443"),
		Color("#c48e2a"), Color("#3e4852"), Color("#d6cfc0"),
		Color("#7a3030"), Color("#316c78"),
	]
	if k.lod == 1:
		var groups: int = mini(3, cols)
		var g_w: float = total_w / float(groups)
		for g: int in range(groups):
			var gx: float = -total_w * 0.5 + g_w * (float(g) + 0.5)
			for t: int in range(tiers):
				if (t == tiers - 1) and ((seed_idx + g) % 3 == 0):
					continue
				var c_idx: int = posmod(seed_idx * 5 + g * 7 + t * 3, palette.size() + 2)
				if c_idx == palette.size(): k.livery(1, 0.45, 0.18, 0.32, 0.92)
				elif c_idx == palette.size() + 1: k.livery(2, 0.45, 0.12, 0.25, 0.95)
				else: k.paint(palette[c_idx], 0.56, 0.22, 0.38)
				k.box(Vector3(g_w - 0.12, ch - 0.05, cl), Vector3(gx, base_y + (float(t) + 0.5) * ch, bay_z), 0.0)
		return
	for c: int in range(cols):
		var cx: float = -total_w * 0.5 + (float(c) + 0.5) * (cw + gap_x) - gap_x * 0.5
		var max_t: int = tiers
		var edge_dist: int = mini(c, cols - 1 - c)
		if edge_dist == 0 and tiers > 3 and ((seed_idx + c) % 2 == 0):
			max_t -= 1
		for t: int in range(max_t):
			var cy: float = base_y + (float(t) + 0.5) * ch
			var hash_v: int = posmod(seed_idx * 17 + c * 11 + t * 7, palette.size() + 3)
			if hash_v == palette.size(): k.livery(1, 0.44, 0.18, 0.32, 0.92)
			elif hash_v == palette.size() + 1: k.livery(1, 0.46, 0.18, 0.38, 0.68)
			elif hash_v == palette.size() + 2: k.livery(2, 0.44, 0.12, 0.26, 0.95)
			else: k.paint(palette[hash_v], 0.55, 0.22, 0.38)
			k.box(Vector3(cw, ch - 0.06, cl), Vector3(cx, cy, bay_z), 0.0)


# 현대 선박용 다층 백색 선교루 타워 (LOD 2에서는 단일 덩어리로 경량화)
static func _modern_bridge_tower(k: MeshKit, base_y: float, z_center: float, width: float, depth: float, floors: int, wing_span: float, has_funnel: bool, funnel_z_off: float = 5.5) -> float:
	var floor_h: float = 2.75
	var total_h: float = float(floors) * floor_h
	var br_z: float = z_center - depth * 0.14
	var br_d: float = maxf(4.6, depth * 0.46)
	if k.lod >= 2:
		k.paint(Color("#efede6"), 0.46, 0.05, 0.24)
		k.box(Vector3(width * 0.88, total_h, depth * 0.82), Vector3(0.0, base_y + total_h * 0.5, z_center), 0.0)
		k.box(Vector3(wing_span, 2.9, br_d), Vector3(0.0, base_y + total_h + 1.45, br_z), 0.0)
		k.lit_glass()
		k.box(Vector3(wing_span * 0.88, 1.05, 0.12), Vector3(0.0, base_y + total_h + 1.88, br_z - br_d * 0.5 - 0.02), 0.0)
		if has_funnel:
			_modern_funnel(k, Vector3(0.0, base_y + total_h * 0.65, z_center + funnel_z_off), width * 0.34, depth * 0.42, 8.8)
		return base_y + total_h + 2.95

	var cur_y: float = base_y
	for f: int in range(floors):
		var frac: float = float(f) / float(maxi(1, floors - 1))
		var fw: float = lerpf(width, width * 0.72, frac * 0.85)
		var fd: float = lerpf(depth, depth * 0.62, frac * 0.85)
		var fz: float = z_center - frac * depth * 0.12
		k.paint(Color("#efede6"), 0.46, 0.05, 0.24)
		k.box(Vector3(fw, floor_h, fd), Vector3(0.0, cur_y + floor_h * 0.5, fz), 0.06 if k.lod == 0 else 0.0)
		k.paint(Color("#464d55"), 0.55, 0.2, 0.32)
		k.box(Vector3(fw + 0.24, 0.16, fd + 0.24), Vector3(0.0, cur_y + floor_h - 0.06, fz), 0.0)
		var n_fwd: int = clampi(int(fw / 2.2), 4, 10)
		var n_side: int = clampi(int(fd / 2.4), 3, 6)
		_window_row_z(k, -1.0, fz - fd * 0.5, cur_y + floor_h * 0.58, -fw * 0.40, fw * 0.40, n_fwd, 0.78, 0.86, true)
		_window_row_x(k, -1.0, fw * 0.5, cur_y + floor_h * 0.58, fz - fd * 0.36, fz + fd * 0.36, n_side, 0.78, 0.86, true)
		_window_row_x(k, 1.0, fw * 0.5, cur_y + floor_h * 0.58, fz - fd * 0.36, fz + fd * 0.36, n_side, 0.78, 0.86, true)
		cur_y += floor_h

	k.paint(Color("#f3f1ea"), 0.42, 0.05, 0.20)
	k.box(Vector3(wing_span, 2.9, br_d), Vector3(0.0, cur_y + 1.45, br_z), 0.08 if k.lod == 0 else 0.0)
	k.paint(Color("#d8d6ce"), 0.50, 0.12, 0.28)
	for s: float in [-1.0, 1.0]:
		_pipe(k, [Vector3(s * width * 0.38, cur_y - 3.8, br_z), Vector3(s * (wing_span * 0.47), cur_y + 0.1, br_z)], 0.32, 6)
	var n_br: int = clampi(int(wing_span / 2.0), 8, 16)
	_window_row_z(k, -1.0, br_z - br_d * 0.5, cur_y + 1.88, -wing_span * 0.44, wing_span * 0.44, n_br, 1.15, 1.05, true)
	_window_row_x(k, -1.0, wing_span * 0.5, cur_y + 1.88, br_z - br_d * 0.32, br_z + br_d * 0.32, 2, 1.1, 1.05, true)
	_window_row_x(k, 1.0, wing_span * 0.5, cur_y + 1.88, br_z - br_d * 0.32, br_z + br_d * 0.32, 2, 1.1, 1.05, true)
	var roof_y: float = cur_y + 2.95
	k.paint(Color("#363d45"), 0.55, 0.2, 0.30)
	k.box(Vector3(wing_span + 0.6, 0.24, br_d + 0.6), Vector3(0.0, roof_y, br_z), 0.04 if k.lod == 0 else 0.0)
	k.paint(Color("#e8e6de"), 0.44, 0.12, 0.22)
	k.box(Vector3(2.2, 7.2, 1.6), Vector3(0.0, roof_y + 3.6, br_z + 0.4), 0.06 if k.lod == 0 else 0.0)
	k.box(Vector3(7.5, 0.26, 0.45), Vector3(0.0, roof_y + 5.2, br_z + 0.4), 0.02)
	k.steel()
	k.box(Vector3(3.4, 0.24, 0.36), Vector3(0.0, roof_y + 7.4, br_z + 0.4), 0.02)
	k.paint(Color("#f4f4f2"), 0.25, 0.0, 0.08)
	for s: float in [-1.0, 1.0]:
		k.ball(0.75, Vector3(s * 3.8, roof_y + 1.0, br_z + 0.3), 10)
	_ship_nav_lights(k, wing_span * 0.5 + 0.2, cur_y + 2.4, br_z - br_d * 0.45, base_y + 2.0, z_center + depth * 0.55, 0.26)
	for s: float in [-1.0, 1.0]:
		_lifeboat_with_davits(k, s, width * 0.50 + 0.2, base_y + floor_h * 1.05, z_center + 0.5, 7.6, 2.5, Color("#e45622"), Color("#e86832"))

	if has_funnel:
		# 기관실 케이싱 기단이 연돌을 선교루에 단단히 연결
		var f_z: float = z_center + funnel_z_off
		k.paint(Color("#e8e5dc"), 0.48, 0.06, 0.26)
		k.box(Vector3(width * 0.48, total_h * 0.68, depth * 0.50), Vector3(0.0, base_y + total_h * 0.34, f_z), 0.06 if k.lod == 0 else 0.0)
		_modern_funnel(k, Vector3(0.0, base_y + total_h * 0.68, f_z), width * 0.34, depth * 0.42, 8.8)

	return roof_y


static func _modern_funnel(k: MeshKit, base: Vector3, w: float, d: float, h: float) -> void:
	if k.lod >= 2:
		k.livery(1, 0.36, 0.08, 0.28)
		k.box(Vector3(w, h * 0.72, d), base + Vector3(0.0, h * 0.36, 0.0), 0.0)
		k.paint(Color("#1a1e22"), 0.75, 0.18, 0.70)
		k.box(Vector3(w * 0.88, h * 0.28, d * 0.88), base + Vector3(0.0, h * 0.86, 0.25), 0.0)
		return
	k.livery(1, 0.36, 0.08, 0.28)
	k.extrude(MeshKit.body_profile(w, 0.0, h * 0.62, 0.35, 0.25, 3), -d * 0.5, d * 0.5, 0.5, [
		[base.z - d * 0.5, 0.85, 1.0, base.y],
		[base.z + d * 0.5, 1.0, 1.0, base.y],
	])
	k.livery(2, 0.34, 0.05, 0.22)
	k.box(Vector3(w * 0.90, h * 0.20, d * 0.90), base + Vector3(0.0, h * 0.72, 0.35), 0.06 if k.lod == 0 else 0.0)
	k.paint(Color("#1a1e22"), 0.75, 0.18, 0.70)
	k.box(Vector3(w * 0.84, h * 0.18, d * 0.84), base + Vector3(0.0, h * 0.91, 0.65), 0.05 if k.lod == 0 else 0.0)
	k.iron()
	for sx: float in [-w * 0.22, w * 0.22]:
		k.cyl(w * 0.14, 1.9, base + Vector3(sx, h + 0.65, 0.75), "y", 10)


# ==============================================================================
# 1. ship_1950_cargo — 1950년대 증기 화물선 (95m)
# ==============================================================================
static func ship_1950_cargo(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 95.0
	var B: float = 14.2
	var fb: float = 4.1
	var bow_sh: float = 2.35
	var stn_sh: float = 1.05
	var bow_rake: float = 4.2

	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.48, "stern_fullness": 0.12, "transom": false, "mid_full": 2.3,
		"camber": 0.24, "hull_color": Color("#212830"), "hull_grime": 0.72,
		"wl_grime": 0.90, "boot_grime": 0.95, "deck_wood": true, "deck_color": Color("#8b6f4c"),
		"bulwark_h": 1.05, "bulwark_color": Color("#dfd9cc"), "rail_cap_color": Color("#6d4a2a"),
	})
	_hull_scuppers(k, hull, 10)

	if lod < 2:
		var us: Array[float] = hull["us"]
		k.livery(1, 0.38, 0.05, 0.45)
		for side: float in [-1.0, 1.0]:
			var pts: Array = []
			for i: int in range(2, us.size() - 2):
				var u: float = us[i]
				var yd: float = _hull_sheer_y(u, fb, bow_sh, stn_sh)
				var z: float = _hull_station_z(u, 0.88, L, bow_rake, false)
				var hw: float = _hull_half_width(u, 0.88, B * 0.5, 2.3, 0.48, 0.12, false, false)
				pts.append(Vector3(side * (hw + 0.04), yd - 0.55, z))
			_pipe(k, pts, 0.16, 6)

	_build_raised_deck(k, hull, 0.0, 0.16, 1.15, Color("#242b33"), Color("#896d4b"), true, 0.62)
	var fc_y: float = _hull_sheer_y(0.10, fb, bow_sh, stn_sh) + 1.25
	if lod < 2:
		k.paint(Color("#dad6ca"), 0.5, 0.05, 0.35)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(s * 1.8, fc_y + 0.45, -38.6), Vector3(0.0, s * 0.36, 0.0))
			k.box(Vector3(3.8, 0.88, 0.24), Vector3.ZERO, 0.03)
		k.home()
		k.iron()
		k.box(Vector3(3.2, 0.85, 1.7), Vector3(0.0, fc_y + 0.48, -40.2), 0.06)
		k.steel()
		k.cyl(0.42, 3.9, Vector3(0.0, fc_y + 0.65, -40.2), "x", 12)
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 0.90, fc_y + 0.60, -40.2), Vector3(s * 1.15, fc_y + 0.32, -42.5)], 0.10, 6)
			if lod == 0:
				for bz: float in [-36.8, -34.5]:
					k.iron()
					k.cyl(0.18, 0.62, Vector3(s * 3.8, fc_y + 0.28, bz), "y", 8)
					k.cyl(0.24, 0.12, Vector3(s * 3.8, fc_y + 0.60, bz), "y", 8)
	var hw_anc: float = _hull_half_width(0.075, 0.72, B * 0.5, 2.3, 0.48, 0.12, false, false)
	var z_anc: float = _hull_station_z(0.075, 0.72, L, bow_rake, false)
	_bow_anchor(k, -1.0, Vector3(-hw_anc, fb + 1.05, z_anc))
	_bow_anchor(k, 1.0, Vector3(hw_anc, fb + 1.05, z_anc))
	if lod == 0:
		k.paint(Color("#e6e2d6"), 0.45, 0.1, 0.2)
		k.cone(0.09, 0.04, 4.2, Vector3(0.0, _hull_sheer_y(0.01, fb, bow_sh, stn_sh) + 3.2, -L * 0.49), "y", 8)

	_build_raised_deck(k, hull, 0.84, 1.0, 1.45, Color("#e2ded2"), Color("#896d4b"), true, 0.36)
	var poop_y: float = _hull_sheer_y(0.90, fb, bow_sh, stn_sh) + 1.52
	var hw_p: float = _hull_half_width(0.89, 1.0, B * 0.5, 2.3, 0.48, 0.12, false, false)
	_porthole_row(k, -1.0, hw_p - 0.12, poop_y - 0.75, 34.0, 39.2, 4, 0.22, true)
	_porthole_row(k, 1.0, hw_p - 0.12, poop_y - 0.75, 34.0, 39.2, 4, 0.22, true)
	if lod < 2:
		k.paint(Color("#e8e4d8"), 0.48, 0.05, 0.30)
		k.box(Vector3(4.8, 1.95, 3.8), Vector3(0.0, poop_y + 1.05, 37.6), 0.08)
		_window_row_z(k, -1.0, 35.68, poop_y + 1.25, -1.4, 1.4, 3, 0.52, 0.62, true)
		var stern_rail: Array = []
		for i: int in range(7):
			var u_s: float = lerpf(0.85, 0.99, float(i) / 6.0)
			var hs: float = maxf(0.4, _hull_half_width(u_s, 1.0, B * 0.5, 2.3, 0.48, 0.12, false, false) - 0.25)
			var zs: float = _hull_station_z(u_s, 1.0, L, bow_rake, false)
			var ys: float = _hull_sheer_y(u_s, fb, bow_sh, stn_sh) + 1.50
			stern_rail.append(Vector3(hs, ys, zs))
		for i: int in range(6, -1, -1):
			var p: Vector3 = stern_rail[i]
			stern_rail.append(Vector3(-p.x, p.y, p.z))
		_ship_railing(k, stern_rail, 1.0, 2.5)

	for h_spec: Array in [[-27.2, 8.2, 7.6], [-15.6, 9.0, 8.0], [15.6, 8.8, 7.8], [26.8, 8.0, 7.2]]:
		var hz: float = float(h_spec[0])
		var hl: float = float(h_spec[1])
		var hw: float = float(h_spec[2])
		var u_h: float = clampf((hz + L * 0.5) / L, 0.05, 0.95)
		var hy: float = _hull_sheer_y(u_h, fb, bow_sh, stn_sh) + 0.12
		k.paint(Color("#323a42"), 0.60, 0.30, 0.62)
		k.box(Vector3(hw, 1.25, hl), Vector3(0.0, hy + 0.62, hz), 0.06)
		k.paint(Color("#565242"), 0.86, 0.0, 0.48)
		if lod >= 2:
			k.box(Vector3(hw - 0.25, 0.32, hl - 0.25), Vector3(0.0, hy + 1.38, hz), 0.0)
		else:
			k.extrude(MeshKit.arch_profile(hw - 0.28, hy + 1.18, hy + 1.28, hy + 1.56, 6 if lod == 0 else 4), hz - hl * 0.47, hz + hl * 0.47, 0.5)
		if lod == 0:
			k.paint(Color("#24292e"), 0.62, 0.35, 0.55)
			for i: int in range(5):
				var bz: float = lerpf(hz - hl * 0.40, hz + hl * 0.40, float(i) / 4.0)
				k.box(Vector3(hw - 0.12, 0.11, 0.18), Vector3(0.0, hy + 1.48, bz), 0.02)
			for s: float in [-1.0, 1.0]:
				for j: int in range(4):
					var bz2: float = lerpf(hz - hl * 0.38, hz + hl * 0.38, float(j) / 3.0)
					k.box(Vector3(0.24, 0.95, 0.14), Vector3(s * (hw * 0.5 + 0.08), hy + 0.48, bz2), 0.02)

	var b_base: float = fb + 0.18
	k.paint(Color("#e8e4d8"), 0.48, 0.05, 0.32)
	k.box(Vector3(12.2, 2.7, 16.8), Vector3(0.0, b_base + 1.35, 0.0), 0.10)
	if lod < 2:
		k.paint(Color("#394048"), 0.55, 0.2, 0.40)
		k.box(Vector3(12.4, 0.18, 17.0), Vector3(0.0, b_base + 2.66, 0.0), 0.02)
	_porthole_row(k, -1.0, 6.12, b_base + 1.55, -6.8, 6.8, 8, 0.24, true)
	_porthole_row(k, 1.0, 6.12, b_base + 1.55, -6.8, 6.8, 8, 0.24, true)
	if lod < 2:
		_window_row_z(k, -1.0, -8.42, b_base + 1.65, -4.4, 4.4, 6, 0.62, 0.72, true)
	if lod == 0:
		k.wood(Color("#5b3e24"))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.10, 1.95, 0.92), Vector3(s * 6.12, b_base + 1.05, -7.4), 0.02)
			k.box(Vector3(0.10, 1.95, 0.92), Vector3(s * 6.12, b_base + 1.05, 7.2), 0.02)
	var d2_y: float = b_base + 2.75
	if lod < 2:
		k.wood(Color("#8c6d4a"))
		k.box(Vector3(13.6, 0.22, 17.6), Vector3(0.0, d2_y + 0.11, 0.0), 0.04)
	k.paint(Color("#efebe0"), 0.45, 0.05, 0.26)
	k.box(Vector3(9.8, 2.6, 14.4), Vector3(0.0, d2_y + 1.5, 0.4), 0.10)
	if lod < 2:
		_window_row_x(k, -1.0, 4.92, d2_y + 1.62, -5.2, 5.8, 7, 0.72, 0.78, true)
		_window_row_x(k, 1.0, 4.92, d2_y + 1.62, -5.2, 5.8, 7, 0.72, 0.78, true)
		_window_row_z(k, -1.0, -6.82, d2_y + 1.65, -3.5, 3.5, 5, 0.68, 0.78, true)
		_rect_railing(k, 0.0, d2_y + 0.22, 0.0, 13.3, 17.3, 1.05, 2.2)
		for s: float in [-1.0, 1.0]:
			_lifeboat_with_davits(k, s, 6.15, d2_y + 0.22, -3.4, 5.8, 2.0)
			_lifeboat_with_davits(k, s, 6.15, d2_y + 0.22, 4.0, 5.8, 2.0)

	var d3_y: float = d2_y + 2.8
	if lod < 2:
		k.wood(Color("#8e704d"))
		k.box(Vector3(15.4, 0.22, 6.2), Vector3(0.0, d3_y + 0.11, -4.4), 0.04)
		k.paint(Color("#f0ece2"), 0.45, 0.05, 0.22)
		k.box(Vector3(15.4, 1.15, 0.22), Vector3(0.0, d3_y + 0.72, -7.45), 0.04)
		k.wood(Color("#6d4a2a"))
		k.box(Vector3(15.5, 0.12, 0.28), Vector3(0.0, d3_y + 1.32, -7.45), 0.02)
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#f0ece2"), 0.45, 0.05, 0.22)
			k.box(Vector3(0.22, 1.15, 3.6), Vector3(s * 7.62, d3_y + 0.72, -5.7), 0.04)
			k.paint(Color("#dad6ca"), 0.5, 0.1, 0.3)
			_pipe(k, [Vector3(s * 5.0, d3_y - 1.5, -5.2), Vector3(s * 7.3, d3_y, -5.2)], 0.14, 6)
			_pipe(k, [Vector3(s * 5.0, d3_y - 1.5, -3.4), Vector3(s * 7.3, d3_y, -3.4)], 0.14, 6)
	k.paint(Color("#f2eee5"), 0.44, 0.05, 0.22)
	k.box(Vector3(8.6, 2.55, 4.4), Vector3(0.0, d3_y + 1.48, -4.8), 0.08)
	if lod < 2:
		k.paint(Color("#363d45"), 0.5, 0.2, 0.3)
		k.box(Vector3(8.9, 0.12, 0.55), Vector3(0.0, d3_y + 2.38, -7.12), 0.02)
	_window_row_z(k, -1.0, -7.02, d3_y + 1.82, -3.4, 3.4, 7, 0.68, 0.76, true)
	if lod < 2:
		_window_row_x(k, -1.0, 4.32, d3_y + 1.82, -6.2, -3.4, 3, 0.70, 0.76, true)
		_window_row_x(k, 1.0, 4.32, d3_y + 1.82, -6.2, -3.4, 3, 0.70, 0.76, true)
		var d4_y: float = d3_y + 2.78
		k.paint(Color("#d5d1c6"), 0.55, 0.05, 0.28)
		k.box(Vector3(9.2, 0.24, 5.1), Vector3(0.0, d4_y, -4.9), 0.04)
		_rect_railing(k, 0.0, d4_y + 0.12, -4.9, 8.8, 4.7, 1.0, 2.2)
		k.brass()
		k.cyl(0.24, 1.25, Vector3(0.0, d4_y + 0.75, -6.2), "y", 10)
		k.paint(Color("#e6e3da"), 0.45, 0.1, 0.25)
		k.cone(0.18, 0.07, 6.2, Vector3(0.0, d4_y + 3.2, -4.6), "y", 10)
		k.cyl(0.06, 4.6, Vector3(0.0, d4_y + 4.9, -4.6), "x", 8)
		k.steel()
		k.box(Vector3(1.6, 0.16, 0.22), Vector3(0.0, d4_y + 6.35, -4.6), 0.02)

	var f_base := Vector3(0.0, d2_y + 2.75, 2.4)
	var f_steps: Array = [[0.0, 1.85, 2.55, 0.0], [4.6, 1.70, 2.34, 0.52], [6.4, 1.63, 2.24, 0.72], [7.6, 1.58, 2.18, 0.85]]
	var f_seg: int = 20 if lod == 0 else (12 if lod == 1 else 6)
	var make_f := func(st: Array) -> Array:
		var r: Array = []
		for j: int in range(f_seg):
			var a: float = TAU * float(j) / float(f_seg)
			r.append(f_base + Vector3(cos(a) * float(st[1]), float(st[0]), sin(a) * float(st[2]) + float(st[3])))
		return r
	k.livery(1, 0.36, 0.05, 0.30)
	k.loft([make_f.call(f_steps[0]), make_f.call(f_steps[1])], true, true, false, 0.9)
	k.livery(2, 0.34, 0.05, 0.22)
	k.loft([make_f.call(f_steps[1]), make_f.call(f_steps[2])], true, false, false, 0.9)
	k.paint(Color("#15171a"), 0.78, 0.12, 0.75)
	k.loft([make_f.call(f_steps[2]), make_f.call(f_steps[3])], true, false, true, 0.9)
	if lod < 2:
		k.brass()
		k.cyl(0.14, 5.4, f_base + Vector3(0.0, 3.2, -2.55), "y", 8)
		k.cyl(0.24, 0.65, f_base + Vector3(0.0, 6.1, -2.55), "y", 10)
		k.paint(Color("#dcd8cc"), 0.5, 0.1, 0.3)
		k.box(Vector3(3.4, 0.85, 2.8), Vector3(0.0, d2_y + 3.2, 6.0), 0.05)
		k.lit_glass()
		k.box(Vector3(2.8, 0.22, 2.2), Vector3(0.0, d2_y + 3.68, 6.0), 0.02)
		for s: float in [-1.0, 1.0]:
			for vz: float in [-0.8, 5.2]:
				k.paint(Color("#ece8dc"), 0.42, 0.05, 0.25)
				k.cyl(0.32, 1.9, Vector3(s * 3.4, d2_y + 3.65, vz), "y", 10)
				k.paint(Color("#a82c24"), 0.5, 0.0, 0.3)
				k.cone(0.34, 0.62, 0.75, Vector3(s * 3.4, d2_y + 4.7, vz - 0.18), "z", 10)

	_cargo_mast_and_derricks(k, Vector3(0.0, fb + 0.35, -21.5), 18.5, 11.0, true, true)
	_cargo_mast_and_derricks(k, Vector3(0.0, fb + 0.30, 21.3), 17.5, 10.4, true, true)
	if lod < 2:
		k.paint(Color("#d4d0c4"), 0.48, 0.1, 0.32)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.30, 9.8, Vector3(s * 4.5, fb + 5.1, -9.2), "y", 10)
			k.cyl(0.30, 9.5, Vector3(s * 4.5, fb + 5.0, 9.2), "y", 10)
		if lod == 0:
			k.iron()
			for s: float in [-1.0, 1.0]:
				_pipe(k, [Vector3(s * 5.8, b_base + 0.2, -8.5), Vector3(s * 5.8, d2_y + 0.2, -6.2)], 0.12, 5)
				_pipe(k, [Vector3(s * 5.1, d2_y + 0.2, -6.8), Vector3(s * 5.1, d3_y + 0.2, -4.5)], 0.12, 5)

	_ship_nav_lights(k, 7.72, d3_y + 1.38, -7.25, poop_y + 1.25, 44.5)
	if lod == 0:
		k.glow(Color("#ffe2a0"), 0.55, true)
		for z_lamp: float in [-21.5, 21.3]:
			k.ball(0.24, Vector3(0.0, fb + 13.5, z_lamp), 8)
	return k


# ==============================================================================
# 2. ship_1975_bulk — 1975년대 벌크선 (180m, 해치 7개 + 갑판 기중기 4기)
# ==============================================================================
static func ship_1975_bulk(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 180.0
	var B: float = 26.0
	var fb: float = 7.8
	var bow_sh: float = 2.6
	var stn_sh: float = 0.8
	var bow_rake: float = 6.2

	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.42, "stern_fullness": 0.56, "transom": true, "mid_full": 4.2,
		"camber": 0.30, "hull_color": Color("#2a323a"), "hull_grime": 0.78,
		"wl_grime": 0.92, "boot_grime": 0.96, "deck_wood": false, "deck_color": Color("#63372e"),
		"deck_grime": 0.55, "bulbous_bow": true, "bulb_len": 4.8, "bulb_rad": 1.9,
		"bulwark_h": 1.15, "bulwark_color": Color("#2c343c"), "rail_cap_color": Color("#55595e"),
	})
	_hull_scuppers(k, hull, 14)

	_build_raised_deck(k, hull, 0.0, 0.11, 1.8, Color("#293139"), Color("#573129"), false, 0.70)
	var fc_y: float = _hull_sheer_y(0.06, fb, bow_sh, stn_sh) + 1.85
	if lod < 2:
		k.paint(Color("#39424a"), 0.55, 0.25, 0.55)
		k.box(Vector3(11.0, 1.6, 0.45), Vector3(0.0, fc_y + 0.8, -73.5), 0.06)
		k.iron()
		k.box(Vector3(4.8, 1.3, 2.5), Vector3(0.0, fc_y + 0.7, -77.5), 0.08)
		k.steel()
		k.cyl(0.65, 5.8, Vector3(0.0, fc_y + 0.95, -77.5), "x", 12)
		k.paint(Color("#e2dfd4"), 0.45, 0.15, 0.25)
		k.cone(0.35, 0.14, 11.5, Vector3(0.0, fc_y + 5.8, -83.5), "y", 10)
		if lod == 0:
			k.glow(Color("#f4f8ff"), 0.42, false)
			k.ball(0.26, Vector3(0.0, fc_y + 11.7, -83.5), 8)
	var hw_a: float = _hull_half_width(0.055, 0.76, B * 0.5, 4.2, 0.42, 0.56, false, true)
	var z_a: float = _hull_station_z(0.055, 0.76, L, bow_rake, false)
	_bow_anchor(k, -1.0, Vector3(-hw_a, fb + 1.6, z_a), 1.45)
	_bow_anchor(k, 1.0, Vector3(hw_a, fb + 1.6, z_a), 1.45)

	# 7개 대형 벌크 화물 해치
	for i: int in range(7):
		var hz: float = -62.0 + float(i) * 18.0
		var u_h: float = clampf((hz + L * 0.5) / L, 0.08, 0.92)
		var hy: float = _hull_sheer_y(u_h, fb, bow_sh, stn_sh) + 0.18
		var hw: float = 13.8 if i == 0 else 16.4
		var hl: float = 12.6
		if lod >= 2:
			k.paint(Color("#7a372a"), 0.68, 0.20, 0.58)
			k.box(Vector3(hw, 2.2, hl), Vector3(0.0, hy + 1.1, hz), 0.0)
			continue
		k.paint(Color("#4a2d28"), 0.65, 0.25, 0.65)
		k.box(Vector3(hw, 1.85, hl), Vector3(0.0, hy + 0.92, hz), 0.08 if lod == 0 else 0.0)
		k.paint(Color("#7a372a"), 0.68, 0.20, 0.58)
		k.box(Vector3(hw + 0.45, 0.62, hl + 0.35), Vector3(0.0, hy + 2.15, hz), 0.06 if lod == 0 else 0.0)
		if lod == 0:
			k.paint(Color("#363b40"), 0.65, 0.35, 0.62)
			k.box(Vector3(0.32, 0.16, hl + 0.42), Vector3(0.0, hy + 2.50, hz), 0.02)
			for r: int in range(5):
				var rz: float = lerpf(hz - hl * 0.40, hz + hl * 0.40, float(r) / 4.0)
				k.box(Vector3(hw + 0.35, 0.14, 0.24), Vector3(0.0, hy + 2.50, rz), 0.02)
			for s: float in [-1.0, 1.0]:
				for j: int in range(4):
					var bz: float = lerpf(hz - hl * 0.38, hz + hl * 0.38, float(j) / 3.0)
					k.box(Vector3(0.35, 1.55, 0.20), Vector3(s * (hw * 0.5 + 0.12), hy + 0.8, bz), 0.02)

	# 4기의 페데스탈 갑판 기중기 (모두 전방 정렬 거치 — 붐 교차 없음!)
	for cz: float in [-53.0, -17.0, 1.0, 37.0]:
		var u_c: float = clampf((cz + L * 0.5) / L, 0.1, 0.9)
		var cy: float = _hull_sheer_y(u_c, fb, bow_sh, stn_sh) + 0.20
		_deck_crane(k, Vector3(0.0, cy, cz), 9.5, 16.5, -1.0)

	if lod == 0:
		k.steel()
		for s: float in [-1.0, 1.0]:
			_pipe(k, [Vector3(s * 10.6, fb + 0.55, -66.0), Vector3(s * 10.6, fb + 0.55, 56.0)], 0.18, 6)
			_pipe(k, [Vector3(s * 11.1, fb + 0.55, -66.0), Vector3(s * 11.1, fb + 0.55, 56.0)], 0.14, 6)

	_modern_bridge_tower(k, fb + 0.55, 68.5, 19.8, 17.5, 5, 26.8, true, 8.8)
	return k


# ==============================================================================
# 3. ship_1975_container — 1975년대 컨테이너선 (200m)
# ==============================================================================
static func ship_1975_container(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 200.0
	var B: float = 28.0
	var fb: float = 9.0
	var bow_sh: float = 2.8
	var stn_sh: float = 0.6
	var bow_rake: float = 8.4

	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.58, "stern_fullness": 0.62, "transom": true, "mid_full": 3.0,
		"camber": 0.22, "hull_livery": true, "hull_shade": 0.72, "hull_grime": 0.56,
		"wl_grime": 0.88, "boot_grime": 0.94, "deck_wood": false, "deck_color": Color("#464d55"),
		"bulbous_bow": true, "bulb_len": 5.8, "bulb_rad": 2.0,
		"bulwark_h": 1.1, "bulwark_color": Color("#2a323b"), "rail_cap_color": Color("#555a60"),
	})
	_hull_scuppers(k, hull, 14)

	_build_raised_deck(k, hull, 0.0, 0.10, 2.0, Color("#242c34"), Color("#424a52"), false, 0.58)
	var fc_y: float = _hull_sheer_y(0.055, fb, bow_sh, stn_sh) + 2.05
	if lod < 2:
		k.paint(Color("#e8e4d8"), 0.45, 0.10, 0.28)
		k.box(Vector3(11.6, 2.2, 0.55), Vector3(0.0, fc_y + 1.1, -80.5), 0.06)
		k.cone(0.32, 0.14, 12.0, Vector3(0.0, fc_y + 6.0, -93.5), "y", 10)
		k.iron()
		k.box(Vector3(4.8, 1.3, 2.4), Vector3(0.0, fc_y + 0.65, -86.5), 0.08)
	var hw_a: float = _hull_half_width(0.06, 0.78, B * 0.5, 3.0, 0.58, 0.62, false, true)
	var z_a: float = _hull_station_z(0.06, 0.78, L, bow_rake, false)
	_bow_anchor(k, -1.0, Vector3(-hw_a, fb + 1.8, z_a), 1.5)
	_bow_anchor(k, 1.0, Vector3(hw_a, fb + 1.8, z_a), 1.5)

	_modern_bridge_tower(k, fb + 0.45, 54.0, 20.4, 14.2, 6, 28.8, true, 6.8)

	if lod >= 2:
		return k

	var bays: Array = BAYS_1975
	for idx: int in range(bays.size()):
		var b: Array = bays[idx]
		var bz: float = float(b[0])
		var cols: int = int(b[1])
		var u_b: float = clampf((bz + L * 0.5) / L, 0.08, 0.92)
		var by: float = _hull_sheer_y(u_b, fb, bow_sh, stn_sh) + 0.35
		k.paint(Color("#363d45"), 0.65, 0.25, 0.55)
		k.box(Vector3(float(cols) * 2.6 + 0.6, 0.85, 12.6), Vector3(0.0, by + 0.42, bz), 0.0)
		if lod == 0 and idx < 8:
			k.paint(Color("#d8d6ce"), 0.55, 0.35, 0.40)
			k.box(Vector3(float(cols) * 2.5, 0.28, 0.85), Vector3(0.0, by + 4.2, bz + 6.85), 0.0)
			for sx: float in [-float(cols) * 1.15, 0.0, float(cols) * 1.15]:
				k.box(Vector3(0.24, 4.0, 0.24), Vector3(sx, by + 2.2, bz + 6.85), 0.0)
	return k


const BAYS_1975: Array = [
		[-70.5, 4, 3], [-56.8, 6, 4], [-43.1, 8, 4], [-29.4, 9, 5],
		[-15.7, 9, 5], [-2.0, 9, 5], [11.7, 9, 5], [25.4, 9, 5], [39.1, 9, 4],
		[73.5, 8, 4], [87.2, 7, 3],
]


# 배에 실은 컨테이너만. 짐을 내리면 배는 빈 갑판으로 다닌다
static func ship_1975_stack(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var fb: float = 9.0
	if lod >= 2:
		# 먼 거리(LOD 2): 적재 블록 3덩어리로 실루엣 유지 + 삼각형 450 이하
		k.paint(Color("#24527a"), 0.55, 0.2, 0.35)
		k.box(Vector3(16.0, 9.5, 34.0), Vector3(0.0, fb + 6.0, -56.0), 0.0)
		k.paint(Color("#b84b27"), 0.55, 0.2, 0.35)
		k.box(Vector3(23.0, 13.0, 82.0), Vector3(0.0, fb + 7.2, 4.0), 0.0)
		k.paint(Color("#2c6443"), 0.55, 0.2, 0.35)
		k.box(Vector3(19.5, 9.8, 28.0), Vector3(0.0, fb + 5.8, 80.0), 0.0)
		return k

	for idx: int in range(BAYS_1975.size()):
		var b: Array = BAYS_1975[idx]
		var u_b: float = clampf((float(b[0]) + 100.0) / 200.0, 0.08, 0.92)
		_container_bay(k, float(b[0]), _hull_sheer_y(u_b, fb, 2.8, 0.6) + 1.2, int(b[1]), int(b[2]), idx + 3)
	return k


# ==============================================================================
# 4. ship_2000_container — 2000년대 초대형 컨테이너선 (260m, 쌍섬 구조)
# ==============================================================================
static func ship_2000_container(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var L: float = 260.0
	var B: float = 36.0
	var fb: float = 11.2
	var bow_sh: float = 3.2
	var stn_sh: float = 0.7
	var bow_rake: float = 10.5

	var hull: Dictionary = _build_hull(k, {
		"length": L, "beam": B, "draft": -1.5, "freeboard": fb,
		"bow_sheer": bow_sh, "stern_sheer": stn_sh, "bow_rake": bow_rake,
		"bow_flare": 0.62, "stern_fullness": 0.68, "transom": true, "mid_full": 3.4,
		"camber": 0.26, "hull_livery": true, "hull_shade": 0.64, "hull_grime": 0.48,
		"wl_grime": 0.85, "boot_grime": 0.92, "deck_wood": false, "deck_color": Color("#404850"),
		"bulbous_bow": true, "bulb_len": 7.6, "bulb_rad": 2.6,
		"bulwark_h": 1.25, "bulwark_color": Color("#252d36"), "rail_cap_color": Color("#555a60"),
	})
	_hull_scuppers(k, hull, 16)

	_build_raised_deck(k, hull, 0.0, 0.085, 2.4, Color("#1f2832"), Color("#3e464e"), false, 0.50)
	var fc_y: float = _hull_sheer_y(0.05, fb, bow_sh, stn_sh) + 2.45
	if lod < 2:
		k.paint(Color("#efede6"), 0.44, 0.08, 0.24)
		k.box(Vector3(14.5, 2.8, 0.65), Vector3(0.0, fc_y + 1.4, -108.0), 0.06)
		k.cone(0.38, 0.16, 15.0, Vector3(0.0, fc_y + 7.5, -122.0), "y", 10)
		k.iron()
		k.box(Vector3(6.2, 1.5, 3.0), Vector3(0.0, fc_y + 0.75, -114.5), 0.08)
	var hw_a: float = _hull_half_width(0.055, 0.78, B * 0.5, 3.4, 0.62, 0.68, false, true)
	var z_a: float = _hull_station_z(0.055, 0.78, L, bow_rake, false)
	_bow_anchor(k, -1.0, Vector3(-hw_a, fb + 2.2, z_a), 1.8)
	_bow_anchor(k, 1.0, Vector3(hw_a, fb + 2.2, z_a), 1.8)

	_modern_bridge_tower(k, fb + 0.40, 26.0, 24.5, 13.5, 8, 37.2, false)
	k.paint(Color("#e8e6de"), 0.48, 0.08, 0.28)
	k.box(Vector3(13.5, 15.5, 11.5), Vector3(0.0, fb + 8.15, 92.0), 0.08 if lod == 0 else 0.0)
	_modern_funnel(k, Vector3(0.0, fb + 15.8, 92.5), 8.2, 7.6, 10.5)

	if lod >= 2:
		k.paint(Color("#24527a"), 0.55, 0.2, 0.35)
		k.box(Vector3(22.0, 13.5, 42.0), Vector3(0.0, fb + 8.0, -76.0), 0.0)
		k.paint(Color("#b84b27"), 0.55, 0.2, 0.35)
		k.box(Vector3(31.0, 18.0, 68.0), Vector3(0.0, fb + 10.2, -24.0), 0.0)
		k.paint(Color("#c48e2a"), 0.55, 0.2, 0.35)
		k.box(Vector3(30.5, 17.5, 42.0), Vector3(0.0, fb + 10.0, 60.0), 0.0)
		k.paint(Color("#2c6443"), 0.55, 0.2, 0.35)
		k.box(Vector3(24.0, 14.5, 28.0), Vector3(0.0, fb + 8.6, 114.0), 0.0)
		return k

	var bays: Array = [
		[-98.0, 5, 4], [-83.8, 7, 5], [-69.6, 9, 6], [-55.4, 11, 6],
		[-41.2, 12, 7], [-27.0, 12, 7], [-12.8, 12, 7], [1.4, 12, 6],
		[45.5, 12, 7], [59.7, 12, 7], [73.9, 11, 6],
		[108.0, 10, 6], [122.2, 8, 5],
	]
	for idx: int in range(bays.size()):
		var b: Array = bays[idx]
		var bz: float = float(b[0])
		var cols: int = int(b[1])
		var tiers: int = int(b[2])
		var u_b: float = clampf((bz + L * 0.5) / L, 0.06, 0.94)
		var by: float = _hull_sheer_y(u_b, fb, bow_sh, stn_sh) + 0.35
		k.paint(Color("#323942"), 0.65, 0.25, 0.55)
		k.box(Vector3(float(cols) * 2.6 + 0.6, 0.95, 12.6), Vector3(0.0, by + 0.48, bz), 0.0)
		_container_bay(k, bz, by + 0.95, cols, tiers, idx + 11)
		if lod == 0 and idx < 7:
			k.paint(Color("#dcdad2"), 0.52, 0.35, 0.38)
			k.box(Vector3(float(cols) * 2.5, 0.32, 0.95), Vector3(0.0, by + 5.8, bz + 7.1), 0.0)
			for sx: float in [-float(cols) * 1.15, 0.0, float(cols) * 1.15]:
				k.box(Vector3(0.28, 5.6, 0.28), Vector3(sx, by + 3.0, bz + 7.1), 0.0)
	return k
