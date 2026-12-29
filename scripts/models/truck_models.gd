class_name TruckModels
extends RefCounted

# 짐에 맞춘 트럭. 운전석(시대 셋)과 적재함(짐 종류 열둘)을 조합한다. 이름: truck_<50|75|00>_<적재함>
# 좌표는 미터, 앞이 -Z. 운전석과 차대는 도로 차량 모형의 부품을 그대로 쓴다.

const _P := preload("res://scripts/models/road_models_3.gd")
const CABS: Array = ["50", "75", "00"]
const BODIES: Array = ["coal", "ore", "stone", "tank", "logs", "steel", "stock", "bulk", "box", "reefer", "container", "cars"]


static func names() -> Array:
	var out: Array = []
	for c: String in CABS:
		for b: String in BODIES:
			out.append("truck_%s_%s" % [c, b])
	return out + ["truck_dock_1950", "truck_dock_2000"]


static func build(id: String, lod: int) -> MeshKit:
	var p: PackedStringArray = id.split("_")
	var k := MeshKit.new(lod)
	if p[1] == "dock":
		_dock(k, p[2] == "2000")
		return k
	var bed: Array = _front(k, p[1])
	var z0: float = bed[0]
	var z1: float = bed[1]
	var y: float = bed[2]
	match p[2]:
		"coal": _dump(k, z0, z1, y, Color("#17181b"))
		"ore": _dump(k, z0, z1, y, Color("#74391f"))
		"stone": _dump(k, z0, z1, y, Color("#969187"))
		"tank": _tank(k, z0, z1, y, p[1])
		"logs": _logs(k, z0, z1, y)
		"steel": _steel(k, z0, z1, y)
		"stock": _stock(k, z0, z1, y)
		"bulk": _bulk(k, z0, z1, y)
		"box": _box(k, z0, z1, y, false)
		"reefer": _box(k, z0, z1, y, true)
		"container": _container(k, z0, z1, y)
		"cars": _cars(k, z0, z1, y)
	for s: float in [-1.0, 1.0]:
		RoadModels.taillight(k, Vector3(s * 0.94, y - 0.16, z1 + 0.04), 0.2, 0.14, p[1] == "50")
	return k


# 운전석, 차대, 바퀴. [적재함 앞, 뒤, 바닥 높이]
static func _front(k: MeshKit, era: String) -> Array:
	if era == "50":
		RoadModels.road_axle(k, 1.08, -2.35, 0.46, 0.24, false, "vintage")
		RoadModels.road_axle(k, 1.16, 1.98, 0.48, 0.24, true, "vintage")
		_P.truck_chassis(k, -3.55, 3.72, 0.78, -0.05, [1.98], 1.18)
		_P.cab_1950(k, -3.72, -2.35)
		return [-0.62, 3.78, 1.06]
	var style: String = "classic" if era == "75" else "modern"
	RoadModels.road_axle(k, 1.2, -3.65, 0.50, 0.28, false, style)
	RoadModels.road_axle(k, 1.23, 2.05, 0.50, 0.26, true, style)
	RoadModels.road_axle(k, 1.23, 3.35, 0.50, 0.26, true, style)
	_P.truck_chassis(k, -4.95, 5.05, 0.86, -0.75, [2.05, 3.35], 1.24)
	if era == "75":
		_P.cab_1975(k, -4.92, 2.60, -3.65)
	else:
		_P.cab_2000(k, -5.20, 2.35, -3.65, 2.95)
	return [-2.15, 5.2, 1.14]


static func _floor(k: MeshKit, z0: float, z1: float, y: float, wooden: bool) -> void:
	k.iron()
	k.box(Vector3(2.44, 0.13, z1 - z0), Vector3(0, y - 0.05, (z0 + z1) * 0.5), 0.015)
	if wooden:
		k.wood(Color("#7c5a38"))
		k.box(Vector3(2.3, 0.05, z1 - z0 - 0.1), Vector3(0, y + 0.03, (z0 + z1) * 0.5), 0.0)


# 덤프: 갈비뼈가 있는 철제 적재함에 수북한 짐
static func _dump(k: MeshKit, z0: float, z1: float, y: float, load_col: Color) -> void:
	var h: float = 1.18
	var zc: float = (z0 + z1) * 0.5
	var len: float = z1 - z0
	k.iron()
	k.box(Vector3(1.0, 0.2, len - 0.4), Vector3(0, y - 0.02, zc), 0.02)
	k.livery(1, 0.5, 0.15, 0.6)
	k.box(Vector3(2.36, 0.09, len), Vector3(0, y + 0.14, zc), 0.01)
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.5, 0.15, 0.6)
		k.box(Vector3(0.07, h, len), Vector3(s * 1.2, y + 0.16 + h * 0.5, zc), 0.01)
		k.box(Vector3(0.14, 0.12, len + 0.04), Vector3(s * 1.22, y + 0.18 + h, zc), 0.02)
		if k.lod < 2:
			k.livery(1, 0.55, 0.15, 0.65, 0.85)
			var n: int = 5 if len < 5.0 else 8
			for i: int in range(n):
				k.box(Vector3(0.09, h - 0.02, 0.1), Vector3(s * 1.27, y + 0.16 + h * 0.5, lerpf(z0 + 0.12, z1 - 0.12, float(i) / float(n - 1))), 0.01)
	k.livery(1, 0.5, 0.15, 0.6)
	k.box(Vector3(2.36, h + 0.34, 0.08), Vector3(0, y + 0.33 + h * 0.5, z0), 0.01)
	k.box(Vector3(2.4, 0.07, 0.85), Vector3(0, y + 0.52 + h, z0 - 0.38), 0.015)
	k.box(Vector3(2.36, h - 0.06, 0.08), Vector3(0, y + 0.13 + h * 0.5, z1 - 0.02), 0.01)
	if k.lod == 0:
		k.steel()
		k.cyl(0.05, 2.62, Vector3(0, y + 0.14 + h, z1 + 0.03), "x", 10)
		k.cyl(0.09, 1.0, Vector3(0, y + 0.5, z0 - 0.14), "y", 12)
	# 짐: 가운데가 높은 더미와 흩어진 덩어리
	k.paint(load_col, 0.95, 0.0, 0.3)
	var top: float = y + h - 0.12
	var steps: int = 9 if k.lod == 0 else 5
	var rings: Array = []
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var hump: float = pow(sin(clampf(t, 0.03, 0.97) * PI), 0.45) * (0.42 + 0.07 * sin(t * 17.0))
		var z: float = lerpf(z0 + 0.06, z1 - 0.08, t)
		rings.append([Vector3(-1.16, top - 0.3, z), Vector3(-1.16, top, z), Vector3(-0.62, top + hump * 0.72, z), Vector3(0.05, top + hump, z), Vector3(0.66, top + hump * 0.66, z), Vector3(1.16, top, z), Vector3(1.16, top - 0.3, z)])
	k.loft(rings, true, true, true, 0.4)
	if k.lod < 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for _i: int in range(46 if k.lod == 0 else 14):
			var t: float = rng.randf_range(0.1, 0.9)
			var x: float = rng.randf_range(-0.95, 0.95)
			k.paint(load_col * rng.randf_range(0.8, 1.25), 0.95, 0.0, 0.2)
			var r: float = rng.randf_range(0.07, 0.17)
			k.box(Vector3(r * 1.6, r * 1.2, r * 1.4), Vector3(x, top + (1.0 - absf(x) * 0.8) * 0.42 * pow(sin(t * PI), 0.45), lerpf(z0, z1, t)), r * 0.3)


# 탱크로리: 타원 탱크, 점검 통로, 호스함
static func _tank(k: MeshKit, z0: float, z1: float, y: float, era: String) -> void:
	var zc: float = (z0 + z1) * 0.5
	var r: float = 1.02
	var yc: float = y + 1.0
	k.iron()
	k.box(Vector3(1.1, 0.24, z1 - z0 - 0.2), Vector3(0, y + 0.02, zc), 0.02)
	if era == "50":
		k.livery(1, 0.28, 0.2, 0.3)
	else:
		k.paint(Color("#c3c8cc"), 0.16, 0.95, 0.12)
	var n: int = 30 if k.lod == 0 else (18 if k.lod == 1 else 10)
	var rings: Array = []
	for q: Array in [[0.0, 0.70], [0.10, 0.93], [0.28, 1.0], [-0.28, 1.0], [-0.10, 0.93], [0.0, 0.70]]:
		var z: float = (z0 + 0.1 if rings.size() < 3 else z1 - 0.08) + float(q[0])
		var ring: Array = []
		for i: int in range(n):
			var a: float = TAU * float(i) / float(n)
			ring.append(Vector3(cos(a) * r * 1.17 * float(q[1]), yc + sin(a) * r * 0.92 * float(q[1]), z))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.8)
	if k.lod >= 2:
		return
	k.steel()
	for i: int in range(4):
		var z: float = lerpf(z0 + 0.75, z1 - 0.75, float(i) / 3.0)
		var hoop: Array = []
		for j: int in range(n + 1):
			var a: float = TAU * float(j) / float(n)
			hoop.append(Vector3(cos(a) * (r * 1.17 + 0.012), yc + sin(a) * (r * 0.92 + 0.012), z))
		k.tube(hoop, 0.022, 5)
	# 회사색 띠
	k.livery(1, 0.35, 0.1, 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.03, 0.34, z1 - z0 - 1.1), Vector3(s * (r * 1.17 + 0.004), yc, zc), 0.01)
	k.iron()
	k.box(Vector3(0.62, 0.05, z1 - z0 - 0.9), Vector3(0, yc + r * 0.92 + 0.06, zc), 0.01)
	if k.lod == 0:
		k.steel()
		for i: int in range(3):
			k.cyl(0.24, 0.16, Vector3(0, yc + r * 0.92 + 0.12, lerpf(z0 + 1.1, z1 - 1.1, float(i) / 2.0)), "y", 16, 0.02)
		for s: float in [-0.34, 0.34]:
			k.tube([Vector3(s, yc + 0.98, z0 + 0.6), Vector3(s, yc + 1.32, z0 + 0.7), Vector3(s, yc + 1.32, z1 - 0.7), Vector3(s, yc + 0.98, z1 - 0.6)], 0.018, 6)
		for ry: float in [0.0, 0.32, 0.64, 0.96, 1.28, 1.6]:
			k.box(Vector3(0.42, 0.03, 0.04), Vector3(0.52, y + 0.3 + ry, z1 + 0.05), 0.0)
		for s: float in [0.32, 0.72]:
			k.box(Vector3(0.03, 1.75, 0.04), Vector3(s, y + 1.12, z1 + 0.05), 0.0)
	k.livery(1, 0.4, 0.15, 0.4, 0.8)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.3, 0.34, 1.5), Vector3(s * 1.05, y - 0.02, zc - 0.7), 0.03)


static func _bunk(k: MeshKit, z0: float, z1: float, y: float, n: int, h: float) -> void:
	k.iron()
	for i: int in range(n):
		var z: float = lerpf(z0 + 0.55, z1 - 0.55, float(i) / float(n - 1))
		k.box(Vector3(2.42, 0.16, 0.18), Vector3(0, y + 0.1, z), 0.02)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.1, h, 0.12), Vector3(s * 1.17, y + 0.1 + h * 0.5, z), 0.015)


static func _logs(k: MeshKit, z0: float, z1: float, y: float) -> void:
	_floor(k, z0, z1, y, false)
	_bunk(k, z0, z1, y, 2 if z1 - z0 < 5.0 else 3, 1.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var r: float = 0.19
	var rows: Array = [6, 5, 6, 5] if k.lod < 2 else [3, 3]
	if k.lod >= 2:
		r = 0.36
	for j: int in range(rows.size()):
		for i: int in range(rows[j]):
			var x: float = (float(i) - float(rows[j] - 1) * 0.5) * r * 2.0
			var rr: float = r * rng.randf_range(0.86, 1.0)
			var off: float = rng.randf_range(-0.12, 0.12)
			var at := Vector3(x, y + 0.2 + r + float(j) * r * 1.74, (z0 + z1) * 0.5 + off)
			k.wood(Color("#5a3d26") * rng.randf_range(0.85, 1.2))
			k.cyl(rr, z1 - z0 + 0.1, at, "z", 14 if k.lod == 0 else 7)
			if k.lod < 2:
				k.wood(Color("#cfa673"))
				for e: float in [-1.0, 1.0]:
					k.cyl(rr * 0.88, 0.02, at + Vector3(0, 0, e * ((z1 - z0 + 0.1) * 0.5 + 0.006)), "z", 12 if k.lod == 0 else 7)


static func _steel(k: MeshKit, z0: float, z1: float, y: float) -> void:
	_floor(k, z0, z1, y, true)
	k.iron()
	k.box(Vector3(2.4, 1.2, 0.08), Vector3(0, y + 0.62, z0 + 0.05), 0.01)
	# 강판 두루마리: 가운데가 빈 고리
	var n: int = 2 if z1 - z0 < 5.0 else 4
	for i: int in range(n):
		var z: float = lerpf(z0 + 1.0, z1 - 0.95, float(i) / float(maxi(1, n - 1)))
		k.wood(Color("#8a6a45"))
		for d: float in [-0.52, 0.52]:
			k.box(Vector3(1.6, 0.16, 0.16), Vector3(0, y + 0.13, z + d), 0.02)
		k.paint(Color("#a4aab0"), 0.24, 0.95, 0.2)
		k.lathe([[-0.72, 0.28], [-0.72, 0.70], [-0.70, 0.72], [0.70, 0.72], [0.72, 0.70], [0.72, 0.28], [-0.72, 0.28]], Vector3(0, y + 0.92, z), "x", 32 if k.lod == 0 else 14, 0.6, false)
		if k.lod == 0:
			k.paint(Color("#2a2c2f"), 0.6, 0.3)
			for x: float in [-0.36, 0.36]:
				k.lathe([[-0.03, 0.722], [-0.03, 0.732], [0.03, 0.732], [0.03, 0.722]], Vector3(x, y + 0.92, z), "x", 32, 0.6, false)


# 가축차: 널빤지 사이로 틈이 보이는 옆벽
static func _stock(k: MeshKit, z0: float, z1: float, y: float) -> void:
	_floor(k, z0, z1, y, true)
	var zc: float = (z0 + z1) * 0.5
	var h: float = 2.2
	if k.lod >= 2:
		k.wood(Color("#8b6b48"))
		k.box(Vector3(2.4, h, z1 - z0), Vector3(0, y + h * 0.5, zc), 0.0)
		return
	k.paint(Color("#1a1613"), 0.95)
	k.box(Vector3(2.16, h - 0.25, z1 - z0 - 0.2), Vector3(0, y + h * 0.5, zc), 0.0)
	for i: int in range(9):
		k.wood(Color("#94724c") * (0.9 + 0.05 * float(i % 4)))
		var yy: float = y + 0.18 + float(i) * 0.235
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.045, 0.15, z1 - z0), Vector3(s * 1.17, yy, zc), 0.008)
		for z: float in [z0, z1]:
			k.box(Vector3(2.36, 0.15, 0.045), Vector3(0, yy, z), 0.008)
	k.livery(1, 0.5, 0.2, 0.5)
	var n: int = 5 if z1 - z0 < 5.0 else 7
	for i: int in range(n):
		var z: float = lerpf(z0 + 0.03, z1 - 0.03, float(i) / float(n - 1))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, h, 0.08), Vector3(s * 1.21, y + h * 0.5, z), 0.01)
	k.box(Vector3(2.5, 0.09, z1 - z0 + 0.08), Vector3(0, y + h + 0.04, zc), 0.03)


# 시멘트·곡물: 아래로 모이는 깔때기 셋이 달린 압력 탱크
static func _bulk(k: MeshKit, z0: float, z1: float, y: float) -> void:
	var zc: float = (z0 + z1) * 0.5
	var r: float = 1.12
	var yc: float = y + 1.36
	var n: int = 26 if k.lod == 0 else (16 if k.lod == 1 else 9)
	k.paint(Color("#d9dbd8"), 0.34, 0.35, 0.45)
	k.lathe([[z0 - zc + 0.05, 0.0], [z0 - zc + 0.14, r * 0.72], [z0 - zc + 0.5, r], [z1 - zc - 0.5, r], [z1 - zc - 0.14, r * 0.72], [z1 - zc - 0.05, 0.0]], Vector3(0, yc, zc), "z", n, 0.7, false)
	var c: int = 2 if z1 - z0 < 5.0 else 3
	for i: int in range(c):
		var z: float = lerpf(z0 + 1.15, z1 - 1.15, float(i) / float(c - 1))
		k.paint(Color("#cfd1ce"), 0.36, 0.35, 0.5)
		k.cone(0.2, 1.02, 0.95, Vector3(0, yc - 1.02, z), "y", n)
		if k.lod == 0:
			k.steel()
			k.cyl(0.26, 0.14, Vector3(0, yc + r + 0.05, z), "y", 16, 0.02)
	k.iron()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.12, 0.2, z1 - z0), Vector3(s * 0.9, y + 0.05, zc), 0.02)
		if k.lod < 2:
			for z: float in [z0 + 0.35, zc, z1 - 0.35]:
				k.box(Vector3(0.08, 1.0, 0.1), Vector3(s * 0.95, y + 0.55, z), 0.01)
	k.livery(1, 0.4, 0.1, 0.35)
	if k.lod < 2:
		for z: float in [z0 + 0.75, z1 - 0.75]:
			k.lathe([[-0.16, r + 0.004], [-0.16, r + 0.012], [0.16, r + 0.012], [0.16, r + 0.004]], Vector3(0, yc, z), "z", n, 0.6, false)
	k.steel()
	k.tube([Vector3(0, y + 0.02, z0 + 0.7), Vector3(0, y + 0.02, z1 + 0.05)], 0.07, 8)


static func _box(k: MeshKit, z0: float, z1: float, y: float, cold: bool) -> void:
	_floor(k, z0, z1, y, false)
	var h: float = 2.46
	var zc: float = (z0 + z1) * 0.5
	var len: float = z1 - z0
	if cold:
		k.paint(Color("#eef1f3"), 0.28, 0.05, 0.2)
	else:
		k.livery(1, 0.42, 0.05, 0.35)
	k.box(Vector3(2.46, h, len), Vector3(0, y + 0.02 + h * 0.5, zc), 0.05)
	if k.lod >= 2:
		return
	k.paint(Color("#b6bbc0"), 0.3, 0.9, 0.2)
	for s: float in [-1.0, 1.0]:
		for yy: float in [y + 0.06, y + h]:
			k.box(Vector3(0.05, 0.08, len + 0.02), Vector3(s * 1.225, yy, zc), 0.01)
		for z: float in [z0 + 0.02, z1 - 0.02]:
			k.box(Vector3(0.06, h, 0.07), Vector3(s * 1.225, y + h * 0.5, z), 0.01)
		if not cold and k.lod == 0:
			k.livery(1, 0.45, 0.05, 0.4, 0.9)
			for i: int in range(int(len / 0.42)):
				k.box(Vector3(0.02, h - 0.2, 0.05), Vector3(s * 1.236, y + h * 0.5, z0 + 0.3 + float(i) * 0.42), 0.006)
			k.paint(Color("#b6bbc0"), 0.3, 0.9, 0.2)
	if cold:
		k.livery(1, 0.35, 0.05, 0.2)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.012, 0.3, len - 0.3), Vector3(s * 1.235, y + 0.62, zc), 0.0)
		k.paint(Color("#dfe4e8"), 0.35, 0.2, 0.3)
		k.box(Vector3(1.7, 0.92, 0.42), Vector3(0, y + h - 0.4, z0 - 0.2), 0.08)
		k.paint(Color("#22262a"), 0.6, 0.3)
		k.box(Vector3(1.3, 0.5, 0.03), Vector3(0, y + h - 0.42, z0 - 0.42), 0.01)
	_P.rear_cargo_doors(k, z1 + 0.01, 2.36, y + 0.08, y + h - 0.02)


static func _container(k: MeshKit, z0: float, z1: float, y: float) -> void:
	_floor(k, z0, z1, y, false)
	k.steel()
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			for z: float in [z0 + 0.2, z1 - 0.2]:
				k.box(Vector3(0.18, 0.1, 0.18), Vector3(s * 1.1, y + 0.05, z), 0.01)
	RailCars.container(k, Vector3(0, y + 0.1, (z0 + z1) * 0.5), minf(6.06, z1 - z0 - 0.1), Color("#2f6f8f"))


# 자동차 운반차: 두 층 선반
static func _cars(k: MeshKit, z0: float, z1: float, y: float) -> void:
	_floor(k, z0, z1, y, false)
	k.livery(1, 0.42, 0.3, 0.4)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, 0.12, z1 - z0), Vector3(s * 1.2, y + 1.86, (z0 + z1) * 0.5), 0.02)
		for z: float in [z0 + 0.1, (z0 + z1) * 0.5, z1 - 0.1]:
			k.box(Vector3(0.09, 1.9, 0.12), Vector3(s * 1.2, y + 0.95, z), 0.02)
		if k.lod == 0:
			k.tube([Vector3(s * 1.2, y + 0.1, z0 + 0.1), Vector3(s * 1.2, y + 1.8, (z0 + z1) * 0.5)], 0.03, 6)
			k.tube([Vector3(s * 1.2, y + 1.8, (z0 + z1) * 0.5), Vector3(s * 1.2, y + 0.1, z1 - 0.1)], 0.03, 6)
	k.iron()
	for s: float in [-0.72, 0.72]:
		k.box(Vector3(0.5, 0.06, z1 - z0), Vector3(s, y + 1.86, (z0 + z1) * 0.5), 0.01)
	var tones: Array = [Color("#a83232"), Color("#e6e8ea"), Color("#2c4c7c"), Color("#3a3d40")]
	var n: int = 1 if z1 - z0 < 5.0 else 2
	for j: int in range(2):
		for i: int in range(n):
			RailCars.small_car(k, Vector3(0, y + 0.06 + float(j) * 1.84, (z0 + z1) * 0.5 if n == 1 else lerpf(z0 + 2.15, z1 - 1.75, float(i))), tones[j * 2 + i])


# 화물 터미널: 트럭이 뒤를 대는 높은 상하차장. 길이 14m(Z), 도로 쪽이 -X
static func _dock(k: MeshKit, modern: bool) -> void:
	k.paint(Color("#a5a39c"), 0.9, 0.0, 0.5)
	k.box(Vector3(4.6, 1.1, 13.6), Vector3(0.4, 0.55, 0), 0.03)
	k.paint(Color("#d8b13a"), 0.6, 0.0, 0.5)
	k.box(Vector3(0.05, 0.16, 13.6), Vector3(-1.92, 1.0, 0), 0.0)
	if modern:
		k.paint(Color("#c9ced2"), 0.4, 0.5, 0.3)
		k.box(Vector3(2.9, 4.0, 13.4), Vector3(1.25, 3.1, 0), 0.03)
		k.livery(1, 0.4, 0.1, 0.2)
		k.box(Vector3(2.96, 0.6, 13.46), Vector3(1.25, 4.75, 0), 0.02)
	else:
		k.paint(Color("#8c4a35"), 0.9, 0.0, 0.5)
		k.box(Vector3(2.7, 3.5, 13.2), Vector3(1.35, 2.85, 0), 0.02)
		k.paint(Color("#4c5257"), 0.7, 0.2, 0.5)
		k.extrude([Vector2(2.95, 4.55), Vector2(1.35, 5.6), Vector2(-0.25, 4.55)], -6.9, 6.9, 0.3)
	# 앞으로 내민 지붕과 기둥
	k.livery(1, 0.5, 0.2, 0.4)
	k.box(Vector3(2.4, 0.12, 13.6), Vector3(-1.15, 4.35, 0), 0.03)
	k.iron()
	for i: int in range(4):
		var z: float = -6.4 + 4.27 * float(i)
		k.box(Vector3(0.14, 3.25, 0.14), Vector3(-1.75, 2.72, z), 0.02)
	# 셔터 문과 완충 고무
	for i: int in range(3):
		var z: float = -4.3 + 4.3 * float(i)
		k.paint(Color("#5d666e") if not modern else Color("#eceff1"), 0.5, 0.5, 0.4)
		k.box(Vector3(0.08, 2.6, 2.7), Vector3(-0.04 if not modern else -0.22, 2.42, z), 0.01)
		if k.lod == 0:
			k.paint(Color("#3f474e"), 0.5, 0.5, 0.4)
			for j: int in range(8):
				k.box(Vector3(0.1, 0.03, 2.66), Vector3(-0.05 if not modern else -0.23, 1.3 + 0.32 * float(j), z), 0.0)
		k.rubber()
		for s: float in [-1.25, 1.25]:
			k.box(Vector3(0.16, 0.5, 0.24), Vector3(-1.98, 0.72, z + s), 0.03)
		if k.lod < 2:
			k.glow(Color("#ffd9a0"), 0.6, true)
			k.box(Vector3(0.24, 0.08, 0.5), Vector3(-0.9, 4.24, z), 0.02)
	if k.lod >= 2:
		return
	# 짐: 나무 깔판 위의 상자, 자루, 드럼통
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i: int in range(6):
		var z: float = -5.9 + 2.3 * float(i) + rng.randf_range(-0.2, 0.2)
		k.wood(Color("#a27f52"))
		k.box(Vector3(1.0, 0.12, 1.2), Vector3(-1.1, 1.17, z), 0.01)
		if i % 3 == 2:
			for d: float in [-0.28, 0.28]:
				k.paint(Color("#2f5d7c") if d < 0.0 else Color("#8a3b2a"), 0.4, 0.5, 0.5)
				k.cyl(0.27, 0.84, Vector3(-1.1, 1.65, z + d), "y", 16, 0.02)
		else:
			for j: int in range(2 + i % 2):
				k.wood(Color("#b89464") * rng.randf_range(0.8, 1.1))
				k.box(Vector3(0.82, 0.46, 0.95), Vector3(-1.1 + rng.randf_range(-0.05, 0.05), 1.48 + 0.48 * float(j), z), 0.02)
