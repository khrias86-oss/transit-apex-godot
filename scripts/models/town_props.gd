class_name TownProps
extends RefCounted

# 도시 생활 소품과 거리 인물(시대별 1950~ / 1975~ / 2000~ / 사람).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(y=0) 가운데.
# 실제 상표·글자 금지. 간판·표지는 도형으로만 표현한다.
# 재질은 MeshKit 공용 셰이더(model_pbr.gdshader) 하나를 쓰며,
# 의복·도장면은 rough <= 0.52로 두어 벽돌·콘크리트 줄눈 오인을 막는다.

static func names() -> Array:
	return [
		"phone_box_a", "post_box_a", "bench_a", "bench_b", "hydrant_a", "bin_a",
	]


static func anchors(id: String) -> Dictionary:
	match id:
		"food_cart_a":
			return {"smoke": [Vector3(-0.22, 1.56, -0.18)], "spin": []}
		"manhole_steam_a":
			return {"smoke": [Vector3(0.0, 0.08, 0.0)], "spin": []}
	return {}


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"phone_box_a": _phone_box_a(k)
		"post_box_a": _post_box_a(k)
		"bench_a": _bench_a(k)
		"bench_b": _bench_b(k)
		"hydrant_a": _hydrant_a(k)
		"bin_a": _bin_a(k)
	return k


# ===== 공통 재질·기하 도우미 =====

# 의복·피부·무광 천(셰이더 콘크리트/나무 오인 방지: rough < 0.54)
static func _cloth(k: MeshKit, color: Color, grime: float = 0.06) -> void:
	k.paint(color, 0.52, 0.0, grime)


# 법랑·도장 금속(빨간색 등도 벽돌 무늬로 바뀌지 않게 rough <= 0.48, metal = 0.0)
static func _enamel(k: MeshKit, color: Color, rough: float = 0.36, grime: float = 0.16) -> void:
	k.paint(color, minf(rough, 0.50), 0.0, grime)


# 석재·화강암 소형 받침(거친 알갱이 질감 stuff=7, 작은 받침 중앙에 3.6m 거푸집 줄눈이 갈라지지 않게 rough=0.94)
static func _stone(k: MeshKit, color: Color = Color("#727470"), grime: float = 0.28) -> void:
	k.paint(color, 0.94, 0.0, grime)


# 바깥 방향(outward)에 맞춰 사각형 감는 방향을 고정해 뒤집힌 면을 막는다.
static func _quad_out(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.dot(outward) < 0.0:
		k.quad(a, d, c, b)
	else:
		k.quad(a, b, c, d)


# 두 점을 잇는 각기둥 막대(오른손 좌표계 유지).
static func _strut(k: MeshKit, a: Vector3, b: Vector3, w: float, d: float, bevel: float = 0.0) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	k.box(Vector3(w, length, d), Vector3.ZERO, bevel)
	k.xf = keep


# 두 점을 잇는 둥근 테이퍼 관절(팔다리·지주 등).
static func _limb(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, n: int = 7) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	var h: float = length * 0.5
	var rm: float = lerpf(r0, r1, 0.5) * 1.03
	if k.lod == 0:
		k.lathe([[-h, r0], [0.0, rm], [h, r1]], Vector3.ZERO, "y", n, 1.1, true)
	else:
		k.lathe([[-h, r0], [h, r1]], Vector3.ZERO, "y", maxi(5, n - 2), 1.1, true)
	k.xf = keep


# 3관절(시작-중간-끝)을 부드럽게 잇는 1조각 팔/다리 로프트.
static func _bend_limb(k: MeshKit, p0: Vector3, p1: Vector3, p2: Vector3, r0: float, r1: float, r2: float, n: int = 6) -> void:
	var pts: Array = [p0, p1, p2]
	var rads: Array = [r0, r1, r2]
	var rings: Array = []
	for i: int in range(3):
		var d: Vector3 = (pts[mini(2, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var ref: Vector3 = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
		var sx: Vector3 = ref.cross(d).normalized()
		var sz: Vector3 = sx.cross(d).normalized()
		var ring: Array = []
		var r: float = rads[i]
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			ring.append(pts[i] + (sx * cos(a) + sz * sin(a)) * r)
		rings.append(ring)
	k.loft(rings, true, true, true, 1.1)


# 모따기 사각 고리를 수직(Y)으로 쌓아 올리는 로프트(기둥·돔·받침용).
# stations: [[y, half_x, half_z, corner_chamfer], ...]
static func _chamfer_loft(k: MeshKit, stations: Array, crease: float = 0.55) -> void:
	var rings: Array = []
	for st: Array in stations:
		var y: float = st[0]
		var hx: float = st[1]
		var hz: float = st[2]
		var c: float = minf(float(st[3]), minf(hx, hz) * 0.48)
		rings.append([
			Vector3(-hx + c, y, -hz),
			Vector3(hx - c, y, -hz),
			Vector3(hx, y, -hz + c),
			Vector3(hx, y, hz - c),
			Vector3(hx - c, y, hz),
			Vector3(-hx + c, y, hz),
			Vector3(-hx, y, hz - c),
			Vector3(-hx, y, -hz + c),
		])
	k.loft(rings, true, true, true, crease)


# =========================================================================
# 1. phone_box_a : 1950년대 클래식 돔형 주철 공중전화 부스 (1.06 x 2.52 x 1.06m)
# =========================================================================
static func _phone_box_a(k: MeshKit) -> void:
	var red := Color("#7d1614")
	var red_dark := Color("#540e0d")
	var plinth_col := Color("#4c5054")
	var cream := Color("#ebe3cf")

	# LOD 2 (<= 120 tris): 화강암 받침 + 붉은 본체 + 유리 + 돔 지붕(총 60 tris)
	if k.lod >= 2:
		_stone(k, plinth_col, 0.35)
		k.box(Vector3(1.06, 0.12, 1.06), Vector3(0, 0.06, 0), 0.0)
		_enamel(k, red, 0.38, 0.22)
		k.box(Vector3(0.92, 0.52, 0.92), Vector3(0, 0.38, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(0.84, 1.44, 0.84), Vector3(0, 1.36, 0), 0.0)
		_enamel(k, red, 0.38, 0.22)
		k.box(Vector3(1.00, 0.14, 1.00), Vector3(0, 2.15, 0), 0.0)
		k.cone(0.46, 0.24, 0.26, Vector3(0, 2.35, 0), "y", 6)
		return

	# LOD 1 (<= 25% of LOD 0): 받침 + 하부 패널 + 4 모서리 기둥 + 오목한 유리 + 처마 + 돔
	if k.lod == 1:
		_stone(k, plinth_col, 0.35)
		k.box(Vector3(1.06, 0.10, 1.06), Vector3(0, 0.05, 0), 0.0)
		_enamel(k, red, 0.38, 0.22)
		k.box(Vector3(0.94, 0.52, 0.94), Vector3(0, 0.36, 0), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.11, 1.50, 0.11), Vector3(sx * 0.415, 1.36, sz * 0.415), 0.0)
		# 뒤판은 붉은 주철 벽, 앞·좌·우는 오목한 야간 점등 유리
		k.box(Vector3(0.76, 1.44, 0.08), Vector3(0, 1.34, 0.41), 0.0)
		k.lit_glass()
		k.box(Vector3(0.78, 1.40, 0.78), Vector3(0, 1.34, -0.02), 0.0)
		# 처마 + 빛나는 상단 띠 + 돔 지붕
		_enamel(k, red, 0.38, 0.22)
		k.box(Vector3(1.04, 0.10, 1.04), Vector3(0, 2.12, 0), 0.0)
		k.glow(cream, 0.45, true)
		k.box(Vector3(0.96, 0.07, 0.96), Vector3(0, 2.02, 0), 0.0)
		_enamel(k, red, 0.36, 0.20)
		_chamfer_loft(k, [
			[2.17, 0.48, 0.48, 0.12],
			[2.32, 0.42, 0.42, 0.14],
			[2.44, 0.22, 0.22, 0.09],
			[2.49, 0.06, 0.06, 0.02],
		], 0.65)
		return

	# === LOD 0 ===
	# 1. 화강암 2단 받침(땅에 단단히 접지)
	_stone(k, plinth_col, 0.32)
	k.box(Vector3(1.06, 0.08, 1.06), Vector3(0, 0.04, 0), 0.015)
	_stone(k, Color("#5c6064"), 0.25)
	k.box(Vector3(0.98, 0.05, 0.98), Vector3(0, 0.105, 0), 0.012)

	# 2. 하부 킥플레이트(4면 모두 몰딩 패널)
	_enamel(k, red, 0.36, 0.20)
	k.box(Vector3(0.94, 0.48, 0.94), Vector3(0, 0.37, 0), 0.012)
	_enamel(k, red_dark, 0.40, 0.24)
	# 4면 장식 몰딩 프레임(튀어나온 테두리)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.64, 0.30, 0.028), Vector3(0, 0.37, s * 0.474), 0.0)
		k.box(Vector3(0.028, 0.30, 0.64), Vector3(s * 0.474, 0.37, 0), 0.0)
	_enamel(k, red, 0.35, 0.18)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.54, 0.22, 0.024), Vector3(0, 0.37, s * 0.482), 0.0)
		k.box(Vector3(0.024, 0.22, 0.54), Vector3(s * 0.482, 0.37, 0), 0.0)
	# 허리 띠 몰딩
	k.box(Vector3(0.99, 0.045, 0.99), Vector3(0, 0.625, 0), 0.0)

	# 3. 네 모서리 주철 기둥 + 상단 코니스 띠
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.115, 1.48, 0.115), Vector3(sx * 0.42, 1.38, sz * 0.42), 0.0)
			# 기둥 세로 홈 장식 띠
			k.box(Vector3(0.032, 1.38, 0.018), Vector3(sx * 0.42, 1.38, sz * 0.482), 0.0)
			k.box(Vector3(0.018, 1.38, 0.032), Vector3(sx * 0.482, 1.38, sz * 0.42), 0.0)

	# 4. 뒤벽(+Z)은 주철 솔리드 벽 + 입체 패널 + 통풍 루버(4면 마감)
	k.box(Vector3(0.76, 1.44, 0.08), Vector3(0, 1.35, 0.42), 0.0)
	_enamel(k, red_dark, 0.40, 0.22)
	k.box(Vector3(0.58, 1.24, 0.024), Vector3(0, 1.35, 0.464), 0.0)
	_enamel(k, red, 0.35, 0.18)
	k.box(Vector3(0.48, 1.12, 0.022), Vector3(0, 1.35, 0.472), 0.0)

	# 5. 오목하게 들어간 유리(앞 -Z, 좌 -X, 우 +X — 바깥 기둥보다 0.09m 안쪽)
	k.lit_glass()
	k.box(Vector3(0.74, 1.36, 0.74), Vector3(0, 1.34, -0.02), 0.0)

	# 6. 클래식 3x5 주철 창살(앞·좌·우 3면 모두 정밀 격자)
	_enamel(k, red, 0.36, 0.16)
	# 앞면(-Z) 문틀 + 격자 창살
	k.box(Vector3(0.76, 0.055, 0.045), Vector3(0, 0.675, -0.425), 0.0)
	k.box(Vector3(0.76, 0.055, 0.045), Vector3(0, 1.985, -0.425), 0.0)
	for gx: float in [-0.14, 0.14]:
		k.box(Vector3(0.024, 1.28, 0.032), Vector3(gx, 1.33, -0.410), 0.0)
	for gy: float in [0.94, 1.20, 1.46, 1.72]:
		k.box(Vector3(0.72, 0.022, 0.032), Vector3(0, gy, -0.410), 0.0)
	# 좌·우면(-X, +X) 창틀 + 격자 창살
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.045, 0.055, 0.76), Vector3(sx * 0.425, 0.675, 0.0), 0.0)
		k.box(Vector3(0.045, 0.055, 0.76), Vector3(sx * 0.425, 1.985, 0.0), 0.0)
		for gz: float in [-0.14, 0.14]:
			k.box(Vector3(0.032, 1.28, 0.024), Vector3(sx * 0.410, 1.33, gz), 0.0)
		for gy: float in [0.94, 1.20, 1.46, 1.72]:
			k.box(Vector3(0.032, 0.022, 0.72), Vector3(sx * 0.410, gy, 0.0), 0.0)

	# 7. 문 황동 손잡이 + 경첩(앞면 -Z)
	k.brass()
	k.cyl(0.014, 0.22, Vector3(0.31, 1.12, -0.472), "y", 7)
	k.box(Vector3(0.024, 0.024, 0.048), Vector3(0.31, 1.21, -0.448), 0.0)
	k.box(Vector3(0.024, 0.024, 0.048), Vector3(0.31, 1.03, -0.448), 0.0)
	k.iron()
	for hy: float in [0.82, 1.42, 1.86]:
		k.cyl(0.014, 0.075, Vector3(-0.365, hy, -0.455), "y", 6)

	# 8. 상단 발광 표지 띠(글자 대신 수화기 도형) + 2단 코니스
	_enamel(k, red_dark, 0.38, 0.18)
	k.box(Vector3(1.00, 0.14, 1.00), Vector3(0, 2.07, 0), 0.0)
	# 4면 밤에 빛나는 크림 유리 표지판 + 수화기 실루엣 도형
	k.glow(cream, 0.58, true)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.68, 0.088, 0.024), Vector3(0, 2.07, s * 0.502), 0.0)
		k.box(Vector3(0.024, 0.088, 0.68), Vector3(s * 0.502, 2.07, 0), 0.0)
	_enamel(k, red_dark, 0.40, 0.10)
	# 도형 수화기 아이콘(앞·뒤·좌·우 4면)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.18, 0.018, 0.016), Vector3(0, 2.082, s * 0.514), 0.0)
		k.box(Vector3(0.042, 0.034, 0.016), Vector3(-0.075, 2.064, s * 0.514), 0.0)
		k.box(Vector3(0.042, 0.034, 0.016), Vector3(0.075, 2.064, s * 0.514), 0.0)
		k.box(Vector3(0.016, 0.018, 0.18), Vector3(s * 0.514, 2.082, 0), 0.0)
		k.box(Vector3(0.016, 0.034, 0.042), Vector3(s * 0.514, 2.064, -0.075), 0.0)
		k.box(Vector3(0.016, 0.034, 0.042), Vector3(s * 0.514, 2.064, 0.075), 0.0)

	# 9. 지붕 처마 + 곡면 돔 지붕 + 황동 피니얼
	_enamel(k, red, 0.35, 0.18)
	k.box(Vector3(1.06, 0.052, 1.06), Vector3(0, 2.165, 0), 0.012)
	_chamfer_loft(k, [
		[2.19, 0.48, 0.48, 0.11],
		[2.25, 0.46, 0.46, 0.13],
		[2.32, 0.41, 0.41, 0.14],
		[2.39, 0.31, 0.31, 0.12],
		[2.44, 0.19, 0.19, 0.07],
		[2.48, 0.06, 0.06, 0.02],
	], 1.15)
	k.brass()
	k.cyl(0.036, 0.035, Vector3(0, 2.495, 0), "y", 8)
	k.ball(0.032, Vector3(0, 2.525, 0), 8)


# =========================================================================
# 2. post_box_a : 1950년대 주철 원통 우체통 (0.58 x 1.52 x 0.58m)
# =========================================================================
static func _post_box_a(k: MeshKit) -> void:
	var red := Color("#821614")
	var red_dark := Color("#540f0e")
	var iron_dark := Color("#202328")

	if k.lod >= 2:
		k.iron()
		k.cyl(0.28, 0.22, Vector3(0, 0.11, 0), "y", 6)
		_enamel(k, red, 0.36, 0.20)
		k.cyl(0.23, 1.02, Vector3(0, 0.72, 0), "y", 6)
		k.cone(0.29, 0.08, 0.28, Vector3(0, 1.36, 0), "y", 6)
		return

	if k.lod == 1:
		k.iron()
		k.lathe([[0.0, 0.29], [0.06, 0.29], [0.16, 0.25], [0.22, 0.25]], Vector3.ZERO, "y", 8, 0.6)
		_enamel(k, red, 0.36, 0.20)
		k.lathe([[0.22, 0.225], [1.18, 0.225], [1.22, 0.28], [1.26, 0.28], [1.38, 0.21], [1.46, 0.08]], Vector3.ZERO, "y", 8, 0.7)
		k.iron()
		k.box(Vector3(0.24, 0.08, 0.08), Vector3(0, 1.06, -0.23), 0.0)
		k.paint(Color("#eae4d6"), 0.45, 0.0, 0.12)
		k.box(Vector3(0.18, 0.20, 0.02), Vector3(0, 0.80, -0.225), 0.0)
		return

	# === LOD 0 ===
	# 1. 주철 계단형 원형 받침(땅 접지)
	k.paint(iron_dark, 0.52, 0.65, 0.35)
	k.lathe([
		[0.0, 0.29], [0.05, 0.29], [0.07, 0.265],
		[0.16, 0.255], [0.20, 0.245], [0.23, 0.245],
	], Vector3.ZERO, "y", 14, 0.65)
	# 2. 붉은 주철 원통 몸통 + 허리·상부 몰딩 + 계단형 돔 모자
	_enamel(k, red, 0.35, 0.20)
	k.lathe([
		[0.23, 0.222], [0.26, 0.232], [0.29, 0.222],
		[1.14, 0.222], [1.17, 0.238], [1.20, 0.238],
		[1.22, 0.288], [1.26, 0.290], [1.28, 0.270],
		[1.34, 0.242], [1.40, 0.175], [1.45, 0.085], [1.47, 0.042],
	], Vector3.ZERO, "y", 14, 0.80)
	# 꼭대기 황동 장식 구슬
	k.brass()
	k.cyl(0.036, 0.026, Vector3(0, 1.482, 0), "y", 8)
	k.ball(0.030, Vector3(0, 1.512, 0), 8)
	# 3. 앞면(-Z) 투함구 처마 + 어두운 투입 틈 + 황동 테두리
	_enamel(k, red_dark, 0.38, 0.22)
	k.box(Vector3(0.26, 0.095, 0.085), Vector3(0, 1.055, -0.215), 0.012)
	k.paint(Color("#0d0e10"), 0.85, 0.0, 0.1)
	k.box(Vector3(0.20, 0.038, 0.025), Vector3(0, 1.052, -0.254), 0.0)
	# 빗물 가리개 경사 후드
	_enamel(k, red, 0.34, 0.18)
	k.at(Vector3(0, 1.095, -0.248), Vector3(0.32, 0, 0))
	k.box(Vector3(0.27, 0.022, 0.072), Vector3.ZERO, 0.0)
	k.home()
	# 4. 수거 시각 안내판(글자 대신 도형 막대) + 뒤쪽 수거 문 이음선·열쇠구멍
	k.iron()
	k.box(Vector3(0.21, 0.24, 0.032), Vector3(0, 0.78, -0.218), 0.0)
	k.paint(Color("#ece6d8"), 0.45, 0.0, 0.10)
	k.box(Vector3(0.17, 0.19, 0.018), Vector3(0, 0.78, -0.232), 0.0)
	_enamel(k, red_dark, 0.42, 0.10)
	k.box(Vector3(0.12, 0.024, 0.012), Vector3(0, 0.835, -0.241), 0.0)
	k.iron()
	for dy: float in [0.78, 0.73]:
		k.box(Vector3(0.11, 0.014, 0.012), Vector3(0, dy, -0.241), 0.0)
	# 앞면 하단 양각 엠블럼(글자 없는 육각·원형 메달)
	k.brass()
	k.cyl(0.048, 0.018, Vector3(0, 0.50, -0.222), "z", 8)
	# 뒤쪽(+Z) 수거문 테두리·경첩·자물쇠
	_enamel(k, red_dark, 0.40, 0.22)
	k.box(Vector3(0.24, 0.66, 0.022), Vector3(0, 0.66, 0.216), 0.0)
	k.brass()
	k.cyl(0.016, 0.024, Vector3(0.08, 0.70, 0.228), "z", 6)


# =========================================================================
# 3. bench_a : 1950년대 주철 팔걸이·나무살 공원 벤치 (1.84 x 0.86 x 0.66m)
# =========================================================================
static func _bench_a(k: MeshKit) -> void:
	var iron_green := Color("#233329")
	var wood_col := Color("#7c4f2b")
	var wood_dark := Color("#653e20")

	if k.lod >= 2:
		k.paint(iron_green, 0.48, 0.55, 0.28)
		for sx: float in [-0.76, 0.76]:
			k.box(Vector3(0.08, 0.62, 0.56), Vector3(sx, 0.31, 0.0), 0.0)
		k.wood(wood_col)
		k.box(Vector3(1.82, 0.08, 0.44), Vector3(0, 0.44, -0.04), 0.0)
		k.at(Vector3(0, 0.70, 0.22), Vector3(-0.22, 0, 0))
		k.box(Vector3(1.82, 0.36, 0.06), Vector3.ZERO, 0.0)
		k.home()
		return

	if k.lod == 1:
		k.paint(iron_green, 0.48, 0.55, 0.28)
		for sx: float in [-0.76, 0.76]:
			k.box(Vector3(0.06, 0.05, 0.60), Vector3(sx, 0.025, 0.0), 0.0)
			_strut(k, Vector3(sx, 0.04, -0.25), Vector3(sx, 0.44, -0.20), 0.055, 0.055)
			_strut(k, Vector3(sx, 0.04, 0.24), Vector3(sx, 0.44, 0.18), 0.055, 0.055)
			_strut(k, Vector3(sx, 0.42, 0.18), Vector3(sx, 0.84, 0.29), 0.050, 0.050)
			k.box(Vector3(0.055, 0.04, 0.46), Vector3(sx, 0.62, 0.0), 0.0)
		k.wood(wood_col)
		for sz: float in [-0.17, 0.0, 0.15]:
			k.box(Vector3(1.84, 0.042, 0.11), Vector3(0, 0.45, sz), 0.0)
		for bi: int in range(2):
			var by: float = lerpf(0.58, 0.78, float(bi))
			var bz: float = lerpf(0.21, 0.265, float(bi))
			k.at(Vector3(0, by, bz), Vector3(-0.26, 0, 0))
			k.box(Vector3(1.84, 0.12, 0.036), Vector3.ZERO, 0.0)
			k.home()
		return

	# === LOD 0 ===
	# 1. 좌·우 주철 스크롤 프레임 + 중앙 보강 갈비대 + 하부 사선 타이바
	k.paint(iron_green, 0.46, 0.60, 0.28)
	for sx: float in [-0.74, 0.74]:
		# 바닥 접지 발판(앞·뒤 두 발)
		k.box(Vector3(0.085, 0.032, 0.12), Vector3(sx, 0.016, -0.24), 0.0)
		k.box(Vector3(0.085, 0.032, 0.12), Vector3(sx, 0.016, 0.25), 0.0)
		# 앞다리·뒷다리(약간 바깥으로 벌어진 우아한 경사)
		_strut(k, Vector3(sx, 0.03, -0.24), Vector3(sx, 0.43, -0.19), 0.044, 0.052)
		_strut(k, Vector3(sx, 0.03, 0.25), Vector3(sx, 0.43, 0.16), 0.044, 0.052)
		# 하부 가로 연결대 + 중앙 고리 장식
		_strut(k, Vector3(sx, 0.20, -0.22), Vector3(sx, 0.20, 0.20), 0.032, 0.034)
		k.cyl(0.072, 0.028, Vector3(sx, 0.30, -0.01), "x", 8)
		# 좌판 지지 곡선 들보
		_strut(k, Vector3(sx, 0.425, -0.23), Vector3(sx, 0.415, 0.17), 0.042, 0.045)
		# 등받이 경사 기둥
		_strut(k, Vector3(sx, 0.415, 0.16), Vector3(sx, 0.85, 0.295), 0.042, 0.048)
		# 팔걸이 앞 지주 + 곡선 팔걸이 바
		_strut(k, Vector3(sx, 0.43, -0.18), Vector3(sx, 0.62, -0.16), 0.036, 0.040)
		_strut(k, Vector3(sx, 0.62, -0.19), Vector3(sx, 0.61, 0.21), 0.048, 0.034)
		k.cyl(0.028, 0.050, Vector3(sx, 0.615, -0.195), "x", 8)
	# 중앙 보강 철제 갈비대 + 좌우 흔들림 방지 하부 X자 타이바
	_strut(k, Vector3(0.0, 0.415, -0.21), Vector3(0.0, 0.405, 0.16), 0.032, 0.038)
	_strut(k, Vector3(0.0, 0.405, 0.16), Vector3(0.0, 0.82, 0.285), 0.032, 0.038)
	_strut(k, Vector3(-0.74, 0.20, 0.0), Vector3(0.0, 0.40, 0.0), 0.024, 0.024)
	_strut(k, Vector3(0.74, 0.20, 0.0), Vector3(0.0, 0.40, 0.0), 0.024, 0.024)

	# 2. 좌판 나무살 4개(앞쪽은 살짝 둥글게 내려감)
	var seat_slats: Array = [
		[-0.215, 0.440, 0.14],
		[-0.095, 0.452, 0.02],
		[0.025,  0.446, -0.04],
		[0.140,  0.435, -0.08],
	]
	for i: int in range(seat_slats.size()):
		var sl: Array = seat_slats[i]
		k.wood(wood_col if i % 2 == 0 else wood_dark)
		k.at(Vector3(0, float(sl[1]), float(sl[0])), Vector3(float(sl[2]), 0, 0))
		k.box(Vector3(1.84, 0.036, 0.095), Vector3.ZERO, 0.008)
		k.home()
	# 3. 등받이 나무살 3개(인체공학 기울기)
	var back_slats: Array = [
		[0.545, 0.195],
		[0.675, 0.236],
		[0.805, 0.278],
	]
	for i: int in range(back_slats.size()):
		var bs: Array = back_slats[i]
		k.wood(wood_col if i != 1 else wood_dark)
		k.at(Vector3(0, float(bs[0]), float(bs[1])), Vector3(-0.29, 0, 0))
		k.box(Vector3(1.84, 0.102, 0.032), Vector3.ZERO, 0.008)
		k.home()
	# 4. 황동 볼트 머리 장식
	k.brass()
	for sx: float in [-0.74, 0.0, 0.74]:
		for sz: float in [-0.095, 0.025]:
			k.box(Vector3(0.018, 0.010, 0.018), Vector3(sx, 0.470, sz), 0.0)
		for bs: Array in back_slats:
			k.box(Vector3(0.018, 0.018, 0.012), Vector3(sx, float(bs[0]), float(bs[1]) - 0.018), 0.0)


# =========================================================================
# 4. bench_b : 1950년대 등받이 없는 석재·목재 광장 벤치 (2.04 x 0.48 x 0.60m)
# =========================================================================
static func _bench_b(k: MeshKit) -> void:
	var granite := Color("#8a8b85")
	var granite_dark := Color("#666862")
	var oak := Color("#8a613c")

	if k.lod >= 2:
		_stone(k, granite_dark, 0.30)
		for sx: float in [-0.66, 0.66]:
			k.box(Vector3(0.28, 0.38, 0.50), Vector3(sx, 0.19, 0), 0.0)
		_stone(k, granite, 0.22)
		k.box(Vector3(2.04, 0.10, 0.60), Vector3(0, 0.43, 0), 0.0)
		return

	if k.lod == 1:
		_stone(k, granite_dark, 0.30)
		for sx: float in [-0.66, 0.66]:
			k.box(Vector3(0.32, 0.08, 0.54), Vector3(sx, 0.04, 0), 0.0)
			k.box(Vector3(0.22, 0.28, 0.46), Vector3(sx, 0.22, 0), 0.0)
		_stone(k, granite, 0.22)
		k.box(Vector3(2.04, 0.09, 0.60), Vector3(0, 0.405, 0), 0.0)
		k.wood(oak)
		k.box(Vector3(1.88, 0.032, 0.46), Vector3(0, 0.466, 0), 0.0)
		return

	# === LOD 0 ===
	# 1. 좌·우 조각 화강암 받침다리 2개(계단형 기초 + 모따기 몸통 + 상단 주두)
	for sx: float in [-0.68, 0.68]:
		_stone(k, granite_dark, 0.32)
		k.at(Vector3(sx, 0, 0))
		_chamfer_loft(k, [
			[0.0,  0.17, 0.28, 0.03],
			[0.07, 0.17, 0.28, 0.03],
			[0.10, 0.125, 0.24, 0.025],
			[0.30, 0.115, 0.225, 0.025],
			[0.34, 0.145, 0.26, 0.03],
			[0.37, 0.145, 0.26, 0.03],
		], 0.55)
		k.home()
	# 하부 석재 연결 보(구조감 강화)
	_stone(k, granite_dark, 0.30)
	k.box(Vector3(1.18, 0.08, 0.14), Vector3(0, 0.18, 0), 0.012)
	# 2. 상부 두꺼운 모따기 화강암 벤치 상판
	_stone(k, granite, 0.22)
	k.box(Vector3(2.04, 0.095, 0.60), Vector3(0, 0.415, 0), 0.020)
	# 3. 상판 위에 끼워 넣은 따뜻한 나무 방석살 4개(겨울에도 앉기 좋은 광장 벤치 디테일)
	for i: int in range(4):
		var sz: float = lerpf(-0.18, 0.18, float(i) / 3.0)
		k.wood(oak if i % 2 == 0 else Color("#795332"))
		k.box(Vector3(1.82, 0.028, 0.095), Vector3(0, 0.472, sz), 0.006)
	# 4. 청동 모서리 고정 브래킷 4개
	k.brass()
	for sx: float in [-0.94, 0.94]:
		for sz: float in [-0.25, 0.25]:
			k.box(Vector3(0.055, 0.036, 0.055), Vector3(sx, 0.466, sz), 0.0)


# =========================================================================
# 5. hydrant_a : 1950년대 주철 소화전 (0.50 x 0.90 x 0.50m)
# =========================================================================
static func _hydrant_a(k: MeshKit) -> void:
	var red := Color("#8c1916")
	var cap_col := Color("#c6a03c")

	if k.lod >= 2:
		k.iron()
		k.cyl(0.22, 0.08, Vector3(0, 0.04, 0), "y", 6)
		_enamel(k, red, 0.36, 0.22)
		k.cyl(0.145, 0.64, Vector3(0, 0.40, 0), "y", 6)
		k.cone(0.18, 0.05, 0.18, Vector3(0, 0.81, 0), "y", 6)
		return

	if k.lod == 1:
		k.iron()
		k.cyl(0.22, 0.07, Vector3(0, 0.035, 0), "y", 8)
		_enamel(k, red, 0.36, 0.22)
		k.lathe([[0.07, 0.16], [0.64, 0.145], [0.68, 0.185], [0.72, 0.185], [0.83, 0.10], [0.87, 0.04]], Vector3.ZERO, "y", 8, 0.7)
		k.paint(cap_col, 0.35, 0.4, 0.18)
		k.cyl(0.068, 0.12, Vector3(0, 0.50, -0.16), "z", 6)
		k.cyl(0.052, 0.42, Vector3(0, 0.52, 0.0), "x", 6)
		return

	# === LOD 0 ===
	# 1. 지면 볼트 플랜지 + 볼트 머리 6개
	k.iron()
	k.lathe([[0.0, 0.23], [0.045, 0.23], [0.065, 0.205], [0.09, 0.175]], Vector3.ZERO, "y", 14, 0.6)
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		k.cyl(0.018, 0.028, Vector3(cos(a) * 0.195, 0.055, sin(a) * 0.195), "y", 6)
	# 2. 붉은 주철 몸통 + 허리 리브 + 상부 돔 보닛
	_enamel(k, red, 0.35, 0.22)
	k.lathe([
		[0.09, 0.162], [0.14, 0.150], [0.34, 0.142],
		[0.36, 0.154], [0.38, 0.142], [0.61, 0.138],
		[0.64, 0.178], [0.68, 0.182], [0.70, 0.162],
		[0.75, 0.154], [0.81, 0.112], [0.845, 0.056],
	], Vector3.ZERO, "y", 14, 0.78)
	# 보닛 플랜지 볼트 6개
	k.iron()
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		k.cyl(0.013, 0.022, Vector3(cos(a) * 0.162, 0.692, sin(a) * 0.162), "y", 5)
	# 꼭대기 오각 밸브 조작 너트(황동/노랑)
	k.paint(cap_col, 0.32, 0.55, 0.18)
	k.cyl(0.042, 0.055, Vector3(0, 0.872, 0), "y", 5)
	# 3. 앞면(-Z) 대형 펌프 노즐 + 오각 캡
	_enamel(k, red, 0.35, 0.22)
	k.cyl(0.072, 0.12, Vector3(0, 0.49, -0.155), "z", 10)
	k.paint(cap_col, 0.32, 0.55, 0.18)
	k.cyl(0.078, 0.045, Vector3(0, 0.49, -0.215), "z", 10)
	k.cyl(0.032, 0.030, Vector3(0, 0.49, -0.246), "z", 5)
	# 4. 좌·우(-X, +X) 호스 연결 노즐 + 캡 + 사슬 걸이 막대
	for sx: float in [-1.0, 1.0]:
		_enamel(k, red, 0.35, 0.22)
		k.cyl(0.052, 0.11, Vector3(sx * 0.155, 0.52, 0.0), "x", 10)
		k.paint(cap_col, 0.32, 0.55, 0.18)
		k.cyl(0.058, 0.040, Vector3(sx * 0.210, 0.52, 0.0), "x", 10)
		k.cyl(0.024, 0.026, Vector3(sx * 0.238, 0.52, 0.0), "x", 5)
		# 캡과 몸통을 잇는 짧은 고리 사슬 표현
		k.iron()
		_strut(k, Vector3(sx * 0.215, 0.47, 0.0), Vector3(sx * 0.145, 0.38, 0.0), 0.012, 0.012)


# =========================================================================
# 6. bin_a : 1950년대 주철·나무살 원통 쓰레기통 (0.54 x 1.04 x 0.54m)
# =========================================================================
static func _bin_a(k: MeshKit) -> void:
	var iron_col := Color("#232826")
	var slat_col := Color("#304938")

	if k.lod >= 2:
		k.iron()
		k.cyl(0.20, 0.14, Vector3(0, 0.07, 0), "y", 6)
		_enamel(k, slat_col, 0.48, 0.24)
		k.cyl(0.24, 0.64, Vector3(0, 0.46, 0), "y", 6)
		k.iron()
		k.cone(0.27, 0.08, 0.16, Vector3(0, 0.96, 0), "y", 6)
		return

	if k.lod == 1:
		k.iron()
		k.cyl(0.22, 0.12, Vector3(0, 0.06, 0), "y", 8)
		_enamel(k, slat_col, 0.48, 0.24)
		k.lathe([[0.12, 0.19], [0.76, 0.245]], Vector3.ZERO, "y", 8, 0.7)
		k.iron()
		for i: int in range(4):
			var a: float = TAU * float(i) / 4.0 + PI * 0.25
			k.box(Vector3(0.03, 0.16, 0.03), Vector3(cos(a) * 0.21, 0.84, sin(a) * 0.21), 0.0)
		k.lathe([[0.90, 0.275], [0.96, 0.25], [1.02, 0.10], [1.04, 0.03]], Vector3.ZERO, "y", 8, 0.8)
		return

	# === LOD 0 ===
	# 1. 볼트 고정 주철 받침대
	k.paint(iron_col, 0.50, 0.65, 0.35)
	k.lathe([
		[0.0, 0.23], [0.04, 0.23], [0.06, 0.18],
		[0.14, 0.155], [0.17, 0.205],
	], Vector3.ZERO, "y", 12, 0.6)
	# 2. 내부 어두운 수거통 코어
	k.paint(Color("#15181a"), 0.78, 0.25, 0.40)
	k.lathe([[0.17, 0.175], [0.75, 0.215]], Vector3.ZERO, "y", 12, 0.7)
	# 3. 바깥 둘러싼 10개 세로 살대(원둘레 접선 방향으로 정렬) + 상·하 주철 테두리 띠
	_enamel(k, slat_col, 0.46, 0.22)
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0
		var r_mid: float = 0.220
		var rad := Vector3(cos(a), 0.0, sin(a))
		var tang := Vector3(-sin(a), 0.0, cos(a))
		var up_tilt := (Vector3(0, 0.58, 0) + rad * 0.044).normalized()
		var out_n := tang.cross(up_tilt).normalized()
		var keep: Transform3D = k.xf
		k.xf = Transform3D(Basis(tang, up_tilt, out_n), Vector3(rad.x * r_mid, 0.47, rad.z * r_mid))
		k.box(Vector3(0.064, 0.59, 0.022), Vector3.ZERO, 0.0)
		k.xf = keep
	k.paint(iron_col, 0.48, 0.68, 0.30)
	k.cyl(0.226, 0.036, Vector3(0, 0.26, 0), "y", 12)
	k.cyl(0.264, 0.042, Vector3(0, 0.755, 0), "y", 12)
	# 4. 4개 기둥으로 떠받친 빗물 가리개 돔 지붕(사방 투입구 개방)
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		_strut(k, Vector3(cos(a) * 0.232, 0.755, sin(a) * 0.232), Vector3(cos(a) * 0.248, 0.915, sin(a) * 0.248), 0.026, 0.026)
	k.lathe([
		[0.905, 0.275], [0.930, 0.278], [0.975, 0.235],
		[1.015, 0.145], [1.035, 0.050],
	], Vector3.ZERO, "y", 14, 0.85)
	k.brass()
	k.ball(0.026, Vector3(0, 1.045, 0), 7)
