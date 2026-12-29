class_name IndustryModels
extends RefCounted

# 산업 시설(24종), 항만(2종), 공항(2종), 정류장(4종) 정밀 3D 모형 묶음.
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(항만은 수면) 가운데.
# 산업 부지: 3x3칸(48m x 48m), 항만: 3x2칸(48m x 32m, -Z가 물 쪽), 공항: 5x4칸(80m x 64m).

# ===== 색상·재질 프리셋 =====
const C_CONCRETE := Color("#888a86")
const C_CONCRETE_DARK := Color("#5c5f5d")
const C_ASPHALT := Color("#2e3136")
const C_GRAVEL := Color("#6b665d")
const C_DIRT := Color("#6e5740")
const C_GRASS := Color("#4f6b3a")
const C_BRICK := Color("#8a4332")
const C_BRICK_DARK := Color("#673226")
const C_RUST := Color("#7a3f28")
const C_STEEL_WALL := Color("#6e7780")
const C_STEEL_DARK := Color("#3b4148")
const C_GALV := Color("#9ca4ab")
const C_WHITE_WALL := Color("#d8dde2")
const C_SAFETY_Y := Color("#d9a21b")
const C_SAFETY_R := Color("#b53024")
const C_COPPER_PIPE := Color("#9e5d38")
const C_WOOD_DARK := Color("#5c4028")
const C_WOOD_LIGHT := Color("#b88d56")
const C_COAL := Color("#1a1c20")
const C_IRON_ORE := Color("#7c3824")
const C_LIMESTONE := Color("#b5afa2")
const C_SILICON := Color("#cfd6dc")


const P2 = preload("res://scripts/models/industry_models_2.gd")

# ===== 등록·빌드·앵커 =====
static func names() -> Array:
	return [
		"ind_coal_mine",
		"ind_iron_mine",
		"ind_forest_camp",
		"ind_steel_mill",
		"ind_goods_factory",
		"ind_oil_rig",
		"ind_refinery",
		"ind_container_hub",
		"ind_silicon_quarry",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"ind_coal_mine": return ind_coal_mine(lod)
		"ind_steel_mill": return ind_steel_mill(lod)
		"ind_iron_mine", "ind_forest_camp", "ind_goods_factory", "ind_oil_rig", "ind_refinery", "ind_container_hub", "ind_silicon_quarry":
			return P2.build(id, lod)
	return MeshKit.new(lod)


# 연기(smoke)와 회전 부품(spin) 위치 반환
static func anchors(id: String) -> Dictionary:
	match id:
		"ind_coal_mine":
			return {
				"smoke": [Vector3(16.5, 22.2, 13.5)],
				"spin": [
					{"pos": Vector3(-11.2, 23.6, -5.0), "axis": Vector3(1, 0, 0), "radius": 2.35},
					{"pos": Vector3(-8.8, 23.6, -5.0), "axis": Vector3(1, 0, 0), "radius": 2.35},
				],
			}
		"ind_iron_mine":
			return {"smoke": [Vector3(17.5, 19.2, 14.0)], "spin": []}
		"ind_forest_camp":
			return {"smoke": [Vector3(-15.5, 18.2, 14.5)], "spin": []}
		"ind_steel_mill":
			return {
				"smoke": [Vector3(19.0, 30.2, -11.0), Vector3(-18.5, 24.2, 15.0), Vector3(-8.0, 26.8, -2.0)],
				"spin": [],
			}
		"ind_goods_factory":
			return {"smoke": [Vector3(16.5, 23.2, 16.5)], "spin": []}
		"ind_oil_rig":
			return {
				"smoke": [Vector3(17.5, 24.8, -15.5)],
				"spin": [
					{"pos": Vector3(-14.5, 1.8, 18.9), "axis": Vector3(1, 0, 0), "radius": 0.9},
					{"pos": Vector3(3.0, 1.8, -11.6), "axis": Vector3(1, 0, 0), "radius": 0.9},
				],
			}
		"ind_refinery":
			return {
				"smoke": [Vector3(-16.8, 28.2, 15.5), Vector3(-19.5, 26.3, -18.5)],
				"spin": [],
			}
		"ind_container_hub":
			return {"smoke": [], "spin": []}
		"ind_silicon_quarry":
			return {"smoke": [Vector3(18.5, 22.7, -14.5)], "spin": []}
	return {"smoke": [], "spin": []}


# ===== 공용 건축·설비 도우미 함수 =====

# 3x3 또는 임의 크기 산업 부지 바닥 슬래브와 테두리 연석
static func base_pad(k: MeshKit, w: float, d: float, col: Color = C_CONCRETE, curb: Color = C_CONCRETE_DARK) -> void:
	k.paint(col, 0.88, 0.0, 0.35)
	k.box(Vector3(w, 0.22, d), Vector3(0.0, 0.03, 0.0), 0.0)
	if k.lod >= 2:
		return
	k.paint(curb, 0.85, 0.0, 0.45)
	var cw: float = 0.45
	k.box(Vector3(w + 0.1, 0.28, cw), Vector3(0.0, 0.09, -d * 0.5 + cw * 0.5), 0.02)
	k.box(Vector3(w + 0.1, 0.28, cw), Vector3(0.0, 0.09, d * 0.5 - cw * 0.5), 0.02)
	k.box(Vector3(cw, 0.28, d - cw * 2.0), Vector3(-w * 0.5 + cw * 0.5, 0.09, 0.0), 0.02)
	k.box(Vector3(cw, 0.28, d - cw * 2.0), Vector3(w * 0.5 - cw * 0.5, 0.09, 0.0), 0.02)


# 바닥 구역 패치(자갈 야적장, 아스팔트 도로, 안전선 등)
static func ground_patch(k: MeshKit, center: Vector3, size_xz: Vector2, col: Color, rough: float = 0.9, y: float = 0.145) -> void:
	k.paint(col, rough, 0.0, 0.3)
	k.box(Vector3(size_xz.x, 0.04, size_xz.y), Vector3(center.x, y, center.z), 0.0)


# 부지 외곽 산업용 울타리(앞쪽 -Z 진입구 비움)
static func fence_perimeter(k: MeshKit, half_x: float, half_z: float, gate_half_w: float = 5.0, h: float = 2.0, col: Color = Color("#4a5056"), wood_style: bool = false) -> void:
	if k.lod >= 2:
		return
	var step: float = 4.0 if k.lod == 0 else 8.0
	var fx: float = half_x - 0.35
	var fz: float = half_z - 0.35
	_fence_span(k, Vector3(-fx, 0.14, fz), Vector3(fx, 0.14, fz), h, step, col, wood_style)
	_fence_span(k, Vector3(-fx, 0.14, -fz), Vector3(-fx, 0.14, fz), h, step, col, wood_style)
	_fence_span(k, Vector3(fx, 0.14, -fz), Vector3(fx, 0.14, fz), h, step, col, wood_style)
	if gate_half_w < fx - 2.0:
		_fence_span(k, Vector3(-fx, 0.14, -fz), Vector3(-gate_half_w, 0.14, -fz), h, step, col, wood_style)
		_fence_span(k, Vector3(gate_half_w, 0.14, -fz), Vector3(fx, 0.14, -fz), h, step, col, wood_style)
		k.paint(C_SAFETY_Y if not wood_style else C_WOOD_DARK, 0.5, 0.2 if not wood_style else 0.0, 0.3)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, h + 0.35, 0.32), Vector3(s * gate_half_w, 0.14 + (h + 0.35) * 0.5, -fz), 0.02)


static func _fence_span(k: MeshKit, a: Vector3, b: Vector3, h: float, step: float, col: Color, wood_style: bool) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.5:
		return
	var dir: Vector3 = d / length
	var yaw: float = atan2(dir.x, dir.z)
	var count: int = maxi(2, int(round(length / step)))
	k.paint(col, 0.78 if wood_style else 0.52, 0.0 if wood_style else 0.6, 0.35)
	for i: int in range(count + 1):
		var p: Vector3 = a.lerp(b, float(i) / float(count))
		k.box(Vector3(0.11, h, 0.11), p + Vector3(0.0, h * 0.5, 0.0), 0.0)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5)
	var rails: Array = [0.32, 0.65, 0.94] if wood_style else [0.18, 0.55, 0.95]
	var rh: float = 0.10 if wood_style else 0.055
	var rt: float = 0.055 if wood_style else 0.045
	for frac: float in rails:
		k.box(Vector3(rt, rh, length), Vector3(0.0, h * frac, 0.0), 0.0)
	if not wood_style and k.lod == 0:
		k.paint(col.lightened(0.08), 0.55, 0.55, 0.3)
		var pickets: int = int(length / 1.0)
		for j: int in range(1, pickets):
			var z: float = -length * 0.5 + length * float(j) / float(pickets)
			k.box(Vector3(0.028, h * 0.85, 0.028), Vector3(0.0, h * 0.52, z), 0.0)
	k.xf = keep


# 야간 산업 투광등(조명탑)
static func lamp_post(k: MeshKit, pos: Vector3, height: float = 9.0, aim_yaw: float = 0.0, twin: bool = true) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, aim_yaw), pos)
	k.paint(C_CONCRETE_DARK, 0.8, 0.0, 0.4)
	k.cyl(0.28, 0.65, Vector3(0.0, 0.32, 0.0), "y", 8)
	k.steel()
	k.lathe([[0.6, 0.14], [height, 0.07]], Vector3.ZERO, "y", 8)
	k.iron()
	var arm_w: float = 1.6 if twin else 0.6
	k.box(Vector3(arm_w, 0.14, 0.18), Vector3(0.0, height, 0.18), 0.0)
	var xs: Array = [-0.55, 0.55] if twin else [0.0]
	for lx: float in xs:
		k.iron()
		k.box(Vector3(0.56, 0.22, 0.44), Vector3(lx, height + 0.08, 0.36), 0.01)
		k.glow(Color("#ffe2a0"), 1.0, true)
		k.box(Vector3(0.50, 0.14, 0.38), Vector3(lx, height - 0.05, 0.38), 0.0)
	k.xf = keep


# 평행 이동 프레임(RMF)으로 수직·수평·곡선 구간이 섞여도 절대 꼬이지 않는 매끄러운 배관
static func smooth_pipe(k: MeshKit, pts: Array, radius: float, bend_r: float = 0.8, n: int = 10) -> void:
	if pts.size() < 2:
		return
	var out: Array = [pts[0]]
	for i: int in range(1, pts.size() - 1):
		var p_prev: Vector3 = pts[i - 1]
		var p_cur: Vector3 = pts[i]
		var p_next: Vector3 = pts[i + 1]
		var d0: Vector3 = p_prev - p_cur
		var d1: Vector3 = p_next - p_cur
		var l0: float = d0.length()
		var l1: float = d1.length()
		var br: float = minf(bend_r, minf(l0, l1) * 0.44)
		if br < 0.05:
			out.append(p_cur)
			continue
		var a: Vector3 = p_cur + d0.normalized() * br
		var b: Vector3 = p_cur + d1.normalized() * br
		out.append(a)
		if k.lod == 0:
			var m1: Vector3 = a.lerp(p_cur, 0.65).lerp(p_cur.lerp(b, 0.35), 0.35)
			var m2: Vector3 = a.lerp(p_cur, 0.65).lerp(p_cur.lerp(b, 0.35), 0.65)
			out.append(m1)
			out.append(m2)
		else:
			out.append(a.lerp(p_cur, 0.55).lerp(p_cur.lerp(b, 0.45), 0.5))
		out.append(b)
	out.append(pts[pts.size() - 1])
	var s: int = maxi(4, k.segs(n) if k.lod == 0 else mini(6, k.segs(n))) if k.lod < 2 else 4
	var rings: Array = []
	var prev_t: Vector3 = (out[1] - out[0]).normalized()
	var ref: Vector3 = Vector3.UP if absf(prev_t.y) < 0.9 else Vector3.RIGHT
	var side: Vector3 = prev_t.cross(ref).normalized()
	var top: Vector3 = side.cross(prev_t).normalized()
	for i: int in range(out.size()):
		var t: Vector3
		if i == 0:
			t = (out[1] - out[0]).normalized()
		elif i == out.size() - 1:
			t = (out[i] - out[i - 1]).normalized()
		else:
			var t0: Vector3 = (out[i] - out[i - 1]).normalized()
			var t1: Vector3 = (out[i + 1] - out[i]).normalized()
			t = (t0 + t1).normalized()
			if t.length_squared() < 1e-6:
				t = t0
		# 이전 접선에서 새 접선으로 최소 회전(Parallel Transport) 적용
		var axis: Vector3 = prev_t.cross(t)
		if axis.length_squared() > 1e-10:
			var ang: float = acos(clampf(prev_t.dot(t), -1.0, 1.0))
			var q := Quaternion(axis.normalized(), ang)
			side = (q * side).normalized()
		side = (side - t * side.dot(t)).normalized()
		top = side.cross(t).normalized()
		prev_t = t
		var ring: Array = []
		for j: int in range(s):
			var a: float = TAU * float(j) / float(s)
			ring.append(out[i] + (side * cos(a) + top * sin(a)) * radius)
		rings.append(ring)
	k.loft(rings, true, true, true, 1.2)


# 부지 바닥 인입선 철도 궤도(표준궤 1.435m, 침목 + 강철 레일)
static func rail_spur(k: MeshKit, a: Vector3, b: Vector3) -> void:
	if k.lod >= 2:
		return
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 1.0:
		return
	var yaw: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5)
	k.paint(Color("#4f4b44"), 0.94, 0.0, 0.3)
	k.box(Vector3(3.1, 0.08, length), Vector3(0.0, 0.04, 0.0), 0.0)
	if k.lod == 0:
		k.wood(Color("#473524"))
		var n_ties: int = maxi(2, int(length / 0.85))
		for i: int in range(n_ties):
			var tz: float = -length * 0.5 + length * (float(i) + 0.5) / float(n_ties)
			k.box(Vector3(2.35, 0.07, 0.22), Vector3(0.0, 0.09, tz), 0.0)
	k.steel()
	for s: float in [-0.7535, 0.7535]:
		k.box(Vector3(0.08, 0.14, length), Vector3(s, 0.16, 0.0), 0.0)
	k.xf = keep


# 테이퍼드 산업 굴뚝(항공장애 도색 띠, 점검 플랫폼, 상단 적색 항공등)
static func chimney(k: MeshKit, base_pos: Vector3, r_bot: float, r_top: float, height: float, brick: bool = false, stripes: bool = true) -> void:
	if k.lod >= 2:
		k.paint(C_BRICK if brick else C_CONCRETE, 0.82, 0.0, 0.45)
		k.cone(r_bot, r_top, height, base_pos + Vector3(0.0, height * 0.5, 0.0), "y", 18)
		return
	k.paint(C_CONCRETE_DARK, 0.85, 0.0, 0.5)
	k.lathe([[0.0, r_bot * 1.28], [1.4, r_bot * 1.18], [1.8, r_bot * 1.02]], base_pos, "y", 16)
	if stripes and not brick:
		var band_h: float = height * 0.22
		var y1: float = height - band_h * 2.0
		var y2: float = height - band_h
		var r1: float = lerpf(r_bot, r_top, y1 / height)
		var r2: float = lerpf(r_bot, r_top, y2 / height)
		k.paint(C_CONCRETE, 0.82, 0.0, 0.42)
		k.lathe([[1.6, r_bot], [y1, r1]], base_pos, "y", 20, 0.6, false)
		k.paint(C_SAFETY_R, 0.55, 0.0, 0.25)
		k.lathe([[y1, r1], [y2, r2]], base_pos, "y", 20, 0.6, false)
		k.paint(C_WHITE_WALL, 0.65, 0.0, 0.25)
		k.lathe([[y2, r2], [height - band_h * 0.45, lerpf(r_bot, r_top, (height - band_h * 0.45) / height)]], base_pos, "y", 20, 0.6, false)
		k.paint(C_SAFETY_R, 0.55, 0.0, 0.25)
		k.lathe([[height - band_h * 0.45, lerpf(r_bot, r_top, (height - band_h * 0.45) / height)], [height, r_top]], base_pos, "y", 20, 0.6, true)
	else:
		k.paint(C_BRICK if brick else C_CONCRETE, 0.84, 0.0, 0.48)
		k.lathe([[1.6, r_bot], [height - 0.5, r_top * 1.02], [height, r_top * 1.12]], base_pos, "y", 20)
	k.paint(Color("#09090b"), 1.0, 0.0, 0.0)
	k.cyl(r_top * 0.78, 0.08, base_pos + Vector3(0.0, height + 0.02, 0.0), "y", 14)
	k.iron()
	for frac: float in [0.35, 0.62, 0.88]:
		var ry: float = height * frac
		var rr: float = lerpf(r_bot, r_top, frac)
		k.cyl(rr + 0.09, 0.14, base_pos + Vector3(0.0, ry, 0.0), "y", 18)
	if k.lod == 0:
		var py: float = height * 0.82
		var pr: float = lerpf(r_bot, r_top, 0.82)
		k.iron()
		k.cyl(pr + 0.65, 0.12, base_pos + Vector3(0.0, py, 0.0), "y", 16)
		for j: int in range(12):
			var a: float = TAU * float(j) / 12.0
			k.box(Vector3(0.05, 1.0, 0.05), base_pos + Vector3(cos(a) * (pr + 0.60), py + 0.55, sin(a) * (pr + 0.60)), 0.0)
		var rail_pts: Array = []
		for j: int in range(13):
			var a: float = TAU * float(j) / 12.0
			rail_pts.append(base_pos + Vector3(cos(a) * (pr + 0.60), py + 1.02, sin(a) * (pr + 0.60)))
		k.tube(rail_pts, 0.035, 5)
		for dx: float in [-0.20, 0.20]:
			k.tube([base_pos + Vector3(dx, 1.5, r_bot + 0.16), base_pos + Vector3(dx, py + 0.2, pr + 0.22)], 0.025, 5)
	k.glow(Color("#ff2820"), 0.95, true)
	for s: float in [-1.0, 1.0]:
		k.ball(0.18, base_pos + Vector3(s * (r_top + 0.15), height - 0.1, 0.0), 8)


# 박공 지붕 산업 홀(기둥 리브, 리세스 창문, 처마, 선택적 모니터 천창)
static func gabled_hall(k: MeshKit, pos: Vector3, w: float, wall_h: float, roof_h: float, length: float, wall_col: Color, roof_col: Color, monitor: bool = true, yaw: float = 0.0, lit: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var hw: float = w * 0.5
	var hl: float = length * 0.5
	k.paint(wall_col, 0.72, 0.08, 0.35)
	var prof: Array = [
		Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw, wall_h),
		Vector2(0.0, wall_h + roof_h), Vector2(-hw, wall_h),
	]
	k.extrude(prof, -hl, hl, 0.35)
	var slope_len: float = sqrt(hw * hw + roof_h * roof_h) + 0.5
	var slope_ang: float = atan2(roof_h, hw)
	k.paint(roof_col, 0.62, 0.25, 0.35)
	for s: float in [-1.0, 1.0]:
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, s * slope_ang), Vector3(s * hw * 0.5, wall_h + roof_h * 0.5 + 0.12, 0.0))
		k.box(Vector3(slope_len, 0.22, length + 0.7), Vector3.ZERO, 0.02)
		k.xf = rk
	k.paint(roof_col.darkened(0.15), 0.55, 0.3, 0.3)
	k.box(Vector3(0.42, 0.24, length + 0.75), Vector3(0.0, wall_h + roof_h + 0.22, 0.0), 0.02)
	if monitor and k.lod < 2:
		var mw: float = w * 0.34
		var mh: float = maxf(1.3, roof_h * 0.65)
		var my: float = wall_h + roof_h * 0.72
		var ml: float = length * 0.78
		k.paint(wall_col.darkened(0.08), 0.65, 0.15, 0.3)
		k.box(Vector3(mw, mh, ml), Vector3(0.0, my + mh * 0.5, 0.0), 0.02)
		k.paint(roof_col, 0.6, 0.25, 0.3)
		k.extrude([Vector2(-mw * 0.56, my + mh - 0.05), Vector2(mw * 0.56, my + mh - 0.05), Vector2(0.0, my + mh + mh * 0.42)], -ml * 0.52, ml * 0.52, 0.3)
		if lit:
			k.lit_glass()
		else:
			k.glass()
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.08, mh * 0.55, ml * 0.88), Vector3(s * (mw * 0.5 + 0.01), my + mh * 0.52, 0.0), 0.0)
	if k.lod < 2:
		k.paint(C_CONCRETE_DARK, 0.85, 0.0, 0.5)
		k.box(Vector3(w + 0.24, 0.9, length + 0.24), Vector3(0.0, 0.45, 0.0), 0.02)
		var bays: int = maxi(2, int(length / 4.2))
		var bay_l: float = length / float(bays)
		for s: float in [-1.0, 1.0]:
			if k.lod == 0:
				k.paint(wall_col.darkened(0.16), 0.7, 0.1, 0.4)
				for i: int in range(bays + 1):
					var pz: float = -hl + bay_l * float(i)
					k.box(Vector3(0.24, wall_h, 0.30), Vector3(s * (hw + 0.06), wall_h * 0.5, pz), 0.015)
			var win_y: float = wall_h * 0.72
			var win_h: float = minf(1.85, wall_h * 0.28)
			var win_w: float = bay_l * 0.68
			for i: int in range(bays):
				var wz: float = -hl + bay_l * (float(i) + 0.5)
				window_recess_x(k, s, s * hw, win_y, wz, win_w, win_h, lit)
	k.xf = keep


# 톱날 지붕(Sawtooth Roof) 공장동 — 볼록 삼각 톱날 모듈을 bay_count개 이어붙여 뒤집힌 면 0 보장
static func sawtooth_hall(k: MeshKit, pos: Vector3, w: float, wall_h: float, tooth_h: float, length: float, bays: int, wall_col: Color, roof_col: Color, yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var hw: float = w * 0.5
	var hl: float = length * 0.5
	# 본체 직육면체 벽
	k.paint(wall_col, 0.76, 0.05, 0.38)
	k.box(Vector3(w, wall_h, length), Vector3(0.0, wall_h * 0.5, 0.0), 0.03)
	# 연속 톱날 지붕 모듈(X축을 따라 bays개)
	var bw: float = w / float(bays)
	var use_bays: int = bays if k.lod < 2 else maxi(2, bays / 2)
	var ubw: float = w / float(use_bays)
	for i: int in range(use_bays):
		var x0: float = -hw + ubw * float(i)
		var x1: float = x0 + ubw
		var xm: float = x0 + ubw * 0.16
		k.paint(wall_col.darkened(0.05), 0.74, 0.06, 0.35)
		k.extrude([Vector2(x0, wall_h), Vector2(x1, wall_h), Vector2(xm, wall_h + tooth_h)], -hl, hl, 0.35)
		# 경사 지붕 덮개판
		var dx: float = x1 - xm
		var slen: float = sqrt(dx * dx + tooth_h * tooth_h) + 0.25
		var sang: float = atan2(tooth_h, dx)
		k.paint(roof_col, 0.62, 0.2, 0.35)
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sang), Vector3((xm + x1) * 0.5, wall_h + tooth_h * 0.5 + 0.12, 0.0))
		k.box(Vector3(slen, 0.18, length + 0.35), Vector3.ZERO, 0.015)
		k.xf = rk
		# 가파른 북측 채광 유리면
		if k.lod < 2:
			var gdx: float = xm - x0
			var glen: float = sqrt(gdx * gdx + tooth_h * tooth_h) * 0.78
			var gang: float = atan2(tooth_h, gdx)
			var gk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, -gang), Vector3((x0 + xm) * 0.5 - 0.05, wall_h + tooth_h * 0.5, 0.0))
			k.lit_glass()
			k.box(Vector3(glen, 0.10, length * 0.90), Vector3.ZERO, 0.0)
			k.xf = gk
	if k.lod < 2:
		k.paint(C_CONCRETE_DARK, 0.85, 0.0, 0.5)
		k.box(Vector3(w + 0.2, 0.85, length + 0.2), Vector3(0.0, 0.42, 0.0), 0.02)
		var wbays: int = maxi(2, int(length / 4.2))
		var bl: float = length / float(wbays)
		for s: float in [-1.0, 1.0]:
			for i: int in range(wbays):
				window_recess_x(k, s, s * hw, wall_h * 0.62, -hl + bl * (float(i) + 0.5), bl * 0.65, minf(2.0, wall_h * 0.32), true)
		for i: int in range(bays):
			var wx: float = -hw + bw * (float(i) + 0.5)
			window_recess_z(k, -1.0, wx, wall_h * 0.64, -hl, bw * 0.58, minf(1.8, wall_h * 0.28), true)
			window_recess_z(k, 1.0, wx, wall_h * 0.64, hl, bw * 0.58, minf(1.8, wall_h * 0.28), true)
	k.xf = keep


# X면(벽면 절대 x_face, 바깥 방향 side = -1 또는 +1)에 리세스 프레임 창문
static func window_recess_x(k: MeshKit, side: float, x_face: float, y: float, z: float, w: float, h: float, lit: bool = true, frame_col: Color = Color("#3a4048")) -> void:
	k.paint(frame_col, 0.45, 0.55, 0.2)
	k.box(Vector3(0.14, h + 0.16, w + 0.16), Vector3(x_face + side * 0.02, y, z), 0.01)
	if lit:
		k.lit_glass()
	else:
		k.glass()
	k.box(Vector3(0.06, h, w), Vector3(x_face + side * 0.075, y, z), 0.0)
	if k.lod == 0:
		k.paint(frame_col, 0.45, 0.55, 0.2)
		k.box(Vector3(0.08, 0.06, w), Vector3(x_face + side * 0.09, y, z), 0.0)
		var cols: int = maxi(1, int(w / 0.85))
		for c: int in range(1, cols):
			var cz: float = z - w * 0.5 + w * float(c) / float(cols)
			k.box(Vector3(0.08, h, 0.055), Vector3(x_face + side * 0.09, y, cz), 0.0)


# Z면(벽면 절대 z_face, 바깥 방향 side = -1 또는 +1)에 리세스 프레임 창문
static func window_recess_z(k: MeshKit, side: float, x: float, y: float, z_face: float, w: float, h: float, lit: bool = true, frame_col: Color = Color("#3a4048")) -> void:
	k.paint(frame_col, 0.45, 0.55, 0.2)
	k.box(Vector3(w + 0.16, h + 0.16, 0.14), Vector3(x, y, z_face + side * 0.02), 0.01)
	if lit:
		k.lit_glass()
	else:
		k.glass()
	k.box(Vector3(w, h, 0.06), Vector3(x, y, z_face + side * 0.075), 0.0)
	if k.lod == 0:
		k.paint(frame_col, 0.45, 0.55, 0.2)
		k.box(Vector3(w, 0.06, 0.08), Vector3(x, y, z_face + side * 0.09), 0.0)
		var cols: int = maxi(1, int(w / 0.85))
		for c: int in range(1, cols):
			var cx: float = x - w * 0.5 + w * float(c) / float(cols)
			k.box(Vector3(0.055, h, 0.08), Vector3(cx, y, z_face + side * 0.09), 0.0)


# 대형 롤업 화물 출입구(셔터 문 + 안전 노란 볼라드)
static func industrial_door_z(k: MeshKit, pos: Vector3, dir_z: float, w: float = 4.2, h: float = 4.4, open_glow: Color = Color.TRANSPARENT) -> void:
	if k.lod >= 2:
		return
	k.paint(C_STEEL_DARK, 0.5, 0.5, 0.35)
	k.box(Vector3(w + 0.4, h + 0.3, 0.24), pos + Vector3(0.0, h * 0.5, dir_z * 0.06), 0.02)
	if open_glow.a > 0.01:
		k.glow(open_glow, 0.55, false)
		k.box(Vector3(w - 0.1, h - 0.2, 0.08), pos + Vector3(0.0, h * 0.5, dir_z * 0.12), 0.0)
		k.paint(C_GALV, 0.45, 0.65, 0.3)
		k.box(Vector3(w, h * 0.35, 0.14), pos + Vector3(0.0, h * 0.82, dir_z * 0.14), 0.0)
	else:
		k.paint(C_GALV, 0.48, 0.65, 0.35)
		k.box(Vector3(w, h, 0.12), pos + Vector3(0.0, h * 0.5, dir_z * 0.12), 0.0)
		if k.lod == 0:
			k.paint(C_STEEL_DARK, 0.5, 0.6, 0.4)
			for i: int in range(1, 6):
				k.box(Vector3(w, 0.05, 0.16), pos + Vector3(0.0, h * float(i) / 6.0, dir_z * 0.13), 0.0)
	k.livery(1, 0.4, 0.1, 0.25)
	k.box(Vector3(w + 1.0, 0.22, 1.3), pos + Vector3(0.0, h + 0.28, dir_z * 0.68), 0.02)
	if k.lod == 0:
		k.paint(C_SAFETY_Y, 0.45, 0.1, 0.2)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.11, 1.1, pos + Vector3(s * (w * 0.5 + 0.35), 0.55, dir_z * 0.55), "y", 8)


# 경사 컨베이어 브리지(아치 덮개, 강철 트러스 프레임, 중간 지지 교각)
static func conveyor(k: MeshKit, a: Vector3, b: Vector3, width: float = 1.6, covered: bool = true, supports: int = 2) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.5:
		return
	var mid: Vector3 = (a + b) * 0.5
	var horiz: float = Vector2(d.x, d.z).length()
	var yaw: float = atan2(d.x, d.z)
	var pitch: float = -atan2(d.y, maxf(0.001, horiz))
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), mid)
	if k.lod >= 2:
		k.paint(C_GALV if covered else C_STEEL_DARK, 0.55, 0.45, 0.4)
		k.box(Vector3(width, 1.3 if covered else 0.5, length), Vector3.ZERO, 0.0)
		k.xf = keep
		return
	k.paint(C_STEEL_DARK, 0.55, 0.6, 0.45)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, 0.65, length), Vector3(s * width * 0.5, -0.15, 0.0), 0.0)
	k.paint(Color("#25272b"), 0.85, 0.0, 0.4)
	k.box(Vector3(width * 0.82, 0.14, length), Vector3(0.0, 0.06, 0.0), 0.0)
	if covered:
		k.paint(C_GALV, 0.45, 0.6, 0.32)
		var arch: Array = MeshKit.arch_profile(width + 0.18, 0.12, 0.72, 1.32, 8 if k.lod == 0 else 5)
		k.extrude(arch, -length * 0.5, length * 0.5, 0.5)
		if k.lod == 0:
			k.paint(C_STEEL_DARK, 0.5, 0.55, 0.35)
			var ribs: int = maxi(2, int(length / 3.2))
			for i: int in range(ribs + 1):
				var rz: float = -length * 0.5 + length * float(i) / float(ribs)
				k.box(Vector3(width + 0.28, 0.12, 0.12), Vector3(0.0, 0.72, rz), 0.0)
	if k.lod == 0:
		k.iron()
		k.box(Vector3(0.55, 0.08, length), Vector3(width * 0.5 + 0.32, -0.35, 0.0), 0.0)
		k.box(Vector3(0.05, 0.05, length), Vector3(width * 0.5 + 0.58, 0.55, 0.0), 0.0)
		var posts: int = maxi(2, int(length / 2.6))
		for i: int in range(posts + 1):
			var pz: float = -length * 0.5 + length * float(i) / float(posts)
			k.box(Vector3(0.05, 0.92, 0.05), Vector3(width * 0.5 + 0.58, 0.10, pz), 0.0)
	k.xf = keep
	if supports > 0:
		k.paint(C_STEEL_DARK, 0.55, 0.6, 0.45)
		for i: int in range(1, supports + 1):
			var t: float = float(i) / float(supports + 1)
			var pt: Vector3 = a.lerp(b, t)
			var py: float = pt.y - 0.35
			if py < 1.2:
				continue
			var side_v := Vector3(cos(yaw), 0.0, -sin(yaw))
			for s: float in [-1.0, 1.0]:
				var top_p := Vector3(pt.x, py, pt.z) + side_v * (s * width * 0.45)
				var bot_p := Vector3(pt.x, 0.14, pt.z) + side_v * (s * (width * 0.45 + py * 0.10))
				k.tube([bot_p, top_p], 0.16, 6)
			k.tube([
				Vector3(pt.x, py * 0.5, pt.z) - side_v * (width * 0.45 + py * 0.05),
				Vector3(pt.x, py * 0.5, pt.z) + side_v * (width * 0.45 + py * 0.05),
			], 0.10, 6)


# 울퉁불퉁한 원료 야적 더미(석탄, 철광석, 석회석, 규사 등)
static func cargo_pile(k: MeshKit, center: Vector3, size_xz: Vector2, height: float, col: Color, seed_val: int = 11, bunker: bool = true) -> void:
	if bunker and k.lod < 2:
		k.paint(C_CONCRETE, 0.88, 0.0, 0.48)
		var bw: float = size_xz.x + 1.0
		var bd: float = size_xz.y + 1.0
		var bh: float = minf(2.2, height * 0.55)
		k.box(Vector3(bw, bh, 0.45), center + Vector3(0.0, bh * 0.5, -bd * 0.5), 0.02)
		k.box(Vector3(0.45, bh, bd), center + Vector3(-bw * 0.5, bh * 0.5, 0.0), 0.02)
		k.box(Vector3(0.45, bh, bd), center + Vector3(bw * 0.5, bh * 0.5, 0.0), 0.02)
	if k.lod >= 2:
		k.paint(col, 0.85, 0.05, 0.1)
		k.cone(minf(size_xz.x, size_xz.y) * 0.48, 0.4, height, center + Vector3(0.0, height * 0.5, 0.0), "y", 18)
		return
	k.paint(col, 0.78, 0.08, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var nx: int = 10 if k.lod == 0 else 5
	var nz: int = 10 if k.lod == 0 else 5
	var grid: Array = []
	for iz: int in range(nz + 1):
		var row: Array = []
		for ix: int in range(nx + 1):
			var u: float = float(ix) / float(nx) * 2.0 - 1.0
			var v: float = float(iz) / float(nz) * 2.0 - 1.0
			var edge: bool = ix == 0 or iz == 0 or ix == nx or iz == nz
			var dome: float = maxf(0.0, (1.0 - u * u) * (1.0 - v * v))
			var y: float = 0.0 if edge else (height * pow(dome, 0.72) + rng.randf_range(-0.22, 0.25) * dome)
			row.append(center + Vector3(u * size_xz.x * 0.5, y, v * size_xz.y * 0.5))
		grid.append(row)
	for iz: int in range(nz):
		for ix: int in range(nx):
			k.tri(grid[iz][ix], grid[iz][ix + 1], grid[iz + 1][ix + 1])
			k.tri(grid[iz][ix], grid[iz + 1][ix + 1], grid[iz + 1][ix])
	if k.lod == 0:
		for _n: int in range(36):
			var u: float = rng.randf_range(-0.75, 0.75)
			var v: float = rng.randf_range(-0.75, 0.75)
			var dome: float = maxf(0.0, (1.0 - u * u) * (1.0 - v * v))
			var y: float = height * pow(dome, 0.72)
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), center + Vector3(u * size_xz.x * 0.5, y, v * size_xz.y * 0.5))
			k.box(Vector3(rng.randf_range(0.35, 0.85), rng.randf_range(0.28, 0.62), rng.randf_range(0.35, 0.85)), Vector3.ZERO, 0.0)
			k.xf = keep


# 원통형 산업 사일로
static func silo(k: MeshKit, base_pos: Vector3, r: float, h: float, col: Color = C_CONCRETE, dome: bool = true) -> void:
	if k.lod >= 2:
		k.paint(col, 0.72, 0.15, 0.35)
		k.cyl(r, h, base_pos + Vector3(0.0, h * 0.5, 0.0), "y", 18)
		return
	k.paint(col, 0.68, 0.2, 0.35)
	if dome:
		k.lathe([
			[0.0, r * 1.04], [0.4, r], [h, r],
			[h + r * 0.28, r * 0.82], [h + r * 0.52, r * 0.45], [h + r * 0.62, 0.04],
		], base_pos, "y", 22, 0.65)
	else:
		k.lathe([[0.0, r * 1.04], [0.4, r], [h, r], [h + r * 0.42, 0.15]], base_pos, "y", 22, 0.45)
	if k.lod == 0:
		k.paint(col.darkened(0.18), 0.55, 0.45, 0.35)
		for frac: float in [0.28, 0.56, 0.84, 0.99]:
			k.cyl(r + 0.07, 0.14, base_pos + Vector3(0.0, h * frac, 0.0), "y", 20)
		k.iron()
		var rail_pts: Array = []
		for j: int in range(13):
			var a: float = TAU * float(j) / 12.0
			var rx: float = cos(a) * (r * 0.94)
			var rz: float = sin(a) * (r * 0.94)
			rail_pts.append(base_pos + Vector3(rx, h + 1.05, rz))
			if j < 12:
				k.box(Vector3(0.05, 1.0, 0.05), base_pos + Vector3(rx, h + 0.55, rz), 0.0)
		k.tube(rail_pts, 0.032, 5)


# 구형 압력 저장 탱크(LPG/수소/화학) + 지지각 6개 + 적도 보강띠
static func sphere_tank(k: MeshKit, base_pos: Vector3, r: float, col: Color = C_WHITE_WALL, band_col: Color = Color("#1e6fb8")) -> void:
	var cy: float = r + 1.65
	if k.lod >= 2:
		k.paint(col, 0.42, 0.25, 0.18)
		k.ball(r, base_pos + Vector3(0.0, cy, 0.0), 12)
		return
	k.paint(col, 0.38, 0.28, 0.18)
	k.ball(r, base_pos + Vector3(0.0, cy, 0.0), 22 if k.lod == 0 else 12)
	k.paint(band_col, 0.36, 0.2, 0.15)
	k.cyl(r + 0.05, r * 0.16, base_pos + Vector3(0.0, cy, 0.0), "y", 22 if k.lod == 0 else 12)
	k.paint(C_STEEL_DARK, 0.52, 0.6, 0.35)
	var legs: int = 6 if k.lod == 0 else 4
	for i: int in range(legs):
		var a: float = TAU * float(i) / float(legs)
		var lx: float = cos(a) * (r * 0.95)
		var lz: float = sin(a) * (r * 0.95)
		k.tube([base_pos + Vector3(lx * 1.08, 0.0, lz * 1.08), base_pos + Vector3(lx, cy + 0.3, lz)], r * 0.065, 8 if k.lod == 0 else 5)
		if k.lod == 0:
			var a2: float = TAU * float(i + 1) / float(legs)
			var lx2: float = cos(a2) * (r * 0.95)
			var lz2: float = sin(a2) * (r * 0.95)
			k.tube([base_pos + Vector3(lx * 1.04, cy * 0.35, lz * 1.04), base_pos + Vector3(lx2 * 1.04, cy * 0.35, lz2 * 1.04)], r * 0.032, 5)
	if k.lod == 0:
		k.iron()
		k.cyl(r * 0.36, 0.12, base_pos + Vector3(0.0, cy + r + 0.12, 0.0), "y", 12)
		k.cyl(0.18, 0.7, base_pos + Vector3(0.0, cy + r + 0.45, 0.0), "y", 8)


# 저상 원통 저장 탱크(원유/정유/물 탱크 + 외벽 나선 계단)
static func cyl_tank(k: MeshKit, base_pos: Vector3, r: float, h: float, col: Color = C_WHITE_WALL, band_col: Color = C_SAFETY_R) -> void:
	if k.lod >= 2:
		k.paint(col, 0.5, 0.25, 0.25)
		k.cyl(r, h, base_pos + Vector3(0.0, h * 0.5, 0.0), "y", 18)
		return
	k.paint(col, 0.46, 0.28, 0.28)
	k.lathe([[0.0, r * 1.03], [0.35, r], [h, r], [h + r * 0.14, 0.05]], base_pos, "y", 26 if k.lod == 0 else 14, 0.45)
	k.paint(band_col, 0.4, 0.15, 0.2)
	k.cyl(r + 0.04, h * 0.11, base_pos + Vector3(0.0, h * 0.78, 0.0), "y", 26 if k.lod == 0 else 14)
	if k.lod == 0:
		# 외벽에 밀착된 나선형 점검 계단(스트링어 빔 + 연속 디딤판 + 난간)
		k.iron()
		var steps: int = maxi(12, int(h * 2.2))
		var stringer_pts: Array = []
		var rail_pts: Array = []
		for i: int in range(steps):
			var t: float = float(i) / float(steps - 1)
			var a: float = t * PI * 1.05
			var sx: float = cos(a) * (r + 0.36)
			var sz: float = sin(a) * (r + 0.36)
			var sy: float = 0.22 + t * (h - 0.32)
			var keep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), base_pos + Vector3(sx, sy, sz))
			k.box(Vector3(0.76, 0.08, 0.42), Vector3.ZERO, 0.0)
			k.xf = keep
			stringer_pts.append(base_pos + Vector3(cos(a) * (r + 0.72), sy - 0.06, sin(a) * (r + 0.72)))
			rail_pts.append(base_pos + Vector3(cos(a) * (r + 0.72), sy + 0.92, sin(a) * (r + 0.72)))
		k.tube(stringer_pts, 0.075, 5)
		k.tube(rail_pts, 0.036, 5)


# 철골 트러스 기둥(4각 기둥 + X 브레이싱)
static func truss_tower(k: MeshKit, base_pos: Vector3, w_bot: float, w_top: float, height: float, tiers: int = 5, col: Color = C_STEEL_DARK) -> void:
	k.paint(col, 0.52, 0.65, 0.42)
	if k.lod >= 2:
		k.lathe([[0.0, w_bot * 0.6], [height, w_top * 0.6]], base_pos, "y", 15)
		return
	var hb: float = w_bot * 0.5
	var ht: float = w_top * 0.5
	var r_leg: float = maxf(0.11, w_bot * 0.045)
	var r_brace: float = r_leg * 0.62
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.tube([base_pos + Vector3(sx * hb, 0.0, sz * hb), base_pos + Vector3(sx * ht, height, sz * ht)], r_leg, 6)
	var use_tiers: int = tiers if k.lod == 0 else maxi(2, tiers / 3)
	for i: int in range(use_tiers):
		var t0: float = float(i) / float(use_tiers)
		var t1: float = float(i + 1) / float(use_tiers)
		var y0: float = height * t0
		var y1: float = height * t1
		var w0: float = lerpf(hb, ht, t0)
		var w1: float = lerpf(hb, ht, t1)
		var c0: Array = [
			base_pos + Vector3(-w0, y0, -w0), base_pos + Vector3(w0, y0, -w0),
			base_pos + Vector3(w0, y0, w0), base_pos + Vector3(-w0, y0, w0),
		]
		var c1: Array = [
			base_pos + Vector3(-w1, y1, -w1), base_pos + Vector3(w1, y1, -w1),
			base_pos + Vector3(w1, y1, w1), base_pos + Vector3(-w1, y1, w1),
		]
		for f: int in range(4):
			var fn: int = (f + 1) % 4
			k.tube([c1[f], c1[fn]], r_brace, 5)
			if k.lod == 0:
				k.tube([c0[f], c1[fn]], r_brace * 0.85, 4)
				k.tube([c0[fn], c1[f]], r_brace * 0.85, 4)


# 산업용 고가 배관 랙
static func pipe_rack(k: MeshKit, a: Vector3, b: Vector3, height: float = 5.2, pipe_count: int = 3, cols: Array = [C_GALV, C_STEEL_WALL, C_SAFETY_Y]) -> void:
	if k.lod >= 2:
		return
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 1.0:
		return
	var yaw: float = atan2(d.x, d.z)
	var side_v := Vector3(cos(yaw), 0.0, -sin(yaw))
	var spread: float = maxf(1.2, float(pipe_count) * 0.55)
	for p: int in range(pipe_count):
		var off: float = -spread * 0.5 + spread * (float(p) + 0.5) / float(pipe_count)
		var pcol: Color = cols[p % cols.size()]
		k.paint(pcol, 0.36, 0.78, 0.25)
		k.tube([a + Vector3(0.0, height, 0.0) + side_v * off, b + Vector3(0.0, height, 0.0) + side_v * off], 0.20 if p == 0 else 0.15, 10 if k.lod == 0 else 6)
	k.paint(C_STEEL_DARK, 0.55, 0.6, 0.4)
	var n_frames: int = maxi(2, int(length / 6.5) + 1)
	for i: int in range(n_frames):
		var t: float = float(i) / float(n_frames - 1)
		var pt: Vector3 = a.lerp(b, t)
		for s: float in [-1.0, 1.0]:
			k.tube([pt + side_v * (s * spread * 0.62), pt + Vector3(0.0, height - 0.15, 0.0) + side_v * (s * spread * 0.62)], 0.11, 6)
		k.tube([
			pt + Vector3(0.0, height - 0.18, 0.0) - side_v * (spread * 0.68),
			pt + Vector3(0.0, height - 0.18, 0.0) + side_v * (spread * 0.68),
		], 0.11, 6)


# 40ft / 20ft 표준 해상 컨테이너(골판 리브 포함)
static func container_box(k: MeshKit, pos: Vector3, length: float = 12.0, col: Color = Color("#b8332a"), yaw: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	k.paint(col, 0.48, 0.35, 0.28)
	k.box(Vector3(2.44, 2.59, length), Vector3(0.0, 1.295, 0.0), 0.02)
	if k.lod == 0:
		k.paint(col.darkened(0.14), 0.52, 0.4, 0.35)
		var ribs: int = maxi(4, int(length / 0.85))
		for i: int in range(1, ribs):
			var rz: float = -length * 0.5 + length * float(i) / float(ribs)
			k.box(Vector3(2.50, 2.25, 0.12), Vector3(0.0, 1.30, rz), 0.0)
	k.xf = keep


# 야드 갠트리 크레인(레일 주행형 / 캔틸레버 옵션) — X가 스팬 폭, Z가 주행 방향
static func gantry_crane(k: MeshKit, pos: Vector3, span_x: float = 16.0, height: float = 14.0, overhang_neg_x: float = 0.0, col: Color = C_SAFETY_Y, yaw: float = 0.0, trolley_x: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), pos)
	var hx: float = span_x * 0.5
	var leg_z: float = 3.2
	if k.lod >= 2:
		k.paint(col, 0.45, 0.45, 0.25)
		for sx: float in [-hx, hx]:
			k.box(Vector3(0.9, height, 1.4), Vector3(sx, height * 0.5, 0.0), 0.0)
		k.box(Vector3(span_x + overhang_neg_x + 2.0, 1.5, 2.0), Vector3(-overhang_neg_x * 0.5, height + 0.5, 0.0), 0.0)
		k.xf = keep
		return
	# 하부 주행 대차 빔
	k.paint(C_STEEL_DARK, 0.55, 0.6, 0.4)
	for sx: float in [-hx, hx]:
		k.box(Vector3(1.1, 0.85, leg_z * 2.3), Vector3(sx, 0.55, 0.0), 0.03)
	# 양측 A-프레임 다리
	k.paint(col, 0.42, 0.45, 0.28)
	for sx: float in [-hx, hx]:
		for sz: float in [-1.0, 1.0]:
			k.tube([Vector3(sx, 0.85, sz * leg_z), Vector3(sx, height, sz * 0.85)], 0.34, 8 if k.lod == 0 else 5)
		k.tube([Vector3(sx, height * 0.48, -leg_z * 0.68), Vector3(sx, height * 0.48, leg_z * 0.68)], 0.24, 6)
	# 상부 쌍둥이 박스 거더 빔
	var total_w: float = span_x + overhang_neg_x + 2.2
	var cx: float = -overhang_neg_x * 0.5
	for sz: float in [-0.85, 0.85]:
		k.box(Vector3(total_w, 1.35, 0.52), Vector3(cx, height + 0.45, sz), 0.03)
	# 캔틸레버 장력 케이블(overhang이 있을 때)
	if overhang_neg_x > 1.0:
		var tower_h: float = height + overhang_neg_x * 0.58
		for sz: float in [-0.85, 0.85]:
			k.tube([Vector3(-hx, height + 0.6, sz), Vector3(-hx, tower_h, sz)], 0.30, 6)
			k.tube([Vector3(hx, height + 0.6, sz), Vector3(-hx, tower_h, sz)], 0.16, 5)
			k.tube([Vector3(-hx - overhang_neg_x, height + 0.6, sz), Vector3(-hx, tower_h, sz)], 0.14, 5)
		k.tube([Vector3(-hx, tower_h, -0.95), Vector3(-hx, tower_h, 0.95)], 0.22, 6)
		k.glow(Color("#ff2820"), 0.95, true)
		k.ball(0.22, Vector3(-hx, tower_h + 0.35, 0.0), 8)
	# 주행 트롤리 + 운전실 + 호이스트 케이블 + 스프레더
	k.paint(C_WHITE_WALL, 0.4, 0.2, 0.2)
	k.box(Vector3(2.4, 1.1, 2.2), Vector3(trolley_x, height + 1.25, 0.0), 0.03)
	k.lit_glass()
	k.box(Vector3(1.6, 0.85, 1.4), Vector3(trolley_x, height - 0.8, 0.0), 0.0)
	if k.lod == 0:
		k.iron()
		for dx: float in [-0.75, 0.75]:
			for dz: float in [-0.45, 0.45]:
				k.tube([Vector3(trolley_x + dx, height - 1.1, dz), Vector3(trolley_x + dx, height * 0.42, dz)], 0.04, 5)
		k.paint(C_SAFETY_Y, 0.45, 0.4, 0.3)
		k.box(Vector3(2.3, 0.42, 2.4), Vector3(trolley_x, height * 0.40, 0.0), 0.02)
	# 작업 조명
	k.glow(Color("#ffe8ad"), 0.95, true)
	for sx: float in [-hx, hx]:
		k.box(Vector3(0.45, 0.16, 0.45), Vector3(sx, height - 0.35, 0.0), 0.0)
	k.xf = keep


# 침엽수(부지 조경·목재 단지·농장·바이오 캠퍼스용)
static func tree_pine(k: MeshKit, base_pos: Vector3, h: float = 8.0, col: Color = Color("#2f4f28")) -> void:
	if k.lod >= 2:
		k.paint(col, 0.88, 0.0, 0.2)
		k.cone(h * 0.25, 0.1, h * 0.78, base_pos + Vector3(0.0, h * 0.58, 0.0), "y", 15)
		return
	k.wood(Color("#4e3622"))
	k.cyl(h * 0.042, h * 0.35, base_pos + Vector3(0.0, h * 0.175, 0.0), "y", 8)
	var layers: int = 4 if k.lod == 0 else 2
	for i: int in range(layers):
		var t: float = float(i) / float(layers)
		var r: float = h * 0.28 * (1.0 - t * 0.55)
		var lh: float = h * 0.34
		var ly: float = h * (0.34 + t * 0.48)
		k.paint(col.lightened(t * 0.08), 0.88, 0.0, 0.18)
		k.cone(r, 0.08, lh, base_pos + Vector3(0.0, ly, 0.0), "y", 10 if k.lod == 0 else 6)


# 태양광 패널 어레이(경사 패널 + 알루미늄 지지대)
static func solar_array(k: MeshKit, center: Vector3, rows: int, cols: int, panel_w: float = 2.6, panel_d: float = 1.6, yaw: float = 0.0) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), center)
	var use_r: int = rows if k.lod == 0 else maxi(1, rows / 2)
	var use_c: int = cols if k.lod == 0 else maxi(1, cols / 2)
	var sx: float = panel_w + 0.35
	var sz: float = panel_d + 0.65
	var ox: float = -(float(use_c) - 1.0) * sx * 0.5
	var oz: float = -(float(use_r) - 1.0) * sz * 0.5
	for r: int in range(use_r):
		for c: int in range(use_c):
			var px: float = ox + float(c) * sx
			var pz: float = oz + float(r) * sz
			k.steel()
			k.box(Vector3(0.10, 0.72, 0.10), Vector3(px, 0.36, pz), 0.0)
			var pk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.38), Vector3(px, 0.82, pz))
			k.paint(Color("#0f2148"), 0.34, 0.05, 0.05)
			k.box(Vector3(panel_w, 0.08, panel_d), Vector3.ZERO, 0.01)
			if k.lod == 0:
				k.bright_steel()
				k.box(Vector3(panel_w + 0.08, 0.05, 0.06), Vector3(0.0, 0.02, -panel_d * 0.5), 0.0)
				k.box(Vector3(panel_w + 0.08, 0.05, 0.06), Vector3(0.0, 0.02, panel_d * 0.5), 0.0)
			k.xf = pk
	k.xf = keep


# ==============================================================================
# 산업 1: 탄광 (ind_coal_mine) — 48m x 48m
# 권양탑(Headframe + 쌍둥이 권양 도르래 spin + 경사 백스테이), 권양 기관실,
# 3단 계단식 선탄장(Washery) + 경사 컨베이어, 철도 적하 호퍼, 석탄 더미, 굴뚝.
# ==============================================================================
static func ind_coal_mine(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	base_pad(k, 48.0, 48.0, Color("#494846"), Color("#343434"))

	if lod == 2:
		truss_tower(k, Vector3(-10.0, 0.14, -5.0), 7.6, 5.2, 22.0, 3, C_STEEL_DARK)
		gabled_hall(k, Vector3(8.5, 0.14, -4.0), 11.0, 9.5, 3.0, 17.0, C_STEEL_DARK, C_RUST, false, 0.0, false)
		gabled_hall(k, Vector3(-10.0, 0.14, 13.5), 9.5, 5.8, 2.4, 12.0, C_BRICK, C_STEEL_DARK, false, PI * 0.5, false)
		chimney(k, Vector3(16.5, 0.14, 13.5), 1.4, 0.72, 22.0, true, false)
		cargo_pile(k, Vector3(11.0, 0.14, -15.5), Vector2(14.0, 9.5), 5.2, C_COAL, 21, false)
		return k

	ground_patch(k, Vector3(11.0, 0.0, -15.0), Vector2(20.0, 13.0), Color("#26272b"), 0.96)
	ground_patch(k, Vector3(-10.0, 0.0, -17.0), Vector2(18.0, 9.0), C_GRAVEL, 0.94)
	rail_spur(k, Vector3(-22.5, 0.14, -16.5), Vector3(22.5, 0.14, -16.5))

	# 1. 수갱(Mine Shaft) 콘크리트 갱구 + 대형 강철 권양탑(Headframe)
	var hf := Vector3(-10.0, 0.14, -5.0)
	k.paint(C_CONCRETE_DARK, 0.88, 0.0, 0.55)
	k.box(Vector3(9.4, 2.6, 9.4), hf + Vector3(0.0, 1.3, 0.0), 0.04)
	k.paint(Color("#0c0d10"), 0.95, 0.0, 0.0)
	k.box(Vector3(5.2, 0.25, 5.2), hf + Vector3(0.0, 2.55, 0.0), 0.0)
	truss_tower(k, hf + Vector3(0.0, 2.5, 0.0), 7.6, 5.0, 19.5, 5, Color("#2f353b"))
	# 경사 지지대(Backstay) — 권양 기관실 쪽(+Z)으로 장력을 버티는 A-프레임
	k.paint(Color("#2f353b"), 0.52, 0.62, 0.45)
	for sx: float in [-2.3, 2.3]:
		k.tube([hf + Vector3(sx, 21.2, 1.8), hf + Vector3(sx * 1.45, 0.14, 13.5)], 0.34, 8 if lod == 0 else 5)
		if lod == 0:
			for frac: float in [0.28, 0.55, 0.80]:
				var p0: Vector3 = (hf + Vector3(sx, 21.2, 1.8)).lerp(hf + Vector3(sx * 1.45, 0.14, 13.5), frac)
				var p1: Vector3 = (hf + Vector3(-sx, 21.2, 1.8)).lerp(hf + Vector3(-sx * 1.45, 0.14, 13.5), frac)
				k.tube([p0, p1], 0.12, 5)
	# 상부 권양기 플랫폼 + 쌍둥이 권양 도르래 바퀴(속이 빈 스포크 림)
	k.iron()
	k.box(Vector3(6.4, 0.35, 6.4), hf + Vector3(0.0, 21.6, 0.0), 0.02)
	for dx: float in [-1.2, 1.2]:
		var wc: Vector3 = hf + Vector3(dx, 23.46, 0.0)
		k.livery(1, 0.38, 0.35, 0.3)
		var rim_pts: Array = []
		var rseg: int = 24 if lod == 0 else 12
		for j: int in range(rseg + 1):
			var a: float = TAU * float(j) / float(rseg)
			rim_pts.append(wc + Vector3(0.0, sin(a) * 2.25, cos(a) * 2.25))
		k.tube(rim_pts, 0.17, 8 if lod == 0 else 5)
		k.iron()
		k.cyl(0.45, 0.65, wc, "x", 12)
		var spokes: int = 8 if lod == 0 else 4
		for sp: int in range(spokes):
			var a: float = TAU * float(sp) / float(spokes)
			k.tube([wc, wc + Vector3(0.0, sin(a) * 2.22, cos(a) * 2.22)], 0.085, 5)
		k.steel()
		k.tube([wc + Vector3(0.0, 2.1, 0.5), hf + Vector3(dx, 5.4, 14.5)], 0.05, 5)
		k.tube([wc + Vector3(0.0, 0.0, -2.1), hf + Vector3(dx, 2.5, -2.1)], 0.05, 5)
	# 권양탑 상단 적색 항공장애등
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.20, hf + Vector3(0.0, 26.2, 0.0), 8)
	k.iron()
	k.cyl(0.06, 4.4, hf + Vector3(0.0, 23.8, 0.0), "y", 6)

	# 2. 권양기 기관실(Hoist House, 적벽돌 + 아치 창)
	gabled_hall(k, Vector3(-10.0, 0.14, 14.0), 9.6, 5.8, 2.5, 13.0, C_BRICK, Color("#3a3d42"), false, PI * 0.5, true)
	industrial_door_z(k, Vector3(-10.0, 0.14, 9.2), -1.0, 3.4, 3.8)

	# 3. 대형 다단 선탄장(Coal Washery / Breaker) — X=+8.5, Z=-2.5
	gabled_hall(k, Vector3(8.5, 0.14, -2.0), 11.4, 9.8, 3.2, 16.5, Color("#4c535a"), C_RUST, true, 0.0, true)
	# 선탄장 상부 계단식 분급 타워
	k.paint(Color("#5b636b"), 0.65, 0.35, 0.45)
	k.box(Vector3(7.6, 5.2, 7.6), Vector3(8.5, 13.8, -5.2), 0.04)
	k.livery(1, 0.4, 0.15, 0.25)
	k.box(Vector3(11.6, 0.75, 16.7), Vector3(8.5, 8.8, -2.0), 0.01)
	window_recess_z(k, -1.0, 8.5, 14.4, -9.0, 4.6, 1.5, true)
	# 철도 궤도 위로 걸친 석탄 적하 호퍼 브리지(X=-2, Z=-16.5)
	k.paint(C_STEEL_DARK, 0.58, 0.55, 0.48)
	for sx: float in [-4.5, 0.5]:
		k.box(Vector3(0.65, 6.2, 4.6), Vector3(sx, 3.24, -16.5), 0.02)
	k.box(Vector3(6.2, 3.6, 5.0), Vector3(-2.0, 7.8, -16.5), 0.04)
	k.paint(C_RUST, 0.65, 0.45, 0.5)
	k.lathe([[4.6, 0.9], [6.2, 2.2]], Vector3(-2.0, 0.0, -16.5), "y", 10)
	# 경사 컨베이어 2줄: 수갱 -> 선탄장 상부, 선탄장 -> 철도 적하 호퍼
	conveyor(k, hf + Vector3(3.8, 3.5, 0.0), Vector3(5.2, 14.2, -5.0), 1.8, true, 2)
	conveyor(k, Vector3(6.5, 9.5, -9.8), Vector3(-1.2, 8.8, -15.8), 1.7, true, 1)

	# 4. 대형 석탄 야적장 + 보일러 굴뚝 + 탄광 사무동
	cargo_pile(k, Vector3(13.5, 0.14, -15.0), Vector2(12.5, 8.2), 5.0, C_COAL, 21, true)
	cargo_pile(k, Vector3(17.0, 0.14, 3.5), Vector2(8.0, 9.0), 3.8, C_COAL, 29, false)
	chimney(k, Vector3(16.5, 0.14, 13.5), 1.45, 0.72, 22.0, true, false)
	# 보일러실
	k.paint(C_BRICK_DARK, 0.84, 0.0, 0.48)
	k.box(Vector3(7.2, 4.6, 7.6), Vector3(10.0, 2.44, 14.2), 0.03)
	k.paint(C_STEEL_DARK, 0.65, 0.3, 0.4)
	k.box(Vector3(7.6, 0.35, 8.0), Vector3(10.0, 4.82, 14.2), 0.02)
	window_recess_z(k, -1.0, 10.0, 3.0, 10.4, 3.8, 1.4, true)
	smooth_pipe(k, [Vector3(13.5, 3.8, 14.0), Vector3(16.5, 3.8, 13.5)], 0.55, 0.6, 10)

	fence_perimeter(k, 24.0, 24.0, 6.0, 2.0)
	lamp_post(k, Vector3(-21.0, 0.14, -21.0), 10.0, PI * 0.25)
	lamp_post(k, Vector3(21.0, 0.14, -21.0), 10.0, -PI * 0.25)
	lamp_post(k, Vector3(-21.0, 0.14, 21.0), 10.0, PI * 0.75)
	lamp_post(k, Vector3(21.0, 0.14, 21.0), 10.0, -PI * 0.75)
	return k


# ==============================================================================
# 산업 4: 제철소 (ind_steel_mill) — 48m x 48m (대표 모형, 2차 검수 완료)
# ==============================================================================
static func ind_steel_mill(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	base_pad(k, 48.0, 48.0, C_CONCRETE_DARK, Color("#3f4245"))

	if lod == 2:
		gabled_hall(k, Vector3(6.0, 0.14, 14.5), 13.5, 7.6, 3.2, 26.0, C_STEEL_WALL, C_RUST, false, PI * 0.5, false)
		k.paint(C_STEEL_DARK, 0.6, 0.5, 0.5)
		k.lathe([[0.14, 5.2], [6.0, 4.6], [19.0, 3.1], [24.0, 2.2], [26.8, 1.6]], Vector3(-8.0, 0.0, -2.0), "y", 18)
		for x: float in [4.0, 9.2, 14.4]:
			silo(k, Vector3(x, 0.14, -4.5), 2.1, 18.5, Color("#8b4a32"), true)
		chimney(k, Vector3(19.0, 0.14, -11.0), 1.9, 0.95, 30.0, false, true)
		chimney(k, Vector3(-18.5, 0.14, 15.0), 1.5, 0.8, 24.0, true, false)
		cargo_pile(k, Vector3(-16.0, 0.14, -15.0), Vector2(10.0, 8.5), 4.6, C_COAL, 11, false)
		cargo_pile(k, Vector3(-4.0, 0.14, -16.5), Vector2(9.0, 7.5), 4.2, C_IRON_ORE, 17, false)
		return k

	ground_patch(k, Vector3(-10.0, 0.0, -15.0), Vector2(23.0, 14.0), Color("#4c4943"), 0.95)
	ground_patch(k, Vector3(11.0, 0.0, -17.0), Vector2(18.0, 10.0), C_ASPHALT, 0.9)
	ground_patch(k, Vector3(0.0, 0.0, 3.5), Vector2(44.0, 5.2), C_ASPHALT, 0.88)
	rail_spur(k, Vector3(-22.5, 0.14, 7.8), Vector3(22.5, 0.14, 7.8))
	if lod == 0:
		k.paint(C_SAFETY_Y, 0.75, 0.0, 0.2)
		for z: float in [1.1, 5.9]:
			k.box(Vector3(42.0, 0.02, 0.18), Vector3(0.0, 0.17, z), 0.0)

	var bf := Vector3(-8.0, 0.14, -2.0)
	k.paint(C_STEEL_DARK, 0.68, 0.35, 0.5)
	k.box(Vector3(12.2, 5.4, 11.4), bf + Vector3(0.0, 2.7, 0.5), 0.05)
	k.paint(C_RUST, 0.72, 0.25, 0.55)
	k.at(bf)
	k.extrude([Vector2(-6.5, 5.3), Vector2(6.5, 5.3), Vector2(4.4, 7.5), Vector2(-4.4, 7.5)], -5.3, 6.3, 0.4)
	k.home()
	for dir_z: float in [-1.0, 1.0]:
		var z_face: float = bf.z + (6.15 if dir_z > 0.0 else -5.15)
		k.paint(Color("#232528"), 0.7, 0.4, 0.5)
		k.box(Vector3(4.6, 3.6, 0.45), Vector3(bf.x, bf.y + 1.8, z_face), 0.02)
		k.glow(Color("#ff5210"), 0.92, false)
		k.box(Vector3(3.4, 2.5, 0.18), Vector3(bf.x, bf.y + 1.4, z_face + dir_z * 0.16), 0.0)
	k.paint(C_STEEL_DARK, 0.6, 0.5, 0.55)
	k.box(Vector3(1.6, 0.65, 2.6), bf + Vector3(0.0, 0.32, 7.2), 0.02)
	k.glow(Color("#ff6a18"), 0.78, false)
	k.box(Vector3(0.78, 0.16, 2.2), bf + Vector3(0.0, 0.65, 7.2), 0.0)
	k.paint(C_RUST.darkened(0.15), 0.65, 0.55, 0.6)
	k.lathe([[-2.9, 0.45], [-2.0, 1.28], [2.0, 1.28], [2.9, 0.45]], Vector3(bf.x, 1.72, 7.8), "x", 18, 0.6)
	k.iron()
	for sx: float in [-2.1, 2.1]:
		k.box(Vector3(1.1, 0.85, 1.75), Vector3(bf.x + sx, 0.65, 7.8), 0.02)

	k.paint(Color("#474c52"), 0.56, 0.55, 0.55)
	k.lathe([
		[5.2, 4.35], [7.2, 4.55], [9.5, 4.20], [16.5, 3.35],
		[19.2, 2.95], [20.5, 2.35], [22.8, 2.25], [24.2, 1.55], [26.8, 1.35],
	], bf, "y", 28 if lod == 0 else 16, 0.55)
	k.paint(C_RUST, 0.58, 0.48, 0.5)
	for ry: float in ([8.4, 11.2, 14.0, 16.8, 19.8] if lod == 0 else [11.2, 16.8]):
		var rr: float = lerpf(4.45, 3.05, (ry - 7.0) / 13.0)
		k.cyl(rr + 0.18, 0.38, bf + Vector3(0.0, ry, 0.0), "y", 24 if lod == 0 else 14)
	truss_tower(k, bf + Vector3(0.0, 5.4, 0.0), 10.6, 8.2, 19.2, 5 if lod == 0 else 3, Color("#353a40"))
	for py: float in [11.5, 17.5, 23.8]:
		var pw: float = lerpf(10.6, 8.4, (py - 5.4) / 19.2) + 1.4
		k.iron()
		k.box(Vector3(pw, 0.24, pw), bf + Vector3(0.0, py, 0.0), 0.02)
		k.glow(Color("#ffcf70"), 0.85, true)
		var hpw: float = pw * 0.5 - 0.12
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.ball(0.18, bf + Vector3(sx * hpw, py + 1.12, sz * hpw), 6)
		if lod == 0:
			k.paint(C_SAFETY_Y, 0.55, 0.2, 0.35)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(pw, 0.07, 0.07), bf + Vector3(0.0, py + 1.02, s * hpw), 0.0)
				k.box(Vector3(0.07, 0.07, pw), bf + Vector3(s * hpw, py + 1.02, 0.0), 0.0)
				for j: int in range(-2, 3):
					var off: float = float(j) * (pw * 0.22)
					k.box(Vector3(0.06, 0.96, 0.06), bf + Vector3(off, py + 0.52, s * hpw), 0.0)
					k.box(Vector3(0.06, 0.96, 0.06), bf + Vector3(s * hpw, py + 0.52, off), 0.0)

	var dc := Vector3(-16.5, 0.14, 1.5)
	k.paint(Color("#565c62"), 0.52, 0.6, 0.45)
	k.lathe([[3.2, 0.55], [5.8, 2.55], [13.5, 2.55], [15.8, 1.15], [16.8, 0.82]], dc, "y", 22, 0.55)
	k.iron()
	for a: int in range(4):
		var ang: float = PI * 0.25 + PI * 0.5 * float(a)
		var lx: float = cos(ang) * 2.1
		var lz: float = sin(ang) * 2.1
		k.tube([dc + Vector3(lx * 1.18, 0.0, lz * 1.18), dc + Vector3(lx, 6.2, lz)], 0.22, 6)
	k.paint(C_STEEL_WALL, 0.48, 0.65, 0.4)
	var apex := bf + Vector3(-2.8, 28.2, 0.9)
	smooth_pipe(k, [
		bf + Vector3(-0.7, 25.0, -0.3), bf + Vector3(-1.4, 27.6, 0.2), apex,
		bf + Vector3(-5.2, 26.8, 1.8), dc + Vector3(0.0, 17.8, 0.0), dc + Vector3(0.0, 16.0, 0.0),
	], 0.78, 1.4, 14 if lod == 0 else 8)
	smooth_pipe(k, [
		bf + Vector3(0.9, 24.8, 0.6), bf + Vector3(1.6, 27.2, 1.0), apex + Vector3(0.5, -0.2, 0.0),
	], 0.52, 1.0, 10 if lod == 0 else 6)
	k.iron()
	k.cyl(0.07, 1.2, apex + Vector3(0.0, 0.75, 0.0), "y", 6)
	k.glow(Color("#ff2820"), 0.95, true)
	k.ball(0.20, apex + Vector3(0.0, 1.4, 0.0), 8)

	var stove_xs: Array = [4.0, 9.2, 14.4]
	for sx: float in stove_xs:
		var sp := Vector3(sx, 0.14, -4.5)
		silo(k, sp, 2.15, 18.2, Color("#8b4a32"), true)
		k.paint(C_RUST.darkened(0.15), 0.5, 0.5, 0.45)
		smooth_pipe(k, [sp + Vector3(0.0, 2.8, 1.8), sp + Vector3(0.0, 2.8, 4.4)], 0.52, 0.6, 10 if lod == 0 else 6)
		smooth_pipe(k, [
			sp + Vector3(0.0, 16.5, -1.8), sp + Vector3(0.0, 16.5, -4.0),
			sp + Vector3(0.0, 2.4, -4.0), sp + Vector3(0.0, 2.4, -2.0),
		], 0.42, 0.9, 10 if lod == 0 else 6)
	k.paint(C_SAFETY_R.darkened(0.15), 0.48, 0.55, 0.4)
	smooth_pipe(k, [Vector3(14.6, 2.94, -0.1), Vector3(3.5, 2.94, -0.1), Vector3(-0.8, 5.2, -1.2), bf + Vector3(4.2, 6.2, 0.0)], 0.68, 1.2, 14 if lod == 0 else 8)
	k.iron()
	k.box(Vector3(13.0, 0.24, 1.8), Vector3(9.2, 18.4, -4.5), 0.02)
	k.glow(Color("#ffd680"), 0.85, true)
	for sx: float in stove_xs:
		k.ball(0.18, Vector3(sx, 19.65, -4.5), 6)
	if lod == 0:
		k.paint(C_SAFETY_Y, 0.55, 0.2, 0.3)
		for sz: float in [-5.35, -3.65]:
			k.box(Vector3(13.0, 0.06, 0.06), Vector3(9.2, 19.4, sz), 0.0)
	k.paint(C_STEEL_DARK, 0.55, 0.55, 0.45)
	smooth_pipe(k, [Vector3(14.4, 2.5, -8.5), Vector3(17.5, 2.5, -8.5), Vector3(19.0, 2.5, -11.0)], 0.72, 1.0, 10 if lod == 0 else 6)

	chimney(k, Vector3(19.0, 0.14, -11.0), 1.95, 0.98, 30.0, false, true)
	chimney(k, Vector3(-18.5, 0.14, 15.0), 1.55, 0.82, 24.0, true, false)

	gabled_hall(k, Vector3(6.0, 0.14, 14.5), 13.5, 7.6, 3.2, 26.0, C_STEEL_WALL, Color("#4b5158"), true, PI * 0.5, true)
	industrial_door_z(k, Vector3(0.5, 0.14, 7.75), -1.0, 4.4, 4.6, Color("#ff6820"))
	industrial_door_z(k, Vector3(12.0, 0.14, 7.75), -1.0, 4.4, 4.6)
	k.livery(1, 0.36, 0.1, 0.25)
	k.box(Vector3(26.2, 0.85, 0.14), Vector3(6.0, 6.9, 7.68), 0.01)
	k.box(Vector3(26.2, 0.85, 0.14), Vector3(6.0, 6.9, 21.32), 0.01)
	if lod < 2:
		for vx: float in [-2.0, 6.0, 14.0]:
			k.paint(C_GALV, 0.45, 0.7, 0.3)
			k.cyl(0.85, 1.3, Vector3(vx, 12.6, 14.5), "y", 14)
			k.cone(1.15, 0.15, 0.55, Vector3(vx, 13.5, 14.5), "y", 14)

	cargo_pile(k, Vector3(-16.0, 0.14, -15.5), Vector2(10.5, 8.5), 4.6, C_COAL, 11, true)
	cargo_pile(k, Vector3(-3.5, 0.14, -16.8), Vector2(9.2, 7.2), 4.2, C_IRON_ORE, 17, true)
	var hop := Vector3(-10.2, 0.14, -14.8)
	k.paint(C_STEEL_DARK, 0.6, 0.55, 0.5)
	k.box(Vector3(4.2, 4.8, 4.2), hop + Vector3(0.0, 2.4, 0.0), 0.03)
	window_recess_z(k, -1.0, hop.x, hop.y + 3.2, hop.z - 2.1, 2.0, 1.1, true)
	k.paint(C_RUST, 0.65, 0.4, 0.5)
	k.lathe([[4.6, 1.2], [6.8, 2.6]], hop, "y", 8)
	conveyor(k, hop + Vector3(0.2, 5.2, 1.6), bf + Vector3(-1.2, 23.6, -2.6), 2.1, true, 1)
	pipe_rack(k, Vector3(16.0, 0.14, 7.6), Vector3(16.0, 0.14, -4.5), 5.6, 3)

	k.paint(C_BRICK, 0.82, 0.0, 0.4)
	k.box(Vector3(7.5, 4.2, 6.2), Vector3(-12.5, 2.24, 16.5), 0.03)
	k.paint(C_CONCRETE_DARK, 0.8, 0.0, 0.4)
	k.box(Vector3(7.9, 0.35, 6.6), Vector3(-12.5, 4.45, 16.5), 0.02)
	window_recess_z(k, -1.0, -14.2, 2.7, 13.4, 1.8, 1.3, true)
	window_recess_z(k, -1.0, -10.8, 2.7, 13.4, 1.8, 1.3, true)
	if lod == 0:
		for i: int in range(5):
			var cx: float = 17.5 + float(i % 2) * 2.1
			var cz: float = 0.5 + float(i / 2) * 1.9
			k.steel()
			k.cyl(0.75, 1.45, Vector3(cx, 0.90, cz), "z", 16, 0.04)
			k.paint(Color("#1e2024"), 0.8, 0.4, 0.2)
			k.cyl(0.32, 1.48, Vector3(cx, 0.90, cz), "z", 12)

	fence_perimeter(k, 24.0, 24.0, 6.5, 2.2)
	lamp_post(k, Vector3(-21.5, 0.14, -21.5), 11.0, PI * 0.25)
	lamp_post(k, Vector3(21.5, 0.14, -21.5), 11.0, -PI * 0.25)
	lamp_post(k, Vector3(-21.5, 0.14, 21.5), 11.0, PI * 0.75)
	lamp_post(k, Vector3(21.5, 0.14, 21.5), 11.0, -PI * 0.75)
	return k
