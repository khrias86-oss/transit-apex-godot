extends RefCounted

# 2020년대 에코·파라메트릭 고층·연구소 및 도시 소품 (16종):
# eco (a, b, c), tower (a, b, c), lab (a, b),
# park_a, park_b, plaza_a, construction_a, lamp_1950, lamp_2000, bench, tree_street

const B := preload("res://scripts/models/building_models.gd")


static func names() -> Array:
	return [
		"b2020_eco_a", "b2020_eco_b", "b2020_eco_c",
		"b2020_tower_a", "b2020_tower_b", "b2020_tower_c",
		"b2020_lab_a", "b2020_lab_b",
		"park_a", "park_b", "plaza_a", "construction_a",
		"lamp_1950", "lamp_2000", "bench", "tree_street"
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b2020_eco_a": return _eco_a(lod)
		"b2020_eco_b": return _eco_b(lod)
		"b2020_eco_c": return _eco_c(lod)
		"b2020_tower_a": return _tower_a(lod)
		"b2020_tower_b": return _tower_b(lod)
		"b2020_tower_c": return _tower_c(lod)
		"b2020_lab_a": return _lab_a(lod)
		"b2020_lab_b": return _lab_b(lod)
		"park_a": return _park_a(lod)
		"park_b": return _park_b(lod)
		"plaza_a": return _plaza_a(lod)
		"construction_a": return _construction_a(lod)
		"lamp_1950": return _lamp_1950(lod)
		"lamp_2000": return _lamp_2000(lod)
		"bench": return _bench(lod)
		"tree_street": return _tree_street(lod)
	return null


# ===== 2020 에코 주거 12층 A: 수직 숲 테라스 + 목재 소핏 + 옥상 정원 파고라·태양광 =====
static func _eco_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.2, 11.4, 10.6, 4.2, B.TIMBER_WARM, B.TIMBER_CEDAR, 3, 1.8)
	var fh: float = 3.10
	# 2~12층 백색 콘크리트·목재·청록 유리 주거 타워 (11개 층)
	B.curtain_wall_block(k, Vector2(0.0, 0.2), 10.6, 9.8, 4.20, 11, fh, 5, 4, B.TIMBER_CEDAR, B.STUCCO_WHITE, 3, 2401, {
		"fin_proj": 0.18, "fin_w": 0.15, "spandrel_h": 0.65, "lit_ratio": 0.42, "metal": 0.10
	})
	# 엇갈린 캔틸레버 녹지 테라스 발코니 (층마다 돌출 방향을 번갈아 나무·화단 배치!)
	if lod < 2:
		var step_f: int = 1 if lod == 0 else 2
		for f: int in range(0, 11, step_f):
			var fy: float = 4.20 + float(f) * fh
			var alt: float = -1.0 if f % 2 == 0 else 1.0
			# 목재 밑면 + 흰색 콘크리트 화단 테두리
			k.paint(B.TIMBER_CEDAR, 0.72, 0.0, 0.16)
			k.box(Vector3(6.8, 0.16, 1.85), Vector3(alt * 2.1, fy + 0.08, -5.55), 0.0)
			k.paint(B.STUCCO_WHITE, 0.65, 0.0, 0.18)
			k.box(Vector3(6.8, 0.52, 0.72), Vector3(alt * 2.1, fy + 0.42, -6.10), 0.0)
			# 테라스 화단 흙 & 관목/작은 나무
			k.paint(B.FOLIAGE_B if f % 2 == 0 else B.FOLIAGE_A, 0.90, 0.0, 0.14)
			if lod == 0:
				B.bush(k, Vector3(alt * 3.8, fy + 0.65, -6.05), 0.75, 2410 + f, B.FOLIAGE_B)
				B.bush(k, Vector3(alt * 1.2, fy + 0.65, -6.05), 0.65, 2420 + f, B.FOLIAGE_A)
			else:
				k.box(Vector3(5.8, 0.65, 0.62), Vector3(alt * 2.1, fy + 0.92, -6.05), 0.0)
			# 측면 작은 녹지 발코니
			k.paint(B.STUCCO_WHITE, 0.65, 0.0, 0.18)
			k.box(Vector3(1.45, 0.48, 5.4), Vector3(alt * 5.95, fy + 0.34, 0.4), 0.0)
			if lod == 0:
				B.bush(k, Vector3(alt * 6.0, fy + 0.58, 0.4), 0.68, 2430 + f, B.FOLIAGE_A)
	# 옥상 정원(Rooftop Garden): 잔디 데크 + 목재 파고라 + 나무 3그루 + 태양광 패널
	var top_y: float = 4.20 + 11.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.2, 10.6, 9.8, top_y, 1.05, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.LAWN_GREEN)
	B.tree_organic(k, Vector3(-3.0, top_y + 0.16, -2.2), 4.8, 1.65, 2441, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(3.2, top_y + 0.16, -1.8), 4.4, 1.55, 2442, B.FOLIAGE_A, B.FOLIAGE_B)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, 2.4), Vector3(4.6, 2.8, 3.6), B.TIMBER_WARM, B.STUCCO_WHITE)
	if lod < 2:
		# 태양광 패널 어레이 (남향 경사, 진한 남청색 반사판)
		var spkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0.0, top_y + 3.35, 2.4))
		k.paint(Color("#162c48"), 0.12, 0.55, 0.05)
		k.box(Vector3(4.2, 0.10, 2.8), Vector3.ZERO, 0.0)
		k.xf = spkeep
	return k


# ===== 2020 에코 주거 12층 B: 계단식 녹지 테라스(Cascading Green Terraces) 아파트 =====
static func _eco_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.2, 12.6, 12.2, 3.8, B.STUCCO_WHITE, B.TIMBER_WARM, 3, 1.5)
	var fh: float = 3.05
	# 뒤(+Z)로 갈수록 계단처럼 높아지는 4단 녹지 테라스 (3층씩 4단 = 12층!)
	var tiers: Array = [
		[3, 12.4, 11.8, 0.2],
		[3, 12.2, 9.0, 1.6],
		[3, 12.0, 6.4, 2.9],
		[3, 11.8, 4.2, 4.0]
	]
	var cur_y: float = 3.80
	for ti: int in range(tiers.size()):
		var fl: int = int(tiers[ti][0])
		var tw: float = float(tiers[ti][1])
		var td: float = float(tiers[ti][2])
		var tz: float = float(tiers[ti][3])
		B.curtain_wall_block(k, Vector2(0.0, tz), tw, td, cur_y, fl, fh, 5, maxi(2, int(td / 2.5)), B.TIMBER_CEDAR, B.STUCCO_WHITE, 3, 2450 + ti * 7, {
			"fin_proj": 0.20, "fin_w": 0.14, "spandrel_h": 0.68, "lit_ratio": 0.42, "metal": 0.15
		})
		cur_y += float(fl) * fh
		B.flat_roof_parapet(k, 0.0, tz, tw, td, cur_y, 0.85, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.LAWN_GREEN)
		# 각 계단 앞쪽 녹지 정원 나무/관목
		if ti < 3:
			var edge_z: float = tz - td * 0.5 + 1.1
			B.tree_organic(k, Vector3(-3.8 if ti % 2 == 0 else 3.8, cur_y + 0.16, edge_z), 3.8, 1.35, 2460 + ti, B.FOLIAGE_B, B.FOLIAGE_A)
			B.bush(k, Vector3(0.0, cur_y + 0.16, edge_z), 0.72, 2465 + ti, B.FOLIAGE_A)
			B.bush(k, Vector3(3.6 if ti % 2 == 0 else -3.6, cur_y + 0.16, edge_z), 0.68, 2470 + ti, B.FOLIAGE_B)
	# 최상단 태양광 지붕
	B.tree_organic(k, Vector3(-3.2, cur_y + 0.16, 4.0), 4.0, 1.4, 2479, B.FOLIAGE_A, B.FOLIAGE_B)
	B.rooftop_penthouse(k, Vector3(2.4, cur_y + 0.16, 4.2), Vector3(3.8, 2.4, 2.6), B.TIMBER_WARM, B.STUCCO_WHITE)
	return k


# ===== 2020 에코 주거 10층 C: 매스 팀버(목조 하이브리드) 외골격 + 공중 스카이가든 =====
static func _eco_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.2, 11.4, 4.2, B.TIMBER_WARM, B.TIMBER_CEDAR, 3, 1.8)
	var fh: float = 3.15
	# 하부 5층 + 중앙 스카이가든 + 상부 4층 (총 10층)
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.0, 11.2, 4.20, 5, fh, 5, 4, B.TIMBER_CEDAR, B.TIMBER_WARM, 3, 2481, {
		"fin_proj": 0.24, "fin_w": 0.22, "spandrel_h": 0.72, "lit_ratio": 0.44, "metal": 0.05
	})
	var ym: float = 4.20 + 5.0 * fh
	# 6층 전체 개방 스카이가든 + 목재 기둥
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.15)
	k.box(Vector3(11.8, 0.36, 11.0), Vector3(0.0, ym + 0.18, 0.0), 0.0)
	B.set_glass(k, true, 3, 0.28)
	k.box(Vector3(7.6, 4.2, 7.2), Vector3(0.0, ym + 2.3, 0.6), 0.0)
	k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.20)
	for sx: float in [-5.6, 5.6]:
		for sz: float in [-5.2, 5.2]:
			k.box(Vector3(0.55, 4.6, 0.55), Vector3(sx, ym + 2.3, sz), 0.0)
	B.tree_organic(k, Vector3(-3.2, ym + 0.36, -3.4), 3.8, 1.35, 2485, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(3.2, ym + 0.36, -3.4), 3.6, 1.25, 2486, B.FOLIAGE_A, B.FOLIAGE_B)
	# 상부 4층
	var yu: float = ym + 4.6
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 11.4, 10.6, yu, 4, fh, 5, 4, B.TIMBER_CEDAR, B.TIMBER_WARM, 3, 2489, {
		"fin_proj": 0.24, "fin_w": 0.22, "spandrel_h": 0.72, "lit_ratio": 0.46, "metal": 0.05
	})
	var top_y: float = yu + 4.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.0, 11.4, 10.6, top_y, 0.95, B.TIMBER_WARM, B.STUCCO_WHITE, B.LAWN_GREEN)
	B.tree_organic(k, Vector3(-2.8, top_y + 0.16, -2.0), 4.6, 1.6, 2491, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(2.8, top_y + 0.16, 2.0), 4.4, 1.5, 2492, B.FOLIAGE_A, B.FOLIAGE_B)
	return k


# ===== 파라메트릭 비틀림/곡면 단면 생성 도우미 =====
static func _rounded_sq_ring(w: float, d: float, y: float, rot_y: float, offset_xz: Vector2, corner_r: float, per_corner: int) -> Array:
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	var cr: float = minf(corner_r, minf(hw, hd) * 0.45)
	var pts2: Array = []
	var corners: Array = [
		[hw - cr, -hd + cr, -PI * 0.5],
		[hw - cr, hd - cr, 0.0],
		[-hw + cr, hd - cr, PI * 0.5],
		[-hw + cr, -hd + cr, PI]
	]
	for c: Array in corners:
		for i: int in range(per_corner + 1):
			var a: float = float(c[2]) + PI * 0.5 * float(i) / float(per_corner)
			pts2.append(Vector2(float(c[0]) + cos(a) * cr, float(c[1]) + sin(a) * cr))
	var out: Array = []
	var cs: float = cos(rot_y)
	var sn: float = sin(rot_y)
	for p: Vector2 in pts2:
		var rx: float = p.x * cs - p.y * sn + offset_xz.x
		var rz: float = p.x * sn + p.y * cs + offset_xz.y
		out.append(Vector3(rx, y, rz))
	return out


# ===== 2020 비틀린 유리 타워 40층 A (높이 약 138m): 90도 나선 비틀림 loft + 나선 강철 핀 + 발광 크라운 =====
static func _tower_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.78, 0.0, 0.24)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.0, 12.0, 6.2, B.TRIM_ALUM, B.TRIM_ALUM, 3, 1.8)
	var floors: int = 40
	var fh: float = 3.30
	var y0: float = 6.20
	var h_tot: float = float(floors) * fh
	var steps: int = 20 if lod == 0 else (10 if lod == 1 else 5)
	var pc: int = 3 if lod == 0 else (2 if lod == 1 else 1)

	# 1. 연속 90도 나선 비틀림 유리 본체 (loft)
	var glass_rings: Array = []
	for s: int in range(steps + 1):
		var t: float = float(s) / float(steps)
		var y: float = y0 + t * h_tot
		var ang: float = t * PI * 0.5
		var w: float = lerpf(11.6, 8.6, pow(t, 1.25))
		var d: float = lerpf(9.4, 6.8, pow(t, 1.25))
		glass_rings.append(_rounded_sq_ring(w, d, y, ang, Vector2.ZERO, 1.15, pc))
	B.set_glass(k, false, 3)
	k.loft(glass_rings, true, true, true, 0.45)

	# 2. 층별 비틀림 수평 알루미늄 슬래브 띠 + 야간 발광 오피스 밴드
	if lod < 2:
		var f_step: int = 1 if lod == 0 else 4
		for f: int in range(0, floors, f_step):
			var t: float = float(f) / float(floors)
			var fy: float = y0 + float(f) * fh
			var ang: float = t * PI * 0.5
			var w: float = lerpf(11.8, 8.8, pow(t, 1.25))
			var d: float = lerpf(9.6, 7.0, pow(t, 1.25))
			# 비틀린 수평 슬래브 링
			var r_a: Array = _rounded_sq_ring(w + 0.16, d + 0.16, fy, ang, Vector2.ZERO, 1.15, 2 if lod == 0 else 1)
			var r_b: Array = _rounded_sq_ring(w + 0.16, d + 0.16, fy + 0.52, ang, Vector2.ZERO, 1.15, 2 if lod == 0 else 1)
			k.paint(B.TRIM_ALUM, 0.28, 0.85, 0.12)
			k.loft([r_a, r_b], true, false, false, 0.4)
			# 군데군데 야간 점등 오피스 층 띠
			if B.office_lit(2501, f, 0, 0.42):
				var t_mid: float = (float(f) + 0.5) / float(floors)
				var ang_m: float = t_mid * PI * 0.5
				var gw: float = lerpf(11.68, 8.68, pow(t_mid, 1.25))
				var gd: float = lerpf(9.48, 6.88, pow(t_mid, 1.25))
				var lg0: Array = _rounded_sq_ring(gw, gd, fy + 0.62, ang_m, Vector2.ZERO, 1.15, 2 if lod == 0 else 1)
				var lg1: Array = _rounded_sq_ring(gw, gd, fy + fh - 0.18, ang_m, Vector2.ZERO, 1.15, 2 if lod == 0 else 1)
				B.set_glass(k, true, 3, 0.26)
				k.loft([lg0, lg1], true, false, false, 0.4)

		# 3. 4개 모서리를 따라 하늘로 휘감겨 올라가는 나선형 강철 외골격 리브!
		if lod == 0:
			var corner_angles: Array = [0.65, PI - 0.65, PI + 0.65, TAU - 0.65]
			k.bright_steel()
			for ca: float in corner_angles:
				var pts: Array = []
				for s: int in range(21):
					var t: float = float(s) / 20.0
					var y: float = y0 + t * h_tot
					var ang: float = t * PI * 0.5
					var w: float = lerpf(11.8, 8.8, pow(t, 1.25)) * 0.5
					var d: float = lerpf(9.6, 7.0, pow(t, 1.25)) * 0.5
					var lx: float = cos(ca) * w
					var lz: float = sin(ca) * d
					pts.append(Vector3(lx * cos(ang) - lz * sin(ang), y, lx * sin(ang) + lz * cos(ang)))
				k.tube(pts, 0.24, 6)
	else:
		# LOD 2 야간 점등 띠 3개
		for b: int in range(3):
			var t: float = 0.22 + float(b) * 0.28
			var y: float = y0 + t * h_tot
			var ang: float = t * PI * 0.5
			var w: float = lerpf(11.8, 8.8, pow(t, 1.25))
			var d: float = lerpf(9.6, 7.0, pow(t, 1.25))
			B.set_glass(k, true, 3, 0.25)
			k.loft([_rounded_sq_ring(w, d, y, ang, Vector2.ZERO, 1.1, 1), _rounded_sq_ring(w, d, y + 6.5, ang, Vector2.ZERO, 1.1, 1)], true, false, false, 0.4)

	# 4. 꼭대기 발광 크라운 링 + 경사 유리 핀
	var top_y: float = y0 + h_tot
	var cr0: Array = _rounded_sq_ring(8.8, 7.0, top_y, PI * 0.5, Vector2.ZERO, 1.1, pc)
	var cr1: Array = _rounded_sq_ring(8.8, 7.0, top_y + 1.2, PI * 0.5, Vector2.ZERO, 1.1, pc)
	k.glow(Color("#8ce8ff"), 0.85, true)
	k.loft([cr0, cr1], true, true, true, 0.4)
	k.bright_steel()
	k.cone(0.32, 0.04, 14.0, Vector3(0.0, top_y + 1.2 + 7.0, 0.0), "y", 8 if lod == 0 else 5)
	k.glow(Color("#ff3028"), 0.94, true)
	k.ball(0.30, Vector3(0.0, top_y + 15.3, 0.0), 6)
	return k


# ===== 2020 휘어진 유리 타워 40층 B (높이 약 134m): S자 곡선 유선형 타원 loft + 흰 수평 리본 + 개방 크라운 =====
static func _tower_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.78, 0.0, 0.24)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.2, 10.8, 6.0, B.STUCCO_WHITE, B.TRIM_ALUM, 1, 1.8)
	var floors: int = 39
	var fh: float = 3.28
	var y0: float = 6.0
	var h_tot: float = float(floors) * fh
	var steps: int = 20 if lod == 0 else (10 if lod == 1 else 5)
	var segs: int = 20 if lod == 0 else (12 if lod == 1 else 8)

	# 부드럽게 S자로 휘어지며 위로 좁아지는 타원형 본체 (loft)
	var rings: Array = []
	for s: int in range(steps + 1):
		var t: float = float(s) / float(steps)
		var y: float = y0 + t * h_tot
		var shift_x: float = sin(t * PI * 1.15) * 1.45
		var shift_z: float = -sin(t * PI) * 0.95
		var rx: float = lerpf(5.8, 3.6, pow(t, 1.35)) * (1.0 + 0.10 * sin(t * PI))
		var rz: float = lerpf(5.0, 2.8, pow(t, 1.35))
		var ring: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			ring.append(Vector3(shift_x + cos(a) * rx, y, shift_z + sin(a) * rz))
		rings.append(ring)
	B.set_glass(k, false, 1)
	k.loft(rings, true, true, true, 0.65)

	# 층별 흰색 유선형 알루미늄 수평 리본 + 야간 발광 띠
	if lod < 2:
		var f_step: int = 1 if lod == 0 else 4
		for f: int in range(0, floors, f_step):
			var t: float = float(f) / float(floors)
			var fy: float = y0 + float(f) * fh
			var sx: float = sin(t * PI * 1.15) * 1.45
			var sz: float = -sin(t * PI) * 0.95
			var rx: float = lerpf(5.96, 3.76, pow(t, 1.35)) * (1.0 + 0.10 * sin(t * PI))
			var rz: float = lerpf(5.16, 2.96, pow(t, 1.35))
			var r0: Array = []
			var r1: Array = []
			for i: int in range(segs):
				var a: float = TAU * float(i) / float(segs)
				r0.append(Vector3(sx + cos(a) * rx, fy, sz + sin(a) * rz))
				r1.append(Vector3(sx + cos(a) * rx, fy + 0.56, sz + sin(a) * rz))
			k.paint(B.STUCCO_WHITE, 0.35, 0.45, 0.10)
			k.loft([r0, r1], true, false, false, 0.65)
			if B.office_lit(2511, f, 1, 0.42):
				var gr0: Array = []
				var gr1: Array = []
				for i: int in range(segs):
					var a: float = TAU * float(i) / float(segs)
					gr0.append(Vector3(sx + cos(a) * (rx - 0.10), fy + 0.64, sz + sin(a) * (rz - 0.10)))
					gr1.append(Vector3(sx + cos(a) * (rx - 0.10), fy + fh - 0.14, sz + sin(a) * (rz - 0.10)))
				B.set_glass(k, true, 1, 0.26)
				k.loft([gr0, gr1], true, false, false, 0.65)

	# 꼭대기 발광 할로 링 + 유선형 경사 핀
	var top_y: float = y0 + h_tot
	var tsx: float = sin(PI * 1.15) * 1.45
	var hr0: Array = []
	var hr1: Array = []
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		hr0.append(Vector3(tsx + cos(a) * 3.85, top_y, sin(a) * 3.05))
		hr1.append(Vector3(tsx + cos(a) * 3.85, top_y + 1.4, sin(a) * 3.05))
	k.glow(Color("#a8e6ff"), 0.85, true)
	k.loft([hr0, hr1], true, true, true, 0.65)
	return k


# ===== 2020 파라메트릭 유리 타워 38층 C (높이 약 128m): 비틀린 3각-모따기 프리즘 + 외골격 리브 =====
static func _tower_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.78, 0.0, 0.24)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.0, 12.0, 5.8, B.TRIM_DARK, B.TRIM_ALUM, 1, 1.7)
	var floors: int = 37
	var fh: float = 3.25
	var y0: float = 5.8
	var h_tot: float = float(floors) * fh
	var steps: int = 18 if lod == 0 else (9 if lod == 1 else 5)

	# 6각(모따기 삼각형) 단면이 60도 회전하며 가늘어지는 파라메트릭 실루엣
	var rings: Array = []
	for s: int in range(steps + 1):
		var t: float = float(s) / float(steps)
		var y: float = y0 + t * h_tot
		var ang: float = t * PI / 3.0
		var rad: float = lerpf(6.5, 4.1, pow(t, 1.15))
		var ring: Array = []
		for i: int in range(6):
			var a: float = ang + float(i) * (TAU / 6.0) + (0.14 if i % 2 == 0 else -0.14)
			ring.append(Vector3(cos(a) * rad, y, sin(a) * rad))
		rings.append(ring)
	B.set_glass(k, false, 1)
	k.loft(rings, true, true, true, 0.35)

	if lod < 2:
		var f_step: int = 1 if lod == 0 else 4
		for f: int in range(0, floors, f_step):
			var t: float = float(f) / float(floors)
			var fy: float = y0 + float(f) * fh
			var ang: float = t * PI / 3.0
			var rad: float = lerpf(6.62, 4.22, pow(t, 1.15))
			var r0: Array = []
			var r1: Array = []
			for i: int in range(6):
				var a: float = ang + float(i) * (TAU / 6.0) + (0.14 if i % 2 == 0 else -0.14)
				r0.append(Vector3(cos(a) * rad, fy, sin(a) * rad))
				r1.append(Vector3(cos(a) * rad, fy + 0.50, sin(a) * rad))
			k.paint(B.TRIM_DARK, 0.34, 0.82, 0.14)
			k.loft([r0, r1], true, false, false, 0.35)
			if B.office_lit(2521, f, 2, 0.40):
				var gr0: Array = []
				var gr1: Array = []
				for i: int in range(6):
					var a: float = ang + float(i) * (TAU / 6.0) + (0.14 if i % 2 == 0 else -0.14)
					gr0.append(Vector3(cos(a) * (rad - 0.06), fy + 0.58, sin(a) * (rad - 0.06)))
					gr1.append(Vector3(cos(a) * (rad - 0.06), fy + fh - 0.12, sin(a) * (rad - 0.06)))
				B.set_glass(k, true, 1, 0.25)
				k.loft([gr0, gr1], true, false, false, 0.35)
		if lod == 0:
			# 6개 능선을 따라 휘감아 오르는 밝은 강철 외골격 리브
			k.bright_steel()
			for i: int in range(6):
				var pts: Array = []
				for s: int in range(19):
					var t: float = float(s) / 18.0
					var y: float = y0 + t * h_tot
					var ang: float = t * PI / 3.0
					var rad: float = lerpf(6.66, 4.26, pow(t, 1.15))
					var a: float = ang + float(i) * (TAU / 6.0) + (0.14 if i % 2 == 0 else -0.14)
					pts.append(Vector3(cos(a) * rad, y, sin(a) * rad))
				k.tube(pts, 0.20, 5)
	var top_y: float = y0 + h_tot
	k.glow(Color("#ffdf94"), 0.82, true)
	k.cyl(4.15, 0.85, Vector3(0.0, top_y + 0.42, 0.0), "y", 6)
	k.bright_steel()
	k.cone(0.38, 0.04, 15.0, Vector3(0.0, top_y + 0.85 + 7.5, 0.0), "y", 8 if lod == 0 else 5)
	return k


# ===== 2020 연구소 A: 대담한 캔틸레버 화이트·유리 R&D 센터 + 유리 아트리움 돔 + 브리즈솔레이유 루버 =====
static func _lab_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.20)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	# 1층 안쪽 유리 로비 + 경사 V자 구조 기둥
	B.modern_lobby(k, 0.0, 1.2, 10.6, 8.8, 4.4, B.STUCCO_WHITE, B.TRIM_ALUM, 3, 1.8)
	# 2~4층 앞으로 크게 뻗은 캔틸레버 화이트 알루미늄·유리 연구동 (높이 15m)
	B.curtain_wall_block(k, Vector2(0.0, -0.2), 12.8, 12.0, 4.40, 3, 3.65, 6, 5, B.STUCCO_WHITE, B.STUCCO_WHITE, 3, 2551, {
		"fin_proj": 0.34, "fin_w": 0.14, "spandrel_h": 0.82, "lit_ratio": 0.56, "metal": 0.45
	})
	# 전면 캔틸레버 하부 경사 V-기둥 2쌍
	if lod < 2:
		k.paint(B.STUCCO_WHITE, 0.42, 0.25, 0.14)
		for sx: float in [-4.2, 4.2]:
			k.tube([Vector3(sx, 0.16, -4.6), Vector3(sx - 0.65, 4.45, -5.6)], 0.26, 8 if lod == 0 else 5)
			k.tube([Vector3(sx, 0.16, -4.6), Vector3(sx + 0.65, 4.45, -5.6)], 0.26, 8 if lod == 0 else 5)
	var top_y: float = 4.40 + 3.0 * 3.65
	# 상단 돌출 흰 윙 프레임 + 야간 시안 LED 액센트 라인
	k.paint(B.STUCCO_WHITE, 0.38, 0.35, 0.12)
	k.box(Vector3(13.4, 0.72, 12.6), Vector3(0.0, top_y + 0.36, -0.2), 0.04 if lod == 0 else 0.0)
	k.glow(Color("#7ae8ff"), 0.74, true)
	k.box(Vector3(13.5, 0.14, 12.7), Vector3(0.0, top_y + 0.36, -0.2), 0.0)
	# 옥상 유리 바이오/클린룸 돔 + 태양광 패널 + 원통형 연구실 배기 벤트
	B.set_glass(k, true, 3, 0.30)
	k.lathe([[0.0, 3.2], [0.9, 3.0], [1.9, 2.35], [2.6, 1.35], [3.0, 0.1]], Vector3(-2.2, top_y + 0.72, 0.4), "y", 18 if lod == 0 else 8, 0.8)
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.30, 0.82, 0.12)
		k.cyl(3.26, 0.24, Vector3(-2.2, top_y + 0.84, 0.4), "y", 18)
		# 클린룸 스테인리스 배기 스택 3개
		k.bright_steel()
		for dz: float in [-1.8, 0.2, 2.2]:
			k.cyl(0.36, 2.4, Vector3(4.2, top_y + 1.9, dz), "y", 10)
			k.cyl(0.46, 0.18, Vector3(4.2, top_y + 3.1, dz), "y", 10)
	B.rooftop_hvac(k, Vector3(2.4, top_y + 0.72, -3.4), 2.8, 1.25, 1.8)
	return k


# ===== 2020 연구소 B: 쌍둥이 유리 테크 윙 + 공중 유리 브리지 + 곡선 윙 캐노피 =====
static func _lab_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.20)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	# 왼쪽·오른쪽 3층 유리 테크 윙
	for s_i: int in range(2):
		var sx: float = -4.0 if s_i == 0 else 4.0
		B.curtain_wall_block(k, Vector2(sx, 0.2), 4.8, 11.4, 0.16, 3, 3.70, 2, 5, B.TRIM_ALUM, B.STUCCO_WHITE, 3, 2560 + s_i * 11, {
			"fin_proj": 0.22, "fin_w": 0.14, "spandrel_h": 0.78, "lit_ratio": 0.55, "metal": 0.72
		})
	# 중앙 2~3층 공중 유리 브리지 + 하부 진입 광장
	k.paint(B.STUCCO_WHITE, 0.40, 0.35, 0.12)
	k.box(Vector3(3.4, 0.38, 6.2), Vector3(0.0, 4.1, 0.2), 0.0)
	k.box(Vector3(3.4, 0.38, 6.2), Vector3(0.0, 8.2, 0.2), 0.0)
	B.set_glass(k, true, 3, 0.38)
	k.box(Vector3(3.2, 3.7, 5.8), Vector3(0.0, 6.15, 0.2), 0.0)
	# 양쪽 윙을 하나로 잇는 곡선 아치 지붕 윙 캐노피 (arch_profile 압출!)
	k.paint(B.STUCCO_WHITE, 0.36, 0.42, 0.12)
	var wing_p: Array = MeshKit.arch_profile(13.4, 11.25, 11.45, 13.6, 14 if lod == 0 else 7)
	k.extrude(wing_p, -6.0, 6.4, 0.5)
	k.glow(Color("#88ecff"), 0.74, true)
	k.box(Vector3(12.8, 0.18, 0.22), Vector3(0.0, 11.45, -6.02), 0.0)
	B.tree_organic(k, Vector3(0.0, 0.16, -4.8), 3.6, 1.2, 2568, B.FOLIAGE_B, B.FOLIAGE_A)
	return k


# ===== 소품 1: park_a (14m x 14m 동네 공원: 십자 산책로, 목재 파고라, 나무 4그루, 벤치 4개, 1950 가로등 2개) =====
static func _park_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 외곽 화강암 보도블록 연석 + 푸른 잔디밭
	k.paint(B.GRANITE, 0.84, 0.0, 0.30)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.14)
	k.box(Vector3(13.0, 0.20, 13.0), Vector3(0.0, 0.10, 0.0), 0.0)
	# 십자 자갈 산책로 + 중앙 원형 쉼터
	k.paint(B.SANDSTONE, 0.84, 0.0, 0.28)
	k.box(Vector3(2.4, 0.23, 13.4), Vector3(0.0, 0.115, 0.0), 0.0)
	k.box(Vector3(13.4, 0.23, 2.4), Vector3(0.0, 0.115, 0.0), 0.0)
	k.cyl(3.2, 0.24, Vector3(0.0, 0.12, 0.0), "y", 20 if lod == 0 else 10)
	# 중앙 목재 파고라(정자)
	k.paint(B.TIMBER_WARM, 0.76, 0.0, 0.26)
	for sx: float in [-1.75, 1.75]:
		for sz: float in [-1.75, 1.75]:
			k.box(Vector3(0.22, 3.0, 0.22), Vector3(sx, 1.70, sz), 0.0)
	k.box(Vector3(4.2, 0.22, 4.2), Vector3(0.0, 3.22, 0.0), 0.0)
	if lod == 0:
		# 파고라 상단 목재 루버 서까래 7개
		for i: int in range(-3, 4):
			k.box(Vector3(0.12, 0.16, 4.4), Vector3(float(i) * 0.58, 3.40, 0.0), 0.0)
	# 네 모퉁이 풍성한 다층 공원수 4그루
	B.tree_organic(k, Vector3(-4.4, 0.20, -4.4), 7.4, 2.35, 3001, B.FOLIAGE_A, B.FOLIAGE_B)
	B.tree_organic(k, Vector3(4.5, 0.20, -4.2), 6.4, 2.05, 3002, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(-4.2, 0.20, 4.5), 6.8, 2.15, 3003, B.FOLIAGE_A, B.FOLIAGE_B)
	B.tree_organic(k, Vector3(4.4, 0.20, 4.4), 7.8, 2.45, 3004, B.FOLIAGE_B, B.FOLIAGE_A)
	# 관목 화단 + 벤치 4개 + 1950 고전 가로등 2개
	if lod < 2:
		B.bench_unit(k, Vector3(-2.6, 0.22, -1.7), 0.0)
		B.bench_unit(k, Vector3(2.6, 0.22, 1.7), PI)
		if lod == 0:
			B.bench_unit(k, Vector3(-1.7, 0.22, 2.6), PI * 0.5)
			B.bench_unit(k, Vector3(1.7, 0.22, -2.6), -PI * 0.5)
			for p: Vector3 in [Vector3(-5.2, 0.20, -2.0), Vector3(5.2, 0.20, 2.0), Vector3(-2.0, 0.20, 5.2), Vector3(2.0, 0.20, -5.2)]:
				B.bush(k, p, 0.72, int(p.x * 7 + p.z * 3), B.FOLIAGE_B)
	B.lamp_1950_unit(k, Vector3(-1.8, 0.22, -5.2), 0.0, 4.4)
	B.lamp_1950_unit(k, Vector3(1.8, 0.22, 5.2), PI, 4.4)
	return k


# ===== 소품 2: park_b (14m x 14m 정원 공원: 곡선 원형 파빌리온, 방사형 꽃밭·생울타리, 나무 3그루) =====
static func _park_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LIMESTONE, 0.82, 0.0, 0.28)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.14)
	k.box(Vector3(13.0, 0.20, 13.0), Vector3(0.0, 0.10, 0.0), 0.0)
	# 중앙 원형 광장 + 외곽 원형 산책로
	k.paint(B.CONC_WARM, 0.80, 0.0, 0.26)
	k.cyl(4.6, 0.24, Vector3(0.0, 0.12, 0.0), "y", 22 if lod == 0 else 10)
	k.box(Vector3(2.6, 0.23, 13.4), Vector3(0.0, 0.115, 0.0), 0.0)
	# 중앙 8각 정자 파빌리온 (돔형 구리 지붕)
	k.paint(B.TRIM_WHITE, 0.60, 0.0, 0.20)
	var nposts: int = 8 if lod == 0 else 4
	for i: int in range(nposts):
		var a: float = TAU * float(i) / float(nposts)
		k.cyl(0.12, 3.1, Vector3(cos(a) * 2.4, 1.75, sin(a) * 2.4), "y", 8 if lod == 0 else 5)
	k.paint(B.ROOF_COPPER, 0.48, 0.26, 0.24)
	k.cone(2.85, 0.12, 1.85, Vector3(0.0, 3.30 + 0.92, 0.0), "y", 10 if lod == 0 else 6)
	# 꽃밭 (따뜻한 색 점묘 + 낮은 정원 생울타리)
	if lod < 2:
		for sx: float in [-4.5, 4.5]:
			k.paint(B.FOLIAGE_C, 0.90, 0.0, 0.14)
			k.box(Vector3(2.4, 0.52, 6.2), Vector3(sx, 0.44, 0.0), 0.0)
			if lod == 0:
				for iz: int in range(-2, 3):
					k.paint(Color("#c44848") if iz % 2 == 0 else Color("#d4a836"), 0.82, 0.0, 0.08)
					k.ball(0.42, Vector3(sx, 0.78, float(iz) * 1.15), 6, Vector3(1.2, 0.65, 1.2))
	B.tree_organic(k, Vector3(-4.6, 0.20, -4.8), 6.8, 2.15, 3011, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(4.6, 0.20, -4.8), 6.4, 2.0, 3012, B.FOLIAGE_A, B.FOLIAGE_B)
	B.tree_organic(k, Vector3(4.6, 0.20, 4.8), 7.2, 2.25, 3013, B.FOLIAGE_B, B.FOLIAGE_A)
	if lod < 2:
		B.bench_unit(k, Vector3(-4.2, 0.22, 4.6), 0.75)
	B.lamp_2000_unit(k, Vector3(-2.0, 0.22, -5.6), 0.0, 5.2)
	B.lamp_2000_unit(k, Vector3(2.0, 0.22, 5.6), PI, 5.2)
	return k


# ===== 소품 3: plaza_a (14m x 14m 분수 광장: 격자 화강암 바닥 + 3단 조각 분수대 + 물줄기 + 조명등) =====
static func _plaza_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 2색 패턴 화강암 광장 바닥
	k.paint(B.GRANITE, 0.78, 0.0, 0.26)
	k.box(Vector3(13.8, 0.18, 13.8), Vector3(0.0, 0.09, 0.0), 0.0)
	k.paint(B.LIMESTONE, 0.74, 0.0, 0.22)
	k.box(Vector3(12.2, 0.22, 12.2), Vector3(0.0, 0.11, 0.0), 0.0)
	k.paint(B.GRANITE_DARK, 0.76, 0.0, 0.26)
	k.cyl(4.6, 0.26, Vector3(0.0, 0.13, 0.0), "y", 24 if lod == 0 else 10)
	# 중앙 3단 원형 석조 분수대 (lathe 회전체!)
	var segs: int = 24 if lod == 0 else (12 if lod == 1 else 8)
	# 1단 큰 수조 테두리
	k.paint(B.MARBLE, 0.56, 0.0, 0.22)
	k.lathe([
		[0.24, 3.35], [0.95, 3.40], [1.05, 3.55], [1.05, 3.05], [0.85, 3.05], [0.45, 3.00]
	], Vector3.ZERO, "y", segs, 0.5)
	# 수조 안쪽 반짝이는 푸른 수면
	k.paint(B.WATER_BLUE, 0.06, 0.25, 0.0)
	k.cyl(3.04, 0.08, Vector3(0.0, 0.82, 0.0), "y", segs)
	# 중앙 2단·3단 조각 수반 기둥
	k.paint(B.MARBLE, 0.55, 0.0, 0.20)
	k.lathe([
		[0.45, 0.72], [1.45, 0.52], [1.68, 1.75], [1.92, 1.85], [1.95, 1.55], [1.75, 0.45],
		[2.55, 0.36], [2.75, 1.05], [2.95, 1.12], [2.96, 0.88], [2.78, 0.26], [3.35, 0.18], [3.55, 0.04]
	], Vector3.ZERO, "y", segs, 0.6)
	# 분수 물줄기 기둥 + 야간 수중 조명!
	k.glow(Color("#8ce6ff"), 0.52, true)
	k.cyl(2.85, 0.05, Vector3(0.0, 0.84, 0.0), "y", segs)
	if lod < 2:
		k.paint(Color("#c4ecfa"), 0.12, 0.1, 0.0)
		k.cone(0.28, 0.06, 1.35, Vector3(0.0, 4.15, 0.0), "y", 10 if lod == 0 else 6)
		if lod == 0:
			# 물방울 아치 분사 6줄기
			for i: int in range(6):
				var a: float = TAU * float(i) / 6.0
				k.tube([
					Vector3(cos(a) * 0.4, 2.95, sin(a) * 0.4),
					Vector3(cos(a) * 1.45, 3.35, sin(a) * 1.45),
					Vector3(cos(a) * 2.35, 0.85, sin(a) * 2.35)
				], 0.04, 5)
	# 네 모서리 석조 플랜터 + 조경수/관목 + 현대 가로등 4기 + 벤치
	for sx: float in [-5.2, 5.2]:
		for sz: float in [-5.2, 5.2]:
			k.paint(B.MARBLE, 0.65, 0.0, 0.24)
			k.box(Vector3(2.4, 0.65, 2.4), Vector3(sx, 0.48, sz), 0.02 if lod == 0 else 0.0)
			B.bush(k, Vector3(sx, 0.80, sz), 0.82, int(sx * 5 + sz * 9), B.FOLIAGE_B)
	if lod < 2:
		B.bench_unit(k, Vector3(0.0, 0.24, -5.6), 0.0)
		B.bench_unit(k, Vector3(0.0, 0.24, 5.6), PI)
	B.lamp_2000_unit(k, Vector3(-5.6, 0.22, -2.2), -PI * 0.5, 5.2)
	B.lamp_2000_unit(k, Vector3(5.6, 0.22, 2.2), PI * 0.5, 5.2)
	return k


# ===== 소품 4: construction_a (14m x 14m 공사장: 강철 H빔 뼈대 + 콘크리트 코어 + 24m 타워크레인!) =====
static func _construction_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 공사 현장 흙바닥 & 콘크리트 기초 매트
	k.paint(Color("#6b5c48"), 0.94, 0.0, 0.45)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	k.paint(B.CONC_RAW, 0.88, 0.0, 0.46)
	k.box(Vector3(10.8, 0.36, 9.8), Vector3(-0.6, 0.26, 0.6), 0.0)
	# 현장 외곽 안전 가설 울타리(호딩, 노란 안전띠)
	if lod < 2:
		k.paint(B.CONC_MID, 0.72, 0.2, 0.36)
		k.box(Vector3(13.6, 1.75, 0.14), Vector3(0.0, 0.95, 6.75), 0.0)
		k.box(Vector3(0.14, 1.75, 13.6), Vector3(-6.75, 0.95, 0.0), 0.0)
		k.box(Vector3(0.14, 1.75, 13.6), Vector3(6.75, 0.95, 0.0), 0.0)
		k.box(Vector3(6.8, 1.75, 0.14), Vector3(-3.35, 0.95, -6.75), 0.0)
		k.paint(Color("#d4a428"), 0.52, 0.1, 0.2)
		k.box(Vector3(13.7, 0.22, 0.18), Vector3(0.0, 1.48, 6.75), 0.0)
		k.box(Vector3(6.9, 0.22, 0.18), Vector3(-3.35, 1.48, -6.75), 0.0)

	# 1. 콘크리트 코어(승강기 통로) + 4층 강철 철골 뼈대(Steel Skeleton)
	var fh: float = 3.20
	var sk_h: float = 4.0 * fh
	k.paint(B.CONC_MID, 0.86, 0.0, 0.42)
	k.box(Vector3(3.2, sk_h + 2.4, 3.0), Vector3(-1.4, (sk_h + 2.4) * 0.5 + 0.35, 1.2), 0.0)
	# 녹방지 적갈색/회색 강철 기둥 4x3 + 층별 거더 보 + 일부 타설 콘크리트 바닥 슬래브
	var gx: Array = [-5.4, -2.2, 1.0, 4.2]
	var gz: Array = [-3.6, 0.6, 4.8]
	k.paint(Color("#8c3b2b"), 0.55, 0.68, 0.36)
	for px: float in gx:
		for pz: float in gz:
			k.box(Vector3(0.28, sk_h + 1.2, 0.28), Vector3(px, (sk_h + 1.2) * 0.5 + 0.35, pz), 0.0)
	for f: int in range(1, 5):
		var fy: float = 0.35 + float(f) * fh
		k.paint(Color("#8c3b2b"), 0.55, 0.68, 0.36)
		for pz: float in gz:
			k.box(Vector3(9.8, 0.30, 0.22), Vector3(-0.6, fy, pz), 0.0)
		for px: float in gx:
			k.box(Vector3(0.22, 0.30, 8.6), Vector3(px, fy, 0.6), 0.0)
		# 1~2층만 콘크리트 슬래브 타설 완료 상태
		if f <= 2:
			k.paint(B.CONC_LIGHT, 0.85, 0.0, 0.40)
			k.box(Vector3(9.7, 0.20, 8.5), Vector3(-0.6, fy + 0.14, 0.6), 0.0)
	# 대각 가새(Bracing) — LOD 0
	if lod == 0:
		k.steel()
		for f: int in range(3):
			var y0: float = 0.35 + float(f) * fh
			var y1: float = y0 + fh
			k.tube([Vector3(-5.4, y0, -3.6), Vector3(-2.2, y1, -3.6)], 0.06, 5)
			k.tube([Vector3(1.0, y0, -3.6), Vector3(4.2, y1, -3.6)], 0.06, 5)

	# 2. 높이 24m 노란 격자 타워크레인 (Tower Crane — 공사장 핵심 상징!)
	var cr_x: float = 4.6
	var cr_z: float = -3.8
	var mast_h: float = 22.5
	var crane_yel := Color("#d49e1c")
	# 크레인 콘크리트 밸러스트 기초
	k.paint(B.CONC_RAW, 0.86, 0.0, 0.42)
	k.box(Vector3(2.8, 1.0, 2.8), Vector3(cr_x, 0.60, cr_z), 0.0)
	# 수직 격자 마스트 (4개 기둥 + 지그재그 대각 브레이싱)
	k.paint(crane_yel, 0.44, 0.42, 0.25)
	var mw: float = 0.68
	if lod >= 2:
		k.box(Vector3(mw * 2.0, mast_h, mw * 2.0), Vector3(cr_x, 1.0 + mast_h * 0.5, cr_z), 0.0)
	else:
		for sx: float in [-mw, mw]:
			for sz: float in [-mw, mw]:
				k.box(Vector3(0.14, mast_h, 0.14), Vector3(cr_x + sx, 1.0 + mast_h * 0.5, cr_z + sz), 0.0)
		var seg_h: float = 2.2 if lod == 0 else 4.4
		var nsegs: int = int(mast_h / seg_h)
		for i: int in range(nsegs):
			var sy0: float = 1.0 + float(i) * seg_h
			var sy1: float = sy0 + seg_h
			k.box(Vector3(mw * 2.1, 0.09, mw * 2.1), Vector3(cr_x, sy1, cr_z), 0.0)
			if lod == 0:
				for sz: float in [-mw, mw]:
					k.tube([Vector3(cr_x - mw, sy0, cr_z + sz), Vector3(cr_x + mw, sy1, cr_z + sz)], 0.045, 4)
				for sx: float in [-mw, mw]:
					k.tube([Vector3(cr_x + sx, sy0, cr_z - mw), Vector3(cr_x + sx, sy1, cr_z + mw)], 0.045, 4)

	# 상단 선회부 + 운전실 + 긴 수평 지브(Jib, 14m) + 카운터지브 + 콘크리트 카운터웨이트 + 현수 케이블!
	var jib_y: float = 1.0 + mast_h
	var ckeep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, 0.52), Vector3(cr_x, jib_y, cr_z))
	# 운전실 (파란 유리 캐빈)
	k.paint(B.STUCCO_WHITE, 0.45, 0.2, 0.18)
	k.box(Vector3(1.25, 1.65, 1.55), Vector3(1.15, 0.4, -0.4), 0.0)
	B.set_glass(k, true, 1, 0.36)
	k.box(Vector3(1.30, 0.95, 1.15), Vector3(1.15, 0.55, -0.65), 0.0)
	# 상단 삼각 피라미드 탑(Cathead) + 야간 붉은 항공등
	k.paint(crane_yel, 0.44, 0.42, 0.24)
	k.cone(0.95, 0.18, 4.2, Vector3(0.0, 2.1, 0.0), "y", 4)
	k.glow(Color("#ff3028"), 0.95, true)
	k.ball(0.24, Vector3(0.0, 4.35, 0.0), 6)
	# 앞쪽 수평 격자 지브 (z = 0 ~ -13.5) + 뒤쪽 카운터지브 (z = 0 ~ +5.4)
	k.paint(crane_yel, 0.44, 0.42, 0.24)
	if lod >= 2:
		k.box(Vector3(0.9, 1.1, 18.5), Vector3(0.0, 0.65, -4.0), 0.0)
	else:
		# 삼각 단면 붐 (하단 레일 2개 + 상단 레일 1개)
		k.box(Vector3(0.12, 0.12, 18.8), Vector3(-0.48, 0.15, -4.0), 0.0)
		k.box(Vector3(0.12, 0.12, 18.8), Vector3(0.48, 0.15, -4.0), 0.0)
		k.box(Vector3(0.14, 0.14, 18.4), Vector3(0.0, 1.25, -4.0), 0.0)
		if lod == 0:
			for zi: int in range(-6, 3):
				var pz: float = float(zi) * 2.0
				k.tube([Vector3(-0.48, 0.15, pz), Vector3(0.0, 1.25, pz + 1.0)], 0.04, 4)
				k.tube([Vector3(0.48, 0.15, pz), Vector3(0.0, 1.25, pz + 1.0)], 0.04, 4)
	# 콘크리트 카운터웨이트 블록 (뒤쪽 끝)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.40)
	k.box(Vector3(1.65, 1.35, 2.2), Vector3(0.0, 0.75, 4.4), 0.02 if lod == 0 else 0.0)
	# 현수 지지 케이블 (Cathead -> 앞지브 / 카운터지브)
	k.steel()
	k.tube([Vector3(0.0, 4.0, 0.0), Vector3(0.0, 1.25, -11.8)], 0.045, 5)
	k.tube([Vector3(0.0, 4.0, 0.0), Vector3(0.0, 1.25, 4.8)], 0.045, 5)
	# 트롤리 + 내려온 와이어 로프 + 매달린 강철 빔 (역동적인 현장 디테일!)
	if lod < 2:
		k.iron()
		k.box(Vector3(0.85, 0.32, 0.95), Vector3(0.0, -0.05, -8.5), 0.0)
		k.tube([Vector3(0.0, -0.15, -8.5), Vector3(0.0, -6.2, -8.5)], 0.032, 5)
		k.paint(Color("#8c3b2b"), 0.55, 0.68, 0.32)
		k.box(Vector3(3.4, 0.28, 0.24), Vector3(0.0, -6.35, -8.5), 0.0)
	k.xf = ckeep
	return k


# ===== 독립 거리 소품 4종: lamp_1950, lamp_2000, bench, tree_street =====
static func _lamp_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	B.lamp_1950_unit(k, Vector3.ZERO, 0.0, 4.6)
	return k


static func _lamp_2000(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	B.lamp_2000_unit(k, Vector3.ZERO, 0.0, 6.0)
	return k


static func _bench(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	B.bench_unit(k, Vector3.ZERO, 0.0)
	return k


static func _tree_street(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 가로수 화강암 경계석 + 주철 보호 격자판
	k.paint(B.GRANITE, 0.80, 0.0, 0.34)
	k.box(Vector3(1.55, 0.14, 1.55), Vector3(0.0, 0.07, 0.0), 0.02 if lod == 0 else 0.0)
	k.iron()
	k.box(Vector3(1.25, 0.16, 1.25), Vector3(0.0, 0.08, 0.0), 0.0)
	if lod == 0:
		k.paint(Color("#473a2c"), 0.94, 0.0, 0.3)
		k.cyl(0.45, 0.18, Vector3(0.0, 0.09, 0.0), "y", 10)
	B.tree_organic(k, Vector3(0.0, 0.12, 0.0), 7.2, 2.35, 3099, B.FOLIAGE_A, B.FOLIAGE_B)
	return k
