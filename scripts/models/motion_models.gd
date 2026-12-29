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


static func names() -> Array:
	return [
		"cow_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"cow_a": _cow_a(k)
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
