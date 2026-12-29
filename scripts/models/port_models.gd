extends RefCounted

# 공항, 항구, 버스 정류장. 단위는 미터.
# 공항: x가 활주로 방향(-40~40), 활주로 가운데는 z=-8, 터미널은 +z 쪽. 항구: -z가 바다. 정류장: -x가 차도.

const CONCRETE := Color("#a9a79f")
const ASPHALT := Color("#34363a")


static func names() -> Array:
	return ["airport_1950", "airport_1975", "port_1950", "port_1975", "bus_stop_1950", "bus_stop_2000"]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"airport_1950": _airport(k, false)
		"airport_1975": _airport(k, true)
		"port_1950": _port(k, false)
		"port_1975": _port(k, true)
		"bus_stop_1950": _stop(k, false)
		"bus_stop_2000": _stop(k, true)
	return k


static func _slab(k: MeshKit, x0: float, x1: float, z0: float, z1: float, y: float, c: Color, rough: float = 0.92) -> void:
	k.paint(c, rough, 0.0, 0.5)
	k.box(Vector3(x1 - x0, 0.5, z1 - z0), Vector3((x0 + x1) * 0.5, y - 0.25, (z0 + z1) * 0.5), 0.0)


static func _mark(k: MeshKit, w: float, d: float, x: float, z: float, y: float, c: Color = Color("#e6e4dc")) -> void:
	k.paint(c, 0.8, 0.0, 0.35)
	k.box(Vector3(w, 0.02, d), Vector3(x, y, z), 0.0)


static func _windows(k: MeshKit, x0: float, x1: float, y: float, z: float, step: float, w: float, h: float, frame: Color, face: float = -1.0) -> void:
	var n: int = maxi(1, int((x1 - x0) / step))
	for i: int in range(n):
		var x: float = x0 + (float(i) + 0.5) * (x1 - x0) / float(n)
		if k.lod == 0:
			k.paint(frame, 0.6, 0.0, 0.3)
			k.box(Vector3(w + 0.24, h + 0.24, 0.1), Vector3(x, y, z + face * 0.02), 0.0)
		k.lit_glass()
		k.box(Vector3(w, h, 0.12), Vector3(x, y, z + face * 0.04), 0.0)


static func _airport(k: MeshKit, jet: bool) -> void:
	var top: float = 0.10
	_slab(k, -39.6, 39.6, -31.6, 31.6, 0.03, Color("#59683a"), 1.0)
	_slab(k, -39.8, 39.8, -17.5, 1.5, top, ASPHALT)
	_slab(k, -34.0, 34.0, 1.5, 16.0, top - 0.01, CONCRETE)
	# 활주로 표시
	for i: int in range(9):
		_mark(k, 4.6, 0.5, -26.0 + 6.5 * float(i), -8.0, top + 0.01)
	for s: float in [-1.0, 1.0]:
		for j: int in range(8):
			if j != 3 and j != 4 or true:
				_mark(k, 5.0, 0.9, s * 35.5, -8.0 + (float(j) - 3.5) * 2.0, top + 0.01)
		_mark(k, 79.0, 0.35, 0.0, -8.0 + s * 8.9, top + 0.01)
	if k.lod < 2:
		for i: int in range(17):
			for s: float in [-1.0, 1.0]:
				k.glow(Color("#ffe3a8"), 1.0, true)
				k.box(Vector3(0.22, 0.24, 0.22), Vector3(-39.0 + 4.875 * float(i), 0.2, -8.0 + s * 10.0), 0.0)
		for j: int in range(9):
			k.glow(Color("#58ff9a"), 1.0, true)
			k.box(Vector3(0.24, 0.24, 0.24), Vector3(-39.4, 0.2, -16.0 + 2.0 * float(j)), 0.0)
			k.glow(Color("#ff5a48"), 1.0, true)
			k.box(Vector3(0.24, 0.24, 0.24), Vector3(39.4, 0.2, -16.0 + 2.0 * float(j)), 0.0)
	# 유도선과 주기 자리
	_mark(k, 0.3, 11.0, -8.0, 7.0, top + 0.01, Color("#d9b43c"))
	_mark(k, 40.0, 0.3, 0.0, 4.6, top + 0.01, Color("#d9b43c"))
	if jet:
		_terminal_jet(k)
	else:
		_terminal_deco(k)
	_hangar(k, 24.0, 23.5, 1.0 if jet else 0.0)
	_windsock(k, Vector3(-30.0, 0, -25.0))
	# 울타리
	if k.lod == 0:
		k.steel()
		for i: int in range(27):
			k.box(Vector3(0.08, 1.8, 0.08), Vector3(-39.0 + 3.0 * float(i), 0.9, 31.2), 0.0)
		for y: float in [0.5, 1.1, 1.75]:
			k.box(Vector3(78.0, 0.04, 0.04), Vector3(0, y, 31.2), 0.0)


static func _terminal_deco(k: MeshKit) -> void:
	# 1950년대: 흰 벽에 둥근 모서리, 가운데가 솟은 관제탑
	k.paint(Color("#e3dcc9"), 0.8, 0.0, 0.35)
	k.box(Vector3(34.0, 6.0, 10.0), Vector3(-10.0, 3.0, 23.0), 0.3)
	k.box(Vector3(12.0, 9.0, 11.0), Vector3(-10.0, 4.5, 22.5), 0.4)
	k.livery(1, 0.6, 0.0, 0.3)
	k.box(Vector3(34.3, 0.5, 10.3), Vector3(-10.0, 6.05, 23.0), 0.1)
	k.box(Vector3(12.3, 0.5, 11.3), Vector3(-10.0, 9.05, 22.5), 0.1)
	_windows(k, -26.5, -16.5, 3.3, 18.0, 2.0, 1.5, 2.6, Color("#7d7263"))
	_windows(k, -3.5, 6.5, 3.3, 18.0, 2.0, 1.5, 2.6, Color("#7d7263"))
	_windows(k, -15.0, -5.0, 6.6, 17.0, 2.5, 1.8, 2.6, Color("#7d7263"))
	k.lit_glass(); k.box(Vector3(8.0, 3.0, 0.14), Vector3(-10.0, 1.8, 16.96), 0.0)
	# 차양
	k.paint(Color("#cfc7b2"), 0.7, 0.0, 0.3)
	k.box(Vector3(12.0, 0.3, 3.6), Vector3(-10.0, 3.7, 15.4), 0.08)
	k.steel()
	for x: float in [-15.2, -4.8]:
		k.cyl(0.14, 3.6, Vector3(x, 1.8, 14.0), "y", 10)
	# 탑
	k.paint(Color("#e3dcc9"), 0.8, 0.0, 0.35)
	k.cyl(2.6, 8.0, Vector3(-10.0, 13.0, 23.5), "y", 20)
	k.lit_glass(); k.cone(3.1, 3.7, 2.4, Vector3(-10.0, 18.2, 23.5), "y", 12)
	k.livery(1, 0.5, 0.1, 0.3); k.cyl(4.1, 0.45, Vector3(-10.0, 19.6, 23.5), "y", 20)
	k.steel(); k.cyl(0.08, 4.5, Vector3(-10.0, 22.0, 23.5), "y", 8)
	k.glow(Color("#ff4d3a"), 1.0, true); k.ball(0.25, Vector3(-10.0, 24.3, 23.5), 8)
	# 뒤쪽 주차장
	_slab(k, -30.0, 10.0, 28.5, 31.0, 0.08, ASPHALT)


static func _terminal_jet(k: MeshKit) -> void:
	# 1975년 이후: 유리 벽과 물결 지붕, 탑승교, 높은 관제탑
	k.paint(Color("#c9cdd0"), 0.5, 0.2, 0.25)
	k.box(Vector3(44.0, 1.4, 12.0), Vector3(-8.0, 0.7, 23.5), 0.05)
	k.lit_glass(); k.box(Vector3(43.4, 6.2, 11.4), Vector3(-8.0, 4.5, 23.5), 0.0)
	k.paint(Color("#eceeef"), 0.5, 0.2, 0.2)
	for i: int in range(12):
		k.box(Vector3(0.24, 6.4, 12.0), Vector3(-29.8 + 3.96 * float(i), 4.5, 23.5), 0.0)
	k.box(Vector3(44.2, 0.3, 12.1), Vector3(-8.0, 4.4, 23.5), 0.0)
	# 물결 지붕: 오목한 단면을 한 번에 막으면 면이 뒤집히므로 잘게 나눠 잇는다
	k.paint(Color("#dfe3e6"), 0.4, 0.4, 0.2)
	var wave := func(u: float) -> Vector2: return Vector2(-31.5 + 47.0 * u, 7.9 + sin(u * PI * 4.0) * 0.55 + sin(u * PI) * 0.9)
	for i: int in range(20):
		var a: Vector2 = wave.call(float(i) / 20.0)
		var b: Vector2 = wave.call(float(i + 1) / 20.0)
		k.extrude([a, b, b + Vector2(0, 0.45), a + Vector2(0, 0.45)], 16.0, 31.0, 0.2, [], i == 0 or i == 19 or k.lod == 0, i == 0 or i == 19 or k.lod == 0)
	# 탑승교 두 개
	for x: float in [-18.0, 2.0]:
		k.livery(1, 0.45, 0.2, 0.25); k.box(Vector3(2.4, 2.6, 9.0), Vector3(x, 4.6, 13.4), 0.1)
		k.paint(Color("#d9dde0"), 0.5, 0.3, 0.3); k.cyl(1.9, 3.0, Vector3(x, 4.6, 8.8), "y", 16)
		k.steel(); k.box(Vector3(0.5, 3.4, 0.5), Vector3(x, 1.7, 9.4), 0.03)
		k.rubber(); k.cyl(0.45, 1.6, Vector3(x, 0.55, 9.4), "x", 12)
		if k.lod == 0: _windows(k, x - 0.1, x + 0.1, 4.9, 8.7, 1.0, 0.8, 1.0, Color("#40464c"))
	# 관제탑
	k.paint(Color("#d5d6d2"), 0.8, 0.0, 0.3)
	k.lathe([[0, 2.3], [4, 1.7], [20, 1.6], [23, 3.4], [23.6, 3.6]], Vector3(17.5, 0, 26.5), "y", 18)
	k.lit_glass(); k.cone(3.4, 4.1, 2.8, Vector3(17.5, 25.0, 26.5), "y", 12)
	k.livery(1, 0.4, 0.3, 0.2); k.cyl(4.4, 0.5, Vector3(17.5, 26.7, 26.5), "y", 18)
	k.steel(); k.cyl(0.1, 4.0, Vector3(17.5, 28.8, 26.5), "y", 8); k.box(Vector3(3.2, 0.9, 0.2), Vector3(17.5, 28.2, 26.5), 0.05)
	k.glow(Color("#ff4d3a"), 1.0, true); k.ball(0.28, Vector3(17.5, 30.9, 26.5), 8)


static func _hangar(k: MeshKit, x: float, z: float, modern: float) -> void:
	var at: Array = []
	for i: int in range(17):
		var a: float = PI * float(i) / 16.0
		at.append(Vector2(x + cos(a) * 8.6, 1.2 + sin(a) * 6.8))
	at.append(Vector2(x - 8.6, 0)); at.append(Vector2(x + 8.6, 0))
	if modern > 0.5 and x < 30.0:
		x += 5.5
		for i: int in range(at.size()): at[i] += Vector2(5.5, 0)
	k.paint(Color("#8f989e") if modern < 0.5 else Color("#c4cace"), 0.5, 0.55, 0.45)
	k.extrude(at, z - 6.0, z + 7.5, 0.5)
	k.paint(Color("#2a2f34"), 0.8, 0.1, 0.4)
	k.box(Vector3(13.0, 5.6, 0.12), Vector3(x, 2.8, z - 6.05), 0.0)
	k.livery(1, 0.5, 0.2, 0.35)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.4, 5.6, 0.3), Vector3(x + s * 5.0, 2.8, z - 6.2), 0.03)
	if k.lod < 2:
		k.glow(Color("#ffe0ae"), 0.7, true)
		k.box(Vector3(5.0, 0.2, 0.2), Vector3(x, 5.9, z - 6.3), 0.0)
	if k.lod == 0:
		k.paint(Color("#737b81"), 0.5, 0.5, 0.45)
		for i: int in range(7):
			var ring: Array = []
			for j: int in range(17):
				var a: float = PI * float(j) / 16.0
				ring.append(Vector3(x + cos(a) * 8.66, 1.2 + sin(a) * 6.86, z - 5.4 + 2.05 * float(i)))
			k.tube(ring, 0.09, 5)


static func _windsock(k: MeshKit, p: Vector3) -> void:
	k.steel(); k.cyl(0.1, 6.0, p + Vector3(0, 3, 0), "y", 8)
	for i: int in range(5):
		k.paint(Color("#e2632b") if i % 2 == 0 else Color("#f0ede4"), 0.8, 0.0, 0.2)
		k.cone(0.62 - 0.08 * float(i), 0.54 - 0.08 * float(i), 0.8, p + Vector3(0.5 + 0.8 * float(i), 5.8 - 0.1 * float(i), 0), "x", 12)


# ===== 항구 =====
static func _port(k: MeshKit, box_era: bool) -> void:
	# 안벽: 물속까지 내려가는 콘크리트 벽
	k.paint(Color("#8f8d86"), 0.92, 0.0, 0.6)
	k.box(Vector3(46.0, 7.0, 24.0), Vector3(0, -3.3, -5.0), 0.05)
	_slab(k, -22.8, 22.8, -16.8, 6.8, 0.24, Color("#9c9a92"))
	k.paint(Color("#d6b13c"), 0.7, 0.0, 0.5); k.box(Vector3(46.0, 0.12, 0.5), Vector3(0, 0.24, -16.7), 0.0)
	for i: int in range(8):
		var x: float = -20.0 + 5.7 * float(i)
		k.rubber(); k.cyl(0.55, 1.6, Vector3(x, -0.9, -17.3), "y", 10)
		if k.lod < 2:
			k.iron(); k.lathe([[0, 0.34], [0.12, 0.26], [0.5, 0.24], [0.62, 0.42], [0.78, 0.36], [0.82, 0.0]], Vector3(x + 2.6, 0.24, -15.9), "y", 12)
	if box_era:
		_gantry(k, -8.0)
		if k.lod < 2: _gantry(k, 11.0)
		var rng := RandomNumberGenerator.new(); rng.seed = 4
		var cols: Array = ["#b5422f", "#2c6a9a", "#d09a33", "#3c7a52", "#8a8f94", "#a9583a"]
		for r: int in range(2):
			for c: int in range(6):
				for y: int in range(rng.randi_range(1, 4)):
					k.paint(Color(String(cols[rng.randi() % 6])), 0.6, 0.3, 0.45)
					k.box(Vector3(6.05, 2.55, 2.4), Vector3(-19.0 + 6.5 * float(c), 1.52 + 2.6 * float(y), 1.0 + 2.9 * float(r)), 0.04)
	else:
		# 벽돌 창고
		k.paint(Color("#8a4a36"), 0.9, 0.0, 0.5); k.box(Vector3(30.0, 6.0, 9.0), Vector3(-5.0, 3.2, 1.6), 0.05)
		k.paint(Color("#4d5359"), 0.7, 0.3, 0.5); k.at(Vector3(-5.0, 0, 1.6), Vector3(0, PI * 0.5, 0)); k.extrude([Vector2(5.0, 6.1), Vector2(0, 8.8), Vector2(-5.0, 6.1)], -15.4, 15.4, 0.3); k.home()
		for i: int in range(5):
			k.livery(1, 0.6, 0.2, 0.4); k.box(Vector3(3.2, 3.6, 0.16), Vector3(-17.0 + 6.0 * float(i), 2.1, -2.96), 0.02)
		_windows(k, -19.0, 9.0, 5.0, -2.9, 3.0, 1.4, 0.9, Color("#6b5a4c"))
		_derrick(k, Vector3(-14.0, 0.24, -11.0), 0.5)
		_derrick(k, Vector3(14.5, 0.24, -9.0), -0.6)
		var rng := RandomNumberGenerator.new(); rng.seed = 9
		for i: int in range(16 if k.lod == 0 else 7):
			var p := Vector3(rng.randf_range(-11.0, 21.0), 0.24, rng.randf_range(-13.0, -5.0) if i % 3 else rng.randf_range(-3.0, 5.0))
			if p.z > -4.0: p.x = rng.randf_range(12.0, 21.0)
			if i % 4 == 3:
				k.paint(Color("#35637f"), 0.4, 0.5, 0.5); k.cyl(0.42, 1.2, p + Vector3(0, 0.6, 0), "y", 12, 0.03)
			else:
				var s: float = rng.randf_range(0.9, 1.7); k.wood(Color("#ab8653") * rng.randf_range(0.8, 1.1)); k.box(Vector3(s * 1.2, s, s), p + Vector3(0, s * 0.5, 0), 0.03)
	# 등
	for x: float in [-21.5, 21.5]:
		k.steel(); k.cyl(0.12, 9.0, Vector3(x, 4.7, -13.0), "y", 8); k.box(Vector3(0.2, 0.2, 2.0), Vector3(x, 9.2, -13.8), 0.0)
		k.glow(Color("#ffe2b0"), 1.0, true); k.box(Vector3(0.5, 0.16, 0.9), Vector3(x, 9.05, -14.6), 0.0)


static func _beam(k: MeshKit, a: Vector3, b: Vector3, r: float) -> void:
	k.tube([a, b], r, 6 if k.lod == 0 else 4)


static func _derrick(k: MeshKit, p: Vector3, turn: float) -> void:
	k.paint(Color("#4a5a52"), 0.6, 0.5, 0.5)
	k.box(Vector3(3.6, 1.0, 3.6), p + Vector3(0, 0.5, 0), 0.05)
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]: _beam(k, p + Vector3(x, 1, z), p + Vector3(x * 0.45, 9, z * 0.45), 0.13)
	if k.lod < 2:
		for i: int in range(4):
			var t0: float = float(i) / 4.0; var t1: float = float(i + 1) / 4.0
			for s: float in [-1.0, 1.0]:
				_beam(k, p + Vector3(-1.4 * lerpf(1, .45, t0), 1 + 8 * t0, s * 1.4 * lerpf(1, .45, t0)), p + Vector3(1.4 * lerpf(1, .45, t1), 1 + 8 * t1, s * 1.4 * lerpf(1, .45, t1)), 0.07)
	k.livery(1, 0.5, 0.2, 0.4); k.box(Vector3(2.6, 2.2, 3.2), p + Vector3(0, 10.1, 0.3), 0.08)
	k.lit_glass(); k.box(Vector3(2.0, 1.0, 0.1), p + Vector3(0, 10.4, -1.34), 0.0)
	k.paint(Color("#4a5a52"), 0.6, 0.5, 0.5)
	var tip: Vector3 = p + Vector3(sin(turn) * 11.0, 17.0, -cos(turn) * 11.0)
	for s: float in [-0.7, 0.7]: _beam(k, p + Vector3(s, 10.4, -1.2), tip + Vector3(s * 0.2, 0, 0), 0.12)
	k.iron(); _beam(k, p + Vector3(0, 12.8, 1.2), tip, 0.04); _beam(k, tip, tip + Vector3(0, -9.0, 0), 0.035); k.box(Vector3(0.5, 0.7, 0.4), tip + Vector3(0, -9.2, 0), 0.05)
	_beam(k, p + Vector3(0, 11.0, 1.2), p + Vector3(0, 12.8, 1.2), 0.1)


static func _gantry(k: MeshKit, x: float) -> void:
	k.livery(1, 0.45, 0.3, 0.35)
	for dx: float in [-4.2, 4.2]:
		for z: float in [-15.0, -4.5]:
			k.box(Vector3(0.9, 15.5, 0.9), Vector3(x + dx, 8.0, z), 0.05)
		k.box(Vector3(0.8, 0.8, 11.0), Vector3(x + dx, 15.6, -9.75), 0.05)
		k.box(Vector3(0.6, 0.6, 11.0), Vector3(x + dx, 5.6, -9.75), 0.05)
		k.box(Vector3(0.8, 9.0, 0.8), Vector3(x + dx * 0.5, 20.0, -9.5), 0.05)
	k.box(Vector3(9.3, 0.8, 0.8), Vector3(x, 15.8, -15.0), 0.05); k.box(Vector3(9.3, 0.8, 0.8), Vector3(x, 15.8, -4.5), 0.05)
	for s: float in [-1.4, 1.4]: k.box(Vector3(0.6, 1.2, 36.0), Vector3(x + s, 16.8, -16.0), 0.05)
	k.iron()
	for s: float in [-1.4, 1.4]: _beam(k, Vector3(x + s, 24.4, -9.5), Vector3(x + s, 17.4, -32.5), 0.09); _beam(k, Vector3(x + s, 24.4, -9.5), Vector3(x + s, 17.4, 1.0), 0.09)
	k.paint(Color("#dfe2e4"), 0.5, 0.2, 0.3); k.box(Vector3(3.6, 2.2, 4.0), Vector3(x, 18.6, -1.0), 0.05)
	k.box(Vector3(1.8, 1.8, 2.0), Vector3(x, 15.0, -20.5), 0.05); k.lit_glass(); k.box(Vector3(1.6, 0.8, 0.1), Vector3(x, 14.9, -21.55), 0.0)
	k.paint(Color("#d09a33"), 0.6, 0.3, 0.4); k.box(Vector3(6.0, 0.5, 2.4), Vector3(x, 8.6, -22.5), 0.04)
	k.iron(); for s: float in [-2.6, 2.6]: _beam(k, Vector3(x + s, 8.8, -22.5), Vector3(x + s * 0.3, 16.2, -22.5), 0.04)
	k.rubber(); for dx: float in [-4.2, 4.2]:
		for z: float in [-15.0, -4.5]: k.cyl(0.5, 0.5, Vector3(x + dx, 0.6, z), "x", 10)


# ===== 정류장 =====
static func _stop(k: MeshKit, modern: bool) -> void:
	_slab(k, -0.9, 1.3, -3.2, 3.2, 0.06, Color("#b9b6ad"))
	if modern:
		k.paint(Color("#4d565d"), 0.4, 0.7, 0.2)
		for z: float in [-2.6, 0.0, 2.6]: k.box(Vector3(0.09, 2.5, 0.09), Vector3(0.95, 1.3, z), 0.01)
		k.box(Vector3(1.7, 0.1, 5.8), Vector3(0.35, 2.6, 0), 0.03)
		k.glass(); k.box(Vector3(0.04, 2.0, 5.2), Vector3(1.0, 1.35, 0), 0.0); k.box(Vector3(1.0, 2.0, 0.04), Vector3(0.45, 1.35, 2.65), 0.0)
		k.glow(Color("#dfeeff"), 0.8, true); k.box(Vector3(1.1, 0.04, 4.8), Vector3(0.35, 2.53, 0), 0.0)
		k.glow(Color("#7fd0ff"), 0.7); k.box(Vector3(0.1, 1.5, 0.95), Vector3(0.4, 1.35, -2.75), 0.02)
	else:
		k.wood(Color("#6d4a30"))
		for z: float in [-2.2, 2.2]:
			for x: float in [-0.35, 0.95]: k.box(Vector3(0.13, 2.4, 0.13), Vector3(x, 1.25, z), 0.02)
		k.wood(Color("#8a6644")); k.box(Vector3(0.07, 1.7, 4.4), Vector3(1.0, 1.15, 0), 0.01)
		k.livery(1, 0.6, 0.1, 0.4); k.extrude([Vector2(1.35, 2.45), Vector2(0.3, 2.95), Vector2(-0.75, 2.45)], -2.7, 2.7, 0.3)
	k.wood(Color("#94704b")); k.box(Vector3(0.45, 0.07, 2.8), Vector3(0.68, 0.55, 0), 0.02)
	k.iron(); for z: float in [-1.1, 1.1]: k.box(Vector3(0.4, 0.5, 0.07), Vector3(0.68, 0.3, z), 0.01)
	k.steel(); k.cyl(0.05, 3.0, Vector3(-0.6, 1.5, -2.9), "y", 8)
	k.livery(1, 0.4, 0.1, 0.1); k.cyl(0.42, 0.06, Vector3(-0.6, 2.8, -2.9), "z", 18)
	k.paint(Color("#f3f1ea"), 0.5, 0.0, 0.1); k.box(Vector3(0.5, 0.16, 0.08), Vector3(-0.6, 2.8, -2.9), 0.0)
