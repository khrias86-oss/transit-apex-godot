class_name IndustryModels3
extends RefCounted

# 산업 시설 묶음 3: 농장, 목장, 식품, 채석, 시멘트, 제지, 유리, 기계 (1950~1975년대)
# 공용 건축 도우미는 IndustryModels(M)를 쓴다. 부지 48m x 48m, 앞(-Z)이 문.

const M = preload("res://scripts/models/industry_models.gd")
const NAMES: Array = ["ind_farm", "ind_livestock", "ind_food_plant", "ind_quarry", "ind_cement_plant", "ind_paper_mill", "ind_glass_works", "ind_machine_works"]


static func names() -> Array:
	return NAMES


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"ind_farm": _farm(k)
		"ind_livestock": _livestock(k)
		"ind_food_plant": _food(k)
		"ind_quarry": _quarry(k)
		"ind_cement_plant": _cement(k)
		"ind_paper_mill": _paper(k)
		"ind_glass_works": _glass(k)
		"ind_machine_works": _machine(k)
	return k


static func anchors(id: String) -> Dictionary:
	var smoke: Dictionary = {
		"ind_food_plant": [Vector3(17.0, 20.2, 15.0)],
		"ind_cement_plant": [Vector3(-17.0, 32.2, 14.0), Vector3(-2.0, 27.5, 14.0)],
		"ind_paper_mill": [Vector3(18.0, 28.2, 16.0), Vector3(4.0, 11.5, 8.0)],
		"ind_glass_works": [Vector3(15.0, 30.2, 13.0), Vector3(18.8, 30.2, 13.0)],
		"ind_machine_works": [Vector3(18.5, 18.2, 17.0)]
	}
	return {"smoke": smoke.get(id, []), "spin": []}


# ===== 도우미 =====

static func field(k: MeshKit, c: Vector3, size: Vector2, soil: Color, crop: Color, step: float, high: float) -> void:
	M.ground_patch(k, c, size, soil, 0.95)
	if k.lod >= 2:
		k.paint(crop, 0.9, 0.0, 0.2)
		k.box(Vector3(size.x - 0.8, high * 0.6, size.y - 0.8), c + Vector3(0, 0.14 + high * 0.3, 0), 0.0)
		return
	k.paint(crop, 0.92, 0.0, 0.3)
	var gap: float = step if k.lod == 0 else step * 2.0
	var x: float = -size.x * 0.5 + gap * 0.6
	var i: int = 0
	while x < size.x * 0.5 - gap * 0.4:
		var l: float = size.y - 1.0 - 0.5 * float(i % 3)
		_ridge(k, c + Vector3(x, 0.16, 0), gap * 0.36, high * (0.9 + 0.2 * fmod(float(i) * 0.618, 1.0)), l)
		x += gap
		i += 1


static func _ridge(k: MeshKit, c: Vector3, half: float, high: float, l: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, c)
	k.extrude([Vector2(-half, 0.0), Vector2(half, 0.0), Vector2(half * 0.55, high), Vector2(-half * 0.55, high)], -l * 0.5, l * 0.5, 0.4)
	k.xf = keep


# 꺾인 지붕(맨사드) 헛간
static func barn(k: MeshKit, pos: Vector3, w: float, wall_h: float, length: float, wall: Color, roof: Color, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var h: float = w * 0.5
	var knee := Vector2(h * 0.64, wall_h + w * 0.27)
	var top: float = wall_h + w * 0.40
	k.paint(wall, 0.82, 0.0, 0.5)
	k.extrude([Vector2(-h, 0), Vector2(h, 0), Vector2(h, wall_h), knee, Vector2(0, top), Vector2(-knee.x, knee.y), Vector2(-h, wall_h)], -length * 0.5, length * 0.5, 0.3)
	k.paint(roof, 0.7, 0.15, 0.45)
	var lap: float = length * 0.5 + 0.5
	for s: float in [-1.0, 1.0]:
		for seg: Array in [[Vector2(h + 0.35, wall_h - 0.25), knee], [knee, Vector2(0, top)]]:
			var a: Vector2 = seg[0] * Vector2(s, 1)
			var b: Vector2 = seg[1] * Vector2(s, 1)
			var up := Vector2(0, 0.2)
			var ring: Array = [a, b, b + up, a + up] if s < 0.0 else [b, a, a + up, b + up]
			k.extrude(ring, -lap, lap, 0.2)
	if k.lod < 2:
		k.paint(Color("#e9e4d6"), 0.7, 0.0, 0.3)
		for z: float in [-1.0, 1.0]:
			var fz: float = z * (length * 0.5 + 0.05)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.22, wall_h, 0.1), Vector3(s * (h - 0.1), wall_h * 0.5, fz), 0.0)
				k.box(Vector3(0.2, 3.6, 0.1), Vector3(s * 1.9, 1.8, fz), 0.0)
			k.box(Vector3(4.0, 0.2, 0.1), Vector3(0, 3.6, fz), 0.0)
			k.box(Vector3(1.8, 1.8, 0.1), Vector3(0, wall_h + w * 0.13, fz), 0.0)
		k.paint(wall.darkened(0.42), 0.85, 0.0, 0.4)
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(3.6, 3.4, 0.14), Vector3(0, 1.7, z * (length * 0.5 + 0.02)), 0.0)
			k.box(Vector3(1.4, 1.4, 0.14), Vector3(0, wall_h + w * 0.13, z * (length * 0.5 + 0.05)), 0.0)
		k.paint(Color("#b9bfc4"), 0.4, 0.7, 0.3)
		for z: float in [-length * 0.25, length * 0.25]:
			k.lathe([[0.0, 0.42], [0.7, 0.42], [0.72, 0.62], [1.2, 0.06]], Vector3(0, top, z), "y", 10, 0.4)
	k.xf = keep


static func hay_bale(k: MeshKit, p: Vector3, yaw: float) -> void:
	k.paint(Color("#c1a04e"), 0.95, 0.0, 0.35)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.cyl(0.75, 1.3, Vector3(0, 0.75, 0), "x", 14)
	k.xf = keep


static func animal(k: MeshKit, p: Vector3, yaw: float, coat: Color, patch: Color) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.paint(coat, 0.9, 0.0, 0.2)
	k.ball(0.5, Vector3(0, 1.05, 0), 10, Vector3(0.78, 0.86, 1.9))
	k.ball(0.26, Vector3(0, 1.28, -1.18), 8, Vector3(0.8, 0.95, 1.35))
	k.paint(patch, 0.9, 0.0, 0.2)
	k.ball(0.36, Vector3(0.14, 1.22, 0.24), 8, Vector3(0.95, 0.72, 1.2))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.62, 0.62]:
			k.cyl(0.085, 0.75, Vector3(s * 0.24, 0.37, z), "y", 5)
	k.xf = keep


# 평지붕 공장동: 기둥 사이 골판 벽, 띠창, 지붕 난간과 환기구
static func hall(k: MeshKit, pos: Vector3, size: Vector3, wall: Color, trim: Color, bays: int = 6, doors: int = 0, windows: bool = true) -> void:
	k.paint(wall, 0.68, 0.12, 0.32)
	k.box(size, pos + Vector3(0, size.y * 0.5, 0), 0.03)
	k.paint(trim, 0.6, 0.25, 0.3)
	k.box(Vector3(size.x + 0.3, 0.6, size.z + 0.3), pos + Vector3(0, size.y - 0.05, 0), 0.02)
	k.paint(trim.darkened(0.25), 0.9, 0.0, 0.5)
	k.box(Vector3(size.x - 0.7, 0.1, size.z - 0.7), pos + Vector3(0, size.y + 0.27, 0), 0.0)
	if k.lod >= 2:
		return
	k.paint(trim, 0.6, 0.25, 0.35)
	for i: int in range(bays + 1):
		var x: float = pos.x - size.x * 0.5 + size.x * float(i) / float(bays)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.34, size.y, 0.22), Vector3(x, pos.y + size.y * 0.5, pos.z + s * (size.z * 0.5 + 0.06)), 0.0)
	var deep: int = maxi(2, roundi(size.z / 4.5))
	for i: int in range(deep + 1):
		var z: float = pos.z - size.z * 0.5 + size.z * float(i) / float(deep)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.22, size.y, 0.34), Vector3(pos.x + s * (size.x * 0.5 + 0.06), pos.y + size.y * 0.5, z), 0.0)
	if windows and k.lod == 0:
		for i: int in range(deep):
			for s: float in [-1.0, 1.0]:
				M.window_recess_x(k, s, pos.x + s * size.x * 0.5, pos.y + size.y * 0.62, pos.z - size.z * 0.5 + size.z * (float(i) + 0.5) / float(deep), size.z / float(deep) - 1.0, size.y * 0.24)
	var bw: float = size.x / float(bays)
	for i: int in range(bays):
		var x: float = pos.x - size.x * 0.5 + bw * (float(i) + 0.5)
		if i < doors:
			M.industrial_door_z(k, Vector3(x, pos.y, pos.z - size.z * 0.5), -1.0, minf(3.8, bw - 0.7), minf(4.2, size.y - 1.2))
		elif windows:
			M.window_recess_z(k, -1.0, x, pos.y + size.y * 0.62, pos.z - size.z * 0.5, bw - 0.9, size.y * 0.26)
		if windows and k.lod == 0:
			M.window_recess_z(k, 1.0, x, pos.y + size.y * 0.62, pos.z + size.z * 0.5, bw - 0.9, size.y * 0.26)
	for i: int in range(bays):
		if i % 2 == 0 or k.lod == 0:
			roof_unit(k, Vector3(pos.x - size.x * 0.5 + bw * (float(i) + 0.5), pos.y + size.y + 0.3, pos.z + (float(i % 3) - 1.0) * size.z * 0.24), i)


static func roof_unit(k: MeshKit, p: Vector3, i: int) -> void:
	k.paint(Color("#a9b0b5"), 0.5, 0.45, 0.3)
	if i % 2 == 0:
		k.box(Vector3(2.0, 1.0, 1.5), p + Vector3(0, 0.55, 0), 0.03)
		k.paint(Color("#34393e"), 0.8, 0.2, 0.3)
		k.cyl(0.5, 0.1, p + Vector3(0.35, 1.08, 0), "y", 12)
	else:
		k.lathe([[0.0, 0.32], [0.9, 0.32], [0.92, 0.6], [1.35, 0.1]], p, "y", 10, 0.4)


static func lamps(k: MeshKit, r: float = 21.0) -> void:
	for s: Array in [[-1.0, -1.0, 0.25], [1.0, -1.0, -0.25], [-1.0, 1.0, 0.75], [1.0, 1.0, -0.75]]:
		M.lamp_post(k, Vector3(float(s[0]) * r, 0.14, float(s[1]) * r), 9.0, PI * float(s[2]))


# ===== 농장: 붉은 헛간, 곡물 저장탑, 살림집, 풍차, 밭 =====
static func _farm(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#6f7f45"), Color("#55622f"))
	field(k, Vector3(-11.0, 0, -11.5), Vector2(24.0, 23.0), Color("#6b5136"), Color("#c2a04a"), 0.95, 0.75)
	field(k, Vector3(13.0, 0, -14.0), Vector2(20.0, 18.0), Color("#5b452f"), Color("#5d8a35"), 1.3, 0.55)
	M.ground_patch(k, Vector3(6.0, 0, 11.0), Vector2(34.0, 22.0), Color("#8a7654"), 0.95)
	barn(k, Vector3(-3.0, 0.14, 13.0), 11.0, 5.0, 17.0, Color("#9c3328"), Color("#5c6268"), PI * 0.5)
	M.silo(k, Vector3(9.5, 0.14, 15.5), 2.3, 13.0, Color("#b9bcb8"), true)
	M.silo(k, Vector3(14.6, 0.14, 15.5), 2.3, 10.5, Color("#c9cdd0"), true)
	M.gabled_hall(k, Vector3(17.5, 0.14, 4.0), 6.5, 3.4, 2.3, 8.5, Color("#ece6d6"), Color("#5d4a40"), false, 0.0, true)
	k.paint(M.C_BRICK, 0.8, 0.0, 0.4)
	k.box(Vector3(0.8, 3.0, 0.8), Vector3(18.6, 6.0, 5.5), 0.02)
	if k.lod >= 2:
		return
	# 물 긷는 풍차
	var w := Vector3(-18.5, 0.14, 13.5)
	M.truss_tower(k, w, 2.6, 0.8, 10.0, 4, Color("#8b9196"))
	k.paint(Color("#c8ced2"), 0.4, 0.6, 0.3)
	k.cyl(0.3, 1.2, w + Vector3(0, 10.4, 0), "z", 8)
	for i: int in range(12):
		var a: float = TAU * float(i) / 12.0
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.BACK, a), w + Vector3(0, 10.4, -0.7))
		k.box(Vector3(0.42, 1.25, 0.05), Vector3(0, 1.05, 0), 0.0)
		k.xf = keep
	k.livery(1, 0.45, 0.1, 0.3)
	k.box(Vector3(0.06, 0.9, 1.6), w + Vector3(0, 10.4, 1.6), 0.0)
	for i: int in range(9 if k.lod == 0 else 4):
		if i < 5:
			hay_bale(k, Vector3(-14.0 + float(i) * 1.9, 0.14, 4.0), PI * 0.5)
		else:
			hay_bale(k, Vector3(-13.0 + float(i - 5) * 1.9, 1.45, 4.0), PI * 0.5)
	_tractor(k, Vector3(6.0, 0.16, 5.0), 0.7)
	M.fence_perimeter(k, 24.0, 24.0, 4.0, 1.3, Color("#7b5a3a"), true)
	for p: Vector3 in [Vector3(21.5, 0.14, 11.0), Vector3(21.0, 0.14, 19.5), Vector3(-21.0, 0.14, 20.5)]:
		M.tree_pine(k, p, 6.5, Color("#3f6a30"))


static func _tractor(k: MeshKit, p: Vector3, yaw: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.livery(1, 0.4, 0.1, 0.35)
	k.box(Vector3(0.9, 0.8, 2.0), Vector3(0, 1.2, -0.8), 0.06)
	k.box(Vector3(1.5, 0.12, 1.2), Vector3(0, 1.75, 0.7), 0.02)
	k.iron()
	k.cyl(0.05, 1.0, Vector3(0.2, 2.0, -1.0), "y", 6)
	k.box(Vector3(0.6, 0.5, 0.6), Vector3(0, 1.3, 0.6), 0.04)
	k.rubber()
	for s: float in [-1.0, 1.0]:
		k.cyl(0.82, 0.42, Vector3(s * 0.85, 0.82, 0.75), "x", 18, 0.06)
		k.cyl(0.45, 0.28, Vector3(s * 0.62, 0.45, -1.4), "x", 14, 0.04)
	k.livery(2, 0.4, 0.2, 0.3)
	for s: float in [-1.0, 1.0]:
		k.cyl(0.42, 0.46, Vector3(s * 0.85, 0.82, 0.75), "x", 12)
	k.xf = keep


# ===== 목장: 긴 축사, 울타리 방목지, 물통 =====
static func _livestock(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#67803e"), Color("#4f612c"))
	M.ground_patch(k, Vector3(0, 0, 12.0), Vector2(44.0, 20.0), Color("#8b7757"), 0.95)
	barn(k, Vector3(-9.0, 0.14, 15.0), 9.5, 4.2, 22.0, Color("#e4dfd1"), Color("#7b3a30"), PI * 0.5)
	M.gabled_hall(k, Vector3(12.0, 0.14, 15.0), 9.0, 3.6, 2.2, 15.0, Color("#8f6d49"), Color("#6a7177"), false, PI * 0.5, true)
	M.silo(k, Vector3(20.5, 0.14, 8.5), 1.8, 9.0, Color("#3f6f9b"), true)
	if k.lod >= 2:
		return
	for z: float in [-7.5, 3.5]:
		_rails(k, Vector3(-22.5, 0.14, z), Vector3(22.5, 0.14, z))
	for x: float in [-7.0, 8.0]:
		_rails(k, Vector3(x, 0.14, -22.5), Vector3(x, 0.14, 3.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i: int in range(20 if k.lod == 0 else 9):
		var pen: float = [-14.7, 0.5, 15.2][i % 3]
		var brown: bool = i % 4 == 1
		animal(k, Vector3(pen + rng.randf_range(-5.4, 5.4), 0.14, rng.randf_range(-20.5, 1.6)), rng.randf_range(0, TAU), Color("#6e4329") if brown else Color("#e9e5dc"), Color("#4c2c1a") if brown else Color("#23211f"))
	k.paint(Color("#8d959b"), 0.5, 0.6, 0.4)
	for x: float in [-14.0, 1.0, 15.0]:
		k.box(Vector3(3.2, 0.7, 1.0), Vector3(x, 0.5, 2.0), 0.03)
	k.paint(Color("#2c5970"), 0.08, 0.0, 0.0)
	for x: float in [-14.0, 1.0, 15.0]:
		k.box(Vector3(3.0, 0.04, 0.8), Vector3(x, 0.86, 2.0), 0.0)
	for i: int in range(6):
		hay_bale(k, Vector3(2.0 + float(i % 3) * 1.6, 0.14 if i < 3 else 1.5, 7.5), 0.0)
	M.fence_perimeter(k, 24.0, 24.0, 4.0, 1.3, Color("#8a6a45"), true)


static func _rails(k: MeshKit, a: Vector3, b: Vector3) -> void:
	k.wood(Color("#8a6a45"))
	var n: int = maxi(2, int(a.distance_to(b) / (2.6 if k.lod == 0 else 5.2)))
	for i: int in range(n + 1):
		k.box(Vector3(0.16, 1.3, 0.16), a.lerp(b, float(i) / float(n)) + Vector3(0, 0.65, 0), 0.0)
	var mid: Vector3 = (a + b) * 0.5
	for y: float in [0.55, 1.1]:
		k.box(Vector3(maxf(0.07, absf(b.x - a.x)), 0.12, maxf(0.07, absf(b.z - a.z))), mid + Vector3(0, y, 0), 0.0)


# ===== 식품 공장: 흰 공장동, 곡물 저장탑 줄, 탱크, 냉각탑 =====
static func _food(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0)
	M.ground_patch(k, Vector3(0, 0, -15.0), Vector2(44.0, 15.0), M.C_ASPHALT, 0.9)
	hall(k, Vector3(-6.0, 0.14, 4.0), Vector3(30.0, 8.0, 18.0), Color("#e6e3da"), Color("#8f5a35"), 7, 4)
	k.livery(1, 0.4, 0.1, 0.2)
	k.box(Vector3(30.3, 1.0, 0.1), Vector3(-6.0, 7.2, -5.2), 0.0)
	k.paint(Color("#c9bfa7"), 0.7, 0.0, 0.3)
	k.box(Vector3(9.0, 13.5, 9.0), Vector3(-15.5, 6.8, 17.0), 0.04)
	for i: int in range(4):
		M.silo(k, Vector3(-7.6 + float(i) * 4.4, 0.14, 18.5), 2.05, 15.0, Color("#d5d2c8"), true)
	M.chimney(k, Vector3(17.0, 0.14, 15.0), 1.15, 0.65, 20.0, true, false)
	if k.lod >= 2:
		return
	k.paint(Color("#a9adb0"), 0.5, 0.4, 0.3)
	k.box(Vector3(20.0, 1.2, 2.2), Vector3(-3.0, 16.7, 18.5), 0.02)
	for i: int in range(3):
		k.paint(Color("#d9dee1"), 0.22, 0.9, 0.12)
		k.lathe([[0.9, 0.4], [1.7, 1.35], [6.6, 1.35], [7.3, 0.2]], Vector3(13.5 + float(i) * 3.3, 0.14, 2.0), "y", 18, 0.5)
		k.steel()
		for a: float in [0.6, 2.2, 3.8, 5.4]:
			k.cyl(0.08, 1.7, Vector3(13.5 + float(i) * 3.3 + cos(a), 0.95, 2.0 + sin(a)), "y", 5)
	M.smooth_pipe(k, [Vector3(9.0, 5.0, 2.0), Vector3(12.0, 7.9, 2.0), Vector3(20.2, 7.9, 2.0)], 0.14, 0.4, 7)
	for y: float in [3.2, 6.4, 9.6, 12.0]:
		for x: float in [-17.6, -13.4]:
			M.window_recess_z(k, 1.0, x, y, 21.5, 1.8, 1.3)
	k.paint(Color("#efece2"), 0.6, 0.1, 0.25)
	k.box(Vector3(5.0, 3.2, 4.0), Vector3(17.5, 1.7, 9.0), 0.04)
	for i: int in range(6 if k.lod == 0 else 3):
		k.wood(M.C_WOOD_LIGHT)
		k.box(Vector3(1.7, 1.3, 1.7), Vector3(11.0 + float(i % 3) * 2.3, 0.8, -7.0 - float(i / 3) * 2.3), 0.03)
	M.fence_perimeter(k, 24.0, 24.0, 7.0, 2.0)
	lamps(k)


# ===== 채석장: 계단식 돌벽, 파쇄기, 컨베이어, 돌 더미 =====
static func _quarry(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#a39c8d"), Color("#8b8475"))
	# 뒤쪽 세 단의 깎인 돌벽
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for lv: int in range(3):
		rock_step(k, rng, 0.1 + float(lv) * 3.4, 3.4, 9.0 + float(lv) * 5.0, Color("#a89f8b").darkened(0.06 * float(lv % 2)))
	M.cargo_pile(k, Vector3(-15.0, 0.14, -12.0), Vector2(11.0, 10.0), 5.0, Color("#bfb8a8"), 5, false)
	M.cargo_pile(k, Vector3(0.5, 0.14, -14.5), Vector2(9.0, 8.5), 4.0, Color("#8f897c"), 8, false)
	k.paint(Color("#c08a2b"), 0.55, 0.3, 0.5)
	k.box(Vector3(5.0, 5.0, 5.0), Vector3(12.5, 6.0, 1.0), 0.05)
	if k.lod >= 2:
		return
	k.paint(M.C_STEEL_DARK, 0.6, 0.5, 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0.4, 3.6, 0.4), Vector3(12.5 + x * 2.1, 1.9, 1.0 + z * 2.1), 0.02)
	k.lathe([[8.4, 2.2], [10.4, 3.2]], Vector3(12.5, 0.14, 1.0), "y", 4, 0.2, false)
	k.lathe([[8.4, 2.05], [10.4, 3.05]], Vector3(12.5, 0.14, 1.0), "y", 4, 0.2, false, true)
	M.conveyor(k, Vector3(10.0, 3.2, 0.0), Vector3(-13.5, 6.4, -11.0), 1.3, false, 3)
	M.conveyor(k, Vector3(12.0, 3.2, -1.5), Vector3(2.0, 5.2, -13.5), 1.3, false, 2)
	_excavator(k, Vector3(-9.0, 0.16, 3.5), 2.6)
	_excavator(k, Vector3(-2.0, 3.65, 12.0), 0.5)
	k.paint(Color("#d8d3c6"), 0.7, 0.05, 0.35)
	k.box(Vector3(6.0, 2.8, 2.6), Vector3(18.5, 1.55, -18.5), 0.04)
	for x: float in [16.8, 18.5, 20.2]:
		M.window_recess_z(k, -1.0, x, 1.8, -19.8, 1.0, 0.9)
	for i: int in range(22 if k.lod == 0 else 8):
		k.paint(Color("#a59d8c").darkened(rng.randf_range(0, 0.2)), 0.93, 0.0, 0.4)
		var s: float = rng.randf_range(0.4, 1.3)
		k.at(Vector3(rng.randf_range(-22.0, 8.0), 0.14 + s * 0.3, rng.randf_range(-5.5, 7.5)), Vector3(rng.randf(), rng.randf() * 6.0, rng.randf()))
		k.box(Vector3(s, s * 0.8, s * 1.1), Vector3.ZERO, 0.1)
		k.home()
	lamps(k)


# 깎인 돌벽 한 단: 들쭉날쭉한 앞면과 윗면
static func rock_step(k: MeshKit, rng: RandomNumberGenerator, y0: float, high: float, edge: float, col: Color) -> void:
	var n: int = 26 if k.lod == 0 else (13 if k.lod == 1 else 5)
	var rows: int = 3 if k.lod == 0 else (2 if k.lod == 1 else 1)
	var grid: Array = []
	for i: int in range(n + 1):
		var line: Array = []
		var bay: float = sin(float(i) / float(n) * 9.0 + y0) * 1.1
		for r: int in range(rows + 1):
			var f: float = float(r) / float(rows)
			line.append(Vector3(-24.0 + 48.0 * float(i) / float(n), y0 + high * f, edge + bay + f * 0.9 + rng.randf_range(-0.55, 0.55) * (0.4 if r == 0 else 1.0)))
		line.append(Vector3(line[rows].x, y0 + high, 24.0))
		grid.append(line)
	for i: int in range(n):
		k.paint(col.darkened(rng.randf_range(0.0, 0.22)), 0.95, 0.0, 0.5)
		for r: int in range(rows + 1):
			k.quad(grid[i + 1][r], grid[i + 1][r + 1], grid[i][r + 1], grid[i][r])
	k.paint(col.darkened(0.2), 0.95, 0.0, 0.5)
	for s: float in [-1.0, 1.0]:
		var e: Array = grid[n] if s > 0.0 else grid[0]
		var back := Vector3(e[0].x, y0, 24.0)
		if s > 0.0:
			k.quad(back, e[rows + 1], e[rows], e[0])
		else:
			k.quad(e[0], e[rows], e[rows + 1], back)
	k.quad(Vector3(-24, y0, 24), Vector3(-24, y0 + high, 24), Vector3(24, y0 + high, 24), Vector3(24, y0, 24))


static func _excavator(k: MeshKit, p: Vector3, yaw: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.rubber()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.6, 0.9, 4.0), Vector3(s * 1.25, 0.45, 0), 0.2)
	k.paint(Color("#d39a1f"), 0.45, 0.2, 0.45)
	k.box(Vector3(2.8, 1.5, 3.4), Vector3(0, 1.9, 0.6), 0.12)
	k.box(Vector3(1.0, 1.5, 1.6), Vector3(-0.8, 2.9, -0.9), 0.08)
	k.lit_glass()
	k.box(Vector3(0.85, 0.9, 0.06), Vector3(-0.8, 3.1, -1.72), 0.0)
	k.paint(Color("#d39a1f"), 0.45, 0.2, 0.45)
	k.tube([Vector3(0.5, 2.2, -0.8), Vector3(0.5, 5.2, -3.2), Vector3(0.5, 4.6, -4.6)], 0.28, 6)
	k.tube([Vector3(0.5, 5.0, -4.2), Vector3(0.5, 1.8, -6.2)], 0.2, 6)
	k.iron()
	k.box(Vector3(1.2, 0.9, 1.0), Vector3(0.5, 1.3, -6.2), 0.08)
	k.xf = keep


# ===== 시멘트 공장: 기울어진 회전 가마, 예열탑, 저장탑 넷 =====
static func _cement(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#9a9890"), M.C_CONCRETE_DARK)
	k.paint(Color("#a8a59b"), 0.75, 0.15, 0.5)
	k.at(Vector3(3.0, 6.2, 14.0), Vector3(0, 0, 0.055))
	k.cyl(1.85, 30.0, Vector3.ZERO, "x", 24)
	if k.lod < 2:
		k.paint(M.C_STEEL_DARK, 0.5, 0.6, 0.45)
		for x: float in [-11.0, -2.0, 7.5]:
			k.cyl(2.2, 0.8, Vector3(x, 0, 0), "x", 24)
	k.home()
	k.paint(M.C_CONCRETE, 0.85, 0.0, 0.45)
	for x: float in [-8.0, 1.0, 10.5]:
		k.box(Vector3(2.2, 4.2 + (x + 8.0) * 0.05, 3.6), Vector3(x, 2.2, 14.0), 0.05)
	for y: float in [6.5, 13.0, 19.5, 25.5]:
		k.paint(Color("#b9b6ab"), 0.8, 0.0, 0.4)
		k.box(Vector3(8.4, 0.5, 8.4), Vector3(-17.0, y, 14.0), 0.02)
	k.paint(Color("#8f959a"), 0.55, 0.4, 0.45)
	if k.lod >= 2:
		k.box(Vector3(5.5, 26.0, 5.5), Vector3(-17.0, 13.0, 14.0), 0.0)
	else:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				k.box(Vector3(0.6, 26.0, 0.6), Vector3(-17.0 + x * 3.7, 13.1, 14.0 + z * 3.7), 0.02)
		for i: int in range(3):
			var c := Vector3(-17.0 + (0.9 if i % 2 == 0 else -0.9), 7.2 + float(i) * 6.4, 14.0)
			k.paint(Color("#c0b9a8"), 0.6, 0.25, 0.5)
			k.lathe([[0.0, 0.45], [2.6, 1.9], [4.8, 1.9], [5.2, 0.9]], c, "y", 16, 0.5)
			M.smooth_pipe(k, [c + Vector3(0, 5.2, 0), c + Vector3(0, 6.1, 0), c + Vector3(-1.8 if i % 2 == 0 else 1.8, 6.6, 0)], 0.6, 0.6, 9)
		M._fence_span(k, Vector3(-21.0, 25.7, 9.9), Vector3(-12.9, 25.7, 9.9), 1.1, 2.0, M.C_SAFETY_Y, false)
		M._fence_span(k, Vector3(-12.9, 25.7, 9.9), Vector3(-12.9, 25.7, 18.1), 1.1, 2.0, M.C_SAFETY_Y, false)
	M.chimney(k, Vector3(-17.0, 25.6, 14.0), 0.9, 0.7, 6.4, false, true)
	for i: int in range(4):
		M.silo(k, Vector3(-16.5 + float(i) * 6.2, 0.14, -4.0), 2.9, 18.0, Color("#c4c1b6"), false)
	k.paint(Color("#8b9196"), 0.55, 0.3, 0.4)
	k.box(Vector3(24.0, 2.6, 3.4), Vector3(-7.2, 19.6, -4.0), 0.03)
	M.gabled_hall(k, Vector3(15.5, 0.14, -1.0), 11.0, 6.0, 2.6, 15.0, Color("#9aa1a5"), Color("#6d7479"), true, 0.0, true)
	if k.lod >= 2:
		return
	M.cargo_pile(k, Vector3(16.0, 0.14, -15.5), Vector2(10.0, 7.0), 3.8, Color("#c8c1b0"), 3, true)
	M.conveyor(k, Vector3(11.0, 5.0, -14.0), Vector3(3.5, 19.0, -5.0), 1.5, true, 2)
	M.smooth_pipe(k, [Vector3(-13.0, 8.0, 14.0), Vector3(-10.0, 9.5, 12.0), Vector3(-7.0, 17.0, 1.0), Vector3(-7.0, 19.0, -2.4)], 0.5, 1.2, 9)
	k.livery(1, 0.45, 0.1, 0.3)
	k.box(Vector3(24.1, 0.8, 0.1), Vector3(-7.2, 19.8, -5.75), 0.0)
	M.rail_spur(k, Vector3(-23.0, 0.14, -11.0), Vector3(9.0, 0.14, -11.0))
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.0)
	lamps(k)


# ===== 제지 공장: 긴 초지기동, 통나무 더미, 약품 탑, 종이 롤 =====
static func _paper(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0)
	hall(k, Vector3(-3.0, 0.14, 8.0), Vector3(38.0, 9.5, 14.0), Color("#7e9a8c"), Color("#3f5148"), 9, 2)
	k.paint(Color("#9cb0a5"), 0.65, 0.1, 0.35)
	k.box(Vector3(9.0, 17.0, 9.0), Vector3(-15.0, 8.6, 18.5 - 0.2), 0.04)
	for i: int in range(3):
		k.paint(Color("#c9cfcb"), 0.45, 0.45, 0.35)
		k.lathe([[0.0, 1.9], [11.0 - float(i) * 2.0, 1.9], [12.2 - float(i) * 2.0, 0.5]], Vector3(-5.5 + float(i) * 5.0, 0.14, 19.5), "y", 20, 0.5)
	M.chimney(k, Vector3(18.0, 0.14, 16.0), 1.5, 0.85, 28.0, false, true)
	# 통나무 더미
	var rows: int = 5 if k.lod == 0 else (3 if k.lod == 1 else 1)
	for s: int in range(2):
		for r: int in range(rows):
			for i: int in range(9 - r if k.lod < 2 else 1):
				k.wood(Color("#8d6a45") if (i + r) % 3 else Color("#76563a"))
				if k.lod >= 2:
					k.box(Vector3(6.0, 3.0, 7.0), Vector3(-15.0 + float(s) * 9.0, 1.6, -13.0), 0.0)
				else:
					k.cyl(0.38, 6.0, Vector3(-15.0 + float(s) * 9.0, 0.55 + float(r) * 0.68, -16.0 + (float(i) + float(r) * 0.5) * 0.8), "x", 7)
	if k.lod >= 2:
		return
	M.gantry_crane(k, Vector3(-10.5, 0.14, -13.0), 21.0, 9.0, 0.0, Color("#c9912b"), 0.0, 2.0)
	M.conveyor(k, Vector3(-2.0, 1.2, -9.5), Vector3(-15.0, 16.0, 13.5), 1.5, true, 2)
	for i: int in range(8 if k.lod == 0 else 4):
		k.paint(Color("#eceae2"), 0.8, 0.0, 0.12)
		k.cyl(0.95, 2.2, Vector3(9.0 + float(i % 4) * 2.4, 1.25, -13.0 - float(i / 4) * 2.4), "y", 18, 0.05)
		k.paint(Color("#6b4a2f"), 0.8, 0.0, 0.2)
		k.cyl(0.16, 2.24, Vector3(9.0 + float(i % 4) * 2.4, 1.25, -13.0 - float(i / 4) * 2.4), "y", 8)
	k.paint(Color("#5c5f5d"), 0.8, 0.1, 0.4)
	k.cyl(4.6, 1.4, Vector3(17.5, 0.85, 3.0), "y", 28)
	k.paint(Color("#4d6a5e"), 0.12, 0.0, 0.1)
	k.cyl(4.3, 0.06, Vector3(17.5, 1.58, 3.0), "y", 28)
	k.steel()
	k.box(Vector3(9.4, 0.3, 0.7), Vector3(17.5, 2.1, 3.0), 0.02)
	k.livery(1, 0.4, 0.1, 0.25)
	k.box(Vector3(38.3, 1.0, 0.1), Vector3(-3.0, 8.4, 0.75), 0.0)
	M.pipe_rack(k, Vector3(6.0, 0.14, 19.5), Vector3(17.0, 0.14, 19.5), 5.0, 3)
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.0)
	lamps(k)


# ===== 유리 공장: 쌍둥이 굴뚝, 뜨거운 가마동, 모래 더미, 유리판 =====
static func _glass(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0)
	M.gabled_hall(k, Vector3(-6.0, 0.14, 10.0), 17.0, 10.0, 4.0, 27.0, Color("#7d8a96"), Color("#46505a"), true, PI * 0.5, true)
	hall(k, Vector3(-6.0, 0.14, -5.0), Vector3(30.0, 6.2, 11.0), Color("#c7d3da"), Color("#36617f"), 7, 2)
	for x: float in [15.0, 18.8]:
		M.chimney(k, Vector3(x, 0.14, 13.0), 1.15, 0.7, 30.0, x < 16.0, x > 16.0)
	for i: int in range(3):
		M.silo(k, Vector3(12.8 + float(i) * 3.9, 0.14, 4.5), 1.75, 11.0, Color("#d7dadb"), true)
	if k.lod >= 2:
		return
	k.glow(Color("#ff8a2a"), 0.9)
	for x: float in [-15.0, -9.0, -3.0, 3.0]:
		k.box(Vector3(2.6, 1.4, 0.12), Vector3(x, 7.4, 1.36), 0.0)
	M.smooth_pipe(k, [Vector3(7.0, 7.0, 13.0), Vector3(11.0, 9.0, 13.0), Vector3(15.0, 9.0, 13.0), Vector3(18.8, 9.0, 13.0)], 0.75, 0.9, 10)
	M.cargo_pile(k, Vector3(14.0, 0.14, -7.5), Vector2(8.0, 7.0), 3.4, Color("#d9ccaa"), 9, true)
	for i: int in range(6 if k.lod == 0 else 3):
		k.wood(M.C_WOOD_DARK)
		k.box(Vector3(2.6, 0.25, 1.5), Vector3(-17.0 + float(i) * 4.0, 0.3, -15.5), 0.0)
		k.paint(Color("#6fa8b8"), 0.05, 0.1, 0.0)
		for j: int in range(4):
			k.at(Vector3(-17.0 + float(i) * 4.0, 1.4, -15.9 + float(j) * 0.26), Vector3(0.12, 0, 0))
			k.box(Vector3(2.4, 2.0, 0.05), Vector3.ZERO, 0.0)
			k.home()
	k.livery(1, 0.4, 0.1, 0.2)
	k.box(Vector3(30.3, 0.8, 0.1), Vector3(-6.0, 5.4, -10.72), 0.0)
	M.ground_patch(k, Vector3(0, 0, -20.0), Vector2(44.0, 6.0), M.C_ASPHALT, 0.9)
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.0)
	lamps(k)


# ===== 기계 공장: 톱날 지붕, 시험장 문형 기중기, 완성된 기계 =====
static func _machine(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0)
	M.sawtooth_hall(k, Vector3(-7.0, 0.14, 9.0), 29.0, 7.6, 3.2, 24.0, 5, Color("#6f7f8d"), Color("#3a434c"))
	hall(k, Vector3(15.5, 0.14, 9.0), Vector3(12.0, 10.5, 13.0), Color("#b8c0c6"), Color("#4a5560"), 4, 0)
	M.chimney(k, Vector3(18.5, 0.14, 19.0 - 2.0), 0.9, 0.6, 18.0, false, true)
	if k.lod >= 2:
		k.paint(Color("#cf9a2c"), 0.5, 0.2, 0.3)
		k.box(Vector3(30.0, 0.9, 1.2), Vector3(-6.0, 9.4, -13.0), 0.0)
		return
	M.ground_patch(k, Vector3(-4.0, 0, -13.0), Vector2(36.0, 15.0), Color("#7b7e7c"), 0.88)
	M.gantry_crane(k, Vector3(-6.0, 0.14, -13.0), 29.0, 10.0, 0.0, Color("#cf9a2c"), 0.0, -5.0)
	for i: int in range(4 if k.lod == 0 else 2):
		var p := Vector3(-16.0 + float(i) * 6.6, 0.3, -14.0)
		k.wood()
		k.box(Vector3(4.4, 0.3, 2.6), p, 0.0)
		k.livery(1 + i % 2, 0.35, 0.2, 0.2)
		k.box(Vector3(2.6, 1.7, 1.6), p + Vector3(-0.5, 1.0, 0), 0.1)
		k.cyl(0.75, 1.5, p + Vector3(1.3, 1.1, 0), "x", 18, 0.06)
		k.bright_steel()
		k.cyl(0.18, 0.9, p + Vector3(2.3, 1.1, 0), "x", 10)
		k.cyl(0.5, 0.3, p + Vector3(-0.8, 2.0, 0), "y", 14)
	for i: int in range(5 if k.lod == 0 else 2):
		k.steel()
		k.box(Vector3(7.0, 0.32, 0.4), Vector3(16.5, 0.35 + float(i % 3) * 0.4, -9.0 - float(i) * 0.7), 0.02)
	_excavator(k, Vector3(14.5, 0.16, -17.0), 0.9)
	for x: float in [-17.5, -10.5, -3.5]:
		M.industrial_door_z(k, Vector3(x, 0.14, -3.0), -1.0, 4.6, 5.0)
	k.livery(1, 0.4, 0.1, 0.2)
	k.box(Vector3(29.2, 0.8, 0.14), Vector3(-7.0, 7.0, -3.1), 0.0)
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.0)
	lamps(k)
