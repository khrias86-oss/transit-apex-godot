class_name TownProps
extends RefCounted

# 도시 생활 소품과 거리 인물(시대별 1950~ / 1975~ / 2000~ / 사람).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(y=0) 가운데.
# 실제 상표·글자 금지. 간판·표지는 도형으로만 표현한다.
# 재질은 MeshKit 공용 셰이더(model_pbr.gdshader) 하나를 쓰며,
# 의복·도장면은 rough <= 0.52로 두어 벽돌·콘크리트 줄눈 오인을 막는다.

static func names() -> Array:
	return [
		"phone_box_a", "post_box_a", "bench_a", "bench_b", "fruit_stall_a",
		"food_cart_a", "barber_pole_a", "street_clock_a", "hydrant_a", "bin_a",
		"manhole_steam_a",
		"bus_shelter_ad_a", "kiosk_a", "traffic_light_a", "crossing_sign_a",
		"playground_a", "tennis_a", "pool_a",
		"atm_a", "bike_share_a", "ev_charger_a", "food_truck_a", "cafe_table_a",
		"sculpture_a", "billboard_a", "solar_lamp_a", "delivery_bot_a", "scooter_a",
		"person_sit_a", "person_dog_a", "person_kid_a", "person_bike_a",
		"person_stroller_a", "busker_a", "worker_a",
	]


static func anchors(id: String) -> Dictionary:
	match id:
		"food_cart_a":
			return {"smoke": [Vector3(0.0, 1.50, -0.18)], "spin": []}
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
		"fruit_stall_a": _fruit_stall_a(k)
		"food_cart_a": _food_cart_a(k)
		"barber_pole_a": _barber_pole_a(k)
		"street_clock_a": _street_clock_a(k)
		"hydrant_a": _hydrant_a(k)
		"bin_a": _bin_a(k)
		"manhole_steam_a": _manhole_steam_a(k)
		"bus_shelter_ad_a": _bus_shelter_ad_a(k)
		"kiosk_a": _kiosk_a(k)
		"traffic_light_a": _traffic_light_a(k)
		"crossing_sign_a": _crossing_sign_a(k)
		"playground_a": _playground_a(k)
		"tennis_a": _tennis_a(k)
		"pool_a": _pool_a(k)
		"atm_a": _atm_a(k)
		"bike_share_a": _bike_share_a(k)
		"ev_charger_a": _ev_charger_a(k)
		"food_truck_a": _food_truck_a(k)
		"cafe_table_a": _cafe_table_a(k)
		"sculpture_a": _sculpture_a(k)
		"billboard_a": _billboard_a(k)
		"solar_lamp_a": _solar_lamp_a(k)
		"delivery_bot_a": _delivery_bot_a(k)
		"scooter_a": _scooter_a(k)
		"person_sit_a": _person_sit_a(k)
		"person_dog_a": _person_dog_a(k)
		"person_kid_a": _person_kid_a(k)
		"person_bike_a": _person_bike_a(k)
		"person_stroller_a": _person_stroller_a(k)
		"busker_a": _busker_a(k)
		"worker_a": _worker_a(k)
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


# =========================================================================
# 7. manhole_steam_a : 1950년대 주철 도로 맨홀(증기 배출 구멍, 1.16 x 0.07 x 1.16m)
# =========================================================================
static func _manhole_steam_a(k: MeshKit) -> void:
	var apron_col := Color("#5b5d5a")
	var iron_outer := Color("#2e3034")
	var iron_lid := Color("#3d3f44")

	if k.lod >= 2:
		_stone(k, apron_col, 0.42)
		k.cyl(0.56, 0.03, Vector3(0, 0.015, 0), "y", 6)
		k.paint(iron_lid, 0.56, 0.62, 0.48)
		k.cyl(0.42, 0.03, Vector3(0, 0.042, 0), "y", 6)
		return

	if k.lod == 1:
		_stone(k, apron_col, 0.42)
		k.cyl(0.57, 0.026, Vector3(0, 0.013, 0), "y", 8)
		k.paint(iron_outer, 0.58, 0.60, 0.48)
		k.cyl(0.47, 0.036, Vector3(0, 0.030, 0), "y", 8)
		k.paint(iron_lid, 0.56, 0.62, 0.45)
		k.lathe([[0.044, 0.41], [0.062, 0.36], [0.068, 0.05]], Vector3.ZERO, "y", 8, 0.8)
		return

	# === LOD 0 ===
	# 1. 도로 포장과 맞닿는 모따기 석재/콘크리트 테두리 링
	_stone(k, apron_col, 0.44)
	k.lathe([[0.0, 0.58], [0.018, 0.58], [0.030, 0.53], [0.030, 0.45]], Vector3.ZERO, "y", 16, 0.55)
	# 2. 주철 바깥 프레임 링 + 고정 러그 4개
	k.paint(iron_outer, 0.58, 0.62, 0.50)
	k.lathe([[0.026, 0.485], [0.046, 0.485], [0.050, 0.445], [0.042, 0.415]], Vector3.ZERO, "y", 16, 0.55)
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		k.box(Vector3(0.06, 0.028, 0.06), Vector3(cos(a) * 0.46, 0.044, sin(a) * 0.46), 0.0)
	# 3. 살짝 볼록한 주철 맨홀 뚜껑 + 동심원 양각 링 + 8방향 방사형 미끄럼방지 리브
	k.paint(iron_lid, 0.54, 0.64, 0.46)
	k.lathe([[0.040, 0.415], [0.054, 0.405], [0.064, 0.22], [0.068, 0.03]], Vector3.ZERO, "y", 16, 0.85)
	# 동심원 돋을무늬 2줄 + 중앙 육각 보스
	k.paint(iron_outer, 0.56, 0.66, 0.42)
	k.cyl(0.11, 0.014, Vector3(0, 0.068, 0), "y", 6)
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		var p0 := Vector3(cos(a) * 0.12, 0.066, sin(a) * 0.12)
		var p1 := Vector3(cos(a) * 0.37, 0.058, sin(a) * 0.37)
		_strut(k, p0, p1, 0.022, 0.014)
	# 4. 증기 배출 구멍 6개(어두운 구멍) + 양쪽 들어 올리는 홈 2개
	k.paint(Color("#0c0d0f"), 0.90, 0.0, 0.2)
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + PI / 6.0
		k.cyl(0.028, 0.012, Vector3(cos(a) * 0.24, 0.064, sin(a) * 0.24), "y", 6)
	for sx: float in [-0.36, 0.36]:
		k.box(Vector3(0.045, 0.014, 0.028), Vector3(sx, 0.056, 0), 0.0)


# =========================================================================
# 8. barber_pole_a : 1950년대 클래식 스탠딩 이발소 회전 간판 (0.48 x 2.26 x 0.48m)
# =========================================================================
static func _barber_pole_a(k: MeshKit) -> void:
	var base_dark := Color("#1f242c")
	var stripe_red := Color("#9b1d1c")
	var stripe_blue := Color("#1c3d7a")
	var stripe_white := Color("#f2eee4")

	if k.lod >= 2:
		k.iron()
		k.cyl(0.22, 0.90, Vector3(0, 0.45, 0), "y", 6)
		_enamel(k, stripe_red, 0.36, 0.12)
		k.cyl(0.13, 0.96, Vector3(0, 1.42, 0), "y", 6)
		k.glow(stripe_white, 0.55, true)
		k.ball(0.14, Vector3(0, 2.08, 0), 6)
		return

	if k.lod == 1:
		k.paint(base_dark, 0.46, 0.62, 0.25)
		k.lathe([[0.0, 0.24], [0.08, 0.23], [0.16, 0.16], [0.88, 0.11], [0.96, 0.16]], Vector3.ZERO, "y", 8, 0.7)
		# 간략 3색 띠 원통
		var cols1: Array = [stripe_red, stripe_white, stripe_blue]
		for si: int in range(6):
			var y0: float = lerpf(1.00, 1.88, float(si) / 6.0)
			var y1: float = lerpf(1.00, 1.88, float(si + 1) / 6.0)
			var c: Color = cols1[si % 3]
			if si % 3 == 1:
				k.glow(c, 0.40, true)
			else:
				_enamel(k, c, 0.30, 0.08)
			k.cyl(0.125, y1 - y0, Vector3(0, (y0 + y1) * 0.5, 0), "y", 8)
		k.bright_steel()
		k.cyl(0.155, 0.09, Vector3(0, 1.93, 0), "y", 8)
		k.glow(stripe_white, 0.65, true)
		k.ball(0.135, Vector3(0, 2.11, 0), 8)
		return

	# === LOD 0 ===
	# 1. 주철 계단형 원형 받침 기둥(지면 접지)
	k.paint(base_dark, 0.44, 0.62, 0.26)
	k.lathe([
		[0.0, 0.24], [0.05, 0.24], [0.08, 0.215], [0.16, 0.185],
		[0.24, 0.145], [0.34, 0.120], [0.76, 0.105], [0.84, 0.128],
		[0.92, 0.155],
	], Vector3.ZERO, "y", 14, 0.75)
	# 하단·상단 크롬 돔형 캡(리브 몰딩 포함)
	k.bright_steel()
	k.lathe([
		[0.92, 0.158], [0.97, 0.162], [1.01, 0.145], [1.03, 0.132],
	], Vector3.ZERO, "y", 14, 0.7)
	k.lathe([
		[1.87, 0.132], [1.89, 0.148], [1.94, 0.165], [1.98, 0.142], [2.00, 0.105],
	], Vector3.ZERO, "y", 14, 0.7)

	# 2. 360도 나선형 빨강·하양·파랑 회전 원통(10단 x 9분할 = 180 tris, 모든 각도에서 선명한 사선 줄무늬)
	var rows: int = 10
	var sectors: int = 9
	var r_drum: float = 0.118
	var y_bot: float = 1.03
	var y_top: float = 1.87
	var twist_per_row: float = TAU / 9.0 * 0.42
	for ri: int in range(rows):
		var ya: float = lerpf(y_bot, y_top, float(ri) / float(rows))
		var yb: float = lerpf(y_bot, y_top, float(ri + 1) / float(rows))
		var tw0: float = float(ri) * twist_per_row
		var tw1: float = float(ri + 1) * twist_per_row
		for si: int in range(sectors):
			var band: int = si % 3
			if band == 0:
				_enamel(k, stripe_red, 0.24, 0.04)
			elif band == 1:
				k.glow(stripe_white, 0.36, true)
			else:
				_enamel(k, stripe_blue, 0.24, 0.04)
			var a00: float = TAU * float(si) / float(sectors) + tw0
			var a10: float = TAU * float(si + 1) / float(sectors) + tw0
			var a01: float = TAU * float(si) / float(sectors) + tw1
			var a11: float = TAU * float(si + 1) / float(sectors) + tw1
			var p00 := Vector3(cos(a00) * r_drum, ya, sin(a00) * r_drum)
			var p10 := Vector3(cos(a10) * r_drum, ya, sin(a10) * r_drum)
			var p11 := Vector3(cos(a11) * r_drum, yb, sin(a11) * r_drum)
			var p01 := Vector3(cos(a01) * r_drum, yb, sin(a01) * r_drum)
			var am: float = (a00 + a10 + a01 + a11) * 0.25
			_quad_out(k, p00, p10, p11, p01, Vector3(cos(am), 0.0, sin(am)))

	# 3. 유리 보호용 4개 세로 크롬 가드 봉
	k.bright_steel()
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		k.cyl(0.010, 0.88, Vector3(cos(a) * 0.142, 1.45, sin(a) * 0.142), "y", 6)

	# 4. 상단 유백색 유리구(밤에 따뜻하게 점등) + 황동 장식 꼭지
	k.glow(Color("#fff4dc"), 0.72, true)
	k.ball(0.132, Vector3(0, 2.12, 0), 12)
	k.brass()
	k.cyl(0.028, 0.032, Vector3(0, 2.255, 0), "y", 8)


# =========================================================================
# 9. street_clock_a : 1950년대 주철 가로 시계탑 (0.86 x 3.68 x 0.50m)
# =========================================================================
static func _street_clock_a(k: MeshKit) -> void:
	var iron_dark := Color("#202624")
	var dial_col := Color("#f5ebd2")

	if k.lod >= 2:
		k.paint(iron_dark, 0.48, 0.60, 0.30)
		k.cyl(0.24, 0.64, Vector3(0, 0.32, 0), "y", 6)
		k.cyl(0.10, 2.05, Vector3(0, 1.66, 0), "y", 6)
		k.cyl(0.38, 0.24, Vector3(0, 3.06, 0), "z", 8)
		k.glow(dial_col, 0.55, true)
		k.cyl(0.30, 0.27, Vector3(0, 3.06, 0), "z", 8)
		return

	if k.lod == 1:
		_stone(k, Color("#565956"), 0.34)
		k.cyl(0.32, 0.12, Vector3(0, 0.06, 0), "y", 8)
		k.paint(iron_dark, 0.48, 0.62, 0.28)
		k.lathe([[0.12, 0.24], [0.68, 0.17], [0.76, 0.12], [2.58, 0.088], [2.72, 0.15]], Vector3.ZERO, "y", 8, 0.7)
		k.cyl(0.41, 0.24, Vector3(0, 3.08, 0), "z", 10)
		k.glow(dial_col, 0.58, true)
		k.cyl(0.33, 0.265, Vector3(0, 3.08, 0), "z", 10)
		k.paint(iron_dark, 0.46, 0.64, 0.25)
		k.cone(0.12, 0.02, 0.24, Vector3(0, 3.58, 0), "y", 6)
		return

	# === LOD 0 ===
	# 1. 화강암 팔각 받침 + 주철 장식 기단 + 가늘어지는 세로 기둥 + 칼라 링
	_stone(k, Color("#585b58"), 0.32)
	k.cyl(0.33, 0.11, Vector3(0, 0.055, 0), "y", 8)
	k.paint(iron_dark, 0.46, 0.64, 0.28)
	k.lathe([
		[0.11, 0.275], [0.16, 0.275], [0.22, 0.225], [0.56, 0.205],
		[0.64, 0.225], [0.70, 0.175], [0.78, 0.128], [1.42, 0.106],
		[1.46, 0.132], [1.50, 0.104], [2.46, 0.086], [2.52, 0.122],
		[2.58, 0.104], [2.70, 0.155],
	], Vector3.ZERO, "y", 14, 0.75)
	# 시계 몸체를 받치는 좌·우 곡선 스크롤 브래킷
	for sx: float in [-1.0, 1.0]:
		_strut(k, Vector3(sx * 0.09, 2.50, 0), Vector3(sx * 0.26, 2.74, 0), 0.040, 0.044)
		_strut(k, Vector3(sx * 0.26, 2.74, 0), Vector3(sx * 0.34, 2.94, 0), 0.036, 0.040)
		k.cyl(0.045, 0.038, Vector3(sx * 0.18, 2.66, 0), "z", 8)

	# 2. 양면 원형 주철 시계 본체 + 황동 베젤 + 야간 점등 다이얼
	k.paint(iron_dark, 0.44, 0.66, 0.24)
	k.cyl(0.42, 0.24, Vector3(0, 3.08, 0), "z", 18, 0.015)
	k.brass()
	k.cyl(0.375, 0.268, Vector3(0, 3.08, 0), "z", 18)
	k.glow(dial_col, 0.60, true)
	k.cyl(0.340, 0.280, Vector3(0, 3.08, 0), "z", 18)

	# 3. 앞(-Z)·뒤(+Z) 양면 12시 눈금과 10시 10분 시침·분침
	k.paint(Color("#16181c"), 0.50, 0.2, 0.05)
	for sz: float in [-1.0, 1.0]:
		var fz: float = sz * 0.145
		# 12개 시각 눈금(3·6·9·12시는 굵게)
		for ti: int in range(12):
			var a: float = TAU * float(ti) / 12.0
			var major: bool = (ti % 3 == 0)
			var r0: float = 0.255 if major else 0.275
			var r1: float = 0.315
			_strut(k, Vector3(sin(a) * r0, 3.08 + cos(a) * r0, fz), Vector3(sin(a) * r1, 3.08 + cos(a) * r1, fz), 0.022 if major else 0.012, 0.010)
		# 중앙 축 핀 + 시침(10시 방향) + 분침(2시 방향)
		k.cyl(0.022, 0.018, Vector3(0, 3.08, fz), "z", 7)
		_strut(k, Vector3(0, 3.08, fz + sz * 0.004), Vector3(-0.14 * sz, 3.16, fz + sz * 0.004), 0.024, 0.008)
		_strut(k, Vector3(0, 3.08, fz + sz * 0.008), Vector3(0.19 * sz, 3.21, fz + sz * 0.008), 0.017, 0.008)

	# 4. 상단 주철 왕관 장식과 황동 첨탑 피니얼
	k.paint(iron_dark, 0.44, 0.66, 0.24)
	k.lathe([
		[3.46, 0.14], [3.51, 0.155], [3.56, 0.10], [3.62, 0.045], [3.68, 0.012],
	], Vector3.ZERO, "y", 10, 0.75)
	k.brass()
	k.ball(0.032, Vector3(0, 3.57, 0), 8)


# =========================================================================
# 10. fruit_stall_a : 1950년대 줄무늬 차양 과일 가판대 (2.76 x 2.48 x 1.66m)
# =========================================================================
static func _fruit_stall_a(k: MeshKit) -> void:
	var wood_main := Color("#7d5633")
	var wood_dark := Color("#5c3d22")
	var wood_crate := Color("#9a7349")
	var awn_red := Color("#8f2420")
	var awn_cream := Color("#ece4d2")

	if k.lod >= 2:
		k.wood(wood_main)
		k.box(Vector3(2.60, 0.90, 1.24), Vector3(0, 0.45, 0), 0.0)
		_enamel(k, Color("#d46e1c"), 0.45, 0.10)
		k.box(Vector3(2.36, 0.24, 0.96), Vector3(0, 1.02, 0.04), 0.0)
		_enamel(k, awn_red, 0.50, 0.16)
		k.at(Vector3(0, 2.20, 0), Vector3(-0.24, 0, 0))
		k.box(Vector3(2.76, 0.14, 1.66), Vector3.ZERO, 0.0)
		k.home()
		return

	if k.lod == 1:
		k.wood(wood_dark)
		k.box(Vector3(2.64, 0.10, 1.28), Vector3(0, 0.05, 0), 0.0)
		k.wood(wood_main)
		k.box(Vector3(2.56, 0.78, 1.18), Vector3(0, 0.49, 0), 0.0)
		for sx: float in [-1.24, 1.24]:
			for sz: float in [-0.56, 0.56]:
				var ph: float = 2.04 if sz < 0.0 else 2.34
				k.box(Vector3(0.08, ph, 0.08), Vector3(sx, ph * 0.5, sz), 0.0)
		# 간략 3색 과일 진열 덩어리
		var fcols1: Array = [Color("#d96c18"), Color("#a8221e"), Color("#56862e")]
		for ci: int in range(3):
			var cx: float = lerpf(-0.78, 0.78, float(ci) / 2.0)
			k.wood(wood_crate)
			k.box(Vector3(0.72, 0.16, 0.92), Vector3(cx, 0.96, 0.04), 0.0)
			_enamel(k, fcols1[ci], 0.46, 0.08)
			k.box(Vector3(0.64, 0.14, 0.80), Vector3(cx, 1.10, 0.04), 0.0)
		# 줄무늬 차양 5조각(앞쪽 -Z로 내려가는 경사: X회전 음수)
		for si: int in range(5):
			var sx: float = lerpf(-1.08, 1.08, float(si) / 4.0)
			_cloth(k, awn_red if si % 2 == 0 else awn_cream, 0.12)
			k.at(Vector3(sx, 2.20, 0.0), Vector3(-0.24, 0, 0))
			k.box(Vector3(0.55, 0.06, 1.64), Vector3.ZERO, 0.0)
			k.home()
		return

	# === LOD 0 ===
	# 1. 지면 나무 바닥레일 + 판자 카운터 본체(앞·뒤·좌·우 패널 마감)
	k.wood(wood_dark)
	k.box(Vector3(2.64, 0.08, 1.28), Vector3(0, 0.04, 0), 0.0)
	k.wood(wood_main)
	k.box(Vector3(2.54, 0.76, 1.16), Vector3(0, 0.46, 0), 0.0)
	# 앞면·옆면·뒷면 나무 테두리 프레임(상자 밋밋함 해소)
	k.wood(wood_dark)
	k.box(Vector3(2.62, 0.06, 1.24), Vector3(0, 0.84, 0), 0.0)
	for px: float in [-1.24, -0.42, 0.42, 1.24]:
		k.box(Vector3(0.075, 0.74, 1.21), Vector3(px, 0.46, 0), 0.0)
	# 앞쪽 손님용 좁은 선반
	k.wood(wood_crate)
	k.box(Vector3(2.44, 0.04, 0.16), Vector3(0, 0.80, -0.64), 0.0)

	# 2. 네 모서리 나무 기둥 + 상단 들보 + 대각 버팀대
	k.wood(wood_dark)
	for sx: float in [-1.24, 1.24]:
		k.box(Vector3(0.08, 2.02, 0.08), Vector3(sx, 1.01, -0.56), 0.0)
		k.box(Vector3(0.08, 2.30, 0.08), Vector3(sx, 1.15, 0.56), 0.0)
		_strut(k, Vector3(sx, 2.00, -0.56), Vector3(sx, 2.28, 0.56), 0.065, 0.075)
		_strut(k, Vector3(sx, 1.72, -0.56), Vector3(sx, 2.02, -0.24), 0.048, 0.048)
		_strut(k, Vector3(sx, 1.98, 0.56), Vector3(sx, 2.26, 0.24), 0.048, 0.048)
	k.box(Vector3(2.60, 0.075, 0.075), Vector3(0, 2.00, -0.56), 0.0)
	k.box(Vector3(2.60, 0.075, 0.075), Vector3(0, 2.28, 0.56), 0.0)

	# 3. 2단 경사 진열대 + 6개 나무 상자 + 형형색색 과일 더미
	k.wood(wood_main)
	k.box(Vector3(2.44, 0.18, 0.48), Vector3(0, 0.94, 0.28), 0.0)
	var crate_specs: Array = [
		[-0.80, -0.22, 0.90, 0.12, Color("#de6f18"), 0.072],  # 오렌지
		[0.00,  -0.22, 0.90, 0.12, Color("#a9201c"), 0.070],  # 빨간 사과
		[0.80,  -0.22, 0.90, 0.12, Color("#d8b622"), 0.064],  # 레몬
		[-0.80,  0.26, 1.07, 0.14, Color("#4c822b"), 0.085],  # 청사과/멜론
		[0.00,   0.26, 1.07, 0.14, Color("#732c52"), 0.068],  # 자두/포도
		[0.80,   0.26, 1.07, 0.14, Color("#c94c24"), 0.078],  # 복숭아/감
	]
	for cs: Array in crate_specs:
		var cx: float = cs[0]
		var cz: float = cs[1]
		var cy: float = cs[2]
		var tilt: float = cs[3]
		var fcol: Color = cs[4]
		var fr: float = cs[5]
		k.at(Vector3(cx, cy, cz), Vector3(-tilt, 0, 0))
		k.wood(wood_crate)
		# 상자 바닥 + 네 벽(속이 파인 나무 상자)
		k.box(Vector3(0.68, 0.025, 0.42), Vector3(0, 0.012, 0), 0.0)
		for sz: float in [-0.20, 0.20]:
			k.box(Vector3(0.68, 0.13, 0.024), Vector3(0, 0.07, sz), 0.0)
		for sx: float in [-0.33, 0.33]:
			k.box(Vector3(0.024, 0.13, 0.38), Vector3(sx, 0.07, 0), 0.0)
		# 과일 덩어리(상자 안을 가득 채우는 입체 과일 더미, 삼각형 예산 1,500 이내 유지)
		_enamel(k, fcol, 0.44, 0.05)
		k.box(Vector3(0.60, 0.085, 0.34), Vector3(0, 0.068, 0.0), 0.0)
		for fx: float in [-0.15, 0.15]:
			k.ball(fr * 1.20, Vector3(fx, 0.125, -0.02), 5)
		k.home()

	# 4. 줄무늬 천 차양(빨강·크림 7줄, 앞쪽 -Z로 완만히 기울어짐) + 앞·뒤 발란스 자락
	var stripes: int = 7
	var sw: float = 2.76 / float(stripes)
	var awn_tilt: float = -0.26
	var awn_yc: float = 2.23
	var half_len: float = 0.84
	var dz_eave: float = half_len * cos(awn_tilt)
	var dy_eave: float = half_len * sin(-awn_tilt)
	for si: int in range(stripes):
		var sx: float = -1.38 + sw * (float(si) + 0.5)
		_cloth(k, awn_red if si % 2 == 0 else awn_cream, 0.12)
		k.at(Vector3(sx, awn_yc, 0.0), Vector3(awn_tilt, 0, 0))
		k.box(Vector3(sw + 0.004, 0.045, half_len * 2.0), Vector3.ZERO, 0.0)
		k.home()
		# 앞(-Z)·뒤(+Z) 처마 끝에서 곧장 늘어뜨린 발란스(틈새 없음)
		k.box(Vector3(sw + 0.004, 0.18, 0.032), Vector3(sx, awn_yc - dy_eave - 0.085, -dz_eave), 0.0)
		k.box(Vector3(sw + 0.004, 0.13, 0.032), Vector3(sx, awn_yc + dy_eave - 0.060, dz_eave), 0.0)

	# 5. 앞 기둥에 매달린 황동 저울 + 야간 따뜻한 시장 전구
	k.brass()
	k.cyl(0.010, 0.24, Vector3(1.06, 1.88, -0.56), "y", 6)
	k.cone(0.11, 0.03, 0.05, Vector3(1.06, 1.74, -0.56), "y", 8)
	k.iron()
	k.cyl(0.008, 0.16, Vector3(0.0, 2.04, -0.26), "y", 5)
	k.paint(Color("#2a322d"), 0.45, 0.55, 0.20)
	k.cone(0.12, 0.04, 0.07, Vector3(0.0, 1.96, -0.26), "y", 8)
	k.glow(Color("#ffda8e"), 0.82, true)
	k.ball(0.048, Vector3(0.0, 1.91, -0.26), 7)


# =========================================================================
# 11. food_cart_a : 1950년대 김 나는 길거리 음식 손수레 (1.36 x 2.32 x 2.08m)
# =========================================================================
static func _food_cart_a(k: MeshKit) -> void:
	var teal := Color("#295c5a")
	var cream := Color("#e8dec8")
	var wood_col := Color("#744d2c")
	var awn_amber := Color("#b86b1e")

	if k.lod >= 2:
		k.rubber()
		for sx: float in [-0.58, 0.58]:
			k.cyl(0.34, 0.07, Vector3(sx, 0.34, 0.05), "x", 6)
		_enamel(k, teal, 0.42, 0.20)
		k.box(Vector3(1.02, 0.58, 1.38), Vector3(0, 0.72, 0.0), 0.0)
		k.copper()
		k.cyl(0.18, 0.32, Vector3(0, 1.16, -0.18), "y", 6)
		_cloth(k, awn_amber, 0.14)
		k.box(Vector3(1.34, 0.12, 1.66), Vector3(0, 2.16, -0.02), 0.0)
		return

	if k.lod == 1:
		k.iron()
		for sx: float in [-0.58, 0.58]:
			k.cyl(0.35, 0.065, Vector3(sx, 0.35, 0.04), "x", 8)
		k.box(Vector3(1.06, 0.06, 0.06), Vector3(0, 0.35, 0.04), 0.0)
		for sx: float in [-0.40, 0.40]:
			k.box(Vector3(0.05, 0.44, 0.05), Vector3(sx, 0.22, -0.58), 0.0)
		_enamel(k, teal, 0.42, 0.20)
		k.box(Vector3(1.02, 0.56, 1.40), Vector3(0, 0.72, 0.0), 0.0)
		k.wood(wood_col)
		for sx: float in [-0.36, 0.36]:
			k.box(Vector3(0.045, 0.045, 0.52), Vector3(sx, 0.88, 0.90), 0.0)
		k.copper()
		k.cyl(0.20, 0.24, Vector3(0, 1.14, -0.18), "y", 8)
		k.brass()
		k.cyl(0.042, 0.24, Vector3(0, 1.38, -0.18), "y", 6)
		k.iron()
		for sx: float in [-0.48, 0.48]:
			for sz: float in [-0.66, 0.66]:
				k.box(Vector3(0.036, 1.12, 0.036), Vector3(sx, 1.56, sz), 0.0)
		_cloth(k, awn_amber, 0.14)
		k.box(Vector3(1.34, 0.08, 1.66), Vector3(0, 2.18, -0.02), 0.0)
		k.glow(Color("#ffd17a"), 0.78, true)
		k.box(Vector3(0.11, 0.15, 0.11), Vector3(-0.48, 1.84, -0.68), 0.0)
		return

	# === LOD 0 ===
	# 1. 차축 + 좌·우 대형 살대 바퀴 2개(r=0.35m, 지면 접지) + 앞 지지다리 2개 + 뒤 밀대 손잡이
	k.iron()
	k.cyl(0.026, 1.24, Vector3(0, 0.35, 0.04), "x", 8)
	for sx: float in [-0.58, 0.58]:
		# 쇠테 + 나무 림 + 6개 살대 + 허브
		k.rubber()
		k.lathe([
			[sx - 0.032, 0.305], [sx - 0.032, 0.355],
			[sx + 0.032, 0.355], [sx + 0.032, 0.305],
		], Vector3(0, 0.35, 0.04), "x", 14, 0.6, false)
		k.wood(wood_col)
		k.cyl(0.055, 0.082, Vector3(sx, 0.35, 0.04), "x", 8)
		for si: int in range(6):
			var a: float = TAU * float(si) / 6.0
			_strut(k, Vector3(sx, 0.35, 0.04), Vector3(sx, 0.35 + cos(a) * 0.31, 0.04 + sin(a) * 0.31), 0.024, 0.026)
	# 앞쪽 2개 강철 받침다리(지면 y=0 접지) + 가로 보강대
	k.iron()
	for sx: float in [-0.40, 0.40]:
		k.box(Vector3(0.07, 0.025, 0.09), Vector3(sx, 0.012, -0.58), 0.0)
		_strut(k, Vector3(sx, 0.02, -0.58), Vector3(sx, 0.46, -0.52), 0.038, 0.038)
	k.box(Vector3(0.82, 0.032, 0.032), Vector3(0, 0.22, -0.55), 0.0)
	# 뒤쪽 나무 밀대 손잡이 한 쌍 + 가로대
	k.wood(wood_col)
	for sx: float in [-0.36, 0.36]:
		_strut(k, Vector3(sx, 0.80, 0.66), Vector3(sx, 0.90, 1.14), 0.042, 0.042)
	k.cyl(0.024, 0.78, Vector3(0, 0.90, 1.12), "x", 8)

	# 2. 수레 본체 캐비닛(청록 법랑 + 크림색 테두리 패널) + 접이식 앞 선반 + 스테인리스 조리대
	_enamel(k, teal, 0.38, 0.18)
	k.box(Vector3(1.00, 0.54, 1.38), Vector3(0, 0.72, 0.0), 0.014)
	_enamel(k, cream, 0.42, 0.16)
	for sx: float in [-0.506, 0.506]:
		k.box(Vector3(0.018, 0.34, 1.12), Vector3(sx, 0.72, 0.0), 0.0)
	k.box(Vector3(0.76, 0.34, 0.018), Vector3(0, 0.72, -0.696), 0.0)
	k.box(Vector3(0.76, 0.34, 0.018), Vector3(0, 0.72, 0.696), 0.0)
	# 도형 장식(앞·옆 원형/줄무늬 포인트, 글자 없음)
	_enamel(k, awn_amber, 0.40, 0.12)
	for sx: float in [-0.518, 0.518]:
		k.box(Vector3(0.012, 0.055, 0.96), Vector3(sx, 0.72, 0.0), 0.0)
	# 스테인리스 상판 + 앞쪽 접이식 서빙 선반
	k.steel()
	k.box(Vector3(1.06, 0.045, 1.44), Vector3(0, 1.005, 0.0), 0.0)
	k.wood(wood_col)
	k.box(Vector3(0.92, 0.032, 0.22), Vector3(0, 0.94, -0.80), 0.0)

	# 3. 김 나는 구리 찜통(증기 앵커 위치) + 돔 뚜껑 + 황동 증기 굴뚝 + 양념병
	k.copper()
	k.cyl(0.22, 0.22, Vector3(0.0, 1.12, -0.18), "y", 12)
	k.lathe([
		[1.23, 0.23], [1.27, 0.20], [1.31, 0.10], [1.33, 0.045],
	], Vector3(0.0, 0.0, -0.18), "y", 12, 0.8)
	k.brass()
	k.cyl(0.036, 0.18, Vector3(0.0, 1.41, -0.18), "y", 8)
	k.cyl(0.052, 0.025, Vector3(0.0, 1.49, -0.18), "y", 8)
	# 뒤쪽 따뜻한 보온 상자 + 소스 병 3개
	k.steel()
	k.box(Vector3(0.42, 0.16, 0.34), Vector3(-0.20, 1.10, 0.36), 0.0)
	for ji: int in range(3):
		var jcol: Color = [Color("#a8241e"), Color("#d4a428"), Color("#ece6d8")][ji]
		_enamel(k, jcol, 0.32, 0.06)
		k.cyl(0.034, 0.13, Vector3(0.24, 1.09, 0.18 + float(ji) * 0.11), "y", 6)

	# 4. 네 모서리 철제 지주 + 경사 줄무늬 지붕 차양 + 야간 호박색 걸이 등
	k.iron()
	for sx: float in [-0.49, 0.49]:
		for sz: float in [-0.67, 0.67]:
			k.cyl(0.017, 1.12, Vector3(sx, 1.56, sz), "y", 6)
	# 지붕 줄무늬 차양(호박색·크림 5줄, 중앙이 높은 A형 박공 + 처마에서 이어지는 발란스)
	var sw: float = 1.36 / 5.0
	var roof_pitch: float = 0.22
	var y_ridge: float = 2.28
	var y_mid_slope: float = y_ridge - 0.44 * sin(roof_pitch)
	var z_eave: float = 0.86 * cos(roof_pitch)
	var y_eave: float = y_ridge - 0.86 * sin(roof_pitch)
	for si: int in range(5):
		var sx: float = -0.68 + sw * (float(si) + 0.5)
		_cloth(k, awn_amber if si % 2 == 0 else cream, 0.14)
		k.at(Vector3(sx, y_mid_slope, -z_eave * 0.5), Vector3(-roof_pitch, 0, 0))
		k.box(Vector3(sw + 0.004, 0.038, 0.88), Vector3.ZERO, 0.0)
		k.home()
		k.at(Vector3(sx, y_mid_slope, z_eave * 0.5), Vector3(roof_pitch, 0, 0))
		k.box(Vector3(sw + 0.004, 0.038, 0.88), Vector3.ZERO, 0.0)
		k.home()
		# 앞(-Z)·뒤(+Z) 처마 끝에서 빈틈없이 내려오는 발란스 자락
		k.box(Vector3(sw + 0.004, 0.14, 0.028), Vector3(sx, y_eave - 0.065, -z_eave), 0.0)
		k.box(Vector3(sw + 0.004, 0.14, 0.028), Vector3(sx, y_eave - 0.065, z_eave), 0.0)
	# 앞쪽 왼편에 매달린 따뜻한 야간 걸이등
	k.iron()
	k.cyl(0.008, 0.18, Vector3(-0.50, 1.98, -0.74), "y", 5)
	k.brass()
	k.cone(0.085, 0.032, 0.055, Vector3(-0.50, 1.90, -0.74), "y", 8)
	k.glow(Color("#ffcf74"), 0.85, true)
	k.cyl(0.052, 0.13, Vector3(-0.50, 1.81, -0.74), "y", 8)
	k.brass()
	k.cyl(0.058, 0.022, Vector3(-0.50, 1.74, -0.74), "y", 8)


# =========================================================================
# 12. bus_shelter_ad_a : 1975년대 그림 광고판 버스 정류장 쉼터 (3.66 x 2.54 x 1.70m)
# =========================================================================
static func _bus_shelter_ad_a(k: MeshKit) -> void:
	var frame_col := Color("#2e353b")
	var roof_col := Color("#464d54")
	var wood_col := Color("#855a34")
	var poster_bg := Color("#f2ecdc")

	if k.lod >= 2:
		k.paint(frame_col, 0.42, 0.62, 0.20)
		k.box(Vector3(3.66, 0.16, 1.66), Vector3(0, 2.44, 0), 0.0)
		k.glass()
		k.box(Vector3(3.10, 2.10, 0.08), Vector3(-0.12, 1.24, 0.64), 0.0)
		k.paint(frame_col, 0.42, 0.62, 0.20)
		k.box(Vector3(0.20, 2.34, 1.38), Vector3(1.52, 1.18, 0.0), 0.0)
		k.glow(poster_bg, 0.48, true)
		k.box(Vector3(0.24, 1.74, 1.14), Vector3(1.52, 1.24, 0.0), 0.0)
		k.wood(wood_col)
		k.box(Vector3(1.90, 0.10, 0.42), Vector3(-0.36, 0.46, 0.34), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#606360"), 0.30)
		k.box(Vector3(3.62, 0.06, 1.62), Vector3(0, 0.03, 0), 0.0)
		k.paint(frame_col, 0.42, 0.62, 0.20)
		for px: float in [-1.62, -0.10, 1.48]:
			k.box(Vector3(0.09, 2.34, 0.09), Vector3(px, 1.22, 0.64), 0.0)
		k.box(Vector3(0.09, 2.34, 0.09), Vector3(-1.62, 1.22, -0.58), 0.0)
		k.glass()
		k.box(Vector3(3.04, 2.02, 0.04), Vector3(-0.08, 1.26, 0.64), 0.0)
		k.box(Vector3(0.04, 2.02, 1.16), Vector3(-1.62, 1.26, 0.03), 0.0)
		# 오른쪽 발광 광고판 박스
		k.paint(frame_col, 0.40, 0.65, 0.18)
		k.box(Vector3(0.22, 2.28, 1.36), Vector3(1.52, 1.20, 0.02), 0.0)
		k.glow(poster_bg, 0.50, true)
		k.box(Vector3(0.24, 1.76, 1.14), Vector3(1.52, 1.24, 0.02), 0.0)
		# 지붕 + 벤치
		k.paint(roof_col, 0.44, 0.55, 0.22)
		k.box(Vector3(3.66, 0.14, 1.68), Vector3(0, 2.44, 0.0), 0.0)
		k.glow(Color("#fff2d4"), 0.55, true)
		k.box(Vector3(2.20, 0.03, 0.16), Vector3(-0.30, 2.35, 0.0), 0.0)
		k.wood(wood_col)
		k.box(Vector3(1.94, 0.06, 0.42), Vector3(-0.32, 0.46, 0.34), 0.0)
		k.paint(frame_col, 0.42, 0.62, 0.20)
		for bx: float in [-1.10, 0.46]:
			k.box(Vector3(0.06, 0.44, 0.36), Vector3(bx, 0.24, 0.34), 0.0)
		return

	# === LOD 0 ===
	# 1. 지면 석재 연석 패드(전체 쉼터 바닥 접지)
	_stone(k, Color("#686a66"), 0.30)
	k.box(Vector3(3.64, 0.055, 1.64), Vector3(0, 0.0275, 0), 0.012)

	# 2. 알루미늄·철제 H기둥(뒷열 3개 + 왼쪽 앞 기둥) + 하부 발판 플랜지
	k.paint(frame_col, 0.40, 0.66, 0.20)
	var posts: Array = [
		Vector3(-1.60, 0.055, 0.64),
		Vector3(-0.08, 0.055, 0.64),
		Vector3(1.42,  0.055, 0.64),
		Vector3(-1.60, 0.055, -0.58),
	]
	for p: Vector3 in posts:
		k.box(Vector3(0.16, 0.03, 0.16), p + Vector3(0, 0.015, 0), 0.0)
		k.box(Vector3(0.085, 2.34, 0.085), p + Vector3(0, 1.18, 0), 0.0)
	# 가로 프레임 레일(상·중·하) + 오목한 유리 방풍벽(뒤 2칸 + 왼쪽 1칸)
	k.box(Vector3(3.06, 0.055, 0.065), Vector3(-0.09, 0.22, 0.64), 0.0)
	k.box(Vector3(3.06, 0.042, 0.060), Vector3(-0.09, 1.18, 0.64), 0.0)
	k.box(Vector3(3.06, 0.055, 0.065), Vector3(-0.09, 2.28, 0.64), 0.0)
	k.box(Vector3(0.065, 0.055, 1.24), Vector3(-1.60, 0.22, 0.03), 0.0)
	k.box(Vector3(0.060, 0.042, 1.24), Vector3(-1.60, 1.18, 0.03), 0.0)
	k.box(Vector3(0.065, 0.055, 1.24), Vector3(-1.60, 2.28, 0.03), 0.0)
	k.glass()
	k.box(Vector3(1.42, 2.00, 0.028), Vector3(-0.84, 1.25, 0.64), 0.0)
	k.box(Vector3(1.40, 2.00, 0.028), Vector3(0.67, 1.25, 0.64), 0.0)
	k.box(Vector3(0.028, 2.00, 1.14), Vector3(-1.60, 1.25, 0.03), 0.0)

	# 3. 오른쪽 조명 광고판 라이트박스(양면 도형 포스터, 글자 없음)
	k.paint(frame_col, 0.38, 0.68, 0.18)
	k.box(Vector3(0.22, 2.28, 1.38), Vector3(1.52, 1.20, 0.02), 0.015)
	k.bright_steel()
	k.box(Vector3(0.235, 1.84, 1.20), Vector3(1.52, 1.24, 0.02), 0.0)
	# 발광 포스터 바탕(야간 은은하게 점등)
	k.glow(poster_bg, 0.46, true)
	k.box(Vector3(0.244, 1.74, 1.10), Vector3(1.52, 1.24, 0.02), 0.0)
	# 1975 복고 도형 포스터 그림(양면 x=1.52 ± 0.125: 밤에도 컬러가 은은히 비치는 라이트박스 도형)
	for sx: float in [-1.0, 1.0]:
		var fx: float = 1.52 + sx * 0.126
		k.glow(Color("#24587a"), 0.24, true)
		k.box(Vector3(0.012, 0.56, 1.04), Vector3(fx, 0.68, 0.02), 0.0)
		k.glow(Color("#d45c2a"), 0.30, true)
		k.cyl(0.24, 0.014, Vector3(fx, 1.46, -0.14), "x", 10)
		k.glow(Color("#dca424"), 0.28, true)
		k.box(Vector3(0.014, 0.18, 0.88), Vector3(fx, 1.08, 0.02), 0.0)
		k.glow(Color("#2f7a56"), 0.24, true)
		k.box(Vector3(0.014, 0.42, 0.36), Vector3(fx, 1.12, 0.24), 0.0)

	# 4. 캔틸레버 지붕(살짝 뒤로 기울어진 배수 지붕 + 앞 처마 테두리 + 야간 천장 형광등 + 지붕 배수구)
	k.paint(roof_col, 0.42, 0.58, 0.22)
	k.box(Vector3(3.66, 0.12, 1.68), Vector3(0, 2.44, 0.0), 0.015)
	# 1975 스타일 오렌지-갈색 처마 포인트 띠
	_enamel(k, Color("#b85a26"), 0.38, 0.16)
	k.box(Vector3(3.68, 0.042, 1.70), Vector3(0, 2.47, 0.0), 0.0)
	# 지붕 위 배수 리브(윗면 비워 두지 않음)
	k.paint(frame_col, 0.45, 0.60, 0.25)
	for rx: float in [-1.20, -0.40, 0.40, 1.20]:
		k.box(Vector3(0.06, 0.035, 1.46), Vector3(rx, 2.515, 0.0), 0.0)
	# 천장 매립 야간 조명
	k.glow(Color("#fff2d4"), 0.65, true)
	k.box(Vector3(2.16, 0.028, 0.16), Vector3(-0.28, 2.37, -0.02), 0.0)

	# 5. 내부 나무 살대 대기 벤치 + 뒤쪽 노선도 도형 안내판
	k.paint(frame_col, 0.42, 0.62, 0.20)
	for bx: float in [-1.14, -0.34, 0.46]:
		k.box(Vector3(0.05, 0.42, 0.05), Vector3(bx, 0.25, 0.44), 0.0)
		k.box(Vector3(0.05, 0.045, 0.44), Vector3(bx, 0.44, 0.30), 0.0)
	for si: int in range(3):
		k.wood(wood_col if si != 1 else Color("#714928"))
		k.box(Vector3(1.98, 0.038, 0.115), Vector3(-0.34, 0.475, 0.16 + float(si) * 0.135), 0.0)
	# 노선도 안내판(중앙 기둥 옆, 점·선 도형)
	k.bright_steel()
	k.box(Vector3(0.46, 0.62, 0.032), Vector3(-0.08, 1.48, 0.58), 0.0)
	k.paint(Color("#ebe6da"), 0.44, 0.0, 0.08)
	k.box(Vector3(0.40, 0.54, 0.014), Vector3(-0.08, 1.48, 0.562), 0.0)
	_enamel(k, Color("#c23828"), 0.40, 0.05)
	k.box(Vector3(0.30, 0.024, 0.010), Vector3(-0.08, 1.56, 0.554), 0.0)
	_enamel(k, Color("#24588a"), 0.40, 0.05)
	k.box(Vector3(0.26, 0.024, 0.010), Vector3(-0.08, 1.44, 0.554), 0.0)


# =========================================================================
# 13. kiosk_a : 1975년대 거리 신문·잡지 키오스크 (2.82 x 2.68 x 2.20m)
# =========================================================================
static func _kiosk_a(k: MeshKit) -> void:
	var body_teal := Color("#2a524e")
	var trim_cream := Color("#dfd7c4")
	var dark_metal := Color("#252a2e")
	var accent_ochre := Color("#c88224")

	if k.lod >= 2:
		_stone(k, Color("#5a5c58"), 0.34)
		k.box(Vector3(2.48, 0.12, 1.88), Vector3(0, 0.06, 0), 0.0)
		_enamel(k, body_teal, 0.44, 0.22)
		k.box(Vector3(2.38, 1.06, 1.76), Vector3(0, 0.64, 0), 0.0)
		k.lit_glass()
		k.box(Vector3(2.24, 1.14, 1.64), Vector3(0, 1.74, 0), 0.0)
		k.paint(dark_metal, 0.42, 0.58, 0.22)
		k.box(Vector3(2.82, 0.22, 2.20), Vector3(0, 2.44, 0), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#5a5c58"), 0.34)
		k.box(Vector3(2.50, 0.12, 1.90), Vector3(0, 0.06, 0), 0.0)
		_enamel(k, body_teal, 0.44, 0.22)
		k.box(Vector3(2.38, 1.02, 1.78), Vector3(0, 0.62, 0), 0.0)
		for sx: float in [-1.12, 1.12]:
			for sz: float in [-0.82, 0.82]:
				k.box(Vector3(0.14, 1.24, 0.14), Vector3(sx, 1.74, sz), 0.0)
		k.box(Vector3(2.14, 1.22, 0.12), Vector3(0, 1.74, 0.82), 0.0)
		k.lit_glass()
		k.box(Vector3(2.14, 1.16, 1.54), Vector3(0, 1.72, -0.02), 0.0)
		# 앞쪽 잡지 진열대 간략 블록
		_enamel(k, accent_ochre, 0.44, 0.14)
		k.box(Vector3(1.40, 0.54, 0.24), Vector3(-0.34, 0.72, -0.98), 0.0)
		# 돌출 지붕 + 옥상 환기장치
		k.paint(dark_metal, 0.42, 0.58, 0.22)
		k.box(Vector3(2.82, 0.22, 2.20), Vector3(0, 2.44, 0), 0.0)
		k.steel()
		k.box(Vector3(0.68, 0.20, 0.54), Vector3(0.45, 2.64, 0.24), 0.0)
		return

	# === LOD 0 ===
	# 1. 화강암 기초 받침(땅 접지)
	_stone(k, Color("#5a5d5a"), 0.32)
	k.box(Vector3(2.52, 0.10, 1.92), Vector3(0, 0.05, 0), 0.015)

	# 2. 하부 1975 복고 패널 몸체(4면 마감: 앞·옆은 장식 패널, 뒤는 출입문)
	_enamel(k, body_teal, 0.42, 0.20)
	k.box(Vector3(2.38, 1.00, 1.78), Vector3(0, 0.60, 0), 0.014)
	_enamel(k, trim_cream, 0.44, 0.18)
	# 앞·좌·우 하부 요철 패널
	for sx: float in [-1.20, 1.20]:
		k.box(Vector3(0.024, 0.62, 1.38), Vector3(sx, 0.60, 0), 0.0)
	k.box(Vector3(2.04, 0.62, 0.024), Vector3(0, 0.60, -0.896), 0.0)
	# 허리 카운터 선반(앞·좌·우는 두르고 뒤 출입문 구간은 비워 문선이 깔끔하게 이어지게 함)
	k.paint(dark_metal, 0.40, 0.60, 0.20)
	k.box(Vector3(2.48, 0.06, 1.78), Vector3(0, 1.12, -0.05), 0.0)
	k.wood(Color("#7a5432"))
	k.box(Vector3(1.12, 0.045, 0.26), Vector3(0.48, 1.12, -1.00), 0.0)

	# 3. 상부 4개 모서리 기둥 + 뒤벽 출입문/루버 + 오목한 야간 점등 유리창(0.16m 안쪽)
	_enamel(k, body_teal, 0.42, 0.20)
	for sx: float in [-1.11, 1.11]:
		for sz: float in [-0.81, 0.81]:
			k.box(Vector3(0.16, 1.24, 0.16), Vector3(sx, 1.75, sz), 0.0)
	# 뒤벽(+Z) 솔리드 + 출입문 + 황동 손잡이 + 환기 루버
	k.box(Vector3(2.08, 1.22, 0.12), Vector3(0, 1.74, 0.82), 0.0)
	_enamel(k, Color("#1f3f3c"), 0.44, 0.22)
	k.box(Vector3(0.84, 2.02, 0.036), Vector3(-0.34, 1.14, 0.895), 0.0)
	k.brass()
	k.box(Vector3(0.032, 0.14, 0.048), Vector3(0.01, 1.06, 0.925), 0.0)
	k.steel()
	k.box(Vector3(0.56, 0.36, 0.032), Vector3(0.58, 1.76, 0.895), 0.0)

	# 오목한 창문(앞·좌·우) + 창틀·판매창 칸막이
	k.lit_glass()
	k.box(Vector3(2.04, 1.14, 1.48), Vector3(0, 1.72, -0.02), 0.0)
	k.paint(dark_metal, 0.42, 0.60, 0.20)
	# 앞면 판매창 슬라이딩 멀리온 + 좌·우 창살
	for mx: float in [-0.30, 0.26, 0.82]:
		k.box(Vector3(0.036, 1.16, 0.045), Vector3(mx, 1.72, -0.82), 0.0)
	k.box(Vector3(2.08, 0.042, 0.048), Vector3(0, 1.98, -0.82), 0.0)
	for sx: float in [-1.11, 1.11]:
		k.box(Vector3(0.048, 0.042, 1.48), Vector3(sx, 1.98, 0.0), 0.0)
		k.box(Vector3(0.042, 1.16, 0.038), Vector3(sx, 1.72, 0.0), 0.0)

	# 4. 앞-왼쪽 계단형 신문·잡지 진열대 + 컬러 잡지 표지 블록(글자 없음)
	k.paint(dark_metal, 0.44, 0.58, 0.20)
	k.box(Vector3(1.16, 0.68, 0.22), Vector3(-0.52, 0.64, -1.00), 0.0)
	var mag_cols: Array = [
		Color("#c43628"), Color("#2c6896"), Color("#d69a22"),
		Color("#3e824c"), Color("#dfd8c6"), Color("#843868"),
	]
	for ri: int in range(2):
		var my: float = 0.56 + float(ri) * 0.30
		var mz: float = -1.11 + float(ri) * 0.06
		for ci: int in range(3):
			_enamel(k, mag_cols[ri * 3 + ci], 0.38, 0.06)
			k.at(Vector3(-0.88 + float(ci) * 0.36, my, mz), Vector3(-0.22, 0, 0))
			k.box(Vector3(0.28, 0.24, 0.032), Vector3.ZERO, 0.0)
			k.home()

	# 5. 넓은 돌출 평지붕 처마 + 주황 도형 간판 띠 + 옥상 설비(지붕 위 비우지 않음)
	k.paint(dark_metal, 0.42, 0.58, 0.22)
	k.box(Vector3(2.82, 0.20, 2.20), Vector3(0, 2.44, 0), 0.015)
	_enamel(k, accent_ochre, 0.38, 0.14)
	k.box(Vector3(2.84, 0.065, 2.22), Vector3(0, 2.45, 0), 0.0)
	# 앞면 처마 중앙 기하학 엠블럼(다이아몬드+원, 글자 없음)
	k.glow(trim_cream, 0.55, true)
	k.box(Vector3(0.76, 0.14, 0.045), Vector3(0, 2.45, -1.11), 0.0)
	_enamel(k, body_teal, 0.38, 0.06)
	k.cyl(0.046, 0.022, Vector3(-0.20, 2.45, -1.132), "z", 8)
	k.box(Vector3(0.32, 0.032, 0.022), Vector3(0.08, 2.45, -1.132), 0.0)
	# 처마 아래 판매대 조명
	k.glow(Color("#ffebb8"), 0.72, true)
	k.box(Vector3(1.60, 0.024, 0.10), Vector3(0.15, 2.33, -0.96), 0.0)
	# 지붕 위 소형 공조기 + 환기 후드 + 빗물 파라펫 테두리
	k.paint(Color("#444a50"), 0.46, 0.55, 0.26)
	k.box(Vector3(2.68, 0.055, 2.06), Vector3(0, 2.56, 0), 0.0)
	k.steel()
	k.box(Vector3(0.72, 0.22, 0.56), Vector3(0.52, 2.66, 0.22), 0.0)
	k.paint(Color("#1d2024"), 0.55, 0.4, 0.2)
	k.cyl(0.14, 0.05, Vector3(0.52, 2.77, 0.22), "y", 8)
	k.steel()
	k.cyl(0.075, 0.18, Vector3(-0.68, 2.64, 0.36), "y", 8)


# =========================================================================
# 14. traffic_light_a : 1975년대 외팔보 신호등(기둥·팔, 3등 모두 꺼진 색, 4.78 x 5.82 x 0.76m)
# =========================================================================
static func _traffic_light_a(k: MeshKit) -> void:
	var pole_col := Color("#838a8e")
	var housing_col := Color("#c6941c")
	var visor_col := Color("#1c1f22")
	# 3개 불 모두 꺼진 어두운 렌즈 색(발광 없음!)
	var off_red := Color("#300c0c")
	var off_amber := Color("#342608")
	var off_green := Color("#0a2816")
	var mx: float = -1.92

	if k.lod >= 2:
		k.paint(pole_col, 0.40, 0.78, 0.22)
		k.cyl(0.13, 5.72, Vector3(mx, 2.86, 0), "y", 6)
		k.cyl(0.085, 4.42, Vector3(0.28, 5.20, 0), "x", 6)
		_enamel(k, housing_col, 0.42, 0.16)
		k.box(Vector3(0.36, 0.96, 0.30), Vector3(1.52, 4.62, 0), 0.0)
		k.box(Vector3(0.30, 0.82, 0.26), Vector3(mx + 0.34, 3.60, 0), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#606360"), 0.34)
		k.box(Vector3(0.60, 0.28, 0.60), Vector3(mx, 0.14, 0), 0.0)
		k.paint(pole_col, 0.38, 0.80, 0.22)
		k.lathe([[0.28, 0.155], [5.72, 0.095]], Vector3(mx, 0, 0), "y", 8, 0.7)
		k.lathe([[-1.92, 0.105], [2.52, 0.062]], Vector3(0, 5.20, 0), "x", 8, 0.7)
		_strut(k, Vector3(mx + 0.08, 4.34, 0), Vector3(mx + 1.15, 5.18, 0), 0.065, 0.065)
		k.box(Vector3(0.32, 0.64, 0.26), Vector3(mx - 0.22, 1.48, 0), 0.0)
		# 주 신호등 + 보조 신호등(꺼진 색 3등)
		for hs: Array in [[1.52, 4.62, 1.0], [mx + 0.36, 3.64, 0.82]]:
			var hx: float = hs[0]
			var hy: float = hs[1]
			var sc: float = hs[2]
			_enamel(k, housing_col, 0.40, 0.16)
			k.box(Vector3(0.34 * sc, 0.94 * sc, 0.28 * sc), Vector3(hx, hy, 0), 0.0)
			for li: int in range(3):
				var lcol: Color = [off_red, off_amber, off_green][li]
				k.paint(lcol, 0.16, 0.05, 0.0)
				k.cyl(0.095 * sc, 0.04, Vector3(hx, hy + (0.28 - float(li) * 0.28) * sc, -0.145 * sc), "z", 6)
		return

	# === LOD 0 ===
	# 1. 콘크리트 기초 + 볼트 고정 강판 플랜지 + 테이퍼 강관 주 기둥
	_stone(k, Color("#5e625e"), 0.34)
	k.box(Vector3(0.62, 0.26, 0.62), Vector3(mx, 0.13, 0), 0.02)
	k.iron()
	k.box(Vector3(0.46, 0.04, 0.46), Vector3(mx, 0.28, 0), 0.0)
	for sx: float in [-0.17, 0.17]:
		for sz: float in [-0.17, 0.17]:
			k.cyl(0.022, 0.045, Vector3(mx + sx, 0.31, sz), "y", 6)
	k.paint(pole_col, 0.36, 0.82, 0.22)
	k.lathe([
		[0.30, 0.165], [0.50, 0.155], [3.00, 0.125], [5.68, 0.096],
	], Vector3(mx, 0, 0), "y", 12, 0.8)
	# 기둥 꼭대기 반구형 캡
	k.iron()
	k.ball(0.102, Vector3(mx, 5.70, 0), 8, Vector3(1.0, 0.65, 1.0))

	# 2. 기둥 하부 신호 제어함(전선관 포함)
	k.paint(Color("#6b7378"), 0.42, 0.68, 0.24)
	k.box(Vector3(0.32, 0.68, 0.38), Vector3(mx - 0.28, 1.52, 0), 0.012)
	k.iron()
	k.box(Vector3(0.26, 0.035, 0.40), Vector3(mx - 0.16, 1.72, 0), 0.0)
	k.box(Vector3(0.26, 0.035, 0.40), Vector3(mx - 0.16, 1.32, 0), 0.0)

	# 3. 수평 외팔보 암(테이퍼 강관) + 연결 플랜지 + 경사 보강 버팀대 + 끝단 캡
	k.paint(pole_col, 0.36, 0.82, 0.22)
	k.lathe([
		[mx + 0.04, 0.112], [0.40, 0.088], [2.58, 0.062],
	], Vector3(0, 5.20, 0), "x", 12, 0.8)
	k.iron()
	k.box(Vector3(0.10, 0.30, 0.30), Vector3(mx + 0.12, 5.20, 0), 0.0)
	k.cyl(0.068, 0.04, Vector3(2.60, 5.20, 0), "x", 8)
	_strut(k, Vector3(mx + 0.08, 4.30, 0), Vector3(mx + 1.24, 5.18, 0), 0.062, 0.062)

	# 4. 주 신호등 2기(차로 중앙 x=+1.54, 보조 기둥 옆 x=mx+0.42) — 모두 3등 꺼진 색!
	var heads: Array = [
		[1.54, 4.58, 1.00, true],   # 주 신호등(외팔보 매달림)
		[mx + 0.44, 3.64, 0.82, false], # 보조 신호등(기둥 측면 브래킷)
	]
	for hd: Array in heads:
		var hx: float = hd[0]
		var hy: float = hd[1]
		var sc: float = hd[2]
		var hanging: bool = hd[3]
		# 마운트 브래킷
		k.iron()
		if hanging:
			k.cyl(0.032, 0.22, Vector3(hx, 5.10, 0), "y", 7)
			k.box(Vector3(0.14, 0.14, 0.16), Vector3(hx, 5.20, 0), 0.0)
		else:
			k.box(Vector3(0.36, 0.045, 0.045), Vector3(mx + 0.24, hy + 0.32 * sc, 0), 0.0)
			k.box(Vector3(0.36, 0.045, 0.045), Vector3(mx + 0.24, hy - 0.32 * sc, 0), 0.0)
		# 검은 배면 반사판(시인성 확보) + 노란 1975 알루미늄 하우징
		k.paint(visor_col, 0.50, 0.25, 0.15)
		k.box(Vector3(0.46 * sc, 1.06 * sc, 0.025), Vector3(hx, hy, 0.09 * sc), 0.0)
		_enamel(k, housing_col, 0.38, 0.18)
		k.box(Vector3(0.34 * sc, 0.94 * sc, 0.26 * sc), Vector3(hx, hy, -0.02 * sc), 0.014)
		# 세 개의 꺼진 렌즈(위 빨강, 중간 노랑, 아래 초록 — 발광 0) + 검은 차양 후드
		var lens_cols: Array = [off_red, off_amber, off_green]
		for li: int in range(3):
			var ly: float = hy + (0.29 - float(li) * 0.29) * sc
			# 꺼진 유리 렌즈(광택 있는 어두운 색 유리, glow 없음)
			k.paint(lens_cols[li], 0.15, 0.08, 0.0)
			k.cyl(0.096 * sc, 0.035, Vector3(hx, ly, -0.152 * sc), "z", 10)
			# 어두운 테두리 베젤 + 위쪽 차양 후드(반원형 햇빛가리개)
			k.paint(visor_col, 0.48, 0.35, 0.18)
			k.box(Vector3(0.22 * sc, 0.024 * sc, 0.18 * sc), Vector3(hx, ly + 0.105 * sc, -0.22 * sc), 0.0)
			for vx: float in [-0.105, 0.105]:
				k.box(Vector3(0.022 * sc, 0.11 * sc, 0.14 * sc), Vector3(hx + vx * sc, ly + 0.052 * sc, -0.20 * sc), 0.0)


# =========================================================================
# 15. crossing_sign_a : 1975년대 횡단보도 표지판 기둥 (0.76 x 2.86 x 0.32m)
# =========================================================================
static func _crossing_sign_a(k: MeshKit) -> void:
	var sign_yellow := Color("#d89c18")
	var dark_ink := Color("#16181c")
	var pole_col := Color("#8a9094")

	if k.lod >= 2:
		k.paint(pole_col, 0.40, 0.78, 0.22)
		k.cyl(0.045, 2.74, Vector3(0, 1.37, 0), "y", 6)
		_enamel(k, sign_yellow, 0.36, 0.12)
		k.at(Vector3(0, 2.22, -0.05), Vector3(0, 0, PI * 0.25))
		k.box(Vector3(0.56, 0.56, 0.04), Vector3.ZERO, 0.0)
		k.home()
		return

	if k.lod == 1:
		_stone(k, Color("#5f625e"), 0.34)
		k.cyl(0.16, 0.10, Vector3(0, 0.05, 0), "y", 6)
		k.paint(pole_col, 0.38, 0.80, 0.22)
		k.cyl(0.044, 2.66, Vector3(0, 1.43, 0), "y", 8)
		_enamel(k, sign_yellow, 0.36, 0.12)
		k.box(Vector3(0.14, 0.22, 0.10), Vector3(0, 1.08, -0.07), 0.0)
		k.at(Vector3(0, 2.22, -0.06), Vector3(0, 0, PI * 0.25))
		k.box(Vector3(0.58, 0.58, 0.036), Vector3.ZERO, 0.0)
		k.home()
		k.paint(dark_ink, 0.48, 0.1, 0.06)
		k.box(Vector3(0.10, 0.24, 0.044), Vector3(0, 2.24, -0.06), 0.0)
		return

	# === LOD 0 ===
	# 1. 콘크리트 받침 + 주철 고정 칼라 + 아연도금 강관 기둥 + 상단 돔 캡
	_stone(k, Color("#5f625e"), 0.34)
	k.cyl(0.16, 0.10, Vector3(0, 0.05, 0), "y", 10)
	k.iron()
	k.cyl(0.088, 0.05, Vector3(0, 0.125, 0), "y", 10)
	k.paint(pole_col, 0.36, 0.82, 0.22)
	k.cyl(0.042, 2.64, Vector3(0, 1.46, 0), "y", 10)
	# 상단 반사 경고 돔(비콘 캡)
	k.iron()
	k.cyl(0.056, 0.045, Vector3(0, 2.78, 0), "y", 8)
	_enamel(k, Color("#c86814"), 0.32, 0.10)
	k.ball(0.055, Vector3(0, 2.825, 0), 8)

	# 2. 보행자 누름 버튼 박스(기둥 중간 y=1.08)
	_enamel(k, sign_yellow, 0.38, 0.14)
	k.box(Vector3(0.13, 0.22, 0.095), Vector3(0, 1.08, -0.075), 0.010)
	k.bright_steel()
	k.cyl(0.026, 0.024, Vector3(0, 1.05, -0.126), "z", 8)
	k.paint(dark_ink, 0.46, 0.2, 0.08)
	k.box(Vector3(0.075, 0.042, 0.012), Vector3(0, 1.135, -0.124), 0.0)

	# 3. 마름모꼴 노란 경고 표지판 + 뒤쪽 고정 클램프 + 앞면 도형(걷는 사람 + 횡단보도 줄, 글자 없음)
	k.iron()
	for cy: float in [1.98, 2.44]:
		k.box(Vector3(0.11, 0.042, 0.11), Vector3(0, cy, -0.02), 0.0)
	k.at(Vector3(0, 2.22, -0.068), Vector3(0, 0, PI * 0.25))
	# 뒤판 은색 알루미늄 + 검은 테두리 + 노란 바탕
	k.steel()
	k.box(Vector3(0.60, 0.60, 0.020), Vector3(0, 0, 0.012), 0.0)
	_enamel(k, sign_yellow, 0.34, 0.10)
	k.box(Vector3(0.60, 0.60, 0.018), Vector3(0, 0, -0.004), 0.0)
	k.paint(dark_ink, 0.46, 0.05, 0.06)
	# 마름모 안쪽 검은 테두리 선 4변
	for s: float in [-0.255, 0.255]:
		k.box(Vector3(0.53, 0.022, 0.010), Vector3(0, s, -0.014), 0.0)
		k.box(Vector3(0.022, 0.53, 0.010), Vector3(s, 0, -0.014), 0.0)
	k.home()
	# 표지판 중앙 픽토그램(글자 없는 순수 도형: 걷는 사람 실루엣 + 바닥 횡단보도 줄무늬 3개)
	k.paint(dark_ink, 0.46, 0.05, 0.05)
	var fz: float = -0.086
	k.cyl(0.042, 0.010, Vector3(0.0, 2.40, fz), "z", 8)                  # 머리
	k.box(Vector3(0.072, 0.15, 0.010), Vector3(0.0, 2.27, fz), 0.0)      # 몸통
	_strut(k, Vector3(-0.02, 2.20, fz), Vector3(-0.09, 2.06, fz), 0.034, 0.010) # 왼다리
	_strut(k, Vector3(0.02, 2.20, fz), Vector3(0.10, 2.07, fz), 0.034, 0.010)   # 오른다리
	_strut(k, Vector3(-0.02, 2.33, fz), Vector3(-0.11, 2.24, fz), 0.028, 0.010) # 왼팔
	_strut(k, Vector3(0.02, 2.33, fz), Vector3(0.10, 2.27, fz), 0.028, 0.010)   # 오른팔
	for sx: float in [-0.14, 0.0, 0.14]:
		k.box(Vector3(0.085, 0.024, 0.010), Vector3(sx, 2.00, fz), 0.0)  # 횡단보도 줄 3개
	# 하단 화살표 보조 도형판
	_enamel(k, sign_yellow, 0.34, 0.10)
	k.box(Vector3(0.42, 0.18, 0.024), Vector3(0, 1.66, -0.068), 0.0)
	k.paint(dark_ink, 0.46, 0.05, 0.05)
	k.box(Vector3(0.24, 0.034, 0.010), Vector3(0.02, 1.66, -0.082), 0.0)
	_strut(k, Vector3(-0.14, 1.66, -0.082), Vector3(-0.06, 1.72, -0.082), 0.026, 0.010)
	_strut(k, Vector3(-0.14, 1.66, -0.082), Vector3(-0.06, 1.60, -0.082), 0.026, 0.010)


# =========================================================================
# 16. playground_a : 1975년대 동네 놀이터(미끄럼틀·그네·시소, 7.80 x 3.55 x 7.80m)
# =========================================================================
static func _playground_a(k: MeshKit) -> void:
	var sand_col := Color("#c6ad84")
	var wood_main := Color("#835834")
	var wood_dark := Color("#5f3d22")
	var red_enam := Color("#a82c22")
	var blue_enam := Color("#245a86")
	var yellow_enam := Color("#d49e1c")

	# LOD 2 (<= 500 tris): 모래터 + 미끄럼틀 타워 + 그네 프레임 + 시소 + 벤치
	if k.lod >= 2:
		_stone(k, sand_col, 0.30)
		k.box(Vector3(7.80, 0.14, 7.80), Vector3(0, 0.07, 0), 0.0)
		k.wood(wood_main)
		k.box(Vector3(1.65, 2.70, 1.65), Vector3(-1.60, 1.48, 1.15), 0.0)
		_enamel(k, red_enam, 0.42, 0.18)
		k.cone(1.30, 0.08, 0.80, Vector3(-1.60, 3.20, 1.15), "y", 4)
		k.steel()
		_strut(k, Vector3(-1.60, 1.56, 0.35), Vector3(-1.60, 0.24, -1.65), 0.62, 0.12)
		_enamel(k, blue_enam, 0.42, 0.16)
		k.box(Vector3(2.90, 0.14, 0.14), Vector3(1.85, 2.66, 0.70), 0.0)
		for sx: float in [0.45, 3.25]:
			k.box(Vector3(0.14, 2.66, 0.90), Vector3(sx, 1.38, 0.70), 0.0)
		k.wood(wood_main)
		k.at(Vector3(-1.75, 0.64, -2.35), Vector3(0, 0, 0.18))
		k.box(Vector3(2.55, 0.10, 0.30), Vector3.ZERO, 0.0)
		k.home()
		return

	# LOD 1 (<= 25% of LOD 0): 주요 놀이기구·울타리 구조 보존
	if k.lod == 1:
		_stone(k, sand_col, 0.30)
		k.box(Vector3(7.60, 0.12, 7.60), Vector3(0, 0.06, 0), 0.0)
		k.wood(wood_dark)
		for s: float in [-3.82, 3.82]:
			k.box(Vector3(7.80, 0.18, 0.18), Vector3(0, 0.09, s), 0.0)
			k.box(Vector3(0.18, 0.18, 7.60), Vector3(s, 0.09, 0), 0.0)
		# 미끄럼틀 타워 + 지붕 + 미끄럼판
		k.wood(wood_main)
		for sx: float in [-2.35, -0.85]:
			for sz: float in [0.40, 1.90]:
				k.box(Vector3(0.14, 2.72, 0.14), Vector3(sx, 1.48, sz), 0.0)
		k.box(Vector3(1.66, 0.14, 1.66), Vector3(-1.60, 1.56, 1.15), 0.0)
		_enamel(k, red_enam, 0.42, 0.18)
		k.at(Vector3(-2.05, 3.12, 1.15), Vector3(0, 0, 0.56))
		k.box(Vector3(1.16, 0.08, 1.96), Vector3.ZERO, 0.0)
		k.home()
		k.at(Vector3(-1.15, 3.12, 1.15), Vector3(0, 0, -0.56))
		k.box(Vector3(1.16, 0.08, 1.96), Vector3.ZERO, 0.0)
		k.home()
		k.steel()
		_strut(k, Vector3(-1.60, 1.52, 0.35), Vector3(-1.60, 0.24, -1.60), 0.58, 0.10)
		# A자 2인용 그네
		_enamel(k, blue_enam, 0.40, 0.16)
		k.box(Vector3(2.90, 0.12, 0.12), Vector3(1.85, 2.68, 0.70), 0.0)
		for sx: float in [0.45, 3.25]:
			_strut(k, Vector3(sx, 0.12, -0.18), Vector3(sx, 2.68, 0.70), 0.09, 0.09)
			_strut(k, Vector3(sx, 0.12, 1.58), Vector3(sx, 2.68, 0.70), 0.09, 0.09)
		k.rubber()
		k.box(Vector3(0.46, 0.06, 0.22), Vector3(1.30, 0.62, 0.70), 0.0)
		k.box(Vector3(0.46, 0.06, 0.22), Vector3(2.40, 0.70, 0.48), 0.0)
		# 시소 + 앞 벤치
		_enamel(k, red_enam, 0.40, 0.16)
		k.box(Vector3(0.24, 0.52, 0.34), Vector3(-1.65, 0.38, -2.55), 0.0)
		_enamel(k, yellow_enam, 0.38, 0.14)
		k.at(Vector3(-1.65, 0.64, -2.55), Vector3(0, 0, 0.16))
		k.box(Vector3(2.50, 0.08, 0.28), Vector3.ZERO, 0.0)
		k.home()
		k.wood(wood_main)
		k.box(Vector3(1.60, 0.10, 0.44), Vector3(1.95, 0.50, -2.75), 0.0)
		k.box(Vector3(1.60, 0.34, 0.08), Vector3(1.95, 0.76, -2.50), 0.0)
		# 외곽 낮은 울타리 레일
		k.wood(wood_dark)
		k.box(Vector3(7.60, 0.08, 0.08), Vector3(0, 0.72, 3.72), 0.0)
		k.box(Vector3(0.08, 0.08, 7.40), Vector3(-3.72, 0.72, 0), 0.0)
		k.box(Vector3(0.08, 0.08, 7.40), Vector3(3.72, 0.72, 0), 0.0)
		k.box(Vector3(2.60, 0.08, 0.08), Vector3(-2.42, 0.72, -3.72), 0.0)
		k.box(Vector3(2.60, 0.08, 0.08), Vector3(2.42, 0.72, -3.72), 0.0)
		return

	# === LOD 0 (2,000 ~ 5,000 tris) ===
	# 1. 모래터 바닥(7.80 x 7.80m) + 목재 테두리 연석 + 입구 보도블록 패드
	_stone(k, sand_col, 0.28)
	k.box(Vector3(7.56, 0.12, 7.56), Vector3(0, 0.06, 0), 0.0)
	k.wood(wood_dark)
	for sz: float in [-3.81, 3.81]:
		k.box(Vector3(7.80, 0.18, 0.18), Vector3(0, 0.09, sz), 0.02)
	for sx: float in [-3.81, 3.81]:
		k.box(Vector3(0.18, 0.18, 7.46), Vector3(sx, 0.09, 0), 0.02)
	# 입구(-Z 중앙) 작은 화강암 디딤판
	_stone(k, Color("#767974"), 0.26)
	k.box(Vector3(1.90, 0.15, 0.85), Vector3(0, 0.075, -3.45), 0.015)

	# 2. 낮은 목재 안전 울타리(4면 둘러싸고 앞쪽 중앙 출입구 2.1m 개방)
	k.wood(wood_main)
	var fence_posts: Array = [
		Vector3(-3.72, 0, -3.72), Vector3(-2.40, 0, -3.72), Vector3(-1.10, 0, -3.72),
		Vector3(1.10, 0, -3.72),  Vector3(2.40, 0, -3.72),  Vector3(3.72, 0, -3.72),
		Vector3(-3.72, 0, -1.86), Vector3(-3.72, 0, 0.0),   Vector3(-3.72, 0, 1.86), Vector3(-3.72, 0, 3.72),
		Vector3(3.72, 0, -1.86),  Vector3(3.72, 0, 0.0),    Vector3(3.72, 0, 1.86),  Vector3(3.72, 0, 3.72),
		Vector3(-1.86, 0, 3.72),  Vector3(0.0, 0, 3.72),    Vector3(1.86, 0, 3.72),
	]
	for fp: Vector3 in fence_posts:
		k.box(Vector3(0.11, 0.88, 0.11), fp + Vector3(0, 0.44, 0), 0.0)
	for ry: float in [0.42, 0.78]:
		k.box(Vector3(7.44, 0.065, 0.055), Vector3(0, ry, 3.72), 0.0)
		k.box(Vector3(0.055, 0.065, 7.44), Vector3(-3.72, ry, 0), 0.0)
		k.box(Vector3(0.055, 0.065, 7.44), Vector3(3.72, ry, 0), 0.0)
		k.box(Vector3(2.62, 0.065, 0.055), Vector3(-2.41, ry, -3.72), 0.0)
		k.box(Vector3(2.62, 0.065, 0.055), Vector3(2.41, ry, -3.72), 0.0)

	# 3. 중앙-좌측 목재 미끄럼틀 타워(x=-1.60, z=1.15) + 지붕 + 뒤 사다리 + 앞 스테인리스 미끄럼틀
	var tx: float = -1.60
	var tz: float = 1.15
	k.wood(wood_dark)
	for sx: float in [-0.74, 0.74]:
		for sz: float in [-0.74, 0.74]:
			k.box(Vector3(0.13, 2.74, 0.13), Vector3(tx + sx, 1.48, tz + sz), 0.015)
	# 데크 바닥 + 안전 난간(좌·우 막힘, 앞 미끄럼틀 출구·뒤 사다리 입구 개방)
	k.wood(wood_main)
	k.box(Vector3(1.66, 0.12, 1.66), Vector3(tx, 1.56, tz), 0.018)
	for sx: float in [-0.75, 0.75]:
		k.box(Vector3(0.07, 0.07, 1.48), Vector3(tx + sx, 2.34, tz), 0.0)
		for bz: float in [-0.48, -0.16, 0.16, 0.48]:
			k.box(Vector3(0.055, 0.72, 0.055), Vector3(tx + sx, 1.98, tz + bz), 0.0)
	# 앞·뒤 안전 가로봉(어린이 머리 보호 바)
	k.box(Vector3(1.48, 0.07, 0.07), Vector3(tx, 2.34, tz - 0.75), 0.0)
	k.box(Vector3(1.48, 0.07, 0.07), Vector3(tx, 2.34, tz + 0.75), 0.0)
	# 붉은 박공 지붕 + 용마루
	_enamel(k, red_enam, 0.42, 0.18)
	k.at(Vector3(tx - 0.48, 3.12, tz), Vector3(0, 0, 0.56))
	k.box(Vector3(1.22, 0.085, 2.02), Vector3.ZERO, 0.015)
	k.home()
	k.at(Vector3(tx + 0.48, 3.12, tz), Vector3(0, 0, -0.56))
	k.box(Vector3(1.22, 0.085, 2.02), Vector3.ZERO, 0.015)
	k.home()
	_enamel(k, yellow_enam, 0.38, 0.14)
	k.box(Vector3(0.14, 0.12, 2.06), Vector3(tx, 3.44, tz), 0.0)
	# 뒤쪽(+Z) 등반 사다리(2개 측목 + 6개 발판)
	k.wood(wood_dark)
	for lx: float in [-0.30, 0.30]:
		_strut(k, Vector3(tx + lx, 0.10, tz + 1.56), Vector3(tx + lx, 1.62, tz + 0.76), 0.065, 0.085)
	_enamel(k, yellow_enam, 0.38, 0.14)
	for ri: int in range(6):
		var t: float = float(ri + 1) / 7.0
		k.cyl(0.024, 0.60, Vector3(tx, lerpf(0.14, 1.58, t), lerpf(tz + 1.54, tz + 0.78, t)), "x", 7)
	# 앞쪽(-Z) 경사 스테인리스 미끄럼판 + 양쪽 붉은 안전 측벽 + 하단 착지 연장판
	var s_top := Vector3(tx, 1.52, tz - 0.74)
	var s_bot := Vector3(tx, 0.30, tz - 2.48)
	k.bright_steel()
	_strut(k, s_top, s_bot, 0.58, 0.045)
	k.box(Vector3(0.58, 0.045, 0.48), Vector3(tx, 0.28, tz - 2.70), 0.0)
	_enamel(k, red_enam, 0.38, 0.14)
	for sx: float in [-0.31, 0.31]:
		_strut(k, s_top + Vector3(sx, 0.11, 0), s_bot + Vector3(sx, 0.11, 0), 0.055, 0.19)
		k.box(Vector3(0.055, 0.18, 0.48), Vector3(tx + sx, 0.36, tz - 2.70), 0.0)
	k.iron()
	for sx: float in [-0.26, 0.26]:
		k.cyl(0.028, 0.24, Vector3(tx + sx, 0.18, tz - 2.86), "y", 7)

	# 4. 우측 A자 2인용 철제 그네(x=+1.85, z=+0.70)
	var sw_x: float = 1.85
	var sw_z: float = 0.70
	_enamel(k, blue_enam, 0.38, 0.16)
	k.cyl(0.056, 3.04, Vector3(sw_x, 2.68, sw_z), "x", 10)
	for sx: float in [-1.42, 1.42]:
		var px: float = sw_x + sx
		_stone(k, Color("#60635f"), 0.34)
		k.cyl(0.14, 0.14, Vector3(px, 0.11, sw_z - 0.92), "y", 8)
		k.cyl(0.14, 0.14, Vector3(px, 0.11, sw_z + 0.92), "y", 8)
		_enamel(k, blue_enam, 0.38, 0.16)
		_limb(k, Vector3(px, 0.14, sw_z - 0.92), Vector3(px, 2.68, sw_z), 0.048, 0.044, 8)
		_limb(k, Vector3(px, 0.14, sw_z + 0.92), Vector3(px, 2.68, sw_z), 0.048, 0.044, 8)
		# 중간 가로 보강 바
		_strut(k, Vector3(px, 1.24, sw_z - 0.52), Vector3(px, 1.24, sw_z + 0.52), 0.042, 0.042)
	# 그네 줄 2세트 + 고무 안장(하나는 정지, 하나는 살짝 흔들리는 생동감)
	var seats: Array = [
		[sw_x - 0.56, 0.62, sw_z, 0.0],
		[sw_x + 0.56, 0.74, sw_z - 0.32, 0.18],
	]
	for st: Array in seats:
		var cx: float = st[0]
		var cy: float = st[1]
		var cz: float = st[2]
		var tilt: float = st[3]
		k.steel()
		for dx: float in [-0.21, 0.21]:
			_strut(k, Vector3(cx + dx, 2.66, sw_z), Vector3(cx + dx, cy + 0.03, cz), 0.015, 0.015)
		k.rubber()
		k.at(Vector3(cx, cy, cz), Vector3(tilt, 0, 0))
		k.box(Vector3(0.48, 0.042, 0.22), Vector3.ZERO, 0.008)
		k.home()

	# 5. 앞-왼쪽 시소(x=-1.65, z=-2.55)
	var ss_x: float = -1.65
	var ss_z: float = -2.55
	_enamel(k, red_enam, 0.38, 0.16)
	k.box(Vector3(0.44, 0.08, 0.44), Vector3(ss_x, 0.14, ss_z), 0.0)
	for sz: float in [-0.14, 0.14]:
		_strut(k, Vector3(ss_x - 0.16, 0.16, ss_z + sz), Vector3(ss_x, 0.62, ss_z + sz), 0.042, 0.042)
		_strut(k, Vector3(ss_x + 0.16, 0.16, ss_z + sz), Vector3(ss_x, 0.62, ss_z + sz), 0.042, 0.042)
	k.steel()
	k.cyl(0.028, 0.38, Vector3(ss_x, 0.62, ss_z), "z", 8)
	k.at(Vector3(ss_x, 0.66, ss_z), Vector3(0, 0, 0.16))
	_enamel(k, yellow_enam, 0.36, 0.12)
	k.box(Vector3(2.56, 0.075, 0.28), Vector3.ZERO, 0.012)
	for ex: float in [-1.06, 1.06]:
		_enamel(k, red_enam, 0.36, 0.12)
		k.box(Vector3(0.32, 0.036, 0.30), Vector3(ex, 0.055, 0), 0.0)
		k.steel()
		var hx: float = ex * 0.72
		k.cyl(0.016, 0.24, Vector3(hx, 0.15, 0), "y", 6)
		k.cyl(0.016, 0.28, Vector3(hx, 0.26, 0), "z", 6)
	k.home()

	# 6. 앞-오른쪽 스프링 목마 + 보호자 벤치 + 입구 야간 볼라드 조명
	var sp_x: float = 1.15
	var sp_z: float = -1.75
	k.steel()
	k.cyl(0.075, 0.34, Vector3(sp_x, 0.28, sp_z), "y", 8)
	_enamel(k, Color("#3a8248"), 0.38, 0.12)
	k.box(Vector3(0.24, 0.22, 0.68), Vector3(sp_x, 0.56, sp_z), 0.014)
	k.box(Vector3(0.18, 0.26, 0.20), Vector3(sp_x, 0.74, sp_z - 0.24), 0.012)
	_enamel(k, yellow_enam, 0.36, 0.10)
	k.cyl(0.018, 0.36, Vector3(sp_x, 0.76, sp_z - 0.24), "x", 6)
	# 보호자 목재 벤치(x=+2.25, z=-2.78)
	k.iron()
	for bx: float in [1.62, 2.88]:
		k.box(Vector3(0.06, 0.42, 0.46), Vector3(bx, 0.30, -2.78), 0.0)
		k.box(Vector3(0.06, 0.42, 0.06), Vector3(bx, 0.68, -2.56), 0.0)
	k.wood(wood_main)
	for sz: float in [-2.92, -2.78, -2.64]:
		k.box(Vector3(1.52, 0.04, 0.11), Vector3(2.25, 0.52, sz), 0.0)
	for by: float in [0.66, 0.80]:
		k.box(Vector3(1.52, 0.10, 0.036), Vector3(2.25, by, -2.54), 0.0)
	# 입구 좌·우 야간 볼라드 등 2기
	for lx: float in [-1.10, 1.10]:
		k.iron()
		k.cyl(0.068, 0.82, Vector3(lx, 0.53, -3.40), "y", 8)
		k.glow(Color("#ffdf9a"), 0.72, true)
		k.cyl(0.058, 0.16, Vector3(lx, 0.98, -3.40), "y", 8)
		k.iron()
		k.cone(0.082, 0.02, 0.07, Vector3(lx, 1.09, -3.40), "y", 8)


# =========================================================================
# 17. tennis_a : 1975년대 야외 테니스장(코트·네트·심판대·펜스·조명탑, 15.60 x 6.72 x 15.60m)
# =========================================================================
static func _tennis_a(k: MeshKit) -> void:
	var apron_red := Color("#8e4334")
	var court_green := Color("#2a5d42")
	var line_white := Color("#eae8e0")
	var fence_green := Color("#253a2e")
	var pole_steel := Color("#7d858a")

	# LOD 2 (<= 500 tris)
	if k.lod >= 2:
		_enamel(k, apron_red, 0.50, 0.18)
		k.box(Vector3(15.60, 0.12, 15.60), Vector3(0, 0.06, 0), 0.0)
		_enamel(k, court_green, 0.50, 0.14)
		k.box(Vector3(9.40, 0.04, 12.60), Vector3(0, 0.14, 0), 0.0)
		_enamel(k, line_white, 0.45, 0.04)
		k.box(Vector3(9.80, 0.90, 0.08), Vector3(0, 0.60, 0), 0.0)
		k.paint(pole_steel, 0.40, 0.76, 0.20)
		for sx: float in [-7.30, 7.30]:
			for sz: float in [-5.80, 5.80]:
				k.cyl(0.11, 6.50, Vector3(sx, 3.32, sz), "y", 6)
				k.glow(Color("#fff2d0"), 0.75, true)
				k.box(Vector3(0.65, 0.24, 0.34), Vector3(sx * 0.95, 6.52, sz), 0.0)
		return

	# LOD 1 (<= 25% of LOD 0)
	if k.lod == 1:
		_stone(k, Color("#60635e"), 0.34)
		k.box(Vector3(15.60, 0.10, 15.60), Vector3(0, 0.05, 0), 0.0)
		_enamel(k, apron_red, 0.50, 0.18)
		k.box(Vector3(15.20, 0.05, 15.20), Vector3(0, 0.12, 0), 0.0)
		_enamel(k, court_green, 0.50, 0.14)
		k.box(Vector3(9.20, 0.03, 12.40), Vector3(0, 0.155, 0), 0.0)
		# 주요 코트 라인
		_enamel(k, line_white, 0.45, 0.04)
		for sz: float in [-6.20, -3.10, 3.10, 6.20]:
			k.box(Vector3(9.20 if absf(sz) > 4.0 else 7.10, 0.012, 0.10), Vector3(0, 0.175, sz), 0.0)
		for sx: float in [-4.60, 4.60]:
			k.box(Vector3(0.10, 0.012, 12.40), Vector3(sx, 0.175, 0), 0.0)
		k.box(Vector3(0.10, 0.012, 6.20), Vector3(0, 0.175, 0), 0.0)
		# 네트
		k.paint(fence_green, 0.46, 0.52, 0.20)
		for sx: float in [-5.00, 5.00]:
			k.cyl(0.055, 1.02, Vector3(sx, 0.65, 0), "y", 6)
		k.box(Vector3(10.00, 0.78, 0.04), Vector3(0, 0.58, 0), 0.0)
		_enamel(k, line_white, 0.44, 0.04)
		k.box(Vector3(10.04, 0.08, 0.06), Vector3(0, 1.00, 0), 0.0)
		# 외곽 펜스 뼈대 + 4개 조명탑 + 심판대
		k.paint(fence_green, 0.48, 0.50, 0.22)
		for sz: float in [-7.50, 7.50]:
			k.box(Vector3(15.00, 0.08, 0.08), Vector3(0, 2.95, sz), 0.0)
			for sx: float in [-7.50, -3.75, 0.0, 3.75, 7.50]:
				k.box(Vector3(0.08, 2.86, 0.08), Vector3(sx, 1.54, sz), 0.0)
		for sx: float in [-7.50, 7.50]:
			k.box(Vector3(0.08, 0.08, 15.00), Vector3(sx, 2.95, 0), 0.0)
			for sz: float in [-3.75, 0.0, 3.75]:
				k.box(Vector3(0.08, 2.86, 0.08), Vector3(sx, 1.54, sz), 0.0)
		k.wood(Color("#885d38"))
		k.box(Vector3(0.76, 1.80, 0.80), Vector3(-5.90, 1.04, 0), 0.0)
		k.paint(pole_steel, 0.40, 0.78, 0.20)
		for sx: float in [-7.30, 7.30]:
			for sz: float in [-5.80, 5.80]:
				k.cyl(0.095, 6.50, Vector3(sx, 3.35, sz), "y", 6)
				k.glow(Color("#fff2d0"), 0.80, true)
				k.box(Vector3(0.68, 0.22, 0.34), Vector3(sx * 0.94, 6.56, sz), 0.0)
		return

	# === LOD 0 (2,000 ~ 5,000 tris) ===
	# 1. 외곽 콘크리트 연석(15.60 x 15.60m) + 붉은 점토/아크릴 외곽 런오프 + 녹색 인플레이 코트
	_stone(k, Color("#626560"), 0.34)
	k.box(Vector3(15.60, 0.10, 15.60), Vector3(0, 0.05, 0), 0.02)
	_enamel(k, apron_red, 0.50, 0.16)
	k.box(Vector3(15.20, 0.045, 15.20), Vector3(0, 0.122, 0), 0.0)
	_enamel(k, court_green, 0.50, 0.12)
	k.box(Vector3(9.20, 0.028, 12.40), Vector3(0, 0.155, 0), 0.0)

	# 2. 흰색 규격 코트 라인(복식/단식 사이드라인, 베이스라인, 서비스라인, 센터라인)
	_enamel(k, line_white, 0.44, 0.04)
	var ly: float = 0.174
	# 베이스라인(앞·뒤) + 서비스라인
	for sz: float in [-6.15, 6.15]:
		k.box(Vector3(9.20, 0.012, 0.09), Vector3(0, ly, sz), 0.0)
		k.box(Vector3(0.08, 0.012, 0.26), Vector3(0, ly, sz - signf(sz) * 0.14), 0.0)
	for sz: float in [-3.10, 3.10]:
		k.box(Vector3(7.10, 0.012, 0.08), Vector3(0, ly, sz), 0.0)
	# 복식·단식 사이드라인 + 센터 서비스라인
	for sx: float in [-4.55, 4.55]:
		k.box(Vector3(0.09, 0.012, 12.39), Vector3(sx, ly, 0), 0.0)
	for sx: float in [-3.52, 3.52]:
		k.box(Vector3(0.08, 0.012, 12.30), Vector3(sx, ly, 0), 0.0)
	k.box(Vector3(0.08, 0.012, 6.20), Vector3(0, ly, 0), 0.0)

	# 3. 중앙 테니스 네트(좌·우 강철 지주 + 상단 흰 띠 + 촘촘한 격자 네트 줄 + 중앙 스트랩)
	k.paint(fence_green, 0.44, 0.58, 0.20)
	for sx: float in [-5.05, 5.05]:
		k.cyl(0.065, 0.06, Vector3(sx, 0.17, 0), "y", 8)
		k.cyl(0.048, 0.98, Vector3(sx, 0.65, 0), "y", 8)
		k.brass()
		k.cyl(0.052, 0.03, Vector3(sx, 1.14, 0), "y", 8)
		k.paint(fence_green, 0.44, 0.58, 0.20)
	# 네트 가로줄 5단 + 세로줄 21개(투과감 있는 실제 네트)
	k.paint(Color("#1b1f1e"), 0.65, 0.05, 0.15)
	for ny: float in [0.28, 0.44, 0.60, 0.76, 0.92]:
		k.box(Vector3(10.06, 0.014, 0.016), Vector3(0, ny, 0), 0.0)
	for ni: int in range(21):
		var nx: float = lerpf(-4.85, 4.85, float(ni) / 20.0)
		k.box(Vector3(0.014, 0.80, 0.014), Vector3(nx, 0.62, 0), 0.0)
	# 상단 흰 네트 밴드 + 중앙 고정 스트랩
	_enamel(k, line_white, 0.46, 0.06)
	k.box(Vector3(10.12, 0.075, 0.042), Vector3(0, 1.04, 0), 0.0)
	k.box(Vector3(0.065, 0.88, 0.032), Vector3(0, 0.58, 0), 0.0)

	# 4. 왼쪽 높은 심판대 의자(x=-5.95, z=0.0) + 작은 차양
	var ux: float = -5.95
	k.paint(Color("#e8e4da"), 0.40, 0.35, 0.12)
	for dz: float in [-0.34, 0.34]:
		_strut(k, Vector3(ux - 0.38, 0.14, dz), Vector3(ux - 0.18, 1.72, dz), 0.042, 0.042)
		_strut(k, Vector3(ux + 0.34, 0.14, dz), Vector3(ux + 0.24, 1.72, dz), 0.042, 0.042)
		k.box(Vector3(0.04, 0.58, 0.04), Vector3(ux - 0.22, 2.02, dz), 0.0)
		k.box(Vector3(0.46, 0.04, 0.04), Vector3(ux + 0.02, 1.98, dz), 0.0)
	# 등반 사다리 발판 4단
	for ri: int in range(4):
		var ry: float = 0.42 + float(ri) * 0.34
		k.box(Vector3(0.08, 0.03, 0.66), Vector3(ux + 0.32 - float(ri) * 0.02, ry, 0), 0.0)
	_enamel(k, Color("#245238"), 0.42, 0.12)
	k.box(Vector3(0.52, 0.06, 0.62), Vector3(ux + 0.02, 1.74, 0), 0.0)
	k.box(Vector3(0.06, 0.48, 0.62), Vector3(ux - 0.24, 2.02, 0), 0.0)
	k.wood(Color("#8c623a"))
	k.box(Vector3(0.24, 0.03, 0.56), Vector3(ux + 0.28, 1.96, 0), 0.0)
	# 심판대 차양
	k.steel()
	k.cyl(0.018, 1.08, Vector3(ux - 0.24, 2.48, 0), "y", 6)
	_enamel(k, Color("#245238"), 0.46, 0.12)
	k.cone(0.76, 0.06, 0.24, Vector3(ux - 0.14, 3.04, 0), "y", 8)

	# 5. 오른쪽 선수 대기 벤치 2개(x=+6.15, z=±2.20) + 테니스공 바구니
	for bz: float in [-2.20, 2.20]:
		k.iron()
		for dz: float in [-0.62, 0.62]:
			k.box(Vector3(0.44, 0.40, 0.055), Vector3(6.15, 0.34, bz + dz), 0.0)
		k.wood(Color("#865c36"))
		k.box(Vector3(0.46, 0.05, 1.56), Vector3(6.15, 0.56, bz), 0.0)
		k.box(Vector3(0.05, 0.32, 1.56), Vector3(6.38, 0.82, bz), 0.0)
	# 공 바구니(중앙 x=6.15, z=0)
	k.steel()
	k.cyl(0.22, 0.46, Vector3(6.15, 0.37, 0.0), "y", 8)
	_enamel(k, Color("#c8d624"), 0.42, 0.05)
	k.cyl(0.19, 0.08, Vector3(6.15, 0.58, 0.0), "y", 8)

	# 6. 4면 테니스장 외곽 철망 펜스(높이 3.0m, 앞-오른쪽 출입문 개방)
	k.paint(fence_green, 0.46, 0.54, 0.22)
	var fp_h: float = 2.92
	# 뒤(+Z) 및 앞(-Z, x=+4.2..+6.2 출입구 개방) 기둥·가로대
	for i: int in range(6):
		var px: float = lerpf(-7.50, 7.50, float(i) / 5.0)
		k.cyl(0.044, fp_h, Vector3(px, 0.14 + fp_h * 0.5, 7.50), "y", 6)
		if absf(px - 4.50) > 0.8:
			k.cyl(0.044, fp_h, Vector3(px, 0.14 + fp_h * 0.5, -7.50), "y", 6)
	# 좌(-X)·우(+X) 기둥
	for i: int in range(1, 5):
		var pz: float = lerpf(-7.50, 7.50, float(i) / 5.0)
		k.cyl(0.044, fp_h, Vector3(-7.50, 0.14 + fp_h * 0.5, pz), "y", 6)
		k.cyl(0.044, fp_h, Vector3(7.50, 0.14 + fp_h * 0.5, pz), "y", 6)
	# 상·중·하 가로 파이프 + 뒤·양측 바람막이 스크린 하단 띠
	for ry: float in [0.24, 1.56, 3.02]:
		k.box(Vector3(15.04, 0.055, 0.055), Vector3(0, ry, 7.50), 0.0)
		k.box(Vector3(0.055, 0.055, 15.04), Vector3(-7.50, ry, 0), 0.0)
		k.box(Vector3(0.055, 0.055, 15.04), Vector3(7.50, ry, 0), 0.0)
		# 앞쪽(-Z) 출입구 제외 구간
		k.box(Vector3(11.10, 0.055, 0.055), Vector3(-1.95, ry, -7.50), 0.0)
		k.box(Vector3(1.80, 0.055, 0.055), Vector3(6.60, ry, -7.50), 0.0)
	# 뒤·양측 하부 녹색 방풍망(코트 배경 시인성 + 입체감)
	_cloth(k, Color("#1f4531"), 0.16)
	k.box(Vector3(14.80, 1.24, 0.025), Vector3(0, 0.90, 7.46), 0.0)
	k.box(Vector3(0.025, 1.24, 14.80), Vector3(-7.46, 0.90, 0), 0.0)
	k.box(Vector3(0.025, 1.24, 14.80), Vector3(7.46, 0.90, 0), 0.0)
	# 상부 와이어 리브(간결한 세로 철선 표현)
	k.paint(Color("#2a3830"), 0.50, 0.55, 0.20)
	for wi: int in range(1, 15):
		var p: float = lerpf(-7.50, 7.50, float(wi) / 15.0)
		k.box(Vector3(0.016, 1.46, 0.016), Vector3(p, 2.28, 7.50), 0.0)
		k.box(Vector3(0.016, 1.46, 0.016), Vector3(-7.50, 2.28, p), 0.0)
		k.box(Vector3(0.016, 1.46, 0.016), Vector3(7.50, 2.28, p), 0.0)

	# 7. 네 모서리 야간 경기장 투광등 기둥 4기(높이 6.72m)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-5.80, 5.80]:
			var fx: float = sx * 7.26
			_stone(k, Color("#5a5d5a"), 0.34)
			k.box(Vector3(0.46, 0.24, 0.46), Vector3(fx, 0.22, sz), 0.0)
			k.paint(pole_steel, 0.36, 0.80, 0.22)
			k.lathe([[0.34, 0.12], [6.56, 0.072]], Vector3(fx, 0, sz), "y", 8, 0.7)
			# 상부 T자 크로스암 + 코트를 향해 기울어진 투광기 2기
			k.box(Vector3(0.10, 0.10, 1.10), Vector3(fx - sx * 0.16, 6.56, sz), 0.0)
			for dz: float in [-0.36, 0.36]:
				k.at(Vector3(fx - sx * 0.26, 6.52, sz + dz), Vector3(0, 0, sx * 0.42))
				k.iron()
				k.box(Vector3(0.24, 0.16, 0.34), Vector3(0, 0.04, 0), 0.0)
				k.glow(Color("#fff2d2"), 0.90, true)
				k.box(Vector3(0.20, 0.03, 0.30), Vector3(0, -0.05, 0), 0.0)
				k.home()


# =========================================================================
# 18. pool_a : 1975년대 야외 공동 수영장(수조·레인·다이빙대·선베드·파라솔, 15.60 x 3.80 x 15.60m)
# =========================================================================
static func _pool_a(k: MeshKit) -> void:
	var deck_stone := Color("#c6c1b4")
	var coping_white := Color("#e4e0d6")
	var tile_blue := Color("#1b6f8c")
	var water_col := Color("#22a6c4")
	var hedge_col := Color("#2f5830")
	var white_paint := Color("#e8e5dc")

	# 수영장 수조 위치(좌측 중심 x=-1.40, z=0.20, 내경 8.40 x 11.20m)
	var px: float = -1.40
	var pz: float = 0.20
	var pw: float = 8.40
	var pd: float = 11.20
	var deck_h: float = 0.38

	# LOD 2 (<= 500 tris)
	if k.lod >= 2:
		_stone(k, deck_stone, 0.24)
		k.box(Vector3(15.60, 0.36, 15.60), Vector3(0, 0.18, 0), 0.0)
		k.paint(water_col, 0.08, 0.0, 0.0)
		k.box(Vector3(pw, 0.06, pd), Vector3(px, 0.37, pz), 0.0)
		_enamel(k, Color("#248296"), 0.44, 0.12)
		k.cone(1.25, 0.08, 0.36, Vector3(5.20, 2.52, -2.80), "y", 6)
		_enamel(k, Color("#c84c38"), 0.44, 0.12)
		k.cone(1.25, 0.08, 0.36, Vector3(5.20, 2.52, 2.60), "y", 6)
		k.paint(white_paint, 0.46, 0.0, 0.12)
		k.box(Vector3(0.85, 2.30, 0.90), Vector3(3.85, 1.50, -0.10), 0.0)
		return

	# LOD 1 (<= 25% of LOD 0)
	if k.lod == 1:
		# 4면 데크 슬래브(수조 오목 파임 보존)
		_stone(k, deck_stone, 0.24)
		k.box(Vector3(2.20, deck_h, 15.60), Vector3(-6.70, deck_h * 0.5, 0), 0.0)
		k.box(Vector3(5.00, deck_h, 15.60), Vector3(5.30, deck_h * 0.5, 0), 0.0)
		k.box(Vector3(pw, deck_h, 2.40), Vector3(px, deck_h * 0.5, -6.60), 0.0)
		k.box(Vector3(pw, deck_h, 2.00), Vector3(px, deck_h * 0.5, 6.80), 0.0)
		k.paint(water_col, 0.08, 0.0, 0.0)
		k.box(Vector3(pw, 0.26, pd), Vector3(px, 0.13, pz), 0.0)
		# 레인 3줄 + 다이빙대 + 인명구조대 + 파라솔 2개 + 울타리 생울타리
		_enamel(k, Color("#d43a2c"), 0.42, 0.06)
		for lx: float in [px - 2.10, px, px + 2.10]:
			k.box(Vector3(0.09, 0.08, pd - 0.4), Vector3(lx, 0.29, pz), 0.0)
		k.paint(white_paint, 0.44, 0.0, 0.10)
		k.box(Vector3(0.55, 0.10, 2.20), Vector3(px, 1.14, pz + pd * 0.5 + 0.10), 0.0)
		k.box(Vector3(0.40, 0.72, 0.65), Vector3(px, 0.74, pz + pd * 0.5 + 0.75), 0.0)
		k.box(Vector3(0.84, 2.15, 0.84), Vector3(3.95, 1.44, -0.10), 0.0)
		for ui: int in range(2):
			var uz: float = -2.90 if ui == 0 else 2.80
			k.steel()
			k.cyl(0.04, 2.20, Vector3(5.40, 1.48, uz), "y", 6)
			_enamel(k, Color("#248296") if ui == 0 else Color("#c84c38"), 0.44, 0.12)
			k.cone(1.30, 0.06, 0.36, Vector3(5.40, 2.62, uz), "y", 8)
		k.paint(hedge_col, 0.94, 0.0, 0.22)
		k.box(Vector3(15.20, 0.78, 0.46), Vector3(0, 0.74, 7.50), 0.0)
		k.box(Vector3(0.46, 0.78, 15.00), Vector3(-7.50, 0.74, 0), 0.0)
		k.box(Vector3(0.46, 0.78, 15.00), Vector3(7.50, 0.74, 0), 0.0)
		return

	# === LOD 0 (2,000 ~ 5,000 tris) ===
	# 1. 지면 위로 0.38m 올라온 석재 데크 4변(가운데 8.4x11.2m 실제 오목 수조 공간 형성)
	_stone(k, deck_stone, 0.24)
	k.box(Vector3(2.20, deck_h, 15.60), Vector3(-6.70, deck_h * 0.5, 0), 0.015)      # 좌 데크(-7.8..-5.6)
	k.box(Vector3(5.00, deck_h, 15.60), Vector3(5.30, deck_h * 0.5, 0), 0.015)       # 우 데크(+2.8..+7.8)
	k.box(Vector3(pw, deck_h, 2.40), Vector3(px, deck_h * 0.5, -6.60), 0.015)        # 앞 데크(-7.8..-5.4)
	k.box(Vector3(pw, deck_h, 2.00), Vector3(px, deck_h * 0.5, 6.80), 0.015)         # 뒤 데크(+5.8..+7.8)
	# 입구(-Z 오른쪽) 완만한 계단 2단
	_stone(k, coping_white, 0.20)
	k.box(Vector3(2.40, 0.14, 0.40), Vector3(4.60, 0.07, -7.65), 0.0)
	k.box(Vector3(2.40, 0.26, 0.36), Vector3(4.60, 0.13, -7.45), 0.0)

	# 2. 수조 내부 타일 바닥·내벽 + 흰색 모따기 코핑 연석 + 반사 터쿼이즈 수면 + 야간 수중등
	_enamel(k, tile_blue, 0.42, 0.06)
	k.box(Vector3(pw, 0.05, pd), Vector3(px, 0.025, pz), 0.0)
	for sx: float in [px - pw * 0.5, px + pw * 0.5]:
		k.box(Vector3(0.08, 0.34, pd), Vector3(sx, 0.19, pz), 0.0)
	for sz: float in [pz - pd * 0.5, pz + pd * 0.5]:
		k.box(Vector3(pw, 0.34, 0.08), Vector3(px, 0.19, sz), 0.0)
	# 수면(y=0.28, 데크보다 10cm 아래 — 유리 셰이더 반사 효과로 반짝이는 물결)
	k.paint(water_col, 0.08, 0.0, 0.0)
	k.box(Vector3(pw - 0.12, 0.04, pd - 0.12), Vector3(px, 0.26, pz), 0.0)
	# 수조 4변 흰색 코핑 석재 테두리
	_stone(k, coping_white, 0.16)
	for sz: float in [pz - pd * 0.5 - 0.18, pz + pd * 0.5 + 0.18]:
		k.box(Vector3(pw + 0.72, 0.05, 0.36), Vector3(px, deck_h + 0.022, sz), 0.0)
	for sx: float in [px - pw * 0.5 - 0.18, px + pw * 0.5 + 0.18]:
		k.box(Vector3(0.36, 0.05, pd), Vector3(sx, deck_h + 0.022, pz), 0.0)
	# 수중 야간 조명 6개(좌·우 벽면 수면 바로 위/아래에서 에메랄드빛으로 빛남)
	k.glow(Color("#6ee8ff"), 0.85, true)
	for sx: float in [px - pw * 0.5 + 0.08, px + pw * 0.5 - 0.08]:
		for lz: float in [pz - 3.6, pz, pz + 3.6]:
			k.box(Vector3(0.06, 0.12, 0.42), Vector3(sx, 0.26, lz), 0.0)

	# 3. 수영장 레인 부표 줄 3개(빨강·하양·파랑 번갈아 부표) + 출발대 3기 + 크롬 사다리 2기 + 다이빙대
	var buoy_cols: Array = [Color("#c82c24"), Color("#f0ece4"), Color("#225a94")]
	for li: int in range(3):
		var lx: float = px - 2.10 + float(li) * 2.10
		k.steel()
		k.box(Vector3(0.025, 0.025, pd - 0.30), Vector3(lx, 0.285, pz), 0.0)
		for bi: int in range(11):
			var bz: float = lerpf(pz - 4.70, pz + 4.70, float(bi) / 10.0)
			_enamel(k, buoy_cols[(bi + li) % 3], 0.36, 0.04)
			k.cyl(0.058, 0.26, Vector3(lx, 0.295, bz), "z", 6)
	# 앞쪽(-Z) 출발대 4기(4개 레인 중앙마다 정확히 정렬)
	for si: int in range(4):
		var sx: float = px - 3.15 + float(si) * 2.10
		var sz: float = pz - pd * 0.5 - 0.36
		k.steel()
		k.cyl(0.065, 0.44, Vector3(sx, deck_h + 0.22, sz), "y", 8)
		_enamel(k, white_paint, 0.36, 0.08)
		k.at(Vector3(sx, deck_h + 0.46, sz + 0.06), Vector3(-0.14, 0, 0))
		k.box(Vector3(0.56, 0.065, 0.56), Vector3.ZERO, 0.01)
		k.home()
	# 뒤쪽(+Z) 깊은 수심 다이빙대(스프링 보드 + 계단 난간)
	var dv_z: float = pz + pd * 0.5 + 0.65
	_enamel(k, Color("#246894"), 0.40, 0.14)
	k.box(Vector3(0.46, 0.74, 0.72), Vector3(px, deck_h + 0.37, dv_z), 0.014)
	k.paint(white_paint, 0.36, 0.0, 0.08)
	k.box(Vector3(0.54, 0.075, 2.40), Vector3(px, deck_h + 0.78, dv_z - 0.62), 0.01)
	k.bright_steel()
	for dx: float in [-0.28, 0.28]:
		k.cyl(0.022, 0.84, Vector3(px + dx, deck_h + 1.18, dv_z + 0.26), "y", 6)
		_strut(k, Vector3(px + dx, deck_h + 1.56, dv_z + 0.26), Vector3(px + dx, deck_h + 1.14, dv_z - 0.38), 0.022, 0.022)
		_strut(k, Vector3(px + dx, deck_h + 0.02, dv_z + 0.88), Vector3(px + dx, deck_h + 0.78, dv_z + 0.36), 0.026, 0.026)
	# 오른쪽 수조 벽면 스테인리스 입수 사다리 2기
	k.bright_steel()
	for lz: float in [pz - 3.90, pz + 3.90]:
		for dz: float in [-0.24, 0.24]:
			k.cyl(0.020, 0.86, Vector3(px + pw * 0.5 + 0.04, deck_h + 0.26, lz + dz), "y", 6)
			k.cyl(0.020, 0.34, Vector3(px + pw * 0.5 + 0.20, deck_h + 0.68, lz + dz), "x", 6)
			k.cyl(0.020, 0.68, Vector3(px + pw * 0.5 + 0.36, deck_h + 0.34, lz + dz), "y", 6)
		k.box(Vector3(0.06, 0.024, 0.46), Vector3(px + pw * 0.5 - 0.02, 0.30, lz), 0.0)

	# 4. 우측 데크: 인명구조대 높은 의자 + 구명튜브 + 선베드 4개 + 파라솔 2개 + 야외 샤워기
	var lg_x: float = 3.95
	var lg_z: float = -0.10
	_enamel(k, white_paint, 0.42, 0.10)
	for dx: float in [-0.36, 0.36]:
		for dz: float in [-0.36, 0.36]:
			_strut(k, Vector3(lg_x + dx * 1.25, deck_h, lg_z + dz * 1.25), Vector3(lg_x + dx, deck_h + 1.62, lg_z + dz), 0.05, 0.05)
	for ri: int in range(4):
		k.box(Vector3(0.06, 0.03, 0.72), Vector3(lg_x + 0.42 - float(ri) * 0.03, deck_h + 0.34 + float(ri) * 0.34, lg_z), 0.0)
	k.box(Vector3(0.76, 0.07, 0.76), Vector3(lg_x, deck_h + 1.64, lg_z), 0.0)
	k.box(Vector3(0.07, 0.56, 0.76), Vector3(lg_x + 0.34, deck_h + 1.94, lg_z), 0.0)
	# 빨간 구명튜브(구조대 옆에 걸림) + 구조대 차양
	_enamel(k, Color("#c8261e"), 0.38, 0.06)
	k.cyl(0.24, 0.08, Vector3(lg_x, deck_h + 1.15, lg_z - 0.44), "z", 10)
	_enamel(k, white_paint, 0.40, 0.06)
	k.cyl(0.11, 0.09, Vector3(lg_x, deck_h + 1.15, lg_z - 0.44), "z", 8)
	k.steel()
	k.cyl(0.022, 1.25, Vector3(lg_x + 0.34, deck_h + 2.42, lg_z), "y", 6)
	_enamel(k, Color("#c8261e"), 0.44, 0.10)
	k.cone(0.92, 0.06, 0.28, Vector3(lg_x + 0.16, deck_h + 3.10, lg_z), "y", 8)

	# 선베드 4개 + 줄무늬 파라솔 2개
	var lounger_zs: Array = [-4.20, -2.50, 2.00, 3.70]
	var towel_cols: Array = [Color("#287c96"), Color("#d4a428"), Color("#c84c38"), Color("#3e8656")]
	for i: int in range(4):
		var lz: float = lounger_zs[i]
		var lx: float = 5.45
		_enamel(k, white_paint, 0.40, 0.10)
		k.box(Vector3(1.88, 0.06, 0.72), Vector3(lx, deck_h + 0.32, lz), 0.0)
		for dx: float in [-0.72, 0.72]:
			for dz: float in [-0.30, 0.30]:
				k.box(Vector3(0.05, 0.32, 0.05), Vector3(lx + dx, deck_h + 0.16, lz + dz), 0.0)
		# 등받이 살짝 일으켜 세움
		k.at(Vector3(lx + 0.74, deck_h + 0.48, lz), Vector3(0, 0, 0.56))
		k.box(Vector3(0.62, 0.055, 0.70), Vector3.ZERO, 0.0)
		k.home()
		_cloth(k, towel_cols[i], 0.06)
		k.box(Vector3(1.16, 0.024, 0.58), Vector3(lx - 0.18, deck_h + 0.362, lz), 0.0)
	for ui: int in range(2):
		var uz: float = -3.35 if ui == 0 else 2.85
		var ucol: Color = Color("#247c94") if ui == 0 else Color("#c84c38")
		_stone(k, Color("#5a5c58"), 0.30)
		k.cyl(0.26, 0.08, Vector3(5.55, deck_h + 0.04, uz), "y", 8)
		k.steel()
		k.cyl(0.032, 2.24, Vector3(5.55, deck_h + 1.18, uz), "y", 7)
		_enamel(k, ucol, 0.46, 0.10)
		k.cone(1.38, 0.08, 0.38, Vector3(5.55, deck_h + 2.40, uz), "y", 8)
		k.brass()
		k.ball(0.05, Vector3(5.55, deck_h + 2.61, uz), 6)

	# 야외 샤워기(뒤-오른쪽 코너 x=6.35, z=5.80)
	k.bright_steel()
	k.cyl(0.032, 2.20, Vector3(6.35, deck_h + 1.10, 5.80), "y", 7)
	k.cyl(0.024, 0.36, Vector3(6.18, deck_h + 2.16, 5.80), "x", 6)
	k.cone(0.095, 0.025, 0.07, Vector3(6.00, deck_h + 2.09, 5.80), "y", 8)

	# 5. 외곽 생울타리 + 흰 목재 울타리 + 야간 데크 볼라드 등 4기
	k.paint(hedge_col, 0.94, 0.0, 0.20)
	k.box(Vector3(15.20, 0.82, 0.48), Vector3(0, deck_h + 0.41, 7.50), 0.0)
	k.box(Vector3(0.48, 0.82, 15.00), Vector3(-7.50, deck_h + 0.41, 0), 0.0)
	k.box(Vector3(0.48, 0.82, 15.00), Vector3(7.50, deck_h + 0.41, 0), 0.0)
	k.box(Vector3(10.60, 0.82, 0.48), Vector3(-2.30, deck_h + 0.41, -7.50), 0.0)
	k.box(Vector3(1.60, 0.82, 0.48), Vector3(6.80, deck_h + 0.41, -7.50), 0.0)
	# 데크 야간 볼라드 등 4기
	for lp: Array in [[-6.50, -6.50], [-6.50, 6.50], [6.60, -6.50], [6.60, 6.50]]:
		k.iron()
		k.cyl(0.07, 0.78, Vector3(float(lp[0]), deck_h + 0.39, float(lp[1])), "y", 8)
		k.glow(Color("#ffe2a0"), 0.78, true)
		k.cyl(0.06, 0.16, Vector3(float(lp[0]), deck_h + 0.84, float(lp[1])), "y", 8)
		k.iron()
		k.cone(0.085, 0.02, 0.07, Vector3(float(lp[0]), deck_h + 0.95, float(lp[1])), "y", 8)


# =========================================================================
# 19. atm_a : 2000년대 거리 독립형 ATM 부스 (1.12 x 2.26 x 0.96m)
# =========================================================================
static func _atm_a(k: MeshKit) -> void:
	var navy := Color("#1c3250")
	var silver := Color("#bfc5cb")
	var slate := Color("#2a3038")
	var screen_col := Color("#74ccff")

	if k.lod >= 2:
		_stone(k, Color("#5a5d5a"), 0.30)
		k.box(Vector3(1.12, 0.10, 0.96), Vector3(0, 0.05, 0), 0.0)
		_enamel(k, navy, 0.36, 0.14)
		k.box(Vector3(0.98, 2.12, 0.80), Vector3(0, 1.16, 0.04), 0.0)
		k.glow(screen_col, 0.72, true)
		k.box(Vector3(0.46, 0.36, 0.04), Vector3(0, 1.38, -0.37), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#5a5d5a"), 0.30)
		k.box(Vector3(1.12, 0.08, 0.96), Vector3(0, 0.04, 0), 0.0)
		_enamel(k, navy, 0.36, 0.14)
		k.box(Vector3(0.98, 1.98, 0.72), Vector3(0, 1.07, 0.08), 0.0)
		for sx: float in [-0.45, 0.45]:
			k.box(Vector3(0.08, 1.60, 0.24), Vector3(sx, 1.34, -0.34), 0.0)
		k.paint(silver, 0.30, 0.82, 0.14)
		k.box(Vector3(0.76, 0.96, 0.10), Vector3(0, 1.24, -0.28), 0.0)
		k.glow(screen_col, 0.75, true)
		k.box(Vector3(0.42, 0.32, 0.04), Vector3(-0.04, 1.44, -0.34), 0.0)
		k.glow(Color("#dceeff"), 0.58, true)
		k.box(Vector3(0.84, 0.20, 0.06), Vector3(0, 2.12, -0.30), 0.0)
		return

	# === LOD 0 ===
	# 1. 화강암 기초 받침(땅 접지)
	_stone(k, Color("#585b58"), 0.30)
	k.box(Vector3(1.12, 0.08, 0.96), Vector3(0, 0.04, 0), 0.015)

	# 2. 네이비·슬레이트 금속 본체 + 뒤쪽 서비스 도어·환기 루버(4면 마감)
	_enamel(k, navy, 0.36, 0.14)
	k.box(Vector3(0.96, 1.94, 0.72), Vector3(0, 1.05, 0.08), 0.018)
	k.paint(slate, 0.42, 0.55, 0.18)
	k.box(Vector3(0.76, 1.56, 0.025), Vector3(0, 1.02, 0.445), 0.0)
	k.steel()
	k.box(Vector3(0.44, 0.22, 0.020), Vector3(0, 1.62, 0.456), 0.0)
	# 양쪽 사생활 보호 측벽 날개 + 상단 차양 후드
	_enamel(k, navy, 0.34, 0.12)
	for sx: float in [-0.44, 0.44]:
		k.box(Vector3(0.08, 1.68, 0.28), Vector3(sx, 1.24, -0.34), 0.012)
	k.box(Vector3(1.00, 0.26, 0.94), Vector3(0, 2.12, -0.02), 0.016)
	# 지붕 위 소형 방수 캡·안테나
	k.paint(slate, 0.42, 0.58, 0.20)
	k.box(Vector3(0.84, 0.05, 0.74), Vector3(0, 2.26, 0.02), 0.0)

	# 3. 오목한 스테인리스 조작부(화면·경사 키패드·카드 투입구·지폐 출구)
	k.paint(silver, 0.28, 0.85, 0.12)
	k.box(Vector3(0.78, 1.04, 0.06), Vector3(0, 1.26, -0.27), 0.0)
	# 발광 터치 스크린 + 어두운 베젤
	k.paint(slate, 0.35, 0.4, 0.08)
	k.box(Vector3(0.48, 0.38, 0.045), Vector3(-0.07, 1.46, -0.30), 0.0)
	k.glow(screen_col, 0.75, true)
	k.box(Vector3(0.42, 0.32, 0.020), Vector3(-0.07, 1.46, -0.324), 0.0)
	# 오른쪽 카드 투입구(녹색 안내 불빛) + 영수증 슬롯
	k.glow(Color("#32d878"), 0.55, true)
	k.box(Vector3(0.11, 0.036, 0.032), Vector3(0.26, 1.50, -0.305), 0.0)
	k.paint(Color("#14161a"), 0.70, 0.1, 0.1)
	k.box(Vector3(0.10, 0.020, 0.028), Vector3(0.26, 1.38, -0.305), 0.0)
	# 경사 키패드 선반 + 숫자 패드 블록
	k.paint(silver, 0.28, 0.84, 0.12)
	k.at(Vector3(0, 1.12, -0.35), Vector3(0.42, 0, 0))
	k.box(Vector3(0.74, 0.055, 0.24), Vector3.ZERO, 0.0)
	k.bright_steel()
	k.box(Vector3(0.26, 0.022, 0.14), Vector3(-0.08, 0.032, 0.0), 0.0)
	k.home()
	# 하단 지폐 출구 슬롯
	k.paint(Color("#14161a"), 0.75, 0.1, 0.12)
	k.box(Vector3(0.32, 0.055, 0.040), Vector3(-0.05, 0.92, -0.295), 0.0)

	# 4. 상단 야간 발광 도형 헤더 간판(카드·화폐 도형, 글자 없음) + 천장 보안등
	k.glow(Color("#e4f2ff"), 0.62, true)
	k.box(Vector3(0.84, 0.16, 0.032), Vector3(0, 2.12, -0.492), 0.0)
	_enamel(k, navy, 0.34, 0.06)
	k.box(Vector3(0.18, 0.10, 0.014), Vector3(-0.22, 2.12, -0.510), 0.0)
	k.box(Vector3(0.32, 0.028, 0.014), Vector3(0.10, 2.14, -0.510), 0.0)
	k.box(Vector3(0.24, 0.024, 0.014), Vector3(0.06, 2.09, -0.510), 0.0)
	# 조작부 천장 내려 비추는 백색 LED
	k.glow(Color("#eef6ff"), 0.70, true)
	k.box(Vector3(0.54, 0.022, 0.08), Vector3(0, 1.98, -0.34), 0.0)


# =========================================================================
# 20. bike_share_a : 2000년대 공유 자전거 대여소(키오스크·거치대4·자전거3, 3.88 x 1.72 x 1.88m)
# =========================================================================
static func _bike_share_a(k: MeshKit) -> void:
	var dock_dark := Color("#2c3238")
	var steel_col := Color("#9ea5ab")
	var bike_xs: Array = [-0.74, 0.08, 1.62]  # 3번 거치대(+0.86)는 비워 두어 대여소 느낌 강조

	if k.lod >= 2:
		k.paint(dock_dark, 0.45, 0.55, 0.22)
		k.box(Vector3(3.86, 0.12, 0.62), Vector3(0, 0.06, 0.52), 0.0)
		k.box(Vector3(0.38, 1.66, 0.28), Vector3(-1.66, 0.88, 0.52), 0.0)
		k.livery(1, 0.36, 0.12, 0.10)
		for bx: float in bike_xs:
			k.box(Vector3(0.32, 0.92, 1.56), Vector3(bx, 0.52, -0.18), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#5d605d"), 0.30)
		k.box(Vector3(3.88, 0.08, 0.64), Vector3(0, 0.04, 0.52), 0.0)
		k.paint(dock_dark, 0.42, 0.60, 0.20)
		k.box(Vector3(0.38, 1.64, 0.26), Vector3(-1.66, 0.88, 0.52), 0.0)
		k.glow(Color("#6cd4ff"), 0.72, true)
		k.box(Vector3(0.24, 0.30, 0.03), Vector3(-1.66, 1.18, 0.38), 0.0)
		for dx: float in [-0.74, 0.08, 0.86, 1.62]:
			k.paint(steel_col, 0.38, 0.78, 0.18)
			k.box(Vector3(0.14, 0.72, 0.22), Vector3(dx, 0.42, 0.52), 0.0)
		for bx: float in bike_xs:
			k.rubber()
			k.cyl(0.30, 0.06, Vector3(bx, 0.32, 0.24), "x", 6)
			k.cyl(0.30, 0.06, Vector3(bx, 0.32, -0.78), "x", 6)
			k.livery(1, 0.34, 0.16, 0.10)
			k.box(Vector3(0.08, 0.52, 0.94), Vector3(bx, 0.62, -0.27), 0.0)
			k.iron()
			k.box(Vector3(0.46, 0.05, 0.05), Vector3(bx, 0.98, 0.16), 0.0)
		return

	# === LOD 0 ===
	# 1. 지면 거치대 플랫폼 + 결제 단말기 토템(태양광 상단 캡 + 발광 화면)
	_stone(k, Color("#5c605d"), 0.28)
	k.box(Vector3(3.88, 0.07, 0.64), Vector3(0, 0.035, 0.52), 0.012)
	k.paint(dock_dark, 0.42, 0.62, 0.20)
	k.box(Vector3(3.68, 0.06, 0.24), Vector3(0, 0.09, 0.56), 0.0)
	# 왼쪽 결제 단말기 토템(x=-1.66)
	k.box(Vector3(0.38, 1.56, 0.24), Vector3(-1.66, 0.85, 0.52), 0.014)
	k.glow(Color("#6cd4ff"), 0.72, true)
	k.box(Vector3(0.24, 0.30, 0.02), Vector3(-1.66, 1.18, 0.395), 0.0)
	k.paint(Color("#1a3554"), 0.28, 0.30, 0.06)
	k.at(Vector3(-1.66, 1.67, 0.52), Vector3(0.26, 0, 0))
	k.box(Vector3(0.42, 0.035, 0.32), Vector3.ZERO, 0.0)
	k.home()

	# 2. 4개 자전거 잠금 도킹 볼라드(상태 LED 링 포함)
	var dock_xs: Array = [-0.74, 0.08, 0.86, 1.62]
	for di: int in range(4):
		var dx: float = dock_xs[di]
		var occupied: bool = (di != 2)
		k.paint(steel_col, 0.34, 0.82, 0.16)
		k.box(Vector3(0.14, 0.68, 0.22), Vector3(dx, 0.42, 0.52), 0.010)
		k.paint(dock_dark, 0.42, 0.55, 0.18)
		k.box(Vector3(0.11, 0.26, 0.12), Vector3(dx, 0.38, 0.38), 0.0)
		k.glow(Color("#2ee07a") if occupied else Color("#f0a828"), 0.70, true)
		k.box(Vector3(0.15, 0.045, 0.08), Vector3(dx, 0.72, 0.46), 0.0)

	# 3. 거치된 공유 자전거 3대(스텝스루 프레임·바퀴·핸들·앞바구니·안장, livery 1)
	for bx: float in bike_xs:
		var z_f: float = 0.22   # 앞바퀴(도크 쪽)
		var z_r: float = -0.82  # 뒷바퀴
		var wr: float = 0.31
		# 앞·뒷바퀴(고무 타이어 + 알로이 허브 + 간결한 십자 스포크)
		for wz: float in [z_f, z_r]:
			k.rubber()
			k.cyl(wr, 0.050, Vector3(bx, wr, wz), "x", 8)
			k.paint(steel_col, 0.32, 0.84, 0.12)
			k.cyl(wr * 0.74, 0.056, Vector3(bx, wr, wz), "x", 8)
		# 차체 프레임(livery 1 스텝스루 도시 자전거)
		k.livery(1, 0.32, 0.18, 0.08)
		_strut(k, Vector3(bx, wr, z_f), Vector3(bx, 0.94, z_f - 0.12), 0.036, 0.036)     # 포크+헤드튜브
		_strut(k, Vector3(bx, 0.76, z_f - 0.08), Vector3(bx, 0.34, -0.34), 0.042, 0.042)  # 다운튜브
		_strut(k, Vector3(bx, 0.34, -0.34), Vector3(bx, 0.84, -0.52), 0.038, 0.038)       # 시트튜브
		_strut(k, Vector3(bx, 0.34, -0.34), Vector3(bx, wr, z_r), 0.028, 0.028)           # 체인스테이
		_strut(k, Vector3(bx, 0.72, -0.48), Vector3(bx, wr, z_r), 0.024, 0.024)           # 시트스테이
		# 핸들바 + 그립 + 앞 바구니 + 안장
		k.paint(dock_dark, 0.42, 0.55, 0.14)
		k.cyl(0.018, 0.52, Vector3(bx, 0.95, z_f - 0.14), "x", 6)
		k.box(Vector3(0.28, 0.18, 0.22), Vector3(bx, 0.84, z_f + 0.06), 0.0)
		_cloth(k, Color("#1d2024"), 0.08)
		k.box(Vector3(0.16, 0.065, 0.24), Vector3(bx, 0.88, -0.54), 0.0)


# =========================================================================
# 21. ev_charger_a : 2000년대 전기차 급속 충전기 2포트 (1.72 x 2.08 x 1.06m)
# =========================================================================
static func _ev_charger_a(k: MeshKit) -> void:
	var white_body := Color("#e8ecef")
	var dark_trim := Color("#232930")
	var led_cyan := Color("#2ee8a6")
	var bollard_yel := Color("#d69e18")

	if k.lod >= 2:
		_stone(k, Color("#606360"), 0.30)
		k.box(Vector3(1.72, 0.14, 1.06), Vector3(0, 0.07, 0), 0.0)
		_enamel(k, white_body, 0.30, 0.08)
		k.box(Vector3(0.76, 1.88, 0.46), Vector3(0, 1.08, 0.05), 0.0)
		k.glow(led_cyan, 0.80, true)
		k.box(Vector3(0.80, 0.10, 0.48), Vector3(0, 1.98, 0.05), 0.0)
		return

	if k.lod == 1:
		_stone(k, Color("#606360"), 0.30)
		k.box(Vector3(1.72, 0.14, 1.06), Vector3(0, 0.07, 0), 0.0)
		for sx: float in [-0.66, 0.66]:
			_enamel(k, bollard_yel, 0.36, 0.12)
			k.cyl(0.058, 0.74, Vector3(sx, 0.51, -0.32), "y", 6)
		_enamel(k, white_body, 0.30, 0.08)
		k.box(Vector3(0.78, 1.88, 0.48), Vector3(0, 1.08, 0.06), 0.0)
		k.paint(dark_trim, 0.38, 0.45, 0.12)
		k.box(Vector3(0.56, 1.24, 0.05), Vector3(0, 1.22, -0.19), 0.0)
		k.glow(led_cyan, 0.82, true)
		k.box(Vector3(0.82, 0.08, 0.50), Vector3(0, 1.96, 0.06), 0.0)
		k.glow(Color("#68d6ff"), 0.72, true)
		k.box(Vector3(0.36, 0.28, 0.03), Vector3(0, 1.44, -0.22), 0.0)
		return

	# === LOD 0 ===
	# 1. 모따기 콘크리트 아일랜드 연석 + 보호용 노란 강철 볼라드 2기
	_stone(k, Color("#5e625e"), 0.30)
	k.box(Vector3(1.72, 0.14, 1.06), Vector3(0, 0.07, 0), 0.024)
	for sx: float in [-0.66, 0.66]:
		k.iron()
		k.cyl(0.088, 0.03, Vector3(sx, 0.155, -0.32), "y", 8)
		_enamel(k, bollard_yel, 0.34, 0.12)
		k.cyl(0.055, 0.72, Vector3(sx, 0.52, -0.32), "y", 10)
		k.paint(dark_trim, 0.45, 0.2, 0.1)
		k.cyl(0.058, 0.10, Vector3(sx, 0.74, -0.32), "y", 10)
		_enamel(k, bollard_yel, 0.34, 0.12)
		k.ball(0.055, Vector3(sx, 0.88, -0.32), 8)

	# 2. 충전기 본체(화이트 모따기 모노리스 + 어두운 전면 디스플레이 패널 + 뒤쪽 냉각 루버)
	k.paint(dark_trim, 0.42, 0.50, 0.16)
	k.box(Vector3(0.82, 0.12, 0.52), Vector3(0, 0.20, 0.06), 0.0)
	_enamel(k, white_body, 0.28, 0.08)
	k.box(Vector3(0.76, 1.76, 0.46), Vector3(0, 1.14, 0.06), 0.022)
	# 상단 비스듬한 빗물 캡 + 발광 LED 상태 띠(밤에 또렷한 민트 그린)
	k.glow(led_cyan, 0.84, true)
	k.box(Vector3(0.80, 0.075, 0.50), Vector3(0, 1.94, 0.06), 0.0)
	k.paint(dark_trim, 0.36, 0.55, 0.12)
	k.box(Vector3(0.78, 0.065, 0.50), Vector3(0, 2.01, 0.06), 0.012)
	# 앞면 검은 강화유리 제어부 + 발광 터치 스크린 + 번개/충전 도형 아이콘(글자 없음)
	k.glass()
	k.box(Vector3(0.56, 1.16, 0.036), Vector3(0, 1.24, -0.175), 0.0)
	k.glow(Color("#68d6ff"), 0.72, true)
	k.box(Vector3(0.38, 0.28, 0.020), Vector3(0, 1.48, -0.194), 0.0)
	# 번개 도형 심볼(화면 아래)
	k.glow(led_cyan, 0.65, true)
	_strut(k, Vector3(-0.04, 1.24, -0.196), Vector3(0.05, 1.16, -0.196), 0.032, 0.012)
	_strut(k, Vector3(0.05, 1.16, -0.196), Vector3(-0.04, 1.06, -0.196), 0.032, 0.012)
	# 뒤쪽(+Z) 방열판 루버(4면 마감)
	k.paint(dark_trim, 0.46, 0.55, 0.18)
	for ly: float in [0.62, 0.76, 0.90, 1.04, 1.56]:
		k.box(Vector3(0.54, 0.055, 0.024), Vector3(0, ly, 0.296), 0.0)

	# 3. 좌·우 2포트 충전 케이블 & 커넥터 홀스터(부드러운 곡선 호스)
	for sx: float in [-1.0, 1.0]:
		var hx: float = sx * 0.415
		# 커넥터 꽂이 홀스터 + 충전 건 손잡이
		k.paint(dark_trim, 0.40, 0.50, 0.12)
		k.box(Vector3(0.09, 0.20, 0.14), Vector3(hx, 1.26, -0.02), 0.0)
		_enamel(k, Color("#247c94"), 0.34, 0.08)
		k.box(Vector3(0.075, 0.14, 0.09), Vector3(hx + sx * 0.03, 1.24, -0.06), 0.0)
		# 늘어진 두꺼운 고무 급속 충전 케이블(뒤집힘 없는 분할 튜브 + 둥근 관절)
		k.rubber()
		var pts: Array = [
			Vector3(hx, 1.66, 0.08),
			Vector3(hx + sx * 0.11, 1.20, 0.14),
			Vector3(hx + sx * 0.14, 0.64, 0.09),
			Vector3(hx + sx * 0.10, 0.48, 0.00),
			Vector3(hx + sx * 0.05, 0.86, -0.05),
			Vector3(hx + sx * 0.03, 1.18, -0.06),
		]
		for pi: int in range(pts.size() - 1):
			_limb(k, pts[pi], pts[pi + 1], 0.022, 0.022, 6)
			if pi > 0:
				k.ball(0.022, pts[pi], 5)


# =========================================================================
# 22. food_truck_a : 2000년대 모던 푸드트럭(열린 서빙 차양·조리창·지붕 간판, 2.52 x 2.78 x 4.92m)
# =========================================================================
static func _food_truck_a(k: MeshKit) -> void:
	var cream := Color("#efe8d8")
	var dark_trim := Color("#23272c")
	var counter_st := Color("#b8c0c6")
	var hw: float = 1.02

	if k.lod >= 2:
		k.rubber()
		for sz: float in [-1.42, 1.32]:
			for sx: float in [-0.94, 0.94]:
				k.cyl(0.35, 0.22, Vector3(sx, 0.35, sz), "x", 6)
		k.livery(1, 0.34, 0.12, 0.14)
		k.box(Vector3(hw * 2.0, 0.84, 4.78), Vector3(0, 0.78, 0.0), 0.0)
		_enamel(k, cream, 0.36, 0.12)
		k.box(Vector3(hw * 1.96, 1.28, 3.68), Vector3(0, 1.82, 0.50), 0.0)
		k.glass()
		k.box(Vector3(1.76, 0.68, 0.74), Vector3(0, 1.56, -1.56), 0.0)
		return

	if k.lod == 1:
		for sz: float in [-1.42, 1.32]:
			for sx: float in [-0.92, 0.92]:
				k.rubber()
				k.cyl(0.35, 0.20, Vector3(sx, 0.35, sz), "x", 8)
				k.steel()
				k.cyl(0.20, 0.22, Vector3(sx, 0.35, sz), "x", 8)
		k.livery(1, 0.32, 0.12, 0.14)
		k.box(Vector3(hw * 2.0, 0.82, 4.78), Vector3(0, 0.76, 0.0), 0.0)
		_enamel(k, cream, 0.36, 0.12)
		k.box(Vector3(hw * 1.96, 1.34, 3.70), Vector3(0, 1.84, 0.52), 0.0)
		k.glass()
		k.box(Vector3(1.80, 0.68, 0.78), Vector3(0, 1.56, -1.60), 0.0)
		# 열린 서빙 차양(-X 측면) + 발광 조리창
		k.livery(1, 0.32, 0.12, 0.12)
		k.at(Vector3(-1.38, 2.20, 0.42), Vector3(0, 0, -0.45))
		k.box(Vector3(0.86, 0.06, 2.20), Vector3.ZERO, 0.0)
		k.home()
		k.lit_glass()
		k.box(Vector3(0.08, 0.86, 2.12), Vector3(-0.98, 1.62, 0.42), 0.0)
		k.steel()
		k.box(Vector3(0.56, 0.24, 0.78), Vector3(0.0, 2.62, 0.55), 0.0)
		return

	# === LOD 0 (<= 1,500 tris) ===
	# 1. 하부 섀시 + 4개 바퀴(타이어 + 림 + 허브) + 앞뒤 범퍼
	k.iron()
	k.box(Vector3(1.48, 0.14, 4.30), Vector3(0, 0.34, 0.0), 0.0)
	for sz: float in [-1.42, 1.32]:
		for sx: float in [-0.91, 0.91]:
			k.rubber()
			k.cyl(0.35, 0.21, Vector3(sx, 0.35, sz), "x", 10)
			k.steel()
			k.cyl(0.21, 0.225, Vector3(sx, 0.35, sz), "x", 10)
			k.bright_steel()
			k.cyl(0.075, 0.24, Vector3(sx, 0.35, sz), "x", 8)
	# 앞(-Z)·뒤(+Z) 범퍼
	k.paint(dark_trim, 0.46, 0.25, 0.22)
	k.box(Vector3(hw * 2.04, 0.18, 0.16), Vector3(0, 0.40, -2.40), 0.0)
	k.box(Vector3(hw * 2.04, 0.18, 0.16), Vector3(0, 0.40, 2.40), 0.0)

	# 2. 투톤 스텝밴 차체(아래 회사색 livery 1, 위 크림 화이트, 앞 보닛·캐빈)
	k.livery(1, 0.30, 0.14, 0.12)
	k.box(Vector3(hw * 2.0, 0.78, 4.74), Vector3(0, 0.80, 0.0), 0.020)
	# 휠아치 장식 플레어 4개
	k.paint(dark_trim, 0.50, 0.15, 0.22)
	for sz: float in [-1.42, 1.32]:
		for sx: float in [-1.01, 1.01]:
			k.box(Vector3(0.06, 0.10, 0.82), Vector3(sx, 0.72, sz), 0.0)
	# 상부 주방 박스(크림 화이트) + 허리 포인트 스트라이프
	_enamel(k, cream, 0.34, 0.10)
	k.box(Vector3(hw * 1.96, 1.34, 3.68), Vector3(0, 1.84, 0.52), 0.022)
	k.livery(1, 0.30, 0.14, 0.10, 0.90)
	k.box(Vector3(hw * 2.00, 0.11, 3.72), Vector3(0, 2.44, 0.52), 0.0)

	# 3. 앞 운전석 캐빈(경사 앞유리·측면 창·전조등·그릴·사이드미러)
	k.livery(1, 0.30, 0.14, 0.12)
	k.box(Vector3(1.94, 0.46, 0.92), Vector3(0, 1.18, -1.88), 0.018)
	k.glass()
	k.at(Vector3(0, 1.74, -1.64), Vector3(0.32, 0, 0))
	k.box(Vector3(1.76, 0.84, 0.08), Vector3.ZERO, 0.0)
	k.home()
	# 운전석 지붕 연결부 + 좌·우 필러 + 측면 운전석 창
	_enamel(k, cream, 0.34, 0.10)
	k.box(Vector3(1.88, 0.18, 0.62), Vector3(0, 2.24, -1.38), 0.014)
	for sx: float in [-0.90, 0.90]:
		_strut(k, Vector3(sx, 1.34, -1.78), Vector3(sx, 2.18, -1.50), 0.07, 0.07)
		k.glass()
		k.box(Vector3(0.05, 0.58, 0.52), Vector3(sx * 1.01, 1.66, -1.44), 0.0)
		# 사이드 미러
		k.paint(dark_trim, 0.42, 0.3, 0.12)
		k.box(Vector3(0.10, 0.18, 0.08), Vector3(sx * 1.15, 1.56, -1.70), 0.0)
	# 앞 그릴 + 야간 전조등 + 뒤 후미등 + 빈 번호판
	k.paint(dark_trim, 0.50, 0.35, 0.22)
	k.box(Vector3(1.06, 0.28, 0.05), Vector3(0, 0.86, -2.38), 0.0)
	for sx: float in [-0.74, 0.74]:
		k.glow(Color("#fff2c8"), 0.88, true)
		k.box(Vector3(0.24, 0.16, 0.05), Vector3(sx, 0.88, -2.38), 0.0)
		k.glow(Color("#c81614"), 0.36, true)
		k.box(Vector3(0.14, 0.34, 0.05), Vector3(sx * 1.14, 0.92, 2.38), 0.0)
	# 뒤쪽 양문형 출입문 이음선 + 손잡이
	k.paint(dark_trim, 0.48, 0.2, 0.18)
	k.box(Vector3(0.02, 1.80, 0.025), Vector3(0, 1.46, 2.37), 0.0)
	k.bright_steel()
	k.box(Vector3(0.04, 0.14, 0.04), Vector3(0.08, 1.32, 2.39), 0.0)

	# 4. 왼쪽(-X) 열린 서빙 차양 해치 + 따뜻한 야간 주방 창 + 접이식 서빙 카운터
	k.paint(dark_trim, 0.40, 0.55, 0.15)
	k.box(Vector3(0.06, 0.96, 2.32), Vector3(-1.005, 1.66, 0.46), 0.0)
	k.lit_glass()
	k.box(Vector3(0.04, 0.84, 2.18), Vector3(-1.025, 1.66, 0.46), 0.0)
	# 위로 열린 서빙 차양 해치 + 유압 지지대 2개 + 차양 아래 메뉴 조명
	k.livery(1, 0.30, 0.14, 0.10)
	k.at(Vector3(-1.38, 2.26, 0.46), Vector3(0, 0, -0.38))
	k.box(Vector3(0.88, 0.055, 2.30), Vector3.ZERO, 0.0)
	k.home()
	k.steel()
	for sz: float in [-0.62, 1.54]:
		_strut(k, Vector3(-1.01, 1.72, sz), Vector3(-1.54, 2.30, sz), 0.022, 0.022)
	k.glow(Color("#ffe2a4"), 0.82, true)
	k.box(Vector3(0.08, 0.03, 1.90), Vector3(-1.18, 2.14, 0.46), 0.0)
	# 접이식 스테인리스 카운터 선반 + 소스병 2개
	k.paint(counter_st, 0.28, 0.86, 0.10)
	k.box(Vector3(0.32, 0.045, 2.26), Vector3(-1.16, 1.18, 0.46), 0.0)
	_enamel(k, Color("#b8241e"), 0.34, 0.06)
	k.cyl(0.032, 0.14, Vector3(-1.16, 1.27, -0.18), "y", 6)
	_enamel(k, Color("#d8a422"), 0.34, 0.06)
	k.cyl(0.032, 0.14, Vector3(-1.16, 1.27, -0.06), "y", 6)

	# 5. 지붕 위 주방 배기 후드 + 원형 도형 루프 간판(글자 없음) + 에어컨 박스
	k.steel()
	k.box(Vector3(0.82, 0.24, 0.96), Vector3(0.18, 2.62, 0.42), 0.0)
	k.box(Vector3(0.68, 0.18, 0.62), Vector3(-0.10, 2.59, 1.62), 0.0)
	# 지붕 앞쪽 도형 간판(원형 메달 + 줄무늬, 글자 없음)
	k.livery(1, 0.30, 0.14, 0.10)
	k.cyl(0.30, 0.075, Vector3(-0.88, 2.66, -0.45), "x", 10)
	k.glow(Color("#fff2d2"), 0.62, true)
	k.cyl(0.22, 0.088, Vector3(-0.88, 2.66, -0.45), "x", 10)


# =========================================================================
# 23. cafe_table_a : 2000년대 노천 카페 테이블(파라솔과 의자 둘, 2.28 x 2.50 x 2.28m)
# =========================================================================
static func _cafe_table_a(k: MeshKit) -> void:
	var iron_dark := Color("#23272a")
	var marble := Color("#ebe6dc")
	var fabric_main := Color("#b6492e")
	var fabric_cream := Color("#ece4d2")
	var wood_seat := Color("#885d38")

	if k.lod >= 2:
		k.iron()
		k.box(Vector3(0.08, 2.30, 0.08), Vector3(0, 1.15, 0), 0.0)
		_enamel(k, marble, 0.34, 0.06)
		k.box(Vector3(0.84, 0.06, 0.84), Vector3(0, 0.74, 0), 0.0)
		_enamel(k, fabric_main, 0.48, 0.12)
		k.cone(1.14, 0.08, 0.36, Vector3(0, 2.28, 0), "y", 6)
		k.wood(wood_seat)
		for sx: float in [-0.74, 0.74]:
			k.box(Vector3(0.42, 0.44, 0.42), Vector3(sx, 0.22, 0), 0.0)
			k.box(Vector3(0.06, 0.42, 0.42), Vector3(sx + signf(sx) * 0.19, 0.64, 0), 0.0)
		return

	if k.lod == 1:
		k.paint(iron_dark, 0.44, 0.62, 0.20)
		k.cyl(0.28, 0.06, Vector3(0, 0.03, 0), "y", 6)
		k.box(Vector3(0.06, 0.70, 0.06), Vector3(0, 0.38, 0), 0.0)
		_enamel(k, marble, 0.32, 0.06)
		k.cyl(0.46, 0.045, Vector3(0, 0.74, 0), "y", 8)
		k.wood(wood_seat)
		k.box(Vector3(0.05, 1.68, 0.05), Vector3(0, 1.58, 0), 0.0)
		_enamel(k, fabric_main, 0.48, 0.12)
		k.cone(1.14, 0.06, 0.36, Vector3(0, 2.28, 0), "y", 8)
		for sx: float in [-1.0, 1.0]:
			var cx: float = sx * 0.76
			k.paint(iron_dark, 0.44, 0.62, 0.18)
			for dz: float in [-0.17, 0.17]:
				k.box(Vector3(0.36, 0.44, 0.035), Vector3(cx, 0.22, dz), 0.0)
			k.wood(wood_seat)
			k.box(Vector3(0.42, 0.04, 0.42), Vector3(cx, 0.45, 0), 0.0)
			k.box(Vector3(0.04, 0.40, 0.38), Vector3(cx + sx * 0.19, 0.66, 0), 0.0)
		return

	# === LOD 0 ===
	# 1. 주철 비스트로 테이블(무거운 원형 받침 + 플루트 기둥 + 대리석 상판 + 황동 테두리 + 커피잔 2개)
	k.paint(iron_dark, 0.42, 0.66, 0.22)
	k.lathe([[0.0, 0.29], [0.045, 0.28], [0.08, 0.14], [0.14, 0.065], [0.71, 0.045]], Vector3.ZERO, "y", 12, 0.75)
	k.brass()
	k.cyl(0.475, 0.042, Vector3(0, 0.74, 0), "y", 16)
	_enamel(k, marble, 0.26, 0.05)
	k.cyl(0.458, 0.048, Vector3(0, 0.745, 0), "y", 16)
	# 테이블 위 에스프레소 잔 2세트 + 접시
	for sx: float in [-0.24, 0.24]:
		_enamel(k, Color("#f2efe8"), 0.24, 0.02)
		k.cyl(0.068, 0.014, Vector3(sx, 0.776, sx * 0.25), "y", 8)
		k.cyl(0.042, 0.065, Vector3(sx, 0.812, sx * 0.25), "y", 8)
		_enamel(k, Color("#3a2214"), 0.22, 0.0)
		k.cyl(0.036, 0.010, Vector3(sx, 0.842, sx * 0.25), "y", 7)

	# 2. 중앙 나무 파라솔 기둥 + 8각 팔분할 투톤 파라솔 + 안쪽 우산살 + 황동 꼭지
	k.wood(Color("#7c5330"))
	k.cyl(0.028, 1.66, Vector3(0, 1.60, 0), "y", 8)
	k.brass()
	k.cyl(0.038, 0.08, Vector3(0, 1.98, 0), "y", 8)
	# 8각 투톤(테라코타·크림 교차) 파라솔 천면 + 처마 드롭 자락
	var p_r: float = 1.14
	var y_rim: float = 2.08
	var y_apex: float = 2.46
	var apex := Vector3(0, y_apex, 0)
	for i: int in range(8):
		var a0: float = TAU * float(i) / 8.0
		var a1: float = TAU * float(i + 1) / 8.0
		var p0 := Vector3(cos(a0) * p_r, y_rim, sin(a0) * p_r)
		var p1 := Vector3(cos(a1) * p_r, y_rim, sin(a1) * p_r)
		var p0d := Vector3(cos(a0) * p_r, y_rim - 0.11, sin(a0) * p_r)
		var p1d := Vector3(cos(a1) * p_r, y_rim - 0.11, sin(a1) * p_r)
		_cloth(k, fabric_main if i % 2 == 0 else fabric_cream, 0.10)
		# 위·아래 양면 천(밑에서 올려다봐도 뚫리지 않게)
		k.tri(apex, p1, p0)
		k.tri(apex + Vector3(0, -0.015, 0), p0 + Vector3(0, -0.015, 0), p1 + Vector3(0, -0.015, 0))
		var am: float = (a0 + a1) * 0.5
		var out_v := Vector3(cos(am), 0, sin(am))
		_quad_out(k, p0, p1, p1d, p0d, out_v)
		_quad_out(k, p0, p1, p1d, p0d, -out_v)
		# 안쪽 나무 우산살
		k.wood(Color("#6b4526"))
		_strut(k, Vector3(0, 1.98, 0), p0 * 0.72 + Vector3(0, y_rim * 0.28 + 0.04, 0), 0.016, 0.016)
	k.brass()
	k.ball(0.042, Vector3(0, y_apex + 0.03, 0), 7)

	# 3. 마주 보는 노천 카페 의자 둘(자연스럽게 살짝 비튼 배치, 다리 4개 지면 접지)
	for side_i: int in range(2):
		var s: float = -1.0 if side_i == 0 else 1.0
		var yaw: float = 0.18 if side_i == 0 else -0.22
		k.at(Vector3(s * 0.76, 0, s * 0.06), Vector3(0, yaw, 0))
		k.paint(iron_dark, 0.42, 0.66, 0.18)
		# 4개 경사 철제 다리 + 하부 보강 링
		for dx: float in [-0.18, 0.18]:
			for dz: float in [-0.18, 0.18]:
				_strut(k, Vector3(dx * 1.15, 0.0, dz * 1.15), Vector3(dx * 0.92, 0.44, dz * 0.92), 0.024, 0.024)
		k.box(Vector3(0.36, 0.022, 0.022), Vector3(0, 0.18, -0.18), 0.0)
		k.box(Vector3(0.36, 0.022, 0.022), Vector3(0, 0.18, 0.18), 0.0)
		# 둥근 나무 좌판 + 등받이 기둥 2개 + 곡면 나무 등받이 살 2개
		k.wood(wood_seat)
		k.cyl(0.225, 0.034, Vector3(0, 0.455, 0), "y", 10)
		k.paint(iron_dark, 0.42, 0.66, 0.18)
		for dz: float in [-0.16, 0.16]:
			_strut(k, Vector3(s * 0.17, 0.45, dz), Vector3(s * 0.24, 0.86, dz), 0.024, 0.024)
		k.wood(wood_seat)
		for by: float in [0.66, 0.81]:
			var bx: float = s * lerpf(0.20, 0.235, (by - 0.66) / 0.15)
			k.box(Vector3(0.030, 0.085, 0.38), Vector3(bx, by, 0), 0.0)
		k.home()


# =========================================================================
# 24. sculpture_a : 2000년대 현대 광장 추상 조각상 (2.36 x 3.84 x 2.36m)
# =========================================================================
static func _sculpture_a(k: MeshKit) -> void:
	var basalt := Color("#46494c")
	var granite := Color("#666a6e")

	if k.lod >= 2:
		_stone(k, basalt, 0.28)
		k.box(Vector3(2.36, 0.42, 2.36), Vector3(0, 0.21, 0), 0.0)
		k.bright_steel()
		k.cyl(0.86, 0.28, Vector3(0, 2.15, 0), "z", 8)
		k.brass()
		k.ball(0.36, Vector3(0, 2.15, 0), 6)
		return

	if k.lod == 1:
		_stone(k, basalt, 0.28)
		k.box(Vector3(2.36, 0.14, 2.36), Vector3(0, 0.07, 0), 0.0)
		_stone(k, granite, 0.24)
		k.box(Vector3(1.66, 0.32, 1.66), Vector3(0, 0.30, 0), 0.0)
		# 간결한 8각 외곽 링 + 중앙 청동 구
		k.bright_steel()
		var n1: int = 8
		for i: int in range(n1):
			var a0: float = TAU * float(i) / float(n1)
			var a1: float = TAU * float(i + 1) / float(n1)
			var p0 := Vector3(cos(a0) * 0.92, 2.08 + sin(a0) * 1.48, sin(a0 * 2.0) * 0.22)
			var p1 := Vector3(cos(a1) * 0.92, 2.08 + sin(a1) * 1.48, sin(a1 * 2.0) * 0.22)
			_strut(k, p0, p1, 0.16, 0.16)
		k.copper()
		k.ball(0.34, Vector3(0, 2.08, 0), 7)
		return

	# === LOD 0 ===
	# 1. 2단 화강암·현무암 광장 기단 + 네 모서리 야간 업라이트 + 청동 명판(글자 없음)
	_stone(k, basalt, 0.28)
	k.box(Vector3(2.36, 0.14, 2.36), Vector3(0, 0.07, 0), 0.020)
	_stone(k, granite, 0.22)
	k.box(Vector3(1.68, 0.32, 1.68), Vector3(0, 0.30, 0), 0.022)
	k.brass()
	k.box(Vector3(0.46, 0.16, 0.03), Vector3(0, 0.30, -0.85), 0.0)
	for sx: float in [-0.94, 0.94]:
		for sz: float in [-0.94, 0.94]:
			k.iron()
			k.cyl(0.08, 0.05, Vector3(sx, 0.165, sz), "y", 7)
			k.glow(Color("#ffdf9a"), 0.80, true)
			k.cyl(0.06, 0.02, Vector3(sx, 0.195, sz), "y", 7)

	# 2. 기단에서 부드럽게 솟아오르는 강철 받침 칼라
	k.steel()
	k.cyl(0.38, 0.18, Vector3(0, 0.54, 0), "y", 10)

	# 3. 뒤틀린 외곽 브러시드 스틸 리본 고리(14분할 세그먼트 — 3차원 유선형 곡선, 뒤집힌 면 0)
	var n_seg: int = 14
	k.bright_steel()
	for i: int in range(n_seg):
		var a0: float = TAU * float(i) / float(n_seg) - PI * 0.5
		var a1: float = TAU * float(i + 1) / float(n_seg) - PI * 0.5
		var p0 := Vector3(cos(a0) * 0.95, 2.12 + sin(a0) * 1.54, sin(a0 * 2.0) * 0.30)
		var p1 := Vector3(cos(a1) * 0.95, 2.12 + sin(a1) * 1.54, sin(a1 * 2.0) * 0.30)
		var w0: float = 0.13 + 0.05 * absf(cos(a0))
		var w1: float = 0.13 + 0.05 * absf(cos(a1))
		_limb(k, p0, p1, w0, w1, 6)

	# 4. 교차하는 산화 청동 내측 아치 고리(90도 회전 + 기울임) + 중심 황금빛 구체
	k.copper()
	var n_in: int = 12
	for i: int in range(n_in):
		var a0: float = TAU * float(i) / float(n_in) - PI * 0.5
		var a1: float = TAU * float(i + 1) / float(n_in) - PI * 0.5
		var q0 := Vector3(sin(a0 * 2.0) * 0.22, 1.98 + sin(a0) * 1.08, cos(a0) * 0.72)
		var q1 := Vector3(sin(a1 * 2.0) * 0.22, 1.98 + sin(a1) * 1.08, cos(a1) * 0.72)
		_limb(k, q0, q1, 0.088, 0.088, 6)
	# 두 고리 중심에 매달린 황동 구체 + 얇은 연결 축
	k.brass()
	k.ball(0.32, Vector3(0, 2.04, 0), 10)
	k.steel()
	_strut(k, Vector3(0, 0.62, 0), Vector3(0, 1.78, 0), 0.055, 0.055)


# =========================================================================
# 25. billboard_a : 2000년대 건물 위 대형 광고판(도형 그림, 9.60 x 5.84 x 2.30m)
# =========================================================================
static func _billboard_a(k: MeshKit) -> void:
	var frame_dark := Color("#232830")
	var steel_col := Color("#788088")
	var board_bg := Color("#163254")

	if k.lod >= 2:
		k.paint(steel_col, 0.42, 0.72, 0.24)
		for sx: float in [-3.40, 3.40]:
			k.box(Vector3(0.28, 1.80, 0.28), Vector3(sx, 0.90, 0), 0.0)
			_strut(k, Vector3(sx, 0.0, 1.55), Vector3(sx, 4.40, 0.14), 0.20, 0.20)
		k.paint(frame_dark, 0.42, 0.55, 0.20)
		k.box(Vector3(9.60, 4.00, 0.36), Vector3(0, 3.70, 0), 0.0)
		k.glow(Color("#e8c852"), 0.46, true)
		k.box(Vector3(9.10, 3.56, 0.08), Vector3(0, 3.70, -0.20), 0.0)
		return

	if k.lod == 1:
		k.paint(steel_col, 0.42, 0.74, 0.24)
		for sx: float in [-3.40, 3.40]:
			k.box(Vector3(0.54, 0.10, 0.54), Vector3(sx, 0.05, 0), 0.0)
			k.box(Vector3(0.24, 5.20, 0.24), Vector3(sx, 2.65, 0.10), 0.0)
			_strut(k, Vector3(sx, 0.05, 1.75), Vector3(sx, 4.70, 0.18), 0.16, 0.16)
		k.box(Vector3(9.30, 0.08, 0.62), Vector3(0, 1.44, -0.48), 0.0)
		k.paint(frame_dark, 0.40, 0.58, 0.20)
		k.box(Vector3(9.60, 4.04, 0.32), Vector3(0, 3.72, 0), 0.0)
		k.glow(board_bg, 0.24, true)
		k.box(Vector3(9.14, 3.60, 0.06), Vector3(0, 3.72, -0.17), 0.0)
		k.glow(Color("#e8a828"), 0.48, true)
		k.cyl(1.10, 0.04, Vector3(-2.30, 4.10, -0.21), "z", 6)
		k.glow(Color("#d84c38"), 0.42, true)
		k.box(Vector3(4.60, 1.15, 0.04), Vector3(1.50, 3.30, -0.21), 0.0)
		k.glow(Color("#fff2d4"), 0.85, true)
		for lx: float in [-2.60, 2.60]:
			k.box(Vector3(0.42, 0.10, 0.24), Vector3(lx, 5.82, -0.82), 0.0)
		return

	# === LOD 0 (<= 1,500 tris) ===
	# 1. 옥상 설치용 강철 받침판·H형 지주 3기 + 뒤쪽 삼각 버팀대 트러스(지면 y=0 접지)
	k.paint(steel_col, 0.40, 0.78, 0.26)
	for sx: float in [-3.60, 0.0, 3.60]:
		# 앞·뒤 강철 앵커 받침판
		k.box(Vector3(0.58, 0.09, 0.58), Vector3(sx, 0.045, 0.12), 0.0)
		k.box(Vector3(0.48, 0.09, 0.48), Vector3(sx, 0.045, 1.82), 0.0)
		# 수직 H기둥 + 후면 경사 버팀대 + 중간 수평 연결대
		k.box(Vector3(0.22, 5.40, 0.22), Vector3(sx, 2.75, 0.18), 0.0)
		_strut(k, Vector3(sx, 0.08, 1.82), Vector3(sx, 5.05, 0.24), 0.15, 0.15)
		_strut(k, Vector3(sx, 0.08, 1.82), Vector3(sx, 2.25, 0.24), 0.11, 0.11)
		_strut(k, Vector3(sx, 2.40, 0.24), Vector3(sx, 2.40, 1.08), 0.10, 0.10)
	# 뒤쪽 가로 보강 빔 3줄(4면 마감)
	for by: float in [2.15, 3.70, 5.15]:
		k.box(Vector3(9.10, 0.14, 0.14), Vector3(0, by, 0.22), 0.0)

	# 2. 앞쪽 점검 보행로 캣워크 + 안전 난간(y=1.44)
	k.paint(steel_col, 0.42, 0.74, 0.26)
	k.box(Vector3(9.40, 0.075, 0.66), Vector3(0, 1.44, -0.46), 0.0)
	for sx: float in [-4.55, -2.28, 0.0, 2.28, 4.55]:
		k.box(Vector3(0.055, 0.92, 0.055), Vector3(sx, 1.92, -0.76), 0.0)
		_strut(k, Vector3(sx, 1.04, 0.14), Vector3(sx, 1.42, -0.74), 0.07, 0.07)
	k.box(Vector3(9.20, 0.045, 0.045), Vector3(0, 2.38, -0.76), 0.0)
	k.box(Vector3(9.20, 0.036, 0.036), Vector3(0, 1.92, -0.76), 0.0)

	# 3. 대형 광고판 외곽 프레임(9.60 x 4.04m) + 뒤쪽 마감 강판
	k.paint(frame_dark, 0.38, 0.60, 0.18)
	k.box(Vector3(9.60, 4.04, 0.30), Vector3(0, 3.72, 0.0), 0.020)
	# 외곽 돌출 테두리 몰딩 4변
	for sy: float in [1.74, 5.70]:
		k.box(Vector3(9.66, 0.14, 0.38), Vector3(0, sy, -0.04), 0.0)
	for sx: float in [-4.75, 4.75]:
		k.box(Vector3(0.14, 4.04, 0.38), Vector3(sx, 3.72, -0.04), 0.0)

	# 4. 순수 도형 그래픽 광고 그림(글자 0! 밤에도 은은히 빛나는 조명 광고판)
	k.glow(board_bg, 0.22, true)
	k.box(Vector3(9.18, 3.66, 0.04), Vector3(0, 3.72, -0.17), 0.0)
	# 아래쪽 청록 바다/지면 띠 + 대각선 코랄 리본 + 큰 황금 태양 원 + 기하학 도시 실루엣 블록
	k.glow(Color("#227c88"), 0.28, true)
	k.box(Vector3(9.10, 1.05, 0.03), Vector3(0, 2.44, -0.195), 0.0)
	k.glow(Color("#e8a828"), 0.50, true)
	k.cyl(0.92, 0.04, Vector3(-2.65, 4.22, -0.205), "z", 14)
	k.glow(Color("#d84c38"), 0.44, true)
	k.at(Vector3(0.95, 3.65, -0.21), Vector3(0, 0, 0.20))
	k.box(Vector3(5.60, 0.56, 0.03), Vector3.ZERO, 0.0)
	k.home()
	k.glow(Color("#f4ecd8"), 0.46, true)
	k.at(Vector3(1.15, 4.22, -0.215), Vector3(0, 0, 0.20))
	k.box(Vector3(4.20, 0.26, 0.03), Vector3.ZERO, 0.0)
	k.home()
	# 오른쪽 하단 추상 빌딩 스카이라인 막대 4개(순수 도형 그래픽)
	var bars: Array = [[1.55, 0.95, 0.48], [2.20, 1.55, 0.52], [2.88, 1.20, 0.48], [3.55, 1.75, 0.56]]
	for br: Array in bars:
		k.glow(Color("#1b2a42"), 0.14, true)
		k.box(Vector3(float(br[2]), float(br[1]), 0.035), Vector3(float(br[0]), 2.00 + float(br[1]) * 0.5, -0.218), 0.0)

	# 5. 상단 투광 조명 암 4기(밤에 밝게 점등)
	for lx: float in [-3.45, -1.15, 1.15, 3.45]:
		k.paint(frame_dark, 0.40, 0.62, 0.18)
		k.box(Vector3(0.08, 0.08, 0.92), Vector3(lx, 5.76, -0.46), 0.0)
		k.at(Vector3(lx, 5.72, -0.88), Vector3(0.45, 0, 0))
		k.box(Vector3(0.42, 0.12, 0.24), Vector3.ZERO, 0.0)
		k.glow(Color("#fff2d4"), 0.92, true)
		k.box(Vector3(0.36, 0.03, 0.18), Vector3(0, -0.065, 0), 0.0)
		k.home()


# =========================================================================
# 26. solar_lamp_a : 2000년대 태양광 LED 가로등 (1.28 x 5.74 x 1.38m)
# =========================================================================
static func _solar_lamp_a(k: MeshKit) -> void:
	var pole_col := Color("#7d868e")
	var dark_head := Color("#262c32")
	var pv_blue := Color("#162c4e")

	if k.lod >= 2:
		k.paint(pole_col, 0.38, 0.78, 0.18)
		k.cyl(0.09, 5.36, Vector3(0, 2.68, 0), "y", 6)
		k.box(Vector3(0.24, 0.12, 1.05), Vector3(0, 4.92, -0.52), 0.0)
		k.paint(pv_blue, 0.22, 0.30, 0.06)
		k.at(Vector3(0, 5.56, 0.06), Vector3(-0.46, 0, 0))
		k.box(Vector3(1.06, 0.06, 0.74), Vector3.ZERO, 0.0)
		k.home()
		return

	if k.lod == 1:
		_stone(k, Color("#5e625e"), 0.32)
		k.cyl(0.24, 0.14, Vector3(0, 0.07, 0), "y", 6)
		k.paint(pole_col, 0.36, 0.80, 0.18)
		k.lathe([[0.14, 0.115], [5.38, 0.062]], Vector3.ZERO, "y", 8, 0.7)
		k.paint(dark_head, 0.40, 0.55, 0.16)
		k.box(Vector3(0.28, 0.44, 0.22), Vector3(0, 3.62, 0.16), 0.0)
		_strut(k, Vector3(0, 4.66, 0), Vector3(0, 4.94, -0.82), 0.06, 0.06)
		k.box(Vector3(0.28, 0.09, 0.58), Vector3(0, 4.94, -1.04), 0.0)
		k.glow(Color("#eef6ff"), 0.90, true)
		k.box(Vector3(0.22, 0.025, 0.46), Vector3(0, 4.885, -1.04), 0.0)
		k.paint(pv_blue, 0.22, 0.32, 0.05)
		k.at(Vector3(0, 5.56, 0.06), Vector3(-0.48, 0, 0))
		k.box(Vector3(1.08, 0.055, 0.74), Vector3.ZERO, 0.0)
		k.home()
		return

	# === LOD 0 ===
	# 1. 콘크리트 기초 + 볼트 플랜지 + 테이퍼 알루미늄 8각 기둥 + 배터리 제어함
	_stone(k, Color("#5e625e"), 0.32)
	k.cyl(0.24, 0.14, Vector3(0, 0.07, 0), "y", 10)
	k.iron()
	k.cyl(0.16, 0.04, Vector3(0, 0.16, 0), "y", 10)
	k.paint(pole_col, 0.34, 0.82, 0.18)
	k.lathe([[0.18, 0.125], [1.10, 0.105], [5.38, 0.064]], Vector3.ZERO, "y", 8, 0.65)
	# 기둥 상부 축전지 함(방수 커버 + 충전 LED)
	k.paint(dark_head, 0.40, 0.55, 0.16)
	k.box(Vector3(0.28, 0.46, 0.22), Vector3(0, 3.62, 0.16), 0.012)
	k.glow(Color("#32e07c"), 0.55, true)
	k.box(Vector3(0.05, 0.025, 0.02), Vector3(0.08, 3.74, 0.275), 0.0)

	# 2. 유선형 LED 등기구 암(-Z 돌출) + 납작한 모던 LED 헤드(야간 점등)
	k.paint(pole_col, 0.34, 0.82, 0.18)
	_strut(k, Vector3(0, 4.62, -0.02), Vector3(0, 4.94, -0.82), 0.058, 0.058)
	_strut(k, Vector3(0, 4.38, -0.02), Vector3(0, 4.78, -0.46), 0.036, 0.036)
	k.paint(dark_head, 0.38, 0.58, 0.14)
	k.box(Vector3(0.30, 0.085, 0.62), Vector3(0, 4.95, -1.06), 0.014)
	k.glow(Color("#eef6ff"), 0.92, true)
	k.box(Vector3(0.22, 0.025, 0.48), Vector3(0, 4.90, -1.06), 0.0)

	# 3. 꼭대기 30도 경사 태양광 발전 패널(은색 알루미늄 프레임 + 남청색 셀 + 격자선)
	k.iron()
	k.cyl(0.082, 0.14, Vector3(0, 5.42, 0), "y", 8)
	k.at(Vector3(0, 5.56, 0.04), Vector3(-0.48, 0, 0))
	k.bright_steel()
	k.box(Vector3(1.12, 0.052, 0.78), Vector3.ZERO, 0.008)
	k.paint(pv_blue, 0.20, 0.32, 0.04)
	k.box(Vector3(1.04, 0.024, 0.70), Vector3(0, 0.022, 0), 0.0)
	# 태양광 셀 은색 분할 격자
	k.bright_steel()
	for gx: float in [-0.26, 0.0, 0.26]:
		k.box(Vector3(0.016, 0.012, 0.70), Vector3(gx, 0.035, 0), 0.0)
	k.box(Vector3(1.04, 0.012, 0.016), Vector3(0, 0.035, 0), 0.0)
	k.home()


# =========================================================================
# 27. delivery_bot_a : 2000년대 6륜 자율주행 배달 로봇 (0.64 x 1.24 x 0.86m)
# =========================================================================
static func _delivery_bot_a(k: MeshKit) -> void:
	var white_body := Color("#eef0f2")
	var dark_chassis := Color("#22262c")
	var flag_orange := Color("#e05c18")

	if k.lod >= 2:
		k.rubber()
		for sx: float in [-0.26, 0.26]:
			k.box(Vector3(0.09, 0.18, 0.68), Vector3(sx, 0.09, 0), 0.0)
		_enamel(k, white_body, 0.28, 0.08)
		k.box(Vector3(0.50, 0.44, 0.74), Vector3(0, 0.36, 0), 0.0)
		_enamel(k, flag_orange, 0.38, 0.06)
		k.box(Vector3(0.04, 0.68, 0.14), Vector3(0.20, 0.88, 0.28), 0.0)
		return

	if k.lod == 1:
		for sx: float in [-0.26, 0.26]:
			for sz: float in [-0.25, 0.0, 0.25]:
				k.rubber()
				k.cyl(0.095, 0.065, Vector3(sx, 0.095, sz), "x", 6)
		k.paint(dark_chassis, 0.44, 0.45, 0.16)
		k.box(Vector3(0.46, 0.12, 0.68), Vector3(0, 0.18, 0), 0.0)
		_enamel(k, white_body, 0.26, 0.06)
		k.box(Vector3(0.50, 0.36, 0.74), Vector3(0, 0.40, 0), 0.0)
		k.livery(1, 0.28, 0.14, 0.06)
		k.box(Vector3(0.46, 0.06, 0.64), Vector3(0, 0.60, 0), 0.0)
		k.glow(Color("#4ee8ff"), 0.85, true)
		k.box(Vector3(0.32, 0.06, 0.04), Vector3(0, 0.42, -0.37), 0.0)
		k.iron()
		k.cyl(0.012, 0.64, Vector3(0.19, 0.90, 0.28), "y", 5)
		_enamel(k, flag_orange, 0.38, 0.06)
		k.box(Vector3(0.02, 0.15, 0.22), Vector3(0.19, 1.14, 0.39), 0.0)
		return

	# === LOD 0 ===
	# 1. 6개 로커-보기 독립 바퀴(좌3·우3, 지면 y=0 접지) + 하부 서스펜션 암
	k.paint(dark_chassis, 0.44, 0.50, 0.18)
	k.box(Vector3(0.42, 0.10, 0.64), Vector3(0, 0.16, 0), 0.0)
	for sx: float in [-0.265, 0.265]:
		k.box(Vector3(0.04, 0.055, 0.56), Vector3(sx * 0.84, 0.14, 0), 0.0)
		for sz: float in [-0.25, 0.0, 0.25]:
			k.rubber()
			k.cyl(0.095, 0.064, Vector3(sx, 0.095, sz), "x", 9)
			k.steel()
			k.cyl(0.050, 0.072, Vector3(sx, 0.095, sz), "x", 8)

	# 2. 모따기 화이트 보냉 화물 본체 + 상단 개폐식 뚜껑(livery 1 포인트) + 측면 범퍼 스트립
	_enamel(k, white_body, 0.26, 0.06)
	k.box(Vector3(0.50, 0.34, 0.74), Vector3(0, 0.38, 0), 0.032)
	k.livery(1, 0.28, 0.14, 0.06)
	k.box(Vector3(0.46, 0.065, 0.68), Vector3(0, 0.57, 0.01), 0.018)
	# 하부 검은 범퍼 테두리
	k.paint(dark_chassis, 0.46, 0.25, 0.16)
	k.box(Vector3(0.52, 0.06, 0.78), Vector3(0, 0.22, 0), 0.010)

	# 3. 앞면 카메라 바이저 + 발광 시안 센서 바 + 쌍둥이 전조등 + 뒤 빨간 후미등
	k.glass()
	k.box(Vector3(0.38, 0.14, 0.04), Vector3(0, 0.42, -0.365), 0.0)
	k.glow(Color("#4ee8ff"), 0.86, true)
	k.box(Vector3(0.28, 0.032, 0.02), Vector3(0, 0.42, -0.388), 0.0)
	k.glow(Color("#fff4d8"), 0.82, true)
	for sx: float in [-0.17, 0.17]:
		k.cyl(0.022, 0.024, Vector3(sx, 0.28, -0.385), "z", 6)
	k.glow(Color("#d41c18"), 0.42, true)
	k.box(Vector3(0.34, 0.040, 0.025), Vector3(0, 0.42, 0.378), 0.0)

	# 4. 뒤-오른쪽 높은 시인성 안전 깃대(높이 1.24m) + 주황 삼각 깃발 + 상단 경고등
	k.paint(dark_chassis, 0.42, 0.45, 0.12)
	k.cyl(0.024, 0.05, Vector3(0.19, 0.60, 0.28), "y", 6)
	k.bright_steel()
	k.cyl(0.009, 0.64, Vector3(0.19, 0.92, 0.28), "y", 6)
	_enamel(k, flag_orange, 0.36, 0.04)
	# 양면 삼각 안전 깃발
	var f0 := Vector3(0.19, 1.23, 0.285)
	var f1 := Vector3(0.19, 1.07, 0.285)
	var f2 := Vector3(0.19, 1.15, 0.54)
	k.tri(f0, f2, f1)
	k.tri(f0 + Vector3(0.012, 0, 0), f1 + Vector3(0.012, 0, 0), f2 + Vector3(0.012, 0, 0))
	k.glow(Color("#ff9824"), 0.72, true)
	k.ball(0.020, Vector3(0.19, 1.24, 0.28), 6)


# =========================================================================
# 28. scooter_a : 2000년대 공유 전동 킥보드 (0.48 x 1.14 x 1.16m)
# =========================================================================
static func _scooter_a(k: MeshKit) -> void:
	var dark_frame := Color("#23272d")
	var grip_col := Color("#16181c")

	if k.lod >= 2:
		k.rubber()
		k.cyl(0.11, 0.05, Vector3(0, 0.11, -0.44), "x", 6)
		k.cyl(0.11, 0.05, Vector3(0, 0.11, 0.44), "x", 6)
		k.livery(1, 0.34, 0.20, 0.08)
		k.box(Vector3(0.16, 0.05, 0.72), Vector3(0, 0.14, 0.0), 0.0)
		_strut(k, Vector3(0, 0.18, -0.42), Vector3(0, 1.10, -0.26), 0.05, 0.05)
		k.box(Vector3(0.46, 0.04, 0.04), Vector3(0, 1.10, -0.26), 0.0)
		return

	if k.lod == 1:
		for sz: float in [-0.45, 0.45]:
			k.rubber()
			k.cyl(0.115, 0.052, Vector3(0, 0.115, sz), "x", 7)
			k.steel()
			k.cyl(0.065, 0.060, Vector3(0, 0.115, sz), "x", 7)
		k.paint(dark_frame, 0.40, 0.55, 0.14)
		k.box(Vector3(0.17, 0.045, 0.68), Vector3(0, 0.135, 0.0), 0.0)
		k.livery(1, 0.32, 0.20, 0.08)
		_strut(k, Vector3(0, 0.16, -0.42), Vector3(0, 1.10, -0.26), 0.052, 0.052)
		k.paint(dark_frame, 0.40, 0.55, 0.14)
		k.cyl(0.020, 0.46, Vector3(0, 1.10, -0.26), "x", 6)
		k.glow(Color("#eef6ff"), 0.85, true)
		k.box(Vector3(0.05, 0.04, 0.04), Vector3(0, 1.07, -0.31), 0.0)
		return

	# === LOD 0 ===
	# 1. 앞·뒤 소형 바퀴(r=0.115m, 지면 접지) + 허브모터 + 흙받이 + 앞 포크
	for sz: float in [-0.45, 0.45]:
		k.rubber()
		k.cyl(0.115, 0.052, Vector3(0, 0.115, sz), "x", 10)
		k.steel()
		k.cyl(0.068, 0.060, Vector3(0, 0.115, sz), "x", 10)
		k.paint(dark_frame, 0.42, 0.55, 0.16)
		k.box(Vector3(0.072, 0.028, 0.14), Vector3(0, 0.245, sz + signf(sz) * 0.02), 0.0)
	# 앞 포크 양쪽 갈래 + 뒤 포크
	k.paint(dark_frame, 0.40, 0.58, 0.14)
	for sx: float in [-0.042, 0.042]:
		_strut(k, Vector3(sx, 0.115, -0.45), Vector3(sx * 0.65, 0.30, -0.40), 0.024, 0.028)
		_strut(k, Vector3(sx, 0.115, 0.45), Vector3(sx, 0.135, 0.30), 0.024, 0.024)

	# 2. 낮은 스탠딩 발판 + 고무 미끄럼방지 패드 + livery 1 테두리 + 왼쪽 킥스탠드(땅 접지)
	k.livery(1, 0.30, 0.18, 0.08)
	k.box(Vector3(0.17, 0.046, 0.66), Vector3(0, 0.132, 0.0), 0.008)
	k.rubber()
	k.box(Vector3(0.14, 0.014, 0.58), Vector3(0, 0.158, 0.0), 0.0)
	# 발판과 앞 포크 연결 목대
	k.paint(dark_frame, 0.40, 0.58, 0.14)
	_strut(k, Vector3(0, 0.14, -0.30), Vector3(0, 0.30, -0.40), 0.056, 0.052)
	# 왼쪽 보조 킥스탠드(땅 y=0 접지)
	k.iron()
	_strut(k, Vector3(-0.075, 0.12, 0.10), Vector3(-0.145, 0.008, 0.16), 0.016, 0.016)
	# 뒤 흙받이 빨간 미등
	k.glow(Color("#d81c18"), 0.46, true)
	k.box(Vector3(0.042, 0.030, 0.022), Vector3(0, 0.245, 0.535), 0.0)

	# 3. 경사 조향 기둥 + 외장 원통 배터리팩(livery 1) + T자 핸들바 + 그립 + 전조등
	k.paint(dark_frame, 0.38, 0.60, 0.12)
	_limb(k, Vector3(0, 0.28, -0.40), Vector3(0, 1.09, -0.26), 0.024, 0.022, 8)
	k.livery(1, 0.30, 0.18, 0.08)
	_limb(k, Vector3(0, 0.44, -0.372), Vector3(0, 0.88, -0.296), 0.036, 0.036, 8)
	# T자 핸들바 + 양쪽 고무 그립 + 중앙 소형 계기판 + 브레이크 레버
	k.paint(dark_frame, 0.38, 0.60, 0.12)
	k.cyl(0.017, 0.46, Vector3(0, 1.095, -0.26), "x", 8)
	k.box(Vector3(0.08, 0.045, 0.06), Vector3(0, 1.11, -0.265), 0.0)
	k.glow(Color("#4ee8ff"), 0.55, true)
	k.box(Vector3(0.048, 0.014, 0.032), Vector3(0, 1.135, -0.265), 0.0)
	k.paint(grip_col, 0.84, 0.0, 0.12)
	for sx: float in [-0.185, 0.185]:
		k.cyl(0.022, 0.115, Vector3(sx, 1.095, -0.26), "x", 8)
	k.steel()
	k.box(Vector3(0.075, 0.014, 0.030), Vector3(-0.14, 1.085, -0.295), 0.0)
	# 앞쪽 밝은 LED 전조등
	k.paint(dark_frame, 0.40, 0.55, 0.12)
	k.cyl(0.028, 0.055, Vector3(0, 1.055, -0.305), "z", 8)
	k.glow(Color("#eef6ff"), 0.88, true)
	k.cyl(0.023, 0.018, Vector3(0, 1.055, -0.335), "z", 8)


# ===== 인물 공통 도우미(자연스러운 타원 상체·머리·모자) =====

# 타원 단면을 쌓아 올린 인체 상체 로프트. stations: [[y, z_offset, rx, rz], ...]
static func _torso_loft(k: MeshKit, stations: Array, center_x: float = 0.0, n: int = 8) -> void:
	var rings: Array = []
	for st: Array in stations:
		var ring: Array = []
		var y: float = st[0]
		var zc: float = st[1]
		var rx: float = st[2]
		var rz: float = st[3]
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			ring.append(Vector3(center_x + cos(a) * rx, y, zc + sin(a) * rz))
		rings.append(ring)
	k.loft(rings, true, true, true, 1.0)


# 목·계란형 머리·기본 헤어캡
static func _head_and_hair(k: MeshKit, pos: Vector3, r: float, skin: Color, hair: Color, with_hair: bool = true) -> void:
	_cloth(k, skin, 0.04)
	k.cyl(r * 0.42, r * 0.85, pos + Vector3(0, -r * 1.15, 0.01), "y", 6)
	k.ball(r, pos, 8, Vector3(0.90, 1.12, 0.98))
	if with_hair:
		_cloth(k, hair, 0.08)
		k.ball(r * 1.05, pos + Vector3(0, r * 0.30, 0.018), 8, Vector3(0.96, 0.92, 1.04))


# =========================================================================
# 29. person_sit_a : 벤치에 앉은 사람(벤치 포함, 신문 읽는 자세, 1.46 x 1.38 x 0.72m)
# =========================================================================
static func _person_sit_a(k: MeshKit) -> void:
	var skin := Color("#e0ae86")
	var hair := Color("#36261d")
	var pants := Color("#2c384a")
	var shoe := Color("#262220")
	var iron_dark := Color("#233229")
	var wood_col := Color("#7d522e")
	var px: float = -0.22

	if k.lod >= 2:
		k.wood(wood_col)
		k.box(Vector3(1.44, 0.44, 0.46), Vector3(0, 0.22, 0.02), 0.0)
		k.box(Vector3(1.44, 0.38, 0.08), Vector3(0, 0.68, 0.24), 0.0)
		_cloth(k, pants)
		k.box(Vector3(0.32, 0.44, 0.38), Vector3(px, 0.26, -0.24), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.38, 0.56, 0.24), Vector3(px, 0.80, 0.04), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.24, 0.20), Vector3(px, 1.24, 0.02), 0.0)
		return

	if k.lod == 1:
		k.paint(iron_dark, 0.48, 0.55, 0.26)
		for sx: float in [-0.62, 0.62]:
			k.box(Vector3(0.06, 0.44, 0.46), Vector3(sx, 0.22, 0.02), 0.0)
		k.wood(wood_col)
		k.box(Vector3(1.46, 0.05, 0.44), Vector3(0, 0.45, 0.0), 0.0)
		k.box(Vector3(1.46, 0.34, 0.05), Vector3(0, 0.68, 0.23), 0.0)
		# 앉은 사람 간략
		_cloth(k, pants)
		for s: float in [-0.10, 0.10]:
			_strut(k, Vector3(px + s, 0.50, 0.02), Vector3(px + s, 0.48, -0.34), 0.11, 0.11)
			_strut(k, Vector3(px + s, 0.48, -0.34), Vector3(px + s, 0.06, -0.36), 0.095, 0.095)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.38, 0.56, 0.22), Vector3(px, 0.82, 0.04), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.23, 0.20), Vector3(px, 1.25, 0.02), 0.0)
		_cloth(k, Color("#efeae0"))
		k.box(Vector3(0.34, 0.24, 0.04), Vector3(px, 0.88, -0.34), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 단독 배치 시 공중에 떠 보이지 않도록 bench_a 높이(0.45m)와 같은 콤팩트 벤치 포함
	k.paint(iron_dark, 0.46, 0.60, 0.26)
	for sx: float in [-0.62, 0.62]:
		_strut(k, Vector3(sx, 0.0, -0.22), Vector3(sx, 0.44, -0.18), 0.042, 0.045)
		_strut(k, Vector3(sx, 0.0, 0.22), Vector3(sx, 0.44, 0.16), 0.042, 0.045)
		_strut(k, Vector3(sx, 0.42, 0.16), Vector3(sx, 0.84, 0.27), 0.038, 0.042)
		k.box(Vector3(0.045, 0.036, 0.42), Vector3(sx, 0.61, 0.0), 0.0)
	k.wood(wood_col)
	for sz: float in [-0.16, -0.02, 0.12]:
		k.box(Vector3(1.46, 0.036, 0.115), Vector3(0, 0.45, sz), 0.0)
	for bi: int in range(2):
		k.at(Vector3(0, 0.59 + float(bi) * 0.16, 0.20 + float(bi) * 0.045), Vector3(-0.26, 0, 0))
		k.box(Vector3(1.46, 0.12, 0.032), Vector3.ZERO, 0.0)
		k.home()
	# 옆자리에 놓인 가죽 가방
	_cloth(k, Color("#5e3620"), 0.08)
	k.box(Vector3(0.28, 0.22, 0.16), Vector3(0.36, 0.57, 0.02), 0.0)
	k.brass()
	k.box(Vector3(0.05, 0.03, 0.02), Vector3(0.36, 0.59, -0.065), 0.0)

	# 2. 앉은 자세 다리(골반 → 앞 무릎 90도 굽힘 → 지면 발목) + 신발 2개(y=0 접지)
	_cloth(k, pants, 0.06)
	k.box(Vector3(0.34, 0.13, 0.22), Vector3(px, 0.52, 0.02), 0.0)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var hip := Vector3(px + s * 0.105, 0.52, 0.02)
		var knee := Vector3(px + s * 0.115, 0.49, -0.34)
		var ankle := Vector3(px + s * 0.105, 0.065, -0.36 - (0.04 if idx == 0 else -0.02))
		_cloth(k, pants, 0.06)
		_bend_limb(k, hip, knee, ankle, 0.072, 0.058, 0.044, 6)
		_cloth(k, shoe, 0.10)
		k.box(Vector3(0.095, 0.062, 0.21), Vector3(ankle.x, 0.032, ankle.z - 0.045), 0.0)

	# 3. 등받이에 편히 기댄 상체(livery 1) + 펼쳐 든 신문을 잡은 양팔·손
	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.54, 0.05, 0.165, 0.120],
		[0.72, 0.08, 0.160, 0.116],
		[0.92, 0.09, 0.192, 0.125],
		[1.04, 0.07, 0.205, 0.112],
		[1.11, 0.05, 0.072, 0.068],
	], px, 8)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var sh := Vector3(px + s * 0.195, 1.01, 0.06)
		var elb := Vector3(px + s * 0.225, 0.78, -0.06)
		var hand := Vector3(px + s * 0.155, 0.85, -0.30)
		k.livery(1, 0.50, 0.0, 0.05)
		k.ball(0.052, sh, 6)
		_bend_limb(k, sh, elb, hand, 0.046, 0.039, 0.032, 6)
		_cloth(k, skin, 0.04)
		k.ball(0.034, hand, 5)

	# 4. 펼친 신문(글자 대신 연한 회색 줄무늬 블록) + 고개 살짝 숙인 머리
	_cloth(k, Color("#f0ebe0"), 0.04)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(px + s * 0.095, 0.90, -0.34), Vector3(0.30, s * 0.28, 0))
		k.box(Vector3(0.19, 0.26, 0.012), Vector3.ZERO, 0.0)
		k.home()
	_head_and_hair(k, Vector3(px, 1.24, 0.02), 0.106, skin, hair, true)


# =========================================================================
# 30. person_dog_a : 개와 산책하는 사람(사람·목줄·중형견, 0.92 x 1.76 x 1.48m)
# =========================================================================
static func _person_dog_a(k: MeshKit) -> void:
	var skin := Color("#e0ae86")
	var hair := Color("#462c1c")
	var pants := Color("#2e3c52")
	var shoe := Color("#2a2622")
	var dog_fur := Color("#c6904c")
	var dog_ear := Color("#8a5828")
	var pz: float = 0.30
	var dx: float = 0.34
	var dz: float = -0.52

	if k.lod >= 2:
		_cloth(k, pants)
		k.box(Vector3(0.28, 0.88, 0.22), Vector3(-0.08, 0.44, pz), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.42, 0.56, 0.24), Vector3(-0.08, 1.16, pz), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.24, 0.20), Vector3(-0.08, 1.60, pz), 0.0)
		_cloth(k, dog_fur)
		k.box(Vector3(0.22, 0.32, 0.56), Vector3(dx, 0.34, dz), 0.0)
		k.box(Vector3(0.18, 0.18, 0.22), Vector3(dx, 0.56, dz - 0.28), 0.0)
		return

	if k.lod == 1:
		var px: float = -0.10
		_cloth(k, pants)
		_strut(k, Vector3(px - 0.09, 0.88, pz), Vector3(px - 0.09, 0.05, pz - 0.16), 0.10, 0.10)
		_strut(k, Vector3(px + 0.09, 0.88, pz), Vector3(px + 0.09, 0.05, pz + 0.16), 0.10, 0.10)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.40, 0.56, 0.22), Vector3(px, 1.16, pz), 0.0)
		_strut(k, Vector3(px + 0.20, 1.38, pz), Vector3(px + 0.24, 0.96, pz - 0.24), 0.075, 0.075)
		_strut(k, Vector3(px - 0.20, 1.38, pz), Vector3(px - 0.22, 0.94, pz + 0.14), 0.075, 0.075)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.23, 0.20), Vector3(px, 1.60, pz), 0.0)
		# 목줄 + 개
		_cloth(k, Color("#5a321c"))
		_strut(k, Vector3(px + 0.24, 0.94, pz - 0.24), Vector3(dx, 0.48, dz - 0.18), 0.016, 0.016)
		_cloth(k, dog_fur)
		k.box(Vector3(0.22, 0.22, 0.54), Vector3(dx, 0.36, dz), 0.0)
		k.box(Vector3(0.16, 0.16, 0.22), Vector3(dx, 0.54, dz - 0.28), 0.0)
		for lx: float in [-0.07, 0.07]:
			for lz: float in [-0.18, 0.18]:
				k.box(Vector3(0.05, 0.28, 0.05), Vector3(dx + lx, 0.14, dz + lz), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	var px: float = -0.10
	# 1. 걷는 사람(다리 2개 + 신발 + 상체 + 오른손 목줄 잡기 + 머리)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s
		var hip := Vector3(px + s * 0.10, 0.88, pz)
		var knee := Vector3(px + s * 0.10, 0.48, pz + fwd * 0.10 - 0.02)
		var ankle := Vector3(px + s * 0.10, 0.065, pz + fwd * 0.18)
		_cloth(k, pants, 0.06)
		_bend_limb(k, hip, knee, ankle, 0.068, 0.055, 0.043, 6)
		_cloth(k, shoe, 0.10)
		k.box(Vector3(0.092, 0.060, 0.20), Vector3(ankle.x, 0.032, ankle.z - 0.035), 0.0)
	_cloth(k, pants, 0.06)
	k.box(Vector3(0.28, 0.12, 0.16), Vector3(px, 0.89, pz), 0.0)

	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.86, pz, 0.160, 0.118],
		[1.04, pz, 0.156, 0.112],
		[1.26, pz, 0.194, 0.126],
		[1.40, pz, 0.210, 0.112],
		[1.47, pz, 0.070, 0.066],
	], px, 8)
	# 왼팔(자연스럽게 뒤로 흔듦) + 오른팔(앞으로 뻗어 목줄 잡음)
	var hand_r := Vector3(px + 0.25, 0.96, pz - 0.28)
	k.livery(1, 0.50, 0.0, 0.05)
	k.ball(0.050, Vector3(px - 0.19, 1.37, pz), 6)
	_bend_limb(k, Vector3(px - 0.19, 1.37, pz), Vector3(px - 0.23, 1.12, pz + 0.06), Vector3(px - 0.23, 0.92, pz + 0.18), 0.045, 0.038, 0.031, 6)
	k.ball(0.050, Vector3(px + 0.19, 1.37, pz), 6)
	_bend_limb(k, Vector3(px + 0.19, 1.37, pz), Vector3(px + 0.24, 1.12, pz - 0.10), hand_r, 0.045, 0.038, 0.031, 6)
	_cloth(k, skin, 0.04)
	k.ball(0.034, Vector3(px - 0.23, 0.89, pz + 0.17), 5)
	k.ball(0.034, hand_r, 5)
	_head_and_hair(k, Vector3(px, 1.61, pz - 0.01), 0.106, skin, hair, true)

	# 2. 팽팽한 가죽 목줄(오른손 → 개 목걸이)
	var collar_pos := Vector3(dx, 0.48, dz - 0.20)
	_cloth(k, Color("#56301a"), 0.08)
	_strut(k, hand_r, collar_pos, 0.014, 0.014)

	# 3. 앞장서 걷는 중형견(몸통 로프트·4다리·흔드는 꼬리·빨간 목걸이·주둥이·귀)
	_cloth(k, dog_fur, 0.06)
	var dog_rings: Array = []
	for ds: Array in [
		[dz + 0.24, 0.36, 0.085, 0.095],
		[dz + 0.06, 0.37, 0.095, 0.105],
		[dz - 0.14, 0.39, 0.112, 0.125],
		[dz - 0.24, 0.44, 0.075, 0.085],
	]:
		var ring: Array = []
		for j: int in range(7):
			var a: float = TAU * float(j) / 7.0
			ring.append(Vector3(dx + cos(a) * float(ds[2]), float(ds[1]) + sin(a) * float(ds[3]), float(ds[0])))
		dog_rings.append(ring)
	k.loft(dog_rings, true, true, true, 1.0)
	# 4개 걷는 다리(지면 접지)
	var leg_specs: Array = [
		[Vector3(dx - 0.075, 0.32, dz - 0.16), Vector3(dx - 0.075, 0.03, dz - 0.24)],
		[Vector3(dx + 0.075, 0.32, dz - 0.16), Vector3(dx + 0.075, 0.03, dz - 0.09)],
		[Vector3(dx - 0.075, 0.32, dz + 0.18), Vector3(dx - 0.075, 0.03, dz + 0.12)],
		[Vector3(dx + 0.075, 0.32, dz + 0.18), Vector3(dx + 0.075, 0.03, dz + 0.26)],
	]
	for lg: Array in leg_specs:
		_limb(k, lg[0], lg[1], 0.032, 0.022, 5)
		k.box(Vector3(0.048, 0.036, 0.068), Vector3((lg[1] as Vector3).x, 0.018, (lg[1] as Vector3).z - 0.015), 0.0)
	# 치켜든 꼬리
	_limb(k, Vector3(dx, 0.42, dz + 0.23), Vector3(dx, 0.60, dz + 0.36), 0.026, 0.016, 5)
	# 빨간 목걸이 + 목 + 머리 + 주둥이 + 검은 코 + 처진 귀
	_enamel(k, Color("#b8241e"), 0.42, 0.06)
	k.cyl(0.078, 0.045, collar_pos, "y", 7)
	_cloth(k, dog_fur, 0.06)
	k.ball(0.092, Vector3(dx, 0.57, dz - 0.26), 7, Vector3(0.95, 0.95, 1.15))
	k.box(Vector3(0.085, 0.070, 0.12), Vector3(dx, 0.54, dz - 0.38), 0.0)
	k.paint(Color("#151618"), 0.35, 0.0, 0.04)
	k.ball(0.022, Vector3(dx, 0.56, dz - 0.44), 5)
	_cloth(k, dog_ear, 0.08)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.036, 0.11, 0.065), Vector3(dx + s * 0.088, 0.54, dz - 0.24), 0.0)


# =========================================================================
# 31. person_kid_a : 책가방·모자·바람개비를 든 활발한 어린이 (0.52 x 1.38 x 0.52m)
# =========================================================================
static func _person_kid_a(k: MeshKit) -> void:
	var skin := Color("#e6b692")
	var hair := Color("#3a261a")
	var pants := Color("#2e4f78")
	var shoe := Color("#eceae2")
	var cap_col := Color("#c63226")
	var h: float = 1.24
	var sc: float = h / 1.75

	if k.lod >= 2:
		_cloth(k, pants)
		k.box(Vector3(0.24, 0.58, 0.18), Vector3(0, 0.29, 0), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.32, 0.42, 0.20), Vector3(0, 0.78, 0), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.18, 0.21, 0.18), Vector3(0, 1.12, 0), 0.0)
		_enamel(k, cap_col, 0.48, 0.06)
		k.box(Vector3(0.19, 0.08, 0.24), Vector3(0, 1.22, -0.02), 0.0)
		return

	if k.lod == 1:
		_cloth(k, pants)
		_strut(k, Vector3(-0.075, 0.62, 0), Vector3(-0.075, 0.05, -0.15), 0.08, 0.08)
		_strut(k, Vector3(0.075, 0.62, 0), Vector3(0.075, 0.08, 0.16), 0.08, 0.08)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.31, 0.42, 0.19), Vector3(0, 0.80, 0), 0.0)
		_strut(k, Vector3(0.16, 0.96, 0), Vector3(0.22, 1.14, -0.18), 0.06, 0.06)
		_strut(k, Vector3(-0.16, 0.96, 0), Vector3(-0.20, 0.72, 0.14), 0.06, 0.06)
		_cloth(k, skin)
		k.box(Vector3(0.18, 0.21, 0.18), Vector3(0, 1.12, 0), 0.0)
		_enamel(k, cap_col, 0.48, 0.06)
		k.box(Vector3(0.19, 0.08, 0.24), Vector3(0, 1.22, -0.03), 0.0)
		_cloth(k, Color("#3a6394"))
		k.box(Vector3(0.22, 0.26, 0.11), Vector3(0, 0.82, 0.13), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 신나게 뛰어가는 다리 + 운동화
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var hip := Vector3(s * 0.08, 0.62, 0.0)
		var knee := Vector3(s * 0.08, 0.35, -0.12 if idx == 0 else 0.06)
		var ankle := Vector3(s * 0.08, 0.055 if idx == 0 else 0.11, -0.19 if idx == 0 else 0.20)
		_cloth(k, pants, 0.06)
		_bend_limb(k, hip, knee, ankle, 0.056, 0.044, 0.034, 6)
		_cloth(k, shoe, 0.06)
		k.box(Vector3(0.075, 0.052, 0.16), Vector3(ankle.x, ankle.y - 0.025, ankle.z - 0.025), 0.0)
	_cloth(k, pants, 0.06)
	k.box(Vector3(0.22, 0.10, 0.13), Vector3(0, 0.63, 0), 0.0)

	# 2. 어린이 상체(livery 1 후드 재킷) + 양팔(오른손은 바람개비를 높이 들어 올림)
	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.60, 0.0, 0.126, 0.095],
		[0.74, 0.0, 0.124, 0.092],
		[0.89, 0.0, 0.150, 0.102],
		[0.98, 0.0, 0.158, 0.092],
		[1.04, 0.0, 0.056, 0.054],
	], 0.0, 8)
	# 왼팔(뒤로 흔듦) + 오른팔(위로 들어 바람개비 막대 쥠)
	var hand_r := Vector3(0.22, 1.06, -0.22)
	k.livery(1, 0.50, 0.0, 0.05)
	k.ball(0.042, Vector3(-0.155, 0.96, 0.0), 6)
	_bend_limb(k, Vector3(-0.155, 0.96, 0.0), Vector3(-0.19, 0.80, 0.08), Vector3(-0.20, 0.68, 0.18), 0.036, 0.031, 0.025, 6)
	k.ball(0.042, Vector3(0.155, 0.96, 0.0), 6)
	_bend_limb(k, Vector3(0.155, 0.96, 0.0), Vector3(0.21, 0.90, -0.09), hand_r, 0.036, 0.031, 0.025, 6)
	_cloth(k, skin, 0.04)
	k.ball(0.028, Vector3(-0.20, 0.66, 0.19), 5)
	k.ball(0.028, hand_r, 5)

	# 3. 머리 + 챙 달린 빨간 야구모자 + 책가방
	_head_and_hair(k, Vector3(0, 1.13, -0.005), 0.102, skin, hair, true)
	_enamel(k, cap_col, 0.48, 0.06)
	k.ball(0.106, Vector3(0, 1.175, 0.005), 8, Vector3(0.96, 0.72, 1.02))
	k.box(Vector3(0.16, 0.024, 0.12), Vector3(0, 1.175, -0.115), 0.0)
	# 등 뒤 학교 배낭
	_cloth(k, Color("#3a6394"), 0.06)
	k.box(Vector3(0.22, 0.27, 0.12), Vector3(0, 0.84, 0.14), 0.0)
	_cloth(k, Color("#e0aa2c"), 0.06)
	k.box(Vector3(0.17, 0.09, 0.032), Vector3(0, 0.78, 0.205), 0.0)
	for sx: float in [-0.085, 0.085]:
		_cloth(k, Color("#243d5c"), 0.06)
		k.box(Vector3(0.026, 0.22, 0.022), Vector3(sx, 0.87, -0.085), 0.0)

	# 4. 오른손에 든 알록달록 4날개 바람개비(어린이 시그니처 소품)
	k.wood(Color("#a88454"))
	k.cyl(0.009, 0.34, hand_r + Vector3(0, 0.15, -0.02), "y", 5)
	var pw_c := hand_r + Vector3(0, 0.30, -0.035)
	var pw_cols: Array = [Color("#d43228"), Color("#e8b824"), Color("#2c78b4"), Color("#3e9c4a")]
	for wi: int in range(4):
		var a: float = float(wi) * PI * 0.5 + 0.35
		_enamel(k, pw_cols[wi], 0.42, 0.04)
		k.at(pw_c + Vector3(cos(a) * 0.055, sin(a) * 0.055, 0), Vector3(0, 0, a))
		k.box(Vector3(0.095, 0.048, 0.012), Vector3.ZERO, 0.0)
		k.home()
	_enamel(k, Color("#f2eee4"), 0.36, 0.02)
	k.ball(0.018, pw_c + Vector3(0, 0, -0.01), 5)


# =========================================================================
# 32. worker_a : 안전모·형광조끼·안전콘 옆의 작업자 (0.94 x 1.86 x 0.62m)
# =========================================================================
static func _worker_a(k: MeshKit) -> void:
	var skin := Color("#d8a47a")
	var hair := Color("#231c18")
	var work_pants := Color("#2c3442")
	var shirt_navy := Color("#223044")
	var vest_orange := Color("#e05e14")
	var stripe_silver := Color("#dce2e6")
	var helmet_yellow := Color("#e2b216")
	var boot_col := Color("#422b18")
	var px: float = -0.14
	var cx: float = 0.42
	var cz: float = -0.14

	if k.lod >= 2:
		_cloth(k, work_pants)
		k.box(Vector3(0.32, 0.90, 0.22), Vector3(px, 0.45, 0), 0.0)
		_enamel(k, vest_orange, 0.46, 0.08)
		k.box(Vector3(0.46, 0.56, 0.26), Vector3(px, 1.18, 0), 0.0)
		_enamel(k, helmet_yellow, 0.32, 0.06)
		k.box(Vector3(0.24, 0.26, 0.26), Vector3(px, 1.66, 0), 0.0)
		_enamel(k, vest_orange, 0.40, 0.08)
		k.cone(0.16, 0.03, 0.56, Vector3(cx, 0.28, cz), "y", 5)
		return

	if k.lod == 1:
		_cloth(k, work_pants)
		k.box(Vector3(0.13, 0.88, 0.14), Vector3(px - 0.10, 0.44, 0.0), 0.0)
		k.box(Vector3(0.13, 0.88, 0.14), Vector3(px + 0.10, 0.44, -0.04), 0.0)
		_enamel(k, vest_orange, 0.46, 0.08)
		k.box(Vector3(0.44, 0.56, 0.24), Vector3(px, 1.18, 0.0), 0.0)
		_cloth(k, shirt_navy)
		_strut(k, Vector3(px - 0.22, 1.40, 0), Vector3(px - 0.16, 1.06, -0.22), 0.08, 0.08)
		_strut(k, Vector3(px + 0.22, 1.40, 0), Vector3(px + 0.24, 0.94, -0.02), 0.08, 0.08)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.22, 0.20), Vector3(px, 1.62, 0), 0.0)
		_enamel(k, helmet_yellow, 0.30, 0.06)
		k.ball(0.135, Vector3(px, 1.72, 0), 6)
		# 안전콘
		_enamel(k, vest_orange, 0.38, 0.08)
		k.box(Vector3(0.32, 0.05, 0.32), Vector3(cx, 0.025, cz), 0.0)
		k.cone(0.13, 0.03, 0.54, Vector3(cx, 0.32, cz), "y", 6)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 든든하게 버티고 선 두 다리 + 작업용 가죽 안전화
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var hip := Vector3(px + s * 0.115, 0.92, 0.0)
		var knee := Vector3(px + s * 0.125, 0.49, -0.04 if idx == 0 else 0.01)
		var ankle := Vector3(px + s * 0.135, 0.075, -0.05 if idx == 0 else 0.04)
		_cloth(k, work_pants, 0.08)
		_bend_limb(k, hip, knee, ankle, 0.075, 0.062, 0.050, 6)
		_cloth(k, boot_col, 0.12)
		k.box(Vector3(0.105, 0.076, 0.23), Vector3(ankle.x, 0.038, ankle.z - 0.04), 0.0)
	_cloth(k, work_pants, 0.08)
	k.box(Vector3(0.32, 0.14, 0.18), Vector3(px, 0.93, 0), 0.0)
	# 공구 벨트 + 파우치
	_cloth(k, Color("#3a281a"), 0.10)
	k.box(Vector3(0.36, 0.065, 0.23), Vector3(px, 0.98, 0), 0.0)
	k.box(Vector3(0.08, 0.12, 0.10), Vector3(px + 0.20, 0.94, 0.02), 0.0)

	# 2. 고시인성 주황 형광 안전조끼 + 은색 반사 띠(앞·뒤 H형) + 남색 작업복 팔
	_enamel(k, vest_orange, 0.46, 0.08)
	_torso_loft(k, [
		[0.98, 0.0, 0.178, 0.128],
		[1.16, 0.0, 0.184, 0.130],
		[1.34, 0.0, 0.214, 0.138],
		[1.46, 0.0, 0.228, 0.122],
		[1.52, 0.0, 0.076, 0.070],
	], px, 8)
	# 은색 반사 안전 띠(허리 둘레 2줄 + 어깨 세로줄 — 조끼 윤곽에 밀착)
	_enamel(k, stripe_silver, 0.24, 0.02)
	k.box(Vector3(0.35, 0.042, 0.258), Vector3(px, 1.09, 0), 0.0)
	k.box(Vector3(0.37, 0.042, 0.264), Vector3(px, 1.24, 0), 0.0)
	for sx: float in [-0.105, 0.105]:
		k.box(Vector3(0.040, 0.26, 0.262), Vector3(px + sx, 1.34, 0), 0.0)

	# 왼팔(클립보드 들고 점검) + 오른팔(허리 옆 자연스럽게)
	var hand_l := Vector3(px - 0.14, 1.14, -0.25)
	var hand_r := Vector3(px + 0.26, 0.96, -0.05)
	_cloth(k, shirt_navy, 0.08)
	k.ball(0.056, Vector3(px - 0.22, 1.43, 0), 6)
	_bend_limb(k, Vector3(px - 0.22, 1.43, 0), Vector3(px - 0.26, 1.18, -0.07), hand_l, 0.050, 0.042, 0.034, 6)
	k.ball(0.056, Vector3(px + 0.22, 1.43, 0), 6)
	_bend_limb(k, Vector3(px + 0.22, 1.43, 0), Vector3(px + 0.28, 1.18, 0.02), hand_r, 0.050, 0.042, 0.034, 6)
	_cloth(k, skin, 0.04)
	k.ball(0.036, hand_l, 5)
	k.ball(0.036, hand_r, 5)
	# 왼손에 든 점검 클립보드 + 흰 도면 종이
	k.wood(Color("#7a5432"))
	k.at(hand_l + Vector3(0.04, 0.04, -0.05), Vector3(0.55, 0.20, 0))
	k.box(Vector3(0.24, 0.30, 0.018), Vector3.ZERO, 0.0)
	_cloth(k, Color("#f2efe6"), 0.02)
	k.box(Vector3(0.20, 0.24, 0.010), Vector3(0, -0.01, -0.012), 0.0)
	k.home()

	# 3. 머리 + 밝은 노란색 챙 달린 안전모(중앙 보강 리브 포함)
	_head_and_hair(k, Vector3(px, 1.66, -0.005), 0.108, skin, hair, false)
	_enamel(k, helmet_yellow, 0.26, 0.05)
	k.ball(0.132, Vector3(px, 1.73, 0.0), 10, Vector3(1.02, 0.86, 1.10))
	k.cyl(0.145, 0.026, Vector3(px, 1.70, -0.025), "y", 10)
	k.box(Vector3(0.036, 0.048, 0.22), Vector3(px, 1.835, 0.0), 0.0)

	# 4. 발치 옆 주황·흰색 줄무늬 도로 안전콘(작업자 직관성 극대화)
	k.rubber()
	k.box(Vector3(0.32, 0.045, 0.32), Vector3(cx, 0.0225, cz), 0.0)
	_enamel(k, vest_orange, 0.36, 0.08)
	k.lathe([[0.045, 0.13], [0.22, 0.095]], Vector3(cx, 0, cz), "y", 10, 0.8)
	_enamel(k, Color("#f2f2ee"), 0.30, 0.04)
	k.lathe([[0.22, 0.095], [0.36, 0.068]], Vector3(cx, 0, cz), "y", 10, 0.8)
	_enamel(k, vest_orange, 0.36, 0.08)
	k.lathe([[0.36, 0.068], [0.58, 0.026]], Vector3(cx, 0, cz), "y", 10, 0.8)


# =========================================================================
# 33. person_bike_a : 자전거 타는 사람(통근 자전거·헬멧·전조등, 0.58 x 1.66 x 1.76m)
# =========================================================================
static func _person_bike_a(k: MeshKit) -> void:
	var skin := Color("#e0ae86")
	var pants := Color("#2a3548")
	var shoe := Color("#25272d")
	var frame_col := Color("#26607a")
	var helmet_col := Color("#e6ecef")
	var wr: float = 0.32
	var z_f: float = -0.58
	var z_r: float = 0.58

	if k.lod >= 2:
		k.rubber()
		k.cyl(wr, 0.06, Vector3(0, wr, z_f), "x", 6)
		k.cyl(wr, 0.06, Vector3(0, wr, z_r), "x", 6)
		_enamel(k, frame_col, 0.36, 0.10)
		k.box(Vector3(0.10, 0.52, 1.12), Vector3(0, 0.60, 0), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.at(Vector3(0, 1.24, 0.02), Vector3(-0.34, 0, 0))
		k.box(Vector3(0.38, 0.54, 0.24), Vector3.ZERO, 0.0)
		k.home()
		_enamel(k, helmet_col, 0.30, 0.06)
		k.box(Vector3(0.22, 0.24, 0.26), Vector3(0, 1.56, -0.14), 0.0)
		return

	if k.lod == 1:
		for wz: float in [z_f, z_r]:
			k.rubber()
			k.cyl(wr, 0.055, Vector3(0, wr, wz), "x", 8)
			k.steel()
			k.cyl(wr * 0.72, 0.062, Vector3(0, wr, wz), "x", 8)
		_enamel(k, frame_col, 0.34, 0.10)
		_strut(k, Vector3(0, wr, z_f), Vector3(0, 1.02, -0.40), 0.04, 0.04)
		_strut(k, Vector3(0, 0.80, -0.44), Vector3(0, 0.86, 0.16), 0.04, 0.04)
		_strut(k, Vector3(0, 0.80, -0.44), Vector3(0, 0.32, 0.04), 0.04, 0.04)
		_strut(k, Vector3(0, 0.32, 0.04), Vector3(0, wr, z_r), 0.036, 0.036)
		k.iron()
		k.box(Vector3(0.54, 0.04, 0.04), Vector3(0, 1.02, -0.40), 0.0)
		# 라이더 간략
		_cloth(k, pants)
		_strut(k, Vector3(-0.10, 0.94, 0.18), Vector3(-0.12, 0.48, -0.02), 0.10, 0.10)
		_strut(k, Vector3(0.10, 0.94, 0.18), Vector3(0.12, 0.24, 0.08), 0.10, 0.10)
		k.livery(1, 0.50, 0.0, 0.05)
		k.at(Vector3(0, 1.24, 0.02), Vector3(-0.34, 0, 0))
		k.box(Vector3(0.38, 0.54, 0.22), Vector3.ZERO, 0.0)
		k.home()
		_strut(k, Vector3(-0.19, 1.38, -0.06), Vector3(-0.24, 1.02, -0.40), 0.07, 0.07)
		_strut(k, Vector3(0.19, 1.38, -0.06), Vector3(0.24, 1.02, -0.40), 0.07, 0.07)
		_cloth(k, skin)
		k.box(Vector3(0.19, 0.20, 0.19), Vector3(0, 1.54, -0.14), 0.0)
		_enamel(k, helmet_col, 0.28, 0.05)
		k.box(Vector3(0.22, 0.11, 0.27), Vector3(0, 1.62, -0.14), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 통근 자전거(바퀴 2개 + 다이아몬드 프레임 + 핸들바 + 앞바구니 + 안장 + 페달 + 전조등·미등)
	for wz: float in [z_f, z_r]:
		k.rubber()
		k.cyl(wr, 0.052, Vector3(0, wr, wz), "x", 10)
		k.steel()
		k.cyl(wr * 0.78, 0.058, Vector3(0, wr, wz), "x", 10)
		k.bright_steel()
		k.cyl(0.045, 0.085, Vector3(0, wr, wz), "x", 6)
	# 다이아몬드 관형 프레임
	_enamel(k, frame_col, 0.32, 0.10)
	_strut(k, Vector3(0, wr, z_f), Vector3(0, 1.02, -0.40), 0.036, 0.036)     # 앞포크·헤드튜브
	_strut(k, Vector3(0, 0.80, -0.45), Vector3(0, 0.84, 0.16), 0.034, 0.034)  # 탑튜브
	_strut(k, Vector3(0, 0.76, -0.45), Vector3(0, 0.32, 0.04), 0.038, 0.038)  # 다운튜브
	_strut(k, Vector3(0, 0.32, 0.04), Vector3(0, 0.90, 0.18), 0.036, 0.036)   # 시트튜브
	_strut(k, Vector3(0, 0.32, 0.04), Vector3(0, wr, z_r), 0.026, 0.026)      # 체인스테이
	_strut(k, Vector3(0, 0.82, 0.16), Vector3(0, wr, z_r), 0.024, 0.024)      # 시트스테이
	# 핸들바 + 그립 + 앞바구니 + 안장 + 페달 크랭크 + 전조등·미등
	k.bright_steel()
	k.cyl(0.017, 0.56, Vector3(0, 1.02, -0.40), "x", 6)
	k.rubber()
	for sx: float in [-0.23, 0.23]:
		k.cyl(0.022, 0.11, Vector3(sx, 1.02, -0.40), "x", 6)
	k.iron()
	k.box(Vector3(0.28, 0.18, 0.22), Vector3(0, 0.84, -0.60), 0.0)
	_cloth(k, Color("#241c16"), 0.08)
	k.box(Vector3(0.16, 0.065, 0.25), Vector3(0, 0.92, 0.18), 0.0)
	k.iron()
	k.cyl(0.085, 0.03, Vector3(0.04, 0.32, 0.04), "x", 8)
	k.box(Vector3(0.09, 0.025, 0.08), Vector3(-0.12, 0.44, -0.02), 0.0)  # 왼 페달(상승)
	k.box(Vector3(0.09, 0.025, 0.08), Vector3(0.12, 0.22, 0.10), 0.0)    # 오른 페달(하강)
	# 뒤 짐받이 랙 + 지지대(후미등이 공중에 뜨지 않고 랙 끝에 부착)
	k.iron()
	k.box(Vector3(0.14, 0.028, 0.42), Vector3(0, 0.71, 0.42), 0.0)
	for sx: float in [-0.06, 0.06]:
		_strut(k, Vector3(sx, 0.71, 0.56), Vector3(sx, wr, z_r), 0.018, 0.018)
	k.glow(Color("#fff4cc"), 0.86, true)
	k.cyl(0.032, 0.045, Vector3(0, 0.88, -0.49), "z", 6)
	k.glow(Color("#d41c18"), 0.45, true)
	k.box(Vector3(0.045, 0.045, 0.03), Vector3(0, 0.71, 0.63), 0.0)

	# 2. 자전거 탄 사람(페달 밟는 다리 2개 + 앞으로 숙인 상체 + 핸들 잡은 양팔 + 헬멧)
	_cloth(k, pants, 0.06)
	k.ball(0.12, Vector3(0, 0.96, 0.18), 6, Vector3(1.15, 0.78, 0.95))
	# 왼다리(무릎 위로 올림) + 오른다리(아래 페달 밟음)
	_bend_limb(k, Vector3(-0.105, 0.96, 0.18), Vector3(-0.14, 0.78, -0.14), Vector3(-0.12, 0.48, -0.01), 0.068, 0.055, 0.042, 6)
	_bend_limb(k, Vector3(0.105, 0.96, 0.18), Vector3(0.14, 0.60, -0.05), Vector3(0.12, 0.27, 0.09), 0.068, 0.055, 0.042, 6)
	_cloth(k, shoe, 0.08)
	k.box(Vector3(0.088, 0.058, 0.19), Vector3(-0.12, 0.47, -0.05), 0.0)
	k.box(Vector3(0.088, 0.058, 0.19), Vector3(0.12, 0.25, 0.05), 0.0)

	# 앞으로 22도 숙인 상체(livery 1 바람막이 재킷)
	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.97,  0.18, 0.148, 0.112],
		[1.14,  0.10, 0.160, 0.118],
		[1.30,  0.00, 0.190, 0.125],
		[1.40, -0.06, 0.198, 0.110],
		[1.46, -0.10, 0.066, 0.062],
	], 0.0, 8)
	# 양팔(어깨 → 팔꿈치 → 핸들 그립) + 장갑 낀 손
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(s * 0.185, 1.38, -0.05)
		var elb := Vector3(s * 0.23, 1.18, -0.20)
		var hand := Vector3(s * 0.23, 1.03, -0.39)
		k.livery(1, 0.50, 0.0, 0.05)
		k.ball(0.048, sh, 6)
		_bend_limb(k, sh, elb, hand, 0.044, 0.037, 0.030, 6)
		_cloth(k, skin, 0.04)
		k.ball(0.034, hand, 5)

	# 목 + 머리 + 유선형 통풍 자전거 헬멧
	_head_and_hair(k, Vector3(0, 1.56, -0.15), 0.102, skin, Color("#2c201a"), false)
	_enamel(k, helmet_col, 0.26, 0.04)
	k.ball(0.118, Vector3(0, 1.615, -0.15), 9, Vector3(0.96, 0.72, 1.24))
	_enamel(k, frame_col, 0.30, 0.04)
	k.box(Vector3(0.15, 0.032, 0.22), Vector3(0, 1.65, -0.15), 0.0)


# =========================================================================
# 34. person_stroller_a : 유모차 미는 사람(보호자·유모차·아기, 0.64 x 1.72 x 1.58m)
# =========================================================================
static func _person_stroller_a(k: MeshKit) -> void:
	var skin := Color("#e2b38e")
	var hair := Color("#4c2e1e")
	var pants := Color("#2a3242")
	var shoe := Color("#2e2420")
	var pram_navy := Color("#253a54")
	var blanket := Color("#f2e8d4")
	var pz: float = 0.42

	if k.lod >= 2:
		_cloth(k, pants)
		k.box(Vector3(0.28, 0.86, 0.22), Vector3(0, 0.43, pz), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.38, 0.56, 0.22), Vector3(0, 1.14, pz), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.19, 0.22, 0.19), Vector3(0, 1.56, pz), 0.0)
		_cloth(k, pram_navy)
		k.box(Vector3(0.50, 0.64, 0.72), Vector3(0, 0.64, -0.36), 0.0)
		k.rubber()
		k.box(Vector3(0.54, 0.18, 0.68), Vector3(0, 0.10, -0.36), 0.0)
		return

	if k.lod == 1:
		_cloth(k, pants)
		_strut(k, Vector3(-0.09, 0.86, pz), Vector3(-0.09, 0.05, pz - 0.14), 0.095, 0.095)
		_strut(k, Vector3(0.09, 0.86, pz), Vector3(0.09, 0.05, pz + 0.15), 0.095, 0.095)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.38, 0.54, 0.21), Vector3(0, 1.14, pz), 0.0)
		for s: float in [-1.0, 1.0]:
			_strut(k, Vector3(s * 0.18, 1.34, pz), Vector3(s * 0.20, 0.98, 0.02), 0.07, 0.07)
		_cloth(k, skin)
		k.box(Vector3(0.19, 0.22, 0.19), Vector3(0, 1.56, pz), 0.0)
		# 유모차 간략
		k.rubber()
		for sx: float in [-0.24, 0.24]:
			k.cyl(0.10, 0.04, Vector3(sx, 0.10, -0.10), "x", 6)
			k.cyl(0.085, 0.04, Vector3(sx, 0.085, -0.66), "x", 6)
		k.steel()
		k.box(Vector3(0.50, 0.04, 0.04), Vector3(0, 0.98, 0.02), 0.0)
		_cloth(k, pram_navy)
		k.box(Vector3(0.48, 0.36, 0.68), Vector3(0, 0.56, -0.38), 0.0)
		k.box(Vector3(0.48, 0.30, 0.36), Vector3(0, 0.88, -0.22), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 걷는 보호자(두 팔을 앞으로 뻗어 유모차 손잡이 쥠)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s
		var hip := Vector3(s * 0.095, 0.86, pz)
		var knee := Vector3(s * 0.095, 0.47, pz + fwd * 0.09 - 0.02)
		var ankle := Vector3(s * 0.095, 0.062, pz + fwd * 0.16)
		_cloth(k, pants, 0.06)
		_bend_limb(k, hip, knee, ankle, 0.064, 0.052, 0.040, 6)
		_cloth(k, shoe, 0.08)
		k.box(Vector3(0.088, 0.058, 0.19), Vector3(ankle.x, 0.030, ankle.z - 0.035), 0.0)
	_cloth(k, pants, 0.06)
	k.box(Vector3(0.28, 0.12, 0.16), Vector3(0, 0.87, pz), 0.0)

	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.84, pz, 0.155, 0.114],
		[1.02, pz - 0.01, 0.146, 0.108],
		[1.22, pz - 0.03, 0.178, 0.118],
		[1.35, pz - 0.04, 0.192, 0.105],
		[1.42, pz - 0.05, 0.064, 0.060],
	], 0.0, 8)
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(s * 0.185, 1.33, pz - 0.04)
		var elb := Vector3(s * 0.215, 1.08, pz - 0.18)
		var hand := Vector3(s * 0.20, 0.99, 0.01)
		k.livery(1, 0.50, 0.0, 0.05)
		k.ball(0.046, sh, 6)
		_bend_limb(k, sh, elb, hand, 0.042, 0.035, 0.029, 6)
		_cloth(k, skin, 0.04)
		k.ball(0.032, hand, 5)
	_head_and_hair(k, Vector3(0, 1.56, pz - 0.06), 0.102, skin, hair, true)
	# 뒤로 묶은 포니테일
	_cloth(k, hair, 0.08)
	k.ball(0.065, Vector3(0, 1.55, pz + 0.05), 6, Vector3(0.85, 1.25, 0.90))

	# 2. 4륜 모던 유모차(바퀴 4개 + 알루미늄 X프레임 + 하부 장바구니 + 요람 바디 + 차양 후드 + 아기)
	for sx: float in [-0.25, 0.25]:
		k.rubber()
		k.cyl(0.105, 0.042, Vector3(sx, 0.105, -0.10), "x", 8)
		k.cyl(0.085, 0.038, Vector3(sx, 0.085, -0.68), "x", 8)
		k.bright_steel()
		k.cyl(0.055, 0.048, Vector3(sx, 0.105, -0.10), "x", 6)
		k.cyl(0.044, 0.044, Vector3(sx, 0.085, -0.68), "x", 6)
		# 알루미늄 가위형 프레임 + 밀대 손잡이 기둥
		k.steel()
		_strut(k, Vector3(sx, 0.105, -0.10), Vector3(sx, 0.56, -0.42), 0.024, 0.024)
		_strut(k, Vector3(sx, 0.085, -0.68), Vector3(sx, 0.56, -0.32), 0.024, 0.024)
		_strut(k, Vector3(sx, 0.52, -0.26), Vector3(sx, 0.98, 0.02), 0.024, 0.024)
	# 밀대 가로 손잡이(고무 그립) + 하부 수납 바구니
	k.rubber()
	k.cyl(0.022, 0.52, Vector3(0, 0.98, 0.02), "x", 7)
	_cloth(k, Color("#3a424c"), 0.10)
	k.box(Vector3(0.42, 0.12, 0.42), Vector3(0, 0.24, -0.38), 0.0)

	# 요람 바구니 본체 + 흰 이불 + 아기 머리(비니 모자) + 접이식 차양 후드
	_cloth(k, pram_navy, 0.08)
	k.box(Vector3(0.46, 0.30, 0.72), Vector3(0, 0.58, -0.40), 0.02)
	_cloth(k, blanket, 0.04)
	k.box(Vector3(0.38, 0.12, 0.46), Vector3(0, 0.72, -0.50), 0.0)
	# 아기 얼굴 + 노란 아기 비니
	_cloth(k, Color("#ecc2a2"), 0.04)
	k.ball(0.068, Vector3(0, 0.79, -0.34), 7)
	_cloth(k, Color("#e4b844"), 0.06)
	k.ball(0.072, Vector3(0, 0.82, -0.31), 7, Vector3(0.96, 0.82, 1.02))
	# 뒤쪽 아치형 차양 후드(아기를 감싸는 곡면)
	_cloth(k, pram_navy, 0.08)
	k.box(Vector3(0.48, 0.34, 0.26), Vector3(0, 0.88, -0.18), 0.02)
	k.at(Vector3(0, 1.00, -0.34), Vector3(0.45, 0, 0))
	k.box(Vector3(0.48, 0.16, 0.24), Vector3.ZERO, 0.015)
	k.home()


# =========================================================================
# 35. busker_a : 기타 치는 거리 악사(기타·페도라·열린 기타 케이스, 0.86 x 1.78 x 1.24m)
# =========================================================================
static func _busker_a(k: MeshKit) -> void:
	var skin := Color("#dfa982")
	var hair := Color("#2a1e18")
	var pants := Color("#242a34")
	var shoe := Color("#2b1e16")
	var hat_col := Color("#362b24")
	var guitar_top := Color("#c68642")
	var guitar_side := Color("#6e3e1c")
	var case_dark := Color("#1c1c20")
	var velvet_red := Color("#7a1822")
	var pz: float = 0.24

	if k.lod >= 2:
		_cloth(k, pants)
		k.box(Vector3(0.30, 0.88, 0.22), Vector3(0, 0.44, pz), 0.0)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.42, 0.56, 0.24), Vector3(0, 1.16, pz), 0.0)
		_cloth(k, skin)
		k.box(Vector3(0.20, 0.24, 0.20), Vector3(0, 1.60, pz), 0.0)
		k.wood(guitar_top)
		k.at(Vector3(-0.04, 1.06, pz - 0.20), Vector3(0, 0, 0.40))
		k.box(Vector3(0.86, 0.28, 0.10), Vector3.ZERO, 0.0)
		k.home()
		k.paint(case_dark, 0.50, 0.1, 0.2)
		k.box(Vector3(0.76, 0.12, 0.34), Vector3(0, 0.06, -0.44), 0.0)
		return

	if k.lod == 1:
		_cloth(k, pants)
		_strut(k, Vector3(-0.11, 0.88, pz), Vector3(-0.14, 0.05, pz - 0.04), 0.10, 0.10)
		_strut(k, Vector3(0.11, 0.88, pz), Vector3(0.14, 0.05, pz + 0.06), 0.10, 0.10)
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(0.40, 0.56, 0.22), Vector3(0, 1.16, pz), 0.0)
		_strut(k, Vector3(-0.20, 1.36, pz), Vector3(-0.28, 1.18, pz - 0.22), 0.07, 0.07)
		_strut(k, Vector3(0.20, 1.36, pz), Vector3(0.08, 1.02, pz - 0.24), 0.07, 0.07)
		_cloth(k, skin)
		k.box(Vector3(0.19, 0.22, 0.19), Vector3(0, 1.59, pz), 0.0)
		_cloth(k, hat_col)
		k.cyl(0.16, 0.04, Vector3(0, 1.69, pz), "y", 7)
		k.cyl(0.10, 0.09, Vector3(0, 1.74, pz), "y", 7)
		# 기타 + 열린 케이스
		k.wood(guitar_top)
		k.at(Vector3(-0.04, 1.08, pz - 0.20), Vector3(0, 0, 0.42))
		k.cyl(0.16, 0.09, Vector3(0.12, 0, 0), "z", 7)
		k.box(Vector3(0.56, 0.06, 0.04), Vector3(-0.24, 0, 0), 0.0)
		k.home()
		k.paint(case_dark, 0.50, 0.1, 0.2)
		k.box(Vector3(0.84, 0.10, 0.34), Vector3(0, 0.05, -0.44), 0.0)
		_cloth(k, velvet_red)
		k.box(Vector3(0.76, 0.03, 0.28), Vector3(0, 0.105, -0.44), 0.0)
		return

	# === LOD 0 (500 ~ 1,500 tris) ===
	# 1. 리듬 타며 선 양다리 + 가죽 부츠
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var hip := Vector3(s * 0.11, 0.88, pz)
		var knee := Vector3(s * 0.135, 0.48, pz - 0.05 if idx == 0 else pz + 0.02)
		var ankle := Vector3(s * 0.145, 0.065, pz - 0.06 if idx == 0 else pz + 0.08)
		_cloth(k, pants, 0.06)
		_bend_limb(k, hip, knee, ankle, 0.068, 0.055, 0.044, 6)
		_cloth(k, shoe, 0.10)
		k.box(Vector3(0.094, 0.062, 0.21), Vector3(ankle.x, 0.032, ankle.z - 0.04), 0.0)
	_cloth(k, pants, 0.06)
	k.box(Vector3(0.30, 0.13, 0.17), Vector3(0, 0.89, pz), 0.0)

	# 2. 상체(livery 1 재킷 + 스카프) + 기타를 연주하는 양팔·손 + 페도라 모자 쓴 머리
	k.livery(1, 0.50, 0.0, 0.05)
	_torso_loft(k, [
		[0.86, pz, 0.162, 0.118],
		[1.04, pz, 0.158, 0.114],
		[1.26, pz, 0.194, 0.126],
		[1.40, pz, 0.210, 0.112],
		[1.47, pz, 0.070, 0.066],
	], 0.0, 8)
	# 따뜻한 머스터드 머플러
	_cloth(k, Color("#c89632"), 0.06)
	k.cyl(0.086, 0.068, Vector3(0, 1.47, pz), "y", 8)
	# 왼팔(기타 넥을 잡는 프렛팅 손) + 오른팔(사운드홀 위를 튕기는 스트럼 손)
	var hand_l := Vector3(-0.34, 1.21, pz - 0.22)
	var hand_r := Vector3(0.11, 1.02, pz - 0.24)
	k.livery(1, 0.50, 0.0, 0.05)
	k.ball(0.050, Vector3(-0.195, 1.37, pz), 6)
	_bend_limb(k, Vector3(-0.195, 1.37, pz), Vector3(-0.29, 1.15, pz - 0.08), hand_l, 0.045, 0.038, 0.031, 6)
	k.ball(0.050, Vector3(0.195, 1.37, pz), 6)
	_bend_limb(k, Vector3(0.195, 1.37, pz), Vector3(0.28, 1.14, pz - 0.08), hand_r, 0.045, 0.038, 0.031, 6)
	_cloth(k, skin, 0.04)
	k.ball(0.034, hand_l, 5)
	k.ball(0.034, hand_r, 5)

	# 머리 + 챙 있는 클래식 페도라 모자
	_head_and_hair(k, Vector3(0, 1.60, pz - 0.01), 0.105, skin, hair, true)
	_cloth(k, hat_col, 0.08)
	k.at(Vector3(0, 1.685, pz - 0.005), Vector3(-0.08, 0, -0.06))
	k.cyl(0.165, 0.020, Vector3(0, 0, 0), "y", 10)
	k.cyl(0.102, 0.092, Vector3(0, 0.052, 0), "y", 9)
	_cloth(k, Color("#8a2622"), 0.06)
	k.cyl(0.106, 0.024, Vector3(0, 0.024, 0), "y", 9)
	k.home()

	# 3. 어쿠스틱 통기타(8자형 울림통·사운드홀·브릿지·넥·헤드스톡, 26도 사선 파지)
	k.at(Vector3(0.05, 1.04, pz - 0.18), Vector3(0.0, 0.08, -0.44))
	# 아래 큰 둥근 바디 + 위 작은 둥근 바디(어쿠스틱 기타 특유의 8자 실루엣)
	k.wood(guitar_side)
	k.cyl(0.172, 0.092, Vector3(0.13, 0, 0), "z", 10)
	k.cyl(0.132, 0.092, Vector3(-0.08, 0, 0), "z", 10)
	k.wood(guitar_top)
	k.cyl(0.162, 0.098, Vector3(0.13, 0, -0.004), "z", 10)
	k.cyl(0.122, 0.098, Vector3(-0.08, 0, -0.004), "z", 10)
	# 검은 사운드홀 + 브릿지 + 지판/넥 + 헤드스톡
	k.paint(Color("#121010"), 0.85, 0.0, 0.05)
	k.cyl(0.054, 0.014, Vector3(-0.02, 0, -0.052), "z", 8)
	k.box(Vector3(0.036, 0.11, 0.016), Vector3(0.13, 0, -0.054), 0.0)
	k.wood(guitar_side)
	k.box(Vector3(0.48, 0.052, 0.032), Vector3(-0.38, 0, -0.018), 0.0)
	k.box(Vector3(0.13, 0.072, 0.028), Vector3(-0.66, 0, -0.018), 0.0)
	k.home()

	# 4. 앞 바닥에 펼쳐 둔 벨벳 안감 기타 케이스 + 반짝이는 황동 동전 4개
	var cz: float = -0.44
	k.paint(case_dark, 0.48, 0.15, 0.18)
	k.box(Vector3(0.86, 0.10, 0.36), Vector3(0, 0.05, cz), 0.012)
	_cloth(k, velvet_red, 0.06)
	k.box(Vector3(0.78, 0.024, 0.28), Vector3(0, 0.104, cz), 0.0)
	# 활짝 열어 세운 케이스 뚜껑(안쪽 붉은 벨벳)
	k.at(Vector3(0, 0.24, cz + 0.22), Vector3(-1.18, 0, 0))
	k.paint(case_dark, 0.48, 0.15, 0.18)
	k.box(Vector3(0.86, 0.055, 0.34), Vector3.ZERO, 0.010)
	_cloth(k, velvet_red, 0.06)
	k.box(Vector3(0.78, 0.018, 0.28), Vector3(0, 0.032, 0), 0.0)
	k.home()
	# 케이스 안 황동 동전 몇 닢
	k.brass()
	for cp: Array in [[-0.18, -0.04], [-0.04, 0.04], [0.09, -0.02], [0.22, 0.03]]:
		k.cyl(0.024, 0.008, Vector3(float(cp[0]), 0.120, cz + float(cp[1])), "y", 6)
