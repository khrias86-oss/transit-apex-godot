class_name SpaceModels
extends RefCounted

# 달·화성 기지: 거주 시설, 우주 산업, 여압 열차와 탐사차, 도약선, 발사장.
# 실제로 지을 법한 모양을 따른다: 흙을 덮은 돔, 압력 용기, 금빛 단열재, 방열판, 태양전지.

const M = preload("res://scripts/models/industry_models.gd")
const WHITE := Color("#dcdfe0")
const GREY := Color("#8f9599")
const DARK := Color("#2a2e33")
const FOIL := Color("#c08a35")
const DUST := Color("#8d8a84")
const ORANGE := Color("#c9682a")
const TOWN: Array = ["colony_dome_a", "colony_dome_b", "colony_tube", "colony_hub", "colony_tower", "colony_landing", "colony_garden"]
const WORKS: Array = ["ind_ice_mine", "ind_regolith_mine", "ind_oxygen_plant", "ind_moon_foundry", "ind_habitat_yard", "ind_hydroponics", "ind_helium_works"]
const CRAFT: Array = ["space_loco", "space_car", "space_tank", "space_flat", "rover_hauler", "space_hopper", "space_platform_seg", "space_port"]


static func names() -> Array:
	return TOWN + WORKS + CRAFT


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"colony_dome_a": _dome_a(k)
		"colony_dome_b": _dome_b(k)
		"colony_tube": _tube_home(k)
		"colony_hub": _hub(k)
		"colony_tower": _tower(k)
		"colony_landing": _landing(k)
		"colony_garden": _garden(k)
		"ind_ice_mine": _ice(k)
		"ind_regolith_mine": _regolith(k)
		"ind_oxygen_plant": _oxygen(k)
		"ind_moon_foundry": _foundry(k)
		"ind_habitat_yard": _yard(k)
		"ind_hydroponics": _hydro(k)
		"ind_helium_works": _helium(k)
		"space_loco": _loco(k)
		"space_car": _car(k)
		"space_tank": _tank(k)
		"space_flat": _flat(k)
		"rover_hauler": _rover(k)
		"space_hopper": _hopper(k)
		"space_platform_seg": _platform(k)
		"space_port": _port(k)
	return k


# ===== 도우미 =====

static func dome(k: MeshKit, c: Vector3, r: float, high: float, n: int = 32) -> void:
	var prof: Array = []
	var steps: int = 9 if k.lod == 0 else (5 if k.lod == 1 else 3)
	for i: int in range(steps + 1):
		var a: float = PI * 0.5 * float(i) / float(steps)
		prof.append([sin(a) * high, maxf(0.01, cos(a) * r)])
	k.lathe(prof, c, "y", n, 0.7, false)


# 돔 위의 골조. 세로 갈비와 가로 띠
static func ribs(k: MeshKit, c: Vector3, r: float, high: float, n: int, bands: int, w: float = 0.07) -> void:
	if k.lod > 0:
		return
	for i: int in range(n):
		var a: float = TAU * float(i) / float(n)
		var pts: Array = []
		for j: int in range(8):
			var e: float = PI * 0.5 * float(j) / 7.0
			pts.append(c + Vector3(cos(a) * cos(e) * (r + 0.03), sin(e) * (high + 0.03), sin(a) * cos(e) * (r + 0.03)))
		k.tube(pts, w, 4)
	for b: int in range(bands):
		var e: float = PI * 0.5 * float(b + 1) / float(bands + 1.6)
		k.lathe([[-w, cos(e) * r + 0.02], [-w, cos(e) * r + 0.1], [w, cos(e) * r + 0.08], [w, cos(e) * r], [-w, cos(e) * r + 0.02]], c + Vector3(0, sin(e) * high, 0), "y", 28, 0.3, false)


# 누운 압력 용기. axis x 또는 z
static func can(k: MeshKit, c: Vector3, r: float, length: float, axis: String, n: int = 22) -> void:
	var h: float = length * 0.5
	k.lathe([[-h, r * 0.35], [-h + r * 0.16, r * 0.72], [-h + r * 0.45, r], [h - r * 0.45, r], [h - r * 0.16, r * 0.72], [h, r * 0.35]], c, axis, n, 0.7)


static func airlock(k: MeshKit, p: Vector3, yaw: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.paint(WHITE, 0.5, 0.15, 0.35)
	k.box(Vector3(2.2, 2.6, 2.0), Vector3(0, 1.3, 0), 0.14)
	k.paint(ORANGE, 0.5, 0.1, 0.3)
	k.box(Vector3(1.5, 2.0, 0.08), Vector3(0, 1.15, -1.02), 0.02)
	if k.lod < 2:
		k.lit_glass()
		k.cyl(0.24, 0.08, Vector3(0, 1.6, -1.07), "z", 12)
		k.glow(Color("#ffb44a"), 0.9)
		k.box(Vector3(0.7, 0.12, 0.1), Vector3(0, 2.4, -1.03), 0.0)
	k.xf = keep


static func ports(k: MeshKit, c: Vector3, r: float, y: float, n: int, size: float = 0.34) -> void:
	if k.lod >= 2:
		return
	for i: int in range(n):
		var a: float = TAU * (float(i) + 0.5) / float(n)
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), c + Vector3(0, y, 0))
		k.paint(GREY, 0.4, 0.7, 0.2)
		k.cyl(size + 0.1, 0.12, Vector3(0, 0, -r), "z", 14)
		k.lit_glass()
		k.cyl(size, 0.16, Vector3(0, 0, -r - 0.02), "z", 14)
		k.xf = keep


static func panels(k: MeshKit, c: Vector3, w: float, d: float, tilt: float = 0.5, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), c)
	k.paint(GREY, 0.4, 0.7, 0.3)
	k.cyl(0.09, 1.6, Vector3(0, 0.8, 0), "y", 6)
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -tilt), Vector3(0, 1.7, 0))
	k.paint(Color("#14285a"), 0.3, 0.1, 0.1)
	k.box(Vector3(w, 0.08, d), Vector3.ZERO, 0.0)
	if k.lod == 0:
		k.paint(Color("#b9c0c6"), 0.35, 0.7, 0.1)
		for i: int in range(int(w / 1.2) + 1):
			k.box(Vector3(0.05, 0.1, d + 0.06), Vector3(-w * 0.5 + w * float(i) / float(int(w / 1.2)), 0.01, 0), 0.0)
		k.box(Vector3(w + 0.06, 0.1, 0.05), Vector3(0, 0.01, 0), 0.0)
	k.xf = keep


static func radiator(k: MeshKit, c: Vector3, w: float, h: float, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), c)
	k.paint(Color("#e9ebe9"), 0.55, 0.1, 0.15)
	k.box(Vector3(w, h, 0.1), Vector3(0, h * 0.5 + 0.5, 0), 0.0)
	if k.lod == 0:
		k.paint(GREY, 0.4, 0.6, 0.2)
		for i: int in range(int(w / 0.8)):
			k.box(Vector3(0.06, h + 0.1, 0.18), Vector3(-w * 0.5 + 0.4 + float(i) * 0.8, h * 0.5 + 0.5, 0), 0.0)
	k.xf = keep


static func dish(k: MeshKit, c: Vector3, r: float, yaw: float, tilt: float) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), c)
	k.paint(Color("#eceeed"), 0.45, 0.2, 0.15)
	k.lathe([[0.0, 0.08], [r * 0.10, r * 0.5], [r * 0.34, r], [r * 0.38, r], [r * 0.16, r * 0.5], [r * 0.06, 0.05]], Vector3.ZERO, "y", 24, 0.6, false)
	k.paint(GREY, 0.4, 0.7, 0.2)
	k.cyl(0.05, r * 0.7, Vector3(0, r * 0.38, 0), "y", 5)
	k.ball(0.13, Vector3(0, r * 0.74, 0), 8)
	k.xf = keep


static func pad(k: MeshKit, w: float, d: float) -> void:
	k.paint(Color("#77746e"), 0.94, 0.0, 0.5)
	k.box(Vector3(w, 0.2, d), Vector3(0, 0.02, 0), 0.0)


static func berm(k: MeshKit, c: Vector3, r: float, high: float) -> void:
	k.paint(DUST, 0.97, 0.0, 0.5)
	k.lathe([[0.0, r], [high * 0.55, r * 0.86], [high, r * 0.68]], c, "y", 26, 0.9, false)


static func beacon(k: MeshKit, p: Vector3, col: Color = Color("#ff3b2a")) -> void:
	k.paint(GREY, 0.4, 0.6, 0.2)
	k.cyl(0.05, 0.6, p + Vector3(0, 0.3, 0), "y", 5)
	k.glow(col, 1.0)
	k.ball(0.13, p + Vector3(0, 0.66, 0), 8)


# ===== 거주 시설 (한 칸 16m, 바닥 14m 안) =====
static func _dome_a(k: MeshKit) -> void:
	berm(k, Vector3(0, 0, 0.6), 6.4, 2.6)
	k.paint(Color("#a3a09a"), 0.95, 0.0, 0.45)
	dome(k, Vector3(0, 1.6, 0.6), 4.9, 4.6)
	k.paint(WHITE, 0.4, 0.2, 0.2)
	k.lathe([[0.0, 1.5], [0.5, 1.5], [0.9, 0.9]], Vector3(0, 6.0, 0.6), "y", 20, 0.5)
	if k.lod < 2:
		k.lit_glass()
		k.cyl(0.85, 0.1, Vector3(0, 6.95, 0.6), "y", 18)
		ports(k, Vector3(0, 0, 0.6), 4.42, 3.6, 8)
	k.paint(WHITE, 0.45, 0.2, 0.3)
	can(k, Vector3(0, 1.5, -5.0), 1.35, 3.6, "z")
	airlock(k, Vector3(0, 0.1, -5.9), 0.0)
	panels(k, Vector3(5.2, 0, -4.6), 3.0, 2.0, 0.5, -0.5)


static func _dome_b(k: MeshKit) -> void:
	k.paint(Color("#b7bbbb"), 0.6, 0.15, 0.35)
	k.lathe([[0.0, 6.2], [1.3, 6.2], [1.6, 5.7]], Vector3(0, 0, 0.4), "y", 32, 0.4)
	k.paint(Color("#3f7a44"), 0.95, 0.0, 0.3)
	k.cyl(5.2, 0.4, Vector3(0, 1.7, 0.4), "y", 26)
	if k.lod < 2:
		for i: int in range(11):
			var a: float = float(i) * 2.4
			var r: float = 1.0 + 0.36 * float(i)
			k.paint(Color("#4f8a3c") if i % 3 else Color("#7ea64a"), 0.9, 0.0, 0.2)
			k.ball(0.75, Vector3(cos(a) * r, 2.5, 0.4 + sin(a) * r), 8, Vector3(1, 1.25, 1))
	# 유리는 위쪽 띠와 골조로 나타낸다(투명한 재질을 쓰지 않는다)
	k.paint(Color("#86b6c6"), 0.05, 0.1, 0.0)
	k.lathe([[2.9, 4.95], [3.9, 4.1], [4.8, 2.6], [5.3, 0.9], [5.4, 0.02]], Vector3(0, 0.4, 0.4), "y", 32, 0.7, false)
	k.paint(Color("#e8ebec"), 0.4, 0.4, 0.15)
	ribs(k, Vector3(0, 1.5, 0.4), 5.5, 4.4, 12, 3)
	airlock(k, Vector3(0, 0.05, -6.0), 0.0)


static func _tube_home(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.paint(WHITE, 0.45, 0.2, 0.3)
		can(k, Vector3(s * 3.3, 2.4, 0.5), 2.0, 11.5, "z", 26)
		k.livery(1, 0.45, 0.1, 0.25)
		for z: float in [-3.4, 4.4]:
			k.cyl(2.05, 0.35, Vector3(s * 3.3, 2.4, z), "z", 26)
		k.paint(DUST, 0.97, 0.0, 0.5)
		k.extrude([Vector2(s * 3.3 - 2.9, 0), Vector2(s * 3.3 + 2.9, 0), Vector2(s * 3.3 + 1.9, 1.5), Vector2(s * 3.3 - 1.9, 1.5)], -4.6, 5.6, 0.3)
		if k.lod < 2:
			for z: float in [-2.2, 0.4, 3.0]:
				k.lit_glass()
				k.cyl(0.42, 0.14, Vector3(s * 5.27, 2.7, z), "x", 14)
			radiator(k, Vector3(s * 3.3, 4.1, 0.6), 4.5, 1.3, PI * 0.5)
	k.paint(GREY, 0.5, 0.3, 0.3)
	can(k, Vector3(0, 2.3, 0.6), 1.2, 5.0, "x", 18)
	airlock(k, Vector3(-3.3, 0.1, -6.0), 0.0)
	airlock(k, Vector3(3.3, 0.1, -6.0), 0.0)


static func _hub(k: MeshKit) -> void:
	k.paint(Color("#c9cbc8"), 0.55, 0.15, 0.35)
	k.lathe([[0.0, 5.6], [3.4, 5.4], [3.8, 4.9]], Vector3(0, 0, 0.5), "y", 8, 0.2)
	k.paint(WHITE, 0.45, 0.2, 0.2)
	k.lathe([[0.0, 3.6], [2.6, 3.4], [3.0, 2.7]], Vector3(0, 3.8, 0.5), "y", 8, 0.2)
	k.lit_glass()
	k.lathe([[0.0, 2.75], [1.1, 3.1], [1.25, 2.8]], Vector3(0, 6.8, 0.5), "y", 16, 0.3)
	k.livery(1, 0.4, 0.1, 0.2)
	k.lathe([[2.5, 5.52], [3.1, 5.50]], Vector3(0, 0, 0.5), "y", 8, 0.2, false)
	dish(k, Vector3(1.8, 8.4, 1.6), 1.5, 0.7, 0.7)
	if k.lod < 2:
		for i: int in range(8):
			var a: float = TAU * (float(i) + 0.5) / 8.0
			k.paint(FOIL, 0.25, 0.9, 0.1)
			k.box(Vector3(0.7, 1.8, 0.7), Vector3(cos(a) * 5.3, 0.9, 0.5 + sin(a) * 5.3), 0.05)
		ports(k, Vector3(0, 0, 0.5), 5.05, 1.9, 8, 0.42)
		beacon(k, Vector3(-1.6, 8.0, 0.5))
	airlock(k, Vector3(0, 0.05, -5.6), 0.0)


static func _tower(k: MeshKit) -> void:
	k.paint(Color("#c3c6c4"), 0.55, 0.15, 0.35)
	k.lathe([[0.0, 4.6], [2.8, 4.3], [3.3, 3.4]], Vector3(0, 0, 0.5), "y", 12, 0.3)
	k.paint(WHITE, 0.45, 0.2, 0.25)
	k.lathe([[3.0, 1.9], [17.0, 1.35]], Vector3(0, 0, 0.5), "y", 20, 0.5)
	k.livery(1, 0.4, 0.1, 0.2)
	for y: float in [7.0, 12.0]:
		k.cyl(1.82 - (y - 7.0) * 0.04, 0.5, Vector3(0, y, 0.5), "y", 20)
	k.paint(WHITE, 0.4, 0.25, 0.2)
	k.lathe([[17.0, 1.4], [18.2, 3.6], [18.5, 3.7]], Vector3(0, 0, 0.5), "y", 20, 0.4)
	k.lit_glass()
	k.lathe([[18.5, 3.6], [20.2, 3.9]], Vector3(0, 0, 0.5), "y", 20, 0.4)
	k.paint(WHITE, 0.4, 0.25, 0.2)
	k.lathe([[20.2, 4.05], [20.7, 4.0], [21.6, 1.2]], Vector3(0, 0, 0.5), "y", 20, 0.4)
	k.paint(GREY, 0.4, 0.7, 0.2)
	k.cone(0.18, 0.05, 6.0, Vector3(0, 24.5, 0.5), "y", 6)
	if k.lod >= 2:
		return
	dish(k, Vector3(2.0, 21.3, 1.5), 1.2, 2.2, 0.8)
	dish(k, Vector3(-2.3, 21.2, -0.6), 0.9, -1.2, 0.9)
	beacon(k, Vector3(0, 27.3, 0.5))
	ports(k, Vector3(0, 0, 0.5), 4.35, 1.6, 10)
	airlock(k, Vector3(0, 0.05, -4.6), 0.0)
	radiator(k, Vector3(5.2, 0, 3.2), 3.2, 2.0, 0.8)


static func _landing(k: MeshKit) -> void:
	k.paint(Color("#6d6b67"), 0.9, 0.0, 0.5)
	k.cyl(6.9, 0.3, Vector3(0, 0.12, 0), "y", 36)
	k.paint(Color("#e6e4dc"), 0.7, 0.0, 0.3)
	k.lathe([[0.27, 5.6], [0.31, 5.6], [0.31, 6.1], [0.27, 6.1], [0.27, 5.6]], Vector3.ZERO, "y", 36, 0.2, false)
	k.paint(ORANGE, 0.7, 0.0, 0.3)
	k.box(Vector3(5.0, 0.04, 0.8), Vector3(0, 0.29, 0), 0.0)
	k.box(Vector3(0.8, 0.045, 5.0), Vector3(0, 0.29, 0), 0.0)
	if k.lod < 2:
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			k.glow(Color("#6fe0ff") if i % 3 else Color("#ffb44a"), 0.95)
			k.ball(0.17, Vector3(cos(a) * 6.5, 0.36, sin(a) * 6.5), 6)
	k.paint(WHITE, 0.45, 0.2, 0.3)
	k.box(Vector3(1.8, 1.8, 1.4), Vector3(5.6, 0.95, 5.6), 0.1)


static func _garden(k: MeshKit) -> void:
	k.paint(Color("#a9acab"), 0.6, 0.15, 0.35)
	k.box(Vector3(13.0, 0.5, 12.0), Vector3(0, 0.2, 0), 0.05)
	for i: int in range(3):
		var x: float = -4.2 + float(i) * 4.2
		k.at(Vector3(x, 0, 0))
		k.paint(Color("#8fbccb"), 0.05, 0.1, 0.0)
		k.extrude(MeshKit.arch_profile(3.65, 0.4, 1.4, 3.15, 8), -5.4, 5.4, 0.6)
		k.paint(Color("#e8ebec"), 0.4, 0.4, 0.15)
		if k.lod < 2:
			for j: int in range(7 if k.lod == 0 else 3):
				var z: float = -5.35 + 10.7 * float(j) / float(6 if k.lod == 0 else 2)
				k.extrude(MeshKit.arch_profile(3.85, 0.4, 1.45, 3.28, 8), z - 0.08, z + 0.08, 0.6)
		k.home()
	k.paint(Color("#4b8a3d"), 0.9, 0.0, 0.2)
	if k.lod < 2:
		for i: int in range(3):
			k.box(Vector3(2.6, 0.9, 0.06), Vector3(-4.2 + float(i) * 4.2, 1.2, -5.46), 0.0)


# ===== 우주 산업 (48m x 48m) =====
static func _derrick(k: MeshKit, p: Vector3, h: float) -> void:
	M.truss_tower(k, p, 5.0, 1.8, h, 5, Color("#b9bec2"))
	k.paint(ORANGE, 0.5, 0.2, 0.3)
	k.box(Vector3(2.4, 0.8, 2.4), p + Vector3(0, h + 0.3, 0), 0.03)
	k.steel()
	k.cyl(0.25, h, p + Vector3(0, h * 0.5, 0), "y", 8)


static func _ice(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	_derrick(k, Vector3(-11.0, 0.1, -4.0), 17.0)
	_derrick(k, Vector3(3.0, 0.1, -4.0), 13.0)
	k.paint(WHITE, 0.45, 0.2, 0.3)
	can(k, Vector3(-4.0, 3.0, 13.0), 2.8, 26.0, "x", 28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in range(26 if k.lod == 0 else (10 if k.lod == 1 else 4)):
		k.paint(Color("#cfe6ee").darkened(rng.randf_range(0, 0.2)), 0.1, 0.0, 0.05)
		var s: float = rng.randf_range(0.8, 2.3)
		k.at(Vector3(15.0 + rng.randf_range(-5.5, 5.5), 0.3 + s * 0.35, -13.0 + rng.randf_range(-6.0, 6.0)), Vector3(rng.randf(), rng.randf() * 6.0, rng.randf()))
		k.box(Vector3(s, s * 0.9, s * 1.2), Vector3.ZERO, 0.12)
		k.home()
	if k.lod >= 2:
		return
	k.livery(1, 0.45, 0.1, 0.25)
	for x: float in [-13.0, 5.0]:
		k.cyl(2.86, 0.6, Vector3(x, 3.0, 13.0), "x", 28)
	for i: int in range(4):
		M.cyl_tank(k, Vector3(13.0 + float(i % 2) * 6.0, 0.1, 9.0 + float(i / 2) * 6.5), 2.3, 6.5, Color("#e8ecee"), Color("#4aa3c9"))
	M.conveyor(k, Vector3(4.5, 2.0, -5.0), Vector3(13.0, 5.0, -12.0), 1.2, false, 2)
	M.smooth_pipe(k, [Vector3(-11.0, 1.2, -2.0), Vector3(-11.0, 1.2, 6.0), Vector3(-11.0, 3.0, 11.0)], 0.3, 0.8, 8)
	M.smooth_pipe(k, [Vector3(3.0, 1.2, -2.0), Vector3(3.0, 1.2, 6.0), Vector3(3.0, 3.0, 11.0)], 0.3, 0.8, 8)
	for i: int in range(4):
		panels(k, Vector3(-19.0 + float(i) * 6.0, 0.1, -18.0), 5.0, 3.0)
	radiator(k, Vector3(-4.0, 5.6, 13.0), 16.0, 2.4)
	airlock(k, Vector3(-18.0, 0.1, 13.0), PI * 0.5)


static func _regolith(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	# 구덩이를 따라 도는 버킷 휠 굴착기
	var c := Vector3(-4.0, 0.1, 1.0)
	k.paint(ORANGE, 0.5, 0.2, 0.4)
	k.box(Vector3(9.0, 2.2, 6.0), c + Vector3(0, 3.4, 0), 0.1)
	k.box(Vector3(4.0, 3.0, 4.0), c + Vector3(1.5, 6.0, 0), 0.1)
	k.tube([c + Vector3(-3.0, 5.0, 0), c + Vector3(-15.0, 7.0, 0)], 0.6, 6)
	k.paint(GREY, 0.45, 0.7, 0.4)
	k.cyl(4.2, 1.0, c + Vector3(-15.5, 5.4, 0), "z", 22)
	if k.lod < 2:
		k.paint(DARK, 0.6, 0.5, 0.5)
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0
			k.at(c + Vector3(-15.5 + cos(a) * 4.5, 5.4 + sin(a) * 4.5, 0), Vector3(0, 0, a))
			k.box(Vector3(1.0, 1.3, 1.7), Vector3.ZERO, 0.08)
			k.home()
		k.rubber()
		for x: float in [-3.0, 3.0]:
			for z: float in [-3.4, 3.4]:
				k.box(Vector3(5.0, 1.7, 1.3), c + Vector3(x, 0.9, z), 0.3)
		k.paint(GREY, 0.4, 0.7, 0.3)
		k.tube([c + Vector3(1.5, 7.5, 0), c + Vector3(1.5, 12.0, 0), c + Vector3(-13.5, 7.2, 0)], 0.14, 5)
		k.tube([c + Vector3(1.5, 12.0, 0), c + Vector3(5.5, 4.5, 0)], 0.14, 5)
		k.lit_glass()
		k.box(Vector3(0.1, 1.2, 3.0), c + Vector3(-0.55, 6.5, 0), 0.0)
		M.conveyor(k, Vector3(2.5, 4.0, 1.0), Vector3(16.0, 8.5, 1.0), 1.5, false, 2)
	M.cargo_pile(k, Vector3(17.0, 0.1, 1.0), Vector2(10.0, 11.0), 6.5, Color("#7a7771"), 21, false)
	M.cargo_pile(k, Vector3(13.0, 0.1, -15.0), Vector2(9.0, 8.0), 4.5, Color("#8f8c86"), 13, false)
	k.paint(WHITE, 0.45, 0.2, 0.3)
	can(k, Vector3(-9.0, 2.3, 18.0), 2.0, 12.0, "x")
	if k.lod >= 2:
		return
	airlock(k, Vector3(-16.0, 0.1, 18.0), PI * 0.5)
	for i: int in range(4):
		panels(k, Vector3(1.0 + float(i) * 6.0, 0.1, 19.0), 5.0, 3.0, 0.5, PI)
	for z: float in [-16.0, -11.0]:
		k.paint(DUST.darkened(0.15), 0.98, 0.0, 0.5)
		k.extrude([Vector2(-23.0, 0.0), Vector2(3.0, 0.0), Vector2(1.0, 1.1), Vector2(-21.0, 1.1)], z, z + 2.6, 0.3)


static func _oxygen(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	for i: int in range(3):
		M.sphere_tank(k, Vector3(-14.0 + float(i) * 13.0, 0.1, 14.0), 5.0, Color("#edf1f2"), Color("#3f8fd0"))
	k.paint(Color("#c9ccca"), 0.5, 0.2, 0.35)
	k.box(Vector3(28.0, 6.0, 9.0), Vector3(-6.0, 3.1, -4.0), 0.15)
	k.paint(FOIL, 0.25, 0.9, 0.15)
	for i: int in range(3):
		k.lathe([[0.0, 1.5], [9.0, 1.5], [10.2, 0.6]], Vector3(12.5 + float(i) * 4.0, 0.1, -4.0), "y", 20, 0.5)
	if k.lod >= 2:
		return
	k.livery(1, 0.45, 0.1, 0.2)
	k.box(Vector3(28.2, 0.8, 0.14), Vector3(-6.0, 5.2, -8.55), 0.0)
	k.lit_glass()
	for i: int in range(7):
		k.box(Vector3(2.4, 1.2, 0.12), Vector3(-17.4 + float(i) * 3.8, 3.4, -8.55), 0.0)
	for i: int in range(5):
		k.paint(GREY, 0.45, 0.6, 0.3)
		k.box(Vector3(2.6, 1.6, 2.6), Vector3(-16.0 + float(i) * 4.8, 6.9, -4.0), 0.06)
	M.pipe_rack(k, Vector3(-20.0, 0.1, 4.0), Vector3(20.0, 0.1, 4.0), 5.0, 3, [Color("#3f8fd0"), Color("#e8ecee"), Color("#c9682a")])
	for i: int in range(3):
		M.smooth_pipe(k, [Vector3(-14.0 + float(i) * 13.0, 5.4, 4.0), Vector3(-14.0 + float(i) * 13.0, 7.5, 7.0), Vector3(-14.0 + float(i) * 13.0, 7.5, 9.6)], 0.28, 0.7, 8)
	for i: int in range(5):
		panels(k, Vector3(-18.0 + float(i) * 9.0, 0.1, -17.0), 7.6, 4.0)
	airlock(k, Vector3(-6.0, 0.1, -9.4), 0.0)
	radiator(k, Vector3(21.0, 0.1, -13.0), 8.0, 4.0, PI * 0.5)


static func _foundry(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	var t := Vector3(0, 0.1, 9.0)
	k.paint(Color("#c5c7c4"), 0.55, 0.15, 0.35)
	k.lathe([[0.0, 4.2], [4.0, 3.6], [19.0, 2.0]], t, "y", 16, 0.4)
	k.glow(Color("#ffd28a"), 1.0)
	k.lathe([[19.0, 2.3], [22.0, 2.3]], t, "y", 16, 0.3)
	k.paint(DARK, 0.6, 0.4, 0.3)
	k.lathe([[22.0, 2.6], [22.8, 2.6], [23.4, 1.2]], t, "y", 16, 0.3)
	# 탑을 바라보는 거울밭
	var ring: int = 0
	for r: float in [12.0, 17.0, 22.0, 27.0]:
		ring += 1
		var n: int = 7 + ring * 2
		for i: int in range(n):
			if k.lod == 1 and i % 2 == 1 or k.lod == 2 and i % 3 != 0:
				continue
			var a: float = lerpf(-1.18, 1.18, float(i) / float(n - 1))
			var p: Vector3 = t + Vector3(sin(a) * r, 0, -cos(a) * r)
			if absf(p.x) > 22.0 or p.z < -22.0:
				continue
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), p)
			k.paint(GREY, 0.4, 0.6, 0.3)
			k.cyl(0.12, 1.8, Vector3(0, 0.9, 0), "y", 5)
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0, 2.0, 0))
			k.paint(Color("#a9c6dc"), 0.04, 1.0, 0.0)
			k.box(Vector3(3.0, 0.1, 2.3), Vector3.ZERO, 0.0)
			k.xf = keep
	k.paint(Color("#b1b4b1"), 0.55, 0.2, 0.4)
	k.box(Vector3(15.0, 7.0, 10.0), Vector3(-13.5, 3.6, 17.0), 0.15)
	k.box(Vector3(13.0, 5.0, 9.0), Vector3(14.5, 2.6, 17.5), 0.15)
	if k.lod >= 2:
		return
	k.glow(Color("#ff7a26"), 0.95)
	k.box(Vector3(5.0, 2.6, 0.12), Vector3(-13.5, 2.0, 11.95), 0.0)
	k.livery(1, 0.45, 0.1, 0.2)
	k.box(Vector3(15.2, 0.8, 0.14), Vector3(-13.5, 6.3, 11.95), 0.0)
	for i: int in range(6):
		k.steel()
		k.box(Vector3(5.5, 0.4, 0.5), Vector3(14.0, 0.35 + float(i % 3) * 0.45, 10.4 + float(i / 3) * 0.9), 0.03)
	airlock(k, Vector3(-19.0, 0.1, 11.4), 0.0)
	radiator(k, Vector3(14.5, 5.2, 17.5), 10.0, 2.4)


static func _yard(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	k.paint(Color("#c2c5c3"), 0.5, 0.2, 0.35)
	k.extrude(MeshKit.arch_profile(22.0, 0.1, 5.0, 13.0, 12), 2.0, 22.0, 0.5)
	k.paint(DARK, 0.7, 0.2, 0.3)
	k.box(Vector3(14.0, 9.0, 0.2), Vector3(0, 4.6, 1.95), 0.0)
	for i: int in range(3):
		k.paint(WHITE, 0.42, 0.2, 0.2)
		can(k, Vector3(-13.0 + float(i) * 9.5, 2.9, -13.0), 2.2, 9.5, "z", 24)
		k.livery(1 + i % 2, 0.42, 0.1, 0.2)
		k.cyl(2.26, 0.5, Vector3(-13.0 + float(i) * 9.5, 2.9, -10.5), "z", 24)
		k.paint(GREY, 0.45, 0.6, 0.3)
		k.box(Vector3(3.2, 0.7, 6.0), Vector3(-13.0 + float(i) * 9.5, 0.45, -13.0), 0.04)
	if k.lod >= 2:
		return
	k.lit_glass()
	k.box(Vector3(11.0, 6.0, 0.1), Vector3(0, 4.0, 1.8), 0.0)
	k.paint(Color("#a8acaa"), 0.45, 0.4, 0.3)
	for z: float in [2.4, 7.2, 12.0, 16.8, 21.6]:
		k.extrude(MeshKit.arch_profile(22.5, 0.1, 5.1, 13.3, 12), z - 0.2, z + 0.2, 0.5)
	M.gantry_crane(k, Vector3(-3.5, 0.1, -13.0), 31.0, 11.0, 0.0, Color("#d08a2c"), 0.0, 6.0)
	for i: int in range(3):
		k.lit_glass()
		for z: float in [-15.0, -12.8]:
			k.cyl(0.42, 0.14, Vector3(-15.2 + float(i) * 9.5, 3.2, z), "x", 12)
	for i: int in range(3):
		panels(k, Vector3(18.5, 0.1, -4.0 + float(i) * 8.0), 6.5, 4.0, 0.5, PI * 0.5)
	airlock(k, Vector3(-13.0, 0.1, 4.0), 0.0)


static func _hydro(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	for i: int in range(4):
		var x: float = -16.5 + float(i) * 10.2
		k.at(Vector3(x, 0, 2.0))
		k.paint(Color("#b4b8b6"), 0.6, 0.15, 0.3)
		k.box(Vector3(8.6, 1.0, 34.0), Vector3(0, 0.5, 0), 0.05)
		k.paint(Color("#79a9b2"), 0.05, 0.1, 0.0)
		k.extrude(MeshKit.arch_profile(7.8, 0.9, 2.2, 5.2, 10), -16.5, 16.5, 0.6)
		k.paint(Color("#4f9442"), 0.6, 0.0, 0.1)
		if k.lod < 2:
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.1, 1.0, 31.0), Vector3(s * 3.93, 1.6, 0), 0.0)
			k.paint(Color("#e8ebec"), 0.4, 0.4, 0.15)
			for j: int in range(12 if k.lod == 0 else 5):
				var z: float = -16.4 + 32.8 * float(j) / float(11 if k.lod == 0 else 4)
				k.extrude(MeshKit.arch_profile(8.1, 0.9, 2.25, 5.35, 10), z - 0.1, z + 0.1, 0.6)
			k.glow(Color("#e58bff"), 0.8, true)
			k.box(Vector3(0.5, 0.12, 31.0), Vector3(0, 5.3, 0), 0.0)
		k.home()
	k.paint(WHITE, 0.45, 0.2, 0.3)
	can(k, Vector3(-1.2, 2.4, -18.5), 2.0, 38.0, "x")
	if k.lod >= 2:
		return
	airlock(k, Vector3(-1.2, 0.1, -21.0), 0.0)
	for i: int in range(3):
		k.paint(Color("#4aa3c9"), 0.4, 0.2, 0.2)
		k.cyl(1.4, 3.6, Vector3(-14.0 + float(i) * 13.0, 1.9, 21.6), "y", 18, 0.1)


static func _helium(k: MeshKit) -> void:
	pad(k, 48.0, 48.0)
	for i: int in range(3):
		var p := Vector3(-13.0 + float(i) * 8.0, 0.1, 11.0)
		var h: float = 25.0 - float(i) * 5.0
		k.paint(Color("#d5d8da"), 0.3, 0.7, 0.2)
		k.lathe([[0.0, 2.4], [1.5, 1.7], [h - 1.5, 1.5], [h, 0.6]], p, "y", 20, 0.5)
		if k.lod < 2:
			k.paint(Color("#8d7bd1"), 0.4, 0.3, 0.15)
			for j: int in range(int(h / 4.0)):
				k.cyl(1.85, 0.4, p + Vector3(0, 3.0 + float(j) * 4.0, 0), "y", 20)
	k.paint(Color("#bfc2c0"), 0.55, 0.2, 0.35)
	k.box(Vector3(24.0, 6.5, 10.0), Vector3(-5.0, 3.3, -5.0), 0.15)
	k.paint(FOIL, 0.22, 0.95, 0.1)
	for i: int in range(4):
		k.ball(2.1, Vector3(15.0 + float(i % 2) * 5.2, 2.6, 7.0 + float(i / 2) * 6.0), 20)
	if k.lod >= 2:
		return
	k.livery(1, 0.45, 0.1, 0.2)
	k.box(Vector3(24.2, 0.8, 0.14), Vector3(-5.0, 5.8, -10.05), 0.0)
	k.lit_glass()
	for i: int in range(6):
		k.box(Vector3(2.4, 1.3, 0.12), Vector3(-14.5 + float(i) * 3.8, 3.6, -10.05), 0.0)
	k.glow(Color("#a98cff"), 0.95)
	for i: int in range(3):
		k.cyl(0.5, 5.0, Vector3(-11.0 + float(i) * 6.0, 7.2, -5.0), "z", 12)
	M.smooth_pipe(k, [Vector3(-13.0, 20.0, 11.0), Vector3(-9.0, 21.0, 11.0), Vector3(-5.0, 15.0, 11.0)], 0.35, 1.0, 9)
	M.smooth_pipe(k, [Vector3(-5.0, 14.0, 11.0), Vector3(-1.0, 15.0, 11.0), Vector3(3.0, 10.0, 11.0)], 0.35, 1.0, 9)
	M.smooth_pipe(k, [Vector3(3.0, 4.0, 11.0), Vector3(9.0, 4.0, 11.0), Vector3(15.0, 3.0, 9.0)], 0.35, 1.0, 9)
	for i: int in range(5):
		panels(k, Vector3(-18.0 + float(i) * 9.0, 0.1, -18.0), 7.6, 4.0)
	airlock(k, Vector3(-19.0, 0.1, -9.0), 0.0)
	radiator(k, Vector3(19.0, 0.1, -6.0), 9.0, 4.0, PI * 0.5)


# ===== 차량 =====
static func _bogies(k: MeshKit, length: float) -> void:
	for z: float in [-length * 0.5 + 2.8, length * 0.5 - 2.8]:
		k.paint(DARK, 0.6, 0.5, 0.5)
		k.box(Vector3(2.1, 0.45, 3.2), Vector3(0, 0.62, z), 0.05)
		if k.lod < 2:
			k.steel()
			for dz: float in [-1.05, 1.05]:
				for s: float in [-1.0, 1.0]:
					k.cyl(0.44, 0.14, Vector3(s * 0.75, 0.44, z + dz), "x", 16)


static func _hull(k: MeshKit, z0: float, z1: float, col: Color) -> void:
	k.paint(col, 0.36, 0.2, 0.25)
	var ring: Array = MeshKit.body_profile(3.0, 1.0, 4.0, 1.1, 0.5, 6)
	k.extrude(ring, z0, z1, 0.6)


static func _windows(k: MeshKit, z0: float, z1: float, step: float) -> void:
	if k.lod >= 2:
		return
	for s: float in [-1.0, 1.0]:
		var z: float = z0
		while z <= z1:
			k.paint(GREY, 0.4, 0.6, 0.15)
			k.cyl(0.46, 0.05, Vector3(s * 1.51, 2.65, z), "x", 16)
			k.lit_glass()
			k.cyl(0.37, 0.08, Vector3(s * 1.52, 2.65, z), "x", 16)
			z += step


static func _loco(k: MeshKit) -> void:
	_bogies(k, 18.0)
	k.livery(1, 0.34, 0.15, 0.22)
	var ring: Array = MeshKit.body_profile(3.0, 1.0, 4.0, 1.1, 0.5, 6)
	k.extrude(ring, -9.0, 9.0, 0.7, [[-9.0, 0.45, 0.42, 0.75], [-8.5, 0.72, 0.68, 0.42], [-7.6, 0.92, 0.9, 0.12], [-6.2, 1.0, 1.0, 0.0], [8.6, 1.0, 1.0, 0.0], [9.0, 0.92, 0.94, 0.08]])
	k.livery(2, 0.36, 0.15, 0.2)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.35, 14.0), Vector3(s * 1.52, 1.65, 1.2), 0.0)
	if k.lod >= 2:
		return
	k.lit_glass()
	k.at(Vector3(0, 3.02, -7.95), Vector3(-0.62, 0, 0))
	k.box(Vector3(1.9, 1.05, 0.12), Vector3.ZERO, 0.05)
	k.home()
	_windows(k, -4.4, 5.0, 2.35)
	k.glow(Color("#fff3d6"), 1.0)
	for s: float in [-1.0, 1.0]:
		k.cyl(0.18, 0.12, Vector3(s * 0.62, 1.62, -8.78), "z", 12)
	k.paint(FOIL, 0.25, 0.9, 0.1)
	k.box(Vector3(1.6, 0.4, 3.0), Vector3(0, 4.05, 5.4), 0.08)
	k.paint(Color("#e9ebe9"), 0.5, 0.1, 0.1)
	for z: float in [-2.4, 0.4]:
		k.box(Vector3(1.9, 0.14, 2.3), Vector3(0, 4.08, z), 0.02)
	dish(k, Vector3(0, 4.05, 7.6), 0.42, 0.4, 0.5)
	k.paint(ORANGE, 0.45, 0.1, 0.2)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 1.9, 1.1), Vector3(s * 1.5, 2.2, 7.2), 0.02)


static func _car(k: MeshKit) -> void:
	_bogies(k, 16.0)
	k.livery(1, 0.34, 0.15, 0.22)
	k.extrude(MeshKit.body_profile(3.0, 1.0, 4.0, 1.1, 0.5, 6), -8.0, 8.0, 0.7, [[-8.0, 0.9, 0.93, 0.1], [-7.6, 1.0, 1.0, 0.0], [7.6, 1.0, 1.0, 0.0], [8.0, 0.9, 0.93, 0.1]])
	k.livery(2, 0.36, 0.15, 0.2)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.35, 14.6), Vector3(s * 1.52, 1.65, 0), 0.0)
	if k.lod >= 2:
		return
	_windows(k, -5.2, 5.2, 2.08)
	k.paint(Color("#e9ebe9"), 0.5, 0.1, 0.1)
	for z: float in [-4.4, 0.0, 4.4]:
		k.box(Vector3(1.9, 0.14, 3.0), Vector3(0, 4.08, z), 0.02)
	k.paint(DARK, 0.8, 0.1, 0.3)
	for z: float in [-8.05, 8.05]:
		k.box(Vector3(1.4, 2.2, 0.3), Vector3(0, 2.4, z), 0.08)


static func _tank(k: MeshKit) -> void:
	_bogies(k, 16.0)
	k.paint(GREY, 0.5, 0.5, 0.4)
	k.box(Vector3(2.4, 0.35, 15.6), Vector3(0, 1.0, 0), 0.04)
	k.paint(WHITE, 0.3, 0.3, 0.2)
	can(k, Vector3(0, 2.65, 0), 1.42, 14.4, "z", 26)
	k.livery(1, 0.35, 0.15, 0.2)
	k.cyl(1.45, 1.6, Vector3(0, 2.65, 0), "z", 26)
	if k.lod >= 2:
		return
	k.paint(FOIL, 0.25, 0.9, 0.15)
	for z: float in [-4.8, 4.8]:
		k.cyl(1.46, 0.5, Vector3(0, 2.65, z), "z", 26)
	k.steel()
	k.cyl(0.4, 0.4, Vector3(0, 4.1, 2.0), "y", 14)
	k.box(Vector3(0.6, 0.06, 9.0), Vector3(0, 4.12, 0), 0.0)


static func _flat(k: MeshKit) -> void:
	_bogies(k, 16.0)
	k.paint(GREY, 0.5, 0.5, 0.4)
	k.box(Vector3(2.7, 0.4, 15.8), Vector3(0, 1.05, 0), 0.05)
	k.paint(WHITE, 0.42, 0.2, 0.2)
	can(k, Vector3(0, 2.7, 0), 1.45, 9.0, "z", 24)
	k.livery(1, 0.42, 0.1, 0.2)
	k.cyl(1.49, 0.4, Vector3(0, 2.7, -2.6), "z", 24)
	k.cyl(1.49, 0.4, Vector3(0, 2.7, 2.6), "z", 24)
	if k.lod >= 2:
		return
	k.paint(ORANGE, 0.5, 0.2, 0.3)
	for z: float in [-3.4, 0.0, 3.4]:
		k.box(Vector3(2.5, 0.5, 0.35), Vector3(0, 1.4, z), 0.03)
	k.lit_glass()
	for s: float in [-1.0, 1.0]:
		k.cyl(0.34, 0.12, Vector3(s * 1.42, 2.95, 0), "x", 14)


static func _rover(k: MeshKit) -> void:
	for z: float in [-3.9, 0.2, 3.9]:
		for s: float in [-1.0, 1.0]:
			k.paint(DARK, 0.75, 0.3, 0.6)
			k.cyl(0.85, 0.75, Vector3(s * 1.55, 0.85, z), "x", 20, 0.08)
			if k.lod < 2:
				k.paint(GREY, 0.4, 0.7, 0.3)
				k.cyl(0.4, 0.82, Vector3(s * 1.55, 0.85, z), "x", 12)
				k.paint(DARK, 0.6, 0.5, 0.4)
				k.tube([Vector3(s * 1.1, 0.85, z), Vector3(s * 0.8, 1.6, z + 0.4)], 0.12, 5)
	k.livery(1, 0.4, 0.15, 0.35)
	k.box(Vector3(2.1, 0.5, 10.4), Vector3(0, 1.65, 0), 0.08)
	k.extrude(MeshKit.body_profile(2.7, 1.9, 4.1, 0.9, 0.3, 5), -5.4, -2.0, 0.6, [[-5.4, 0.8, 0.86, 0.35], [-4.6, 1.0, 1.0, 0.0], [-2.0, 1.0, 1.0, 0.0]])
	k.paint(FOIL, 0.25, 0.9, 0.15)
	k.box(Vector3(2.5, 0.25, 7.0), Vector3(0, 2.05, 1.8), 0.03)
	k.livery(2, 0.42, 0.15, 0.25)
	k.box(Vector3(2.5, 1.9, 3.1), Vector3(0, 3.15, 0.0), 0.1)
	k.paint(WHITE, 0.42, 0.2, 0.25)
	k.box(Vector3(2.5, 1.9, 3.1), Vector3(0, 3.15, 3.5), 0.1)
	if k.lod >= 2:
		return
	k.lit_glass()
	k.at(Vector3(0, 3.3, -5.2), Vector3(-0.35, 0, 0))
	k.box(Vector3(1.9, 1.0, 0.1), Vector3.ZERO, 0.04)
	k.home()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, 0.7, 1.4), Vector3(s * 1.36, 3.3, -3.6), 0.03)
	k.glow(Color("#fff3d6"), 1.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.4, 0.22, 0.1), Vector3(s * 0.8, 2.2, -5.42), 0.02)
	k.paint(Color("#e9ebe9"), 0.5, 0.1, 0.1)
	k.box(Vector3(1.8, 0.12, 1.8), Vector3(0, 4.2, -3.4), 0.02)
	dish(k, Vector3(0.7, 4.2, -2.4), 0.45, 0.6, 0.6)
	beacon(k, Vector3(-0.9, 4.1, -2.4), Color("#ffb02a"))


static func _hopper(k: MeshKit) -> void:
	k.livery(1, 0.32, 0.2, 0.15)
	k.lathe([[4.2, 2.7], [5.0, 3.0], [11.5, 2.9], [14.5, 2.2], [16.8, 1.2], [17.9, 0.25]], Vector3.ZERO, "y", 28, 0.7)
	k.livery(2, 0.34, 0.2, 0.15)
	k.cyl(3.04, 0.7, Vector3(0, 10.6, 0), "y", 28)
	k.paint(FOIL, 0.22, 0.95, 0.12)
	k.lathe([[2.9, 2.2], [3.3, 2.75], [4.3, 2.75]], Vector3.ZERO, "y", 28, 0.5)
	for i: int in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var d := Vector3(cos(a), 0, sin(a))
		k.paint(GREY, 0.4, 0.7, 0.25)
		k.tube([d * 2.7 + Vector3(0, 6.6, 0), d * 5.2 + Vector3(0, 0.4, 0)], 0.2, 6)
		k.tube([d * 2.5 + Vector3(0, 3.6, 0), d * 5.0 + Vector3(0, 0.6, 0)], 0.13, 5)
		k.cyl(0.85, 0.2, d * 5.2 + Vector3(0, 0.12, 0), "y", 14)
	if k.lod >= 2:
		return
	for i: int in range(5):
		var a: float = TAU * float(i) / 5.0
		var r: float = 0.0 if i == 4 else 1.35
		a = PI * 0.5 * float(i)
		k.paint(DARK, 0.4, 0.8, 0.3)
		k.lathe([[0.0, 0.78], [0.9, 0.42], [1.5, 0.36]], Vector3(cos(a) * r, 1.5, sin(a) * r), "y", 16, 0.5)
	k.lit_glass()
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0
		k.ball(0.36, Vector3(cos(a) * 2.78, 12.0, sin(a) * 2.78), 10, Vector3(0.8, 1.0, 0.8))
	k.paint(ORANGE, 0.45, 0.1, 0.2)
	k.box(Vector3(1.5, 2.2, 0.14), Vector3(0, 6.6, -2.98), 0.03)
	k.steel()
	for y: int in range(9):
		k.box(Vector3(0.6, 0.06, 0.1), Vector3(0, 1.0 + float(y) * 0.55, -3.0), 0.0)
	beacon(k, Vector3(0, 17.8, 0))


# ===== 시설 =====
static func _platform(k: MeshKit) -> void:
	k.paint(Color("#a8abab"), 0.75, 0.05, 0.4)
	k.box(Vector3(3.4, 1.05, 16.0), Vector3(0, 0.52, 0), 0.03)
	k.paint(Color("#d9b03a"), 0.7, 0.0, 0.2)
	k.box(Vector3(0.18, 0.03, 16.0), Vector3(-1.5, 1.07, 0), 0.0)
	k.paint(Color("#8fb7c4"), 0.05, 0.1, 0.0)
	k.extrude(MeshKit.arch_profile(3.2, 1.05, 2.6, 4.3, 8), -7.7, 7.7, 0.6)
	if k.lod >= 2:
		return
	k.livery(1, 0.4, 0.2, 0.2)
	for z: float in [-7.7, -3.85, 0.0, 3.85, 7.7]:
		k.extrude(MeshKit.arch_profile(3.4, 1.05, 2.65, 4.42, 8), z - 0.14, z + 0.14, 0.6)
	k.glow(Color("#fff0cf"), 0.9, true)
	k.box(Vector3(0.3, 0.08, 14.6), Vector3(0, 4.38, 0), 0.0)


static func _port(k: MeshKit) -> void:
	k.paint(Color("#77746e"), 0.94, 0.0, 0.5)
	k.box(Vector3(80.0, 0.24, 64.0), Vector3(0, 0.0, 0), 0.0)
	for x: float in [-20.0, 20.0]:
		k.paint(Color("#5d5b57"), 0.9, 0.0, 0.5)
		k.lathe([[0.0, 15.0], [0.9, 13.0]], Vector3(x, 0.1, 8.0), "y", 36, 0.3)
		k.paint(Color("#e6e4dc"), 0.7, 0.0, 0.3)
		k.lathe([[0.9, 10.0], [0.95, 10.0], [0.95, 10.8], [0.9, 10.8], [0.9, 10.0]], Vector3(x, 0.12, 8.0), "y", 36, 0.2, false)
		if k.lod < 2:
			for i: int in range(12):
				var a: float = TAU * float(i) / 12.0
				k.glow(Color("#6fe0ff"), 0.95)
				k.ball(0.28, Vector3(x + cos(a) * 12.2, 1.12, 8.0 + sin(a) * 12.2), 6)
	M.truss_tower(k, Vector3(0, 0.1, 16.0), 6.0, 4.0, 24.0, 6, Color("#b9bec2"))
	k.paint(ORANGE, 0.5, 0.2, 0.3)
	k.box(Vector3(14.0, 1.0, 1.4), Vector3(0, 17.0, 14.0), 0.05)
	k.paint(Color("#cdd0ce"), 0.5, 0.2, 0.3)
	k.box(Vector3(40.0, 6.5, 11.0), Vector3(0, 3.3, -20.0), 0.2)
	k.livery(1, 0.42, 0.1, 0.2)
	k.box(Vector3(40.2, 0.9, 0.16), Vector3(0, 5.7, -25.56), 0.0)
	k.paint(WHITE, 0.45, 0.2, 0.25)
	k.lathe([[0.0, 2.2], [10.0, 1.7], [11.0, 3.4], [13.4, 3.6], [14.2, 1.6]], Vector3(-27.0, 0.1, -20.0), "y", 18, 0.4)
	if k.lod >= 2:
		return
	k.lit_glass()
	k.box(Vector3(37.0, 2.6, 0.12), Vector3(0, 3.2, -25.55), 0.0)
	k.lathe([[11.3, 3.5], [13.0, 3.68]], Vector3(-27.0, 0.1, -20.0), "y", 18, 0.4, false)
	for i: int in range(3):
		M.sphere_tank(k, Vector3(-30.0 + float(i) * 8.0 + (36.0 if i == 2 else 0.0), 0.1, 27.5), 2.9, Color("#edf1f2"), Color("#c9682a"))
	for i: int in range(5):
		panels(k, Vector3(26.0, 0.1, -28.0 + float(i) * 4.4), 9.0, 3.2)
	dish(k, Vector3(14.0, 7.6, -20.0), 2.6, 0.5, 0.6)
	k.paint(GREY, 0.4, 0.6, 0.2)
	k.cyl(0.3, 1.4, Vector3(14.0, 7.0, -20.0), "y", 8)
	beacon(k, Vector3(0, 24.6, 16.0))
