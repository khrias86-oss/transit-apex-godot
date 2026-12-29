class_name RoadModels
extends RefCounted

# 도로 차량 모형 묶음 1: 공통 도우미 + 버스(1950·1975) + 통합 names()/build().
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 지면(y=0) 가운데. 실제 회사·상표 금지.

const _M2 = preload("res://scripts/models/road_models_2.gd")
const _M3 = preload("res://scripts/models/road_models_3.gd")

# ===== 공통 도우미 =====

# outward 방향으로 감는 방향을 자동으로 맞춰 사각형을 추가한다.
static func quad_out(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.dot(outward) < 0.0:
		k.quad(a, d, c, b)
	else:
		k.quad(a, b, c, d)


# 두 점 사이를 잇는 경사진 기둥(창틀·A필러·와이퍼 팔·팬터그래프 등). 오른손 좌표계 보장.
static func strut(k: MeshKit, a: Vector3, b: Vector3, width: float, depth: float, bevel: float = 0.008) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.001:
		return
	var dir: Vector3 = d / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	k.box(Vector3(width, length, depth), Vector3.ZERO, bevel)
	k.xf = keep


# 밤에만 실내 간접조명처럼 은은하게 밝아지는 실내 도색(낮에는 일반 색 그대로)
static func interior_paint(k: MeshKit, color: Color, strength: float = 0.11) -> void:
	k.glow(color, strength, true)


# 둥근 사각 평면 윤곽(XZ 평면, 반시계 방향). 앞(-Z)·뒤(+Z) 모서리 반지름을 따로 준다.
static func rounded_rect_xz(hw: float, z_front: float, z_rear: float, r_front: float, r_rear: float, steps: int = 5) -> Array:
	var pts: Array = []
	var rf: float = minf(r_front, minf(hw * 0.95, (z_rear - z_front) * 0.45))
	var rr: float = minf(r_rear, minf(hw * 0.95, (z_rear - z_front) * 0.45))
	var corners: Array = [
		[-(hw - rf), z_front + rf, rf, PI, PI * 1.5],
		[hw - rf, z_front + rf, rf, PI * 1.5, TAU],
		[hw - rr, z_rear - rr, rr, 0.0, PI * 0.5],
		[-(hw - rr), z_rear - rr, rr, PI * 0.5, PI],
	]
	for c: Array in corners:
		var cx: float = c[0]
		var cz: float = c[1]
		var rad: float = c[2]
		var a0: float = c[3]
		var a1: float = c[4]
		for i: int in range(steps + 1):
			var a: float = lerpf(a0, a1, float(i) / float(steps))
			var p := Vector2(cx + cos(a) * rad, cz + sin(a) * rad)
			if pts.is_empty() or p.distance_squared_to(pts[pts.size() - 1]) > 1e-6:
				pts.append(p)
	if pts.size() > 1 and pts[0].distance_squared_to(pts[pts.size() - 1]) < 1e-6:
		pts.pop_back()
	return pts


# XZ 평면 경로를 따라 단면([Vector2(바깥 오프셋, y), ...])을 밀어 속이 빈 벽/몰딩 생성
static func sweep_wall(k: MeshKit, pts_2d: Array, profile_2d: Array, closed_loop: bool = true, crease: float = 0.55) -> void:
	var n_pts: int = pts_2d.size()
	if n_pts < 2:
		return
	var center := Vector2.ZERO
	for p: Vector2 in pts_2d:
		center += p
	center /= float(n_pts)

	var rings: Array = []
	var count: int = n_pts + (1 if closed_loop else 0)
	for idx: int in range(count):
		var i: int = idx % n_pts
		var p: Vector2 = pts_2d[i]
		var prev: Vector2 = pts_2d[posmod(i - 1, n_pts)] if closed_loop else pts_2d[maxi(0, i - 1)]
		var next: Vector2 = pts_2d[posmod(i + 1, n_pts)] if closed_loop else pts_2d[mini(n_pts - 1, i + 1)]
		var tang: Vector2 = next - prev
		tang = Vector2(1.0, 0.0) if tang.length_squared() < 1e-10 else tang.normalized()
		var out_n := Vector2(tang.y, -tang.x)
		if out_n.dot(p - center) < 0.0:
			out_n = -out_n
		var ring: Array = []
		for pr: Vector2 in profile_2d:
			var q: Vector2 = p + out_n * pr.x
			ring.append(Vector3(q.x, pr.y, q.y))
		rings.append(ring)
	k.loft(rings, true, not closed_loop, not closed_loop, crease)


# 타이어·휠·허브를 구분한 도로 차량 바퀴.
static func road_wheel(k: MeshKit, side: float, x_outer: float, z: float, r: float, width: float, dual: bool = false, style: String = "vintage") -> void:
	var s: float = signf(side)
	var cx: float = s * (x_outer - width * 0.5)
	if k.lod >= 2:
		var total_w: float = width * (1.85 if dual else 1.0)
		var wx: float = s * (x_outer - total_w * 0.5)
		k.rubber()
		k.cyl(r, total_w, Vector3(wx, r, z), "x", 9)
		return

	var seg_n: int = 24 if k.lod == 0 else 12
	var rim_r: float = r * (0.52 if style == "vintage" else (0.56 if style == "classic" else (0.60 if style == "modern" else 0.64)))
	var hw: float = width * 0.5

	var tire_offsets: Array = [0.0, -s * (width + 0.045)] if dual else [0.0]
	for off: float in tire_offsets:
		var tx: float = cx + off
		var prof: Array = [
			[tx - hw * 0.92, rim_r - 0.01],
			[tx - hw, rim_r + (r - rim_r) * 0.30],
			[tx - hw * 1.03, rim_r + (r - rim_r) * 0.68],
			[tx - hw * 0.88, r - 0.018],
			[tx - hw * 0.70, r],
			[tx + hw * 0.70, r],
			[tx + hw * 0.88, r - 0.018],
			[tx + hw * 1.03, rim_r + (r - rim_r) * 0.68],
			[tx + hw, rim_r + (r - rim_r) * 0.30],
			[tx + hw * 0.92, rim_r - 0.01],
		]
		k.rubber()
		k.lathe(prof, Vector3(0, r, z), "x", seg_n, 0.75, false)

	var rim_outer: float = s * (x_outer - 0.025)
	var rim_inner: float = s * (x_outer - width + 0.04)
	if style == "vintage":
		k.livery(2, 0.34, 0.25, 0.35, 0.92)
	elif style == "classic":
		k.paint(Color("#c6c8ca"), 0.42, 0.65, 0.4)
	elif style == "modern":
		k.paint(Color("#bcc2c8"), 0.28, 0.82, 0.25)
	else:
		k.paint(Color("#25282e"), 0.28, 0.55, 0.15)

	var dish_x: float = rim_outer - s * (0.14 if dual else 0.075)
	var rim_prof: Array = [
		[rim_inner, rim_r * 0.96],
		[rim_outer, rim_r * 0.98],
		[rim_outer - s * 0.02, rim_r * 0.86],
		[dish_x, rim_r * 0.76],
		[dish_x + s * 0.02, rim_r * 0.36],
	]
	if s < 0.0:
		rim_prof.reverse()
	k.lathe(rim_prof, Vector3(0, r, z), "x", seg_n, 0.55, true)

	if k.lod == 0:
		k.iron()
		k.cyl(rim_r * 0.72, width * 0.45, Vector3(cx - s * (width * 0.35), r, z), "x", 12)

	var hub_base: float = dish_x + s * 0.02
	if style == "vintage":
		k.bright_steel()
		var cap_prof: Array = [
			[hub_base, rim_r * 0.46],
			[hub_base + s * 0.045, rim_r * 0.42],
			[hub_base + s * 0.085, rim_r * 0.26],
			[hub_base + s * 0.10, 0.008],
		]
		if s < 0.0:
			cap_prof.reverse()
		k.lathe(cap_prof, Vector3(0, r, z), "x", 14, 0.9, false)
	elif style == "classic":
		k.iron()
		k.cyl(rim_r * 0.30, 0.12, Vector3(hub_base + s * 0.04, r, z), "x", 12, 0.015)
		k.steel()
		k.cyl(rim_r * 0.18, 0.15, Vector3(hub_base + s * 0.055, r, z), "x", 10, 0.01)
	elif style == "modern":
		k.bright_steel()
		k.cyl(rim_r * 0.24, 0.08, Vector3(hub_base + s * 0.03, r, z), "x", 12, 0.015)
		if k.lod == 0:
			k.paint(Color("#d4d8dc"), 0.24, 0.88, 0.18)
			for i: int in range(5):
				var a: float = TAU * float(i) / 5.0
				var p0 := Vector3(hub_base + s * 0.025, r + cos(a) * rim_r * 0.22, z + sin(a) * rim_r * 0.22)
				var p1 := Vector3(rim_outer - s * 0.025, r + cos(a) * rim_r * 0.84, z + sin(a) * rim_r * 0.84)
				strut(k, p0, p1, 0.028, rim_r * 0.16, 0.0)
	else:
		k.bright_steel()
		k.cyl(rim_r * 0.20, 0.06, Vector3(rim_outer - s * 0.03, r, z), "x", 12, 0.01)
		if k.lod == 0:
			k.paint(Color("#cfd5dc"), 0.22, 0.90, 0.12)
			for i: int in range(6):
				var a: float = TAU * float(i) / 6.0
				var p0 := Vector3(rim_outer - s * 0.035, r + cos(a) * rim_r * 0.20, z + sin(a) * rim_r * 0.20)
				var p1 := Vector3(rim_outer - s * 0.02, r + cos(a + 0.18) * rim_r * 0.86, z + sin(a + 0.18) * rim_r * 0.86)
				strut(k, p0, p1, 0.022, rim_r * 0.18, 0.0)

	if k.lod == 0 and style != "ev":
		var lug_n: int = 8 if (dual or r > 0.42) else 5
		var lug_r: float = rim_r * (0.58 if style == "vintage" else 0.50)
		var lug_x: float = dish_x + s * 0.032
		k.bright_steel()
		for i: int in range(lug_n):
			var a: float = TAU * float(i) / float(lug_n)
			k.cyl(0.017, 0.030, Vector3(lug_x, r + cos(a) * lug_r, z + sin(a) * lug_r), "x", 6)


# 차축 한 쌍
static func road_axle(k: MeshKit, half_w: float, z: float, r: float, width: float, dual: bool = false, style: String = "vintage") -> void:
	for s: float in [-1.0, 1.0]:
		road_wheel(k, s, half_w, z, r, width, dual, style)
	if k.lod >= 2:
		return
	var inner_span: float = maxf(0.4, (half_w - width * (2.1 if dual else 1.15)) * 2.0)
	k.iron()
	k.cyl(0.065, inner_span, Vector3(0, r, z), "x", 8)
	if dual and k.lod == 0:
		k.ball(0.15, Vector3(0, r, z), 10)
	if k.lod == 0:
		for s: float in [-1.0, 1.0]:
			var sx: float = s * minf(half_w - width * (1.8 if dual else 1.05), half_w * 0.52)
			k.box(Vector3(0.07, 0.07, 1.05), Vector3(sx, r + 0.09, z), 0.01)


# 흙받기 안쪽 어두운 휠하우스 + 바깥 아치 플레어 몰딩
static func wheel_arch(k: MeshKit, side: float, x_body: float, z_ax: float, arch_r: float, depth: float, y_base: float, flare_col: Color, lip_out: float = 0.035) -> void:
	var s: float = signf(side)
	var steps: int = 16 if k.lod == 0 else (8 if k.lod == 1 else 6)
	var x_in: float = s * (x_body - depth)
	var x_out: float = s * x_body
	var x_lip: float = s * (x_body + lip_out)

	k.paint(Color("#0a0b0d"), 0.96, 0.0, 0.85)
	var cy: float = y_base
	var inner_pts: Array = []
	var outer_pts: Array = []
	for i: int in range(steps + 1):
		var a: float = PI * float(i) / float(steps)
		inner_pts.append(Vector3(x_in, cy + sin(a) * arch_r, z_ax - cos(a) * arch_r))
		outer_pts.append(Vector3(x_out, cy + sin(a) * arch_r, z_ax - cos(a) * arch_r))
	for i: int in range(steps):
		var mid: Vector3 = (inner_pts[i] + inner_pts[i + 1]) * 0.5
		var in_dir: Vector3 = (Vector3(x_in, cy, z_ax) - mid).normalized()
		quad_out(k, inner_pts[i], inner_pts[i + 1], outer_pts[i + 1], outer_pts[i], in_dir)
	var center_in := Vector3(x_in, cy, z_ax)
	for i: int in range(steps):
		var p0: Vector3 = inner_pts[i]
		var p1: Vector3 = inner_pts[i + 1]
		if (p1 - center_in).cross(p0 - center_in).dot(Vector3(s, 0, 0)) < 0.0:
			k.tri(center_in, p1, p0)
		else:
			k.tri(center_in, p0, p1)

	if k.lod >= 2 or lip_out <= 0.002:
		return

	var lip_t: float = 0.058
	k.paint(flare_col, 0.65, 0.1, 0.35)
	var ring_a: Array = []
	var ring_b: Array = []
	var ring_c: Array = []
	var ring_d: Array = []
	for i: int in range(steps + 1):
		var a: float = PI * float(i) / float(steps)
		var ca: float = cos(a)
		var sa: float = sin(a)
		ring_a.append(Vector3(x_out, cy + sa * arch_r, z_ax - ca * arch_r))
		ring_b.append(Vector3(x_lip, cy + sa * (arch_r + 0.012), z_ax - ca * (arch_r + 0.012)))
		ring_c.append(Vector3(x_lip, cy + sa * (arch_r + lip_t), z_ax - ca * (arch_r + lip_t)))
		ring_d.append(Vector3(x_out, cy + sa * (arch_r + lip_t + 0.016), z_ax - ca * (arch_r + lip_t + 0.016)))
	for i: int in range(steps):
		var rad_out := Vector3(0, sin(PI * (float(i) + 0.5) / float(steps)), -cos(PI * (float(i) + 0.5) / float(steps)))
		quad_out(k, ring_a[i], ring_a[i + 1], ring_b[i + 1], ring_b[i], -rad_out)
		quad_out(k, ring_b[i], ring_b[i + 1], ring_c[i + 1], ring_c[i], Vector3(s, 0, 0))
		quad_out(k, ring_c[i], ring_c[i + 1], ring_d[i + 1], ring_d[i], rad_out + Vector3(s * 0.4, 0, 0))


# 휠아치 위쪽을 아치 모양으로 잘라낸 옆판 스팬드럴
static func arch_spandrel(k: MeshKit, side: float, x_out: float, z_ax: float, arch_r: float, y_base: float, y_top: float, z_pad: float = 0.05, thickness: float = 0.07) -> void:
	var s: float = signf(side)
	var steps: int = 16 if k.lod == 0 else (8 if k.lod == 1 else 6)
	var x_in: float = x_out - s * thickness
	var z_min: float = z_ax - arch_r - z_pad
	var z_max: float = z_ax + arch_r + z_pad
	for i: int in range(steps):
		var a0: float = PI * float(i) / float(steps)
		var a1: float = PI * float(i + 1) / float(steps)
		var z0: float = z_ax - cos(a0) * arch_r
		var y0: float = y_base + sin(a0) * arch_r
		var z1: float = z_ax - cos(a1) * arch_r
		var y1: float = y_base + sin(a1) * arch_r
		var tz0: float = lerpf(z_min, z_max, float(i) / float(steps))
		var tz1: float = lerpf(z_min, z_max, float(i + 1) / float(steps))
		quad_out(k, Vector3(x_out, y0, z0), Vector3(x_out, y1, z1), Vector3(x_out, y_top, tz1), Vector3(x_out, y_top, tz0), Vector3(s, 0, 0))
		quad_out(k, Vector3(x_in, y0, z0), Vector3(x_in, y1, z1), Vector3(x_in, y_top, tz1), Vector3(x_in, y_top, tz0), Vector3(-s, 0, 0))
	if z_pad > 0.005:
		for end_sign: float in [-1.0, 1.0]:
			var za: float = z_ax + end_sign * arch_r
			var zb: float = z_ax + end_sign * (arch_r + z_pad)
			quad_out(k, Vector3(x_out, y_base, za), Vector3(x_out, y_base, zb), Vector3(x_out, y_top, zb), Vector3(x_out, y_top, za), Vector3(s, 0, 0))
			quad_out(k, Vector3(x_in, y_base, za), Vector3(x_in, y_base, zb), Vector3(x_in, y_top, zb), Vector3(x_in, y_top, za), Vector3(-s, 0, 0))


# 둥근 전조등
static func headlight_round(k: MeshKit, pos: Vector3, radius: float = 0.10, chrome_visor: bool = true) -> void:
	if k.lod >= 2:
		k.glow(Color("#fff3cf"), 0.85, true)
		k.box(Vector3(radius * 1.8, radius * 1.8, 0.04), pos, 0.0)
		return
	k.bright_steel()
	k.lathe([[-0.03, radius * 1.15], [0.02, radius * 1.18], [0.04, radius * 1.04]], pos, "z", 14, 0.7)
	k.glow(Color("#fff3cf"), 0.85, true)
	k.cyl(radius * 0.96, 0.025, pos + Vector3(0, 0, -0.025), "z", 12)
	if chrome_visor and k.lod == 0:
		k.bright_steel()
		k.box(Vector3(radius * 2.0, 0.018, 0.07), pos + Vector3(0, radius * 1.05, -0.04), 0.006)


# 사각 전조등
static func headlight_rect(k: MeshKit, pos: Vector3, w: float, h: float, d: float = 0.05) -> void:
	if k.lod >= 2:
		k.glow(Color("#fff4d6"), 0.85, true)
		k.box(Vector3(w, h, 0.03), pos, 0.0)
		return
	k.paint(Color("#1a1c20"), 0.4, 0.3, 0.2)
	k.box(Vector3(w + 0.04, h + 0.04, d), pos, 0.01)
	k.glow(Color("#fff4d6"), 0.85, true)
	k.box(Vector3(w, h, 0.02), pos + Vector3(0, 0, -d * 0.5 - 0.004), 0.0)


# 빨강 후미등
static func taillight(k: MeshKit, pos: Vector3, w: float, h: float, round_shape: bool = false) -> void:
	if k.lod >= 2:
		k.glow(Color("#e81818"), 0.42, false)
		k.box(Vector3(w, h, 0.03), pos, 0.0)
		return
	if round_shape:
		k.bright_steel()
		k.cyl(w * 0.58, 0.045, pos, "z", 12, 0.008)
		k.glow(Color("#e81818"), 0.42, false)
		k.cyl(w * 0.46, 0.02, pos + Vector3(0, 0, 0.022), "z", 12)
	else:
		k.paint(Color("#1b1c1f"), 0.45, 0.2, 0.2)
		k.box(Vector3(w + 0.03, h + 0.03, 0.04), pos, 0.008)
		k.glow(Color("#e81818"), 0.42, false)
		k.box(Vector3(w, h, 0.02), pos + Vector3(0, 0, 0.02), 0.0)


# 크롬·현대 사이드 미러
static func side_mirror(k: MeshKit, side: float, mount: Vector3, reach_x: float = 0.24, reach_z: float = -0.20, tall: float = 0.28, modern: bool = false) -> void:
	if k.lod > 0:
		return
	var s: float = signf(side)
	var tip: Vector3 = mount + Vector3(s * reach_x, 0.02, reach_z)
	if modern:
		k.paint(Color("#1b1d22"), 0.35, 0.2, 0.15)
		k.tube([mount, mount + Vector3(s * reach_x * 0.75, 0.08, reach_z * 0.65), tip + Vector3(0, tall * 0.35, 0)], 0.016, 6)
		k.box(Vector3(0.065, tall, 0.14), tip, 0.018)
	else:
		k.bright_steel()
		k.tube([mount, mount + Vector3(s * reach_x * 0.8, 0.06, reach_z * 0.5), tip + Vector3(0, tall * 0.42, 0)], 0.011, 6)
		k.tube([mount + Vector3(0, -0.26, 0), mount + Vector3(s * reach_x * 0.85, -0.22, reach_z * 0.55), tip + Vector3(0, -tall * 0.42, 0)], 0.011, 6)
		k.paint(Color("#1f2226"), 0.35, 0.2, 0.15)
		k.box(Vector3(0.055, tall, 0.14), tip, 0.015)
		k.bright_steel()
		k.box(Vector3(0.012, tall - 0.03, 0.11), tip + Vector3(0, 0, 0.025), 0.0)


# 와이퍼 한 쌍
static func wipers(k: MeshKit, z_glass: float, y_pivot: float, x_offsets: Array, blade_len: float = 0.52) -> void:
	if k.lod > 0:
		return
	k.paint(Color("#16181c"), 0.45, 0.35, 0.2)
	for x0: float in x_offsets:
		var p0 := Vector3(x0, y_pivot, z_glass)
		var p1 := Vector3(x0 + 0.22, y_pivot + blade_len * 0.72, z_glass + 0.04)
		strut(k, p0, p1, 0.018, 0.016, 0.0)
		strut(k, p1 + Vector3(-0.04, -blade_len * 0.32, -0.01), p1 + Vector3(0.04, blade_len * 0.32, 0.01), 0.014, 0.018, 0.0)


# 버스·전차용 좌석
static func passenger_seat(k: MeshKit, pos: Vector3, facing_z: float = -1.0, width: float = 0.82, seat_col: Color = Color("#76352c"), chrome_top: bool = true) -> void:
	var back_z: float = pos.z - facing_z * 0.20
	k.iron()
	k.box(Vector3(width * 0.78, 0.32, 0.05), Vector3(pos.x, pos.y + 0.16, pos.z), 0.0)
	interior_paint(k, seat_col, 0.13)
	k.box(Vector3(width, 0.10, 0.40), Vector3(pos.x, pos.y + 0.36, pos.z), 0.02)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, facing_z * 0.16), Vector3(pos.x, pos.y + 0.66, back_z))
	k.box(Vector3(width, 0.50, 0.09), Vector3.ZERO, 0.02)
	k.xf = keep
	if k.lod == 0 and chrome_top:
		k.bright_steel()
		k.tube([
			Vector3(pos.x - width * 0.45, pos.y + 0.88, back_z - facing_z * 0.04),
			Vector3(pos.x - width * 0.45, pos.y + 0.94, back_z - facing_z * 0.04),
			Vector3(pos.x + width * 0.45, pos.y + 0.94, back_z - facing_z * 0.04),
			Vector3(pos.x + width * 0.45, pos.y + 0.88, back_z - facing_z * 0.04),
		], 0.012, 5)


# 운전대
static func steering_wheel(k: MeshKit, center: Vector3, radius: float = 0.24, tilt_rad: float = 0.85) -> void:
	if k.lod > 0:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt_rad), center)
	k.iron()
	k.cyl(0.032, 0.65, Vector3(0, -0.34, 0), "y", 8)
	k.paint(Color("#191a1c"), 0.4, 0.0, 0.15)
	var pts: Array = []
	for i: int in range(13):
		var a: float = TAU * float(i) / 12.0
		pts.append(Vector3(cos(a) * radius, 0.0, sin(a) * radius))
	k.tube(pts, 0.017, 6)
	k.bright_steel()
	k.cyl(0.045, 0.04, Vector3.ZERO, "y", 10)
	for i: int in range(3):
		var a: float = TAU * float(i) / 3.0
		strut(k, Vector3.ZERO, Vector3(cos(a) * radius, 0.0, sin(a) * radius), 0.018, 0.018, 0.0)
	k.xf = keep


# 앞뒤 둥근 곡면 크롬 범퍼
static func curved_bumper(k: MeshKit, z_tip: float, dir: float, half_w: float, y: float, height: float = 0.18, wrap: float = 0.38, overriders: bool = true) -> void:
	if k.lod >= 2:
		k.bright_steel()
		k.box(Vector3(half_w * 2.02, height, 0.12), Vector3(0, y, z_tip), 0.0)
		return
	var z_wrap: float = z_tip - dir * wrap
	var z_mid: float = z_tip - dir * (wrap * 0.14)
	var pts: Array = [
		Vector3(-half_w - 0.03, y, z_wrap),
		Vector3(-half_w - 0.02, y, z_mid),
		Vector3(-half_w * 0.72, y, z_tip),
		Vector3(0.0, y, z_tip + dir * 0.05),
		Vector3(half_w * 0.72, y, z_tip),
		Vector3(half_w + 0.02, y, z_mid),
		Vector3(half_w + 0.03, y, z_wrap),
	]
	k.bright_steel()
	var hh: float = height * 0.5
	var d_b: float = 0.055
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
			p + Vector3(0, -hh, 0) - out_v * (d_b * 0.35),
			p + Vector3(0, -hh * 0.72, 0) + out_v * d_b,
			p + Vector3(0, 0.0, 0) + out_v * (d_b * 1.18),
			p + Vector3(0, hh * 0.72, 0) + out_v * d_b,
			p + Vector3(0, hh, 0) - out_v * (d_b * 0.35),
			p + Vector3(0, hh * 0.65, 0) - out_v * (d_b * 0.75),
			p + Vector3(0, -hh * 0.65, 0) - out_v * (d_b * 0.75),
		])
	k.loft(rings, true, true, true, 0.7)
	if k.lod == 0:
		k.rubber()
		k.tube([
			Vector3(-half_w * 0.70, y, z_tip + dir * 0.062),
			Vector3(0.0, y, z_tip + dir * 0.112),
			Vector3(half_w * 0.70, y, z_tip + dir * 0.062),
		], 0.018, 6)
	if overriders and k.lod < 2:
		k.bright_steel()
		for sx: float in [-half_w * 0.44, half_w * 0.44]:
			k.box(Vector3(0.075, height * 1.65, 0.11), Vector3(sx, y + 0.02, z_tip + dir * 0.06), 0.02)


# 둥근 돔 지붕
static func dome_roof(k: MeshKit, hw: float, z_front: float, z_rear: float, r_front: float, r_rear: float, y_base: float, dome_h: float, layers: int = 5, corner_steps: int = 4) -> void:
	var base_pts: Array = rounded_rect_xz(hw, z_front, z_rear, r_front, r_rear, corner_steps)
	var zc: float = (z_front + z_rear) * 0.5
	var rings: Array = []
	for li: int in range(layers + 1):
		var t: float = float(li) / float(layers)
		var ang: float = t * PI * 0.5
		var y: float = y_base + sin(ang) * dome_h
		var inset: float = (1.0 - cos(ang)) * minf(hw * 0.72, dome_h * 1.85)
		var sx: float = maxf(0.06, (hw - inset) / hw)
		var hz: float = (z_rear - z_front) * 0.5
		var sz: float = maxf(0.12, (hz - inset * 0.92) / hz)
		var ring: Array = []
		for p: Vector2 in base_pts:
			ring.append(Vector3(p.x * sx, y, zc + (p.y - zc) * sz))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.75)


# 하부 스커트 세그먼트
static func skirt_loft(k: MeshKit, stations: Array) -> void:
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
			Vector3(-wb * 0.92, yb, z),
			Vector3(wb * 0.92, yb, z),
			Vector3(wb, yb + 0.05, z),
			Vector3(wm, ym, z),
			Vector3(wt, yt, z),
			Vector3(-wt, yt, z),
			Vector3(-wm, ym, z),
			Vector3(-wb, yb + 0.05, z),
		])
	k.loft(rings, true, true, true, 0.55)


# 아코디언 벨로우즈 관절(굴절버스·관절전차 공용)
static func bellows_joint(k: MeshKit, width: float, y0: float, y1: float, z0: float, z1: float, folds: int = 7) -> void:
	var n_f: int = folds if k.lod == 0 else maxi(3, folds / 2)
	var f_len: float = (z1 - z0) / float(n_f)
	k.paint(Color("#1e2025"), 0.84, 0.0, 0.35)
	var b_rings: Array = []
	var b_prof: Array = MeshKit.body_profile(width, y0, y1, 0.16, 0.08, 3 if k.lod == 0 else 2)
	var yc: float = (y0 + y1) * 0.5
	for fi: int in range(n_f * 2 + 1):
		var fz: float = z0 + float(fi) * (f_len * 0.5)
		var sc: float = 1.0 if (fi % 2 == 0) else 0.91
		var ring: Array = []
		for p: Vector2 in b_prof:
			ring.append(Vector3(p.x * sc, yc + (p.y - yc) * (0.96 + 0.04 * sc), fz))
		b_rings.append(ring)
	k.loft(b_rings, true, true, true, 0.4)


# =========================================================================
# 1. bus_1950 : 1950년대 둥근 앞코 시내버스 (9.5m)
# =========================================================================
static func bus_1950(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.24
	var z_f: float = -4.58
	var z_r: float = 4.60
	var ax_f: float = -2.65
	var ax_r: float = 2.25
	var wheel_r: float = 0.48
	var arch_r: float = 0.56
	var y_skirt: float = 0.44
	var y_arch_top: float = 1.06
	var y_belt: float = 1.48
	var y_header: float = 2.38
	var y_eave: float = 2.52
	var y_roof: float = 2.94
	var r_f: float = 0.56
	var r_r: float = 0.52

	road_axle(k, hw - 0.04, ax_f, wheel_r, 0.26, false, "vintage")
	road_axle(k, hw - 0.04, ax_r, wheel_r, 0.25, true, "vintage")

	if lod >= 2:
		k.livery(1, 0.34, 0.05, 0.25)
		k.box(Vector3(hw * 2.0, y_belt - y_skirt, z_r - z_f), Vector3(0, (y_belt + y_skirt) * 0.5, 0.01), 0.0)
		k.livery(2, 0.34, 0.0, 0.2)
		k.box(Vector3(hw * 1.94, y_eave - y_belt, z_r - z_f - 0.16), Vector3(0, (y_eave + y_belt) * 0.5, 0.01), 0.0)
		dome_roof(k, hw * 0.96, z_f + 0.08, z_r - 0.08, 0.45, 0.45, y_eave - 0.02, y_roof - y_eave, 2, 2)
		k.lit_glass()
		k.box(Vector3(hw * 1.97, 0.72, 7.8), Vector3(0, 1.93, 0.02), 0.0)
		k.box(Vector3(1.92, 0.72, 0.06), Vector3(0, 1.93, z_f + 0.07), 0.0)
		k.box(Vector3(1.92, 0.72, 0.06), Vector3(0, 1.93, z_r - 0.07), 0.0)
		curved_bumper(k, z_f - 0.10, -1.0, hw * 0.96, 0.54, 0.18, 0.25, false)
		curved_bumper(k, z_r + 0.10, 1.0, hw * 0.96, 0.54, 0.18, 0.25, false)
		headlight_round(k, Vector3(-0.82, 0.96, z_f - 0.01), 0.10, false)
		headlight_round(k, Vector3(0.82, 0.96, z_f - 0.01), 0.10, false)
		taillight(k, Vector3(-0.84, 0.96, z_r + 0.01), 0.16, 0.16, true)
		taillight(k, Vector3(0.84, 0.96, z_r + 0.01), 0.16, 0.16, true)
		return k

	k.iron()
	k.box(Vector3(1.10, 0.26, 8.6), Vector3(0, 0.60, 0.02), 0.0)
	if lod == 0:
		k.box(Vector3(0.45, 0.30, 1.15), Vector3(-0.62, 0.58, -0.35), 0.03)
		k.steel()
		k.cyl(0.11, 0.85, Vector3(0.55, 0.54, 0.45), "z", 10)
		k.tube([Vector3(0.55, 0.54, 0.88), Vector3(0.65, 0.44, 3.6), Vector3(0.74, 0.42, 4.65)], 0.032, 8)
		k.iron()
		k.cyl(0.045, ax_r - ax_f, Vector3(0, 0.54, (ax_f + ax_r) * 0.5), "z", 8)

	var c_steps: int = 5 if lod == 0 else 2
	var belt_pts: Array = rounded_rect_xz(hw, z_f, z_r, r_f, r_r, c_steps)
	k.livery(1, 0.30, 0.06, 0.22)
	sweep_wall(k, belt_pts, [Vector2(0.0, y_arch_top), Vector2(0.0, y_belt - 0.02), Vector2(-0.02, y_belt), Vector2(-0.09, y_belt), Vector2(-0.09, y_arch_top)], true, 0.55)

	var fa0: float = ax_f - arch_r - 0.05
	var fa1: float = ax_f + arch_r + 0.05
	var ra0: float = ax_r - arch_r - 0.05
	var ra1: float = ax_r + arch_r + 0.05
	var y_floor: float = 0.88

	skirt_loft(k, [
		[z_f,        hw - r_f + 0.02, hw - r_f + 0.04, hw - r_f + 0.04, y_skirt + 0.04, 0.76, y_arch_top],
		[z_f + 0.10, hw - 0.28,       hw - 0.24,       hw - 0.24,       y_skirt + 0.02, 0.76, y_arch_top],
		[z_f + 0.28, hw - 0.09,       hw - 0.06,       hw - 0.06,       y_skirt + 0.01, 0.76, y_arch_top],
		[z_f + r_f,  hw - 0.05,       hw,              hw,              y_skirt,        0.76, y_arch_top],
		[fa0,        hw - 0.05,       hw,              hw,              y_skirt,        0.76, y_arch_top],
	])
	skirt_loft(k, [
		[fa1, hw - 0.05, hw, hw, y_skirt, 0.68, y_floor],
		[ra0, hw - 0.05, hw, hw, y_skirt, 0.68, y_floor],
	])
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.09, y_arch_top - y_floor + 0.02, ra0 - fa1), Vector3(s * (hw - 0.045), (y_arch_top + y_floor) * 0.5, (fa1 + ra0) * 0.5), 0.0)
	skirt_loft(k, [
		[ra1,        hw - 0.05,       hw,              hw,              y_skirt,        0.76, y_arch_top],
		[z_r - r_r,  hw - 0.05,       hw,              hw,              y_skirt,        0.76, y_arch_top],
		[z_r - 0.26, hw - 0.09,       hw - 0.06,       hw - 0.06,       y_skirt + 0.01, 0.76, y_arch_top],
		[z_r - 0.09, hw - 0.26,       hw - 0.22,       hw - 0.22,       y_skirt + 0.02, 0.76, y_arch_top],
		[z_r,        hw - r_r + 0.02, hw - r_r + 0.04, hw - r_r + 0.04, y_skirt + 0.04, 0.76, y_arch_top],
	])

	for s: float in [-1.0, 1.0]:
		wheel_arch(k, s, hw, ax_f, arch_r, 0.42, y_skirt, Color("#1b1d20"), 0.036)
		wheel_arch(k, s, hw, ax_r, arch_r, 0.64, y_skirt, Color("#1b1d20"), 0.036)
		k.livery(1, 0.30, 0.06, 0.22)
		arch_spandrel(k, s, s * hw, ax_f, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)
		arch_spandrel(k, s, s * hw, ax_r, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)

	k.livery(2, 0.30, 0.04, 0.15)
	sweep_wall(k, belt_pts, [Vector2(0.012, 1.18), Vector2(0.012, 1.42), Vector2(-0.005, 1.42), Vector2(-0.005, 1.18)], true, 0.4)
	k.bright_steel()
	for my: float in [1.165, 1.435]:
		sweep_wall(k, belt_pts, [Vector2(0.022, my - 0.014), Vector2(0.025, my), Vector2(0.022, my + 0.014), Vector2(-0.004, my + 0.014), Vector2(-0.004, my - 0.014)], true, 0.5)

	k.paint(Color("#121316"), 0.85, 0.2, 0.5)
	k.box(Vector3(1.12, 0.42, 0.05), Vector3(0, 0.88, z_f - 0.005), 0.01)
	k.bright_steel()
	k.box(Vector3(1.18, 0.034, 0.06), Vector3(0, 1.09, z_f - 0.012), 0.01)
	k.box(Vector3(1.18, 0.034, 0.06), Vector3(0, 0.67, z_f - 0.012), 0.01)
	for sx: float in [-0.57, 0.57]:
		k.box(Vector3(0.034, 0.45, 0.06), Vector3(sx, 0.88, z_f - 0.012), 0.01)
	for i: int in range(5 if lod == 0 else 3):
		k.box(Vector3(1.10, 0.020, 0.055), Vector3(0, lerpf(0.73, 1.03, float(i) / float(4 if lod == 0 else 2)), z_f - 0.018), 0.006)
	k.cyl(0.070, 0.04, Vector3(0, 1.29, z_f - 0.025), "z", 12, 0.01)
	strut(k, Vector3(-0.34, 1.33, z_f - 0.02), Vector3(0.0, 1.27, z_f - 0.035), 0.024, 0.024, 0.005)
	strut(k, Vector3(0.34, 1.33, z_f - 0.02), Vector3(0.0, 1.27, z_f - 0.035), 0.024, 0.024, 0.005)

	curved_bumper(k, z_f - 0.14, -1.0, hw * 0.96, 0.54, 0.19, 0.44, true)
	curved_bumper(k, z_r + 0.12, 1.0, hw * 0.96, 0.54, 0.19, 0.40, true)
	for s: float in [-1.0, 1.0]:
		headlight_round(k, Vector3(s * 0.78, 0.94, z_f + 0.01), 0.105, true)
		k.bright_steel()
		k.cyl(0.046, 0.035, Vector3(s * 0.92, 0.76, z_f + 0.08), "z", 10)
		k.paint(Color("#e88c1a"), 0.2, 0.0, 0.0)
		k.cyl(0.036, 0.02, Vector3(s * 0.92, 0.76, z_f + 0.06), "z", 10)
		taillight(k, Vector3(s * 0.80, 1.04, z_r + 0.01), 0.14, 0.14, true)
		taillight(k, Vector3(s * 0.80, 0.84, z_r + 0.01), 0.11, 0.11, true)
	k.paint(Color("#191b1e"), 0.65, 0.3, 0.45)
	k.box(Vector3(0.95, 0.38, 0.03), Vector3(0, 0.96, z_r + 0.005), 0.008)
	if lod == 0:
		k.livery(1, 0.32, 0.05, 0.25, 0.92)
		for i: int in range(6):
			k.box(Vector3(0.88, 0.024, 0.035), Vector3(0, 0.81 + float(i) * 0.058, z_r + 0.015), 0.004)
	k.paint(Color("#f0ebd8"), 0.35, 0.0, 0.15)
	k.box(Vector3(0.42, 0.13, 0.02), Vector3(0, 0.66, z_r + 0.018), 0.005)
	k.box(Vector3(0.42, 0.13, 0.02), Vector3(0, 0.56, z_f - 0.19), 0.005)

	# 실내
	k.paint(Color("#25272b"), 0.9, 0.0, 0.4)
	k.box(Vector3(1.22, 0.06, 8.1), Vector3(0, y_floor - 0.01, 0.02), 0.0)
	interior_paint(k, Color("#4a4844"), 0.08)
	k.box(Vector3(1.16, 0.02, 8.0), Vector3(0, y_floor + 0.03, 0.02), 0.0)
	for s: float in [-1.0, 1.0]:
		interior_paint(k, Color("#cfc3ac"), 0.14)
		k.box(Vector3(0.03, y_belt - 1.06, 8.0), Vector3(s * (hw - 0.10), (y_belt + 1.06) * 0.5, 0.02), 0.0)
	interior_paint(k, Color("#e2d7be"), 0.22)
	k.box(Vector3(1.94, 0.04, 7.8), Vector3(0, y_header + 0.04, 0.02), 0.0)
	k.glow(Color("#ffe2a4"), 0.80, true)
	for lz: float in [-2.6, -1.0, 0.6, 2.2, 3.4]:
		k.box(Vector3(0.48, 0.045, 0.58), Vector3(0, y_header - 0.01, lz), 0.01)

	interior_paint(k, Color("#404348"), 0.10)
	k.box(Vector3(1.90, 0.52, 0.36), Vector3(0, y_floor + 0.32, z_f + 0.44), 0.02)
	interior_paint(k, Color("#26282c"), 0.08)
	k.box(Vector3(0.90, 0.18, 0.30), Vector3(-0.52, y_floor + 0.58, z_f + 0.50), 0.02)
	steering_wheel(k, Vector3(-0.62, y_floor + 0.80, z_f + 0.78), 0.25, 0.72)
	passenger_seat(k, Vector3(-0.64, y_floor + 0.03, z_f + 1.16), -1.0, 0.52, Color("#463128"))
	if lod == 0:
		k.steel()
		k.cyl(0.085, 0.76, Vector3(0.18, y_floor + 0.40, z_f + 0.80), "y", 10)
		k.iron()
		k.box(Vector3(0.22, 0.24, 0.22), Vector3(0.18, y_floor + 0.84, z_f + 0.80), 0.02)
		for sz: float in [-2.25, -1.30, -0.35, 0.60, 1.55, 2.50, 3.40]:
			passenger_seat(k, Vector3(-0.68, y_floor + 0.03, sz), -1.0, 0.82, Color("#7c352d"))
		for sz: float in [-2.25, -1.30, -0.35, 1.60, 2.50, 3.40]:
			passenger_seat(k, Vector3(0.68, y_floor + 0.03, sz), -1.0, 0.82, Color("#7c352d"))
		passenger_seat(k, Vector3(0.0, y_floor + 0.03, 4.02), -1.0, 1.96, Color("#7c352d"))
		k.bright_steel()
		for px: float in [-0.24, 0.24]:
			k.tube([Vector3(px, y_header - 0.08, -3.2), Vector3(px, y_header - 0.08, 3.7)], 0.017, 6)
			for pz: float in [-2.6, -0.8, 1.2, 3.1]:
				k.tube([Vector3(px, y_floor + 0.03, pz), Vector3(px, y_header - 0.04, pz)], 0.018, 6)
			for hz: float in [-2.1, -1.5, -0.2, 0.4, 1.7, 2.3, 2.9]:
				k.tube([Vector3(px, y_header - 0.08, hz), Vector3(px, y_header - 0.25, hz)], 0.008, 5)
				interior_paint(k, Color("#dfd6c3"), 0.14)
				k.cyl(0.044, 0.022, Vector3(px, y_header - 0.29, hz), "x", 8)
				k.bright_steel()
		k.tube([Vector3(0.45, y_floor + 0.03, -3.25), Vector3(0.45, y_header - 0.04, -3.25)], 0.018, 6)
	else:
		interior_paint(k, Color("#7c352d"), 0.14)
		for sz: float in [-2.0, -0.6, 0.8, 2.2, 3.4]:
			k.box(Vector3(0.76, 0.76, 0.44), Vector3(-0.66, y_floor + 0.44, sz), 0.0)
			k.box(Vector3(0.76, 0.76, 0.44), Vector3(0.66, y_floor + 0.44, sz), 0.0)

	# 창문·접이문·지붕
	var x_sill: float = hw - 0.045
	var x_top: float = hw - 0.095
	var z_f_top: float = z_f + 0.12
	var z_r_top: float = z_r - 0.10

	var hdr_pts: Array = rounded_rect_xz(x_top + 0.015, z_f_top, z_r_top, r_f - 0.05, r_r - 0.05, c_steps)
	k.livery(2, 0.32, 0.03, 0.18)
	sweep_wall(k, hdr_pts, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.08, y_eave), Vector2(-0.08, y_header)], true, 0.55)

	var z_pillars_l: Array = [-3.92, -2.92, -1.82, -0.72, 0.38, 1.48, 2.58, 3.68, 3.98]
	var z_pillars_r: Array = [-3.98, -3.14, -2.04, -0.94, 0.16, 1.04, 2.14, 3.24, 3.98]
	k.livery(2, 0.32, 0.03, 0.18)
	for zp: float in z_pillars_l:
		strut(k, Vector3(-x_sill, y_belt, zp), Vector3(-x_top, y_header + 0.02, zp), 0.068, 0.11 if (zp < -3.8 or zp > 3.85) else 0.088, 0.010)
	for zp: float in z_pillars_r:
		strut(k, Vector3(x_sill, y_belt, zp), Vector3(x_top, y_header + 0.02, zp), 0.068, 0.11 if (zp < -3.85 or zp > 3.85) else 0.088, 0.010)

	for sp: Array in [[-1.0, z_pillars_l], [1.0, z_pillars_r]]:
		var s: float = sp[0]
		var ps: Array = sp[1]
		for i: int in range(ps.size() - 1):
			var za: float = ps[i]
			var zb: float = ps[i + 1]
			if s > 0.0 and ((za < -3.8 and zb < -3.0) or (za > 0.1 and zb < 1.10)):
				continue
			var zm: float = (za + zb) * 0.5
			var zw: float = zb - za - 0.075
			if zw < 0.15:
				continue
			k.rubber()
			k.box(Vector3(0.050, 0.028, zw), Vector3(s * x_sill, y_belt + 0.016, zm), 0.0)
			k.box(Vector3(0.050, 0.028, zw), Vector3(s * x_top, y_header - 0.014, zm), 0.0)
			k.bright_steel()
			var y_bar: float = y_belt + 0.62
			var x_bar: float = lerpf(x_sill, x_top, (y_bar - y_belt) / (y_header - y_belt))
			k.box(Vector3(0.040, 0.030, zw), Vector3(s * x_bar, y_bar, zm), 0.005)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(0.02, y_header - y_belt - 0.06, zw - 0.03), Vector3(s * (x_bar - 0.02), (y_belt + y_header) * 0.5, zm), 0.0)
			else:
				k.glass()
				k.box(Vector3(0.018, 0.045, zw - 0.03), Vector3(s * (x_top - 0.015), y_header - 0.048, zm), 0.0)
				k.bright_steel()
				k.box(Vector3(0.018, 0.028, 0.055), Vector3(s * (x_bar + 0.005), y_bar + 0.030, zm), 0.004)

	for door_z: Array in [[-3.93, -3.19], [0.21, 0.99]]:
		var dz0: float = door_z[0]
		var dz1: float = door_z[1]
		var dzm: float = (dz0 + dz1) * 0.5
		var dw: float = dz1 - dz0
		k.paint(Color("#191b1e"), 0.82, 0.1, 0.4)
		k.box(Vector3(0.08, y_belt - y_skirt - 0.04, dw + 0.04), Vector3(hw - 0.01, (y_belt + y_skirt) * 0.5, dzm), 0.0)
		k.bright_steel()
		for jz: float in [dz0 - 0.015, dz1 + 0.015]:
			k.box(Vector3(0.04, y_header - y_skirt, 0.030), Vector3(hw - 0.01, (y_header + y_skirt) * 0.5, jz), 0.005)
		var leaf_w: float = dw * 0.242
		for li: int in range(4):
			var lz: float = dz0 + (float(li) + 0.5) * (dw * 0.25)
			var zig: float = 0.025 if (li == 1 or li == 2) else 0.0
			var lx: float = hw - 0.015 - zig
			k.livery(1, 0.32, 0.05, 0.22, 0.94)
			k.box(Vector3(0.034, 0.62, leaf_w - 0.014), Vector3(lx, y_skirt + 0.36, lz), 0.005)
			k.livery(2, 0.32, 0.03, 0.18)
			k.box(Vector3(0.034, 0.16, leaf_w - 0.014), Vector3(lx, y_belt - 0.08, lz), 0.005)
			k.box(Vector3(0.034, 0.06, leaf_w - 0.014), Vector3(lx, y_header - 0.03, lz), 0.005)
			for side_f: float in [-1.0, 1.0]:
				k.box(Vector3(0.032, y_header - y_belt, 0.024), Vector3(lx, (y_header + y_belt) * 0.5, lz + side_f * (leaf_w * 0.45)), 0.0)
			k.glass()
			k.box(Vector3(0.018, 0.34, leaf_w - 0.05), Vector3(lx - 0.008, 1.18, lz), 0.0)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(0.018, 0.72, leaf_w - 0.05), Vector3(lx - 0.008, 1.92, lz), 0.0)
			k.rubber()
			k.box(Vector3(0.040, y_header - y_skirt - 0.04, 0.016), Vector3(lx, (y_header + y_skirt) * 0.5, lz + leaf_w * 0.5), 0.0)

	k.livery(2, 0.32, 0.03, 0.18)
	var cos45: float = 0.7071
	for s: float in [-1.0, 1.0]:
		var f_bot := Vector3(s * (hw - r_f + r_f * cos45 - 0.03), y_belt, z_f + r_f - r_f * cos45 + 0.03)
		var f_top := Vector3(s * (x_top + 0.01 - (r_f - 0.05) + (r_f - 0.05) * cos45 - 0.02), y_header + 0.02, z_f_top + (r_f - 0.05) - (r_f - 0.05) * cos45 + 0.02)
		strut(k, f_bot, f_top, 0.095, 0.095, 0.015)
		var r_bot := Vector3(s * (hw - r_r + r_r * cos45 - 0.03), y_belt, z_r - r_r + r_r * cos45 - 0.03)
		var r_top := Vector3(s * (x_top + 0.01 - (r_r - 0.05) + (r_r - 0.05) * cos45 - 0.02), y_header + 0.02, z_r_top - (r_r - 0.05) + (r_r - 0.05) * cos45 - 0.02)
		strut(k, r_bot, r_top, 0.105, 0.105, 0.015)
		strut(k, Vector3(s * 0.32, y_belt, z_r - 0.03), Vector3(s * 0.30, y_header + 0.02, z_r_top - 0.03), 0.052, 0.052, 0.008)
	k.bright_steel()
	strut(k, Vector3(0.0, y_belt, z_f + 0.03), Vector3(0.0, y_header + 0.02, z_f_top + 0.03), 0.050, 0.058, 0.010)
	if lod == 0:
		k.rubber()
		sweep_wall(k, belt_pts, [Vector2(-0.008, y_belt - 0.005), Vector2(-0.008, y_belt + 0.028), Vector2(-0.055, y_belt + 0.028), Vector2(-0.055, y_belt - 0.005)], true, 0.4)
	else:
		k.lit_glass()
		k.box(Vector3(1.65, 0.84, 0.04), Vector3(0, 1.93, z_f + 0.14), 0.0)
		k.box(Vector3(1.70, 0.84, 0.04), Vector3(0, 1.93, z_r - 0.12), 0.0)
	wipers(k, z_f + 0.03, y_belt + 0.04, [-0.52, 0.32], 0.48)
	side_mirror(k, -1.0, Vector3(-1.14, 2.02, z_f + 0.56), 0.24, -0.22, 0.26, false)
	side_mirror(k, 1.0, Vector3(1.14, 2.02, z_f + 0.56), 0.24, -0.22, 0.26, false)

	k.livery(2, 0.32, 0.02, 0.22)
	dome_roof(k, x_top + 0.02, z_f_top - 0.01, z_r_top + 0.01, r_f - 0.05, r_r - 0.05, y_eave - 0.01, y_roof - y_eave, 5 if lod == 0 else 2, c_steps)
	k.bright_steel()
	sweep_wall(k, hdr_pts, [Vector2(0.026, y_eave - 0.024), Vector2(0.030, y_eave), Vector2(0.016, y_eave + 0.016), Vector2(-0.004, y_eave + 0.010), Vector2(-0.004, y_eave - 0.024)], true, 0.5)
	k.livery(2, 0.34, 0.02, 0.2, 0.96)
	k.box(Vector3(1.12, 0.24, 0.24), Vector3(0, y_eave + 0.13, z_f_top + 0.12), 0.04)
	k.bright_steel()
	k.box(Vector3(1.00, 0.18, 0.04), Vector3(0, y_eave + 0.13, z_f_top + 0.01), 0.01)
	k.glow(Color("#ffeab5"), 0.55, true)
	k.box(Vector3(0.92, 0.12, 0.02), Vector3(0, y_eave + 0.13, z_f_top - 0.012), 0.0)
	if lod == 0:
		for mx: float in [-0.72, 0.0, 0.72]:
			var my: float = y_eave + (0.31 if mx == 0.0 else 0.16)
			k.bright_steel()
			k.cyl(0.030, 0.07, Vector3(mx, my, z_f_top + 0.18), "z", 10)
			k.glow(Color("#ffaa22"), 0.55, true)
			k.ball(0.024, Vector3(mx, my, z_f_top + 0.14), 8)
		for mx: float in [-0.66, 0.66]:
			k.bright_steel()
			k.cyl(0.028, 0.06, Vector3(mx, y_eave + 0.16, z_r_top - 0.16), "z", 10)
			k.glow(Color("#e81818"), 0.42, false)
			k.ball(0.024, Vector3(mx, y_eave + 0.16, z_r_top - 0.13), 8)
	for vz: float in [-2.0, 0.2, 2.4]:
		k.livery(2, 0.36, 0.05, 0.28, 0.92)
		k.box(Vector3(0.60, 0.07, 0.68), Vector3(0, y_roof + 0.02, vz), 0.025)
		if lod == 0:
			k.steel()
			k.cyl(0.10, 0.05, Vector3(0, y_roof + 0.07, vz), "y", 12, 0.015)
	return k


# =========================================================================
# 2. bus_1975 : 1975년대 각진 시내버스 (11.0m)
# =========================================================================
static func bus_1975(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var hw: float = 1.26
	var z_f: float = -5.44
	var z_r: float = 5.44
	var ax_f: float = -3.15
	var ax_r: float = 2.55
	var wheel_r: float = 0.50
	var arch_r: float = 0.58
	var y_skirt: float = 0.38
	var y_arch_top: float = 1.04
	var y_belt: float = 1.38
	var y_header: float = 2.50
	var y_eave: float = 2.74
	var y_roof: float = 2.94
	var r_c: float = 0.16

	road_axle(k, hw - 0.04, ax_f, wheel_r, 0.27, false, "classic")
	road_axle(k, hw - 0.04, ax_r, wheel_r, 0.26, true, "classic")

	if lod >= 2:
		k.livery(1, 0.36, 0.04, 0.28)
		k.box(Vector3(hw * 2.0, y_belt - y_skirt, z_r - z_f), Vector3(0, (y_belt + y_skirt) * 0.5, 0.0), 0.0)
		k.livery(2, 0.36, 0.02, 0.22)
		k.box(Vector3(hw * 1.98, y_roof - y_belt, z_r - z_f - 0.06), Vector3(0, (y_roof + y_belt) * 0.5, 0.0), 0.0)
		k.lit_glass()
		k.box(Vector3(hw * 2.01, 0.96, 9.6), Vector3(0, 1.94, 0.0), 0.0)
		k.box(Vector3(2.26, 0.96, 0.06), Vector3(0, 1.94, z_f + 0.02), 0.0)
		k.box(Vector3(2.26, 0.88, 0.06), Vector3(0, 1.94, z_r - 0.02), 0.0)
		k.rubber()
		k.box(Vector3(hw * 2.04, 0.22, 0.16), Vector3(0, 0.50, z_f - 0.06), 0.0)
		k.box(Vector3(hw * 2.04, 0.22, 0.16), Vector3(0, 0.50, z_r + 0.06), 0.0)
		headlight_rect(k, Vector3(-0.88, 0.84, z_f - 0.01), 0.36, 0.15)
		headlight_rect(k, Vector3(0.88, 0.84, z_f - 0.01), 0.36, 0.15)
		taillight(k, Vector3(-0.96, 0.92, z_r + 0.01), 0.24, 0.22, false)
		taillight(k, Vector3(0.96, 0.92, z_r + 0.01), 0.24, 0.22, false)
		return k

	k.iron()
	k.box(Vector3(1.12, 0.26, 10.2), Vector3(0, 0.56, 0.0), 0.0)

	var c_steps: int = 3 if lod == 0 else 2
	var belt_pts: Array = rounded_rect_xz(hw, z_f, z_r, r_c, r_c, c_steps)
	k.livery(1, 0.34, 0.05, 0.26)
	sweep_wall(k, belt_pts, [Vector2(0.0, y_arch_top), Vector2(0.0, y_belt), Vector2(-0.08, y_belt), Vector2(-0.08, y_arch_top)], true, 0.45)

	var fa0: float = ax_f - arch_r - 0.05
	var fa1: float = ax_f + arch_r + 0.05
	var ra0: float = ax_r - arch_r - 0.05
	var ra1: float = ax_r + arch_r + 0.05
	var y_floor: float = 0.82

	k.livery(1, 0.34, 0.05, 0.26)
	k.box(Vector3(hw * 2.0, y_arch_top - y_skirt, fa0 - z_f), Vector3(0, (y_arch_top + y_skirt) * 0.5, (z_f + fa0) * 0.5), 0.02)
	k.box(Vector3(hw * 2.0, y_floor - y_skirt, ra0 - fa1), Vector3(0, (y_floor + y_skirt) * 0.5, (fa1 + ra0) * 0.5), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.08, y_arch_top - y_floor + 0.02, ra0 - fa1), Vector3(s * (hw - 0.04), (y_arch_top + y_floor) * 0.5, (fa1 + ra0) * 0.5), 0.0)
	k.box(Vector3(hw * 2.0, y_arch_top - y_skirt, z_r - ra1), Vector3(0, (y_arch_top + y_skirt) * 0.5, (ra1 + z_r) * 0.5), 0.02)

	for s: float in [-1.0, 1.0]:
		wheel_arch(k, s, hw, ax_f, arch_r, 0.44, y_skirt, Color("#151618"), 0.036)
		wheel_arch(k, s, hw, ax_r, arch_r, 0.66, y_skirt, Color("#151618"), 0.036)
		k.livery(1, 0.34, 0.05, 0.26)
		arch_spandrel(k, s, s * hw, ax_f, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)
		arch_spandrel(k, s, s * hw, ax_r, arch_r, y_skirt, y_arch_top + 0.01, 0.05, 0.08)

	k.livery(2, 0.32, 0.02, 0.18)
	sweep_wall(k, belt_pts, [Vector2(0.012, 1.12), Vector2(0.012, 1.36), Vector2(-0.005, 1.36), Vector2(-0.005, 1.12)], true, 0.4)
	k.rubber()
	sweep_wall(k, belt_pts, [Vector2(0.026, 1.07), Vector2(0.026, 1.12), Vector2(-0.004, 1.12), Vector2(-0.004, 1.07)], true, 0.4)
	if lod == 0:
		k.steel()
		for s: float in [-1.0, 1.0]:
			for ry: float in [0.48, 0.58, 0.68, 0.78]:
				k.box(Vector3(0.020, 0.026, ra0 - fa1 - 0.12), Vector3(s * (hw + 0.006), ry, (fa1 + ra0) * 0.5), 0.005)

	k.paint(Color("#191b1e"), 0.55, 0.2, 0.3)
	k.box(Vector3(2.26, 0.36, 0.05), Vector3(0, 0.84, z_f - 0.01), 0.015)
	if lod == 0:
		k.steel()
		for i: int in range(4):
			k.box(Vector3(1.06, 0.020, 0.04), Vector3(0, 0.74 + float(i) * 0.068, z_f - 0.028), 0.004)
	for s: float in [-1.0, 1.0]:
		headlight_rect(k, Vector3(s * 0.80, 0.84, z_f - 0.018), 0.17, 0.13)
		headlight_rect(k, Vector3(s * 1.01, 0.84, z_f - 0.018), 0.15, 0.13)
		k.paint(Color("#eb8c18"), 0.2, 0.0, 0.0)
		k.box(Vector3(0.16, 0.06, 0.03), Vector3(s * 0.90, 0.71, z_f - 0.028), 0.005)
		taillight(k, Vector3(s * 1.04, 0.96, z_r + 0.01), 0.16, 0.24, false)
		k.paint(Color("#e88c1a"), 0.2, 0.0, 0.0)
		k.box(Vector3(0.16, 0.10, 0.03), Vector3(s * 1.04, 0.77, z_r + 0.022), 0.005)
	k.rubber()
	k.box(Vector3(hw * 2.06, 0.22, 0.18), Vector3(0, 0.50, z_f - 0.08), 0.03)
	k.box(Vector3(hw * 2.06, 0.22, 0.18), Vector3(0, 0.50, z_r + 0.08), 0.03)
	if lod == 0:
		k.bright_steel()
		k.box(Vector3(hw * 1.98, 0.032, 0.02), Vector3(0, 0.50, z_f - 0.175), 0.005)
		k.box(Vector3(hw * 1.98, 0.032, 0.02), Vector3(0, 0.50, z_r + 0.175), 0.005)
	k.paint(Color("#16181c"), 0.7, 0.2, 0.4)
	k.box(Vector3(1.36, 0.44, 0.03), Vector3(0, 0.88, z_r + 0.006), 0.008)
	k.paint(Color("#f0ebd8"), 0.35, 0.0, 0.15)
	k.box(Vector3(0.46, 0.13, 0.02), Vector3(0, 0.62, z_r + 0.02), 0.005)

	# 실내
	k.paint(Color("#27292c"), 0.9, 0.0, 0.4)
	k.box(Vector3(1.24, 0.06, 9.8), Vector3(0, y_floor - 0.01, 0.0), 0.0)
	interior_paint(k, Color("#494743"), 0.08)
	k.box(Vector3(1.18, 0.02, 9.6), Vector3(0, y_floor + 0.03, 0.0), 0.0)
	interior_paint(k, Color("#dedad0"), 0.22)
	k.box(Vector3(2.14, 0.04, 9.6), Vector3(0, y_header + 0.06, 0.0), 0.0)
	k.glow(Color("#fff0cc"), 0.82, true)
	for lz: float in [-3.4, -1.6, 0.2, 2.0, 3.8]:
		k.box(Vector3(0.32, 0.04, 0.95), Vector3(0, y_header + 0.01, lz), 0.008)

	interior_paint(k, Color("#35383d"), 0.10)
	k.box(Vector3(2.14, 0.52, 0.42), Vector3(0, y_floor + 0.30, z_f + 0.42), 0.02)
	steering_wheel(k, Vector3(-0.66, y_floor + 0.78, z_f + 0.78), 0.25, 0.78)
	passenger_seat(k, Vector3(-0.68, y_floor + 0.03, z_f + 1.18), -1.0, 0.52, Color("#33302c"), false)
	if lod == 0:
		for sz: float in [-3.1, -2.15, -1.20, -0.25, 0.70, 1.65, 2.60, 3.55, 4.45]:
			passenger_seat(k, Vector3(-0.70, y_floor + 0.03, sz), -1.0, 0.84, Color("#9e7028"), true)
		for sz: float in [-3.1, -2.15, -1.20, 0.85, 1.80, 2.75, 3.65, 4.45]:
			passenger_seat(k, Vector3(0.70, y_floor + 0.03, sz), -1.0, 0.84, Color("#9e7028"), true)
		passenger_seat(k, Vector3(0.0, y_floor + 0.03, 5.02), -1.0, 2.12, Color("#9e7028"), true)
		k.paint(Color("#d9651c"), 0.35, 0.2, 0.15)
		for px: float in [-0.26, 0.26]:
			k.tube([Vector3(px, y_header - 0.06, -3.8), Vector3(px, y_header - 0.06, 4.6)], 0.018, 6)
			for pz: float in [-3.4, -1.4, 0.8, 2.8, 4.4]:
				k.tube([Vector3(px, y_floor + 0.03, pz), Vector3(px, y_header - 0.02, pz)], 0.018, 6)
	else:
		interior_paint(k, Color("#9e7028"), 0.14)
		for sz: float in [-2.8, -1.4, 0.0, 1.4, 2.8, 4.2]:
			k.box(Vector3(0.80, 0.76, 0.44), Vector3(-0.68, y_floor + 0.44, sz), 0.0)
			k.box(Vector3(0.80, 0.76, 0.44), Vector3(0.68, y_floor + 0.44, sz), 0.0)

	var x_sill: float = hw - 0.035
	var x_top: float = hw - 0.055
	var hdr_pts: Array = rounded_rect_xz(x_top + 0.015, z_f + 0.04, z_r - 0.02, r_c, r_c, c_steps)
	k.livery(2, 0.34, 0.02, 0.20)
	sweep_wall(k, hdr_pts, [Vector2(0.0, y_header), Vector2(0.0, y_eave), Vector2(-0.08, y_eave), Vector2(-0.08, y_header)], true, 0.45)

	var z_pl: Array = [-5.20, -3.95, -2.70, -1.45, -0.20, 1.05, 2.30, 3.55, 4.80, 5.24]
	var z_pr: Array = [-5.20, -4.18, -2.95, -1.70, -0.58, 0.48, 1.72, 2.96, 4.20, 5.24]
	k.livery(2, 0.34, 0.02, 0.20)
	for zp: float in z_pl:
		strut(k, Vector3(-x_sill, y_belt, zp), Vector3(-x_top, y_header + 0.02, zp), 0.064, 0.12 if absf(zp) > 5.0 else 0.092, 0.008)
	for zp: float in z_pr:
		strut(k, Vector3(x_sill, y_belt, zp), Vector3(x_top, y_header + 0.02, zp), 0.064, 0.12 if absf(zp) > 5.0 else 0.092, 0.008)

	for sp: Array in [[-1.0, z_pl], [1.0, z_pr]]:
		var s: float = sp[0]
		var ps: Array = sp[1]
		for i: int in range(ps.size() - 1):
			var za: float = ps[i]
			var zb: float = ps[i + 1]
			if s > 0.0 and ((za < -5.0 and zb < -4.0) or (za > -0.7 and zb < 0.6)):
				continue
			var zm: float = (za + zb) * 0.5
			var zw: float = zb - za - 0.08
			if zw < 0.20:
				continue
			k.rubber()
			k.box(Vector3(0.055, 0.036, zw), Vector3(s * x_sill, y_belt + 0.02, zm), 0.0)
			k.box(Vector3(0.055, 0.036, zw), Vector3(s * x_top, y_header - 0.02, zm), 0.0)
			k.steel()
			k.box(Vector3(0.040, 0.034, zw), Vector3(s * (x_sill - 0.01), y_header - 0.30, zm), 0.004)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(0.02, y_header - y_belt - 0.08, zw - 0.04), Vector3(s * (x_sill - 0.02), (y_belt + y_header) * 0.5, zm), 0.0)

	for dz: Array in [[-5.14, -4.24], [-0.52, 0.42]]:
		var dz0: float = dz[0]
		var dz1: float = dz[1]
		var dzm: float = (dz0 + dz1) * 0.5
		var dw: float = dz1 - dz0
		k.paint(Color("#191b1f"), 0.8, 0.1, 0.35)
		k.box(Vector3(0.08, y_belt - y_skirt - 0.04, dw + 0.04), Vector3(hw - 0.01, (y_belt + y_skirt) * 0.5, dzm), 0.0)
		var lw: float = dw * 0.48
		for li: int in range(2):
			var lz: float = dz0 + (float(li) + 0.5) * (dw * 0.5)
			k.livery(1, 0.35, 0.05, 0.25, 0.94)
			k.box(Vector3(0.036, 0.60, lw - 0.02), Vector3(hw - 0.01, y_skirt + 0.34, lz), 0.006)
			k.livery(2, 0.35, 0.02, 0.18)
			k.box(Vector3(0.036, 0.12, lw - 0.02), Vector3(hw - 0.01, y_belt - 0.04, lz), 0.005)
			k.rubber()
			k.box(Vector3(0.042, y_header - y_skirt - 0.04, 0.026), Vector3(hw - 0.006, (y_header + y_skirt) * 0.5, dzm), 0.0)
			if lod == 1:
				k.lit_glass()
				k.box(Vector3(0.02, y_header - y_belt - 0.06, lw - 0.06), Vector3(hw - 0.02, (y_header + y_belt) * 0.5, lz), 0.0)

	k.livery(2, 0.34, 0.02, 0.20)
	for s: float in [-1.0, 1.0]:
		strut(k, Vector3(s * (hw - 0.12), y_belt, z_f + 0.04), Vector3(s * (x_top - 0.10), y_header + 0.02, z_f + 0.08), 0.10, 0.10, 0.012)
		strut(k, Vector3(s * (hw - 0.12), y_belt, z_r - 0.04), Vector3(s * (x_top - 0.10), y_header + 0.02, z_r - 0.06), 0.11, 0.11, 0.012)
	k.rubber()
	strut(k, Vector3(0.0, y_belt, z_f + 0.02), Vector3(0.0, y_header + 0.02, z_f + 0.06), 0.045, 0.055, 0.0)
	if lod == 1:
		k.lit_glass()
		k.box(Vector3(2.10, 1.04, 0.04), Vector3(0, 1.94, z_f + 0.08), 0.0)
		k.box(Vector3(2.10, 1.04, 0.04), Vector3(0, 1.94, z_r - 0.08), 0.0)
	wipers(k, z_f + 0.02, y_belt + 0.05, [-0.58, 0.36], 0.56)
	side_mirror(k, -1.0, Vector3(-1.20, 2.08, z_f + 0.34), 0.26, -0.24, 0.32, false)
	side_mirror(k, 1.0, Vector3(1.20, 2.08, z_f + 0.34), 0.26, -0.24, 0.32, false)

	k.livery(2, 0.34, 0.02, 0.22)
	dome_roof(k, x_top + 0.02, z_f + 0.03, z_r - 0.01, r_c, r_c, y_eave - 0.01, y_roof - y_eave, 3 if lod == 0 else 2, c_steps)
	k.paint(Color("#191b1e"), 0.5, 0.15, 0.25)
	k.box(Vector3(1.65, 0.24, 0.12), Vector3(0, y_header + 0.13, z_f + 0.02), 0.015)
	k.glow(Color("#ffcf6e"), 0.58, true)
	k.box(Vector3(1.48, 0.15, 0.02), Vector3(0, y_header + 0.13, z_f - 0.045), 0.0)
	for vz: float in [-2.8, 0.2, 3.2]:
		k.paint(Color("#cfd2d6"), 0.45, 0.25, 0.3)
		k.box(Vector3(0.76, 0.09, 0.80), Vector3(0, y_roof + 0.03, vz), 0.02)
	return k


static func names() -> Array:
	return [
		"bus_1950",
		"bus_1975",
		"bus_2000",
		"bus_2020",
		"tram_1950",
		"tram_2000",
		"truck_1950_box",
		"truck_1950_flat",
		"truck_1975_tank",
		"truck_1975_container",
		"truck_2000_reefer",
		"truck_2020_ev",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"bus_1950": return bus_1950(lod)
		"bus_1975": return bus_1975(lod)
		"bus_2000": return _M2.bus_2000(lod)
		"bus_2020": return _M2.bus_2020(lod)
		"tram_1950": return _M2.tram_1950(lod)
		"tram_2000": return _M2.tram_2000(lod)
		"truck_1950_box": return _M3.truck_1950_box(lod)
		"truck_1950_flat": return _M3.truck_1950_flat(lod)
		"truck_1975_tank": return _M3.truck_1975_tank(lod)
		"truck_1975_container": return _M3.truck_1975_container(lod)
		"truck_2000_reefer": return _M3.truck_2000_reefer(lod)
		"truck_2020_ev": return _M3.truck_2020_ev(lod)
	return MeshKit.new(lod)
