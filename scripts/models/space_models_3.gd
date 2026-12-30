class_name SpaceModels3
extends RefCounted

# 달·화성 기지 셋째 묶음: 반지하 집, 태양광 밭, 발전소, 연료 탱크, 안테나 밭, 발사대, 기념 광장, 옛 착륙선, 탐사차, 우주인, 바위.
# 단위: 미터, 앞: -Z, 원점: 바닥 가운데.

const WHITE := Color("#dfe2e2")
const GREY := Color("#868d93")
const DARK := Color("#2b3037")
const FOIL := Color("#cfa038")
const DUST := Color("#8f8b84")
const PAD := Color("#74716b")
const SOLAR := Color("#152c60")
const ORANGE := Color("#d06a2c")
const RED_ROCK := Color("#8a5238")


static func names() -> Array:
	return ["colony_terrace_a", "solar_field_a", "reactor_a", "fuel_farm_a", "antenna_array_a", "launch_tower_a", "colony_plaza_a", "lander_old_a", "rover_small_a", "astronaut_a", "moon_rock_a", "mars_rock_a", "mars_arch_a"]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"colony_terrace_a": _terrace(k)
		"solar_field_a": _solar(k)
		"reactor_a": _reactor(k)
		"fuel_farm_a": _fuel(k)
		"antenna_array_a": _antennas(k)
		"launch_tower_a": _launch(k)
		"colony_plaza_a": _plaza(k)
		"lander_old_a": _lander(k)
		"rover_small_a": _rover(k)
		"astronaut_a": _astronaut(k, Vector3.ZERO, 0.0, 1.0)
		"moon_rock_a": _rock(k, Color("#8a8884"), 5)
		"mars_rock_a": _rock(k, RED_ROCK, 6)
		"mars_arch_a": _arch(k)
	return k


static func anchors(id: String) -> Dictionary:
	return {"smoke": [Vector3(4.2, 9.6, 3.0)], "spin": []} if id == "reactor_a" else {}


# 단계마다 원을 나누는 수
static func _n(k: MeshKit, near: int, mid: int = 8, far: int = 5) -> int:
	return [near, mid, far][k.lod]


static func _hull(k: MeshKit, c: Color = WHITE, grime: float = 0.26) -> void:
	k.paint(c, 0.38, 0.06, grime)


static func _pad(k: MeshKit, size: float) -> void:
	k.paint(PAD, 0.90, 0.0, 0.5).box(Vector3(size, 0.22, size), Vector3(0, 0.11, 0), 0.04 if k.lod == 0 else 0.0)


# 들어간 창과 창틀
static func _win(k: MeshKit, p: Vector3, w: float, h: float) -> void:
	if k.lod == 2:
		return
	k.paint(GREY, 0.4, 0.6, 0.25).box(Vector3(w + 0.24, h + 0.24, 0.22), p, 0.03 if k.lod == 0 else 0.0)
	k.lit_glass().box(Vector3(w, h, 0.04), p + Vector3(0, 0, -0.115), 0.0)
	if k.lod == 0:
		k.paint(DARK, 0.5, 0.5, 0.2).box(Vector3(0.06, h, 0.05), p + Vector3(0, 0, -0.14), 0.0)


# 출입 기밀실: 주황 문, 불빛, 디딤판
static func _airlock(k: MeshKit, p: Vector3) -> void:
	_hull(k)
	k.box(Vector3(2.2, 2.6, 1.9), p + Vector3(0, 1.3, 0), 0.16 if k.lod == 0 else 0.0)
	if k.lod == 2:
		return
	k.paint(ORANGE, 0.45, 0.1, 0.3).box(Vector3(1.15, 2.0, 0.10), p + Vector3(0, 1.12, -0.96), 0.03 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.glass().box(Vector3(0.42, 0.42, 0.05), p + Vector3(0, 1.65, -1.02), 0.02)
		k.paint(GREY, 0.5, 0.6, 0.4).box(Vector3(1.7, 0.10, 0.9), p + Vector3(0, 0.27, -1.4), 0.02)
		k.glow(Color("#ffd89a"), 0.8, true).box(Vector3(0.6, 0.10, 0.10), p + Vector3(0, 2.36, -0.99), 0.02)


# 접시 안테나. tilt만큼 눕힌다
static func _dish(k: MeshKit, p: Vector3, r: float, yaw: float, tilt: float) -> void:
	_hull(k, WHITE, 0.2)
	k.cyl(r * 0.09, p.y, Vector3(p.x, p.y * 0.5, p.z), "y", _n(k, 12, 6, 4))
	k.at(p, Vector3(tilt, yaw, 0))
	var prof: Array = []
	for i: int in range(6 if k.lod == 0 else 4):
		var u: float = float(i) / float(5 if k.lod == 0 else 3)
		prof.append([u * u * r * 0.32, maxf(0.03, u * r)])
	var back: Array = prof.duplicate()
	back.reverse()
	for e: Array in back:
		prof.append([float(e[0]) + 0.07, maxf(0.02, float(e[1]) - 0.05)])
	k.lathe(prof, Vector3.ZERO, "y", _n(k, 28, 12, 7), 0.6, false)
	if k.lod == 0:
		k.steel()
		for i: int in range(3):
			var a: float = TAU * float(i) / 3.0
			k.tube([Vector3(cos(a) * r * 0.8, r * 0.21, sin(a) * r * 0.8), Vector3(0, r * 0.72, 0)], 0.035, 5)
		k.paint(FOIL, 0.3, 0.8, 0.2).cyl(r * 0.07, r * 0.14, Vector3(0, r * 0.74, 0), "y", 12)
	k.home()


# ===== 사는 곳 =====
# 흙을 덮은 반지하 집: 계단처럼 물러나는 두 층, 앞은 유리, 위는 달 흙
static func _terrace(k: MeshKit) -> void:
	_pad(k, 14.6)
	for f: int in range(2):
		var z: float = 1.0 + float(f) * 2.2
		var y: float = 0.2 + float(f) * 3.1
		var w: float = 12.6 - float(f) * 2.6
		k.paint(DUST, 0.96, 0.0, 0.5)
		k.extrude([Vector2(-w * 0.5 - 0.9, y), Vector2(w * 0.5 + 0.9, y), Vector2(w * 0.5, y + 3.0), Vector2(w * 0.5 - 1.2, y + 3.6), Vector2(-w * 0.5 + 1.2, y + 3.6), Vector2(-w * 0.5, y + 3.0)], z - 4.2, 7.0, 0.5)
		_hull(k)
		k.box(Vector3(w - 0.6, 2.7, 0.5), Vector3(0, y + 1.4, z - 4.35), 0.06 if k.lod == 0 else 0.0)
		k.livery(1, 0.4).box(Vector3(w - 0.4, 0.22, 0.56), Vector3(0, y + 2.75, z - 4.36), 0.02 if k.lod == 0 else 0.0)
		var n: int = 4 - f
		for i: int in range(n):
			var x: float = (float(i) - float(n - 1) * 0.5) * 2.7
			if f == 0 and absf(x) < 0.1:
				continue
			_win(k, Vector3(x, y + 1.35, z - 4.60), 1.8, 1.3)
		if k.lod == 0 and f == 0:
			# 윗집 앞 마당의 난간
			k.steel()
			for i: int in range(7):
				k.cyl(0.03, 0.9, Vector3(-5.1 + float(i) * 1.7, y + 3.95, -2.9), "y", 6)
			k.tube([Vector3(-5.1, y + 4.4, -2.9), Vector3(5.1, y + 4.4, -2.9)], 0.04, 6)
	_airlock(k, Vector3(0, 0.1, -4.4))
	k.paint(SOLAR, 0.2, 0.4, 0.05)
	for x: float in [-2.6, 0.0, 2.6]:
		k.at(Vector3(x, 7.35, 3.6), Vector3(-0.5, 0, 0)).box(Vector3(2.2, 0.08, 1.7), Vector3.ZERO, 0.0)
	k.home()
	if k.lod < 2:
		_dish(k, Vector3(4.6, 5.0, 5.4), 0.9, 0.6, 0.7)


# ===== 일하는 곳 =====
static func _solar(k: MeshKit) -> void:
	for row: int in range(3):
		for c: int in range(2):
			var p := Vector3(-3.7 + float(c) * 7.4, 0, -4.8 + float(row) * 4.8)
			k.steel()
			for x: float in [-2.4, 2.4]:
				k.cyl(0.10, 1.9, p + Vector3(x, 0.95, 0), "y", _n(k, 8, 4, 3))
			if k.lod == 0:
				k.tube([p + Vector3(-3.2, 1.9, 0), p + Vector3(3.2, 1.9, 0)], 0.09, 8)
			k.at(p + Vector3(0, 2.05, 0), Vector3(-0.62, 0, 0))
			k.paint(GREY, 0.4, 0.7, 0.2).box(Vector3(6.7, 0.10, 3.3), Vector3(0, 0, 0), 0.02 if k.lod == 0 else 0.0)
			k.paint(SOLAR, 0.14, 0.45, 0.04)
			var nx: int = [6, 3, 1][k.lod]
			var nz: int = [3, 1, 1][k.lod]
			for i: int in range(nx):
				for j: int in range(nz):
					k.box(Vector3(6.4 / nx - 0.08, 0.04, 3.1 / nz - 0.08), Vector3((float(i) + 0.5) * 6.4 / nx - 3.2, 0.07, (float(j) + 0.5) * 3.1 / nz - 1.55), 0.0)
			k.home()
	_hull(k)
	k.box(Vector3(1.6, 1.7, 1.2), Vector3(0, 0.85, 6.6), 0.08 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.glow(Color("#7dffb0"), 0.9, true).box(Vector3(0.3, 0.1, 0.05), Vector3(0.4, 1.3, 5.98), 0.0)
		k.rubber().tube([Vector3(0, 0.1, 6.0), Vector3(0.2, 0.06, 2.4), Vector3(-0.1, 0.06, -2.4), Vector3(0, 0.1, -5.6)], 0.07, 6)


static func _reactor(k: MeshKit) -> void:
	_pad(k, 14.8)
	k.paint(Color("#b9bdbb"), 0.7, 0.0, 0.35)
	k.lathe([[0.2, 4.0], [3.4, 4.0], [5.2, 3.5], [6.6, 2.3], [7.2, 0.9], [7.25, 0.02]], Vector3(-2.4, 0, 1.6), "y", _n(k, 32, 14, 8), 0.7)
	k.livery(1, 0.4).cyl(4.06, 0.45, Vector3(-2.4, 2.9, 1.6), "y", _n(k, 32, 14, 8))
	# 방열판: 접힌 날개처럼 선 흰 판 넷
	for i: int in range(4):
		var x: float = 2.5 + float(i) * 1.3
		_hull(k, Color("#eceeee"), 0.12)
		k.box(Vector3(0.12, 5.2, 5.6), Vector3(x, 3.6, 3.2), 0.0)
		if k.lod == 0:
			k.paint(GREY, 0.4, 0.7, 0.2)
			for y: float in [1.4, 2.8, 4.2, 5.6]:
				k.box(Vector3(0.20, 0.08, 5.6), Vector3(x, y, 3.2), 0.0)
	k.steel().tube([Vector3(1.4, 1.2, 3.2), Vector3(7.0, 1.2, 3.2)], 0.22, _n(k, 10, 6, 4))
	k.tube([Vector3(1.4, 5.9, 3.2), Vector3(7.0, 5.9, 3.2)], 0.16, _n(k, 8, 5, 3))
	_hull(k)
	k.box(Vector3(5.2, 3.0, 3.4), Vector3(3.6, 1.6, -4.2), 0.18 if k.lod == 0 else 0.0)
	_win(k, Vector3(2.6, 1.9, -5.95), 1.5, 0.9)
	_win(k, Vector3(4.8, 1.9, -5.95), 1.5, 0.9)
	_airlock(k, Vector3(-3.4, 0.1, -4.4))
	k.paint(DARK, 0.6, 0.4, 0.4).cyl(0.34, 3.0, Vector3(4.2, 8.0, 3.0), "y", _n(k, 12, 6, 4))
	if k.lod == 0:
		k.glow(Color("#ff6a4a"), 1.2, true).ball(0.16, Vector3(-2.4, 7.45, 1.6), 8)
		k.paint(ORANGE, 0.5, 0.1, 0.3)
		for i: int in range(6):
			k.box(Vector3(0.9, 0.05, 0.25), Vector3(-6.4 + float(i) * 1.5, 0.245, -6.9), 0.0)


static func _fuel(k: MeshKit) -> void:
	_pad(k, 14.6)
	for i: int in range(6):
		var p := Vector3(-4.4 + float(i % 3) * 4.4, 3.1, -2.6 + float(i / 3) * 5.4)
		if i % 2 == 0:
			_hull(k, Color("#e9ebea"), 0.18)
		else:
			k.paint(FOIL, 0.34, 0.75, 0.2)
		k.ball(1.85, p, _n(k, 20, 9, 6))
		k.steel()
		for a: int in range(4 if k.lod < 2 else 2):
			var d := Vector3(cos(TAU * (float(a) + 0.5) / 4.0), 0, sin(TAU * (float(a) + 0.5) / 4.0)) * 1.55
			k.tube([p + d + Vector3(0, -0.8, 0), Vector3(p.x + d.x * 1.1, 0.2, p.z + d.z * 1.1)], 0.10, _n(k, 6, 4, 3))
		if k.lod == 0:
			k.livery(1, 0.4).lathe([[-0.16, 1.87], [0.16, 1.87]], p, "y", 24, 0.5, false)
			k.steel().cyl(0.22, 0.4, p + Vector3(0, 1.95, 0), "y", 10)
	k.steel()
	for z: float in [-2.6, 2.8]:
		k.tube([Vector3(-5.8, 0.55, z), Vector3(5.8, 0.55, z)], 0.16, _n(k, 8, 5, 3))
	k.tube([Vector3(5.8, 0.55, -2.6), Vector3(5.8, 0.55, 2.8)], 0.16, _n(k, 8, 5, 3))
	_hull(k)
	k.box(Vector3(2.0, 1.8, 1.4), Vector3(5.6, 1.1, -6.0), 0.1 if k.lod == 0 else 0.0)


static func _antennas(k: MeshKit) -> void:
	_pad(k, 14.6)
	_dish(k, Vector3(-3.4, 4.6, 2.6), 3.3, 0.5, 0.75)
	_dish(k, Vector3(4.2, 3.2, 3.4), 2.0, -0.4, 0.9)
	_dish(k, Vector3(3.6, 2.6, -3.6), 1.7, 0.9, 0.6)
	_hull(k)
	k.box(Vector3(5.4, 2.8, 3.2), Vector3(-3.4, 1.5, -4.4), 0.2 if k.lod == 0 else 0.0)
	k.livery(1, 0.4).box(Vector3(5.5, 0.3, 3.3), Vector3(-3.4, 2.5, -4.4), 0.03 if k.lod == 0 else 0.0)
	_win(k, Vector3(-4.6, 1.6, -6.05), 1.4, 0.9)
	_win(k, Vector3(-2.2, 1.6, -6.05), 1.4, 0.9)
	k.steel().cyl(0.09, 11.0, Vector3(0.6, 5.7, -0.6), "y", _n(k, 8, 4, 3))
	if k.lod == 0:
		k.glow(Color("#ff5038"), 1.4, true).ball(0.15, Vector3(0.6, 11.3, -0.6), 8)
		k.steel()
		for a: int in range(3):
			var d := Vector3(cos(TAU * a / 3.0), 0, sin(TAU * a / 3.0)) * 2.6
			k.tube([Vector3(0.6, 8.6, -0.6), Vector3(0.6 + d.x, 0.2, -0.6 + d.z)], 0.02, 4)


static func _launch(k: MeshKit) -> void:
	k.paint(PAD, 0.92, 0.0, 0.55).cyl(7.4, 0.7, Vector3(0, 0.35, 0), "y", _n(k, 36, 16, 8))
	k.paint(Color("#3a3835"), 0.95, 0.0, 0.7).cyl(3.6, 0.06, Vector3(1.0, 0.72, 0), "y", _n(k, 24, 12, 6))
	# 로켓
	var r := Vector3(1.0, 0, 0)
	_hull(k, Color("#eceeee"), 0.15)
	k.lathe([[3.4, 1.75], [22.0, 1.75], [22.6, 1.62], [30.0, 1.62], [33.0, 1.35], [35.4, 0.80], [36.6, 0.28], [36.9, 0.03]], r, "y", _n(k, 28, 12, 7), 0.6)
	k.livery(1, 0.35)
	k.cyl(1.79, 1.5, r + Vector3(0, 20.0, 0), "y", _n(k, 28, 12, 7))
	k.cyl(1.79, 0.4, r + Vector3(0, 6.0, 0), "y", _n(k, 28, 12, 7))
	k.paint(DARK, 0.5, 0.5, 0.4).cyl(1.72, 0.7, r + Vector3(0, 22.4, 0), "y", _n(k, 24, 10, 6))
	k.paint(Color("#5b5f63"), 0.35, 0.8, 0.5)
	for i: int in range(3 if k.lod < 2 else 1):
		var d := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * (0.85 if k.lod < 2 else 0.0)
		k.cone(0.78, 0.36, 1.7, r + d + Vector3(0, 2.6, 0), "y", _n(k, 16, 8, 5))
	for i: int in range(4):
		k.at(r + Vector3(0, 4.6, 0), Vector3(0, PI * 0.5 * float(i) + PI * 0.25, 0))
		_hull(k, Color("#d4d8d9"), 0.3)
		k.box(Vector3(1.7, 3.0, 0.14), Vector3(2.4, -0.6, 0), 0.0)
	k.home()
	# 발사탑: 네 기둥과 가새
	var t := Vector3(-3.6, 0, 0)
	k.paint(ORANGE, 0.55, 0.35, 0.45)
	for sx: float in [-0.9, 0.9]:
		for sz: float in [-0.9, 0.9]:
			k.box(Vector3(0.22, 33.0, 0.22), t + Vector3(sx, 17.0, sz), 0.0)
	var floors: int = [11, 5, 0][k.lod]
	for f: int in range(floors):
		var y: float = 0.7 + float(f + 1) * 33.0 / float(floors + 1)
		k.paint(ORANGE, 0.55, 0.35, 0.45).box(Vector3(2.1, 0.14, 2.1), t + Vector3(0, y, 0), 0.0)
		if k.lod == 0:
			for sz: float in [-0.9, 0.9]:
				k.tube([t + Vector3(-0.9, y, sz), t + Vector3(0.9, y - 2.6, sz)], 0.06, 4)
	k.steel()
	for y: float in [12.0, 21.0, 30.0]:
		k.box(Vector3(2.4, 0.5, 0.9), t + Vector3(2.0, y, 0), 0.0)
	if k.lod == 0:
		k.glow(Color("#ff5038"), 1.5, true).ball(0.2, t + Vector3(0, 33.8, 0), 8)
		k.glow(Color("#fff0cf"), 1.0, true)
		for i: int in range(4):
			var d := Vector3(cos(TAU * (i + 0.5) / 4.0), 0, sin(TAU * (i + 0.5) / 4.0)) * 6.7
			k.box(Vector3(0.5, 0.4, 0.5), d + Vector3(0, 0.95, 0), 0.05)
		k.paint(Color("#ffc53d"), 0.6, 0.0, 0.3)
		for i: int in range(12):
			k.at(Vector3(0, 0.71, 0), Vector3(0, TAU * float(i) / 12.0, 0)).box(Vector3(1.2, 0.04, 0.3), Vector3(6.6, 0, 0), 0.0)
		k.home()


# ===== 광장과 소품 =====
static func _plaza(k: MeshKit) -> void:
	k.paint(PAD, 0.88, 0.0, 0.4).cyl(7.0, 0.24, Vector3(0, 0.12, 0), "y", _n(k, 36, 14, 8))
	k.paint(Color("#a9a7a1"), 0.8, 0.0, 0.3).cyl(2.6, 0.5, Vector3(0, 0.45, 0), "y", _n(k, 28, 12, 6))
	# 기념탑: 하늘로 휘어 오르는 두 날개
	k.paint(Color("#c9ced3"), 0.22, 0.9, 0.1)
	for s: float in [-1.0, 1.0]:
		var pts: Array = []
		for i: int in range(9 if k.lod == 0 else 4):
			var u: float = float(i) / float(8 if k.lod == 0 else 3)
			pts.append(Vector3(s * (1.3 - u * 1.0 + sin(u * PI) * 0.5), 0.6 + u * 8.6, 0))
		k.tube(pts, 0.20, _n(k, 10, 6, 4))
	k.paint(FOIL, 0.25, 0.9, 0.05).ball(0.72, Vector3(0, 7.2, 0), _n(k, 18, 8, 5))
	if k.lod == 2:
		return
	for i: int in range(6):
		k.at(Vector3.ZERO, Vector3(0, TAU * float(i) / 6.0, 0))
		k.paint(Color("#a9a7a1"), 0.8, 0.0, 0.3).box(Vector3(2.0, 0.45, 0.55), Vector3(0, 0.46, 5.0), 0.05 if k.lod == 0 else 0.0)
		if k.lod == 0:
			_hull(k)
			k.cyl(0.42, 0.5, Vector3(1.9, 0.48, 5.6), "y", 12)
			k.paint(Color("#4a8a3f"), 0.9, 0.0, 0.1).ball(0.5, Vector3(1.9, 0.95, 5.6), 10, Vector3(1, 0.8, 1))
			k.glass().ball(0.66, Vector3(1.9, 0.86, 5.6), 12, Vector3(1, 1, 1))
			k.steel().cyl(0.05, 2.6, Vector3(-2.2, 1.5, 6.0), "y", 6)
			k.glow(Color("#ffe2ae"), 0.9, true).ball(0.18, Vector3(-2.2, 2.9, 6.0), 8)
	k.home()
	if k.lod == 0:
		_astronaut(k, Vector3(2.6, 0.24, -3.4), 0.7, 1.0)
		_astronaut(k, Vector3(3.4, 0.24, -2.9), -2.0, 0.96)


static func _lander(k: MeshKit) -> void:
	k.paint(FOIL, 0.32, 0.8, 0.35)
	k.lathe([[1.5, 1.5], [1.55, 2.1], [3.0, 2.1], [3.05, 1.6]], Vector3.ZERO, "y", 8, 0.3)
	_hull(k, Color("#b9bcbc"), 0.45)
	k.lathe([[3.05, 1.35], [3.7, 1.75], [5.0, 1.6], [5.7, 0.9], [5.75, 0.05]], Vector3.ZERO, "y", _n(k, 10, 8, 6), 0.3)
	k.paint(DARK, 0.5, 0.6, 0.5).cone(0.95, 0.4, 0.9, Vector3(0, 1.05, 0), "y", _n(k, 16, 8, 5))
	k.steel()
	for i: int in range(4):
		var d := Vector3(cos(PI * 0.5 * i + PI * 0.25), 0, sin(PI * 0.5 * i + PI * 0.25))
		k.tube([d * 1.9 + Vector3(0, 2.7, 0), d * 3.9 + Vector3(0, 0.25, 0)], 0.10, _n(k, 7, 4, 3))
		if k.lod < 2:
			k.tube([d * 1.9 + Vector3(0, 1.6, 0), d * 3.1 + Vector3(0, 1.1, 0)], 0.06, _n(k, 6, 4))
		k.paint(FOIL, 0.4, 0.7, 0.5).cyl(0.55, 0.12, d * 3.9 + Vector3(0, 0.12, 0), "y", _n(k, 14, 7, 5))
		k.steel()
	if k.lod == 0:
		k.glass().box(Vector3(0.6, 0.6, 0.12), Vector3(-0.55, 4.5, -1.66), 0.02)
		k.box(Vector3(0.6, 0.6, 0.12), Vector3(0.55, 4.5, -1.66), 0.02)
		k.steel()
		for y: int in range(6):
			k.box(Vector3(0.7, 0.05, 0.05), Vector3(0, 0.5 + float(y) * 0.45, -2.35 - (2.6 - float(y) * 0.45) * 0.18), 0.0)
		k.tube([Vector3(0.9, 5.4, 0.3), Vector3(1.1, 7.0, 0.4)], 0.03, 5)


static func _rover(k: MeshKit) -> void:
	k.paint(DARK, 0.6, 0.4, 0.5).box(Vector3(1.5, 0.22, 3.2), Vector3(0, 0.75, 0), 0.05 if k.lod == 0 else 0.0)
	_hull(k)
	k.box(Vector3(1.7, 0.16, 1.2), Vector3(0, 0.94, 1.0), 0.04 if k.lod == 0 else 0.0)
	k.livery(1, 0.4).box(Vector3(1.6, 0.40, 0.5), Vector3(0, 1.06, -1.35), 0.08 if k.lod == 0 else 0.0)
	for z: float in [-1.25, 1.25]:
		for x: float in [-1.05, 1.05]:
			k.paint(Color("#9a9ea2"), 0.5, 0.8, 0.5).cyl(0.48, 0.34, Vector3(x, 0.48, z), "x", _n(k, 18, 8, 6))
			if k.lod == 0:
				k.paint(FOIL, 0.4, 0.7, 0.3).cyl(0.18, 0.38, Vector3(x, 0.48, z), "x", 10)
	k.paint(Color("#6b6f73"), 0.8, 0.0, 0.3)
	for x: float in ([-0.4, 0.4] if k.lod < 2 else []):
		k.box(Vector3(0.55, 0.12, 0.5), Vector3(x, 1.0, 0.0), 0.0)
		k.box(Vector3(0.55, 0.6, 0.12), Vector3(x, 1.32, 0.28), 0.0)
	if k.lod == 0:
		_dish(k, Vector3(-0.6, 2.1, -1.5), 0.42, 0.3, 0.8)
		k.paint(FOIL, 0.35, 0.8, 0.3).box(Vector3(0.7, 0.45, 0.6), Vector3(0.35, 1.25, 1.1), 0.05)
		k.glow(Color("#fff4d8"), 1.0, true).box(Vector3(0.22, 0.14, 0.05), Vector3(-0.5, 1.08, -1.62), 0.0)
		k.box(Vector3(0.22, 0.14, 0.05), Vector3(0.5, 1.08, -1.62), 0.0)


static func _astronaut(k: MeshKit, p: Vector3, yaw: float, size: float) -> void:
	k.at(p, Vector3(0, yaw, 0), Vector3.ONE * size)
	_hull(k, Color("#eceeee"), 0.22)
	if k.lod == 2:
		k.box(Vector3(0.6, 1.3, 0.5), Vector3(0, 0.7, 0), 0.0)
		k.ball(0.3, Vector3(0, 1.62, 0), 5)
		k.home()
		return
	var n: int = _n(k, 12, 6)
	for x: float in [-0.17, 0.17]:
		k.tube([Vector3(x, 0.12, x * 0.5), Vector3(x, 0.5, -0.02), Vector3(x * 0.8, 0.88, 0.0)], 0.135, n)
		k.paint(Color("#7d8388"), 0.6, 0.2, 0.4).box(Vector3(0.24, 0.16, 0.38), Vector3(x, 0.08, x * 0.5 - 0.05), 0.04 if k.lod == 0 else 0.0)
		_hull(k, Color("#eceeee"), 0.22)
		k.tube([Vector3(x * 1.7, 1.34, 0.0), Vector3(x * 2.3, 1.06, -0.06), Vector3(x * 1.9, 0.86, -0.26)], 0.105, n)
	k.lathe([[0.82, 0.27], [1.05, 0.31], [1.30, 0.29], [1.42, 0.18]], Vector3.ZERO, "y", n, 0.9)
	k.box(Vector3(0.48, 0.66, 0.24), Vector3(0, 1.18, 0.33), 0.05 if k.lod == 0 else 0.0)
	k.livery(1, 0.5).box(Vector3(0.36, 0.09, 0.06), Vector3(0, 1.24, -0.29), 0.0)
	_hull(k, Color("#eceeee"), 0.12)
	k.ball(0.235, Vector3(0, 1.62, 0.0), _n(k, 16, 8))
	k.paint(FOIL, 0.12, 0.95, 0.02).ball(0.20, Vector3(0, 1.62, -0.075), _n(k, 14, 7), Vector3(0.95, 0.78, 0.9))
	k.home()


# 거친 바위 덩어리 몇 개
static func _rock(k: MeshKit, col: Color, many: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i: int in range(many if k.lod < 2 else 2):
		var size: float = 2.6 if i == 0 else rng.randf_range(0.7, 1.4)
		var p := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * rng.randf_range(2.4, 3.6)
		_lump(k, p + Vector3(0, size * 0.42, 0), Vector3(size, size * rng.randf_range(0.6, 0.85), size * rng.randf_range(0.8, 1.1)), col.darkened(rng.randf_range(0.0, 0.18)), i + 3)


static func _lump(k: MeshKit, c: Vector3, r: Vector3, col: Color, salt: int) -> void:
	k.paint(col, 0.97, 0.0, 0.4)
	var rows: int = [7, 4, 3][k.lod]
	var n: int = [11, 7, 5][k.lod]
	var rings: Array = []
	for i: int in range(rows + 1):
		var e: float = lerpf(-PI * 0.5 + 0.12, PI * 0.5 - 0.12, float(i) / float(rows))
		var ring: Array = []
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			var b: float = 1.0 + 0.16 * sin(a * 3.0 + salt * 1.7 + e * 2.0) + 0.10 * cos(a * 5.0 - salt + e * 4.0)
			ring.append(c + Vector3(cos(a) * cos(e) * r.x * b, sin(e) * r.y, sin(a) * cos(e) * r.z * b))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.35)


# 바람이 깎은 붉은 바위 다리
static func _arch(k: MeshKit) -> void:
	k.paint(RED_ROCK, 0.97, 0.0, 0.45)
	var steps: int = [14, 8, 5][k.lod]
	var n: int = [10, 7, 5][k.lod]
	var rings: Array = []
	for i: int in range(steps + 1):
		var u: float = float(i) / float(steps)
		var a: float = PI * u
		var mid := Vector3(-cos(a) * 5.0, sin(a) * 6.4 - 0.5, sin(u * 5.0) * 0.6)
		var out := Vector3(-cos(a), sin(a) * 1.1, 0).normalized()
		var fat: float = lerpf(2.3, 1.05, sin(a)) * (1.0 + 0.12 * sin(u * 17.0))
		var ring: Array = []
		for j: int in range(n):
			var b: float = TAU * float(j) / float(n)
			ring.append(mid + (out * cos(b) + Vector3(0, 0, 1) * sin(b) * 1.15) * fat * (1.0 + 0.10 * sin(b * 3.0 + u * 9.0)))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.4)
	_lump(k, Vector3(3.2, 0.6, 2.6), Vector3(1.3, 0.9, 1.1), RED_ROCK.darkened(0.1), 4)
	if k.lod < 2:
		_lump(k, Vector3(-6.4, 0.5, -1.8), Vector3(1.0, 0.8, 1.2), RED_ROCK, 9)
