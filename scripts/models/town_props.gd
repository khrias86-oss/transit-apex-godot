class_name TownProps
extends RefCounted

# 도시 생활 소품과 거리 인물(시대별 1950~ / 1975~ / 2000~ / 사람).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(y=0) 가운데.
# 실제 상표·글자 금지. 간판·표지는 도형으로만 표현한다.
# 재질은 MeshKit 공용 셰이더(model_pbr.gdshader) 하나를 쓰며,
# 의복·도장면은 rough <= 0.52로 두어 벽돌·콘크리트 줄눈 오인을 막는다.

static func names() -> Array:
	return [
		"phone_box_a",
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
