class_name StreetModels
extends RefCounted

# 거리의 배경: 시대별 자동차, 오토바이, 걷는 사람.
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(y=0) 가운데.
# 차체 주색과 행인 윗도리 색은 livery(1)을 쓴다(택시는 고유 노란색). 실제 상표·글자 금지.

static func names() -> Array:
	return [
		"car_1950", "car_1950_van", "car_1950_pickup",
		"car_1975", "car_1975_taxi",
		"car_2000", "car_2000_suv", "car_2000_van",
		"car_2020", "car_2020_ev", "moto_a",
		"walker_a", "walker_b", "walker_c", "walker_d", "walker_e"
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"car_1950": _car_1950(k)
		"car_1950_van": _car_1950_van(k)
		"car_1950_pickup": _car_1950_pickup(k)
		"car_1975": _car_1975(k, false)
		"car_1975_taxi": _car_1975(k, true)
		"car_2000": _car_2000(k)
		"car_2000_suv": _car_2000_suv(k)
		"car_2000_van": _car_2000_van(k)
		"car_2020": _car_2020(k)
		"car_2020_ev": _car_2020_ev(k)
		"moto_a": _moto_a(k)
		"walker_a": _walker(k, "casual")
		"walker_b": _walker(k, "coat")
		"walker_c": _walker(k, "child")
		"walker_d": _walker(k, "skirt")
		"walker_e": _walker(k, "suit")
	return k


# ===== 공통 기하·재질 도우미 =====

# 바깥 방향(outward)에 맞춰 사각형을 추가해 법선 뒤집힘을 원천 방지한다.
static func _quad_out(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.dot(outward) < 0.0:
		k.quad(a, d, c, b)
	else:
		k.quad(a, b, c, d)


# 두 점을 잇는 경사 기둥(와이퍼, 미러 대, 스포크, 팔다리 등). 오른손 좌표계를 유지한다.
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


# 두 점을 잇는 둥근 테이퍼 관절/팔다리(오토바이 라이더 및 행인 공용). 오른손 좌표계를 유지한다.
static func _limb(k: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, n: int = 8) -> void:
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
	var rm: float = lerpf(r0, r1, 0.5) * 1.04
	if k.lod == 0:
		k.lathe([[-h, r0], [0.0, rm], [h, r1]], Vector3.ZERO, "y", n, 1.1, true)
	else:
		k.lathe([[-h, r0], [h, r1]], Vector3.ZERO, "y", maxi(5, n - 2), 1.1, true)
	k.xf = keep


# 의복·피부용 부드러운 무광 도색(rough < 0.54로 셰이더의 콘크리트 줄눈 없이 매끄러운 천/피부 질감 유지)
static func _cloth(k: MeshKit, color: Color, grime: float = 0.06) -> void:
	k.paint(color, 0.52, 0.0, grime)


# 지붕과 벨트라인 사이를 틈 없이 매끄럽게 잇는 사다리꼴 필러(A/B/C/D 필러).
# 끝단이 지붕이나 유리 밖으로 삐져나오지 않도록 상·하단 수평 단면을 직접 로프트한다.
static func _pillar_loft(k: MeshKit, side: float, x_bot: float, y_bot: float, zb0: float, zb1: float, x_top: float, y_top: float, zt0: float, zt1: float, thick: float = 0.048) -> void:
	var s: float = signf(side)
	var xb_out: float = s * x_bot
	var xb_in: float = s * (x_bot - thick)
	var xt_out: float = s * x_top
	var xt_in: float = s * (x_top - thick)
	k.loft([
		[Vector3(xb_in, y_bot, zb0), Vector3(xb_out, y_bot, zb0), Vector3(xb_out, y_bot, zb1), Vector3(xb_in, y_bot, zb1)],
		[Vector3(xt_in, y_top, zt0), Vector3(xt_out, y_top, zt0), Vector3(xt_out, y_top, zt1), Vector3(xt_in, y_top, zt1)],
	], true, true, true, 0.35)


# 차체 주색(택시는 고유 따뜻한 노란색, 나머지는 livery 1)
static func _paint_body(k: MeshKit, taxi: bool, rough: float = 0.28, metal: float = 0.14, grime: float = 0.12, shade: float = 1.0) -> void:
	if taxi:
		k.paint(Color("#d89412").darkened(1.0 - shade), rough, 0.05, grime)
	else:
		k.livery(1, rough, metal, grime, shade)


# 차량 유리(깊은 청흑색 광택 유리 — 건물 창문 격자 분할 없이 매끄럽게 반사)
static func _car_glass(k: MeshKit) -> void:
	k.paint(Color("#0d1720"), 0.14, 0.28, 0.0)


# 타이어 고무(지면 흙먼지 과다 혼합을 줄여 짙은 검정 고무 질감 유지)
static func _tire_rubber(k: MeshKit) -> void:
	k.paint(Color("#121316"), 0.84, 0.0, 0.12)


# ===== 바퀴와 바퀴집 =====

# 시대별 자동차 바퀴. style: "1950", "1975", "2000", "2020", "ev"
static func _car_wheel(k: MeshKit, side: float, x_outer: float, z: float, r: float, w: float, style: String) -> void:
	var s: float = signf(side)
	var cx: float = s * (x_outer - w * 0.5)
	if k.lod >= 2:
		_tire_rubber(k)
		k.box(Vector3(w, r * 1.92, r * 1.92), Vector3(cx, r, z), 0.0)
		return
	var seg_n: int = 14 if k.lod == 0 else 7
	var rim_r: float = r * (0.50 if style == "1950" else (0.56 if style == "1975" else (0.63 if style == "2000" else 0.68)))
	var hw: float = w * 0.5
	var t_prof: Array = [
		[cx - hw * 0.88, rim_r - 0.006],
		[cx - hw * 1.02, rim_r + (r - rim_r) * 0.52],
		[cx - hw * 0.68, r],
		[cx + hw * 0.68, r],
		[cx + hw * 1.02, rim_r + (r - rim_r) * 0.52],
		[cx + hw * 0.88, rim_r - 0.006],
	]
	if k.lod == 1:
		t_prof = [
			[cx - hw * 0.92, rim_r],
			[cx - hw * 0.72, r],
			[cx + hw * 0.72, r],
			[cx + hw * 0.92, rim_r],
		]
	_tire_rubber(k)
	k.lathe(t_prof, Vector3(0, r, z), "x", seg_n, 0.72, false)

	var rim_out: float = s * (x_outer - 0.010)
	var rim_in: float = s * (x_outer - w + 0.03)
	var dish_x: float = rim_out - s * 0.046
	if style == "1950" and k.lod == 0:
		# 화이트월 링: 림 바깥쪽(x_outer - 0.015)에 놓아 안쪽 림 디시와 크롬 허브캡이 앞으로 또렷이 드러나게 한다
		k.paint(Color("#eae6dc"), 0.55, 0.0, 0.08)
		k.cyl(rim_r + (r - rim_r) * 0.36, 0.008, Vector3(s * (x_outer - 0.014), r, z), "x", seg_n)

	if style == "2020":
		k.paint(Color("#22262d"), 0.24, 0.68, 0.10)
	elif style == "ev":
		k.paint(Color("#1c2028"), 0.22, 0.55, 0.06)
	elif style == "1950":
		k.livery(1, 0.30, 0.15, 0.12, 0.95)
	else:
		k.paint(Color("#bcc2c8"), 0.28, 0.84, 0.14)
	var r_prof: Array = [
		[rim_in, rim_r * 0.94],
		[rim_out, rim_r * 0.96],
		[dish_x, rim_r * 0.74],
		[dish_x + s * 0.010, rim_r * 0.22],
	]
	if k.lod == 1:
		r_prof = [[rim_in, rim_r * 0.94], [rim_out, rim_r * 0.94]]
	if s < 0.0:
		r_prof.reverse()
	k.lathe(r_prof, Vector3(0, r, z), "x", seg_n, 0.55, true)

	if k.lod > 0:
		return

	# 시대별 허브캡·스포크 세부
	if style == "1950":
		k.bright_steel()
		var cap: Array = [
			[rim_out - s * 0.008, rim_r * 0.64],
			[rim_out + s * 0.018, rim_r * 0.48],
			[rim_out + s * 0.034, 0.006],
		]
		if s < 0.0:
			cap.reverse()
		k.lathe(cap, Vector3(0, r, z), "x", 10, 0.85, false)
	elif style == "1975":
		k.bright_steel()
		k.cyl(rim_r * 0.40, 0.028, Vector3(dish_x + s * 0.020, r, z), "x", 10)
		k.iron()
		for i: int in range(5):
			var a: float = TAU * float(i) / 5.0
			k.box(Vector3(0.020, 0.020, 0.020), Vector3(dish_x + s * 0.018, r + cos(a) * rim_r * 0.58, z + sin(a) * rim_r * 0.58), 0.0)
	elif style == "2000":
		k.bright_steel()
		k.cyl(rim_r * 0.24, 0.030, Vector3(dish_x + s * 0.022, r, z), "x", 10)
		k.paint(Color("#cfd5dc"), 0.22, 0.88, 0.10)
		for i: int in range(5):
			var a: float = TAU * float(i) / 5.0
			var p0 := Vector3(dish_x + s * 0.020, r + cos(a) * rim_r * 0.20, z + sin(a) * rim_r * 0.20)
			var p1 := Vector3(rim_out - s * 0.015, r + cos(a) * rim_r * 0.86, z + sin(a) * rim_r * 0.86)
			_strut(k, p0, p1, 0.018, rim_r * 0.16)
	elif style == "2020":
		k.bright_steel()
		k.cyl(rim_r * 0.22, 0.028, Vector3(rim_out - s * 0.022, r, z), "x", 10)
		k.paint(Color("#d4dae0"), 0.18, 0.92, 0.08)
		for i: int in range(5):
			var a: float = TAU * float(i) / 5.0
			for da: float in [-0.15, 0.15]:
				var p0 := Vector3(dish_x + s * 0.022, r + cos(a) * rim_r * 0.18, z + sin(a) * rim_r * 0.18)
				var p1 := Vector3(rim_out - s * 0.012, r + cos(a + da) * rim_r * 0.88, z + sin(a + da) * rim_r * 0.88)
				_strut(k, p0, p1, 0.014, rim_r * 0.085)
	else:
		k.bright_steel()
		k.cyl(rim_r * 0.24, 0.024, Vector3(rim_out - s * 0.018, r, z), "x", 10)
		k.paint(Color("#c8d0d8"), 0.20, 0.86, 0.08)
		for i: int in range(4):
			var a: float = TAU * float(i) / 4.0
			var p0 := Vector3(rim_out - s * 0.020, r + cos(a) * rim_r * 0.20, z + sin(a) * rim_r * 0.20)
			var p1 := Vector3(rim_out - s * 0.010, r + cos(a + 0.28) * rim_r * 0.86, z + sin(a + 0.28) * rim_r * 0.86)
			_strut(k, p0, p1, 0.015, rim_r * 0.22)


# 어두운 바퀴집 내벽 + 틈새 없는 아치 스팬드럴 + 휠아치 립 몰딩
static func _wheel_well(k: MeshKit, side: float, x_out: float, z_ax: float, arch_r: float, y_center: float, y_sill: float, y_top: float, depth: float, taxi: bool, lip_mode: String = "chrome") -> void:
	var s: float = signf(side)
	var steps: int = 10 if k.lod == 0 else 4
	var x_in: float = x_out - depth
	var a_min: float = asin(clampf((y_sill - y_center) / arch_r, -0.5, 0.25))
	var a_max: float = PI - a_min
	var z_span: float = cos(a_min) * arch_r

	# 1. 어두운 바퀴집 내벽 + 뒤판(바퀴 뒤로 빈 틈이 보이지 않게)
	k.paint(Color("#0a0b0e"), 0.94, 0.0, 0.55)
	var in_pts: Array = []
	var out_pts: Array = []
	for i: int in range(steps + 1):
		var a: float = lerpf(a_min, a_max, float(i) / float(steps))
		var py: float = y_center + sin(a) * arch_r
		var pz: float = z_ax - cos(a) * arch_r
		in_pts.append(Vector3(s * x_in, py, pz))
		out_pts.append(Vector3(s * x_out, py, pz))
	for i: int in range(steps):
		var mid: Vector3 = (in_pts[i] + in_pts[i + 1]) * 0.5
		var to_c: Vector3 = (Vector3(s * x_in, y_center, z_ax) - mid).normalized()
		_quad_out(k, in_pts[i], in_pts[i + 1], out_pts[i + 1], out_pts[i], to_c)
	var c_in := Vector3(s * x_in, y_center, z_ax)
	for i: int in range(steps):
		var p0: Vector3 = in_pts[i]
		var p1: Vector3 = in_pts[i + 1]
		if (p1 - c_in).cross(p0 - c_in).dot(Vector3(s, 0, 0)) < 0.0:
			k.tri(c_in, p1, p0)
		else:
			k.tri(c_in, p0, p1)

	# 2. 아치 위쪽 차체 옆판(각 아치 꼭짓점에서 y_top까지 수직으로 막고, 양끝을 0.04m 겹쳐 틈새 원천 차단)
	_paint_body(k, taxi)
	for i: int in range(steps):
		var p0: Vector3 = out_pts[i]
		var p1: Vector3 = out_pts[i + 1]
		_quad_out(k, p0, p1, Vector3(s * x_out, y_top, p1.z), Vector3(s * x_out, y_top, p0.z), Vector3(s, 0, 0))
	var z_l: float = z_ax - z_span - 0.04
	var z_r: float = z_ax + z_span + 0.04
	_quad_out(k, Vector3(s * x_out, y_sill, z_l), out_pts[0], Vector3(s * x_out, y_top, out_pts[0].z), Vector3(s * x_out, y_top, z_l), Vector3(s, 0, 0))
	_quad_out(k, out_pts[steps], Vector3(s * x_out, y_sill, z_r), Vector3(s * x_out, y_top, z_r), Vector3(s * x_out, y_top, out_pts[steps].z), Vector3(s, 0, 0))

	# 3. 휠아치 립 몰딩(lod 0 전용)
	if k.lod > 0 or lip_mode == "none":
		return
	var lip_out: float = 0.018 if lip_mode != "cladding" else 0.038
	var lip_t: float = 0.024 if lip_mode != "cladding" else 0.052
	if lip_mode == "chrome":
		k.bright_steel()
	elif lip_mode == "cladding":
		k.paint(Color("#1c1e22"), 0.78, 0.05, 0.30)
	else:
		_paint_body(k, taxi, 0.28, 0.14, 0.12, 0.96)
	var r_a: Array = []
	var r_b: Array = []
	var r_c: Array = []
	for i: int in range(steps + 1):
		var a: float = lerpf(a_min, a_max, float(i) / float(steps))
		var ca: float = cos(a)
		var sa: float = sin(a)
		r_a.append(Vector3(s * x_out, y_center + sa * arch_r, z_ax - ca * arch_r))
		r_b.append(Vector3(s * (x_out + lip_out), y_center + sa * (arch_r + 0.006), z_ax - ca * (arch_r + 0.006)))
		r_c.append(Vector3(s * x_out, y_center + sa * (arch_r + lip_t), z_ax - ca * (arch_r + lip_t)))
	for i: int in range(steps):
		var am: float = lerpf(a_min, a_max, (float(i) + 0.5) / float(steps))
		var rad := Vector3(0, sin(am), -cos(am))
		_quad_out(k, r_a[i], r_a[i + 1], r_b[i + 1], r_b[i], -rad + Vector3(s * 0.3, 0, 0))
		_quad_out(k, r_b[i], r_b[i + 1], r_c[i + 1], r_c[i], rad + Vector3(s * 0.6, 0, 0))


# ===== 차체 단면 로프트 도우미 =====

# 하부 차체 구간(바퀴집 앞·가운데·뒤): [z, w_bot, w_mid, w_top, y_bot, y_mid, y_top]
static func _lower_loft(k: MeshKit, stations: Array) -> void:
	var rings: Array = []
	for st: Array in stations:
		var z: float = st[0]
		var wb: float = st[1]
		var wm: float = st[2]
		var wt: float = st[3]
		var yb: float = st[4]
		var ym: float = st[5]
		var yt: float = st[6]
		rings.append([
			Vector3(-wb * 0.90, yb, z),
			Vector3(wb * 0.90, yb, z),
			Vector3(wb, yb + 0.04, z),
			Vector3(wm, ym, z),
			Vector3(wt, yt, z),
			Vector3(-wt, yt, z),
			Vector3(-wm, ym, z),
			Vector3(-wb, yb + 0.04, z),
		])
	k.loft(rings, true, true, true, 0.58)


# 상부 차체(펜더 어깨~보닛/트렁크 윗면, 둥근 크라운 포함): [z, w_base, w_shoulder, w_top, y_base, y_shoulder, y_edge, y_crown]
static func _upper_loft(k: MeshKit, stations: Array) -> void:
	var rings: Array = []
	for st: Array in stations:
		var z: float = st[0]
		var wb: float = st[1]
		var ws: float = st[2]
		var wt: float = st[3]
		var yb: float = st[4]
		var ys: float = st[5]
		var ye: float = st[6]
		var yc: float = st[7]
		rings.append([
			Vector3(-wb, yb, z),
			Vector3(wb, yb, z),
			Vector3(ws, ys, z),
			Vector3(wt, ye, z),
			Vector3(wt * 0.48, lerpf(ye, yc, 0.72), z),
			Vector3(0.0, yc, z),
			Vector3(-wt * 0.48, lerpf(ye, yc, 0.72), z),
			Vector3(-wt, ye, z),
			Vector3(-ws, ys, z),
		])
	k.loft(rings, true, true, true, 0.52)


# 곡면 그린하우스 유리(창틀 안쪽으로 오목하게 들어간 덩어리): [z, hw_bot, hw_top, y_bot, y_top]
static func _glass_loft(k: MeshKit, stations: Array) -> void:
	var rings: Array = []
	for st: Array in stations:
		var z: float = st[0]
		var wb: float = st[1]
		var wt: float = st[2]
		var yb: float = st[3]
		var yt: float = st[4]
		var ym: float = lerpf(yb, yt, 0.52)
		var wm: float = lerpf(wb, wt, 0.42)
		rings.append([
			Vector3(-wb, yb, z),
			Vector3(wb, yb, z),
			Vector3(wm, ym, z),
			Vector3(wt, yt, z),
			Vector3(0.0, yt + 0.015, z),
			Vector3(-wt, yt, z),
			Vector3(-wm, ym, z),
		])
	k.loft(rings, true, true, true, 0.45)


# 곡면 지붕 판: [z, hw, y_edge, y_crown]
static func _roof_loft(k: MeshKit, stations: Array, thickness: float = 0.044) -> void:
	var rings: Array = []
	for st: Array in stations:
		var z: float = st[0]
		var hw: float = st[1]
		var ye: float = st[2]
		var yc: float = st[3]
		var yb: float = ye - thickness
		rings.append([
			Vector3(-hw * 0.96, yb, z),
			Vector3(hw * 0.96, yb, z),
			Vector3(hw, ye - 0.008, z),
			Vector3(hw * 0.65, lerpf(ye, yc, 0.72), z),
			Vector3(0.0, yc, z),
			Vector3(-hw * 0.65, lerpf(ye, yc, 0.72), z),
			Vector3(-hw, ye - 0.008, z),
		])
	k.loft(rings, true, true, true, 0.55)


# 곡면 범퍼(크롬/고무/차체색)
static func _bumper_bar(k: MeshKit, z_tip: float, dir: float, hw: float, y: float, h: float, depth: float, wrap: float, chrome: bool, rubber_strip: bool, overriders: bool) -> void:
	if k.lod >= 2:
		return
	if k.lod == 1:
		if chrome:
			k.bright_steel()
		else:
			k.paint(Color("#22252b"), 0.55, 0.1, 0.22)
		k.box(Vector3(hw * 2.02, h, depth * 1.8), Vector3(0, y, z_tip), 0.0)
		return
	var z_w: float = z_tip - dir * wrap
	var z_m: float = z_tip - dir * (wrap * 0.16)
	var pts: Array = [
		Vector3(-hw - 0.012, y, z_w),
		Vector3(-hw - 0.008, y, z_m),
		Vector3(-hw * 0.74, y, z_tip),
		Vector3(0.0, y, z_tip + dir * 0.032),
		Vector3(hw * 0.74, y, z_tip),
		Vector3(hw + 0.008, y, z_m),
		Vector3(hw + 0.012, y, z_w),
	]
	if chrome:
		k.bright_steel()
	else:
		k.paint(Color("#22252b"), 0.55, 0.1, 0.22)
	var hh: float = h * 0.5
	var rings: Array = []
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[maxi(0, i - 1)]
		var next: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var tang: Vector3 = (next - prev).normalized()
		var out_v: Vector3 = tang.cross(Vector3.UP).normalized()
		if out_v.dot(Vector3(p.x, 0.0, dir * 2.0)) < 0.0:
			out_v = -out_v
		rings.append([
			p + Vector3(0, -hh, 0) - out_v * (depth * 0.35),
			p + Vector3(0, -hh * 0.65, 0) + out_v * depth,
			p + Vector3(0, hh * 0.65, 0) + out_v * depth,
			p + Vector3(0, hh, 0) - out_v * (depth * 0.35),
			p + Vector3(0, hh * 0.6, 0) - out_v * (depth * 0.65),
			p + Vector3(0, -hh * 0.6, 0) - out_v * (depth * 0.65),
		])
	k.loft(rings, true, true, true, 0.6)
	if rubber_strip and k.lod == 0:
		_tire_rubber(k)
		k.box(Vector3(hw * 1.54, h * 0.34, 0.028), Vector3(0, y, z_tip + dir * (depth + 0.010)), 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.032, h * 0.90, wrap * 0.58), Vector3(s * (hw + 0.012), y, z_tip - dir * (wrap * 0.55)), 0.0)
	if overriders and k.lod == 0:
		k.bright_steel()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.052, h * 1.45, 0.072), Vector3(s * hw * 0.42, y + 0.01, z_tip + dir * (depth * 0.92)), 0.0)
			if rubber_strip:
				_tire_rubber(k)
				k.box(Vector3(0.042, h * 1.24, 0.022), Vector3(s * hw * 0.42, y + 0.01, z_tip + dir * (depth * 0.92 + 0.038)), 0.0)
				k.bright_steel()


# 빈 번호판(글자 없음)
static func _license_plate(k: MeshKit, pos: Vector3, facing_z: float, w: float = 0.38, h: float = 0.115) -> void:
	if k.lod > 0:
		return
	k.paint(Color("#191b1e"), 0.55, 0.1, 0.2)
	k.box(Vector3(w + 0.024, h + 0.020, 0.016), pos, 0.0)
	k.paint(Color("#eeeae0"), 0.35, 0.0, 0.08)
	k.box(Vector3(w, h, 0.010), pos + Vector3(0, 0, facing_z * 0.008), 0.0)


# 문 이음선(얇은 어두운 틈) + 손잡이
static func _door_seams_and_handles(k: MeshKit, hw: float, y_sill: float, y_belt: float, z_front_door: float, z_mid: float, z_rear_door: float, y_handle: float, chrome_trim: bool, taxi: bool) -> void:
	if k.lod > 0:
		return
	var seam_h: float = y_belt - y_sill - 0.06
	var seam_y: float = (y_belt + y_sill) * 0.5
	k.paint(Color("#14161a"), 0.85, 0.0, 0.3)
	for s: float in [-1.0, 1.0]:
		var sx: float = s * (hw + 0.003)
		for zd: float in [z_front_door, z_mid, z_rear_door]:
			k.box(Vector3(0.008, seam_h, 0.010), Vector3(sx, seam_y, zd), 0.0)
		k.box(Vector3(0.008, 0.010, z_rear_door - z_front_door), Vector3(sx, y_sill + 0.055, (z_front_door + z_rear_door) * 0.5), 0.0)
	if chrome_trim:
		k.bright_steel()
	else:
		_paint_body(k, taxi, 0.28, 0.14, 0.12, 0.94)
	for s: float in [-1.0, 1.0]:
		for zh: float in [z_mid - 0.14, z_rear_door - 0.14]:
			k.box(Vector3(0.028, 0.026, 0.125), Vector3(s * (hw + 0.012), y_handle, zh), 0.0)


# 사이드 미러 한 쌍
static func _side_mirrors(k: MeshKit, x_mount: float, y_mount: float, z_mount: float, chrome: bool, taxi: bool, round_mirror: bool = false) -> void:
	if k.lod > 0:
		return
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * x_mount, y_mount, z_mount)
		var tip := Vector3(s * (x_mount + 0.120), y_mount + 0.052, z_mount + 0.022)
		if chrome:
			k.bright_steel()
		else:
			k.paint(Color("#1c1e22"), 0.45, 0.1, 0.15)
		_strut(k, base, tip, 0.020, 0.030)
		if chrome:
			k.bright_steel()
		else:
			_paint_body(k, taxi)
		if round_mirror:
			k.cyl(0.052, 0.038, tip, "z", 8)
		else:
			k.box(Vector3(0.120, 0.078, 0.060), tip + Vector3(s * 0.02, 0.01, 0.0), 0.0)
		k.bright_steel()
		k.box(Vector3(0.092, 0.058, 0.008), tip + Vector3(s * 0.02, 0.01, 0.030), 0.0)


# 앞유리 와이퍼 한 쌍
static func _wipers(k: MeshKit, z_base: float, y_base: float, z_top: float, y_top: float, x_list: Array) -> void:
	if k.lod > 0:
		return
	k.paint(Color("#15171b"), 0.5, 0.2, 0.15)
	var dz: float = z_top - z_base
	var dy: float = y_top - y_base
	for x0: float in x_list:
		var p0 := Vector3(x0, y_base, z_base)
		var p1 := Vector3(x0 + 0.28, y_base + dy * 0.20, z_base + dz * 0.20 - 0.010)
		_strut(k, p0, p1, 0.014, 0.012)


# =========================================================================
# car_1950 : 1950년대 둥근 곡선 폰툰 세단 (4.70m)
# =========================================================================
static func _car_1950(k: MeshKit) -> void:
	var hw: float = 0.91
	var z_f: float = -2.34
	var z_r: float = 2.36
	var ax_f: float = -1.42
	var ax_r: float = 1.34
	var wheel_r: float = 0.32
	var arch_r: float = 0.365
	var y_sill: float = 0.23
	var y_arch_top: float = 0.71
	var y_belt: float = 0.96
	var y_roof: float = 1.53

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.015, z_ax, wheel_r, 0.19, "1950")

	if k.lod >= 2:
		k.livery(1, 0.28, 0.12, 0.12)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.72, hw * 0.80, hw * 0.62, y_sill + 0.08, 0.62, 0.86],
			[-1.02, hw, hw * 1.02, hw * 0.86, y_sill, 0.68, 0.96],
			[1.48, hw, hw * 1.02, hw * 0.84, y_sill, 0.68, 0.92],
			[z_r, hw * 0.74, hw * 0.80, hw * 0.66, y_sill + 0.10, 0.60, 0.82],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.65)
		k.livery(1, 0.28, 0.12, 0.12)
		k.box(Vector3(1.26, 0.12, 1.18), Vector3(0, y_roof - 0.04, 0.22), 0.0)
		_car_glass(k)
		k.box(Vector3(1.38, 0.48, 1.92), Vector3(0, 1.20, 0.22), 0.0)
		return

	# 하부 섀시 + 배기관
	k.iron()
	k.box(Vector3(1.28, 0.12, 4.18), Vector3(0, y_sill + 0.05, 0.0), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.cyl(0.032, 0.48, Vector3(0.46, y_sill + 0.02, z_r - 0.14), "z", 7)

	# 바퀴집 4개 + 아치 스팬드럴(1950년형 특유의 부드러운 크롬 아치 몰딩)
	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.24, false, "chrome")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.24, false, "chrome")

	# 하부 차체(볼록한 1950년대 곡면)
	k.livery(1, 0.26, 0.12, 0.12)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f,        hw * 0.64, hw * 0.72, hw * 0.74, y_sill + 0.10, 0.48, y_arch_top],
			[z_f + 0.24, hw * 0.88, hw * 0.96, hw * 0.96, y_sill + 0.03, 0.48, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.02, hw,        y_sill,        0.48, y_arch_top],
		])
		_lower_loft(k, [
			[fa1 + 0.01, hw * 0.94, hw * 1.02, hw, y_sill, 0.48, y_arch_top],
			[0.0,        hw * 0.94, hw * 1.03, hw, y_sill, 0.48, y_arch_top],
			[ra0 - 0.01, hw * 0.94, hw * 1.02, hw, y_sill, 0.48, y_arch_top],
		])
		_lower_loft(k, [
			[ra1 + 0.01, hw * 0.94, hw * 1.02, hw,        y_sill,        0.48, y_arch_top],
			[z_r - 0.22, hw * 0.88, hw * 0.95, hw * 0.95, y_sill + 0.04, 0.50, y_arch_top],
			[z_r,        hw * 0.66, hw * 0.74, hw * 0.76, y_sill + 0.11, 0.52, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.70, hw * 0.78, hw * 0.78, y_sill + 0.08, 0.48, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.48, y_arch_top]])
		_lower_loft(k, [[fa1, hw * 0.94, hw, hw, y_sill, 0.48, y_arch_top], [ra0, hw * 0.94, hw, hw, y_sill, 0.48, y_arch_top]])
		_lower_loft(k, [[ra1, hw * 0.94, hw, hw, y_sill, 0.48, y_arch_top], [z_r, hw * 0.70, hw * 0.78, hw * 0.78, y_sill + 0.10, 0.50, y_arch_top]])

	# 상부 차체(높게 솟은 둥근 보닛 크라운 + 완만하게 떨어지는 1950년대 둥근 트렁크)
	var up_st: Array = [
		[z_f - 0.02, hw * 0.72, hw * 0.72, hw * 0.58, y_arch_top - 0.01, 0.78, 0.84, 0.90],
		[z_f + 0.22, hw * 0.95, hw * 0.94, hw * 0.80, y_arch_top - 0.01, 0.84, 0.91, 1.00],
		[-1.50,      hw,        hw * 0.98, hw * 0.86, y_arch_top - 0.01, 0.87, 0.95, 1.03],
		[-0.88,      hw,        hw * 0.98, hw * 0.88, y_arch_top - 0.01, 0.88, 0.96, 1.01],
		[0.24,       hw,        hw * 0.98, hw * 0.88, y_arch_top - 0.01, 0.87, 0.95, 0.99],
		[1.46,       hw,        hw * 0.98, hw * 0.86, y_arch_top - 0.01, 0.86, 0.93, 0.97],
		[z_r - 0.26, hw * 0.95, hw * 0.93, hw * 0.80, y_arch_top - 0.01, 0.83, 0.88, 0.91],
		[z_r + 0.02, hw * 0.74, hw * 0.74, hw * 0.62, y_arch_top - 0.01, 0.77, 0.81, 0.84],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[3], up_st[5], up_st[7]]
	_upper_loft(k, up_st)

	# 1950 특징: 완만한 좌우 리어 테일핀 능선 + 보닛 중앙 크롬 장식
	if k.lod == 0:
		k.livery(1, 0.26, 0.12, 0.12, 1.02)
		for s: float in [-1.0, 1.0]:
			k.loft([
				[Vector3(s * 0.74, 0.90, 1.38), Vector3(s * 0.83, 0.90, 1.38), Vector3(s * 0.80, 0.95, 1.38), Vector3(s * 0.76, 0.95, 1.38)],
				[Vector3(s * 0.68, 0.81, 2.28), Vector3(s * 0.78, 0.81, 2.28), Vector3(s * 0.75, 0.92, 2.28), Vector3(s * 0.71, 0.92, 2.28)],
			], true, true, true, 0.4)
		k.bright_steel()
		_strut(k, Vector3(0, 0.92, z_f + 0.08), Vector3(0, 1.03, -1.62), 0.032, 0.024)
		k.cyl(0.024, 0.16, Vector3(0, 0.97, z_f + 0.26), "z", 8)

	# 둥근 1950년대 캐빈(돔형 지붕 + 둥근 앞뒤 유리)
	var z_ws_b: float = -0.84
	var z_ws_t: float = -0.34
	var z_rw_t: float = 0.82
	var z_rw_b: float = 1.46
	var w_gb: float = 0.77
	var w_gt: float = 0.62
	var y_gb: float = 0.95
	var y_gt: float = 1.44

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.84, w_gb * 0.84, y_gb, y_gb + 0.02],
		[z_ws_b + 0.14, w_gb,        w_gb * 0.94, y_gb, y_gb + 0.14],
		[z_ws_t,        w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_t,        w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_b - 0.18, w_gb,        w_gb * 0.94, y_gb, y_gb + 0.16],
		[z_rw_b,        w_gb * 0.84, w_gb * 0.84, y_gb, y_gb + 0.02],
	])

	# 투톤 느낌의 밝은 크림 지붕(livery 2) 또는 차체색 둥근 돔 지붕
	k.livery(1, 0.26, 0.12, 0.12)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.90, y_gt,        y_roof - 0.03],
		[z_ws_t + 0.14, w_gt + 0.02, y_gt + 0.02, y_roof + 0.02],
		[0.24,          w_gt + 0.03, y_gt + 0.03, y_roof + 0.045],
		[z_rw_t - 0.12, w_gt + 0.02, y_gt + 0.02, y_roof + 0.01],
		[z_rw_t + 0.05, w_gt * 0.90, y_gt,        y_roof - 0.03],
	], 0.052)

	# A / B / C 필러 + 1950년형 앞유리 중앙 분할 바
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.26, 0.12, 0.12)
		_pillar_loft(k, s, w_gb + 0.015, y_gb, z_ws_b + 0.02, z_ws_b + 0.09, w_gt + 0.015, y_gt + 0.005, z_ws_t - 0.01, z_ws_t + 0.06, 0.048)
		_pillar_loft(k, s, w_gb + 0.012, y_gb, 0.14, 0.22, w_gt + 0.015, y_gt + 0.005, 0.14, 0.22, 0.042)
		_pillar_loft(k, s, w_gb + 0.015, y_gb, z_rw_b - 0.30, z_rw_b - 0.02, w_gt + 0.016, y_gt + 0.005, z_rw_t - 0.22, z_rw_t + 0.02, 0.056)

	if k.lod == 0:
		k.bright_steel()
		# 앞유리 중앙 분할 크롬 바 + 창틀 크롬 몰딩
		_strut(k, Vector3(0, y_gb + 0.02, z_ws_b - 0.005), Vector3(0, y_gt + 0.01, z_ws_t - 0.012), 0.022, 0.020)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.020, 0.020, z_rw_b - z_ws_b - 0.12), Vector3(s * (w_gb + 0.018), y_gb + 0.014, (z_ws_b + z_rw_b) * 0.5), 0.0)
			# 1950 클래식 측면 크롬 창살(스피어) 몰딩
			k.box(Vector3(0.022, 0.030, 3.65), Vector3(s * (hw + 0.010), 0.77, 0.02), 0.0)
			k.box(Vector3(0.018, 0.026, 1.88), Vector3(s * (hw * 0.96), y_sill + 0.038, -0.02), 0.0)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.02, z_ws_t, y_gt, [-0.42, 0.10])

	_door_seams_and_handles(k, hw, y_sill, y_belt - 0.04, -0.78, 0.18, 1.06, 0.83, true, false)
	_side_mirrors(k, hw - 0.05, 0.93, -0.66, true, false, true)

	# 1950 앞면: 둥근 크롬 후드형 원형 전조등 + 타원 크롬 이빨 그릴 + 굵은 크롬 범퍼
	for s: float in [-1.0, 1.0]:
		var hx: float = s * 0.64
		if k.lod == 0:
			k.livery(1, 0.26, 0.12, 0.12)
			k.cyl(0.118, 0.20, Vector3(hx, 0.76, z_f + 0.08), "z", 12)
			k.bright_steel()
			k.cyl(0.112, 0.06, Vector3(hx, 0.76, z_f - 0.03), "z", 12)
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.095, 0.024, Vector3(hx, 0.76, z_f - 0.056), "z", 12)
			# 하단 작은 원형 차폭/방향지시등
			k.bright_steel()
			k.cyl(0.045, 0.03, Vector3(hx * 0.90, 0.56, z_f - 0.02), "z", 8)
			k.glow(Color("#d87810"), 0.14, false)
			k.cyl(0.034, 0.016, Vector3(hx * 0.90, 0.56, z_f - 0.036), "z", 8)
		else:
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.095, 0.03, Vector3(hx, 0.76, z_f - 0.04), "z", 8)

	# 1950 그릴(어두운 타원 배경 + 굵은 수평 크롬 바 + 세로 크롬 치아)
	k.paint(Color("#121316"), 0.85, 0.2, 0.35)
	k.box(Vector3(0.96, 0.24, 0.05), Vector3(0, 0.58, z_f - 0.012), 0.0)
	k.bright_steel()
	k.box(Vector3(1.04, 0.036, 0.075), Vector3(0, 0.58, z_f - 0.028), 0.0)
	if k.lod == 0:
		k.box(Vector3(1.00, 0.026, 0.065), Vector3(0, 0.70, z_f - 0.018), 0.0)
		k.box(Vector3(1.00, 0.026, 0.065), Vector3(0, 0.46, z_f - 0.018), 0.0)
		for tx: float in [-0.36, -0.18, 0.0, 0.18, 0.36]:
			k.box(Vector3(0.030, 0.21, 0.055), Vector3(tx, 0.58, z_f - 0.032), 0.0)

	# 1950 뒤 테일핀 끝 세로 크롬 후미등 + 트렁크 손잡이
	for s: float in [-1.0, 1.0]:
		if k.lod == 0:
			k.bright_steel()
			k.cyl(0.052, 0.12, Vector3(s * 0.73, 0.83, z_r - 0.01), "z", 10)
			k.glow(Color("#c40909"), 0.26, false)
			k.cyl(0.040, 0.035, Vector3(s * 0.73, 0.83, z_r + 0.048), "z", 10)
			k.cyl(0.036, 0.030, Vector3(s * 0.73, 0.73, z_r + 0.032), "z", 8)
		else:
			k.glow(Color("#c40909"), 0.26, false)
			k.box(Vector3(0.10, 0.18, 0.04), Vector3(s * 0.73, 0.79, z_r + 0.02), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.box(Vector3(0.22, 0.032, 0.04), Vector3(0, 0.66, z_r + 0.016), 0.0)

	_bumper_bar(k, z_f - 0.10, -1.0, hw * 0.94, 0.38, 0.145, 0.056, 0.38, true, false, true)
	_bumper_bar(k, z_r + 0.10, 1.0, hw * 0.94, 0.39, 0.145, 0.056, 0.36, true, false, true)
	_license_plate(k, Vector3(0, 0.34, z_f - 0.155), -1.0)
	_license_plate(k, Vector3(0, 0.56, z_r + 0.022), 1.0)


# =========================================================================
# car_1950_van : 1950년대 둥근 캡오버 배달 밴 (4.56m)
# =========================================================================
static func _car_1950_van(k: MeshKit) -> void:
	var hw: float = 0.91
	var z_f: float = -2.28
	var z_r: float = 2.28
	var ax_f: float = -1.32
	var ax_r: float = 1.32
	var wheel_r: float = 0.33
	var arch_r: float = 0.38
	var y_sill: float = 0.25
	var y_arch_top: float = 0.74
	var y_belt: float = 1.18
	var y_roof: float = 1.98

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.015, z_ax, wheel_r, 0.20, "1950")

	if k.lod >= 2:
		k.livery(1, 0.30, 0.08, 0.16)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.78, hw * 0.88, hw * 0.72, y_sill + 0.06, 1.10, 1.82],
			[-1.65, hw, hw, hw * 0.84, y_sill, 1.18, y_roof],
			[1.85, hw, hw, hw * 0.84, y_sill, 1.18, y_roof],
			[z_r, hw * 0.82, hw * 0.88, hw * 0.76, y_sill + 0.06, 1.14, 1.88],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.65)
		_car_glass(k)
		k.box(Vector3(1.56, 0.48, 0.92), Vector3(0, 1.46, -1.78), 0.0)
		return

	k.iron()
	k.box(Vector3(1.30, 0.14, 4.10), Vector3(0, y_sill + 0.06, 0.0), 0.0)
	if k.lod == 0:
		k.steel()
		k.cyl(0.032, 0.50, Vector3(0.48, y_sill + 0.02, z_r - 0.15), "z", 7)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, false, "body")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, false, "body")

	# 하부 차체
	k.livery(1, 0.28, 0.08, 0.16)
	_lower_loft(k, [
		[z_f,        hw * 0.72, hw * 0.80, hw * 0.82, y_sill + 0.08, 0.50, y_arch_top],
		[z_f + 0.20, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.02, 0.50, y_arch_top],
		[fa0 - 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.50, y_arch_top],
	])
	_lower_loft(k, [
		[fa1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.50, y_arch_top],
		[ra0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.50, y_arch_top],
	])
	_lower_loft(k, [
		[ra1 + 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.50, y_arch_top],
		[z_r - 0.18, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.03, 0.50, y_arch_top],
		[z_r,        hw * 0.76, hw * 0.84, hw * 0.84, y_sill + 0.08, 0.52, y_arch_top],
	])

	# 중부 차체(y_arch_top ~ y_belt, 둥근 캡오버 앞코)
	_upper_loft(k, [
		[z_f - 0.04, hw * 0.74, hw * 0.74, hw * 0.68, y_arch_top - 0.01, 0.96, 1.12, 1.15],
		[z_f + 0.18, hw * 0.96, hw * 0.95, hw * 0.88, y_arch_top - 0.01, 1.00, 1.17, 1.19],
		[-1.00,      hw,        hw * 0.99, hw * 0.94, y_arch_top - 0.01, 1.00, 1.18, 1.20],
		[1.90,       hw,        hw * 0.99, hw * 0.94, y_arch_top - 0.01, 1.00, 1.18, 1.20],
		[z_r - 0.16, hw * 0.96, hw * 0.95, hw * 0.88, y_arch_top - 0.01, 1.00, 1.17, 1.19],
		[z_r,        hw * 0.80, hw * 0.80, hw * 0.74, y_arch_top - 0.01, 0.98, 1.15, 1.17],
	])

	# 화물칸 상부 본체(z = -0.92 ~ z_r, 둥근 1950 밴 지붕까지 일체형)
	k.livery(1, 0.28, 0.08, 0.16)
	_upper_loft(k, [
		[-0.92,      hw * 0.94, hw * 0.89, hw * 0.74, y_belt - 0.02, 1.66, 1.88, y_roof],
		[1.96,       hw * 0.94, hw * 0.89, hw * 0.74, y_belt - 0.02, 1.66, 1.88, y_roof],
		[z_r - 0.14, hw * 0.90, hw * 0.85, hw * 0.70, y_belt - 0.02, 1.64, 1.85, y_roof - 0.03],
		[z_r,        hw * 0.78, hw * 0.74, hw * 0.62, y_belt - 0.02, 1.62, 1.81, y_roof - 0.08],
	])

	# 앞 운전석 그린하우스(살짝 경사진 2분할 앞유리 + 운전석 옆창 + 둥근 지붕 이마)
	var z_ws_b: float = z_f + 0.05
	var z_ws_t: float = z_f + 0.36
	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        hw * 0.76, hw * 0.76, y_belt - 0.01, y_belt + 0.02],
		[z_ws_t,        hw * 0.89, hw * 0.78, y_belt - 0.01, 1.78],
		[-0.90,         hw * 0.89, hw * 0.78, y_belt - 0.01, 1.78],
	])
	# 앞 지붕 돔 덮개(화물칸 지붕과 매끄럽게 이어짐)
	k.livery(1, 0.28, 0.08, 0.16)
	_roof_loft(k, [
		[z_ws_t - 0.05, hw * 0.74, 1.78, 1.88],
		[z_ws_t + 0.18, hw * 0.82, 1.84, y_roof - 0.01],
		[-0.86,         hw * 0.84, 1.86, y_roof],
	], 0.05)

	# 앞유리 좌우 A필러 + 중앙 분할 기둥 + B필러
	for s: float in [-1.0, 1.0]:
		_pillar_loft(k, s, hw * 0.92, y_belt - 0.01, z_ws_b + 0.05, z_ws_b + 0.14, hw * 0.81, 1.80, z_ws_t - 0.02, z_ws_t + 0.08, 0.055)
	_strut(k, Vector3(0, y_belt, z_ws_b - 0.01), Vector3(0, 1.79, z_ws_t - 0.02), 0.042, 0.036)

	# 1950 밴 세부: 옆면 엠보싱 리브, 화물칸 옆문·뒷문 이음선, 뒷문 작은 창 2개, 크롬 띠, 와이퍼
	if k.lod == 0:
		k.bright_steel()
		# 앞코~옆면 크롬 벨트 띠
		k.box(Vector3(hw * 1.56, 0.028, 0.032), Vector3(0, y_belt - 0.02, z_f - 0.04), 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.020, 0.026, 4.18), Vector3(s * (hw + 0.008), y_belt - 0.02, 0.02), 0.0)
			# 화물칸 옆면 수평 프레스 주름(3줄)
			k.livery(1, 0.28, 0.08, 0.16, 0.92)
			for ry: float in [1.34, 1.52, 1.70]:
				k.box(Vector3(0.022, 0.036, 2.74), Vector3(s * (hw * 0.94), ry, 0.56), 0.0)
			# 운전석·화물칸 문 이음선 & 손잡이
			k.paint(Color("#15171b"), 0.85, 0.0, 0.3)
			for dz: float in [-1.88, -0.94, 0.38]:
				k.box(Vector3(0.010, 0.90, 0.012), Vector3(s * (hw + 0.004), 0.72, dz), 0.0)
			k.bright_steel()
			k.box(Vector3(0.030, 0.026, 0.12), Vector3(s * (hw + 0.014), 1.05, -1.08), 0.0)
			k.box(Vector3(0.030, 0.026, 0.12), Vector3(s * (hw + 0.014), 1.05, 0.24), 0.0)
		# 뒷문(양문형) 이음선 + 경첩 + 작은 뒷창 2개
		k.paint(Color("#15171b"), 0.85, 0.0, 0.3)
		k.box(Vector3(0.014, 1.48, 0.012), Vector3(0, 1.06, z_r + 0.006), 0.0)
		k.bright_steel()
		for s: float in [-1.0, 1.0]:
			for hy: float in [0.84, 1.56]:
				k.box(Vector3(0.045, 0.035, 0.030), Vector3(s * 0.72, hy, z_r + 0.008), 0.0)
			k.box(Vector3(0.028, 0.10, 0.032), Vector3(s * 0.06, 1.02, z_r + 0.012), 0.0)
		_car_glass(k)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.46, 0.34, 0.030), Vector3(s * 0.34, 1.48, z_r - 0.01), 0.0)
		_wipers(k, z_ws_b + 0.02, y_belt + 0.02, z_ws_t, 1.78, [-0.46, 0.12])

	_side_mirrors(k, hw - 0.04, 1.24, -1.82, true, false, true)

	# 앞 원형 전조등 + 1950 밴 흡기 그릴 슬롯
	for s: float in [-1.0, 1.0]:
		var hx: float = s * 0.60
		if k.lod == 0:
			k.bright_steel()
			k.cyl(0.112, 0.055, Vector3(hx, 0.78, z_f - 0.01), "z", 12)
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.094, 0.022, Vector3(hx, 0.78, z_f - 0.036), "z", 12)
			k.glow(Color("#d87810"), 0.14, false)
			k.cyl(0.036, 0.018, Vector3(s * 0.64, 0.96, z_f - 0.01), "z", 8)
		else:
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.094, 0.03, Vector3(hx, 0.78, z_f - 0.02), "z", 8)
	k.paint(Color("#121316"), 0.85, 0.15, 0.35)
	k.box(Vector3(0.76, 0.22, 0.04), Vector3(0, 0.64, z_f - 0.022), 0.0)
	if k.lod == 0:
		k.bright_steel()
		for gi: int in range(3):
			k.box(Vector3(0.74, 0.018, 0.046), Vector3(0, 0.58 + float(gi) * 0.06, z_f - 0.028), 0.0)

	# 뒤 원형 후미등 + 범퍼 + 빈 번호판
	for s: float in [-1.0, 1.0]:
		k.bright_steel()
		k.cyl(0.056, 0.045, Vector3(s * 0.68, 0.72, z_r + 0.008), "z", 10 if k.lod == 0 else 6)
		k.glow(Color("#c40909"), 0.26, false)
		k.cyl(0.044, 0.024, Vector3(s * 0.68, 0.72, z_r + 0.030), "z", 10 if k.lod == 0 else 6)
	_bumper_bar(k, z_f - 0.10, -1.0, hw * 0.94, 0.40, 0.145, 0.052, 0.34, true, false, true)
	_bumper_bar(k, z_r + 0.09, 1.0, hw * 0.94, 0.40, 0.145, 0.052, 0.30, true, false, false)
	_license_plate(k, Vector3(0, 0.36, z_f - 0.150), -1.0)
	_license_plate(k, Vector3(-0.32, 0.72, z_r + 0.018), 1.0)


# =========================================================================
# car_1950_pickup : 1950년대 클래식 픽업트럭 (4.76m, 나무 적재함)
# =========================================================================
static func _car_1950_pickup(k: MeshKit) -> void:
	var hw: float = 0.91
	var z_f: float = -2.38
	var z_r: float = 2.38
	var ax_f: float = -1.44
	var ax_r: float = 1.38
	var wheel_r: float = 0.34
	var arch_r: float = 0.395
	var y_sill: float = 0.28
	var y_arch_top: float = 0.78
	var y_belt: float = 1.06
	var y_roof: float = 1.72

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.015, z_ax, wheel_r, 0.21, "1950")

	if k.lod >= 2:
		k.livery(1, 0.28, 0.12, 0.16)
		k.box(Vector3(1.72, 0.68, 4.66), Vector3(0, 0.66, 0.0), 0.0)
		k.box(Vector3(1.52, 0.68, 1.24), Vector3(0, 1.36, -0.22), 0.0)
		_car_glass(k)
		k.box(Vector3(1.55, 0.44, 0.96), Vector3(0, 1.38, -0.22), 0.0)
		k.wood(Color("#7d5734"))
		k.box(Vector3(1.48, 0.06, 1.76), Vector3(0, 0.88, 1.40), 0.0)
		return

	# 프레임 섀시 + 배기관
	k.iron()
	k.box(Vector3(1.18, 0.14, 4.30), Vector3(0, y_sill + 0.06, 0.0), 0.0)
	if k.lod == 0:
		k.steel()
		k.cyl(0.032, 0.52, Vector3(0.46, y_sill + 0.02, z_r - 0.14), "z", 7)

	# 바퀴집 4개 + 아치 스팬드럴
	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "body")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "body")

	# 하부 차체(앞·운전석 옆 발판·적재함 하부)
	k.livery(1, 0.28, 0.10, 0.16)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f,        hw * 0.66, hw * 0.74, hw * 0.76, y_sill + 0.10, 0.54, y_arch_top],
			[z_f + 0.22, hw * 0.88, hw * 0.96, hw * 0.96, y_sill + 0.03, 0.54, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.54, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.72, hw * 0.78, hw * 0.78, y_sill + 0.08, 0.54, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.54, y_arch_top]])
	_lower_loft(k, [[fa1 + 0.01, hw * 0.94, hw * 1.00, hw, y_sill, 0.54, y_arch_top], [ra0 - 0.01, hw * 0.92, hw * 0.99, hw, y_sill + 0.03, 0.56, y_arch_top]])
	_lower_loft(k, [[ra1 + 0.01, hw * 0.92, hw * 0.99, hw, y_sill + 0.04, 0.56, y_arch_top], [z_r, hw * 0.86, hw * 0.92, hw * 0.92, y_sill + 0.08, 0.58, y_arch_top]])
	# 1950 픽업 클래식 측면 발판(러닝보드)
	if k.lod == 0:
		k.iron()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, 0.045, 1.48), Vector3(s * (hw + 0.01), y_sill + 0.02, -0.28), 0.0)

	# 앞 보닛 + 운전석 하부(높고 둥근 1950년대 보닛)
	k.livery(1, 0.28, 0.10, 0.16)
	var pk_up: Array = [
		[z_f - 0.02, hw * 0.74, hw * 0.74, hw * 0.58, y_arch_top - 0.01, 0.88, 0.96, 1.04],
		[z_f + 0.26, hw * 0.96, hw * 0.94, hw * 0.78, y_arch_top - 0.01, 0.95, 1.04, 1.15],
		[-1.40,      hw,        hw * 0.98, hw * 0.84, y_arch_top - 0.01, 0.98, 1.07, 1.18],
		[-0.86,      hw,        hw * 0.97, hw * 0.86, y_arch_top - 0.01, 0.98, 1.07, 1.14],
		[0.44,       hw * 0.98, hw * 0.96, hw * 0.86, y_arch_top - 0.01, 0.98, 1.06, 1.08],
	]
	if k.lod == 1:
		pk_up = [pk_up[0], pk_up[2], pk_up[4]]
	_upper_loft(k, pk_up)

	# 운전석 캐빈(2도어 둥근 돔 지붕 + 앞유리 + 뒤창)
	var z_ws_b: float = -0.82
	var z_ws_t: float = -0.44
	var z_cab_r: float = 0.42
	var w_gb: float = 0.78
	var w_gt: float = 0.68
	var y_gb: float = 1.05
	var y_gt: float = 1.60

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.86, w_gb * 0.86, y_gb, y_gb + 0.02],
		[z_ws_t,        w_gb,        w_gt,        y_gb, y_gt],
		[z_cab_r - 0.06, w_gb,       w_gt,        y_gb, y_gt],
		[z_cab_r,       w_gb * 0.92, w_gt * 0.92, y_gb, y_gt - 0.02],
	])
	k.livery(1, 0.28, 0.10, 0.16)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.92, y_gt,        y_roof - 0.03],
		[z_ws_t + 0.16, w_gt + 0.03, y_gt + 0.03, y_roof + 0.02],
		[z_cab_r - 0.12, w_gt + 0.03, y_gt + 0.03, y_roof + 0.01],
		[z_cab_r + 0.04, w_gt * 0.92, y_gt,        y_roof - 0.03],
	], 0.054)
	for s: float in [-1.0, 1.0]:
		_pillar_loft(k, s, w_gb + 0.016, y_gb, z_ws_b + 0.02, z_ws_b + 0.09, w_gt + 0.018, y_gt + 0.01, z_ws_t - 0.01, z_ws_t + 0.06, 0.052)
		_pillar_loft(k, s, w_gb + 0.016, y_gb, z_cab_r - 0.22, z_cab_r + 0.02, w_gt + 0.018, y_gt + 0.01, z_cab_r - 0.20, z_cab_r + 0.02, 0.058)
	# 캐빈 뒤벽(작은 직사각 뒤창 주위 감싸기)
	if k.lod == 0:
		k.box(Vector3(w_gb * 1.94, 0.14, 0.06), Vector3(0, y_gb + 0.07, z_cab_r + 0.01), 0.0)
		k.box(Vector3(w_gt * 1.92, 0.10, 0.06), Vector3(0, y_gt - 0.04, z_cab_r + 0.01), 0.0)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, y_gt - y_gb, 0.06), Vector3(s * 0.58, (y_gt + y_gb) * 0.5, z_cab_r + 0.01), 0.0)

	# 오픈 적재함(속이 파인 적재함 + 나무 바닥판 + 옆벽 + 뒤 테일게이트)
	var bed_z0: float = 0.52
	var bed_z1: float = z_r - 0.02
	var bed_len: float = bed_z1 - bed_z0
	var bed_zm: float = (bed_z0 + bed_z1) * 0.5
	var y_bed_floor: float = 0.72
	var y_bed_top: float = 1.12
	# 나무 판자 바닥
	k.wood(Color("#7c5633"))
	k.box(Vector3(hw * 1.66, 0.06, bed_len - 0.08), Vector3(0, y_bed_floor, bed_zm), 0.0)
	if k.lod == 0:
		k.steel()
		for sx: float in [-0.52, -0.26, 0.0, 0.26, 0.52]:
			k.box(Vector3(0.018, 0.012, bed_len - 0.12), Vector3(sx, y_bed_floor + 0.032, bed_zm), 0.0)
	# 적재함 앞벽·좌우 옆벽·테일게이트
	k.livery(1, 0.28, 0.10, 0.16)
	k.box(Vector3(hw * 1.88, y_bed_top - y_bed_floor, 0.08), Vector3(0, (y_bed_top + y_bed_floor) * 0.5, bed_z0 + 0.04), 0.0)
	k.box(Vector3(hw * 1.86, y_bed_top - y_bed_floor + 0.02, 0.08), Vector3(0, (y_bed_top + y_bed_floor) * 0.5, bed_z1 - 0.04), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.11, y_bed_top - y_arch_top + 0.04, bed_len), Vector3(s * (hw - 0.055), (y_bed_top + y_arch_top) * 0.5, bed_zm), 0.0)
		if k.lod == 0:
			# 옆벽 윗 레일(둥근 롤드 엣지) + 안쪽 바퀴집 박스
			k.cyl(0.036, bed_len, Vector3(s * (hw - 0.05), y_bed_top + 0.015, bed_zm), "z", 8)
			k.box(Vector3(0.22, 0.20, 0.72), Vector3(s * (hw - 0.20), y_bed_floor + 0.12, ax_r), 0.0)
	if k.lod == 0:
		# 나무 보조 난간(클래식 픽업 스테이크 레일)
		k.wood(Color("#8c623b"))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.032, 0.085, bed_len - 0.12), Vector3(s * (hw - 0.06), y_bed_top + 0.15, bed_zm), 0.0)
			for pz: float in [bed_z0 + 0.14, bed_zm, bed_z1 - 0.14]:
				k.box(Vector3(0.036, 0.22, 0.048), Vector3(s * (hw - 0.06), y_bed_top + 0.10, pz), 0.0)
		# 테일게이트 크롬 잠금쇠 + 운전석 문 이음선/손잡이 + 와이퍼
		k.bright_steel()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.04, 0.09, 0.03), Vector3(s * 0.78, y_bed_top - 0.06, bed_z1 + 0.012), 0.0)
		_strut(k, Vector3(0, y_gb + 0.02, z_ws_b - 0.005), Vector3(0, y_gt + 0.01, z_ws_t - 0.012), 0.024, 0.022)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.02, z_ws_t, y_gt, [-0.42, 0.10])
		k.paint(Color("#15171b"), 0.85, 0.0, 0.3)
		for s: float in [-1.0, 1.0]:
			for dz: float in [-0.76, 0.34]:
				k.box(Vector3(0.008, 0.72, 0.010), Vector3(s * (hw + 0.003), 0.68, dz), 0.0)
			k.bright_steel()
			k.box(Vector3(0.028, 0.026, 0.12), Vector3(s * (hw + 0.012), 0.94, 0.18), 0.0)

	_side_mirrors(k, hw - 0.04, 1.08, -0.68, true, false, true)

	# 앞면 원형 전조등 + 굵은 수평 크롬 그릴 + 범퍼
	for s: float in [-1.0, 1.0]:
		var hx: float = s * 0.64
		if k.lod == 0:
			k.livery(1, 0.28, 0.10, 0.16)
			k.cyl(0.115, 0.18, Vector3(hx, 0.84, z_f + 0.06), "z", 12)
			k.bright_steel()
			k.cyl(0.110, 0.055, Vector3(hx, 0.84, z_f - 0.035), "z", 12)
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.094, 0.022, Vector3(hx, 0.84, z_f - 0.060), "z", 12)
			k.glow(Color("#d87810"), 0.14, false)
			k.cyl(0.036, 0.018, Vector3(hx * 0.88, 0.64, z_f - 0.030), "z", 8)
		else:
			k.glow(Color("#fff0c4"), 0.88, true)
			k.cyl(0.094, 0.03, Vector3(hx, 0.84, z_f - 0.04), "z", 8)
	k.paint(Color("#121316"), 0.85, 0.15, 0.35)
	k.box(Vector3(0.92, 0.32, 0.05), Vector3(0, 0.68, z_f - 0.014), 0.0)
	k.bright_steel()
	for gi: int in range(4 if k.lod == 0 else 2):
		k.box(Vector3(0.96, 0.028, 0.062), Vector3(0, lerpf(0.56, 0.80, float(gi) / float(3 if k.lod == 0 else 1)), z_f - 0.026), 0.0)

	# 뒤 원형 후미등 + 범퍼 + 빈 번호판
	for s: float in [-1.0, 1.0]:
		k.bright_steel()
		k.cyl(0.052, 0.045, Vector3(s * 0.72, 0.68, z_r + 0.006), "z", 10 if k.lod == 0 else 6)
		k.glow(Color("#c40909"), 0.26, false)
		k.cyl(0.042, 0.024, Vector3(s * 0.72, 0.68, z_r + 0.028), "z", 10 if k.lod == 0 else 6)
	_bumper_bar(k, z_f - 0.10, -1.0, hw * 0.94, 0.44, 0.145, 0.052, 0.32, true, false, true)
	_bumper_bar(k, z_r + 0.09, 1.0, hw * 0.92, 0.44, 0.140, 0.055, 0.22, true, false, false)
	_license_plate(k, Vector3(0, 0.39, z_f - 0.152), -1.0)
	_license_plate(k, Vector3(0, 0.56, z_r + 0.020), 1.0)


# =========================================================================
# car_1975 / car_1975_taxi : 1975년형 각진 3박스 중형 세단 (4.56m)
# =========================================================================
static func _car_1975(k: MeshKit, taxi: bool) -> void:
	var hw: float = 0.89
	var z_f: float = -2.28
	var z_r: float = 2.28
	var ax_f: float = -1.36
	var ax_r: float = 1.32
	var wheel_r: float = 0.305
	var arch_r: float = 0.355
	var y_sill: float = 0.21
	var y_arch_top: float = 0.68
	var y_belt: float = 0.87
	var y_roof: float = 1.39

	# 바퀴 4개
	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.012, z_ax, wheel_r, 0.195, "1975")

	# LOD 2: 150 삼각형 이하의 깔끔한 3박스 실루엣
	if k.lod >= 2:
		_paint_body(k, taxi)
		var r2: Array = [
			[z_f, hw * 0.88, hw * 0.90, hw * 0.80, y_sill + 0.05, 0.58, 0.78],
			[-0.86, hw, hw, hw * 0.90, y_sill, 0.64, 0.86],
			[1.52, hw, hw, hw * 0.90, y_sill, 0.64, 0.85],
			[z_r, hw * 0.88, hw * 0.90, hw * 0.82, y_sill + 0.06, 0.58, 0.80],
		]
		var rings2: Array = []
		for st: Array in r2:
			rings2.append([
				Vector3(-st[1], st[4], st[0]),
				Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]),
				Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]),
				Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.5)
		_paint_body(k, taxi)
		k.box(Vector3(1.34, 0.07, 1.24), Vector3(0, y_roof - 0.02, 0.33), 0.0)
		_car_glass(k)
		k.box(Vector3(1.42, 0.48, 1.98), Vector3(0, 1.11, 0.32), 0.0)
		if taxi:
			k.glow(Color("#ffda6a"), 0.85, true)
			k.box(Vector3(0.52, 0.14, 0.18), Vector3(0, y_roof + 0.09, 0.12), 0.0)
		return

	# 하부 섀시 바닥판 + 배기관
	k.iron()
	k.box(Vector3(1.26, 0.11, 4.10), Vector3(0, y_sill + 0.05, 0.0), 0.0)
	if k.lod == 0:
		k.steel()
		k.cyl(0.030, 0.52, Vector3(0.46, y_sill + 0.01, z_r - 0.18), "z", 7)
		k.bright_steel()
		k.cyl(0.034, 0.10, Vector3(0.46, y_sill + 0.01, z_r + 0.05), "z", 7)

	# 바퀴집 4개 + 아치 스팬드럴 + 크롬 휠아치 립
	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, taxi, "chrome")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, taxi, "chrome")

	# 하부 차체(앞·중앙 도어·뒤) 곡면 로프트
	_paint_body(k, taxi)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f,        hw * 0.78, hw * 0.85, hw * 0.85, y_sill + 0.07, 0.45, y_arch_top],
			[z_f + 0.14, hw * 0.92, hw * 0.97, hw * 0.97, y_sill + 0.03, 0.45, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.005, hw,       y_sill,        0.45, y_arch_top],
		])
		_lower_loft(k, [
			[fa1 + 0.01, hw * 0.94, hw * 1.005, hw, y_sill, 0.45, y_arch_top],
			[0.0,        hw * 0.94, hw * 1.012, hw, y_sill, 0.45, y_arch_top],
			[ra0 - 0.01, hw * 0.94, hw * 1.005, hw, y_sill, 0.45, y_arch_top],
		])
		_lower_loft(k, [
			[ra1 + 0.01, hw * 0.94, hw * 1.005, hw,       y_sill,        0.45, y_arch_top],
			[z_r - 0.14, hw * 0.92, hw * 0.97, hw * 0.97, y_sill + 0.04, 0.46, y_arch_top],
			[z_r,        hw * 0.78, hw * 0.85, hw * 0.85, y_sill + 0.09, 0.48, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.82, hw * 0.88, hw * 0.88, y_sill + 0.06, 0.45, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.45, y_arch_top]])
		_lower_loft(k, [[fa1, hw * 0.94, hw, hw, y_sill, 0.45, y_arch_top], [ra0, hw * 0.94, hw, hw, y_sill, 0.45, y_arch_top]])
		_lower_loft(k, [[ra1, hw * 0.94, hw, hw, y_sill, 0.45, y_arch_top], [z_r, hw * 0.82, hw * 0.88, hw * 0.88, y_sill + 0.08, 0.46, y_arch_top]])

	# 상부 차체(보닛·벨트라인·트렁크 일체형 곡면 로프트)
	var up_st: Array = [
		[z_f - 0.01, hw * 0.85, hw * 0.84, hw * 0.75, y_arch_top - 0.01, 0.745, 0.785, 0.808],
		[z_f + 0.14, hw * 0.97, hw * 0.96, hw * 0.87, y_arch_top - 0.01, 0.765, 0.812, 0.842],
		[-1.60,      hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.785, 0.842, 0.872],
		[-0.86,      hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.805, 0.865, 0.892],
		[0.30,       hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.805, 0.870, 0.890],
		[1.46,       hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.800, 0.860, 0.880],
		[z_r - 0.14, hw * 0.97, hw * 0.96, hw * 0.88, y_arch_top - 0.01, 0.780, 0.828, 0.848],
		[z_r + 0.01, hw * 0.85, hw * 0.84, hw * 0.76, y_arch_top - 0.01, 0.755, 0.802, 0.818],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[3], up_st[5], up_st[7]]
	_upper_loft(k, up_st)

	# 1975 특징: 보닛 경사 중앙 릿지 + 경사진 보닛/트렁크 이음선 + 어두운 카울 통풍구
	if k.lod == 0:
		_paint_body(k, taxi, 0.28, 0.14, 0.12, 1.03)
		k.loft([
			[Vector3(-0.36, 0.818, -2.08), Vector3(0.36, 0.818, -2.08), Vector3(0.32, 0.836, -2.08), Vector3(-0.32, 0.836, -2.08)],
			[Vector3(-0.38, 0.866, -0.96), Vector3(0.38, 0.866, -0.96), Vector3(0.34, 0.888, -0.96), Vector3(-0.34, 0.888, -0.96)],
		], true, true, true, 0.4)
		k.paint(Color("#15171b"), 0.82, 0.1, 0.25)
		k.box(Vector3(1.12, 0.012, 0.060), Vector3(0, 0.888, -0.875), 0.0)
		# 경사를 정확히 따르는 보닛·트렁크 이음선
		for s: float in [-1.0, 1.0]:
			_strut(k, Vector3(s * 0.69, 0.822, -2.10), Vector3(s * 0.70, 0.874, -0.92), 0.008, 0.008)
			_strut(k, Vector3(s * 0.69, 0.868, 1.50), Vector3(s * 0.68, 0.836, 2.12), 0.008, 0.008)

	# 그린하우스(오목한 유리 + 매끄러운 A/B/C 필러 로프트 + 곡면 지붕)
	var z_ws_b: float = -0.82
	var z_ws_t: float = -0.26
	var z_rw_t: float = 0.92
	var z_rw_b: float = 1.44
	var w_gb: float = 0.775
	var w_gt: float = 0.645
	var y_gb: float = 0.855
	var y_gt: float = 1.355

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,       w_gb * 0.90, w_gb * 0.90, y_gb, y_gb + 0.015],
		[z_ws_b + 0.16, w_gb,       w_gb * 0.95, y_gb, y_gb + 0.14],
		[z_ws_t,       w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_t,       w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_b - 0.14, w_gb,       w_gb * 0.95, y_gb, y_gb + 0.14],
		[z_rw_b,       w_gb * 0.90, w_gb * 0.90, y_gb, y_gb + 0.015],
	])

	# 곡면 지붕 판
	_paint_body(k, taxi)
	_roof_loft(k, [
		[z_ws_t - 0.04, w_gt * 0.94, y_gt + 0.004, y_roof - 0.008],
		[z_ws_t + 0.10, w_gt + 0.022, y_gt + 0.016, y_roof + 0.012],
		[0.32,          w_gt + 0.026, y_gt + 0.018, y_roof + 0.020],
		[z_rw_t - 0.10, w_gt + 0.022, y_gt + 0.016, y_roof + 0.010],
		[z_rw_t + 0.04, w_gt * 0.94, y_gt + 0.004, y_roof - 0.010],
	], 0.044)

	# A / B / C 필러(지붕·벨트라인에 틈 없이 밀착되는 사다리꼴 로프트)
	for s: float in [-1.0, 1.0]:
		_paint_body(k, taxi)
		_pillar_loft(k, s, w_gb + 0.016, y_gb, z_ws_b + 0.01, z_ws_b + 0.085, w_gt + 0.016, y_gt + 0.002, z_ws_t - 0.01, z_ws_t + 0.065, 0.052)
		_pillar_loft(k, s, w_gb + 0.014, y_gb, 0.175, 0.265, w_gt + 0.016, y_gt + 0.002, 0.175, 0.265, 0.046)
		_pillar_loft(k, s, w_gb + 0.016, y_gb, z_rw_b - 0.24, z_rw_b - 0.01, w_gt + 0.018, y_gt + 0.002, z_rw_t - 0.18, z_rw_t + 0.02, 0.056)

	# 크롬 창틀·물받이·벨트 몰딩 + 와이퍼(lod 0)
	if k.lod == 0:
		k.bright_steel()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.020, 0.020, z_rw_b - z_ws_b - 0.08), Vector3(s * (w_gb + 0.018), y_gb + 0.014, (z_ws_b + z_rw_b) * 0.5), 0.0)
			k.box(Vector3(0.018, 0.016, z_rw_t - z_ws_t + 0.06), Vector3(s * (w_gt + 0.024), y_gt + 0.014, (z_ws_t + z_rw_t) * 0.5), 0.0)
		k.box(Vector3(w_gb * 1.78, 0.018, 0.018), Vector3(0, y_gb + 0.012, z_ws_b + 0.01), 0.0)
		k.box(Vector3(w_gt * 1.84, 0.018, 0.018), Vector3(0, y_gt + 0.002, z_ws_t - 0.012), 0.0)
		k.box(Vector3(w_gb * 1.78, 0.018, 0.018), Vector3(0, y_gb + 0.012, z_rw_b - 0.01), 0.0)
		k.box(Vector3(w_gt * 1.84, 0.018, 0.018), Vector3(0, y_gt + 0.002, z_rw_t + 0.012), 0.0)
		# 옆면 몰딩(크롬 + 검은 고무 띠) + 하단 로커 크롬 띠
		for s: float in [-1.0, 1.0]:
			k.bright_steel()
			k.box(Vector3(0.016, 0.034, 1.84), Vector3(s * (hw + 0.008), 0.56, 0.0), 0.0)
			_tire_rubber(k)
			k.box(Vector3(0.020, 0.016, 1.82), Vector3(s * (hw + 0.010), 0.56, 0.0), 0.0)
			k.bright_steel()
			k.box(Vector3(0.018, 0.026, 1.82), Vector3(s * (hw * 0.96), y_sill + 0.035, 0.0), 0.0)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.02, z_ws_t, y_gt, [-0.46, 0.08])

	# 문 이음선, 손잡이, 크롬 사이드 미러
	_door_seams_and_handles(k, hw, y_sill, y_belt - 0.02, -0.78, 0.22, 1.10, 0.755, true, taxi)
	_side_mirrors(k, hw - 0.05, 0.855, -0.62, true, taxi, false)

	# 앞 그릴 + 사각 베젤 속 트윈 원형 전조등 + 코너 주황 방향지시등
	k.paint(Color("#121316"), 0.85, 0.15, 0.35)
	k.box(Vector3(1.48, 0.24, 0.04), Vector3(0, 0.62, z_f - 0.006), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.box(Vector3(0.84, 0.020, 0.048), Vector3(0, 0.74, z_f - 0.012), 0.0)
		k.box(Vector3(0.84, 0.020, 0.048), Vector3(0, 0.50, z_f - 0.012), 0.0)
		for gx: float in [-0.41, 0.0, 0.41]:
			k.box(Vector3(0.020, 0.25, 0.048), Vector3(gx, 0.62, z_f - 0.012), 0.0)
		for gi: int in range(4):
			k.box(Vector3(0.80, 0.012, 0.042), Vector3(0, lerpf(0.54, 0.70, float(gi) / 3.0), z_f - 0.016), 0.0)
	for s: float in [-1.0, 1.0]:
		if k.lod == 0:
			k.bright_steel()
			for hx: float in [0.51, 0.66]:
				k.cyl(0.064, 0.032, Vector3(s * hx, 0.62, z_f - 0.012), "z", 10)
			k.glow(Color("#fff3cf"), 0.88, true)
			for hx: float in [0.51, 0.66]:
				k.cyl(0.054, 0.018, Vector3(s * hx, 0.62, z_f - 0.024), "z", 10)
			k.glow(Color("#d46d0c"), 0.14, false)
			k.box(Vector3(0.052, 0.13, 0.055), Vector3(s * 0.755, 0.62, z_f + 0.010), 0.0)
		else:
			k.glow(Color("#fff3cf"), 0.88, true)
			k.box(Vector3(0.28, 0.13, 0.024), Vector3(s * 0.59, 0.62, z_f - 0.020), 0.0)

	# 뒤 후미등(진한 루비 빨강 + 주황 방향지시등 + 흰 후진등) + 트렁크 크롬 장식
	k.paint(Color("#181a1d"), 0.55, 0.2, 0.25)
	k.box(Vector3(1.50, 0.21, 0.036), Vector3(0, 0.65, z_r + 0.005), 0.0)
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#c40909"), 0.26, false)
		k.box(Vector3(0.26, 0.145, 0.022), Vector3(s * 0.58, 0.65, z_r + 0.018), 0.0)
		if k.lod == 0:
			k.paint(Color("#e08214"), 0.22, 0.0, 0.0)
			k.box(Vector3(0.075, 0.145, 0.022), Vector3(s * 0.735, 0.65, z_r + 0.015), 0.0)
			k.paint(Color("#dfe5ea"), 0.22, 0.0, 0.0)
			k.box(Vector3(0.085, 0.145, 0.022), Vector3(s * 0.40, 0.65, z_r + 0.018), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.box(Vector3(1.54, 0.018, 0.038), Vector3(0, 0.76, z_r + 0.008), 0.0)
		k.box(Vector3(1.54, 0.016, 0.038), Vector3(0, 0.54, z_r + 0.008), 0.0)
		k.cyl(0.020, 0.022, Vector3(0, 0.785, z_r + 0.010), "z", 6)

	# 앞·뒤 1975 중형 크롬/고무 범퍼 + 빈 번호판
	_bumper_bar(k, z_f - 0.08, -1.0, hw * 0.96, 0.38, 0.135, 0.050, 0.32, true, true, true)
	_bumper_bar(k, z_r + 0.08, 1.0, hw * 0.96, 0.39, 0.135, 0.050, 0.32, true, true, true)
	_license_plate(k, Vector3(0, 0.35, z_f - 0.132), -1.0)
	_license_plate(k, Vector3(0, 0.64, z_r + 0.022), 1.0)

	# 택시 지붕 표시등 + 옆면 체커 띠
	if taxi:
		k.paint(Color("#1c1e22"), 0.45, 0.2, 0.15)
		k.box(Vector3(0.54, 0.036, 0.19), Vector3(0, y_roof + 0.02, 0.12), 0.0)
		k.glow(Color("#ffe078"), 0.85, true)
		k.box(Vector3(0.46, 0.125, 0.145), Vector3(0, y_roof + 0.095, 0.12), 0.0)
		if k.lod == 0:
			for s: float in [-1.0, 1.0]:
				for ci: int in range(10):
					var cz: float = -0.78 + float(ci) * 0.175
					k.paint(Color("#151618") if (ci % 2 == 0) else Color("#f2eee4"), 0.35, 0.0, 0.08)
					k.box(Vector3(0.012, 0.040, 0.16), Vector3(s * (hw + 0.008), 0.69, cz), 0.0)


# =========================================================================
# car_2000 : 2000년대 유선형 중형 세단 (4.52m, 일체형 범퍼·5스포크 휠)
# =========================================================================
static func _car_2000(k: MeshKit) -> void:
	var hw: float = 0.90
	var z_f: float = -2.26
	var z_r: float = 2.26
	var ax_f: float = -1.36
	var ax_r: float = 1.34
	var wheel_r: float = 0.31
	var arch_r: float = 0.36
	var y_sill: float = 0.20
	var y_arch_top: float = 0.68
	var y_belt: float = 0.92
	var y_roof: float = 1.44

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.012, z_ax, wheel_r, 0.205, "2000")

	if k.lod >= 2:
		k.livery(1, 0.26, 0.18, 0.10)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.72, hw * 0.80, hw * 0.66, y_sill + 0.05, 0.52, 0.68],
			[-1.02, hw, hw, hw * 0.88, y_sill, 0.68, 0.90],
			[1.68, hw, hw, hw * 0.86, y_sill, 0.68, 0.95],
			[z_r, hw * 0.74, hw * 0.82, hw * 0.70, y_sill + 0.08, 0.62, 0.88],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.65)
		k.livery(1, 0.26, 0.18, 0.10)
		k.box(Vector3(1.26, 0.08, 1.08), Vector3(0, y_roof - 0.02, 0.34), 0.0)
		_car_glass(k)
		k.box(Vector3(1.40, 0.46, 2.26), Vector3(0, 1.15, 0.34), 0.0)
		return

	k.iron()
	k.box(Vector3(1.28, 0.11, 4.10), Vector3(0, y_sill + 0.05, 0.0), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.cyl(0.030, 0.42, Vector3(0.46, y_sill + 0.01, z_r - 0.16), "z", 7)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, false, "body")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.25, false, "body")

	# 하부 차체(앞뒤 일체형 범퍼와 자연스럽게 이어지는 둥근 곡면)
	k.livery(1, 0.24, 0.18, 0.10)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f - 0.04, hw * 0.64, hw * 0.76, hw * 0.78, y_sill + 0.06, 0.42, y_arch_top - 0.04],
			[z_f + 0.18, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.02, 0.44, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.44, y_arch_top],
		])
		_lower_loft(k, [
			[fa1 + 0.01, hw * 0.94, hw * 1.01, hw,  y_sill, 0.44, y_arch_top],
			[0.0,        hw * 0.94, hw * 1.02, hw,  y_sill, 0.44, y_arch_top],
			[ra0 - 0.01, hw * 0.94, hw * 1.01, hw,  y_sill, 0.44, y_arch_top],
		])
		_lower_loft(k, [
			[ra1 + 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.44, y_arch_top],
			[z_r - 0.18, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.03, 0.46, y_arch_top],
			[z_r + 0.04, hw * 0.68, hw * 0.78, hw * 0.80, y_sill + 0.09, 0.48, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.74, hw * 0.84, hw * 0.84, y_sill + 0.05, 0.43, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.44, y_arch_top]])
		_lower_loft(k, [[fa1, hw * 0.94, hw, hw, y_sill, 0.44, y_arch_top], [ra0, hw * 0.94, hw, hw, y_sill, 0.44, y_arch_top]])
		_lower_loft(k, [[ra1, hw * 0.94, hw, hw, y_sill, 0.44, y_arch_top], [z_r, hw * 0.76, hw * 0.84, hw * 0.84, y_sill + 0.08, 0.46, y_arch_top]])

	# 상부 차체(낮게 떨어지는 유선형 앞코 → 위로 치솟는 쐐기형 벨트라인 → 높은 짧은 트렁크)
	var up_st: Array = [
		[z_f - 0.02, hw * 0.76, hw * 0.74, hw * 0.62, y_arch_top - 0.05, 0.66, 0.70, 0.73],
		[z_f + 0.22, hw * 0.96, hw * 0.95, hw * 0.82, y_arch_top - 0.01, 0.75, 0.80, 0.84],
		[-1.42,      hw,        hw * 0.99, hw * 0.88, y_arch_top - 0.01, 0.80, 0.86, 0.90],
		[-0.96,      hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.84, 0.90, 0.93],
		[0.32,       hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.86, 0.93, 0.95],
		[1.68,       hw,        hw * 0.98, hw * 0.88, y_arch_top - 0.01, 0.88, 0.96, 0.98],
		[z_r - 0.16, hw * 0.95, hw * 0.93, hw * 0.82, y_arch_top - 0.01, 0.86, 0.94, 0.96],
		[z_r + 0.03, hw * 0.78, hw * 0.76, hw * 0.68, y_arch_top - 0.01, 0.82, 0.89, 0.91],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[4], up_st[5], up_st[7]]
	_upper_loft(k, up_st)

	# 2000년대 캡포워드 아치형 그린하우스(크게 누운 앞유리 + 둥근 지붕선)
	var z_ws_b: float = -0.96
	var z_ws_t: float = -0.22
	var z_rw_t: float = 0.90
	var z_rw_b: float = 1.68
	var w_gb: float = 0.78
	var w_gt: float = 0.62
	var y_gb: float = 0.905
	var y_gt: float = 1.395

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.84, w_gb * 0.84, y_gb - 0.01, y_gb + 0.01],
		[z_ws_b + 0.24, w_gb,        w_gb * 0.93, y_gb,        y_gb + 0.16],
		[z_ws_t,        w_gb,        w_gt,        y_gb + 0.01, y_gt],
		[z_rw_t,        w_gb,        w_gt,        y_gb + 0.03, y_gt],
		[z_rw_b - 0.22, w_gb,        w_gb * 0.93, y_gb + 0.04, y_gb + 0.18],
		[z_rw_b,        w_gb * 0.84, w_gb * 0.84, y_gb + 0.04, y_gb + 0.06],
	])

	k.livery(1, 0.24, 0.18, 0.10)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.90, y_gt - 0.005, y_roof - 0.015],
		[z_ws_t + 0.14, w_gt + 0.02, y_gt + 0.015, y_roof + 0.020],
		[0.34,          w_gt + 0.025, y_gt + 0.020, y_roof + 0.032],
		[z_rw_t - 0.12, w_gt + 0.02, y_gt + 0.015, y_roof + 0.015],
		[z_rw_t + 0.06, w_gt * 0.90, y_gt - 0.005, y_roof - 0.020],
	], 0.042)

	# A·C 필러는 차체색, B필러는 2000년대 특유의 블랙아웃 처리
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.24, 0.18, 0.10)
		_pillar_loft(k, s, w_gb + 0.014, y_gb, z_ws_b + 0.02, z_ws_b + 0.11, w_gt + 0.015, y_gt + 0.002, z_ws_t - 0.02, z_ws_t + 0.07, 0.048)
		_pillar_loft(k, s, w_gb + 0.014, y_gb + 0.03, z_rw_b - 0.28, z_rw_b - 0.02, w_gt + 0.016, y_gt + 0.002, z_rw_t - 0.20, z_rw_t + 0.04, 0.052)
		k.paint(Color("#15171b"), 0.40, 0.1, 0.12)
		_pillar_loft(k, s, w_gb + 0.010, y_gb + 0.01, 0.18, 0.27, w_gt + 0.012, y_gt + 0.002, 0.18, 0.27, 0.040)

	if k.lod == 0:
		# 검은 고무 창틀 몰딩 + 측면 보호 띠 + 와이퍼 + 보닛/트렁크 이음선
		k.paint(Color("#17191d"), 0.55, 0.05, 0.15)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.018, 0.018, z_rw_b - z_ws_b - 0.18), Vector3(s * (w_gb + 0.014), y_gb + 0.025, (z_ws_b + z_rw_b) * 0.5), 0.0)
			k.box(Vector3(0.016, 0.032, 1.76), Vector3(s * (hw + 0.008), 0.54, 0.0), 0.0)
			_strut(k, Vector3(s * 0.64, 0.74, -2.02), Vector3(s * 0.70, 0.90, -1.00), 0.008, 0.008)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.01, z_ws_t, y_gt, [-0.44, 0.08])

	_door_seams_and_handles(k, hw, y_sill, y_belt - 0.02, -0.82, 0.22, 1.16, 0.79, false, false)
	_side_mirrors(k, hw - 0.05, 0.90, -0.72, false, false, false)

	# 2000년대 앞면: 낮은 검은 흡기 그릴 + 하단 범퍼 에어댐 + 안개등 + 감싸는 클리어 헤드램프
	k.paint(Color("#14161a"), 0.75, 0.1, 0.25)
	k.box(Vector3(0.76, 0.13, 0.04), Vector3(0, 0.58, z_f - 0.032), 0.0)
	k.box(Vector3(1.06, 0.13, 0.04), Vector3(0, 0.34, z_f - 0.035), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.box(Vector3(0.74, 0.018, 0.045), Vector3(0, 0.58, z_f - 0.042), 0.0)
		k.box(Vector3(0.78, 0.014, 0.042), Vector3(0, 0.645, z_f - 0.036), 0.0)
	for s: float in [-1.0, 1.0]:
		# 감싸는 멀티 리플렉터 헤드램프
		k.paint(Color("#1d2026"), 0.35, 0.2, 0.1)
		k.box(Vector3(0.32, 0.125, 0.09), Vector3(s * 0.56, 0.60, z_f + 0.008), 0.0)
		k.glow(Color("#f4f7ff"), 0.90, true)
		k.box(Vector3(0.24, 0.095, 0.024), Vector3(s * 0.54, 0.60, z_f - 0.042), 0.0)
		if k.lod == 0:
			k.glow(Color("#d87810"), 0.14, false)
			k.box(Vector3(0.065, 0.095, 0.075), Vector3(s * 0.71, 0.60, z_f + 0.035), 0.0)
			# 하단 안개등
			k.glow(Color("#fff2cf"), 0.55, true)
			k.cyl(0.036, 0.022, Vector3(s * 0.62, 0.34, z_f - 0.024), "z", 8)

	# 2000년대 뒷면: 감싸는 2단 후미등 + 상단 보조제동등 + 검은 하단 립 + 빈 번호판
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#c40909"), 0.26, false)
		k.box(Vector3(0.32, 0.14, 0.06), Vector3(s * 0.58, 0.76, z_r + 0.012), 0.0)
		if k.lod == 0:
			k.paint(Color("#e5ecf2"), 0.18, 0.0, 0.0)
			k.box(Vector3(0.14, 0.055, 0.024), Vector3(s * 0.48, 0.73, z_r + 0.038), 0.0)
			k.paint(Color("#e08214"), 0.20, 0.0, 0.0)
			k.box(Vector3(0.09, 0.055, 0.055), Vector3(s * 0.70, 0.73, z_r + 0.016), 0.0)
	if k.lod == 0:
		k.glow(Color("#c40909"), 0.24, false)
		k.box(Vector3(0.28, 0.026, 0.02), Vector3(0, 0.94, z_r - 0.04), 0.0)
		k.paint(Color("#191b1f"), 0.65, 0.05, 0.2)
		k.box(Vector3(1.36, 0.07, 0.05), Vector3(0, 0.29, z_r + 0.03), 0.0)
	_license_plate(k, Vector3(0, 0.43, z_f - 0.048), -1.0)
	_license_plate(k, Vector3(0, 0.72, z_r + 0.038), 1.0)


# =========================================================================
# car_2000_suv : 2000년대 중형 패밀리 SUV (4.72m, 휠아치 클래딩·루프레일)
# =========================================================================
static func _car_2000_suv(k: MeshKit) -> void:
	var hw: float = 0.95
	var z_f: float = -2.36
	var z_r: float = 2.36
	var ax_f: float = -1.42
	var ax_r: float = 1.40
	var wheel_r: float = 0.365
	var arch_r: float = 0.425
	var y_sill: float = 0.30
	var y_arch_top: float = 0.84
	var y_belt: float = 1.08
	var y_roof: float = 1.76

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.012, z_ax, wheel_r, 0.23, "2000")

	if k.lod >= 2:
		k.livery(1, 0.26, 0.16, 0.14)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.78, hw * 0.86, hw * 0.74, y_sill + 0.06, 0.74, 0.96],
			[-1.02, hw, hw, hw * 0.90, y_sill, 0.84, 1.08],
			[2.16, hw, hw, hw * 0.88, y_sill, 0.84, 1.08],
			[z_r, hw * 0.82, hw * 0.88, hw * 0.78, y_sill + 0.08, 0.80, 1.04],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.55)
		k.livery(1, 0.26, 0.16, 0.14)
		k.box(Vector3(1.44, 0.10, 2.30), Vector3(0, y_roof - 0.04, 0.74), 0.0)
		_car_glass(k)
		k.box(Vector3(1.56, 0.58, 2.98), Vector3(0, 1.38, 0.62), 0.0)
		return

	k.iron()
	k.box(Vector3(1.36, 0.14, 4.24), Vector3(0, y_sill + 0.06, 0.0), 0.0)
	if k.lod == 0:
		k.bright_steel()
		k.cyl(0.036, 0.45, Vector3(0.52, y_sill + 0.02, z_r - 0.15), "z", 7)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.27, false, "cladding")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.27, false, "cladding")

	# 하부 차체 + SUV 검은 하부 클래딩·사이드 스텝
	k.livery(1, 0.26, 0.16, 0.14)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f - 0.02, hw * 0.72, hw * 0.82, hw * 0.84, y_sill + 0.08, 0.56, y_arch_top],
			[z_f + 0.18, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.02, 0.56, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.56, y_arch_top],
		])
		_lower_loft(k, [
			[fa1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.56, y_arch_top],
			[ra0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.56, y_arch_top],
		])
		_lower_loft(k, [
			[ra1 + 0.01, hw * 0.94, hw * 1.01, hw,        y_sill,        0.56, y_arch_top],
			[z_r - 0.16, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.03, 0.58, y_arch_top],
			[z_r + 0.02, hw * 0.76, hw * 0.84, hw * 0.86, y_sill + 0.08, 0.60, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.78, hw * 0.86, hw * 0.86, y_sill + 0.06, 0.56, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.56, y_arch_top]])
		_lower_loft(k, [[fa1, hw * 0.94, hw, hw, y_sill, 0.56, y_arch_top], [ra0, hw * 0.94, hw, hw, y_sill, 0.56, y_arch_top]])
		_lower_loft(k, [[ra1, hw * 0.94, hw, hw, y_sill, 0.56, y_arch_top], [z_r, hw * 0.80, hw * 0.88, hw * 0.88, y_sill + 0.07, 0.58, y_arch_top]])

	# 상부 차체(높고 당당한 보닛 + 긴 벨트라인)
	var up_st: Array = [
		[z_f - 0.02, hw * 0.82, hw * 0.81, hw * 0.72, y_arch_top - 0.01, 0.92, 0.96, 0.99],
		[z_f + 0.20, hw * 0.96, hw * 0.95, hw * 0.86, y_arch_top - 0.01, 0.97, 1.03, 1.07],
		[-1.02,      hw,        hw * 0.99, hw * 0.91, y_arch_top - 0.01, 1.00, 1.07, 1.11],
		[0.60,       hw,        hw * 0.99, hw * 0.91, y_arch_top - 0.01, 1.00, 1.08, 1.10],
		[2.16,       hw * 0.98, hw * 0.96, hw * 0.88, y_arch_top - 0.01, 1.00, 1.07, 1.09],
		[z_r + 0.02, hw * 0.84, hw * 0.83, hw * 0.76, y_arch_top - 0.01, 0.97, 1.04, 1.06],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[4], up_st[5]]
	_upper_loft(k, up_st)

	# SUV 대형 3창 그린하우스(A·B·C·D 필러 + 긴 지붕 + 루프레일)
	var z_ws_b: float = -0.98
	var z_ws_t: float = -0.42
	var z_rw_t: float = 2.04
	var z_rw_b: float = 2.24
	var w_gb: float = 0.84
	var w_gt: float = 0.71
	var y_gb: float = 1.065
	var y_gt: float = 1.695

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.88, w_gb * 0.88, y_gb, y_gb + 0.02],
		[z_ws_b + 0.16, w_gb,        w_gb * 0.94, y_gb, y_gb + 0.18],
		[z_ws_t,        w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_t,        w_gb,        w_gt,        y_gb, y_gt],
		[z_rw_b,        w_gb * 0.88, w_gt * 0.92, y_gb, y_gb + 0.06],
	])

	k.livery(1, 0.26, 0.16, 0.14)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.92, y_gt,        y_roof - 0.02],
		[z_ws_t + 0.16, w_gt + 0.025, y_gt + 0.02, y_roof + 0.01],
		[0.85,          w_gt + 0.025, y_gt + 0.02, y_roof + 0.015],
		[z_rw_t - 0.12, w_gt + 0.02, y_gt + 0.02, y_roof + 0.005],
		[z_rw_t + 0.08, w_gt * 0.92, y_gt,        y_roof - 0.015],
	], 0.048)

	# A·D 필러 차체색, B·C 필러 블랙아웃(긴 패밀리 SUV 창 라인 강조)
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.26, 0.16, 0.14)
		_pillar_loft(k, s, w_gb + 0.015, y_gb, z_ws_b + 0.02, z_ws_b + 0.10, w_gt + 0.015, y_gt + 0.005, z_ws_t - 0.02, z_ws_t + 0.06, 0.052)
		_pillar_loft(k, s, w_gb + 0.015, y_gb, z_rw_b - 0.24, z_rw_b - 0.02, w_gt + 0.016, y_gt + 0.005, z_rw_t - 0.18, z_rw_t + 0.04, 0.056)
		k.paint(Color("#15171b"), 0.42, 0.1, 0.12)
		_pillar_loft(k, s, w_gb + 0.012, y_gb, 0.14, 0.23, w_gt + 0.014, y_gt + 0.005, 0.14, 0.23, 0.044)
		_pillar_loft(k, s, w_gb + 0.012, y_gb, 1.08, 1.18, w_gt + 0.014, y_gt + 0.005, 1.08, 1.18, 0.044)

	# 루프레일 + 크로스바 + 사이드 스텝 + 검은 클래딩 + 와이퍼
	if k.lod == 0:
		k.paint(Color("#1b1d22"), 0.55, 0.25, 0.18)
		for s: float in [-1.0, 1.0]:
			# 루프레일(앞·중간·뒤 지지대 + 긴 바)
			k.box(Vector3(0.036, 0.032, 2.08), Vector3(s * 0.58, y_roof + 0.065, 0.80), 0.0)
			for rz: float in [-0.18, 0.82, 1.78]:
				k.box(Vector3(0.036, 0.06, 0.055), Vector3(s * 0.58, y_roof + 0.03, rz), 0.0)
			# 하부 검은 클래딩 + 사이드 발판
			k.box(Vector3(0.032, 0.16, 1.98), Vector3(s * (hw + 0.006), y_sill + 0.10, -0.01), 0.0)
			k.steel()
			k.box(Vector3(0.11, 0.032, 1.90), Vector3(s * (hw + 0.045), y_sill - 0.01, -0.01), 0.0)
			k.paint(Color("#1b1d22"), 0.55, 0.25, 0.18)
		# 루프 크로스바 2개
		for cz: float in [0.22, 1.38]:
			k.box(Vector3(1.16, 0.022, 0.042), Vector3(0, y_roof + 0.065, cz), 0.0)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.02, z_ws_t, y_gt, [-0.46, 0.10])
		# 리어 와이퍼
		_strut(k, Vector3(0, 1.12, z_rw_b + 0.01), Vector3(0.28, 1.24, z_rw_b - 0.02), 0.016, 0.014)

	_door_seams_and_handles(k, hw, y_sill + 0.12, y_belt - 0.02, -0.84, 0.18, 1.12, 0.96, false, false)
	_side_mirrors(k, hw - 0.04, 1.08, -0.76, false, false, false)

	# SUV 앞면: 굵은 수평 슬랫 그릴 + 대형 사각 전조등 + 검은 하부 범퍼 & 은색 스키드플레이트
	k.paint(Color("#14161a"), 0.78, 0.12, 0.28)
	k.box(Vector3(0.92, 0.24, 0.045), Vector3(0, 0.79, z_f - 0.015), 0.0)
	if k.lod == 0:
		k.bright_steel()
		for gi: int in range(3):
			k.box(Vector3(0.88, 0.022, 0.052), Vector3(0, 0.72 + float(gi) * 0.07, z_f - 0.022), 0.0)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#1a1c22"), 0.4, 0.2, 0.15)
		k.box(Vector3(0.32, 0.18, 0.06), Vector3(s * 0.63, 0.79, z_f - 0.005), 0.0)
		k.glow(Color("#f6f8ff"), 0.90, true)
		k.box(Vector3(0.24, 0.13, 0.022), Vector3(s * 0.61, 0.80, z_f - 0.036), 0.0)
		if k.lod == 0:
			k.glow(Color("#d87810"), 0.14, false)
			k.box(Vector3(0.065, 0.13, 0.055), Vector3(s * 0.76, 0.80, z_f + 0.012), 0.0)
			k.glow(Color("#fff2cf"), 0.55, true)
			k.cyl(0.042, 0.022, Vector3(s * 0.64, 0.48, z_f - 0.036), "z", 8)
	# SUV 앞·뒤 검은 범퍼 + 스키드 플레이트
	_bumper_bar(k, z_f - 0.05, -1.0, hw * 0.95, 0.48, 0.20, 0.055, 0.30, false, false, false)
	_bumper_bar(k, z_r + 0.05, 1.0, hw * 0.95, 0.49, 0.20, 0.055, 0.30, false, false, false)
	if k.lod == 0:
		k.steel()
		k.box(Vector3(0.84, 0.10, 0.06), Vector3(0, 0.36, z_f - 0.075), 0.0)
		k.box(Vector3(0.84, 0.09, 0.06), Vector3(0, 0.37, z_r + 0.075), 0.0)

	# SUV 뒤 세로 코너 후미등 + 상단 보조제동등 + 빈 번호판
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#c40909"), 0.26, false)
		k.box(Vector3(0.14, 0.34, 0.045), Vector3(s * 0.74, 0.92, z_r + 0.015), 0.0)
		if k.lod == 0:
			k.paint(Color("#e5ecf2"), 0.20, 0.0, 0.0)
			k.box(Vector3(0.12, 0.075, 0.024), Vector3(s * 0.74, 0.82, z_r + 0.034), 0.0)
	if k.lod == 0:
		k.glow(Color("#c40909"), 0.24, false)
		k.box(Vector3(0.36, 0.030, 0.025), Vector3(0, y_roof - 0.03, z_rw_t + 0.10), 0.0)
	_license_plate(k, Vector3(0, 0.48, z_f - 0.115), -1.0)
	_license_plate(k, Vector3(0, 0.84, z_r + 0.030), 1.0)


# =========================================================================
# car_2000_van : 2000년대 현대식 하이루프 배달 밴 (5.08m, 슬라이딩 도어)
# =========================================================================
static func _car_2000_van(k: MeshKit) -> void:
	var hw: float = 0.96
	var z_f: float = -2.54
	var z_r: float = 2.54
	var ax_f: float = -1.52
	var ax_r: float = 1.56
	var wheel_r: float = 0.35
	var arch_r: float = 0.405
	var y_sill: float = 0.27
	var y_arch_top: float = 0.78
	var y_belt: float = 1.24
	var y_roof: float = 2.24

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.015, z_ax, wheel_r, 0.22, "1975")

	if k.lod >= 2:
		k.livery(1, 0.28, 0.08, 0.14)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.78, hw * 0.86, hw * 0.74, y_sill + 0.06, 0.82, 1.06],
			[-1.82, hw, hw, hw * 0.90, y_sill, 1.18, 1.24],
			[-1.12, hw, hw, hw * 0.86, y_sill, 1.24, y_roof],
			[z_r, hw * 0.94, hw * 0.96, hw * 0.84, y_sill + 0.06, 1.24, y_roof - 0.04],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.50)
		_car_glass(k)
		k.box(Vector3(1.68, 0.62, 0.96), Vector3(0, 1.56, -1.48), 0.0)
		return

	k.iron()
	k.box(Vector3(1.38, 0.14, 4.58), Vector3(0, y_sill + 0.06, 0.0), 0.0)
	if k.lod == 0:
		k.steel()
		k.cyl(0.034, 0.50, Vector3(0.50, y_sill + 0.02, z_r - 0.18), "z", 7)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "cladding")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "cladding")

	# 하부 차체
	k.livery(1, 0.28, 0.08, 0.14)
	_lower_loft(k, [[z_f, hw * 0.76, hw * 0.86, hw * 0.88, y_sill + 0.07, 0.52, y_arch_top], [fa0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.52, y_arch_top]])
	_lower_loft(k, [[fa1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.52, y_arch_top], [ra0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.52, y_arch_top]])
	_lower_loft(k, [[ra1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.52, y_arch_top], [z_r, hw * 0.88, hw * 0.94, hw * 0.95, y_sill + 0.06, 0.54, y_arch_top]])

	# 중부 차체(짧고 경사진 현대식 세미보닛 앞코 → 높은 벨트라인)
	var mid_st: Array = [
		[z_f - 0.02, hw * 0.80, hw * 0.80, hw * 0.72, y_arch_top - 0.01, 0.94, 1.04, 1.07],
		[-2.04,      hw * 0.96, hw * 0.95, hw * 0.86, y_arch_top - 0.01, 1.06, 1.18, 1.21],
		[-1.72,      hw,        hw * 0.99, hw * 0.94, y_arch_top - 0.01, 1.12, 1.24, 1.26],
		[2.40,       hw,        hw * 0.99, hw * 0.95, y_arch_top - 0.01, 1.12, 1.24, 1.25],
		[z_r + 0.01, hw * 0.94, hw * 0.93, hw * 0.89, y_arch_top - 0.01, 1.10, 1.22, 1.23],
	]
	if k.lod == 1:
		mid_st = [mid_st[0], mid_st[2], mid_st[4]]
	_upper_loft(k, mid_st)

	# 하이루프 화물칸 상부(z = -0.84 ~ z_r)
	k.livery(1, 0.28, 0.08, 0.14)
	_upper_loft(k, [
		[-0.84,      hw * 0.95, hw * 0.92, hw * 0.80, y_belt - 0.02, 1.94, 2.18, y_roof],
		[2.38,       hw * 0.95, hw * 0.92, hw * 0.80, y_belt - 0.02, 1.94, 2.18, y_roof],
		[z_r + 0.01, hw * 0.90, hw * 0.88, hw * 0.76, y_belt - 0.02, 1.92, 2.14, y_roof - 0.04],
	])

	# 현대식 경사 앞유리 + 운전석 옆창 + 유선형 지붕 이마(하이루프 연결)
	var z_ws_b: float = -1.86
	var z_ws_t: float = -1.16
	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        hw * 0.82, hw * 0.82, y_belt - 0.02, y_belt + 0.01],
		[z_ws_b + 0.22, hw * 0.91, hw * 0.86, y_belt - 0.02, y_belt + 0.20],
		[z_ws_t,        hw * 0.91, hw * 0.82, y_belt - 0.02, 1.94],
		[-0.82,         hw * 0.91, hw * 0.82, y_belt - 0.02, 1.94],
	])
	# 지붕 앞 경사 페어링(앞유리 위에서 하이루프까지 매끄럽게 연결)
	k.livery(1, 0.28, 0.08, 0.14)
	_roof_loft(k, [
		[z_ws_t - 0.04, hw * 0.78, 1.94, 1.98],
		[z_ws_t + 0.18, hw * 0.83, 2.08, 2.16],
		[-0.80,         hw * 0.86, 2.18, y_roof],
	], 0.055)
	for s: float in [-1.0, 1.0]:
		_pillar_loft(k, s, hw * 0.93, y_belt - 0.02, z_ws_b + 0.04, z_ws_b + 0.14, hw * 0.84, 1.96, z_ws_t - 0.02, z_ws_t + 0.08, 0.055)

	# 배달 밴 디테일: 검은 하부 몰딩, 화물칸 옆면 패널 음각, 슬라이딩 도어 레일, 뒷문 이음선·경첩, 와이퍼
	if k.lod == 0:
		k.paint(Color("#1b1d22"), 0.65, 0.05, 0.22)
		for s: float in [-1.0, 1.0]:
			# 하부 검은 보호 몰딩
			k.box(Vector3(0.028, 0.22, 2.22), Vector3(s * (hw + 0.006), 0.50, 0.02), 0.0)
			# 화물칸 옆면 2단 패널 프레임 선
			k.livery(1, 0.28, 0.08, 0.14, 0.93)
			for pz: float in [0.02, 1.62]:
				k.box(Vector3(0.018, 0.62, 1.38), Vector3(s * (hw * 0.94), 1.62, pz), 0.0)
			# 운전석 문 이음선 & 검은 손잡이
			k.paint(Color("#15171b"), 0.85, 0.0, 0.25)
			for dz: float in [-1.72, -0.84]:
				k.box(Vector3(0.010, 0.94, 0.012), Vector3(s * (hw + 0.004), 0.78, dz), 0.0)
			k.box(Vector3(0.032, 0.045, 0.13), Vector3(s * (hw + 0.014), 1.08, -0.98), 0.0)
		# 오른쪽 슬라이딩 도어 레일 트랙 & 문 이음선
		k.paint(Color("#14161a"), 0.6, 0.2, 0.2)
		k.box(Vector3(0.024, 0.045, 1.72), Vector3(hw + 0.008, 1.24, 1.48), 0.0)
		k.box(Vector3(0.010, 1.66, 0.012), Vector3(hw + 0.004, 1.18, 0.68), 0.0)
		k.box(Vector3(0.032, 0.045, 0.13), Vector3(hw + 0.014, 1.08, -0.68), 0.0)
		# 뒷 양문형 문 이음선 + 경첩 4개 + 문 손잡이
		k.box(Vector3(0.014, 1.68, 0.012), Vector3(0, 1.32, z_r + 0.014), 0.0)
		for s: float in [-1.0, 1.0]:
			for hy: float in [0.88, 1.84]:
				k.box(Vector3(0.05, 0.045, 0.032), Vector3(s * 0.84, hy, z_r + 0.012), 0.0)
		k.box(Vector3(0.034, 0.12, 0.032), Vector3(0.09, 1.06, z_r + 0.018), 0.0)
		_wipers(k, z_ws_b + 0.02, y_belt, z_ws_t, 1.94, [-0.50, 0.10])

	_side_mirrors(k, hw - 0.03, 1.30, -1.66, false, false, false)

	# 앞면: 대형 검은 그릴 + 각진 헤드램프 + 대형 검은 범퍼
	k.paint(Color("#16181c"), 0.72, 0.1, 0.25)
	k.box(Vector3(0.96, 0.24, 0.045), Vector3(0, 0.84, z_f - 0.014), 0.0)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#1d2026"), 0.4, 0.2, 0.15)
		k.box(Vector3(0.30, 0.20, 0.06), Vector3(s * 0.64, 0.86, z_f + 0.008), 0.0)
		k.glow(Color("#f4f7ff"), 0.90, true)
		k.box(Vector3(0.22, 0.14, 0.022), Vector3(s * 0.62, 0.86, z_f - 0.022), 0.0)
		if k.lod == 0:
			k.glow(Color("#d87810"), 0.14, false)
			k.box(Vector3(0.065, 0.14, 0.055), Vector3(s * 0.76, 0.86, z_f + 0.012), 0.0)
	_bumper_bar(k, z_f - 0.05, -1.0, hw * 0.95, 0.48, 0.24, 0.058, 0.30, false, false, false)
	_bumper_bar(k, z_r + 0.05, 1.0, hw * 0.95, 0.46, 0.22, 0.055, 0.26, false, false, false)

	# 뒤 세로 기둥형 후미등 + 지붕 끝 보조제동등 + 빈 번호판
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#c40909"), 0.26, false)
		k.box(Vector3(0.13, 0.46, 0.042), Vector3(s * 0.82, 0.96, z_r + 0.014), 0.0)
		if k.lod == 0:
			k.paint(Color("#e5ecf2"), 0.20, 0.0, 0.0)
			k.box(Vector3(0.11, 0.09, 0.022), Vector3(s * 0.82, 0.84, z_r + 0.032), 0.0)
	if k.lod == 0:
		k.glow(Color("#c40909"), 0.24, false)
		k.box(Vector3(0.38, 0.036, 0.028), Vector3(0, y_roof - 0.07, z_r + 0.008), 0.0)
	_license_plate(k, Vector3(0, 0.46, z_f - 0.116), -1.0)
	_license_plate(k, Vector3(-0.34, 0.82, z_r + 0.022), 1.0)


# =========================================================================
# car_2020 : 2020년대 날렵한 패스트백 세단 (4.62m, LED 라이트바·대형 휠)
# =========================================================================
static func _car_2020(k: MeshKit) -> void:
	var hw: float = 0.93
	var z_f: float = -2.31
	var z_r: float = 2.31
	var ax_f: float = -1.42
	var ax_r: float = 1.42
	var wheel_r: float = 0.33
	var arch_r: float = 0.375
	var y_sill: float = 0.17
	var y_arch_top: float = 0.72
	var y_belt: float = 0.96
	var y_roof: float = 1.40

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.010, z_ax, wheel_r, 0.225, "2020")

	if k.lod >= 2:
		k.livery(1, 0.22, 0.24, 0.08)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.70, hw * 0.80, hw * 0.64, y_sill + 0.03, 0.50, 0.66],
			[-1.02, hw, hw * 1.01, hw * 0.88, y_sill, 0.70, 0.94],
			[1.92, hw, hw * 1.01, hw * 0.84, y_sill, 0.72, 1.00],
			[z_r, hw * 0.74, hw * 0.82, hw * 0.70, y_sill + 0.08, 0.68, 0.96],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.55)
		k.livery(1, 0.22, 0.24, 0.08)
		k.box(Vector3(1.24, 0.07, 1.02), Vector3(0, y_roof - 0.02, 0.26), 0.0)
		_car_glass(k)
		k.box(Vector3(1.42, 0.42, 2.52), Vector3(0, 1.15, 0.48), 0.0)
		return

	k.iron()
	k.box(Vector3(1.32, 0.10, 4.20), Vector3(0, y_sill + 0.04, 0.0), 0.0)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "body")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.26, false, "body")

	# 하부 차체(낮고 공격적인 스플리터·사이드 스커트 라인)
	k.livery(1, 0.20, 0.24, 0.08)
	if k.lod == 0:
		_lower_loft(k, [
			[z_f - 0.03, hw * 0.62, hw * 0.76, hw * 0.78, y_sill + 0.03, 0.42, y_arch_top - 0.06],
			[z_f + 0.18, hw * 0.90, hw * 0.97, hw * 0.97, y_sill,        0.44, y_arch_top],
			[fa0 - 0.01, hw * 0.94, hw * 1.02, hw,        y_sill,        0.46, y_arch_top],
		])
		_lower_loft(k, [
			[fa1 + 0.01, hw * 0.94, hw * 1.02, hw, y_sill, 0.46, y_arch_top],
			[0.0,        hw * 0.92, hw * 1.03, hw, y_sill, 0.46, y_arch_top],
			[ra0 - 0.01, hw * 0.94, hw * 1.02, hw, y_sill, 0.46, y_arch_top],
		])
		_lower_loft(k, [
			[ra1 + 0.01, hw * 0.94, hw * 1.02, hw,        y_sill,        0.46, y_arch_top],
			[z_r - 0.16, hw * 0.90, hw * 0.97, hw * 0.97, y_sill + 0.04, 0.48, y_arch_top],
			[z_r + 0.02, hw * 0.70, hw * 0.80, hw * 0.82, y_sill + 0.10, 0.52, y_arch_top],
		])
	else:
		_lower_loft(k, [[z_f, hw * 0.72, hw * 0.84, hw * 0.84, y_sill + 0.03, 0.44, y_arch_top], [fa0, hw * 0.94, hw, hw, y_sill, 0.46, y_arch_top]])
		_lower_loft(k, [[fa1, hw * 0.94, hw, hw, y_sill, 0.46, y_arch_top], [ra0, hw * 0.94, hw, hw, y_sill, 0.46, y_arch_top]])
		_lower_loft(k, [[ra1, hw * 0.94, hw, hw, y_sill, 0.46, y_arch_top], [z_r, hw * 0.76, hw * 0.84, hw * 0.84, y_sill + 0.09, 0.50, y_arch_top]])

	# 상부 차체(낮은 날렵한 앞코 → 높은 근육질 리어 펜더 & 덕테일 스포일러)
	var up_st: Array = [
		[z_f - 0.02, hw * 0.78, hw * 0.76, hw * 0.64, y_arch_top - 0.06, 0.66, 0.70, 0.72],
		[z_f + 0.22, hw * 0.97, hw * 0.96, hw * 0.84, y_arch_top - 0.01, 0.77, 0.83, 0.86],
		[-1.02,      hw,        hw * 1.00, hw * 0.90, y_arch_top - 0.01, 0.86, 0.93, 0.95],
		[0.34,       hw,        hw * 1.00, hw * 0.90, y_arch_top - 0.01, 0.89, 0.96, 0.98],
		[1.92,       hw * 0.99, hw * 0.98, hw * 0.86, y_arch_top - 0.01, 0.93, 1.01, 1.03],
		[z_r - 0.12, hw * 0.92, hw * 0.90, hw * 0.78, y_arch_top - 0.01, 0.92, 1.00, 1.02],
		[z_r + 0.02, hw * 0.80, hw * 0.78, hw * 0.68, y_arch_top - 0.01, 0.88, 0.96, 0.98],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[4], up_st[6]]
	_upper_loft(k, up_st)

	# 2020 패스트백 그린하우스(길게 뻗어 트렁크 끝까지 매끄럽게 떨어지는 쿠페형 루프라인!)
	var z_ws_b: float = -0.98
	var z_ws_t: float = -0.18
	var z_rw_t: float = 0.76
	var z_rw_b: float = 1.98
	var w_gb: float = 0.81
	var w_gt: float = 0.61
	var y_gb: float = 0.935
	var y_gt: float = 1.365

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.82, w_gb * 0.82, y_gb - 0.01, y_gb + 0.01],
		[z_ws_b + 0.28, w_gb,        w_gb * 0.92, y_gb,        y_gb + 0.16],
		[z_ws_t,        w_gb,        w_gt,        y_gb + 0.02, y_gt],
		[z_rw_t,        w_gb,        w_gt,        y_gb + 0.05, y_gt],
		[1.42,          w_gb * 0.96, w_gt * 1.08, y_gb + 0.07, 1.18],
		[z_rw_b,        w_gb * 0.82, w_gb * 0.80, y_gb + 0.07, y_gb + 0.09],
	])

	# 유선형 지붕(파노라마 글라스 느낌의 어두운 중앙 루프 + 차체색 사이드 아치) + 샤크핀 안테나
	k.livery(1, 0.20, 0.24, 0.08)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.90, y_gt - 0.005, y_roof - 0.015],
		[z_ws_t + 0.16, w_gt + 0.02, y_gt + 0.015, y_roof + 0.016],
		[0.34,          w_gt + 0.02, y_gt + 0.015, y_roof + 0.018],
		[z_rw_t + 0.06, w_gt * 0.94, y_gt - 0.015, y_roof - 0.018],
	], 0.038)
	if k.lod == 0:
		k.paint(Color("#111317"), 0.16, 0.2, 0.05)
		k.box(Vector3(0.94, 0.018, 0.84), Vector3(0, y_roof + 0.008, 0.28), 0.0)
		# 샤크핀 안테나
		k.loft([
			[Vector3(-0.014, y_roof - 0.01, 0.56), Vector3(0.014, y_roof - 0.01, 0.56), Vector3(0.018, y_roof - 0.01, 0.72), Vector3(-0.018, y_roof - 0.01, 0.72)],
			[Vector3(-0.004, y_roof + 0.055, 0.66), Vector3(0.004, y_roof + 0.055, 0.66), Vector3(0.005, y_roof + 0.055, 0.72), Vector3(-0.005, y_roof + 0.055, 0.72)],
		], true, true, true, 0.4)

	# A·C 필러 차체색, B필러 유광 블랙
	for s: float in [-1.0, 1.0]:
		k.livery(1, 0.20, 0.24, 0.08)
		_pillar_loft(k, s, w_gb + 0.014, y_gb, z_ws_b + 0.02, z_ws_b + 0.11, w_gt + 0.014, y_gt + 0.002, z_ws_t - 0.02, z_ws_t + 0.06, 0.046)
		_pillar_loft(k, s, w_gb + 0.014, y_gb + 0.06, z_rw_b - 0.34, z_rw_b - 0.04, w_gt + 0.015, y_gt - 0.005, z_rw_t - 0.12, z_rw_t + 0.08, 0.050)
		k.paint(Color("#121418"), 0.22, 0.15, 0.06)
		_pillar_loft(k, s, w_gb + 0.010, y_gb + 0.02, 0.20, 0.29, w_gt + 0.012, y_gt + 0.002, 0.20, 0.29, 0.038)

	if k.lod == 0:
		# 검은 사이드 스커트 블레이드 + 프런트 스플리터 + 리어 디퓨저 + 듀얼 크롬 머플러 + 와이퍼
		k.paint(Color("#14161a"), 0.38, 0.15, 0.12)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.04, 0.05, 1.94), Vector3(s * (hw * 0.96), y_sill + 0.02, 0.0), 0.0)
			# 2020 날카로운 도어 캐릭터 크리즈 선
			k.livery(1, 0.20, 0.24, 0.08, 1.06)
			k.box(Vector3(0.016, 0.024, 1.90), Vector3(s * (hw + 0.008), 0.78, 0.06), 0.0)
			k.paint(Color("#14161a"), 0.38, 0.15, 0.12)
		k.box(Vector3(1.52, 0.038, 0.12), Vector3(0, y_sill + 0.01, z_f - 0.02), 0.0)
		k.box(Vector3(1.54, 0.12, 0.08), Vector3(0, y_sill + 0.11, z_r + 0.015), 0.0)
		# 듀얼 배기 팁 + 리어 덕테일 스포일러 립
		k.bright_steel()
		for s: float in [-1.0, 1.0]:
			k.cyl(0.036, 0.12, Vector3(s * 0.56, y_sill + 0.09, z_r + 0.04), "z", 8)
		k.paint(Color("#14161a"), 0.28, 0.15, 0.08)
		k.box(Vector3(1.36, 0.035, 0.07), Vector3(0, 1.01, z_r - 0.04), 0.0)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.01, z_ws_t, y_gt, [-0.46, 0.08])

	_door_seams_and_handles(k, hw, y_sill + 0.04, y_belt - 0.02, -0.82, 0.24, 1.24, 0.84, false, false)
	_side_mirrors(k, hw - 0.05, 0.93, -0.72, false, false, false)

	# 2020 앞면: 대형 와이드 블랙 그릴 + 날렵한 LED 블레이드 전조등
	k.paint(Color("#121418"), 0.45, 0.2, 0.15)
	k.box(Vector3(1.02, 0.28, 0.05), Vector3(0, 0.46, z_f - 0.028), 0.0)
	for s: float in [-1.0, 1.0]:
		# 측면 에어커튼 인테이크 + 얇은 LED 전조등
		if k.lod == 0:
			k.paint(Color("#121418"), 0.45, 0.2, 0.15)
			k.box(Vector3(0.18, 0.22, 0.04), Vector3(s * 0.66, 0.42, z_f - 0.008), 0.0)
		k.paint(Color("#181c22"), 0.25, 0.2, 0.08)
		k.box(Vector3(0.38, 0.075, 0.08), Vector3(s * 0.58, 0.63, z_f + 0.002), 0.0)
		k.glow(Color("#eef6ff"), 0.94, true)
		k.box(Vector3(0.32, 0.046, 0.022), Vector3(s * 0.57, 0.63, z_f - 0.038), 0.0)

	# 2020 뒷면: 차폭 전체를 잇는 슬림 풀와이드 LED 후미등 바 + 빈 번호판
	k.paint(Color("#14161a"), 0.25, 0.2, 0.08)
	k.box(Vector3(1.52, 0.09, 0.04), Vector3(0, 0.84, z_r + 0.015), 0.0)
	k.glow(Color("#c40909"), 0.28, false)
	k.box(Vector3(1.46, 0.042, 0.022), Vector3(0, 0.84, z_r + 0.032), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.32, 0.075, 0.026), Vector3(s * 0.57, 0.84, z_r + 0.030), 0.0)
	_license_plate(k, Vector3(0, 0.39, z_f - 0.056), -1.0)
	_license_plate(k, Vector3(0, 0.64, z_r + 0.032), 1.0)


# =========================================================================
# car_2020_ev : 2020년대 콤팩트 도심형 전기차 해치백 (3.88m, 막힌 앞코·투톤 루프)
# =========================================================================
static func _car_2020_ev(k: MeshKit) -> void:
	var hw: float = 0.88
	var z_f: float = -1.94
	var z_r: float = 1.94
	var ax_f: float = -1.24
	var ax_r: float = 1.24
	var wheel_r: float = 0.31
	var arch_r: float = 0.355
	var y_sill: float = 0.19
	var y_arch_top: float = 0.67
	var y_belt: float = 0.96
	var y_roof: float = 1.54

	for z_ax: float in [ax_f, ax_r]:
		for s: float in [-1.0, 1.0]:
			_car_wheel(k, s, hw - 0.010, z_ax, wheel_r, 0.20, "ev")

	if k.lod >= 2:
		k.livery(1, 0.22, 0.18, 0.08)
		var rings2: Array = []
		for st: Array in [
			[z_f, hw * 0.72, hw * 0.82, hw * 0.68, y_sill + 0.04, 0.58, 0.78],
			[-1.12, hw, hw, hw * 0.90, y_sill, 0.72, 0.96],
			[1.76, hw, hw, hw * 0.86, y_sill, 0.74, 1.00],
			[z_r, hw * 0.76, hw * 0.84, hw * 0.74, y_sill + 0.08, 0.72, 0.96],
		]:
			rings2.append([
				Vector3(-st[1], st[4], st[0]), Vector3(st[1], st[4], st[0]),
				Vector3(st[2], st[5], st[0]), Vector3(st[3], st[6], st[0]),
				Vector3(-st[3], st[6], st[0]), Vector3(-st[2], st[5], st[0]),
			])
		k.loft(rings2, true, true, true, 0.60)
		k.paint(Color("#14171d"), 0.24, 0.15, 0.06)
		k.box(Vector3(1.28, 0.08, 1.72), Vector3(0, y_roof - 0.02, 0.44), 0.0)
		_car_glass(k)
		k.box(Vector3(1.42, 0.50, 2.48), Vector3(0, 1.24, 0.36), 0.0)
		return

	k.iron()
	k.box(Vector3(1.26, 0.11, 3.50), Vector3(0, y_sill + 0.04, 0.0), 0.0)

	var a_min: float = asin(clampf((y_sill - wheel_r) / arch_r, -0.5, 0.25))
	var z_span: float = cos(a_min) * arch_r
	var fa0: float = ax_f - z_span
	var fa1: float = ax_f + z_span
	var ra0: float = ax_r - z_span
	var ra1: float = ax_r + z_span
	for s: float in [-1.0, 1.0]:
		_wheel_well(k, s, hw, ax_f, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.24, false, "cladding")
		_wheel_well(k, s, hw, ax_r, arch_r, wheel_r, y_sill, y_arch_top + 0.005, 0.24, false, "cladding")

	# 하부 차체(짧은 오버행의 스케이트보드 전기차 비율)
	k.livery(1, 0.22, 0.18, 0.08)
	_lower_loft(k, [[z_f - 0.02, hw * 0.68, hw * 0.80, hw * 0.82, y_sill + 0.05, 0.44, y_arch_top], [fa0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.44, y_arch_top]])
	_lower_loft(k, [[fa1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.44, y_arch_top], [ra0 - 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.44, y_arch_top]])
	_lower_loft(k, [[ra1 + 0.01, hw * 0.94, hw * 1.01, hw, y_sill, 0.44, y_arch_top], [z_r + 0.02, hw * 0.74, hw * 0.84, hw * 0.86, y_sill + 0.08, 0.48, y_arch_top]])

	# 상부 차체(매끄러운 막힌 앞코 + 높고 단단한 해치백 허리선)
	var up_st: Array = [
		[z_f - 0.03, hw * 0.78, hw * 0.76, hw * 0.64, y_arch_top - 0.02, 0.74, 0.80, 0.83],
		[-1.60,      hw * 0.96, hw * 0.95, hw * 0.84, y_arch_top - 0.01, 0.82, 0.89, 0.92],
		[-1.12,      hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.88, 0.95, 0.97],
		[0.42,       hw,        hw * 0.99, hw * 0.90, y_arch_top - 0.01, 0.90, 0.98, 1.00],
		[1.76,       hw * 0.98, hw * 0.96, hw * 0.86, y_arch_top - 0.01, 0.93, 1.02, 1.04],
		[z_r + 0.02, hw * 0.82, hw * 0.80, hw * 0.72, y_arch_top - 0.01, 0.90, 0.98, 1.00],
	]
	if k.lod == 1:
		up_st = [up_st[0], up_st[2], up_st[4], up_st[5]]
	_upper_loft(k, up_st)

	# 전기차 2톤 플로팅 루프(유광 블랙 지붕 + 블랙 필러로 미래적 도심 해치백 강조)
	var z_ws_b: float = -1.10
	var z_ws_t: float = -0.44
	var z_rw_t: float = 1.48
	var z_rw_b: float = 1.84
	var w_gb: float = 0.78
	var w_gt: float = 0.64
	var y_gb: float = 0.955
	var y_gt: float = 1.49

	_car_glass(k)
	_glass_loft(k, [
		[z_ws_b,        w_gb * 0.84, w_gb * 0.84, y_gb,        y_gb + 0.02],
		[z_ws_b + 0.22, w_gb,        w_gb * 0.94, y_gb,        y_gb + 0.18],
		[z_ws_t,        w_gb,        w_gt,        y_gb + 0.01, y_gt],
		[z_rw_t,        w_gb,        w_gt,        y_gb + 0.04, y_gt],
		[z_rw_b,        w_gb * 0.84, w_gt * 0.88, y_gb + 0.05, y_gb + 0.12],
	])

	# 투톤 블랙 플로팅 루프 + 리어 루프 스포일러
	k.paint(Color("#15181e"), 0.34, 0.14, 0.06)
	_roof_loft(k, [
		[z_ws_t - 0.05, w_gt * 0.90, y_gt - 0.005, y_roof - 0.015],
		[z_ws_t + 0.18, w_gt + 0.02, y_gt + 0.015, y_roof + 0.018],
		[0.52,          w_gt + 0.025, y_gt + 0.020, y_roof + 0.022],
		[z_rw_t + 0.08, w_gt * 0.94, y_gt + 0.005, y_roof - 0.010],
	], 0.042)
	for s: float in [-1.0, 1.0]:
		_pillar_loft(k, s, w_gb + 0.012, y_gb, z_ws_b + 0.02, z_ws_b + 0.11, w_gt + 0.014, y_gt + 0.002, z_ws_t - 0.02, z_ws_t + 0.06, 0.044)
		_pillar_loft(k, s, w_gb + 0.010, y_gb + 0.02, 0.16, 0.25, w_gt + 0.012, y_gt + 0.002, 0.16, 0.25, 0.040)
		_pillar_loft(k, s, w_gb + 0.014, y_gb + 0.05, z_rw_b - 0.26, z_rw_b - 0.02, w_gt + 0.014, y_gt + 0.002, z_rw_t - 0.16, z_rw_t + 0.06, 0.048)

	if k.lod == 0:
		# 배터리 하부 검은 로커 띠 + 충전구 덮개 선 + 리어 스포일러 + 와이퍼
		k.paint(Color("#171a20"), 0.55, 0.10, 0.15)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.032, 0.11, 1.72), Vector3(s * (hw + 0.004), y_sill + 0.06, 0.0), 0.0)
		# 충전구 플랩 선(오른쪽 앞 펜더)
		k.box(Vector3(0.010, 0.14, 0.16), Vector3(hw + 0.004, 0.80, -1.42), 0.0)
		# 리어 스포일러 립 + 리어 와이퍼
		k.box(Vector3(1.24, 0.045, 0.14), Vector3(0, y_roof - 0.01, z_rw_t + 0.12), 0.0)
		_wipers(k, z_ws_b + 0.02, y_gb + 0.02, z_ws_t, y_gt, [-0.42, 0.08])
		_strut(k, Vector3(0, 1.05, z_rw_b + 0.01), Vector3(0.24, 1.15, z_rw_b - 0.02), 0.014, 0.012)

	_door_seams_and_handles(k, hw, y_sill + 0.08, y_belt - 0.02, -0.82, 0.20, 1.12, 0.84, false, false)
	_side_mirrors(k, hw - 0.05, 0.96, -0.86, false, false, false)

	# 전기차 앞면: 막힌 매끈한 노즈 + 차폭 LED 주간주행등 바 + 하단 얇은 냉각 슬롯(배기관 없음!)
	k.paint(Color("#14171d"), 0.35, 0.15, 0.10)
	k.box(Vector3(1.42, 0.085, 0.04), Vector3(0, 0.72, z_f - 0.022), 0.0)
	k.box(Vector3(0.96, 0.12, 0.04), Vector3(0, 0.34, z_f - 0.022), 0.0)
	k.glow(Color("#e8f6ff"), 0.92, true)
	k.box(Vector3(1.36, 0.036, 0.022), Vector3(0, 0.72, z_f - 0.040), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.24, 0.072, 0.024), Vector3(s * 0.56, 0.72, z_f - 0.038), 0.0)

	# 전기차 뒷면: 풀와이드 LED 테일바 + 깔끔한 디퓨저 + 빈 번호판
	k.paint(Color("#14171d"), 0.35, 0.15, 0.10)
	k.box(Vector3(1.44, 0.09, 0.04), Vector3(0, 0.90, z_r + 0.014), 0.0)
	k.box(Vector3(1.36, 0.12, 0.05), Vector3(0, 0.30, z_r + 0.020), 0.0)
	k.glow(Color("#c40909"), 0.28, false)
	k.box(Vector3(1.38, 0.042, 0.022), Vector3(0, 0.90, z_r + 0.030), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.24, 0.075, 0.024), Vector3(s * 0.56, 0.90, z_r + 0.028), 0.0)
	_license_plate(k, Vector3(0, 0.48, z_f - 0.040), -1.0)
	_license_plate(k, Vector3(0, 0.64, z_r + 0.030), 1.0)


# =========================================================================
# moto_a : 오토바이 + 타는 사람 포함 (길이 2.12m, 높이 1.48m)
# =========================================================================
static func _moto_wheel(k: MeshKit, z: float, r: float, w: float) -> void:
	if k.lod >= 2:
		_tire_rubber(k)
		k.box(Vector3(w, r * 1.9, r * 1.9), Vector3(0, r, z), 0.0)
		return
	var seg_n: int = 16 if k.lod == 0 else 8
	var rim_r: float = r * 0.68
	var hw: float = w * 0.5
	var t_prof: Array = [
		[-hw * 0.78, rim_r],
		[-hw, rim_r + (r - rim_r) * 0.48],
		[-hw * 0.45, r],
		[hw * 0.45, r],
		[hw, rim_r + (r - rim_r) * 0.48],
		[hw * 0.78, rim_r],
	]
	if k.lod == 1:
		t_prof = [[-hw * 0.85, rim_r], [-hw * 0.5, r], [hw * 0.5, r], [hw * 0.85, rim_r]]
	_tire_rubber(k)
	k.lathe(t_prof, Vector3(0, r, z), "x", seg_n, 0.8, false)
	# 알로이 림 링 + 중앙 허브 + 브레이크 디스크 + 5스포크
	k.paint(Color("#252830"), 0.30, 0.75, 0.12)
	k.lathe([[-hw * 0.72, rim_r * 0.86], [-hw * 0.72, rim_r * 1.02], [hw * 0.72, rim_r * 1.02], [hw * 0.72, rim_r * 0.86]], Vector3(0, r, z), "x", seg_n, 0.5, false)
	k.steel()
	k.cyl(0.055, w * 1.12, Vector3(0, r, z), "x", 10 if k.lod == 0 else 6)
	if k.lod == 0:
		# 브레이크 디스크 로터
		k.bright_steel()
		k.cyl(rim_r * 0.66, 0.012, Vector3(-hw * 0.85, r, z), "x", 12)
		# 5스포크
		k.paint(Color("#2e323b"), 0.30, 0.78, 0.12)
		for i: int in range(5):
			var a: float = TAU * float(i) / 5.0
			_strut(k, Vector3(0, r + cos(a) * 0.045, z + sin(a) * 0.045), Vector3(0, r + cos(a) * rim_r * 0.90, z + sin(a) * rim_r * 0.90), 0.022, 0.026)


static func _moto_a(k: MeshKit) -> void:
	var z_wf: float = -0.68
	var z_wr: float = 0.68
	var wr: float = 0.31

	_moto_wheel(k, z_wf, wr, 0.13)
	_moto_wheel(k, z_wr, wr, 0.16)

	# LOD 2: 150 삼각형 이하(바퀴 2 + 차체 + 라이더 덩어리)
	if k.lod >= 2:
		k.livery(1, 0.25, 0.20, 0.10)
		k.box(Vector3(0.32, 0.42, 1.38), Vector3(0, 0.62, 0.02), 0.0)
		_cloth(k, Color("#242830"))
		k.box(Vector3(0.36, 0.56, 0.34), Vector3(0, 1.04, 0.06), 0.0)
		k.livery(1, 0.22, 0.12, 0.06)
		k.box(Vector3(0.24, 0.24, 0.28), Vector3(0, 1.40, -0.06), 0.0)
		return

	# === 오토바이 차체 ===
	# 앞 텔레스코픽 포크(좌우 2개) + 트리플 클램프 + 앞 흙받이
	for s: float in [-1.0, 1.0]:
		k.bright_steel()
		if k.lod == 0:
			_limb(k, Vector3(s * 0.095, wr, z_wf), Vector3(s * 0.095, 0.66, -0.49), 0.018, 0.018, 7)
			k.paint(Color("#22252c"), 0.40, 0.65, 0.16)
			_limb(k, Vector3(s * 0.095, 0.64, -0.50), Vector3(s * 0.095, 0.92, -0.35), 0.024, 0.024, 7)
		else:
			_strut(k, Vector3(s * 0.095, wr, z_wf), Vector3(s * 0.095, 0.92, -0.35), 0.036, 0.036)
	k.iron()
	k.box(Vector3(0.24, 0.036, 0.08), Vector3(0, 0.91, -0.35), 0.0)
	k.box(Vector3(0.24, 0.036, 0.08), Vector3(0, 0.70, -0.46), 0.0)
	# 앞 흙받이
	k.livery(1, 0.24, 0.20, 0.10)
	k.loft([
		[Vector3(-0.075, 0.48, z_wf - 0.28), Vector3(0.075, 0.48, z_wf - 0.28), Vector3(0.065, 0.51, z_wf - 0.27), Vector3(-0.065, 0.51, z_wf - 0.27)],
		[Vector3(-0.080, 0.64, z_wf - 0.02), Vector3(0.080, 0.64, z_wf - 0.02), Vector3(0.068, 0.67, z_wf - 0.02), Vector3(-0.068, 0.67, z_wf - 0.02)],
		[Vector3(-0.075, 0.56, z_wf + 0.22), Vector3(0.075, 0.56, z_wf + 0.22), Vector3(0.065, 0.59, z_wf + 0.21), Vector3(-0.065, 0.59, z_wf + 0.21)],
	], true, true, true, 0.5)

	# 핸들바 + 그립 + 계기판 + 사이드 미러
	k.steel()
	_strut(k, Vector3(-0.34, 0.95, -0.28), Vector3(0.34, 0.95, -0.28), 0.024, 0.024)
	if k.lod == 0:
		_tire_rubber(k)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.020, 0.12, Vector3(s * 0.30, 0.95, -0.28), "x", 8)
		k.paint(Color("#181a1f"), 0.4, 0.2, 0.1)
		k.box(Vector3(0.14, 0.065, 0.075), Vector3(0, 0.98, -0.37), 0.0)
		for s: float in [-1.0, 1.0]:
			_strut(k, Vector3(s * 0.22, 0.96, -0.29), Vector3(s * 0.32, 1.09, -0.32), 0.011, 0.011)
			k.box(Vector3(0.095, 0.060, 0.028), Vector3(s * 0.34, 1.11, -0.32), 0.0)

	# 원형 헤드라이트 + 소형 방향지시등
	k.paint(Color("#1c1f24"), 0.35, 0.5, 0.15)
	k.cyl(0.095, 0.13, Vector3(0, 0.84, -0.49), "z", 12 if k.lod == 0 else 6)
	k.bright_steel()
	k.cyl(0.098, 0.028, Vector3(0, 0.84, -0.55), "z", 12 if k.lod == 0 else 6)
	k.glow(Color("#fff5d8"), 0.92, true)
	k.cyl(0.084, 0.020, Vector3(0, 0.84, -0.565), "z", 12 if k.lod == 0 else 6)
	if k.lod == 0:
		k.glow(Color("#e08010"), 0.16, false)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.020, 0.034, Vector3(s * 0.15, 0.82, -0.48), "z", 6)

	# 물방울형 연료탱크(livery 1)
	k.livery(1, 0.22, 0.22, 0.08)
	var tank_st: Array = [
		[-0.36, 0.08, 0.12, 0.08, 0.72, 0.82, 0.89, 0.93],
		[-0.18, 0.12, 0.185, 0.14, 0.70, 0.83, 0.93, 0.99],
		[0.02,  0.11, 0.16, 0.12, 0.69, 0.80, 0.88, 0.92],
		[0.18,  0.09, 0.12, 0.09, 0.68, 0.75, 0.80, 0.82],
	]
	_upper_loft(k, tank_st)

	# 파이프 크래들 프레임 + 크랭크케이스 + 경사 실린더 블록 + 냉각핀 + 라디에이터
	k.iron()
	k.cyl(0.105, 0.24, Vector3(0, 0.43, -0.02), "x", 10 if k.lod == 0 else 6)
	k.paint(Color("#32363e"), 0.42, 0.72, 0.18)
	_strut(k, Vector3(0, 0.48, -0.06), Vector3(0, 0.68, -0.18), 0.20, 0.16)
	if k.lod == 0:
		# 튜브 크래들 프레임 + 실린더 헤드 핀 + 앞 라디에이터
		k.paint(Color("#1d2026"), 0.40, 0.6, 0.15)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 0.06, 0.82, -0.36), Vector3(s * 0.11, 0.56, -0.26), Vector3(s * 0.11, 0.34, -0.08), Vector3(s * 0.11, 0.42, 0.14), Vector3(s * 0.09, 0.72, 0.48)], 0.017, 6)
		k.steel()
		for fi: int in range(4):
			var t: float = float(fi) / 3.0
			k.box(Vector3(0.24, 0.016, 0.18), Vector3(0, lerpf(0.51, 0.64, t), lerpf(-0.08, -0.16, t)), 0.0)
		k.paint(Color("#1a1d22"), 0.50, 0.4, 0.2)
		k.box(Vector3(0.24, 0.20, 0.04), Vector3(0, 0.58, -0.32), 0.0)
		# 앞 브레이크 캘리퍼
		k.paint(Color("#a87b28"), 0.35, 0.8, 0.1)
		k.box(Vector3(0.045, 0.085, 0.07), Vector3(-0.07, wr + 0.05, z_wf + 0.12), 0.0)

	# 스윙암(좌우) + 리어 쇽업소버 + 체인 커버
	k.paint(Color("#282c34"), 0.42, 0.65, 0.18)
	for s: float in [-1.0, 1.0]:
		_strut(k, Vector3(s * 0.11, 0.42, 0.12), Vector3(s * 0.11, wr, z_wr), 0.032, 0.044)
		if k.lod == 0:
			k.steel()
			_limb(k, Vector3(s * 0.11, 0.72, 0.32), Vector3(s * 0.11, 0.38, 0.62), 0.022, 0.022, 6)
	# 배기 파이프 + 크롬 머플러(우측)
	if k.lod == 0:
		k.steel()
		k.tube([Vector3(0.11, 0.46, -0.22), Vector3(0.15, 0.28, -0.05), Vector3(0.16, 0.28, 0.30), Vector3(0.17, 0.44, 0.82)], 0.024, 7)
		k.bright_steel()
		_limb(k, Vector3(0.17, 0.34, 0.40), Vector3(0.18, 0.48, 0.88), 0.042, 0.048, 8)
	else:
		k.bright_steel()
		_strut(k, Vector3(0.17, 0.34, 0.36), Vector3(0.18, 0.48, 0.86), 0.075, 0.075)

	# 유선형 가죽 안장(로프트) + 테일 카울 + 후미등 + 빈 번호판
	_cloth(k, Color("#1b1d22"), 0.10)
	if k.lod == 0:
		_upper_loft(k, [
			[0.14, 0.10, 0.12, 0.09, 0.70, 0.73, 0.76, 0.77],
			[0.46, 0.12, 0.135, 0.10, 0.71, 0.75, 0.79, 0.80],
			[0.78, 0.10, 0.115, 0.09, 0.76, 0.81, 0.85, 0.86],
		])
	else:
		k.box(Vector3(0.24, 0.09, 0.62), Vector3(0, 0.78, 0.46), 0.0)
	k.livery(1, 0.22, 0.22, 0.08)
	k.box(Vector3(0.24, 0.10, 0.50), Vector3(0, 0.71, 0.66), 0.0)
	k.glow(Color("#c40909"), 0.28, false)
	k.box(Vector3(0.13, 0.052, 0.032), Vector3(0, 0.75, 0.92), 0.0)
	if k.lod == 0:
		k.paint(Color("#181a1e"), 0.50, 0.1, 0.15)
		_strut(k, Vector3(0, 0.71, 0.84), Vector3(0, 0.56, 0.94), 0.055, 0.02)
		_license_plate(k, Vector3(0, 0.58, 0.955), 1.0, 0.19, 0.12)
		k.steel()
		k.cyl(0.015, 0.46, Vector3(0, 0.34, 0.10), "x", 6)

	# === 타는 사람 (부드러운 곡면 상체·둥근 팔다리·매끈한 풀페이스 헬멧) ===
	var l_seg: int = 8 if k.lod == 0 else 5
	# 골반·청바지 + 둥근 허벅지/종아리/무릎 + 라이딩 부츠
	_cloth(k, Color("#243348"), 0.08)
	if k.lod == 0:
		k.ball(0.145, Vector3(0, 0.84, 0.26), l_seg, Vector3(1.12, 0.75, 0.95))
	else:
		k.box(Vector3(0.28, 0.16, 0.24), Vector3(0, 0.84, 0.26), 0.0)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(s * 0.125, 0.83, 0.25)
		var knee := Vector3(s * 0.195, 0.64, -0.02)
		var ankle := Vector3(s * 0.175, 0.36, 0.09)
		_cloth(k, Color("#243348"), 0.08)
		if k.lod == 0:
			_limb(k, hip, knee, 0.072, 0.058, l_seg)
			k.ball(0.058, knee, 7)
			_limb(k, knee, ankle, 0.055, 0.044, l_seg)
			_cloth(k, Color("#15171c"), 0.10)
			k.ball(0.052, Vector3(s * 0.175, 0.35, 0.08), 7, Vector3(0.95, 0.85, 1.85))
			k.box(Vector3(0.088, 0.068, 0.18), Vector3(s * 0.175, 0.335, 0.03), 0.0)
		else:
			_strut(k, hip, knee, 0.11, 0.11)
			_strut(k, knee, ankle, 0.09, 0.09)
			_cloth(k, Color("#15171c"), 0.10)
			k.box(Vector3(0.09, 0.08, 0.18), Vector3(s * 0.175, 0.34, 0.03), 0.0)

	# 라이딩 가죽 재킷 상체(깊은 짙은 챠콜 가죽 + 18도 앞으로 숙인 둥근 단면)
	_cloth(k, Color("#1a1d24"), 0.08)
	var t_rings: Array = []
	for st: Array in [
		[0.86, 0.26, 0.145, 0.115],
		[1.04, 0.20, 0.168, 0.125],
		[1.22, 0.13, 0.205, 0.130],
		[1.29, 0.09, 0.115, 0.095],
	]:
		var ring: Array = []
		for j: int in range(l_seg):
			var a: float = TAU * float(j) / float(l_seg)
			ring.append(Vector3(cos(a) * float(st[2]), float(st[0]), float(st[1]) + sin(a) * float(st[3])))
		t_rings.append(ring)
	k.loft(t_rings, true, true, true, 1.0)
	# 양팔(어깨 구 + 둥근 상완/팔꿈치/전완 + 장갑)
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(s * 0.205, 1.21, 0.12)
		var elb := Vector3(s * 0.265, 1.03, -0.05)
		var hand := Vector3(s * 0.295, 0.955, -0.275)
		_cloth(k, Color("#1a1d24"), 0.08)
		if k.lod == 0:
			k.ball(0.062, sh, l_seg)
			_limb(k, sh, elb, 0.052, 0.044, l_seg)
			k.ball(0.044, elb, 7)
			_limb(k, elb, hand, 0.042, 0.036, l_seg)
			_cloth(k, Color("#121316"), 0.08)
			k.ball(0.042, hand, 7)
		else:
			_strut(k, sh, elb, 0.085, 0.085)
			_strut(k, elb, hand, 0.072, 0.072)

	# 목 + 매끈한 풀페이스 헬멧 + 헬멧 윤곽에 밀착된 곡면 짙은 바이저
	_cloth(k, Color("#181a1e"), 0.06)
	k.cyl(0.048, 0.09, Vector3(0, 1.32, 0.06), "y", 8 if k.lod == 0 else 5)
	k.livery(1, 0.18, 0.16, 0.04)
	k.ball(0.132, Vector3(0, 1.43, 0.025), 12 if k.lod == 0 else 6, Vector3(0.92, 1.02, 1.15))
	if k.lod == 0:
		k.livery(1, 0.18, 0.16, 0.04, 0.92)
		k.ball(0.098, Vector3(0, 1.375, -0.055), 10, Vector3(0.92, 0.65, 1.05))
		k.paint(Color("#0c121a"), 0.10, 0.30, 0.0)
		k.ball(0.124, Vector3(0, 1.445, -0.018), 10, Vector3(0.94, 0.56, 1.12))
	else:
		k.paint(Color("#0c121a"), 0.10, 0.30, 0.0)
		k.box(Vector3(0.20, 0.07, 0.10), Vector3(0, 1.44, -0.07), 0.0)


# =========================================================================
# 행인 5종 : walker_a(평상복), walker_b(롱코트), walker_c(아이), walker_d(치마+가방), walker_e(정장+서류가방)
# 키 1.2~1.85m, 걷는 자세, 머리·목·어깨·손·신발이 모두 또렷이 드러난다. 윗도리 색은 livery(1).
# 삼각형 예산: lod 0 500~900 / lod 1 150~250 / lod 2 60 이하.
# =========================================================================

# 3개 관절(시작-중간-끝)을 부드럽게 잇는 1조각 팔/다리 로프트(관절 틈새 없이 자연스러운 굽힘)
static func _bend_limb(k: MeshKit, p0: Vector3, p1: Vector3, p2: Vector3, r0: float, r1: float, r2: float, n: int = 7) -> void:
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


static func _walker(k: MeshKit, kind: String) -> void:
	# 유형별 신체 비례와 색상 설정(키 1.25m ~ 1.83m)
	var h: float = 1.76
	var head_r: float = 0.108
	var sh_w: float = 0.215
	var hip_w: float = 0.102
	var pants_col := Color("#2a3548")
	var skin_col := Color("#dea982")
	var hair_col := Color("#261d18")
	var shoe_col := Color("#25272d")
	var stride: float = 1.0
	match kind:
		"coat":
			h = 1.70; head_r = 0.106; sh_w = 0.205; hip_w = 0.096
			pants_col = Color("#36312d"); skin_col = Color("#e2b38e"); hair_col = Color("#543622"); shoe_col = Color("#2e2018")
			stride = -0.78
		"child":
			h = 1.25; head_r = 0.104; sh_w = 0.155; hip_w = 0.080
			pants_col = Color("#2d4a6e"); skin_col = Color("#e6b692"); hair_col = Color("#3a261a"); shoe_col = Color("#d8d5cc")
			stride = 1.05
		"skirt":
			h = 1.65; head_r = 0.102; sh_w = 0.185; hip_w = 0.092
			pants_col = Color("#232938"); skin_col = Color("#e0ae88"); hair_col = Color("#44281a"); shoe_col = Color("#241b1a")
			stride = 0.90
		"suit":
			h = 1.83; head_r = 0.110; sh_w = 0.230; hip_w = 0.106
			pants_col = Color("#222630"); skin_col = Color("#d8a47c"); hair_col = Color("#1e1a18"); shoe_col = Color("#181514")
			stride = 1.0

	var y_ankle: float = 0.065 * (h / 1.75)
	var y_knee: float = h * 0.275
	var y_hip: float = h * 0.505
	var y_waist: float = h * 0.595
	var y_chest: float = h * 0.725
	var y_sh: float = h * 0.805
	var y_neck: float = h * 0.840
	var y_head: float = h - head_r * 1.12

	# LOD 2: 60 삼각형 이하(정확히 48 삼각형: 상체 + 좌/우 다리 + 머리)
	if k.lod >= 2:
		_cloth(k, pants_col)
		k.at(Vector3(-hip_w, y_hip * 0.5, -0.07 * stride), Vector3(-0.22 * stride, 0, 0))
		k.box(Vector3(sh_w * 0.52, y_hip, 0.13), Vector3.ZERO, 0.0)
		k.home()
		k.at(Vector3(hip_w, y_hip * 0.5, 0.07 * stride), Vector3(0.22 * stride, 0, 0))
		k.box(Vector3(sh_w * 0.52, y_hip, 0.13), Vector3.ZERO, 0.0)
		k.home()
		k.livery(1, 0.50, 0.0, 0.05)
		k.box(Vector3(sh_w * 2.05, y_sh - y_hip + 0.08, 0.22), Vector3(0, (y_sh + y_hip) * 0.5, 0), 0.0)
		_cloth(k, skin_col)
		k.box(Vector3(head_r * 1.75, head_r * 2.1, head_r * 1.8), Vector3(0, y_head, 0), 0.0)
		return

	# LOD 1: 150 ~ 250 삼각형(간결한 6각 상체 + 경사 팔다리 + 신발 + 머리/목 + 소품)
	if k.lod == 1:
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var fwd: float = -s * stride
			var hip := Vector3(s * hip_w, y_hip, 0.0)
			var foot := Vector3(s * hip_w, y_ankle, fwd * 0.17 * (h / 1.75))
			_cloth(k, skin_col if kind == "skirt" else pants_col)
			_strut(k, hip, foot, 0.095 * (h / 1.75), 0.105 * (h / 1.75))
			_cloth(k, shoe_col)
			k.box(Vector3(0.095, 0.068, 0.20) * (h / 1.75), Vector3(foot.x, y_ankle * 0.55, foot.z - 0.03), 0.0)
		if kind == "skirt":
			_cloth(k, pants_col)
			k.lathe([[y_knee + 0.04, sh_w * 1.15], [y_waist, sh_w * 0.68]], Vector3.ZERO, "y", 6, 0.9, true)
		k.livery(1, 0.50, 0.0, 0.05)
		var y_hem: float = y_knee + 0.14 if kind == "coat" else (y_waist - 0.03 if kind == "skirt" else y_hip - 0.02)
		k.lathe([[y_hem, sh_w * (1.05 if kind == "coat" else 0.78)], [y_chest, sh_w * 0.85], [y_sh + 0.02, sh_w * 0.92], [y_neck, sh_w * 0.38]], Vector3.ZERO, "y", 6, 0.9, true)
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var arm_fwd: float = s * stride
			if kind == "suit" and s > 0.0:
				arm_fwd = 0.08
			var sh_p := Vector3(s * sh_w, y_sh - 0.02, 0.0)
			var hand_p := Vector3(s * (sh_w + 0.03), y_hip + 0.02, arm_fwd * 0.18 * (h / 1.75))
			k.livery(1, 0.50, 0.0, 0.05)
			_strut(k, sh_p, hand_p, 0.072 * (h / 1.75), 0.072 * (h / 1.75))
			_cloth(k, skin_col)
			k.box(Vector3(0.055, 0.065, 0.055) * (h / 1.75), hand_p, 0.0)
		_cloth(k, skin_col)
		k.box(Vector3(0.075, 0.08, 0.075) * (h / 1.75), Vector3(0, y_neck + 0.02, 0), 0.0)
		k.box(Vector3(head_r * 1.75, head_r * 2.05, head_r * 1.85), Vector3(0, y_head, 0), 0.0)
		_cloth(k, hair_col)
		k.box(Vector3(head_r * 1.88, head_r * 1.05, head_r * 1.95), Vector3(0, y_head + head_r * 0.58, 0.015), 0.0)
		if kind == "child":
			_cloth(k, Color("#3a5d8a"))
			k.box(Vector3(0.22, 0.26, 0.12), Vector3(0, y_chest - 0.03, 0.14), 0.0)
		elif kind == "skirt":
			_cloth(k, Color("#6b3c28"))
			k.box(Vector3(0.08, 0.20, 0.24), Vector3(sh_w + 0.07, y_hip - 0.12, 0.04), 0.0)
		elif kind == "suit":
			_cloth(k, Color("#3b281c"))
			k.box(Vector3(0.09, 0.28, 0.38), Vector3(sh_w + 0.06, y_hip - 0.14, 0.02), 0.0)
		return

	# === LOD 0 (500 ~ 900 삼각형: 자연스러운 걷는 자세, 머리·목·어깨·손·신발·소품 전부 표현) ===
	var sc: float = h / 1.75
	# 1. 다리 2개(골반→무릎 굽힘→발목 3단 곡면 로프트) + 신발 2개(발뒤꿈치·앞코 구분)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.11 - 0.03) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.025 * sc if fwd > 0.0 else 0.0), fwd * 0.20 * sc)
		if kind == "skirt":
			_cloth(k, skin_col, 0.04)
			_bend_limb(k, hip, knee, ankle, 0.056 * sc, 0.046 * sc, 0.035 * sc, 6)
		else:
			_cloth(k, pants_col, 0.06)
			_bend_limb(k, hip, knee, ankle, 0.070 * sc, 0.056 * sc, 0.044 * sc, 6)
		var pitch: float = 0.20 if fwd > 0.0 else -0.06
		k.at(Vector3(ankle.x, ankle.y - 0.025 * sc, ankle.z - 0.035 * sc), Vector3(pitch, 0, 0))
		_cloth(k, shoe_col, 0.10)
		k.box(Vector3(0.092, 0.058, 0.205) * sc, Vector3.ZERO, 0.0)
		k.box(Vector3(0.084, 0.040, 0.065) * sc, Vector3(0, -0.008 * sc, -0.11 * sc), 0.0)
		k.home()

	# 2. 골반 / A라인 치마 / 상체 윗도리(livery 1, 8각 부드러운 인체 단면 로프트)
	if kind == "skirt":
		_cloth(k, pants_col, 0.05)
		var sk_rings: Array = []
		for st: Array in [
			[y_knee + 0.04, 0.195 * sc, 0.185 * sc],
			[y_hip - 0.02,  0.168 * sc, 0.145 * sc],
			[y_waist + 0.02, 0.132 * sc, 0.102 * sc],
		]:
			var ring: Array = []
			for j: int in range(8):
				var a: float = TAU * float(j) / 8.0
				ring.append(Vector3(cos(a) * float(st[1]), float(st[0]), sin(a) * float(st[2])))
			sk_rings.append(ring)
		k.loft(sk_rings, true, true, true, 1.0)
	else:
		_cloth(k, pants_col, 0.06)
		k.box(Vector3(hip_w * 2.15, 0.12 * sc, 0.145 * sc), Vector3(0, y_hip + 0.02, 0), 0.0)

	k.livery(1, 0.50, 0.0, 0.05)
	var torso_st: Array = []
	if kind == "coat":
		torso_st = [
			[y_knee + 0.14, 0.225 * sc, 0.215 * sc],
			[y_hip,         0.186 * sc, 0.155 * sc],
			[y_waist + 0.02, 0.168 * sc, 0.125 * sc],
			[y_chest,       0.194 * sc, 0.128 * sc],
			[y_sh - 0.015 * sc, sh_w * 1.02, 0.114 * sc],
			[y_neck,        0.072 * sc, 0.068 * sc],
		]
	elif kind == "skirt":
		torso_st = [
			[y_waist - 0.01, 0.138 * sc, 0.106 * sc],
			[y_chest,        0.172 * sc, 0.118 * sc],
			[y_sh - 0.015 * sc, sh_w * 1.00, 0.102 * sc],
			[y_neck,         0.065 * sc, 0.062 * sc],
		]
	else:
		torso_st = [
			[y_hip - 0.02,   0.164 * sc, 0.120 * sc],
			[y_waist + 0.02, 0.160 * sc, 0.114 * sc],
			[y_chest,        0.196 * sc, 0.128 * sc],
			[y_sh - 0.015 * sc, sh_w * 1.02, 0.114 * sc],
			[y_neck,         0.072 * sc, 0.068 * sc],
		]
	var t_rings: Array = []
	for st: Array in torso_st:
		var ring: Array = []
		for j: int in range(8):
			var a: float = TAU * float(j) / 8.0
			ring.append(Vector3(cos(a) * float(st[1]), float(st[0]), sin(a) * float(st[2])))
		t_rings.append(ring)
	k.loft(t_rings, true, true, true, 1.0)

	# 3. 양어깨 + 양팔(다리와 반대 방향 자연스러운 스윙 + 팔꿈치 굽힘) + 손 2개
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var arm_fwd: float = s * stride
		var carry_right: bool = (s > 0.0 and (kind == "suit" or kind == "skirt"))
		if carry_right:
			arm_fwd = 0.08
		var sh_p := Vector3(s * (sh_w * 0.90), y_sh - 0.042 * sc, 0.0)
		var elb_p := Vector3(s * (sh_w + 0.022 * sc), y_waist + 0.05 * sc, arm_fwd * 0.08 * sc + 0.02 * sc)
		var wrist_p := Vector3(s * (sh_w + 0.028 * sc), y_hip + 0.02 * sc, arm_fwd * 0.22 * sc - (0.04 * sc if not carry_right else 0.0))
		if kind == "skirt" and carry_right:
			wrist_p = Vector3(s * (sh_w + 0.035 * sc), y_waist - 0.02 * sc, -0.10 * sc)
		k.livery(1, 0.50, 0.0, 0.05)
		k.ball(0.052 * sc, sh_p, 6)
		_bend_limb(k, sh_p, elb_p, wrist_p, 0.046 * sc, 0.039 * sc, 0.032 * sc, 6)
		_cloth(k, skin_col, 0.04)
		k.ball(0.035 * sc, wrist_p + Vector3(0, -0.026 * sc, -0.015 * sc), 6, Vector3(0.85, 1.15, 0.95))

	# 4. 목 + 머리(부드러운 계란형) + 유형별 헤어스타일
	_cloth(k, skin_col, 0.04)
	k.cyl(0.046 * sc, 0.085 * sc, Vector3(0, y_neck + 0.025 * sc, 0), "y", 7)
	k.ball(head_r, Vector3(0, y_head, -0.005), 8, Vector3(0.90, 1.12, 0.98))
	_cloth(k, hair_col, 0.08)
	k.ball(head_r * 1.04, Vector3(0, y_head + head_r * 0.30, 0.018), 8, Vector3(0.96, 0.92, 1.04))
	if kind == "skirt":
		k.ball(head_r * 0.72, Vector3(0, y_head - head_r * 0.10, head_r * 0.92), 6, Vector3(0.82, 1.25, 0.85))
	elif kind == "coat":
		_cloth(k, Color("#c8b89a"), 0.05)
		k.cyl(0.088 * sc, 0.068 * sc, Vector3(0, y_neck + 0.01 * sc, 0.0), "y", 8)

	# 5. 유형별 시그니처 소품(아이 배낭, 여성 핸드백, 정장 와이셔츠/넥타이 + 서류가방)
	if kind == "child":
		_cloth(k, Color("#3a6394"), 0.06)
		k.box(Vector3(0.21, 0.26, 0.11), Vector3(0, y_chest - 0.04, 0.13), 0.0)
		_cloth(k, Color("#d4a438"), 0.06)
		k.box(Vector3(0.17, 0.08, 0.03), Vector3(0, y_chest - 0.09, 0.19), 0.0)
		_cloth(k, Color("#243d5c"), 0.06)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.028, 0.22, 0.024), Vector3(s * 0.085, y_chest + 0.01, -0.09), 0.0)
	elif kind == "skirt":
		var bx: float = sh_w + 0.05 * sc
		var by: float = y_hip - 0.08 * sc
		var bz: float = -0.10 * sc
		_cloth(k, Color("#6e3a24"), 0.08)
		k.box(Vector3(0.085, 0.20, 0.25), Vector3(bx, by, bz), 0.0)
		k.box(Vector3(0.022, 0.11, 0.022), Vector3(bx, by + 0.14, bz - 0.07), 0.0)
		k.box(Vector3(0.022, 0.11, 0.022), Vector3(bx, by + 0.14, bz + 0.07), 0.0)
		k.brass()
		k.box(Vector3(0.092, 0.026, 0.04), Vector3(bx, by + 0.04, bz), 0.0)
	elif kind == "suit":
		_cloth(k, Color("#ebeae4"), 0.04)
		_strut(k, Vector3(0, y_chest - 0.03, -0.125 * sc), Vector3(0, y_sh - 0.01, -0.112 * sc), 0.085, 0.016)
		_cloth(k, Color("#7a1f24"), 0.04)
		_strut(k, Vector3(0, y_chest - 0.08, -0.129 * sc), Vector3(0, y_sh - 0.02, -0.116 * sc), 0.030, 0.018)
		var gx: float = sh_w + 0.04 * sc
		var gy: float = y_hip - 0.17 * sc
		var gz: float = 0.02 * sc
		_cloth(k, Color("#3a261a"), 0.08)
		k.box(Vector3(0.085, 0.27, 0.39), Vector3(gx, gy, gz), 0.0)
		k.box(Vector3(0.026, 0.06, 0.12), Vector3(gx, gy + 0.16, gz), 0.0)
		k.brass()
		for lz: float in [-0.10, 0.10]:
			k.box(Vector3(0.092, 0.032, 0.028), Vector3(gx, gy + 0.09, gz + lz), 0.0)
