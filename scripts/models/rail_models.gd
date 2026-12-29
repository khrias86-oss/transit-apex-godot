class_name RailModels
extends RefCounted

# 철도 차량 모형. 실물 비례(표준궤 1,435mm)로 만든다. 실제 회사나 형식의 이름과 표지는 쓰지 않는다.

const GAUGE: float = 1.435
const RAIL_X: float = 0.7535   # 레일 가운데까지의 거리
const BUFFER_Y: float = 1.06


# 바퀴 한 쌍과 차축. r은 구름면 반지름
static func wheelset(k: MeshKit, z: float, r: float, spokes: int = 0, inside: bool = true) -> void:
	k.steel()
	k.cyl(0.075, 1.36, Vector3(0, r, z), "x", 10)
	for s: float in [-1.0, 1.0]:
		var x: float = s * RAIL_X
		k.bright_steel()
		k.lathe([[x - 0.065, r - 0.005], [x + 0.065, r - 0.005]], Vector3(0, r, z), "x", 32, 0.6, false)
		k.iron()
		k.lathe([[x - s * 0.085, r + 0.028], [x - s * 0.055, r + 0.028]] if s > 0.0 else [[x - s * 0.055, r + 0.028], [x - s * 0.085, r + 0.028]], Vector3(0, r, z), "x", 32)
		if spokes == 0 or k.lod > 1:
			k.lathe([[x - 0.05, r - 0.03], [x + 0.05, r - 0.03]], Vector3(0, r, z), "x", 24)
			k.lathe([[x - 0.07, 0.13], [x + 0.09, 0.11]], Vector3(0, r, z), "x", 12)
			continue
		k.livery(1, 0.4, 0.0, 0.5, 0.55)
		k.lathe([[x - 0.05, r - 0.075], [x - 0.05, r - 0.02], [x + 0.05, r - 0.02], [x + 0.05, r - 0.075]], Vector3(0, r, z), "x", 32, 0.3, false)
		k.lathe([[x - 0.05, r - 0.075], [x + 0.05, r - 0.075]], Vector3(0, r, z), "x", 32, 0.3, false, true)
		k.cyl(r * 0.2, 0.17, Vector3(x, r, z), "x", 14, 0.02)
		for i: int in range(spokes):
			var a: float = TAU * float(i) / float(spokes)
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, r, z))
			k.box(Vector3(0.05, r - 0.22, 0.075), Vector3(0, (r - 0.04) * 0.5 + 0.06, 0), 0.0)
			k.xf = keep
		# 균형추
		var keep2: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 2.4), Vector3(x + s * 0.01, r, z))
		k.box(Vector3(0.09, r * 0.30, r * 0.85), Vector3(0, r * 0.68, 0), 0.03)
		k.xf = keep2
	if inside:
		k.iron()


# 완충기와 나사 연결기, 제동관. 앞이면 dir=-1
static func buffer_beam(k: MeshKit, z: float, dir: float, color: Color = Color("#a5231c")) -> void:
	k.paint(color, 0.4, 0.0, 0.35)
	k.box(Vector3(2.5, 0.42, 0.06), Vector3(0, BUFFER_Y, z), 0.012)
	for s: float in [-1.0, 1.0]:
		k.iron()
		k.cyl(0.13, 0.30, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.17), "z", 14)
		k.box(Vector3(0.34, 0.34, 0.03), Vector3(s * 0.87, BUFFER_Y, z + dir * 0.045), 0.01)
		k.bright_steel()
		k.cyl(0.075, 0.24, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.40), "z", 12)
		var face: Array = [[z + dir * 0.50, 0.225], [z + dir * 0.53, 0.225], [z + dir * 0.56, 0.12]]
		if dir < 0.0:
			face.reverse()
		k.lathe(face, Vector3(s * 0.87, BUFFER_Y, 0), "z", 22, 0.5)
	if k.lod > 1:
		return
	k.iron()
	k.box(Vector3(0.09, 0.14, 0.30), Vector3(0, BUFFER_Y, z + dir * 0.17), 0.02)
	k.tube([Vector3(0, BUFFER_Y, z + dir * 0.30), Vector3(0.05, BUFFER_Y - 0.16, z + dir * 0.36), Vector3(0, BUFFER_Y - 0.36, z + dir * 0.34), Vector3(-0.05, BUFFER_Y - 0.16, z + dir * 0.31)], 0.028)
	for s: float in [-0.42, 0.42]:
		k.rubber()
		k.tube([Vector3(s, BUFFER_Y - 0.1, z + dir * 0.06), Vector3(s, BUFFER_Y - 0.12, z + dir * 0.20), Vector3(s * 0.9, BUFFER_Y - 0.42, z + dir * 0.24), Vector3(s * 0.85, BUFFER_Y - 0.55, z + dir * 0.14)], 0.032)


# 2축 대차. 바퀴는 따로 돌지 않는 모형이라 함께 넣는다
static func bogie(k: MeshKit, wheelbase: float = 2.5, r: float = 0.46, heavy: bool = false) -> void:
	var h: float = wheelbase * 0.5
	for z: float in [-h, h]:
		wheelset(k, z, r)
	if k.lod > 1:
		k.iron()
		k.box(Vector3(2.0, 0.35, wheelbase + 0.6), Vector3(0, r + 0.1, 0), 0.0)
		return
	for s: float in [-1.0, 1.0]:
		var x: float = s * 1.0
		k.iron()
		k.box(Vector3(0.13, 0.20, wheelbase * 0.62), Vector3(x, r + 0.13, 0), 0.03)
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0.12, 0.16, wheelbase * 0.30), Vector3(x, r + 0.27, z * (h + 0.02)), 0.03)
			k.paint(Color("#3a3c40"), 0.5, 0.6, 0.6)
			k.box(Vector3(0.20, 0.27, 0.30), Vector3(x + s * 0.03, r, z * h), 0.04)
			k.steel()
			k.cyl(0.10, 0.06, Vector3(x + s * 0.15, r, z * h), "x", 12, 0.015)
			for dz: float in [-0.24, 0.24]:
				spring(k, Vector3(x, r + 0.16, z * h + dz), 0.075, 0.24)
			k.iron()
			k.box(Vector3(0.10, 0.28, 0.07), Vector3(s * RAIL_X, r, z * (h - r - 0.07)), 0.02)
		for dz: float in ([-0.28, 0.0, 0.28] if heavy else [-0.17, 0.17]):
			spring(k, Vector3(x + s * 0.02, r + 0.36, dz), 0.115, 0.36)
		k.steel()
		k.tube([Vector3(x + s * 0.13, r + 0.40, -0.55), Vector3(x + s * 0.13, r + 0.12, -0.85)], 0.045)
	k.iron()
	k.box(Vector3(2.1, 0.22, 0.52), Vector3(0, r + 0.44, 0), 0.04)


static func spring(k: MeshKit, base: Vector3, radius: float, height: float) -> void:
	if k.lod > 0:
		k.iron()
		k.cyl(radius, height, base + Vector3(0, height * 0.5, 0), "y", 8)
		return
	k.paint(Color("#4a4d52"), 0.4, 0.8, 0.4)
	var pts: Array = []
	for i: int in range(29):
		var a: float = TAU * 4.0 * float(i) / 28.0
		pts.append(base + Vector3(cos(a) * radius, height * float(i) / 28.0, sin(a) * radius))
	k.tube(pts, 0.016, 5)


# ===== 증기기관차 (2-6-2 텐더식, 1950년대) =====
# 길이 약 13.4m. 앞 완충기 끝이 z=-6.7
static func steam_loco(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var R: float = 0.80        # 동륜 반지름
	var drv: Array = [-1.95, 0.0, 1.95]
	var axis_y: float = 2.72   # 보일러 중심
	# 주대(프레임)
	k.iron()
	for s: float in [-0.56, 0.56]:
		k.box(Vector3(0.09, 0.62, 10.9), Vector3(s, 1.06, -0.45), 0.02)
	buffer_beam(k, -6.12, -1.0)
	k.iron()
	k.box(Vector3(2.4, 0.34, 0.06), Vector3(0, BUFFER_Y, 5.35), 0.01)
	# 동륜·종륜·선륜
	for z: float in drv:
		wheelset(k, z, R, 15)
	wheelset(k, -4.35, 0.48, 10)
	wheelset(k, 4.05, 0.55, 11)
	# 연실·보일러
	var sm: Color = Color("#1b1c1e")
	k.paint(sm, 0.55, 0.25, 0.45)
	k.lathe([[-5.62, 0.62], [-5.60, 0.80], [-5.52, 0.86], [-4.15, 0.86]], Vector3(0, axis_y, 0), "z", 40, 0.5)
	# 연실 문
	k.lathe([[-5.86, 0.02], [-5.83, 0.30], [-5.74, 0.55], [-5.62, 0.66]], Vector3(0, axis_y, 0), "z", 36, 1.2)
	k.bright_steel()
	k.lathe([[-5.655, 0.70], [-5.625, 0.70]], Vector3(0, axis_y, 0), "z", 36)
	k.cyl(0.05, 0.14, Vector3(0, axis_y, -5.92), "z", 10)
	k.tube([Vector3(0, axis_y, -5.96), Vector3(0.20, axis_y - 0.12, -5.97)], 0.018)
	k.tube([Vector3(0, axis_y, -5.985), Vector3(-0.08, axis_y + 0.22, -5.99)], 0.018)
	if lod == 0:
		k.iron()
		for a: int in range(10):
			var t: float = TAU * float(a) / 10.0
			k.box(Vector3(0.07, 0.10, 0.07), Vector3(cos(t) * 0.75, axis_y + sin(t) * 0.75, -5.62), 0.015)
	# 보일러 외피(회사 색)와 황동 띠
	k.livery(1, 0.28, 0.05, 0.22)
	k.lathe([[-4.15, 0.87], [-0.9, 0.87], [1.35, 0.955], [2.55, 0.955]], Vector3(0, axis_y, 0), "z", 44, 0.4)
	for z: float in [-4.12, -3.05, -1.95, -0.88, 0.25, 1.35]:
		k.brass()
		var r: float = 0.87 if z < -0.9 else lerpf(0.87, 0.955, clampf((z + 0.9) / 2.25, 0.0, 1.0))
		k.lathe([[z - 0.03, r + 0.012], [z + 0.03, r + 0.012]], Vector3(0, axis_y, 0), "z", 44)
	# 화실(벨페어식)
	k.livery(1, 0.28, 0.05, 0.22)
	var fb: Array = MeshKit.body_profile(1.98, 1.42, 3.72, 0.34, 0.12, 6)
	k.extrude(fb, 2.45, 4.05, 0.6)
	k.iron()
	k.box(Vector3(1.5, 0.55, 1.9), Vector3(0, 1.22, 3.2), 0.06)
	# 굴뚝
	k.paint(sm, 0.5, 0.3, 0.5)
	k.lathe([[3.46, 0.42], [3.56, 0.31], [3.70, 0.265], [4.02, 0.275], [4.10, 0.33], [4.15, 0.335], [4.19, 0.30]], Vector3(0, 0, -4.85), "y", 28, 0.9)
	k.copper()
	k.lathe([[4.08, 0.335], [4.14, 0.35], [4.19, 0.31]], Vector3(0, 0, -4.85), "y", 28, 0.9, false)
	k.paint(Color("#050505"), 1.0, 0.0, 0.0)
	k.cyl(0.24, 0.02, Vector3(0, 4.185, -4.85), "y", 20)
	# 증기돔(황동)과 모래돔
	k.brass()
	k.lathe([[3.50, 0.50], [3.62, 0.40], [3.95, 0.375], [4.08, 0.30], [4.14, 0.14], [4.155, 0.01]], Vector3(0, 0, -0.2), "y", 32, 1.0, false)
	k.livery(1, 0.3, 0.05, 0.25)
	k.lathe([[3.48, 0.44], [3.58, 0.36], [3.84, 0.34], [3.96, 0.26], [4.0, 0.01]], Vector3(0, 0, -2.55), "y", 28, 1.0, false)
	# 안전판·기적
	k.brass()
	for x: float in [-0.17, 0.17]:
		k.lathe([[3.70, 0.09], [3.86, 0.07], [3.92, 0.10], [4.02, 0.10], [4.04, 0.05]], Vector3(x, 0, 2.75), "y", 12)
	k.cyl(0.05, 0.26, Vector3(0.42, 3.92, 2.55), "y", 10, 0.01)
	# 보행판과 옆치마
	for s: float in [-1.0, 1.0]:
		k.iron()
		k.box(Vector3(0.62, 0.045, 7.5), Vector3(s * 1.03, 1.92, -1.55), 0.01)
		k.livery(2, 0.4, 0.0, 0.3)
		k.box(Vector3(0.03, 0.16, 7.5), Vector3(s * 1.335, 1.86, -1.55), 0.008)
		k.iron()
		k.box(Vector3(0.62, 0.045, 1.0), Vector3(s * 1.03, 1.55, -5.62), 0.01)
		k.box(Vector3(0.62, 0.42, 0.04), Vector3(s * 1.03, 1.73, -5.12), 0.01)
		# 흙받기(동륜 위 반달)
		for z: float in drv:
			k.livery(1, 0.32, 0.0, 0.3, 0.92)
			var arc: Array = []
			for i: int in range(13):
				var a: float = PI * float(i) / 12.0
				arc.append([z - cos(a) * 0.90, 1.05 + sin(a) * 0.90])
			for i: int in range(12):
				if arc[i][1] < 1.90 and arc[i + 1][1] < 1.90:
					continue
				var a0 := Vector3(s * 0.70, maxf(1.9, arc[i][1]), arc[i][0])
				var a1 := Vector3(s * 0.70, maxf(1.9, arc[i + 1][1]), arc[i + 1][0])
				var off := Vector3(s * 0.26, 0, 0)
				if s > 0.0: k.quad(a0, a1, a1 + off, a0 + off)
				else: k.quad(a1, a0, a0 + off, a1 + off)
		_valve_gear(k, s, R, drv)
		# 손잡이 난간과 받침
		k.bright_steel()
		k.tube([Vector3(s * 0.66, axis_y + 0.70, -5.5), Vector3(s * 0.72, axis_y + 0.66, -4.1), Vector3(s * 0.74, axis_y + 0.66, 0.0), Vector3(s * 0.84, axis_y + 0.66, 2.4)], 0.021)
		if lod == 0:
			for z: float in [-5.3, -4.0, -2.6, -1.2, 0.2, 1.6]:
				k.cyl(0.028, 0.10, Vector3(s * 0.68, axis_y + 0.645, z), "y", 8)
		# 배관: 급수관, 배기관, 모래관
		k.copper()
		k.tube([Vector3(s * 0.98, 1.98, 2.9), Vector3(s * 1.02, 2.35, 1.2), Vector3(s * 0.99, 2.55, -1.4), Vector3(s * 0.88, 2.78, -2.2)], 0.034)
		k.iron()
		k.tube([Vector3(s * 0.80, axis_y - 0.42, -4.75), Vector3(s * 1.02, 2.05, -4.72), Vector3(s * 1.03, 1.55, -4.62)], 0.13, 14)
		if lod == 0:
			k.steel()
			for z: float in drv.slice(0, 2):
				k.tube([Vector3(s * 0.30, 3.60, -2.55), Vector3(s * 0.88, 3.05, -2.6), Vector3(s * 0.93, 2.0, z - 0.85), Vector3(s * RAIL_X, 0.22, z - 0.86)], 0.016, 6)
			k.rivets(s, 1.352, 1.86, -5.2, 2.1, 0.30, 0.012)
	# 공기압축기(왼쪽)
	k.paint(Color("#2b2d30"), 0.5, 0.4, 0.5)
	k.cyl(0.17, 0.44, Vector3(-1.10, 2.62, -3.55), "y", 16, 0.02)
	k.cyl(0.20, 0.34, Vector3(-1.10, 2.16, -3.55), "y", 16, 0.02)
	if lod == 0:
		for i: int in range(6):
			k.cyl(0.225, 0.02, Vector3(-1.10, 2.04 + float(i) * 0.05, -3.55), "y", 16)
	# 전조등 셋
	for p: Vector3 in [Vector3(-0.95, 1.78, -6.02), Vector3(0.95, 1.78, -6.02), Vector3(0, 3.78, -5.45)]:
		_lamp(k, p, -1.0)
	_cab(k)
	return k


static func _lamp(k: MeshKit, p: Vector3, dir: float) -> void:
	k.iron()
	k.cyl(0.13, 0.20, p, "z", 16, 0.02)
	k.brass()
	k.lathe([[-0.015, 0.14], [0.015, 0.14]], p + Vector3(0, 0, dir * 0.10), "z", 16)
	k.glow(Color("#fff2cf"), 0.75, true)
	k.cyl(0.105, 0.02, p + Vector3(0, 0, dir * 0.12), "z", 16)


# 실린더, 연결봉, 왈샤트 밸브 장치
static func _valve_gear(k: MeshKit, s: float, R: float, drv: Array) -> void:
	var x: float = s * 1.12
	var cz: float = -4.55
	# 실린더와 밸브실
	k.livery(1, 0.35, 0.05, 0.4, 0.9)
	k.cyl(0.33, 0.95, Vector3(x, 0.92, cz), "z", 26, 0.03)
	k.cyl(0.19, 1.10, Vector3(x - s * 0.02, 1.42, cz), "z", 20, 0.03)
	k.box(Vector3(0.34, 0.50, 0.80), Vector3(x - s * 0.12, 1.18, cz), 0.04)
	k.bright_steel()
	for dz: float in [-0.49, 0.49]:
		k.cyl(0.27, 0.04, Vector3(x, 0.92, cz + dz), "z", 22)
		k.cyl(0.14, 0.05, Vector3(x - s * 0.02, 1.42, cz + dz * 1.15), "z", 14)
	if k.lod == 0:
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0
			k.box(Vector3(0.035, 0.035, 0.03), Vector3(x + cos(a) * 0.23, 0.92 + sin(a) * 0.23, cz - 0.52), 0.0)
	# 피스톤봉, 미끄럼대, 십자머리
	k.cyl(0.042, 0.95, Vector3(x, 0.92, cz + 0.95), "z", 10)
	k.steel()
	for y: float in [0.79, 1.05]:
		k.box(Vector3(0.10, 0.05, 1.05), Vector3(x, y, cz + 1.05), 0.01)
	k.box(Vector3(0.17, 0.27, 0.27), Vector3(x + s * 0.02, 0.92, cz + 1.28), 0.03)
	# 크랭크 핀은 아래 앞쪽(45도)
	var pin := Vector3(0, -0.24, -0.24)
	k.bright_steel()
	var xs: float = s * 0.93
	k.box(Vector3(0.055, 0.12, absf(float(drv[2]) - float(drv[0])) + 0.1), Vector3(xs, R + pin.y, float(drv[1]) + pin.z), 0.015)
	for z: float in drv:
		k.cyl(0.115, 0.09, Vector3(xs, R + pin.y, z + pin.z), "x", 16, 0.015)
		k.brass()
		k.cyl(0.06, 0.10, Vector3(xs + s * 0.005, R + pin.y, z + pin.z), "x", 10)
		k.bright_steel()
	# 주연결봉
	_rod(k, Vector3(s * 1.03, 0.92, cz + 1.28), Vector3(s * 1.03, R + pin.y, float(drv[1]) + pin.z), 0.13, 0.055)
	# 리턴 크랭크, 편심봉, 가감 링크, 반경봉
	var ret := Vector3(s * 1.16, R - 0.02, float(drv[1]) - 0.42)
	_rod(k, Vector3(s * 1.13, R + pin.y, float(drv[1]) + pin.z), ret, 0.10, 0.05)
	_rod(k, ret, Vector3(s * 1.16, 1.02, -1.98), 0.075, 0.04)
	k.steel()
	k.tube([Vector3(s * 1.16, 0.98, -2.02), Vector3(s * 1.16, 1.25, -1.93), Vector3(s * 1.16, 1.50, -1.93), Vector3(s * 1.16, 1.74, -2.04)], 0.05, 6)
	_rod(k, Vector3(s * 1.13, 1.46, -1.95), Vector3(s * 1.13, 1.43, cz + 0.85), 0.065, 0.035)
	_rod(k, Vector3(s * 1.15, 0.72, cz + 1.28), Vector3(s * 1.15, 1.47, cz + 0.98), 0.06, 0.035)
	k.iron()
	k.box(Vector3(0.12, 0.55, 0.10), Vector3(s * 1.04, 1.66, -1.92), 0.02)
	k.box(Vector3(0.12, 0.70, 0.10), Vector3(s * 1.04, 1.40, cz + 1.62), 0.02)


# 두 점을 잇는 납작한 봉과 양 끝 고리
static func _rod(k: MeshKit, a: Vector3, b: Vector3, height: float, width: float) -> void:
	k.bright_steel()
	var d: Vector3 = b - a
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -atan2(d.y, d.z)), (a + b) * 0.5)
	k.box(Vector3(width, height * 0.8, d.length()), Vector3.ZERO, 0.012)
	k.xf = keep
	for p: Vector3 in [a, b]:
		k.cyl(height * 0.85, width * 1.3, p, "x", 14, 0.01)


static func _cab(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.3, 0.0, 0.25)
		# 옆판: 창을 비우고 네 조각
		var x: float = s * 1.36
		k.box(Vector3(0.05, 1.05, 1.95), Vector3(x, 2.05, 4.55), 0.01)
		k.box(Vector3(0.05, 0.26, 1.95), Vector3(x, 3.50, 4.55), 0.01)
		k.box(Vector3(0.05, 0.82, 0.24), Vector3(x, 2.97, 3.70), 0.01)
		k.box(Vector3(0.05, 0.82, 0.12), Vector3(x, 2.97, 4.62), 0.01)
		k.box(Vector3(0.05, 0.82, 0.10), Vector3(x, 2.97, 5.47), 0.01)
		k.brass()
		for z: float in [4.19, 5.05]:
			k.box(Vector3(0.07, 0.05, 0.80), Vector3(x, 2.58, z), 0.01)
		k.glass()
		k.box(Vector3(0.02, 0.80, 0.74), Vector3(x - s * 0.02, 2.97, 4.19), 0.0)
		# 회사 색 줄무늬
		k.livery(2, 0.3, 0.0, 0.15)
		k.box(Vector3(0.012, 0.035, 1.75), Vector3(x + s * 0.028, 2.46, 4.55), 0.0)
		k.box(Vector3(0.012, 0.035, 1.75), Vector3(x + s * 0.028, 1.66, 4.55), 0.0)
		k.brass()
		k.box(Vector3(0.02, 0.24, 0.60), Vector3(x + s * 0.03, 2.08, 4.55), 0.01)
		# 앞창
		k.livery(1, 0.3, 0.0, 0.25)
		k.box(Vector3(0.40, 1.95, 0.05), Vector3(s * 1.16, 2.55, 3.62), 0.01)
		k.brass()
		k.cyl(0.17, 0.03, Vector3(s * 0.72, 3.45, 3.60), "z", 18)
		k.glass()
		k.cyl(0.14, 0.04, Vector3(s * 0.72, 3.45, 3.60), "z", 18)
		# 승강 계단과 손잡이
		k.iron()
		for i: int in range(3):
			k.box(Vector3(0.28, 0.03, 0.42), Vector3(s * 1.24, 0.55 + float(i) * 0.40, 5.15), 0.006)
		k.box(Vector3(0.03, 1.25, 0.05), Vector3(s * 1.37, 1.0, 4.95), 0.0)
		k.box(Vector3(0.03, 1.25, 0.05), Vector3(s * 1.37, 1.0, 5.36), 0.0)
		k.bright_steel()
		k.tube([Vector3(s * 1.43, 1.7, 5.56), Vector3(s * 1.43, 3.3, 5.56)], 0.02)
	k.livery(1, 0.3, 0.0, 0.25)
	k.box(Vector3(2.7, 0.36, 0.05), Vector3(0, 3.62, 3.62), 0.01)
	k.wood(Color("#5a4632"))
	k.box(Vector3(2.62, 0.06, 1.95), Vector3(0, 1.58, 4.55), 0.0)
	# 지붕
	k.paint(Color("#202224"), 0.7, 0.1, 0.5)
	k.extrude(MeshKit.arch_profile(2.95, 3.60, 3.64, 3.98, 14), 3.45, 5.85, 0.5)
	k.box(Vector3(0.9, 0.07, 0.7), Vector3(0, 4.0, 4.5), 0.02)
	# 화실 뒷면과 계기
	k.iron()
	k.box(Vector3(1.75, 1.9, 0.08), Vector3(0, 2.55, 4.05), 0.02)
	k.glow(Color("#ff7a2a"), 0.55)
	k.box(Vector3(0.42, 0.26, 0.03), Vector3(0, 2.02, 4.10), 0.0)
	if k.lod == 0:
		for p: Vector2 in [Vector2(-0.45, 3.15), Vector2(0.0, 3.25), Vector2(0.45, 3.15), Vector2(-0.25, 2.85)]:
			k.brass()
			k.cyl(0.10, 0.05, Vector3(p.x, p.y, 4.12), "z", 14)
			k.paint(Color("#efe9d8"), 0.4)
			k.cyl(0.08, 0.055, Vector3(p.x, p.y, 4.122), "z", 14)


# ===== 텐더 =====
static func steam_tender(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	for z: float in [-1.85, 1.85]:
		k.at(Vector3(0, 0, z))
		bogie(k, 1.9, 0.47)
	k.home()
	k.iron()
	k.box(Vector3(2.5, 0.28, 7.2), Vector3(0, 1.14, 0), 0.03)
	buffer_beam(k, 3.65, 1.0)
	k.livery(1, 0.3, 0.0, 0.3)
	k.extrude(MeshKit.body_profile(2.86, 1.28, 2.95, 0.10, 0.10, 3), -3.45, 3.5, 0.5)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.55, 4.6), Vector3(s * 1.30, 3.18, -1.05), 0.012)
		k.livery(2, 0.3, 0.0, 0.2)
		for y: float in [1.55, 2.72]:
			k.box(Vector3(0.012, 0.04, 6.3), Vector3(s * 1.437, y, 0), 0.0)
		for z: float in [-3.14, 3.14]:
			k.box(Vector3(0.012, 1.21, 0.04), Vector3(s * 1.437, 2.135, z), 0.0)
		k.livery(1, 0.3, 0.0, 0.3)
		k.rivets(s, 1.432, 1.42, -3.3, 3.35, 0.12)
		k.rivets(s, 1.432, 2.84, -3.3, 3.35, 0.12)
		k.iron()
		k.box(Vector3(0.10, 0.30, 6.9), Vector3(s * 1.22, 1.12, 0), 0.02)
		k.bright_steel()
		k.tube([Vector3(s * 1.36, 1.5, -3.52), Vector3(s * 1.36, 2.9, -3.52)], 0.02)
	k.livery(1, 0.3, 0.0, 0.3)
	k.box(Vector3(2.6, 0.55, 0.05), Vector3(0, 3.18, 1.25), 0.012)
	# 석탄 더미
	coal_heap(k, Vector3(0, 2.92, -1.1), Vector2(2.45, 4.5), 0.55)
	# 물 뚜껑, 도구함, 사다리
	k.iron()
	k.cyl(0.30, 0.18, Vector3(0, 3.02, 2.4), "y", 18, 0.03)
	k.box(Vector3(0.5, 0.28, 0.7), Vector3(-0.85, 3.08, 2.6), 0.03)
	if lod == 0:
		k.steel()
		for x: float in [0.55, 0.95]:
			k.tube([Vector3(x, 1.3, 3.58), Vector3(x, 3.05, 3.58)], 0.02)
		for i: int in range(6):
			k.tube([Vector3(0.55, 1.45 + 0.28 * i, 3.58), Vector3(0.95, 1.45 + 0.28 * i, 3.58)], 0.015)
	_lamp(k, Vector3(0, 2.6, 3.62), 1.0)
	return k


# 울퉁불퉁한 화물 더미(석탄, 광석, 모래). size는 가로·세로, 가운데가 높다
static func coal_heap(k: MeshKit, at_pos: Vector3, size: Vector2, height: float, color: Color = Color("#15161a"), chunk: float = 0.17, seed_val: int = 5) -> void:
	k.paint(color, 0.5, 0.1, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var nx: int = maxi(4, int(size.x / (0.22 if k.lod == 0 else 0.6)))
	var nz: int = maxi(4, int(size.y / (0.22 if k.lod == 0 else 0.6)))
	var g: Array = []
	for i: int in range(nz + 1):
		var row: Array = []
		for j: int in range(nx + 1):
			var u: float = float(j) / float(nx) * 2.0 - 1.0
			var w: float = float(i) / float(nz) * 2.0 - 1.0
			var edge: bool = j == 0 or i == 0 or j == nx or i == nz
			var y: float = height * (1.0 - pow(absf(u), 2.4)) * (1.0 - pow(absf(w), 4.0)) + (0.0 if edge else rng.randf_range(-0.06, 0.06))
			row.append(at_pos + Vector3(u * size.x * 0.5 + (0.0 if edge else rng.randf_range(-0.05, 0.05)), y, w * size.y * 0.5))
		g.append(row)
	for i: int in range(nz):
		for j: int in range(nx):
			k.tri(g[i][j], g[i][j + 1], g[i + 1][j + 1])
			k.tri(g[i][j], g[i + 1][j + 1], g[i + 1][j])
	if k.lod > 0:
		return
	for _c: int in range(int(size.x * size.y * 7.0)):
		var u: float = rng.randf_range(-0.85, 0.85)
		var w: float = rng.randf_range(-0.92, 0.92)
		var y: float = height * (1.0 - pow(absf(u), 2.4)) * (1.0 - pow(absf(w), 4.0))
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), at_pos + Vector3(u * size.x * 0.5, y, w * size.y * 0.5))
		k._box_plain(Vector3(rng.randf_range(0.4, 1.0), rng.randf_range(0.4, 1.0), rng.randf_range(0.4, 1.0)) * chunk * 0.5, Vector3.ZERO)
		k.xf = keep


static func names() -> Array:
	return ["steam_loco", "steam_tender"]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"steam_loco": return steam_loco(lod)
		"steam_tender": return steam_tender(lod)
	return MeshKit.new(lod)
