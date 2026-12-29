class_name StreetModels
extends RefCounted

# 거리의 배경: 시대별 승용차와 걷는 사람. 회사 색 자리(livery 1)에 차 색·옷 색이 들어간다. 앞은 -Z.

static func names() -> Array:
	return ["car_1950", "car_1950_van", "car_1975", "car_1975_taxi", "car_2000", "car_2000_suv", "car_2020", "walker_a", "walker_b"]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"car_1950": _car(k, 1.78, 4.6, 0.62, [[-2.30, 0.62], [-2.18, 0.92], [-0.95, 1.00], [-0.45, 1.52], [0.75, 1.56], [1.45, 1.05], [2.25, 0.92], [2.30, 0.60]], true, false)
		"car_1950_van": _car(k, 1.85, 4.7, 0.62, [[-2.35, 0.62], [-2.25, 1.00], [-1.30, 1.08], [-0.95, 1.95], [2.25, 2.0], [2.35, 0.62]], true, false)
		"car_1975": _car(k, 1.76, 4.4, 0.52, [[-2.20, 0.50], [-2.18, 0.80], [-0.85, 0.88], [-0.25, 1.36], [0.95, 1.36], [1.40, 0.92], [2.18, 0.88], [2.20, 0.50]], false, false)
		"car_1975_taxi": _car(k, 1.76, 4.4, 0.52, [[-2.20, 0.50], [-2.18, 0.80], [-0.85, 0.88], [-0.25, 1.36], [0.95, 1.36], [1.40, 0.92], [2.18, 0.88], [2.20, 0.50]], false, true)
		"car_2000": _car(k, 1.80, 4.4, 0.50, [[-2.20, 0.46], [-2.12, 0.72], [-1.05, 0.95], [-0.20, 1.44], [0.95, 1.44], [1.75, 1.05], [2.16, 0.98], [2.20, 0.46]], false, false)
		"car_2000_suv": _car(k, 1.92, 4.7, 0.62, [[-2.35, 0.56], [-2.28, 0.98], [-1.10, 1.10], [-0.45, 1.74], [2.05, 1.74], [2.32, 1.10], [2.35, 0.56]], false, false)
		"car_2020": _car(k, 1.86, 4.5, 0.48, [[-2.25, 0.44], [-2.10, 0.72], [-1.00, 1.02], [-0.10, 1.46], [0.90, 1.42], [2.05, 1.02], [2.25, 0.86], [2.25, 0.44]], false, false)
		"walker_a": _walker(k, false)
		"walker_b": _walker(k, true)
	return k


# line: 옆에서 본 윗선 [z, 높이]. 차체를 세로로 잇고 유리와 바퀴를 붙인다
static func _car(k: MeshKit, w: float, _l: float, sill: float, line: Array, chrome: bool, taxi: bool) -> void:
	var h: float = w * 0.5
	var rings: Array = []
	for p: Array in line:
		var y: float = p[1]
		var low: float = minf(sill, y - 0.08)
		var tuck: float = 0.80 if y > 1.15 else 1.0
		rings.append([Vector3(-h * 0.94, 0.26, p[0]), Vector3(-h, low, p[0]), Vector3(-h * lerpf(1.0, tuck, 0.5), minf(y, 0.95), p[0]), Vector3(-h * tuck * 0.92, y, p[0]), Vector3(h * tuck * 0.92, y, p[0]), Vector3(h * lerpf(1.0, tuck, 0.5), minf(y, 0.95), p[0]), Vector3(h, low, p[0]), Vector3(h * 0.94, 0.26, p[0])])
	if taxi:
		k.paint(Color("#d9a521"), 0.3, 0.05, 0.15)
	else:
		k.livery(1, 0.28, 0.08, 0.15)
	k.loft(rings, true, true, true, 0.75)
	# 유리: 지붕 아래 옆창과 앞뒤창
	var roof: Array = line.filter(func(p: Array) -> bool: return float(p[1]) > 1.2)
	var z0: float = roof[0][0]
	var z1: float = roof[-1][0]
	var top: float = roof[0][1]
	k.lit_glass()
	k.box(Vector3(w * 0.90, top - 1.08, z1 - z0 - 0.05), Vector3(0, (top + 1.0) * 0.5 - 0.02, (z0 + z1) * 0.5), 0.0)
	# 앞유리와 뒷유리: 지붕으로 올라가는 비탈에 얹는다
	var first: int = line.find(roof[0])
	var last: int = line.find(roof[-1])
	for pair: Array in [[line[first - 1], line[first]], [line[last], line[mini(last + 1, line.size() - 1)]]]:
		var dz: float = float(pair[1][0]) - float(pair[0][0])
		var dy: float = float(pair[1][1]) - float(pair[0][1])
		if absf(dy) < 0.2:
			continue
		var size: float = Vector2(dz, dy).length()
		k.at(Vector3(0, (float(pair[0][1]) + float(pair[1][1])) * 0.5 + 0.012, (float(pair[0][0]) + float(pair[1][0])) * 0.5 - signf(dy) * absf(dy) / size * 0.012), Vector3(atan2(-dy, dz), 0, 0))
		k.box(Vector3(w * 0.68, 0.03, minf(size * 0.84, 0.9)), Vector3.ZERO, 0.0)
		k.home()
	if k.lod >= 2:
		return
	k.rubber()
	for z: float in [line[0][0] + 0.85, line[-1][0] - 0.85]:
		for s: float in [-1.0, 1.0]:
			k.cyl(0.32, 0.22, Vector3(s * (h - 0.06), 0.32, z), "x", 12)
	if k.lod == 0:
		k.paint(Color("#b9bfc3"), 0.25, 0.9, 0.1)
		for z: float in [line[0][0] + 0.85, line[-1][0] - 0.85]:
			for s: float in [-1.0, 1.0]:
				k.cyl(0.18, 0.24, Vector3(s * (h - 0.055), 0.32, z), "x", 10)
		if chrome:
			k.box(Vector3(w * 0.96, 0.13, 0.14), Vector3(0, 0.48, float(line[0][0]) - 0.05), 0.03)
			k.box(Vector3(w * 0.96, 0.13, 0.14), Vector3(0, 0.48, float(line[-1][0]) + 0.05), 0.03)
	k.glow(Color("#fff2cf"), 0.9, true)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.3, 0.16, 0.06), Vector3(s * h * 0.68, 0.68, float(line[0][0]) - 0.01), 0.0)
	k.glow(Color("#ff2a1c"), 0.7, true)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.28, 0.14, 0.06), Vector3(s * h * 0.7, 0.72, float(line[-1][0]) + 0.01), 0.0)
	if taxi:
		k.glow(Color("#ffe08a"), 0.8, true)
		k.box(Vector3(0.6, 0.18, 0.22), Vector3(0, 1.46, 0.3), 0.0)


static func _walker(k: MeshKit, coat: bool) -> void:
	k.paint(Color("#2c3140") if not coat else Color("#4a4038"), 0.85, 0.0, 0.1)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.1, 0.42, 0), Vector3(s * 0.32, 0, 0))
		k.box(Vector3(0.15, 0.88, 0.18), Vector3.ZERO, 0.0)
		k.home()
	k.livery(1, 0.85, 0.0, 0.1)
	k.lathe([[0.62 if coat else 0.80, 0.24 if coat else 0.18], [1.1, 0.19], [1.42, 0.23], [1.5, 0.1]], Vector3.ZERO, "y", 8, 0.8)
	for s: float in ([-1.0, 1.0] if k.lod < 2 else []):
		k.at(Vector3(s * 0.27, 1.12, 0), Vector3(-s * 0.4, 0, s * 0.08))
		k.box(Vector3(0.1, 0.62, 0.12), Vector3.ZERO, 0.0)
		k.home()
	k.paint(Color("#d9ab86"), 0.7, 0.0, 0.05)
	k.ball(0.125, Vector3(0, 1.64, 0), 8, Vector3(0.9, 1.15, 1.0))
	k.paint(Color("#2a211c") if not coat else Color("#5b3a24"), 0.8, 0.0, 0.1)
	k.ball(0.135, Vector3(0, 1.70, 0.02), 8, Vector3(0.95, 0.85, 1.0))
