class_name WayModels
extends RefCounted

# 길에 딸린 구조물: 터널 입구, 다리, 고속도로 가드레일과 표지판. 원점은 선로 바닥·노면 높이, 길은 z 방향.

const STONE := Color("#9a917f")
const CONC := Color("#a3a5a1")
const DARKNESS := Color("#050608")
const GREEN_STEEL := Color("#3f5a50")
const WIDE: Dictionary = {"tunnel_rail_1": 5.6, "tunnel_rail_2": 10.4, "tunnel_road": 9.0, "tunnel_highway": 15.2, "bridge_rail_1": 6.0, "bridge_rail_2": 10.6, "bridge_road": 9.0, "bridge_highway": 15.4}


static func names() -> Array:
	return WIDE.keys() + ["bridge_corner", "highway_barrier", "highway_sign"]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"tunnel_rail_1", "tunnel_rail_2": _tunnel(k, WIDE[id], true)
		"tunnel_road", "tunnel_highway": _tunnel(k, WIDE[id], false)
		"bridge_rail_1", "bridge_rail_2": _truss(k, WIDE[id])
		"bridge_road", "bridge_highway": _girder(k, WIDE[id])
		"bridge_corner": _corner(k)
		"highway_barrier": _barrier(k)
		"highway_sign": _sign(k)
	return k


# 입구가 -Z. z -6.4 ~ -2.4는 옹벽 사이의 트인 길, 그 뒤 6.4까지는 덮개가 있는 굴
static func _tunnel(k: MeshKit, w: float, stone: bool) -> void:
	var h: float = w * 0.5
	var face: Color = STONE if stone else CONC
	var top: float = 7.6
	# 옹벽: 앞으로 갈수록 낮아진다
	for s: float in [-1.0, 1.0]:
		k.paint(face, 0.86, 0.0, 0.5)
		var x0: float = s * (h + 0.05)
		var x1: float = s * (h + 0.85)
		var lo: float = minf(x0, x1)
		var hi: float = maxf(x0, x1)
		var a: Array = [Vector3(lo, -1.5, -10.4), Vector3(lo, 0.7, -10.4), Vector3(hi, 0.7, -10.4), Vector3(hi, -1.5, -10.4)]
		var b: Array = [Vector3(lo, -1.5, -2.4), Vector3(lo, 4.4, -2.4), Vector3(hi, 4.4, -2.4), Vector3(hi, -1.5, -2.4)]
		k.loft([a, b], true, true, true, 0.2)
		k.paint(face.lightened(0.12), 0.8, 0.0, 0.35)
		k.loft([[Vector3(lo - 0.08, 0.7, -10.5), Vector3(lo - 0.08, 0.95, -10.5), Vector3(hi + 0.08, 0.95, -10.5), Vector3(hi + 0.08, 0.7, -10.5)], [Vector3(lo - 0.08, 4.4, -2.4), Vector3(lo - 0.08, 4.65, -2.4), Vector3(hi + 0.08, 4.65, -2.4), Vector3(hi + 0.08, 4.4, -2.4)]], true, true, true, 0.2)
		# 굴 옆벽
		k.paint(face.darkened(0.2), 0.88, 0.0, 0.6)
		k.box(Vector3(1.0, 9.0, 8.8), Vector3(s * (h + 0.5), 2.9, 2.0), 0.0)
	# 바닥
	k.paint(Color("#6b665d") if stone else Color("#3b3d40"), 0.95, 0.0, 0.5)
	k.box(Vector3(w + 1.6, 0.4, 17.2), Vector3(0, -0.62 if stone else -0.28, -2.1), 0.0)
	# 앞벽: 아치(돌) 또는 네모(콘크리트) 구멍을 뺀 나머지를 세로 띠로 채운다
	var steps: int = [18, 9, 5][k.lod]
	var spring: float = 3.3 if stone else 5.9
	var rise: float = 3.0 if stone else 0.55
	k.paint(face, 0.86, 0.0, 0.45)
	for i: int in range(steps):
		var x0: float = -h + w * float(i) / float(steps)
		var x1: float = -h + w * float(i + 1) / float(steps)
		var y0: float = spring + rise * sqrt(maxf(0.0, 1.0 - pow(x0 / h, 2.0)))
		var y1: float = spring + rise * sqrt(maxf(0.0, 1.0 - pow(x1 / h, 2.0)))
		k.quad(Vector3(x1, y1, -2.4), Vector3(x1, top, -2.4), Vector3(x0, top, -2.4), Vector3(x0, y0, -2.4))
		# 아치 안쪽 천장
		k.quad(Vector3(x0, y0, -2.4), Vector3(x0, y0, 6.3), Vector3(x1, y1, 6.3), Vector3(x1, y1, -2.4))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.9, top + 1.5, 1.0), Vector3(s * (h + 0.95), (top - 1.5) * 0.5, -2.0), 0.05)
	# 처마돌과 난간
	k.paint(face.lightened(0.14), 0.8, 0.0, 0.3)
	k.box(Vector3(w + 4.4, 0.45, 1.5), Vector3(0, top + 0.1, -2.2), 0.06)
	k.box(Vector3(w + 4.0, 0.9, 0.4), Vector3(0, top + 0.7, -2.4), 0.04)
	# 덮개 위는 자갈 섞인 흙(풀빛이면 사막과 달에서 어색하다)
	k.paint(Color("#6f6a5e"), 0.95, 0.0, 0.4)
	k.box(Vector3(w + 2.0, 0.6, 8.6), Vector3(0, top - 0.1, 2.2), 0.0)
	# 덮개 뒤: 잘라 낸 산자락을 막는 돌담
	k.paint(face.darkened(0.08), 0.9, 0.0, 0.7)
	k.box(Vector3(w + 3.4, 2.4, 0.7), Vector3(0, top + 0.8, 6.0), 0.05)
	# 안쪽 끝의 어둠
	k.paint(DARKNESS, 1.0, 0.0, 0.0)
	k.quad(Vector3(h, -1.0, 6.2), Vector3(h, top, 6.2), Vector3(-h, top, 6.2), Vector3(-h, -1.0, 6.2))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 8.0, 7.6), Vector3(s * (h - 0.02), 2.6, 2.2), 0.0)
	if k.lod >= 2:
		return
	if stone:
		k.paint(face.lightened(0.2), 0.8, 0.0, 0.3)
		for i: int in range(13):
			var a: float = PI * float(i) / 12.0
			k.at(Vector3(cos(a) * (h + 0.1), spring + sin(a) * (rise + 0.2), -2.5), Vector3(0, 0, a - PI * 0.5))
			k.box(Vector3(0.66, 0.85 if i != 6 else 1.2, 0.35), Vector3.ZERO, 0.04)
			k.home()
	else:
		k.glow(Color("#ffd9a0"), 0.8)
		for z: float in [-1.0, 1.2, 3.4, 5.6]:
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.5, 0.12, 1.2), Vector3(s * w * 0.22, spring + rise * 0.8, z), 0.0)
		k.paint(Color("#d9a21b"), 0.6, 0.1, 0.2)
		k.box(Vector3(w, 0.35, 0.12), Vector3(0, spring + 0.1, -2.95), 0.0)


static func _pier(k: MeshKit, w: float, top: float) -> void:
	k.paint(CONC.darkened(0.08), 0.86, 0.0, 0.6)
	k.box(Vector3(w * 0.92, 0.9, 2.2), Vector3(0, top - 0.45, 0), 0.08)
	k.extrude([Vector2(-w * 0.36, -11.0), Vector2(w * 0.36, -11.0), Vector2(w * 0.28, top - 0.8), Vector2(-w * 0.28, top - 0.8)], -0.8, 0.8, 0.2)
	k.paint(CONC.darkened(0.3), 0.92, 0.0, 0.8)
	k.box(Vector3(w * 0.8, 1.6, 2.8), Vector3(0, -4.6, 0), 0.1)


static func _truss(k: MeshKit, w: float) -> void:
	var h: float = w * 0.5
	k.paint(CONC, 0.85, 0.0, 0.45)
	k.box(Vector3(w - 0.4, 0.5, 16.02), Vector3(0, -0.75, 0), 0.0)
	_pier(k, w, -1.6)
	k.paint(GREEN_STEEL, 0.5, 0.35, 0.5)
	for s: float in [-1.0, 1.0]:
		var x: float = s * h
		k.box(Vector3(0.5, 1.5, 16.02), Vector3(x, -0.7, 0), 0.0)
		k.box(Vector3(0.42, 0.5, 16.02), Vector3(x, 6.6, 0), 0.0)
		if k.lod < 2:
			for i: int in range(4):
				var z: float = -8.0 + float(i) * 4.0
				k.box(Vector3(0.3, 7.0, 0.3), Vector3(x, 3.1, z + 0.15), 0.0)
				var up: bool = i % 2 == 0
				k.tube([Vector3(x, 0.0 if up else 6.5, z), Vector3(x, 6.5 if up else 0.0, z + 4.0)], 0.17, 4)
	if k.lod < 2:
		for z: float in [-7.8, -4.0, 0.0, 4.0]:
			k.box(Vector3(w, 0.3, 0.3), Vector3(0, 6.75, z), 0.0)
		for i: int in range(2):
			k.tube([Vector3(-h, 6.75, -7.8 + float(i) * 8.0), Vector3(h, 6.75, -0.2 + float(i) * 8.0)], 0.09, 4)


static func _girder(k: MeshKit, w: float) -> void:
	k.paint(CONC, 0.85, 0.0, 0.4)
	k.box(Vector3(w + 0.8, 0.45, 16.02), Vector3(0, -0.42, 0), 0.0)
	k.paint(CONC.darkened(0.12), 0.86, 0.0, 0.5)
	var beams: int = 4 if w < 12.0 else 6
	for i: int in range(beams):
		k.box(Vector3(0.55, 1.5, 16.02), Vector3(-w * 0.4 + w * 0.8 * float(i) / float(beams - 1), -1.35, 0), 0.0)
	_pier(k, w, -2.1)
	k.paint(CONC.lightened(0.08), 0.8, 0.0, 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.35, 0.85, 16.02), Vector3(s * (w * 0.5 + 0.2), 0.2, 0), 0.0)
	if k.lod >= 2:
		return
	k.paint(Color("#b9bfc3"), 0.4, 0.6, 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.1, 0.12, 16.02), Vector3(s * (w * 0.5 + 0.2), 1.05, 0), 0.0)
		for i: int in range(8):
			k.box(Vector3(0.1, 0.5, 0.1), Vector3(s * (w * 0.5 + 0.2), 0.8, -7.0 + float(i) * 2.0), 0.0)


static func _corner(k: MeshKit) -> void:
	k.paint(CONC, 0.85, 0.0, 0.45)
	k.box(Vector3(16.02, 0.6, 16.02), Vector3(0, -0.78, 0), 0.0)
	_pier(k, 9.0, -1.0)
	if k.lod < 2:
		k.paint(CONC.darkened(0.12), 0.86, 0.0, 0.5)
		k.box(Vector3(14.0, 1.2, 1.2), Vector3(0, -1.6, 0), 0.05)
		k.box(Vector3(1.2, 1.2, 14.0), Vector3(0, -1.6, 0), 0.05)


static func _barrier(k: MeshKit) -> void:
	k.paint(CONC.lightened(0.06), 0.82, 0.0, 0.35)
	k.extrude([Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.12, 0.35), Vector2(0.09, 0.9), Vector2(-0.09, 0.9), Vector2(-0.12, 0.35)], -8.01, 8.01, 0.3)
	k.paint(Color("#b9bfc3"), 0.38, 0.65, 0.35)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.09, 0.34, 16.02), Vector3(s * 7.25, 0.62, 0), 0.0)
		if k.lod < 2:
			for i: int in range(8 if k.lod == 0 else 4):
				k.box(Vector3(0.12, 0.85, 0.14), Vector3(s * 7.33, 0.4, -7.0 + float(i) * (2.0 if k.lod == 0 else 4.0)), 0.0)


static func _sign(k: MeshKit) -> void:
	k.paint(Color("#a9b0b5"), 0.42, 0.65, 0.35)
	for s: float in [-1.0, 1.0]:
		k.cyl(0.2, 7.0, Vector3(s * 7.7, 3.4, 0), "y", 10)
	k.box(Vector3(15.6, 0.22, 0.22), Vector3(0, 6.9, 0), 0.0)
	k.box(Vector3(15.6, 0.22, 0.22), Vector3(0, 5.9, 0), 0.0)
	if k.lod < 2:
		for i: int in range(10):
			k.tube([Vector3(-7.5 + float(i) * 1.5, 5.9, 0), Vector3(-6.0 + float(i) * 1.5, 6.9, 0)], 0.05, 4)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#14683c"), 0.45, 0.05, 0.12)
		k.box(Vector3(5.2, 2.3, 0.12), Vector3(s * 3.8, 6.6, -s * 0.2), 0.03)
		k.paint(Color("#f0f2ef"), 0.5, 0.0, 0.1)
		k.box(Vector3(3.2, 0.28, 0.04), Vector3(s * 3.8 - 0.4, 7.05, -s * 0.28), 0.0)
		k.box(Vector3(2.2, 0.22, 0.04), Vector3(s * 3.8 - 0.9, 6.45, -s * 0.28), 0.0)
		k.box(Vector3(0.3, 0.9, 0.04), Vector3(s * 3.8 + 1.9, 6.5, -s * 0.28), 0.0)
