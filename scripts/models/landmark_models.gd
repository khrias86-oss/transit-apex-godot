class_name LandmarkModels
extends RefCounted

# 도시마다 다른 명물과 공공 건물 모형 묶음(B7, 13종).
# 좌표: 미터, 앞은 -Z, 위는 +Y, 원점은 터 가운데 바닥(y=0).
# 기본 터는 한 칸 16x16m 안(stadium_a는 두 칸 32x32m 안).
# 실제 건물이나 상표를 베끼지 않고 원형으로 설계한다.

const B := preload("res://scripts/models/building_models.gd")

# ===== B7 전용 색상 팔레트 (ACES 톤매핑 기준 보정) =====
const CREAM_STONE := Color("#b8ad96")
const WARM_STONE := Color("#9f9076")
const DEEP_STONE := Color("#7a6e5b")
const TERRACOTTA := Color("#9a4d34")
const RED_FIRE := Color("#8f221e")
const RED_BRIGHT := Color("#be2a24")
const MED_TEAL := Color("#236b78")
const MED_BLUE := Color("#2a5d8a")
const COPPER_RICH := Color("#3d6d5c")
const COPPER_DARK := Color("#294a3f")
const TITANIUM := Color("#adb5bd")
const TITANIUM_WARM := Color("#b6b0a4")
const GOLD_TRIM := Color("#b88f3d")
const NEON_CORAL := Color("#ff4655")
const NEON_GOLD := Color("#ffd25a")
const NEON_CYAN := Color("#4be8ff")
const PITCH_GREEN := Color("#2a662e")
const PITCH_STRIPE := Color("#347537")
const SEAT_BLUE := Color("#244973")
const SEAT_RED := Color("#852828")


static func names() -> Array:
	return [
		"hospital_a",
		"hospital_b",
		"university_a",
		"library_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"hospital_a": return _hospital_a(lod)
		"hospital_b": return _hospital_b(lod)
		"university_a": return _university_a(lod)
		"library_a": return _library_a(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공용 건축 부품 도우미
# ==============================================================================

# 고전 석조 원기둥 (받침대 + 몸통 + 주두)
static func _classic_column(k: MeshKit, pos: Vector3, radius: float, height: float, col: Color, segs_override: int = 12) -> void:
	var n: int = segs_override if k.lod == 0 else (7 if k.lod == 1 else 6)
	k.paint(col, 0.64, 0.0, 0.24)
	if k.lod >= 2:
		k.cyl(radius, height, pos + Vector3(0.0, height * 0.5, 0.0), "y", n)
		return
	var base_h: float = minf(0.42, height * 0.08)
	var cap_h: float = minf(0.46, height * 0.09)
	var shaft_h: float = maxf(0.4, height - base_h - cap_h)
	# 사각 주초 + 원형 토러스 받침
	k.box(Vector3(radius * 2.75, base_h * 0.55, radius * 2.75), pos + Vector3(0.0, base_h * 0.275, 0.0), 0.0)
	if k.lod == 0:
		k.cyl(radius * 1.24, base_h * 0.45, pos + Vector3(0.0, base_h * 0.775, 0.0), "y", n)
	# 살짝 가늘어지는 엔타시스(entasis) 기둥 몸통
	k.lathe([
		[0.0, radius * 1.02],
		[shaft_h * 0.40, radius * 0.99],
		[shaft_h, radius * 0.88]
	], pos + Vector3(0.0, base_h, 0.0), "y", n, 0.8)
	# 주두 (에키누스 + 아바쿠스)
	var cy: float = pos.y + base_h + shaft_h
	if k.lod == 0:
		k.cone(radius * 0.94, radius * 1.30, cap_h * 0.66, Vector3(pos.x, cy + cap_h * 0.33, pos.z), "y", n)
	k.box(Vector3(radius * 2.85, cap_h * 0.34, radius * 2.85), Vector3(pos.x, cy + cap_h * 0.83, pos.z), 0.0)


# 임의 방향 반원 아치 창문 또는 출입구 (로컬 -Z가 바깥면)
static func _arch_bay(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	stone_col: Color,
	is_door: bool,
	is_lit: bool = true,
	glass_style: int = 0
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	if k.lod == 1:
		# LOD 1 경량 아치 창(사각 프레임 + 유리로 25% 이하 유지)
		k.paint(stone_col, 0.66, 0.0, 0.24)
		k.box(Vector3(w + 0.36, h + 0.18, 0.26), Vector3(0.0, h * 0.5, -0.05), 0.0)
		B.set_glass(k, is_lit, glass_style, 0.24)
		k.box(Vector3(w * 0.86, h * 0.88, 0.08), Vector3(0.0, h * 0.5, -0.18), 0.0)
		k.xf = keep
		return
	var r: float = w * 0.5
	var side_h: float = maxf(0.6, h - r)
	var seg: int = 9
	# 석재 아치 테두리 (바깥면 -0.22, 벽면 안쪽 +0.16)
	k.paint(stone_col, 0.66, 0.0, 0.24)
	var outer_p: Array = MeshKit.arch_profile(w + 0.44, 0.0, side_h, h + 0.22, seg)
	k.extrude(outer_p, -0.22, 0.16, 0.4)
	# 안쪽 어두운 오목 배경
	k.paint(Color("#171a1f"), 0.85, 0.0, 0.15)
	var inner_p: Array = MeshKit.arch_profile(w, 0.04, side_h, h, seg)
	k.extrude(inner_p, -0.04, 0.12, 0.4)
	if is_door:
		var door_h: float = minf(2.75, side_h - 0.10)
		k.paint(Color("#3a271b"), 0.48, 0.18, 0.20)
		k.box(Vector3(w * 0.90, door_h, 0.12), Vector3(0.0, door_h * 0.5 + 0.04, -0.16), 0.0)
		B.set_glass(k, is_lit, glass_style, 0.28)
		for sx: float in [-w * 0.22, w * 0.22]:
			k.box(Vector3(w * 0.32, door_h * 0.58, 0.05), Vector3(sx, door_h * 0.56, -0.215), 0.0)
		var fan_p: Array = MeshKit.arch_profile(w * 0.90, door_h, side_h, h - 0.05, seg)
		k.extrude(fan_p, -0.225, -0.09, 0.4)
		if k.lod == 0:
			k.paint(B.TRIM_BRONZE, 0.36, 0.65, 0.15)
			k.box(Vector3(0.09, door_h, 0.14), Vector3(0.0, door_h * 0.5 + 0.04, -0.18), 0.0)
			k.box(Vector3(w * 0.92, 0.10, 0.12), Vector3(0.0, door_h + 0.06, -0.21), 0.0)
			k.brass()
			for sx: float in [-0.16, 0.16]:
				k.box(Vector3(0.045, 0.42, 0.08), Vector3(sx, 1.25, -0.25), 0.0)
	else:
		B.set_glass(k, is_lit, glass_style, 0.23)
		var win_p: Array = MeshKit.arch_profile(w * 0.90, 0.10, side_h, h - 0.05, seg)
		k.extrude(win_p, -0.225, -0.06, 0.4)
		if k.lod == 0:
			k.paint(B.TRIM_BRONZE, 0.38, 0.60, 0.15)
			k.box(Vector3(0.06, h - 0.18, 0.06), Vector3(0.0, h * 0.5, -0.235), 0.0)
			k.box(Vector3(w * 0.90, 0.075, 0.06), Vector3(0.0, side_h, -0.235), 0.0)
			k.box(Vector3(w * 0.90, 0.055, 0.06), Vector3(0.0, side_h * 0.52, -0.235), 0.0)
			k.paint(stone_col.lightened(0.04), 0.64, 0.0, 0.22)
			k.box(Vector3(w + 0.64, 0.16, 0.38), Vector3(0.0, 0.02, -0.14), 0.0)
	if k.lod == 0:
		# 아치 꼭대기 쐐기돌(keystone)
		k.paint(stone_col.lightened(0.05), 0.62, 0.0, 0.20)
		k.box(Vector3(0.30, 0.44, 0.32), Vector3(0.0, h + 0.15, -0.12), 0.0)
	k.xf = keep


# 삼각 박공 페디먼트 (앞면 -Z 기준, 지붕 경사면은 어두운 슬레이트/구리로 대비)
static func _pediment(k: MeshKit, pos: Vector3, rot_y: float, width: float, rise: float, depth: float, stone_col: Color, recess_col: Color, roof_col: Color = Color("#2a3038")) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var hw: float = width * 0.5
	k.paint(stone_col, 0.66, 0.0, 0.24)
	k.extrude([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(0.0, rise)], -depth * 0.5, depth * 0.5, 0.3)
	var slope_len: float = sqrt(hw * hw + rise * rise) + 0.26
	var ang: float = atan2(rise, hw)
	# 경사 지붕 슬래브(어두운 슬레이트) + 앞면 석재 경사 코니스 몰딩
	for sx: float in [-1.0, 1.0]:
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * hw * 0.5, rise * 0.5 + 0.12, 0.06))
		k.paint(roof_col, 0.68, 0.12, 0.30)
		k.box(Vector3(slope_len, 0.18, depth + 0.14), Vector3.ZERO, 0.0)
		k.xf = sk
	k.paint(roof_col.darkened(0.15), 0.65, 0.12, 0.28)
	k.box(Vector3(0.24, 0.16, depth + 0.22), Vector3(0.0, rise + 0.16, 0.04), 0.0)
	if k.lod == 0:
		# 안쪽 오목 팀파눔(tympanum) + 중앙 장식 메달리온
		k.paint(recess_col, 0.70, 0.0, 0.30)
		k.extrude([Vector2(-hw * 0.78, 0.22), Vector2(hw * 0.78, 0.22), Vector2(0.0, rise * 0.78)], -depth * 0.5 - 0.08, -depth * 0.5 + 0.05, 0.3)
		k.paint(GOLD_TRIM, 0.38, 0.65, 0.16)
		k.cyl(minf(rise * 0.22, 0.44), 0.14, Vector3(0.0, rise * 0.42, -depth * 0.5 - 0.09), "z", 12)
		# 앞면 석재 경사 테두리 코니스
		k.paint(stone_col.lightened(0.05), 0.62, 0.0, 0.22)
		for sx: float in [-1.0, 1.0]:
			var fk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * hw * 0.5, rise * 0.5 + 0.10, -depth * 0.5 - 0.04))
			k.box(Vector3(slope_len + 0.08, 0.24, 0.34), Vector3.ZERO, 0.0)
			k.xf = fk
	k.xf = keep


# 고전 석조 난간대(발루스트레이드) 한 구간 (A->B)
static func _balustrade(k: MeshKit, a: Vector3, b: Vector3, h: float, col: Color, spacing: float = 0.62) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.25:
		return
	var mid: Vector3 = (a + b) * 0.5
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	k.paint(col, 0.68, 0.0, 0.24)
	if k.lod >= 1:
		k.box(Vector3(0.28, h, length), Vector3(0.0, h * 0.5, 0.0), 0.0)
		k.xf = keep
		return
	# 하부 받침 & 상부 두겁
	k.box(Vector3(0.30, 0.16, length), Vector3(0.0, 0.08, 0.0), 0.0)
	k.box(Vector3(0.34, 0.16, length), Vector3(0.0, h - 0.08, 0.0), 0.0)
	# 사각 석조 난간 동자(balusters) — 깔끔하고 가볍다
	var n: int = maxi(2, int(length / spacing))
	var bh: float = h - 0.32
	for i: int in range(1, n):
		var pz: float = -length * 0.5 + float(i) * (length / float(n))
		k.box(Vector3(0.11, bh, 0.11), Vector3(0.0, 0.16 + bh * 0.5, pz), 0.0)
	k.xf = keep


# 고전 청동 가로등 / 계단 촛대등
static func _pedestal_lamp(k: MeshKit, pos: Vector3, h: float = 2.0) -> void:
	if k.lod >= 2:
		return
	k.paint(B.TRIM_BRONZE, 0.36, 0.72, 0.18)
	var n: int = 8 if k.lod == 0 else 6
	k.lathe([
		[0.0, 0.26], [0.22, 0.22], [0.35, 0.14], [h * 0.78, 0.08], [h * 0.88, 0.16], [h, 0.12]
	], pos, "y", n, 0.5)
	k.glow(Color("#ffe6aa"), 0.82, true)
	k.ball(0.22, pos + Vector3(0.0, h + 0.18, 0.0), n)
	if k.lod == 0:
		k.paint(B.TRIM_BRONZE, 0.36, 0.72, 0.18)
		k.cone(0.18, 0.03, 0.20, pos + Vector3(0.0, h + 0.44, 0.0), "y", 8)


# 원형 시계 문자판 (axis: "x" 또는 "z", dir: ±1)
static func _clock_face(k: MeshKit, center: Vector3, r: float, axis: String, dir: float, bezel_col: Color) -> void:
	var n: int = 16 if k.lod == 0 else 10
	var off: Vector3 = Vector3(dir * 0.08, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.08)
	var face_off: Vector3 = Vector3(dir * 0.15, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.15)
	k.paint(bezel_col, 0.34, 0.72, 0.14)
	k.cyl(r + 0.12, 0.18, center + off, axis, n)
	k.glow(Color("#fff2d4"), 0.76, true)
	k.cyl(r, 0.08, center + face_off, axis, n)
	if k.lod == 0:
		var hand_off: Vector3 = Vector3(dir * 0.20, 0.0, 0.0) if axis == "x" else Vector3(0.0, 0.0, dir * 0.20)
		k.paint(Color("#191b1f"), 0.40, 0.40, 0.10)
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			var major: bool = i % 3 == 0
			var tr: float = r * 0.78
			var pt: Vector3 = Vector3(0.0, cos(a) * tr, sin(a) * tr) if axis == "x" else Vector3(sin(a) * tr, cos(a) * tr, 0.0)
			var ms: float = 0.085 if major else 0.045
			k.box(Vector3(0.04, ms, ms), center + hand_off + pt, 0.0)
		var keep: Transform3D = k.xf
		var rot_axis: Vector3 = Vector3.RIGHT if axis == "x" else Vector3.BACK
		k.xf = keep * Transform3D(Basis(rot_axis, -0.55), center + hand_off)
		k.box(Vector3(0.04, r * 0.52, 0.065) if axis == "x" else Vector3(0.065, r * 0.52, 0.04), Vector3(0.0, r * 0.22, 0.0), 0.0)
		k.xf = keep * Transform3D(Basis(rot_axis, 0.78), center + hand_off)
		k.box(Vector3(0.04, r * 0.72, 0.05) if axis == "x" else Vector3(0.05, r * 0.72, 0.04), Vector3(0.0, r * 0.32, 0.0), 0.0)
		k.xf = keep


# 병원 십자 표지판 (로컬 -Z 방향 정면, 붉은/청록 방패 위 밝은 흰 십자)
static func _medical_sign(k: MeshKit, pos: Vector3, rot_y: float, size: float, bg_col: Color, glow_cross: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(bg_col, 0.38, 0.12, 0.12)
	k.box(Vector3(size, size, 0.16), Vector3.ZERO, 0.0)
	if glow_cross:
		k.glow(Color("#f4fbff"), 0.78, true)
	else:
		k.paint(Color("#eaeef2"), 0.35, 0.0, 0.06)
	k.box(Vector3(size * 0.66, size * 0.22, 0.08), Vector3(0.0, 0.0, -0.09), 0.0)
	k.box(Vector3(size * 0.22, size * 0.66, 0.08), Vector3(0.0, 0.0, -0.09), 0.0)
	k.xf = keep


# ==============================================================================
# 1a. hospital_a (1950): 적벽돌·석회암 대칭 날개 병원, 구급차 캐노피, 십자 표지
#     터: 16x16m 안 (15.2x15.2m), 앞 -Z, 높이 ~17.6m
# ==============================================================================
static func _hospital_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 3.65
	var f_h: float = 3.15
	var upper_y: float = base_y + g_h        # 3.79
	var roof_y: float = upper_y + f_h * 3.0  # 13.24

	# 1) 부지 포장 + 전면 구급차 진입로 아스팔트 루프
	k.paint(B.CONC_LIGHT, 0.84, 0.0, 0.28)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(Color("#2d3136"), 0.88, 0.0, 0.36)
	k.box(Vector3(13.6, 0.05, 3.6), Vector3(0.0, base_y + 0.025, -5.6), 0.0)
	# 화단 잔디(전면 좌우 코너)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(2.4, 0.10, 2.2), Vector3(sx * 6.0, base_y + 0.05, -6.2), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(CREAM_STONE, 0.72, 0.0, 0.28)
		k.box(Vector3(14.2, g_h, 7.6), Vector3(0.0, base_y + g_h * 0.5, 2.2), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(3.8, g_h, 3.0), Vector3(sx * 5.2, base_y + g_h * 0.5, -2.6), 0.0)
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(14.2, f_h * 3.0, 7.6), Vector3(0.0, upper_y + f_h * 1.5, 2.2), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(3.8, f_h * 3.0, 3.0), Vector3(sx * 5.2, upper_y + f_h * 1.5, -2.6), 0.0)
		B.set_glass(k, true, 0, 0.24)
		for f: int in range(3):
			k.box(Vector3(14.3, 1.25, 6.2), Vector3(0.0, upper_y + (float(f) + 0.5) * f_h, 2.2), 0.0)
			k.box(Vector3(12.2, 1.25, 7.7), Vector3(0.0, upper_y + (float(f) + 0.5) * f_h, 2.2), 0.0)
		B.hip_roof(k, 0.0, 2.2, 14.2, 7.6, roof_y, 2.4, B.ROOF_SLATE, CREAM_STONE, 0.32)
		# 중앙 구급차 캐노피 + 병원 십자 표지
		k.paint(CREAM_STONE, 0.68, 0.0, 0.24)
		k.box(Vector3(5.4, 0.55, 3.6), Vector3(0.0, 3.55, -3.4), 0.0)
		k.paint(RED_BRIGHT, 0.40, 0.0, 0.14)
		k.box(Vector3(5.48, 0.22, 3.68), Vector3(0.0, 3.72, -3.4), 0.0)
		_medical_sign(k, Vector3(0.0, roof_y + 0.65, -1.65), 0.0, 1.85, RED_BRIGHT, true)
		# 옥상 중앙 환기 큐폴라
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(2.2, 1.8, 2.2), Vector3(0.0, roof_y + 2.6, 2.2), 0.0)
		k.paint(COPPER_RICH, 0.46, 0.30, 0.24)
		k.cone(1.5, 0.08, 1.6, Vector3(0.0, roof_y + 4.3, 2.2), "y", 6)
		return k

	# 2) 1층 석회암 기단동 (중앙동 + 좌우 돌출 날개)
	B.facade_block(k, Vector2(0.0, 2.2), 14.2, 7.6, base_y, 1, g_h, 6, 3, CREAM_STONE, 0.72, 0.30, B.TRIM_WHITE, 7101, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.80, "sill_h": 0.90, "head_h": 0.50,
		"max_win_w": 1.35, "lit_ratio": 0.72, "sides": [1, 2, 3]
	})
	# 전면 1층 중앙 벽체 + 출입구
	k.paint(CREAM_STONE, 0.72, 0.0, 0.30)
	k.box(Vector3(6.8, g_h, 0.45), Vector3(0.0, base_y + g_h * 0.5, -1.55), 0.0)
	_arch_bay(k, Vector3(0.0, base_y, -1.70), 0.0, 2.6, 3.15, CREAM_STONE, true, true, 0)
	# 1층 좌우 전진 병동 날개 (x=±5.2, z=-2.65)
	for sx: float in [-1.0, 1.0]:
		var w_sides: Array = [0, 2] if sx < 0.0 else [0, 3]
		B.facade_block(k, Vector2(sx * 5.2, -2.70), 3.8, 2.6, base_y, 1, g_h, 2, 1, CREAM_STONE, 0.72, 0.30, B.TRIM_WHITE, 7105 + int(sx), {
			"recess": 0.20, "pier_w": 0.50, "corner_w": 0.65, "sill_h": 0.90, "head_h": 0.50,
			"max_win_w": 1.10, "lit_ratio": 0.65, "sides": w_sides
		})
	# 층간 석회암 돌림띠
	k.paint(CREAM_STONE.lightened(0.04), 0.66, 0.0, 0.24)
	k.box(Vector3(14.55, 0.28, 7.95), Vector3(0.0, upper_y, 2.2), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(4.15, 0.28, 2.95), Vector3(sx * 5.2, upper_y, -2.70), 0.0)

	# 3) 2~4층 적벽돌 병동 (중앙동 + 좌우 전진 날개 + 햇볕 테라스 일광욕 발코니)
	B.facade_block(k, Vector2(0.0, 2.2), 14.2, 7.6, upper_y, 3, f_h, 6, 3, B.BRICK_RED, 0.82, 0.36, CREAM_STONE, 7111, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.82, "sill_h": 0.78, "head_h": 0.44,
		"max_win_w": 1.32, "lit_ratio": 0.62, "sides": [0, 1, 2, 3]
	})
	for sx: float in [-1.0, 1.0]:
		var w_sides: Array = [0, 2, 3]
		B.facade_block(k, Vector2(sx * 5.2, -2.70), 3.8, 2.6, upper_y, 3, f_h, 2, 1, B.BRICK_RED, 0.82, 0.36, CREAM_STONE, 7121 + int(sx), {
			"recess": 0.20, "pier_w": 0.48, "corner_w": 0.65, "sill_h": 0.78, "head_h": 0.44,
			"max_win_w": 1.08, "lit_ratio": 0.58, "sides": w_sides
		})
		# 3층 앞면 일광욕 철제 발코니 (1950년대 병원의 특징)
		B.balcony(k, Vector3(sx * 5.2, upper_y + f_h * 1.0, -4.02), 0.0, 2.85, 0.75, CREAM_STONE, B.TRIM_DARK, false)
	# 중앙 입구 위 2~4층 석회암 강조 현관부(중앙 리잘리트) + 병원 대형 십자 표지
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	for sx: float in [-1.65, 1.65]:
		k.box(Vector3(0.42, f_h * 3.0, 0.32), Vector3(sx, upper_y + f_h * 1.5, -1.66), 0.0)
	# 전면 지붕 처마 위 석조 페디먼트 사인 보드 + 밝은 병원 십자 표지 (뒤쪽 지붕으로 깊게 연결)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(4.2, 2.2, 3.2), Vector3(0.0, roof_y + 1.05, -0.20), 0.0)
	_pediment(k, Vector3(0.0, roof_y + 2.15, -0.20), 0.0, 4.4, 1.05, 3.35, CREAM_STONE, WARM_STONE, B.ROOF_SLATE)
	_medical_sign(k, Vector3(0.0, roof_y + 1.05, -1.82), 0.0, 1.55, RED_BRIGHT, true)
	# 후면 옥상에도 작은 십자 표지
	_medical_sign(k, Vector3(0.0, roof_y - 0.85, 6.08), PI, 1.25, RED_BRIGHT, true)

	# 4) 전면 구급차 차양 캐노피 (포르트코셰르, z: -5.45 .. -1.65)
	var can_y: float = base_y + 3.35
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	k.box(Vector3(5.6, 0.46, 3.85), Vector3(0.0, can_y, -3.55), 0.0)
	k.paint(B.ROOF_TAR, 0.82, 0.05, 0.30)
	k.box(Vector3(5.1, 0.08, 3.45), Vector3(0.0, can_y + 0.24, -3.55), 0.0)
	# 붉은 응급실 띠 + 야간 LED 하부 조명
	k.paint(RED_BRIGHT, 0.38, 0.05, 0.14)
	k.box(Vector3(5.68, 0.18, 3.92), Vector3(0.0, can_y + 0.12, -3.55), 0.0)
	_medical_sign(k, Vector3(0.0, can_y + 0.45, -5.48), 0.0, 0.85, RED_BRIGHT, true)
	# 캐노피 지지 기둥 2개 + 보호 볼라드
	for sx: float in [-2.35, 2.35]:
		k.paint(CREAM_STONE, 0.68, 0.0, 0.26)
		k.box(Vector3(0.46, can_y - base_y - 0.20, 0.46), Vector3(sx, base_y + (can_y - base_y - 0.20) * 0.5, -5.15), 0.0)
		k.paint(RED_BRIGHT, 0.42, 0.1, 0.16)
		k.box(Vector3(0.52, 0.55, 0.52), Vector3(sx, base_y + 0.28, -5.15), 0.0)
	if lod == 0:
		k.glow(Color("#fff2d6"), 0.68, true)
		k.box(Vector3(4.2, 0.06, 2.4), Vector3(0.0, can_y - 0.26, -3.6), 0.0)
		# 구급차 진입로 경계등
		k.glow(Color("#ff3a30"), 0.85, true)
		for sx: float in [-2.55, 2.55]:
			k.ball(0.11, Vector3(sx, can_y + 0.30, -5.45), 6)

	# 5) 상부 처마 돌림띠 + 슬레이트 모임지붕 + 좌우 날개 지붕 + 중앙 환기 큐폴라 + 보일러 굴뚝
	B.cornice(k, 0.0, 2.2, 14.2, 7.6, roof_y, 0.48, CREAM_STONE, 0.34, true)
	B.hip_roof(k, 0.0, 2.2, 14.2, 7.6, roof_y + 0.48, 2.45, B.ROOF_SLATE, CREAM_STONE, 0.36)
	for sx: float in [-1.0, 1.0]:
		B.cornice(k, sx * 5.2, -2.70, 3.8, 2.6, roof_y, 0.44, CREAM_STONE, 0.28, false)
		B.hip_roof(k, sx * 5.2, -2.70, 3.8, 2.6, roof_y + 0.44, 1.55, B.ROOF_SLATE, CREAM_STONE, 0.26)
	# 중앙 옥상 환기 큐폴라 (구리 지붕 + 랜턴)
	var cup_y: float = roof_y + 2.45
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(2.3, 1.35, 2.3), Vector3(0.0, cup_y + 0.675, 2.2), 0.0)
	k.cyl(0.95, 1.15, Vector3(0.0, cup_y + 1.35 + 0.575, 2.2), "y", 10 if lod == 0 else 6)
	k.glow(Color("#ffe6a8"), 0.56, true)
	k.cyl(0.98, 0.55, Vector3(0.0, cup_y + 1.92, 2.2), "y", 10 if lod == 0 else 6)
	k.paint(COPPER_RICH, 0.46, 0.32, 0.24)
	k.cone(1.18, 0.07, 1.45, Vector3(0.0, cup_y + 2.50 + 0.725, 2.2), "y", 10 if lod == 0 else 6)
	# 뒤쪽 보일러 적벽돌 굴뚝 + 옥상 물탱크
	B.chimney(k, Vector3(-4.6, roof_y + 0.8, 4.2), 0.95, 0.95, 3.6, B.BRICK_DARK, 2)
	B.water_tank(k, Vector3(4.4, roof_y + 0.48, 3.2), 0.82)
	# 전면 화단 관목
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			B.bush(k, Vector3(sx * 6.0, base_y + 0.12, -6.2), 0.72, 7131 if sx < 0.0 else 7132, B.FOLIAGE_B)
	return k


# ==============================================================================
# 1b. hospital_b (2000, 옥상 헬기장): 현대식 백색·청록 유리 종합병원 + 옥상 헬기장('H')
#     터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~22.0m
# ==============================================================================
static func _hospital_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var lob_h: float = 4.25
	var f_h: float = 3.25
	var floors: int = 4
	var top_y: float = base_y + lob_h + float(floors) * f_h  # 17.39m

	# 1) 깔끔한 광장 + 구급차 진입로 차선
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.22)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(Color("#2a2f35"), 0.86, 0.0, 0.30)
	k.box(Vector3(7.2, 0.05, 5.2), Vector3(-3.6, base_y + 0.025, -4.8), 0.0)
	# 전면 우측 작은 조경 화단
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(4.8, 0.12, 2.2), Vector3(4.5, base_y + 0.06, -6.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(B.STUCCO_WHITE, 0.44, 0.20, 0.12)
		k.box(Vector3(13.6, lob_h + float(floors) * f_h, 10.6), Vector3(0.0, base_y + (lob_h + float(floors) * f_h) * 0.5, 1.3), 0.0)
		B.set_glass(k, true, 3, 0.24)
		for f: int in range(4):
			k.box(Vector3(13.7, 1.55, 9.6), Vector3(0.0, base_y + lob_h + (float(f) + 0.5) * f_h, 1.3), 0.0)
			k.box(Vector3(12.6, 1.55, 10.7), Vector3(0.0, base_y + lob_h + (float(f) + 0.5) * f_h, 1.3), 0.0)
		# 전면 원통 유리 아트리움
		k.cyl(2.45, lob_h + float(floors) * f_h, Vector3(3.4, base_y + (lob_h + float(floors) * f_h) * 0.5, -3.6), "y", 8)
		# 응급실 캐노피 + 병원 십자 표지
		k.paint(B.STUCCO_WHITE, 0.38, 0.35, 0.12)
		k.box(Vector3(6.4, 0.52, 3.6), Vector3(-3.4, 3.9, -5.2), 0.0)
		k.paint(RED_BRIGHT, 0.36, 0.10, 0.10)
		k.box(Vector3(6.48, 0.20, 3.68), Vector3(-3.4, 4.10, -5.2), 0.0)
		_medical_sign(k, Vector3(-3.4, top_y - 1.1, -4.1), 0.0, 2.0, MED_TEAL, true)
		# 옥상 헬기장 원판 + 큰 'H'
		var hp_y: float = top_y + 1.85
		k.paint(Color("#394047"), 0.80, 0.08, 0.28)
		k.cyl(4.5, 0.40, Vector3(0.0, hp_y, 1.2), "y", 10)
		k.paint(Color("#e8c030"), 0.45, 0.0, 0.10)
		k.cyl(3.8, 0.44, Vector3(0.0, hp_y, 1.2), "y", 10)
		k.paint(Color("#394047"), 0.80, 0.08, 0.28)
		k.cyl(3.4, 0.47, Vector3(0.0, hp_y, 1.2), "y", 10)
		k.paint(Color("#eef2f6"), 0.38, 0.0, 0.08)
		k.box(Vector3(0.55, 0.12, 3.6), Vector3(-1.15, hp_y + 0.24, 1.2), 0.0)
		k.box(Vector3(0.55, 0.12, 3.6), Vector3(1.15, hp_y + 0.24, 1.2), 0.0)
		k.box(Vector3(2.4, 0.12, 0.55), Vector3(0.0, hp_y + 0.24, 1.2), 0.0)
		return k

	# 2) 1층 현대 유리 로비 + 좌측 응급실 구급차 캐노피
	B.modern_lobby(k, 0.0, 1.3, 13.4, 10.4, lob_h, B.STUCCO_WHITE, B.TRIM_ALUM, 3, 1.4)
	# 응급실 돌출 구급차 캐노피 (좌측 전면, x=-3.4, z=-5.3)
	var em_y: float = base_y + 3.75
	k.paint(B.STUCCO_WHITE, 0.36, 0.38, 0.12)
	k.box(Vector3(6.6, 0.52, 3.5), Vector3(-3.4, em_y, -5.25), 0.0)
	k.paint(RED_BRIGHT, 0.36, 0.10, 0.10)
	k.box(Vector3(6.68, 0.22, 3.58), Vector3(-3.4, em_y + 0.16, -5.25), 0.0)
	k.glow(Color("#ff3a30"), 0.85, true)
	k.box(Vector3(5.8, 0.10, 0.08), Vector3(-3.4, em_y + 0.16, -7.05), 0.0)
	# 캐노피 지지 강관 기둥 + 보호 볼라드
	k.paint(B.TRIM_ALUM, 0.30, 0.82, 0.12)
	for sx: float in [-6.1, -0.7]:
		k.cyl(0.16, em_y - base_y - 0.2, Vector3(sx, base_y + (em_y - base_y - 0.2) * 0.5, -6.55), "y", 10 if lod == 0 else 6)
	if lod == 0:
		k.glow(Color("#e8f7ff"), 0.72, true)
		k.box(Vector3(5.4, 0.06, 2.2), Vector3(-3.4, em_y - 0.28, -5.25), 0.0)
		_medical_sign(k, Vector3(-3.4, em_y + 0.78, -6.95), 0.0, 0.96, RED_BRIGHT, true)
		# 구급차 정차 보호 볼라드 6개
		for bi: int in range(6):
			var bx: float = -6.3 + float(bi) * 1.15
			k.paint(B.TRIM_ALUM, 0.32, 0.80, 0.14)
			k.cyl(0.08, 0.78, Vector3(bx, base_y + 0.39, -7.15), "y", 8)
			k.paint(RED_BRIGHT, 0.40, 0.0, 0.10)
			k.cyl(0.085, 0.14, Vector3(bx, base_y + 0.68, -7.15), "y", 8)

	# 3) 2~5층 현대 병동 본체 (백색 알루미늄 수평 스팬드럴 + 청록 유리 커튼월 + 브리즈솔레이유 루버)
	B.curtain_wall_block(k, Vector2(0.0, 1.3), 13.6, 10.6, base_y + lob_h, floors, f_h, 6, 4, B.TRIM_ALUM, B.STUCCO_WHITE, 3, 7201, {
		"fin_proj": 0.20, "fin_w": 0.13, "spandrel_h": 1.05, "lit_ratio": 0.60, "metal": 0.45
	})
	# LOD 0 전용: 각 병동 층 상부 수평 알루미늄 차양 루버(brise-soleil) — 현대 병원 특유의 깔끔한 음영
	if lod == 0:
		k.paint(B.STUCCO_WHITE, 0.34, 0.42, 0.12)
		for f: int in range(floors):
			var ly: float = base_y + lob_h + float(f) * f_h + f_h - 0.56
			# 정면 좌측 병동 차양 블레이드 2단
			for sub: int in range(2):
				var sy: float = ly + float(sub) * 0.20
				k.box(Vector3(7.6, 0.055, 0.36), Vector3(-2.8, sy, -4.16), 0.0)
				k.box(Vector3(13.4, 0.055, 0.36), Vector3(0.0, sy, 6.76), 0.0)
				for sx: float in [-1.0, 1.0]:
					k.box(Vector3(0.36, 0.055, 10.4), Vector3(sx * 6.96, sy, 1.3), 0.0)
			# 차양 지지 브래킷
			k.paint(B.TRIM_ALUM, 0.30, 0.80, 0.12)
			for bx: float in [-6.0, -4.0, -2.0, 0.0]:
				k.box(Vector3(0.05, 0.34, 0.36), Vector3(bx, ly + 0.06, -4.16), 0.0)
			for sx: float in [-1.0, 1.0]:
				for bz: float in [-2.6, 0.0, 2.6, 5.2]:
					k.box(Vector3(0.36, 0.34, 0.05), Vector3(sx * 6.96, ly + 0.06, bz), 0.0)

	# 전면 우측 반원통 유리 아트리움 타워 (x=3.5, z=-3.55)
	var atr_h: float = lob_h + float(floors) * f_h + 0.5
	var atr_n: int = 16 if lod == 0 else 8
	B.set_glass(k, true, 3, 0.17)
	k.cyl(2.38, atr_h, Vector3(3.5, base_y + atr_h * 0.5, -3.55), "y", atr_n)
	k.paint(B.STUCCO_WHITE, 0.36, 0.35, 0.12)
	for f: int in range(floors + 2):
		var ry: float = base_y + lob_h + float(f) * f_h if f <= floors else base_y + atr_h
		k.cyl(2.52, 0.38, Vector3(3.5, ry, -3.55), "y", atr_n)
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.30, 0.80, 0.12)
		for i: int in range(10):
			var a: float = PI + float(i) * (PI / 9.0)
			k.box(Vector3(0.08, atr_h, 0.12), Vector3(3.5 + cos(a) * 2.42, base_y + atr_h * 0.5, -3.55 + sin(a) * 2.42), 0.0)

	# 옥상 파라펫 위 전면·후면 대형 발광 병원 십자 표지판 (창문/기둥과 겹치지 않는 상단 배치!)
	B.flat_roof_parapet(k, 0.0, 1.3, 13.6, 10.6, top_y, 1.05, B.STUCCO_WHITE, B.TRIM_ALUM, B.ROOF_GRAVEL)
	k.paint(B.STUCCO_WHITE, 0.38, 0.30, 0.12)
	k.box(Vector3(2.8, 2.2, 0.38), Vector3(-3.4, top_y + 1.05, -3.90), 0.0)
	_medical_sign(k, Vector3(-3.4, top_y + 1.05, -4.12), 0.0, 1.85, MED_TEAL, true)
	_medical_sign(k, Vector3(0.0, top_y + 0.55, 6.72), PI, 1.75, MED_TEAL, true)
	# 엘리베이터 기계실 펜트하우스(뒤쪽 좌측 구석으로 여유 확보) + 공조기
	B.rooftop_penthouse(k, Vector3(-5.0, top_y + 0.16, 4.95), Vector3(2.9, 2.35, 2.4), B.STUCCO_WHITE, B.TRIM_ALUM)
	B.rooftop_hvac(k, Vector3(4.6, top_y + 0.16, 5.15), 2.4, 1.05, 1.5)

	# 4) 핵심 상징: 옥상 고가 헬기장 (Helipad Deck, 펜트하우스와 간섭 0!)
	var hp_x: float = 0.85
	var hp_z: float = 0.25
	var hp_y: float = top_y + 2.05
	var hp_r: float = 4.20
	var hp_seg: int = 16 if lod == 0 else 8
	# 헬기장 지지 강철 트러스 기둥 8개 + 대각 X가새
	k.paint(Color("#4c5660"), 0.42, 0.72, 0.22)
	var n_leg: int = 8 if lod == 0 else 4
	for i: int in range(n_leg):
		var a: float = TAU * float(i) / float(n_leg) + PI * 0.125
		var lx0: float = hp_x + cos(a) * 2.85
		var lz0: float = hp_z + sin(a) * 2.85
		var lx1: float = hp_x + cos(a) * 3.45
		var lz1: float = hp_z + sin(a) * 3.45
		k.tube([Vector3(lx0, top_y + 0.14, lz0), Vector3(lx1, hp_y - 0.15, lz1)], 0.15, 6 if lod == 0 else 4)
		if lod == 0:
			var a2: float = TAU * float((i + 1) % n_leg) / float(n_leg) + PI * 0.125
			k.tube([Vector3(lx0, top_y + 0.40, lz0), Vector3(hp_x + cos(a2) * 3.40, hp_y - 0.22, hp_z + sin(a2) * 3.40)], 0.06, 4)
			k.tube([Vector3(lx1, hp_y - 0.22, lz1), Vector3(hp_x + cos(a2) * 2.85, top_y + 0.40, hp_z + sin(a2) * 2.85)], 0.06, 4)
	# 헬기장 원형 강철·콘크리트 데크 + 하부 링거더 + 8개 방사형 I빔
	k.paint(Color("#3a424a"), 0.78, 0.15, 0.25)
	k.cyl(hp_r, 0.36, Vector3(hp_x, hp_y, hp_z), "y", hp_seg)
	k.paint(Color("#54606b"), 0.42, 0.65, 0.20)
	k.cyl(hp_r + 0.12, 0.14, Vector3(hp_x, hp_y - 0.22, hp_z), "y", hp_seg)
	# 노란 착륙 유도 원 + 중앙 짙은 패드 + 선명한 흰색 'H'
	k.paint(Color("#eab824"), 0.46, 0.0, 0.10)
	k.cyl(3.35, 0.05, Vector3(hp_x, hp_y + 0.19, hp_z), "y", hp_seg)
	k.paint(Color("#333a42"), 0.80, 0.08, 0.24)
	k.cyl(2.88, 0.065, Vector3(hp_x, hp_y + 0.20, hp_z), "y", hp_seg)
	k.paint(Color("#f0f4f8"), 0.36, 0.0, 0.06)
	k.box(Vector3(0.52, 0.05, 3.40), Vector3(hp_x - 1.05, hp_y + 0.25, hp_z), 0.0)
	k.box(Vector3(0.52, 0.05, 3.40), Vector3(hp_x + 1.05, hp_y + 0.25, hp_z), 0.0)
	k.box(Vector3(2.15, 0.05, 0.52), Vector3(hp_x, hp_y + 0.25, hp_z), 0.0)
	# 안전망 외곽 16분할 프레임 + 3단 와이어 링 + 야간 녹색·호박색 유도등 8개
	var net_n: int = 16 if lod == 0 else 8
	for i: int in range(net_n):
		var a: float = TAU * float(i) / float(net_n)
		var px: float = hp_x + cos(a) * (hp_r + 0.04)
		var pz: float = hp_z + sin(a) * (hp_r + 0.04)
		if lod == 0:
			var nx: float = hp_x + cos(a) * (hp_r + 0.85)
			var nz: float = hp_z + sin(a) * (hp_r + 0.85)
			k.paint(B.TRIM_ALUM, 0.35, 0.78, 0.14)
			k.tube([Vector3(px, hp_y, pz), Vector3(nx, hp_y + 0.24, nz)], 0.038, 4)
			var a2: float = TAU * float((i + 1) % net_n) / float(net_n)
			for ring_t: float in [0.35, 0.68, 1.0]:
				var rr: float = hp_r + 0.85 * ring_t
				var ry: float = hp_y + 0.24 * ring_t
				k.tube([Vector3(hp_x + cos(a) * rr, ry, hp_z + sin(a) * rr), Vector3(hp_x + cos(a2) * rr, ry, hp_z + sin(a2) * rr)], 0.024, 4)
		if i % (2 if lod == 0 else 1) == 0:
			var idx_l: int = i / (2 if lod == 0 else 1)
			k.glow(Color("#38ff7a") if idx_l % 2 == 0 else Color("#ffbb38"), 0.88, true)
			k.ball(0.14, Vector3(px, hp_y + 0.26, pz), 6)
	# 엘리베이터 펜트하우스에서 헬기장으로 오르는 강철 계단·난간 + 풍향계 + 태양광 패널
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.35, 0.75, 0.15)
		var st_a := Vector3(-3.55, top_y + 0.25, 4.15)
		var st_b := Vector3(-1.85, hp_y + 0.02, 3.05)
		k.tube([st_a, st_b], 0.12, 5)
		k.tube([st_a + Vector3(-0.55, 0, -0.55), st_b + Vector3(-0.55, 0, -0.55)], 0.12, 5)
		k.tube([st_a + Vector3(0, 0.95, 0), st_b + Vector3(0, 0.95, 0)], 0.035, 4)
		k.tube([st_a + Vector3(-0.55, 0.95, -0.55), st_b + Vector3(-0.55, 0.95, -0.55)], 0.035, 4)
		for st: int in range(1, 7):
			var p: Vector3 = st_a.lerp(st_b, float(st) / 7.0)
			k.box(Vector3(0.75, 0.06, 0.32), p + Vector3(-0.27, 0.02, -0.27), 0.0)
		# 주황·흰 줄무늬 풍향계(Windsock)
		k.bright_steel()
		k.cyl(0.05, 2.4, Vector3(5.6, top_y + 1.35, -2.8), "y", 6)
		k.paint(Color("#e85d1a"), 0.62, 0.0, 0.10)
		k.cone(0.22, 0.09, 1.15, Vector3(6.18, top_y + 2.45, -2.8), "x", 8)
		# 전면 화단 나무 1그루
		B.tree_organic(k, Vector3(4.6, base_y + 0.12, -5.9), 4.6, 1.45, 7211, B.FOLIAGE_B, B.FOLIAGE_A)
	return k


# ==============================================================================
# 2. university_a: 시계탑과 기둥 현관 — 적벽돌·석회암 대학 본관과 높은 시계탑
#    터: 16x16m 안 (15.2x15.2m), 앞 -Z, 높이 ~28.5m
# ==============================================================================
static func _university_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var pod_y: float = 1.05
	var hall_z: float = 1.15
	var hall_w: float = 14.2
	var hall_d: float = 9.2
	var f_h: float = 3.25
	var floors: int = 3
	var roof_y: float = pod_y + float(floors) * f_h  # 10.80m

	# 1) 대학 캠퍼스 잔디 마당 + 석조 진입 보도
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.16)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.GRANITE.lightened(0.06), 0.80, 0.0, 0.28)
	k.box(Vector3(6.2, base_y + 0.04, 4.4), Vector3(0.0, (base_y + 0.04) * 0.5, -5.4), 0.0)
	# 석조 기단 (z: -3.7 .. +6.0)
	k.paint(B.GRANITE, 0.78, 0.0, 0.34)
	k.box(Vector3(hall_w + 0.4, pod_y - base_y, hall_d + 0.5), Vector3(0.0, base_y + (pod_y - base_y) * 0.5, hall_z), 0.0)
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	k.box(Vector3(hall_w + 0.6, 0.16, hall_d + 0.7), Vector3(0.0, pod_y, hall_z), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(hall_w, float(floors) * f_h, hall_d), Vector3(0.0, pod_y + float(floors) * f_h * 0.5, hall_z), 0.0)
		B.set_glass(k, true, 0, 0.24)
		for f: int in range(3):
			k.box(Vector3(hall_w + 0.08, 1.35, hall_d * 0.72), Vector3(0.0, pod_y + (float(f) + 0.5) * f_h, hall_z), 0.0)
			k.box(Vector3(hall_w * 0.82, 1.35, hall_d + 0.08), Vector3(0.0, pod_y + (float(f) + 0.5) * f_h, hall_z), 0.0)
		# 전면 4기둥 현관 + 페디먼트
		k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
		for cx: float in [-2.4, -0.8, 0.8, 2.4]:
			k.cyl(0.24, 6.4, Vector3(cx, pod_y + 3.2, -5.05), "y", 6)
		k.box(Vector3(6.0, 0.65, 2.1), Vector3(0.0, pod_y + 6.7, -4.4), 0.0)
		_pediment(k, Vector3(0.0, pod_y + 7.0, -4.4), 0.0, 6.2, 1.75, 2.2, CREAM_STONE, DEEP_STONE, B.ROOF_SLATE)
		B.hip_roof(k, 0.0, hall_z, hall_w, hall_d, roof_y, 3.1, B.ROOF_SLATE, CREAM_STONE, 0.36)
		# 중앙 높은 시계탑 + 4면 시계 + 구리 첨탑 (높이 ~28.5m)
		var tz: float = -0.35
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.34)
		k.box(Vector3(4.1, 10.6, 4.1), Vector3(0.0, roof_y + 5.3, tz), 0.0)
		k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
		k.box(Vector3(4.4, 0.55, 4.4), Vector3(0.0, roof_y + 10.6, tz), 0.0)
		k.glow(Color("#fff2d4"), 0.78, true)
		k.box(Vector3(4.25, 1.9, 1.9), Vector3(0.0, roof_y + 8.6, tz), 0.0)
		k.box(Vector3(1.9, 1.9, 4.25), Vector3(0.0, roof_y + 8.6, tz), 0.0)
		k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
		k.cyl(1.45, 2.4, Vector3(0.0, roof_y + 12.0, tz), "y", 8)
		k.paint(COPPER_RICH, 0.45, 0.32, 0.24)
		k.cone(1.65, 0.08, 4.4, Vector3(0.0, roof_y + 15.4, tz), "y", 8)
		return k

	# 2) 본관 3층 적벽돌·석회암 대학 건물 (좌우 약간 돌출된 학부 날개)
	B.facade_block(k, Vector2(0.0, hall_z), hall_w, hall_d, pod_y, floors, f_h, 6, 3, B.BRICK_RED, 0.82, 0.36, CREAM_STONE, 7301, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.84, "sill_h": 0.76, "head_h": 0.42,
		"max_win_w": 1.24, "lit_ratio": 0.48
	})
	# 전면 좌우 돌출 학부 날개
	for sx: float in [-1.0, 1.0]:
		B.facade_block(k, Vector2(sx * 5.2, -3.55), 3.6, 0.9, pod_y, floors, f_h, 1, 1, B.BRICK_RED, 0.82, 0.36, CREAM_STONE, 7311 + int(sx), {
			"recess": 0.18, "pier_w": 0.48, "corner_w": 0.68, "sill_h": 0.76, "head_h": 0.42,
			"max_win_w": 1.50, "lit_ratio": 0.55, "sides": [0]
		})
	# 석회암 층간 돌림띠 (1~2층 사이) + 모서리 꿴돌
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	k.box(Vector3(hall_w + 0.30, 0.24, hall_d + 0.30), Vector3(0.0, pod_y + f_h, hall_z), 0.0)
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			for q: int in range(10):
				var qy: float = pod_y + 0.45 + float(q) * 0.94
				var qlen: float = 0.66 if q % 2 == 0 else 0.44
				for sz: float in [-1.0, 1.0]:
					k.box(Vector3(qlen, 0.50, 0.42), Vector3(sx * (hall_w * 0.5 + 0.04 - qlen * 0.42), qy, hall_z + sz * (hall_d * 0.5 + 0.02)), 0.0)

	# 3) 전면 4기둥 고전 석조 현관(포르티코) + 진입 대계단 + 삼각 페디먼트
	var port_z: float = -4.55
	var port_h: float = f_h * 2.0 + 0.35
	k.paint(B.GRANITE, 0.76, 0.0, 0.32)
	k.box(Vector3(6.4, pod_y - base_y, 2.2), Vector3(0.0, base_y + (pod_y - base_y) * 0.5, port_z), 0.0)
	# 계단 5단 (z: -6.95 .. -5.65)
	var sn: int = 5 if lod == 0 else 3
	for i: int in range(sn):
		var sh: float = (float(i) + 1.0) * ((pod_y - base_y) / float(sn))
		var sd: float = 1.35 / float(sn)
		k.paint(B.GRANITE.lightened(0.08), 0.76, 0.0, 0.28)
		k.box(Vector3(5.6, sh, sd + 0.04), Vector3(0.0, base_y + sh * 0.5, -5.65 - 1.35 + (float(i) + 0.5) * sd), 0.0)
	# 4개 석조 기둥 + 엔타블러처 + 페디먼트 + 아치형 대학 정문
	for cx: float in [-2.55, -0.88, 0.88, 2.55]:
		_classic_column(k, Vector3(cx, pod_y, -5.32), 0.26, port_h - 0.65, CREAM_STONE, 10)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(6.4, 0.72, 2.25), Vector3(0.0, pod_y + port_h - 0.30, port_z - 0.15), 0.0)
	_pediment(k, Vector3(0.0, pod_y + port_h + 0.06, port_z - 0.05), 0.0, 6.65, 1.80, 2.45, CREAM_STONE, DEEP_STONE, B.ROOF_SLATE)
	_arch_bay(k, Vector3(0.0, pod_y, hall_z - hall_d * 0.5), 0.0, 2.25, 3.65, CREAM_STONE, true, true, 0)
	# 포르티코 좌우 청동 촛대등
	for sx: float in [-3.05, 3.05]:
		_pedestal_lamp(k, Vector3(sx, pod_y, -5.45), 1.65)

	# 4) 상부 처마 + 가파른 슬레이트 모임지붕 + 지붕창(도머) 4개 (경사면에 빈틈 없이 안착)
	B.cornice(k, 0.0, hall_z, hall_w, hall_d, roof_y, 0.52, CREAM_STONE, 0.38, true)
	B.hip_roof(k, 0.0, hall_z, hall_w, hall_d, roof_y + 0.52, 3.25, B.ROOF_SLATE, CREAM_STONE, 0.40)
	if lod == 0:
		for dx: float in [-4.0, 4.0]:
			B.dormer(k, Vector3(dx, roof_y + 1.60, -1.65), 0.0, 1.12, 1.25, 1.55, CREAM_STONE, B.ROOF_SLATE, dx < 0.0)
			B.dormer(k, Vector3(dx, roof_y + 1.60, 3.95), PI, 1.12, 1.25, 1.55, CREAM_STONE, B.ROOF_SLATE, dx > 0.0)

	# 5) 대학 본관의 상징: 높은 중앙 벽돌·석회암 시계탑 + 4면 시계 + 8각 종탑 랜턴 + 구리 첨탑 (최고 ~28.5m)
	var tw_z: float = -0.35
	var tw_base: float = roof_y + 0.40
	var tw_w: float = 4.25
	# 하부 벽돌 탑신 (y: 11.2 .. 17.8)
	k.paint(B.BRICK_RED, 0.82, 0.0, 0.34)
	k.box(Vector3(tw_w, 6.8, tw_w), Vector3(0.0, tw_base + 3.4, tw_z), 0.0)
	# 네 모서리 석회암 세로 벽기둥 + 중간 석재 돌림띠
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.56, 10.6, 0.56), Vector3(sx * (tw_w * 0.5 - 0.14), tw_base + 5.3, tw_z + sz * (tw_w * 0.5 - 0.14)), 0.0)
	B.cornice(k, 0.0, tw_z, tw_w, tw_w, tw_base + 6.5, 0.38, CREAM_STONE, 0.28, false)
	# 탑신 중간 아치형 세로 창(4면)
	if lod == 0:
		_arch_bay(k, Vector3(0.0, tw_base + 3.1, tw_z - tw_w * 0.5), 0.0, 1.05, 2.35, CREAM_STONE, false, true, 0)
		_arch_bay(k, Vector3(0.0, tw_base + 3.1, tw_z + tw_w * 0.5), PI, 1.05, 2.35, CREAM_STONE, false, false, 0)
		_arch_bay(k, Vector3(-tw_w * 0.5, tw_base + 3.1, tw_z), PI * 0.5, 1.05, 2.35, CREAM_STONE, false, true, 0)
		_arch_bay(k, Vector3(tw_w * 0.5, tw_base + 3.1, tw_z), -PI * 0.5, 1.05, 2.35, CREAM_STONE, false, false, 0)

	# 시계실 (Clock Stage, y: 18.0 .. 21.8) + 4면 원형 발광 시계
	var clk_y: float = tw_base + 8.65  # 19.85m
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(tw_w - 0.12, 3.6, tw_w - 0.12), Vector3(0.0, clk_y, tw_z), 0.0)
	_clock_face(k, Vector3(0.0, clk_y, tw_z - (tw_w * 0.5 - 0.06)), 1.08, "z", -1.0, GOLD_TRIM)
	_clock_face(k, Vector3(0.0, clk_y, tw_z + (tw_w * 0.5 - 0.06)), 1.08, "z", 1.0, GOLD_TRIM)
	_clock_face(k, Vector3(-(tw_w * 0.5 - 0.06), clk_y, tw_z), 1.08, "x", -1.0, GOLD_TRIM)
	_clock_face(k, Vector3(tw_w * 0.5 - 0.06, clk_y, tw_z), 1.08, "x", 1.0, GOLD_TRIM)
	# 시계실 상부 코니스 + 코너 작은 피너클 4개
	var bel_base: float = clk_y + 1.80
	B.cornice(k, 0.0, tw_z, tw_w, tw_w, bel_base, 0.44, CREAM_STONE, 0.34, true)
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
				k.box(Vector3(0.46, 0.85, 0.46), Vector3(sx * 1.95, bel_base + 0.86, tw_z + sz * 1.95), 0.0)
				k.cone(0.30, 0.04, 0.85, Vector3(sx * 1.95, bel_base + 1.70, tw_z + sz * 1.95), "y", 4)

	# 8각 개방 종탑(Belfry Lantern, y: 22.1 .. 24.4) + 날렵한 청록 구리 첨탑 (최고 ~28.5m)
	var lan_y: float = bel_base + 0.44
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.cyl(1.62, 0.30, Vector3(0.0, lan_y + 0.15, tw_z), "y", 8)
	k.glow(Color("#ffe2a0"), 0.68, true)
	k.cyl(0.92, 1.75, Vector3(0.0, lan_y + 1.15, tw_z), "y", 8)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	var n_bcol: int = 8 if lod == 0 else 4
	for i: int in range(n_bcol):
		var a: float = TAU * float(i) / float(n_bcol) + PI * 0.125
		k.cyl(0.14, 1.95, Vector3(cos(a) * 1.38, lan_y + 1.25, tw_z + sin(a) * 1.38), "y", 6)
	k.cyl(1.70, 0.28, Vector3(0.0, lan_y + 2.34, tw_z), "y", 8)
	# 구리 8각 첨탑 + 황동 십자/풍향 피니얼
	var sp_y: float = lan_y + 2.48
	k.paint(COPPER_RICH, 0.44, 0.34, 0.22)
	k.lathe([[0.0, 1.62], [0.8, 1.30], [2.4, 0.62], [4.1, 0.07]], Vector3(0.0, sp_y, tw_z), "y", 8, 0.4)
	k.brass()
	k.ball(0.18, Vector3(0.0, sp_y + 4.22, tw_z), 7)
	k.cyl(0.045, 1.15, Vector3(0.0, sp_y + 4.82, tw_z), "y", 6)

	# 6) 앞마당 캠퍼스 교정 나무 2그루
	B.tree_organic(k, Vector3(-5.6, base_y, -5.6), 5.2, 1.55, 7351, B.FOLIAGE_A, B.FOLIAGE_B)
	B.tree_organic(k, Vector3(5.6, base_y, -5.6), 5.0, 1.50, 7352, B.FOLIAGE_B, B.FOLIAGE_A)
	return k


# ==============================================================================
# 3. library_a: 돔과 계단 — 보자르 양식 중앙 공공 도서관
#    터: 16x16m 안 (기단 15.2x15.2m), 앞 -Z, 높이 ~22.6m
# ==============================================================================
static func _library_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var pod_y: float = 1.68
	var hall_z: float = 1.25
	var hall_w: float = 14.0
	var hall_d: float = 9.8
	var hall_h: float = 8.40
	var roof_y: float = pod_y + hall_h  # 10.08m

	# 1) 화강암 광장 포장 (15.2m x 15.2m, 16x16 터 안)
	k.paint(B.GRANITE, 0.82, 0.0, 0.30)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 건물 본체 화강암 기단 (z: -4.05 .. +6.55)
	k.paint(B.GRANITE.lightened(0.05), 0.76, 0.0, 0.34)
	k.box(Vector3(hall_w + 0.6, pod_y - base_y, hall_d + 0.8), Vector3(0.0, base_y + (pod_y - base_y) * 0.5, hall_z), 0.02 if lod == 0 else 0.0)
	# 포르티코 기단 돌출 (z: -5.55 .. -3.65)
	k.box(Vector3(8.6, pod_y - base_y, 2.0), Vector3(0.0, base_y + (pod_y - base_y) * 0.5, -4.55), 0.02 if lod == 0 else 0.0)
	# 기단 상부 석회암 테두리 몰딩
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(hall_w + 0.82, 0.18, hall_d + 1.02), Vector3(0.0, pod_y - 0.04, hall_z), 0.02 if lod == 0 else 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 본체 + 계단 + 4기둥 포르티코 + 페디먼트 + 드럼 + 구리 돔 + 랜턴
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(hall_w, hall_h, hall_d), Vector3(0.0, pod_y + hall_h * 0.5, hall_z), 0.0)
		k.box(Vector3(hall_w + 0.6, 0.65, hall_d + 0.6), Vector3(0.0, roof_y + 0.32, hall_z), 0.0)
		# 계단 덩어리
		k.paint(B.GRANITE, 0.78, 0.0, 0.30)
		k.box(Vector3(8.2, 1.35, 1.3), Vector3(0.0, 0.68, -6.1), 0.0)
		k.box(Vector3(8.2, 0.72, 1.2), Vector3(0.0, 0.36, -6.9), 0.0)
		# 포르티코 기둥 4개 + 페디먼트
		k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
		for cx: float in [-3.4, -1.15, 1.15, 3.4]:
			k.cyl(0.30, 7.6, Vector3(cx, pod_y + 3.8, -5.25), "y", 6)
		k.box(Vector3(8.4, 0.75, 2.2), Vector3(0.0, roof_y - 0.35, -4.45), 0.0)
		_pediment(k, Vector3(0.0, roof_y + 0.02, -4.45), 0.0, 8.6, 2.2, 2.3, CREAM_STONE, WARM_STONE)
		# 야간 점등 창 띠
		B.set_glass(k, true, 0, 0.30)
		k.box(Vector3(hall_w + 0.08, 3.8, hall_d * 0.74), Vector3(0.0, pod_y + 4.3, hall_z), 0.0)
		k.box(Vector3(hall_w * 0.80, 3.8, hall_d + 0.08), Vector3(0.0, pod_y + 4.3, hall_z), 0.0)
		# 돔 기단 + 드럼 + 반구 돔 + 랜턴
		k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
		k.box(Vector3(7.4, 1.6, 7.4), Vector3(0.0, roof_y + 1.1, hall_z), 0.0)
		k.cyl(3.45, 3.1, Vector3(0.0, roof_y + 3.4, hall_z), "y", 10)
		k.glow(Color("#ffe2a0"), 0.55, true)
		k.cyl(3.50, 1.1, Vector3(0.0, roof_y + 3.4, hall_z), "y", 10)
		k.paint(COPPER_RICH, 0.45, 0.32, 0.24)
		k.lathe([[0.0, 3.60], [1.2, 3.25], [2.4, 2.35], [3.4, 1.05], [3.85, 0.14]], Vector3(0.0, roof_y + 4.9, hall_z), "y", 10, 0.8)
		k.paint(CREAM_STONE, 0.60, 0.0, 0.20)
		k.cyl(0.75, 1.6, Vector3(0.0, roof_y + 9.4, hall_z), "y", 8)
		k.glow(Color("#ffe6a8"), 0.75, true)
		k.cyl(0.62, 0.9, Vector3(0.0, roof_y + 9.4, hall_z), "y", 8)
		k.brass()
		k.cone(0.82, 0.06, 1.8, Vector3(0.0, roof_y + 11.1, hall_z), "y", 8)
		return k

	# 2) 전면 대계단 (8단, z: -7.45 .. -5.45, 폭 7.8m) + 양옆 측벽·청동 촛대등
	var stair_n: int = 8 if lod == 0 else 4
	var stair_d: float = 1.95
	var step_h: float = (pod_y - base_y) / float(stair_n)
	var step_d: float = stair_d / float(stair_n)
	k.paint(B.GRANITE.lightened(0.06), 0.76, 0.0, 0.28)
	for i: int in range(stair_n):
		var cur_h: float = (float(i) + 1.0) * step_h
		var sz_pos: float = -5.45 - stair_d + (float(i) + 0.5) * step_d
		k.box(Vector3(7.6, cur_h, step_d + 0.04), Vector3(0.0, base_y + cur_h * 0.5, sz_pos), 0.0)
	# 계단 양옆 석조 측벽(cheek walls) + 하부 사각 좌대 + 청동 가로등 2개
	for sx: float in [-1.0, 1.0]:
		var cx: float = sx * 4.18
		k.paint(CREAM_STONE, 0.68, 0.0, 0.26)
		k.box(Vector3(0.76, pod_y - base_y + 0.34, stair_d + 0.35), Vector3(cx, base_y + (pod_y - base_y + 0.34) * 0.5, -5.45 - stair_d * 0.5), 0.0)
		k.box(Vector3(0.96, pod_y - base_y + 0.52, 0.96), Vector3(cx, base_y + (pod_y - base_y + 0.52) * 0.5, -7.08), 0.0)
		_pedestal_lamp(k, Vector3(cx, base_y + pod_y - base_y + 0.52, -7.08), 1.85)
		# 계단 양옆 낮은 석조 화단 + 다듬은 관목
		k.paint(WARM_STONE, 0.70, 0.0, 0.28)
		k.box(Vector3(2.45, 0.56, 2.30), Vector3(sx * 6.05, base_y + 0.28, -5.75), 0.0)
		k.paint(Color("#3a2c20"), 0.92, 0.0, 0.30)
		k.box(Vector3(2.15, 0.08, 2.00), Vector3(sx * 6.05, base_y + 0.55, -5.75), 0.0)
		if lod == 0:
			B.bush(k, Vector3(sx * 6.05, base_y + 0.58, -5.75), 0.78, 701 if sx < 0.0 else 702, B.FOLIAGE_A)
		else:
			k.paint(B.FOLIAGE_A, 0.90, 0.0, 0.16)
			k.ball(0.75, Vector3(sx * 6.05, base_y + 1.05, -5.75), 6, Vector3(1.1, 0.75, 1.1))
	# 계단 중앙 청동 난간 2줄 (LOD 0)
	if lod == 0:
		k.paint(B.TRIM_BRONZE, 0.36, 0.72, 0.18)
		for rx: float in [-1.85, 1.85]:
			k.tube([Vector3(rx, base_y + 0.92, -7.36), Vector3(rx, pod_y + 0.92, -5.42)], 0.035, 5)
			k.cyl(0.032, 0.92, Vector3(rx, base_y + 0.46, -7.36), "y", 5)
			k.cyl(0.032, 0.92, Vector3(rx, pod_y + 0.46, -5.42), "y", 5)

	# 3) 본관 석회암 2층통 열람실 본체 (y: pod_y .. roof_y)
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	k.box(Vector3(hall_w, hall_h, hall_d), Vector3(0.0, pod_y + hall_h * 0.5, hall_z), 0.0)
	# 좌우 돌출 리잘리트(코너 파빌리온) — 정면(-Z)에 깊은 입체감
	for sx: float in [-1.0, 1.0]:
		k.paint(WARM_STONE, 0.68, 0.0, 0.26)
		k.box(Vector3(2.85, hall_h, hall_d + 0.38), Vector3(sx * (hall_w * 0.5 - 1.38), pod_y + hall_h * 0.5, hall_z), 0.0)
		# 모서리 석재 꿴돌(quoins, LOD 0, bevel 0으로 깔끔·경량)
		if lod == 0:
			k.paint(CREAM_STONE.lightened(0.04), 0.64, 0.0, 0.22)
			for q: int in range(9):
				var qy: float = pod_y + 0.52 + float(q) * 0.85
				var qlen: float = 0.72 if q % 2 == 0 else 0.48
				for sz: float in [-1.0, 1.0]:
					k.box(Vector3(qlen, 0.50, 0.42), Vector3(sx * (hall_w * 0.5 + 0.06 - qlen * 0.42), qy, hall_z + sz * (hall_d * 0.5 + 0.14)), 0.0)

	# 중층 석재 띠(belt course) + 상부 프리즈 띠
	k.paint(WARM_STONE, 0.66, 0.0, 0.26)
	k.box(Vector3(hall_w + 0.30, 0.28, hall_d + 0.52), Vector3(0.0, pod_y + 2.15, hall_z), 0.0)
	k.paint(DEEP_STONE, 0.68, 0.0, 0.28)
	k.box(Vector3(hall_w + 0.24, 0.68, hall_d + 0.46), Vector3(0.0, roof_y - 0.38, hall_z), 0.0)

	# 4) 사방 대형 아치 열람실 창문 + 벽기둥(pilasters)
	var front_z: float = hall_z - hall_d * 0.5  # -3.65
	_arch_bay(k, Vector3(0.0, pod_y, front_z), 0.0, 2.35, 4.35, CREAM_STONE, true, true, 0)
	for sx: float in [-2.35, 2.35]:
		_arch_bay(k, Vector3(sx, pod_y + 1.05, front_z), 0.0, 1.55, 5.15, CREAM_STONE, false, true, 0)
	for sx: float in [-5.62, 5.62]:
		_arch_bay(k, Vector3(sx, pod_y + 1.35, front_z - 0.19), 0.0, 1.65, 5.05, CREAM_STONE, false, true, 0)
	for sx: float in [-1.0, 1.0]:
		var fx: float = sx * (hall_w * 0.5)
		var ry: float = PI * 0.5 if sx < 0.0 else -PI * 0.5
		for wz: float in [-1.75, 1.25, 4.25]:
			_arch_bay(k, Vector3(fx, pod_y + 1.35, wz), ry, 1.85, 5.15, CREAM_STONE, false, true, 0)
		for pz: float in [-3.15, -0.25, 2.75, 5.65]:
			k.paint(CREAM_STONE.lightened(0.03), 0.64, 0.0, 0.22)
			k.box(Vector3(0.32, hall_h - 0.6, 0.62), Vector3(fx + sx * 0.12, pod_y + (hall_h - 0.6) * 0.5, pz), 0.0)
	var back_z: float = hall_z + hall_d * 0.5  # +6.15
	for bx: float in [-5.62, -2.8, 0.0, 2.8, 5.62]:
		var off_z: float = 0.19 if absf(bx) > 4.5 else 0.0
		_arch_bay(k, Vector3(bx, pod_y + 1.35, back_z + off_z), PI, 1.68, 5.05, CREAM_STONE, false, true, 0)
	for px: float in [-4.2, -1.4, 1.4, 4.2]:
		k.paint(CREAM_STONE.lightened(0.03), 0.64, 0.0, 0.22)
		k.box(Vector3(0.62, hall_h - 0.6, 0.32), Vector3(px, pod_y + (hall_h - 0.6) * 0.5, back_z + 0.12), 0.0)

	# 5) 웅장한 전면 6기둥 포르티코 + 엔타블러처(각인 띠) + 삼각 페디먼트
	var col_h: float = hall_h - 0.85
	var col_xs: Array = [-3.65, -2.19, -0.73, 0.73, 2.19, 3.65] if lod == 0 else [-3.65, -1.22, 1.22, 3.65]
	for cx: float in col_xs:
		_classic_column(k, Vector3(cx, pod_y, -5.22), 0.30, col_h, CREAM_STONE, 12)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(8.5, 0.88, 2.35), Vector3(0.0, roof_y - 0.44, -4.55), 0.0)
	# 프리즈 각인 장식대 (도형으로 표현한 고전 명판 띠)
	k.paint(DEEP_STONE, 0.68, 0.0, 0.26)
	k.box(Vector3(7.4, 0.36, 0.08), Vector3(0.0, roof_y - 0.44, -5.73), 0.0)
	if lod == 0:
		k.paint(GOLD_TRIM, 0.35, 0.70, 0.14)
		for gi: int in range(-4, 5):
			k.box(Vector3(0.42, 0.12, 0.06), Vector3(float(gi) * 0.68, roof_y - 0.44, -5.77), 0.0)
		k.glow(Color("#ffe4a8"), 0.46, true)
		for lx: float in [-2.4, 0.0, 2.4]:
			k.box(Vector3(1.1, 0.06, 0.85), Vector3(lx, roof_y - 0.90, -4.52), 0.0)
	_pediment(k, Vector3(0.0, roof_y + 0.02, -4.40), 0.0, 8.75, 2.25, 2.65, CREAM_STONE, DEEP_STONE, B.ROOF_SLATE)

	# 6) 본관 처마 돌림띠 + 옥상 석조 난간대(발루스트레이드) + 코너 장식 기둥
	B.cornice(k, 0.0, hall_z, hall_w + 0.16, hall_d + 0.36, roof_y, 0.62, CREAM_STONE, 0.44, true)
	var deck_y: float = roof_y + 0.62
	k.paint(B.ROOF_SLATE.lightened(0.06), 0.82, 0.05, 0.36)
	k.box(Vector3(hall_w - 0.2, 0.14, hall_d - 0.2), Vector3(0.0, deck_y + 0.07, hall_z), 0.0)
	var bx0: float = -hall_w * 0.5 + 0.25
	var bx1: float = hall_w * 0.5 - 0.25
	var bz0: float = hall_z - hall_d * 0.5 + 0.25
	var bz1: float = hall_z + hall_d * 0.5 - 0.25
	_balustrade(k, Vector3(bx0, deck_y, bz0), Vector3(-4.2, deck_y, bz0), 0.95, CREAM_STONE)
	_balustrade(k, Vector3(4.2, deck_y, bz0), Vector3(bx1, deck_y, bz0), 0.95, CREAM_STONE)
	_balustrade(k, Vector3(bx0, deck_y, bz1), Vector3(bx1, deck_y, bz1), 0.95, CREAM_STONE)
	_balustrade(k, Vector3(bx0, deck_y, bz0), Vector3(bx0, deck_y, bz1), 0.95, CREAM_STONE)
	_balustrade(k, Vector3(bx1, deck_y, bz0), Vector3(bx1, deck_y, bz1), 0.95, CREAM_STONE)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var px: float = sx * (hall_w * 0.5 - 0.22)
			var pz: float = hall_z + sz * (hall_d * 0.5 - 0.22)
			k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
			k.box(Vector3(0.58, 1.15, 0.58), Vector3(px, deck_y + 0.575, pz), 0.0)
			if lod == 0:
				k.ball(0.22, Vector3(px, deck_y + 1.32, pz), 6)

	# 7) 중앙 원형 열주 드럼 + 리브 구리 돔 + 랜턴 큐폴라 (높이 ~22.6m)
	var drum_base_y: float = deck_y
	k.paint(WARM_STONE, 0.68, 0.0, 0.26)
	k.box(Vector3(7.6, 1.45, 7.6), Vector3(0.0, drum_base_y + 0.725, hall_z), 0.0)
	B.cornice(k, 0.0, hall_z, 7.6, 7.6, drum_base_y + 1.45, 0.34, CREAM_STONE, 0.26, false)
	var dr_y: float = drum_base_y + 1.78
	var dr_h: float = 3.35
	var seg_d: int = 20 if lod == 0 else 10
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	k.cyl(3.38, dr_h, Vector3(0.0, dr_y + dr_h * 0.5, hall_z), "y", seg_d)
	var n_drum: int = 12 if lod == 0 else 6
	for i: int in range(n_drum):
		var a: float = TAU * float(i) / float(n_drum)
		_classic_column(k, Vector3(cos(a) * 3.55, dr_y + 0.12, hall_z + sin(a) * 3.55), 0.18, dr_h - 0.24, CREAM_STONE, 8)
		var wa: float = a + PI / float(n_drum)
		var wx: float = cos(wa) * 3.34
		var wz: float = hall_z + sin(wa) * 3.34
		var wkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -wa + PI * 0.5), Vector3(wx, dr_y + dr_h * 0.52, wz))
		k.paint(DEEP_STONE, 0.68, 0.0, 0.26)
		k.box(Vector3(1.02, 2.20, 0.20), Vector3.ZERO, 0.0)
		B.set_glass(k, true, 0, 0.28)
		k.box(Vector3(0.80, 1.92, 0.24), Vector3.ZERO, 0.0)
		k.xf = wkeep
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.lathe([
		[0.0, 3.68], [0.22, 3.92], [0.46, 3.96], [0.58, 3.74]
	], Vector3(0.0, dr_y + dr_h, hall_z), "y", seg_d, 0.5)

	# 웅장한 반구형 청록 구리 돔 + 12개 구리 리브
	var dome_y: float = dr_y + dr_h + 0.50
	var dome_r: float = 3.62
	var dome_h: float = 3.95
	k.paint(COPPER_RICH, 0.44, 0.34, 0.22)
	k.lathe([
		[0.00, dome_r * 1.00],
		[dome_h * 0.16, dome_r * 0.99],
		[dome_h * 0.36, dome_r * 0.91],
		[dome_h * 0.58, dome_r * 0.76],
		[dome_h * 0.78, dome_r * 0.52],
		[dome_h * 0.92, dome_r * 0.29],
		[dome_h * 1.00, dome_r * 0.21]
	], Vector3(0.0, dome_y, hall_z), "y", seg_d, 0.9)
	if lod == 0:
		k.paint(COPPER_DARK, 0.42, 0.42, 0.24)
		var rib_prof: Array = [
			[0.00, 1.015], [0.22, 0.97], [0.46, 0.85], [0.72, 0.60], [0.96, 0.25]
		]
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			var pts: Array = []
			for rp: Array in rib_prof:
				var rr: float = dome_r * float(rp[1])
				pts.append(Vector3(cos(a) * rr, dome_y + dome_h * float(rp[0]), hall_z + sin(a) * rr))
			k.tube(pts, 0.085, 4)
		k.cyl(dome_r + 0.08, 0.24, Vector3(0.0, dome_y + 0.12, hall_z), "y", seg_d)
		k.cyl(dome_r * 0.25, 0.22, Vector3(0.0, dome_y + dome_h, hall_z), "y", 14)

	# 최상부 큐폴라 랜턴 + 황동 첨탑
	var lan_y: float = dome_y + dome_h + 0.05
	k.paint(CREAM_STONE, 0.64, 0.0, 0.20)
	k.cyl(0.92, 0.24, Vector3(0.0, lan_y + 0.12, hall_z), "y", 10 if lod == 0 else 8)
	k.glow(Color("#ffe6a8"), 0.72, true)
	k.cyl(0.58, 1.25, Vector3(0.0, lan_y + 0.85, hall_z), "y", 10 if lod == 0 else 8)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.20)
	var n_lcol: int = 8 if lod == 0 else 4
	for i: int in range(n_lcol):
		var a: float = TAU * float(i) / float(n_lcol)
		k.cyl(0.08, 1.38, Vector3(cos(a) * 0.76, lan_y + 0.90, hall_z + sin(a) * 0.76), "y", 5)
	k.cyl(0.96, 0.20, Vector3(0.0, lan_y + 1.64, hall_z), "y", 10 if lod == 0 else 8)
	k.paint(COPPER_RICH, 0.44, 0.34, 0.22)
	k.lathe([[0.0, 0.86], [0.45, 0.72], [0.95, 0.36], [1.22, 0.06]], Vector3(0.0, lan_y + 1.72, hall_z), "y", 10 if lod == 0 else 8)
	k.brass()
	k.ball(0.16, Vector3(0.0, lan_y + 3.04, hall_z), 7)
	k.cyl(0.04, 0.85, Vector3(0.0, lan_y + 3.48, hall_z), "y", 5)

	return k
