class_name RegionalModels
extends RefCounted

# 땅마다 다른 집: 사막의 흙벽 집, 북극의 색색 나무집, 삼각주의 기와집. 터는 한 칸 16x16m 안, 앞은 -Z.

const B := preload("res://scripts/models/building_models.gd")

const ADOBE := Color("#c99a68")
const ADOBE_B := Color("#d9b48a")
const BEAM := Color("#6a4527")
const SNOW := Color("#eef3f6")

# ===== B9 공용 팔레트 (ACES 톤매핑 + model_pbr 셰이더 기준 보정) =====
# 메마른 땅(사막) 팔레트: 거칠기 0.94로 흙회벽 질감을 유지하고 평지붕도 어두운 타르로 바뀌지 않게 한다
const D_MUD_A := Color("#bc8958")
const D_MUD_B := Color("#cc9d6c")
const D_MUD_C := Color("#a87547")
const D_PLASTER := Color("#d4b48a")
const D_GROUND := Color("#b89162")
const D_STONE := Color("#917857")
const D_WOOD := Color("#54331b")
const D_WOOD_LT := Color("#754e2e")
const D_TEAL := Color("#23666e")
const D_TERRACOTTA := Color("#a64b2c")
const D_TANK := Color("#9ba6b0")

# 눈 덮인 땅 팔레트: 눈은 rough 0.95 (stuff=7 알갱이)로 깨끗한 설백 유지
const S_SNOW := Color("#e8eff5")
const S_SNOW_SHADE := Color("#cdd9e6")
const S_GROUND := Color("#dce5ec")
const S_STONE := Color("#6d7278")
const S_STONE_DARK := Color("#4f545c")
const S_WOOD_DARK := Color("#4d3320")
const S_WOOD_WARM := Color("#7d5432")
const S_RED := Color("#8a3128")
const S_OCHRE := Color("#b8822e")
const S_BLUE := Color("#2f546d")
const S_CREAM := Color("#d1cabd")
const S_ROOF := Color("#30363e")
const S_ROOF_WARM := Color("#4a332b")
const S_GREEN := Color("#2a4f3c")

# 섬 팔레트: 흰 회벽은 rough 0.82(회벽 결), 파란 문/덧문은 짙은 해안 코발트/청색
const I_WHITE := Color("#e2dfd8")
const I_WHITE_WARM := Color("#dad4c8")
const I_BLUE := Color("#235b94")
const I_BLUE_LT := Color("#3978b5")
const I_BLUE_DARK := Color("#1a426e")
const I_STONE := Color("#8f8a80")
const I_STONE_LT := Color("#aca598")
const I_TERRACOTTA := Color("#a85236")
const I_WOOD := Color("#6e4c30")
const I_VINE_A := Color("#36612d")
const I_VINE_B := Color("#487a38")
const I_FLOWER_A := Color("#b83b68")
const I_FLOWER_B := Color("#c76238")
const I_GROUND := Color("#c4baaa")


static func names() -> Array:
	return [
		"adobe_house_a", "adobe_house_b", "adobe_shop_a",
		"nordic_house_a", "nordic_house_b", "nordic_shop_a",
		"tile_house_a", "tile_house_b", "tile_shop_a",
		"desert_house_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"adobe_house_a": _adobe(k, ADOBE, 0)
		"adobe_house_b": _adobe(k, ADOBE_B, 1)
		"adobe_shop_a": _adobe_shop(k)
		"nordic_house_a": _nordic(k, Color("#a3342a"), 0)
		"nordic_house_b": _nordic(k, Color("#d59a2f"), 1)
		"nordic_shop_a": _nordic(k, Color("#2f6b86"), 2)
		"tile_house_a": _tiled(k, 0)
		"tile_house_b": _tiled(k, 1)
		"tile_shop_a": _tiled(k, 2)
		"desert_house_a": _desert_house_a(k)
	return k


static func _b(k: MeshKit, x: float) -> float:
	return x if k.lod == 0 else 0.0


# 앞(-Z)이나 뒤(+Z) 벽의 창. s: -1 앞, 1 뒤
static func _win(k: MeshKit, p: Vector3, w: float, h: float, s: float, frame: Color, cross: bool = true) -> void:
	if k.lod == 2:
		return
	k.paint(frame, 0.7, 0.0, 0.3)
	k.box(Vector3(w + 0.26, h + 0.26, 0.16), p, _b(k, 0.02))
	k.lit_glass().box(Vector3(w, h, 0.05), p + Vector3(0, 0, s * 0.07), 0.0)
	if k.lod == 0 and cross:
		k.paint(frame, 0.7, 0.0, 0.3).box(Vector3(0.06, h, 0.05), p + Vector3(0, 0, s * 0.10), 0.0)
		k.box(Vector3(w, 0.06, 0.05), p + Vector3(0, 0, s * 0.10), 0.0)


# 옆벽(±X)의 창
static func _side_win(k: MeshKit, p: Vector3, w: float, h: float, s: float, frame: Color) -> void:
	k.at(p, Vector3(0, -s * PI * 0.5, 0))
	_win(k, Vector3.ZERO, w, h, -1.0, frame)
	k.home()


static func _door(k: MeshKit, p: Vector3, col: Color, w: float = 1.1, h: float = 2.2) -> void:
	if k.lod == 2:
		return
	k.paint(BEAM, 0.75, 0.0, 0.4).box(Vector3(w + 0.3, h + 0.16, 0.18), p + Vector3(0, h * 0.5, 0), 0.0)
	k.paint(col, 0.55, 0.0, 0.3).box(Vector3(w, h, 0.10), p + Vector3(0, h * 0.5, -0.09), _b(k, 0.02))
	if k.lod == 0:
		k.brass().ball(0.05, p + Vector3(w * 0.36, h * 0.48, -0.17), 6)


# 흙벽 덩어리: 위로 갈수록 조금 좁고 모서리가 둥글다
static func _mud(k: MeshKit, c: Vector3, size: Vector3, col: Color) -> void:
	k.paint(col, 0.94, 0.0, 0.34)
	k.box(size, c + Vector3(0, size.y * 0.5, 0), _b(k, 0.22))
	# 낮은 옥상 담
	for e: Array in [[Vector3(size.x, 0.6, 0.35), Vector3(0, 0, -size.z * 0.5 + 0.18)], [Vector3(size.x, 0.6, 0.35), Vector3(0, 0, size.z * 0.5 - 0.18)], [Vector3(0.35, 0.6, size.z), Vector3(-size.x * 0.5 + 0.18, 0, 0)], [Vector3(0.35, 0.6, size.z), Vector3(size.x * 0.5 - 0.18, 0, 0)]]:
		if k.lod < 2:
			k.box(e[0], c + Vector3(0, size.y + 0.2, 0) + (e[1] as Vector3), _b(k, 0.12))
	if k.lod == 0:
		# 벽 밖으로 나온 통나무 서까래
		k.wood(BEAM)
		var n: int = maxi(3, int(size.x / 1.3))
		for i: int in range(n):
			k.cyl(0.11, 0.55, c + Vector3((float(i) + 0.5) / float(n) * size.x - size.x * 0.5, size.y - 0.45, -size.z * 0.5 - 0.22), "z", 8)


static func _yard(k: MeshKit, col: Color) -> void:
	k.paint(col, 0.95, 0.0, 0.4).box(Vector3(14.6, 0.14, 14.6), Vector3(0, 0.07, 0), 0.0)


static func _pot(k: MeshKit, p: Vector3) -> void:
	k.paint(Color("#a8552f"), 0.85, 0.0, 0.3).lathe([[0.0, 0.24], [0.35, 0.40], [0.65, 0.34], [0.75, 0.24]], p, "y", 10, 0.8)
	k.paint(Color("#4d7d3a"), 0.9, 0.0, 0.1).ball(0.36, p + Vector3(0, 1.0, 0), 8)


static func _adobe(k: MeshKit, col: Color, kind: int) -> void:
	_yard(k, Color("#c8a878"))
	var flip: float = -1.0 if kind == 1 else 1.0
	_mud(k, Vector3(-1.4 * flip, 0.1, 1.2), Vector3(8.6, 3.4, 7.4), col)
	_mud(k, Vector3(-2.6 * flip, 3.4, 2.2), Vector3(5.2, 3.0, 5.0), col.lightened(0.05))
	_mud(k, Vector3(4.4 * flip, 0.1, 2.0), Vector3(3.6, 2.8, 5.2), col.darkened(0.05))
	var teal := Color("#2f7f86") if kind == 0 else Color("#7a3f2c")
	_door(k, Vector3(-1.4 * flip, 0.14, -2.52), teal)
	_win(k, Vector3(-4.1 * flip, 1.9, -2.52), 0.9, 1.0, -1.0, teal)
	_win(k, Vector3(1.4 * flip, 1.9, -2.52), 0.9, 1.0, -1.0, teal)
	_win(k, Vector3(-2.6 * flip, 5.1, -0.32), 1.0, 1.0, -1.0, teal)
	_win(k, Vector3(4.4 * flip, 1.6, -0.62), 0.9, 0.9, -1.0, teal)
	_win(k, Vector3(-2.6 * flip, 1.9, 4.92), 1.0, 1.0, 1.0, teal)
	_win(k, Vector3(0.6 * flip, 1.9, 4.92), 1.0, 1.0, 1.0, teal)
	for s: float in [-1.0, 1.0]:
		_side_win(k, Vector3(-1.4 * flip + s * 4.32, 1.9 if s * flip < 0.0 else 3.0, 0.6), 0.9, 0.7, s, teal)
	# 앞마당 담과 나무 그늘
	k.paint(col.darkened(0.08), 0.95, 0.0, 0.4)
	k.box(Vector3(5.2, 1.1, 0.4), Vector3(-4.6, 0.65, -6.9), _b(k, 0.12))
	k.box(Vector3(5.2, 1.1, 0.4), Vector3(4.6, 0.65, -6.9), _b(k, 0.12))
	k.wood(BEAM)
	for x: float in [2.8, 6.2]:
		k.cyl(0.10, 2.5, Vector3(x * flip, 1.35, -4.8), "y", [8, 5, 3][k.lod])
	k.box(Vector3(4.2, 0.14, 4.0), Vector3(4.5 * flip, 2.66, -2.9), 0.0)
	if k.lod == 0:
		for i: int in range(7):
			k.box(Vector3(0.10, 0.12, 4.3), Vector3(4.5 * flip - 1.9 + float(i) * 0.62, 2.80, -2.95), 0.0)
		_pot(k, Vector3(-2.6 * flip, 0.14, -3.4))
		_pot(k, Vector3(-0.2 * flip, 0.14, -3.3))
		k.wood().tube([Vector3(1.2 * flip, 0.2, 4.0 + 1.6), Vector3(1.2 * flip, 4.2, 5.05)], 0.05, 5)
		k.tube([Vector3(1.8 * flip, 0.2, 4.0 + 1.6), Vector3(1.8 * flip, 4.2, 5.05)], 0.05, 5)
		for i: int in range(8):
			k.box(Vector3(0.6, 0.05, 0.05), Vector3(1.5 * flip, 0.6 + float(i) * 0.46, 5.54 - float(i) * 0.063), 0.0)
		k.paint(Color("#c9ced3"), 0.4, 0.5, 0.3).cyl(0.7, 1.2, Vector3(2.0 * flip, 4.2, 3.2), "y", 14)


static func _adobe_shop(k: MeshKit) -> void:
	_yard(k, Color("#c8a878"))
	_mud(k, Vector3(0, 0.1, 1.6), Vector3(13.0, 4.4, 8.4), ADOBE_B)
	_mud(k, Vector3(0, 4.4, 2.4), Vector3(5.0, 2.8, 5.0), ADOBE)
	# 아치 회랑
	k.paint(ADOBE_B.lightened(0.06), 0.94, 0.0, 0.3)
	k.box(Vector3(13.0, 0.9, 0.7), Vector3(0, 3.6, -5.0), _b(k, 0.12))
	k.box(Vector3(13.0, 0.3, 2.6), Vector3(0, 4.0, -3.9), 0.0)
	for i: int in range(5):
		k.box(Vector3(0.8, 3.1, 0.7), Vector3(-6.0 + float(i) * 3.0, 1.65, -5.0), _b(k, 0.12))
	for i: int in range(4):
		var x: float = -4.5 + float(i) * 3.0
		if i == 1:
			_door(k, Vector3(x, 0.14, -2.62), Color("#2f7f86"), 1.3, 2.4)
		else:
			_win(k, Vector3(x, 1.7, -2.62), 1.6, 1.5, -1.0, BEAM)
		_win(k, Vector3(x, 2.4, 5.82), 1.0, 1.0, 1.0, BEAM)
	_win(k, Vector3(0, 6.0, -0.12), 1.6, 1.0, -1.0, BEAM)
	if k.lod == 0:
		for i: int in range(3):
			k.paint([Color("#c0452f"), Color("#d9a13a"), Color("#2f7f86")][i], 0.9, 0.0, 0.2)
			k.at(Vector3(-4.6 + float(i) * 4.4, 2.5, -6.1), Vector3(0.35, 0, 0)).box(Vector3(2.6, 0.06, 2.0), Vector3.ZERO, 0.0)
			k.home()
			k.wood().box(Vector3(2.4, 0.8, 0.8), Vector3(-4.6 + float(i) * 4.4, 0.54, -6.2), 0.03)
			for j: int in range(4):
				k.paint([Color("#d8792c"), Color("#7da33a"), Color("#b8322a"), Color("#e3c04a")][(i + j) % 4], 0.8, 0.0, 0.1).ball(0.26, Vector3(-5.5 + float(i) * 4.4 + float(j) * 0.6, 1.02, -6.2), 7)
		_pot(k, Vector3(6.4, 0.14, -6.2))
		k.livery(1, 0.6).box(Vector3(3.0, 0.7, 0.10), Vector3(0, 3.65, -5.42), 0.02)


# 맞배지붕. 두께가 있는 판 둘
static func _gable(k: MeshKit, w: float, z0: float, z1: float, y: float, rise: float, over: float, col: Color, thick: float = 0.28) -> void:
	k.paint(col, 0.85, 0.0, 0.25)
	var h: float = w * 0.5 + over
	var drop: float = rise * over / (w * 0.5)
	for s: float in [-1.0, 1.0]:
		var a := Vector2(s * h, y - drop)
		var b := Vector2(-s * 0.05, y + rise)
		var prof: Array = [a, b, b + Vector2(0, thick), a + Vector2(0, thick)]
		k.extrude(prof, z0, z1, 0.3)


static func _nordic(k: MeshKit, col: Color, kind: int) -> void:
	k.paint(Color("#d7dde0"), 0.95, 0.0, 0.1).box(Vector3(14.6, 0.16, 14.6), Vector3(0, 0.08, 0), 0.0)
	var w: float = 7.6 if kind != 2 else 10.6
	var d: float = 9.0 if kind != 2 else 8.0
	var h: float = 5.6 if kind != 1 else 3.6
	k.paint(Color("#7c7f82"), 0.92, 0.0, 0.45).box(Vector3(w + 0.3, 0.7, d + 0.3), Vector3(0, 0.45, 0.8), 0.0)
	k.paint(col, 0.75, 0.0, 0.22).box(Vector3(w, h, d), Vector3(0, 0.7 + h * 0.5, 0.8), 0.0)
	k.extrude([Vector2(-w * 0.5, 0.7 + h), Vector2(w * 0.5, 0.7 + h), Vector2(0, 0.7 + h + w * 0.46)], 0.8 - d * 0.5, 0.8 + d * 0.5, 0.3)
	var white := Color("#f2f1ec")
	# 모서리 흰 널
	k.paint(white, 0.7, 0.0, 0.2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0.26, h, 0.26), Vector3(x * w * 0.5, 0.7 + h * 0.5, 0.8 + z * d * 0.5), 0.0)
	if k.lod == 0:
		# 세로 널벽의 결
		k.paint(col.darkened(0.12), 0.8, 0.0, 0.25)
		for i: int in range(int(w / 0.6)):
			var x: float = -w * 0.5 + 0.35 + float(i) * 0.6
			k.box(Vector3(0.05, h - 0.1, 0.05), Vector3(x, 0.7 + h * 0.5, 0.8 - d * 0.5 - 0.01), 0.0)
			k.box(Vector3(0.05, h - 0.1, 0.05), Vector3(x, 0.7 + h * 0.5, 0.8 + d * 0.5 + 0.01), 0.0)
	_gable(k, w, 0.8 - d * 0.5 - 0.5, 0.8 + d * 0.5 + 0.5, 0.7 + h, w * 0.46, 0.55, Color("#3b4046"))
	_gable(k, w - 0.3, 0.8 - d * 0.5 - 0.35, 0.8 + d * 0.5 + 0.35, 0.98 + h + 0.14, w * 0.46, 0.45, SNOW, 0.26)
	var floors: int = 2 if h > 5.0 else 1
	var zf: float = 0.8 - d * 0.5 - 0.06
	var zb: float = 0.8 + d * 0.5 + 0.06
	for f: int in range(floors):
		var y: float = 2.3 + float(f) * 2.7
		var cols: Array = [-2.2, 2.2] if kind != 2 else [-3.6, -1.2, 1.2, 3.6]
		for x: float in cols:
			_win(k, Vector3(x, y, zf), 1.1 if not (kind == 2 and f == 0) else 1.8, 1.3 if not (kind == 2 and f == 0) else 1.6, -1.0, white)
			_win(k, Vector3(x, y, zb), 1.1, 1.3, 1.0, white)
		for z: float in [-1.6, 2.6]:
			for s: float in [-1.0, 1.0]:
				_side_win(k, Vector3(s * (w * 0.5 + 0.06), y, z), 1.0, 1.2, s, white)
	_win(k, Vector3(0, 0.7 + h + w * 0.17, zf), 0.9, 0.9, -1.0, white)
	# 현관과 계단
	_door(k, Vector3(0, 0.7, zf), Color("#29404c"))
	k.wood(Color("#8a6a48")).box(Vector3(3.0, 0.5, 2.0), Vector3(0, 0.40, zf - 1.0), 0.0)
	if k.lod < 2:
		k.paint(white, 0.7, 0.0, 0.2)
		for x: float in [-1.3, 1.3]:
			k.box(Vector3(0.16, 2.5, 0.16), Vector3(x, 1.9, zf - 1.8), 0.0)
		k.paint(Color("#3b4046"), 0.85, 0.0, 0.2).box(Vector3(3.4, 0.16, 2.4), Vector3(0, 3.2, zf - 1.1), 0.0)
		k.paint(SNOW, 0.95, 0.0, 0.05).box(Vector3(3.3, 0.22, 2.3), Vector3(0, 3.38, zf - 1.1), _b(k, 0.08))
	k.paint(Color("#8c4a38"), 0.9, 0.0, 0.4).box(Vector3(0.9, 2.4, 0.9), Vector3(w * 0.22, 0.7 + h + w * 0.46, 2.6), 0.0)
	if k.lod == 0:
		k.paint(SNOW, 0.95, 0.0, 0.05).box(Vector3(1.0, 0.18, 1.0), Vector3(w * 0.22, 1.95 + h + w * 0.46, 2.6), 0.06)
		k.glow(Color("#ffd89a"), 0.9, true).box(Vector3(0.16, 0.26, 0.16), Vector3(0.95, 2.75, zf - 0.25), 0.02)
		# 장작더미와 눈 쌓인 덤불
		for i: int in range(12):
			k.wood(Color("#9a7550") if i % 2 == 0 else Color("#83603f")).cyl(0.16, 1.2, Vector3(-w * 0.5 - 0.9, 0.34 + float(i / 4) * 0.30, 1.4 + float(i % 4) * 0.34), "x", 7)
		for p: Vector3 in [Vector3(-5.6, 0.5, -5.2), Vector3(5.4, 0.5, -5.0), Vector3(5.8, 0.5, 4.4)]:
			k.paint(SNOW, 0.95, 0.0, 0.08).ball(0.9, p, 10, Vector3(1.0, 0.7, 1.0))
		if kind == 2:
			k.livery(1, 0.5).box(Vector3(6.4, 0.7, 0.14), Vector3(0, 3.95, zf - 0.06), 0.03)


# 끝이 들린 기와지붕
static func _hip(k: MeshKit, c: Vector3, w: float, d: float, rise: float, col: Color) -> void:
	k.paint(col, 0.78, 0.05, 0.3)
	var n: int = [6, 3, 1][k.lod]
	var rings: Array = []
	# 처마 밑에서 바깥으로, 다시 용마루까지
	for i: int in range(n + 2):
		var u: float = 0.0 if i == 0 else float(i - 1) / float(n)
		var grow: float = 1.0 - u
		var lift: float = pow(grow, 3.0) * 0.55
		var y: float = -0.18 if i == 0 else rise * pow(u, 1.35)
		var hx: float = lerpf(w * 0.18, w * 0.5, grow)
		var hz: float = lerpf(0.12, d * 0.5, grow)
		var ring: Array = []
		for e: Array in [[-1, -1, 1.0], [0, -1, 0.0], [1, -1, 1.0], [1, 0, 0.0], [1, 1, 1.0], [0, 1, 0.0], [-1, 1, 1.0], [-1, 0, 0.0]]:
			ring.append(c + Vector3(float(e[0]) * hx, y + lift * float(e[2]), float(e[1]) * hz))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.35)
	if k.lod == 0:
		k.paint(col.darkened(0.25), 0.7, 0.05, 0.3).box(Vector3(w * 0.40, 0.34, 0.36), c + Vector3(0, rise + 0.10, 0), 0.05)
		# 기왓골
		k.paint(col.lightened(0.08), 0.75, 0.05, 0.25)
		var m: int = int(w / 0.75)
		for s: float in [-1.0, 1.0]:
			for i: int in range(m):
				var x: float = (float(i) + 0.5) / float(m) * w - w * 0.5
				var stop: float = clampf(1.0 - (absf(x) - w * 0.18) / (w * 0.32), 0.12, 1.0)
				var pts: Array = []
				for q: int in range(4):
					var u: float = float(q) / 3.0 * stop * 0.96
					var edge: float = pow(absf(x) / (w * 0.5), 1.0) if q == 0 else 0.0
					pts.append(c + Vector3(x, rise * pow(u, 1.35) + pow(1.0 - u, 3.0) * 0.55 * edge + 0.05, s * lerpf(d * 0.5, 0.12, u)))
				k.tube(pts, 0.075, 4)


static func _tiled(k: MeshKit, kind: int) -> void:
	k.paint(Color("#a59f92"), 0.92, 0.0, 0.4).box(Vector3(14.6, 0.14, 14.6), Vector3(0, 0.07, 0), 0.0)
	var roof: Color = [Color("#47525c"), Color("#7a4a38"), Color("#3f5a58")][kind]
	var wall: Color = [Color("#ece4d2"), Color("#e0cfae"), Color("#e9dcc4")][kind]
	var w: float = 9.6
	k.paint(Color("#8d8a82"), 0.92, 0.0, 0.4).box(Vector3(w + 1.4, 0.7, 7.6), Vector3(0, 0.45, 1.6), _b(k, 0.05))
	var floors: int = 1 if kind == 0 else 2
	for f: int in range(floors):
		var fw: float = w - float(f) * 1.8
		var fd: float = 6.2 - float(f) * 1.4
		var y: float = 0.8 + float(f) * 3.9
		k.paint(wall, 0.88, 0.0, 0.22).box(Vector3(fw, 2.9, fd), Vector3(0, y + 1.45, 1.6), 0.0)
		k.wood(Color("#5d3322"))
		var n: int = 5
		for i: int in range(n):
			var x: float = (float(i) / float(n - 1) - 0.5) * fw
			for z: float in [1.6 - fd * 0.5, 1.6 + fd * 0.5]:
				k.box(Vector3(0.24, 2.9, 0.24), Vector3(x, y + 1.45, z), 0.0)
		k.box(Vector3(fw + 0.3, 0.26, fd + 0.3), Vector3(0, y + 2.85, 1.6), 0.0)
		for i: int in range(n - 1):
			var x: float = ((float(i) + 0.5) / float(n - 1) - 0.5) * fw
			if f == 0 and (i == 1 if kind != 2 else false):
				_door(k, Vector3(x, y, 1.6 - fd * 0.5 - 0.04), Color("#7d2c20"), 1.3, 2.3)
			else:
				_lattice(k, Vector3(x, y + 1.45, 1.6 - fd * 0.5 - 0.06), fw / float(n - 1) - 0.7, 1.6, -1.0)
			_lattice(k, Vector3(x, y + 1.55, 1.6 + fd * 0.5 + 0.06), fw / float(n - 1) - 0.9, 1.2, 1.0)
		for s: float in [-1.0, 1.0]:
			_side_win(k, Vector3(s * (fw * 0.5 + 0.06), y + 1.55, 1.6), 1.6, 1.2, s, Color("#5d3322"))
		_hip(k, Vector3(0, y + 3.05, 1.6), fw + 2.6, fd + 2.6, 2.3 if f == floors - 1 else 0.95, roof)
	if k.lod == 2:
		return
	# 마당: 담, 연못, 대나무, 등
	k.paint(wall.darkened(0.06), 0.9, 0.0, 0.3)
	for x: float in [-4.6, 4.6]:
		k.box(Vector3(5.2, 1.5, 0.35), Vector3(x, 0.88, -6.9), 0.0)
	k.paint(roof, 0.8, 0.0, 0.3)
	for x: float in [-4.6, 4.6]:
		k.extrude([Vector2(x - 2.7, 1.62), Vector2(x + 2.7, 1.62), Vector2(x + 2.7, 1.74), Vector2(x - 2.7, 1.74)], -7.2, -6.6, 0.3)
	if k.lod == 0:
		k.paint(Color("#2f6f7c"), 0.08, 0.0, 0.0).cyl(1.7, 0.06, Vector3(4.2, 0.17, -4.4), "y", 18)
		for i: int in range(9):
			var a: float = TAU * float(i) / 9.0
			k.paint(Color("#8b8b86"), 0.95, 0.0, 0.4).ball(0.38, Vector3(4.2 + cos(a) * 1.85, 0.22, -4.4 + sin(a) * 1.85), 6, Vector3(1.0, 0.7, 1.0))
		for i: int in range(6):
			k.paint(Color("#6f9a45"), 0.8, 0.0, 0.1).cyl(0.06, 3.6, Vector3(-6.2 + float(i % 3) * 0.45, 1.9, 5.2 + float(i / 3) * 0.6), "y", 5)
			k.ball(0.55, Vector3(-6.2 + float(i % 3) * 0.45, 3.5, 5.2 + float(i / 3) * 0.6), 7, Vector3(1, 0.8, 1))
		for x: float in [-1.9, 1.9]:
			k.wood(Color("#5d3322")).cyl(0.06, 1.7, Vector3(x, 1.0, -6.6), "y", 6)
			k.glow(Color("#ff9a5a"), 0.8, true).ball(0.28, Vector3(x, 2.05, -6.6), 10, Vector3(1, 1.2, 1))
		if kind == 2:
			k.livery(1, 0.5).box(Vector3(3.4, 0.8, 0.12), Vector3(0, 3.35, -1.78), 0.03)
			k.wood().box(Vector3(6.0, 0.8, 1.0), Vector3(-0.6, 0.54, -4.6), 0.04)
			for j: int in range(8):
				k.paint([Color("#c0452f"), Color("#d9a13a"), Color("#5f8f3f")][j % 3], 0.85, 0.0, 0.1).ball(0.28, Vector3(-3.2 + float(j) * 0.72, 1.05, -4.6), 7)


# 살창: 종이 바른 나무 창
static func _lattice(k: MeshKit, p: Vector3, w: float, h: float, s: float) -> void:
	if k.lod == 2:
		return
	k.wood(Color("#5d3322")).box(Vector3(w + 0.2, h + 0.2, 0.12), p, 0.0)
	k.lit_glass().box(Vector3(w, h, 0.05), p + Vector3(0, 0, s * 0.05), 0.0)
	if k.lod == 0:
		k.wood(Color("#5d3322"))
		for i: int in range(3):
			k.box(Vector3(0.05, h, 0.05), p + Vector3((float(i + 1) / 4.0 - 0.5) * w, 0, s * 0.08), 0.0)
		for i: int in range(3):
			k.box(Vector3(w, 0.05, 0.05), p + Vector3(0, (float(i + 1) / 4.0 - 0.5) * h, s * 0.08), 0.0)


# ==============================================================================
# B9 공용 건축 도우미 (오목 창·아치·물통·빨래·계단·눈 덮개·돌담·덩굴 시렁)
# ==============================================================================

# 실제 0.20~0.26m 깊이로 들어간 오목 창 (로컬 -Z 방향 정면, pos는 외벽 표면 중심)
# 벽을 뚫지 않고 외벽 앞으로 두꺼운 돌림틀+깊은 어두운 홈+유리를 결합해 깊이감 확보
static func _recessed_win(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	is_lit: bool,
	opts: Dictionary = {}
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var depth: float = float(opts.get("depth", 0.22))
	var ft: float = float(opts.get("frame_t", 0.11))
	var lattice: bool = bool(opts.get("lattice", false))
	var shutter_col: Color = opts.get("shutter_col", Color(0, 0, 0, 0))
	var lintel_col: Color = opts.get("lintel_col", frame_col)
	var has_lintel: bool = bool(opts.get("lintel", true))
	var glass_style: int = int(opts.get("glass_style", 0))
	var arch_top: bool = bool(opts.get("arch", false))

	if k.lod == 1:
		k.paint(frame_col, 0.72, 0.0, 0.24)
		k.box(Vector3(w + ft * 2.0, h + ft * 2.0, 0.14), Vector3(0.0, 0.0, -0.04), 0.0)
		B.set_glass(k, is_lit, glass_style, 0.26)
		k.box(Vector3(w, h, 0.05), Vector3(0.0, 0.0, -0.09), 0.0)
		k.xf = keep
		return

	# 오목한 창틀(상·하·좌·우) — 바깥으로 depth만큼 돌출하고 안쪽은 어둡게 패여 실제 0.2m 깊이 표현
	k.paint(frame_col, 0.74, 0.0, 0.24)
	k.box(Vector3(w + ft * 2.0, ft, depth), Vector3(0.0, h * 0.5 + ft * 0.5, -depth * 0.5), 0.015)
	k.box(Vector3(w + ft * 2.0, ft, depth), Vector3(0.0, -h * 0.5 - ft * 0.5, -depth * 0.5), 0.015)
	k.box(Vector3(ft, h, depth), Vector3(-w * 0.5 - ft * 0.5, 0.0, -depth * 0.5), 0.015)
	k.box(Vector3(ft, h, depth), Vector3(w * 0.5 + ft * 0.5, 0.0, -depth * 0.5), 0.015)
	# 창 안쪽 깊은 유리 (외벽면 근처에 배치되어 창틀 앞면 대비 depth - 0.04m 들어감)
	B.set_glass(k, is_lit, glass_style, 0.28)
	k.box(Vector3(w, h, 0.04), Vector3(0.0, 0.0, -0.03), 0.0)
	# 상부 아치형 장식 헤드(선택)
	if arch_top:
		k.paint(lintel_col, 0.78, 0.0, 0.26)
		var ap: Array = MeshKit.arch_profile(w + ft * 2.6, 0.0, 0.08, w * 0.44 + 0.14, 8)
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(0.0, h * 0.5 + ft * 0.4, 0.0))
		k.extrude(ap, -depth - 0.03, 0.02, 0.4)
		k.xf = keep * Transform3D(Basis(Vector3.UP, rot_y), pos)
	elif has_lintel:
		# 목재/석재 인방보(상단) 및 창턱(하단)
		k.paint(lintel_col, 0.76, 0.0, 0.28)
		k.box(Vector3(w + ft * 4.2, 0.14, depth + 0.08), Vector3(0.0, h * 0.5 + ft + 0.06, -(depth + 0.08) * 0.5), 0.015)
		k.box(Vector3(w + ft * 3.2, 0.11, depth + 0.10), Vector3(0.0, -h * 0.5 - ft - 0.04, -(depth + 0.10) * 0.5), 0.015)
	# 목재 창살 / 격자 스크린
	if lattice:
		k.wood(frame_col)
		var nx: int = maxi(2, int(w / 0.28))
		for i: int in range(1, nx):
			var lx: float = -w * 0.5 + float(i) * (w / float(nx))
			k.box(Vector3(0.038, h, 0.04), Vector3(lx, 0.0, -depth * 0.45), 0.0)
		var ny: int = maxi(2, int(h / 0.34))
		for j: int in range(1, ny):
			var ly: float = -h * 0.5 + float(j) * (h / float(ny))
			k.box(Vector3(w, 0.038, 0.04), Vector3(0.0, ly, -depth * 0.45), 0.0)
	else:
		k.paint(frame_col.lightened(0.10), 0.58, 0.0, 0.14)
		k.box(Vector3(0.045, h, 0.04), Vector3(0.0, 0.0, -depth * 0.32), 0.0)
		k.box(Vector3(w, 0.045, 0.04), Vector3(0.0, h * 0.08, -depth * 0.32), 0.0)
	# 양옆 채색 목재 덧문(선택)
	if shutter_col.a > 0.5:
		var sw: float = clampf(w * 0.42, 0.28, 0.48)
		k.paint(shutter_col, 0.64, 0.0, 0.18)
		for sx: float in [-1.0, 1.0]:
			var cx: float = sx * (w * 0.5 + ft + sw * 0.5 + 0.02)
			k.box(Vector3(sw, h + ft * 1.4, 0.06), Vector3(cx, 0.0, -0.05), 0.01)
			# 덧문 가로 루버 3줄
			k.paint(shutter_col.darkened(0.18), 0.72, 0.0, 0.22)
			for li: int in range(3):
				var ly: float = -h * 0.30 + float(li) * (h * 0.30)
				k.box(Vector3(sw * 0.76, 0.045, 0.075), Vector3(cx, ly, -0.055), 0.0)
			k.paint(shutter_col, 0.64, 0.0, 0.18)
	k.xf = keep


# 오목한 나무 출입문 (로컬 -Z 정면, 바닥 y=0 기준)
static func _recessed_door(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	door_col: Color,
	arch_top: bool = false,
	lantern: bool = true
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var depth: float = 0.24
	var ft: float = 0.15
	if k.lod == 1:
		k.paint(frame_col, 0.76, 0.0, 0.26)
		k.box(Vector3(w + ft * 2.0, h + ft, 0.14), Vector3(0.0, (h + ft) * 0.5, -0.05), 0.0)
		k.paint(door_col, 0.60, 0.0, 0.20)
		k.box(Vector3(w, h, 0.06), Vector3(0.0, h * 0.5, -0.10), 0.0)
		k.xf = keep
		return
	# 외곽 문틀 (좌·우·상단, 아치 옵션)
	k.paint(frame_col, 0.76, 0.0, 0.26)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(ft, h, depth), Vector3(sx * (w * 0.5 + ft * 0.5), h * 0.5, -depth * 0.5), 0.02)
	if arch_top:
		var arch_r: float = w * 0.5
		var side_h: float = maxf(1.2, h - arch_r * 0.65)
		var op: Array = MeshKit.arch_profile(w + ft * 2.4, side_h, side_h + 0.08, h + ft * 1.4, 10)
		k.extrude(op, -depth - 0.02, 0.02, 0.4)
		# 문짝 본체 (안쪽 깊이 위치)
		k.paint(door_col, 0.60, 0.0, 0.22)
		var dp: Array = MeshKit.arch_profile(w, 0.04, side_h, h + 0.02, 10)
		k.extrude(dp, -0.09, 0.01, 0.4)
	else:
		k.box(Vector3(w + ft * 3.4, 0.18, depth + 0.08), Vector3(0.0, h + 0.09, -(depth + 0.08) * 0.5), 0.02)
		k.paint(door_col, 0.60, 0.0, 0.22)
		k.box(Vector3(w, h, 0.08), Vector3(0.0, h * 0.5, -0.05), 0.01)
	# 문짝 판널 홈 & 문고리 & 문지방 계단
	k.paint(door_col.darkened(0.22), 0.68, 0.0, 0.26)
	k.box(Vector3(0.05, h - 0.18, 0.04), Vector3(0.0, h * 0.5, -0.09), 0.0)
	for py: float in [h * 0.28, h * 0.68]:
		k.box(Vector3(w * 0.78, 0.08, 0.04), Vector3(0.0, py, -0.09), 0.0)
	k.brass()
	k.ball(0.055, Vector3(w * 0.26, h * 0.45, -0.14), 6)
	k.ball(0.055, Vector3(-w * 0.26, h * 0.45, -0.14), 6)
	# 문지방 돌계단
	k.paint(D_STONE, 0.84, 0.0, 0.30)
	k.box(Vector3(w + 0.55, 0.14, 0.58), Vector3(0.0, 0.07, -0.26), 0.02)
	# 현관 벽등 (야간 점등)
	if lantern:
		var lx: float = w * 0.5 + ft + 0.26
		k.iron()
		k.box(Vector3(0.14, 0.06, 0.22), Vector3(lx, h - 0.24, -0.11), 0.0)
		k.glow(Color("#ffdd99"), 0.72, true)
		k.box(Vector3(0.15, 0.24, 0.15), Vector3(lx, h - 0.38, -0.19), 0.02)
		k.iron()
		k.cone(0.14, 0.03, 0.10, Vector3(lx, h - 0.22, -0.19), "y", 6)
	k.xf = keep


# 흙벽 본체 (모서리 둥근 흙벽 + 옥상 파라펫 + 돌출 통나무 서까래 + 배수구 + 옵션 부벽)
static func _desert_mass(
	k: MeshKit,
	cx: float,
	cz: float,
	y0: float,
	w: float,
	d: float,
	h: float,
	col: Color,
	parapet_h: float = 0.72,
	rafters: bool = true,
	buttresses: bool = true
) -> void:
	var bev: float = 0.16 if k.lod == 0 else 0.0
	# 본체 흙벽 (rough 0.94 -> 알갱이 흙미장 질감, 평지붕도 어두운 타르 방지!)
	k.paint(col, 0.94, 0.0, 0.30)
	k.box(Vector3(w, h, d), Vector3(cx, y0 + h * 0.5, cz), bev)
	if k.lod >= 2:
		if parapet_h > 0.1:
			k.box(Vector3(w, parapet_h * 0.75, d), Vector3(cx, y0 + h + parapet_h * 0.375, cz), 0.0)
		return
	# 옥상 바닥 (약간 어두운 다진 흙 바닥)
	k.paint(col.darkened(0.08), 0.95, 0.0, 0.34)
	k.box(Vector3(w - 0.44, 0.08, d - 0.44), Vector3(cx, y0 + h + 0.04, cz), 0.0)
	# 옥상 4면 흙 파라펫 (둥근 두겁)
	var pt: float = 0.34
	var pbev: float = 0.09 if k.lod == 0 else 0.0
	k.paint(col.lightened(0.03), 0.94, 0.0, 0.28)
	var py: float = y0 + h + parapet_h * 0.5 - 0.04
	k.box(Vector3(w, parapet_h, pt), Vector3(cx, py, cz - d * 0.5 + pt * 0.5), pbev)
	k.box(Vector3(w, parapet_h, pt), Vector3(cx, py, cz + d * 0.5 - pt * 0.5), pbev)
	k.box(Vector3(pt, parapet_h, d - pt * 1.4), Vector3(cx - w * 0.5 + pt * 0.5, py, cz), pbev)
	k.box(Vector3(pt, parapet_h, d - pt * 1.4), Vector3(cx + w * 0.5 - pt * 0.5, py, cz), pbev)
	if k.lod == 1:
		return
	# 통나무 서까래 (앞 -Z, 뒤 +Z 벽 상단에서 돌출)
	if rafters:
		k.wood(D_WOOD)
		var nr: int = clampi(int(w / 1.15), 3, 10)
		for i: int in range(nr):
			var rx: float = cx - w * 0.42 + (float(i) + 0.5) * (w * 0.84 / float(nr))
			for sz: float in [-1.0, 1.0]:
				k.cyl(0.085, 0.52, Vector3(rx, y0 + h - 0.34, cz + sz * (d * 0.5 + 0.16)), "z", 7)
		# 목재 빗물 배수홈통(스커퍼) 2개
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.54, 0.12, 0.16), Vector3(cx + sx * (w * 0.5 + 0.18), y0 + h + 0.04, cz - d * 0.22), 0.0)
	# 모서리 경사 흙 부벽(Buttress) — 아래로 넓어지며 땅에 단단히 뿌리내림
	if buttresses:
		k.paint(col.darkened(0.04), 0.94, 0.0, 0.34)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var bx: float = cx + sx * (w * 0.5 - 0.08)
				var bz: float = cz + sz * (d * 0.5 - 0.08)
				var r0: Array = [
					Vector3(bx - 0.30, y0, bz - 0.30), Vector3(bx + 0.30, y0, bz - 0.30),
					Vector3(bx + 0.30, y0, bz + 0.30), Vector3(bx - 0.30, y0, bz + 0.30)
				]
				var r1: Array = [
					Vector3(bx - 0.16, y0 + h * 0.86, bz - 0.16), Vector3(bx + 0.16, y0 + h * 0.86, bz - 0.16),
					Vector3(bx + 0.16, y0 + h * 0.86, bz + 0.16), Vector3(bx - 0.16, y0 + h * 0.86, bz + 0.16)
				]
				k.loft([r0, r1], true, true, true, 0.35)


# 옥상 물통 (목재/철제 받침대 + 원통형 물탱크 + 돔 뚜껑 + 급수관)
static func _rooftop_water_barrel(k: MeshKit, pos: Vector3, radius: float = 0.68, height: float = 1.25, col: Color = D_TANK, stand_h: float = 0.48) -> void:
	if k.lod >= 2:
		k.paint(col, 0.48, 0.45, 0.22)
		k.cyl(radius, height + stand_h * 0.6, pos + Vector3(0.0, (height + stand_h * 0.6) * 0.5, 0.0), "y", 6)
		return
	var seg: int = 14 if k.lod == 0 else 7
	k.wood(D_WOOD)
	if k.lod == 0:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.09, stand_h, 0.09), pos + Vector3(sx * radius * 0.65, stand_h * 0.5, sz * radius * 0.65), 0.0)
	k.box(Vector3(radius * 1.60, 0.10, radius * 1.60), pos + Vector3(0.0, stand_h, 0.0), 0.0)
	var by: float = pos.y + stand_h + 0.05
	k.paint(col, 0.42, 0.58 if col == D_TANK else 0.05, 0.22)
	k.cyl(radius, height, Vector3(pos.x, by + height * 0.5, pos.z), "y", seg)
	k.cone(radius * 1.02, radius * 0.26, 0.22, Vector3(pos.x, by + height + 0.11, pos.z), "y", seg)
	if k.lod == 0:
		k.paint(col.darkened(0.20), 0.46, 0.55 if col == D_TANK else 0.08, 0.25)
		for ri: float in [0.28, 0.72]:
			k.cyl(radius + 0.025, 0.05, Vector3(pos.x, by + height * ri, pos.z), "y", seg)
		k.cyl(0.18, 0.12, Vector3(pos.x + radius * 0.28, by + height + 0.22, pos.z), "y", 8)
		k.iron()
		k.tube([
			Vector3(pos.x - radius * 0.85, by + 0.18, pos.z),
			Vector3(pos.x - radius * 1.18, by + 0.18, pos.z),
			Vector3(pos.x - radius * 1.18, pos.y + 0.02, pos.z)
		], 0.04, 5)


# 옥상 빨랫줄과 색색 빨래 (a -> b 수평 구간, 기둥 2본 + 처진 줄 + 걸린 천 4~6장)
static func _rooftop_laundry(k: MeshKit, a: Vector3, b: Vector3, pole_h: float = 1.65, seed_val: int = 11) -> void:
	var span: float = a.distance_to(b)
	if span < 0.8:
		return
	var dir: Vector3 = (b - a).normalized()
	var right: Vector3 = Vector3.UP.cross(dir).normalized()
	var ang: float = atan2(dir.x, dir.z)
	if k.lod >= 2:
		return
	# 나무 빨래 기둥 2본 + 받침돌
	for end_p: Vector3 in [a, b]:
		k.paint(D_STONE, 0.88, 0.0, 0.30)
		k.box(Vector3(0.28, 0.16, 0.28), end_p + Vector3(0.0, 0.08, 0.0), 0.0)
		k.wood(D_WOOD)
		k.cyl(0.055, pole_h, end_p + Vector3(0.0, pole_h * 0.5, 0.0), "y", 7 if k.lod == 0 else 5)
	# 살짝 처진 빨랫줄
	var top_a: Vector3 = a + Vector3(0.0, pole_h - 0.08, 0.0)
	var top_b: Vector3 = b + Vector3(0.0, pole_h - 0.08, 0.0)
	var sag: float = clampf(span * 0.045, 0.08, 0.22)
	var pts: Array = []
	var npts: int = 7 if k.lod == 0 else 3
	for i: int in range(npts):
		var t: float = float(i) / float(npts - 1)
		var p: Vector3 = top_a.lerp(top_b, t)
		p.y -= 4.0 * sag * t * (1.0 - t)
		pts.append(p)
	k.paint(Color("#c4b59a"), 0.88, 0.0, 0.15)
	k.tube(pts, 0.018, 5 if k.lod == 0 else 4)
	# 색색 빨래 천 (인디고, 사프란, 크림, 테라코타, 세이지)
	var palette: Array = [
		Color("#2e5678"), Color("#d69a38"), Color("#ded6c4"),
		Color("#a84632"), Color("#567a58"), Color("#874458")
	]
	var ncloth: int = clampi(int(span / 0.68), 3, 6) if k.lod == 0 else 3
	for i: int in range(ncloth):
		var t: float = (float(i) + 0.5) / float(ncloth)
		var lp: Vector3 = top_a.lerp(top_b, t)
		lp.y -= 4.0 * sag * t * (1.0 - t)
		var h_idx: int = absi(seed_val * 31 + i * 17)
		var cw: float = clampf((span / float(ncloth)) * 0.72, 0.34, 0.62)
		var ch: float = 0.58 + float(h_idx % 4) * 0.14
		var wind: float = 0.12 + float((h_idx / 4) % 3) * 0.06
		k.paint(palette[h_idx % palette.size()], 0.86, 0.0, 0.10)
		var ck: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, wind), lp + Vector3(0.0, -ch * 0.5, 0.0) + right * 0.04)
		k.box(Vector3(0.055, ch, cw), Vector3.ZERO, 0.012 if k.lod == 0 else 0.0)
		k.xf = ck


# 토기 물항아리 (lathe 회전체)
static func _clay_jar(k: MeshKit, pos: Vector3, scale: float = 1.0, has_plant: bool = false) -> void:
	if k.lod >= 1:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.from_scale(Vector3.ONE * scale), pos)
	k.paint(D_TERRACOTTA, 0.82, 0.0, 0.28)
	k.lathe([
		[0.0, 0.20], [0.16, 0.34], [0.42, 0.38], [0.66, 0.24], [0.76, 0.20], [0.84, 0.26]
	], Vector3.ZERO, "y", 10, 0.8)
	if has_plant:
		k.paint(Color("#4c7538"), 0.88, 0.0, 0.12)
		k.ball(0.32, Vector3(0.0, 0.96, 0.0), 7, Vector3(1.1, 0.85, 1.1))
		k.paint(Color("#5e8a44"), 0.88, 0.0, 0.10)
		k.ball(0.22, Vector3(0.16, 1.14, -0.08), 6, Vector3(1.0, 0.85, 1.0))
	k.xf = keep


# 흙벽/석조 계단 (pos에서 로컬 +Z 방향으로 올라감, y0 -> y1, 측면 난간 포함)
static func _masonry_stairs(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	run_z: float,
	rise_y: float,
	col: Color,
	rail_side: float = 1.0
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(col, 0.92, 0.0, 0.32)
	if k.lod == 1:
		# 경사 쐐기 블록 1개로 경량화
		var pr: Array = [Vector2(0.0, 0.0), Vector2(run_z, 0.0), Vector2(run_z, rise_y), Vector2(0.0, 0.22)]
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
		k.extrude(pr, -w * 0.5, w * 0.5, 0.3)
		k.xf = keep
		return
	# 단단한 계단 단차 + 아래쪽 석조 받침
	var steps: int = clampi(int(rise_y / 0.26), 5, 16)
	var dz: float = run_z / float(steps)
	var dy: float = rise_y / float(steps)
	for i: int in range(steps):
		var sh: float = float(i + 1) * dy
		var sz: float = (float(i) + 0.5) * dz
		k.box(Vector3(w, sh, dz + 0.02), Vector3(0.0, sh * 0.5, sz), 0.0)
	# 바깥쪽 경사 흙/석조 난간벽
	if absf(rail_side) > 0.1:
		var rx: float = rail_side * (w * 0.5 - 0.11)
		k.paint(col.lightened(0.04), 0.92, 0.0, 0.28)
		var rpr: Array = [
			Vector2(0.0, 0.0), Vector2(run_z, 0.0),
			Vector2(run_z, rise_y + 0.88), Vector2(0.0, 0.88)
		]
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(rx, 0.0, 0.0))
		k.extrude(rpr, -0.11, 0.11, 0.3)
	k.xf = keep


# 나무 그늘 시렁/퍼걸러 (기둥 4본 + 가로보 + 촘촘한 그늘 살대)
static func _wood_pergola(
	k: MeshKit,
	cx: float,
	cz: float,
	y0: float,
	w: float,
	d: float,
	h: float,
	wood_col: Color = D_WOOD,
	slat_col: Color = D_WOOD_LT
) -> void:
	if k.lod >= 2:
		return
	var seg: int = 8 if k.lod == 0 else 5
	k.wood(wood_col)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.cyl(0.095, h, Vector3(cx + sx * (w * 0.5 - 0.15), y0 + h * 0.5, cz + sz * (d * 0.5 - 0.15)), "y", seg)
	# 주 들보 2본
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(w + 0.30, 0.16, 0.16), Vector3(cx, y0 + h + 0.04, cz + sz * (d * 0.5 - 0.15)), 0.0)
	if k.lod == 1:
		k.paint(slat_col, 0.84, 0.0, 0.24)
		k.box(Vector3(w + 0.25, 0.10, d + 0.25), Vector3(cx, y0 + h + 0.16, cz), 0.0)
		return
	# 촘촘한 그늘 살대
	k.wood(slat_col)
	var ns: int = clampi(int(w / 0.42), 4, 14)
	for i: int in range(ns):
		var sx: float = cx - w * 0.5 + (float(i) + 0.5) * (w / float(ns))
		k.box(Vector3(0.09, 0.09, d + 0.36), Vector3(sx, y0 + h + 0.16, cz), 0.0)


# ==============================================================================
# B9-1. desert_house_a (시범 모형)
# 메마른 땅 주택 A: 흙벽, 평평한 지붕, 옥상 물통과 빨래, 안마당 담장, 외부 계단
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~8.2m
# ==============================================================================
static func _desert_house_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	# 1) 다진 황토 마당 바닥 + 돌 판석 진입로
	k.paint(D_GROUND, 0.95, 0.0, 0.34)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(D_STONE, 0.88, 0.0, 0.32)
		k.box(Vector3(2.8, 0.05, 5.2), Vector3(-1.3, base_y + 0.025, -4.4), 0.0)

	# 2) 석재·흙 기단 받침 (땅에 단단히 닿음)
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.50
	k.paint(D_STONE, 0.90, 0.0, 0.38)
	k.box(Vector3(8.7, plinth_h, 7.5), Vector3(-1.5, base_y + plinth_h * 0.5, 1.5), 0.0)
	k.box(Vector3(3.7, plinth_h, 5.7), Vector3(4.1, base_y + plinth_h * 0.5, 2.0), 0.0)

	# 3) 3단 흙벽 덩어리 (좌측 1층 주동 + 좌후방 2층 + 우측 별채)
	var h1: float = 3.55
	var h2: float = 3.10
	var h_side: float = 3.15
	var roof1: float = y1 + h1      # 4.05
	var roof2: float = roof1 + h2   # 7.15
	var roof_s: float = y1 + h_side # 3.65

	_desert_mass(k, -1.5, 1.5, y1, 8.3, 7.1, h1, D_MUD_A, 0.72, true, true)
	_desert_mass(k, -2.5, 2.4, roof1, 5.2, 4.7, h2, D_MUD_B, 0.66, true, false)
	_desert_mass(k, 4.1, 2.0, y1, 3.4, 5.3, h_side, D_MUD_C, 0.62, true, true)

	# LOD 2 초경량 실루엣 마무리 (<= 500 삼각형)
	if k.lod == 2:
		# 앞마당 담장 + 옥상 물통 + 빨래 + 창문 띠
		k.paint(D_MUD_C, 0.94, 0.0, 0.34)
		k.box(Vector3(4.8, 1.25, 0.38), Vector3(-4.6, base_y + 0.625, -6.7), 0.0)
		k.box(Vector3(5.6, 1.25, 0.38), Vector3(4.2, base_y + 0.625, -6.7), 0.0)
		k.box(Vector3(0.38, 1.25, 8.6), Vector3(-6.8, base_y + 0.625, -2.5), 0.0)
		k.box(Vector3(0.38, 1.25, 8.6), Vector3(6.8, base_y + 0.625, -2.5), 0.0)
		_rooftop_water_barrel(k, Vector3(-3.8, roof2 + 0.05, 3.4), 0.68, 1.25, D_TANK, 0.45)
		_rooftop_laundry(k, Vector3(0.5, roof1 + 0.05, -1.2), Vector3(0.5, roof1 + 0.05, 3.4), 1.55, 11)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(1.1, 1.2, 0.08), Vector3(-3.9, y1 + 1.95, -2.08), 0.0)
		k.box(Vector3(1.1, 1.2, 0.08), Vector3(0.8, y1 + 1.95, -2.08), 0.0)
		k.box(Vector3(1.2, 1.1, 0.08), Vector3(-2.5, roof1 + 1.65, 0.02), 0.0)
		return

	# 4) 네 면 모두 오목 창과 출입문 마감
	var fz1: float = 1.5 - 3.55  # -2.05 (1층 주동 전면)
	var bz1: float = 1.5 + 3.55  # +5.05 (1층 주동 후면)
	var lx1: float = -1.5 - 4.15 # -5.65 (1층 좌측면)
	var rx_s: float = 4.1 + 1.70 # +5.80 (우측 별채 외측면)

	# 전면(-Z): 아치형 청록 나무 현관문 + 좌우 오목 격자창 + 2층 오목 창 2개 + 우측 별채 창
	_recessed_door(k, Vector3(-1.35, y1, fz1), 0.0, 1.22, 2.28, D_WOOD, D_TEAL, true, true)
	_recessed_win(k, Vector3(-4.05, y1 + 1.95, fz1), 0.0, 0.96, 1.18, D_WOOD, true, {"depth": 0.24, "lattice": true, "lintel_col": D_WOOD})
	_recessed_win(k, Vector3(1.05, y1 + 1.95, fz1), 0.0, 0.96, 1.18, D_WOOD, false, {"depth": 0.24, "lattice": true, "lintel_col": D_WOOD})
	# 2층 전면(-Z) 오목 창 2개 (서까래와 여유 간격 확보) + 2층 테라스 문
	_recessed_win(k, Vector3(-3.65, roof1 + 1.42, 0.05), 0.0, 0.86, 1.02, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(-1.35, roof1 + 1.42, 0.05), 0.0, 0.86, 1.02, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	# 2층 동쪽(+X) 테라스 출입문
	_recessed_door(k, Vector3(0.10, roof1, 2.35), -PI * 0.5, 1.02, 2.08, D_WOOD, D_TEAL, false, false)
	# 우측 별채 전면(-Z) 오목 창
	_recessed_win(k, Vector3(4.10, y1 + 1.80, -0.65), 0.0, 1.05, 1.10, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 좌측면(-X): 1층 창 2개 + 2층 창 1개
	_recessed_win(k, Vector3(lx1, y1 + 2.00, 0.0), PI * 0.5, 0.92, 1.08, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(lx1, y1 + 2.00, 3.1), PI * 0.5, 0.92, 1.08, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(-5.10, roof1 + 1.50, 2.4), PI * 0.5, 0.86, 1.02, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 우측면(+X): 별채 외벽 창 2개
	_recessed_win(k, Vector3(rx_s, y1 + 1.85, 0.8), -PI * 0.5, 0.88, 1.00, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(rx_s, y1 + 1.85, 3.3), -PI * 0.5, 0.88, 1.00, D_WOOD, false, {"depth": 0.22, "lattice": true})

	# 후면(+Z): 1층 창 2개 + 2층 창 2개 + 별채 뒷창 + 흙 화덕(돔형 오븐)
	_recessed_win(k, Vector3(-3.8, y1 + 1.95, bz1), PI, 0.96, 1.08, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(0.4, y1 + 1.95, bz1), PI, 0.96, 1.08, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(-3.5, roof1 + 1.50, 4.75), PI, 0.86, 1.00, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(-1.4, roof1 + 1.50, 4.75), PI, 0.86, 1.00, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(4.1, y1 + 1.85, 4.65), PI, 0.90, 0.95, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 5) 1층 옥상으로 올라가는 외부 흙 계단 (우측 별채 옆벽)
	_masonry_stairs(k, Vector3(6.32, base_y, -0.4), 0.0, 0.98, 4.6, roof_s - base_y, D_MUD_C, 1.0)

	# 6) 옥상 물통 + 빨래 + 흙 굴뚝 + 채광/환기 지붕창 + 토기 물항아리
	_rooftop_water_barrel(k, Vector3(-3.65, roof2 + 0.06, 3.35), 0.68, 1.25, D_TANK, 0.46)
	k.paint(D_MUD_B.darkened(0.06), 0.94, 0.0, 0.36)
	k.box(Vector3(0.66, 1.15, 0.66), Vector3(-0.75, roof2 + 0.58, 3.85), 0.06 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(D_TERRACOTTA, 0.86, 0.0, 0.42)
		k.cyl(0.18, 0.28, Vector3(-0.75, roof2 + 1.26, 3.85), "y", 8)
		_clay_jar(k, Vector3(-1.85, roof2 + 0.06, 3.95), 0.92, false)
		_clay_jar(k, Vector3(-1.15, roof2 + 0.06, 3.10), 0.76, false)
		# 상부 지붕 앞쪽 낮은 채광·환기 덮개 + 돗자리 그늘
		k.paint(D_MUD_A, 0.94, 0.0, 0.30)
		k.box(Vector3(1.55, 0.42, 1.25), Vector3(-2.65, roof2 + 0.21, 1.15), 0.05)
		k.wood(D_WOOD_LT)
		k.box(Vector3(1.68, 0.08, 1.38), Vector3(-2.65, roof2 + 0.46, 1.15), 0.02)

	# 1층 앞·우측 넓은 옥상 테라스: 빨랫줄과 색색 빨래 2줄 (2층 문 앞 동선 확보) + 토기 항아리
	_rooftop_laundry(k, Vector3(1.45, roof1 + 0.06, -1.35), Vector3(1.45, roof1 + 0.06, 3.75), 1.68, 11)
	_rooftop_laundry(k, Vector3(3.05, roof_s + 0.06, 0.05), Vector3(5.25, roof_s + 0.06, 3.95), 1.55, 29)
	if k.lod == 0:
		_clay_jar(k, Vector3(1.95, roof1 + 0.06, -1.30), 0.95, false)
		_clay_jar(k, Vector3(1.85, roof1 + 0.06, 4.10), 0.85, true)
		k.wood(D_WOOD_LT)
		k.box(Vector3(1.65, 0.44, 0.52), Vector3(-2.6, roof1 + 0.28, -1.25), 0.02)

	# 7) 4면 마당 흙 담장 (끊김 없이 깔끔하게 연결) + 목재 대문 + 우측 마당 그늘 시렁
	var wh: float = 1.28
	var wbev: float = 0.09 if k.lod == 0 else 0.0
	k.paint(D_MUD_C, 0.94, 0.0, 0.34)
	# 전면 담장 (대문 개구부 x = -2.35 .. -0.35 제외)
	k.box(Vector3(4.55, wh, 0.40), Vector3(-4.65, base_y + wh * 0.5, -6.70), wbev)
	k.box(Vector3(7.25, wh, 0.40), Vector3(3.30, base_y + wh * 0.5, -6.70), wbev)
	# 좌·우·후면 담장 (전체 대지 둘레를 깔끔하게 감쌈)
	k.box(Vector3(0.40, wh, 13.85), Vector3(-6.75, base_y + wh * 0.5, 0.02), wbev)
	k.box(Vector3(0.40, wh, 13.85), Vector3(6.75, base_y + wh * 0.5, 0.02), wbev)
	k.box(Vector3(13.85, wh, 0.38), Vector3(0.0, base_y + wh * 0.5, 6.75), wbev)
	# 마당 대문 기둥 + 목재 인방 + 청록 문짝 + 양쪽 철제 문주등
	k.paint(D_MUD_B, 0.94, 0.0, 0.30)
	for gx: float in [-2.38, -0.32]:
		k.box(Vector3(0.56, 2.38, 0.56), Vector3(gx, base_y + 1.19, -6.70), wbev)
	k.wood(D_WOOD)
	k.box(Vector3(2.84, 0.24, 0.52), Vector3(-1.35, base_y + 2.44, -6.70), 0.02 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(D_TEAL, 0.62, 0.0, 0.22)
		k.box(Vector3(1.52, 1.88, 0.09), Vector3(-1.35, base_y + 0.96, -6.68), 0.01)
		for gx: float in [-2.38, -0.32]:
			k.iron()
			k.box(Vector3(0.24, 0.08, 0.24), Vector3(gx, base_y + 2.58, -6.70), 0.0)
			k.glow(Color("#ffe09e"), 0.68, true)
			k.box(Vector3(0.18, 0.22, 0.18), Vector3(gx, base_y + 2.72, -6.70), 0.02)
			k.iron()
			k.cone(0.18, 0.03, 0.12, Vector3(gx, base_y + 2.88, -6.70), "y", 6)

	# 앞마당 우측 목재 그늘 시렁 (주동 창문을 가리지 않게 우측 마당 구석에 배치)
	_wood_pergola(k, 4.25, -4.15, base_y, 4.1, 3.5, 2.55, D_WOOD, D_WOOD_LT)
	if k.lod == 0:
		_clay_jar(k, Vector3(-3.05, base_y, -2.65), 1.05, true)
		_clay_jar(k, Vector3(0.35, base_y, -2.65), 0.95, true)
		_clay_jar(k, Vector3(5.35, base_y, -5.15), 1.15, false)
		# 뒷마당 돔형 흙 화덕
		k.paint(D_MUD_C, 0.95, 0.0, 0.42)
		k.cyl(0.68, 0.72, Vector3(-5.0, base_y + 0.36, 5.8), "y", 10)
		k.ball(0.66, Vector3(-5.0, base_y + 0.74, 5.8), 10, Vector3(1.0, 0.85, 1.0))
		k.paint(Color("#241b16"), 0.90, 0.0, 0.50)
		k.box(Vector3(0.36, 0.34, 0.22), Vector3(-5.0, base_y + 0.78, 5.18), 0.0)
		# 마당 사막 관목
		B.bush(k, Vector3(-5.2, base_y, -4.8), 0.62, 13, Color("#607840"))
		B.bush(k, Vector3(4.9, base_y, -2.2), 0.54, 21, Color("#566e3a"))
