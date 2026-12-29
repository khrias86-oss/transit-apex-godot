class_name RollingModels
extends RefCounted

# 시대별 기관차·객차·전동차·특수 화차 모형(V9).
# 표준궤(1,435mm), RAIL_X=0.7535m, BUFFER_Y=1.06m를 RailModels와 동일하게 맞춘다.
# 앞은 -Z, 위는 +Y, 원점은 레일 위 바닥 가운데. 길이는 완충기 끝에서 끝까지.
#
# === 증기 기관차 굴뚝 및 동륜 좌표 (미터, 원점 기준) ===
# steam_loco_b (14.0m, 유선형 급행 2-6-2):
#   굴뚝(chimney): (0.0, 4.18, -4.55)
#   동륜(drivers, R=0.88m): z = -1.85, 0.10, 2.05 (축 중심 y=0.88, 좌우 x=±0.7535)
#   선륜(leading, r=0.46m): z = -4.55 (y=0.46) / 종륜(trailing, r=0.54m): z = 4.30 (y=0.54)
# steam_tank_a (10.5m, 탱크 증기 0-6-0T):
#   굴뚝(chimney): (0.0, 4.02, -3.25)
#   동륜(drivers, R=0.66m): z = -2.10, -0.35, 1.40 (축 중심 y=0.66, 좌우 x=±0.7535)

const GAUGE: float = RailModels.GAUGE
const RAIL_X: float = RailModels.RAIL_X
const BUFFER_Y: float = RailModels.BUFFER_Y
const BUFFER_EXT: float = 0.56  # RailModels.buffer_beam 끝 돌출 길이


# ===== 공통 LOD 대응 철도 하부 부품 =====

# 바퀴 한 쌍과 차축. LOD 0은 정밀(스포크 선택), LOD 1·2는 경량 원통으로 예산을 지킨다.
static func _wheelset(k: MeshKit, z: float, r: float, spokes: int = 0) -> void:
	if k.lod == 0:
		RailModels.wheelset(k, z, r, spokes)
		return
	if k.lod == 1:
		k.steel()
		k.cyl(0.07, 1.38, Vector3(0, r, z), "x", 6)
		for s: float in [-1.0, 1.0]:
			var x: float = s * RAIL_X
			k.bright_steel()
			k.cyl(r - 0.005, 0.12, Vector3(x, r, z), "x", 12)
			if spokes > 0:
				k.livery(1, 0.4, 0.0, 0.5, 0.55)
				k.cyl(r - 0.08, 0.13, Vector3(x, r, z), "x", 12)
			else:
				k.iron()
				k.cyl(r - 0.06, 0.13, Vector3(x, r, z), "x", 10)
		return
	# LOD 2: 최소 다각형 바퀴(외부 노출 동륜용)
	k.iron()
	for s: float in [-1.0, 1.0]:
		k.cyl(r - 0.01, 0.13, Vector3(s * RAIL_X, r, z), "x", 6)


# 경량화된 코일 스프링(객차/화차용 정밀 대차 예산 절감)
static func _coil(k: MeshKit, base: Vector3, radius: float, height: float, detailed: bool = false) -> void:
	if detailed and k.lod == 0:
		k.paint(Color("#4a4d52"), 0.4, 0.8, 0.4)
		var pts: Array = []
		for i: int in range(11):
			var a: float = TAU * 2.5 * float(i) / 10.0
			pts.append(base + Vector3(cos(a) * radius, height * float(i) / 10.0, sin(a) * radius))
		k.tube(pts, 0.017, 4)
		return
	k.paint(Color("#44474c"), 0.45, 0.75, 0.45)
	k.cyl(radius, height, base + Vector3(0, height * 0.5, 0), "y", 7 if k.lod == 0 else 5)
	if k.lod == 0:
		k.iron()
		for i: int in range(2):
			var y: float = base.y + height * (0.30 + 0.40 * float(i))
			k.cyl(radius + 0.014, 0.022, Vector3(base.x, y, base.z), "y", 7)


# 2축 또는 3축 대차. RailModels.bogie와 동일 궤간·높이를 유지하되 삼각형 예산을 엄격히 제어한다.
static func _bogie(k: MeshKit, wheelbase: float = 2.5, r: float = 0.46, heavy: bool = false, three_axle: bool = false) -> void:
	var h: float = wheelbase * 0.5
	var axles: Array = [-h, 0.0, h] if three_axle else [-h, h]
	if k.lod == 2:
		k.iron()
		k.box(Vector3(2.05, r * 1.15, wheelbase + r * 1.6), Vector3(0, r * 0.95, 0), 0.0)
		return
	if k.lod == 1:
		for z: float in axles:
			_wheelset(k, z, r)
		k.iron()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.16, 0.34, wheelbase + 0.55), Vector3(s * 0.98, r + 0.14, 0), 0.0)
		k.box(Vector3(2.0, 0.22, 0.48), Vector3(0, r + 0.42, 0), 0.0)
		return
	# LOD 0: 정밀 대차(바퀴+축상+프레임+스프링+제동슈+볼스터)
	for z: float in axles:
		_wheelset_compact(k, z, r)
	for s: float in [-1.0, 1.0]:
		var x: float = s * 0.99
		k.iron()
		k.box(Vector3(0.13, 0.20, wheelbase * 0.68), Vector3(x, r + 0.14, 0), 0.0)
		k.box(Vector3(0.11, 0.14, wheelbase + 0.42), Vector3(x, r + 0.28, 0), 0.0)
		for z: float in axles:
			k.paint(Color("#3a3c40"), 0.5, 0.6, 0.55)
			k.box(Vector3(0.20, 0.26, 0.28), Vector3(x + s * 0.03, r, z), 0.0)
			k.steel()
			k.cyl(0.095, 0.055, Vector3(x + s * 0.14, r, z), "x", 8)
			if not three_axle or absf(z) > 0.01:
				var sign_z: float = -1.0 if z < 0.0 else 1.0
				k.iron()
				k.box(Vector3(0.09, 0.26, 0.07), Vector3(s * RAIL_X, r, z - sign_z * (r + 0.06)), 0.0)
		for dz: float in ([-0.24, 0.0, 0.24] if heavy else [-0.15, 0.15]):
			_coil(k, Vector3(x + s * 0.02, r + 0.26, dz), 0.105, 0.34, heavy)
		k.steel()
		k.tube([Vector3(x + s * 0.12, r + 0.40, -0.50), Vector3(x + s * 0.12, r + 0.12, -0.82)], 0.04, 5)
	k.iron()
	k.box(Vector3(2.08, 0.20, 0.50), Vector3(0, r + 0.43, 0), 0.0)


# 객차·화차 대차용 경량 정밀 바퀴(RailModels.wheelset과 동일 치수, 세그먼트 최적화)
static func _wheelset_compact(k: MeshKit, z: float, r: float) -> void:
	k.steel()
	k.cyl(0.075, 1.36, Vector3(0, r, z), "x", 6)
	for s: float in [-1.0, 1.0]:
		var x: float = s * RAIL_X
		k.bright_steel()
		k.lathe([[x - 0.065, r - 0.005], [x + 0.065, r - 0.005]], Vector3(0, r, z), "x", 16, 0.6, false)
		k.iron()
		k.lathe([[x - s * 0.085, r + 0.028], [x - s * 0.055, r + 0.028]] if s > 0.0 else [[x - s * 0.055, r + 0.028], [x - s * 0.085, r + 0.028]], Vector3(0, r, z), "x", 16)
		k.lathe([[x - 0.048, r - 0.035], [x + 0.048, r - 0.035]], Vector3(0, r, z), "x", 12)
		k.lathe([[x - 0.065, 0.13], [x + 0.085, 0.11]], Vector3(0, r, z), "x", 8)


# 완충기 빔과 완충기·연결기. z에서 dir 방향으로 0.56m 돌출(RailModels.buffer_beam과 동일).
static func _buffer_beam(k: MeshKit, z: float, dir: float, color: Color = Color("#2a2c2f")) -> void:
	if k.lod == 0:
		k.paint(color, 0.42, 0.05, 0.38)
		k.box(Vector3(2.5, 0.42, 0.07), Vector3(0, BUFFER_Y, z), 0.01)
		for s: float in [-1.0, 1.0]:
			k.iron()
			k.cyl(0.13, 0.30, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.17), "z", 10)
			k.box(Vector3(0.32, 0.32, 0.03), Vector3(s * 0.87, BUFFER_Y, z + dir * 0.045), 0.0)
			k.bright_steel()
			k.cyl(0.075, 0.24, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.40), "z", 10)
			var face: Array = [[z + dir * 0.50, 0.225], [z + dir * 0.53, 0.225], [z + dir * 0.56, 0.12]]
			if dir < 0.0:
				face.reverse()
			k.lathe(face, Vector3(s * 0.87, BUFFER_Y, 0), "z", 14, 0.5)
		k.iron()
		k.box(Vector3(0.09, 0.14, 0.30), Vector3(0, BUFFER_Y, z + dir * 0.17), 0.0)
		k.tube([Vector3(0, BUFFER_Y, z + dir * 0.30), Vector3(0.05, BUFFER_Y - 0.16, z + dir * 0.36), Vector3(0, BUFFER_Y - 0.34, z + dir * 0.34), Vector3(-0.05, BUFFER_Y - 0.16, z + dir * 0.31)], 0.026, 5)
		for s: float in [-0.42, 0.42]:
			k.rubber()
			k.tube([Vector3(s, BUFFER_Y - 0.10, z + dir * 0.06), Vector3(s, BUFFER_Y - 0.14, z + dir * 0.20), Vector3(s * 0.88, BUFFER_Y - 0.46, z + dir * 0.22)], 0.03, 5)
		return
	k.paint(color, 0.45, 0.1, 0.4)
	k.box(Vector3(2.5, 0.40, 0.08), Vector3(0, BUFFER_Y, z), 0.0)
	if k.lod == 1:
		for s: float in [-1.0, 1.0]:
			k.iron()
			k.cyl(0.12, 0.34, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.20), "z", 8)
			k.bright_steel()
			k.cyl(0.21, 0.08, Vector3(s * 0.87, BUFFER_Y, z + dir * 0.52), "z", 8)
		k.iron()
		k.box(Vector3(0.12, 0.16, 0.30), Vector3(0, BUFFER_Y, z + dir * 0.18), 0.0)
		return
	# LOD 2: 완충기 끝 z + dir * 0.56 치수 유지
	k.iron()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.32, 0.32, 0.54), Vector3(s * 0.87, BUFFER_Y, z + dir * 0.29), 0.0)


# 전조등/후미등(원형 하우징 + 베젤 + 야간 발광)
static func _lamp(k: MeshKit, p: Vector3, dir: float, r: float = 0.13, col: Color = Color("#fff2cf"), strength: float = 0.85, bezel_brass: bool = true) -> void:
	if k.lod == 2:
		k.glow(col, strength, true)
		k.box(Vector3(r * 1.8, r * 1.8, 0.08), p + Vector3(0, 0, dir * 0.04), 0.0)
		return
	k.iron()
	k.cyl(r, 0.18, p, "z", 14 if k.lod == 0 else 8, 0.015)
	if k.lod == 0:
		if bezel_brass:
			k.brass()
		else:
			k.bright_steel()
		k.lathe([[-0.015, r + 0.01], [0.015, r + 0.01]], p + Vector3(0, 0, dir * 0.09), "z", 14)
	k.glow(col, strength, true)
	k.cyl(r * 0.82, 0.025, p + Vector3(0, 0, dir * 0.105), "z", 12 if k.lod == 0 else 8)


# 두 점을 잇는 연결봉(증기기관차 로드)
static func _rod(k: MeshKit, a: Vector3, b: Vector3, height: float, width: float) -> void:
	k.bright_steel()
	var d: Vector3 = b - a
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -atan2(d.y, d.z)), (a + b) * 0.5)
	k.box(Vector3(width, height * 0.78, d.length()), Vector3.ZERO, 0.01)
	k.xf = keep
	if k.lod == 0:
		for p: Vector3 in [a, b]:
			k.cyl(height * 0.80, width * 1.25, p, "x", 12, 0.01)


# 벽 안으로 들어간 창문 구획(깊이 depth = 0.16~0.20m)과 기둥을 옆면에 만든다.
# 창 아래/위 차체와 안쪽 코어(폭 w - 2*depth)를 먼저 만든 뒤 이 함수로 기둥·창틀·유리를 채운다.
static func _window_bay(k: MeshKit, side: float, half_w: float, y0: float, y1: float, z0: float, z1: float, win_centers: Array, win_w: float, frame_col: Color, depth: float = 0.16, lit: bool = true, livery_wall: bool = true, wall_col: Color = Color("#6a7076"), mullion: bool = false) -> void:
	var h: float = y1 - y0
	var yc: float = (y0 + y1) * 0.5
	var x_mid: float = side * (half_w - depth * 0.5)
	var x_glass: float = side * (half_w - depth + 0.012)
	var hw: float = win_w * 0.5
	# 창 사이와 양 끝 기둥 구간 계산
	var cur_z: float = z0
	for wz: float in win_centers:
		var a: float = wz - hw
		var b: float = wz + hw
		if a > cur_z + 0.01:
			if livery_wall:
				k.livery(1, 0.28, 0.05, 0.22)
			else:
				k.paint(wall_col, 0.35, 0.05, 0.25)
			k.box(Vector3(depth, h, a - cur_z), Vector3(x_mid, yc, (cur_z + a) * 0.5), 0.01)
		# 창틀(상·하·좌·우)과 안으로 들어간 유리
		if k.lod < 2:
			k.paint(frame_col, 0.32, 0.55, 0.15)
			k.box(Vector3(depth * 0.55, 0.055, win_w + 0.02), Vector3(side * (half_w - depth * 0.62), y0 + 0.025, wz), 0.008)
			k.box(Vector3(depth * 0.55, 0.05, win_w + 0.02), Vector3(side * (half_w - depth * 0.62), y1 - 0.025, wz), 0.008)
			k.box(Vector3(depth * 0.55, h, 0.045), Vector3(side * (half_w - depth * 0.62), yc, a + 0.022), 0.008)
			k.box(Vector3(depth * 0.55, h, 0.045), Vector3(side * (half_w - depth * 0.62), yc, b - 0.022), 0.008)
			if mullion and k.lod == 0:
				k.box(Vector3(0.04, 0.035, win_w - 0.04), Vector3(side * (half_w - depth + 0.04), y1 - h * 0.28, wz), 0.0)
		if lit:
			k.lit_glass()
		else:
			k.glass()
		k.box(Vector3(0.024, h - 0.06, win_w - 0.04), Vector3(x_glass, yc, wz), 0.0)
		cur_z = b
	if z1 > cur_z + 0.01:
		if livery_wall:
			k.livery(1, 0.28, 0.05, 0.22)
		else:
			k.paint(wall_col, 0.35, 0.05, 0.25)
		k.box(Vector3(depth, h, z1 - cur_z), Vector3(x_mid, yc, (cur_z + z1) * 0.5), 0.01)


# ===== 1. steam_loco_b : 유선형 급행 증기기관차 (14.0m) =====
# 굴뚝: (0.0, 4.18, -4.55) / 동륜(R=0.88m): z = -1.85, 0.10, 2.05
static func steam_loco_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var R: float = 0.88
	var drv: Array = [-1.85, 0.10, 2.05]
	# 앞 완충기 끝 z=-7.00 (빔 z=-6.44), 뒤 운전실 지붕 끝 z=+7.00 -> 총 14.00m
	if lod == 2:
		# LOD 2 (<= 500 tris): 유선형 덩어리 + 동륜 실루엣 + 운전실 + 완충기
		k.livery(1, 0.24, 0.08, 0.18)
		var p2: Array = MeshKit.body_profile(2.92, 1.35, 4.04, 1.28, 0.10, 4)
		k.extrude(p2, 0, 0, 0.7, [[-6.58, 0.36, 0.46, 0.72], [-6.12, 0.76, 0.80, 0.26], [-4.8, 0.98, 0.98, 0.02], [6.96, 1.0, 1.0, 0.0]])
		k.livery(2, 0.22, 0.1, 0.12)
		k.box(Vector3(2.98, 0.26, 11.4), Vector3(0, 2.26, 1.0), 0.0)
		k.iron()
		k.box(Vector3(2.4, 0.75, 12.6), Vector3(0, 0.92, 0.2), 0.0)
		for z: float in drv:
			_wheelset(k, z, R)
		_buffer_beam(k, -6.44, -1.0, Color("#242629"))
		k.glow(Color("#fff2cf"), 0.9, true)
		k.box(Vector3(0.36, 0.36, 0.14), Vector3(0, 2.72, -6.62), 0.0)
		return k

	# 주대(프레임) 및 앞 완충기
	k.iron()
	for s: float in [-0.56, 0.56]:
		k.box(Vector3(0.10, 0.66, 12.4), Vector3(s, 1.08, 0.15), 0.02)
	k.box(Vector3(2.35, 0.32, 0.08), Vector3(0, BUFFER_Y, 6.72), 0.01)
	_buffer_beam(k, -6.44, -1.0, Color("#242629"))
	# 배장기(유선형 스커트 아래 경사 카우캐처) + 하부 코 치마(코와 배장기 사이 빈틈 메움)
	k.paint(Color("#222428"), 0.48, 0.45, 0.5)
	var pilot: Array = [Vector2(-1.32, 0.26), Vector2(1.32, 0.26), Vector2(1.44, 1.12), Vector2(-1.44, 1.12)]
	k.extrude(pilot, 0, 0, 0.5, [[-6.56, 0.52, 1.0, 0.0], [-6.12, 0.88, 1.0, 0.0], [-5.20, 1.0, 1.0, 0.0]])
	# 앞코 하부 유선형 에이프런(y=1.10 ~ 2.00을 부드럽게 감싸 구멍을 없앤다)
	k.livery(1, 0.22, 0.10, 0.18, 0.90)
	var apron: Array = MeshKit.body_profile(2.90, 1.12, 2.06, 0.12, 0.08, 4)
	k.extrude(apron, 0, 0, 0.6, [[-6.46, 0.62, 0.92, 0.08], [-6.10, 0.88, 0.98, 0.02], [-5.50, 0.98, 1.0, 0.0], [-3.22, 1.0, 1.0, 0.0]])

	# 동륜(3쌍), 선륜, 종륜
	for z: float in drv:
		_wheelset(k, z, R, 16)
	_wheelset(k, -4.55, 0.46, 10)
	_wheelset(k, 4.30, 0.54, 10)

	# 유선형 보일러 외피(불릿 노즈 -> 둥근 아치형 케이싱, z = -6.62 ~ 4.45)
	k.livery(1, 0.22, 0.10, 0.16)
	var hull_prof: Array = MeshKit.body_profile(2.92, 1.88, 4.04, 1.38, 0.10, 10 if lod == 0 else 6)
	var nose_st: Array = [
		[-6.62, 0.28, 0.34, 1.32],
		[-6.54, 0.50, 0.56, 0.86],
		[-6.36, 0.72, 0.76, 0.46],
		[-6.02, 0.88, 0.89, 0.20],
		[-5.50, 0.96, 0.96, 0.07],
		[-4.75, 1.00, 1.00, 0.00],
		[4.45, 1.00, 1.00, 0.00],
	]
	k.extrude(hull_prof, 0, 0, 0.9, nose_st, true, true)
	# 보일러 패널 띠(단조로운 붉은 껍질을 깨는 얇은 크롬/금속 리브 5줄)
	if lod == 0:
		k.bright_steel()
		for bz: float in [-3.40, -1.60, 0.20, 2.00, 3.60]:
			var band_p: Array = MeshKit.body_profile(2.95, 2.48, 4.06, 1.39, 0.06, 10)
			k.extrude(band_p, bz - 0.025, bz + 0.025, 0.9)

	# 등줄기 유선형 핀(앞코에서 굴뚝·돔을 감싸고 운전실 지붕까지 이어지는 아르데코 능선)
	k.livery(1, 0.22, 0.10, 0.16, 0.94)
	var fin_prof: Array = [Vector2(-0.34, 3.84), Vector2(0.34, 3.84), Vector2(0.24, 4.16), Vector2(0.0, 4.24), Vector2(-0.24, 4.16)]
	k.extrude(fin_prof, 0, 0, 0.7, [[-5.70, 0.50, 0.70, 0.96], [-5.20, 0.85, 0.92, 0.28], [-4.85, 1.0, 1.0, 0.0], [4.45, 1.0, 1.0, 0.0]])
	# 굴뚝(유선형 등줄기 안에 매립된 배기구, 좌표 (0, 4.18, -4.55))
	k.paint(Color("#18191b"), 0.55, 0.35, 0.55)
	k.lathe([[3.96, 0.30], [4.16, 0.26], [4.20, 0.29]], Vector3(0, 0, -4.55), "y", 20 if lod == 0 else 10)
	k.paint(Color("#050506"), 1.0, 0.0, 0.0)
	k.cyl(0.22, 0.04, Vector3(0, 4.19, -4.55), "y", 16 if lod == 0 else 8)
	# 배연 정류 날개(굴뚝 양옆)
	k.bright_steel()
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.03, 0.22, 1.15), Vector3(s * 0.35, 4.10, -4.55), 0.008)
	# 안전밸브·기적(등줄기 뒤쪽)
	k.brass()
	k.cyl(0.075, 0.20, Vector3(-0.14, 4.16, 3.20), "y", 10)
	k.cyl(0.075, 0.20, Vector3(0.14, 4.16, 3.20), "y", 10)
	k.cyl(0.048, 0.24, Vector3(0.32, 4.05, 3.55), "y", 8)

	# 앞코 중앙 아르데코 전조등(유선형 하우징) + 하단 좌우 표지등 + 전면 크롬 코 장식
	k.bright_steel()
	k.lathe([[-6.70, 0.22], [-6.58, 0.28], [-6.25, 0.34]], Vector3(0, 2.74, 0), "z", 22 if lod == 0 else 10)
	k.glow(Color("#fff4d4"), 0.95, true)
	k.cyl(0.185, 0.03, Vector3(0, 2.74, -6.705), "z", 18 if lod == 0 else 8)
	# 전면 아르데코 3줄 크롬 리브(코끝에서 에이프런으로 내려오는 장식)
	k.bright_steel()
	k.box(Vector3(0.07, 1.05, 0.12), Vector3(0, 1.94, -6.48), 0.02)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.04, 0.88, 0.09), Vector3(s * 0.17, 1.92, -6.44), 0.012)
		_lamp(k, Vector3(s * 0.82, 1.66, -6.36), -1.0, 0.11, Color("#ffeec4"), 0.80, false)

	# 측면 유선형 스커트(동륜 상단을 감싸고 바퀴·로드를 드러내는 컷아웃)
	for s: float in [-1.0, 1.0]:
		var x_sk: float = s * 1.44
		# 뒤쪽 화실 하부 스커트(z = 3.15 ~ 4.45)
		k.livery(1, 0.24, 0.08, 0.20, 0.92)
		k.box(Vector3(0.06, 0.82, 1.32), Vector3(x_sk, 1.50, 3.80), 0.015)
		# 동륜 위 얇은 곡선 띠(z = -3.24 ~ 3.20)
		k.box(Vector3(0.06, 0.24, 6.46), Vector3(x_sk, 1.80, -0.02), 0.012)
		# 유선형 속도 줄무늬(직선 구간은 보일러 전체 폭 구간 z=-4.75 ~ 4.45에만 두고, 코 앞은 곡면 관으로 감싼다!)
		k.livery(2, 0.22, 0.08, 0.12)
		k.box(Vector3(0.022, 0.24, 9.20), Vector3(s * 1.466, 2.26, -0.15), 0.0)
		k.bright_steel()
		k.box(Vector3(0.026, 0.055, 9.20), Vector3(s * 1.468, 2.43, -0.15), 0.0)
		k.box(Vector3(0.026, 0.055, 9.20), Vector3(s * 1.468, 2.09, -0.15), 0.0)
		k.box(Vector3(0.026, 0.048, 9.20), Vector3(s * 1.468, 1.94, -0.15), 0.0)
		# 앞코 곡면을 정확히 따라 감싸는 보조색·크롬 날개 띠(삐져나옴 0)
		var nose_wing_pts: Array = [
			Vector3(s * 0.26, 2.26, -6.48),
			Vector3(s * 0.88, 2.26, -6.12),
			Vector3(s * 1.28, 2.26, -5.58),
			Vector3(s * 1.43, 2.26, -5.05),
			Vector3(s * 1.47, 2.26, -4.72),
		]
		k.livery(2, 0.22, 0.08, 0.12)
		k.tube(nose_wing_pts, 0.11, 6 if lod == 0 else 4)
		k.bright_steel()
		for dy: float in [-0.15, 0.15]:
			var trim_pts: Array = []
			for pt: Vector3 in nose_wing_pts:
				trim_pts.append(pt + Vector3(0, dy, 0))
			k.tube(trim_pts, 0.024, 5 if lod == 0 else 4)
		# 보일러 측면 손잡이 난간
		k.bright_steel()
		k.tube([Vector3(s * 1.26, 3.24, -4.60), Vector3(s * 1.26, 3.24, 4.10)], 0.020, 6)
		if lod == 0:
			for z: float in [-4.2, -2.5, -0.8, 0.9, 2.6, 3.9]:
				k.cyl(0.024, 0.12, Vector3(s * 1.20, 3.24, z), "x", 6)
		# 노출된 실린더 하부, 연결봉, 주연결봉, 밸브 링크
		_streamlined_rods(k, s, R, drv)

	# V자 유선형 운전실 (z = 4.35 ~ 6.90, 지붕 끝 7.00)
	_streamlined_cab(k, lod)
	return k


# 유선형 증기기관차의 노출된 실린더·로드·밸브 기어
static func _streamlined_rods(k: MeshKit, s: float, R: float, drv: Array) -> void:
	var x: float = s * 1.14
	var cz: float = -4.25
	k.iron()
	k.cyl(0.32, 0.92, Vector3(x, 0.96, cz), "z", 18 if k.lod == 0 else 10, 0.025)
	k.bright_steel()
	k.cyl(0.24, 0.04, Vector3(x, 0.96, cz - 0.47), "z", 14 if k.lod == 0 else 8)
	k.cyl(0.24, 0.04, Vector3(x, 0.96, cz + 0.47), "z", 14 if k.lod == 0 else 8)
	# 피스톤봉·십자머리
	k.cyl(0.042, 0.95, Vector3(x, 0.96, cz + 0.95), "z", 8)
	k.steel()
	k.box(Vector3(0.11, 0.05, 1.05), Vector3(x, 0.83, cz + 1.05), 0.008)
	k.box(Vector3(0.11, 0.05, 1.05), Vector3(x, 1.09, cz + 1.05), 0.008)
	k.box(Vector3(0.16, 0.24, 0.26), Vector3(x + s * 0.02, 0.96, cz + 1.25), 0.02)
	# 크랭크 핀 & 결합봉(coupling rod)
	var pin := Vector3(0, -0.25, -0.25)
	var xs: float = s * 0.94
	k.bright_steel()
	k.box(Vector3(0.055, 0.125, absf(float(drv[2]) - float(drv[0])) + 0.14), Vector3(xs, R + pin.y, float(drv[1]) + pin.z), 0.014)
	for z: float in drv:
		k.cyl(0.11, 0.085, Vector3(xs, R + pin.y, z + pin.z), "x", 12 if k.lod == 0 else 6, 0.012)
		if k.lod == 0:
			k.brass()
			k.cyl(0.055, 0.095, Vector3(xs + s * 0.006, R + pin.y, z + pin.z), "x", 8)
			k.bright_steel()
	# 주연결봉(main rod)
	_rod(k, Vector3(s * 1.04, 0.96, cz + 1.25), Vector3(s * 1.04, R + pin.y, float(drv[1]) + pin.z), 0.13, 0.055)
	if k.lod == 0:
		var ret := Vector3(s * 1.16, R - 0.04, float(drv[1]) - 0.42)
		_rod(k, Vector3(s * 1.12, R + pin.y, float(drv[1]) + pin.z), ret, 0.095, 0.045)
		_rod(k, ret, Vector3(s * 1.16, 1.04, -1.78), 0.07, 0.038)
		_rod(k, Vector3(s * 1.13, 1.44, -1.76), Vector3(s * 1.13, 1.40, cz + 0.85), 0.06, 0.032)


static func _streamlined_cab(k: MeshKit, lod: int) -> void:
	var half_w: float = 1.46
	var depth: float = 0.16
	# 운전실 하부(창문 아래) & 상부(보일러 외피와 폭·높이 일치)
	k.livery(1, 0.22, 0.08, 0.18)
	k.box(Vector3(half_w * 2.0, 1.38, 2.32), Vector3(0, 1.94, 5.58), 0.02)
	k.box(Vector3(half_w * 2.0, 0.28, 2.32), Vector3(0, 3.58, 5.58), 0.015)
	# 안쪽 벽 코어(창문 깊이 0.16m 확보, 뒤쪽은 반개방 텐더 통로로 어둡게 마감)
	k.paint(Color("#1d1a18"), 0.75, 0.0, 0.35)
	k.box(Vector3((half_w - depth) * 2.0, 0.86, 2.20), Vector3(0, 3.04, 5.52), 0.0)
	# 좌우 창 구획(깊이 0.16m) + 줄무늬 + 출입 계단 + 손잡이
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, half_w, 2.63, 3.44, 4.42, 6.74, [5.12, 6.08], 0.76, Color("#3a3e44"), depth, true, true)
		# 텐더와 높이 맞춘 속도 줄무늬(y=2.26)
		k.livery(2, 0.22, 0.08, 0.12)
		k.box(Vector3(0.022, 0.24, 2.32), Vector3(s * (half_w + 0.008), 2.26, 5.58), 0.0)
		k.bright_steel()
		k.box(Vector3(0.026, 0.055, 2.32), Vector3(s * (half_w + 0.010), 2.43, 5.58), 0.0)
		k.box(Vector3(0.026, 0.055, 2.32), Vector3(s * (half_w + 0.010), 2.09, 5.58), 0.0)
		# 뒷벽 양옆 기둥(운전실 뒤를 깔끔히 마감)
		k.livery(1, 0.22, 0.08, 0.18)
		k.box(Vector3(0.42, 2.36, 0.08), Vector3(s * 1.25, 2.48, 6.72), 0.012)
		# V자 전면 유리창(보일러 옆 좌우)
		k.at(Vector3(s * 1.06, 3.16, 4.38), Vector3(-0.22, s * 0.22, 0))
		k.bright_steel()
		k.box(Vector3(0.54, 0.56, 0.10), Vector3.ZERO, 0.02)
		k.lit_glass()
		k.box(Vector3(0.42, 0.44, 0.12), Vector3(0, 0, -0.005), 0.0)
		k.home()
		# 승강 계단과 난간
		k.iron()
		for i: int in range(3):
			k.box(Vector3(0.28, 0.032, 0.44), Vector3(s * 1.32, 0.54 + 0.36 * float(i), 6.42), 0.006)
		k.bright_steel()
		k.tube([Vector3(s * 1.50, 1.55, 6.72), Vector3(s * 1.50, 3.35, 6.72)], 0.02, 6)
	# 유선형 지붕(z = 4.32 ~ 7.00, 진한 무광 흑연색으로 보일러 곡면과 자연스럽게 연결)
	k.paint(Color("#22252a"), 0.52, 0.18, 0.35)
	k.extrude(MeshKit.arch_profile(2.98, 3.66, 3.72, 4.10, 16 if lod == 0 else 8), 4.32, 7.00, 0.9)
	# 지붕 통풍 해치
	k.paint(Color("#32363c"), 0.48, 0.25, 0.35)
	k.box(Vector3(0.95, 0.08, 0.72), Vector3(0, 4.11, 5.45), 0.02)
	# 운전실 내부 화실 주황빛과 계기판(뒤쪽에서 보임)
	k.iron()
	k.box(Vector3(1.65, 1.65, 0.10), Vector3(0, 2.38, 4.52), 0.02)
	k.glow(Color("#ff7828"), 0.55)
	k.box(Vector3(0.46, 0.26, 0.04), Vector3(0, 2.02, 4.58), 0.0)


# 경량 석탄 더미(텐더 삼각형 예산을 5,000~6,800 안에 유지하면서 입체감 확보)
static func _coal_heap_lite(k: MeshKit, at_pos: Vector3, size: Vector2, height: float, seed_val: int = 11) -> void:
	k.paint(Color("#15161a"), 0.55, 0.1, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var nx: int = 8 if k.lod == 0 else 4
	var nz: int = 12 if k.lod == 0 else 5
	var g: Array = []
	for i: int in range(nz + 1):
		var row: Array = []
		for j: int in range(nx + 1):
			var u: float = float(j) / float(nx) * 2.0 - 1.0
			var w: float = float(i) / float(nz) * 2.0 - 1.0
			var edge: bool = j == 0 or i == 0 or j == nx or i == nz
			var y: float = height * (1.0 - pow(absf(u), 2.3)) * (1.0 - pow(absf(w), 3.6)) + (0.0 if edge else rng.randf_range(-0.07, 0.07))
			row.append(at_pos + Vector3(u * size.x * 0.5, y, w * size.y * 0.5))
		g.append(row)
	for i: int in range(nz):
		for j: int in range(nx):
			k.tri(g[i][j], g[i][j + 1], g[i + 1][j + 1])
			k.tri(g[i][j], g[i + 1][j + 1], g[i + 1][j])
	if k.lod > 0:
		return
	for _c: int in range(28):
		var u: float = rng.randf_range(-0.82, 0.82)
		var w: float = rng.randf_range(-0.88, 0.88)
		var y: float = height * (1.0 - pow(absf(u), 2.3)) * (1.0 - pow(absf(w), 3.6))
		var keep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), at_pos + Vector3(u * size.x * 0.5, y, w * size.y * 0.5))
		k._box_plain(Vector3(rng.randf_range(0.06, 0.14), rng.randf_range(0.05, 0.11), rng.randf_range(0.06, 0.14)), Vector3.ZERO)
		k.xf = keep


# ===== 2. steam_tender_b : 유선형 급행 텐더 (8.0m) =====
# 앞 z=-4.00(기관차 연결), 뒤 완충기 끝 z=+4.00 (빔 z=+3.44) -> 총 8.00m
static func steam_tender_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var half_w: float = 1.46
	if lod == 2:
		k.livery(1, 0.24, 0.08, 0.18)
		k.extrude(MeshKit.body_profile(2.92, 1.24, 3.82, 0.62, 0.08, 4), -3.92, 3.44, 0.6)
		k.livery(2, 0.22, 0.08, 0.12)
		k.box(Vector3(2.96, 0.24, 7.30), Vector3(0, 2.26, -0.24), 0.0)
		_bogie(k, 2.0, 0.46)
		_buffer_beam(k, 3.44, 1.0, Color("#242629"))
		return k

	for z: float in [-1.90, 1.90]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.0, 0.46, false)
	k.home()
	# 프레임 및 뒤 완충기(끝 z=+4.00)
	k.iron()
	k.box(Vector3(2.55, 0.28, 7.35), Vector3(0, 1.14, -0.24), 0.03)
	_buffer_beam(k, 3.44, 1.0, Color("#242629"))
	# 앞 연결 판(기관차와 맞물리는 디아프램, z=-4.00)
	k.rubber()
	k.box(Vector3(1.45, 2.15, 0.16), Vector3(0, 2.48, -3.92), 0.04)

	# 유선형 탱크 몸통(높은 측면 슈라우드로 steam_loco_b와 매끈하게 연결)
	k.livery(1, 0.22, 0.08, 0.18)
	# 하부 탱크 본체(z = -3.86 ~ 3.44, 뒤쪽 모서리를 둥글게 다듬음)
	k.extrude(MeshKit.body_profile(half_w * 2.0, 1.24, 3.04, 0.14, 0.10, 4), 0, 0, 0.5, [[-3.86, 1.0, 1.0, 0.0], [3.22, 1.0, 1.0, 0.0], [3.44, 0.96, 0.98, 0.02]])
	# 유선형 상부 코밍(석탄실 좌우를 안쪽으로 감싸며 뒤로 부드럽게 낮아지는 아치형 슈라우드)
	for s: float in [-1.0, 1.0]:
		var wall_p: Array = [
			Vector2(s * 1.46, 2.98),
			Vector2(s * 1.38, 3.48),
			Vector2(s * 1.12, 3.84),
			Vector2(s * 0.98, 3.84),
			Vector2(s * 1.20, 3.44),
			Vector2(s * 1.32, 2.98),
		]
		if s < 0.0:
			wall_p.reverse()
		k.extrude(wall_p, 0, 0, 0.6, [[-3.86, 1.0, 1.0, 0.0], [1.40, 1.0, 1.0, 0.0], [1.88, 1.0, 0.80, 0.60]])
		# 하부 유선형 대차 스커트
		k.livery(1, 0.24, 0.08, 0.20, 0.92)
		k.box(Vector3(0.06, 0.40, 7.12), Vector3(s * 1.43, 1.06, -0.26), 0.012)
		# 기관차와 정확히 이어지는 속도 줄무늬(y=2.26, 2.43, 2.09)
		k.livery(2, 0.22, 0.08, 0.12)
		k.box(Vector3(0.022, 0.24, 7.10), Vector3(s * (half_w + 0.008), 2.26, -0.30), 0.0)
		k.bright_steel()
		k.box(Vector3(0.026, 0.055, 7.10), Vector3(s * (half_w + 0.010), 2.43, -0.30), 0.0)
		k.box(Vector3(0.026, 0.055, 7.10), Vector3(s * (half_w + 0.010), 2.09, -0.30), 0.0)
		k.tube([Vector3(s * 1.48, 1.45, -3.84), Vector3(s * 1.48, 3.05, -3.84)], 0.02, 6)
		k.tube([Vector3(s * 1.48, 1.45, 3.40), Vector3(s * 1.48, 2.95, 3.40)], 0.02, 6)
		if lod == 0:
			k.livery(1, 0.25, 0.08, 0.22)
			k.rivets(s, half_w + 0.004, 1.38, -3.65, 3.15, 0.32, 0.012)

	# 석탄실 뒷벽 & 경사 덱 & 경량 석탄 더미
	k.livery(1, 0.24, 0.08, 0.20)
	k.box(Vector3(2.38, 0.84, 0.08), Vector3(0, 3.40, 1.56), 0.015)
	_coal_heap_lite(k, Vector3(0, 3.02, -1.10), Vector2(2.28, 5.05), 0.62, 11)
	# 뒤쪽 물 주입구, 공구함, 사다리, 후방등, 후면 크롬 띠
	k.livery(2, 0.22, 0.08, 0.12)
	k.box(Vector3(2.74, 0.24, 0.024), Vector3(0, 2.26, 3.45), 0.0)
	k.iron()
	k.cyl(0.32, 0.18, Vector3(0, 3.12, 2.55), "y", 16 if lod == 0 else 8, 0.025)
	k.box(Vector3(0.55, 0.26, 0.65), Vector3(-0.82, 3.16, 2.65), 0.025)
	if lod == 0:
		k.steel()
		for x: float in [0.55, 0.92]:
			k.tube([Vector3(x, 1.32, 3.48), Vector3(x, 3.10, 3.48)], 0.018, 6)
		for i: int in range(6):
			k.tube([Vector3(0.55, 1.48 + 0.28 * float(i), 3.48), Vector3(0.92, 1.48 + 0.28 * float(i), 3.48)], 0.014, 5)
	_lamp(k, Vector3(0, 2.68, 3.46), 1.0, 0.12, Color("#fff2cf"), 0.72, false)
	for s: float in [-0.95, 0.95]:
		_lamp(k, Vector3(s, 1.62, 3.46), 1.0, 0.085, Color("#ff3020"), 0.45, false)
	return k


# ===== 3. steam_tank_a : 탄수차 없는 소형 탱크 증기기관차 (0-6-0T, 10.5m) =====
# 굴뚝: (0.0, 4.02, -3.25) / 동륜(R=0.66m): z = -2.10, -0.35, 1.40
static func steam_tank_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var R: float = 0.66
	var drv: Array = [-2.10, -0.35, 1.40]
	var hl: float = 4.69  # 양쪽 완충기 끝 z = ±5.25 -> 총 10.50m
	var axis_y: float = 2.42
	if lod == 2:
		k.iron()
		k.box(Vector3(2.45, 0.68, hl * 2.0), Vector3(0, 1.15, 0), 0.0)
		for z: float in drv:
			_wheelset(k, z, R)
		k.paint(Color("#1b1c1e"), 0.55, 0.25, 0.45)
		k.cyl(0.74, 4.4, Vector3(0, axis_y, -1.55), "z", 8)
		k.cyl(0.24, 0.92, Vector3(0, 3.55, -3.25), "y", 6)
		k.livery(1, 0.30, 0.05, 0.25)
		k.box(Vector3(2.68, 1.25, 3.35), Vector3(0, 2.28, -0.82), 0.0)
		k.box(Vector3(2.74, 2.15, 2.05), Vector3(0, 2.70, 1.90), 0.0)
		k.box(Vector3(2.64, 1.38, 1.45), Vector3(0, 2.34, 3.65), 0.0)
		k.paint(Color("#22252a"), 0.65, 0.15, 0.45)
		k.box(Vector3(2.86, 0.24, 2.25), Vector3(0, 3.84, 1.90), 0.0)
		_buffer_beam(k, -hl, -1.0, Color("#a5231c"))
		_buffer_beam(k, hl, 1.0, Color("#a5231c"))
		return k

	# 주대(프레임), 양쪽 완충기(빨강 버퍼빔), 보행판
	k.iron()
	for s: float in [-0.56, 0.56]:
		k.box(Vector3(0.09, 0.62, hl * 2.0 - 0.12), Vector3(s, 1.04, 0), 0.015)
	k.box(Vector3(2.68, 0.08, hl * 2.0 - 0.06), Vector3(0, 1.56, 0), 0.01)
	_buffer_beam(k, -hl, -1.0, Color("#a5231c"))
	_buffer_beam(k, hl, 1.0, Color("#a5231c"))

	# 3쌍 동륜(R=0.66m)과 측면 로드/실린더
	for z: float in drv:
		_wheelset(k, z, R, 14)
	for s: float in [-1.0, 1.0]:
		var x_cyl: float = s * 1.12
		var cz: float = -3.72
		k.iron()
		k.cyl(0.26, 0.78, Vector3(x_cyl, 0.76, cz), "z", 16 if lod == 0 else 8, 0.02)
		k.box(Vector3(0.28, 0.38, 0.68), Vector3(x_cyl - s * 0.12, 0.98, cz), 0.02)
		k.bright_steel()
		k.cyl(0.20, 0.035, Vector3(x_cyl, 0.76, cz - 0.40), "z", 12 if lod == 0 else 6)
		k.cyl(0.036, 0.72, Vector3(x_cyl, 0.76, cz + 0.72), "z", 8)
		k.steel()
		k.box(Vector3(0.14, 0.20, 0.22), Vector3(x_cyl, 0.76, cz + 0.96), 0.015)
		var pin := Vector3(0, -0.20, -0.20)
		var xs: float = s * 0.92
		k.bright_steel()
		k.box(Vector3(0.05, 0.105, absf(float(drv[2]) - float(drv[0])) + 0.12), Vector3(xs, R + pin.y, float(drv[1]) + pin.z), 0.01)
		for z: float in drv:
			k.cyl(0.095, 0.075, Vector3(xs, R + pin.y, z + pin.z), "x", 10 if lod == 0 else 6)
		_rod(k, Vector3(s * 1.03, 0.76, cz + 0.96), Vector3(s * 1.03, R + pin.y, float(drv[1]) + pin.z), 0.105, 0.048)
		# 보행판 빨강 치마 & 모래통
		k.livery(2, 0.38, 0.0, 0.28)
		k.box(Vector3(0.03, 0.14, hl * 2.0 - 0.12), Vector3(s * 1.35, 1.50, 0), 0.0)
		k.iron()
		k.box(Vector3(0.32, 0.34, 0.48), Vector3(s * 1.08, 1.32, -2.80), 0.02)

	# 연실(z = -3.88 ~ -2.65) + 연실 문 + 다트 핸들
	var sm := Color("#1a1b1e")
	k.paint(sm, 0.55, 0.25, 0.45)
	k.lathe([[-3.88, 0.56], [-3.84, 0.72], [-3.76, 0.76], [-2.62, 0.76]], Vector3(0, axis_y, 0), "z", 28 if lod == 0 else 12, 0.5)
	k.lathe([[-4.06, 0.02], [-4.02, 0.28], [-3.94, 0.50], [-3.86, 0.60]], Vector3(0, axis_y, 0), "z", 24 if lod == 0 else 10, 1.0)
	k.bright_steel()
	k.cyl(0.045, 0.12, Vector3(0, axis_y, -4.11), "z", 8)
	k.tube([Vector3(0, axis_y, -4.15), Vector3(0.18, axis_y - 0.10, -4.16)], 0.016, 5)
	k.tube([Vector3(0, axis_y, -4.165), Vector3(-0.06, axis_y + 0.18, -4.17)], 0.016, 5)
	# 보일러 본체(z = -2.62 ~ 0.95) + 황동 띠
	k.livery(1, 0.30, 0.05, 0.25)
	k.lathe([[-2.62, 0.77], [0.98, 0.77]], Vector3(0, axis_y, 0), "z", 28 if lod == 0 else 12, 0.4)
	k.brass()
	for z: float in [-2.58, -1.55, -0.45, 0.65]:
		k.lathe([[z - 0.025, 0.782], [z + 0.025, 0.782]], Vector3(0, axis_y, 0), "z", 28 if lod == 0 else 12)
	# 굴뚝((0.0, 4.02, -3.25)), 황동 증기돔, 안전밸브, 기적
	k.paint(sm, 0.50, 0.30, 0.50)
	k.lathe([[3.08, 0.34], [3.20, 0.24], [3.84, 0.22], [3.94, 0.29], [4.02, 0.26]], Vector3(0, 0, -3.25), "y", 20 if lod == 0 else 10, 0.8)
	k.copper()
	k.lathe([[3.92, 0.295], [3.98, 0.305], [4.02, 0.27]], Vector3(0, 0, -3.25), "y", 20 if lod == 0 else 10, 0.8, false)
	k.paint(Color("#050505"), 1.0, 0.0, 0.0)
	k.cyl(0.20, 0.02, Vector3(0, 4.015, -3.25), "y", 14 if lod == 0 else 8)
	k.brass()
	k.lathe([[3.12, 0.42], [3.24, 0.34], [3.56, 0.32], [3.70, 0.24], [3.77, 0.01]], Vector3(0, 0, -1.15), "y", 24 if lod == 0 else 10, 1.0, false)
	k.lathe([[3.14, 0.14], [3.38, 0.12], [3.48, 0.15], [3.56, 0.06]], Vector3(0, 0, 0.35), "y", 14 if lod == 0 else 8)
	k.cyl(0.042, 0.22, Vector3(0.28, 3.45, 0.65), "y", 8)

	# 양옆 직사각 물탱크(탱크 증기기관차의 핵심 실루엣! z = -2.52 ~ 0.92)
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.28, 0.05, 0.24)
		k.box(Vector3(0.58, 1.32, 3.42), Vector3(s * 1.04, 2.26, -0.80), 0.025)
		k.livery(2, 0.30, 0.0, 0.18)
		k.box(Vector3(0.014, 0.04, 3.12), Vector3(s * 1.338, 2.74, -0.80), 0.0)
		k.box(Vector3(0.014, 0.04, 3.12), Vector3(s * 1.338, 1.78, -0.80), 0.0)
		k.brass()
		k.box(Vector3(0.02, 0.22, 0.56), Vector3(s * 1.342, 2.26, -0.80), 0.008)
		# 물탱크 주입구 뚜껑 & 측면 손잡이
		k.iron()
		k.cyl(0.18, 0.10, Vector3(s * 1.04, 2.97, -1.95), "y", 12 if lod == 0 else 6)
		k.bright_steel()
		k.tube([Vector3(s * 1.38, 2.78, -2.55), Vector3(s * 1.38, 2.78, 0.85)], 0.018, 6)
		k.tube([Vector3(s * 0.62, axis_y + 0.60, -3.78), Vector3(s * 0.68, axis_y + 0.58, -2.55)], 0.018, 6)
		if lod == 0:
			k.livery(1, 0.30, 0.05, 0.25)
			k.rivets(s, 1.334, 1.68, -2.42, 0.82, 0.24, 0.011)
			k.rivets(s, 1.334, 2.84, -2.42, 0.82, 0.24, 0.011)

	# 밀폐형 운전실(z = 0.94 ~ 2.94) + 깊이 0.16m 창문 + 앞뒤 원형 안경창
	var half_w: float = 1.36
	var depth: float = 0.16
	k.livery(1, 0.28, 0.05, 0.24)
	k.box(Vector3(half_w * 2.0, 1.05, 2.02), Vector3(0, 2.12, 1.94), 0.015)
	k.box(Vector3(half_w * 2.0, 0.28, 2.02), Vector3(0, 3.56, 1.94), 0.015)
	k.paint(Color("#241e18"), 0.72, 0.0, 0.35)
	k.box(Vector3((half_w - depth) * 2.0, 0.84, 1.96), Vector3(0, 3.04, 1.94), 0.0)
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, half_w, 2.64, 3.42, 0.93, 2.95, [1.56, 2.38], 0.64, Color("#c49a45"), depth, true, true)
		# 앞·뒤 원형 황동 안경창(spectacle plates)
		for fz: float in [0.92, 2.96]:
			k.brass()
			k.cyl(0.20, 0.04, Vector3(s * 0.66, 3.24, fz), "z", 14 if lod == 0 else 8)
			k.lit_glass()
			k.cyl(0.155, 0.055, Vector3(s * 0.66, 3.24, fz), "z", 14 if lod == 0 else 8)
		# 운전실 출입 계단과 난간
		k.iron()
		for i: int in range(3):
			k.box(Vector3(0.24, 0.03, 0.40), Vector3(s * 1.24, 0.50 + 0.36 * float(i), 2.52), 0.0)
		k.bright_steel()
		k.tube([Vector3(s * 1.42, 1.55, 2.86), Vector3(s * 1.42, 3.20, 2.86)], 0.018, 6)
	# 운전실 아치 지붕 + 환기 해치
	k.paint(Color("#22252a"), 0.65, 0.15, 0.45)
	k.extrude(MeshKit.arch_profile(2.90, 3.66, 3.72, 4.02, 14 if lod == 0 else 8), 0.80, 3.12, 0.7)
	k.box(Vector3(0.75, 0.07, 0.58), Vector3(0, 4.03, 1.94), 0.015)

	# 뒤 석탄고(rear coal bunker, z = 2.95 ~ 4.48) + 석탄 + 뒷면 사다리
	k.livery(1, 0.28, 0.05, 0.24)
	k.box(Vector3(2.64, 1.42, 1.54), Vector3(0, 2.30, 3.72), 0.02)
	# 석탄고 상단 난간 테두리
	k.iron()
	k.box(Vector3(2.68, 0.22, 0.06), Vector3(0, 3.10, 4.46), 0.01)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 0.22, 1.54), Vector3(s * 1.31, 3.10, 3.72), 0.01)
		k.livery(2, 0.30, 0.0, 0.18)
		k.box(Vector3(0.014, 0.04, 1.36), Vector3(s * 1.33, 2.84, 3.72), 0.0)
		k.box(Vector3(0.014, 0.04, 1.36), Vector3(s * 1.33, 1.78, 3.72), 0.0)
	_coal_heap_lite(k, Vector3(0, 2.98, 3.72), Vector2(2.38, 1.32), 0.42, 19)
	if lod == 0:
		k.steel()
		for x: float in [0.58, 0.94]:
			k.tube([Vector3(x, 1.62, 4.54), Vector3(x, 3.16, 4.54)], 0.016, 5)
		for i: int in range(5):
			k.tube([Vector3(0.58, 1.78 + 0.28 * float(i), 4.54), Vector3(0.94, 1.78 + 0.28 * float(i), 4.54)], 0.013, 5)
	# 앞·뒤 전조등 및 후미등
	_lamp(k, Vector3(0, 3.24, -3.90), -1.0, 0.115, Color("#fff2cf"), 0.85, true)
	for s: float in [-0.92, 0.92]:
		_lamp(k, Vector3(s, 1.76, -4.52), -1.0, 0.105, Color("#fff2cf"), 0.78, true)
		_lamp(k, Vector3(s, 1.76, 4.52), 1.0, 0.095, Color("#ff3020"), 0.45, true)
	_lamp(k, Vector3(0, 2.66, 4.52), 1.0, 0.105, Color("#fff2cf"), 0.70, true)
	return k


# ===== 4. diesel_loco_b : 코가 둥근 급행 디젤기관차 (양방향 불독 노즈, 18.0m) =====
# 양쪽 완충기 끝 z = ±9.00 (빔 z = ±8.44) -> 총 18.00m
static func diesel_loco_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 8.44
	var w: float = 2.98
	if lod == 2:
		k.livery(1, 0.24, 0.08, 0.18)
		var p2: Array = MeshKit.body_profile(w, 1.28, 4.02, 0.68, 0.10, 4)
		k.extrude(p2, 0, 0, 0.7, [[-8.48, 0.46, 0.56, 0.54], [-8.0, 0.86, 0.88, 0.14], [-6.8, 1.0, 1.0, 0.0], [6.8, 1.0, 1.0, 0.0], [8.0, 0.86, 0.88, 0.14], [8.48, 0.46, 0.56, 0.54]])
		k.livery(2, 0.22, 0.08, 0.12)
		k.box(Vector3(w + 0.05, 0.34, 14.0), Vector3(0, 2.22, 0), 0.0)
		for z: float in [-5.1, 5.1]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 3.6, 0.52, true, true)
		k.home()
		_buffer_beam(k, -hl, -1.0, Color("#26282c"))
		_buffer_beam(k, hl, 1.0, Color("#26282c"))
		return k

	# 3축 Co-Co 대형 대차 2개
	for z: float in [-5.10, 5.10]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 3.55, 0.52, true, true)
	k.home()
	# 프레임, 연료탱크, 양쪽 완충기(끝 z = ±9.00)
	k.iron()
	k.box(Vector3(2.74, 0.34, 16.4), Vector3(0, 1.24, 0), 0.025)
	_buffer_beam(k, -hl, -1.0, Color("#26282c"))
	_buffer_beam(k, hl, 1.0, Color("#26282c"))
	# 중앙 하부 연료통 및 공기 탱크
	k.paint(Color("#25282c"), 0.52, 0.42, 0.55)
	k.box(Vector3(2.38, 0.68, 4.15), Vector3(0, 0.78, 0), 0.05)
	for s: float in [-1.0, 1.0]:
		k.cyl(0.24, 3.4, Vector3(s * 1.18, 0.76, 0), "z", 12 if lod == 0 else 6)

	# 중앙 본체(z = -5.85 ~ +5.85)
	k.livery(1, 0.24, 0.06, 0.20)
	var st_steps: int = 9 if lod == 0 else 4
	var body_p: Array = MeshKit.body_profile(w, 1.32, 4.02, 0.68, 0.08, st_steps)
	k.extrude(body_p, -5.85, 5.85, 0.55, [], false, false)

	# 양쪽 둥근 불독 노즈(코 + 운전실 이마를 두 단으로 부드럽게 형성, 앞뒤 대칭!)
	var nose_p: Array = MeshKit.body_profile(w, 1.22, 2.94, 0.58, 0.10, st_steps)
	var cab_p: Array = MeshKit.body_profile(w, 2.66, 4.02, 0.68, 0.06, st_steps)
	for d: float in [-1.0, 1.0]:
		var nst: Array = [
			[d * 8.46, 0.48, 0.58, 0.78],
			[d * 8.36, 0.72, 0.80, 0.36],
			[d * 8.10, 0.88, 0.92, 0.14],
			[d * 7.60, 0.97, 0.975, 0.04],
			[d * 6.80, 1.00, 1.00, 0.00],
			[d * 5.85, 1.00, 1.00, 0.00],
		]
		var cst: Array = [
			[d * 7.42, 0.84, 0.86, 0.36],
			[d * 7.22, 0.93, 0.95, 0.14],
			[d * 6.80, 0.99, 0.99, 0.02],
			[d * 5.85, 1.00, 1.00, 0.00],
		]
		if d > 0.0:
			nst.reverse()
			cst.reverse()
		k.livery(1, 0.24, 0.06, 0.20)
		k.extrude(nose_p, 0, 0, 0.9, nst, d < 0.0, d > 0.0)
		k.extrude(cab_p, 0, 0, 0.8, cst, d < 0.0, d > 0.0)
		# 전면 배장기 스커트
		k.paint(Color("#2a2d32"), 0.5, 0.35, 0.55)
		var sk_p: Array = [Vector2(-1.38, 0.34), Vector2(1.38, 0.34), Vector2(1.45, 1.24), Vector2(-1.45, 1.24)]
		var sk_st: Array = [[d * 8.38, 0.66, 1.0, 0.0], [d * 7.85, 0.94, 1.0, 0.0], [d * 7.10, 1.0, 1.0, 0.0]]
		if d > 0.0:
			sk_st.reverse()
		k.extrude(sk_p, 0, 0, 0.5, sk_st)
		# 전면 가로 크롬 그릴 바 + 중앙 크롬 엠블럼 링(상표 없는 도형)
		k.bright_steel()
		for gy: float in [1.74, 1.92, 2.10]:
			k.box(Vector3(1.54, 0.055, 0.08), Vector3(0, gy, d * 8.42), 0.01)
		# 파노라마 분할 앞유리(좌우 2장, 뒤로 경사짐 + 은색 창틀 + 와이퍼)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(s * 0.56, 3.28, d * 7.30), Vector3(d * 0.30, d * s * -0.18, 0))
			k.paint(Color("#c4c9ce"), 0.30, 0.82, 0.12)
			k.box(Vector3(1.00, 0.58, 0.12), Vector3.ZERO, 0.03)
			k.lit_glass()
			k.box(Vector3(0.86, 0.44, 0.15), Vector3(0, 0, d * 0.005), 0.02)
			if lod == 0:
				k.iron()
				k.tube([Vector3(s * 0.28, -0.24, d * 0.09), Vector3(s * -0.08, 0.14, d * 0.09)], 0.011, 4)
			k.home()
		# 중앙 상단 전조등 + 하단 좌우 전조/후미등 세트
		k.bright_steel()
		k.cyl(0.20, 0.14, Vector3(0, 2.52, d * 8.38), "z", 16 if lod == 0 else 8)
		k.glow(Color("#fff2cf") if d < 0.0 else Color("#ff3020"), 0.92 if d < 0.0 else 0.50, true)
		k.cyl(0.155, 0.03, Vector3(0, 2.52, d * 8.46), "z", 14 if lod == 0 else 8)
		for s: float in [-1.0, 1.0]:
			_lamp(k, Vector3(s * 0.90, 1.88, d * 8.18), d, 0.115, Color("#fff2cf") if d < 0.0 else Color("#ff3020"), 0.80 if d < 0.0 else 0.50, false)
		# 상단 이마 번호판/표지등 박스(도형)
		k.paint(Color("#1d2024"), 0.45, 0.2, 0.2)
		k.box(Vector3(0.74, 0.22, 0.10), Vector3(0, 3.74, d * 6.96), 0.02)
		k.glow(Color("#ffe9b8"), 0.55, true)
		k.box(Vector3(0.58, 0.12, 0.03), Vector3(0, 3.74, d * 7.015), 0.0)

	# 양쪽 측면: 보조색 속도 띠, 운전실 창·문·계단, 4개 원형 기관실 창, 3개 대형 흡기 루버
	for s: float in [-1.0, 1.0]:
		var xw: float = s * (w * 0.5 + 0.004)
		k.livery(2, 0.24, 0.06, 0.14)
		k.box(Vector3(0.018, 0.34, 13.5), Vector3(xw, 2.24, 0), 0.0)
		k.bright_steel()
		k.box(Vector3(0.022, 0.055, 13.5), Vector3(xw + s * 0.003, 2.45, 0), 0.0)
		k.box(Vector3(0.022, 0.055, 13.5), Vector3(xw + s * 0.003, 2.03, 0), 0.0)
		for d: float in [-1.0, 1.0]:
			# 운전실 옆창(깊은 프레임) & 승강 문 & 계단 & 난간
			k.paint(Color("#c4c9ce"), 0.30, 0.80, 0.12)
			k.box(Vector3(0.07, 0.68, 0.94), Vector3(s * (w * 0.5 - 0.01), 3.16, d * 6.18), 0.015)
			k.lit_glass()
			k.box(Vector3(0.04, 0.54, 0.80), Vector3(s * (w * 0.5 + 0.02), 3.16, d * 6.18), 0.0)
			k.livery(1, 0.28, 0.06, 0.26, 0.88)
			k.box(Vector3(0.035, 1.98, 0.70), Vector3(xw, 2.38, d * 5.15), 0.01)
			k.lit_glass()
			k.box(Vector3(0.04, 0.52, 0.38), Vector3(xw + s * 0.006, 3.04, d * 5.15), 0.0)
			if lod == 0:
				k.bright_steel()
				for dz: float in [-0.44, 0.44]:
					k.tube([Vector3(s * (w * 0.5 + 0.065), 1.32, d * 5.15 + dz), Vector3(s * (w * 0.5 + 0.065), 2.95, d * 5.15 + dz)], 0.018, 5)
				k.iron()
				for i: int in range(3):
					k.box(Vector3(0.22, 0.03, 0.56), Vector3(s * 1.38, 0.44 + 0.30 * float(i), d * 5.15), 0.0)
		# 기관실 원형 포토홀 창 4개 + 대형 흡기 그릴 3개
		for z: float in [-3.45, -1.15, 1.15, 3.45]:
			if lod == 0:
				k.bright_steel()
				k.cyl(0.32, 0.055, Vector3(xw, 3.06, z), "x", 18)
			k.glass()
			k.cyl(0.25, 0.072, Vector3(xw, 3.06, z), "x", 16 if lod == 0 else 6)
		for z: float in [-2.30, 0.0, 2.30]:
			RailCars.louver(k, Vector3(xw + s * 0.004, 3.06, z), s, 1.48, 0.72)

	# 지붕: 2중 배기 스택, 대형 원형 냉각팬 3개(날개 포함), 다이나믹 브레이크 하우징, 양쪽 경적
	k.paint(Color("#32353a"), 0.55, 0.35, 0.55)
	k.box(Vector3(1.88, 0.16, 8.6), Vector3(0, 4.06, 0), 0.04)
	for z: float in [-3.6, 3.6]:
		k.iron()
		k.box(Vector3(0.82, 0.18, 0.48), Vector3(0, 4.10, z), 0.03)
		k.paint(Color("#090a0c"), 1.0)
		k.box(Vector3(0.64, 0.20, 0.30), Vector3(0, 4.105, z), 0.0)
	for z: float in [-1.85, 0.0, 1.85]:
		k.iron()
		k.cyl(0.64, 0.16, Vector3(0, 4.14, z), "y", 22 if lod == 0 else 10, 0.02)
		k.paint(Color("#0b0c0e"), 0.9, 0.2)
		k.cyl(0.56, 0.17, Vector3(0, 4.145, z), "y", 20 if lod == 0 else 10)
		if lod == 0:
			k.steel()
			for i: int in range(6):
				k.at(Vector3(0, 4.22, z), Vector3(0, TAU * float(i) / 6.0, 0))
				k.box(Vector3(0.11, 0.014, 0.50), Vector3(0, 0, 0.27), 0.0)
			k.home()
	k.brass()
	for d: float in [-1.0, 1.0]:
		for s: float in [-0.16, 0.16]:
			k.lathe([[d * 5.90, 0.07], [d * 5.65, 0.028]], Vector3(s, 4.10, 0), "z", 10)
	return k


# ===== 5. diesel_loco_c : 중앙 운전실 입환 디젤기관차 (13.0m) =====
# 양쪽 완충기 끝 z = ±6.50 (빔 z = ±5.94) -> 총 13.00m
static func diesel_loco_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 5.94
	if lod == 2:
		k.iron()
		k.box(Vector3(2.86, 0.34, hl * 2.0), Vector3(0, 1.24, 0), 0.0)
		for z: float in [-3.40, 3.40]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.35, 0.48)
		k.home()
		k.livery(1, 0.30, 0.06, 0.25)
		k.box(Vector3(2.74, 2.52, 2.84), Vector3(0, 2.66, 0.20), 0.0)
		k.box(Vector3(1.86, 1.56, 3.80), Vector3(0, 2.16, -3.12), 0.0)
		k.box(Vector3(1.86, 1.48, 3.10), Vector3(0, 2.12, 3.18), 0.0)
		k.paint(Color("#24272c"), 0.55, 0.2, 0.45)
		k.box(Vector3(2.90, 0.18, 3.04), Vector3(0, 3.98, 0.20), 0.0)
		_buffer_beam(k, -hl, -1.0, Color("#d4a21c"))
		_buffer_beam(k, hl, 1.0, Color("#d4a21c"))
		return k

	# 2축 대차 2개
	for z: float in [-3.40, 3.40]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.35, 0.48, true)
	k.home()
	# 두꺼운 입환기 데크(보행판) + 중앙 연료탱크 + 네 모서리 입환원 발판
	k.iron()
	k.box(Vector3(2.86, 0.30, hl * 2.0 - 0.08), Vector3(0, 1.24, 0), 0.025)
	k.paint(Color("#23262a"), 0.52, 0.40, 0.55)
	k.box(Vector3(2.15, 0.62, 2.85), Vector3(0, 0.78, 0), 0.04)
	# 노랑-검정 경계 띠 버퍼빔(양끝)
	_buffer_beam(k, -hl, -1.0, Color("#d8a41e"))
	_buffer_beam(k, hl, 1.0, Color("#d8a41e"))
	for d: float in [-1.0, 1.0]:
		k.paint(Color("#1b1d20"), 0.6, 0.2, 0.4)
		for sx: float in [-0.72, 0.0, 0.72]:
			k.box(Vector3(0.24, 0.42, 0.09), Vector3(sx, BUFFER_Y, d * hl), 0.0)
		# 네 모서리 입환원 계단
		for s: float in [-1.0, 1.0]:
			k.iron()
			for i: int in range(3):
				k.box(Vector3(0.36, 0.035, 0.56), Vector3(s * 1.24, 0.42 + 0.34 * float(i), d * 5.42), 0.008)

	# 중앙 높은 운전실 (z = -1.22 ~ +1.62, 360도 시야 깊이 0.16m 창문!)
	var cab_hw: float = 1.38
	var cab_z0: float = -1.22
	var cab_z1: float = 1.62
	var cab_zc: float = 0.20
	var cab_d: float = 0.16
	k.livery(1, 0.28, 0.06, 0.22)
	k.box(Vector3(cab_hw * 2.0, 1.36, cab_z1 - cab_z0), Vector3(0, 2.06, cab_zc), 0.02)
	k.box(Vector3(cab_hw * 2.0, 0.26, cab_z1 - cab_z0), Vector3(0, 3.74, cab_zc), 0.015)
	k.paint(Color("#1e2125"), 0.70, 0.0, 0.35)
	k.box(Vector3((cab_hw - cab_d) * 2.0, 0.90, cab_z1 - cab_z0 - 0.32), Vector3(0, 3.18, cab_zc), 0.0)
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, cab_hw, 2.74, 3.60, cab_z0, cab_z1, [-0.52, 0.20, 0.92], 0.60, Color("#2b2e33"), cab_d, true, true)
		k.livery(2, 0.28, 0.06, 0.15)
		k.box(Vector3(0.02, 0.24, cab_z1 - cab_z0), Vector3(s * (cab_hw + 0.006), 2.16, cab_zc), 0.0)
	# 운전실 앞·뒤 넓은 전망창(후드 위로 탁 트인 시야)
	for fz: float in [cab_z0, cab_z1]:
		var dir: float = -1.0 if fz < 0.0 else 1.0
		k.livery(1, 0.28, 0.06, 0.22)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, 0.88, 0.16), Vector3(s * (cab_hw - 0.12), 3.18, fz - dir * 0.08), 0.01)
		k.box(Vector3(0.14, 0.88, 0.16), Vector3(0, 3.18, fz - dir * 0.08), 0.01)
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#2b2e33"), 0.4, 0.4, 0.2)
			k.box(Vector3(1.06, 0.86, 0.08), Vector3(s * 0.60, 3.18, fz - dir * 0.10), 0.01)
			k.lit_glass()
			k.box(Vector3(0.94, 0.74, 0.03), Vector3(s * 0.60, 3.18, fz - dir * 0.14), 0.0)
		# 차양(선바이저)
		k.iron()
		k.box(Vector3(2.64, 0.05, 0.34), Vector3(0, 3.74, fz + dir * 0.16), 0.01)
	# 운전실 지붕 + 주황 경광등 + 냉방기 + 경적
	k.paint(Color("#2b2f35"), 0.55, 0.25, 0.40)
	k.extrude(MeshKit.arch_profile(2.94, 3.84, 3.90, 4.10, 12 if lod == 0 else 6), cab_z0 - 0.12, cab_z1 + 0.12, 0.6)
	k.paint(Color("#6b7076"), 0.5, 0.3, 0.4)
	k.box(Vector3(1.18, 0.20, 1.05), Vector3(0, 4.15, cab_zc), 0.03)
	k.glow(Color("#ff9618"), 0.85, false)
	k.cyl(0.095, 0.18, Vector3(0, 4.28, cab_z0 + 0.30), "y", 10 if lod == 0 else 6)
	k.brass()
	k.cyl(0.055, 0.32, Vector3(0.52, 4.18, cab_z0 + 0.15), "z", 8)

	# 비대칭 좁은 앞·뒤 엔진 후드(앞 후드 길고 z=-5.02~-1.22, 뒤 후드 짧고 z=1.62~4.74)
	var hood_w: float = 1.86
	var hood_p: Array = MeshKit.body_profile(hood_w, 1.38, 2.94, 0.22, 0.04, 5 if lod == 0 else 3)
	k.livery(1, 0.28, 0.06, 0.24)
	k.extrude(hood_p, -5.02, cab_z0, 0.55)
	k.extrude(hood_p, cab_z1, 4.74, 0.55)
	# 후드 줄무늬, 측면 점검문/루버, 전면 라디에이터 그릴, 수직 배기관
	for s: float in [-1.0, 1.0]:
		var xh: float = s * (hood_w * 0.5 + 0.005)
		k.livery(2, 0.28, 0.06, 0.15)
		k.box(Vector3(0.018, 0.24, 3.74), Vector3(xh, 2.16, -3.12), 0.0)
		k.box(Vector3(0.018, 0.24, 3.06), Vector3(xh, 2.16, 3.18), 0.0)
		for z: float in [-4.15, -2.95, -1.95]:
			RailCars.louver(k, Vector3(xh + s * 0.003, 2.38, z), s, 0.86, 0.68)
		for z: float in [2.45, 3.75]:
			RailCars.louver(k, Vector3(xh + s * 0.003, 2.34, z), s, 0.92, 0.64)
	# 앞·뒤 후드 끝 라디에이터 그릴 & 전조등/후미등
	for end_z: float in [-5.03, 4.75]:
		var dir: float = -1.0 if end_z < 0.0 else 1.0
		k.paint(Color("#1d2024"), 0.55, 0.4, 0.4)
		k.box(Vector3(1.24, 0.94, 0.06), Vector3(0, 2.24, end_z), 0.015)
		if lod == 0:
			k.steel()
			for i: int in range(6):
				k.box(Vector3(1.12, 0.032, 0.08), Vector3(0, 1.88 + 0.145 * float(i), end_z + dir * 0.01), 0.0)
		_lamp(k, Vector3(0, 2.74, end_z + dir * 0.04), dir, 0.12, Color("#fff2cf"), 0.88, false)
		for s: float in [-0.72, 0.72]:
			_lamp(k, Vector3(s, 1.62, end_z + dir * 0.04), dir, 0.095, Color("#fff2cf") if dir < 0.0 else Color("#ff3020"), 0.75 if dir < 0.0 else 0.48, false)
	# 수직 배기관 & 후드 상단 방열팬
	k.iron()
	k.cyl(0.14, 0.62, Vector3(0, 3.22, -2.05), "y", 12 if lod == 0 else 6)
	k.cyl(0.56, 0.14, Vector3(0, 3.00, -4.15), "y", 16 if lod == 0 else 8)
	k.paint(Color("#0c0d0e"), 0.9)
	k.cyl(0.48, 0.15, Vector3(0, 3.005, -4.15), "y", 14 if lod == 0 else 8)

	# 양쪽 보행판 안전 난간(입환 디젤의 핵심 디테일!)
	k.paint(Color("#e2b426"), 0.35, 0.3, 0.2)
	if lod == 0:
		for s: float in [-1.0, 1.0]:
			var rx: float = s * 1.38
			# 앞 보행판 난간(z = -5.75 ~ -1.25)
			k.tube([Vector3(rx, 2.38, -5.75), Vector3(rx, 2.38, -1.25)], 0.022, 5)
			k.tube([Vector3(rx, 1.92, -5.75), Vector3(rx, 1.92, -1.25)], 0.018, 5)
			# 뒤 보행판 난간(z = 1.65 ~ 5.75)
			k.tube([Vector3(rx, 2.38, 1.65), Vector3(rx, 2.38, 5.75)], 0.022, 5)
			k.tube([Vector3(rx, 1.92, 1.65), Vector3(rx, 1.92, 5.75)], 0.018, 5)
			for pz: float in [-5.75, -4.60, -3.45, -2.35, -1.30, 1.70, 2.70, 3.70, 4.72, 5.75]:
				k.tube([Vector3(rx, 1.38, pz), Vector3(rx, 2.40, pz)], 0.020, 5)
		# 양끝 횡단 안전 난간
		for dz: float in [-5.75, 5.75]:
			k.tube([Vector3(-1.38, 2.38, dz), Vector3(-0.34, 2.38, dz)], 0.022, 5)
			k.tube([Vector3(0.34, 2.38, dz), Vector3(1.38, 2.38, dz)], 0.022, 5)
			k.tube([Vector3(-0.34, 1.38, dz), Vector3(-0.34, 2.40, dz)], 0.020, 5)
			k.tube([Vector3(0.34, 1.38, dz), Vector3(0.34, 2.40, dz)], 0.020, 5)
	else:
		# LOD 1: 단순 사각 난간 바로 실루엣 유지
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.04, 0.05, 4.45), Vector3(s * 1.38, 2.38, -3.50), 0.0)
			k.box(Vector3(0.04, 0.05, 4.05), Vector3(s * 1.38, 2.38, 3.70), 0.0)
			for pz: float in [-5.72, -3.50, 3.70, 5.72]:
				k.box(Vector3(0.04, 1.02, 0.04), Vector3(s * 1.38, 1.88, pz), 0.0)
	return k


# ===== 연기/동륜 앵커 =====
static func anchors(id: String) -> Dictionary:
	match id:
		"steam_loco_b":
			return {
				"smoke": [Vector3(0.0, 4.18, -4.55)],
				"spin": [
					{"pos": Vector3(0.0, 0.88, -1.85), "axis": Vector3(1, 0, 0), "radius": 0.88},
					{"pos": Vector3(0.0, 0.88, 0.10), "axis": Vector3(1, 0, 0), "radius": 0.88},
					{"pos": Vector3(0.0, 0.88, 2.05), "axis": Vector3(1, 0, 0), "radius": 0.88},
				],
			}
		"steam_tank_a":
			return {
				"smoke": [Vector3(0.0, 4.02, -3.25)],
				"spin": [
					{"pos": Vector3(0.0, 0.66, -2.10), "axis": Vector3(1, 0, 0), "radius": 0.66},
					{"pos": Vector3(0.0, 0.66, -0.35), "axis": Vector3(1, 0, 0), "radius": 0.66},
					{"pos": Vector3(0.0, 0.66, 1.40), "axis": Vector3(1, 0, 0), "radius": 0.66},
				],
			}
	return {}


static func names() -> Array:
	return ["steam_loco_b", "steam_tender_b", "steam_tank_a", "diesel_loco_b", "diesel_loco_c"]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"steam_loco_b": return steam_loco_b(lod)
		"steam_tender_b": return steam_tender_b(lod)
		"steam_tank_a": return steam_tank_a(lod)
		"diesel_loco_b": return diesel_loco_b(lod)
		"diesel_loco_c": return diesel_loco_c(lod)
	return MeshKit.new(lod)
