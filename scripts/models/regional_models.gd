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
		"desert_house_a", "desert_house_b", "desert_shop_a", "desert_block_a", "desert_hall_a",
		"snow_house_a", "snow_house_b", "snow_shop_a", "snow_block_a", "snow_hall_a",
		"isle_house_a", "isle_house_b", "isle_shop_a", "isle_block_a", "isle_hall_a",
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
		"desert_house_b": _desert_house_b(k)
		"desert_shop_a": _desert_shop_a(k)
		"desert_block_a": _desert_block_a(k)
		"desert_hall_a": _desert_hall_a(k)
		"snow_house_a": _snow_house_a(k)
		"snow_house_b": _snow_house_b(k)
		"snow_shop_a": _snow_shop_a(k)
		"snow_block_a": _snow_block_a(k)
		"snow_hall_a": _snow_hall_a(k)
		"isle_house_a": _isle_house_a(k)
		"isle_house_b": _isle_house_b(k)
		"isle_shop_a": _isle_shop_a(k)
		"isle_block_a": _isle_block_a(k)
		"isle_hall_a": _isle_hall_a(k)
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
		k.paint(col.lightened(0.04), 0.94, 0.0, 0.28)
		var rpr: Array = [
			Vector2(0.0, 0.0), Vector2(run_z, 0.0),
			Vector2(run_z, rise_y + 0.68), Vector2(0.0, 0.68)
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


# ==============================================================================
# 사막 추가 공용 도우미: 다중 아치 회랑 · 경사 천 차양 · 그늘 발코니 · 기하 간판
# ==============================================================================

# 실제 아치 곡선(반원)을 가진 다중 아치 회랑 전면부 (로컬 -Z 방향 정면, y=0 바닥)
static func _arch_arcade(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	total_w: float,
	h: float,
	depth: float,
	bays: int,
	wall_col: Color,
	pillar_w: float = 0.58,
	roof_depth: float = 2.2
) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var span: float = (total_w - float(bays + 1) * pillar_w) / float(bays)
	var arch_r: float = minf(span * 0.5, h * 0.34)
	var spring_y: float = h - arch_r - 0.52
	var bev: float = 0.05 if k.lod == 0 else 0.0

	# 기둥 (bays + 1 본) + 주초(받침돌)
	for i: int in range(bays + 1):
		var px: float = -total_w * 0.5 + pillar_w * 0.5 + float(i) * (span + pillar_w)
		k.paint(wall_col, 0.92, 0.0, 0.28)
		k.box(Vector3(pillar_w, spring_y + 0.05, depth), Vector3(px, (spring_y + 0.05) * 0.5, 0.0), bev)
		if k.lod == 0:
			k.paint(D_STONE, 0.86, 0.0, 0.34)
			k.box(Vector3(pillar_w + 0.14, 0.32, depth + 0.14), Vector3(px, 0.16, 0.0), 0.02)
			k.paint(wall_col.lightened(0.06), 0.90, 0.0, 0.24)
			k.box(Vector3(pillar_w + 0.12, 0.16, depth + 0.12), Vector3(px, spring_y, 0.0), 0.02)

	# 아치 스팬드럴(볼록 사다리꼴 세그먼트 분해로 오목 캡 뒤집힘 0건 보장!) + 상부 보
	var segs: int = 6 if k.lod == 0 else (3 if k.lod == 1 else 2)
	k.paint(wall_col, 0.92, 0.0, 0.28)
	for i: int in range(bays):
		var cx: float = -total_w * 0.5 + pillar_w + span * 0.5 + float(i) * (span + pillar_w)
		var rx: float = span * 0.5
		if k.lod >= 2:
			# LOD 2는 단순 상부 보로 경량화
			k.box(Vector3(span + 0.08, h - spring_y, depth), Vector3(cx, (h + spring_y) * 0.5, 0.0), 0.0)
			continue
		# 좌·우 반원 아치 스팬드럴을 엄격히 볼록한 수직 사다리꼴 조각으로 나누어 extrude한다
		for sx: float in [-1.0, 1.0]:
			for s: int in range(segs):
				var a0: float = PI * 0.5 * float(s) / float(segs)
				var a1: float = PI * 0.5 * float(s + 1) / float(segs)
				var x0: float = cx + sx * cos(a0) * rx
				var y0_a: float = spring_y + sin(a0) * arch_r
				var x1: float = cx + sx * cos(a1) * rx
				var y1_a: float = spring_y + sin(a1) * arch_r
				var quad_p: Array = [
					Vector2(x0, y0_a), Vector2(x1, y1_a),
					Vector2(x1, h), Vector2(x0, h)
				]
				k.extrude(quad_p, -depth * 0.5, depth * 0.5, 0.35)
		# 아치 상단 기둥 사이 연결부 보강
		k.box(Vector3(pillar_w + 0.08, h - spring_y, depth), Vector3(cx - rx - pillar_w * 0.5, (h + spring_y) * 0.5, 0.0), 0.0)
	k.box(Vector3(pillar_w + 0.08, h - spring_y, depth), Vector3(total_w * 0.5 - pillar_w * 0.5, (h + spring_y) * 0.5, 0.0), 0.0)

	# 회랑 지붕 슬래브 (+Z 방향 건물 본체까지 연결) + 낮은 처마 띠
	if roof_depth > 0.1:
		k.paint(wall_col.lightened(0.03), 0.92, 0.0, 0.28)
		k.box(Vector3(total_w + 0.08, 0.26, roof_depth), Vector3(0.0, h + 0.10, roof_depth * 0.5 - depth * 0.5), 0.0)
		if k.lod == 0:
			# 회랑 처마 아래 목재 서까래
			k.wood(D_WOOD)
			var nr: int = clampi(int(total_w / 1.15), 4, 12)
			for r: int in range(nr):
				var rx_p: float = -total_w * 0.45 + (float(r) + 0.5) * (total_w * 0.90 / float(nr))
				k.cyl(0.075, 0.44, Vector3(rx_p, h - 0.12, -depth * 0.5 - 0.12), "z", 6)
	k.xf = keep


# 경사진 줄무늬 천 차양 (로컬 -Z 방향 앞으로 내려옴, 지지대 포함)
static func _desert_awning(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	depth: float,
	drop: float,
	col_a: Color,
	col_b: Color,
	stripes: int = 6,
	poles: bool = true,
	ground_y: float = 0.0
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var slope_len: float = sqrt(depth * depth + drop * drop)
	var tilt: float = -atan2(drop, depth)
	var nst: int = stripes if k.lod == 0 else maxi(2, stripes / 2)
	var sw: float = w / float(nst)
	for i: int in range(nst):
		var sx: float = -w * 0.5 + (float(i) + 0.5) * sw
		# rough 0.95(stuff=7)로 설정해 경사 천 차양이 지붕 슬레이트 타일 무늬로 바뀌지 않고 직물 질감을 유지하게 한다
		k.paint(col_a if i % 2 == 0 else col_b, 0.95, 0.0, 0.12)
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(sx, -drop * 0.5, -depth * 0.5))
		k.box(Vector3(sw + 0.004, 0.065, slope_len), Vector3.ZERO, 0.0)
		k.xf = sk
		if k.lod == 0:
			k.box(Vector3(sw + 0.004, 0.24, 0.045), Vector3(sx, -drop - 0.12, -depth), 0.0)
	if poles:
		var pole_top: float = -drop - 0.02
		var pole_h: float = maxf(0.4, (pos.y + pole_top) - ground_y)
		k.wood(D_WOOD)
		for sx: float in [-w * 0.46, w * 0.46]:
			k.cyl(0.055, pole_h, Vector3(sx, pole_top - pole_h * 0.5, -depth + 0.08), "y", 7 if k.lod == 0 else 5)
		k.box(Vector3(w, 0.08, 0.08), Vector3(0.0, pole_top - 0.02, -depth + 0.08), 0.0)
	elif k.lod == 0:
		k.wood(D_WOOD)
		for sx: float in [-w * 0.44, w * 0.44]:
			k.tube([Vector3(sx, -drop - 0.36, -0.02), Vector3(sx, -drop - 0.02, -depth * 0.88)], 0.032, 5)
	k.xf = keep


# 그늘 발코니 (목재 들보 받침 + 목재 난간 + 기둥 + 깊은 목재 살대 그늘 지붕)
static func _shaded_balcony(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	depth: float,
	h: float = 2.45,
	wood_col: Color = D_WOOD,
	slat_col: Color = D_WOOD_LT,
	has_canopy: bool = true
) -> void:
	if k.lod >= 2:
		k.wood(wood_col)
		k.box(Vector3(w, 0.22, depth), pos + Basis(Vector3.UP, rot_y) * Vector3(0.0, 0.11, -depth * 0.5), 0.0)
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 바닥 슬래브 + 하부 돌출 까치발 들보
	k.wood(wood_col)
	k.box(Vector3(w, 0.18, depth), Vector3(0.0, 0.09, -depth * 0.5), 0.0)
	if k.lod == 0:
		var nb: int = maxi(3, int(w / 1.15) + 1)
		for i: int in range(nb):
			var bx: float = -w * 0.44 + float(i) * (w * 0.88 / float(nb - 1))
			k.box(Vector3(0.11, 0.14, depth + 0.14), Vector3(bx, -0.05, -depth * 0.5 - 0.04), 0.0)
	# 목재 난간
	var rh: float = 0.98
	k.wood(slat_col)
	if k.lod == 1:
		k.box(Vector3(w, rh, 0.08), Vector3(0.0, 0.18 + rh * 0.5, -depth + 0.05), 0.0)
	else:
		k.box(Vector3(w, 0.07, 0.08), Vector3(0.0, 0.18 + rh, -depth + 0.05), 0.0)
		k.box(Vector3(w, 0.05, 0.06), Vector3(0.0, 0.18 + 0.18, -depth + 0.05), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, 0.07, depth), Vector3(sx * (w * 0.5 - 0.05), 0.18 + rh, -depth * 0.5), 0.0)
			k.box(Vector3(0.07, rh, 0.07), Vector3(sx * (w * 0.5 - 0.05), 0.18 + rh * 0.5, -depth + 0.05), 0.0)
		var nbar: int = clampi(int(w / 0.28), 4, 16)
		for i: int in range(1, nbar):
			var bx: float = -w * 0.5 + float(i) * (w / float(nbar))
			k.box(Vector3(0.04, rh - 0.06, 0.04), Vector3(bx, 0.18 + rh * 0.5, -depth + 0.05), 0.0)
	# 상부 그늘 지붕 (기둥 + 경사 목재 살대)
	if has_canopy:
		k.wood(wood_col)
		var np: int = 3 if w > 4.2 else 2
		for i: int in range(np):
			var px: float = -w * 0.46 + float(i) * (w * 0.92 / float(np - 1))
			k.box(Vector3(0.10, h, 0.10), Vector3(px, 0.18 + h * 0.5, -depth + 0.07), 0.0)
		k.box(Vector3(w + 0.18, 0.12, 0.12), Vector3(0.0, 0.18 + h, -depth + 0.07), 0.0)
		if k.lod == 1:
			k.wood(slat_col)
			k.box(Vector3(w + 0.24, 0.10, depth + 0.24), Vector3(0.0, 0.18 + h + 0.10, -depth * 0.5 - 0.06), 0.0)
		else:
			k.wood(slat_col)
			var nsl: int = clampi(int(w / 0.34), 4, 14)
			for i: int in range(nsl):
				var sx: float = -w * 0.48 + (float(i) + 0.5) * (w * 0.96 / float(nsl))
				var sk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(sx, 0.18 + h + 0.12, -depth * 0.5 - 0.06))
				k.box(Vector3(0.08, 0.07, depth + 0.34), Vector3.ZERO, 0.0)
				k.xf = sk
	k.xf = keep


# 순수 기하학 도형 간판 (글자 금지! 원·마름모·가로줄 조합)
static func _regional_sign(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, bg: Color, accent: Color, lit: bool = true) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.wood(D_WOOD)
	k.box(Vector3(w + 0.12, h + 0.12, 0.12), Vector3(0.0, 0.0, -0.06), 0.0)
	if lit:
		k.glow(bg, 0.10, true)
	else:
		k.paint(bg, 0.58, 0.0, 0.18)
	k.box(Vector3(w, h, 0.05), Vector3(0.0, 0.0, -0.12), 0.0)
	if k.lod == 0:
		if lit:
			k.glow(accent, 0.32, true)
		else:
			k.paint(accent, 0.48, 0.0, 0.10)
		var dk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-w * 0.28, 0.0, -0.155))
		var ds: float = minf(h * 0.48, 0.34)
		k.box(Vector3(ds, ds, 0.035), Vector3.ZERO, 0.0)
		k.xf = dk
		k.box(Vector3(w * 0.44, h * 0.18, 0.03), Vector3(w * 0.12, h * 0.12, -0.155), 0.0)
		k.box(Vector3(w * 0.30, h * 0.12, 0.03), Vector3(w * 0.05, -h * 0.14, -0.155), 0.0)
	k.xf = keep


# ==============================================================================
# B9-2. desert_house_b
# 메마른 땅 주택 B: L자 흙벽 2층 주택, 평평한 지붕, 옥상 물통과 빨래, 옥상 그늘막
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~9.3m
# ==============================================================================
static func _desert_house_b(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.50
	var h1_l: float = 3.45
	var h1_r: float = 3.55
	var h2_r: float = 3.15
	var roof_l: float = y1 + h1_l       # 3.95
	var roof_r1: float = y1 + h1_r      # 4.05
	var roof_r2: float = roof_r1 + h2_r # 7.20

	# 1) 황토 마당 바닥 + 기단
	k.paint(D_GROUND, 0.95, 0.0, 0.34)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(D_STONE, 0.88, 0.0, 0.34)
		k.box(Vector3(3.2, 0.05, 5.4), Vector3(2.2, base_y + 0.025, -4.1), 0.0)
	k.paint(D_STONE, 0.90, 0.0, 0.38)
	k.box(Vector3(5.6, plinth_h, 9.6), Vector3(-3.3, base_y + plinth_h * 0.5, 0.5), 0.0)
	k.box(Vector3(6.6, plinth_h, 7.2), Vector3(2.4, base_y + plinth_h * 0.5, 1.8), 0.0)

	# 2) L자 흙벽 덩어리 (좌측 1층 긴 날개 + 우측 2층 주동)
	_desert_mass(k, -3.3, 0.5, y1, 5.2, 9.2, h1_l, D_MUD_B, 0.68, true, true)
	_desert_mass(k, 2.4, 1.8, y1, 6.2, 6.8, h1_r, D_MUD_A, 0.70, true, true)
	_desert_mass(k, 2.7, 2.3, roof_r1, 5.0, 5.0, h2_r, D_MUD_C, 0.66, true, false)

	if k.lod == 2:
		k.paint(D_MUD_C, 0.94, 0.0, 0.34)
		k.box(Vector3(6.6, 1.25, 0.38), Vector3(-3.4, base_y + 0.625, -6.70), 0.0)
		k.box(Vector3(3.8, 1.25, 0.38), Vector3(4.8, base_y + 0.625, -6.70), 0.0)
		k.box(Vector3(0.38, 1.25, 13.8), Vector3(-6.75, base_y + 0.625, 0.0), 0.0)
		k.box(Vector3(0.38, 1.25, 13.8), Vector3(6.75, base_y + 0.625, 0.0), 0.0)
		_rooftop_water_barrel(k, Vector3(3.7, roof_r2 + 0.05, 3.2), 0.70, 1.28, D_TANK, 0.44)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(1.1, 1.2, 0.08), Vector3(-3.3, y1 + 1.85, -4.15), 0.0)
		k.box(Vector3(1.2, 1.1, 0.08), Vector3(2.7, roof_r1 + 1.50, -0.25), 0.0)
		return

	# 3) 네 면 창문 & 출입문
	var door_red := Color("#7d3826")
	# 우측 주동 전면(-Z, z=-1.6): 아치형 출입문 + 오목 창
	_recessed_door(k, Vector3(1.9, y1, -1.60), 0.0, 1.24, 2.30, D_WOOD, door_red, true, true)
	_recessed_win(k, Vector3(4.1, y1 + 1.95, -1.60), 0.0, 0.96, 1.12, D_WOOD, true, {"depth": 0.22, "lattice": true})
	# 우측 주동 2층 전면(-Z, z=-0.20) 및 좌측(-X, x=0.20) 테라스 문
	_recessed_win(k, Vector3(1.6, roof_r1 + 1.48, -0.20), 0.0, 0.90, 1.04, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(3.8, roof_r1 + 1.48, -0.20), 0.0, 0.90, 1.04, D_WOOD, false, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_door(k, Vector3(0.20, roof_r1, 2.25), PI * 0.5, 1.02, 2.08, D_WOOD, door_red, false, false)

	# 좌측 1층 날개 전면(-Z, z=-4.10, 서까래 간섭 방지 높이) + 마당쪽 동면(+X, x=-0.70)
	_recessed_win(k, Vector3(-3.3, y1 + 1.56, -4.10), 0.0, 1.14, 1.06, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(-0.70, y1 + 1.85, -2.75), -PI * 0.5, 0.96, 1.08, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 좌측 외벽(-X, x=-5.90): 창 3개
	_recessed_win(k, Vector3(-5.90, y1 + 1.85, -2.4), PI * 0.5, 0.92, 1.05, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(-5.90, y1 + 1.85, 0.5), PI * 0.5, 0.92, 1.05, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(-5.90, y1 + 1.85, 3.3), PI * 0.5, 0.92, 1.05, D_WOOD, false, {"depth": 0.22, "lattice": true})

	# 우측 외벽(+X, x=5.50 / 2층 x=5.20)
	_recessed_win(k, Vector3(5.50, y1 + 1.90, 0.4), -PI * 0.5, 0.92, 1.06, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(5.50, y1 + 1.90, 3.4), -PI * 0.5, 0.92, 1.06, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(5.20, roof_r1 + 1.50, 2.3), -PI * 0.5, 0.92, 1.02, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 후면(+Z, z=5.10 / 5.20 / 2층 z=4.80)
	_recessed_win(k, Vector3(-3.3, y1 + 1.85, 5.10), PI, 1.00, 1.06, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(1.2, y1 + 1.90, 5.20), PI, 0.96, 1.06, D_WOOD, false, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(3.8, y1 + 1.90, 5.20), PI, 0.96, 1.06, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(2.7, roof_r1 + 1.50, 4.80), PI, 1.05, 1.02, D_WOOD, true, {"depth": 0.22, "lattice": true})

	# 4) 외부 흙 계단 (우측 마당 안쪽 벽을 따라 1층 옥상으로 상승)
	_masonry_stairs(k, Vector3(6.05, base_y, -5.0), 0.0, 0.96, 4.4, roof_r1 - base_y, D_MUD_C, 1.0)

	# 5) 옥상 물통 + 옥상 빨래 + 옥상 목재 그늘 시렁 + 굴뚝
	_rooftop_water_barrel(k, Vector3(3.75, roof_r2 + 0.06, 3.25), 0.70, 1.28, D_TANK, 0.46)
	k.paint(D_MUD_A, 0.94, 0.0, 0.36)
	k.box(Vector3(0.68, 1.22, 0.68), Vector3(1.05, roof_r2 + 0.61, 3.75), 0.06 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(D_TERRACOTTA, 0.86, 0.0, 0.40)
		k.cyl(0.18, 0.26, Vector3(1.05, roof_r2 + 1.32, 3.75), "y", 8)
		_clay_jar(k, Vector3(2.2, roof_r2 + 0.06, 3.8), 0.95, false)
		_clay_jar(k, Vector3(1.6, roof_r2 + 0.06, 1.1), 0.82, false)
	# 좌측 1층 넓은 옥상 테라스: 뒤쪽 그늘 시렁 + 앞쪽 빨랫줄 2열 + 물항아리
	_wood_pergola(k, -3.3, 2.75, roof_l + 0.06, 3.6, 3.2, 2.25, D_WOOD, D_WOOD_LT)
	_rooftop_laundry(k, Vector3(-4.85, roof_l + 0.06, -3.20), Vector3(-1.65, roof_l + 0.06, -3.20), 1.62, 41)
	_rooftop_laundry(k, Vector3(-4.85, roof_l + 0.06, -1.25), Vector3(-1.65, roof_l + 0.06, -1.25), 1.62, 67)
	if k.lod == 0:
		_clay_jar(k, Vector3(-1.75, roof_l + 0.06, 4.15), 0.95, true)
		_clay_jar(k, Vector3(-4.75, roof_l + 0.06, 4.15), 0.85, false)

	# 6) 4면 마당 담장 + 아치형 대문 + 우물/수반 + 화분
	var wh: float = 1.28
	var wbev: float = 0.09 if k.lod == 0 else 0.0
	k.paint(D_MUD_C, 0.94, 0.0, 0.34)
	k.box(Vector3(7.6, wh, 0.40), Vector3(-3.05, base_y + wh * 0.5, -6.70), wbev)
	k.box(Vector3(3.8, wh, 0.40), Vector3(5.05, base_y + wh * 0.5, -6.70), wbev)
	k.box(Vector3(0.40, wh, 13.85), Vector3(-6.75, base_y + wh * 0.5, 0.02), wbev)
	k.box(Vector3(0.40, wh, 13.85), Vector3(6.75, base_y + wh * 0.5, 0.02), wbev)
	k.box(Vector3(13.85, wh, 0.38), Vector3(0.0, base_y + wh * 0.5, 6.75), wbev)
	# 대문 기둥 + 인방 + 문주등 (x = 1.95 중심)
	k.paint(D_MUD_B, 0.94, 0.0, 0.30)
	for gx: float in [0.92, 2.98]:
		k.box(Vector3(0.56, 2.42, 0.56), Vector3(gx, base_y + 1.21, -6.70), wbev)
	k.wood(D_WOOD)
	k.box(Vector3(2.84, 0.24, 0.52), Vector3(1.95, base_y + 2.48, -6.70), 0.02 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(door_red, 0.62, 0.0, 0.22)
		k.box(Vector3(1.52, 1.90, 0.09), Vector3(1.95, base_y + 0.96, -6.68), 0.01)
		for gx: float in [0.92, 2.98]:
			k.iron()
			k.box(Vector3(0.22, 0.08, 0.22), Vector3(gx, base_y + 2.62, -6.70), 0.0)
			k.glow(Color("#ffe09e"), 0.68, true)
			k.box(Vector3(0.18, 0.22, 0.18), Vector3(gx, base_y + 2.76, -6.70), 0.02)
			k.iron()
			k.cone(0.17, 0.03, 0.11, Vector3(gx, base_y + 2.92, -6.70), "y", 6)
		# 앞마당 돌 우물/물통 + 화분 + 관목
		k.paint(D_STONE, 0.88, 0.0, 0.35)
		k.cyl(0.62, 0.78, Vector3(4.15, base_y + 0.39, -4.35), "y", 10)
		k.paint(Color("#245869"), 0.12, 0.0, 0.0)
		k.cyl(0.48, 0.06, Vector3(4.15, base_y + 0.72, -4.35), "y", 10)
		_clay_jar(k, Vector3(0.35, base_y, -2.35), 1.05, true)
		_clay_jar(k, Vector3(4.85, base_y, -2.35), 0.92, false)
		B.bush(k, Vector3(-5.0, base_y, -5.3), 0.66, 31, Color("#5f7840"))


# ==============================================================================
# B9-3. desert_shop_a
# 메마른 땅 상가: 전면 4연 아치 회랑, 줄무늬 천 차양 3기, 좌판·항아리, 2층 격자 발코니
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~9.6m
# ==============================================================================
static func _desert_shop_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.24
	var y1: float = base_y + plinth_h  # 0.40
	var h1: float = 4.05
	var h2: float = 3.20
	var y2: float = y1 + h1            # 4.45
	var roof2: float = y2 + h2         # 7.65

	# 1) 포장 마당 바닥 + 기단
	k.paint(D_GROUND, 0.94, 0.0, 0.32)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(D_STONE, 0.86, 0.0, 0.30)
		k.box(Vector3(13.2, 0.05, 3.0), Vector3(0.0, base_y + 0.025, -5.4), 0.0)
	k.paint(D_STONE, 0.88, 0.0, 0.36)
	k.box(Vector3(12.8, plinth_h, 10.6), Vector3(0.0, base_y + plinth_h * 0.5, 0.6), 0.0)

	# 2) 1층 상가 본체 + 2층 상주동
	_desert_mass(k, 0.0, 1.8, y1, 12.4, 7.8, h1, D_MUD_B, 0.72, true, true)
	_desert_mass(k, 0.0, 2.3, y2, 9.8, 6.0, h2, D_MUD_A, 0.68, true, false)

	# 3) 전면 4연 아치 회랑 (z = -4.25, 깊이 2.2m, 1층 상가 앞으로 그늘 회랑 형성)
	_arch_arcade(k, Vector3(0.0, y1, -4.15), 0.0, 12.4, h1 - 0.12, 0.64, 4, D_MUD_B.lightened(0.04), 0.58, 2.45)
	# 회랑 윗면 1층 테라스 낮은 앞 파라펫
	if k.lod < 2:
		k.paint(D_MUD_B, 0.94, 0.0, 0.28)
		var pb: float = 0.08 if k.lod == 0 else 0.0
		k.box(Vector3(12.4, 0.66, 0.32), Vector3(0.0, y2 + 0.33, -4.32), pb)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, 0.66, 2.25), Vector3(sx * 6.04, y2 + 0.33, -3.20), pb)

	# LOD 2 초경량 실루엣 (차양 기둥 2본 포함해 떠 보이지 않게 마감)
	if k.lod == 2:
		k.paint(Color("#b54b2c"), 0.95, 0.0, 0.16)
		k.box(Vector3(11.6, 0.26, 2.35), Vector3(0.0, y1 + 2.55, -5.30), 0.0)
		k.wood(D_WOOD)
		for px_a: float in [-5.5, 5.5]:
			k.box(Vector3(0.18, y1 + 2.45 - base_y, 0.18), Vector3(px_a, (y1 + 2.45 + base_y) * 0.5, -6.35), 0.0)
		_rooftop_water_barrel(k, Vector3(-3.0, roof2 + 0.05, 3.2), 0.68, 1.25, D_TANK, 0.44)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(8.2, 1.25, 0.08), Vector3(0.0, y2 + 1.55, -0.75), 0.0)
		return

	# 4) 전면 천 차양 3기 (테라코타/크림, 청록/크림, 사프란/크림) + 도형 간판
	_desert_awning(k, Vector3(-4.10, y1 + 3.02, -4.46), 0.0, 3.65, 2.05, 0.62, Color("#a8422b"), D_PLASTER, 6, true, base_y)
	_desert_awning(k, Vector3(0.0, y1 + 3.08, -4.46), 0.0, 3.85, 2.15, 0.64, D_TEAL, D_PLASTER, 6, true, base_y)
	_desert_awning(k, Vector3(4.10, y1 + 3.02, -4.46), 0.0, 3.65, 2.05, 0.62, Color("#bd7f28"), D_PLASTER, 6, true, base_y)
	_regional_sign(k, Vector3(0.0, y2 + 0.36, -4.48), 0.0, 3.8, 0.72, D_TEAL, Color("#f2d080"), true)

	# 5) 회랑 안쪽 1층 상점 진열창 2칸 + 중앙 양개 상점문 + 좌판·향신료 바구니·항아리
	_recessed_door(k, Vector3(0.0, y1, -2.10), 0.0, 1.55, 2.55, D_WOOD, D_TEAL, true, true)
	_recessed_win(k, Vector3(-3.8, y1 + 1.90, -2.10), 0.0, 2.25, 1.65, D_WOOD, true, {"depth": 0.24, "lintel_col": D_WOOD})
	_recessed_win(k, Vector3(3.8, y1 + 1.90, -2.10), 0.0, 2.25, 1.65, D_WOOD, true, {"depth": 0.24, "lintel_col": D_WOOD})
	if k.lod == 0:
		# 차양 아래 3개 시장 좌판(나무 진열대 + 컬러 향신료·과일·직물)
		var stall_xs: Array = [-4.15, 4.15]
		for si: int in range(stall_xs.size()):
			var sx: float = stall_xs[si]
			k.wood(D_WOOD_LT)
			k.box(Vector3(2.85, 0.78, 0.92), Vector3(sx, base_y + 0.39, -5.55), 0.02)
			k.paint(D_PLASTER, 0.88, 0.0, 0.14)
			k.box(Vector3(2.90, 0.08, 0.98), Vector3(sx, base_y + 0.80, -5.55), 0.01)
			var goods: Array = [Color("#c7482c"), Color("#d69a2e"), Color("#4f7d3a"), Color("#a65a38")]
			for gi: int in range(4):
				var gx: float = sx - 0.96 + float(gi) * 0.64
				k.wood(D_WOOD)
				k.cyl(0.26, 0.18, Vector3(gx, base_y + 0.92, -5.55), "y", 8)
				k.paint(goods[(si + gi) % goods.size()], 0.86, 0.0, 0.10)
				k.ball(0.23, Vector3(gx, base_y + 1.02, -5.55), 7, Vector3(1.0, 0.68, 1.0))
		_clay_jar(k, Vector3(-5.95, base_y, -5.45), 1.10, false)
		_clay_jar(k, Vector3(5.95, base_y, -5.45), 1.02, true)
		# 회랑 기둥 사이 야간 매달린 등 3개
		for lx: float in [-3.0, 0.0, 3.0]:
			k.iron()
			k.cyl(0.025, 0.42, Vector3(lx, y1 + 3.55, -3.45), "y", 5)
			k.glow(Color("#ffda94"), 0.74, true)
			k.ball(0.14, Vector3(lx, y1 + 3.28, -3.45), 7, Vector3(0.9, 1.25, 0.9))

	# 6) 2층 전면 아치 창 + 중앙 목재 그늘 발코니 + 측면·후면 전체 마감
	_recessed_win(k, Vector3(-3.15, y2 + 1.50, -0.70), 0.0, 1.02, 1.18, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(3.15, y2 + 1.50, -0.70), 0.0, 1.02, 1.18, D_WOOD, false, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(0.0, y2 + 1.55, -0.70), 0.0, 1.40, 1.55, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_shaded_balcony(k, Vector3(0.0, y2 + 0.06, -0.70), 0.0, 3.2, 1.25, 2.26, D_WOOD, D_WOOD_LT, true)

	# 좌·우측면(±X): 1층 창 2개 + 2층 창 2개
	for sx: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if sx < 0.0 else -PI * 0.5
		_recessed_win(k, Vector3(sx * 6.20, y1 + 2.15, 0.1), ry, 1.05, 1.22, D_WOOD, sx < 0.0, {"depth": 0.22, "lattice": true})
		_recessed_win(k, Vector3(sx * 6.20, y1 + 2.15, 3.4), ry, 1.05, 1.22, D_WOOD, sx > 0.0, {"depth": 0.22, "lattice": true})
		_recessed_win(k, Vector3(sx * 4.90, y2 + 1.52, 0.9), ry, 0.96, 1.08, D_WOOD, true, {"depth": 0.22, "lattice": true})
		_recessed_win(k, Vector3(sx * 4.90, y2 + 1.52, 3.7), ry, 0.96, 1.08, D_WOOD, false, {"depth": 0.22, "lattice": true})

	# 후면(+Z): 1층 하역 뒷문 + 창 2개 + 2층 창 3개 + 뒷마당 상자
	_recessed_door(k, Vector3(0.0, y1, 5.70), PI, 1.38, 2.35, D_WOOD, D_WOOD_LT, false, true)
	_recessed_win(k, Vector3(-3.8, y1 + 2.15, 5.70), PI, 1.05, 1.15, D_WOOD, true, {"depth": 0.22, "lattice": true})
	_recessed_win(k, Vector3(3.8, y1 + 2.15, 5.70), PI, 1.05, 1.15, D_WOOD, false, {"depth": 0.22, "lattice": true})
	for bx: float in [-3.0, 0.0, 3.0]:
		_recessed_win(k, Vector3(bx, y2 + 1.52, 5.30), PI, 0.96, 1.06, D_WOOD, bx != 0.0, {"depth": 0.22, "lattice": true})

	# 7) 옥상: 물통 + 목재 그늘막 + 빨랫줄 + 굴뚝 + 토기 항아리
	_rooftop_water_barrel(k, Vector3(-3.15, roof2 + 0.06, 3.35), 0.72, 1.32, D_TANK, 0.48)
	_wood_pergola(k, 2.25, 2.45, roof2 + 0.06, 3.6, 3.0, 2.20, D_WOOD, D_WOOD_LT)
	_rooftop_laundry(k, Vector3(-3.85, roof2 + 0.06, 0.45), Vector3(-0.35, roof2 + 0.06, 0.45), 1.58, 73)
	k.paint(D_MUD_C, 0.94, 0.0, 0.36)
	k.box(Vector3(0.72, 1.18, 0.72), Vector3(-1.15, roof2 + 0.59, 4.15), 0.06 if k.lod == 0 else 0.0)
	if k.lod == 0:
		_clay_jar(k, Vector3(-4.2, y2 + 0.06, -3.2), 0.95, true)
		_clay_jar(k, Vector3(4.2, y2 + 0.06, -3.2), 0.95, true)


# ==============================================================================
# B9-4. desert_block_a
# 메마른 땅 집합건물(4층): 두꺼운 흙벽, 깊게 들어간 작은 창, 층별 그늘 발코니, 바람굴뚝·물통
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~16.2m
# ==============================================================================
static func _desert_block_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.36
	var y1: float = base_y + plinth_h  # 0.52
	var g_h: float = 3.55              # 1층 아치형 기단층
	var f_h: float = 3.05              # 2~4층 (총 4층)
	var y2: float = y1 + g_h           # 4.07
	var roof_y: float = y2 + f_h * 3.0 # 13.22
	var bw: float = 10.8
	var bd: float = 9.8
	var cz: float = 0.65

	# 1) 석판 포장 대지 + 석조 기단
	k.paint(D_GROUND, 0.94, 0.0, 0.32)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(D_STONE, 0.86, 0.0, 0.30)
		k.box(Vector3(12.6, 0.05, 2.6), Vector3(0.0, base_y + 0.025, -5.8), 0.0)
	k.paint(D_STONE, 0.90, 0.0, 0.38)
	k.box(Vector3(bw + 0.5, plinth_h, bd + 0.5), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.0)

	# 2) 1층 기단 덩어리 + 전면 3연 아치 입구 회랑
	_desert_mass(k, 0.0, cz + 0.65, y1, bw, bd - 1.3, g_h, D_MUD_C, 0.0, false, true)
	_arch_arcade(k, Vector3(0.0, y1, cz - bd * 0.5 + 0.32), 0.0, bw, g_h - 0.08, 0.64, 3, D_MUD_C.lightened(0.03), 0.66, 1.55)

	# 3) 2~4층 주 건물 본체 (흙벽 + 층간 돌림띠 + 4면 모서리 경사 부벽)
	_desert_mass(k, 0.0, cz, y2, bw, bd, f_h * 3.0, D_MUD_A, 0.92, true, false)
	if k.lod < 2:
		k.paint(D_MUD_B, 0.94, 0.0, 0.28)
		for f: int in range(3):
			var by: float = y2 + float(f) * f_h
			k.box(Vector3(bw + 0.26, 0.22, bd + 0.26), Vector3(0.0, by, cz), 0.02 if k.lod == 0 else 0.0)

	# LOD 2 초경량 실루엣 (<= 500 삼각형)
	if k.lod == 2:
		for f: int in range(3):
			var fy: float = y2 + float(f) * f_h
			B.set_glass(k, f != 1, 0, 0.26)
			k.box(Vector3(bw * 0.78, 0.85, bd + 0.08), Vector3(0.0, fy + 1.55, cz), 0.0)
			k.box(Vector3(bw + 0.08, 0.85, bd * 0.72), Vector3(0.0, fy + 1.55, cz), 0.0)
		_shaded_balcony(k, Vector3(-2.4, y2 + 0.04, cz - bd * 0.5), 0.0, 3.8, 1.35)
		_shaded_balcony(k, Vector3(2.4, y2 + f_h + 0.04, cz - bd * 0.5), 0.0, 3.8, 1.35)
		_shaded_balcony(k, Vector3(-2.4, y2 + f_h * 2.0 + 0.04, cz - bd * 0.5), 0.0, 3.8, 1.35)
		k.paint(D_MUD_B, 0.94, 0.0, 0.30)
		k.box(Vector3(3.2, 2.4, 3.2), Vector3(2.8, roof_y + 1.2, cz + 2.0), 0.0)
		_rooftop_water_barrel(k, Vector3(-3.0, roof_y + 0.05, cz + 2.2), 0.88, 1.55, D_TANK, 0.50)
		return

	# 4) 1층 아치 안쪽 문·창 + 좌·우·후면 1층 창
	var fz: float = cz - bd * 0.5       # -4.25
	var bz: float = cz + bd * 0.5       # +5.55
	var lx: float = -bw * 0.5           # -5.40
	var rx: float = bw * 0.5            # +5.40
	_recessed_door(k, Vector3(0.0, y1, fz + 1.30), 0.0, 1.48, 2.48, D_WOOD, D_TEAL, true, true)
	_recessed_win(k, Vector3(-3.45, y1 + 1.85, fz + 1.30), 0.0, 1.35, 1.28, D_WOOD, true, {"depth": 0.24, "lattice": true})
	_recessed_win(k, Vector3(3.45, y1 + 1.85, fz + 1.30), 0.0, 1.35, 1.28, D_WOOD, false, {"depth": 0.24, "lattice": true})
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		for wz: float in [cz - 1.2, cz + 2.4]:
			_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.95, wz), ry, 0.82, 1.02, D_WOOD, side < 0.0, {"depth": 0.24, "lattice": true})
	for wx: float in [-3.4, 0.0, 3.4]:
		_recessed_win(k, Vector3(wx, y1 + 1.95, bz), PI, 0.82, 1.02, D_WOOD, wx != 0.0, {"depth": 0.24, "lattice": true})

	# 5) 2~4층: 깊게 들어간 작은 창 (0.78 x 1.04m, 목재 격자) + 엇갈린 그늘 발코니 (4면 모두!)
	var xs_front: Array = [-3.65, -1.25, 1.25, 3.65]
	var zs_side: Array = [cz - 2.85, cz, cz + 2.85]
	for f: int in range(3):
		var fy: float = y2 + float(f) * f_h
		var wy: float = fy + 1.56
		# 전면(-Z) 작은 창 4개 + 층마다 좌/우 번갈아 그늘 발코니
		for bi: int in range(xs_front.size()):
			var lit: bool = B.hash_lit(911, f, bi, 0.52)
			var is_arch: bool = f == 2 and ((f % 2 == 0 and bi < 2) or (f % 2 == 1 and bi >= 2))
			_recessed_win(k, Vector3(xs_front[bi], wy, fz), 0.0, 0.78, 1.04, D_WOOD, lit, {"depth": 0.24, "lattice": true, "arch": is_arch, "lintel_col": D_PLASTER})
		var bal_x: float = -2.45 if f % 2 == 0 else 2.45
		_shaded_balcony(k, Vector3(bal_x, fy + 0.06, fz), 0.0, 4.15, 1.42, 2.42, D_WOOD, D_WOOD_LT, true)
		# 반대편 창 위에는 얕은 목재 햇빛 가리개(브리즈 솔레이)
		if k.lod == 0:
			var opp_x: float = 2.45 if f % 2 == 0 else -2.45
			_desert_awning(k, Vector3(opp_x, fy + 2.46, fz - 0.04), 0.0, 3.85, 0.78, 0.28, D_WOOD_LT, D_WOOD, 6, false, base_y)

		# 좌·우측면(±X) 작은 창 3개씩 + 중간층 그늘 발코니
		for si: int in range(2):
			var side: float = -1.0 if si == 0 else 1.0
			var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
			var sx_w: float = lx if side < 0.0 else rx
			for zi: int in range(zs_side.size()):
				var lit: bool = B.hash_lit(927 + si * 19, f, zi, 0.48)
				_recessed_win(k, Vector3(sx_w, wy, zs_side[zi]), ry, 0.76, 1.02, D_WOOD, lit, {"depth": 0.24, "lattice": true})
			if (f == 1 and side < 0.0) or (f == 0 and side > 0.0) or (f == 2 and side > 0.0):
				_shaded_balcony(k, Vector3(sx_w, fy + 0.06, cz), ry, 3.65, 1.25, 2.42, D_WOOD, D_WOOD_LT, true)

		# 후면(+Z) 작은 창 4개 + 3층(f=1) 중앙 그늘 발코니
		for bi: int in range(xs_front.size()):
			var lit: bool = B.hash_lit(953, f, bi, 0.45)
			_recessed_win(k, Vector3(xs_front[bi], wy, bz), PI, 0.78, 1.02, D_WOOD, lit, {"depth": 0.24, "lattice": true})
		if f == 1:
			_shaded_balcony(k, Vector3(0.0, fy + 0.06, bz), PI, 4.10, 1.20, 2.42, D_WOOD, D_WOOD_LT, true)

	# 6) 옥상 (비워 두지 않음!): 계단실 + 대형 원통 물통 + 쌍둥이 바람굴뚝(자연 환기탑) + 빨래 + 그늘 시렁
	_desert_mass(k, 2.95, cz + 2.15, roof_y, 3.3, 3.3, 2.55, D_MUD_B, 0.42, false, false)
	if k.lod == 0:
		_recessed_door(k, Vector3(1.30, roof_y + 0.06, cz + 2.15), PI * 0.5, 0.96, 2.02, D_WOOD, D_TEAL, false, false)
	_rooftop_water_barrel(k, Vector3(-3.05, roof_y + 0.06, cz + 2.35), 0.92, 1.65, D_TANK, 0.56)
	# 자연 환기 바람굴뚝 2기 (사막 집합주택 특유의 패시브 쿨링 실루엣)
	for wx: float in [-3.4, -0.4]:
		k.paint(D_MUD_B, 0.94, 0.0, 0.30)
		k.box(Vector3(1.25, 2.35, 1.25), Vector3(wx, roof_y + 1.18, cz - 2.65), 0.05 if k.lod == 0 else 0.0)
		if k.lod == 0:
			k.paint(Color("#241f1c"), 0.88, 0.0, 0.40)
			k.box(Vector3(0.86, 0.72, 0.14), Vector3(wx, roof_y + 1.78, cz - 3.24), 0.0)
			k.wood(D_WOOD)
			for li: int in range(3):
				k.box(Vector3(0.06, 0.72, 0.10), Vector3(wx - 0.24 + float(li) * 0.24, roof_y + 1.78, cz - 3.28), 0.0)
			k.paint(D_MUD_C, 0.94, 0.0, 0.32)
			k.box(Vector3(1.42, 0.18, 1.42), Vector3(wx, roof_y + 2.40, cz - 2.65), 0.03)
	_rooftop_laundry(k, Vector3(-0.9, roof_y + 0.06, cz - 0.55), Vector3(3.8, roof_y + 0.06, cz - 0.55), 1.65, 89)
	if k.lod == 0:
		_clay_jar(k, Vector3(-4.2, base_y, -5.2), 1.05, true)
		_clay_jar(k, Vector3(4.2, base_y, -5.2), 1.05, true)


# ==============================================================================
# B9-5. desert_hall_a
# 메마른 땅 회관: 중앙 개방 안뜰(수반·아치 회랑), 정면 3연 아치 포치, 둥근 지붕 물탑(돔)
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~13.0m
# 특정 나라·종교의 유명 건물을 떠올리게 하지 않는 보편적 건조지대 마을 회관·급수탑
# ==============================================================================
static func _desert_hall_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.50
	var h_low: float = 3.65            # 안뜰 회랑·전면 입구동 높이
	var h_main: float = 4.60           # 후면·좌측 회관 본동 높이
	var roof_low: float = y1 + h_low   # 4.15
	var roof_main: float = y1 + h_main # 5.10

	# 1) 석판 광장 대지 + 안뜰 포장
	k.paint(D_GROUND, 0.94, 0.0, 0.32)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(D_STONE, 0.86, 0.0, 0.30)
		k.box(Vector3(12.8, 0.05, 12.8), Vector3(0.0, base_y + 0.025, 0.0), 0.0)
		# 안뜰 중앙 밝은 사암 타일
		k.paint(D_PLASTER, 0.88, 0.0, 0.24)
		k.box(Vector3(5.6, 0.07, 5.2), Vector3(-0.6, base_y + 0.035, -0.5), 0.0)

	# 2) 기단 (안뜰 중심 (-0.6, -0.5) 비워두고 ㅁ자 둘레로 배치!)
	k.paint(D_STONE, 0.90, 0.0, 0.36)
	k.box(Vector3(12.8, plinth_h, 3.0), Vector3(0.0, base_y + plinth_h * 0.5, 4.7), 0.0)   # 후면동
	k.box(Vector3(3.4, plinth_h, 9.6), Vector3(-4.7, base_y + plinth_h * 0.5, -1.3), 0.0)  # 좌측동
	k.box(Vector3(3.4, plinth_h, 9.6), Vector3(4.7, base_y + plinth_h * 0.5, -1.3), 0.0)   # 우측동+물탑
	k.box(Vector3(6.6, plinth_h, 2.2), Vector3(0.0, base_y + plinth_h * 0.5, -5.0), 0.0)   # 전면 포치

	# 3) ㅁ자 회관 건물군 (안뜰을 감싸는 3면 건물 + 전면 3연 아치 입구)
	# 후면 본 회관동 (높음, 중앙 2층 회의실 단차 포함)
	_desert_mass(k, -1.2, 4.6, y1, 9.8, 3.2, h_main, D_MUD_B, 0.78, true, true)
	_desert_mass(k, -1.8, 4.6, roof_main, 6.4, 2.8, 2.45, D_MUD_A, 0.58, true, false)
	# 좌측 익랑 (안뜰 서쪽)
	_desert_mass(k, -4.8, -0.8, y1, 3.0, 8.2, h_low, D_MUD_A, 0.66, true, true)
	# 우측 앞 익랑 (물탑 앞쪽)
	_desert_mass(k, 4.7, -2.5, y1, 3.0, 4.8, h_low, D_MUD_A, 0.66, true, true)
	# 전면 3연 아치 출입 회랑 (남/전면 -Z에서 중앙 안뜰로 진입)
	_arch_arcade(k, Vector3(0.0, y1, -5.55), 0.0, 7.2, h_low, 0.68, 3, D_MUD_B, 0.56, 2.20)
	if k.lod < 2:
		# 전면 아치 위 낮은 파라펫 + 계단형 장식 크라운
		k.paint(D_MUD_B, 0.94, 0.0, 0.28)
		k.box(Vector3(7.2, 0.68, 0.34), Vector3(0.0, roof_low + 0.34, -5.72), 0.06 if k.lod == 0 else 0.0)
		k.paint(D_PLASTER, 0.92, 0.0, 0.24)
		k.box(Vector3(3.4, 0.52, 0.38), Vector3(0.0, roof_low + 0.90, -5.72), 0.05 if k.lod == 0 else 0.0)

	# 4) 둥근 지붕 물탑 (우측 뒤 모서리, cx=4.25, cz=3.25, 총 높이 ~12.8m)
	var tx: float = 4.25
	var tz: float = 3.25
	var base_top: float = y1 + 4.95  # 5.45
	# 하부 팔각/사각 흙석조 탑신
	k.paint(D_MUD_C, 0.92, 0.0, 0.32)
	var t_r0: Array = [
		Vector3(tx - 2.35, y1, tz - 2.35), Vector3(tx + 2.35, y1, tz - 2.35),
		Vector3(tx + 2.35, y1, tz + 2.35), Vector3(tx - 2.35, y1, tz + 2.35)
	]
	var t_r1: Array = [
		Vector3(tx - 2.05, base_top, tz - 2.05), Vector3(tx + 2.05, base_top, tz - 2.05),
		Vector3(tx + 2.05, base_top, tz + 2.05), Vector3(tx - 2.05, base_top, tz + 2.05)
	]
	k.loft([t_r0, t_r1], true, true, true, 0.35)
	# 중간 석재 돌림 링
	k.paint(D_STONE, 0.86, 0.0, 0.30)
	k.box(Vector3(4.35, 0.30, 4.35), Vector3(tx, base_top + 0.15, tz), 0.04 if k.lod == 0 else 0.0)
	# 원통형 저수조 드럼 (lathe) + 상부 둥근 돔 지붕 (lathe)
	var drum_y0: float = base_top + 0.30  # 5.75
	var drum_h: float = 3.65              # 9.40
	var drum_r: float = 2.08
	var seg_d: int = 20 if k.lod == 0 else (10 if k.lod == 1 else 7)
	k.paint(D_MUD_B, 0.92, 0.0, 0.26)
	k.lathe([
		[0.0, drum_r + 0.06], [0.22, drum_r], [drum_h - 0.28, drum_r],
		[drum_h - 0.10, drum_r + 0.14], [drum_h, drum_r + 0.14]
	], Vector3(tx, drum_y0, tz), "y", seg_d, 0.65)
	# 둥근 돔 지붕 (부드러운 반구형 흙회벽 돔, rough 0.95 -> 슬레이트 무늬 없이 매끈한 회벽 돔!)
	var dome_y: float = drum_y0 + drum_h  # 9.40
	var dome_h: float = 2.35
	var dome_r: float = drum_r + 0.04
	var dome_prof: Array = []
	var d_steps: int = 8 if k.lod == 0 else (4 if k.lod == 1 else 3)
	for i: int in range(d_steps + 1):
		var a: float = PI * 0.5 * float(i) / float(d_steps)
		dome_prof.append([sin(a) * dome_h, maxf(0.02, cos(a) * dome_r)])
	k.paint(D_PLASTER, 0.95, 0.0, 0.16)
	k.lathe(dome_prof, Vector3(tx, dome_y, tz), "y", seg_d, 1.35, true)
	# 돔 꼭대기 순수 기하학 금속 환기 캡 + 피뢰/수위 막대
	k.paint(D_WOOD, 0.48, 0.45, 0.22)
	k.cyl(0.28, 0.34, Vector3(tx, dome_y + dome_h + 0.12, tz), "y", 8 if k.lod == 0 else 5)
	k.cone(0.32, 0.04, 0.36, Vector3(tx, dome_y + dome_h + 0.46, tz), "y", 8 if k.lod == 0 else 5)
	if k.lod == 0:
		# 물탑 드럼 외벽 보강 철띠 2줄 + 4방향 아치형 점검 창 + 외부 급수 배관
		k.iron()
		k.cyl(drum_r + 0.04, 0.08, Vector3(tx, drum_y0 + 1.10, tz), "y", seg_d)
		k.cyl(drum_r + 0.04, 0.08, Vector3(tx, drum_y0 + 2.65, tz), "y", seg_d)
		for wi: int in range(4):
			var ang: float = float(wi) * PI * 0.5
			var wp := Vector3(tx + sin(ang) * (drum_r + 0.01), drum_y0 + 1.88, tz - cos(ang) * (drum_r + 0.01))
			_recessed_win(k, wp, -ang, 0.56, 0.78, D_WOOD, wi % 2 == 0, {"depth": 0.16, "lattice": false, "arch": true, "lintel_col": D_PLASTER})
		# 물탑 측면 급수 강관 (지상 안뜰 수반 방향)
		k.iron()
		k.tube([
			Vector3(tx - drum_r - 0.10, drum_y0 + 0.65, tz - 0.35),
			Vector3(tx - drum_r - 0.32, drum_y0 + 0.65, tz - 0.35),
			Vector3(tx - drum_r - 0.32, base_y + 0.10, tz - 0.35)
		], 0.09, 7)

	# LOD 2 초경량 마무리
	if k.lod == 2:
		k.paint(Color("#2a7585"), 0.12, 0.0, 0.0)
		k.cyl(1.15, 0.32, Vector3(-0.6, base_y + 0.18, -0.5), "y", 6)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(4.2, 1.1, 0.08), Vector3(-1.8, roof_main + 1.15, 3.15), 0.0)
		return

	# 5) 중앙 개방 안뜰 (팔각 돌 수반 분수 + 안쪽 회랑 아치 + 4코너 화분)
	var fx: float = -0.55
	var fz: float = -0.55
	k.paint(D_STONE, 0.84, 0.0, 0.28)
	k.cyl(1.42, 0.44, Vector3(fx, base_y + 0.24, fz), "y", 8)
	# 수반 외곽 테두리 턱 (수면보다 0.12m 높게 팔각 링 형태로 배치해 물면 겹침 완전 방지)
	if k.lod == 0:
		for si: int in range(8):
			var a: float = float(si) * TAU / 8.0
			var fk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), Vector3(fx + cos(a) * 1.24, base_y + 0.54, fz + sin(a) * 1.24))
			k.box(Vector3(0.24, 0.22, 1.06), Vector3.ZERO, 0.02)
			k.xf = fk
	k.paint(Color("#247485"), 0.08, 0.0, 0.0)
	k.cyl(1.16, 0.08, Vector3(fx, base_y + 0.50, fz), "y", 8)
	k.paint(D_PLASTER, 0.86, 0.0, 0.24)
	k.cyl(0.24, 0.72, Vector3(fx, base_y + 0.76, fz), "y", 8)
	k.lathe([[0.0, 0.16], [0.16, 0.54], [0.24, 0.48]], Vector3(fx, base_y + 1.02, fz), "y", 8, 0.7)
	# 안뜰을 향하는 서측·후면 내부 아치 회랑
	_arch_arcade(k, Vector3(-3.12, y1, -0.55), -PI * 0.5, 5.8, h_low - 0.12, 0.46, 3, D_MUD_B, 0.44, 0.55)
	_arch_arcade(k, Vector3(-0.60, y1, 2.75), 0.0, 6.2, h_low - 0.12, 0.46, 3, D_MUD_B, 0.44, 0.65)

	# 6) 회관 출입문 + 네 면 오목 아치 창 + 도형 현판 + 옥상 그늘막
	_recessed_door(k, Vector3(-0.60, y1, 3.00), 0.0, 1.65, 2.65, D_WOOD, D_TEAL, true, true)
	_regional_sign(k, Vector3(0.0, roof_low + 0.90, -5.92), 0.0, 2.2, 0.44, D_TEAL, Color("#f2d282"), true)
	# 후면 2층 본동 전면·후면 아치 창
	for wx: float in [-3.4, -1.8, -0.2]:
		_recessed_win(k, Vector3(wx, roof_main + 1.18, 3.20), 0.0, 0.86, 1.08, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
		_recessed_win(k, Vector3(wx, roof_main + 1.18, 6.00), PI, 0.86, 1.08, D_WOOD, wx != -1.8, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	# 좌측 외벽(-X, x=-6.30) 4개 창 + 우측 외벽(+X, x=6.20) 창 2개 + 후면(+Z, z=6.20) 창 3개
	for wz: float in [-3.4, -1.0, 1.4, 4.4]:
		_recessed_win(k, Vector3(-6.30, y1 + 1.95, wz), PI * 0.5, 0.90, 1.18, D_WOOD, wz < 1.5, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	for wz: float in [-3.4, -1.4]:
		_recessed_win(k, Vector3(6.20, y1 + 1.95, wz), -PI * 0.5, 0.90, 1.18, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	for wx: float in [-4.2, -1.8, 0.8]:
		_recessed_win(k, Vector3(wx, y1 + 2.10, 6.20), PI, 0.96, 1.18, D_WOOD, wx != 0.8, {"depth": 0.22, "lattice": true})
	# 전면 좌·우측 끝벽 작은 창 + 현관 계단
	_recessed_win(k, Vector3(-4.8, y1 + 1.95, -4.90), 0.0, 0.96, 1.22, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})
	_recessed_win(k, Vector3(4.7, y1 + 1.95, -4.90), 0.0, 0.96, 1.22, D_WOOD, true, {"depth": 0.22, "lattice": true, "arch": true, "lintel_col": D_PLASTER})

	# 옥상 그늘막 + 후면 지붕 채광창·항아리 + 앞마당 진입 계단·화분·등불
	_wood_pergola(k, -4.8, -0.8, roof_low + 0.06, 2.2, 4.4, 2.15, D_WOOD, D_WOOD_LT)
	if k.lod == 0:
		# 후면 2층 회관 지붕 채광 환기 덮개 + 토기 항아리 (위에서 보아도 비어 있지 않음)
		k.paint(D_MUD_B, 0.94, 0.0, 0.28)
		k.box(Vector3(2.2, 0.48, 1.3), Vector3(-1.8, roof_main + 2.45 + 0.24, 4.6), 0.05)
		k.wood(D_WOOD_LT)
		k.box(Vector3(2.38, 0.09, 1.48), Vector3(-1.8, roof_main + 2.45 + 0.52, 4.6), 0.02)
		_clay_jar(k, Vector3(0.45, roof_main + 2.45 + 0.06, 4.8), 0.85, false)
		_clay_jar(k, Vector3(4.5, roof_low + 0.06, -3.5), 0.92, true)
		k.wood(D_WOOD_LT)
		k.box(Vector3(1.55, 0.42, 0.56), Vector3(4.6, roof_low + 0.27, -1.6), 0.02)
		k.paint(D_STONE, 0.86, 0.0, 0.34)
		for st: int in range(2):
			k.box(Vector3(6.8 - float(st) * 0.3, 0.17, 0.95 - float(st) * 0.32), Vector3(0.0, base_y + 0.085 + float(st) * 0.17, -6.28 + float(st) * 0.16), 0.02)
		for cx_p: float in [-2.4, 1.3]:
			for cz_p: float in [-2.2, 1.2]:
				_clay_jar(k, Vector3(cx_p, base_y + 0.06, cz_p), 0.85, true)
		_clay_jar(k, Vector3(-3.8, base_y + 0.04, -6.1), 1.05, true)
		_clay_jar(k, Vector3(3.8, base_y + 0.04, -6.1), 1.05, true)
		# 전면 아치 입구 야간 등불 2개
		for lx: float in [-3.4, 3.4]:
			k.iron()
			k.box(Vector3(0.16, 0.06, 0.22), Vector3(lx, y1 + 2.45, -5.98), 0.0)
			k.glow(Color("#ffe09e"), 0.72, true)
			k.box(Vector3(0.16, 0.24, 0.16), Vector3(lx, y1 + 2.30, -6.06), 0.02)


# ==============================================================================
# 눈 덮인 땅 공용 건축 도우미
# (가파른 박공지붕 + 두께 0.24~0.36m 둥근 가장자리 눈 덮개 + 눈막이 + 장작더미 + 굴뚝)
# ==============================================================================

# 평면/처마/현관 위에 얹는 둥근 가장자리 눈 덩어리 (두께 0.22~0.36m, rough=0.95)
static func _snow_cap_box(k: MeshKit, center: Vector3, w: float, d: float, thick: float = 0.28) -> void:
	k.paint(S_SNOW, 0.95, 0.0, 0.03)
	var bev: float = minf(thick * 0.44, 0.14) if k.lod == 0 else 0.0
	k.box(Vector3(w, thick, d), center + Vector3(0.0, thick * 0.5, 0.0), bev)


# 가파른 박공지붕 + 지붕 윗면 두께 0.24~0.36m의 둥근 가장자리 흰 눈 덩어리
# axis: "z"이면 용마루가 Z축(앞뒤로 박공 삼각면), "x"이면 용마루가 X축(앞뒤로 경사면)
static func _steep_snow_gable(
	k: MeshKit,
	cx: float,
	cz: float,
	w: float,
	d: float,
	y0: float,
	rise: float,
	roof_col: Color,
	gable_col: Color,
	trim_col: Color = S_CREAM,
	axis: String = "z",
	eave: float = 0.52,
	snow_t: float = 0.32,
	snow_guards: bool = false
) -> void:
	# 1) 지붕 본체 (박공벽 + 양쪽 경사 지붕판 + 박공 트림)
	B.gable_roof(k, cx, cz, w, d, y0, rise, roof_col, gable_col, trim_col, axis, eave)

	# 2) 지붕 윗면 둥근 눈 덩어리 (두께 snow_t: 0.24~0.36m, 처마·용마루·앞뒤 끝 모두 둥글게!)
	var keep: Transform3D = k.xf
	var span_w: float = w if axis == "z" else d
	var span_l: float = d if axis == "z" else w
	if axis == "x":
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx, y0, cz))
	else:
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(cx, y0, cz))

	var hw: float = span_w * 0.5
	var hl: float = span_l * 0.5
	var ohw: float = hw + eave + 0.06
	var eave_drop: float = (eave + 0.06) * (rise / maxf(hw, 0.1))
	var full_rise: float = rise + eave_drop
	var slope_len: float = sqrt(ohw * ohw + full_rise * full_rise)
	var ang: float = atan2(full_rise, ohw)
	# 경사면 수직 법선(바깥 위쪽)
	var ny: float = cos(ang)
	var nx: float = sin(ang)
	var roof_top_y: float = 0.20  # B.gable_roof의 지붕판 두께 보정
	var half_l: float = hl + eave + 0.05

	k.paint(S_SNOW, 0.95, 0.0, 0.03)
	if k.lod == 2:
		# LOD 2: 단순화된 두꺼운 눈 2판
		var mid_y: float = (rise - eave_drop) * 0.5 + roof_top_y + snow_t * 0.45
		for sx: float in [-1.0, 1.0]:
			var rk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * ohw * 0.5, mid_y, 0.0))
			k.box(Vector3(slope_len + 0.14, snow_t, half_l * 2.0), Vector3.ZERO, 0.0)
			k.xf = rk
	else:
		# LOD 0/1: 양쪽 처마 둥근 말림 + 둥근 용마루 등선을 가진 볼록 단면을 앞뒤 둥글게 테이퍼링해 extrude!
		# 좌/우 각각 볼록한 반쪽 눈 덮개로 만들면 loft/cap의 모든 삼각형이 100% 볼록·외향 법선 보장!
		var eave_steps: int = 4 if k.lod == 0 else 2
		var ridge_steps: int = 3 if k.lod == 0 else 1
		var r_eave: float = snow_t * 0.50
		var y_base_eave: float = -eave_drop + roof_top_y * 0.72
		var y_base_ridge: float = rise + roof_top_y * 0.92

		for sx: float in [-1.0, 1.0]:
			# 단면(로컬 y는 지붕 중심 높이 기준이 아닌, 둥근 단면 생성 후 Z 양끝을 살짝 둥글게 오므림)
			var prof: Array = []
			var p_in_r := Vector2(0.0, y_base_ridge)
			var p_in_e := Vector2(sx * ohw, y_base_eave)
			var p_out_e := Vector2(sx * (ohw + nx * snow_t), y_base_eave + ny * snow_t)
			var p_out_r := Vector2(0.0, y_base_ridge + snow_t / maxf(ny, 0.35))
			# 안쪽 용마루 바닥 -> 안쪽 처마 바닥
			prof.append(p_in_r)
			prof.append(p_in_e)
			# 처마 바깥쪽 둥근 반원 커브 (부드럽게 부풀어 오른 눈 처마)
			var ec: Vector2 = (p_in_e + p_out_e) * 0.5
			var n_along := Vector2(sx * cos(ang), -sin(ang))  # 처마 바깥 방향
			var n_perp := Vector2(sx * nx, ny)                # 지붕 바깥 수직 방향
			for si: int in range(1, eave_steps):
				var a: float = -PI * 0.5 + PI * float(si) / float(eave_steps)
				prof.append(ec + n_along * (cos(a) * r_eave * 1.15) + n_perp * (sin(a) * r_eave))
			prof.append(p_out_e)
			# 용마루 위쪽 둥근 마루 곡선
			for ri: int in range(1, ridge_steps):
				var t: float = float(ri) / float(ridge_steps)
				var q: Vector2 = p_out_e.lerp(p_out_r, 0.88 + 0.12 * t)
				q.y += sin(t * PI) * 0.04
				prof.append(q)
			prof.append(p_out_r)
			if sx < 0.0:
				prof.reverse()
			# Z축 앞뒤 가장자리도 둥글게 말아 넣은 ends 스테이션 (중심 y 기준 오프셋 보정)
			var ym: float = (y_base_eave + y_base_ridge) * 0.5
			var ends: Array = []
			if k.lod == 0:
				var end_t: float = minf(snow_t * 0.55, 0.18)
				ends = [
					[-half_l - end_t, 0.985, 0.94, ym * 0.06],
					[-half_l - end_t * 0.35, 0.996, 0.985, ym * 0.015],
					[-half_l + 0.05, 1.0, 1.0, 0.0],
					[half_l - 0.05, 1.0, 1.0, 0.0],
					[half_l + end_t * 0.35, 0.996, 0.985, ym * 0.015],
					[half_l + end_t, 0.985, 0.94, ym * 0.06]
				]
			else:
				ends = [[-half_l, 1.0, 1.0, 0.0], [half_l, 1.0, 1.0, 0.0]]
			k.extrude(prof, -half_l, half_l, 1.15, ends)

		# 용마루 이음매를 매끈하게 덮는 둥근 눈 등선
		k.cyl(snow_t * 0.48, half_l * 2.02, Vector3(0.0, y_base_ridge + snow_t * 0.62, 0.0), "z", 10 if k.lod == 0 else 6, 0.08 if k.lod == 0 else 0.0)

	# 3) 눈막이 레일 (선택, 경사면 하단 84% 처마 부근에 이중 금속 눈막이 울타리 — 도머 창 아래 깔끔하게 배치)
	if snow_guards and k.lod < 2:
		var t_pos: float = 0.84  # 용마루(0) -> 처마(1) 기준 처마 위쪽
		var gx_abs: float = ohw * t_pos
		var gy: float = rise - full_rise * t_pos + roof_top_y + snow_t * 0.85
		var gl: float = half_l * 1.84
		for sx: float in [-1.0, 1.0]:
			var gk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * gx_abs, gy, 0.0))
			k.iron()
			# 이중 수평 눈막이 봉
			k.box(Vector3(0.055, 0.055, gl), Vector3(0.0, 0.14, 0.0), 0.0)
			k.box(Vector3(0.055, 0.055, gl), Vector3(0.0, 0.30, 0.0), 0.0)
			if k.lod == 0:
				var nb: int = clampi(int(gl / 1.35) + 1, 3, 10)
				for bi: int in range(nb):
					var bz: float = -gl * 0.46 + float(bi) * (gl * 0.92 / float(nb - 1))
					k.box(Vector3(0.06, 0.36, 0.06), Vector3(0.0, 0.15, bz), 0.0)
				# 눈막이 뒤쪽에 수북이 걸린 눈 둔덕
				k.paint(S_SNOW, 0.95, 0.0, 0.02)
				k.cyl(0.14, gl * 0.96, Vector3(-sx * 0.15, 0.10, 0.0), "z", 6)
			k.xf = gk
	k.xf = keep


# 지붕 위 눈 모자가 얹힌 석조/벽돌 굴뚝
static func _snow_chimney(k: MeshKit, pos: Vector3, w: float, d: float, h: float, col: Color = S_STONE_DARK) -> void:
	k.paint(col, 0.86, 0.0, 0.42)
	k.box(Vector3(w, h, d), pos + Vector3(0.0, h * 0.5, 0.0), 0.02 if k.lod == 0 else 0.0)
	if k.lod >= 2:
		return
	# 상단 석재 돌림 띠 + 지붕 맞닿은 눈 칼라 + 위쪽 둥근 눈 모자 + 어두운 연통 구멍
	k.paint(S_STONE, 0.82, 0.0, 0.32)
	k.box(Vector3(w + 0.18, 0.16, d + 0.18), pos + Vector3(0.0, h + 0.08, 0.0), 0.02 if k.lod == 0 else 0.0)
	_snow_cap_box(k, pos + Vector3(0.0, h + 0.16, 0.0), w + 0.16, d + 0.16, 0.20)
	if k.lod == 0:
		k.iron()
		k.cyl(minf(w, d) * 0.24, 0.36, pos + Vector3(0.0, h + 0.34, 0.0), "y", 8)
		k.cone(minf(w, d) * 0.36, 0.05, 0.16, pos + Vector3(0.0, h + 0.58, 0.0), "y", 8)


# 지붕 딸린 장작더미 (나무 선반 + 가지런히 쌓은 통나무 장작 + 위쪽 눈 덮개)
static func _firewood_stack(k: MeshKit, pos: Vector3, rot_y: float, w: float = 2.4, h: float = 1.45, d: float = 0.92) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 나무 선반 기둥 & 비스듬한 작은 지붕 + 눈 덮개
	k.wood(S_WOOD_DARK)
	k.box(Vector3(w, 0.10, d), Vector3(0.0, 0.08, 0.0), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.10, h, 0.10), Vector3(sx * (w * 0.5 - 0.06), h * 0.5, d * 0.5 - 0.06), 0.0)
		k.box(Vector3(0.10, h - 0.16, 0.10), Vector3(sx * (w * 0.5 - 0.06), (h - 0.16) * 0.5, -d * 0.5 + 0.06), 0.0)
	var rk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0.0, h - 0.04, 0.0))
	k.paint(S_ROOF, 0.78, 0.04, 0.28)
	k.box(Vector3(w + 0.24, 0.09, d + 0.28), Vector3.ZERO, 0.0)
	_snow_cap_box(k, Vector3(0.0, 0.04, 0.0), w + 0.26, d + 0.28, 0.22)
	k.xf = rk
	# 쌓인 통나무 장작
	if k.lod == 1:
		k.wood(S_WOOD_WARM)
		k.box(Vector3(w - 0.20, h * 0.70, d - 0.10), Vector3(0.0, 0.12 + h * 0.35, 0.0), 0.0)
	else:
		var cols: int = maxi(4, int((w - 0.24) / 0.22))
		var rows: int = maxi(3, int((h - 0.36) / 0.20))
		var dx: float = (w - 0.28) / float(cols)
		for r: int in range(rows):
			var row_n: int = cols - (r % 2)
			for c: int in range(row_n):
				var lx: float = -(float(row_n - 1) * 0.5) * dx + float(c) * dx
				var ly: float = 0.22 + float(r) * 0.19
				k.wood(Color("#8c653e") if (r + c) % 2 == 0 else Color("#6e4b2b"))
				k.cyl(0.095, d - 0.06, Vector3(lx, ly, 0.0), "z", 6)
	k.xf = keep


# 눈 쌓인 지붕창(도머) — 가파른 지붕에 자연스럽게 끼워 넣는 도머 + 둥근 눈 덮개
static func _snow_dormer(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, depth: float, wall_col: Color, roof_col: Color, is_lit: bool) -> void:
	if k.lod >= 1:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(wall_col, 0.78, 0.0, 0.20)
	k.box(Vector3(w, h, depth), Vector3(0.0, 0.0, depth * 0.32), 0.0)
	_recessed_win(k, Vector3(0.0, -0.02, -depth * 0.18), 0.0, w * 0.62, h * 0.58, S_CREAM, is_lit, {"depth": 0.14, "lintel": false})
	_steep_snow_gable(k, 0.0, depth * 0.32, w, depth, h * 0.48, h * 0.55, roof_col, wall_col, S_CREAM, "z", 0.20, 0.22, false)
	k.xf = keep


# 눈 쌓인 둥근 눈더미(마당·벽 밑) + 소나무
static func _snow_pine(k: MeshKit, pos: Vector3, h: float = 4.6, r: float = 1.45) -> void:
	if k.lod >= 2:
		return
	k.wood(S_WOOD_DARK)
	k.cyl(r * 0.11, h * 0.32, pos + Vector3(0.0, h * 0.16, 0.0), "y", 6)
	var tiers: int = 4 if k.lod == 0 else 2
	for i: int in range(tiers):
		var t: float = float(i) / float(tiers)
		var ty: float = pos.y + h * (0.28 + t * 0.54)
		var tr: float = r * (1.0 - t * 0.58)
		var th: float = h * 0.32
		k.paint(S_GREEN, 0.90, 0.0, 0.12)
		k.cone(tr, 0.08, th, Vector3(pos.x, ty + th * 0.42, pos.z), "y", 8 if k.lod == 0 else 5)
		# 가지 위에 소복이 얹힌 흰 눈 층
		k.paint(S_SNOW, 0.95, 0.0, 0.02)
		k.cone(tr * 0.92, 0.06, th * 0.55, Vector3(pos.x, ty + th * 0.58, pos.z), "y", 8 if k.lod == 0 else 5)


# ==============================================================================
# B9-6. snow_house_a
# 눈 덮인 땅 주택 A: 붉은 목조 판벽, 가파른 지붕, 두께 0.32m 둥근 눈 덮개, 장작더미, 굴뚝
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~10.8m
# ==============================================================================
static func _snow_house_a(k: MeshKit) -> void:
	var base_y: float = 0.18
	var plinth_h: float = 0.72
	var y1: float = base_y + plinth_h  # 0.90
	var wall_h: float = 4.45
	var eave_y: float = y1 + wall_h    # 5.35
	var rise: float = 4.45             # 약 49도 급경사!
	var hw: float = 7.8
	var hd: float = 9.0
	var cz: float = 0.90

	# 1) 눈 덮인 마당 + 제설한 돌 진입로
	k.paint(S_GROUND, 0.95, 0.0, 0.04)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(S_STONE, 0.86, 0.0, 0.32)
		k.box(Vector3(2.4, 0.06, 3.8), Vector3(0.0, base_y + 0.03, -5.2), 0.0)

	# 2) 석재 기단 + 붉은 목조 본체
	k.paint(S_STONE, 0.88, 0.0, 0.38)
	k.box(Vector3(hw + 0.36, plinth_h, hd + 0.36), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.02 if k.lod == 0 else 0.0)
	k.paint(S_RED, 0.78, 0.0, 0.20)
	k.box(Vector3(hw, wall_h, hd), Vector3(0.0, y1 + wall_h * 0.5, cz), 0.0)
	# 모서리 크림색 목재 기둥 & 세로 판벽 띠
	if k.lod < 2:
		k.paint(S_CREAM, 0.70, 0.0, 0.14)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.28, wall_h + 0.08, 0.28), Vector3(sx * (hw * 0.5), y1 + wall_h * 0.5, cz + sz * (hd * 0.5)), 0.0)
		k.box(Vector3(hw + 0.18, 0.18, hd + 0.18), Vector3(0.0, y1 + 2.40, cz), 0.0)
	if k.lod == 0:
		# 세로 나무 널판 리브 (앞·뒤·좌·우)
		k.paint(S_RED.darkened(0.14), 0.82, 0.0, 0.22)
		var nx: int = 11
		for i: int in range(1, nx):
			var lx: float = -hw * 0.5 + float(i) * (hw / float(nx))
			k.box(Vector3(0.045, wall_h - 0.12, 0.04), Vector3(lx, y1 + wall_h * 0.5, cz - hd * 0.5 - 0.01), 0.0)
			k.box(Vector3(0.045, wall_h - 0.12, 0.04), Vector3(lx, y1 + wall_h * 0.5, cz + hd * 0.5 + 0.01), 0.0)
		var nz: int = 12
		for j: int in range(1, nz):
			var lz: float = cz - hd * 0.5 + float(j) * (hd / float(nz))
			k.box(Vector3(0.04, wall_h - 0.12, 0.045), Vector3(-hw * 0.5 - 0.01, y1 + wall_h * 0.5, lz), 0.0)
			k.box(Vector3(0.04, wall_h - 0.12, 0.045), Vector3(hw * 0.5 + 0.01, y1 + wall_h * 0.5, lz), 0.0)

	# 3) 가파른 맞배지붕 + 두께 0.34m 둥근 눈 덮개 + 눈막이 + 벽돌/석조 굴뚝 + 측면 지붕창(도머, 지붕 밖으로 또렷하게 돌출)
	_steep_snow_gable(k, 0.0, cz, hw, hd, eave_y, rise, S_ROOF, S_RED, S_CREAM, "z", 0.58, 0.34, true)
	_snow_chimney(k, Vector3(1.55, eave_y + rise * 0.55, cz + 1.85), 0.92, 0.92, 2.75, S_STONE_DARK)
	_snow_dormer(k, Vector3(-3.05, eave_y + 1.72, cz - 0.65), PI * 0.5, 1.65, 1.48, 2.6, S_RED, S_ROOF, true)
	_snow_dormer(k, Vector3(3.05, eave_y + 1.72, cz - 1.25), -PI * 0.5, 1.65, 1.48, 2.6, S_RED, S_ROOF, false)

	# 4) 전면 방풍 현관 포치 (박공 지붕 + 둥근 눈 덮개 + 돌 계단)
	var fz: float = cz - hd * 0.5  # -3.60
	k.paint(S_STONE, 0.88, 0.0, 0.36)
	k.box(Vector3(3.2, plinth_h, 2.1), Vector3(0.0, base_y + plinth_h * 0.5, fz - 1.05), 0.0)
	if k.lod < 2:
		# 현관 기둥 + 난간 + 눈 덮인 포치 박공 지붕
		k.paint(S_CREAM, 0.70, 0.0, 0.14)
		for sx: float in [-1.35, 1.35]:
			k.box(Vector3(0.18, 2.55, 0.18), Vector3(sx, y1 + 1.275, fz - 1.92), 0.0)
		_steep_snow_gable(k, 0.0, fz - 1.05, 3.1, 2.1, y1 + 2.55, 1.22, S_ROOF, S_CREAM, S_CREAM, "z", 0.28, 0.26, false)
		if k.lod == 0:
			# 돌 계단 3단 + 현관 목재 난간
			k.paint(S_STONE, 0.86, 0.0, 0.34)
			for st: int in range(3):
				k.box(Vector3(1.85, 0.24, 0.36), Vector3(0.0, base_y + 0.12 + float(st) * 0.24, fz - 2.12 - float(2 - st) * 0.32), 0.0)
			k.paint(S_CREAM, 0.70, 0.0, 0.14)
			for sx: float in [-1.35, 1.35]:
				k.box(Vector3(0.08, 0.08, 1.90), Vector3(sx, y1 + 0.92, fz - 0.98), 0.0)
				for bi: int in range(4):
					k.box(Vector3(0.045, 0.88, 0.045), Vector3(sx, y1 + 0.46, fz - 0.35 - float(bi) * 0.48), 0.0)

	# LOD 2 마무리
	if k.lod == 2:
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(hw * 0.72, 1.2, hd + 0.08), Vector3(0.0, y1 + 1.65, cz), 0.0)
		k.box(Vector3(hw + 0.08, 1.2, hd * 0.65), Vector3(0.0, y1 + 1.65, cz), 0.0)
		return

	# 5) 네 면 오목 창과 덧문 + 출입문 + 다락 박공창
	_recessed_door(k, Vector3(0.0, y1, fz), 0.0, 1.18, 2.22, S_CREAM, S_GREEN, false, true)
	# 전면(-Z) 1층 좌우 창 + 2층 창 + 박공 다락창
	for sx: float in [-2.45, 2.45]:
		_recessed_win(k, Vector3(sx, y1 + 1.48, fz), 0.0, 0.96, 1.18, S_CREAM, sx < 0.0, {"depth": 0.20, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(sx * 0.88, y1 + 3.55, fz), 0.0, 0.88, 1.04, S_CREAM, true, {"depth": 0.20, "shutter_col": S_GREEN})
	_recessed_win(k, Vector3(0.0, eave_y + 1.48, fz), 0.0, 1.04, 1.12, S_CREAM, true, {"depth": 0.20, "arch": true, "lintel_col": S_CREAM})

	# 후면(+Z) 1층·2층·다락창
	var bz: float = cz + hd * 0.5
	for sx: float in [-2.25, 2.25]:
		_recessed_win(k, Vector3(sx, y1 + 1.48, bz), PI, 0.96, 1.18, S_CREAM, sx > 0.0, {"depth": 0.20, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(sx, y1 + 3.55, bz), PI, 0.88, 1.04, S_CREAM, sx < 0.0, {"depth": 0.20, "shutter_col": S_GREEN})
	_recessed_win(k, Vector3(0.0, eave_y + 1.48, bz), PI, 0.92, 1.00, S_CREAM, false, {"depth": 0.20})

	# 좌·우측면(±X) 1층·2층 창
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		for wz: float in [cz - 2.35, cz + 0.55, cz + 3.05]:
			_recessed_win(k, Vector3(side * (hw * 0.5), y1 + 1.48, wz), ry, 0.92, 1.14, S_CREAM, wz < cz + 1.0, {"depth": 0.20, "shutter_col": S_GREEN})
		for wz: float in [cz - 2.25, cz + 2.35]:
			_recessed_win(k, Vector3(side * (hw * 0.5), y1 + 3.28, wz), ry, 0.86, 0.96, S_CREAM, side < 0.0, {"depth": 0.20, "shutter_col": S_GREEN})

	# 6) 장작더미(좌측 처마 아래 + 우측 뒤) + 눈 쌓인 소나무 + 마당 눈더미
	_firewood_stack(k, Vector3(-hw * 0.5 - 0.72, base_y, cz + 0.65), PI * 0.5, 2.85, 1.55, 0.96)
	_firewood_stack(k, Vector3(hw * 0.5 + 0.72, base_y, cz + 2.35), -PI * 0.5, 2.15, 1.40, 0.88)
	_snow_pine(k, Vector3(-5.15, base_y, -4.65), 4.6, 1.42)
	_snow_pine(k, Vector3(5.25, base_y, -4.35), 3.7, 1.18)
	if k.lod == 0:
		# 벽 밑 둥근 눈더미
		k.paint(S_SNOW, 0.95, 0.0, 0.02)
		for dp: Vector3 in [
			Vector3(-4.6, base_y + 0.16, -2.5), Vector3(4.5, base_y + 0.18, -2.2),
			Vector3(-4.8, base_y + 0.16, 4.8), Vector3(4.8, base_y + 0.16, 5.2),
			Vector3(-2.6, base_y + 0.12, -5.8), Vector3(2.8, base_y + 0.14, -5.6)
		]:
			k.ball(0.88, dp, 8, Vector3(1.25, 0.48, 1.15))


# ==============================================================================
# B9-7. snow_house_b
# 눈 덮인 땅 주택 B: L자 교차 급경사 지붕, 두꺼운 둥근 눈 덮개, 장작 헛간, 굴뚝, 2층 목재 발코니
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~11.2m
# ==============================================================================
static func _snow_house_b(k: MeshKit) -> void:
	var base_y: float = 0.18
	var plinth_h: float = 0.68
	var y1: float = base_y + plinth_h  # 0.86
	var f1_h: float = 2.75
	var f2_h: float = 2.45
	var y2: float = y1 + f1_h          # 3.61
	var eave_y: float = y2 + f2_h      # 6.06
	var rise_m: float = 4.35

	# 1) 눈 덮인 마당 + 제설 진입로
	k.paint(S_GROUND, 0.95, 0.0, 0.04)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(S_STONE, 0.86, 0.0, 0.32)
		k.box(Vector3(2.4, 0.06, 4.2), Vector3(-2.0, base_y + 0.03, -4.8), 0.0)

	# 2) 석조 기단 + L자 2층 본체 (하부 황토 목재 판벽 + 상부 크림 회벽·어두운 목골조)
	# 주동(뒤쪽 가로형): cx=0.0, cz=2.1, w=10.6, d=6.4
	# 전방 날개(우측 앞 돌출형): cx=2.45, cz=-1.6, w=5.6, d=5.6
	k.paint(S_STONE, 0.88, 0.0, 0.38)
	k.box(Vector3(11.0, plinth_h, 6.8), Vector3(0.0, base_y + plinth_h * 0.5, 2.1), 0.0)
	k.box(Vector3(6.0, plinth_h, 5.8), Vector3(2.45, base_y + plinth_h * 0.5, -1.6), 0.0)

	# 1층 따뜻한 황토 판벽 + 2층 크림 회벽
	k.paint(S_OCHRE, 0.78, 0.0, 0.22)
	k.box(Vector3(10.6, f1_h, 6.4), Vector3(0.0, y1 + f1_h * 0.5, 2.1), 0.0)
	k.box(Vector3(5.6, f1_h, 5.6), Vector3(2.45, y1 + f1_h * 0.5, -1.6), 0.0)
	k.paint(S_CREAM, 0.80, 0.0, 0.18)
	k.box(Vector3(10.6, f2_h, 6.4), Vector3(0.0, y2 + f2_h * 0.5, 2.1), 0.0)
	k.box(Vector3(5.6, f2_h, 5.6), Vector3(2.45, y2 + f2_h * 0.5, -1.6), 0.0)
	# 목재 층간 띠 & 어두운 목조 골조 기둥
	if k.lod < 2:
		k.wood(S_WOOD_DARK)
		k.box(Vector3(10.86, 0.22, 6.66), Vector3(0.0, y2, 2.1), 0.0)
		k.box(Vector3(5.86, 0.22, 5.86), Vector3(2.45, y2, -1.6), 0.0)
		for sx: float in [-5.3, -1.75, 1.75, 5.3]:
			k.box(Vector3(0.24, f1_h + f2_h, 0.24), Vector3(sx, y1 + (f1_h + f2_h) * 0.5, 5.3), 0.0)
		for sx: float in [-5.3, 5.3]:
			k.box(Vector3(0.24, f1_h + f2_h, 0.24), Vector3(sx, y1 + (f1_h + f2_h) * 0.5, -1.1), 0.0)
		for sx: float in [-0.35, 5.25]:
			k.box(Vector3(0.24, f1_h + f2_h, 0.24), Vector3(sx, y1 + (f1_h + f2_h) * 0.5, -4.4), 0.0)

	# 3) 교차 급경사 맞배지붕 2개 + 두께 0.34m 둥근 눈 덮개 + 눈막이 + 벽돌 굴뚝
	_steep_snow_gable(k, 0.0, 2.1, 10.6, 6.4, eave_y, rise_m, S_ROOF_WARM, S_CREAM, S_WOOD_DARK, "x", 0.54, 0.34, true)
	_steep_snow_gable(k, 2.45, -1.6, 5.6, 5.6, eave_y, 3.65, S_ROOF_WARM, S_CREAM, S_WOOD_DARK, "z", 0.48, 0.32, false)
	_snow_chimney(k, Vector3(-2.35, eave_y + rise_m * 0.52, 1.45), 0.96, 0.96, 2.95, Color("#7d382b"))

	# LOD 2 마무리
	if k.lod == 2:
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(4.2, 1.1, 0.08), Vector3(2.45, y1 + 1.4, -4.45), 0.0)
		k.box(Vector3(4.2, 1.1, 0.08), Vector3(2.45, y2 + 1.2, -4.45), 0.0)
		k.box(Vector3(7.6, 1.1, 0.08), Vector3(0.0, y2 + 1.2, 5.35), 0.0)
		return

	# 4) L자 코너 안쪽 현관 방풍실 (x=-2.2, z=-1.1..-2.8) + 2층 지붕 밑 목재 발코니
	k.paint(S_STONE, 0.88, 0.0, 0.36)
	k.box(Vector3(3.4, plinth_h, 2.1), Vector3(-2.2, base_y + plinth_h * 0.5, -2.1), 0.0)
	k.wood(S_WOOD_DARK)
	for sx: float in [-3.7, -0.7]:
		k.box(Vector3(0.18, f1_h, 0.18), Vector3(sx, y1 + f1_h * 0.5, -2.98), 0.0)
	# 현관 위 지붕(2층 발코니 바닥 겸용) + 2층 목재 발코니 난간
	k.wood(S_WOOD_WARM)
	k.box(Vector3(3.6, 0.22, 2.2), Vector3(-2.2, y2 + 0.06, -2.15), 0.0)
	if k.lod == 0:
		k.paint(S_STONE, 0.86, 0.0, 0.34)
		for st: int in range(3):
			k.box(Vector3(1.8, 0.22, 0.34), Vector3(-2.2, base_y + 0.11 + float(st) * 0.22, -3.18 - float(2 - st) * 0.30), 0.0)
	# 2층 발코니 난간 (우측 앞 날개 벽에 빈틈없이 밀착) + 눈 덮인 난간 상단
	_shaded_balcony(k, Vector3(-2.36, y2, -1.10), 0.0, 4.02, 1.45, 2.25, S_WOOD_DARK, S_WOOD_WARM, false)
	if k.lod == 0:
		_snow_cap_box(k, Vector3(-2.36, y2 + 1.18, -2.50), 4.04, 0.24, 0.18)

	# 5) 네 면 오목 창과 짙은 적색/녹색 덧문 + 출입문
	_recessed_door(k, Vector3(-2.15, y1, -1.10), 0.0, 1.18, 2.20, S_WOOD_DARK, S_RED, false, true)
	# 앞 날개 전면(-Z, z=-4.40) 1층·2층·다락창
	for sx: float in [1.15, 3.75]:
		_recessed_win(k, Vector3(sx, y1 + 1.42, -4.40), 0.0, 0.94, 1.16, S_WOOD_DARK, sx > 2.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(sx, y2 + 1.24, -4.40), 0.0, 0.92, 1.06, S_WOOD_DARK, true, {"depth": 0.20, "shutter_col": S_RED})
	_recessed_win(k, Vector3(2.45, eave_y + 1.25, -4.40), 0.0, 0.94, 1.02, S_WOOD_DARK, true, {"depth": 0.20, "arch": true, "lintel_col": S_WOOD_DARK})
	# 주동 앞쪽 좌측(-Z, z=-1.10) 2층 창 + 1층 왼쪽 창
	_recessed_win(k, Vector3(-4.15, y1 + 1.42, -1.10), 0.0, 0.88, 1.12, S_WOOD_DARK, true, {"depth": 0.20, "shutter_col": S_RED})
	_recessed_win(k, Vector3(-2.55, y2 + 1.24, -1.10), 0.0, 1.12, 1.14, S_WOOD_DARK, true, {"depth": 0.20})
	# 앞 날개 좌측면(-X, x=-0.35) 창
	_recessed_win(k, Vector3(-0.35, y1 + 1.42, -2.75), PI * 0.5, 0.90, 1.10, S_WOOD_DARK, false, {"depth": 0.20})
	_recessed_win(k, Vector3(-0.35, y2 + 1.24, -2.75), PI * 0.5, 0.90, 1.04, S_WOOD_DARK, true, {"depth": 0.20})

	# 좌측 외벽(-X, x=-5.30) + 다락 박공창
	for wz: float in [0.55, 3.65]:
		_recessed_win(k, Vector3(-5.30, y1 + 1.42, wz), PI * 0.5, 0.94, 1.14, S_WOOD_DARK, wz < 2.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(-5.30, y2 + 1.24, wz), PI * 0.5, 0.92, 1.06, S_WOOD_DARK, true, {"depth": 0.20, "shutter_col": S_RED})
	_recessed_win(k, Vector3(-5.30, eave_y + 1.42, 2.10), PI * 0.5, 0.96, 1.02, S_WOOD_DARK, false, {"depth": 0.20})

	# 우측 외벽(+X, x=5.25~5.30) + 다락 박공창
	for wz: float in [-2.45, 0.55, 3.65]:
		var wx_r: float = 5.25 if wz < -1.1 else 5.30
		_recessed_win(k, Vector3(wx_r, y1 + 1.42, wz), -PI * 0.5, 0.92, 1.14, S_WOOD_DARK, wz > -1.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(wx_r, y2 + 1.24, wz), -PI * 0.5, 0.90, 1.04, S_WOOD_DARK, wz < 2.0, {"depth": 0.20, "shutter_col": S_RED})
	_recessed_win(k, Vector3(5.30, eave_y + 1.42, 2.10), -PI * 0.5, 0.96, 1.02, S_WOOD_DARK, true, {"depth": 0.20})

	# 후면(+Z, z=5.30) 1층·2층 창 3열
	for wx: float in [-3.4, 0.0, 3.4]:
		_recessed_win(k, Vector3(wx, y1 + 1.42, 5.30), PI, 0.96, 1.14, S_WOOD_DARK, wx != 0.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(wx, y2 + 1.24, 5.30), PI, 0.94, 1.06, S_WOOD_DARK, wx == 0.0, {"depth": 0.20, "shutter_col": S_RED})

	# 6) 장작 헛간/장작더미 (앞마당 좌측 + 집 뒤쪽) + 눈 쌓인 소나무 + 목재 울타리
	_firewood_stack(k, Vector3(-5.15, base_y, -3.55), 0.0, 2.75, 1.55, 1.02)
	_firewood_stack(k, Vector3(-6.10, base_y, 2.15), PI * 0.5, 2.55, 1.45, 0.92)
	_snow_pine(k, Vector3(-5.45, base_y, -5.55), 4.4, 1.35)
	_snow_pine(k, Vector3(5.65, base_y, -5.45), 3.9, 1.22)
	if k.lod == 0:
		k.paint(S_SNOW, 0.95, 0.0, 0.02)
		for dp: Vector3 in [Vector3(-0.2, base_y + 0.14, -5.7), Vector3(5.8, base_y + 0.16, 4.8), Vector3(-5.6, base_y + 0.16, 5.4)]:
			k.ball(0.92, dp, 8, Vector3(1.25, 0.45, 1.15))


# ==============================================================================
# B9-8. snow_shop_a
# 눈 덮인 땅 상가: 청회색 목조 2층 상점, 눈 얹힌 진열창 차양, 도형 나무 간판, 가파른 눈 지붕·눈막이
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~11.6m
# ==============================================================================
static func _snow_shop_a(k: MeshKit) -> void:
	var base_y: float = 0.18
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.52
	var f1_h: float = 3.55
	var f2_h: float = 2.90
	var y2: float = y1 + f1_h          # 4.07
	var eave_y: float = y2 + f2_h      # 6.97
	var bw: float = 10.6
	var bd: float = 8.4
	var cz: float = 1.15
	var fz: float = cz - bd * 0.5      # -3.05
	var bz: float = cz + bd * 0.5      # +5.35

	# 1) 눈 덮인 대지 + 전면 제설 석재 보도
	k.paint(S_GROUND, 0.95, 0.0, 0.04)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(S_STONE, 0.86, 0.0, 0.32)
		k.box(Vector3(12.2, 0.06, 3.6), Vector3(0.0, base_y + 0.03, -4.95), 0.0)

	# 2) 석재 기단 + 1층 석조·목조 상점층 + 2층 청회색 목조 판벽층(살짝 캔틸레버 돌출)
	k.paint(S_STONE_DARK, 0.88, 0.0, 0.38)
	k.box(Vector3(bw + 0.36, plinth_h, bd + 0.36), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.0)
	k.paint(S_STONE, 0.86, 0.0, 0.32)
	k.box(Vector3(bw, f1_h, bd), Vector3(0.0, y1 + f1_h * 0.5, cz), 0.0)
	k.paint(S_BLUE, 0.76, 0.0, 0.20)
	k.box(Vector3(bw + 0.36, f2_h, bd + 0.42), Vector3(0.0, y2 + f2_h * 0.5, cz), 0.0)
	if k.lod < 2:
		k.paint(S_CREAM, 0.70, 0.0, 0.14)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.28, f2_h + 0.06, 0.28), Vector3(sx * (bw * 0.5 + 0.18), y2 + f2_h * 0.5, cz + sz * (bd * 0.5 + 0.21)), 0.0)
		k.wood(S_WOOD_DARK)
		k.box(Vector3(bw + 0.56, 0.24, bd + 0.62), Vector3(0.0, y2, cz), 0.0)

	# 3) 가파른 가로 박공지붕(용마루 X축, 앞으로 큰 경사면 + 눈막이 레일!) + 전면 도머 2기(눈 밖으로 또렷하게 돌출) + 굴뚝
	_steep_snow_gable(k, 0.0, cz, bw + 0.36, bd + 0.42, eave_y, 4.35, S_ROOF, S_BLUE, S_CREAM, "x", 0.56, 0.34, true)
	_snow_dormer(k, Vector3(-2.65, eave_y + 1.68, cz - 3.10), 0.0, 1.85, 1.55, 2.9, S_BLUE, S_ROOF, true)
	_snow_dormer(k, Vector3(2.65, eave_y + 1.68, cz - 3.10), 0.0, 1.85, 1.55, 2.9, S_BLUE, S_ROOF, true)
	_snow_chimney(k, Vector3(3.45, eave_y + 2.35, cz + 1.25), 0.95, 0.95, 2.95, Color("#7d382b"))

	# 4) 1층 전면 넓은 눈 덮인 목재 차양 캐노피 (z = -3.05 .. -4.95)
	if k.lod < 2:
		var ck: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, y1 + 3.10, fz - 1.02))
		k.paint(S_ROOF, 0.78, 0.04, 0.28)
		k.box(Vector3(bw + 0.24, 0.14, 2.15), Vector3.ZERO, 0.0)
		_snow_cap_box(k, Vector3(0.0, 0.06, 0.0), bw + 0.28, 2.18, 0.28)
		k.xf = ck
		# 차양 지지 목재 기둥 4본
		k.wood(S_WOOD_DARK)
		for px: float in [-4.95, -1.65, 1.65, 4.95]:
			k.box(Vector3(0.18, 2.88, 0.18), Vector3(px, y1 + 1.44, fz - 1.92), 0.0)
			if k.lod == 0:
				k.paint(S_STONE_DARK, 0.86, 0.0, 0.34)
				k.box(Vector3(0.32, 0.42, 0.32), Vector3(px, y1 + 0.21, fz - 1.92), 0.02)

	# LOD 2 마무리
	if k.lod == 2:
		B.set_glass(k, true, 0, 0.32)
		k.box(Vector3(bw * 0.82, 1.85, 0.08), Vector3(0.0, y1 + 1.45, fz - 0.06), 0.0)
		k.box(Vector3(bw * 0.78, 1.20, bd + 0.50), Vector3(0.0, y2 + 1.45, cz), 0.0)
		return

	# 5) 1층 전면 오목 진열창 2칸 + 중앙 상점 양개문 + 차양 전면 기하 도형 나무 간판(가려짐 없이 선명!)
	_recessed_door(k, Vector3(0.0, y1, fz), 0.0, 1.48, 2.42, S_WOOD_DARK, S_RED, false, true)
	_recessed_win(k, Vector3(-3.35, y1 + 1.65, fz), 0.0, 2.45, 1.75, S_WOOD_DARK, true, {"depth": 0.24, "lintel_col": S_WOOD_DARK})
	_recessed_win(k, Vector3(3.35, y1 + 1.65, fz), 0.0, 2.45, 1.75, S_WOOD_DARK, true, {"depth": 0.24, "lintel_col": S_WOOD_DARK})
	_regional_sign(k, Vector3(0.0, y1 + 2.72, fz - 2.08), 0.0, 3.85, 0.62, S_RED, Color("#f5d98a"), true)

	# 6) 2층 전면·좌·우·후면 오목 창 + 덧문 + 1층 측면·후면 마감
	var fz2: float = cz - (bd + 0.42) * 0.5
	var bz2: float = cz + (bd + 0.42) * 0.5
	for wx: float in [-3.65, -1.25, 1.25, 3.65]:
		_recessed_win(k, Vector3(wx, y2 + 1.48, fz2), 0.0, 0.96, 1.18, S_CREAM, wx < 2.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(wx, y2 + 1.48, bz2), PI, 0.96, 1.16, S_CREAM, wx > -2.0, {"depth": 0.20, "shutter_col": S_RED})
	# 후면 1층 뒷문 + 창 2개
	_recessed_door(k, Vector3(0.0, y1, bz), PI, 1.25, 2.25, S_WOOD_DARK, S_WOOD_WARM, false, true)
	for wx: float in [-3.4, 3.4]:
		_recessed_win(k, Vector3(wx, y1 + 1.80, bz), PI, 1.15, 1.25, S_WOOD_DARK, wx < 0.0, {"depth": 0.22})
	# 좌·우측면(±X) 1층·2층 창 + 박공창
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		for wz: float in [cz - 1.95, cz + 1.95]:
			_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.80, wz), ry, 1.12, 1.28, S_WOOD_DARK, true, {"depth": 0.22})
			_recessed_win(k, Vector3(side * (bw * 0.5 + 0.18), y2 + 1.48, wz), ry, 0.96, 1.16, S_CREAM, side < 0.0, {"depth": 0.20, "shutter_col": S_RED})
		_recessed_win(k, Vector3(side * (bw * 0.5 + 0.18), eave_y + 1.45, cz), ry, 1.04, 1.08, S_CREAM, side > 0.0, {"depth": 0.20})

	# 7) 측면 장작더미 + 나무 통/상자 + 눈 쌓인 볼라드등
	_firewood_stack(k, Vector3(-bw * 0.5 - 0.72, base_y, cz + 0.4), PI * 0.5, 2.8, 1.50, 0.92)
	if k.lod == 0:
		# 우측 처마 아래 나무 술통/물자 상자 3개 + 눈 모자
		for bi: int in range(3):
			var bz_p: float = cz - 1.5 + float(bi) * 1.15
			k.wood(S_WOOD_WARM)
			k.cyl(0.36, 0.92, Vector3(bw * 0.5 + 0.62, base_y + 0.46, bz_p), "y", 9)
			k.iron()
			k.cyl(0.375, 0.05, Vector3(bw * 0.5 + 0.62, base_y + 0.28, bz_p), "y", 9)
			k.cyl(0.375, 0.05, Vector3(bw * 0.5 + 0.62, base_y + 0.66, bz_p), "y", 9)
			k.paint(S_SNOW, 0.95, 0.0, 0.02)
			k.ball(0.36, Vector3(bw * 0.5 + 0.62, base_y + 0.96, bz_p), 7, Vector3(1.0, 0.42, 1.0))
		# 전면 보도 양끝 랜턴 기둥
		for lx: float in [-5.6, 5.6]:
			k.iron()
			k.cyl(0.08, 1.45, Vector3(lx, base_y + 0.725, -5.85), "y", 7)
			k.glow(Color("#ffe29e"), 0.75, true)
			k.box(Vector3(0.22, 0.30, 0.22), Vector3(lx, base_y + 1.58, -5.85), 0.02)
			k.iron()
			k.cone(0.22, 0.03, 0.14, Vector3(lx, base_y + 1.80, -5.85), "y", 6)


# ==============================================================================
# B9-9. snow_block_a
# 눈 덮인 땅 4층 연립주택: 4면 채색 목재 덧문(셔터), 급경사 눈 지붕 + 2단 눈막이, 도머 3기, 쌍둥이 굴뚝
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~17.6m
# ==============================================================================
static func _snow_block_a(k: MeshKit) -> void:
	var base_y: float = 0.18
	var plinth_h: float = 0.38
	var y1: float = base_y + plinth_h   # 0.56
	var f1_h: float = 3.25              # 1층 석조 기단층
	var f_h: float = 2.85               # 2~4층 (총 4층)
	var y2: float = y1 + f1_h           # 3.81
	var eave_y: float = y2 + f_h * 3.0  # 12.36
	var rise: float = 4.45
	var bw: float = 10.6
	var bd: float = 9.2
	var cz: float = 0.65
	var fz: float = cz - bd * 0.5       # -3.95
	var bz: float = cz + bd * 0.5       # +5.25

	# 1) 눈 덮인 대지 + 제설 진입 보도
	k.paint(S_GROUND, 0.95, 0.0, 0.04)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(S_STONE, 0.86, 0.0, 0.32)
		k.box(Vector3(12.2, 0.06, 2.8), Vector3(0.0, base_y + 0.03, -5.5), 0.0)

	# 2) 석재 기단 + 1층 석조 본체 + 2~4층 따뜻한 크림·황토 회벽 본체
	k.paint(S_STONE_DARK, 0.88, 0.0, 0.40)
	k.box(Vector3(bw + 0.44, plinth_h, bd + 0.44), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.0)
	k.paint(S_STONE, 0.86, 0.0, 0.34)
	k.box(Vector3(bw, f1_h, bd), Vector3(0.0, y1 + f1_h * 0.5, cz), 0.0)
	k.paint(S_CREAM, 0.82, 0.0, 0.18)
	k.box(Vector3(bw, f_h * 3.0, bd), Vector3(0.0, y2 + f_h * 1.5, cz), 0.0)
	if k.lod < 2:
		# 층간 목재/석재 돌림띠 + 네 모서리 짙은 목재/석재 코너 기둥
		k.paint(S_STONE_DARK, 0.84, 0.0, 0.30)
		k.box(Vector3(bw + 0.30, 0.24, bd + 0.30), Vector3(0.0, y2, cz), 0.0)
		k.wood(S_WOOD_DARK)
		for f: int in range(1, 3):
			k.box(Vector3(bw + 0.22, 0.16, bd + 0.22), Vector3(0.0, y2 + float(f) * f_h, cz), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.32, f_h * 3.0, 0.32), Vector3(sx * (bw * 0.5), y2 + f_h * 1.5, cz + sz * (bd * 0.5)), 0.0)

	# 3) 급경사 박공지붕(용마루 X축) + 0.34m 둥근 눈 덮개 + 2단 눈막이 레일(처마 하단 이중 배치) + 도머 5기 + 쌍둥이 굴뚝
	_steep_snow_gable(k, 0.0, cz, bw, bd, eave_y, rise, S_ROOF_WARM, S_CREAM, S_WOOD_DARK, "x", 0.58, 0.34, true)
	# 추가 하단 눈막이 열 (도머 아래 처마 가까이에 2단 눈막이를 배치해 도머 창을 가리지 않으면서 2중 안전 눈막이 강조!)
	if k.lod == 0:
		var eave_drop_b: float = 0.64 * (rise / (bd * 0.5))
		var full_r_b: float = rise + eave_drop_b
		var ang: float = atan2(full_r_b, bd * 0.5 + 0.64)
		var t2: float = 0.93
		var g_z: float = (bd * 0.5 + 0.64) * t2
		var g_y: float = eave_y + rise - full_r_b * t2 + 0.48
		for sz: float in [-1.0, 1.0]:
			var gk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -sz * ang), Vector3(0.0, g_y, cz + sz * g_z))
			k.iron()
			k.box(Vector3(bw + 0.6, 0.055, 0.055), Vector3(0.0, 0.14, 0.0), 0.0)
			k.box(Vector3(bw + 0.6, 0.055, 0.055), Vector3(0.0, 0.28, 0.0), 0.0)
			for bi: int in range(7):
				var bx: float = -bw * 0.46 + float(bi) * (bw * 0.92 / 6.0)
				k.box(Vector3(0.06, 0.34, 0.06), Vector3(bx, 0.14, 0.0), 0.0)
			k.paint(S_SNOW, 0.95, 0.0, 0.02)
			k.cyl(0.13, bw + 0.4, Vector3(0.0, 0.09, -sz * 0.14), "x", 6)
			k.xf = gk
	_snow_dormer(k, Vector3(-3.35, eave_y + 1.98, cz - 3.05), 0.0, 1.65, 1.48, 2.9, S_CREAM, S_ROOF_WARM, true)
	_snow_dormer(k, Vector3(0.0, eave_y + 1.98, cz - 3.05), 0.0, 1.65, 1.48, 2.9, S_CREAM, S_ROOF_WARM, false)
	_snow_dormer(k, Vector3(3.35, eave_y + 1.98, cz - 3.05), 0.0, 1.65, 1.48, 2.9, S_CREAM, S_ROOF_WARM, true)
	_snow_dormer(k, Vector3(-2.45, eave_y + 1.98, cz + 3.05), PI, 1.65, 1.48, 2.9, S_CREAM, S_ROOF_WARM, true)
	_snow_dormer(k, Vector3(2.45, eave_y + 1.98, cz + 3.05), PI, 1.65, 1.48, 2.9, S_CREAM, S_ROOF_WARM, false)
	_snow_chimney(k, Vector3(-3.25, eave_y + 2.65, cz + 0.65), 0.92, 0.92, 2.85, Color("#7d382b"))
	_snow_chimney(k, Vector3(3.25, eave_y + 2.65, cz - 0.55), 0.92, 0.92, 2.85, Color("#7d382b"))

	# LOD 2 초경량 실루엣 (<= 500 삼각형)
	if k.lod == 2:
		for f: int in range(3):
			var fy: float = y2 + float(f) * f_h + 1.42
			B.set_glass(k, f != 1, 0, 0.28)
			k.box(Vector3(bw * 0.80, 1.05, bd + 0.08), Vector3(0.0, fy, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.05, bd * 0.72), Vector3(0.0, fy, cz), 0.0)
		return

	# 4) 1층 전면 눈가림 방풍 현관 + 아치형 출입문 + 1층 4면 석조 오목 창
	k.wood(S_WOOD_DARK)
	for sx: float in [-1.25, 1.25]:
		k.box(Vector3(0.18, 2.65, 0.18), Vector3(sx, y1 + 1.325, fz - 1.35), 0.0)
	_steep_snow_gable(k, 0.0, fz - 0.75, 2.95, 1.55, y1 + 2.65, 0.98, S_ROOF_WARM, S_CREAM, S_WOOD_DARK, "z", 0.24, 0.24, false)
	_recessed_door(k, Vector3(0.0, y1, fz), 0.0, 1.45, 2.40, S_STONE_DARK, S_RED, true, true)
	for sx: float in [-3.45, 3.45]:
		_recessed_win(k, Vector3(sx, y1 + 1.72, fz), 0.0, 1.42, 1.45, S_STONE_DARK, sx < 0.0, {"depth": 0.24, "arch": true, "lintel_col": S_STONE_DARK})
	for wx: float in [-3.4, 0.0, 3.4]:
		_recessed_win(k, Vector3(wx, y1 + 1.72, bz), PI, 1.12, 1.32, S_STONE_DARK, wx != 0.0, {"depth": 0.22})
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		for wz: float in [cz - 2.35, cz + 0.35, cz + 2.85]:
			_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.72, wz), ry, 1.05, 1.28, S_STONE_DARK, wz < cz + 1.0, {"depth": 0.22})

	# 5) 2~4층: 네 면 전체 오목 창 + 채색 목재 덧문(초록/적갈색 셔터) + 중앙 목재 발코니
	var xs_f: Array = [-3.65, -1.25, 1.25, 3.65]
	var zs_s: Array = [cz - 2.75, cz, cz + 2.75]
	for f: int in range(3):
		var fy: float = y2 + float(f) * f_h
		var wy: float = fy + 1.44
		var sh_col: Color = S_GREEN if f != 1 else S_RED
		for bi: int in range(xs_f.size()):
			var lit_f: bool = B.hash_lit(731, f, bi, 0.52)
			var lit_b: bool = B.hash_lit(757, f, bi, 0.46)
			_recessed_win(k, Vector3(xs_f[bi], wy, fz), 0.0, 0.90, 1.18, S_WOOD_DARK, lit_f, {"depth": 0.22, "shutter_col": sh_col})
			_recessed_win(k, Vector3(xs_f[bi], wy, bz), PI, 0.90, 1.18, S_WOOD_DARK, lit_b, {"depth": 0.22, "shutter_col": sh_col})
		# 2·3층 전면 중앙 목재 발코니 + 눈 쌓인 난간
		if f == 0 or f == 1:
			_shaded_balcony(k, Vector3(0.0, fy + 0.06, fz), 0.0, 4.4, 1.18, 2.20, S_WOOD_DARK, S_WOOD_WARM, false)
			if k.lod == 0:
				_snow_cap_box(k, Vector3(0.0, fy + 1.22, fz - 1.13), 4.42, 0.22, 0.16)
		# 좌·우측면 덧문 창 3개씩
		for si: int in range(2):
			var side: float = -1.0 if si == 0 else 1.0
			var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
			for zi: int in range(zs_s.size()):
				var lit_s: bool = B.hash_lit(773 + si * 23, f, zi, 0.48)
				_recessed_win(k, Vector3(side * (bw * 0.5), wy, zs_s[zi]), ry, 0.88, 1.16, S_WOOD_DARK, lit_s, {"depth": 0.22, "shutter_col": sh_col})
	# 좌·우측 박공 다락창
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		_recessed_win(k, Vector3(side * (bw * 0.5), eave_y + 1.48, cz - 1.25), ry, 0.86, 1.02, S_WOOD_DARK, side < 0.0, {"depth": 0.20, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(side * (bw * 0.5), eave_y + 1.48, cz + 1.25), ry, 0.86, 1.02, S_WOOD_DARK, side > 0.0, {"depth": 0.20, "shutter_col": S_GREEN})

	# 6) 측면 장작더미 + 눈 쌓인 볼라드등 + 눈더미
	_firewood_stack(k, Vector3(-bw * 0.5 - 0.72, base_y, cz + 1.2), PI * 0.5, 2.8, 1.48, 0.90)
	if k.lod == 0:
		for lx: float in [-4.8, 4.8]:
			k.iron()
			k.cyl(0.08, 1.42, Vector3(lx, base_y + 0.71, -6.15), "y", 7)
			k.glow(Color("#ffe29e"), 0.74, true)
			k.box(Vector3(0.20, 0.28, 0.20), Vector3(lx, base_y + 1.54, -6.15), 0.02)
			k.iron()
			k.cone(0.20, 0.03, 0.14, Vector3(lx, base_y + 1.74, -6.15), "y", 6)
		k.paint(S_SNOW, 0.95, 0.0, 0.02)
		for dp: Vector3 in [Vector3(-5.8, base_y + 0.16, -3.4), Vector3(5.9, base_y + 0.16, -2.8), Vector3(5.9, base_y + 0.16, 4.4)]:
			k.ball(0.92, dp, 8, Vector3(1.2, 0.46, 1.15))


# ==============================================================================
# B9-10. snow_hall_a
# 눈 덮인 땅 회관: 석조·목조 골조 2층 회관 + 가파른 눈 지붕·눈막이 + 높은 나무 시계탑(4면 시계·개방 종루·눈 얹힌 뾰족 지붕)
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~17.4m
# ==============================================================================
static func _snow_hall_a(k: MeshKit) -> void:
	var base_y: float = 0.18
	var plinth_h: float = 0.64
	var y1: float = base_y + plinth_h   # 0.82
	var h_main: float = 5.35            # 2층 회관 본체
	var eave_y: float = y1 + h_main     # 6.17
	var rise: float = 4.35
	var bw: float = 11.4
	var bd: float = 8.2
	var cz: float = 1.45
	var fz: float = cz - bd * 0.5       # -2.65
	var bz: float = cz + bd * 0.5       # +5.55

	# 1) 눈 덮인 광장 + 제설 돌 계단·앞마당
	k.paint(S_GROUND, 0.95, 0.0, 0.04)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(S_STONE, 0.86, 0.0, 0.30)
		k.box(Vector3(9.4, 0.06, 4.2), Vector3(0.0, base_y + 0.03, -4.6), 0.0)

	# 2) 석조 기단 + 2층 회관 본체 (하부 석재·목조 판벽, 상부 크림 회벽 + 굵은 목조 골조)
	k.paint(S_STONE_DARK, 0.88, 0.0, 0.38)
	k.box(Vector3(bw + 0.50, plinth_h, bd + 0.50), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.0)
	k.paint(S_WOOD_WARM, 0.78, 0.0, 0.24)
	k.box(Vector3(bw, 2.70, bd), Vector3(0.0, y1 + 1.35, cz), 0.0)
	k.paint(S_CREAM, 0.82, 0.0, 0.18)
	k.box(Vector3(bw, h_main - 2.70, bd), Vector3(0.0, y1 + 2.70 + (h_main - 2.70) * 0.5, cz), 0.0)
	if k.lod < 2:
		k.wood(S_WOOD_DARK)
		k.box(Vector3(bw + 0.32, 0.24, bd + 0.32), Vector3(0.0, y1 + 2.70, cz), 0.0)
		for sx: float in [-bw * 0.5, -bw * 0.22, bw * 0.22, bw * 0.5]:
			k.box(Vector3(0.28, h_main, 0.28), Vector3(sx, y1 + h_main * 0.5, fz), 0.0)
			k.box(Vector3(0.28, h_main, 0.28), Vector3(sx, y1 + h_main * 0.5, bz), 0.0)

	# 3) 본동 가파른 지붕(용마루 X축) + 0.34m 둥근 눈 덮개 + 눈막이 + 굴뚝
	_steep_snow_gable(k, 0.0, cz, bw, bd, eave_y, rise, S_ROOF, S_CREAM, S_WOOD_DARK, "x", 0.58, 0.34, true)
	_snow_chimney(k, Vector3(4.15, eave_y + 2.25, cz + 1.35), 0.96, 0.96, 2.85, S_STONE_DARK)

	# 4) 나무 시계탑 (정면 중앙 약간 앞쪽 돌출, cx=0.0, cz=-1.95, 지면 기단~첨탑 17.2m!)
	var tx: float = 0.0
	var tz: float = -1.95
	var tw: float = 3.25
	# 시계탑 석조 기단(포치와 일체형) + 하부 목조 탑신(y1 ~ 11.4m)
	k.paint(S_STONE_DARK, 0.88, 0.0, 0.38)
	k.box(Vector3(tw + 0.65, plinth_h, tw + 0.65), Vector3(tx, base_y + plinth_h * 0.5, tz), 0.0)
	k.wood(S_WOOD_WARM)
	var shaft_top: float = 11.45
	k.box(Vector3(tw, shaft_top - y1, tw), Vector3(tx, (y1 + shaft_top) * 0.5, tz), 0.02 if k.lod == 0 else 0.0)
	# 시계탑 4모서리 굵은 목조 기둥 + 층간 나무 띠 + 시계실 처마
	if k.lod < 2:
		k.wood(S_WOOD_DARK)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.32, shaft_top - y1 + 0.1, 0.32), Vector3(tx + sx * (tw * 0.5), (y1 + shaft_top) * 0.5, tz + sz * (tw * 0.5)), 0.0)
		for band_y: float in [y1 + 2.85, y1 + 6.40, shaft_top - 0.10]:
			k.box(Vector3(tw + 0.36, 0.26, tw + 0.36), Vector3(tx, band_y, tz), 0.0)
		# 시계실 중간 처마 지붕 + 둥근 눈 테두리
		_snow_cap_box(k, Vector3(tx, shaft_top + 0.06, tz), tw + 0.58, tw + 0.58, 0.22)

	# 4면 원형 시계판 (y = 9.75m, 야간 은은하게 켜지는 원형 다이얼 + 시침·분침 + 12 눈금)
	var clock_y: float = 9.85
	var clock_r: float = 0.92
	var seg_c: int = 16 if k.lod == 0 else 8
	for ci: int in range(4):
		var ang: float = float(ci) * PI * 0.5
		var ck: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), Vector3(tx, clock_y, tz))
		var cfz: float = -tw * 0.5 - 0.04
		k.wood(S_WOOD_DARK)
		k.cyl(clock_r + 0.12, 0.14, Vector3(0.0, 0.0, cfz), "z", seg_c)
		k.glow(Color("#fff0cc"), 0.26, true)
		k.cyl(clock_r, 0.06, Vector3(0.0, 0.0, cfz - 0.06), "z", seg_c)
		if k.lod == 0:
			# 12시·3시·6시·9시 눈금 + 시침(10시 방향)·분침(2시 방향)
			k.iron()
			for hi: int in range(4):
				var ha: float = float(hi) * PI * 0.5
				k.box(Vector3(0.08, 0.20, 0.04), Vector3(sin(ha) * (clock_r - 0.16), cos(ha) * (clock_r - 0.16), cfz - 0.10), 0.0)
			# 중심 축 + 시침 + 분침
			k.cyl(0.07, 0.08, Vector3(0.0, 0.0, cfz - 0.11), "z", 6)
			var hk1: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.BACK, 0.65), Vector3(0.0, 0.0, cfz - 0.12))
			k.box(Vector3(0.09, clock_r * 0.56, 0.04), Vector3(0.0, clock_r * 0.24, 0.0), 0.0)
			k.xf = hk1 * Transform3D(Basis(Vector3.BACK, -1.05), Vector3(0.0, 0.0, cfz - 0.13))
			k.box(Vector3(0.065, clock_r * 0.78, 0.04), Vector3(0.0, clock_r * 0.34, 0.0), 0.0)
			k.xf = hk1
		k.xf = ck

	# 개방형 나무 종루(y = 11.55 ~ 13.55m): 목재 기둥 4본 + 난간 + 매달린 청동 종(lathe)
	var belfry_y0: float = shaft_top + 0.18
	var belfry_h: float = 2.05
	var belfry_w: float = 2.65
	var spire_y0: float = belfry_y0 + belfry_h  # 13.68
	k.wood(S_WOOD_DARK)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, belfry_h, 0.24), Vector3(tx + sx * (belfry_w * 0.5 - 0.12), belfry_y0 + belfry_h * 0.5, tz + sz * (belfry_w * 0.5 - 0.12)), 0.0)
	if k.lod < 2:
		# 종루 난간 + 상부 가로보 + 청동 종
		k.wood(S_WOOD_WARM)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(belfry_w, 0.55, 0.14), Vector3(tx, belfry_y0 + 0.28, tz + sz * (belfry_w * 0.5 - 0.08)), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, 0.55, belfry_w), Vector3(tx + sx * (belfry_w * 0.5 - 0.08), belfry_y0 + 0.28, tz), 0.0)
		k.wood(S_WOOD_DARK)
		k.box(Vector3(belfry_w + 0.26, 0.24, belfry_w + 0.26), Vector3(tx, spire_y0 - 0.10, tz), 0.0)
		# 내부 청동 종 (lathe)
		k.brass()
		k.lathe([[0.0, 0.46], [0.16, 0.34], [0.54, 0.26], [0.76, 0.18], [0.84, 0.08]], Vector3(tx, belfry_y0 + 0.65, tz), "y", 10 if k.lod == 0 else 6, 0.8)
		if k.lod == 0:
			k.glow(Color("#ffe2a0"), 0.55, true)
			k.ball(0.16, Vector3(tx, belfry_y0 + 1.68, tz), 7)

	# 시계탑 뾰족 목재 사각 첨탑 지붕 + 두께 0.28m 둥근 눈 덮개 + 철제 풍향계
	var spire_h: float = 3.15
	var spire_base: float = belfry_w + 0.85
	k.paint(S_ROOF, 0.72, 0.05, 0.28)
	var sr0: Array = [
		Vector3(tx - spire_base * 0.5, spire_y0 - 0.08, tz - spire_base * 0.5),
		Vector3(tx + spire_base * 0.5, spire_y0 - 0.08, tz - spire_base * 0.5),
		Vector3(tx + spire_base * 0.5, spire_y0 - 0.08, tz + spire_base * 0.5),
		Vector3(tx - spire_base * 0.5, spire_y0 - 0.08, tz + spire_base * 0.5)
	]
	var sr1: Array = [
		Vector3(tx - 0.14, spire_y0 + spire_h, tz - 0.14),
		Vector3(tx + 0.14, spire_y0 + spire_h, tz - 0.14),
		Vector3(tx + 0.14, spire_y0 + spire_h, tz + 0.14),
		Vector3(tx - 0.14, spire_y0 + spire_h, tz + 0.14)
	]
	k.loft([sr0, sr1], true, true, true, 0.35)
	# 첨탑 지붕 위 둥근 흰 눈 모자 (다단 loft로 처마·꼭대기 가장자리를 둥글게!)
	k.paint(S_SNOW, 0.95, 0.0, 0.02)
	var sn_b: float = spire_base + 0.14
	var sn0: Array = [
		Vector3(tx - sn_b * 0.5, spire_y0 + 0.08, tz - sn_b * 0.5),
		Vector3(tx + sn_b * 0.5, spire_y0 + 0.08, tz - sn_b * 0.5),
		Vector3(tx + sn_b * 0.5, spire_y0 + 0.08, tz + sn_b * 0.5),
		Vector3(tx - sn_b * 0.5, spire_y0 + 0.08, tz + sn_b * 0.5)
	]
	var sn1: Array = [
		Vector3(tx - (sn_b + 0.14) * 0.5, spire_y0 + 0.24, tz - (sn_b + 0.14) * 0.5),
		Vector3(tx + (sn_b + 0.14) * 0.5, spire_y0 + 0.24, tz - (sn_b + 0.14) * 0.5),
		Vector3(tx + (sn_b + 0.14) * 0.5, spire_y0 + 0.24, tz + (sn_b + 0.14) * 0.5),
		Vector3(tx - (sn_b + 0.14) * 0.5, spire_y0 + 0.24, tz + (sn_b + 0.14) * 0.5)
	]
	var sn2: Array = [
		Vector3(tx - sn_b * 0.44, spire_y0 + 0.42, tz - sn_b * 0.44),
		Vector3(tx + sn_b * 0.44, spire_y0 + 0.42, tz - sn_b * 0.44),
		Vector3(tx + sn_b * 0.44, spire_y0 + 0.42, tz + sn_b * 0.44),
		Vector3(tx - sn_b * 0.44, spire_y0 + 0.42, tz + sn_b * 0.44)
	]
	var sn3: Array = [
		Vector3(tx - 0.20, spire_y0 + spire_h + 0.24, tz - 0.20),
		Vector3(tx + 0.20, spire_y0 + spire_h + 0.24, tz - 0.20),
		Vector3(tx + 0.20, spire_y0 + spire_h + 0.24, tz + 0.20),
		Vector3(tx - 0.20, spire_y0 + spire_h + 0.24, tz + 0.20)
	]
	k.loft([sn0, sn1, sn2, sn3], true, true, true, 0.95)
	# 철제 첨탑 봉 + 기하 풍향계
	k.iron()
	k.cyl(0.05, 0.95, Vector3(tx, spire_y0 + spire_h + 0.65, tz), "y", 6)
	if k.lod == 0:
		k.brass()
		k.ball(0.14, Vector3(tx, spire_y0 + spire_h + 0.36, tz), 7)
		k.box(Vector3(0.86, 0.06, 0.04), Vector3(tx, spire_y0 + spire_h + 0.92, tz), 0.0)
		k.box(Vector3(0.24, 0.20, 0.03), Vector3(tx - 0.34, spire_y0 + spire_h + 0.92, tz), 0.0)

	# LOD 2 마무리
	if k.lod == 2:
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(bw * 0.78, 1.35, bd + 0.08), Vector3(0.0, y1 + 3.9, cz), 0.0)
		return

	# 5) 시계탑 전면 현관(눈 덮인 작은 포치 + 양개 회관문 + 돌 계단) + 네 면 창문 마감
	var tfz: float = tz - tw * 0.5  # -3.575
	_recessed_door(k, Vector3(tx, y1, tfz), 0.0, 1.62, 2.52, S_WOOD_DARK, S_RED, true, true)
	_steep_snow_gable(k, tx, tfz - 0.85, 3.2, 1.75, y1 + 2.75, 1.05, S_ROOF, S_CREAM, S_WOOD_DARK, "z", 0.24, 0.24, false)
	k.wood(S_WOOD_DARK)
	for sx: float in [-1.38, 1.38]:
		k.box(Vector3(0.18, 2.75, 0.18), Vector3(tx + sx, y1 + 1.375, tfz - 1.55), 0.0)
	if k.lod == 0:
		k.paint(S_STONE, 0.86, 0.0, 0.34)
		for st: int in range(3):
			k.box(Vector3(2.8 - float(st) * 0.18, 0.22, 0.38), Vector3(tx, base_y + 0.11 + float(st) * 0.22, tfz - 1.72 - float(2 - st) * 0.34), 0.0)
	# 시계탑 전면 중간 아치 창 + 도형 현판 (포치 지붕 꼭대기 위로 완전 분리!)
	_recessed_win(k, Vector3(tx, y1 + 5.68, tfz), 0.0, 1.00, 1.24, S_WOOD_DARK, true, {"depth": 0.20, "arch": true, "lintel_col": S_WOOD_DARK})
	_regional_sign(k, Vector3(tx, y1 + 4.42, tfz - 0.04), 0.0, 2.05, 0.44, S_BLUE, Color("#f5d98a"), true)

	# 회관 본체 전면 좌·우 창 + 후면·측면 창
	for sx: float in [-3.95, 3.95]:
		_recessed_win(k, Vector3(sx, y1 + 1.45, fz), 0.0, 1.18, 1.35, S_WOOD_DARK, true, {"depth": 0.22, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(sx, y1 + 4.02, fz), 0.0, 1.18, 1.42, S_WOOD_DARK, true, {"depth": 0.22, "shutter_col": S_GREEN, "arch": true, "lintel_col": S_WOOD_DARK})
	for wx: float in [-4.0, -1.35, 1.35, 4.0]:
		_recessed_win(k, Vector3(wx, y1 + 1.45, bz), PI, 1.12, 1.28, S_WOOD_DARK, wx != 1.35, {"depth": 0.22, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(wx, y1 + 4.02, bz), PI, 1.12, 1.35, S_WOOD_DARK, wx != -1.35, {"depth": 0.22, "shutter_col": S_GREEN})
	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		for wz: float in [cz - 1.95, cz + 1.95]:
			_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.45, wz), ry, 1.12, 1.28, S_WOOD_DARK, true, {"depth": 0.22, "shutter_col": S_GREEN})
			_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 4.02, wz), ry, 1.12, 1.35, S_WOOD_DARK, side < 0.0, {"depth": 0.22, "shutter_col": S_GREEN})
		_recessed_win(k, Vector3(side * (bw * 0.5), eave_y + 1.45, cz), ry, 1.10, 1.12, S_WOOD_DARK, true, {"depth": 0.20})

	# 6) 측면 장작더미 + 눈 쌓인 소나무 2그루 + 앞마당 랜턴
	_firewood_stack(k, Vector3(-bw * 0.5 - 0.68, base_y, cz + 1.25), PI * 0.5, 2.5, 1.42, 0.88)
	_snow_pine(k, Vector3(-5.25, base_y, -5.05), 4.8, 1.42)
	_snow_pine(k, Vector3(5.25, base_y, -5.05), 4.4, 1.32)
	if k.lod == 0:
		for lx: float in [-2.85, 2.85]:
			k.iron()
			k.cyl(0.08, 1.50, Vector3(lx, base_y + 0.75, -5.95), "y", 7)
			k.glow(Color("#ffe29e"), 0.76, true)
			k.box(Vector3(0.22, 0.30, 0.22), Vector3(lx, base_y + 1.62, -5.95), 0.02)
			k.iron()
			k.cone(0.22, 0.03, 0.14, Vector3(lx, base_y + 1.84, -5.95), "y", 6)


# ==============================================================================
# 섬 공용 건축 도우미 (흰 회벽 · 자연석 돌담 · 덩굴 시렁 · 생선 좌판 · 어망)
# ==============================================================================

# 흰 회벽 본체 (부드럽게 모따기한 흰 석회벽 + 밝은 옥상 슬래브 rough 0.94 + 파라펫)
static func _white_mass(
	k: MeshKit,
	cx: float,
	cz: float,
	y0: float,
	w: float,
	d: float,
	h: float,
	parapet_h: float = 0.64,
	col: Color = I_WHITE
) -> void:
	var bev: float = 0.12 if k.lod == 0 else 0.0
	# rough 0.94(stuff=7)로 부드러운 흰 석회 미장 질감 유지(평지붕 타르 변색 방지!)
	k.paint(col, 0.94, 0.0, 0.10)
	k.box(Vector3(w, h, d), Vector3(cx, y0 + h * 0.5, cz), bev)
	if k.lod >= 2:
		if parapet_h > 0.1:
			k.box(Vector3(w, parapet_h * 0.72, d), Vector3(cx, y0 + h + parapet_h * 0.36, cz), 0.0)
		return
	if parapet_h > 0.1:
		# 밝은 석회 테라스 바닥
		k.paint(I_WHITE_WARM, 0.94, 0.0, 0.16)
		k.box(Vector3(w - 0.38, 0.08, d - 0.38), Vector3(cx, y0 + h + 0.04, cz), 0.0)
		# 4면 흰 회벽 파라펫 + 파란/석재 얇은 띠
		var pt: float = 0.30
		var pbev: float = 0.08 if k.lod == 0 else 0.0
		var py: float = y0 + h + parapet_h * 0.5 - 0.03
		k.paint(col, 0.94, 0.0, 0.08)
		k.box(Vector3(w, parapet_h, pt), Vector3(cx, py, cz - d * 0.5 + pt * 0.5), pbev)
		k.box(Vector3(w, parapet_h, pt), Vector3(cx, py, cz + d * 0.5 - pt * 0.5), pbev)
		k.box(Vector3(pt, parapet_h, d - pt * 1.4), Vector3(cx - w * 0.5 + pt * 0.5, py, cz), pbev)
		k.box(Vector3(pt, parapet_h, d - pt * 1.4), Vector3(cx + w * 0.5 - pt * 0.5, py, cz), pbev)


# 자연석 돌담 한 구간 (a -> b, 두툼한 석축 본체 + 돌 블록 요철 + 평판 두겁돌)
static func _stone_wall(k: MeshKit, a: Vector3, b: Vector3, h: float = 1.15, thick: float = 0.44) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.25:
		return
	var mid: Vector3 = (a + b) * 0.5
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	k.paint(I_STONE, 0.92, 0.0, 0.32)
	k.box(Vector3(thick, h - 0.10, length), Vector3(0.0, (h - 0.10) * 0.5, 0.0), 0.03 if k.lod == 0 else 0.0)
	if k.lod >= 1:
		k.paint(I_STONE_LT, 0.88, 0.0, 0.24)
		k.box(Vector3(thick + 0.08, 0.12, length + 0.04), Vector3(0.0, h - 0.04, 0.0), 0.0)
		k.xf = keep
		return
	# 두겁돌 + 양옆 불규칙 돌 블록 요철 (자연석 돌담 질감!)
	var n_stones: int = maxi(2, int(length / 0.65))
	var step_z: float = length / float(n_stones)
	for i: int in range(n_stones):
		var pz: float = -length * 0.5 + (float(i) + 0.5) * step_z
		# 상단 평판 두겁돌
		k.paint(I_STONE_LT if i % 2 == 0 else I_STONE.lightened(0.06), 0.88, 0.0, 0.24)
		k.box(Vector3(thick + 0.10, 0.13, step_z - 0.04), Vector3(0.0, h - 0.04, pz), 0.025)
		# 벽면 돌 블록 2단 (어긋난 줄눈)
		for row: int in range(2):
			var sy: float = 0.26 + float(row) * 0.42
			var sz_off: float = (0.14 if row == 1 else -0.06)
			if absf(pz + sz_off) < length * 0.46:
				var col_s: Color = I_STONE_LT if (i + row) % 3 == 0 else (I_STONE.darkened(0.10) if (i + row) % 3 == 1 else I_STONE)
				k.paint(col_s, 0.92, 0.0, 0.34)
				k.box(Vector3(thick + 0.07, 0.30, step_z * 0.78), Vector3(0.0, sy, pz + sz_off), 0.03)
	k.xf = keep


# 덩굴 시렁 (흰 기둥받침 + 목재 퍼걸러 + 풍성한 초록 덩굴 잎과 해안 꽃송이)
static func _vine_pergola(
	k: MeshKit,
	cx: float,
	cz: float,
	y0: float,
	w: float,
	d: float,
	h: float = 2.45,
	seed_val: int = 19,
	flower_col: Color = I_FLOWER_A
) -> void:
	if k.lod >= 2:
		# LOD 2: 덩굴 지붕이 떠 보이지 않게 4모서리 기둥을 함께 세운다
		k.wood(I_WOOD)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.18, h, 0.18), Vector3(cx + sx * (w * 0.5 - 0.16), y0 + h * 0.5, cz + sz * (d * 0.5 - 0.16)), 0.0)
		k.paint(I_VINE_A, 0.90, 0.0, 0.12)
		k.box(Vector3(w + 0.2, 0.35, d + 0.2), Vector3(cx, y0 + h + 0.18, cz), 0.0)
		return
	var seg: int = 8 if k.lod == 0 else 5
	# 기둥 4본 (하단 흰 회벽 받침 + 상단 나무 기둥)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var px: float = cx + sx * (w * 0.5 - 0.16)
			var pz: float = cz + sz * (d * 0.5 - 0.16)
			k.paint(I_WHITE, 0.94, 0.0, 0.10)
			k.box(Vector3(0.32, 0.55, 0.32), Vector3(px, y0 + 0.275, pz), 0.02 if k.lod == 0 else 0.0)
			k.wood(I_WOOD)
			k.cyl(0.085, h - 0.45, Vector3(px, y0 + 0.50 + (h - 0.45) * 0.5, pz), "y", seg)
	# 가로 들보 + 시렁 살대
	k.wood(I_WOOD)
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(w + 0.32, 0.14, 0.14), Vector3(cx, y0 + h + 0.05, cz + sz * (d * 0.5 - 0.16)), 0.0)
	if k.lod == 1:
		k.wood(I_WOOD.lightened(0.08))
		k.box(Vector3(w + 0.24, 0.09, d + 0.24), Vector3(cx, y0 + h + 0.14, cz), 0.0)
		k.paint(I_VINE_A, 0.90, 0.0, 0.12)
		k.ball(minf(w, d) * 0.36, Vector3(cx - w * 0.18, y0 + h + 0.32, cz), 6, Vector3(1.4, 0.45, 1.2))
		k.paint(flower_col, 0.88, 0.0, 0.08)
		k.ball(minf(w, d) * 0.24, Vector3(cx + w * 0.20, y0 + h + 0.34, cz - d * 0.12), 6, Vector3(1.2, 0.45, 1.1))
		return
	var nsl: int = clampi(int(w / 0.44), 4, 12)
	k.wood(I_WOOD.lightened(0.08))
	for i: int in range(nsl):
		var sx: float = cx - w * 0.5 + (float(i) + 0.5) * (w / float(nsl))
		k.box(Vector3(0.08, 0.08, d + 0.36), Vector3(sx, y0 + h + 0.15, cz), 0.0)
	# 풍성한 초록 덩굴 잎 뭉치 + 기둥을 나선형으로 타고 오르는 자연스러운 덩굴 + 선명한 꽃송이
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var n_leaf: int = clampi(int(w * d * 1.45), 10, 26)
	var vine_c: Color = I_VINE_A.darkened(0.18)
	for i: int in range(n_leaf):
		var lx: float = cx + rng.randf_range(-w * 0.50, w * 0.50)
		var lz: float = cz + rng.randf_range(-d * 0.50, d * 0.50)
		var r: float = rng.randf_range(0.28, 0.48)
		var col_v: Color = I_VINE_A if i % 3 == 0 else (I_VINE_B if i % 3 == 1 else vine_c)
		k.paint(col_v, 0.90, 0.0, 0.10)
		k.ball(r, Vector3(lx, y0 + h + 0.22 + rng.randf_range(-0.04, 0.12), lz), 6, Vector3(1.18, 0.48, 1.18))
		if i % 2 == 0:
			k.paint(flower_col, 0.88, 0.0, 0.05)
			k.ball(r * 0.48, Vector3(lx + rng.randf_range(-0.16, 0.16), y0 + h + 0.34, lz + rng.randf_range(-0.16, 0.16)), 5, Vector3(1.05, 0.60, 1.05))
	# 앞쪽 두 기둥을 가볍게 나선형으로 감고 올라가는 잔 덩굴 + 꽃
	for sx: float in [-1.0, 1.0]:
		var px: float = cx + sx * (w * 0.5 - 0.16)
		var pz: float = cz - (d * 0.5 - 0.16)
		for vi: int in range(6):
			var t: float = float(vi) / 5.0
			var vy: float = y0 + 0.72 + t * (h - 0.76)
			var ang_v: float = t * TAU * 1.1 + (0.0 if sx < 0.0 else PI)
			var vx: float = px + cos(ang_v) * 0.13
			var vz: float = pz + sin(ang_v) * 0.13
			k.paint(I_VINE_B if vi % 2 == 0 else I_VINE_A, 0.90, 0.0, 0.10)
			k.ball(0.16 + rng.randf_range(-0.03, 0.05), Vector3(vx, vy, vz), 5, Vector3(1.05, 0.92, 1.05))
			if vi >= 2 and vi % 2 == 0:
				k.paint(flower_col, 0.88, 0.0, 0.05)
				k.ball(0.11, Vector3(vx + cos(ang_v) * 0.07, vy + 0.05, vz + sin(ang_v) * 0.07), 5)


# 생선 좌판 (경사 얼음 진열대 + 은빛 생선들 + 나무 상자 + 파란 양동이)
static func _fish_stall(k: MeshKit, pos: Vector3, rot_y: float, w: float = 2.65) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 나무 좌판 다리 + 몸체
	k.wood(I_WOOD)
	k.box(Vector3(w, 0.72, 0.92), Vector3(0.0, 0.36, 0.0), 0.02 if k.lod == 0 else 0.0)
	# 경사 얼음 진열 상자 (앞쪽 -Z로 살짝 기울어져 행인에게 생선이 잘 보임!)
	var tk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, 0.82, -0.04))
	k.wood(I_WOOD.lightened(0.08))
	k.box(Vector3(w + 0.08, 0.14, 1.02), Vector3.ZERO, 0.0)
	# 얼음 베드
	k.paint(Color("#c4dce8"), 0.25, 0.05, 0.04)
	k.box(Vector3(w - 0.12, 0.08, 0.84), Vector3(0.0, 0.06, 0.0), 0.0)
	# 얼음 위 은빛 생선 2열 (metal 높게, 유선형 몸체 + 꼬리)
	var nf: int = clampi(int(w / 0.36), 4, 8) if k.lod == 0 else 3
	for row: int in range(2 if k.lod == 0 else 1):
		var fz: float = -0.20 + float(row) * 0.40
		for fi: int in range(nf):
			var fx: float = -(w - 0.36) * 0.5 + (float(fi) + 0.5) * ((w - 0.36) / float(nf))
			k.paint(Color("#a8bec9") if fi % 2 == 0 else Color("#8ba2b0"), 0.22, 0.65, 0.05)
			k.ball(0.11, Vector3(fx, 0.14, fz), 6 if k.lod == 0 else 4, Vector3(0.65, 0.48, 1.85))
			if k.lod == 0:
				k.cone(0.02, 0.08, 0.10, Vector3(fx, 0.14, fz + 0.20), "z", 4)
	k.xf = tk
	if k.lod == 0:
		# 좌판 옆 파란 생선 양동이 + 나무 생선 상자
		k.paint(I_BLUE_LT, 0.48, 0.12, 0.18)
		k.cone(0.20, 0.25, 0.44, Vector3(w * 0.5 + 0.36, 0.22, 0.05), "y", 8)
		k.wood(I_WOOD.lightened(0.10))
		k.box(Vector3(0.62, 0.36, 0.44), Vector3(-w * 0.5 - 0.42, 0.18, 0.08), 0.015)
	k.xf = keep


# 어망 / 그물 걸이 (나무 말뚝 2본 + 그물 격자 + 상단 코르크 부표 띠)
static func _fishing_net(k: MeshKit, pos: Vector3, rot_y: float, w: float = 3.2, h: float = 2.05) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 나무 건조 말뚝 2본 + 상단 가로봉
	k.wood(I_WOOD)
	for sx: float in [-w * 0.5, w * 0.5]:
		k.cyl(0.065, h + 0.15, Vector3(sx, (h + 0.15) * 0.5, 0.0), "y", 7 if k.lod == 0 else 5)
	k.cyl(0.045, w + 0.16, Vector3(0.0, h, 0.0), "x", 6 if k.lod == 0 else 4)
	if k.lod == 1:
		k.paint(Color("#8c7c62"), 0.92, 0.0, 0.22)
		k.box(Vector3(w - 0.12, h * 0.72, 0.06), Vector3(0.0, h * 0.56, 0.0), 0.0)
		k.xf = keep
		return
	# 상단 코르크/테라코타 부표 띠 (어망 정체성을 한눈에 보여줌!)
	var n_buoy: int = clampi(int(w / 0.42), 5, 10)
	for bi: int in range(n_buoy):
		var bx: float = -w * 0.45 + float(bi) * (w * 0.90 / float(n_buoy - 1))
		k.paint(I_TERRACOTTA if bi % 2 == 0 else Color("#d4b47c"), 0.82, 0.0, 0.18)
		k.cyl(0.085, 0.16, Vector3(bx, h - 0.04, -0.04), "x", 7)
	# 살짝 늘어진 그물 격자 (세로·가로 교차 로프)
	k.paint(Color("#948469"), 0.92, 0.0, 0.20)
	var cols: int = clampi(int(w / 0.30), 6, 12)
	var rows: int = 5
	for ci: int in range(cols):
		var tx: float = float(ci) / float(cols - 1)
		var x: float = -w * 0.46 + tx * (w * 0.92)
		var sag: float = 0.24 * sin(tx * PI)
		k.tube([
			Vector3(x, h - 0.06, 0.0),
			Vector3(x, h * 0.55 - sag * 0.5, -0.10),
			Vector3(x, 0.28 + sag, 0.04)
		], 0.016, 4)
	for ri: int in range(rows):
		var ty: float = float(ri) / float(rows - 1)
		var y0_r: float = lerpf(h - 0.18, 0.34, ty)
		var pts: Array = []
		for si: int in range(6):
			var tx: float = float(si) / 5.0
			var x: float = -w * 0.46 + tx * (w * 0.92)
			var sag: float = 0.22 * sin(tx * PI) * (0.4 + 0.6 * ty)
			pts.append(Vector3(x, y0_r - sag, -0.09 * sin(ty * PI)))
		k.tube(pts, 0.016, 4)
	k.xf = keep


# ==============================================================================
# B9-11. isle_house_a
# 섬 주택 A: 흰 벽, 파란 문·덧문, 자연석 돌담 마당, 덩굴 시렁, 옥상 테라스·물통
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~8.6m
# ==============================================================================
static func _isle_house_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.50
	var h1: float = 3.45
	var h2: float = 2.95
	var roof1: float = y1 + h1         # 3.95
	var roof2: float = roof1 + h2      # 6.90

	# 1) 해안 석판 마당 + 자연석 기단
	k.paint(I_GROUND, 0.90, 0.0, 0.24)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.88, 0.0, 0.22)
		k.box(Vector3(2.8, 0.05, 5.2), Vector3(-1.3, base_y + 0.025, -4.3), 0.0)
	k.paint(I_STONE, 0.90, 0.0, 0.32)
	k.box(Vector3(9.4, plinth_h, 7.6), Vector3(-1.0, base_y + plinth_h * 0.5, 1.5), 0.0)
	k.box(Vector3(3.6, plinth_h, 5.4), Vector3(4.5, base_y + plinth_h * 0.5, 2.2), 0.0)

	# 2) 흰 회벽 2단 주택 본체 (좌측 2층 + 우측 1층 날개)
	_white_mass(k, -1.0, 1.5, y1, 9.0, 7.2, h1, 0.64, I_WHITE)
	_white_mass(k, -2.3, 2.3, roof1, 5.4, 4.8, h2, 0.58, I_WHITE)
	_white_mass(k, 4.5, 2.2, y1, 3.3, 5.0, 3.05, 0.58, I_WHITE_WARM)

	# LOD 2 초경량 실루엣 (<= 500 삼각형)
	if k.lod == 2:
		_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-2.45, base_y, -6.70), 1.15)
		_stone_wall(k, Vector3(-0.20, base_y, -6.70), Vector3(6.75, base_y, -6.70), 1.15)
		_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-6.75, base_y, 6.70), 1.15)
		_stone_wall(k, Vector3(6.75, base_y, -6.70), Vector3(6.75, base_y, 6.70), 1.15)
		_vine_pergola(k, 3.85, -3.95, base_y, 4.4, 3.6, 2.45, 19)
		k.paint(I_BLUE, 0.58, 0.0, 0.16)
		k.box(Vector3(1.3, 2.2, 0.10), Vector3(-1.3, y1 + 1.1, -2.14), 0.0)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(1.2, 1.1, 0.08), Vector3(-2.3, roof1 + 1.5, -0.14), 0.0)
		return

	# 3) 파란 아치 문 + 네 면 오목 창과 파란 덧문(I_BLUE / I_BLUE_LT)
	var fz1: float = 1.5 - 3.60  # -2.10
	var bz1: float = 1.5 + 3.60  # +5.10
	_recessed_door(k, Vector3(-1.30, y1, fz1), 0.0, 1.24, 2.28, I_WHITE, I_BLUE, true, true)
	_recessed_win(k, Vector3(-3.85, y1 + 1.82, fz1), 0.0, 0.94, 1.16, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(1.45, y1 + 1.82, fz1), 0.0, 0.94, 1.16, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(4.50, y1 + 1.68, -0.30), 0.0, 0.92, 1.08, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	# 2층 전면·테라스문
	_recessed_win(k, Vector3(-3.55, roof1 + 1.48, -0.10), 0.0, 0.88, 1.08, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	_recessed_win(k, Vector3(-1.15, roof1 + 1.48, -0.10), 0.0, 0.88, 1.08, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	_recessed_door(k, Vector3(0.40, roof1, 2.25), -PI * 0.5, 1.02, 2.08, I_WHITE, I_BLUE, true, false)

	# 좌·우측면(±X) + 후면(+Z) 전체 파란 덧문 창 마감
	_recessed_win(k, Vector3(-5.50, y1 + 1.82, -0.1), PI * 0.5, 0.92, 1.14, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-5.50, y1 + 1.82, 3.1), PI * 0.5, 0.92, 1.14, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-5.00, roof1 + 1.48, 2.3), PI * 0.5, 0.88, 1.04, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(6.15, y1 + 1.68, 1.0), -PI * 0.5, 0.88, 1.04, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(6.15, y1 + 1.68, 3.4), -PI * 0.5, 0.88, 1.04, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-3.4, y1 + 1.82, bz1), PI, 0.94, 1.12, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(0.8, y1 + 1.82, bz1), PI, 0.94, 1.12, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-2.3, roof1 + 1.48, 4.70), PI, 0.96, 1.04, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(4.5, y1 + 1.68, 4.70), PI, 0.90, 1.02, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})

	# 4) 자연석 돌담 4면 + 흰 아치 대문(파란 문짝) + 마당 덩굴 시렁 + 옥상 마감
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-2.45, base_y, -6.70), 1.15)
	_stone_wall(k, Vector3(-0.15, base_y, -6.70), Vector3(6.75, base_y, -6.70), 1.15)
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-6.75, base_y, 6.75), 1.15)
	_stone_wall(k, Vector3(6.75, base_y, -6.70), Vector3(6.75, base_y, 6.75), 1.15)
	_stone_wall(k, Vector3(-6.75, base_y, 6.75), Vector3(6.75, base_y, 6.75), 1.15)
	# 대문 흰 아치 기둥 + 파란 대문짝
	k.paint(I_WHITE, 0.94, 0.0, 0.10)
	for gx: float in [-2.35, -0.25]:
		k.box(Vector3(0.54, 2.32, 0.54), Vector3(gx, base_y + 1.16, -6.70), 0.06 if k.lod == 0 else 0.0)
	if k.lod == 0:
		var ap: Array = MeshKit.arch_profile(2.64, 2.20, 2.26, 2.98, 10)
		var gk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(-1.30, base_y, -6.70))
		k.extrude(ap, -0.26, 0.26, 0.4)
		k.xf = gk
		k.paint(I_BLUE, 0.56, 0.0, 0.14)
		k.box(Vector3(1.58, 1.92, 0.09), Vector3(-1.30, base_y + 0.98, -6.68), 0.015)
		k.glow(Color("#ffe2a0"), 0.70, true)
		k.ball(0.14, Vector3(-0.25, base_y + 2.48, -6.70), 7)

	# 앞마당 우측 덩굴 시렁(퍼걸러) + 후면 1층 옥상 외부 계단(건물 밖으로 깔끔하게 분리!) + 옥상 물통·굴뚝
	_vine_pergola(k, 3.85, -3.95, base_y, 4.4, 3.6, 2.48, 19, I_FLOWER_A)
	_masonry_stairs(k, Vector3(5.85, base_y, 6.02), -PI * 0.5, 0.90, 3.85, roof1 - base_y, I_WHITE, 1.0)
	_rooftop_water_barrel(k, Vector3(-3.65, roof2 + 0.06, 3.35), 0.62, 1.18, I_BLUE_LT, 0.42)
	# 흰 회벽 원통 굴뚝 + 테라코타 화분
	k.paint(I_WHITE, 0.94, 0.0, 0.12)
	k.cyl(0.28, 1.15, Vector3(-0.95, roof2 + 0.58, 3.75), "y", 10 if k.lod == 0 else 6)
	if k.lod == 0:
		k.paint(I_TERRACOTTA, 0.80, 0.0, 0.24)
		k.cone(0.38, 0.08, 0.26, Vector3(-0.95, roof2 + 1.28, 3.75), "y", 10)
		_clay_jar(k, Vector3(-2.7, base_y, -2.7), 0.95, true)
		_clay_jar(k, Vector3(0.2, base_y, -2.7), 0.90, true)
		_clay_jar(k, Vector3(1.85, roof1 + 0.06, -1.2), 0.88, true)
		_clay_jar(k, Vector3(4.5, y1 + 3.05 + 0.06, 1.2), 0.88, true)
		# 덩굴 시렁 아래 파란 나무 벤치
		k.paint(I_BLUE, 0.62, 0.0, 0.16)
		k.box(Vector3(1.8, 0.44, 0.52), Vector3(3.85, base_y + 0.22, -3.95), 0.02)
		B.bush(k, Vector3(-5.1, base_y, -4.7), 0.68, 41, I_VINE_A)


# ==============================================================================
# B9-12. isle_house_b
# 섬 주택 B: 흰 벽, 낮은 기와 지붕, 파란 문·발코니, 자연석 돌담, 옥상 테라스 덩굴 시렁
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~9.4m
# ==============================================================================
static func _isle_house_b(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.34
	var y1: float = base_y + plinth_h  # 0.50
	var h1: float = 3.45
	var h2: float = 3.00
	var y2: float = y1 + h1            # 3.95
	var roof_y: float = y2 + h2        # 6.95

	# 1) 해안 석판 마당 + 자연석 기단
	k.paint(I_GROUND, 0.90, 0.0, 0.24)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.88, 0.0, 0.22)
		k.box(Vector3(2.8, 0.05, 4.8), Vector3(1.9, base_y + 0.025, -4.3), 0.0)
	k.paint(I_STONE, 0.90, 0.0, 0.32)
	k.box(Vector3(10.6, plinth_h, 6.2), Vector3(0.0, base_y + plinth_h * 0.5, 2.3), 0.0)
	k.box(Vector3(5.6, plinth_h, 4.6), Vector3(-2.6, base_y + plinth_h * 0.5, -1.8), 0.0)

	# 2) 흰 회벽 본체 (후면 2층 낮은 테라코타 모임지붕 + 전방 좌측 1층 옥상 테라스)
	_white_mass(k, 0.0, 2.3, y1, 10.2, 5.8, h1 + h2, 0.0, I_WHITE)
	_white_mass(k, -2.6, -1.8, y1, 5.2, 4.2, h1, 0.62, I_WHITE_WARM)
	# 낮은 해안 테라코타 모임지붕 (따뜻한 남부 해안 감성!)
	B.hip_roof(k, 0.0, 2.3, 10.2, 5.8, roof_y, 2.05, I_TERRACOTTA, I_WHITE, 0.44)
	# 흰 회벽 굴뚝
	k.paint(I_WHITE, 0.94, 0.0, 0.12)
	k.box(Vector3(0.74, 1.55, 0.74), Vector3(3.15, roof_y + 1.25, 2.65), 0.04 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(I_TERRACOTTA, 0.80, 0.0, 0.24)
		k.box(Vector3(0.92, 0.14, 0.92), Vector3(3.15, roof_y + 2.08, 2.65), 0.02)

	# LOD 2 초경량 실루엣
	if k.lod == 2:
		_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(0.65, base_y, -6.70), 1.15)
		_stone_wall(k, Vector3(3.15, base_y, -6.70), Vector3(6.75, base_y, -6.70), 1.15)
		_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-6.75, base_y, 6.75), 1.15)
		_stone_wall(k, Vector3(6.75, base_y, -6.70), Vector3(6.75, base_y, 6.75), 1.15)
		_vine_pergola(k, -2.6, -1.8, y2 + 0.05, 4.4, 3.4, 2.35, 37)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(7.6, 1.1, 5.9), Vector3(0.0, y2 + 1.48, 2.3), 0.0)
		return

	# 3) 1층 옥상 테라스 덩굴 시렁(보라/코랄 꽃) + 2층 우측 파란 목재 발코니(테라스 벽에 빈틈없이 밀착)
	_vine_pergola(k, -2.6, -1.8, y2 + 0.06, 4.3, 3.3, 2.35, 37, I_FLOWER_B)
	_shaded_balcony(k, Vector3(2.15, y2 + 0.04, -0.60), 0.0, 4.25, 1.18, 2.20, I_BLUE, I_BLUE_LT, false)

	# 4) 파란 문 + 네 면 오목 창과 파란 덧문
	_recessed_door(k, Vector3(1.90, y1, -0.60), 0.0, 1.24, 2.28, I_WHITE, I_BLUE, true, true)
	_recessed_win(k, Vector3(3.85, y1 + 1.80, -0.60), 0.0, 0.92, 1.14, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-2.60, y1 + 1.80, -3.90), 0.0, 1.16, 1.18, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	_recessed_win(k, Vector3(0.0, y1 + 1.80, -2.15), -PI * 0.5, 0.92, 1.10, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	# 2층 전면(-Z, z=-0.60)
	_recessed_door(k, Vector3(-2.55, y2, -0.60), 0.0, 1.06, 2.12, I_WHITE, I_BLUE, true, false)
	_recessed_win(k, Vector3(1.45, y2 + 1.48, -0.60), 0.0, 0.94, 1.14, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(3.55, y2 + 1.48, -0.60), 0.0, 0.94, 1.14, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	# 좌·우측면 + 후면
	_recessed_win(k, Vector3(-5.20, y1 + 1.80, -1.8), PI * 0.5, 0.94, 1.14, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-5.10, y1 + 1.80, 2.3), PI * 0.5, 0.96, 1.16, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-5.10, y2 + 1.48, 2.3), PI * 0.5, 0.94, 1.12, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(5.10, y1 + 1.80, 2.3), -PI * 0.5, 0.96, 1.16, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(5.10, y2 + 1.48, 2.3), -PI * 0.5, 0.94, 1.12, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	for wx: float in [-3.15, 0.0, 3.15]:
		_recessed_win(k, Vector3(wx, y1 + 1.80, 5.20), PI, 0.94, 1.14, I_BLUE_DARK, wx != 0.0, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		_recessed_win(k, Vector3(wx, y2 + 1.48, 5.20), PI, 0.94, 1.12, I_BLUE_DARK, wx == 0.0, {"depth": 0.22, "shutter_col": I_BLUE_LT})

	# 5) 4면 자연석 돌담 + 파란 대문 + 올리브풍 나무 + 화분
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(0.75, base_y, -6.70), 1.15)
	_stone_wall(k, Vector3(3.05, base_y, -6.70), Vector3(6.75, base_y, -6.70), 1.15)
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-6.75, base_y, 6.75), 1.15)
	_stone_wall(k, Vector3(6.75, base_y, -6.70), Vector3(6.75, base_y, 6.75), 1.15)
	_stone_wall(k, Vector3(-6.75, base_y, 6.75), Vector3(6.75, base_y, 6.75), 1.15)
	# 대문 기둥 + 파란 목재 대문 + 등불
	k.paint(I_WHITE, 0.94, 0.0, 0.10)
	for gx: float in [0.85, 2.95]:
		k.box(Vector3(0.54, 2.25, 0.54), Vector3(gx, base_y + 1.125, -6.70), 0.05 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.paint(I_BLUE, 0.56, 0.0, 0.14)
		k.box(Vector3(1.58, 1.88, 0.09), Vector3(1.90, base_y + 0.96, -6.68), 0.015)
		k.glow(Color("#ffe2a0"), 0.70, true)
		k.ball(0.14, Vector3(0.85, base_y + 2.40, -6.70), 7)
		k.ball(0.14, Vector3(2.95, base_y + 2.40, -6.70), 7)
		# 해안 올리브풍 나무 + 테라코타 화분
		B.tree_organic(k, Vector3(4.65, base_y, -4.35), 4.4, 1.65, 53, Color("#526e42"), Color("#688552"))
		_clay_jar(k, Vector3(0.55, base_y, -1.25), 0.96, true)
		_clay_jar(k, Vector3(3.15, base_y, -1.25), 0.92, true)
		_clay_jar(k, Vector3(-4.4, y2 + 0.06, -3.2), 0.85, true)


# ==============================================================================
# B9-13. isle_shop_a
# 섬 상가: 흰 회벽·파란 줄무늬 차양 2층 어물 상점, 생선 좌판 2대, 건조 어망(그물+부표), 기하 물고기 간판
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~9.4m
# ==============================================================================
static func _isle_shop_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.24
	var y1: float = base_y + plinth_h  # 0.40
	var h1: float = 3.65
	var h2: float = 3.05
	var y2: float = y1 + h1            # 4.05
	var roof2: float = y2 + h2         # 7.10
	var bw: float = 11.4
	var bd: float = 7.6
	var cz: float = 1.80
	var fz: float = cz - bd * 0.5      # -2.00
	var bz: float = cz + bd * 0.5      # +5.60

	# 1) 항구 석판 마당 + 자연석 기단
	k.paint(I_GROUND, 0.90, 0.0, 0.26)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.86, 0.0, 0.24)
		k.box(Vector3(13.2, 0.05, 4.4), Vector3(0.0, base_y + 0.025, -4.45), 0.0)
	k.paint(I_STONE, 0.90, 0.0, 0.34)
	k.box(Vector3(bw + 0.36, plinth_h, bd + 0.36), Vector3(0.0, base_y + plinth_h * 0.5, cz), 0.0)

	# 2) 흰 회벽 1층 상점 + 2층 주거동 (약간 후퇴)
	_white_mass(k, 0.0, cz, y1, bw, bd, h1, 0.62, I_WHITE)
	_white_mass(k, -0.6, cz + 0.6, y2, 8.8, 6.2, h2, 0.62, I_WHITE)
	# 파란 수평 띠 장식
	if k.lod < 2:
		k.paint(I_BLUE, 0.60, 0.0, 0.16)
		k.box(Vector3(bw + 0.14, 0.16, bd + 0.14), Vector3(0.0, y2, cz), 0.0)

	# LOD 2 초경량 실루엣 (차양 기둥 2본 포함해 떠 보이지 않게 마감)
	if k.lod == 2:
		k.paint(I_BLUE, 0.95, 0.0, 0.14)
		k.box(Vector3(10.8, 0.24, 2.35), Vector3(0.0, y1 + 2.65, fz - 1.15), 0.0)
		k.wood(I_WOOD)
		for px_a: float in [-5.1, 5.1]:
			k.box(Vector3(0.18, y1 + 2.55 - base_y, 0.18), Vector3(px_a, (y1 + 2.55 + base_y) * 0.5, fz - 2.20), 0.0)
		_rooftop_water_barrel(k, Vector3(-3.2, roof2 + 0.05, cz + 2.1), 0.66, 1.22, I_BLUE_LT, 0.44)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(8.4, 1.5, 0.08), Vector3(0.0, y1 + 1.55, fz - 0.06), 0.0)
		k.box(Vector3(7.0, 1.1, 0.08), Vector3(-0.6, y2 + 1.55, cz - 2.55), 0.0)
		return

	# 3) 전면 파란·흰 줄무늬 천 차양 2기 + 생선 좌판 2대 + 건조 어망(그물+부표) 2기!
	_desert_awning(k, Vector3(-3.15, y1 + 3.22, fz - 0.02), 0.0, 4.85, 2.55, 0.68, I_BLUE, I_WHITE, 8, true, base_y)
	_desert_awning(k, Vector3(3.15, y1 + 3.22, fz - 0.02), 0.0, 4.85, 2.55, 0.68, I_BLUE_LT, I_WHITE, 8, true, base_y)
	# 차양 아래 얼음 생선 좌판 2대 (은빛 생선·양동이·상자)
	_fish_stall(k, Vector3(-3.25, base_y, fz - 1.85), 0.0, 2.85)
	_fish_stall(k, Vector3(3.25, base_y, fz - 1.85), 0.0, 2.85)
	# 건조 어망 2기 (전면 좌측 마당 끝 + 우측 옆벽 따라 걸린 대형 어망!)
	_fishing_net(k, Vector3(-5.85, base_y, -4.55), PI * 0.38, 3.10, 2.15)
	_fishing_net(k, Vector3(bw * 0.5 + 0.55, base_y, cz - 0.35), -PI * 0.5, 3.65, 2.25)

	# 4) 상점 출입문 + 진열창 + 순수 기하 물고기·파도 간판 (글자 없음!)
	_recessed_door(k, Vector3(0.0, y1, fz), 0.0, 1.48, 2.45, I_WHITE, I_BLUE, true, true)
	_recessed_win(k, Vector3(-3.55, y1 + 1.85, fz), 0.0, 2.35, 1.65, I_BLUE_DARK, true, {"depth": 0.24})
	_recessed_win(k, Vector3(3.55, y1 + 1.85, fz), 0.0, 2.35, 1.65, I_BLUE_DARK, true, {"depth": 0.24})
	# 기하학 물고기·파도 간판 (파란 바탕 + 흰 마름모 물고기 몸통·삼각 꼬리·파도 줄)
	_regional_sign(k, Vector3(0.0, y2 + 0.34, fz - 0.04), 0.0, 3.9, 0.72, I_BLUE, Color("#edf6ff"), true)

	# 5) 2층 파란 덧문 창 + 파란 발코니 + 측면·후면 전체 마감
	var fz2: float = cz + 0.6 - 3.10  # -0.70
	var bz2: float = cz + 0.6 + 3.10  # +5.50
	_recessed_win(k, Vector3(-3.1, y2 + 1.50, fz2), 0.0, 0.94, 1.14, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(-0.6, y2 + 1.50, fz2), 0.0, 1.12, 1.24, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_recessed_win(k, Vector3(1.9, y2 + 1.50, fz2), 0.0, 0.94, 1.14, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	_shaded_balcony(k, Vector3(-0.6, y2 + 0.04, fz2), 0.0, 3.2, 1.05, 2.15, I_BLUE, I_BLUE_LT, false)

	for side: float in [-1.0, 1.0]:
		var ry: float = PI * 0.5 if side < 0.0 else -PI * 0.5
		_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.95, cz - 1.55), ry, 0.98, 1.16, I_BLUE_DARK, side < 0.0, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		_recessed_win(k, Vector3(side * (bw * 0.5), y1 + 1.95, cz + 1.85), ry, 0.98, 1.16, I_BLUE_DARK, side > 0.0, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		var sx2: float = -0.6 + side * 4.40
		_recessed_win(k, Vector3(sx2, y2 + 1.50, cz - 0.6), ry, 0.90, 1.10, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		_recessed_win(k, Vector3(sx2, y2 + 1.50, cz + 2.1), ry, 0.90, 1.10, I_BLUE_DARK, false, {"depth": 0.22, "shutter_col": I_BLUE_LT})

	# 후면(+Z) 뒷문 + 창
	_recessed_door(k, Vector3(0.0, y1, bz), PI, 1.28, 2.28, I_WHITE, I_BLUE, false, true)
	for wx: float in [-3.4, 3.4]:
		_recessed_win(k, Vector3(wx, y1 + 1.95, bz), PI, 1.02, 1.16, I_BLUE_DARK, wx < 0.0, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	for wx: float in [-3.0, -0.6, 1.8]:
		_recessed_win(k, Vector3(wx, y2 + 1.50, bz2), PI, 0.92, 1.10, I_BLUE_DARK, wx != -0.6, {"depth": 0.22, "shutter_col": I_BLUE_LT})

	# 6) 옥상: 파란 물통 + 덩굴 시렁 + 빨랫줄 + 굴뚝 + 앞마당 돌담 화단
	_rooftop_water_barrel(k, Vector3(-3.35, roof2 + 0.06, cz + 2.15), 0.66, 1.22, I_BLUE_LT, 0.44)
	_vine_pergola(k, 1.55, cz + 0.85, roof2 + 0.06, 3.4, 3.0, 2.20, 61, I_FLOWER_A)
	_rooftop_laundry(k, Vector3(-3.85, roof2 + 0.06, cz - 1.15), Vector3(-0.75, roof2 + 0.06, cz - 1.15), 1.52, 83)
	k.paint(I_WHITE, 0.94, 0.0, 0.12)
	k.cyl(0.28, 1.12, Vector3(-1.55, roof2 + 0.56, cz + 2.75), "y", 10 if k.lod == 0 else 6)
	if k.lod == 0:
		k.paint(I_TERRACOTTA, 0.80, 0.0, 0.24)
		k.cone(0.36, 0.08, 0.24, Vector3(-1.55, roof2 + 1.22, cz + 2.75), "y", 10)
		_clay_jar(k, Vector3(5.35, base_y, -5.55), 0.96, true)
		# 차양 아래 야간 등불 2개
		for lx: float in [-3.15, 3.15]:
			k.glow(Color("#ffe2a0"), 0.72, true)
			k.ball(0.14, Vector3(lx, y1 + 2.65, fz - 1.25), 7)


# ==============================================================================
# B9-14. isle_block_a
# 섬 3층 여관: 흰 회벽·파란 덧문 3층 해안 여관, 1~3층 꺾어 올라가는 흰 석조 바깥 계단, 옥상 덩굴 시렁
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~12.8m
# ==============================================================================
static func _isle_block_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.30
	var y1: float = base_y + plinth_h   # 0.46
	var h1: float = 3.40                # 1층 아치 베란다층
	var h2: float = 2.95                # 2층 객실층
	var h3: float = 2.95                # 3층 객실층
	var y2: float = y1 + h1             # 3.86
	var y3: float = y2 + h2             # 6.81
	var roof_y: float = y3 + h3         # 9.76

	# 주 건물을 좌측(-X)으로 약간 치우쳐 배치해 우측(+X)에 1->2->3층 바깥 계단 공간을 여유 있게 확보!
	var cx: float = -1.05
	var cz: float = 0.85
	var bw: float = 9.8
	var bd: float = 9.0
	var fz: float = cz - bd * 0.5       # -3.65
	var bz: float = cz + bd * 0.5       # +5.35
	var lx: float = cx - bw * 0.5       # -5.95
	var rx: float = cx + bw * 0.5       # +3.85

	# 1) 해안 석판 마당 + 자연석 기단
	k.paint(I_GROUND, 0.90, 0.0, 0.24)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.86, 0.0, 0.22)
		k.box(Vector3(13.2, 0.05, 3.0), Vector3(0.0, base_y + 0.025, -5.3), 0.0)
	k.paint(I_STONE, 0.90, 0.0, 0.34)
	k.box(Vector3(bw + 0.40, plinth_h, bd + 0.40), Vector3(cx, base_y + plinth_h * 0.5, cz), 0.0)

	# 2) 1층 아치 회랑 + 1~3층 흰 회벽 여관 본체
	_white_mass(k, cx, cz + 0.70, y1, bw, bd - 1.4, h1, 0.0, I_WHITE)
	_arch_arcade(k, Vector3(cx, y1, fz + 0.30), 0.0, bw, h1 - 0.08, 0.58, 3, I_WHITE, 0.58, 1.55)
	_white_mass(k, cx, cz, y2, bw, bd, h2 + h3, 0.74, I_WHITE)
	# 파란 수평 돌림 띠 (2층·3층 경계)
	if k.lod < 2:
		k.paint(I_BLUE, 0.60, 0.0, 0.16)
		k.box(Vector3(bw + 0.18, 0.16, bd + 0.18), Vector3(cx, y2, cz), 0.0)
		k.box(Vector3(bw + 0.16, 0.14, bd + 0.16), Vector3(cx, y3, cz), 0.0)

	# 3) 바깥 계단 (우측 +X 벽을 따라 1층 -> 2층 참 -> 3층 참까지 2단으로 꺾어 올라가는 흰 회벽 계단!)
	# 1단 계단: 앞마당(z=-3.55) -> 뒤쪽 2층 참(z=1.15, y=y2), x=3.85..5.25
	var st1_x: float = rx + 0.68  # 4.53
	_masonry_stairs(k, Vector3(st1_x, base_y, -3.45), 0.0, 1.24, 4.55, y2 - base_y, I_WHITE, 1.0)
	# 2층 참 (z=1.10..3.15, x=3.85..6.35) + 아래쪽 지지 기둥/아치 + 파란 난간
	k.paint(I_WHITE, 0.94, 0.0, 0.10)
	k.box(Vector3(2.45, 0.30, 2.05), Vector3(rx + 1.22, y2 - 0.12, 2.12), 0.02 if k.lod == 0 else 0.0)
	for px_s: float in [rx + 0.30, rx + 2.22]:
		k.box(Vector3(0.42, y2 - base_y, 0.42), Vector3(px_s, (y2 + base_y) * 0.5, 2.95), 0.02 if k.lod == 0 else 0.0)
	# 2단 계단: 2층 참 바깥쪽(x=5.68, z=1.15) -> 앞쪽 3층 참(z=-3.25, y=y3)으로 꺾어 올라감!
	var st2_x: float = rx + 1.82  # 5.67
	if k.lod < 2:
		# 2단 경사 계단 하부 흰 벽/아치 받침 + 계단 단차 (rot_y = PI -> -Z 방향으로 상승!)
		_masonry_stairs(k, Vector3(st2_x, y2, 1.15), PI, 1.18, 4.35, h2, I_WHITE, -1.0)
		# 2단 계단 지지 아치 기둥 (땅에서 2층 높이까지 단단히 지지 — 떠 있는 느낌 0!)
		k.paint(I_WHITE, 0.94, 0.0, 0.10)
		k.box(Vector3(1.18, y2 - base_y, 0.55), Vector3(st2_x, (y2 + base_y) * 0.5, -1.10), 0.03 if k.lod == 0 else 0.0)
		k.box(Vector3(1.18, y2 - base_y, 0.55), Vector3(st2_x, (y2 + base_y) * 0.5, -3.55), 0.03 if k.lod == 0 else 0.0)
		# 3층 참 (z=-3.85..-3.15, x=3.85..6.35) + 아래 지지 기둥 + 파란 난간
		k.box(Vector3(2.45, 0.30, 1.45), Vector3(rx + 1.22, y3 - 0.12, -3.65), 0.02 if k.lod == 0 else 0.0)
		k.box(Vector3(0.42, y3 - base_y, 0.42), Vector3(rx + 2.22, (y3 + base_y) * 0.5, -4.15), 0.02 if k.lod == 0 else 0.0)
		k.box(Vector3(0.42, y3 - base_y, 0.42), Vector3(rx + 0.30, (y3 + base_y) * 0.5, -4.15), 0.02 if k.lod == 0 else 0.0)
		# 2층·3층 참 흰 파라펫 + 파란 상단 핸드레일 + 화분
		k.box(Vector3(2.45, 0.78, 0.22), Vector3(rx + 1.22, y2 + 0.42, 3.04), 0.03 if k.lod == 0 else 0.0)
		k.box(Vector3(0.22, 0.78, 2.05), Vector3(rx + 2.34, y2 + 0.42, 2.12), 0.03 if k.lod == 0 else 0.0)
		k.box(Vector3(2.45, 0.78, 0.22), Vector3(rx + 1.22, y3 + 0.42, -4.26), 0.03 if k.lod == 0 else 0.0)
		k.box(Vector3(0.22, 0.78, 1.45), Vector3(rx + 2.34, y3 + 0.42, -3.65), 0.03 if k.lod == 0 else 0.0)
		k.paint(I_BLUE, 0.58, 0.0, 0.16)
		k.box(Vector3(2.50, 0.08, 0.26), Vector3(rx + 1.22, y2 + 0.85, 3.04), 0.0)
		k.box(Vector3(2.50, 0.08, 0.26), Vector3(rx + 1.22, y3 + 0.85, -4.26), 0.0)
		if k.lod == 0:
			# 경사 계단 위 파란 손잡이 봉 + 계단 참 화분
			k.tube([Vector3(st1_x + 0.52, base_y + 0.76, -3.45), Vector3(st1_x + 0.52, y2 + 0.76, 1.10)], 0.035, 6)
			k.tube([Vector3(st2_x + 0.48, y2 + 0.76, 1.15), Vector3(st2_x + 0.48, y3 + 0.76, -3.20)], 0.035, 6)
			_clay_jar(k, Vector3(rx + 2.05, y2 + 0.88, 2.95), 0.62, true)
			_clay_jar(k, Vector3(rx + 2.05, y3 + 0.88, -4.15), 0.62, true)
			# 2층·3층 계단 참에서 들어가는 파란 객실 복도 출입문
			_recessed_door(k, Vector3(rx, y2, 2.10), -PI * 0.5, 1.02, 2.10, I_WHITE, I_BLUE, true, true)
			_recessed_door(k, Vector3(rx, y3, -3.20), -PI * 0.5, 1.02, 2.10, I_WHITE, I_BLUE, true, true)
	else:
		# LOD 2: 바깥 계단 덩어리 블록
		k.paint(I_WHITE, 0.94, 0.0, 0.12)
		k.box(Vector3(2.2, y3 - base_y, 7.2), Vector3(rx + 1.1, (y3 + base_y) * 0.5, -0.5), 0.0)

	# LOD 2 마무리
	if k.lod == 2:
		_vine_pergola(k, cx - 1.4, cz - 1.2, roof_y + 0.05, 5.2, 3.6, 2.35, 71)
		_rooftop_water_barrel(k, Vector3(cx + 2.6, roof_y + 0.05, cz + 2.4), 0.76, 1.38, I_BLUE_LT, 0.45)
		for fy: float in [y2 + 1.45, y3 + 1.45]:
			B.set_glass(k, true, 0, 0.28)
			k.box(Vector3(bw * 0.78, 1.05, bd + 0.08), Vector3(cx, fy, cz), 0.0)
		return

	# 4) 1층 아치 안쪽 여관 로비 출입문 + 도형 여관 간판 + 1층 창
	_recessed_door(k, Vector3(cx, y1, fz + 1.35), 0.0, 1.52, 2.45, I_WHITE, I_BLUE, true, true)
	_recessed_win(k, Vector3(cx - 3.15, y1 + 1.80, fz + 1.35), 0.0, 1.45, 1.40, I_BLUE_DARK, true, {"depth": 0.22})
	_recessed_win(k, Vector3(cx + 3.15, y1 + 1.80, fz + 1.35), 0.0, 1.45, 1.40, I_BLUE_DARK, true, {"depth": 0.22})
	_regional_sign(k, Vector3(cx, y2 + 0.10, fz - 0.06), 0.0, 3.6, 0.64, I_BLUE, Color("#fff0c4"), true)

	# 5) 2~3층 네 면 파란 덧문 창 + 전면 파란 발코니
	var xs_inn: Array = [cx - 3.25, cx, cx + 3.25]
	for f: int in range(2):
		var fy: float = y2 + float(f) * h2
		var wy: float = fy + 1.48
		for bi: int in range(xs_inn.size()):
			var lit_f: bool = B.hash_lit(821, f, bi, 0.56)
			var lit_b: bool = B.hash_lit(839, f, bi, 0.48)
			_recessed_win(k, Vector3(xs_inn[bi], wy, fz), 0.0, 0.96, 1.18, I_BLUE_DARK, lit_f, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": f == 1, "lintel_col": I_WHITE})
			_recessed_win(k, Vector3(xs_inn[bi], wy, bz), PI, 0.96, 1.16, I_BLUE_DARK, lit_b, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		# 2층 좌·우 발코니 / 3층 중앙 발코니
		if f == 0:
			_shaded_balcony(k, Vector3(cx - 3.25, fy + 0.06, fz), 0.0, 2.35, 1.02, 2.15, I_BLUE, I_BLUE_LT, false)
			_shaded_balcony(k, Vector3(cx + 3.25, fy + 0.06, fz), 0.0, 2.35, 1.02, 2.15, I_BLUE, I_BLUE_LT, false)
		else:
			_shaded_balcony(k, Vector3(cx, fy + 0.06, fz), 0.0, 3.20, 1.08, 2.15, I_BLUE, I_BLUE_LT, false)
		# 좌측면(-X) 창 3개 + 우측면(+X) 계단과 겹치지 않는 창 1개
		for wz: float in [cz - 2.65, cz, cz + 2.65]:
			_recessed_win(k, Vector3(lx, wy, wz), PI * 0.5, 0.92, 1.14, I_BLUE_DARK, wz < cz + 0.5, {"depth": 0.22, "shutter_col": I_BLUE_LT})
		_recessed_win(k, Vector3(rx, wy, cz + 3.15), -PI * 0.5, 0.90, 1.10, I_BLUE_DARK, f == 0, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	# 1층 좌측·후면 창
	for wz: float in [cz - 1.2, cz + 2.2]:
		_recessed_win(k, Vector3(lx, y1 + 1.80, wz), PI * 0.5, 0.94, 1.16, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT})
	for wx: float in xs_inn:
		_recessed_win(k, Vector3(wx, y1 + 1.80, bz), PI, 0.96, 1.16, I_BLUE_DARK, wx != cx, {"depth": 0.22, "shutter_col": I_BLUE_LT})

	# 6) 옥상 전망 테라스: 덩굴 시렁 + 옥상 계단실 + 파란 물통 + 굴뚝 + 앞마당 화분·돌담 코너
	_vine_pergola(k, cx - 1.35, cz - 1.35, roof_y + 0.06, 5.2, 3.6, 2.35, 71, I_FLOWER_A)
	_white_mass(k, cx + 2.45, cz - 1.75, roof_y, 2.6, 2.6, 2.25, 0.32, I_WHITE)
	if k.lod == 0:
		_recessed_door(k, Vector3(cx + 1.15, roof_y + 0.06, cz - 1.75), PI * 0.5, 0.96, 2.02, I_WHITE, I_BLUE, false, false)
	_rooftop_water_barrel(k, Vector3(cx + 2.65, roof_y + 0.06, cz + 2.45), 0.78, 1.38, I_BLUE_LT, 0.48)
	_rooftop_laundry(k, Vector3(cx - 3.65, roof_y + 0.06, cz + 2.45), Vector3(cx + 0.65, roof_y + 0.06, cz + 2.45), 1.56, 97)
	if k.lod == 0:
		k.paint(I_WHITE, 0.94, 0.0, 0.12)
		k.cyl(0.30, 1.25, Vector3(cx - 3.85, roof_y + 0.62, cz + 3.45), "y", 10)
		k.paint(I_TERRACOTTA, 0.80, 0.0, 0.24)
		k.cone(0.40, 0.08, 0.26, Vector3(cx - 3.85, roof_y + 1.36, cz + 3.45), "y", 10)
		# 앞마당 좌측 낮은 자연석 돌담 코너 + 화분 + 볼라드등
		_stone_wall(k, Vector3(-6.75, base_y, -6.55), Vector3(-4.25, base_y, -6.55), 0.95)
		_stone_wall(k, Vector3(-6.75, base_y, -6.55), Vector3(-6.75, base_y, 6.55), 0.95)
		_clay_jar(k, Vector3(cx - 4.4, base_y, -4.85), 1.02, true)
		_clay_jar(k, Vector3(cx + 4.4, base_y, -4.85), 1.02, true)


# ==============================================================================
# B9-15. isle_hall_a
# 섬 작은 회관: 흰 회벽·자연석 모서리, 전면 3연 아치 포치·파란 대문, 개방 4면 아치 종탑(청동 종), 돌담 광장
# 터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~13.2m
# 특정 나라·종교 상징(십자가 등)을 배제한 순수 해안 마을 회관·종탑
# ==============================================================================
static func _isle_hall_a(k: MeshKit) -> void:
	var base_y: float = 0.16
	var plinth_h: float = 0.38
	var y1: float = base_y + plinth_h   # 0.54
	var h_hall: float = 4.45            # 본 회관 벽 높이
	var roof_y: float = y1 + h_hall     # 4.99
	var cx: float = -0.85
	var cz: float = 1.55
	var bw: float = 9.8
	var bd: float = 8.0
	var fz: float = cz - bd * 0.5       # -2.45
	var bz: float = cz + bd * 0.5       # +5.55

	# 1) 해안 석판 광장 + 자연석 기단
	k.paint(I_GROUND, 0.90, 0.0, 0.24)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.86, 0.0, 0.22)
		k.box(Vector3(12.8, 0.05, 12.8), Vector3(0.0, base_y + 0.025, 0.0), 0.0)
	k.paint(I_STONE, 0.90, 0.0, 0.34)
	k.box(Vector3(bw + 0.50, plinth_h, bd + 2.2), Vector3(cx, base_y + plinth_h * 0.5, cz - 0.8), 0.0)

	# 2) 흰 회벽 작은 회관 본체 + 전면 3연 아치 포치 + 낮은 테라코타 모임지붕
	_white_mass(k, cx, cz, y1, bw, bd, h_hall, 0.0, I_WHITE)
	# 전면 3연 아치 포치 (z = -4.25, 깊이 2.0m)
	_arch_arcade(k, Vector3(cx, y1, fz - 1.85), 0.0, 7.6, 3.85, 0.56, 3, I_WHITE, 0.54, 2.25)
	if k.lod < 2:
		# 포치 위 흰 파라펫 + 파란 장식 띠
		k.paint(I_WHITE, 0.94, 0.0, 0.10)
		k.box(Vector3(7.6, 0.58, 0.30), Vector3(cx, y1 + 3.85 + 0.29, fz - 1.98), 0.05 if k.lod == 0 else 0.0)
		k.paint(I_BLUE, 0.58, 0.0, 0.16)
		k.box(Vector3(7.72, 0.14, 0.36), Vector3(cx, y1 + 3.85 + 0.62, fz - 1.98), 0.0)
		# 네 모서리 자연석 모서리돌(코너 퀸)
		if k.lod == 0:
			k.paint(I_STONE_LT, 0.88, 0.0, 0.26)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					for qi: int in range(6):
						var qy: float = y1 + 0.40 + float(qi) * 0.72
						var qw: float = 0.46 if qi % 2 == 0 else 0.32
						var qd: float = 0.32 if qi % 2 == 0 else 0.46
						k.box(Vector3(qw, 0.32, qd), Vector3(cx + sx * (bw * 0.5 - 0.06), qy, cz + sz * (bd * 0.5 - 0.06)), 0.02)

	# 낮은 해안 테라코타 모임지붕 + 흰 굴뚝
	B.hip_roof(k, cx, cz, bw, bd, roof_y, 2.35, I_TERRACOTTA, I_WHITE, 0.46)
	k.paint(I_WHITE, 0.94, 0.0, 0.12)
	k.cyl(0.28, 1.35, Vector3(cx - 3.05, roof_y + 1.45, cz + 1.65), "y", 10 if k.lod == 0 else 6)
	if k.lod == 0:
		k.paint(I_TERRACOTTA, 0.80, 0.0, 0.24)
		k.cone(0.38, 0.08, 0.24, Vector3(cx - 3.05, roof_y + 2.24, cz + 1.65), "y", 10)

	# 3) 종탑 (우측 앞 코너, cx=4.25, cz=-1.65, 흰 회벽 + 4면 개방 아치 종루 + 청동 종 + 테라코타 사각 지붕)
	var tx: float = 4.25
	var tz: float = -1.65
	var tw: float = 2.95
	var shaft_top: float = 7.65
	var belfry_h: float = 2.75
	var belfry_top: float = shaft_top + belfry_h  # 10.40
	# 종탑 석조 기단 + 하부 흰 회벽 탑신
	k.paint(I_STONE, 0.90, 0.0, 0.34)
	k.box(Vector3(tw + 0.52, plinth_h, tw + 0.52), Vector3(tx, base_y + plinth_h * 0.5, tz), 0.0)
	k.paint(I_WHITE, 0.94, 0.0, 0.10)
	k.box(Vector3(tw, shaft_top - y1, tw), Vector3(tx, (y1 + shaft_top) * 0.5, tz), 0.06 if k.lod == 0 else 0.0)
	# 탑신 석재 허리띠 + 파란 장식 띠
	if k.lod < 2:
		k.paint(I_STONE_LT, 0.86, 0.0, 0.24)
		k.box(Vector3(tw + 0.26, 0.22, tw + 0.26), Vector3(tx, y1 + 3.85, tz), 0.02 if k.lod == 0 else 0.0)
		k.box(Vector3(tw + 0.34, 0.26, tw + 0.34), Vector3(tx, shaft_top, tz), 0.02 if k.lod == 0 else 0.0)
		k.paint(I_BLUE, 0.58, 0.0, 0.16)
		k.box(Vector3(tw + 0.22, 0.14, tw + 0.22), Vector3(tx, shaft_top - 0.20, tz), 0.0)

	# 4면 개방 아치 종루 (y = 7.65 ~ 10.40m): 네 모서리 기둥 + 4면 아치 상단 보 + 내부 청동 종!
	var pier_w: float = 0.56
	k.paint(I_WHITE, 0.94, 0.0, 0.10)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(pier_w, belfry_h, pier_w), Vector3(tx + sx * (tw * 0.5 - pier_w * 0.5), shaft_top + belfry_h * 0.5, tz + sz * (tw * 0.5 - pier_w * 0.5)), 0.02 if k.lod == 0 else 0.0)
	# 4면 아치 상단 스팬드럴 + 난간 턱
	var span_b: float = tw - pier_w * 2.0  # 1.83
	var arch_r: float = span_b * 0.48
	var spring_y: float = belfry_top - arch_r - 0.32
	for side_i: int in range(4):
		var ang: float = float(side_i) * PI * 0.5
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), Vector3(tx, 0.0, tz))
		var bfz: float = -tw * 0.5 + 0.24
		k.paint(I_WHITE, 0.94, 0.0, 0.10)
		# 하단 난간 턱
		k.box(Vector3(span_b + 0.06, 0.42, 0.44), Vector3(0.0, shaft_top + 0.26, bfz), 0.0)
		if k.lod >= 2:
			k.box(Vector3(span_b + 0.08, 0.48, 0.48), Vector3(0.0, belfry_top - 0.24, bfz), 0.0)
		else:
			var segs: int = 6 if k.lod == 0 else 3
			var rx_b: float = span_b * 0.5
			for sx: float in [-1.0, 1.0]:
				for s: int in range(segs):
					var a0: float = PI * 0.5 * float(s) / float(segs)
					var a1: float = PI * 0.5 * float(s + 1) / float(segs)
					var x0: float = sx * cos(a0) * rx_b
					var y0_a: float = spring_y + sin(a0) * arch_r
					var x1: float = sx * cos(a1) * rx_b
					var y1_a: float = spring_y + sin(a1) * arch_r
					var quad_p: Array = [
						Vector2(x0, y0_a), Vector2(x1, y1_a),
						Vector2(x1, belfry_top), Vector2(x0, belfry_top)
					]
					k.extrude(quad_p, bfz - 0.24, bfz + 0.24, 0.35)
		k.xf = bk

	# 종루 안쪽 목재 횡목 + 매달린 청동 종 (lathe) + 은은한 야간 내부 조명
	if k.lod < 2:
		k.wood(I_WOOD)
		k.box(Vector3(tw - 0.5, 0.20, 0.22), Vector3(tx, belfry_top - 0.58, tz), 0.0)
		k.brass()
		k.lathe([
			[0.0, 0.54], [0.18, 0.38], [0.64, 0.28], [0.88, 0.20], [0.98, 0.09]
		], Vector3(tx, shaft_top + 0.96, tz), "y", 12 if k.lod == 0 else 6, 0.85)
		if k.lod == 0:
			k.iron()
			k.ball(0.11, Vector3(tx, shaft_top + 0.94, tz), 6)
			k.glow(Color("#ffe2a0"), 0.58, true)
			k.ball(0.15, Vector3(tx, belfry_top - 0.82, tz), 6)

	# 종탑 처마 띠 + 낮은 테라코타 사각 모임지붕 + 순수 기하 청동 구체·원추 첨탑(종교 상징 배제)
	k.paint(I_STONE_LT, 0.86, 0.0, 0.22)
	k.box(Vector3(tw + 0.42, 0.22, tw + 0.42), Vector3(tx, belfry_top + 0.11, tz), 0.02 if k.lod == 0 else 0.0)
	B.hip_roof(k, tx, tz, tw + 0.12, tw + 0.12, belfry_top + 0.20, 1.65, I_TERRACOTTA, I_WHITE, 0.30)
	k.brass()
	k.cyl(0.055, 0.78, Vector3(tx, belfry_top + 2.16, tz), "y", 6)
	k.ball(0.20, Vector3(tx, belfry_top + 1.98, tz), 8 if k.lod == 0 else 5)
	if k.lod == 0:
		k.cone(0.11, 0.02, 0.36, Vector3(tx, belfry_top + 2.62, tz), "y", 8)
		# 한쪽으로 뻗은 해안 깃발형 풍향계 (십자 형태를 피한 비대칭 깃발)
		k.box(Vector3(0.46, 0.22, 0.035), Vector3(tx + 0.26, belfry_top + 2.34, tz), 0.0)

	# LOD 2 마무리
	if k.lod == 2:
		_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-3.6, base_y, -6.70), 0.95)
		_stone_wall(k, Vector3(2.2, base_y, -6.70), Vector3(6.75, base_y, -6.70), 0.95)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(7.6, 1.45, bd + 0.08), Vector3(cx, y1 + 2.25, cz), 0.0)
		return

	# 4) 회관 출입문 + 도형 현판 + 네 면 아치형 파란 덧문 창 + 종탑 창
	_recessed_door(k, Vector3(cx, y1, fz), 0.0, 1.68, 2.65, I_WHITE, I_BLUE, true, true)
	_regional_sign(k, Vector3(cx, y1 + 4.18, fz - 2.12), 0.0, 2.4, 0.46, I_BLUE, Color("#fff0c4"), true)
	for sx: float in [cx - 3.35, cx + 3.35]:
		_recessed_win(k, Vector3(sx, y1 + 2.18, fz), 0.0, 1.12, 1.55, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	# 후면(+Z) 창 3개 + 좌측(-X) 창 3개 + 우측(+X) 창 2개
	for wx: float in [cx - 3.15, cx, cx + 3.15]:
		_recessed_win(k, Vector3(wx, y1 + 2.18, bz), PI, 1.12, 1.55, I_BLUE_DARK, wx != cx, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	for wz: float in [cz - 2.35, cz + 0.15, cz + 2.65]:
		_recessed_win(k, Vector3(cx - bw * 0.5, y1 + 2.18, wz), PI * 0.5, 1.05, 1.52, I_BLUE_DARK, wz < cz + 1.0, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	for wz: float in [cz + 0.55, cz + 2.85]:
		_recessed_win(k, Vector3(cx + bw * 0.5, y1 + 2.18, wz), -PI * 0.5, 1.05, 1.52, I_BLUE_DARK, true, {"depth": 0.22, "shutter_col": I_BLUE_LT, "arch": true, "lintel_col": I_WHITE})
	# 종탑 전면·우측 작은 아치 창 + 파란 출입문
	_recessed_door(k, Vector3(tx, y1, tz - tw * 0.5), 0.0, 1.04, 2.15, I_WHITE, I_BLUE, true, true)
	_recessed_win(k, Vector3(tx, y1 + 5.15, tz - tw * 0.5), 0.0, 0.72, 1.12, I_BLUE_DARK, true, {"depth": 0.18, "arch": true, "lintel_col": I_WHITE})
	_recessed_win(k, Vector3(tx + tw * 0.5, y1 + 5.15, tz), -PI * 0.5, 0.72, 1.12, I_BLUE_DARK, true, {"depth": 0.18, "arch": true, "lintel_col": I_WHITE})
	_recessed_win(k, Vector3(tx + tw * 0.5, y1 + 2.15, tz), -PI * 0.5, 0.72, 1.12, I_BLUE_DARK, false, {"depth": 0.18, "arch": true, "lintel_col": I_WHITE})

	# 5) 광장 자연석 돌담 + 진입 계단 + 올리브풍 나무 + 벤치 + 등불
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-4.15, base_y, -6.70), 0.95)
	_stone_wall(k, Vector3(2.45, base_y, -6.70), Vector3(6.75, base_y, -6.70), 0.95)
	_stone_wall(k, Vector3(-6.75, base_y, -6.70), Vector3(-6.75, base_y, 6.75), 0.95)
	_stone_wall(k, Vector3(6.75, base_y, -6.70), Vector3(6.75, base_y, 6.75), 0.95)
	if k.lod == 0:
		k.paint(I_STONE_LT, 0.86, 0.0, 0.28)
		for st: int in range(2):
			k.box(Vector3(6.4 - float(st) * 0.3, 0.19, 0.90 - float(st) * 0.30), Vector3(cx, base_y + 0.095 + float(st) * 0.19, fz - 2.38 + float(st) * 0.15), 0.02)
		B.tree_organic(k, Vector3(-5.25, base_y, -4.95), 4.2, 1.55, 89, Color("#526e42"), Color("#688552"))
		B.bench_unit(k, Vector3(4.35, base_y + 0.04, -5.25), 0.0)
		_clay_jar(k, Vector3(cx - 3.6, base_y + 0.04, fz - 2.35), 0.98, true)
		_clay_jar(k, Vector3(cx + 3.6, base_y + 0.04, fz - 2.35), 0.98, true)
		for lx: float in [-4.05, 2.35]:
			k.iron()
			k.cyl(0.075, 1.48, Vector3(lx, base_y + 0.74, -6.55), "y", 7)
			k.glow(Color("#ffe2a0"), 0.76, true)
			k.box(Vector3(0.20, 0.28, 0.20), Vector3(lx, base_y + 1.60, -6.55), 0.02)
			k.iron()
			k.cone(0.20, 0.03, 0.14, Vector3(lx, base_y + 1.80, -6.55), "y", 6)
