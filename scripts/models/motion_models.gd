class_name MotionModels
extends RefCounted

# 움직이는 소품과 회전체 모형 묶음(P9, 15종).
# 좌표 규약: 단위 미터, 앞은 -Z, 위는 +Y.
# - 회전체 3종(windmill_rotor_a, windturbine_rotor_a, ferris_wheel_a): 원점은 회전축 가운데, 축은 Z축.
# - 들짐승 4종(cow_a, cow_b, sheep_a, horse_a)과 tractor_a, balloon_a: 원점은 바닥(발밑·바퀴·바구니 바닥) 가운데.
# - 새 3종(gull_a, gull_b, crow_a): 원점은 몸 가운데.
# - 배 3종(sailboat_a, fishboat_a, rowboat_a): 원점은 물에 잠기는 선(y = 0) 가운데.

# 원래 모형 좌표에서 회전체가 붙는 자리(m), 회전축 기울기(라디안), 분당 회전수(rpm).
const SPIN: Dictionary = {
	"windmill_a": {
		"part": "windmill_rotor_a",
		"at": Vector3(0.0, 11.99, -1.80),
		"tilt": Vector3.ZERO,
		"rpm": 6.0,
	},
	"windturbine_a": {
		"part": "windturbine_rotor_a",
		"at": Vector3(0.0, 56.20, -3.15),
		"tilt": Vector3.ZERO,
		"rpm": 12.0,
	},
	"ferris_a": {
		"part": "ferris_wheel_a",
		"at": Vector3(0.0, 25.32, 0.0),
		"tilt": Vector3.ZERO,
		"rpm": 0.6,
	},
}

# ===== 공통 자연색 팔레트 (model_pbr.gdshader: rough < 0.55는 매끈한 유기면, rough > 0.93은 양털) =====
const COW_WHITE := Color("#e4ded0")
const COW_DARK := Color("#121417")      # ACES 톤매핑에서 진한 흑갈색 얼룩이 되도록 어둡게 보정
const COW_MUZZLE := Color("#d4a49a")
const COW_UDDER := Color("#dfb2aa")
const COW_HORN := Color("#cfc3a8")
const HOOF_DARK := Color("#1c1714")

const SHEEP_WOOL := Color("#dcd5c3")    # rough 0.95 -> 알갱이 양털 질감
const SHEEP_FACE := Color("#24201d")
const HORSE_COAT := Color("#542a15")    # ACES 보정: 깊은 밤색 갈색 말(Rich Bay)
const HORSE_DARK := Color("#171311")    # 갈기·꼬리·발목·굽
const HORSE_BLAZE := Color("#e2ddd0")

const GULL_WHITE := Color("#e8e6e0")
const GULL_GREY := Color("#838d98")
const GULL_TIP := Color("#121418")
const GULL_BEAK := Color("#d8a024")
const CROW_BLACK := Color("#0c0e13")
const CROW_WING := Color("#11141b")


static func names() -> Array:
	return [
		"windmill_rotor_a",
		"windturbine_rotor_a",
		"ferris_wheel_a",
		"cow_a",
		"cow_b",
		"sheep_a",
		"horse_a",
		"gull_a",
		"gull_b",
		"crow_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"windmill_rotor_a": _windmill_rotor_a(k)
		"windturbine_rotor_a": _windturbine_rotor_a(k)
		"ferris_wheel_a": _ferris_wheel_a(k)
		"cow_a": _cow_a(k)
		"cow_b": _cow_b(k)
		"sheep_a": _sheep_a(k)
		"horse_a": _horse_a(k)
		"gull_a": _gull_a(k)
		"gull_b": _gull_b(k)
		"crow_a": _crow_a(k)
	return k


# ==============================================================================
# 공용 유기체 로프트 도우미
# ==============================================================================

# 매끈한 털/가죽/천 재질 (셰이더의 콘크리트·나무·벽돌 줄눈을 피하도록 rough <= 0.54 유지)
static func _hide(k: MeshKit, col: Color, grime: float = 0.08, rough: float = 0.53) -> void:
	k.paint(col, rough, 0.0, grime)


# 동물 몸통용 비대칭 타원 단면 고리 생성.
# top_pinch: 등줄기를 살짝 모아 척추선 표현, bot_pinch: 배 아래쪽 곡률 조절,
# skew_x/skew_y: 단면 고리를 z축으로 살짝 기울여 얼룩 경계를 유기적으로 만든다.
static func _body_ring(
	cx: float,
	cy: float,
	cz: float,
	rx: float,
	ry_up: float,
	ry_dn: float,
	n: int,
	top_pinch: float = 0.84,
	bot_pinch: float = 0.90,
	skew_x: float = 0.0,
	skew_y: float = 0.0
) -> Array:
	var ring: Array = []
	for j: int in range(n):
		var a: float = TAU * float(j) / float(n)
		var ca: float = cos(a)
		var sa: float = sin(a)
		var ry: float = ry_up if sa >= 0.0 else ry_dn
		var pinch: float = lerpf(1.0, top_pinch if sa >= 0.0 else bot_pinch, absf(sa) * absf(sa))
		var x: float = cx + ca * rx * pinch
		var y: float = cy + sa * ry
		var z: float = cz + ca * skew_x + sa * skew_y
		ring.append(Vector3(x, y, z))
	return ring


# 임의 경로를 따라 단면 고리 배열을 만든다.
# 같은 고리 배열을 조각내어 색을 바꾸면 경계 고리가 완벽히 일치해 틈새나 단차가 생기지 않는다.
# stations: [[Vector3 center, float rx, float ry], ...]
static func _chain_rings(stations: Array, n: int) -> Array:
	var rings: Array = []
	var count: int = stations.size()
	for i: int in range(count):
		var p: Vector3 = stations[i][0]
		var rx: float = float(stations[i][1])
		var ry: float = float(stations[i][2])
		var p_prev: Vector3 = stations[maxi(0, i - 1)][0]
		var p_next: Vector3 = stations[mini(count - 1, i + 1)][0]
		var tang: Vector3 = (p_next - p_prev)
		if tang.length_squared() < 1e-8:
			tang = Vector3.DOWN
		else:
			tang = tang.normalized()
		var side: Vector3 = Vector3.RIGHT
		if absf(tang.dot(side)) > 0.92:
			side = Vector3.FORWARD
		var up_v: Vector3 = side.cross(tang).normalized()
		side = tang.cross(up_v).normalized()
		var ring: Array = []
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			ring.append(p + side * (cos(a) * rx) + up_v * (sin(a) * ry))
		rings.append(ring)
	return rings


# 단일 색상 경로 로프트 편의 함수
static func _chain_loft(k: MeshKit, stations: Array, n: int, cap_a: bool = true, cap_b: bool = true, crease: float = 1.2) -> void:
	k.loft(_chain_rings(stations, n), true, cap_a, cap_b, crease)


# 고리 배열을 여러 색 구간으로 나누어 빈틈없이 로프트한다.
# spans: [[start_idx, end_idx, Color, grime, rough], ...] (경계 인덱스를 공유해야 함)
static func _loft_spans(k: MeshKit, rings: Array, spans: Array, crease: float = 1.2) -> void:
	var last_idx: int = rings.size() - 1
	for sp: Array in spans:
		var i0: int = int(sp[0])
		var i1: int = int(sp[1])
		var col: Color = sp[2]
		var gr: float = float(sp[3]) if sp.size() > 3 else 0.08
		var rg: float = float(sp[4]) if sp.size() > 4 else 0.53
		_hide(k, col, gr, rg)
		var sub: Array = []
		for idx: int in range(i0, i1 + 1):
			sub.append(rings[idx])
		k.loft(sub, true, i0 == 0, i1 == last_idx, crease)


# 부드러운 법선을 유지하면서 면(quad) 단위로 얼룩 색을 입히는 닫힌 고리 로프트.
# 겹치는 조각 없이 z-fighting 0으로 젖소의 비대칭 흑백 무늬를 만든다.
static func _loft_spotted(k: MeshKit, rings: Array, col_base: Color, col_spot: Color, spot_fn: Callable, grime: float = 0.08, rough: float = 0.53, crease: float = 1.25) -> void:
	var rcopy: Array = []
	for r: Array in rings:
		rcopy.append(r.duplicate())
	var m: int = (rcopy[0] as Array).size()
	if MeshKit._outward(rcopy) < 0.0:
		for r: Array in rcopy:
			r.reverse()
	var fn: Array = []
	for ri: int in range(rcopy.size() - 1):
		var row: Array = []
		for j: int in range(m):
			var a: Vector3 = rcopy[ri][j]
			var b: Vector3 = rcopy[ri][(j + 1) % m]
			var c: Vector3 = rcopy[ri + 1][(j + 1) % m]
			var d: Vector3 = rcopy[ri + 1][j]
			var nn: Vector3 = (c - a).cross(b - d)
			row.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.ZERO)
		fn.append(row)
	var cosc: float = cos(crease)
	for ri: int in range(rcopy.size() - 1):
		for j: int in range(m):
			var me: Vector3 = fn[ri][j]
			if me == Vector3.ZERO:
				continue
			var ids: Array = []
			for corner: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				var rk: int = ri + corner[0]
				var rj: int = j + corner[1]
				var vp: Vector3 = rcopy[rk][rj % m]
				_hide(k, col_spot if spot_fn.call(vp) else col_base, grime, rough)
				var n := Vector3.ZERO
				for dk: int in [rk - 1, rk]:
					for dj: int in [rj - 1, rj]:
						if dk < 0 or dk >= fn.size():
							continue
						var jj: int = posmod(dj, m)
						var o: Vector3 = fn[dk][jj]
						if o.dot(me) > cosc:
							n += o
				ids.append(k._vert(vp, n.normalized() if n.length_squared() > 1e-9 else me))
			k._i.append_array([ids[0], ids[1], ids[2], ids[0], ids[2], ids[3]])
	var last: int = rcopy.size() - 1
	var c0: Vector3 = MeshKit._middle(rcopy[0])
	var c1: Vector3 = MeshKit._middle(rcopy[last])
	_hide(k, col_spot if spot_fn.call(c0) else col_base, grime, rough)
	k._cap(rcopy[0], c0 - c1)
	_hide(k, col_spot if spot_fn.call(c1) else col_base, grime, rough)
	k._cap(rcopy[last], c1 - c0)


# 홀스타인 젖소 비대칭 흑백 얼룩 판정 (흰 바탕 55% + 진한 검정 얼룩 45%, 들판에서 한눈에 젖소로 읽힘)
static func _cow_spot_a(p: Vector3) -> bool:
	# 엉덩이 뒤쪽 얼룩
	if Vector3((p.x - 0.08) * 1.1, (p.y - 1.14) * 1.15, (p.z - 0.84) * 1.2).length() < 0.37:
		return true
	# 왼쪽 옆구리 큰 젖소 얼룩
	if Vector3((p.x + 0.24) * 1.0, (p.y - 1.08) * 1.15, (p.z - 0.04) * 1.15).length() < 0.36:
		return true
	# 오른쪽 등·어깨 뒤 얼룩
	if Vector3((p.x - 0.22) * 1.05, (p.y - 1.16) * 1.15, (p.z + 0.10) * 1.2).length() < 0.35:
		return true
	# 목·앞가슴 연결부 검정
	if Vector3(p.x * 1.05, (p.y - 1.14) * 1.0, (p.z + 0.68) * 1.25).length() < 0.36:
		return true
	return false


# ==============================================================================
# 0a. windmill_rotor_a (풍차 4날개 회전체 — 원점 회전축 가운데, 축 Z)
#     SPIN["windmill_a"] 자리 (0, 11.99, -1.80)에 놓으면 기존 windmill_a와 정확히 일치
# ==============================================================================
static func _windmill_rotor_a(k: MeshKit) -> void:
	var blade_len: float = 5.85
	var rust_iron := Color("#5e3c2c")
	var wood_dark := Color("#473423")
	var wood_aged := Color("#6b4f35")
	var sail_linen := Color("#a89d86")

	# LOD 2: <= 120 삼각형 (중심 허브 + X자 4날개 뼈대와 돛)
	if k.lod >= 2:
		k.paint(rust_iron, 0.62, 0.55, 0.56)
		k.box(Vector3(0.46, 0.46, 0.90), Vector3(0.0, 0.0, 0.12), 0.0)
		for i: int in range(4):
			var ang: float = PI * 0.25 + float(i) * (PI * 0.5)
			var bk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3(0.0, 0.0, -0.10))
			k.paint(sail_linen, 0.88, 0.0, 0.45)
			k.box(Vector3(1.06, blade_len * 0.86, 0.08), Vector3(0.42, blade_len * 0.54, 0.02), 0.0)
			k.xf = bk
		return

	# 주축 + 철제 허브 캡 (뒤쪽 목재 하우징까지 +0.54m 이어짐)
	k.paint(rust_iron, 0.62, 0.55, 0.56)
	k.cyl(0.28, 0.78, Vector3(0.0, 0.0, 0.15), "z", 10 if k.lod == 0 else 6)
	k.paint(wood_dark, 0.82, 0.0, 0.52)
	k.cone(0.30, 0.12, 0.36, Vector3(0.0, 0.0, -0.32), "z", 8 if k.lod == 0 else 6)

	for i: int in range(4):
		var ang: float = PI * 0.25 + float(i) * (PI * 0.5)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3(0.0, 0.0, -0.10))
		# 주 날개 뼈대(stock)
		k.paint(wood_dark, 0.82, 0.0, 0.52)
		k.box(Vector3(0.18, blade_len, 0.16), Vector3(0.0, blade_len * 0.5, 0.0), 0.0)
		# 날개 천(돛) — 바랜 린넨 베이지, 바람 받도록 0.18rad 비틀림
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, 0.18), Vector3(0.54, blade_len * 0.56, 0.04))
		k.paint(sail_linen, 0.88, 0.0, 0.45)
		k.box(Vector3(0.96, blade_len * 0.76, 0.045), Vector3.ZERO, 0.0)
		if k.lod == 0:
			# 나무 격자 프레임 (가로 살 8개 + 세로 테두리 2개)
			k.paint(wood_aged, 0.84, 0.0, 0.50)
			k.box(Vector3(0.06, blade_len * 0.78, 0.08), Vector3(0.48, 0.0, 0.02), 0.0)
			k.box(Vector3(0.06, blade_len * 0.78, 0.08), Vector3(-0.04, 0.0, 0.02), 0.0)
			for r: int in range(8):
				var ry: float = -blade_len * 0.38 + float(r) * (blade_len * 0.76 / 7.0)
				k.box(Vector3(1.04, 0.055, 0.085), Vector3(0.0, ry, 0.02), 0.0)
		k.xf = sk
		k.xf = bk


# ==============================================================================
# 0b. windturbine_rotor_a (풍력 발전기 스피너·3날개 회전체 — 원점 회전축 가운데, 축 Z)
#     SPIN["windturbine_a"] 자리 (0, 56.20, -3.15)에 놓으면 기존 windturbine_a와 정확히 일치
# ==============================================================================
static func _windturbine_rotor_a(k: MeshKit) -> void:
	var length: float = 23.80
	var turb_white := Color("#b8bcb8")
	var turb_red := Color("#8c3028")

	# LOD 2: <= 120 삼각형 (스피너 콘 + 3개 테이퍼 날개)
	if k.lod >= 2:
		k.paint(turb_white, 0.48, 0.05, 0.36)
		k.cone(1.25, 0.14, 2.45, Vector3(0.0, 0.0, -0.55), "z", 5)
		for b_i: int in range(3):
			var ang: float = float(b_i) * (TAU / 3.0)
			var bk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3.ZERO)
			k.paint(turb_white, 0.48, 0.05, 0.36)
			_loft_airfoil_blade(k, [
				[0.0, 0.48, 0.40, 0.0],
				[length * 0.82, 0.42, 0.12, 0.06],
			], 3)
			k.paint(turb_red, 0.48, 0.05, 0.36)
			_loft_airfoil_blade(k, [
				[length * 0.82, 0.42, 0.12, 0.06],
				[length, 0.08, 0.04, 0.02],
			], 3)
			k.xf = bk
		return

	# 유선형 노즈콘 스피너 허브 (원점 기준 -1.80 .. +0.70 -> 월드 -4.95 .. -2.45)
	var spin_n: int = 22 if k.lod == 0 else 8
	k.paint(turb_white, 0.46, 0.05, 0.36)
	if k.lod == 0:
		k.lathe([
			[-1.80, 0.06],
			[-1.50, 0.52],
			[-0.95, 0.96],
			[-0.30, 1.24],
			[0.70, 1.28],
		], Vector3.ZERO, "z", spin_n, 0.8)
	else:
		k.lathe([
			[-1.80, 0.08],
			[-0.85, 1.02],
			[0.70, 1.28],
		], Vector3.ZERO, "z", spin_n, 0.8)

	# 3개 비틀린 에어포일 테이퍼 날개 (0도, 120도, 240도)
	var prof_n: int = 16 if k.lod == 0 else 5
	var stations: Array = [
		[0.0, 0.46, 0.46, 0.0],
		[length * 0.08, 0.52, 0.44, 0.14],
		[length * 0.16, 0.78, 0.36, 0.28],
		[length * 0.28, 1.12, 0.28, 0.22],
		[length * 0.44, 0.96, 0.23, 0.17],
		[length * 0.62, 0.74, 0.18, 0.12],
		[length * 0.82, 0.48, 0.13, 0.08],
	] if k.lod == 0 else [
		[0.0, 0.48, 0.42, 0.0],
		[length * 0.30, 1.05, 0.26, 0.18],
		[length * 0.82, 0.46, 0.12, 0.06],
	]
	var tip_st: Array = [
		[length * 0.82, 0.48, 0.13, 0.08],
		[length * 0.91, 0.36, 0.10, 0.06],
		[length * 0.97, 0.22, 0.07, 0.04],
		[length, 0.08, 0.04, 0.02],
	] if k.lod == 0 else [
		[length * 0.82, 0.46, 0.12, 0.06],
		[length, 0.08, 0.04, 0.02],
	]
	for b_i: int in range(3):
		var ang: float = float(b_i) * (TAU / 3.0)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), Vector3.ZERO)
		k.paint(turb_white, 0.46, 0.05, 0.36)
		_loft_airfoil_blade(k, stations, prof_n)
		k.paint(turb_red, 0.46, 0.05, 0.36)
		_loft_airfoil_blade(k, tip_st, prof_n)
		k.xf = bk


static func _loft_airfoil_blade(k: MeshKit, sts: Array, segs: int) -> void:
	var rings: Array = []
	for st: Array in sts:
		var y: float = float(st[0])
		var rx: float = float(st[1])
		var rz: float = float(st[2])
		var twist: float = float(st[3])
		var cs: float = cos(twist)
		var sn: float = sin(twist)
		var ring: Array = []
		for j: int in range(segs):
			var a: float = TAU * float(j) / float(segs)
			var lx: float = cos(a) * rx
			var lz: float = sin(a) * rz * (1.0 - 0.25 * maxf(0.0, -cos(a)))
			ring.append(Vector3(lx * cs - lz * sn, y, lx * sn + lz * cs))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.9)


# ==============================================================================
# 0c. ferris_wheel_a (대관람차 회전 바퀴·곤돌라 16개 — 원점 회전축 가운데, 축 Z)
#     SPIN["ferris_a"] 자리 (0, 25.32, 0)에 놓으면 기존 ferris_a와 정확히 일치
# ==============================================================================
static func _ferris_wheel_a(k: MeshKit) -> void:
	var r_out: float = 19.0
	var r_in: float = 17.5
	var rim_z: float = 1.35
	var wheel_white := Color("#d4d8dc")
	var wheel_teal := Color("#236675")
	var wheel_gold := Color("#d4a43b")
	var neon_gold := Color("#ffd25a")
	var neon_cyan := Color("#4be8ff")
	var neon_coral := Color("#ff4655")
	var cabin_cols: Array = [Color("#c6342c"), Color("#286b8a"), Color("#d69a28"), Color("#2f7a54")]

	# LOD 2: <= 400 삼각형 (16각 바퀴 림 + 8살대 + 8곤돌라)
	if k.lod >= 2:
		var rim_pts2: Array = []
		for i: int in range(17):
			var a: float = TAU * float(i) / 16.0
			rim_pts2.append(Vector3(cos(a) * r_out, sin(a) * r_out, 0.0))
		k.paint(wheel_white, 0.36, 0.72, 0.14)
		k.tube(rim_pts2, 0.65, 4)
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.paint(wheel_white, 0.36, 0.72, 0.14)
			k.tube([Vector3.ZERO, Vector3(cos(a) * r_out, sin(a) * r_out, 0.0)], 0.22, 3)
			k.paint(cabin_cols[i % 4], 0.42, 0.25, 0.12)
			k.box(Vector3(2.1, 2.3, 2.0), Vector3(cos(a) * r_out, sin(a) * r_out - 1.4, 0.0), 0.0)
		return

	# 원형 강철 트러스 림 (외륜 r_out=19.0m, 내륜 r_in=17.5m, 앞뒤 z=±1.35m)
	var n_ring: int = 32 if k.lod == 0 else 16
	var r_tube_n: int = 6 if k.lod == 0 else 3
	k.paint(wheel_white, 0.34, 0.76, 0.12)
	for sz: float in [-1.0, 1.0]:
		var pts_out: Array = []
		var pts_in: Array = []
		for i: int in range(n_ring + 1):
			var a: float = TAU * float(i) / float(n_ring)
			pts_out.append(Vector3(cos(a) * r_out, sin(a) * r_out, sz * rim_z))
			pts_in.append(Vector3(cos(a) * r_in, sin(a) * r_in, sz * rim_z))
		k.tube(pts_out, 0.24, r_tube_n)
		k.tube(pts_in, 0.20, r_tube_n)

	# 중앙 내측 보조 원형 트러스 링 (r = 9.6m, LOD 0)
	if k.lod == 0:
		k.paint(wheel_teal, 0.36, 0.74, 0.14)
		for sz: float in [-1.0, 1.0]:
			var pts_mid: Array = []
			for i: int in range(25):
				var a: float = TAU * float(i) / 24.0
				pts_mid.append(Vector3(cos(a) * 9.6, sin(a) * 9.6, sz * (rim_z * 0.92)))
			k.tube(pts_mid, 0.14, 5)

	# 방사형 인장 강철 스포크 + 외륜 지그재그 트러스 + 야간 림 발광 전구
	var n_spokes: int = 16 if k.lod == 0 else 8
	for i: int in range(n_spokes):
		var a: float = TAU * float(i) / float(n_spokes)
		var a_next: float = TAU * float(i + 1) / float(n_spokes)
		var ox: float = cos(a) * r_out
		var oy: float = sin(a) * r_out
		var ix: float = cos(a) * r_in
		var iy: float = sin(a) * r_in
		k.paint(wheel_white, 0.34, 0.78, 0.12)
		for sz: float in [-1.0, 1.0]:
			k.tube([Vector3(0.0, 0.0, sz * 1.1), Vector3(ox, oy, sz * rim_z)], 0.11, 5 if k.lod == 0 else 3)
			if k.lod == 0:
				var nx: float = cos(a_next) * r_out
				var ny: float = sin(a_next) * r_out
				k.tube([Vector3(ix, iy, sz * rim_z), Vector3(nx, ny, sz * rim_z)], 0.075, 4)
		k.paint(wheel_gold, 0.32, 0.80, 0.12)
		k.tube([Vector3(ox, oy, -rim_z - 0.15), Vector3(ox, oy, rim_z + 0.15)], 0.11, 6 if k.lod == 0 else 3)
		if k.lod == 0:
			var a_mid: float = (a + a_next) * 0.5
			k.paint(wheel_gold, 0.32, 0.80, 0.12)
			k.tube([Vector3(ox, oy, 0.0), Vector3(cos(a) * (r_out + 0.42), sin(a) * (r_out + 0.42), 0.0)], 0.055, 4)
			k.glow(neon_gold if i % 2 == 0 else neon_cyan, 0.84, true)
			k.ball(0.26, Vector3(cos(a) * (r_out + 0.42), sin(a) * (r_out + 0.42), 0.0), 6)
			k.glow(neon_coral if i % 2 == 0 else neon_gold, 0.80, true)
			for sz_b: float in [-rim_z, rim_z]:
				k.ball(0.20, Vector3(cos(a_mid) * (r_out + 0.22), sin(a_mid) * (r_out + 0.22), sz_b), 6)

	# 관람차 곤돌라 캐빈 (16개 LOD 0 / 8개 LOD 1)
	var n_cab: int = 16 if k.lod == 0 else 8
	for i: int in range(n_cab):
		var a: float = TAU * float(i) / float(n_cab)
		var px: float = cos(a) * r_out
		var py: float = sin(a) * r_out
		var c_col: Color = cabin_cols[i % 4]
		var cy: float = py - 1.55
		if k.lod == 0:
			k.paint(wheel_white, 0.36, 0.76, 0.14)
			k.cyl(0.06, 0.55, Vector3(px, py - 0.28, 0.0), "y", 5)
			k.paint(wheel_white, 0.34, 0.35, 0.10)
			k.box(Vector3(2.15, 0.28, 1.92), Vector3(px, cy + 0.96, 0.0), 0.04)
			k.lit_glass()
			k._uv2.x = 0.5 + 0.30
			k.box(Vector3(1.96, 1.02, 1.76), Vector3(px, cy + 0.30, 0.0), 0.0)
			k.paint(c_col, 0.34, 0.28, 0.10)
			k.box(Vector3(2.12, 0.86, 1.88), Vector3(px, cy - 0.62, 0.0), 0.05)
			k.paint(wheel_white, 0.34, 0.55, 0.12)
			for cx_s: float in [-0.96, 0.96]:
				for cz_s: float in [-0.86, 0.86]:
					k.box(Vector3(0.08, 1.04, 0.08), Vector3(px + cx_s, cy + 0.30, cz_s), 0.0)
		else:
			k.paint(wheel_white, 0.34, 0.35, 0.10)
			k.box(Vector3(2.15, 0.28, 1.92), Vector3(px, cy + 0.96, 0.0), 0.0)
			k.lit_glass()
			k._uv2.x = 0.5 + 0.30
			k.box(Vector3(1.96, 1.02, 1.76), Vector3(px, cy + 0.30, 0.0), 0.0)
			k.paint(c_col, 0.34, 0.28, 0.10)
			k.box(Vector3(2.12, 0.86, 1.88), Vector3(px, cy - 0.62, 0.0), 0.0)


# ==============================================================================
# 1. cow_a (서 있는 홀스타인 젖소)
#    길이 ~2.30m, 어깨 높이 ~1.40m, 발밑 가운데 y = 0, 앞 -Z
# ==============================================================================
static func _cow_a(k: MeshKit) -> void:
	# LOD 2: <= 120 삼각형 (앞뒤가 둥글게 오므라든 젖소 실루엣 + 목·머리 + 4다리)
	if k.lod >= 2:
		var r0: Array = _body_ring(0.0, 1.08, 0.90, 0.14, 0.15, 0.15, 5, 0.88, 0.90)
		var r1: Array = _body_ring(0.0, 1.02, 0.42, 0.34, 0.34, 0.33, 5, 0.86, 0.90)
		var r2: Array = _body_ring(0.0, 1.00, -0.32, 0.34, 0.36, 0.35, 5, 0.85, 0.90)
		var r3: Array = _body_ring(0.0, 1.00, -0.76, 0.16, 0.20, 0.20, 5, 0.88, 0.90)
		_loft_spans(k, [r0, r1, r2, r3], [
			[0, 1, COW_DARK, 0.08],
			[1, 2, COW_WHITE, 0.08],
			[2, 3, COW_DARK, 0.08],
		], 1.1)
		_hide(k, COW_DARK, 0.08)
		_chain_loft(k, [
			[Vector3(0.0, 1.12, -0.58), 0.16, 0.20],
			[Vector3(0.0, 1.22, -0.92), 0.12, 0.13],
			[Vector3(0.0, 0.96, -1.20), 0.08, 0.08],
		], 4, true, true, 1.1)
		_hide(k, COW_WHITE, 0.10)
		for pos: Vector3 in [
			Vector3(-0.18, 0.41, -0.48), Vector3(0.18, 0.41, -0.42),
			Vector3(-0.18, 0.41, 0.58), Vector3(0.18, 0.41, 0.54),
		]:
			k.box(Vector3(0.10, 0.82, 0.12), pos, 0.0)
		return

	# LOD 1: <= 25% of LOD 0 (~275 삼각형: 7각 유기 몸통 + 목·머리 + 4관절 다리 + 유방 + 꼬리)
	if k.lod == 1:
		var b_rings: Array = [
			_body_ring(0.0, 1.10, 0.94, 0.10, 0.11, 0.11, 6, 0.88, 0.92),
			_body_ring(0.0, 1.04, 0.56, 0.34, 0.34, 0.32, 6, 0.84, 0.90, 0.06, -0.05),
			_body_ring(0.0, 0.98, 0.04, 0.38, 0.37, 0.38, 6, 0.84, 0.90),
			_body_ring(0.0, 1.02, -0.48, 0.33, 0.38, 0.36, 6, 0.82, 0.90, -0.05, 0.05),
			_body_ring(0.0, 0.98, -0.80, 0.12, 0.15, 0.16, 6, 0.88, 0.92),
		]
		_loft_spans(k, b_rings, [
			[0, 1, COW_DARK, 0.08],
			[1, 3, COW_WHITE, 0.08],
			[3, 4, COW_DARK, 0.08],
		], 1.2)
		# 목 + 머리 (하나의 연결된 고리 배열)
		var nh1: Array = _chain_rings([
			[Vector3(0.0, 1.12, -0.54), 0.19, 0.24],
			[Vector3(0.0, 1.25, -0.88), 0.14, 0.16],
			[Vector3(0.0, 1.12, -1.08), 0.115, 0.115],
			[Vector3(0.0, 0.95, -1.24), 0.085, 0.082],
		], 5)
		_loft_spans(k, nh1, [
			[0, 2, COW_DARK, 0.08],
			[2, 3, COW_MUZZLE, 0.06],
		], 1.2)
		# 4다리 (위쪽 끝을 몸통 안쪽 x=±0.17에 깊숙이 넣어 단차 제거)
		for sx: float in [-1.0, 1.0]:
			var fz: float = -0.50 if sx < 0.0 else -0.43
			var fl1: Array = _chain_rings([
				[Vector3(sx * 0.16, 0.98, fz), 0.085, 0.105],
				[Vector3(sx * 0.20, 0.44, fz - 0.02), 0.052, 0.058],
				[Vector3(sx * 0.20, 0.0, fz - 0.01), 0.050, 0.058],
			], 5)
			_loft_spans(k, fl1, [[0, 1, COW_DARK, 0.09], [1, 2, COW_WHITE, 0.11]], 1.2)
			var hz: float = 0.58 if sx > 0.0 else 0.52
			var hl1: Array = _chain_rings([
				[Vector3(sx * 0.17, 1.00, hz - 0.04), 0.105, 0.135],
				[Vector3(sx * 0.21, 0.47, hz + 0.09), 0.055, 0.065],
				[Vector3(sx * 0.21, 0.0, hz + 0.02), 0.050, 0.058],
			], 5)
			_loft_spans(k, hl1, [[0, 1, COW_DARK, 0.09], [1, 2, COW_WHITE, 0.11]], 1.2)
		_hide(k, COW_UDDER, 0.05)
		k.ball(0.14, Vector3(0.0, 0.62, 0.42), 5, Vector3(1.12, 0.80, 1.25))
		_hide(k, COW_DARK, 0.08)
		k.tube([Vector3(0.0, 1.18, 0.88), Vector3(0.0, 0.80, 0.98), Vector3(0.0, 0.44, 0.94)], 0.026, 4)
		return

	# === LOD 0 (~1,420 삼각형: 매끈하고 자연스러운 홀스타인 젖소) ===
	var sn: int = 14
	# 1) 몸통 (11개 단면 고리로 엉덩이 끝~가슴 끝까지 완전한 곡면; 비대칭 흑백 얼룩, z-fighting 0!)
	var body_rings: Array = [
		_body_ring(0.0, 1.12, 0.98, 0.04, 0.05, 0.05, sn, 0.88, 0.90),        # 0 엉덩이 끝
		_body_ring(0.0, 1.10, 0.92, 0.17, 0.18, 0.18, sn, 0.86, 0.90),        # 1 엉덩이 라운드
		_body_ring(0.0, 1.07, 0.78, 0.30, 0.29, 0.28, sn, 0.83, 0.90),        # 2 둔부
		_body_ring(0.0, 1.02, 0.56, 0.35, 0.35, 0.33, sn, 0.82, 0.90),        # 3 골반
		_body_ring(0.0, 0.99, 0.32, 0.37, 0.37, 0.37, sn, 0.83, 0.92),        # 4 뒷옆구리
		_body_ring(0.0, 0.97, 0.08, 0.39, 0.38, 0.40, sn, 0.84, 0.93),        # 5 중앙 배
		_body_ring(0.0, 0.97, -0.16, 0.38, 0.38, 0.39, sn, 0.83, 0.92),       # 6 앞배
		_body_ring(0.0, 1.00, -0.38, 0.35, 0.39, 0.37, sn, 0.81, 0.90),       # 7 흉곽
		_body_ring(0.0, 1.03, -0.58, 0.32, 0.40, 0.38, sn, 0.78, 0.88),       # 8 어깨/갑기
		_body_ring(0.0, 1.00, -0.75, 0.23, 0.30, 0.31, sn, 0.82, 0.88),       # 9 가슴
		_body_ring(0.0, 0.97, -0.84, 0.05, 0.07, 0.08, sn, 0.88, 0.90),       # 10 가슴 끝
	]
	_loft_spotted(k, body_rings, COW_WHITE, COW_DARK, _cow_spot_a, 0.08, 0.53, 1.25)

	# 2) 목과 머리 (어깨 깊숙이에서 시작해 완만히 솟았다 주둥이로 자연스럽게 떨어짐)
	var neck_rings: Array = _chain_rings([
		[Vector3(0.0, 1.12, -0.48), 0.23, 0.29],
		[Vector3(0.0, 1.18, -0.68), 0.19, 0.25],
		[Vector3(0.0, 1.23, -0.84), 0.16, 0.20],
		[Vector3(0.0, 1.26, -0.94), 0.145, 0.16],
	], 8)
	_loft_spans(k, neck_rings, [[0, 3, COW_DARK, 0.08]], 1.25)

	# 머리 -> 콧등(흑) -> 넓은 분홍 주둥이(분홍-베이지) — 단일 고리 배열로 끊김 없음
	var head_rings: Array = _chain_rings([
		[Vector3(0.0, 1.27, -0.88), 0.138, 0.148],
		[Vector3(0.0, 1.23, -1.00), 0.152, 0.142],
		[Vector3(0.0, 1.11, -1.13), 0.114, 0.110],
		[Vector3(0.0, 1.00, -1.22), 0.100, 0.092],
		[Vector3(0.0, 0.94, -1.28), 0.095, 0.084],
		[Vector3(0.0, 0.92, -1.31), 0.056, 0.048],
	], 8)
	_loft_spans(k, head_rings, [
		[0, 3, COW_DARK, 0.07],
		[3, 5, COW_MUZZLE, 0.05, 0.44],
	], 1.2)

	# 콧구멍 2개 + 이마 흰 별표 + 눈 2개 (rough 0.20으로 유리 반사 오인 방지)
	for sx: float in [-1.0, 1.0]:
		_hide(k, HOOF_DARK, 0.05, 0.35)
		k.ball(0.017, Vector3(sx * 0.042, 0.945, -1.305), 5)
		k.paint(Color("#0c0d10"), 0.20, 0.0, 0.0)
		k.ball(0.025, Vector3(sx * 0.130, 1.22, -1.02), 6)
	_hide(k, COW_WHITE, 0.05)
	k.ball(0.048, Vector3(0.0, 1.23, -1.08), 6, Vector3(0.75, 1.25, 0.35))

	# 귀 2개 + 짧은 곡선 뿔 2개
	for sx: float in [-1.0, 1.0]:
		_hide(k, COW_DARK, 0.07)
		_chain_loft(k, [
			[Vector3(sx * 0.10, 1.28, -0.94), 0.026, 0.036],
			[Vector3(sx * 0.21, 1.29, -0.93), 0.022, 0.048],
			[Vector3(sx * 0.29, 1.27, -0.94), 0.010, 0.022],
		], 6, true, true, 1.1)
		_hide(k, COW_HORN, 0.10, 0.46)
		_chain_loft(k, [
			[Vector3(sx * 0.08, 1.34, -0.92), 0.030, 0.030],
			[Vector3(sx * 0.15, 1.40, -0.96), 0.020, 0.020],
			[Vector3(sx * 0.18, 1.45, -1.01), 0.008, 0.008],
		], 6, true, true, 1.1)

	# 3) 해부학적 4개 다리 — 상단을 몸통 안쪽(x=±0.16..0.17, y=0.98..1.02)에 깊숙이 묻고,
	#    단일 고리 배열을 _loft_spans로 색 분할해 단차·틈새 0!
	# 앞다리 2개
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var dz: float = -0.05 if idx == 0 else 0.04
		var fl_rings: Array = _chain_rings([
			[Vector3(sx * 0.15, 0.98, -0.50 + dz * 0.2), 0.095, 0.120],   # 0 어깨 내부 결합
			[Vector3(sx * 0.20, 0.72, -0.49 + dz * 0.5), 0.074, 0.088],   # 1 팔꿈치
			[Vector3(sx * 0.20, 0.52, -0.49 + dz * 0.7), 0.054, 0.062],   # 2 전완(흑/백 경계)
			[Vector3(sx * 0.20, 0.39, -0.50 + dz * 0.85), 0.049, 0.055],  # 3 무릎(수근관절)
			[Vector3(sx * 0.20, 0.21, -0.49 + dz), 0.036, 0.040],         # 4 정강이
			[Vector3(sx * 0.20, 0.095, -0.49 + dz), 0.043, 0.047],        # 5 발목(백/굽 경계)
			[Vector3(sx * 0.20, 0.00, -0.51 + dz), 0.050, 0.064],         # 6 발굽 바닥 y=0
		], 7)
		_loft_spans(k, fl_rings, [
			[0, 2, COW_DARK, 0.09],
			[2, 5, COW_WHITE, 0.12],
			[5, 6, HOOF_DARK, 0.14, 0.48],
		], 1.2)

	# 뒷다리 2개 (튼튼한 허벅지 + 뒤로 꺾인 비절)
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var dz: float = 0.04 if idx == 0 else -0.05
		var hl_rings: Array = _chain_rings([
			[Vector3(sx * 0.16, 1.02, 0.58 + dz * 0.2), 0.115, 0.160],    # 0 골반 내부 결합
			[Vector3(sx * 0.22, 0.72, 0.55 + dz * 0.5), 0.084, 0.112],    # 1 대퇴/슬관절
			[Vector3(sx * 0.21, 0.47, 0.69 + dz * 0.8), 0.054, 0.068],    # 2 비절(흑/백 경계)
			[Vector3(sx * 0.21, 0.22, 0.63 + dz), 0.038, 0.044],          # 3 정강이
			[Vector3(sx * 0.21, 0.095, 0.60 + dz), 0.044, 0.048],         # 4 발목(백/굽 경계)
			[Vector3(sx * 0.21, 0.00, 0.58 + dz), 0.050, 0.064],          # 5 발굽 바닥 y=0
		], 7)
		_loft_spans(k, hl_rings, [
			[0, 2, COW_DARK, 0.09],
			[2, 4, COW_WHITE, 0.12],
			[4, 5, HOOF_DARK, 0.14, 0.48],
		], 1.2)

	# 4) 유방(Udder)과 젖꼭지 4개 + 늘어뜨린 꼬리와 꼬리털 술(Switch)
	_hide(k, COW_UDDER, 0.05, 0.48)
	k.ball(0.15, Vector3(0.0, 0.63, 0.40), 8, Vector3(1.10, 0.76, 1.28))
	for sx: float in [-0.052, 0.052]:
		for sz: float in [0.33, 0.45]:
			k.cyl(0.013, 0.06, Vector3(sx, 0.50, sz), "y", 5)

	var tail_rings: Array = _chain_rings([
		[Vector3(0.0, 1.20, 0.88), 0.036, 0.036],
		[Vector3(0.0, 1.04, 0.99), 0.026, 0.026],
		[Vector3(0.0, 0.76, 1.01), 0.020, 0.020],
		[Vector3(0.0, 0.50, 0.97), 0.018, 0.018],
		[Vector3(0.0, 0.39, 0.96), 0.042, 0.042],
		[Vector3(0.0, 0.29, 0.95), 0.010, 0.010],
	], 6)
	_loft_spans(k, tail_rings, [
		[0, 3, COW_DARK, 0.08],
		[3, 5, COW_WHITE, 0.08],
	], 1.2)


# 누운 소 얼룩 판정 (cow_a와 다른 비대칭 패턴)
static func _cow_spot_b(p: Vector3) -> bool:
	if Vector3((p.x + 0.16) * 1.05, (p.y - 0.56) * 1.2, (p.z - 0.68) * 1.15).length() < 0.38:
		return true
	if Vector3((p.x - 0.26) * 0.95, (p.y - 0.54) * 1.15, (p.z - 0.06) * 1.1).length() < 0.40:
		return true
	if Vector3((p.x + 0.14) * 1.0, (p.y - 0.58) * 1.1, (p.z + 0.48) * 1.15).length() < 0.36:
		return true
	return false


# ==============================================================================
# 2. cow_b (풀밭에 배를 대고 다리를 접고 누운 젖소)
#    길이 ~2.18m, 등 높이 ~0.83m, 머리 높이 ~1.05m, 배·접힌 다리 바닥 y = 0, 앞 -Z
# ==============================================================================
static func _cow_b(k: MeshKit) -> void:
	# LOD 2: <= 120 삼각형 (누운 몸통 + 든 머리 + 접힌 다리 덩어리)
	if k.lod >= 2:
		var r0: Array = _body_ring(0.0, 0.42, 0.90, 0.16, 0.18, 0.18, 5, 0.85, 0.98)
		var r1: Array = _body_ring(0.0, 0.41, 0.34, 0.43, 0.39, 0.39, 5, 0.82, 0.98)
		var r2: Array = _body_ring(0.0, 0.41, -0.34, 0.41, 0.40, 0.39, 5, 0.82, 0.98)
		var r3: Array = _body_ring(0.0, 0.40, -0.78, 0.18, 0.22, 0.22, 5, 0.86, 0.96)
		_loft_spans(k, [r0, r1, r2, r3], [
			[0, 1, COW_DARK, 0.08],
			[1, 2, COW_WHITE, 0.08],
			[2, 3, COW_DARK, 0.08],
		], 1.1)
		_hide(k, COW_DARK, 0.08)
		_chain_loft(k, [
			[Vector3(0.0, 0.56, -0.60), 0.16, 0.20],
			[Vector3(-0.08, 0.82, -0.88), 0.13, 0.15],
			[Vector3(-0.18, 0.66, -1.16), 0.085, 0.085],
		], 4, true, true, 1.1)
		_hide(k, COW_WHITE, 0.10)
		k.box(Vector3(0.18, 0.16, 0.55), Vector3(0.42, 0.09, 0.42), 0.0)
		k.box(Vector3(0.18, 0.16, 0.50), Vector3(-0.36, 0.09, -0.44), 0.0)
		return

	# LOD 1: <= 25% of LOD 0 (~275 삼각형)
	if k.lod == 1:
		var b1: Array = [
			_body_ring(0.0, 0.44, 0.94, 0.12, 0.14, 0.14, 6, 0.86, 0.98),
			_body_ring(0.0, 0.42, 0.50, 0.42, 0.39, 0.39, 6, 0.82, 0.98),
			_body_ring(0.0, 0.40, 0.02, 0.46, 0.40, 0.39, 6, 0.82, 0.98),
			_body_ring(0.0, 0.42, -0.46, 0.38, 0.40, 0.39, 6, 0.82, 0.98),
			_body_ring(0.0, 0.40, -0.80, 0.14, 0.18, 0.18, 6, 0.86, 0.96),
		]
		_loft_spans(k, b1, [
			[0, 1, COW_DARK, 0.08],
			[1, 3, COW_WHITE, 0.08],
			[3, 4, COW_DARK, 0.08],
		], 1.2)
		var nh1: Array = _chain_rings([
			[Vector3(0.0, 0.56, -0.56), 0.19, 0.24],
			[Vector3(-0.07, 0.84, -0.88), 0.14, 0.16],
			[Vector3(-0.15, 0.72, -1.08), 0.11, 0.11],
			[Vector3(-0.22, 0.58, -1.22), 0.085, 0.08],
		], 5)
		_loft_spans(k, nh1, [[0, 2, COW_DARK, 0.08], [2, 3, COW_MUZZLE, 0.06]], 1.2)
		# 접힌 앞다리·뒷다리 간략화
		for leg: Array in [
			[[Vector3(-0.20, 0.40, -0.48), 0.09, 0.10], [Vector3(-0.34, 0.12, -0.66), 0.055, 0.06], [Vector3(-0.18, 0.06, -0.34), 0.048, 0.052]],
			[[Vector3(0.20, 0.40, -0.44), 0.09, 0.10], [Vector3(0.36, 0.12, -0.60), 0.055, 0.06], [Vector3(0.18, 0.06, -0.28), 0.048, 0.052]],
			[[Vector3(-0.22, 0.44, 0.52), 0.11, 0.14], [Vector3(-0.42, 0.14, 0.62), 0.06, 0.07], [Vector3(-0.38, 0.06, 0.16), 0.048, 0.052]],
			[[Vector3(0.22, 0.44, 0.54), 0.11, 0.14], [Vector3(0.42, 0.14, 0.64), 0.06, 0.07], [Vector3(0.36, 0.06, 0.18), 0.048, 0.052]],
		]:
			var lr: Array = _chain_rings(leg, 5)
			_loft_spans(k, lr, [[0, 1, COW_DARK, 0.09], [1, 2, COW_WHITE, 0.12]], 1.2)
		return

	# === LOD 0 (~1,320 삼각형: 풀밭에 편안히 앉아 고개를 살짝 돌린 홀스타인 젖소) ===
	var sn: int = 14
	# 1) 바닥에 넓게 퍼져 안착한 누운 몸통 (배 바닥 y ≈ 0.02, 등 y ≈ 0.83)
	var body_rings: Array = [
		_body_ring(0.0, 0.46, 0.96, 0.05, 0.06, 0.06, sn, 0.88, 0.96),
		_body_ring(0.0, 0.45, 0.88, 0.21, 0.21, 0.22, sn, 0.84, 0.96),
		_body_ring(0.0, 0.44, 0.72, 0.36, 0.33, 0.34, sn, 0.82, 0.98),
		_body_ring(0.0, 0.43, 0.48, 0.43, 0.38, 0.40, sn, 0.80, 0.99),
		_body_ring(0.0, 0.42, 0.22, 0.46, 0.40, 0.40, sn, 0.80, 1.00),
		_body_ring(0.0, 0.41, -0.04, 0.47, 0.40, 0.39, sn, 0.80, 1.00),
		_body_ring(0.0, 0.42, -0.28, 0.43, 0.40, 0.39, sn, 0.80, 0.99),
		_body_ring(0.0, 0.44, -0.50, 0.37, 0.40, 0.38, sn, 0.78, 0.96),
		_body_ring(0.0, 0.43, -0.70, 0.27, 0.31, 0.32, sn, 0.82, 0.94),
		_body_ring(0.0, 0.41, -0.82, 0.06, 0.08, 0.08, sn, 0.88, 0.92),
	]
	_loft_spotted(k, body_rings, COW_WHITE, COW_DARK, _cow_spot_b, 0.09, 0.53, 1.25)

	# 2) 살짝 왼쪽(-X)으로 고개를 돌려 되새김질하는 목과 머리
	var neck_rings: Array = _chain_rings([
		[Vector3(0.0, 0.54, -0.48), 0.24, 0.28],
		[Vector3(-0.03, 0.68, -0.68), 0.19, 0.24],
		[Vector3(-0.07, 0.80, -0.84), 0.16, 0.19],
		[Vector3(-0.10, 0.86, -0.92), 0.145, 0.155],
	], 8)
	_loft_spans(k, neck_rings, [[0, 3, COW_DARK, 0.08]], 1.25)

	var keep: Transform3D = k.xf
	# 머리 전체를 목 끝(-0.10, 0.86, -0.90) 기준으로 왼쪽(Y축 +0.30rad)으로 자연스럽게 돌린다
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, 0.30), Vector3(-0.10, 0.86, -0.90))
	var head_rings: Array = _chain_rings([
		[Vector3(0.0, 0.02, 0.04), 0.138, 0.146],
		[Vector3(0.0, -0.02, -0.09), 0.150, 0.140],
		[Vector3(0.0, -0.12, -0.22), 0.112, 0.108],
		[Vector3(0.0, -0.22, -0.31), 0.098, 0.090],
		[Vector3(0.0, -0.27, -0.37), 0.094, 0.082],
		[Vector3(0.0, -0.29, -0.40), 0.054, 0.046],
	], 8)
	_loft_spans(k, head_rings, [
		[0, 3, COW_DARK, 0.07],
		[3, 5, COW_MUZZLE, 0.05, 0.44],
	], 1.2)
	for sx: float in [-1.0, 1.0]:
		_hide(k, HOOF_DARK, 0.05, 0.35)
		k.ball(0.017, Vector3(sx * 0.042, -0.265, -0.395), 5)
		k.paint(Color("#0c0d10"), 0.20, 0.0, 0.0)
		k.ball(0.025, Vector3(sx * 0.128, -0.03, -0.11), 6)
		_hide(k, COW_DARK, 0.07)
		_chain_loft(k, [
			[Vector3(sx * 0.10, 0.03, -0.03), 0.026, 0.036],
			[Vector3(sx * 0.21, 0.03, -0.02), 0.022, 0.048],
			[Vector3(sx * 0.29, 0.00, -0.03), 0.010, 0.022],
		], 6, true, true, 1.1)
		_hide(k, COW_HORN, 0.10, 0.46)
		_chain_loft(k, [
			[Vector3(sx * 0.08, 0.09, -0.01), 0.029, 0.029],
			[Vector3(sx * 0.15, 0.15, -0.05), 0.020, 0.020],
			[Vector3(sx * 0.18, 0.20, -0.10), 0.008, 0.008],
		], 6, true, true, 1.1)
	_hide(k, COW_WHITE, 0.05)
	k.ball(0.046, Vector3(0.0, -0.02, -0.17), 6, Vector3(0.75, 1.20, 0.35))
	k.xf = keep

	# 3) 가슴 아래로 접어 넣은 앞다리 2개 (어깨 -> 앞으로 꺾인 무릎 -> 가슴 밑으로 접힌 정강이·발굽)
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var fl: Array = _chain_rings([
			[Vector3(sx * 0.19, 0.44, -0.44), 0.092, 0.112],
			[Vector3(sx * 0.28, 0.22, -0.58), 0.068, 0.080],
			[Vector3(sx * 0.29, 0.10, -0.66), 0.052, 0.056],
			[Vector3(sx * 0.22, 0.065, -0.46), 0.042, 0.046],
			[Vector3(sx * 0.15, 0.055, -0.26), 0.044, 0.048],
			[Vector3(sx * 0.12, 0.045, -0.18), 0.048, 0.054],
		], 7)
		_loft_spans(k, fl, [
			[0, 2, COW_DARK, 0.10],
			[2, 4, COW_WHITE, 0.12],
			[4, 5, HOOF_DARK, 0.15, 0.48],
		], 1.2)

	# 4) 옆구리 바깥쪽으로 편안히 접은 뒷다리 2개 (허벅지 -> 뒤쪽 비절 -> 앞쪽 배 옆으로 접힌 정강이·발굽)
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var hl: Array = _chain_rings([
			[Vector3(sx * 0.21, 0.46, 0.50), 0.110, 0.145],
			[Vector3(sx * 0.34, 0.26, 0.58), 0.082, 0.100],
			[Vector3(sx * 0.37, 0.12, 0.66), 0.054, 0.064],
			[Vector3(sx * 0.35, 0.075, 0.38), 0.042, 0.046],
			[Vector3(sx * 0.30, 0.055, 0.18), 0.044, 0.048],
			[Vector3(sx * 0.26, 0.045, 0.09), 0.048, 0.054],
		], 7)
		_loft_spans(k, hl, [
			[0, 2, COW_DARK, 0.10],
			[2, 4, COW_WHITE, 0.12],
			[4, 5, HOOF_DARK, 0.15, 0.48],
		], 1.2)

	# 5) 땅에 내려놓은 꼬리 (오른쪽 엉덩이 옆으로 감김)
	var tail_b: Array = _chain_rings([
		[Vector3(0.0, 0.54, 0.88), 0.036, 0.036],
		[Vector3(0.14, 0.36, 0.96), 0.026, 0.026],
		[Vector3(0.32, 0.14, 0.92), 0.022, 0.022],
		[Vector3(0.46, 0.06, 0.78), 0.020, 0.020],
		[Vector3(0.54, 0.05, 0.66), 0.042, 0.036],
		[Vector3(0.58, 0.04, 0.58), 0.012, 0.012],
	], 6)
	_loft_spans(k, tail_b, [
		[0, 3, COW_DARK, 0.09],
		[3, 5, COW_WHITE, 0.10],
	], 1.2)


# ==============================================================================
# 3. sheep_a (풍성한 양털을 가진 서 있는 양)
#    길이 ~1.18m, 등 높이 ~0.78m, 머리 높이 ~0.92m, 발밑 가운데 y = 0, 앞 -Z
# ==============================================================================
static func _sheep_a(k: MeshKit) -> void:
	# LOD 2: <= 120 삼각형 (몽글한 양털 덩어리 + 검은 얼굴 + 가는 다리 4개)
	if k.lod >= 2:
		k.paint(SHEEP_WOOL, 0.95, 0.0, 0.10)
		var r0: Array = _body_ring(0.0, 0.58, 0.50, 0.12, 0.12, 0.12, 5, 0.92, 0.92)
		var r1: Array = _body_ring(0.0, 0.56, 0.16, 0.28, 0.24, 0.23, 5, 0.92, 0.92)
		var r2: Array = _body_ring(0.0, 0.57, -0.22, 0.26, 0.24, 0.23, 5, 0.92, 0.92)
		var r3: Array = _body_ring(0.0, 0.58, -0.44, 0.13, 0.14, 0.14, 5, 0.92, 0.92)
		k.loft([r0, r1, r2, r3], true, true, true, 1.2)
		_hide(k, SHEEP_FACE, 0.08)
		_chain_loft(k, [
			[Vector3(0.0, 0.66, -0.36), 0.10, 0.11],
			[Vector3(0.0, 0.72, -0.58), 0.085, 0.085],
			[Vector3(0.0, 0.60, -0.72), 0.052, 0.052],
		], 4, true, true, 1.1)
		for pos: Vector3 in [
			Vector3(-0.12, 0.20, -0.24), Vector3(0.12, 0.20, -0.20),
			Vector3(-0.12, 0.20, 0.28), Vector3(0.12, 0.20, 0.24),
		]:
			k.box(Vector3(0.06, 0.40, 0.07), pos, 0.0)
		return

	# LOD 1: <= 25% of LOD 0 (~235 삼각형)
	if k.lod == 1:
		k.paint(SHEEP_WOOL, 0.95, 0.0, 0.10)
		k.loft([
			_body_ring(0.0, 0.58, 0.52, 0.08, 0.09, 0.09, 6, 0.92, 0.92),
			_body_ring(0.0, 0.58, 0.32, 0.26, 0.23, 0.22, 6, 0.90, 0.92),
			_body_ring(0.0, 0.57, 0.00, 0.29, 0.25, 0.24, 6, 0.90, 0.92),
			_body_ring(0.0, 0.58, -0.28, 0.26, 0.24, 0.22, 6, 0.90, 0.92),
			_body_ring(0.0, 0.62, -0.44, 0.15, 0.16, 0.15, 6, 0.92, 0.92),
		], true, true, true, 1.3)
		_hide(k, SHEEP_FACE, 0.08)
		_chain_loft(k, [
			[Vector3(0.0, 0.66, -0.36), 0.11, 0.12],
			[Vector3(0.0, 0.75, -0.56), 0.095, 0.095],
			[Vector3(0.0, 0.62, -0.74), 0.052, 0.052],
		], 5, true, true, 1.1)
		for sx: float in [-1.0, 1.0]:
			_chain_loft(k, [
				[Vector3(sx * 0.11, 0.44, -0.24), 0.042, 0.048],
				[Vector3(sx * 0.12, 0.20, -0.24), 0.028, 0.030],
				[Vector3(sx * 0.12, 0.0, -0.25), 0.028, 0.032],
			], 5, true, true, 1.1)
			_chain_loft(k, [
				[Vector3(sx * 0.12, 0.44, 0.28), 0.048, 0.056],
				[Vector3(sx * 0.13, 0.21, 0.32), 0.029, 0.032],
				[Vector3(sx * 0.13, 0.0, 0.28), 0.028, 0.032],
			], 5, true, true, 1.1)
		return

	# === LOD 0 (~1,220 삼각형: 몽글한 양털 외투 + 짙은 얼굴·늘어진 귀 + 가는 다리 4개) ===
	# 1) 양털 몸통 (rough 0.95 -> 알갱이 양털 질감, 약간의 굴곡을 준 10개 고리로 폭신한 플리스 표현)
	var sn: int = 14
	k.paint(SHEEP_WOOL, 0.95, 0.0, 0.10)
	var fleece_rings: Array = []
	var f_spec: Array = [
		[0.54, 0.59, 0.04, 0.05, 0.05],
		[0.48, 0.59, 0.17, 0.17, 0.16],
		[0.36, 0.58, 0.27, 0.24, 0.22],
		[0.20, 0.58, 0.30, 0.26, 0.25],
		[0.04, 0.56, 0.29, 0.25, 0.25],
		[-0.12, 0.57, 0.30, 0.26, 0.24],
		[-0.26, 0.58, 0.27, 0.25, 0.22],
		[-0.38, 0.61, 0.21, 0.21, 0.19],
		[-0.47, 0.64, 0.13, 0.14, 0.13],
		[-0.51, 0.65, 0.04, 0.05, 0.05],
	]
	for si: int in range(f_spec.size()):
		var st: Array = f_spec[si]
		var zc: float = float(st[0])
		var yc: float = float(st[1])
		var rx: float = float(st[2])
		var ru: float = float(st[3])
		var rd: float = float(st[4])
		var ring: Array = []
		for j: int in range(sn):
			var a: float = TAU * float(j) / float(sn)
			# 양털 특유의 잔잔한 뭉침 굴곡(끝단은 매끈하게 수렴)
			var edge_w: float = clampf(rx / 0.22, 0.0, 1.0)
			var puff: float = 1.0 + 0.055 * edge_w * sin(a * 5.0 + float(si) * 1.4)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var ry: float = ru if sa >= 0.0 else rd
			ring.append(Vector3(ca * rx * puff, yc + sa * ry * puff, zc))
		fleece_rings.append(ring)
	k.loft(fleece_rings, true, true, true, 1.35)

	# 목 둘레 풍성한 양털 칼라 + 정수리 양털 모자 + 짧은 뭉뚝한 꼬리
	k.paint(SHEEP_WOOL, 0.95, 0.0, 0.08)
	k.ball(0.16, Vector3(0.0, 0.67, -0.44), 8, Vector3(1.05, 0.98, 1.15))
	k.ball(0.088, Vector3(0.0, 0.84, -0.58), 7, Vector3(1.12, 0.72, 1.18))
	_chain_loft(k, [
		[Vector3(0.0, 0.60, 0.48), 0.068, 0.068],
		[Vector3(0.0, 0.49, 0.56), 0.056, 0.056],
		[Vector3(0.0, 0.39, 0.54), 0.028, 0.028],
	], 6, true, true, 1.2)

	# 2) 검은 목·얼굴·주둥이 + 늘어진 잎사귀형 귀 + 눈
	_hide(k, SHEEP_FACE, 0.07, 0.50)
	_chain_loft(k, [
		[Vector3(0.0, 0.71, -0.46), 0.105, 0.110],
		[Vector3(0.0, 0.76, -0.58), 0.100, 0.100],
		[Vector3(0.0, 0.69, -0.68), 0.074, 0.072],
		[Vector3(0.0, 0.62, -0.76), 0.054, 0.050],
		[Vector3(0.0, 0.60, -0.79), 0.028, 0.024],
	], 8, true, true, 1.2)
	for sx: float in [-1.0, 1.0]:
		# 양 특유의 옆아래로 처진 귀
		_hide(k, SHEEP_FACE, 0.07, 0.50)
		_chain_loft(k, [
			[Vector3(sx * 0.075, 0.78, -0.54), 0.018, 0.026],
			[Vector3(sx * 0.155, 0.75, -0.54), 0.016, 0.036],
			[Vector3(sx * 0.205, 0.70, -0.55), 0.008, 0.016],
		], 6, true, true, 1.1)
		k.paint(Color("#121214"), 0.20, 0.0, 0.0)
		k.ball(0.018, Vector3(sx * 0.084, 0.75, -0.61), 5)

	# 3) 가는 검은 다리 4개 (양털 배 안쪽에서 깔끔하게 빠져나와 y = 0 굽으로 안착)
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var dz: float = -0.03 if idx == 0 else 0.03
		# 앞다리
		var fl: Array = _chain_rings([
			[Vector3(sx * 0.10, 0.48, -0.24 + dz * 0.3), 0.048, 0.056],
			[Vector3(sx * 0.12, 0.32, -0.24 + dz * 0.6), 0.034, 0.038],
			[Vector3(sx * 0.12, 0.19, -0.25 + dz * 0.85), 0.028, 0.032],
			[Vector3(sx * 0.12, 0.06, -0.25 + dz), 0.026, 0.030],
			[Vector3(sx * 0.12, 0.00, -0.26 + dz), 0.030, 0.038],
		], 6)
		_loft_spans(k, fl, [
			[0, 3, SHEEP_FACE, 0.10],
			[3, 4, HOOF_DARK, 0.14, 0.46],
		], 1.2)
		# 뒷다리 (비절 꺾임 포함)
		var hl: Array = _chain_rings([
			[Vector3(sx * 0.11, 0.49, 0.26 - dz * 0.3), 0.056, 0.072],
			[Vector3(sx * 0.13, 0.32, 0.26 - dz * 0.6), 0.038, 0.046],
			[Vector3(sx * 0.13, 0.21, 0.33 - dz * 0.85), 0.030, 0.036],
			[Vector3(sx * 0.13, 0.06, 0.29 - dz), 0.026, 0.030],
			[Vector3(sx * 0.13, 0.00, 0.28 - dz), 0.030, 0.038],
		], 6)
		_loft_spans(k, hl, [
			[0, 3, SHEEP_FACE, 0.10],
			[3, 4, HOOF_DARK, 0.14, 0.46],
		], 1.2)


# ==============================================================================
# 4. horse_a (서 있는 갈색 말 — 우아한 아치형 목, 갈기, 날씬한 다리, 흐르는 꼬리)
#    길이 ~2.45m, 어깨 높이 ~1.56m, 귀 끝 ~2.08m, 발밑 가운데 y = 0, 앞 -Z
# ==============================================================================
static func _horse_a(k: MeshKit) -> void:
	# LOD 2: <= 120 삼각형 (날렵한 말 실루엣: 4단 몸통 + 높이 든 목·머리 + 4다리 + 꼬리)
	if k.lod >= 2:
		_hide(k, HORSE_COAT, 0.08, 0.48)
		k.loft([
			_body_ring(0.0, 1.34, 0.84, 0.13, 0.14, 0.14, 5, 0.86, 0.90),
			_body_ring(0.0, 1.28, 0.36, 0.29, 0.28, 0.24, 5, 0.84, 0.90),
			_body_ring(0.0, 1.24, -0.34, 0.30, 0.32, 0.32, 5, 0.82, 0.88),
			_body_ring(0.0, 1.26, -0.74, 0.15, 0.18, 0.18, 5, 0.86, 0.90),
		], true, true, true, 1.1)
		_chain_loft(k, [
			[Vector3(0.0, 1.38, -0.52), 0.15, 0.20],
			[Vector3(0.0, 1.90, -0.84), 0.10, 0.13],
			[Vector3(0.0, 1.56, -1.20), 0.065, 0.065],
		], 4, true, true, 1.1)
		for pos: Vector3 in [
			Vector3(-0.15, 0.60, -0.50), Vector3(0.15, 0.60, -0.44),
			Vector3(-0.15, 0.62, 0.56), Vector3(0.15, 0.62, 0.50),
		]:
			k.box(Vector3(0.085, 1.22, 0.10), pos, 0.0)
		return

	# LOD 1: <= 25% of LOD 0 (~295 삼각형)
	if k.lod == 1:
		_hide(k, HORSE_COAT, 0.08, 0.48)
		k.loft([
			_body_ring(0.0, 1.34, 0.88, 0.09, 0.10, 0.10, 6, 0.88, 0.90),
			_body_ring(0.0, 1.30, 0.50, 0.30, 0.28, 0.25, 6, 0.84, 0.90),
			_body_ring(0.0, 1.24, 0.04, 0.30, 0.28, 0.27, 6, 0.84, 0.90),
			_body_ring(0.0, 1.25, -0.44, 0.31, 0.33, 0.34, 6, 0.80, 0.88),
			_body_ring(0.0, 1.24, -0.78, 0.12, 0.16, 0.16, 6, 0.86, 0.90),
		], true, true, true, 1.2)
		_chain_loft(k, [
			[Vector3(0.0, 1.36, -0.48), 0.16, 0.24],
			[Vector3(0.0, 1.72, -0.72), 0.12, 0.18],
			[Vector3(0.0, 1.92, -0.86), 0.10, 0.13],
			[Vector3(0.0, 1.56, -1.20), 0.064, 0.064],
		], 5, true, true, 1.2)
		for sx: float in [-1.0, 1.0]:
			var fz: float = -0.54 if sx < 0.0 else -0.44
			var fl1: Array = _chain_rings([
				[Vector3(sx * 0.14, 1.16, fz), 0.078, 0.10],
				[Vector3(sx * 0.16, 0.52, fz - 0.02), 0.042, 0.048],
				[Vector3(sx * 0.16, 0.0, fz - 0.02), 0.046, 0.056],
			], 5)
			_loft_spans(k, fl1, [[0, 1, HORSE_COAT, 0.08, 0.48], [1, 2, HORSE_DARK, 0.10, 0.48]], 1.2)
			var hz: float = 0.62 if sx > 0.0 else 0.54
			var hl1: Array = _chain_rings([
				[Vector3(sx * 0.15, 1.22, hz - 0.04), 0.10, 0.14],
				[Vector3(sx * 0.17, 0.56, hz + 0.10), 0.046, 0.058],
				[Vector3(sx * 0.17, 0.0, hz + 0.02), 0.046, 0.056],
			], 5)
			_loft_spans(k, hl1, [[0, 1, HORSE_COAT, 0.08, 0.48], [1, 2, HORSE_DARK, 0.10, 0.48]], 1.2)
		_hide(k, HORSE_DARK, 0.08, 0.52)
		_chain_loft(k, [
			[Vector3(0.0, 1.40, 0.82), 0.055, 0.06],
			[Vector3(0.0, 1.10, 1.02), 0.075, 0.08],
			[Vector3(0.0, 0.52, 1.00), 0.042, 0.048],
		], 5, true, true, 1.2)
		return

	# === LOD 0 (~1,420 삼각형: 늘씬하고 힘 있는 갈색 말) ===
	var sn: int = 12
	# 1) 몸통 (깊은 앞가슴 -> 탄탄한 허리 -> 살짝 들린 뒷배(flank tuck-up) -> 둥근 엉덩이)
	_hide(k, HORSE_COAT, 0.07, 0.47)
	var body_rings: Array = [
		_body_ring(0.0, 1.38, 0.90, 0.04, 0.05, 0.05, sn, 0.88, 0.90),
		_body_ring(0.0, 1.37, 0.82, 0.18, 0.19, 0.18, sn, 0.84, 0.90),
		_body_ring(0.0, 1.34, 0.64, 0.29, 0.26, 0.24, sn, 0.80, 0.90),      # 둥근 엉덩이(croup)
		_body_ring(0.0, 1.29, 0.42, 0.30, 0.27, 0.24, sn, 0.80, 0.90),      # 허리/배 뒤쪽 올라감
		_body_ring(0.0, 1.25, 0.16, 0.30, 0.27, 0.28, sn, 0.82, 0.92),      # 복부 중앙
		_body_ring(0.0, 1.23, -0.14, 0.31, 0.29, 0.33, sn, 0.80, 0.90),     # 깊은 흉곽
		_body_ring(0.0, 1.26, -0.42, 0.30, 0.34, 0.34, sn, 0.76, 0.86),     # 높은 갑기(withers) + 깊은 가슴
		_body_ring(0.0, 1.24, -0.66, 0.24, 0.27, 0.28, sn, 0.80, 0.86),     # 앞가슴 근육
		_body_ring(0.0, 1.22, -0.78, 0.06, 0.08, 0.08, sn, 0.88, 0.90),
	]
	k.loft(body_rings, true, true, true, 1.25)

	# 2) 높고 우아하게 아치진 목 + 길고 날렵한 말 머리 + 흰 이마 줄(blaze) + 쫑긋한 귀 + 갈기
	_hide(k, HORSE_COAT, 0.07, 0.47)
	_chain_loft(k, [
		[Vector3(0.0, 1.34, -0.44), 0.18, 0.26],
		[Vector3(0.0, 1.54, -0.60), 0.145, 0.22],
		[Vector3(0.0, 1.76, -0.74), 0.118, 0.175],
		[Vector3(0.0, 1.91, -0.84), 0.102, 0.132],
	], 8, true, true, 1.25)

	# 목덜미 위 흐르는 검은 갈기 능선 + 이마 앞머리(forelock)
	_hide(k, HORSE_DARK, 0.06, 0.50)
	_chain_loft(k, [
		[Vector3(0.0, 1.58, -0.40), 0.025, 0.055],
		[Vector3(0.0, 1.74, -0.54), 0.036, 0.085],
		[Vector3(0.0, 1.90, -0.68), 0.034, 0.082],
		[Vector3(0.0, 2.00, -0.81), 0.024, 0.055],
		[Vector3(0.0, 1.96, -0.92), 0.014, 0.026],
	], 6, true, true, 1.1)

	# 말 머리 (넓은 뺨 -> 날렵한 콧등 -> 짙은 벨벳 주둥이)
	var head_rings: Array = _chain_rings([
		[Vector3(0.0, 1.94, -0.80), 0.100, 0.118],
		[Vector3(0.0, 1.88, -0.92), 0.116, 0.132],     # 뺨(jowl)
		[Vector3(0.0, 1.74, -1.06), 0.084, 0.096],     # 콧등
		[Vector3(0.0, 1.62, -1.16), 0.072, 0.078],
		[Vector3(0.0, 1.55, -1.23), 0.068, 0.072],     # 주둥이
		[Vector3(0.0, 1.53, -1.26), 0.038, 0.038],
	], 8)
	_loft_spans(k, head_rings, [
		[0, 3, HORSE_COAT, 0.06, 0.47],
		[3, 5, HORSE_DARK, 0.06, 0.45],
	], 1.2)

	# 이마에서 콧등으로 흐르는 흰 별줄(blaze) + 눈 + 쫑긋 선 뾰족한 귀 2개
	_hide(k, HORSE_BLAZE, 0.04, 0.48)
	_chain_loft(k, [
		[Vector3(0.0, 1.91, -0.99), 0.026, 0.012],
		[Vector3(0.0, 1.78, -1.12), 0.022, 0.010],
		[Vector3(0.0, 1.66, -1.21), 0.016, 0.008],
	], 5, true, true, 1.0)
	for sx: float in [-1.0, 1.0]:
		k.paint(Color("#0d0c0e"), 0.20, 0.0, 0.0)
		k.ball(0.022, Vector3(sx * 0.098, 1.87, -0.96), 6)
		_hide(k, HORSE_COAT, 0.06, 0.47)
		_chain_loft(k, [
			[Vector3(sx * 0.055, 1.98, -0.84), 0.024, 0.026],
			[Vector3(sx * 0.072, 2.05, -0.86), 0.018, 0.022],
			[Vector3(sx * 0.078, 2.11, -0.88), 0.006, 0.008],
		], 6, true, true, 1.0)

	# 3) 길고 날씬한 4다리 (위쪽 근육은 몸통 안쪽에 묻고, 발목·발굽은 짙은 흑갈색 + 말 특유의 발목(pastern) 각도!)
	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var dz: float = -0.08 if idx == 0 else 0.05
		var fl: Array = _chain_rings([
			[Vector3(sx * 0.13, 1.20, -0.48 + dz * 0.2), 0.088, 0.120],
			[Vector3(sx * 0.16, 0.88, -0.49 + dz * 0.5), 0.062, 0.076],
			[Vector3(sx * 0.16, 0.52, -0.50 + dz * 0.8), 0.044, 0.052],   # 무릎(갈색/검정 경계)
			[Vector3(sx * 0.16, 0.24, -0.49 + dz), 0.032, 0.036],         # 가는 정강이
			[Vector3(sx * 0.16, 0.13, -0.48 + dz), 0.038, 0.042],         # 구절(fetlock)
			[Vector3(sx * 0.16, 0.06, -0.53 + dz), 0.034, 0.038],         # 비스듬히 앞으로 뻗은 발목(pastern)
			[Vector3(sx * 0.16, 0.00, -0.56 + dz), 0.048, 0.060],         # 발굽 바닥 y=0
		], 7)
		_loft_spans(k, fl, [
			[0, 2, HORSE_COAT, 0.08, 0.47],
			[2, 5, HORSE_DARK, 0.10, 0.48],
			[5, 6, HOOF_DARK, 0.12, 0.44],
		], 1.2)

	for idx: int in range(2):
		var sx: float = -1.0 if idx == 0 else 1.0
		var dz: float = 0.07 if idx == 0 else -0.05
		var hl: Array = _chain_rings([
			[Vector3(sx * 0.14, 1.26, 0.56 + dz * 0.2), 0.110, 0.158],
			[Vector3(sx * 0.18, 0.90, 0.52 + dz * 0.5), 0.078, 0.108],
			[Vector3(sx * 0.17, 0.58, 0.69 + dz * 0.8), 0.046, 0.062],    # 뒤로 꺾인 비절
			[Vector3(sx * 0.17, 0.25, 0.63 + dz), 0.034, 0.040],
			[Vector3(sx * 0.17, 0.13, 0.61 + dz), 0.038, 0.044],
			[Vector3(sx * 0.17, 0.06, 0.56 + dz), 0.034, 0.038],
			[Vector3(sx * 0.17, 0.00, 0.53 + dz), 0.048, 0.060],
		], 7)
		_loft_spans(k, hl, [
			[0, 2, HORSE_COAT, 0.08, 0.47],
			[2, 5, HORSE_DARK, 0.10, 0.48],
			[5, 6, HOOF_DARK, 0.12, 0.44],
		], 1.2)

	# 4) 풍성하게 아치지며 흘러내리는 검은 말 꼬리
	_hide(k, HORSE_DARK, 0.07, 0.50)
	_chain_loft(k, [
		[Vector3(0.0, 1.43, 0.82), 0.048, 0.052],
		[Vector3(0.0, 1.38, 0.96), 0.068, 0.074],
		[Vector3(0.0, 1.12, 1.05), 0.086, 0.092],
		[Vector3(0.0, 0.78, 1.05), 0.074, 0.080],
		[Vector3(0.0, 0.48, 1.01), 0.042, 0.048],
		[Vector3(0.0, 0.34, 0.98), 0.012, 0.014],
	], 7, true, true, 1.25)


# ==============================================================================
# 공용 새 날개·몸통 도우미 (원점: 몸 가운데, 앞 -Z, LOD 0: 80~300, LOD 1 <= 25%, LOD 2 <= 120)
# ==============================================================================

# 날개 한쪽의 에어포일 단면 고리 배열을 만든다.
# stations: [[x_mag, y, z_lead, chord, thick, camber], ...] (sx: -1 좌, +1 우)
static func _wing_rings(sx: float, stations: Array, four_pt: bool = true) -> Array:
	var rings: Array = []
	for st: Array in stations:
		var x: float = sx * float(st[0])
		var y: float = float(st[1])
		var zl: float = float(st[2])
		var ch: float = float(st[3])
		var th: float = float(st[4])
		var cam: float = float(st[5])
		if four_pt:
			rings.append([
				Vector3(x, y, zl),
				Vector3(x, y + th * 0.68 + cam, zl + ch * 0.35),
				Vector3(x, y - th * 0.05, zl + ch),
				Vector3(x, y - th * 0.32 + cam * 0.4, zl + ch * 0.35),
			])
		else:
			rings.append([
				Vector3(x, y, zl),
				Vector3(x, y + th * 0.75 + cam, zl + ch * 0.40),
				Vector3(x, y - th * 0.15, zl + ch),
			])
	return rings


# 부채꼴 새 꼬리 (얇은 닫힌 4점 단면 로프트)
static func _bird_tail(k: MeshKit, col: Color, y0: float, z0: float, z1: float, w0: float, w1: float, drop: float, rough: float = 0.50) -> void:
	_hide(k, col, 0.04, rough)
	var r0: Array = [
		Vector3(-w0, y0, z0), Vector3(0.0, y0 + 0.012, z0),
		Vector3(w0, y0, z0), Vector3(0.0, y0 - 0.010, z0),
	]
	var r1: Array = [
		Vector3(-w1, y0 + drop, z1), Vector3(0.0, y0 + drop + 0.008, z1 + 0.015),
		Vector3(w1, y0 + drop, z1), Vector3(0.0, y0 + drop - 0.006, z1 + 0.015),
	]
	k.loft([r0, r1], true, true, true, 0.9)


# ==============================================================================
# 5. gull_a (갈매기 — 날개 편 활공 모습)
#    날개폭 ~1.28m, 몸길이 ~0.48m, 원점은 몸 가운데(0,0,0), 앞 -Z
# ==============================================================================
static func _gull_a(k: MeshKit) -> void:
	# LOD 2: ~30 삼각형 (날렵한 V자 갈매기 실루엣)
	if k.lod >= 2:
		_hide(k, GULL_WHITE, 0.03, 0.50)
		_chain_loft(k, [
			[Vector3(0.0, -0.01, 0.22), 0.015, 0.012],
			[Vector3(0.0, 0.01, -0.24), 0.045, 0.040],
		], 3, true, true, 1.0)
		_hide(k, GULL_GREY, 0.04, 0.50)
		for sx: float in [-1.0, 1.0]:
			k.loft(_wing_rings(sx, [
				[0.03, 0.01, -0.08, 0.17, 0.028, 0.01],
				[0.62, 0.02, 0.02, 0.06, 0.010, 0.00],
			], false), true, true, true, 0.9)
		return

	# LOD 1: ~54 삼각형 (<= 22% of LOD 0)
	if k.lod == 1:
		var b1: Array = _chain_rings([
			[Vector3(0.0, -0.01, 0.22), 0.028, 0.014],
			[Vector3(0.0, 0.00, 0.00), 0.058, 0.050],
			[Vector3(0.0, 0.01, -0.25), 0.010, 0.010],
		], 3)
		_loft_spans(k, b1, [[0, 1, GULL_WHITE, 0.03, 0.50], [1, 2, GULL_WHITE, 0.03, 0.50]], 1.1)
		for sx: float in [-1.0, 1.0]:
			var wr1: Array = _wing_rings(sx, [
				[0.03, 0.015, -0.08, 0.18, 0.034, 0.012],
				[0.32, 0.065, -0.06, 0.15, 0.022, 0.010],
				[0.64, 0.015, 0.04, 0.045, 0.008, 0.002],
			], false)
			_loft_spans(k, wr1, [[0, 1, GULL_GREY, 0.04, 0.50], [1, 2, GULL_TIP, 0.04, 0.48]], 1.0)
		return

	# === LOD 0 (~260 삼각형: 유선형 8각 몸통, 노란 부리, 6단 M자 활공 회색 날개 + 검은 날개끝, 부채 꼬리) ===
	var body_r: Array = _chain_rings([
		[Vector3(0.0, -0.005, 0.16), 0.028, 0.022],
		[Vector3(0.0, 0.000, 0.06), 0.058, 0.052],
		[Vector3(0.0, 0.004, -0.04), 0.062, 0.056],
		[Vector3(0.0, 0.015, -0.12), 0.040, 0.040],
		[Vector3(0.0, 0.028, -0.175), 0.038, 0.038],
		[Vector3(0.0, 0.022, -0.212), 0.018, 0.018],
		[Vector3(0.0, 0.010, -0.272), 0.005, 0.006],
	], 8)
	_loft_spans(k, body_r, [
		[0, 5, GULL_WHITE, 0.03, 0.50],
		[5, 6, GULL_BEAK, 0.02, 0.40],
	], 1.2)
	_bird_tail(k, GULL_WHITE, -0.006, 0.14, 0.27, 0.024, 0.072, -0.010, 0.50)

	# 양쪽 갈매기 M자 활공 날개 (6단 에어포일: 안쪽 14도 상승 -> 손목 -> 바깥쪽 살짝 내려가며 뒤로 젖힌 검은 끝)
	for sx: float in [-1.0, 1.0]:
		var wr: Array = _wing_rings(sx, [
			[0.035, 0.012, -0.080, 0.185, 0.038, 0.014],
			[0.145, 0.040, -0.084, 0.178, 0.032, 0.014],
			[0.265, 0.068, -0.074, 0.162, 0.025, 0.012],
			[0.390, 0.064, -0.044, 0.132, 0.018, 0.008],
			[0.520, 0.038, 0.004, 0.092, 0.012, 0.004],
			[0.640, 0.008, 0.058, 0.034, 0.006, 0.001],
		], true)
		_loft_spans(k, wr, [
			[0, 4, GULL_GREY, 0.04, 0.50],
			[4, 5, GULL_TIP, 0.04, 0.48],
		], 1.05)


# ==============================================================================
# 6. gull_b (갈매기 — 날개를 높이 든 날갯짓 모습)
#    날개폭 ~0.98m, 높이 ~0.44m, 원점은 몸 가운데(0,0,0), 앞 -Z
# ==============================================================================
static func _gull_b(k: MeshKit) -> void:
	# LOD 2: ~30 삼각형
	if k.lod >= 2:
		_hide(k, GULL_WHITE, 0.03, 0.50)
		_chain_loft(k, [
			[Vector3(0.0, -0.04, 0.21), 0.015, 0.012],
			[Vector3(0.0, 0.04, -0.23), 0.045, 0.040],
		], 3, true, true, 1.0)
		_hide(k, GULL_GREY, 0.04, 0.50)
		for sx: float in [-1.0, 1.0]:
			k.loft(_wing_rings(sx, [
				[0.03, 0.01, -0.07, 0.17, 0.028, 0.01],
				[0.46, 0.34, 0.06, 0.06, 0.010, 0.00],
			], false), true, true, true, 0.9)
		return

	# LOD 1: ~54 삼각형 (<= 22% of LOD 0)
	if k.lod == 1:
		var b1: Array = _chain_rings([
			[Vector3(0.0, -0.04, 0.22), 0.028, 0.014],
			[Vector3(0.0, 0.00, 0.00), 0.056, 0.048],
			[Vector3(0.0, 0.04, -0.24), 0.010, 0.010],
		], 3)
		_loft_spans(k, b1, [[0, 1, GULL_WHITE, 0.03, 0.50], [1, 2, GULL_WHITE, 0.03, 0.50]], 1.1)
		for sx: float in [-1.0, 1.0]:
			var wr1: Array = _wing_rings(sx, [
				[0.03, 0.015, -0.07, 0.18, 0.034, 0.010],
				[0.24, 0.19, -0.04, 0.15, 0.022, 0.008],
				[0.47, 0.36, 0.08, 0.048, 0.008, 0.002],
			], false)
			_loft_spans(k, wr1, [[0, 1, GULL_GREY, 0.04, 0.50], [1, 2, GULL_TIP, 0.04, 0.48]], 1.0)
		return

	# === LOD 0 (~260 삼각형: 위로 크게 쳐든 V자 날갯짓, 살짝 고개를 든 갈매기) ===
	var body_r: Array = _chain_rings([
		[Vector3(0.0, -0.035, 0.15), 0.028, 0.022],
		[Vector3(0.0, -0.012, 0.05), 0.057, 0.050],
		[Vector3(0.0, 0.008, -0.04), 0.060, 0.054],
		[Vector3(0.0, 0.030, -0.12), 0.039, 0.038],
		[Vector3(0.0, 0.050, -0.172), 0.037, 0.036],
		[Vector3(0.0, 0.046, -0.208), 0.018, 0.018],
		[Vector3(0.0, 0.032, -0.264), 0.005, 0.006],
	], 8)
	_loft_spans(k, body_r, [
		[0, 5, GULL_WHITE, 0.03, 0.50],
		[5, 6, GULL_BEAK, 0.02, 0.40],
	], 1.2)
	_bird_tail(k, GULL_WHITE, -0.036, 0.13, 0.26, 0.024, 0.076, -0.028, 0.50)

	for sx: float in [-1.0, 1.0]:
		var wr: Array = _wing_rings(sx, [
			[0.035, 0.015, -0.075, 0.185, 0.036, 0.012],
			[0.125, 0.095, -0.070, 0.176, 0.030, 0.011],
			[0.215, 0.180, -0.050, 0.158, 0.024, 0.009],
			[0.305, 0.255, -0.012, 0.130, 0.018, 0.007],
			[0.400, 0.325, 0.035, 0.088, 0.012, 0.004],
			[0.485, 0.378, 0.088, 0.036, 0.006, 0.001],
		], true)
		_loft_spans(k, wr, [
			[0, 4, GULL_GREY, 0.04, 0.50],
			[4, 5, GULL_TIP, 0.04, 0.48],
		], 1.05)


# ==============================================================================
# 7. crow_a (까마귀 — 윤기 있는 흑청색 깃털, 묵직한 넓은 날개와 쐐기 꼬리)
#    날개폭 ~1.00m, 몸길이 ~0.50m, 원점은 몸 가운데(0,0,0), 앞 -Z
# ==============================================================================
static func _crow_a(k: MeshKit) -> void:
	# LOD 2: ~30 삼각형
	if k.lod >= 2:
		_hide(k, CROW_BLACK, 0.04, 0.46)
		_chain_loft(k, [
			[Vector3(0.0, -0.01, 0.24), 0.020, 0.014],
			[Vector3(0.0, 0.01, -0.25), 0.050, 0.044],
		], 3, true, true, 1.0)
		for sx: float in [-1.0, 1.0]:
			k.loft(_wing_rings(sx, [
				[0.03, 0.01, -0.09, 0.20, 0.030, 0.01],
				[0.48, -0.03, -0.02, 0.10, 0.010, 0.00],
			], false), true, true, true, 0.9)
		return

	# LOD 1: ~54 삼각형 (<= 22% of LOD 0)
	if k.lod == 1:
		_hide(k, CROW_BLACK, 0.04, 0.46)
		_chain_loft(k, [
			[Vector3(0.0, -0.01, 0.25), 0.036, 0.014],
			[Vector3(0.0, 0.00, 0.00), 0.064, 0.056],
			[Vector3(0.0, 0.01, -0.26), 0.012, 0.012],
		], 3, true, true, 1.1)
		_hide(k, CROW_WING, 0.04, 0.48)
		for sx: float in [-1.0, 1.0]:
			k.loft(_wing_rings(sx, [
				[0.03, 0.012, -0.09, 0.21, 0.036, 0.012],
				[0.25, 0.032, -0.09, 0.19, 0.024, 0.010],
				[0.50, -0.035, -0.02, 0.09, 0.008, 0.002],
			], false), true, true, true, 1.0)
		return

	# === LOD 0 (~260 삼각형: 탄탄한 체구, 굵은 부리, 넓은 흑색 날개, 쐐기형 꼬리) ===
	var body_r: Array = _chain_rings([
		[Vector3(0.0, -0.006, 0.16), 0.034, 0.026],
		[Vector3(0.0, 0.000, 0.06), 0.065, 0.058],
		[Vector3(0.0, 0.004, -0.04), 0.068, 0.062],
		[Vector3(0.0, 0.016, -0.12), 0.046, 0.044],
		[Vector3(0.0, 0.026, -0.175), 0.042, 0.040],
		[Vector3(0.0, 0.020, -0.210), 0.022, 0.022],
		[Vector3(0.0, 0.008, -0.276), 0.006, 0.007],
	], 8)
	_loft_spans(k, body_r, [
		[0, 5, CROW_BLACK, 0.04, 0.45],
		[5, 6, Color("#1a1c20"), 0.05, 0.40],
	], 1.2)
	_bird_tail(k, CROW_BLACK, -0.008, 0.14, 0.31, 0.030, 0.072, -0.012, 0.46)

	# 넓고 힘 있는 까마귀 날개 (갈매기보다 폭이 넓고 둥근 끝단, 아래로 살짝 아치짐)
	_hide(k, CROW_WING, 0.04, 0.47)
	for sx: float in [-1.0, 1.0]:
		var wr: Array = _wing_rings(sx, [
			[0.038, 0.012, -0.092, 0.215, 0.040, 0.016],
			[0.130, 0.034, -0.105, 0.212, 0.034, 0.015],
			[0.225, 0.036, -0.098, 0.198, 0.026, 0.013],
			[0.325, 0.020, -0.078, 0.168, 0.019, 0.009],
			[0.420, -0.008, -0.048, 0.128, 0.012, 0.005],
			[0.505, -0.042, -0.010, 0.078, 0.007, 0.002],
		], true)
		k.loft(wr, true, true, true, 1.05)
