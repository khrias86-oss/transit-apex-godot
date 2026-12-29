class_name IndustryModels4
extends RefCounted

# 산업 시설 묶음 4: 반도체, 바이오, 물류, 리튬, 배터리, 전기차, 수소 (2000년대 이후)
# 부지 48m x 48m, 앞(-Z)이 문. 깨끗한 금속 벽, 유리 띠, 지붕 설비가 특징이다.

const M = preload("res://scripts/models/industry_models.gd")
const B = preload("res://scripts/models/industry_models_3.gd")
const NAMES: Array = ["ind_semi_fab", "ind_biolab", "ind_fulfillment", "ind_lithium_mine", "ind_gigafactory", "ind_ev_plant", "ind_hydrogen_plant"]
const WHITE := Color("#dfe4e7")
const DARK := Color("#2d3339")


static func names() -> Array:
	return NAMES


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"ind_semi_fab": _semi(k)
		"ind_biolab": _bio(k)
		"ind_fulfillment": _fulfil(k)
		"ind_lithium_mine": _lithium(k)
		"ind_gigafactory": _giga(k)
		"ind_ev_plant": _ev(k)
		"ind_hydrogen_plant": _hydrogen(k)
	return k


static func anchors(id: String) -> Dictionary:
	var smoke: Dictionary = {"ind_semi_fab": [Vector3(17.0, 9.6, 12.0), Vector3(17.0, 9.6, 6.0)], "ind_lithium_mine": [Vector3(15.5, 13.5, 17.0)]}
	return {"smoke": smoke.get(id, []), "spin": []}


# 매끈한 현대식 건물: 골이 진 금속판 벽, 유리 띠, 회사 색 띠
static func sleek(k: MeshKit, pos: Vector3, size: Vector3, wall: Color, glass_y: float = 0.55, glass_h: float = 1.6, ribs: bool = true) -> void:
	k.paint(wall, 0.42, 0.35, 0.16)
	k.box(size, pos + Vector3(0, size.y * 0.5, 0), 0.05)
	k.paint(Color("#8d959b"), 0.85, 0.05, 0.3)
	k.box(Vector3(size.x - 0.8, 0.08, size.z - 0.8), pos + Vector3(0, size.y + 0.04, 0), 0.0)
	if k.lod >= 2:
		return
	k.paint(wall.darkened(0.12), 0.45, 0.35, 0.2)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(size.x + 0.1, 0.5, 0.35), pos + Vector3(0, size.y + 0.2, s * (size.z * 0.5 - 0.12)), 0.02)
		k.box(Vector3(0.35, 0.5, size.z + 0.1), pos + Vector3(s * (size.x * 0.5 - 0.12), size.y + 0.2, 0), 0.02)
	if ribs and k.lod == 0:
		for s: float in [-1.0, 1.0]:
			for i: int in range(int(size.x / 1.6)):
				k.box(Vector3(0.1, size.y - 0.2, 0.08), pos + Vector3(-size.x * 0.5 + 0.8 + float(i) * 1.6, size.y * 0.5, s * (size.z * 0.5 + 0.03)), 0.0)
			for i: int in range(int(size.z / 1.6)):
				k.box(Vector3(0.08, size.y - 0.2, 0.1), pos + Vector3(s * (size.x * 0.5 + 0.03), size.y * 0.5, -size.z * 0.5 + 0.8 + float(i) * 1.6), 0.0)
	if glass_h > 0.0:
		k.lit_glass()
		var y: float = size.y * glass_y
		k.box(Vector3(size.x - 1.2, glass_h, 0.16), pos + Vector3(0, y, -size.z * 0.5 - 0.06), 0.0)
		k.box(Vector3(0.16, glass_h, size.z - 1.2), pos + Vector3(-size.x * 0.5 - 0.06, y, 0), 0.0)
		k.box(Vector3(0.16, glass_h, size.z - 1.2), pos + Vector3(size.x * 0.5 + 0.06, y, 0), 0.0)
		k.paint(Color("#c5ccd1"), 0.35, 0.6, 0.1)
		for i: int in range(int(size.x / 2.4) + 1):
			k.box(Vector3(0.12, glass_h + 0.2, 0.12), pos + Vector3(-size.x * 0.5 + 0.6 + float(i) * (size.x - 1.2) / float(int(size.x / 2.4)), y, -size.z * 0.5 - 0.14), 0.0)


static func docks(k: MeshKit, x0: float, x1: float, z: float, n: int) -> void:
	for i: int in range(n):
		var x: float = lerpf(x0, x1, float(i) / float(maxi(1, n - 1)))
		k.paint(DARK, 0.8, 0.1, 0.3)
		k.box(Vector3(3.0, 3.6, 0.5), Vector3(x, 2.3, z - 0.2), 0.0)
		k.paint(Color("#cdd3d7"), 0.5, 0.3, 0.3)
		k.box(Vector3(2.3, 2.8, 0.1), Vector3(x, 2.2, z - 0.5), 0.0)


static func trailer(k: MeshKit, p: Vector3, col: int) -> void:
	k.livery(col, 0.4, 0.1, 0.25)
	k.box(Vector3(2.5, 2.7, 9.5), p + Vector3(0, 2.4, 0), 0.05)
	k.rubber()
	for z: float in [2.4, 3.6]:
		k.cyl(0.48, 2.4, p + Vector3(0, 0.48, z), "x", 12)


static func fans(k: MeshKit, p: Vector3, nx: int, nz: int, step: float = 2.3) -> void:
	for i: int in range(nx):
		for j: int in range(nz):
			var c: Vector3 = p + Vector3(float(i) * step, 0, float(j) * step)
			k.paint(Color("#b6bdc2"), 0.45, 0.5, 0.25)
			k.box(Vector3(step - 0.25, 1.4, step - 0.25), c + Vector3(0, 0.7, 0), 0.02)
			k.paint(DARK, 0.7, 0.2, 0.3)
			k.cyl(step * 0.38, 0.14, c + Vector3(0, 1.45, 0), "y", 14)


static func trees(k: MeshKit, spots: Array) -> void:
	for p: Vector3 in spots:
		k.wood(Color("#5b4433"))
		k.cyl(0.16, 2.0, p + Vector3(0, 1.0, 0), "y", 6)
		k.paint(Color("#4c7a38"), 0.9, 0.0, 0.3)
		k.ball(1.5, p + Vector3(0, 3.0, 0), 10, Vector3(1, 1.1, 1))
		k.ball(1.0, p + Vector3(0.7, 2.5, 0.5), 8)


# ===== 반도체 팹: 거대한 흰 건물, 지붕 배관과 냉각기, 사무동 다리 =====
static func _semi(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#a5a8a6"))
	sleek(k, Vector3(-4.0, 0.14, 8.0), Vector3(35.0, 13.0, 27.0), WHITE, 0.72, 0.0)
	sleek(k, Vector3(-9.0, 0.14, -12.5), Vector3(23.0, 9.0, 8.5), Color("#b9c4cc"), 0.5, 6.4, false)
	k.livery(1, 0.35, 0.1, 0.1)
	k.box(Vector3(35.2, 1.6, 0.14), Vector3(-4.0, 11.4, -5.62), 0.0)
	k.paint(Color("#c5cbd0"), 0.45, 0.5, 0.2)
	k.box(Vector3(9.0, 8.0, 27.0), Vector3(18.6, 4.1, 8.0), 0.04)
	if k.lod >= 2:
		return
	fans(k, Vector3(-18.0, 13.3, 11.0), 6, 4, 2.5)
	fans(k, Vector3(16.6, 8.2, -2.0), 2, 7, 2.6)
	for i: int in range(5):
		k.paint([Color("#d9dee1"), Color("#8fb2c7"), Color("#d9c27a"), Color("#d9dee1"), Color("#a9c79a")][i], 0.3, 0.7, 0.15)
		k.cyl(0.42, 24.0, Vector3(1.5 + float(i) * 1.15, 14.2, 7.5), "z", 10)
	k.paint(Color("#7d858b"), 0.5, 0.5, 0.3)
	for z: float in [-3.0, 3.0, 9.0, 15.0]:
		k.box(Vector3(6.4, 0.3, 0.3), Vector3(3.8, 13.6, z), 0.0)
	k.paint(Color("#cdd6dc"), 0.3, 0.4, 0.1)
	k.box(Vector3(4.0, 2.8, 3.4), Vector3(-9.0, 6.4, -7.0), 0.02)
	for i: int in range(4):
		k.paint(Color("#e6eaec"), 0.25, 0.7, 0.1)
		k.lathe([[0.4, 1.0], [7.5, 1.0], [8.2, 0.2]], Vector3(8.0 + float(i) * 2.7, 0.14, -10.5), "y", 18, 0.5)
	M.solar_array(k, Vector3(-8.5, 9.5, -12.5), 2, 6)
	trees(k, [Vector3(-21.0, 0.14, -20.5), Vector3(-15.0, 0.14, -20.5), Vector3(-9.0, 0.14, -20.5), Vector3(5.5, 0.14, -20.5)])
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.2, Color("#7d868c"))
	B.lamps(k, 22.0)


# ===== 바이오 캠퍼스: 둥근 유리동, 연구동 둘, 배양 탱크, 정원 =====
static func _bio(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#7e9860"), Color("#a5aaa5"))
	M.ground_patch(k, Vector3(0, 0, -4.0), Vector2(8.0, 38.0), Color("#c3bfb4"), 0.85)
	sleek(k, Vector3(-13.0, 0.14, 11.0), Vector3(17.0, 12.0, 14.0), Color("#eef1f0"), 0.52, 8.5, false)
	sleek(k, Vector3(13.5, 0.14, 12.0), Vector3(17.0, 9.0, 13.0), Color("#dbe5e4"), 0.52, 5.5, false)
	k.paint(Color("#6f9db0"), 0.08, 0.2, 0.0)
	k.cyl(6.0, 9.0, Vector3(0.0, 4.64, 6.0), "y", 36)
	k.paint(Color("#e4e8e9"), 0.4, 0.4, 0.1)
	k.cyl(6.6, 0.6, Vector3(0.0, 9.4, 6.0), "y", 36)
	if k.lod >= 2:
		return
	for y: float in [3.0, 6.0]:
		k.cyl(6.15, 0.35, Vector3(0.0, y, 6.0), "y", 36)
	for i: int in range(24):
		var a: float = TAU * float(i) / 24.0
		k.box(Vector3(0.14, 9.0, 0.14), Vector3(cos(a) * 6.05, 4.6, 6.0 + sin(a) * 6.05), 0.0)
	k.paint(Color("#5d8a46"), 0.95, 0.0, 0.3)
	k.box(Vector3(14.5, 0.25, 11.5), Vector3(-13.0, 12.35, 11.0), 0.0)
	fans(k, Vector3(10.0, 9.2, 9.0), 4, 2)
	for i: int in range(5):
		k.paint(Color("#e3e8ea"), 0.16, 0.9, 0.05)
		k.lathe([[0.5, 0.3], [1.1, 1.05], [4.6, 1.05], [5.2, 0.25]], Vector3(9.0 + float(i) * 2.7, 0.14, 0.5), "y", 18, 0.5)
		k.steel()
		for a: float in [0.8, 2.9, 5.0]:
			k.cyl(0.07, 1.1, Vector3(9.0 + float(i) * 2.7 + cos(a) * 0.8, 0.6, 0.5 + sin(a) * 0.8), "y", 5)
	M.smooth_pipe(k, [Vector3(9.0, 5.6, 0.5), Vector3(14.0, 5.9, 0.5), Vector3(20.0, 5.6, 0.5)], 0.12, 0.3, 6)
	k.paint(Color("#4d8399"), 0.05, 0.1, 0.0)
	k.cyl(3.4, 0.1, Vector3(-13.0, 0.2, -10.0), "y", 28)
	k.paint(Color("#d5d2c8"), 0.8, 0.0, 0.2)
	k.lathe([[0.1, 3.4], [0.6, 3.4], [0.6, 3.9], [0.1, 3.9], [0.1, 3.4]], Vector3(-13.0, 0.0, -10.0), "y", 28, 0.3, false)
	k.livery(1, 0.35, 0.1, 0.1)
	k.box(Vector3(5.0, 1.0, 0.2), Vector3(-13.0, 10.9, 3.75), 0.0)
	trees(k, [Vector3(-20.5, 0.14, -4.0), Vector3(-20.5, 0.14, -16.0), Vector3(-6.0, 0.14, -17.0), Vector3(7.0, 0.14, -17.5), Vector3(13.0, 0.14, -10.0), Vector3(19.5, 0.14, -17.0), Vector3(20.0, 0.14, -8.0), Vector3(-6.5, 0.14, -4.0)])
	B.lamps(k, 22.0)


# ===== 풀필먼트 허브: 낮고 넓은 창고, 끝없는 하역장, 태양전지, 배송차 =====
static func _fulfil(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#4a4e52"))
	sleek(k, Vector3(0, 0.14, 7.5), Vector3(45.0, 11.0, 29.0), Color("#d6dce0"), 0.8, 0.0)
	k.livery(1, 0.35, 0.1, 0.12)
	k.box(Vector3(45.2, 2.4, 0.14), Vector3(0, 9.4, -7.12), 0.0)
	k.box(Vector3(0.14, 2.4, 29.2), Vector3(-22.62, 9.4, 7.5), 0.0)
	k.box(Vector3(0.14, 2.4, 29.2), Vector3(22.62, 9.4, 7.5), 0.0)
	if k.lod >= 2:
		return
	docks(k, -19.0, 11.5, -7.0, 8)
	sleek(k, Vector3(18.0, 0.14, -8.5), Vector3(8.0, 7.0, 5.0), Color("#eceff1"), 0.5, 4.5, false)
	M.solar_array(k, Vector3(-5.0, 11.3, 7.5), 9, 10, 2.8, 1.8)
	fans(k, Vector3(14.0, 11.2, 14.0), 3, 2)
	for i: int in range(5 if k.lod == 0 else 3):
		trailer(k, Vector3(-19.0 + float(i) * 4.36 + (4.36 if i > 2 else 0.0), 0.14, -12.6), 1 if i % 2 == 0 else 2)
	k.paint(Color("#e8e8e4"), 0.8, 0.0, 0.2)
	for i: int in range(10):
		k.box(Vector3(0.14, 0.03, 9.0), Vector3(-21.2 + float(i) * 4.36, 0.17, -12.6), 0.0)
	for i: int in range(6 if k.lod == 0 else 3):
		k.livery(1 + i % 2, 0.4, 0.1, 0.2)
		k.box(Vector3(1.9, 1.9, 4.2), Vector3(7.0 + float(i) * 2.7, 1.3, -20.0), 0.18)
		k.rubber()
		for z: float in [-1.3, 1.3]:
			k.cyl(0.36, 1.9, Vector3(7.0 + float(i) * 2.7, 0.5, -20.0 + z), "x", 10)
	B.lamps(k, 22.5)


# ===== 리튬 채굴장: 색이 다른 증발 못, 소금 더미, 처리동 =====
static func _lithium(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#a89c84"), Color("#8b8069"))
	var hues: Array = [Color("#0f5f6b"), Color("#2b8577"), Color("#5f9a5c"), Color("#a9a548"), Color("#1f7391"), Color("#b79a52")]
	for i: int in range(6):
		var c := Vector3(-16.0 + float(i % 3) * 13.2, 0, -14.5 + float(i / 3) * 14.0)
		k.paint(Color("#ece7da"), 0.9, 0.0, 0.2)
		k.box(Vector3(12.4, 0.7, 13.0), c + Vector3(0, 0.36, 0), 0.0)
		k.paint(hues[i], 0.07, 0.0, 0.05)
		k.box(Vector3(11.2, 0.06, 11.8), c + Vector3(0, 0.73, 0), 0.0)
		if k.lod == 0:
			k.paint(Color("#ece7da"), 0.9, 0.0, 0.2)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.6, 0.22, 13.0), c + Vector3(s * 5.9, 0.82, 0), 0.05)
				k.box(Vector3(12.4, 0.22, 0.6), c + Vector3(0, 0.82, s * 6.2), 0.05)
	B.hall(k, Vector3(6.5, 0.14, 17.0), Vector3(22.0, 7.5, 9.0), Color("#c9d0d3"), Color("#4d7d86"), 6, 3)
	M.cargo_pile(k, Vector3(-16.5, 0.14, 17.0), Vector2(9.0, 9.0), 4.6, Color("#f0eee6"), 4, false)
	if k.lod >= 2:
		return
	M.conveyor(k, Vector3(-4.5, 1.5, 17.0), Vector3(-14.5, 6.0, 17.0), 1.2, false, 2)
	for i: int in range(3):
		M.cyl_tank(k, Vector3(20.6, 0.14, 12.5 + float(i) * 4.4), 1.8, 5.5, Color("#e2e6e8"), Color("#4d7d86"))
	M.smooth_pipe(k, [Vector3(-9.4, 0.9, -21.0), Vector3(-9.4, 0.9, 6.0), Vector3(-9.4, 0.9, 13.0)], 0.18, 0.4, 7)
	M.smooth_pipe(k, [Vector3(3.8, 0.9, -21.0), Vector3(3.8, 0.9, 6.0), Vector3(3.8, 0.9, 12.5)], 0.18, 0.4, 7)
	B._excavator(k, Vector3(-20.0, 0.16, 10.0), 3.6)
	M.lamp_post(k, Vector3(-22.0, 0.14, 21.5), 9.0, PI * 0.75)
	M.lamp_post(k, Vector3(22.0, 0.14, -21.5), 9.0, -PI * 0.25)


# ===== 배터리 기가팩토리: 길고 매끈한 건물 둘, 지붕 가득 태양전지 =====
static func _giga(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#9da29f"))
	sleek(k, Vector3(-2.0, 0.14, 13.0), Vector3(43.0, 10.5, 19.0), WHITE, 0.82, 1.2)
	sleek(k, Vector3(-6.0, 0.14, -5.5), Vector3(35.0, 7.5, 13.0), Color("#c9d2d6"), 0.72, 1.4)
	k.livery(1, 0.3, 0.15, 0.08)
	k.box(Vector3(43.2, 1.2, 0.14), Vector3(-2.0, 6.6, 3.42), 0.0)
	k.box(Vector3(35.2, 0.7, 0.14), Vector3(-6.0, 2.8, -12.1), 0.0)
	if k.lod >= 2:
		return
	M.solar_array(k, Vector3(-4.0, 10.8, 13.0), 6, 11, 2.8, 1.9)
	M.solar_array(k, Vector3(-9.0, 7.8, -5.5), 4, 8, 2.8, 1.9)
	fans(k, Vector3(15.5, 10.7, 8.0), 2, 4)
	docks(k, -20.0, -8.0, -12.0, 4)
	for j: int in range(3):
		k.paint(Color("#eef1f2"), 0.35, 0.3, 0.1)
		k.box(Vector3(2.3, 2.6, 6.0), Vector3(14.6 + float(j) * 2.9, 1.45, -8.0), 0.05)
	for i: int in range(3 if k.lod == 0 else 2):
		k.glow(Color("#4be38a"), 0.8)
		k.box(Vector3(0.3, 0.3, 0.05), Vector3(14.6 + float(i) * 2.9, 2.2, -11.05), 0.0)
	for i: int in range(3):
		k.paint(Color("#dfe4e6"), 0.25, 0.7, 0.1)
		k.lathe([[0.2, 1.4], [8.0, 1.4], [8.9, 0.2]], Vector3(15.0 + float(i) * 3.3, 0.14, 0.0), "y", 20, 0.5)
	trailer(k, Vector3(-20.0, 0.14, -17.6), 1)
	trailer(k, Vector3(-12.0, 0.14, -17.6), 2)
	trees(k, [Vector3(0.0, 0.14, -20.0), Vector3(5.0, 0.14, -20.0), Vector3(10.0, 0.14, -20.0), Vector3(20.5, 0.14, -20.0)])
	M.fence_perimeter(k, 24.0, 24.0, 5.0, 2.2, Color("#7d868c"))
	B.lamps(k, 22.0)


# ===== 전기차 공장: 물결 지붕, 유리 전시동, 새 차 줄, 충전소 =====
static func _ev(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#55595c"))
	k.paint(WHITE, 0.4, 0.35, 0.15)
	k.box(Vector3(44.0, 7.5, 24.0), Vector3(0, 3.9, 10.5), 0.04)
	k.paint(Color("#b9c3c9"), 0.35, 0.55, 0.15)
	var waves: int = 4
	for i: int in range(waves):
		var pts: Array = []
		for j: int in range(9 if k.lod == 0 else 5):
			var u: float = float(j) / float(8 if k.lod == 0 else 4)
			pts.append(Vector2(-22.3 + (float(i) + 1.0 - u) * 44.6 / float(waves), 7.6 + sin(u * PI) * 2.3))
		k.extrude(pts, -1.8, 22.8, 0.3)
	k.lit_glass()
	k.box(Vector3(43.0, 3.2, 0.14), Vector3(0, 4.0, -1.55), 0.0)
	if k.lod >= 2:
		return
	k.paint(Color("#cfd6da"), 0.35, 0.6, 0.1)
	for i: int in range(19):
		k.box(Vector3(0.14, 3.4, 0.16), Vector3(-21.4 + float(i) * 2.38, 4.0, -1.62), 0.0)
	k.livery(1, 0.3, 0.15, 0.08)
	k.box(Vector3(44.2, 0.9, 0.16), Vector3(0, 6.6, -1.6), 0.0)
	k.paint(Color("#79a7b8"), 0.06, 0.2, 0.0)
	k.cyl(5.0, 5.5, Vector3(15.0, 2.9, -6.5), "y", 30)
	k.paint(Color("#e6eaec"), 0.4, 0.4, 0.1)
	k.cyl(5.6, 0.5, Vector3(15.0, 5.9, -6.5), "y", 30)
	var cols: Array = [Color("#c9382f"), Color("#e9ecee"), Color("#2c5f9e"), Color("#30353a"), Color("#4d9a86"), Color("#d8a53a")]
	var n: int = 21 if k.lod == 0 else 8
	for i: int in range(n):
		car(k, Vector3(-20.5 + float(i % 7) * 3.6, 0.16, -8.0 - float(i / 7) * 5.4), cols[(i * 5 + i / 7) % cols.size()])
	for i: int in range(5):
		k.paint(Color("#f0f2f3"), 0.4, 0.2, 0.1)
		k.box(Vector3(0.6, 1.9, 0.5), Vector3(8.5 + float(i) * 2.9, 1.1, -15.2), 0.08)
		k.glow(Color("#59f0b0"), 0.9)
		k.box(Vector3(0.36, 0.5, 0.04), Vector3(8.5 + float(i) * 2.9, 1.6, -15.47), 0.0)
	k.paint(Color("#dfe4e6"), 0.4, 0.4, 0.1)
	k.box(Vector3(15.0, 0.25, 4.5), Vector3(14.3, 4.0, -16.5), 0.03)
	for x: float in [7.6, 21.0]:
		k.cyl(0.14, 3.9, Vector3(x, 2.0, -15.6), "y", 8)
	for s: float in [-1.0, 1.0]:
		for i: int in range(6):
			k.paint(Color("#aeb8be"), 0.45, 0.4, 0.2)
			k.box(Vector3(0.14, 7.4, 0.3), Vector3(s * 22.05, 3.85, -0.5 + float(i) * 4.4), 0.0)
		for i: int in range(5):
			M.window_recess_x(k, s, s * 22.0, 4.4, 1.7 + float(i) * 4.4, 3.2, 1.5)
	B.lamps(k, 22.5)


static func car(k: MeshKit, p: Vector3, col: Color) -> void:
	k.paint(col, 0.22, 0.35, 0.05)
	k.box(Vector3(1.75, 0.62, 4.1), p + Vector3(0, 0.62, 0), 0.16)
	k.paint(Color("#12181e"), 0.08, 0.1, 0.0)
	k.box(Vector3(1.45, 0.5, 2.1), p + Vector3(0, 1.14, 0.2), 0.16)
	if k.lod == 0:
		k.rubber()
		for z: float in [-1.25, 1.25]:
			k.cyl(0.31, 1.78, p + Vector3(0, 0.31, z), "x", 8)


# ===== 그린수소: 구형 탱크, 전해조 줄, 풍력 발전기, 태양전지 =====
static func _hydrogen(k: MeshKit) -> void:
	M.base_pad(k, 48.0, 48.0, Color("#a9afac"))
	for i: int in range(3):
		M.sphere_tank(k, Vector3(-16.0 + float(i) * 11.0, 0.14, 15.0), 4.3, Color("#eef2f3"), Color("#2fa8a0"))
	sleek(k, Vector3(-9.0, 0.14, -1.0), Vector3(26.0, 6.5, 10.0), Color("#d5e3e2"), 0.6, 1.6)
	var tw := Vector3(17.5, 0.14, 11.0)
	k.paint(Color("#eef1f2"), 0.4, 0.1, 0.1)
	k.cone(0.95, 0.5, 27.0, tw + Vector3(0, 13.5, 0), "y", 16)
	k.box(Vector3(1.3, 1.4, 3.4), tw + Vector3(0, 27.4, 0.2), 0.2)
	for i: int in range(3):
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.BACK, 0.4 + TAU * float(i) / 3.0), tw + Vector3(0, 27.4, -1.8))
		k.loft([[Vector3(-0.35, 0.3, -0.1), Vector3(-0.35, 0.3, 0.1), Vector3(0.45, 0.3, 0.1), Vector3(0.45, 0.3, -0.1)], [Vector3(-0.3, 4.0, -0.06), Vector3(-0.3, 4.0, 0.06), Vector3(0.75, 4.0, 0.06), Vector3(0.75, 4.0, -0.06)], [Vector3(-0.05, 12.0, -0.03), Vector3(-0.05, 12.0, 0.03), Vector3(0.15, 12.0, 0.03), Vector3(0.15, 12.0, -0.03)]], true, true, true, 0.3)
		k.xf = keep
	k.ball(0.75, tw + Vector3(0, 27.4, -1.9), 12)
	if k.lod >= 2:
		return
	k.livery(1, 0.35, 0.1, 0.1)
	k.box(Vector3(26.2, 0.8, 0.14), Vector3(-9.0, 5.7, -6.12), 0.0)
	for i: int in range(8 if k.lod == 0 else 4):
		var x: float = -20.0 + float(i) * 3.1
		k.paint(Color("#dfe6e6"), 0.3, 0.6, 0.12)
		k.cyl(0.95, 5.0, Vector3(x, 1.5, -12.0), "z", 18, 0.1)
		k.paint(Color("#2fa8a0"), 0.4, 0.3, 0.15)
		for z: float in [-13.6, -12.0, -10.4]:
			k.cyl(1.05, 0.28, Vector3(x, 1.5, z), "z", 18)
		k.steel()
		k.box(Vector3(1.6, 0.6, 4.0), Vector3(x, 0.4, -12.0), 0.0)
	M.pipe_rack(k, Vector3(-21.0, 0.14, 7.0), Vector3(12.0, 0.14, 7.0), 5.0, 3, [Color("#2fa8a0"), Color("#e6eaec"), Color("#5b9fd0")])
	for i: int in range(3):
		M.smooth_pipe(k, [Vector3(-16.0 + float(i) * 11.0, 9.0, 15.0), Vector3(-16.0 + float(i) * 11.0, 10.2, 12.0), Vector3(-16.0 + float(i) * 11.0, 5.2, 7.0)], 0.22, 0.6, 8)
	M.solar_array(k, Vector3(14.5, 0.14, -8.0), 6, 5, 2.9, 1.9)
	M.fence_perimeter(k, 24.0, 24.0, 6.0, 2.2, Color("#7d868c"))
	B.lamps(k, 22.0)
