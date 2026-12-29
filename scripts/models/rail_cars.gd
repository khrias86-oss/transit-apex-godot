class_name RailCars
extends RefCounted

# 디젤·전기·고속열차, 객차, 화물별 화차. RailModels의 바퀴·대차·연결기를 함께 쓴다.

const L_WAGON: float = 14.0


# ===== 1950년대 전기식 디젤기관차 (박스형, 둥근 앞코) 17m =====
static func diesel_loco(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	for z: float in [-5.0, 5.0]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 3.6, 0.5, true)
		RailModels.wheelset(k, 0.0, 0.5)
	k.home()
	k.iron()
	k.box(Vector3(2.7, 0.34, 15.9), Vector3(0, 1.28, 0.2), 0.03)
	RailModels.buffer_beam(k, 8.2, 1.0, Color("#2a2c2f"))
	# 차체: 뒤는 곧고 앞은 둥근 코로 오므라든다
	var w: float = 2.92
	k.livery(1, 0.26, 0.05, 0.22)
	var prof: Array = MeshKit.body_profile(w, 1.30, 3.98, 0.62, 0.08, 9)
	k.extrude(prof, 0, 0, 0.45, [[-5.9, 1.0, 1.0, 0.0], [8.15, 1.0, 1.0, 0.0]], false, true)
	# 앞코: 아래 코와 위 운전실을 두 덩어리로
	var nose: Array = MeshKit.body_profile(w, 1.02, 2.92, 0.55, 0.12, 9)
	k.extrude(nose, 0, 0, 1.0, [[-8.42, 0.42, 0.55, 0.95], [-8.36, 0.66, 0.78, 0.44], [-8.20, 0.82, 0.90, 0.19], [-7.85, 0.94, 0.965, 0.06], [-7.3, 0.99, 0.99, 0.02], [-6.4, 1.0, 1.0, 0.0], [-5.9, 1.0, 1.0, 0.0]], true, false)
	var cab: Array = MeshKit.body_profile(w, 2.60, 3.98, 0.62, 0.05, 9)
	k.extrude(cab, 0, 0, 0.7, [[-7.10, 0.86, 0.88, 0.30], [-6.98, 0.93, 0.95, 0.13], [-6.72, 0.985, 0.99, 0.03], [-6.3, 1.0, 1.0, 0.0], [-5.9, 1.0, 1.0, 0.0]], true, false)
	# 앞창(두 장, 뒤로 누움)과 와이퍼
	for s: float in [-1.0, 1.0]:
		var keep: Transform3D = k.xf
		k.xf = Transform3D(Basis.from_euler(Vector3(-0.30, s * 0.16, 0)), Vector3(s * 0.60, 3.30, -7.02))
		k.paint(Color("#c6cacd"), 0.3, 0.8, 0.1)
		k.box(Vector3(1.02, 0.56, 0.12), Vector3.ZERO, 0.04)
		k.glass()
		k.box(Vector3(0.90, 0.44, 0.15), Vector3(0, 0, -0.005), 0.03)
		if lod == 0:
			k.iron()
			k.tube([Vector3(s * 0.3, -0.24, -0.09), Vector3(s * -0.1, 0.14, -0.09)], 0.011, 5)
		k.xf = keep
	# 가운데 전조등과 양옆 등
	k.paint(Color("#c6cacd"), 0.25, 0.9, 0.1)
	k.lathe([[-8.44, 0.19], [-8.30, 0.24]], Vector3(0, 2.42, 0), "z", 20)
	k.glow(Color("#fff2cf"), 0.9, true)
	k.cyl(0.15, 0.03, Vector3(0, 2.42, -8.45), "z", 18)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#c6cacd"), 0.25, 0.9, 0.1)
		k.cyl(0.13, 0.16, Vector3(s * 0.78, 1.72, -8.22), "z", 14)
		k.glow(Color("#ffeec4"), 0.6, true)
		k.cyl(0.10, 0.03, Vector3(s * 0.78, 1.72, -8.31), "z", 14)
	# 배장기
	k.paint(Color("#2b2d31"), 0.5, 0.4, 0.6)
	k.extrude([Vector2(-1.35, 0.28), Vector2(1.35, 0.28), Vector2(1.42, 1.08), Vector2(-1.42, 1.08)], 0, 0, 0.5, [[-8.38, 0.62, 1.0, 0.0], [-7.9, 0.9, 1.0, 0.0], [-7.2, 1.0, 1.0, 0.0]])
	k.iron()
	k.box(Vector3(0.24, 0.22, 0.5), Vector3(0, 0.98, -8.5), 0.04)
	# 보조색 띠: 앞코에서 뒤까지 흐르는 두 줄
	for s: float in [-1.0, 1.0]:
		k.livery(2, 0.26, 0.05, 0.15)
		k.box(Vector3(0.012, 0.30, 14.1), Vector3(s * (w * 0.5 + 0.004), 2.30, 1.1), 0.0)
		k.box(Vector3(0.012, 0.07, 14.1), Vector3(s * (w * 0.5 + 0.004), 2.02, 1.1), 0.0)
		k.box(Vector3(0.012, 0.07, 14.1), Vector3(s * (w * 0.5 + 0.004), 1.48, 1.1), 0.0)
		# 운전실 옆창과 문
		k.side_window(s, w * 0.5 - 0.01, 3.02, -5.35, 0.85, 0.62, Color("#c6cacd"), false)
		k.livery(1, 0.3, 0.05, 0.3, 0.85)
		k.box(Vector3(0.03, 1.95, 0.72), Vector3(s * (w * 0.5 + 0.004), 2.32, -4.25), 0.012)
		k.side_window(s, w * 0.5 + 0.012, 2.95, -4.25, 0.42, 0.50, Color("#c6cacd"), false)
		k.bright_steel()
		for dz: float in [-0.46, 0.46]:
			k.tube([Vector3(s * (w * 0.5 + 0.07), 1.3, -4.25 + dz), Vector3(s * (w * 0.5 + 0.07), 2.9, -4.25 + dz)], 0.018, 6)
		k.iron()
		for i: int in range(3):
			k.box(Vector3(0.20, 0.03, 0.5), Vector3(s * 1.36, 0.42 + 0.30 * float(i), -4.25), 0.0)
		# 둥근 창과 흡기 그릴
		for z: float in [-2.6, 0.9, 4.4]:
			k.paint(Color("#c6cacd"), 0.3, 0.8, 0.1)
			k.cyl(0.30, 0.05, Vector3(s * (w * 0.5 + 0.005), 2.98, z), "x", 24)
			k.glass()
			k.cyl(0.24, 0.07, Vector3(s * (w * 0.5 + 0.005), 2.98, z), "x", 22)
		for z: float in [-1.0, 2.6, 6.2]:
			louver(k, Vector3(s * (w * 0.5 + 0.006), 3.05, z), s, 1.5, 0.62)
		k.rivets(s, w * 0.5 + 0.004, 1.40, -5.6, 7.9, 0.24, 0.013)
		# 연료통
		k.paint(Color("#232529"), 0.5, 0.4, 0.6)
		k.cyl(0.42, 3.0, Vector3(s * 0.85, 0.80, 0), "z", 18, 0.05)
	# 지붕: 배기구, 냉각 팬, 기적
	k.iron()
	for z: float in [-0.5, 1.2]:
		k.box(Vector3(0.8, 0.16, 0.45), Vector3(0, 4.03, z), 0.04)
		k.paint(Color("#0a0a0a"), 1.0)
		k.box(Vector3(0.62, 0.18, 0.28), Vector3(0, 4.035, z), 0.0)
		k.iron()
	for z: float in [3.6, 5.1, 6.6]:
		k.cyl(0.62, 0.14, Vector3(0, 4.02, z), "y", 28, 0.02)
		k.paint(Color("#0c0d0e"), 0.9, 0.2)
		k.cyl(0.55, 0.15, Vector3(0, 4.022, z), "y", 26)
		k.steel()
		if lod == 0:
			for i: int in range(7):
				var a: float = TAU * float(i) / 7.0
				k.at(Vector3(0, 4.10, z), Vector3(0, a, 0))
				k.box(Vector3(0.10, 0.012, 0.50), Vector3(0, 0, 0.29), 0.0)
			k.home()
			for r: float in [0.18, 0.36, 0.54]:
				k.lathe([[4.115, r - 0.012], [4.115, r + 0.012], [4.13, r]], Vector3(0, 0, z), "y", 26, 0.9, false)
		k.iron()
	k.brass()
	for s: float in [-0.12, 0.12]:
		k.lathe([[-6.65, 0.075], [-6.45, 0.03], [-6.15, 0.025]], Vector3(s, 4.06, 0), "z", 12)
	return k


# 옆면 흡기 그릴: 테두리와 기울어진 날
static func louver(k: MeshKit, p: Vector3, s: float, w: float, h: float) -> void:
	k.paint(Color("#3a3d42"), 0.45, 0.6, 0.4)
	k.box(Vector3(0.03, h + 0.08, w + 0.08), p, 0.01)
	k.paint(Color("#111214"), 0.9)
	k.box(Vector3(0.034, h, w), p + Vector3(s * 0.002, 0, 0), 0.0)
	if k.lod > 0:
		return
	k.paint(Color("#6d7278"), 0.4, 0.7, 0.4)
	var n: int = int(h / 0.075)
	for i: int in range(n):
		var y: float = p.y - h * 0.5 + h * (float(i) + 0.5) / float(n)
		var a := Vector3(p.x + s * 0.018, y - 0.026, p.z - w * 0.5)
		var b := Vector3(p.x + s * 0.045, y + 0.012, p.z - w * 0.5)
		var d := Vector3(0, 0, w)
		if s > 0.0: k.quad(b, a, a + d, b + d)
		else: k.quad(a, b, b + d, a + d)


# 접힌 마름모꼴이 아니라 한 팔 집전장치
static func pantograph(k: MeshKit, z: float, y: float, dir: float = 1.0) -> void:
	k.paint(Color("#7a2f22"), 0.4)
	for s: float in [-0.5, 0.5]:
		for dz: float in [-0.45, 0.45]:
			k.lathe([[0.0, 0.05], [0.05, 0.09], [0.08, 0.05], [0.13, 0.09], [0.16, 0.05], [0.21, 0.085], [0.24, 0.04]], Vector3(s, y, z + dz), "y", 12)
	k.steel()
	for s: float in [-0.5, 0.5]:
		k.box(Vector3(0.06, 0.05, 1.1), Vector3(s, y + 0.27, z), 0.01)
	k.tube([Vector3(0, y + 0.30, z + dir * 0.45), Vector3(0, y + 1.0, z - dir * 0.65)], 0.045)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.10, y + 1.0, z - dir * 0.65), Vector3(s * 0.42, y + 1.62, z + dir * 0.30)], 0.026)
	k.tube([Vector3(0, y + 0.30, z + dir * 0.25), Vector3(0, y + 0.93, z - dir * 0.72)], 0.022)
	k.paint(Color("#2b2b2d"), 0.6, 0.5)
	for dz: float in [-0.14, 0.14]:
		k.tube([Vector3(-0.85, y + 1.52, z + dir * 0.30 + dz), Vector3(-0.62, y + 1.66, z + dir * 0.30 + dz), Vector3(0.62, y + 1.66, z + dir * 0.30 + dz), Vector3(0.85, y + 1.52, z + dir * 0.30 + dz)], 0.024)


# ===== 1970년대 전기기관차 (양쪽 운전실) 16.5m =====
static func electric_loco(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	for z: float in [-4.6, 4.6]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 3.0, 0.62, true)
	k.home()
	var w: float = 2.96
	k.iron()
	k.box(Vector3(2.7, 0.36, 15.4), Vector3(0, 1.32, 0), 0.03)
	RailModels.buffer_beam(k, -8.0, -1.0, Color("#33363a"))
	RailModels.buffer_beam(k, 8.0, 1.0, Color("#33363a"))
	k.livery(1, 0.24, 0.05, 0.2)
	var prof: Array = MeshKit.body_profile(w, 1.36, 3.86, 0.34, 0.10, 7)
	k.extrude(prof, 0, 0, 0.5, [[-7.96, 0.90, 0.80, 0.27], [-7.80, 0.955, 0.90, 0.13], [-7.0, 1.0, 0.985, 0.02], [-6.5, 1.0, 1.0, 0.0], [6.5, 1.0, 1.0, 0.0], [7.0, 1.0, 0.985, 0.02], [7.80, 0.955, 0.90, 0.13], [7.96, 0.90, 0.80, 0.27]])
	for d: float in [-1.0, 1.0]:
		# 큰 앞창과 등, 앞면 보조색
		k.livery(2, 0.26, 0.05, 0.15)
		k.box(Vector3(2.62, 0.52, 0.05), Vector3(0, 1.98, d * 7.95), 0.02)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(s * 0.62, 2.95, d * 7.90), Vector3(d * 0.20, 0, 0))
			k.paint(Color("#1c1e21"), 0.5)
			k.box(Vector3(1.18, 0.82, 0.10), Vector3.ZERO, 0.04)
			k.glass()
			k.box(Vector3(1.06, 0.70, 0.13), Vector3.ZERO, 0.03)
			if lod == 0:
				k.iron()
				k.tube([Vector3(s * 0.45, -0.38, d * 0.08), Vector3(s * -0.12, 0.20, d * 0.08)], 0.012, 5)
			k.home()
			k.paint(Color("#c6cacd"), 0.3, 0.8, 0.1)
			k.box(Vector3(0.52, 0.24, 0.10), Vector3(s * 0.92, 1.98, d * 7.97), 0.03)
			k.glow(Color("#fff4d8"), 0.8, true)
			k.cyl(0.085, 0.03, Vector3(s * 1.04, 1.98, d * 8.03), "z", 14)
			k.glow(Color("#ff3020"), 0.35, true)
			k.cyl(0.07, 0.03, Vector3(s * 0.80, 1.98, d * 8.03), "z", 14)
		k.glow(Color("#fff4d8"), 0.8, true)
		k.box(Vector3(0.40, 0.16, 0.04), Vector3(0, 3.62, d * 7.72), 0.02)
	for s: float in [-1.0, 1.0]:
		k.livery(2, 0.26, 0.05, 0.15)
		k.box(Vector3(0.012, 0.52, 13.2), Vector3(s * (w * 0.5 + 0.004), 1.98, 0), 0.0)
		for d: float in [-1.0, 1.0]:
			k.side_window(s, w * 0.5 - 0.005, 2.98, d * 6.75, 0.72, 0.66, Color("#c6cacd"), false)
			k.livery(1, 0.3, 0.05, 0.3, 0.86)
			k.box(Vector3(0.03, 2.0, 0.66), Vector3(s * (w * 0.5 + 0.004), 2.46, d * 5.85), 0.012)
			k.side_window(s, w * 0.5 + 0.012, 3.0, d * 5.85, 0.36, 0.52, Color("#c6cacd"), false)
			k.bright_steel()
			for dz: float in [-0.42, 0.42]:
				k.tube([Vector3(s * (w * 0.5 + 0.06), 1.3, d * 5.85 + dz), Vector3(s * (w * 0.5 + 0.06), 2.9, d * 5.85 + dz)], 0.017, 6)
		for i: int in range(5):
			louver(k, Vector3(s * (w * 0.5 + 0.006), 2.98, -3.6 + 1.8 * float(i)), s, 1.45, 0.86)
		if lod < 2:
			k.paint(Color("#3a3d42"), 0.6, 0.4, 0.6)
			for z: float in [-1.4, 1.4]:
				k.box(Vector3(0.9, 0.62, 2.2), Vector3(s * 0.88, 0.86, z), 0.05)
	# 지붕 장치
	k.paint(Color("#5b6066"), 0.55, 0.3, 0.4)
	k.box(Vector3(1.9, 0.20, 5.2), Vector3(0, 3.94, 0), 0.05)
	for z: float in [-1.6, 0.0, 1.6]:
		k.paint(Color("#16181a"), 0.8, 0.2)
		k.cyl(0.50, 0.06, Vector3(0, 4.05, z), "y", 22)
	pantograph(k, -5.0, 3.86, 1.0)
	pantograph(k, 5.0, 3.86, -1.0)
	k.copper()
	k.tube([Vector3(0.75, 4.18, -4.4), Vector3(0.75, 4.18, 4.4)], 0.022)
	k.paint(Color("#7a2f22"), 0.4)
	for z: float in [-3.4, -1.1, 1.1, 3.4]:
		k.cyl(0.05, 0.28, Vector3(0.75, 4.03, z), "y", 8)
	return k


# ===== 고속열차 =====
# 앞머리 차 25m. 뾰족한 코에서 둥근 차체로
static func hsr_head(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	for z: float in [-7.0, 8.6]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 2.5, 0.44)
	k.home()
	var w: float = 3.20
	var p: Array = _hsr_profile(w)
	k.livery(1, 0.14, 0.05, 0.1)
	var st: Array = []
	for i: int in range(17):
		var t: float = float(i) / 16.0
		var z: float = lerpf(-12.4, -3.4, t)
		st.append([z] + _nose(t))
	st.append([12.4, 1.0, 1.0, 0.0])
	k.extrude(p, 0, 0, 0.9, st)
	# 앞유리: 코 위에 얹힌 검은 곡면
	k.glass()
	var shield: Array = []
	for i: int in range(7):
		var t: float = 0.36 + 0.30 * float(i) / 6.0
		var z: float = lerpf(-12.4, -3.4, t)
		var ns: Array = _nose(t)
		var top: float = 3.72 * float(ns[1]) + float(ns[2]) + 0.03
		var half: float = lerpf(0.55, 0.98, sin(PI * clampf(0.15 + 0.70 * float(i) / 6.0, 0.0, 1.0))) * float(ns[0])
		var row: Array = []
		for j: int in range(9):
			var u: float = float(j) / 8.0 * 2.0 - 1.0
			row.append(Vector3(u * half, top - pow(absf(u), 2.4) * 0.17 * half, z))
		shield.append(row)
	for i: int in range(6):
		for j: int in range(8):
			k.quad(shield[i][j], shield[i][j + 1], shield[i + 1][j + 1], shield[i + 1][j])
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#0f1113"), 0.2)
		k.at(Vector3(s * 0.98, 1.72, -10.55), Vector3(0.12, s * -0.42, s * 0.25))
		k.box(Vector3(0.16, 0.13, 0.75), Vector3.ZERO, 0.05)
		k.glow(Color("#f2f7ff"), 0.95, true)
		k.box(Vector3(0.10, 0.06, 0.77), Vector3(s * 0.02, 0.0, -0.02), 0.02)
		k.home()
	_hsr_body(k, w, -3.2, 12.2, true)
	k.iron()
	k.box(Vector3(2.7, 0.5, 9.0), Vector3(0, 0.92, 0.8), 0.06)
	return k


# 코의 비율: 가로, 세로, 들어 올림. t는 코끝 0에서 차체 1까지. 끝에서 꺾이지 않게 이어진다
static func _nose(t: float) -> Array:
	var f: float = pow(sin(t * PI * 0.5), 0.60)
	var g: float = 1.0 - pow(1.0 - t, 1.75)
	return [lerpf(0.12, 1.0, f), lerpf(0.15, 1.0, lerpf(f, g, 0.80)), lerpf(0.80, 0.0, f)]


static func _hsr_profile(w: float) -> Array:
	return MeshKit.body_profile(w, 0.78, 3.72, 0.95, 0.42, 9)


# 고속열차 옆면: 이어진 창 띠, 문, 보조색 줄
static func _hsr_body(k: MeshKit, w: float, z0: float, z1: float, with_door: bool) -> void:
	var mid: float = (z0 + z1) * 0.5
	var len: float = z1 - z0
	for s: float in [-1.0, 1.0]:
		var x: float = s * (w * 0.5 + 0.003)
		k.paint(Color("#0d1116"), 0.12)
		k.box(Vector3(0.012, 0.72, len - 2.6), Vector3(x, 2.42, mid), 0.0)
		k.lit_glass()
		var n: int = int((len - 3.0) / 1.55)
		for i: int in range(n):
			k.box(Vector3(0.016, 0.56, 1.16), Vector3(x, 2.42, mid - float(n - 1) * 0.775 + 1.55 * float(i)), 0.0)
		k.livery(2, 0.16, 0.05, 0.08)
		k.box(Vector3(0.013, 0.16, len), Vector3(x, 1.84, mid), 0.0)
		k.box(Vector3(0.013, 0.05, len), Vector3(x, 1.68, mid), 0.0)
		if with_door:
			for z: float in [z1 - 0.95]:
				k.paint(Color("#8f959b"), 0.3, 0.4, 0.2)
				k.box(Vector3(0.02, 1.98, 0.96), Vector3(x, 2.12, z), 0.01)
				k.livery(1, 0.16, 0.05, 0.1, 0.94)
				k.box(Vector3(0.026, 1.92, 0.90), Vector3(x, 2.12, z), 0.01)
				k.lit_glass()
				k.box(Vector3(0.032, 0.72, 0.40), Vector3(x, 2.50, z), 0.0)
	# 지붕 냉방기 덮개
	k.livery(1, 0.3, 0.05, 0.25, 0.80)
	k.box(Vector3(1.6, 0.09, len * 0.42), Vector3(0, 3.72, mid), 0.03)


static func hsr_car(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	for z: float in [-8.6, 8.6]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 2.5, 0.44)
	k.home()
	var w: float = 3.20
	k.livery(1, 0.14, 0.05, 0.1)
	k.extrude(_hsr_profile(w), -12.2, 12.2, 0.9)
	_hsr_body(k, w, -12.0, 12.0, true)
	k.iron()
	k.box(Vector3(2.7, 0.5, 13.0), Vector3(0, 0.92, 0), 0.06)
	pantograph(k, 4.0, 3.74, 1.0)
	for d: float in [-1.0, 1.0]:
		k.rubber()
		k.extrude(MeshKit.body_profile(w * 0.90, 0.95, 3.58, 0.85, 0.35, 6), d * 12.2 - 0.14, d * 12.2 + 0.14, 0.9)
	return k


# ===== 객차 =====
# style 0: 1950년대 목재 무늬와 둥근 지붕, 1: 1970년대 강철, 2: 우편·수화물차
static func coach(lod: int, style: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.6
	for z: float in [-6.6, 6.6]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 2.5, 0.46)
	k.home()
	var w: float = 2.86
	k.iron()
	k.box(Vector3(2.6, 0.24, hl * 2.0 - 0.1), Vector3(0, 1.14, 0), 0.02)
	RailModels.buffer_beam(k, -hl, -1.0, Color("#26282b"))
	RailModels.buffer_beam(k, hl, 1.0, Color("#26282b"))
	k.livery(1, 0.32, 0.0, 0.28)
	k.extrude(MeshKit.body_profile(w, 1.18, 3.20, 0.05, 0.10, 3), -hl + 0.06, hl - 0.06, 0.5)
	# 지붕
	k.paint(Color("#3c3f42") if style != 1 else Color("#8a8f94"), 0.6, 0.25, 0.55)
	k.extrude(MeshKit.arch_profile(w + 0.12, 3.16, 3.22, 3.92, 16), -hl - 0.02, hl + 0.02, 0.5)
	if style == 0 or style == 2:
		# 채광 지붕(가운데 솟은 부분)과 환기구
		k.paint(Color("#3c3f42"), 0.6, 0.25, 0.55)
		k.extrude(MeshKit.arch_profile(1.5, 3.80, 4.02, 4.16, 8), -hl + 0.9, hl - 0.9, 0.5)
		k.lit_glass()
		for s: float in [-1.0, 1.0]:
			for i: int in range(9):
				k.box(Vector3(0.02, 0.12, 0.95), Vector3(s * 0.752, 3.93, -7.2 + 1.8 * float(i)), 0.0)
		k.iron()
		for i: int in range(5):
			k.lathe([[4.10, 0.09], [4.22, 0.09], [4.24, 0.16], [4.32, 0.12], [4.34, 0.01]], Vector3(0, 0, -6.4 + 3.2 * float(i)), "y", 14, 0.7, false)
	else:
		k.paint(Color("#6d7278"), 0.6, 0.3, 0.5)
		for z: float in [-6.0, 0.0, 6.0]:
			k.box(Vector3(1.5, 0.22, 2.2), Vector3(0, 3.94, z), 0.06)
	for s: float in [-1.0, 1.0]:
		var x: float = w * 0.5
		k.livery(2, 0.3, 0.0, 0.2)
		if style == 1:
			k.box(Vector3(0.012, 0.92, hl * 2.0 - 0.2), Vector3(s * (x + 0.004), 2.52, 0), 0.0)
		else:
			k.box(Vector3(0.012, 0.045, hl * 2.0 - 0.2), Vector3(s * (x + 0.004), 1.36, 0), 0.0)
			k.box(Vector3(0.012, 0.045, hl * 2.0 - 0.2), Vector3(s * (x + 0.004), 1.96, 0), 0.0)
			k.box(Vector3(0.012, 0.045, hl * 2.0 - 0.2), Vector3(s * (x + 0.004), 3.08, 0), 0.0)
		if style == 2:
			for z: float in [-4.4, 4.4]:
				k.livery(1, 0.36, 0.0, 0.35, 0.86)
				k.box(Vector3(0.05, 1.85, 1.9), Vector3(s * (x + 0.02), 2.14, z), 0.012)
				k.steel()
				k.box(Vector3(0.05, 0.06, 4.2), Vector3(s * (x + 0.05), 3.10, z), 0.01)
				k.box(Vector3(0.05, 0.30, 0.05), Vector3(s * (x + 0.06), 2.10, z - 0.75), 0.01)
			for z: float in [-1.3, 0.0, 1.3]:
				k.side_window(s, x, 2.62, z, 0.70, 0.52, Color("#8b5a34"))
		else:
			var n: int = 10
			for i: int in range(n):
				k.side_window(s, x, 2.52, -6.75 + 1.5 * float(i), 1.02 if style == 1 else 0.92, 0.78, Color("#b9bec2") if style == 1 else Color("#8b5a34"))
		for z: float in [-8.75, 8.75]:
			k.livery(1, 0.32, 0.0, 0.3, 0.86)
			k.box(Vector3(0.03, 1.86, 0.78), Vector3(s * (x + 0.006), 2.14, z), 0.012)
			k.side_window(s, x + 0.016, 2.60, z, 0.40, 0.62, Color("#b9bec2"))
			k.brass()
			for dz: float in [-0.50, 0.50]:
				k.tube([Vector3(s * (x + 0.06), 1.35, z + dz), Vector3(s * (x + 0.06), 2.6, z + dz)], 0.017, 6)
			k.iron()
			for i: int in range(2):
				k.box(Vector3(0.30, 0.03, 0.80), Vector3(s * 1.30, 0.55 + 0.32 * float(i), z), 0.0)
		if style != 1:
			k.rivets(s, x + 0.003, 1.26, -hl + 0.2, hl - 0.2, 0.22, 0.011)
	# 밑 장비
	k.iron()
	for b: Array in [[-0.75, -1.6, 1.1], [0.75, 0.6, 1.6], [-0.7, 1.6, 0.8]]:
		k.box(Vector3(0.75, 0.46, float(b[2])), Vector3(b[0], 0.82, b[1]), 0.03)
	k.cyl(0.21, 1.5, Vector3(0.75, 0.80, -1.8), "z", 14, 0.03)
	# 통로막
	for d: float in [-1.0, 1.0]:
		k.rubber()
		k.box(Vector3(1.06, 2.05, 0.22), Vector3(0, 2.26, d * (hl + 0.08)), 0.05)
		k.paint(Color("#0b0c0d"), 1.0)
		k.box(Vector3(0.80, 1.85, 0.24), Vector3(0, 2.22, d * (hl + 0.085)), 0.0)
		k.glow(Color("#ff3020"), 0.3, true)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.065, 0.06, Vector3(s * 1.12, 3.0, d * (hl - 0.03)), "z", 10)
	return k


# ===== 화차 =====
static func _wagon_base(k: MeshKit, hl: float, frame: Color = Color("#2c2e31")) -> void:
	for z: float in [-hl + 2.2, hl - 2.2]:
		k.at(Vector3(0, 0, z))
		RailModels.bogie(k, 1.9, 0.46)
	k.home()
	k.paint(frame, 0.55, 0.3, 0.6)
	k.box(Vector3(0.62, 0.34, hl * 2.0 - 0.2), Vector3(0, 1.0, 0), 0.03)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.12, 0.26, hl * 2.0 - 0.1), Vector3(s * 1.28, 1.08, 0), 0.02)
	RailModels.buffer_beam(k, -hl, -1.0, frame)
	RailModels.buffer_beam(k, hl, 1.0, frame)
	if k.lod == 0:
		k.iron()
		k.cyl(0.17, 0.95, Vector3(0.62, 0.78, 0.4), "z", 12, 0.02)
		k.tube([Vector3(-0.6, 0.72, -hl + 0.3), Vector3(-0.6, 0.72, hl - 0.3)], 0.025, 6)
		k.paint(Color("#c9a227"), 0.4, 0.3)
		k.lathe([[0.0, 0.20], [0.03, 0.20]], Vector3(1.40, 1.15, hl - 1.3), "x", 16)


# 무개차(석탄, 광석, 자갈, 곡물): 호퍼 모양
static func hopper(lod: int, body: Color, load_color: Color, fill: float = 0.42, covered: bool = false) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 6.6
	_wagon_base(k, hl)
	var h0: float = 1.24
	var h1: float = 3.30
	k.paint(body, 0.55, 0.15, 0.7)
	var hw: float = 1.44
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, h1 - h0, hl * 2.0 - 0.7), Vector3(s * hw, (h0 + h1) * 0.5, 0), 0.01)
		k.box(Vector3(0.14, 0.12, hl * 2.0 - 0.6), Vector3(s * hw, h1, 0), 0.02)
		for i: int in range(9):
			k.box(Vector3(0.12, h1 - h0, 0.11), Vector3(s * (hw + 0.07), (h0 + h1) * 0.5, -5.6 + 1.4 * float(i)), 0.012)
		k.rivets(s, hw + 0.032, h0 + 0.12, -5.9, 5.9, 0.2, 0.013)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(hw * 2.0, h1 - h0, 0.06), Vector3(0, (h0 + h1) * 0.5, d * (hl - 0.38)), 0.01)
		k.box(Vector3(hw * 2.0 + 0.1, 0.12, 0.14), Vector3(0, h1, d * (hl - 0.38)), 0.02)
		for x: float in [-0.75, 0.0, 0.75]:
			k.box(Vector3(0.11, h1 - h0, 0.12), Vector3(x, (h0 + h1) * 0.5, d * (hl - 0.30)), 0.012)
	# 바닥으로 좁아지는 배출구
	for z: float in [-1.35, 1.35]:
		k.extrude([Vector2(-1.3, 1.24), Vector2(-0.45, 0.62), Vector2(0.45, 0.62), Vector2(1.3, 1.24)], z - 1.0, z + 1.0, 0.4)
	k.box(Vector3(hw * 2.0, 0.05, hl * 2.0 - 0.8), Vector3(0, h0, 0), 0.0)
	if covered:
		k.paint(body.lightened(0.08), 0.5, 0.2, 0.5)
		k.extrude(MeshKit.arch_profile(hw * 2.0 + 0.1, h1, h1 + 0.03, h1 + 0.52, 10), -hl + 0.35, hl - 0.35, 0.6)
		k.iron()
		for i: int in range(4):
			k.cyl(0.32, 0.12, Vector3(0, h1 + 0.54, -4.2 + 2.8 * float(i)), "y", 16, 0.02)
		k.steel()
		k.box(Vector3(0.5, 0.03, hl * 2.0 - 1.4), Vector3(0.75, h1 + 0.50, 0), 0.0)
	elif fill > 0.0:
		RailModels.coal_heap(k, Vector3(0, h1 - 0.28, 0), Vector2(hw * 2.0 - 0.08, hl * 2.0 - 0.9), fill, load_color, 0.20)
	return k


static func box_wagon(lod: int, body: Color, reefer: bool = false) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 6.8
	_wagon_base(k, hl)
	var w: float = 2.80
	k.paint(body, 0.55, 0.05 if not reefer else 0.2, 0.55)
	k.extrude(MeshKit.body_profile(w, 1.22, 3.40, 0.04, 0.04, 2), -hl + 0.12, hl - 0.12, 0.5)
	k.paint(Color("#4b4e52") if not reefer else Color("#d5d9dc"), 0.6, 0.35, 0.55)
	k.extrude(MeshKit.arch_profile(w + 0.12, 3.37, 3.42, 3.88, 12), -hl + 0.04, hl - 0.04, 0.5)
	for s: float in [-1.0, 1.0]:
		var x: float = w * 0.5
		if not reefer and lod == 0:
			# 세로 널판
			k.paint(body.darkened(0.12), 0.7, 0.0, 0.7)
			for i: int in range(43):
				var z: float = -6.4 + 0.305 * float(i)
				if absf(z) > 1.15:
					k.box(Vector3(0.012, 2.05, 0.02), Vector3(s * (x + 0.002), 2.30, z), 0.0)
		k.paint(body.darkened(0.25), 0.5, 0.4, 0.5)
		for z: float in [-6.4, -4.7, -3.0, 3.0, 4.7, 6.4]:
			k.box(Vector3(0.07, 2.16, 0.09), Vector3(s * (x + 0.03), 2.31, z), 0.01)
		for z: float in [-3.85, 3.85]:
			var keep: Transform3D = k.xf
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.92 * (1.0 if z > 0.0 else -1.0)), Vector3(s * (x + 0.02), 2.31, z))
			k.box(Vector3(0.05, 0.08, 2.5), Vector3.ZERO, 0.0)
			k.xf = keep
		k.paint(body.lightened(0.06), 0.5, 0.1, 0.5)
		k.box(Vector3(0.07, 2.06, 2.2), Vector3(s * (x + 0.05), 2.28, 0), 0.015)
		k.steel()
		k.box(Vector3(0.05, 0.07, 4.7), Vector3(s * (x + 0.07), 3.34, 1.15), 0.01)
		k.box(Vector3(0.05, 0.07, 4.7), Vector3(s * (x + 0.07), 1.24, 1.15), 0.01)
		k.tube([Vector3(s * (x + 0.10), 1.55, -0.85), Vector3(s * (x + 0.13), 1.8, -0.85), Vector3(s * (x + 0.10), 2.2, -0.85)], 0.018, 6)
		for i: int in range(6):
			k.tube([Vector3(s * (x + 0.05), 1.35 + 0.34 * float(i), 6.0), Vector3(s * (x + 0.05), 1.35 + 0.34 * float(i), 6.45)], 0.013, 5)
	if reefer:
		k.paint(Color("#7d848a"), 0.5, 0.4, 0.4)
		k.box(Vector3(1.9, 1.3, 0.35), Vector3(0, 2.55, hl - 0.02), 0.04)
	return k


# 유조차
static func tank_wagon(lod: int, body: Color) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 6.7
	_wagon_base(k, hl)
	k.paint(body, 0.32, 0.25, 0.6)
	var cy: float = 2.42
	k.lathe([[-6.05, 0.05], [-6.02, 0.45], [-5.90, 0.85], [-5.68, 1.10], [-5.45, 1.18], [5.45, 1.18], [5.68, 1.10], [5.90, 0.85], [6.02, 0.45], [6.05, 0.05]], Vector3(0, cy, 0), "z", 36, 0.9)
	k.paint(body.darkened(0.3), 0.45, 0.4, 0.6)
	for z: float in [-4.4, -1.6, 1.6, 4.4]:
		k.lathe([[z - 0.05, 1.195], [z + 0.05, 1.195]], Vector3(0, cy, 0), "z", 36)
	for z: float in [-3.9, 3.9]:
		k.box(Vector3(2.3, 0.55, 0.35), Vector3(0, 1.42, z), 0.03)
	k.iron()
	k.cyl(0.42, 0.34, Vector3(0, cy + 1.28, 0), "y", 22, 0.03)
	k.cyl(0.11, 0.24, Vector3(0.55, cy + 1.16, 0.7), "y", 12)
	k.steel()
	for x: float in [-0.55, 0.55]:
		k.box(Vector3(0.36, 0.03, 4.4), Vector3(x, cy + 1.20, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.80, cy + 1.95, -2.2), Vector3(s * 0.80, cy + 1.95, 2.2)], 0.02, 6)
		for z: float in [-2.2, 0.0, 2.2]:
			k.tube([Vector3(s * 0.80, cy + 1.05, z), Vector3(s * 0.80, cy + 1.95, z)], 0.018, 6)
		k.tube([Vector3(s * 1.30, 1.2, 0.25), Vector3(s * 1.22, cy + 0.6, 0.25), Vector3(s * 0.72, cy + 1.25, 0.25)], 0.02, 6)
		k.tube([Vector3(s * 1.30, 1.2, -0.25), Vector3(s * 1.22, cy + 0.6, -0.25), Vector3(s * 0.72, cy + 1.25, -0.25)], 0.02, 6)
		for i: int in range(7):
			var t: float = float(i) / 6.0
			var p := Vector3(s * lerpf(1.29, 1.05, t * t), lerpf(1.3, cy + 0.95, t), 0)
			k.tube([p + Vector3(0, 0, -0.25), p + Vector3(0, 0, 0.25)], 0.013, 5)
	k.livery(1, 0.35, 0.0, 0.3)
	k.lathe([[-0.45, 1.19], [0.45, 1.19]], Vector3(0, cy, 0), "z", 36)
	return k


# 평판차 + 짐. what: timber, steel, container, machine, empty, cars
static func flat_wagon(lod: int, what: String) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 7.0
	_wagon_base(k, hl)
	k.wood(Color("#6a5138"))
	if lod == 0:
		for i: int in range(46):
			k.box(Vector3(2.66, 0.06, 0.28), Vector3(0, 1.24, -6.75 + 0.30 * float(i)), 0.012)
	else:
		k.box(Vector3(2.66, 0.06, 13.8), Vector3(0, 1.24, 0), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	match what:
		"timber":
			k.iron()
			for s: float in [-1.0, 1.0]:
				for z: float in [-5.6, -2.8, 0.0, 2.8, 5.6]:
					k.box(Vector3(0.09, 1.75, 0.09), Vector3(s * 1.30, 2.12, z), 0.01)
			for part: float in [-3.4, 3.4]:
				for row: int in range(5):
					for c: int in range(6 - row % 2):
						var r: float = rng.randf_range(0.17, 0.215)
						var x: float = -1.02 + 0.41 * float(c) + (0.2 if row % 2 == 1 else 0.0)
						var y: float = 1.48 + 0.35 * float(row)
						var ln: float = rng.randf_range(6.0, 6.5)
						k.paint(Color("#5b4432").lerp(Color("#7a6048"), rng.randf()), 0.9, 0.0, 0.3)
						k.lathe([[-ln * 0.5, r], [ln * 0.5, r * 0.9]], Vector3(x, y, part + rng.randf_range(-0.1, 0.1)), "z", 11, 0.6, false)
						k.paint(Color("#caa373").lerp(Color("#d9bb8d"), rng.randf()), 0.85)
						for d: float in [-1.0, 1.0]:
							k.cyl(r * 0.93, 0.02, Vector3(x, y, part + d * ln * 0.49), "z", 11)
		"steel":
			for i: int in range(5):
				var z: float = -5.2 + 2.6 * float(i)
				k.wood()
				k.box(Vector3(2.2, 0.16, 0.18), Vector3(0, 1.35, z - 0.55), 0.01)
				k.box(Vector3(2.2, 0.16, 0.18), Vector3(0, 1.35, z + 0.55), 0.01)
				k.paint(Color("#8b939b"), 0.28, 0.95, 0.15)
				k.lathe([[-0.85, 0.36], [-0.85, 0.80], [0.85, 0.80], [0.85, 0.36]], Vector3(0, 2.14, z), "x", 34, 0.5, false)
				k.paint(Color("#2a2d30"), 0.6, 0.6)
				k.lathe([[-0.85, 0.36], [0.85, 0.36]], Vector3(0, 2.14, z), "x", 24, 0.5, false, true)
				if lod == 0:
					k.paint(Color("#c8ccd0"), 0.35, 0.9)
					for r: float in [0.45, 0.55, 0.66, 0.74]:
						for d: float in [-1.0, 1.0]:
							k.lathe([[d * 0.852, r - 0.008], [d * 0.856, r], [d * 0.852, r + 0.008]], Vector3(0, 2.14, z), "x", 28, 1.2, false)
					k.paint(Color("#3c4046"), 0.4, 0.8)
					k.lathe([[-0.06, 0.806], [0.06, 0.806]], Vector3(0, 2.14, z), "x", 34)
		"container":
			container(k, Vector3(0, 1.28, -3.35), 6.06, Color("#a63a2b"))
			container(k, Vector3(0, 1.28, 3.35), 6.06, Color("#2d5f8a"))
		"machine":
			for z: float in [-3.6, 3.2]:
				k.wood(Color("#b08a5a"))
				k.box(Vector3(2.1, 0.16, 4.6), Vector3(0, 1.36, z), 0.01)
				k.paint(Color("#3f6b52"), 0.4, 0.2, 0.3)
				k.box(Vector3(1.6, 1.1, 2.6), Vector3(0, 2.0, z), 0.08)
				k.cyl(0.62, 1.2, Vector3(0, 2.3, z - 1.4), "z", 24, 0.04)
				k.steel()
				k.cyl(0.16, 0.9, Vector3(0, 2.3, z - 2.2), "z", 14)
				k.cyl(0.55, 0.16, Vector3(0.9, 2.2, z + 0.6), "x", 22, 0.02)
		"cars":
			k.iron()
			for s: float in [-1.0, 1.0]:
				for z: float in [-6.4, -2.2, 2.2, 6.4]:
					k.box(Vector3(0.09, 1.9, 0.12), Vector3(s * 1.30, 2.15, z), 0.01)
			k.box(Vector3(2.66, 0.08, 13.4), Vector3(0, 2.98, 0), 0.01)
			for lv: Array in [[1.27, 3], [3.02, 3]]:
				for i: int in range(int(lv[1])):
					small_car(k, Vector3(0, lv[0], -4.5 + 4.5 * float(i)), [Color("#a8352b"), Color("#2c6e8f"), Color("#d8d3c4"), Color("#3d7a4e"), Color("#c98f2b"), Color("#474c55")][(i + int(float(lv[0]))) % 6])
	return k


static func container(k: MeshKit, base: Vector3, length: float, color: Color) -> void:
	k.paint(color, 0.5, 0.25, 0.5)
	k.box(Vector3(2.38, 2.5, length - 0.08), base + Vector3(0, 1.29, 0), 0.0)
	k.paint(color.darkened(0.18), 0.5, 0.3, 0.5)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.08, 2.52]:
			k.box(Vector3(0.10, 0.14, length), base + Vector3(s * 1.18, y, 0), 0.01)
		for d: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, 2.58, 0.14), base + Vector3(s * 1.16, 1.29, d * (length * 0.5 - 0.07)), 0.01)
		if k.lod == 0:
			k.paint(color, 0.5, 0.25, 0.55)
			var n: int = int(length / 0.28)
			for i: int in range(n):
				var z: float = base.z - length * 0.5 + 0.22 + (length - 0.44) * float(i) / float(n - 1)
				k.box(Vector3(0.05, 2.28, 0.13), Vector3(s * 1.20, base.y + 1.30, z), 0.018)
			k.paint(color.darkened(0.18), 0.5, 0.3, 0.5)
	if k.lod == 0:
		k.steel()
		for x: float in [-0.75, -0.3, 0.3, 0.75]:
			k.cyl(0.022, 2.35, base + Vector3(x, 1.29, length * 0.5 + 0.02), "y", 6)


# 화차에 실은 작은 승용차(약 4m)
static func small_car(k: MeshKit, p: Vector3, color: Color) -> void:
	k.paint(color, 0.2, 0.1, 0.05)
	var low: Array = MeshKit.body_profile(1.62, 0.28, 0.86, 0.16, 0.08, 4)
	var keep: Transform3D = k.xf
	k.xf = Transform3D(Basis.IDENTITY, p)
	k.extrude(low, 0, 0, 0.8, [[-2.05, 0.86, 0.80, 0.05], [-1.85, 0.97, 0.96, 0.01], [-0.7, 1.0, 1.0, 0.0], [1.4, 1.0, 1.0, 0.0], [1.9, 0.97, 0.96, 0.02], [2.05, 0.88, 0.82, 0.08]])
	k.glass()
	k.extrude(MeshKit.body_profile(1.46, 0.84, 1.42, 0.24, 0.02, 5), 0, 0, 0.8, [[-0.95, 0.90, 0.60, 0.33], [-0.35, 0.92, 0.985, 0.012], [0.9, 0.92, 0.985, 0.012], [1.55, 0.90, 0.60, 0.33]])
	k.paint(color, 0.2, 0.1, 0.05)
	k.box(Vector3(1.20, 0.05, 1.25), Vector3(0, 1.42, 0.28), 0.02)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.3, 1.25]:
			k.rubber()
			k.cyl(0.31, 0.20, Vector3(s * 0.74, 0.31, z), "x", 16, 0.03)
			k.bright_steel()
			k.cyl(0.17, 0.21, Vector3(s * 0.74, 0.31, z), "x", 12)
	k.xf = keep


static func names() -> Array:
	return ["diesel_loco", "electric_loco", "hsr_head", "hsr_car", "coach_1950", "coach_1975", "mail_van",
		"wagon_coal", "wagon_ore", "wagon_grain", "wagon_stone", "wagon_box", "wagon_reefer", "wagon_stock", "wagon_tank",
		"wagon_timber", "wagon_steel", "wagon_container", "wagon_machine", "wagon_cars"]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"diesel_loco": return diesel_loco(lod)
		"electric_loco": return electric_loco(lod)
		"hsr_head": return hsr_head(lod)
		"hsr_car": return hsr_car(lod)
		"coach_1950": return coach(lod, 0)
		"coach_1975": return coach(lod, 1)
		"mail_van": return coach(lod, 2)
		"wagon_coal": return hopper(lod, Color("#3a3d42"), Color("#141519"))
		"wagon_ore": return hopper(lod, Color("#6b3a2a"), Color("#6e3320"), 0.34)
		"wagon_grain": return hopper(lod, Color("#a89a78"), Color.WHITE, 0.0, true)
		"wagon_stone": return hopper(lod, Color("#4e5a52"), Color("#8f8b80"), 0.32)
		"wagon_box": return box_wagon(lod, Color("#7b3f2c"))
		"wagon_reefer": return box_wagon(lod, Color("#dfe3e4"), true)
		"wagon_stock": return box_wagon(lod, Color("#7d6646"))
		"wagon_tank": return tank_wagon(lod, Color("#23262a"))
		"wagon_timber": return flat_wagon(lod, "timber")
		"wagon_steel": return flat_wagon(lod, "steel")
		"wagon_container": return flat_wagon(lod, "container")
		"wagon_machine": return flat_wagon(lod, "machine")
		"wagon_cars": return flat_wagon(lod, "cars")
	return MeshKit.new(lod)
