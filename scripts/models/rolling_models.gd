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
		k.cyl(0.07, 1.38, Vector3(0, r, z), "x", 5)
		for s: float in [-1.0, 1.0]:
			var x: float = s * RAIL_X
			k.bright_steel()
			k.cyl(r - 0.005, 0.12, Vector3(x, r, z), "x", 8)
			if spokes > 0:
				k.livery(1, 0.4, 0.0, 0.5, 0.55)
				k.cyl(r - 0.08, 0.13, Vector3(x, r, z), "x", 8)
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
		k.box(Vector3(2.04, 0.34, wheelbase + 0.55), Vector3(0, r + 0.16, 0), 0.0)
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
	# 창 사이와 양 끝 기둥 구간 계산 (얇은 기둥/창틀은 bevel=0으로 삼각형 예산 절감)
	var cur_z: float = z0
	for wz: float in win_centers:
		var a: float = wz - hw
		var b: float = wz + hw
		if a > cur_z + 0.01:
			if livery_wall:
				k.livery(1, 0.28, 0.05, 0.22)
			else:
				k.paint(wall_col, 0.35, 0.05, 0.25)
			k.box(Vector3(depth, h, a - cur_z), Vector3(x_mid, yc, (cur_z + a) * 0.5), 0.0)
		# 창틀(상·하·좌·우)과 안으로 들어간 유리
		if k.lod == 0:
			k.paint(frame_col, 0.32, 0.55, 0.15)
			k.box(Vector3(depth * 0.55, 0.055, win_w + 0.02), Vector3(side * (half_w - depth * 0.62), y0 + 0.025, wz), 0.0)
			k.box(Vector3(depth * 0.55, 0.05, win_w + 0.02), Vector3(side * (half_w - depth * 0.62), y1 - 0.025, wz), 0.0)
			k.box(Vector3(depth * 0.55, h, 0.045), Vector3(side * (half_w - depth * 0.62), yc, a + 0.022), 0.0)
			k.box(Vector3(depth * 0.55, h, 0.045), Vector3(side * (half_w - depth * 0.62), yc, b - 0.022), 0.0)
			if mullion:
				k.box(Vector3(0.04, 0.035, win_w - 0.04), Vector3(side * (half_w - depth + 0.04), y1 - h * 0.28, wz), 0.0)
		elif k.lod == 1:
			# LOD 1: 창틀 생략하고 안쪽 유리만 유지해 삼각형 25% 이하 확보
			pass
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
		k.box(Vector3(depth, h, z1 - cur_z), Vector3(x_mid, yc, (cur_z + z1) * 0.5), 0.0)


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


# 집전장치(팬터그래프). diamond=true면 1975년 마름모형, false면 현대식 싱글암.
static func _pantograph(k: MeshKit, z: float, y: float, dir: float = 1.0, diamond: bool = false) -> void:
	if k.lod == 2:
		k.steel()
		k.box(Vector3(1.45, 0.14, 0.30), Vector3(0, y + 1.38, z), 0.0)
		k.box(Vector3(0.20, 1.32, 0.65), Vector3(0, y + 0.68, z), 0.0)
		return
	if k.lod == 1:
		k.paint(Color("#7a2f22"), 0.45)
		k.box(Vector3(1.15, 0.20, 1.05), Vector3(0, y + 0.10, z), 0.0)
		k.steel()
		if diamond:
			k.box(Vector3(0.95, 1.25, 0.10), Vector3(0, y + 0.85, z), 0.0)
		else:
			k.tube([Vector3(0, y + 0.24, z + dir * 0.42), Vector3(0, y + 0.92, z - dir * 0.60), Vector3(0, y + 1.48, z + dir * 0.22)], 0.036, 4)
		k.paint(Color("#2b2b2d"), 0.6, 0.5)
		k.box(Vector3(1.65, 0.06, 0.26), Vector3(0, y + 1.50, z + (0.0 if diamond else dir * 0.22)), 0.0)
		return
	# LOD 0: 애자 + 베이스 + 팔 + 집전판
	k.paint(Color("#7a2f22"), 0.38)
	for s: float in [-0.48, 0.48]:
		for dz: float in [-0.46, 0.46]:
			k.lathe([[0.0, 0.048], [0.05, 0.085], [0.09, 0.048], [0.14, 0.085], [0.18, 0.048], [0.22, 0.075]], Vector3(s, y, z + dz), "y", 10)
	k.steel()
	for s: float in [-0.48, 0.48]:
		k.box(Vector3(0.055, 0.05, 1.08), Vector3(s, y + 0.24, z), 0.008)
	if diamond:
		# 마름모형 더블암 집전장치(1975년 스타일)
		for s: float in [-0.42, 0.42]:
			k.tube([Vector3(s, y + 0.27, z - 0.38), Vector3(s * 0.92, y + 0.88, z - 0.86), Vector3(s * 0.62, y + 1.50, z - 0.10)], 0.024, 5)
			k.tube([Vector3(s, y + 0.27, z + 0.38), Vector3(s * 0.92, y + 0.88, z + 0.86), Vector3(s * 0.62, y + 1.50, z + 0.10)], 0.024, 5)
		k.tube([Vector3(-0.42, y + 0.88, z - 0.86), Vector3(0.42, y + 0.88, z - 0.86)], 0.020, 5)
		k.tube([Vector3(-0.42, y + 0.88, z + 0.86), Vector3(0.42, y + 0.88, z + 0.86)], 0.020, 5)
		k.paint(Color("#2b2b2d"), 0.55, 0.5)
		for dz: float in [-0.14, 0.14]:
			k.tube([Vector3(-0.88, y + 1.42, z + dz), Vector3(-0.62, y + 1.56, z + dz), Vector3(0.62, y + 1.56, z + dz), Vector3(0.88, y + 1.42, z + dz)], 0.024, 5)
	else:
		# 현대식 싱글암 집전장치
		k.tube([Vector3(0, y + 0.28, z + dir * 0.42), Vector3(0, y + 0.96, z - dir * 0.62)], 0.042, 6)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 0.10, y + 0.96, z - dir * 0.62), Vector3(s * 0.40, y + 1.54, z + dir * 0.26)], 0.025, 5)
		k.tube([Vector3(0, y + 0.28, z + dir * 0.24), Vector3(0, y + 0.90, z - dir * 0.68)], 0.020, 5)
		k.paint(Color("#2b2b2d"), 0.55, 0.5)
		for dz: float in [-0.13, 0.13]:
			k.tube([Vector3(-0.86, y + 1.44, z + dir * 0.26 + dz), Vector3(-0.60, y + 1.58, z + dir * 0.26 + dz), Vector3(0.60, y + 1.58, z + dir * 0.26 + dz), Vector3(0.86, y + 1.44, z + dir * 0.26 + dz)], 0.022, 5)


# ===== 6. electric_loco_b : 각진 1975년 전기기관차 (17.6m) =====
# 양쪽 완충기 끝 z = ±8.80 (빔 z = ±8.24) -> 총 17.60m
static func electric_loco_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 8.24
	var w: float = 2.98
	if lod == 2:
		k.livery(1, 0.28, 0.08, 0.22)
		k.extrude(MeshKit.body_profile(w, 1.34, 3.88, 0.14, 0.06, 3), -8.12, 8.12, 0.4)
		k.livery(2, 0.28, 0.08, 0.16)
		k.box(Vector3(w + 0.04, 0.42, 16.2), Vector3(0, 2.02, 0), 0.0)
		k.paint(Color("#585d64"), 0.55, 0.35, 0.45)
		k.box(Vector3(2.15, 0.28, 7.6), Vector3(0, 4.02, 0), 0.0)
		for z: float in [-4.75, 4.75]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 3.0, 0.60)
		k.home()
		_pantograph(k, -5.1, 3.88, 1.0, true)
		_pantograph(k, 5.1, 3.88, -1.0, true)
		_buffer_beam(k, -hl, -1.0, Color("#2f3237"))
		_buffer_beam(k, hl, 1.0, Color("#2f3237"))
		return k

	# Bo-Bo 대형 대차 2개
	for z: float in [-4.75, 4.75]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 3.0, 0.60, true)
	k.home()
	# 주대 프레임, 하부 변압기, 양쪽 완충기(끝 z = ±8.80)
	k.iron()
	k.box(Vector3(2.74, 0.34, 16.2), Vector3(0, 1.28, 0), 0.02)
	k.paint(Color("#34383e"), 0.55, 0.42, 0.55)
	k.box(Vector3(2.38, 0.68, 4.45), Vector3(0, 0.80, 0), 0.04)
	_buffer_beam(k, -hl, -1.0, Color("#2f3237"))
	_buffer_beam(k, hl, 1.0, Color("#2f3237"))

	# 각진 1975년 사다리꼴 단면 차체(z = -8.12 ~ +8.12, 앞뒤 약간 뒤로 누운 주름 이마)
	k.livery(1, 0.26, 0.08, 0.22)
	var prof: Array = [
		Vector2(-w * 0.5, 1.38),
		Vector2(w * 0.5, 1.38),
		Vector2(w * 0.5, 3.44),
		Vector2(w * 0.42, 3.88),
		Vector2(-w * 0.42, 3.88),
		Vector2(-w * 0.5, 3.44),
	]
	k.extrude(prof, 0, 0, 0.35, [
		[-8.16, 0.96, 0.96, 0.06],
		[-7.92, 1.0, 1.0, 0.0],
		[7.92, 1.0, 1.0, 0.0],
		[8.16, 0.96, 0.96, 0.06],
	])

	# 양쪽 각진 운전실 앞면: 돌출 차양(바이저), 깊이 들어간 2분할 앞유리, 사각 하우징 전조/후미등
	for d: float in [-1.0, 1.0]:
		# 전면 배장기 스커트
		k.paint(Color("#26292e"), 0.55, 0.4, 0.55)
		k.box(Vector3(2.58, 0.64, 0.14), Vector3(0, 0.64, d * 8.10), 0.015)
		# 보조색 전면 띠
		k.livery(2, 0.26, 0.06, 0.15)
		k.box(Vector3(2.82, 0.44, 0.05), Vector3(0, 2.02, d * 8.15), 0.01)
		# 각진 돌출 차양(눈썹 바이저)
		k.livery(1, 0.28, 0.08, 0.22, 0.88)
		k.box(Vector3(2.74, 0.12, 0.34), Vector3(0, 3.52, d * 8.14), 0.015)
		# 움푹 들어간 앞유리 2장 + 검정 고무 프레임 + 와이퍼
		k.paint(Color("#1b1d20"), 0.55, 0.2, 0.3)
		k.box(Vector3(2.54, 0.84, 0.12), Vector3(0, 2.98, d * 8.10), 0.015)
		k.livery(1, 0.26, 0.08, 0.22)
		k.box(Vector3(0.16, 0.86, 0.16), Vector3(0, 2.98, d * 8.12), 0.01)
		for s: float in [-1.0, 1.0]:
			k.lit_glass()
			k.box(Vector3(1.04, 0.68, 0.04), Vector3(s * 0.62, 2.98, d * 8.15), 0.0)
			if lod == 0:
				k.iron()
				k.tube([Vector3(s * 0.40, 2.66, d * 8.20), Vector3(s * 0.08, 3.20, d * 8.20)], 0.012, 4)
			# 사각 베젤 속 쌍등(흰 전조등 + 빨강 미등)
			k.paint(Color("#1b1d20"), 0.45, 0.4, 0.2)
			k.box(Vector3(0.56, 0.26, 0.10), Vector3(s * 0.94, 2.02, d * 8.16), 0.015)
			k.glow(Color("#fff2cf") if d < 0.0 else Color("#ff3020"), 0.85 if d < 0.0 else 0.48, true)
			k.cyl(0.088, 0.03, Vector3(s * 1.06, 2.02, d * 8.22), "z", 12 if lod == 0 else 6)
			k.glow(Color("#ff3020") if d < 0.0 else Color("#fff2cf"), 0.42, true)
			k.cyl(0.068, 0.03, Vector3(s * 0.82, 2.02, d * 8.22), "z", 10 if lod == 0 else 6)
			# 전면 수직 손잡이
			if lod == 0:
				k.bright_steel()
				k.tube([Vector3(s * 1.32, 1.48, d * 8.22), Vector3(s * 1.32, 2.55, d * 8.22)], 0.018, 5)
		# 상단 중앙 전조등
		k.paint(Color("#1b1d20"), 0.45, 0.3, 0.2)
		k.box(Vector3(0.42, 0.20, 0.10), Vector3(0, 3.66, d * 7.98), 0.015)
		k.glow(Color("#fff4d8") if d < 0.0 else Color("#ff3020"), 0.82 if d < 0.0 else 0.45, true)
		k.box(Vector3(0.30, 0.12, 0.03), Vector3(0, 3.66, d * 8.03), 0.0)

	# 양쪽 측면: 1975년 특유의 가로 스테인리스 골판 주름 + 상단 대형 환기 루버 + 운전실 창·문
	for s: float in [-1.0, 1.0]:
		var xw: float = s * (w * 0.5 + 0.004)
		k.livery(2, 0.26, 0.06, 0.15)
		k.box(Vector3(0.018, 0.44, 15.8), Vector3(xw, 2.02, 0), 0.0)
		# 하부 골판(corrugated stainless ribs, 1975 전기기관차의 시그니처!)
		if lod == 0:
			k.steel()
			for ry: float in [1.50, 1.62, 1.74, 2.34, 2.46]:
				k.box(Vector3(0.024, 0.035, 10.6), Vector3(xw + s * 0.008, ry, 0), 0.0)
		# 양쪽 운전실 옆창·문·계단
		for d: float in [-1.0, 1.0]:
			k.paint(Color("#22252a"), 0.4, 0.5, 0.2)
			k.box(Vector3(0.07, 0.72, 0.86), Vector3(s * (w * 0.5 - 0.01), 2.98, d * 7.12), 0.01)
			k.lit_glass()
			k.box(Vector3(0.04, 0.58, 0.72), Vector3(s * (w * 0.5 + 0.018), 2.98, d * 7.12), 0.0)
			k.livery(1, 0.28, 0.08, 0.25, 0.88)
			k.box(Vector3(0.03, 1.98, 0.70), Vector3(xw, 2.44, d * 6.08), 0.01)
			k.lit_glass()
			k.box(Vector3(0.038, 0.56, 0.40), Vector3(xw + s * 0.006, 3.00, d * 6.08), 0.0)
			if lod == 0:
				k.bright_steel()
				for dz: float in [-0.44, 0.44]:
					k.tube([Vector3(s * (w * 0.5 + 0.06), 1.38, d * 6.08 + dz), Vector3(s * (w * 0.5 + 0.06), 2.92, d * 6.08 + dz)], 0.017, 5)
				k.iron()
				for i: int in range(3):
					k.box(Vector3(0.20, 0.03, 0.54), Vector3(s * 1.40, 0.48 + 0.30 * float(i), d * 6.08), 0.0)
		# 기관실 4개 대형 각진 루버 + 사이 3개 작은 창
		for z: float in [-3.90, -1.30, 1.30, 3.90]:
			RailCars.louver(k, Vector3(xw + s * 0.004, 2.98, z), s, 1.56, 0.76)
		for z: float in [-2.60, 0.0, 2.60]:
			k.paint(Color("#22252a"), 0.4, 0.4, 0.2)
			k.box(Vector3(0.05, 0.64, 0.64), Vector3(xw, 2.98, z), 0.01)
			k.glass()
			k.box(Vector3(0.06, 0.52, 0.52), Vector3(xw + s * 0.004, 2.98, z), 0.0)

	# 지붕: 대형 발전제동 저항기 박스 + 2개 마름모형 집전장치 + 고압 모선 + 지붕 보행판
	k.paint(Color("#545960"), 0.55, 0.35, 0.45)
	k.box(Vector3(1.96, 0.30, 6.8), Vector3(0, 4.02, 0), 0.03)
	k.iron()
	for z: float in [-2.4, -0.8, 0.8, 2.4]:
		k.box(Vector3(1.56, 0.06, 1.25), Vector3(0, 4.19, z), 0.01)
	_pantograph(k, -5.20, 3.88, 1.0, true)
	_pantograph(k, 5.20, 3.88, -1.0, true)
	if lod == 0:
		k.copper()
		k.tube([Vector3(0.84, 4.18, -4.50), Vector3(0.84, 4.18, 4.50)], 0.022, 5)
		k.paint(Color("#7a2f22"), 0.4)
		for z: float in [-3.6, -1.2, 1.2, 3.6]:
			k.cyl(0.048, 0.26, Vector3(0.84, 4.02, z), "y", 6)
		k.steel()
		k.box(Vector3(0.38, 0.03, 14.2), Vector3(-0.98, 3.92, 0), 0.0)
	return k


# ===== 7. electric_loco_c : 2020년 비스듬한 앞면 전기기관차 (18.5m) =====
# 양쪽 완충기 끝 z = ±9.25 (빔 z = ±8.69) -> 총 18.50m
static func electric_loco_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 8.69
	var w: float = 3.00
	if lod == 2:
		k.livery(1, 0.18, 0.08, 0.12)
		var p2: Array = MeshKit.body_profile(w, 1.18, 3.96, 0.42, 0.10, 4)
		k.extrude(p2, 0, 0, 0.6, [[-8.66, 0.90, 0.42, 0.68], [-7.85, 0.98, 0.84, 0.20], [-7.10, 1.0, 1.0, 0.0], [7.10, 1.0, 1.0, 0.0], [7.85, 0.98, 0.84, 0.20], [8.66, 0.90, 0.42, 0.68]])
		k.livery(2, 0.18, 0.08, 0.08)
		k.box(Vector3(w + 0.04, 0.28, 14.0), Vector3(0, 1.85, 0), 0.0)
		for z: float in [-5.0, 5.0]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.9, 0.58)
		k.home()
		_pantograph(k, -4.9, 3.92, 1.0, false)
		_pantograph(k, 4.9, 3.92, -1.0, false)
		_buffer_beam(k, -hl, -1.0, Color("#24272c"))
		_buffer_beam(k, hl, 1.0, Color("#24272c"))
		return k

	# 현대식 Bo-Bo 대차 2개
	for z: float in [-5.00, 5.00]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.9, 0.58, true)
	k.home()
	# 프레임 + 현대식 하부 스커트(대차 사이를 매끈하게 가림) + 양쪽 완충기(끝 z = ±9.25)
	k.iron()
	k.box(Vector3(2.76, 0.30, 16.9), Vector3(0, 1.24, 0), 0.02)
	k.paint(Color("#2a2e34"), 0.38, 0.25, 0.25)
	k.box(Vector3(2.88, 0.62, 5.10), Vector3(0, 0.86, 0), 0.05)
	_buffer_beam(k, -hl, -1.0, Color("#24272c"))
	_buffer_beam(k, hl, 1.0, Color("#24272c"))

	# 2020년 매끈한 공력 차체 + 날렵하게 뒤로 비스듬한 앞면(약 32도 쐐기형 경사!)
	k.livery(1, 0.16, 0.08, 0.10)
	var prof: Array = MeshKit.body_profile(w, 1.22, 3.94, 0.38, 0.08, 7 if lod == 0 else 4)
	k.extrude(prof, 0, 0, 0.50, [
		[-8.66, 0.90, 0.42, 0.72],
		[-8.50, 0.96, 0.56, 0.54],
		[-7.92, 0.99, 0.80, 0.24],
		[-7.28, 1.00, 0.985, 0.02],
		[-6.95, 1.00, 1.00, 0.00],
		[6.95, 1.00, 1.00, 0.00],
		[7.28, 1.00, 0.985, 0.02],
		[7.92, 0.99, 0.80, 0.24],
		[8.50, 0.96, 0.56, 0.54],
		[8.66, 0.90, 0.42, 0.72],
	])

	# 양쪽 비스듬한 2020년 전면: 경사면에 딱 붙은 일체형 검은 파노라마 유리 마스크 + 날렵한 LED 전조등 + 경사 배장기
	for d: float in [-1.0, 1.0]:
		# 경사 공력 배장기(스노우플로우)
		k.paint(Color("#23262b"), 0.42, 0.30, 0.35)
		var plow: Array = [Vector2(-1.42, 0.28), Vector2(1.42, 0.28), Vector2(1.48, 1.18), Vector2(-1.48, 1.18)]
		var pst: Array = [[d * 8.64, 0.64, 1.0, 0.0], [d * 8.10, 0.94, 1.0, 0.0], [d * 7.45, 1.0, 1.0, 0.0]]
		if d > 0.0:
			pst.reverse()
		k.extrude(plow, 0, 0, 0.45, pst)
		# 비스듬한 검은 유리 바이저 마스크 + 대형 일체형 앞유리 (경사 코 표면에 정확히 밀착!)
		k.at(Vector3(0, 3.12, d * 8.16), Vector3(-d * 0.76, 0, 0))
		k.paint(Color("#111317"), 0.14, 0.1, 0.05)
		k.box(Vector3(2.58, 1.18, 0.14), Vector3.ZERO, 0.025)
		k.lit_glass()
		k.box(Vector3(2.36, 0.94, 0.18), Vector3(0, 0.02, 0), 0.02)
		if lod == 0:
			k.iron()
			for s: float in [-0.52, 0.52]:
				k.tube([Vector3(s, -0.40, d * 0.11), Vector3(s - 0.14, 0.24, d * 0.11)], 0.012, 4)
		k.home()
		# 상단 중앙 LED 전조등 + 좌우 날렵한 LED 헤드라이트 블레이드(코 앞면에 선명히 드러남)
		k.paint(Color("#111317"), 0.15)
		k.box(Vector3(0.56, 0.16, 0.14), Vector3(0, 3.74, d * 7.50), 0.015)
		k.glow(Color("#eef6ff") if d < 0.0 else Color("#ff2a20"), 0.95 if d < 0.0 else 0.55, true)
		k.box(Vector3(0.42, 0.08, 0.06), Vector3(0, 3.74, d * 7.57), 0.0)
		for s: float in [-1.0, 1.0]:
			k.at(Vector3(s * 0.88, 2.02, d * 8.67), Vector3(-d * 0.16, d * s * -0.08, 0))
			k.paint(Color("#111317"), 0.15)
			k.box(Vector3(0.60, 0.24, 0.12), Vector3.ZERO, 0.02)
			k.glow(Color("#eef6ff") if d < 0.0 else Color("#ff2820"), 0.95 if d < 0.0 else 0.55, true)
			k.box(Vector3(0.48, 0.09, 0.05), Vector3(0, 0.03, d * 0.068), 0.0)
			k.glow(Color("#ff2820") if d < 0.0 else Color("#eef6ff"), 0.45, true)
			k.box(Vector3(0.34, 0.05, 0.05), Vector3(s * -0.06, -0.06, d * 0.068), 0.0)
			k.home()
		# 전면 코 하단 현대적 보조색 포인트 띠
		k.livery(2, 0.16, 0.08, 0.08)
		k.box(Vector3(2.44, 0.18, 0.12), Vector3(0, 1.66, d * 8.68), 0.01)

	# 양쪽 측면: 매끈한 현대 차체 + 보조색 띠 + 측면 패널 라인 + 플러시 운전실 창·문 + 상단 연속 흡기 슬롯
	for s: float in [-1.0, 1.0]:
		var xw: float = s * (w * 0.5 + 0.004)
		k.livery(2, 0.16, 0.08, 0.08)
		k.box(Vector3(0.016, 0.26, 13.8), Vector3(xw, 1.72, 0), 0.0)
		k.box(Vector3(0.016, 0.07, 13.8), Vector3(xw, 1.98, 0), 0.0)
		# 중앙 측면 현대적 사선 그래픽 띠(도형 3개)와 서비스 패널 구획선
		for pz: float in [-2.6, 0.0, 2.6]:
			k.livery(1, 0.20, 0.10, 0.14, 0.88)
			k.box(Vector3(0.020, 1.05, 2.15), Vector3(xw, 2.68, pz), 0.0)
		# 상단 캔트레일 연속 흡기 루버 띠
		k.paint(Color("#1c1f24"), 0.45, 0.3, 0.2)
		k.box(Vector3(0.03, 0.34, 10.6), Vector3(xw, 3.42, 0), 0.01)
		if lod == 0:
			k.steel()
			for i: int in range(4):
				k.box(Vector3(0.038, 0.025, 10.4), Vector3(xw + s * 0.006, 3.30 + 0.08 * float(i), 0), 0.0)
		for d: float in [-1.0, 1.0]:
			# 운전실 블랙아웃 옆창 + 플러시 문
			k.paint(Color("#111317"), 0.14)
			k.box(Vector3(0.04, 0.78, 1.18), Vector3(xw, 2.98, d * 6.90), 0.01)
			k.lit_glass()
			k.box(Vector3(0.048, 0.64, 1.02), Vector3(xw + s * 0.004, 2.98, d * 6.90), 0.0)
			k.livery(1, 0.18, 0.08, 0.12, 0.92)
			k.box(Vector3(0.028, 2.02, 0.72), Vector3(xw, 2.40, d * 5.75), 0.01)
			k.lit_glass()
			k.box(Vector3(0.036, 0.60, 0.42), Vector3(xw + s * 0.006, 2.96, d * 5.75), 0.0)
			if lod == 0:
				k.bright_steel()
				k.tube([Vector3(s * (w * 0.5 + 0.055), 1.48, d * 5.30), Vector3(s * (w * 0.5 + 0.055), 2.75, d * 5.30)], 0.016, 5)
		# 공력 지붕 측면 페어링(지붕 장비를 감싸는 현대식 스포일러)
		k.livery(1, 0.18, 0.08, 0.12, 0.90)
		k.box(Vector3(0.14, 0.24, 13.4), Vector3(s * 1.06, 4.02, 0), 0.02)

	# 지붕: 매립형 공력 장비 박스 + 싱글암 집전장치 2기(바깥쪽 향함) + 고압선
	k.paint(Color("#383c42"), 0.48, 0.35, 0.30)
	k.box(Vector3(1.88, 0.20, 6.2), Vector3(0, 4.02, 0), 0.04)
	_pantograph(k, -4.95, 3.94, 1.0, false)
	_pantograph(k, 4.95, 3.94, -1.0, false)
	if lod == 0:
		k.copper()
		k.tube([Vector3(0.66, 4.18, -4.2), Vector3(0.66, 4.18, 4.2)], 0.020, 5)
		k.paint(Color("#6b7076"), 0.45, 0.3, 0.25)
		for z: float in [-2.0, 2.0]:
			k.box(Vector3(1.30, 0.14, 1.35), Vector3(0, 4.16, z), 0.03)
	return k


# ===== 객차 공통 하부·양끝 통로·출입문 보조 함수 =====
static func _coach_underframe(k: MeshKit, hl: float, bogie_z: float, r: float = 0.46, modern: bool = false) -> void:
	for z: float in [-bogie_z, bogie_z]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.45, r, false)
	k.home()
	k.iron()
	k.box(Vector3(2.64, 0.24, hl * 2.0 - 0.12), Vector3(0, 1.14, 0), 0.015)
	_buffer_beam(k, -hl, -1.0, Color("#24272b"))
	_buffer_beam(k, hl, 1.0, Color("#24272b"))
	if k.lod < 2:
		k.paint(Color("#2d3035"), 0.55, 0.35, 0.5)
		if modern:
			k.box(Vector3(2.45, 0.50, 7.6), Vector3(0, 0.80, 0), 0.04)
		else:
			for b: Array in [[-0.78, -2.0, 1.4], [0.78, 0.8, 1.9], [-0.74, 2.1, 1.1]]:
				k.box(Vector3(0.74, 0.46, float(b[2])), Vector3(b[0], 0.80, b[1]), 0.02)
			k.cyl(0.22, 1.8, Vector3(0.76, 0.78, -2.2), "z", 10 if k.lod == 0 else 6)
	# 양끝 통로막(강웨이) + 빨강 미등
	for d: float in [-1.0, 1.0]:
		k.rubber()
		k.box(Vector3(1.12, 2.12, 0.24), Vector3(0, 2.28, d * (hl + 0.06)), 0.03)
		if k.lod < 2:
			k.paint(Color("#0c0d0f"), 1.0)
			k.box(Vector3(0.84, 1.90, 0.26), Vector3(0, 2.24, d * (hl + 0.065)), 0.0)
			k.glow(Color("#ff3020"), 0.38, true)
			for s: float in [-1.0, 1.0]:
				k.cyl(0.062, 0.05, Vector3(s * 1.14, 3.04, d * (hl - 0.02)), "z", 8)


# ===== 8. coach_1950_b : 1950년대 식당차 (20.4m) =====
# 양쪽 완충기 끝 z = ±10.20 (빔 z = ±9.64) -> 총 20.40m
static func coach_1950_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var w: float = 2.88
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		_coach_underframe(k, hl, 6.75)
		k.livery(1, 0.30, 0.05, 0.24)
		k.box(Vector3(w, 2.04, hl * 2.0 - 0.14), Vector3(0, 2.22, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.02, 0.80, 14.8), Vector3(0, 2.54, -0.8), 0.0)
		k.paint(Color("#393c40"), 0.62, 0.20, 0.45)
		k.extrude(MeshKit.arch_profile(w + 0.12, 3.20, 3.24, 3.94, 6), -hl, hl, 0.5)
		k.box(Vector3(1.50, 0.30, 16.0), Vector3(0, 4.02, 0), 0.0)
		return k

	_coach_underframe(k, hl, 6.75)
	# 창문 아래/위 차체 + 안쪽 코어(창 깊이 0.16m 확보)
	k.livery(1, 0.28, 0.05, 0.24)
	k.box(Vector3(w, 0.90, hl * 2.0 - 0.12), Vector3(0, 1.65, 0), 0.015)
	k.box(Vector3(w, 0.26, hl * 2.0 - 0.12), Vector3(0, 3.11, 0), 0.015)
	k.paint(Color("#2c2218"), 0.72, 0.0, 0.25)
	k.box(Vector3(w - depth * 2.0, 0.90, hl * 2.0 - 0.36), Vector3(0, 2.54, 0), 0.0)
	# 양쪽 끝 벽 마감
	k.livery(1, 0.28, 0.05, 0.24)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(w, 2.04, 0.16), Vector3(0, 2.22, d * (hl - 0.14)), 0.01)

	# 식당 구역(z = -8.40 ~ +2.60: 넓은 6개 파노라마 식당창 + 창 안 테이블 램프!) + 주방 구역(z = +2.60 ~ +8.40: 작은 주방창 + 서비스문)
	var dining_zs: Array = [-7.30, -5.50, -3.70, -1.90, -0.10, 1.70]
	var kitchen_zs: Array = [4.05, 5.45, 7.60]
	for s: float in [-1.0, 1.0]:
		# 식당 구역 넓은 파노라마 창(폭 1.42m, 깊이 0.16m)
		_window_bay(k, s, hw, 2.08, 2.98, -8.35, 2.65, dining_zs, 1.42, Color("#b68d3e"), depth, true, true, Color.WHITE, true)
		# 주방 구역 작은 높은 창 + 주방 서비스 도어
		_window_bay(k, s, hw, 2.34, 2.96, 2.65, 8.35, kitchen_zs, 0.74, Color("#9ba1a6"), depth, true, true)
		# 주방 하부 채우기(y = 2.08 ~ 2.34)
		k.livery(1, 0.28, 0.05, 0.24)
		k.box(Vector3(depth, 0.28, 5.70), Vector3(s * (hw - depth * 0.5), 2.21, 5.50), 0.0)
		# 주방 하역 문(z = 6.50)
		k.livery(1, 0.32, 0.05, 0.28, 0.88)
		k.box(Vector3(0.04, 1.88, 0.88), Vector3(s * (hw + 0.01), 2.18, 6.50), 0.01)
		# 식당 테이블 스탠드 램프(각 식당 창문 아래 중앙에 따뜻한 야간 점등 디테일!)
		if lod == 0:
			for dz: float in dining_zs:
				k.brass()
				k.cyl(0.045, 0.14, Vector3(s * (hw - depth + 0.05), 2.18, dz), "y", 6)
				k.glow(Color("#ffd27d"), 0.72, true)
				k.cone(0.11, 0.055, 0.13, Vector3(s * (hw - depth + 0.05), 2.30, dz), "y", 8)
		# 식당차 금빛·크림 이중 줄무늬 & 중앙 문장 패널(글자 대신 도형)
		k.livery(2, 0.28, 0.05, 0.16)
		for py: float in [1.36, 1.98, 3.12]:
			k.box(Vector3(0.016, 0.048, hl * 2.0 - 0.24), Vector3(s * (hw + 0.005), py, 0), 0.0)
		k.brass()
		k.box(Vector3(0.022, 0.28, 1.45), Vector3(s * (hw + 0.008), 1.67, -2.80), 0.01)
		# 양끝 승강문(z = ±8.95) + 계단 + 황동 손잡이
		for d: float in [-1.0, 1.0]:
			var dz: float = d * 8.95
			k.livery(1, 0.30, 0.05, 0.26, 0.88)
			k.box(Vector3(0.035, 1.92, 0.76), Vector3(s * (hw + 0.008), 2.16, dz), 0.01)
			k.lit_glass()
			k.box(Vector3(0.042, 0.62, 0.42), Vector3(s * (hw + 0.012), 2.62, dz), 0.0)
			if lod == 0:
				k.brass()
				for off: float in [-0.46, 0.46]:
					k.tube([Vector3(s * (hw + 0.06), 1.32, dz + off), Vector3(s * (hw + 0.06), 2.62, dz + off)], 0.016, 5)
			k.iron()
			for i: int in range(2):
				k.box(Vector3(0.28, 0.03, 0.78), Vector3(s * 1.32, 0.56 + 0.32 * float(i), dz), 0.0)

	# 지붕: 1950년 채광창(클레어스토리) 지붕 + 주방 배기 굴뚝 & 환기통 & 물탱크
	k.paint(Color("#3a3d42"), 0.60, 0.22, 0.48)
	k.extrude(MeshKit.arch_profile(w + 0.14, 3.20, 3.24, 3.92, 14 if lod == 0 else 8), -hl - 0.02, hl + 0.02, 0.55)
	k.extrude(MeshKit.arch_profile(1.54, 3.80, 4.02, 4.18, 8 if lod == 0 else 4), -8.6, 8.6, 0.5)
	if lod == 0:
		k.lit_glass()
		for s: float in [-1.0, 1.0]:
			for i: int in range(6):
				k.box(Vector3(0.02, 0.12, 1.20), Vector3(s * 0.774, 3.93, -7.2 + 1.85 * float(i)), 0.0)
	# 주방 구역 지붕 굴뚝(z = 4.6) + 대형 주방 물탱크 박스(z = 6.8) + 환기 버섯갓
	k.iron()
	k.cyl(0.14, 0.48, Vector3(0.32, 4.34, 4.60), "y", 12 if lod == 0 else 6)
	k.cone(0.22, 0.05, 0.12, Vector3(0.32, 4.62, 4.60), "y", 12 if lod == 0 else 6)
	k.paint(Color("#4c5056"), 0.55, 0.25, 0.45)
	k.box(Vector3(1.26, 0.24, 2.10), Vector3(0, 4.24, 6.80), 0.03)
	k.iron()
	for vz: float in [-6.5, -3.5, -0.5, 2.5, 3.6]:
		k.cyl(0.11, 0.16, Vector3(0, 4.24, vz), "y", 10 if lod == 0 else 6)
		k.cone(0.18, 0.04, 0.08, Vector3(0, 4.35, vz), "y", 10 if lod == 0 else 6)
	return k


# ===== 9. coach_1950_c : 1950년대 침대차 (20.4m) =====
# 양쪽 완충기 끝 z = ±10.20 (빔 z = ±9.64) -> 총 20.40m
static func coach_1950_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var w: float = 2.88
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		_coach_underframe(k, hl, 6.75)
		k.livery(1, 0.26, 0.06, 0.20)
		k.box(Vector3(w, 2.04, hl * 2.0 - 0.14), Vector3(0, 2.22, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.02, 0.76, 15.2), Vector3(0, 2.54, 0), 0.0)
		k.paint(Color("#36393e"), 0.60, 0.22, 0.45)
		k.extrude(MeshKit.arch_profile(w + 0.12, 3.20, 3.24, 4.02, 6), -hl, hl, 0.5)
		return k

	_coach_underframe(k, hl, 6.75)
	# 창문 아래/위 차체 + 안쪽 코어(깊이 0.16m)
	k.livery(1, 0.26, 0.06, 0.22)
	k.box(Vector3(w, 0.90, hl * 2.0 - 0.12), Vector3(0, 1.65, 0), 0.015)
	k.box(Vector3(w, 0.26, hl * 2.0 - 0.12), Vector3(0, 3.11, 0), 0.015)
	k.paint(Color("#241e1a"), 0.72, 0.0, 0.25)
	k.box(Vector3(w - depth * 2.0, 0.90, hl * 2.0 - 0.36), Vector3(0, 2.54, 0), 0.0)
	k.livery(1, 0.26, 0.06, 0.22)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(w, 2.04, 0.16), Vector3(0, 2.22, d * (hl - 0.14)), 0.01)

	# 비대칭 침대차 창문 배치!
	# 왼쪽(-X, 침실 쪽): 9개 침대 칸 창(일부 블라인드/커튼 내림) + 양끝 작은 화장실 창
	var berth_zs: Array = [-6.80, -5.10, -3.40, -1.70, 0.0, 1.70, 3.40, 5.10, 6.80]
	_window_bay(k, -1.0, hw, 2.12, 2.96, -8.35, 8.35, berth_zs, 1.02, Color("#b89142"), depth, true, true, Color.WHITE, true)
	# 침실 쪽 일부 창에 반쯤 내려온 커튼(침대차 분위기!)
	if lod == 0:
		k.paint(Color("#543d2c"), 0.85, 0.0, 0.15)
		for i: int in [1, 3, 4, 6, 8]:
			var bz: float = berth_zs[i]
			k.box(Vector3(0.03, 0.44, 0.94), Vector3(-(hw - depth + 0.028), 2.72, bz), 0.0)
	# 오른쪽(+X, 복도 쪽): 7개 넓은 복도 창
	var corr_zs: Array = [-6.60, -4.40, -2.20, 0.0, 2.20, 4.40, 6.60]
	_window_bay(k, 1.0, hw, 2.10, 2.98, -8.35, 8.35, corr_zs, 1.28, Color("#b89142"), depth, true, true, Color.WHITE, true)

	# 양쪽 호화 침대차 줄무늬(보조색 2 + 황동 띠) & 양끝 출입문·계단·손잡이
	for s: float in [-1.0, 1.0]:
		k.livery(2, 0.26, 0.06, 0.14)
		k.box(Vector3(0.016, 0.16, hl * 2.0 - 0.24), Vector3(s * (hw + 0.005), 1.94, 0), 0.0)
		k.brass()
		k.box(Vector3(0.018, 0.042, hl * 2.0 - 0.24), Vector3(s * (hw + 0.006), 1.38, 0), 0.0)
		k.box(Vector3(0.018, 0.042, hl * 2.0 - 0.24), Vector3(s * (hw + 0.006), 3.12, 0), 0.0)
		for d: float in [-1.0, 1.0]:
			var dz: float = d * 8.95
			k.livery(1, 0.28, 0.06, 0.24, 0.88)
			k.box(Vector3(0.035, 1.92, 0.76), Vector3(s * (hw + 0.008), 2.16, dz), 0.01)
			k.lit_glass()
			k.box(Vector3(0.042, 0.62, 0.42), Vector3(s * (hw + 0.012), 2.62, dz), 0.0)
			if lod == 0:
				k.brass()
				for off: float in [-0.46, 0.46]:
					k.tube([Vector3(s * (hw + 0.06), 1.32, dz + off), Vector3(s * (hw + 0.06), 2.62, dz + off)], 0.016, 5)
			k.iron()
			for i: int in range(2):
				k.box(Vector3(0.28, 0.03, 0.78), Vector3(s * 1.32, 0.56 + 0.32 * float(i), dz), 0.0)

	# 지붕: 높은 원통 아치 지붕 + 2줄 토피도 환기통(침대차의 상징!) + 양끝 물탱크
	k.paint(Color("#36393e"), 0.58, 0.22, 0.45)
	k.extrude(MeshKit.arch_profile(w + 0.14, 3.20, 3.25, 4.04, 16 if lod == 0 else 8), -hl - 0.02, hl + 0.02, 0.6)
	k.iron()
	var vent_zs: Array = [-6.8, -5.1, -3.4, -1.7, 0.0, 1.7, 3.4, 5.1, 6.8] if lod == 0 else [-6.4, -3.2, 0.0, 3.2, 6.4]
	for vz: float in vent_zs:
		for sx: float in [-0.54, 0.54]:
			k.cyl(0.075, 0.18, Vector3(sx, 4.04, vz), "y", 8 if lod == 0 else 5)
			k.cyl(0.065, 0.34, Vector3(sx, 4.14, vz), "z", 8 if lod == 0 else 5)
	k.paint(Color("#4c5056"), 0.55, 0.25, 0.45)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(1.18, 0.18, 1.25), Vector3(0, 4.04, d * 8.45), 0.03)
	return k


# ===== 10. coach_1975_b : 1975년대 이층 객차 (20.4m) =====
# 양쪽 완충기 끝 z = ±10.20 (빔 z = ±9.64) -> 총 20.40m
static func coach_1975_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var w: float = 2.94
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		for z: float in [-7.05, 7.05]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.4, 0.44)
		k.home()
		_buffer_beam(k, -hl, -1.0, Color("#24272b"))
		_buffer_beam(k, hl, 1.0, Color("#24272b"))
		k.livery(1, 0.28, 0.06, 0.20)
		var p2: Array = [Vector2(-hw, 1.22), Vector2(hw, 1.22), Vector2(hw, 3.05), Vector2(1.24, 4.38), Vector2(-1.24, 4.38), Vector2(-hw, 3.05)]
		k.extrude(p2, -hl + 0.08, hl - 0.08, 0.4)
		k.box(Vector3(w - 0.04, 0.68, 10.2), Vector3(0, 0.90, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.02, 0.72, 10.0), Vector3(0, 1.56, 0), 0.0)
		k.box(Vector3(w - 0.12, 0.72, 14.4), Vector3(0, 3.30, 0), 0.0)
		k.livery(2, 0.28, 0.06, 0.14)
		k.box(Vector3(w + 0.04, 0.40, hl * 2.0 - 0.2), Vector3(0, 2.40, 0), 0.0)
		return k

	# 2축 대차(양끝에 가깝게 배치해 중앙 저상 이층 공간 확보!)
	for z: float in [-7.05, 7.05]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.4, 0.44, false)
	k.home()
	_buffer_beam(k, -hl, -1.0, Color("#24272b"))
	_buffer_beam(k, hl, 1.0, Color("#24272b"))
	# 프레임(대차 위 양끝 + 낮게 내려앉은 중앙 저상 바닥 y=0.56!)
	k.iron()
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(2.68, 0.24, 4.35), Vector3(0, 1.12, d * 7.45), 0.015)
	k.box(Vector3(2.74, 0.22, 10.7), Vector3(0, 0.64, 0), 0.015)

	# 이층 객차 차체(1층 창 y=1.18~1.94, 중간 띠 y=1.94~2.86, 2층 창 y=2.86~3.66, 경사진 상부 지붕 y=3.66~4.46!)
	k.livery(1, 0.26, 0.06, 0.22)
	# 중앙 1층 창 아래 하부 벽(z = -5.35 ~ +5.35)
	k.box(Vector3(w, 0.46, 10.7), Vector3(0, 0.96, 0), 0.015)
	# 1층과 2층 사이 중간 벨트(전체 길이)
	k.box(Vector3(w, 0.92, hl * 2.0 - 0.14), Vector3(0, 2.40, 0), 0.015)
	# 양끝 대차 위 하부 차체(출입구 구역, z = ±5.35 ~ ±9.56)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(w, 0.74, 4.22), Vector3(0, 1.57, d * 7.46), 0.015)
		k.box(Vector3(w, 1.80, 0.18), Vector3(0, 2.12, d * (hl - 0.14)), 0.01)
		k.box(Vector3(2.58, 1.15, 0.18), Vector3(0, 3.60, d * (hl - 0.14)), 0.01)
	# 1층·2층 안쪽 벽 코어(창문 깊이 0.16m 확보)
	k.paint(Color("#242a30"), 0.70, 0.0, 0.25)
	k.box(Vector3(w - depth * 2.0, 0.78, 10.4), Vector3(0, 1.56, 0), 0.0)
	k.box(Vector3(2.52, 0.84, 15.6), Vector3(0, 3.26, 0), 0.0)

	# 1층 6개 창 + 2층 9개 창(모두 깊이 0.16m 들어간 입체 창!)
	var low_zs: Array = [-4.25, -2.55, -0.85, 0.85, 2.55, 4.25]
	var up_zs: Array = [-6.80, -5.10, -3.40, -1.70, 0.0, 1.70, 3.40, 5.10, 6.80]
	for s: float in [-1.0, 1.0]:
		# 1층 창 구획(z = -5.30 ~ +5.30)
		_window_bay(k, s, hw, 1.18, 1.94, -5.30, 5.30, low_zs, 1.24, Color("#b9bec4"), depth, true, true, Color.WHITE, true)
		# 2층 창 구획(살짝 좁아진 상층 벽 hw_up = 1.41, z = -7.80 ~ +7.80)
		_window_bay(k, s, 1.41, 2.86, 3.64, -7.80, 7.80, up_zs, 1.24, Color("#b9bec4"), depth, true, true, Color.WHITE, true)
		# 2층 양끝 벽(z = ±7.80 ~ ±9.56)
		k.livery(1, 0.26, 0.06, 0.22)
		for d: float in [-1.0, 1.0]:
			k.box(Vector3(0.16, 0.78, 1.76), Vector3(s * 1.33, 3.25, d * 8.68), 0.01)
		# 1층과 2층을 구분하는 1975년 대담한 보조색 수평 띠
		k.livery(2, 0.26, 0.06, 0.14)
		k.box(Vector3(0.018, 0.42, hl * 2.0 - 0.24), Vector3(s * (hw + 0.005), 2.40, 0), 0.0)
		# 대차 위 양쪽 넓은 출입문(양개식 문 2쌍, z = ±6.15)
		for d: float in [-1.0, 1.0]:
			var dz: float = d * 6.15
			k.paint(Color("#c4c9ce"), 0.35, 0.5, 0.2)
			k.box(Vector3(0.04, 1.96, 1.36), Vector3(s * (hw + 0.008), 1.98, dz), 0.01)
			k.livery(1, 0.28, 0.06, 0.24, 0.88)
			k.box(Vector3(0.046, 1.88, 1.28), Vector3(s * (hw + 0.010), 1.98, dz), 0.01)
			k.paint(Color("#26292e"), 0.5)
			k.box(Vector3(0.052, 1.88, 0.04), Vector3(s * (hw + 0.012), 1.98, dz), 0.0)
			for off: float in [-0.32, 0.32]:
				k.lit_glass()
				k.box(Vector3(0.054, 0.72, 0.46), Vector3(s * (hw + 0.014), 2.38, dz + off), 0.0)
			k.iron()
			k.box(Vector3(0.24, 0.04, 1.36), Vector3(s * 1.36, 0.94, dz), 0.0)

	# 2층 경사 캔트레일 지붕(y = 3.64 ~ 4.46, 1975년 강철 지붕 + 냉방/환기 박스 2개)
	k.paint(Color("#7a8087"), 0.55, 0.30, 0.45)
	var roof_p: Array = [
		Vector2(-1.42, 3.64),
		Vector2(1.42, 3.64),
		Vector2(1.22, 4.24),
		Vector2(0.86, 4.44),
		Vector2(-0.86, 4.44),
		Vector2(-1.22, 4.24),
	]
	k.extrude(roof_p, -hl + 0.04, hl - 0.04, 0.55)
	k.paint(Color("#5d6268"), 0.55, 0.30, 0.45)
	for z: float in [-4.5, 4.5]:
		k.box(Vector3(1.36, 0.16, 2.20), Vector3(0, 4.48, z), 0.04)
	# 양끝 통로막 + 미등
	for d: float in [-1.0, 1.0]:
		k.rubber()
		k.box(Vector3(1.12, 2.12, 0.24), Vector3(0, 2.28, d * (hl + 0.06)), 0.03)
		k.paint(Color("#0c0d0f"), 1.0)
		k.box(Vector3(0.84, 1.90, 0.26), Vector3(0, 2.24, d * (hl + 0.065)), 0.0)
		k.glow(Color("#ff3020"), 0.38, true)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.062, 0.05, Vector3(s * 1.12, 3.12, d * (hl - 0.02)), "z", 8)
	return k


# ===== 11. coach_2000_a : 2000년대 큰 창 객차 (20.4m) =====
# 양쪽 완충기 끝 z = ±10.20 (빔 z = ±9.64) -> 총 20.40m
static func coach_2000_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var w: float = 2.94
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		_coach_underframe(k, hl, 6.90, 0.45, true)
		k.livery(1, 0.18, 0.08, 0.12)
		k.extrude(MeshKit.body_profile(w, 1.14, 3.92, 0.44, 0.14, 4), -hl + 0.08, hl - 0.08, 0.5)
		k.paint(Color("#12161c"), 0.14)
		k.box(Vector3(w + 0.02, 1.04, 15.2), Vector3(0, 2.54, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.03, 0.90, 14.8), Vector3(0, 2.54, 0), 0.0)
		k.livery(2, 0.18, 0.08, 0.08)
		k.box(Vector3(w + 0.04, 0.24, hl * 2.0 - 0.2), Vector3(0, 1.72, 0), 0.0)
		return k

	_coach_underframe(k, hl, 6.90, 0.45, true)
	# 하부 유선형 차체 스커트(대차 사이를 매끈하게 가림) + 창문 아래/위 차체 + 안쪽 코어
	k.paint(Color("#2a2e34"), 0.40, 0.25, 0.25)
	k.box(Vector3(w - 0.06, 0.42, 9.6), Vector3(0, 0.94, 0), 0.03)
	k.livery(1, 0.18, 0.08, 0.12)
	k.box(Vector3(w, 0.88, hl * 2.0 - 0.14), Vector3(0, 1.58, 0), 0.015)
	k.box(Vector3(w, 0.26, hl * 2.0 - 0.14), Vector3(0, 3.19, 0), 0.015)
	k.paint(Color("#1e242c"), 0.70, 0.0, 0.20)
	k.box(Vector3(w - depth * 2.0, 1.06, hl * 2.0 - 0.36), Vector3(0, 2.54, 0), 0.0)
	k.livery(1, 0.18, 0.08, 0.12)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(w, 2.18, 0.18), Vector3(0, 2.23, d * (hl - 0.14)), 0.01)

	# 7개 대형 파노라마 창(폭 1.76m, 높이 1.04m, 깊이 0.16m, 검은 연속 유리 띠 기둥!)
	var pan_zs: Array = [-6.30, -4.20, -2.10, 0.0, 2.10, 4.20, 6.30]
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, hw, 2.02, 3.06, -7.85, 7.85, pan_zs, 1.76, Color("#1a1e24"), depth, true, false, Color("#14181e"))
		# 양끝 문 옆 벽(z = ±7.85 ~ ±9.54)
		k.livery(1, 0.18, 0.08, 0.12)
		for d: float in [-1.0, 1.0]:
			k.box(Vector3(depth, 1.04, 1.70), Vector3(s * (hw - depth * 0.5), 2.54, d * 8.70), 0.0)
		# 현대식 플러시 플러그 도어(z = ±8.62) + 도어 창 + 승강 발판
		for d: float in [-1.0, 1.0]:
			var dz: float = d * 8.62
			k.paint(Color("#24282e"), 0.35, 0.3, 0.15)
			k.box(Vector3(0.036, 2.06, 1.02), Vector3(s * (hw + 0.008), 2.16, dz), 0.0)
			k.livery(2, 0.18, 0.08, 0.10)
			k.box(Vector3(0.042, 1.98, 0.94), Vector3(s * (hw + 0.010), 2.16, dz), 0.0)
			k.lit_glass()
			k.box(Vector3(0.048, 0.96, 0.50), Vector3(s * (hw + 0.014), 2.54, dz), 0.0)
		# 2000년대 매끈한 보조색 속도 띠(창 아래 + 상단)
		k.livery(2, 0.18, 0.08, 0.08)
		k.box(Vector3(0.016, 0.24, hl * 2.0 - 0.24), Vector3(s * (hw + 0.005), 1.76, 0), 0.0)
		k.box(Vector3(0.016, 0.07, hl * 2.0 - 0.24), Vector3(s * (hw + 0.005), 3.16, 0), 0.0)

	# 매끈한 유선형 아치 지붕 + 낮은 일체형 냉방기 덮개 2개
	k.paint(Color("#cfd4d9"), 0.36, 0.25, 0.22)
	k.extrude(MeshKit.arch_profile(w + 0.04, 3.28, 3.34, 3.92, 14 if lod == 0 else 6), -hl + 0.04, hl - 0.04, 0.65)
	k.paint(Color("#8d949c"), 0.40, 0.28, 0.25)
	for z: float in [-4.8, 4.8]:
		k.box(Vector3(1.76, 0.16, 3.10), Vector3(0, 3.95, z), 0.04)
	return k


# ===== 12. coach_2000_b : 2000년대 승무원실(운전실) 달린 끝 객차 (제어객차, 20.4m) =====
# 앞 완충기 끝 z = -10.20 (빔 z = -9.64), 뒤 완충기 끝 z = +10.20 (빔 z = +9.64) -> 총 20.40m
static func coach_2000_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var w: float = 2.94
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		for z: float in [-6.90, 6.90]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.45, 0.45)
		k.home()
		_buffer_beam(k, -hl, -1.0, Color("#24272b"))
		_buffer_beam(k, hl, 1.0, Color("#24272b"))
		k.livery(1, 0.18, 0.08, 0.12)
		var p2: Array = MeshKit.body_profile(w, 1.14, 3.92, 0.44, 0.12, 4)
		k.extrude(p2, 0, 0, 0.5, [[-9.62, 0.88, 0.44, 0.64], [-8.80, 0.98, 0.84, 0.18], [-7.90, 1.0, 1.0, 0.0], [hl - 0.08, 1.0, 1.0, 0.0]])
		k.lit_glass()
		k.box(Vector3(w + 0.03, 0.90, 12.2), Vector3(0, 2.54, 1.2), 0.0)
		k.livery(2, 0.18, 0.08, 0.08)
		k.box(Vector3(w + 0.04, 0.24, 17.5), Vector3(0, 1.72, 0.8), 0.0)
		return k

	# 대차 + 프레임 + 하부 스커트 + 양끝 완충기(총 20.40m)
	for z: float in [-6.90, 6.90]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.45, 0.45, false)
	k.home()
	k.iron()
	k.box(Vector3(2.66, 0.24, hl * 2.0 - 0.14), Vector3(0, 1.14, 0), 0.015)
	_buffer_beam(k, -hl, -1.0, Color("#24272b"))
	_buffer_beam(k, hl, 1.0, Color("#24272b"))
	k.paint(Color("#2a2e34"), 0.40, 0.25, 0.25)
	k.box(Vector3(w - 0.06, 0.42, 9.6), Vector3(0, 0.94, 0), 0.03)
	# 뒤쪽(+Z) 통로막 + 미등(coach_2000_a와 매끈하게 연결)
	k.rubber()
	k.box(Vector3(1.12, 2.12, 0.24), Vector3(0, 2.28, hl + 0.06), 0.03)
	k.paint(Color("#0c0d0f"), 1.0)
	k.box(Vector3(0.84, 1.90, 0.26), Vector3(0, 2.24, hl + 0.065), 0.0)

	# 앞쪽 유선형 제어 운전실 노즈(z = -9.62 ~ -6.95, 경사 앞면!)
	k.livery(1, 0.18, 0.08, 0.12)
	var nose_p: Array = MeshKit.body_profile(w, 1.14, 3.92, 0.44, 0.10, 8 if lod == 0 else 4)
	k.extrude(nose_p, 0, 0, 0.55, [
		[-9.62, 0.88, 0.44, 0.68],
		[-9.46, 0.95, 0.58, 0.50],
		[-8.86, 0.99, 0.82, 0.22],
		[-8.16, 1.00, 0.985, 0.02],
		[-6.95, 1.00, 1.00, 0.00],
	])
	# 전면 배장기 스커트 + 경사 파노라마 운전실 유리(노즈 경사면에 정확히 밀착!)
	k.paint(Color("#23262b"), 0.42, 0.30, 0.35)
	var plow: Array = [Vector2(-1.38, 0.28), Vector2(1.38, 0.28), Vector2(1.45, 1.16), Vector2(-1.45, 1.16)]
	k.extrude(plow, 0, 0, 0.45, [[-9.60, 0.64, 1.0, 0.0], [-9.06, 0.94, 1.0, 0.0], [-8.40, 1.0, 1.0, 0.0]])
	k.at(Vector3(0, 3.06, -9.12), Vector3(0.74, 0, 0))
	k.paint(Color("#111317"), 0.14)
	k.box(Vector3(2.50, 1.16, 0.14), Vector3.ZERO, 0.02)
	k.lit_glass()
	k.box(Vector3(2.28, 0.92, 0.18), Vector3(0, 0.02, 0), 0.015)
	if lod == 0:
		k.iron()
		for s: float in [-0.48, 0.48]:
			k.tube([Vector3(s, -0.38, -0.11), Vector3(s - 0.14, 0.24, -0.11)], 0.012, 4)
	k.home()
	# 전면 LED 행선판(호박색) + 상단 헤드라이트 + 좌우 하단 LED 전조등/후미등
	k.paint(Color("#111317"), 0.15)
	k.box(Vector3(0.96, 0.20, 0.14), Vector3(0, 3.70, -8.40), 0.015)
	k.glow(Color("#ffba42"), 0.72, true)
	k.box(Vector3(0.78, 0.10, 0.06), Vector3(0, 3.70, -8.47), 0.0)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.88, 2.02, -9.63), Vector3(0.16, s * 0.08, 0))
		k.paint(Color("#111317"), 0.15)
		k.box(Vector3(0.56, 0.22, 0.12), Vector3.ZERO, 0.015)
		k.glow(Color("#eef6ff"), 0.95, true)
		k.box(Vector3(0.44, 0.08, 0.05), Vector3(0, 0.03, -0.068), 0.0)
		k.glow(Color("#ff2820"), 0.42, true)
		k.box(Vector3(0.30, 0.048, 0.05), Vector3(s * -0.06, -0.055, -0.068), 0.0)
		k.home()
	k.livery(2, 0.18, 0.08, 0.08)
	k.box(Vector3(2.40, 0.20, 0.12), Vector3(0, 1.72, -9.64), 0.0)

	# 본체 객실 구간(z = -6.95 ~ +9.56): 5개 대형 파노라마 창 + 운전실 옆창/출입문 + 뒤 플러그 도어
	k.livery(1, 0.18, 0.08, 0.12)
	k.box(Vector3(w, 0.88, 16.52), Vector3(0, 1.58, 1.30), 0.015)
	k.box(Vector3(w, 0.26, 16.52), Vector3(0, 3.19, 1.30), 0.015)
	k.box(Vector3(w, 2.18, 0.18), Vector3(0, 2.23, hl - 0.14), 0.01)
	k.paint(Color("#1e242c"), 0.70, 0.0, 0.20)
	k.box(Vector3(w - depth * 2.0, 1.06, 16.30), Vector3(0, 2.54, 1.25), 0.0)

	var pan_zs: Array = [-4.20, -2.10, 0.0, 2.10, 4.20, 6.30]
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, hw, 2.02, 3.06, -5.65, 7.85, pan_zs, 1.76, Color("#1a1e24"), depth, true, false, Color("#14181e"))
		# 운전실 옆 벽 & 승무원실 창·문(z = -6.95 ~ -5.65) + 뒤 출입문 구역(z = 7.85 ~ 9.56)
		k.livery(1, 0.18, 0.08, 0.12)
		k.box(Vector3(depth, 1.04, 1.30), Vector3(s * (hw - depth * 0.5), 2.54, -6.30), 0.0)
		k.box(Vector3(depth, 1.04, 1.70), Vector3(s * (hw - depth * 0.5), 2.54, 8.70), 0.0)
		# 운전실 옆창(앞코 쪽, z = -7.75) + 승무원 출입문(z = -6.45)
		k.paint(Color("#111317"), 0.14)
		k.box(Vector3(0.04, 0.78, 1.12), Vector3(s * (hw + 0.004), 2.94, -7.75), 0.0)
		k.lit_glass()
		k.box(Vector3(0.048, 0.64, 0.96), Vector3(s * (hw + 0.008), 2.94, -7.75), 0.0)
		k.livery(1, 0.20, 0.08, 0.14, 0.90)
		k.box(Vector3(0.032, 1.98, 0.72), Vector3(s * (hw + 0.006), 2.28, -6.45), 0.0)
		k.lit_glass()
		k.box(Vector3(0.040, 0.64, 0.42), Vector3(s * (hw + 0.010), 2.86, -6.45), 0.0)
		# 뒤쪽 플러그 도어(z = +8.62)
		k.paint(Color("#24282e"), 0.35, 0.3, 0.15)
		k.box(Vector3(0.036, 2.06, 1.02), Vector3(s * (hw + 0.008), 2.16, 8.62), 0.0)
		k.livery(2, 0.18, 0.08, 0.10)
		k.box(Vector3(0.042, 1.98, 0.94), Vector3(s * (hw + 0.010), 2.16, 8.62), 0.0)
		k.lit_glass()
		k.box(Vector3(0.048, 0.96, 0.50), Vector3(s * (hw + 0.014), 2.54, 8.62), 0.0)
		# 2000년대 보조색 속도 띠
		k.livery(2, 0.18, 0.08, 0.08)
		k.box(Vector3(0.016, 0.24, 17.6), Vector3(s * (hw + 0.005), 1.76, 0.65), 0.0)
		k.box(Vector3(0.016, 0.07, 16.4), Vector3(s * (hw + 0.005), 3.16, 1.25), 0.0)

	# 지붕(coach_2000_a와 정확히 일치) + 냉방기 2개 + 운전실 무선 안테나
	k.paint(Color("#cfd4d9"), 0.36, 0.25, 0.22)
	k.extrude(MeshKit.arch_profile(w + 0.04, 3.28, 3.34, 3.92, 14 if lod == 0 else 6), -7.15, hl - 0.04, 0.65)
	k.paint(Color("#8d949c"), 0.40, 0.28, 0.25)
	for z: float in [-2.4, 5.2]:
		k.box(Vector3(1.76, 0.16, 2.95), Vector3(0, 3.95, z), 0.04)
	k.iron()
	k.box(Vector3(0.05, 0.26, 0.30), Vector3(0, 4.02, -6.40), 0.0)
	return k


# 통근 전동차 공통 양개식 슬라이딩 도어(한쪽 측면, 도어 폭 1.38m)
static func _emu_door(k: MeshKit, s: float, hw: float, z: float) -> void:
	k.paint(Color("#b6bcc2"), 0.28, 0.65, 0.12)
	k.box(Vector3(0.036, 1.98, 1.38), Vector3(s * (hw + 0.006), 2.08, z), 0.0)
	if k.lod == 1:
		k.lit_glass()
		k.box(Vector3(0.046, 0.88, 1.06), Vector3(s * (hw + 0.011), 2.46, z), 0.0)
		return
	k.paint(Color("#1e2227"), 0.45)
	k.box(Vector3(0.044, 1.96, 0.04), Vector3(s * (hw + 0.009), 2.08, z), 0.0)
	for off: float in [-0.34, 0.34]:
		k.lit_glass()
		k.box(Vector3(0.046, 0.88, 0.48), Vector3(s * (hw + 0.011), 2.46, z + off), 0.0)
	# 도어 위 노선 색 포인트 띠
	k.livery(2, 0.20, 0.08, 0.08)
	k.box(Vector3(0.042, 0.12, 1.38), Vector3(s * (hw + 0.008), 1.62, z), 0.0)


# ===== 13. emu_head_a : 2000년대 통근 전동차 선두차 (20.0m) =====
# 앞 자동연결기 끝 z = -10.00, 뒤 연결 통로 끝 z = +10.00 -> 총 20.00m
static func emu_head_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var w: float = 2.96
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		for z: float in [-6.80, 6.80]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.2, 0.43)
		k.home()
		k.livery(1, 0.20, 0.15, 0.14)
		k.extrude(MeshKit.body_profile(w, 1.06, 3.82, 0.32, 0.08, 4), 0, 0, 0.5, [[-9.76, 0.94, 0.84, 0.18], [-9.35, 1.0, 1.0, 0.0], [9.82, 1.0, 1.0, 0.0]])
		k.livery(2, 0.20, 0.08, 0.08)
		k.box(Vector3(w + 0.04, 0.30, 19.2), Vector3(0, 1.72, 0.05), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.03, 0.92, 17.6), Vector3(0, 2.48, 0.4), 0.0)
		k.iron()
		k.box(Vector3(0.42, 0.32, 0.42), Vector3(0, BUFFER_Y, -9.79), 0.0)
		k.rubber()
		k.box(Vector3(1.50, 2.25, 0.36), Vector3(0, 2.28, 9.82), 0.0)
		return k

	# 통근형 경량 대차 2개 + 하부 전장품 박스 + 자동연결기(앞 끝 z = -10.00) + 뒤 통로막(뒤 끝 z = +10.00)
	for z: float in [-6.80, 6.80]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.2, 0.43, false)
	k.home()
	k.iron()
	k.box(Vector3(2.74, 0.22, 19.3), Vector3(0, 1.08, 0.05), 0.01)
	# 앞 스커트(배장기) + 샤르펜베르크형 자동연결기(z = -10.00까지 돌출)
	k.paint(Color("#2a2e34"), 0.45, 0.30, 0.30)
	k.box(Vector3(2.78, 0.56, 0.18), Vector3(0, 0.64, -9.62), 0.015)
	k.iron()
	k.box(Vector3(0.32, 0.28, 0.52), Vector3(0, BUFFER_Y, -9.74), 0.02)
	k.steel()
	k.cyl(0.085, 0.12, Vector3(0, BUFFER_Y, -9.94), "z", 8)
	# 하부 견인장치·공기압축기 박스(대차 사이)
	k.paint(Color("#3b3f46"), 0.52, 0.35, 0.40)
	for bz: Array in [[-3.1, 2.4], [0.2, 3.0], [3.4, 2.2]]:
		k.box(Vector3(2.38, 0.54, float(bz[1])), Vector3(0, 0.72, float(bz[0])), 0.025)
	# 뒤쪽 넓은 통근형 연결 통로막(끝 z = +10.00)
	k.rubber()
	k.box(Vector3(1.52, 2.28, 0.34), Vector3(0, 2.28, 9.83), 0.03)
	k.paint(Color("#0c0d0f"), 1.0)
	k.box(Vector3(1.22, 2.04, 0.36), Vector3(0, 2.24, 9.835), 0.0)

	# 앞 선두 운전실 블록(약간 뒤로 기운 실용적 2000년 통근 전동차 페이스, z = -9.76 ~ -7.85)
	k.livery(1, 0.20, 0.14, 0.14)
	var front_p: Array = MeshKit.body_profile(w, 1.08, 3.80, 0.32, 0.08, 6 if lod == 0 else 4)
	k.extrude(front_p, 0, 0, 0.45, [
		[-9.78, 0.96, 0.78, 0.24],
		[-9.64, 0.99, 0.88, 0.13],
		[-9.26, 1.00, 0.985, 0.02],
		[-7.85, 1.00, 1.00, 0.00],
	])
	# 전면 통근 전동차 블랙 페이스 마스크 + 2분할 파노라마 앞유리 + 상단 주황 LED 행선판 + 하단 직사각 헤드/테일라이트
	k.at(Vector3(0, 2.74, -9.68), Vector3(0.28, 0, 0))
	k.paint(Color("#12151a"), 0.16)
	k.box(Vector3(2.68, 1.44, 0.16), Vector3.ZERO, 0.02)
	k.lit_glass()
	k.box(Vector3(2.44, 1.02, 0.20), Vector3(0, -0.08, 0), 0.0)
	k.paint(Color("#14171c"), 0.3)
	k.box(Vector3(0.14, 1.04, 0.22), Vector3(0, -0.08, 0), 0.0)
	# 상단 행선 안내 LED(주황 발광, 이마 앞면에 선명히 노출)
	k.glow(Color("#ffaa22"), 0.85, true)
	k.box(Vector3(1.42, 0.20, 0.10), Vector3(0, 0.56, -0.14), 0.0)
	if lod == 0:
		k.iron()
		for s: float in [-0.55, 0.55]:
			k.tube([Vector3(s, -0.52, -0.12), Vector3(s - 0.14, 0.20, -0.12)], 0.011, 4)
	k.home()
	# 전면 하단 범퍼 띠 + 양쪽 직사각 전조등/후미등 유닛
	k.livery(2, 0.20, 0.08, 0.08)
	k.box(Vector3(2.74, 0.32, 0.10), Vector3(0, 1.62, -9.74), 0.0)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#14171c"), 0.25)
		k.box(Vector3(0.58, 0.24, 0.12), Vector3(s * 0.96, 1.62, -9.76), 0.015)
		k.glow(Color("#f4f8ff"), 0.95, true)
		k.box(Vector3(0.26, 0.13, 0.05), Vector3(s * 1.08, 1.62, -9.82), 0.0)
		k.glow(Color("#ff2820"), 0.48, true)
		k.box(Vector3(0.18, 0.13, 0.05), Vector3(s * 0.80, 1.62, -9.82), 0.0)

	# 객실 본체(z = -7.85 ~ +9.68): 3쌍의 넓은 양개식 통근문 + 깊이 0.16m 큰 통근 창문!
	k.livery(1, 0.20, 0.14, 0.14)
	k.box(Vector3(w, 0.88, 17.54), Vector3(0, 1.52, 0.92), 0.01)
	k.box(Vector3(w, 0.34, 17.54), Vector3(0, 3.16, 0.92), 0.01)
	k.box(Vector3(w, 2.26, 0.16), Vector3(0, 2.20, 9.60), 0.0)
	k.paint(Color("#20262e"), 0.70, 0.0, 0.20)
	k.box(Vector3(w - depth * 2.0, 1.04, 17.30), Vector3(0, 2.48, 0.90), 0.0)

	# 3개 통근문 위치: -5.40, +0.40, +6.20 -> 사이사이 2개의 넓은 창 구획 + 뒤쪽 끝 창
	var emu_wins: Array = [-3.30, -1.70, 2.50, 4.10, 8.20]
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, hw, 1.96, 3.00, -7.85, 9.60, emu_wins, 1.38, Color("#242930"), depth, true, true)
		# 운전실 옆창(z = -8.75) + 승무원 문(z = -7.50)
		k.paint(Color("#14171c"), 0.2)
		k.box(Vector3(0.04, 0.86, 1.04), Vector3(s * (hw + 0.004), 2.58, -8.75), 0.0)
		k.lit_glass()
		k.box(Vector3(0.048, 0.72, 0.88), Vector3(s * (hw + 0.008), 2.58, -8.75), 0.0)
		# 3쌍 양개식 통근 슬라이딩 도어!
		for dz: float in [-5.40, 0.40, 6.20]:
			_emu_door(k, s, hw, dz)
		# 통근 노선 보조색 가로 띠(창 아래 + 처마 아래)
		k.livery(2, 0.20, 0.08, 0.08)
		k.box(Vector3(0.016, 0.26, 18.8), Vector3(s * (hw + 0.005), 1.62, 0.20), 0.0)
		k.box(Vector3(0.016, 0.14, 17.6), Vector3(s * (hw + 0.005), 3.24, 0.85), 0.0)

	# 통근 전동차 지붕(평평한 아치) + 대형 지붕 냉방기 2기 + 전방 무선 안테나
	k.paint(Color("#9aa0a7"), 0.48, 0.28, 0.30)
	k.extrude(MeshKit.arch_profile(w + 0.02, 3.30, 3.36, 3.82, 12 if lod == 0 else 6), -8.00, 9.68, 0.6)
	for z: float in [-2.50, 3.30]:
		k.paint(Color("#d2d6da"), 0.40, 0.25, 0.25)
		k.box(Vector3(1.86, 0.28, 3.25), Vector3(0, 3.92, z), 0.04)
		if lod == 0:
			k.iron()
			k.box(Vector3(1.42, 0.06, 2.70), Vector3(0, 4.07, z), 0.0)
	k.iron()
	k.cyl(0.035, 0.42, Vector3(0, 4.00, -7.85), "y", 6)
	return k


# ===== 14. emu_car_a : 2000년대 통근 전동차 중간차 (팬터그래프 탑재, 20.0m) =====
# 앞뒤 연결 통로 끝 z = ±10.00 -> 총 20.00m
static func emu_car_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var w: float = 2.96
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		for z: float in [-6.80, 6.80]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 2.2, 0.43)
		k.home()
		k.livery(1, 0.20, 0.15, 0.14)
		k.extrude(MeshKit.body_profile(w, 1.06, 3.82, 0.32, 0.08, 4), -9.68, 9.68, 0.5)
		k.livery(2, 0.20, 0.08, 0.08)
		k.box(Vector3(w + 0.04, 0.30, 19.3), Vector3(0, 1.72, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.03, 0.92, 18.0), Vector3(0, 2.48, 0), 0.0)
		for d: float in [-1.0, 1.0]:
			k.rubber()
			k.box(Vector3(1.50, 2.25, 0.34), Vector3(0, 2.28, d * 9.83), 0.0)
		_pantograph(k, -6.90, 3.82, 1.0, false)
		return k

	# 통근형 대차 2개 + 프레임 + 조밀한 동력차 하부 인버터/변압기 + 양끝 통로막(±10.00)
	for z: float in [-6.80, 6.80]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 2.2, 0.43, false)
	k.home()
	k.iron()
	k.box(Vector3(2.74, 0.22, 19.3), Vector3(0, 1.08, 0), 0.01)
	k.paint(Color("#383c42"), 0.52, 0.38, 0.40)
	for bz: Array in [[-3.3, 2.8], [0.0, 3.2], [3.3, 2.8]]:
		k.box(Vector3(2.44, 0.58, float(bz[1])), Vector3(0, 0.72, float(bz[0])), 0.025)
	for d: float in [-1.0, 1.0]:
		k.rubber()
		k.box(Vector3(1.52, 2.28, 0.34), Vector3(0, 2.28, d * 9.83), 0.03)
		k.paint(Color("#0c0d0f"), 1.0)
		k.box(Vector3(1.22, 2.04, 0.36), Vector3(0, 2.24, d * 9.835), 0.0)

	# 대칭 객실 본체(z = -9.68 ~ +9.68): 3쌍 양개식 통근문 + 깊이 0.16m 창문 6개!
	k.livery(1, 0.20, 0.14, 0.14)
	k.box(Vector3(w, 0.88, 19.36), Vector3(0, 1.52, 0), 0.01)
	k.box(Vector3(w, 0.34, 19.36), Vector3(0, 3.16, 0), 0.01)
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(w, 2.26, 0.16), Vector3(0, 2.20, d * 9.60), 0.0)
	k.paint(Color("#20262e"), 0.70, 0.0, 0.20)
	k.box(Vector3(w - depth * 2.0, 1.04, 19.04), Vector3(0, 2.48, 0), 0.0)

	# 대칭 문 3쌍(-6.00, 0.0, +6.00) + 창 6개(-8.20, -3.80, -2.20, +2.20, +3.80, +8.20)
	var mid_wins: Array = [-8.20, -3.80, -2.20, 2.20, 3.80, 8.20]
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, hw, 1.96, 3.00, -9.60, 9.60, mid_wins, 1.38, Color("#242930"), depth, true, true)
		for dz: float in [-6.00, 0.0, 6.00]:
			_emu_door(k, s, hw, dz)
		k.livery(2, 0.20, 0.08, 0.08)
		k.box(Vector3(0.016, 0.26, 19.3), Vector3(s * (hw + 0.005), 1.62, 0), 0.0)
		k.box(Vector3(0.016, 0.14, 19.3), Vector3(s * (hw + 0.005), 3.24, 0), 0.0)

	# 지붕 + 싱글암 팬터그래프 1기(동력차 식별 포인트!) + 대형 냉방기 2기 + 고압선
	k.paint(Color("#9aa0a7"), 0.48, 0.28, 0.30)
	k.extrude(MeshKit.arch_profile(w + 0.02, 3.30, 3.36, 3.82, 12 if lod == 0 else 6), -9.68, 9.68, 0.6)
	_pantograph(k, -6.90, 3.82, 1.0, false)
	for z: float in [-1.40, 4.60]:
		k.paint(Color("#d2d6da"), 0.40, 0.25, 0.25)
		k.box(Vector3(1.86, 0.28, 3.25), Vector3(0, 3.92, z), 0.04)
		if lod == 0:
			k.iron()
			k.box(Vector3(1.42, 0.06, 2.70), Vector3(0, 4.07, z), 0.0)
	if lod == 0:
		k.copper()
		k.tube([Vector3(0.76, 4.00, -6.20), Vector3(0.76, 4.00, 8.80)], 0.018, 5)
	return k


# ===== 화차 공통 하부 프레임 =====
static func _wagon_frame(k: MeshKit, hl: float, bogie_z: float, r: float = 0.45, frame_col: Color = Color("#2a2d31")) -> void:
	for z: float in [-bogie_z, bogie_z]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 1.9, r, false)
	k.home()
	k.paint(frame_col, 0.55, 0.35, 0.55)
	k.box(Vector3(0.68, 0.30, hl * 2.0 - 0.16), Vector3(0, 1.00, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, 0.26, hl * 2.0 - 0.10), Vector3(s * 1.28, 1.08, 0), 0.0)
	_buffer_beam(k, -hl, -1.0, frame_col)
	_buffer_beam(k, hl, 1.0, frame_col)
	if k.lod == 0:
		k.iron()
		k.cyl(0.16, 0.90, Vector3(0.58, 0.78, 0.30), "z", 8)
		k.tube([Vector3(-0.58, 0.72, -hl + 0.3), Vector3(-0.58, 0.72, hl - 0.3)], 0.024, 4)


# ===== 15. caboose_a : 차장차 (중앙 전망대 큐폴라형, 9.0m) =====
# 양쪽 완충기 끝 z = ±4.50 (빔 z = ±3.94) -> 총 9.00m
static func caboose_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 3.94
	var w: float = 2.80
	var hw: float = w * 0.5
	var depth: float = 0.16
	if lod == 2:
		_wagon_frame(k, hl, 2.42, 0.45, Color("#26282c"))
		k.livery(1, 0.34, 0.05, 0.30)
		k.box(Vector3(w, 2.12, 6.08), Vector3(0, 2.28, 0), 0.0)
		k.box(Vector3(2.44, 0.96, 2.48), Vector3(0, 3.86, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(w + 0.03, 0.66, 3.8), Vector3(0, 2.52, 0), 0.0)
		k.box(Vector3(2.48, 0.48, 1.8), Vector3(0, 3.92, 0), 0.0)
		k.paint(Color("#2f3236"), 0.65, 0.2, 0.5)
		k.box(Vector3(w + 0.16, 0.18, 7.60), Vector3(0, 3.44, 0), 0.0)
		k.box(Vector3(2.68, 0.16, 2.76), Vector3(0, 4.42, 0), 0.0)
		return k

	_wagon_frame(k, hl, 2.42, 0.45, Color("#26282c"))
	# 전체 데크 바닥(양쪽 개방 베란다 포함, z = -3.90 ~ +3.90)
	k.wood(Color("#5d4732"))
	k.box(Vector3(2.74, 0.08, 7.78), Vector3(0, 1.24, 0), 0.0)
	# 하부 공구함
	k.iron()
	k.box(Vector3(0.76, 0.42, 1.25), Vector3(-0.78, 0.80, -0.35), 0.0)

	# 본체 차장실(z = -3.02 ~ +3.02): 창 아래/위 + 안쪽 코어(깊이 0.16m 확보)
	k.livery(1, 0.32, 0.05, 0.28)
	k.box(Vector3(w, 0.86, 6.04), Vector3(0, 1.71, 0), 0.012)
	k.box(Vector3(w, 0.34, 6.04), Vector3(0, 3.13, 0), 0.012)
	k.paint(Color("#2c2218"), 0.72, 0.0, 0.25)
	k.box(Vector3(w - depth * 2.0, 0.84, 5.76), Vector3(0, 2.55, 0), 0.0)
	for d: float in [-1.0, 1.0]:
		# 앞·뒤 끝 벽 + 중앙 출입문 + 문 창
		k.livery(1, 0.32, 0.05, 0.28)
		k.box(Vector3(w, 2.04, 0.16), Vector3(0, 2.28, d * 2.94), 0.0)
		k.livery(1, 0.34, 0.05, 0.30, 0.86)
		k.box(Vector3(0.76, 1.88, 0.05), Vector3(0, 2.22, d * 3.04), 0.0)
		k.lit_glass()
		k.box(Vector3(0.46, 0.62, 0.06), Vector3(0, 2.66, d * 3.05), 0.0)

	# 양쪽 측면 깊이 0.16m 창문 2개 + 보조색 띠 + 베란다 계단·난간·끝 사다리
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, hw, 2.14, 2.96, -3.02, 3.02, [-1.52, 1.52], 0.92, Color("#d4ccb8"), depth, true, true, Color.WHITE, true)
		k.livery(2, 0.30, 0.05, 0.18)
		k.box(Vector3(0.016, 0.14, 6.00), Vector3(s * (hw + 0.005), 1.86, 0), 0.0)
		# 양끝 베란다 승강 계단
		for d: float in [-1.0, 1.0]:
			k.iron()
			for i: int in range(3):
				k.box(Vector3(0.28, 0.032, 0.74), Vector3(s * 1.24, 0.44 + 0.32 * float(i), d * 3.48), 0.0)
	# 베란다 안전 난간 + 뒤쪽 수동 제동 핸들 + 지붕 사다리
	k.paint(Color("#e0b224"), 0.38, 0.25, 0.25)
	for d: float in [-1.0, 1.0]:
		if lod == 0:
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 1.32, 1.26, d * 3.86), Vector3(s * 1.32, 2.28, d * 3.86)], 0.020, 5)
				k.tube([Vector3(s * 0.42, 1.26, d * 3.86), Vector3(s * 0.42, 2.28, d * 3.86)], 0.020, 5)
				k.tube([Vector3(s * 0.42, 2.26, d * 3.86), Vector3(s * 1.32, 2.26, d * 3.86)], 0.020, 5)
				k.tube([Vector3(s * 1.32, 2.26, d * 3.86), Vector3(s * 1.32, 2.26, d * 3.02)], 0.018, 5)
			# 지붕 등반 사다리(한쪽 모서리)
			k.steel()
			for lx: float in [0.68, 1.06]:
				k.tube([Vector3(lx, 1.28, d * 3.12), Vector3(lx, 3.68, d * 3.12)], 0.016, 4)
			for i: int in range(7):
				k.tube([Vector3(0.68, 1.50 + 0.32 * float(i), d * 3.12), Vector3(1.06, 1.50 + 0.32 * float(i), d * 3.12)], 0.013, 4)
		else:
			k.box(Vector3(2.64, 0.05, 0.05), Vector3(0, 2.26, d * 3.86), 0.0)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(0.05, 1.0, 0.05), Vector3(s * 1.30, 1.76, d * 3.86), 0.0)
	# 수동 브레이크 휠(뒤 베란다)
	if lod == 0:
		k.iron()
		k.cyl(0.024, 1.20, Vector3(-0.75, 1.84, 3.82), "y", 6)
		k.lathe([[2.44, 0.22], [2.47, 0.22]], Vector3(-0.75, 0, 3.82), "y", 12)

	# 메인 아치 지붕(베란다 위까지 처마 연장 z = -3.86 ~ +3.86) + 지붕 보행판 + 난로 연통
	k.paint(Color("#2f3236"), 0.62, 0.22, 0.48)
	k.extrude(MeshKit.arch_profile(w + 0.18, 3.28, 3.34, 3.68, 12 if lod == 0 else 6), -3.86, 3.86, 0.55)
	k.wood(Color("#6b543c"))
	k.box(Vector3(0.56, 0.04, 7.62), Vector3(0, 3.70, 0), 0.0)
	# 난로 굴뚝(차장실 난방용, 앞쪽)
	k.iron()
	k.cyl(0.095, 0.72, Vector3(-0.76, 3.92, -2.05), "y", 10 if lod == 0 else 6)
	k.cone(0.16, 0.04, 0.10, Vector3(-0.76, 4.32, -2.05), "y", 10 if lod == 0 else 6)

	# 중앙 전망대 큐폴라(cupola, z = -1.24 ~ +1.24, y = 3.56 ~ 4.40, 사방 전망창!)
	var cw: float = 2.48
	var chw: float = cw * 0.5
	k.livery(1, 0.32, 0.05, 0.28)
	k.box(Vector3(cw, 0.26, 2.48), Vector3(0, 3.66, 0), 0.0)
	k.box(Vector3(cw, 0.18, 2.48), Vector3(0, 4.30, 0), 0.0)
	k.paint(Color("#2c2218"), 0.72, 0.0, 0.25)
	k.box(Vector3(cw - 0.30, 0.46, 2.18), Vector3(0, 4.00, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		_window_bay(k, s, chw, 3.78, 4.22, -1.24, 1.24, [-0.52, 0.52], 0.76, Color("#d4ccb8"), 0.15, true, true)
	# 큐폴라 앞·뒤 전망창(열차 지붕 너머를 감시하는 핵심 디테일!)
	for d: float in [-1.0, 1.0]:
		k.livery(1, 0.32, 0.05, 0.28)
		k.box(Vector3(0.24, 0.46, 0.15), Vector3(-1.12, 4.00, d * 1.16), 0.0)
		k.box(Vector3(0.24, 0.46, 0.15), Vector3(1.12, 4.00, d * 1.16), 0.0)
		k.box(Vector3(0.14, 0.46, 0.15), Vector3(0, 4.00, d * 1.16), 0.0)
		for sx: float in [-0.54, 0.54]:
			k.paint(Color("#d4ccb8"), 0.35, 0.4, 0.2)
			k.box(Vector3(0.86, 0.44, 0.06), Vector3(sx, 4.00, d * 1.18), 0.0)
			k.lit_glass()
			k.box(Vector3(0.76, 0.36, 0.03), Vector3(sx, 4.00, d * 1.12), 0.0)
	# 큐폴라 아치 지붕
	k.paint(Color("#2f3236"), 0.62, 0.22, 0.48)
	k.extrude(MeshKit.arch_profile(cw + 0.24, 4.38, 4.42, 4.64, 10 if lod == 0 else 6), -1.42, 1.42, 0.55)
	# 뒤쪽 모서리 빨강 후미 표지등(야간 시인성)
	for s: float in [-1.0, 1.0]:
		_lamp(k, Vector3(s * 1.32, 3.20, 3.16), 1.0, 0.085, Color("#ff3020"), 0.65, true)
	return k


# ===== 16. wagon_crane_a : 보선용 기중기차 (12.0m) =====
# 양쪽 완충기 끝 z = ±6.00 (빔 z = ±5.44), 지브 붐 끝도 z >= -5.85 안에 수용 -> 총 12.00m
static func wagon_crane_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 5.44
	if lod == 2:
		_wagon_frame(k, hl, 3.60, 0.46, Color("#2b2e33"))
		k.paint(Color("#363a40"), 0.55, 0.35, 0.50)
		k.box(Vector3(2.80, 0.22, hl * 2.0 - 0.2), Vector3(0, 1.28, 0), 0.0)
		k.livery(1, 0.35, 0.1, 0.30)
		k.box(Vector3(2.54, 1.88, 3.30), Vector3(0, 2.48, 2.15), 0.0)
		k.paint(Color("#d6a31e"), 0.45, 0.25, 0.35)
		k.at(Vector3(0, 3.40, -2.05), Vector3(0.32, 0, 0))
		k.box(Vector3(0.72, 0.56, 7.20), Vector3.ZERO, 0.0)
		k.home()
		return k

	_wagon_frame(k, hl, 3.60, 0.46, Color("#2b2e33"))
	# 중장비 평판 데크 + 4개 모서리 아우트리거(지지 잭 하우징) + 공구함 + 붐 받침대
	k.paint(Color("#363a40"), 0.55, 0.35, 0.50)
	k.box(Vector3(2.82, 0.20, hl * 2.0 - 0.14), Vector3(0, 1.28, 0), 0.015)
	# 아우트리거 4기(노랑-검정 보선 안전 도색)
	for d: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			k.paint(Color("#d6a31e"), 0.45, 0.25, 0.35)
			k.box(Vector3(0.42, 0.36, 0.42), Vector3(s * 1.24, 1.12, d * 4.92), 0.0)
			k.iron()
			k.cyl(0.09, 0.52, Vector3(s * 1.32, 0.84, d * 4.92), "y", 8 if lod == 0 else 5)
			k.box(Vector3(0.26, 0.06, 0.26), Vector3(s * 1.32, 0.58, d * 4.92), 0.0)
	# 앞쪽 데크 공구함 & 예비 침목/레일 거치대
	k.paint(Color("#4c5157"), 0.55, 0.3, 0.45)
	k.box(Vector3(2.15, 0.52, 1.40), Vector3(0, 1.64, -3.65), 0.015)
	k.paint(Color("#d6a31e"), 0.42, 0.2, 0.3)
	k.box(Vector3(1.10, 0.14, 0.28), Vector3(0, 1.46, -4.85), 0.0)
	for s: float in [-0.46, 0.46]:
		k.box(Vector3(0.14, 1.40, 0.18), Vector3(s, 2.08, -4.85), 0.0)

	# 원형 선회 턴테이블(z = +1.75) + 회전식 기중기 기계실·운전실(z = +0.45 ~ +3.95)
	k.iron()
	k.cyl(1.16, 0.26, Vector3(0, 1.50, 1.75), "y", 18 if lod == 0 else 8)
	# 기계실 본체 + 뒤쪽 무거운 주철 평형추(counterweight)
	k.livery(1, 0.32, 0.10, 0.30)
	k.box(Vector3(2.58, 1.76, 2.95), Vector3(0, 2.52, 2.02), 0.025)
	# 뒤 평형추(둥글게 돌출된 중량 블록 + 노랑 경계 띠)
	k.paint(Color("#25282c"), 0.55, 0.45, 0.55)
	k.extrude(MeshKit.body_profile(2.54, 1.64, 3.22, 0.30, 0.12, 5 if lod == 0 else 3), 3.45, 4.18, 0.5)
	k.paint(Color("#e0ae1e"), 0.42, 0.2, 0.25)
	k.box(Vector3(2.58, 0.24, 0.08), Vector3(0, 2.15, 4.18), 0.0)
	# 측면 안전 줄무늬 + 기관실 루버 + 앞쪽 돌출 운전실 창(오른쪽 전방 주시!)
	for s: float in [-1.0, 1.0]:
		k.livery(2, 0.32, 0.10, 0.20)
		k.box(Vector3(0.018, 0.26, 2.90), Vector3(s * 1.30, 2.06, 2.02), 0.0)
		RailCars.louver(k, Vector3(s * 1.30, 2.74, 2.58), s, 1.24, 0.72)
	# 운전실 전면 & 측면 큰 유리창(작업자 시야 확보)
	k.paint(Color("#1d2024"), 0.4)
	k.box(Vector3(0.96, 1.12, 0.12), Vector3(0.76, 2.74, 0.54), 0.0)
	k.lit_glass()
	k.box(Vector3(0.82, 0.94, 0.14), Vector3(0.76, 2.74, 0.53), 0.0)
	k.paint(Color("#1d2024"), 0.4)
	k.box(Vector3(0.10, 0.96, 1.06), Vector3(1.28, 2.74, 1.12), 0.0)
	k.lit_glass()
	k.box(Vector3(0.12, 0.80, 0.90), Vector3(1.29, 2.74, 1.12), 0.0)
	# 기계실 지붕: 배기관 + 주황 경광등 + 윈치 도르래 탑(A-프레임)
	k.iron()
	k.cyl(0.11, 0.58, Vector3(-0.62, 3.68, 2.80), "y", 10 if lod == 0 else 6)
	k.glow(Color("#ff9618"), 0.88, false)
	k.cyl(0.09, 0.18, Vector3(0.78, 3.50, 1.15), "y", 8 if lod == 0 else 5)
	k.steel()
	for s: float in [-0.52, 0.52]:
		k.tube([Vector3(s, 3.40, 2.45), Vector3(s * 0.75, 4.22, 1.15), Vector3(s, 3.40, 0.65)], 0.045, 5)
	k.cyl(0.16, 0.86, Vector3(0, 4.22, 1.15), "x", 10 if lod == 0 else 6)

	# 경사 격자 트러스 지브 붐(z=+0.70, y=2.15 -> 앞끝 z=-5.50, y=4.60, 길이 약 6.65m!)
	var boom_len: float = 6.65
	var boom_mid := Vector3(0.0, 3.36, -2.40)
	var boom_pitch: float = 0.37  # 앞(-Z)이 위로 들리는 각도
	k.at(boom_mid, Vector3(boom_pitch, 0, 0))
	k.paint(Color("#d8a41e"), 0.40, 0.25, 0.30)
	if lod == 0:
		# 4개 주 골조(트러스 메인 빔)
		for sx: float in [-0.36, 0.36]:
			for sy: float in [-0.28, 0.28]:
				k.box(Vector3(0.085, 0.085, boom_len), Vector3(sx, sy, 0), 0.0)
		# 트러스 수직·대각 보강재(기중기 특유의 공학적 실루엣!)
		var bays: int = 8
		var dz: float = boom_len / float(bays)
		for i: int in range(bays + 1):
			var zc: float = -boom_len * 0.5 + dz * float(i)
			k.box(Vector3(0.76, 0.06, 0.06), Vector3(0, 0.28, zc), 0.0)
			k.box(Vector3(0.76, 0.06, 0.06), Vector3(0, -0.28, zc), 0.0)
			for sx: float in [-0.36, 0.36]:
				k.box(Vector3(0.055, 0.56, 0.055), Vector3(sx, 0, zc), 0.0)
			if i < bays:
				var zm: float = zc + dz * 0.5
				var diag_len: float = sqrt(dz * dz + 0.56 * 0.56)
				var ang: float = atan2(0.56, dz) * (1.0 if i % 2 == 0 else -1.0)
				for sx: float in [-0.36, 0.36]:
					var keep: Transform3D = k.xf
					k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, ang), Vector3(sx, 0, zm))
					k.box(Vector3(0.045, 0.045, diag_len), Vector3.ZERO, 0.0)
					k.xf = keep
	else:
		# LOD 1: 단순 경량 트러스 빔
		for sx: float in [-0.34, 0.34]:
			k.box(Vector3(0.10, 0.52, boom_len), Vector3(sx, 0, 0), 0.0)
		for zc: float in [-3.1, 0.0, 3.1]:
			k.box(Vector3(0.72, 0.08, 0.10), Vector3(0, 0.24, zc), 0.0)
	# 붐 끝 도르래(시브) + 작업등
	k.iron()
	k.cyl(0.28, 0.16, Vector3(0, 0.0, -boom_len * 0.5 - 0.04), "x", 12 if lod == 0 else 6)
	k.glow(Color("#fff4d0"), 0.85, true)
	k.box(Vector3(0.24, 0.14, 0.08), Vector3(0, -0.34, -boom_len * 0.5 + 0.35), 0.0)
	k.home()

	# 붐 지지 와이어 로프 + 매달린 훅 블록과 갈고리(z = -5.50 아래 공중에 매달림)
	var tip_pos := Vector3(0, 4.58, -5.52)
	if lod == 0:
		k.steel()
		for sx: float in [-0.24, 0.24]:
			k.tube([Vector3(sx, 4.22, 1.15), tip_pos + Vector3(sx, 0.12, 0.10)], 0.018, 4)
		k.tube([tip_pos + Vector3(-0.08, -0.10, 0), Vector3(-0.08, 2.70, -5.52)], 0.016, 4)
		k.tube([tip_pos + Vector3(0.08, -0.10, 0), Vector3(0.08, 2.70, -5.52)], 0.016, 4)
	# 노랑-검정 도르래 훅 블록 + 강철 갈고리
	k.paint(Color("#e2b01e"), 0.40, 0.25, 0.25)
	k.box(Vector3(0.32, 0.46, 0.34), Vector3(0, 2.50, -5.52), 0.015)
	if lod == 0:
		k.paint(Color("#1d1f22"), 0.5, 0.4, 0.3)
		k.box(Vector3(0.34, 0.12, 0.36), Vector3(0, 2.50, -5.52), 0.0)
		k.iron()
		k.tube([
			Vector3(0, 2.26, -5.52),
			Vector3(0, 2.02, -5.52),
			Vector3(0, 1.90, -5.66),
			Vector3(0, 1.98, -5.80),
			Vector3(0, 2.12, -5.76),
		], 0.042, 6)
	return k


# ===== 17. wagon_log_a : 통나무 평판차 (대형 원목 전용, 13.6m) =====
# 양쪽 완충기 끝 z = ±6.80 (빔 z = ±6.24) -> 총 13.60m
static func wagon_log_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 6.24
	if lod == 2:
		_wagon_frame(k, hl, 4.30, 0.46, Color("#2c2f34"))
		k.paint(Color("#c45b1c"), 0.48, 0.25, 0.40)
		for d: float in [-1.0, 1.0]:
			k.box(Vector3(2.74, 2.10, 0.18), Vector3(0, 2.34, d * 5.88), 0.0)
		k.paint(Color("#47301e"), 0.90, 0.0, 0.50)
		k.box(Vector3(2.38, 1.56, 11.4), Vector3(0, 2.12, 0), 0.0)
		return k

	_wagon_frame(k, hl, 4.30, 0.46, Color("#2c2f34"))
	# 튼튼한 철골 목재 데크 + 양끝 원목 밀림 방지용 높은 철제 격벽(bulkhead)!
	k.wood(Color("#5e4732"))
	k.box(Vector3(2.68, 0.07, hl * 2.0 - 0.16), Vector3(0, 1.24, 0), 0.0)
	# 양끝 강철 격벽(주황-빨강 산업용 방호벽) + 대각 지지대
	for d: float in [-1.0, 1.0]:
		var bz: float = d * 5.92
		k.livery(1, 0.46, 0.20, 0.45, 0.85)
		k.box(Vector3(2.74, 2.22, 0.12), Vector3(0, 2.38, bz), 0.01)
		k.iron()
		for sx: float in [-1.24, -0.46, 0.46, 1.24]:
			k.box(Vector3(0.10, 2.26, 0.18), Vector3(sx, 2.38, bz + d * 0.04), 0.0)
		for sy: float in [1.75, 2.40, 3.05]:
			k.box(Vector3(2.78, 0.09, 0.16), Vector3(0, sy, bz + d * 0.04), 0.0)

	# 6쌍의 굵은 황색/주황 강철 원목 지지 기둥(스탠션 벙크) + 하부 침목 빔 + 결속 쇠사슬
	var bunk_zs: Array = [-4.60, -2.76, -0.92, 0.92, 2.76, 4.60]
	for bz: float in bunk_zs:
		k.iron()
		k.box(Vector3(2.74, 0.18, 0.22), Vector3(0, 1.36, bz), 0.0)
		k.paint(Color("#d98218"), 0.42, 0.25, 0.35)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.11, 2.16, 0.13), Vector3(s * 1.33, 2.42, bz), 0.0)
			k.box(Vector3(0.16, 0.34, 0.18), Vector3(s * 1.26, 1.48, bz), 0.0)
		# 결속 쇠사슬/스트랩(양쪽 기둥을 감싸며 통나무 더미를 단단히 묶음)
		if lod == 0 and (absf(bz) > 2.0 and absf(bz) < 4.0):
			k.iron()
			k.tube([
				Vector3(-1.33, 2.35, bz),
				Vector3(-1.12, 3.05, bz),
				Vector3(0.0, 3.36, bz),
				Vector3(1.12, 3.05, bz),
				Vector3(1.33, 2.35, bz),
			], 0.024, 5)

	# 길고 굵은 원목 통나무 다발(길이 ~11.2m, 피라미드 적재 + 자연스러운 나무껍질 색감 + 밝은 절단면!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var rows: Array = [
		[1.68, [-0.94, -0.47, 0.0, 0.47, 0.94]],
		[2.12, [-0.92, -0.46, 0.0, 0.46, 0.92]],
		[2.54, [-0.72, -0.24, 0.24, 0.72]],
		[2.94, [-0.48, 0.0, 0.48]],
	]
	var log_segs: int = 10 if lod == 0 else 5
	for row: Array in rows:
		var ry: float = float(row[0])
		for lx: float in row[1]:
			var r0: float = rng.randf_range(0.20, 0.235)
			var r1: float = r0 * rng.randf_range(0.86, 0.96)
			var ln: float = rng.randf_range(10.8, 11.45)
			var z_off: float = rng.randf_range(-0.14, 0.14)
			var bark := Color("#3b2618").lerp(Color("#5a3d27"), rng.randf())
			k.paint(bark, 0.92, 0.0, 0.50)
			k.lathe([[-ln * 0.5, r0], [ln * 0.5, r1]], Vector3(lx + rng.randf_range(-0.02, 0.02), ry + rng.randf_range(-0.02, 0.02), z_off), "z", log_segs, 0.7, lod > 0)
			if lod == 0:
				# 연한 목재 나이테 절단면(앞·뒤 끝)
				k.paint(Color("#d2ac78").lerp(Color("#e2c496"), rng.randf()), 0.82, 0.0, 0.15)
				k.cyl(r0 * 0.94, 0.03, Vector3(lx, ry, z_off - ln * 0.5), "z", log_segs)
				k.cyl(r1 * 0.94, 0.03, Vector3(lx, ry, z_off + ln * 0.5), "z", log_segs)
	return k


# 자동차 운반차 적재용 경량 컬러 승용차(약 4.1m, LOD 0 약 160 tris -> 8대 적재해도 예산 여유!)
static func _cargo_car(k: MeshKit, p: Vector3, color: Color) -> void:
	var keep: Transform3D = k.xf
	k.xf = Transform3D(Basis.IDENTITY, p)
	# 차체 하부 + 캐빈(각진 모던 소형 세단/해치백)
	k.paint(color, 0.22, 0.12, 0.06)
	k.box(Vector3(1.66, 0.54, 3.96), Vector3(0, 0.56, 0), 0.0)
	k.box(Vector3(1.50, 0.52, 2.02), Vector3(0, 1.06, 0.22), 0.0)
	# 앞·뒤 경사 유리 + 옆유리 + 전조등/후미등
	k.glass()
	k.box(Vector3(1.52, 0.40, 1.88), Vector3(0, 1.05, 0.22), 0.0)
	k.box(Vector3(1.38, 0.40, 2.06), Vector3(0, 1.05, 0.22), 0.0)
	if k.lod == 0:
		k.paint(Color("#e8eef4"), 0.2)
		k.box(Vector3(1.48, 0.12, 0.04), Vector3(0, 0.62, -1.98), 0.0)
		k.paint(Color("#b8241c"), 0.25)
		k.box(Vector3(1.48, 0.12, 0.04), Vector3(0, 0.62, 1.98), 0.0)
		# 바퀴 4개
		for s: float in [-1.0, 1.0]:
			for wz: float in [-1.24, 1.24]:
				k.rubber()
				k.cyl(0.30, 0.20, Vector3(s * 0.78, 0.30, wz), "x", 8)
				k.bright_steel()
				k.cyl(0.16, 0.22, Vector3(s * 0.78, 0.30, wz), "x", 6)
	k.xf = keep


# ===== 18. wagon_car_a : 이층 자동차 운반차 (장대형 20.4m, 승용차 8대 적재) =====
# 양쪽 완충기 끝 z = ±10.20 (빔 z = ±9.64) -> 총 20.40m
static func wagon_car_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hl: float = 9.64
	var car_cols: Array = [
		Color("#b83228"), Color("#2c688e"), Color("#dedad0"), Color("#39784e"),
		Color("#d49626"), Color("#4b525c"), Color("#28487a"), Color("#c25224"),
	]
	if lod == 2:
		for z: float in [-7.15, 7.15]:
			k.at(Vector3(0, 0, z))
			_bogie(k, 1.9, 0.42)
		k.home()
		_buffer_beam(k, -hl, -1.0, Color("#2c2f34"))
		_buffer_beam(k, hl, 1.0, Color("#2c2f34"))
		k.livery(1, 0.42, 0.25, 0.35)
		k.box(Vector3(2.86, 0.18, hl * 2.0 - 0.2), Vector3(0, 1.12, 0), 0.0)
		k.box(Vector3(2.86, 0.14, hl * 2.0 - 0.4), Vector3(0, 2.74, 0), 0.0)
		for i: int in range(4):
			var cz: float = -6.75 + 4.50 * float(i)
			k.paint(car_cols[i], 0.25, 0.1, 0.1)
			k.box(Vector3(1.66, 1.18, 3.85), Vector3(0, 1.82, cz), 0.0)
			k.paint(car_cols[i + 4], 0.25, 0.1, 0.1)
			k.box(Vector3(1.66, 1.18, 3.85), Vector3(0, 3.44, cz), 0.0)
		return k

	# 저상 소형 바퀴 대차 2개(r = 0.42m로 이층 높이 여유 확보!) + 양끝 완충기(총 20.40m)
	for z: float in [-7.15, 7.15]:
		k.at(Vector3(0, 0, z))
		_bogie(k, 1.9, 0.42, false)
	k.home()
	_buffer_beam(k, -hl, -1.0, Color("#2c2f34"))
	_buffer_beam(k, hl, 1.0, Color("#2c2f34"))

	# 1층 저상 차대 프레임 & 바닥 데크(y = 1.12m) + 2층 데크(y = 2.74m) + 양끝 경사 도하판(로딩 램프)
	k.paint(Color("#2e3238"), 0.52, 0.38, 0.48)
	k.box(Vector3(2.80, 0.18, hl * 2.0 - 0.12), Vector3(0, 1.08, 0), 0.0)
	k.steel()
	for sx: float in [-0.74, 0.74]:
		k.box(Vector3(0.56, 0.06, hl * 2.0 - 0.24), Vector3(sx, 1.19, 0), 0.0)
		k.box(Vector3(0.56, 0.08, hl * 2.0 - 0.44), Vector3(sx, 2.74, 0), 0.0)
	# 2층 가로 보(cross beams) & 측면 트러스 프레임(livery 1)
	k.livery(1, 0.40, 0.25, 0.35)
	for s: float in [-1.0, 1.0]:
		var xs: float = s * 1.40
		# 하부·중간·상부 세로 빔(이층 철골 케이지)
		k.box(Vector3(0.10, 0.22, hl * 2.0 - 0.14), Vector3(xs, 1.18, 0), 0.0)
		k.box(Vector3(0.10, 0.18, hl * 2.0 - 0.30), Vector3(xs, 2.74, 0), 0.0)
		k.box(Vector3(0.08, 0.10, hl * 2.0 - 0.40), Vector3(xs, 3.68, 0), 0.0)
		# 측면 안전 가드레일(1층·2층 차체 보호 바)
		k.livery(2, 0.38, 0.20, 0.25)
		k.box(Vector3(0.05, 0.08, hl * 2.0 - 0.40), Vector3(xs + s * 0.02, 1.88, 0), 0.0)
		k.box(Vector3(0.05, 0.08, hl * 2.0 - 0.40), Vector3(xs + s * 0.02, 3.30, 0), 0.0)
		# 7쌍의 수직 강철 기둥(z = -9.15 ~ +9.15)
		k.livery(1, 0.40, 0.25, 0.35)
		var post_zs: Array = [-9.15, -6.10, -3.05, 0.0, 3.05, 6.10, 9.15]
		for pz: float in post_zs:
			k.box(Vector3(0.11, 2.66, 0.14), Vector3(xs, 2.42, pz), 0.0)
		# 대각 보강 트러스(양끝과 중앙, LOD 0)
		if lod == 0:
			for dz: float in [-7.62, -1.52, 1.52, 7.62]:
				k.at(Vector3(xs, 1.94, dz), Vector3(0.46 * (1.0 if dz > 0.0 else -1.0), 0, 0))
				k.box(Vector3(0.06, 0.08, 3.25), Vector3.ZERO, 0.0)
				k.home()
	# 2층 가로 빔(기둥 위치마다) + 양끝 로딩 브릿지 램프(접힌/고정 도하판)
	k.iron()
	for pz: float in [-9.15, -6.10, -3.05, 0.0, 3.05, 6.10, 9.15]:
		k.box(Vector3(2.74, 0.12, 0.14), Vector3(0, 2.68, pz), 0.0)
	for d: float in [-1.0, 1.0]:
		k.paint(Color("#d8a41e"), 0.45, 0.25, 0.35)
		k.box(Vector3(2.40, 0.06, 0.48), Vector3(0, 1.24, d * 9.35), 0.0)
		k.box(Vector3(2.40, 0.06, 0.44), Vector3(0, 2.78, d * 9.30), 0.0)

	# 1층 4대 + 2층 4대 = 총 8대 컬러 신차 적재!
	for i: int in range(4):
		var cz: float = -6.75 + 4.50 * float(i)
		_cargo_car(k, Vector3(0, 1.22, cz), car_cols[i])
		_cargo_car(k, Vector3(0, 2.78, cz), car_cols[i + 4])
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
	return [
		"steam_loco_b", "steam_tender_b", "steam_tank_a",
		"diesel_loco_b", "diesel_loco_c",
		"electric_loco_b", "electric_loco_c",
		"coach_1950_b", "coach_1950_c", "coach_1975_b",
		"coach_2000_a", "coach_2000_b",
		"emu_head_a", "emu_car_a",
		"caboose_a", "wagon_crane_a", "wagon_log_a", "wagon_car_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"steam_loco_b": return steam_loco_b(lod)
		"steam_tender_b": return steam_tender_b(lod)
		"steam_tank_a": return steam_tank_a(lod)
		"diesel_loco_b": return diesel_loco_b(lod)
		"diesel_loco_c": return diesel_loco_c(lod)
		"electric_loco_b": return electric_loco_b(lod)
		"electric_loco_c": return electric_loco_c(lod)
		"coach_1950_b": return coach_1950_b(lod)
		"coach_1950_c": return coach_1950_c(lod)
		"coach_1975_b": return coach_1975_b(lod)
		"coach_2000_a": return coach_2000_a(lod)
		"coach_2000_b": return coach_2000_b(lod)
		"emu_head_a": return emu_head_a(lod)
		"emu_car_a": return emu_car_a(lod)
		"caboose_a": return caboose_a(lod)
		"wagon_crane_a": return wagon_crane_a(lod)
		"wagon_log_a": return wagon_log_a(lod)
		"wagon_car_a": return wagon_car_a(lod)
	return MeshKit.new(lod)
