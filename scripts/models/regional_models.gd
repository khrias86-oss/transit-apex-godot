class_name RegionalModels
extends RefCounted

# 땅마다 다른 집: 사막의 흙벽 집, 북극의 색색 나무집, 삼각주의 기와집. 터는 한 칸 16x16m 안, 앞은 -Z.

const ADOBE := Color("#c99a68")
const ADOBE_B := Color("#d9b48a")
const BEAM := Color("#6a4527")
const SNOW := Color("#eef3f6")


static func names() -> Array:
	return ["adobe_house_a", "adobe_house_b", "adobe_shop_a", "nordic_house_a", "nordic_house_b", "nordic_shop_a", "tile_house_a", "tile_house_b", "tile_shop_a"]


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
