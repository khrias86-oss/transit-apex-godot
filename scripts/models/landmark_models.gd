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
		"market_hall_a",
		"opera_a",
		"museum_a",
		"fire_station_a",
		"cinema_a",
		"department_a",
		"tv_tower_a",
		"ferris_a",
		"stadium_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"hospital_a": return _hospital_a(lod)
		"hospital_b": return _hospital_b(lod)
		"university_a": return _university_a(lod)
		"library_a": return _library_a(lod)
		"market_hall_a": return _market_hall_a(lod)
		"opera_a": return _opera_a(lod)
		"museum_a": return _museum_a(lod)
		"fire_station_a": return _fire_station_a(lod)
		"cinema_a": return _cinema_a(lod)
		"department_a": return _department_a(lod)
		"tv_tower_a": return _tv_tower_a(lod)
		"ferris_a": return _ferris_a(lod)
		"stadium_a": return _stadium_a(lod)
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


# ==============================================================================
# 4. market_hall_a: 철골 유리 지붕 시장 — 바실리카형 철골 아치 유리 지붕과 시장 노점
#    터: 16x16m 안 (15.2x15.2m), 앞 -Z, 높이 ~13.8m
# ==============================================================================
static func _market_hall_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var nave_w: float = 8.4
	var nave_l: float = 13.0   # z: -6.5 .. +6.5
	var aisle_w: float = 2.6
	var side_h: float = 4.65
	var vault_base: float = 5.95
	var vault_top: float = 11.15
	var iron_dark := Color("#23312e")  # 고전 빅토리아 짙은 청록 주철색

	# 1) 석재 시장 광장 포장
	k.paint(B.GRANITE, 0.84, 0.0, 0.34)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 중앙 시장 바닥 슬래브
	k.paint(WARM_STONE, 0.80, 0.0, 0.30)
	k.box(Vector3(14.0, 0.16, 13.4), Vector3(0.0, base_y + 0.08, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 좌우 측랑 벽돌 + 중앙 아치 유리 지붕 + 상부 채광 모니터 + 코너 4탑
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(13.6, side_h, nave_l), Vector3(0.0, base_y + side_h * 0.5, 0.0), 0.0)
		B.set_glass(k, true, 0, 0.24)
		var vp2: Array = MeshKit.arch_profile(nave_w, vault_base - 1.2, vault_base, vault_top, 7)
		k.extrude(vp2, -nave_l * 0.5, nave_l * 0.5, 0.5)
		k.paint(iron_dark, 0.45, 0.65, 0.25)
		k.box(Vector3(2.4, 1.45, nave_l - 0.8), Vector3(0.0, vault_top + 0.72, 0.0), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
				k.box(Vector3(1.85, 8.6, 1.85), Vector3(sx * 4.95, base_y + 4.3, sz * 6.0), 0.0)
				k.paint(COPPER_RICH, 0.46, 0.32, 0.24)
				k.cone(1.35, 0.08, 1.8, Vector3(sx * 4.95, base_y + 9.5, sz * 6.0), "y", 4)
		return k

	# 2) 좌우 측랑 (벽돌 아케이드 + 경사 슬레이트 지붕 + 알록달록 시장 천막 차양)
	for sx: float in [-1.0, 1.0]:
		var ax: float = sx * (nave_w * 0.5 + aisle_w * 0.5)  # ±5.5
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.38)
		k.box(Vector3(aisle_w, side_h, nave_l - 1.0), Vector3(ax, base_y + side_h * 0.5, 0.0), 0.0)
		# 측랑 경사 슬레이트 지붕
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * 0.30), Vector3(ax + sx * 0.15, base_y + side_h + 0.36, 0.0))
		k.paint(B.ROOF_SLATE, 0.70, 0.08, 0.32)
		k.box(Vector3(aisle_w + 0.65, 0.20, nave_l - 0.6), Vector3.ZERO, 0.0)
		k.xf = rk
		# 측랑 바깥 벽 아치 시장 출입/진열창 4칸 + 번갈아 칠한 시장 천막 차양 + 과일/채소 나무 상자
		var out_x: float = sx * (nave_w * 0.5 + aisle_w)  # ±6.8
		var ry: float = PI * 0.5 if sx < 0.0 else -PI * 0.5
		for bi: int in range(4):
			var bz: float = -4.2 + float(bi) * 2.8
			_arch_bay(k, Vector3(out_x, base_y + 0.12, bz), ry, 1.75, 3.35, CREAM_STONE, bi == 1 or bi == 2, true, 0)
			# 시장 천막 차양 (붉은색 / 초록색 교차 — 아치 문선 아래 깔끔하게 밀착)
			var aw_col: Color = RED_FIRE if bi % 2 == 0 else Color("#28593c")
			var ak: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, ry), Vector3(out_x + sx * 0.22, base_y + 2.72, bz))
			if lod == 0:
				for st: int in range(4):
					var tx: float = -0.84 + (float(st) + 0.5) * 0.56
					k.paint(aw_col if st % 2 == 0 else CREAM_STONE, 0.78, 0.0, 0.16)
					var sk2: Transform3D = k.xf
					k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(tx, -0.20, -0.45))
					k.box(Vector3(0.55, 0.07, 1.00), Vector3.ZERO, 0.0)
					k.xf = sk2
					k.box(Vector3(0.55, 0.18, 0.05), Vector3(tx, -0.47, -0.90), 0.0)
				# 시장 앞 나무 진열 상자(노점 분위기)
				k.wood(B.TIMBER_WARM)
				k.box(Vector3(0.75, 0.48, 0.55), Vector3(-0.42, -2.42, -0.40), 0.0)
				k.paint(Color("#c95a2b") if bi % 2 == 0 else Color("#4c8a35"), 0.84, 0.0, 0.12)
				k.box(Vector3(0.65, 0.16, 0.45), Vector3(-0.42, -2.11, -0.40), 0.0)
			else:
				k.paint(aw_col, 0.78, 0.0, 0.18)
				k.box(Vector3(2.2, 0.28, 0.90), Vector3(0.0, -0.22, -0.45), 0.0)
			k.xf = ak

	# 3) 중앙 바실리카형 고창(Clerestory) + 아치 유리 지붕 본체 (철골 리브가 감싸는 핵심 실루엣!)
	var v_seg: int = 16 if lod == 0 else 8
	# 내부 따뜻한 야간 시장 빛이 은은히 비치는 반원 아치 유리 본체
	B.set_glass(k, true, 0, 0.22)
	var vault_p: Array = MeshKit.arch_profile(nave_w - 0.16, side_h - 0.2, vault_base, vault_top - 0.12, v_seg)
	k.extrude(vault_p, -nave_l * 0.5 + 0.18, nave_l * 0.5 - 0.18, 0.5)
	# 고창 측벽 수평 철골 거더 + 세로 창살
	k.paint(iron_dark, 0.42, 0.68, 0.24)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.28, 0.34, nave_l + 0.12), Vector3(sx * (nave_w * 0.5), vault_base, 0.0), 0.0)
		k.box(Vector3(0.26, 0.28, nave_l + 0.12), Vector3(sx * (nave_w * 0.5), side_h + 0.45, 0.0), 0.0)
	# 외부 노출 주철 아치 트러스 리브 7쌍 (tube로 아치 곡선 따라 정밀 시공!)
	var n_ribs: int = 7 if lod == 0 else 4
	var rib_steps: int = 14 if lod == 0 else 7
	var arch_r: float = nave_w * 0.5 + 0.06
	var arch_ry: float = vault_top - vault_base
	k.paint(iron_dark, 0.40, 0.72, 0.24)
	for ri: int in range(n_ribs):
		var rz: float = -nave_l * 0.5 + 0.25 + float(ri) * ((nave_l - 0.5) / float(n_ribs - 1))
		var pts: Array = []
		pts.append(Vector3(-arch_r, side_h + 0.2, rz))
		for s: int in range(rib_steps + 1):
			var a: float = PI - PI * float(s) / float(rib_steps)
			pts.append(Vector3(cos(a) * arch_r, vault_base + sin(a) * arch_ry, rz))
		pts.append(Vector3(arch_r, side_h + 0.2, rz))
		k.tube(pts, 0.16 if (ri == 0 or ri == n_ribs - 1) else 0.12, 6 if lod == 0 else 4)
	# 아치 지붕을 가로지르는 길이방향 철골 도리(purlins, LOD 0)
	if lod == 0:
		for pi: int in range(1, 7):
			var a: float = PI * float(pi) / 7.0
			var px: float = cos(a) * (arch_r - 0.02)
			var py: float = vault_base + sin(a) * (arch_ry - 0.02)
			k.box(Vector3(0.10, 0.12, nave_l), Vector3(px, py, 0.0), 0.0)

	# 4) 지붕 마루 환기 채광 모니터(Ridge Lantern Monitor, y: 10.9 .. 13.4m)
	var mon_w: float = 2.35
	var mon_l: float = nave_l - 1.2
	k.paint(iron_dark, 0.42, 0.68, 0.24)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, 1.25, mon_l), Vector3(sx * (mon_w * 0.5), vault_top + 0.45, 0.0), 0.0)
	B.set_glass(k, true, 0, 0.26)
	k.box(Vector3(mon_w - 0.16, 1.05, mon_l - 0.16), Vector3(0.0, vault_top + 0.52, 0.0), 0.0)
	# 모니터 박공 유리·철골 지붕 + 꼭대기 주철 마루 장식
	B.gable_roof(k, 0.0, 0.0, mon_w + 0.2, mon_l, vault_top + 1.06, 0.88, iron_dark, iron_dark, COPPER_RICH, "z", 0.24)
	if lod == 0:
		k.paint(COPPER_RICH, 0.46, 0.36, 0.22)
		for fi: int in range(5):
			var fz: float = -4.8 + float(fi) * 2.4
			k.cyl(0.05, 0.72, Vector3(0.0, vault_top + 2.35, fz), "y", 5)

	# 5) 전면(-Z) & 후면(+Z) 기념비적 시장 파사드: 코너 4개 벽돌·석재 포탑 + 거대 반원 유리 아치 + 시계 + 진입 차양
	for sz: float in [-1.0, 1.0]:
		var ez: float = sz * (nave_l * 0.5)
		var ry: float = 0.0 if sz < 0.0 else PI
		# 하부 석재·벽돌 3연 아치 출입구 벽
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(nave_w, vault_base - base_y, 0.55), Vector3(0.0, base_y + (vault_base - base_y) * 0.5, ez), 0.0)
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(nave_w + 0.35, 0.38, 0.72), Vector3(0.0, vault_base, ez), 0.0)
		# 중앙 대형 아치 출입구 + 좌우 보조 아치문
		_arch_bay(k, Vector3(0.0, base_y, ez + sz * 0.26), ry, 2.55, 4.35, CREAM_STONE, true, true, 0)
		for sx: float in [-2.75, 2.75]:
			_arch_bay(k, Vector3(sx, base_y, ez + sz * 0.26), ry, 1.55, 3.65, CREAM_STONE, true, true, 0)
		# 상부 거대 반원 유리창 위 주철 방사형 창살(tracery) + 중앙 시장 시계
		if lod == 0:
			k.paint(iron_dark, 0.42, 0.68, 0.24)
			var r_in: float = nave_w * 0.47
			for ti: int in range(1, 8):
				var a: float = PI * float(ti) / 8.0
				k.tube([
					Vector3(0.0, vault_base + 0.2, ez + sz * 0.06),
					Vector3(cos(a) * r_in, vault_base + sin(a) * (arch_ry - 0.2), ez + sz * 0.06)
				], 0.06, 4)
			# 반원 창 중앙 동심원 철골 링
			var ring_pts: Array = []
			for s: int in range(11):
				var a: float = PI * float(s) / 10.0
				ring_pts.append(Vector3(cos(a) * r_in * 0.55, vault_base + sin(a) * (arch_ry * 0.55), ez + sz * 0.08))
			k.tube(ring_pts, 0.065, 4)
		# 시장 아치 정면 중앙 시계
		_clock_face(k, Vector3(0.0, vault_base + 1.45, ez + sz * 0.14), 0.78, "z", sz, GOLD_TRIM)
		# 코너 4개 벽돌·석회암 포탑 (구리 피라미드 지붕)
		for sx: float in [-1.0, 1.0]:
			var tx: float = sx * (nave_w * 0.5 + 0.75)
			k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
			k.box(Vector3(1.85, 8.2, 1.85), Vector3(tx, base_y + 4.1, ez), 0.0)
			k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
			k.box(Vector3(2.05, 0.32, 2.05), Vector3(tx, base_y + 4.6, ez), 0.0)
			B.cornice(k, tx, ez, 1.85, 1.85, base_y + 8.2, 0.36, CREAM_STONE, 0.22, false)
			k.paint(COPPER_RICH, 0.46, 0.32, 0.24)
			k.cone(1.38, 0.07, 2.15, Vector3(tx, base_y + 8.56 + 1.075, ez), "y", 4)
			k.brass()
			k.ball(0.14, Vector3(tx, base_y + 10.78, ez), 6)

	# 전면(-Z) 입구 주철·유리 돌출 캐노피 (아치 키스톤 위 5.25m에 깔끔하게 배치 + 인장봉)
	k.paint(iron_dark, 0.42, 0.70, 0.22)
	k.box(Vector3(7.6, 0.22, 1.15), Vector3(0.0, base_y + 5.25, -7.08), 0.0)
	if lod == 0:
		for sx: float in [-3.2, -1.1, 1.1, 3.2]:
			k.tube([Vector3(sx, base_y + 5.95, -6.55), Vector3(sx, base_y + 5.32, -7.52)], 0.032, 4)
		k.glow(Color("#ffe4a0"), 0.74, true)
		for lx: float in [-2.6, 0.0, 2.6]:
			k.ball(0.14, Vector3(lx, base_y + 4.98, -7.14), 6)
	return k


# ==============================================================================
# 5. opera_a: 둥근 지붕 극장 — 겹겹이 흐르는 곡면 쉘 지붕과 원형 유리 로비 오페라 하우스
#    터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~19.4m (실물 복사 없는 독창적 곡면 설계)
# ==============================================================================
static func _curved_shell(
	k: MeshKit,
	center: Vector3,
	width_x: float,
	len_z: float,
	h_front: float,
	h_mid: float,
	h_back: float,
	arch_rise: float,
	thick: float,
	col: Color,
	rib_col: Color,
	u_segs: int,
	v_segs: int
) -> void:
	# 두꺼운 곡면 쉘을 볼록 단면 스트립들로 분할해 loft -> 뒤집힌 면 0 보장!
	var us: int = maxi(4, u_segs)
	var vs: int = maxi(3, v_segs)
	k.paint(col, 0.34, 0.38, 0.12)
	for iu: int in range(us):
		var u0: float = -1.0 + 2.0 * float(iu) / float(us)
		var u1: float = -1.0 + 2.0 * float(iu + 1) / float(us)
		var rings: Array = []
		for iv: int in range(vs + 1):
			var t: float = float(iv) / float(vs)
			var z: float = center.z + lerpf(-len_z * 0.5, len_z * 0.5, t)
			# 앞(-Z)에서 중앙, 뒤(+Z)로 흐르는 우아한 2차 베지에 높이 곡선
			var it: float = 1.0 - t
			var base_h: float = it * it * h_front + 2.0 * it * t * h_mid + t * t * h_back
			var taper: float = 0.78 + 0.26 * sin(t * PI)
			var hw: float = width_x * 0.5 * taper
			var x0: float = center.x + u0 * hw
			var x1: float = center.x + u1 * hw
			var y0: float = center.y + base_h + cos(u0 * PI * 0.5) * arch_rise * taper
			var y1: float = center.y + base_h + cos(u1 * PI * 0.5) * arch_rise * taper
			rings.append([
				Vector3(x0, y0, z),
				Vector3(x1, y1, z),
				Vector3(x1, y1 - thick, z),
				Vector3(x0, y0 - thick, z)
			])
		k.loft(rings, true, true, true, 0.45)
	# LOD 0 전용: 곡면 위 스탠딩 심(standing-seam) 청동 리브
	if k.lod == 0:
		k.paint(rib_col, 0.34, 0.72, 0.16)
		for iu: int in range(1, us):
			var u: float = -1.0 + 2.0 * float(iu) / float(us)
			var pts: Array = []
			for iv: int in range(vs + 1):
				var t: float = float(iv) / float(vs)
				var z: float = center.z + lerpf(-len_z * 0.5, len_z * 0.5, t)
				var it: float = 1.0 - t
				var base_h: float = it * it * h_front + 2.0 * it * t * h_mid + t * t * h_back
				var taper: float = 0.78 + 0.26 * sin(t * PI)
				var hw: float = width_x * 0.5 * taper
				pts.append(Vector3(center.x + u * hw, center.y + base_h + cos(u * PI * 0.5) * arch_rise * taper + 0.04, z))
			k.tube(pts, 0.065, 4)


static func _opera_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var pod_y: float = 1.18
	var shell_pearl := Color("#c6bfb2")
	var shell_gold := Color("#9c7b42")

	# 1) 화강암 원형/팔각 극장 광장 + 전면 둥근 대계단
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.26)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 극장 기단(타원형 석재 단상)
	var seg: int = 24 if lod == 0 else (12 if lod == 1 else 8)
	k.paint(CREAM_STONE, 0.68, 0.0, 0.22)
	k.cyl(6.65, pod_y - base_y, Vector3(0.0, base_y + (pod_y - base_y) * 0.5, 0.55), "y", seg)
	# 전면 원호형 계단 5단 (-Z)
	var st_n: int = 5 if lod == 0 else 2
	for i: int in range(st_n):
		var sh: float = (pod_y - base_y) * (1.0 - float(i) / float(st_n))
		var sr: float = 6.75 + float(i) * 0.24
		k.paint(CREAM_STONE.lightened(0.03), 0.70, 0.0, 0.24)
		k.cyl(sr, sh, Vector3(0.0, base_y + sh * 0.5, -0.35), "y", seg)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		B.set_glass(k, true, 0, 0.28)
		k.cyl(5.6, 5.4, Vector3(0.0, pod_y + 2.7, 0.4), "y", 10)
		k.paint(CREAM_STONE, 0.64, 0.0, 0.20)
		k.cyl(5.4, 8.8, Vector3(0.0, pod_y + 4.4, 1.4), "y", 10)
		# 전면 곡면 쉘 + 주 객석 타원 돔 + 후면 무대 돔
		_curved_shell(k, Vector3(0.0, pod_y, -2.5), 11.4, 6.8, 5.8, 8.2, 6.2, 2.2, 0.55, shell_pearl, shell_gold, 4, 3)
		_curved_shell(k, Vector3(0.0, pod_y, 1.4), 12.6, 9.6, 8.8, 12.2, 9.2, 3.6, 0.65, shell_pearl, shell_gold, 5, 3)
		k.paint(shell_pearl.darkened(0.06), 0.36, 0.36, 0.14)
		k.lathe([[0.0, 4.4], [2.4, 4.0], [4.6, 2.6], [5.8, 0.4]], Vector3(0.0, pod_y + 11.5, 2.2), "y", 10, 0.8)
		return k

	# 2) 1~2층 원형 유리 포이어(Foyer) + 우아한 외곽 원형 열주(Colonnade) + 따뜻한 로비 샹들리에 빛
	var foy_h: float = 5.45
	B.set_glass(k, true, 0, 0.25)
	k.cyl(5.30, foy_h, Vector3(0.0, pod_y + foy_h * 0.5, -0.35), "y", seg)
	# 로비 중층(메자닌) 발코니 링 + 황금빛 내부 조명 띠
	k.paint(shell_gold, 0.34, 0.72, 0.14)
	k.cyl(5.38, 0.32, Vector3(0.0, pod_y + 2.95, -0.35), "y", seg)
	if lod == 0:
		k.glow(Color("#ffdf98"), 0.58, true)
		k.cyl(5.40, 0.10, Vector3(0.0, pod_y + 2.78, -0.35), "y", seg)
	# 외곽 원형 열주 기둥 — 곡면 캐노피 하단 높이에 정확히 맞춰 삐져나옴 0!
	var n_col: int = 12 if lod == 0 else 6
	for i: int in range(n_col):
		var a: float = PI + 0.18 + float(i) * ((PI - 0.36) / float(n_col - 1))  # 전면 반원(-Z 측)
		var cx: float = cos(a) * 5.95
		var cz: float = -0.35 + sin(a) * 5.95
		# 전면 곡면 캐노피 아래에 정확히 닿도록 각도에 따라 기둥 높이 보간
		var arch_k: float = clampf(-sin(a), 0.0, 1.0)
		var col_h: float = lerpf(4.85, 6.25, arch_k)
		k.paint(CREAM_STONE, 0.62, 0.0, 0.20)
		k.cyl(0.20, col_h, Vector3(cx, pod_y + col_h * 0.5, cz), "y", 8 if lod == 0 else 5)
		if lod == 0 and i % 2 == 1:
			k.glow(Color("#ffe2a0"), 0.72, true)
			k.box(Vector3(0.11, 0.62, 0.11), Vector3(cx * 0.96, pod_y + 2.85, cz * 0.96), 0.0)

	# 3) 주 객석 드럼 & 후면 타원형 무대동 (수직 음향 핀으로 고급스러운 입면)
	var aud_h: float = 9.4
	k.paint(WARM_STONE, 0.66, 0.0, 0.22)
	k.cyl(5.65, aud_h, Vector3(0.0, pod_y + aud_h * 0.5, 1.35), "y", seg)
	if lod == 0:
		for i: int in range(20):
			var a: float = TAU * float(i) / 20.0
			if sin(a) < -0.55:
				continue
			var fx: float = cos(a) * 5.76
			var fz: float = 1.35 + sin(a) * 5.76
			var fk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), Vector3(fx, pod_y + aud_h * 0.5, fz))
			k.paint(CREAM_STONE, 0.62, 0.0, 0.20)
			k.box(Vector3(0.32, aud_h - 0.6, 0.24), Vector3.ZERO, 0.0)
			k.xf = fk

	# 4) 3단 겹침 곡면 쉘 지붕(Layered Sweeping Acoustic Roofs) — 오페라 하우스의 시그니처 실루엣!
	var us0: int = 12 if lod == 0 else 6
	var vs0: int = 8 if lod == 0 else 4
	# 1단: 전면 포이어 위로 우아하게 치켜올라간 곡면 캐노피 쉘
	_curved_shell(k, Vector3(0.0, pod_y, -3.15), 11.8, 6.4, 5.2, 8.0, 6.4, 2.35, 0.50, shell_pearl, shell_gold, us0, vs0)
	# 2단: 주 객석을 덮는 거대하고 유려한 아치형 쉘 돔 (y ~ 15.6m)
	_curved_shell(k, Vector3(0.0, pod_y, 1.05), 13.6, 10.6, 8.2, 12.2, 9.2, 3.65, 0.62, shell_pearl, shell_gold, us0 + 2, vs0 + 1)
	# 2단 쉘 앞쪽 유리 반달 채광창(클리어스토리, 밤에 극장 돔 아래가 황금빛으로 빛남!)
	B.set_glass(k, true, 0, 0.28)
	var cl_p: Array = MeshKit.arch_profile(9.4, pod_y + 6.2, pod_y + 7.4, pod_y + 11.0, 12 if lod == 0 else 6)
	k.extrude(cl_p, -3.45, -2.95, 0.5)
	# 3단: 우아하고 넓은 납작 타원형 음향 크라운 돔 + 야간 빛나는 클리어스토리 링 + 밀착 금빛 리브
	var crown_y: float = pod_y + 11.2
	k.glow(Color("#ffe2a0"), 0.55, true)
	k.cyl(4.48, 0.62, Vector3(0.0, crown_y + 0.32, 1.95), "y", seg)
	k.paint(shell_gold, 0.32, 0.78, 0.14)
	k.cyl(4.65, 0.26, Vector3(0.0, crown_y + 0.72, 1.95), "y", seg)
	var dome_prof: Array = [
		[0.00, 4.60], [0.75, 4.46], [1.65, 4.00], [2.55, 3.16], [3.30, 1.95], [3.85, 0.62], [4.05, 0.10]
	]
	k.paint(shell_pearl.darkened(0.04), 0.34, 0.42, 0.12)
	k.lathe(dome_prof, Vector3(0.0, crown_y + 0.80, 1.95), "y", seg, 0.9)
	if lod == 0:
		# 최상부 돔 표면을 한 치의 틈도 없이 감싸 오르는 12개 금빛 음향 리브
		k.paint(shell_gold, 0.32, 0.78, 0.14)
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			var pts: Array = []
			for dp: Array in dome_prof:
				var rr: float = float(dp[1]) + 0.05
				pts.append(Vector3(cos(a) * rr, crown_y + 0.80 + float(dp[0]), 1.95 + sin(a) * rr))
			k.tube(pts, 0.06, 4)
		# 꼭대기 금빛 오큘러스 링
		k.cyl(0.55, 0.22, Vector3(0.0, crown_y + 4.85, 1.95), "y", 12)

	# 5) 전면 광장 좌우 작은 수반 분수대 + 청동 가로등 2개
	for sx: float in [-1.0, 1.0]:
		k.paint(CREAM_STONE, 0.68, 0.0, 0.24)
		k.box(Vector3(2.4, 0.44, 2.4), Vector3(sx * 6.0, base_y + 0.22, -5.8), 0.0)
		k.paint(B.WATER_BLUE, 0.06, 0.25, 0.0)
		k.box(Vector3(1.95, 0.08, 1.95), Vector3(sx * 6.0, base_y + 0.42, -5.8), 0.0)
		_pedestal_lamp(k, Vector3(sx * 4.35, base_y, -6.55), 2.1)
	return k


# ==============================================================================
# 6. museum_a: 현대 미술관 — 대담하게 기울어진 덩어리들이 교차하는 조형 건축
#    터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~19.0m
# ==============================================================================
static func _museum_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var conc_white := Color("#d0cec7")
	var dark_frame := Color("#23282e")
	var copper_art := Color("#9c5634")

	# 1) 깔끔한 화이트 콘크리트 미술관 광장 + 야외 조각 좌대
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.20)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 전면 수공간(얇은 거울 연못, 우측 앞)
	k.paint(B.WATER_BLUE.darkened(0.18), 0.05, 0.30, 0.0)
	k.box(Vector3(5.6, 0.07, 3.2), Vector3(3.8, base_y + 0.035, -5.6), 0.0)
	k.paint(B.GRANITE_DARK, 0.72, 0.0, 0.22)
	k.box(Vector3(5.9, 0.14, 0.20), Vector3(3.8, base_y + 0.07, -7.2), 0.0)
	k.box(Vector3(0.20, 0.14, 3.4), Vector3(6.65, base_y + 0.07, -5.6), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 중앙 유리 아트리움 + 오른쪽으로 기울어진 티타늄 덩어리 + 왼쪽으로 기울어진 백색 콘크리트 덩어리 + 상부 경사 갤러리
		B.set_glass(k, true, 1, 0.26)
		k.box(Vector3(7.6, 8.8, 8.8), Vector3(0.0, base_y + 4.4, 0.4), 0.0)
		var k1: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, -0.24) * Basis(Vector3.UP, 0.12), Vector3(2.8, base_y + 6.4, -0.8))
		k.paint(TITANIUM, 0.28, 0.78, 0.10)
		k.box(Vector3(6.6, 8.4, 10.6), Vector3.ZERO, 0.0)
		k.xf = k1
		var k2: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.20) * Basis(Vector3.RIGHT, 0.10), Vector3(-3.0, base_y + 5.2, 1.4))
		k.paint(conc_white, 0.62, 0.0, 0.16)
		k.box(Vector3(6.4, 7.6, 9.6), Vector3.ZERO, 0.0)
		k.xf = k2
		var k3: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0.2, base_y + 12.6, 2.2))
		k.paint(copper_art, 0.34, 0.72, 0.16)
		k.box(Vector3(8.2, 6.2, 6.8), Vector3.ZERO, 0.0)
		k.xf = k3
		# 야외 붉은 조형물
		k.paint(Color("#c43424"), 0.34, 0.25, 0.10)
		k.box(Vector3(1.4, 3.2, 1.4), Vector3(-4.8, base_y + 1.6, -5.2), 0.0)
		return k

	# 2) 중앙 경사 유리 아트리움 코어 (어두운 강철 다이아그리드 격자 + 내부 전시 브리지 + 따뜻한 갤러리 빛)
	B.set_glass(k, true, 1, 0.22)
	k.box(Vector3(7.4, 9.4, 9.2), Vector3(0.0, base_y + 4.7, 0.5), 0.0)
	# 전면 칼날형 경사 강철 캐노피 (-Z 출입구, 티타늄 덩어리 아래 간섭 없이 진입)
	var ck: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(-1.0, base_y + 3.25, -5.25))
	k.paint(dark_frame, 0.34, 0.78, 0.14)
	k.box(Vector3(4.6, 0.24, 2.8), Vector3.ZERO, 0.0)
	if lod == 0:
		k.glow(Color("#fff2d6"), 0.72, true)
		k.box(Vector3(3.8, 0.06, 1.6), Vector3(0.0, -0.14, 0.0), 0.0)
		k.paint(dark_frame, 0.34, 0.80, 0.14)
		for sx: float in [-2.05, 2.05]:
			k.cyl(0.08, 3.20, Vector3(sx, -1.62, -1.15), "y", 8)
	k.xf = ck
	# 아트리움 전면·후면 강철 다이아그리드 트러스 창살 + 유리 출입 자동문 (LOD 0 밀도 강화)
	if lod == 0:
		k.paint(dark_frame, 0.34, 0.78, 0.14)
		for sz: float in [-4.12, 5.12]:
			for i: int in range(7):
				var gx: float = -3.45 + float(i) * 1.15
				k.box(Vector3(0.09, 9.2, 0.14), Vector3(gx, base_y + 4.6, sz), 0.0)
			for j: int in range(5):
				var gy: float = base_y + 1.5 + float(j) * 1.85
				k.box(Vector3(7.2, 0.09, 0.14), Vector3(0.0, gy, sz), 0.0)
			# 정밀 대각 다이아그리드 강철 관
			for d_i: int in range(3):
				var x0: float = -3.4 + float(d_i) * 2.2
				k.tube([Vector3(x0, base_y + 0.2, sz), Vector3(x0 + 2.2, base_y + 9.0, sz)], 0.065, 6)
				k.tube([Vector3(x0 + 2.2, base_y + 0.2, sz), Vector3(x0, base_y + 9.0, sz)], 0.065, 6)

	# 3) 핵심 덩어리 A: 오른쪽으로 14도 대담하게 기울어진 브러시드 티타늄 갤러리 (정밀 카세트 패널 + 루버)
	var k_ti: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, -0.24) * Basis(Vector3.UP, 0.10), Vector3(2.95, base_y + 6.75, -0.55))
	k.paint(TITANIUM, 0.28, 0.80, 0.10)
	k.box(Vector3(6.4, 8.2, 10.4), Vector3.ZERO, 0.05 if lod == 0 else 0.0)
	# 전면 거대 오목 파노라마 유리 쇼윈도 + 어두운 강철 프레임 + 정밀 멀리온
	k.paint(dark_frame, 0.34, 0.78, 0.14)
	k.box(Vector3(4.9, 3.3, 0.48), Vector3(0.0, 0.8, -5.18), 0.0)
	B.set_glass(k, true, 1, 0.28)
	k.box(Vector3(4.4, 2.8, 0.14), Vector3(0.0, 0.8, -5.36), 0.0)
	# 측면 길게 찢어진 빛의 슬릿 창
	k.paint(dark_frame, 0.34, 0.78, 0.14)
	k.box(Vector3(0.32, 1.55, 7.9), Vector3(3.16, 1.2, 0.0), 0.0)
	B.set_glass(k, true, 1, 0.28)
	k.box(Vector3(0.14, 1.25, 7.5), Vector3(3.30, 1.2, 0.0), 0.0)
	if lod == 0:
		# 전면·측면 창 내부 강철 멀리온
		k.paint(dark_frame, 0.32, 0.80, 0.12)
		for mx: float in [-1.45, 0.0, 1.45]:
			k.box(Vector3(0.07, 2.8, 0.09), Vector3(mx, 0.8, -5.42), 0.0)
		k.box(Vector3(4.4, 0.07, 0.09), Vector3(0.0, 0.8, -5.42), 0.0)
		for mz: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			k.box(Vector3(0.09, 1.25, 0.07), Vector3(3.36, 1.2, mz), 0.0)
		# 티타늄 외벽 건축 리브 & 카세트 이음 프레임 (고밀도 메탈 외장 디테일)
		k.paint(TITANIUM.darkened(0.14), 0.28, 0.86, 0.12)
		for pz: float in [-4.5, -3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5, 4.5]:
			k.box(Vector3(6.54, 8.28, 0.07), Vector3(0.0, 0.0, pz), 0.0)
		for py: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
			k.box(Vector3(6.50, 0.07, 10.48), Vector3(0.0, py, 0.0), 0.0)
		# 경사 지붕 위 입체 채광창 프레임 + 가로 차양 날개
		k.paint(dark_frame, 0.34, 0.75, 0.14)
		k.box(Vector3(3.4, 0.52, 7.6), Vector3(0.0, 4.28, 0.1), 0.02)
		B.set_glass(k, true, 1, 0.22)
		k.box(Vector3(2.9, 0.58, 7.1), Vector3(0.0, 4.28, 0.1), 0.0)
		k.paint(dark_frame, 0.34, 0.80, 0.14)
		for sz_l: float in [-2.8, -1.4, 0.0, 1.4, 2.8]:
			k.box(Vector3(3.0, 0.14, 0.08), Vector3(0.0, 4.58, sz_l + 0.1), 0.0)
	k.xf = k_ti
	# 티타늄 덩어리 하부 받침 쌍 V-기둥
	k.paint(dark_frame, 0.36, 0.75, 0.16)
	for cz_p: float in [-3.2, 2.6]:
		k.tube([Vector3(4.7, base_y, cz_p), Vector3(3.5, base_y + 3.4, cz_p)], 0.24, 10 if lod == 0 else 5)
		k.tube([Vector3(4.7, base_y, cz_p), Vector3(5.3, base_y + 3.6, cz_p)], 0.20, 10 if lod == 0 else 5)

	# 4) 핵심 덩어리 B: 왼쪽으로 -12도 반대로 기울어진 백색 노출 콘크리트 윙 + 정밀 톱니 채광 지붕
	var k_wh: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.21) * Basis(Vector3.RIGHT, 0.08), Vector3(-3.05, base_y + 5.15, 1.35))
	k.paint(conc_white, 0.62, 0.0, 0.16)
	k.box(Vector3(6.2, 7.4, 9.6), Vector3.ZERO, 0.05 if lod == 0 else 0.0)
	# 왼쪽 전면 세로로 긴 갤러리 비트리느 유리창 + 어두운 강철 멀리온
	k.paint(dark_frame, 0.34, 0.78, 0.14)
	k.box(Vector3(2.6, 5.4, 0.42), Vector3(-0.6, 0.2, -4.78), 0.0)
	B.set_glass(k, true, 1, 0.26)
	k.box(Vector3(2.15, 4.9, 0.14), Vector3(-0.6, 0.2, -4.96), 0.0)
	# 측면 가로로 긴 리본 창 + 깊은 차양 프레임
	k.paint(dark_frame, 0.34, 0.78, 0.14)
	k.box(Vector3(0.36, 1.95, 7.1), Vector3(-3.08, 0.6, 0.2), 0.0)
	B.set_glass(k, true, 1, 0.24)
	k.box(Vector3(0.14, 1.60, 6.7), Vector3(-3.24, 0.6, 0.2), 0.0)
	if lod == 0:
		# 좌측 갤러리 창 수직 브리즈솔레이유 루버 핀 11개
		k.paint(conc_white.darkened(0.06), 0.52, 0.12, 0.14)
		for li: int in range(11):
			var lz: float = -2.85 + float(li) * 0.61
			k.box(Vector3(0.32, 1.66, 0.07), Vector3(-3.34, 0.6, lz), 0.0)
		# 전면 비트리느 창 가로·세로 멀리온
		k.paint(dark_frame, 0.32, 0.80, 0.12)
		k.box(Vector3(0.07, 4.9, 0.08), Vector3(-0.6, 0.2, -5.02), 0.0)
		for my: float in [-1.4, 0.2, 1.8]:
			k.box(Vector3(2.15, 0.07, 0.08), Vector3(-0.6, my, -5.02), 0.0)
	# 톱니형 미술관 채광 지붕(Sawtooth North-Light Monitors, 3개 + 정밀 창살)
	if lod < 2:
		for si: int in range(3):
			var sz_m: float = -3.0 + float(si) * 2.8
			var sk_m: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 3.68, sz_m))
			k.paint(conc_white, 0.60, 0.0, 0.16)
			k.extrude([Vector2(-1.1, 0.0), Vector2(1.1, 0.0), Vector2(-1.1, 1.38)], -2.85, 2.85, 0.3)
			B.set_glass(k, true, 1, 0.22)
			k.box(Vector3(0.10, 1.15, 5.3), Vector3(-1.12, 0.65, 0.0), 0.0)
			if lod == 0:
				k.paint(dark_frame, 0.34, 0.80, 0.14)
				for mz: float in [-2.2, -1.1, 0.0, 1.1, 2.2]:
					k.box(Vector3(0.14, 1.20, 0.07), Vector3(-1.14, 0.65, mz), 0.0)
			k.xf = sk_m
	k.xf = k_wh

	# 5) 핵심 덩어리 C: 상단 뒤쪽에서 앞으로 11도 숙여 솟은 산화동-브론즈 스카이 갤러리 (높이 ~18.6m)
	var k_top: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.19) * Basis(Vector3.UP, -0.14), Vector3(0.15, base_y + 12.65, 2.15))
	k.paint(copper_art, 0.34, 0.72, 0.16)
	k.box(Vector3(8.2, 6.0, 6.6), Vector3.ZERO, 0.05 if lod == 0 else 0.0)
	# 스카이 갤러리 전면 거대 돌출 프레임 창 (도시를 내려다보는 상징 창!)
	k.paint(dark_frame, 0.32, 0.80, 0.14)
	k.box(Vector3(6.8, 3.4, 0.72), Vector3(0.0, 0.4, -3.35), 0.0)
	B.set_glass(k, true, 1, 0.28)
	k.box(Vector3(6.2, 2.8, 0.16), Vector3(0.0, 0.4, -3.68), 0.0)
	if lod == 0:
		# 전면 스카이 창 세밀 멀리온
		k.paint(dark_frame, 0.32, 0.80, 0.12)
		for mx: float in [-2.1, -0.7, 0.7, 2.1]:
			k.box(Vector3(0.08, 2.8, 0.10), Vector3(mx, 0.4, -3.74), 0.0)
		k.box(Vector3(6.2, 0.08, 0.10), Vector3(0.0, 0.4, -3.74), 0.0)
		# 산화동 외벽 정밀 가로·세로 루버 띠 (풍부한 건축 질감)
		k.paint(copper_art.darkened(0.18), 0.36, 0.76, 0.18)
		for ly: float in [-2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4]:
			k.box(Vector3(8.38, 0.09, 6.76), Vector3(0.0, ly, 0.0), 0.0)
		for lx: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
			k.box(Vector3(0.09, 6.08, 6.74), Vector3(lx, 0.0, 0.0), 0.0)
		# 전면 창 하부 은은한 건축 간접조명 띠
		k.glow(Color("#ffe2a8"), 0.56, true)
		k.box(Vector3(6.2, 0.09, 0.10), Vector3(0.0, -1.18, -3.72), 0.0)
	k.xf = k_top

	# 6) 전면 좌측 야외 현대 미술 대형 조형물 (다중 곡선 붉은 강철 리본 + 광장 벤치·조명 볼라드)
	var sx_art: float = -4.95
	var sz_art: float = -5.15
	k.paint(B.GRANITE_DARK, 0.74, 0.0, 0.24)
	k.box(Vector3(2.5, 0.44, 2.5), Vector3(sx_art, base_y + 0.22, sz_art), 0.02 if lod == 0 else 0.0)
	k.paint(Color("#c63322"), 0.28, 0.30, 0.08)
	var art_n: int = 12 if lod == 0 else 5
	# 큰 조각 아치 리본 1 + 교차 나선 리본 2 (원형 곡선 보간)
	var rib1: Array = []
	var rib2: Array = []
	var r_steps: int = 16 if lod == 0 else 6
	for s: int in range(r_steps + 1):
		var t: float = float(s) / float(r_steps)
		var ang: float = t * PI
		rib1.append(Vector3(sx_art + cos(ang) * 0.92, base_y + 0.44 + sin(ang) * 3.35, sz_art + sin(ang * 2.0) * 0.55))
		rib2.append(Vector3(sx_art + sin(ang * 2.0) * 0.65, base_y + 0.44 + sin(ang) * 2.55, sz_art + cos(ang) * 0.88))
	k.tube(rib1, 0.20, art_n)
	if lod == 0:
		k.tube(rib2, 0.16, 10)
		k.glow(Color("#fff0c8"), 0.78, true)
		k.cyl(0.16, 0.06, Vector3(sx_art, base_y + 0.46, sz_art), "y", 10)
		# 전면 광장 미니멀 미술관 벤치 2개 + LED 볼라드 조명 4개
		for bx: float in [1.8, 5.4]:
			k.paint(conc_white, 0.55, 0.0, 0.14)
			k.box(Vector3(2.1, 0.44, 0.65), Vector3(bx, base_y + 0.22, -7.20), 0.02)
		for lx: float in [-7.1, -2.8, 0.8, 7.1]:
			k.paint(dark_frame, 0.34, 0.78, 0.14)
			k.cyl(0.085, 0.82, Vector3(lx, base_y + 0.41, -7.15), "y", 8)
			k.glow(Color("#fff0cc"), 0.82, true)
			k.cyl(0.09, 0.12, Vector3(lx, base_y + 0.74, -7.15), "y", 8)
		# 거울 연못 위 황동 현대 조각 링(반사 수공간 오브제)
		k.brass()
		var ring_pts: Array = []
		for i: int in range(25):
			var a: float = TAU * float(i) / 24.0
			ring_pts.append(Vector3(4.0 + cos(a) * 0.95, base_y + 1.18 + sin(a) * 0.95, -5.55 + cos(a) * 0.35))
		k.tube(ring_pts, 0.09, 10)
		k.cyl(0.22, 0.26, Vector3(4.0, base_y + 0.16, -5.55), "y", 10)
		# 아트리움 유리 내부 전시 브리지·난간 (유리 너머로 보이는 공간감)
		k.paint(conc_white, 0.52, 0.0, 0.14)
		k.box(Vector3(6.8, 0.28, 1.6), Vector3(0.0, base_y + 4.4, -2.8), 0.02)
		k.paint(dark_frame, 0.34, 0.80, 0.14)
		for ri: int in range(9):
			k.cyl(0.03, 1.05, Vector3(-3.0 + float(ri) * 0.75, base_y + 5.05, -3.55), "y", 6)
		# 미술관 정원 조경수 2그루 (기울어진 덩어리와 간섭 없는 후면 우측 개방 공간에 배치)
		B.tree_organic(k, Vector3(2.4, base_y, 6.45), 4.6, 1.15, 7611, B.FOLIAGE_A, B.FOLIAGE_B)
		B.tree_organic(k, Vector3(6.1, base_y, 5.95), 5.2, 1.25, 7612, B.FOLIAGE_B, B.FOLIAGE_A)
		# 아트리움 입구 지붕 측면 미세 루버 핀 14개
		k.paint(dark_frame, 0.34, 0.80, 0.14)
		for fi: int in range(14):
			k.box(Vector3(0.05, 0.18, 2.7), Vector3(-3.1 + float(fi) * 0.32, base_y + 3.42, -5.25), 0.01)
	return k


# ==============================================================================
# 7. fire_station_a: 차고 문 셋, 호스탑 — 적벽돌·석회암 소방서와 높은 호스 건조탑
#    터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~20.8m
# ==============================================================================
static func _fire_station_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 4.55
	var u_h: float = 3.75
	var roof_y: float = base_y + g_h + u_h  # 8.44m
	var body_w: float = 13.8
	var body_d: float = 9.4
	var body_z: float = 1.45  # 전면 차고 앞마당(z: -7.7 .. -3.25) 넉넉히 확보!

	# 1) 소방차 출동 앞마당 콘크리트 에이프런 + 노란 안전 경계선 + 소화전
	k.paint(B.CONC_MID, 0.84, 0.0, 0.34)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(Color("#34383e"), 0.88, 0.0, 0.38)
	k.box(Vector3(13.2, 0.05, 4.2), Vector3(0.0, base_y + 0.025, -5.4), 0.0)
	# 노란 출동 구역 줄무늬 + 보호 볼라드
	k.paint(Color("#e5b522"), 0.55, 0.0, 0.18)
	for bx: float in [-6.4, -2.15, 2.15, 6.4]:
		k.box(Vector3(0.18, 0.06, 3.8), Vector3(bx, base_y + 0.03, -5.4), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.38)
		k.box(Vector3(body_w, g_h + u_h, body_d), Vector3(0.0, base_y + (g_h + u_h) * 0.5, body_z), 0.0)
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(body_w + 0.4, 0.55, body_d + 0.4), Vector3(0.0, roof_y + 0.28, body_z), 0.0)
		# 전면 빨간 소방차 차고 문 3개
		for gx: float in [-4.3, 0.0, 4.3]:
			k.paint(RED_BRIGHT, 0.42, 0.20, 0.18)
			k.box(Vector3(3.15, 3.65, 0.22), Vector3(gx, base_y + 1.85, body_z - body_d * 0.5 - 0.05), 0.0)
			B.set_glass(k, true, 0, 0.26)
			k.box(Vector3(2.75, 0.72, 0.26), Vector3(gx, base_y + 2.85, body_z - body_d * 0.5 - 0.07), 0.0)
		B.set_glass(k, true, 0, 0.24)
		k.box(Vector3(body_w * 0.82, 1.65, body_d + 0.12), Vector3(0.0, base_y + g_h + 1.9, body_z), 0.0)
		# 높은 호스 건조탑 (우측 뒤 코너)
		var tx: float = 5.15
		var tz: float = 4.35
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(3.1, 17.6, 3.1), Vector3(tx, base_y + 8.8, tz), 0.0)
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(3.4, 0.45, 3.4), Vector3(tx, base_y + 17.6, tz), 0.0)
		k.paint(B.ROOF_SLATE, 0.68, 0.10, 0.28)
		k.cone(2.45, 0.12, 2.6, Vector3(tx, base_y + 19.1, tz), "y", 4)
		return k

	# 2) 1층 소방차 차고동 (화강암·적벽돌 기둥 + 3개 넓은 빨간 셔터 차고 문!)
	var front_z: float = body_z - body_d * 0.5  # -3.25
	k.paint(B.BRICK_RED, 0.82, 0.0, 0.38)
	k.box(Vector3(body_w, g_h, body_d), Vector3(0.0, base_y + g_h * 0.5, body_z), 0.0)
	# 1층 하부 석회암 보호 걸레받이 + 상부 석회암 보(lintel belt)
	k.paint(CREAM_STONE, 0.68, 0.0, 0.28)
	k.box(Vector3(body_w + 0.22, 0.55, body_d + 0.22), Vector3(0.0, base_y + 0.275, body_z), 0.0)
	k.box(Vector3(body_w + 0.34, 0.38, body_d + 0.34), Vector3(0.0, base_y + g_h, body_z), 0.0)

	# 3개 소방차 차고 문 (x = -4.3, 0.0, +4.3, 각 폭 3.2m x 높이 3.8m)
	for bi: int in range(3):
		var gx: float = -4.3 + float(bi) * 4.3
		# 석회암 차고 문틀 (바깥면 front_z - 0.15로 빨간 차고 문 뒤에 깔끔하게 테두리 형성!)
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(3.62, 4.02, 0.34), Vector3(gx, base_y + 2.01, front_z + 0.02), 0.0)
		# 어두운 안쪽 오목 문틀 테두리 (바깥면 front_z - 0.18)
		k.paint(Color("#1b1d20"), 0.80, 0.2, 0.25)
		k.box(Vector3(3.28, 3.78, 0.10), Vector3(gx, base_y + 1.89, front_z - 0.14), 0.0)
		# 빨간 소방차고 접이식 문 (바깥면 front_z - 0.24로 선명한 소방차 빨강!)
		k.paint(RED_BRIGHT, 0.36, 0.18, 0.12)
		k.box(Vector3(3.14, 3.66, 0.12), Vector3(gx, base_y + 1.83, front_z - 0.18), 0.0)
		# 차고 문 상부 채광 유리창 띠 (야간 내부 차고 불빛!)
		B.set_glass(k, true, 0, 0.30)
		k.box(Vector3(2.84, 0.72, 0.08), Vector3(gx, base_y + 2.95, front_z - 0.23), 0.0)
		if lod == 0:
			# 문 가로 단면 홈(5단 섹셔널 도어 리브) + 창 세로 칸막이
			k.paint(RED_FIRE.darkened(0.24), 0.44, 0.28, 0.18)
			for ry: float in [0.68, 1.32, 1.96, 2.52, 3.36]:
				k.box(Vector3(3.14, 0.05, 0.14), Vector3(gx, base_y + ry, front_z - 0.20), 0.0)
			for mx: float in [-0.72, 0.0, 0.72]:
				k.box(Vector3(0.06, 0.74, 0.10), Vector3(gx + mx, base_y + 2.95, front_z - 0.25), 0.0)
			# 차고 문 양쪽 붉은 경광등 + 출동 보호 볼라드
			k.iron()
			k.box(Vector3(0.28, 0.24, 0.22), Vector3(gx, base_y + 4.18, front_z - 0.24), 0.0)
			k.glow(Color("#ff2a20"), 0.92, true)
			k.ball(0.12, Vector3(gx, base_y + 4.18, front_z - 0.34), 7)
			# 차고 문 사이 황동 차고 번호판(도형 원반)
			k.brass()
			k.cyl(0.22, 0.08, Vector3(gx, base_y + 3.88, front_z - 0.28), "z", 10)
			for sx: float in [-1.82, 1.82]:
				k.paint(Color("#e5b522"), 0.45, 0.15, 0.16)
				k.cyl(0.09, 0.85, Vector3(gx + sx, base_y + 0.425, front_z - 0.55), "y", 8)
				k.paint(RED_BRIGHT, 0.42, 0.10, 0.14)
				k.cyl(0.095, 0.16, Vector3(gx + sx, base_y + 0.72, front_z - 0.55), "y", 8)

	# 1층 측면·후면 창문
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			var ry: float = PI * 0.5 if sx < 0.0 else -PI * 0.5
			for wz: float in [-1.0, 1.6, 4.2]:
				if sx > 0.0 and wz > 2.5:
					continue  # 우측 뒤는 호스탑 연결부
				B.window_unit(k, Vector3(sx * (body_w * 0.5), base_y + 2.35, wz), ry, 1.25, 1.95, CREAM_STONE, true, 0, Color(0, 0, 0, 0), true)

	# 3) 2층 소방대원 대기실·지휘실 (적벽돌 + 깊은 석회암 창틀 + 전면 중앙 석재 방패 문장)
	# 후면(+Z)·우측(+X)은 우측 뒤 호스 건조탑과 겹치지 않는 구간만 개별 창으로 배치한다.
	B.facade_block(k, Vector2(0.0, body_z), body_w, body_d, base_y + g_h, 1, u_h, 5, 3, B.BRICK_RED, 0.82, 0.36, CREAM_STONE, 7701, {
		"recess": 0.24, "pier_w": 0.62, "corner_w": 0.84, "sill_h": 0.82, "head_h": 0.48,
		"max_win_w": 1.32, "lit_ratio": 0.74, "sides": [0, 2]
	})
	if lod < 2:
		var u_wy: float = base_y + g_h + 2.02
		var back_z: float = body_z + body_d * 0.5
		for wx: float in [-4.65, -2.45, -0.25, 1.95]:
			B.window_unit(k, Vector3(wx, u_wy, back_z), PI, 1.25, 2.05, CREAM_STONE, wx < 0.5, 0, Color(0, 0, 0, 0), true)
		for wz: float in [-1.0, 1.45]:
			B.window_unit(k, Vector3(body_w * 0.5, u_wy, wz), -PI * 0.5, 1.25, 2.05, CREAM_STONE, wz < 0.5, 0, Color(0, 0, 0, 0), true)
	# 전면 2층 창 위 석재 처마 돌림띠 + 계단식 중앙 파라펫 + 붉은 방패 문장
	B.cornice(k, 0.0, body_z, body_w, body_d, roof_y, 0.48, CREAM_STONE, 0.36, true)
	B.flat_roof_parapet(k, 0.0, body_z, body_w, body_d, roof_y + 0.48, 0.88, B.BRICK_RED, CREAM_STONE, B.ROOF_TAR)
	# 전면 중앙 소방서 방패형 석조 게이블(파라펫 크라운)
	k.paint(B.BRICK_RED, 0.82, 0.0, 0.34)
	k.box(Vector3(4.6, 1.45, 0.46), Vector3(0.0, roof_y + 1.45, front_z + 0.22), 0.0)
	k.paint(CREAM_STONE, 0.64, 0.0, 0.22)
	k.box(Vector3(4.85, 0.24, 0.58), Vector3(0.0, roof_y + 2.22, front_z + 0.22), 0.0)
	# 중앙 소방 문장 (황동 십자/방패 도형)
	k.paint(RED_BRIGHT, 0.36, 0.15, 0.12)
	k.cyl(0.62, 0.14, Vector3(0.0, roof_y + 1.48, front_z - 0.04), "z", 12 if lod == 0 else 6)
	k.brass()
	k.box(Vector3(0.72, 0.20, 0.12), Vector3(0.0, roof_y + 1.48, front_z - 0.10), 0.0)
	k.box(Vector3(0.20, 0.72, 0.12), Vector3(0.0, roof_y + 1.48, front_z - 0.10), 0.0)
	# 옥상 공조기 + 통신 안테나 + 비상 사이렌
	B.rooftop_hvac(k, Vector3(-3.8, roof_y + 0.62, 2.2), 2.4, 1.1, 1.6)
	if lod == 0:
		# 좌측 전면 코너 빨간 소화전 (소품 포인트!)
		k.paint(RED_BRIGHT, 0.36, 0.25, 0.14)
		k.cyl(0.16, 0.76, Vector3(-6.8, base_y + 0.38, -6.4), "y", 10)
		k.ball(0.17, Vector3(-6.8, base_y + 0.78, -6.4), 8)
		k.cyl(0.07, 0.42, Vector3(-6.8, base_y + 0.56, -6.4), "x", 8)
		# 옥상 지붕 비상 사이렌(원통 나팔형)
		k.steel()
		k.cyl(0.08, 2.1, Vector3(-5.2, roof_y + 1.65, -1.6), "y", 8)
		k.paint(RED_BRIGHT, 0.38, 0.30, 0.16)
		k.cyl(0.32, 0.45, Vector3(-5.2, roof_y + 2.75, -1.6), "y", 10)

	# 4) 핵심 실루엣: 우측 뒤 높이 20.8m 벽돌 호스 건조탑 (Hose-Drying Tower)
	var tx: float = 5.15
	var tz: float = 4.35
	var tw: float = 3.25
	var t_top: float = base_y + 17.65
	k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
	k.box(Vector3(tw, 17.65, tw), Vector3(tx, base_y + 8.825, tz), 0.0)
	# 호스탑 중간 석회암 띠 2단 + 상부 건조실 루버창(4면) + 모서리 석재 꿴돌
	k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
	for ty: float in [roof_y + 0.1, roof_y + 5.6]:
		k.box(Vector3(tw + 0.28, 0.26, tw + 0.28), Vector3(tx, ty, tz), 0.0)
	if lod == 0:
		for q: int in range(14):
			var qy: float = roof_y + 0.65 + float(q) * 0.65
			var ql: float = 0.52 if q % 2 == 0 else 0.34
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					k.box(Vector3(ql, 0.40, 0.36), Vector3(tx + sx * (tw * 0.5 + 0.03 - ql * 0.42), qy, tz + sz * (tw * 0.5 - 0.12)), 0.0)
	# 호스탑 샤프트 세로 슬릿 환기창(높은 탑의 수직 비례 강조)
	if lod < 2:
		for sy: float in [roof_y + 2.4, roof_y + 4.4]:
			B.window_unit(k, Vector3(tx, sy, tz - tw * 0.5), 0.0, 0.68, 1.35, CREAM_STONE, true, 0, Color(0, 0, 0, 0), false)
			B.window_unit(k, Vector3(tx + tw * 0.5, sy, tz), -PI * 0.5, 0.68, 1.35, CREAM_STONE, false, 0, Color(0, 0, 0, 0), false)
	# 호스탑 최상층 개방 건조 루버 갤러리 (4면 어두운 목재/철제 루버 + 야간 내부 빛)
	var gal_y: float = t_top - 1.45
	for side: int in range(4):
		var a: float = float(side) * PI * 0.5
		var pos_l := Vector3(tx + sin(a) * (tw * 0.5), gal_y, tz - cos(a) * (tw * 0.5))
		var lk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), pos_l)
		k.paint(CREAM_STONE, 0.66, 0.0, 0.24)
		k.box(Vector3(1.85, 2.25, 0.24), Vector3.ZERO, 0.0)
		B.set_glass(k, true, 0, 0.22)
		k.box(Vector3(1.52, 1.92, 0.26), Vector3.ZERO, 0.0)
		if lod == 0:
			k.paint(B.TRIM_DARK, 0.55, 0.40, 0.24)
			for li: int in range(6):
				k.box(Vector3(1.50, 0.09, 0.30), Vector3(0.0, -0.78 + float(li) * 0.31, 0.0), 0.0)
		k.xf = lk
	# 호스탑 처마 + 가파른 피라미드 슬레이트 지붕 + 황동 피뢰침 + 붉은 항공등 (최고 ~20.9m)
	B.cornice(k, tx, tz, tw, tw, t_top, 0.42, CREAM_STONE, 0.36, true)
	k.paint(B.ROOF_SLATE, 0.66, 0.12, 0.28)
	k.cone(2.55, 0.10, 2.65, Vector3(tx, t_top + 0.42 + 1.325, tz), "y", 4)
	k.brass()
	k.cyl(0.045, 0.95, Vector3(tx, t_top + 3.45, tz), "y", 6)
	k.glow(Color("#ff2a20"), 0.90, true)
	k.ball(0.14, Vector3(tx, t_top + 3.96, tz), 6)
	return k


# ==============================================================================
# 8. cinema_a: 1950 네온 간판 극장 (글자는 순수 도형) — 아르데코 무비 팰리스
#    터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~19.4m
# ==============================================================================
static func _cinema_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var body_w: float = 13.6
	var body_d: float = 10.6
	var body_z: float = 1.65   # 앞마당 z: -7.7 .. -3.65 (마키 캐노피 & 티켓 부스)
	var front_z: float = body_z - body_d * 0.5  # -3.65
	var hall_h: float = 11.4
	var deco_cream := Color("#c6bba3")
	var deco_teal := Color("#1f4d57")
	var deco_burgundy := Color("#6b1f27")

	# 1) 테라조 극장 광장 + 레드카펫 진입 통로
	k.paint(B.GRANITE, 0.80, 0.0, 0.28)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(deco_burgundy, 0.72, 0.0, 0.18)
	k.box(Vector3(5.4, 0.05, 4.1), Vector3(0.0, base_y + 0.025, -5.65), 0.0)
	k.paint(GOLD_TRIM, 0.36, 0.72, 0.14)
	for sx: float in [-2.75, 2.75]:
		k.box(Vector3(0.14, 0.06, 4.1), Vector3(sx, base_y + 0.03, -5.65), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		k.paint(deco_cream, 0.68, 0.0, 0.22)
		k.box(Vector3(body_w, hall_h, body_d), Vector3(0.0, base_y + hall_h * 0.5, body_z), 0.0)
		# 계단식 아르데코 정면 탑부
		k.box(Vector3(7.4, 2.8, 2.2), Vector3(0.0, base_y + hall_h + 1.4, front_z + 1.1), 0.0)
		# 돌출 마키 캐노피 + 발광 판
		k.paint(deco_teal, 0.40, 0.35, 0.16)
		k.box(Vector3(9.4, 1.55, 3.1), Vector3(0.0, base_y + 4.35, front_z - 1.55), 0.0)
		k.glow(Color("#fff2cc"), 0.85, true)
		k.box(Vector3(8.8, 0.95, 3.22), Vector3(0.0, base_y + 4.35, front_z - 1.55), 0.0)
		# 높은 세로 네온 블레이드 간판
		k.paint(deco_teal, 0.38, 0.40, 0.14)
		k.box(Vector3(0.75, 11.8, 2.45), Vector3(0.0, base_y + 11.8, front_z - 1.45), 0.0)
		k.glow(NEON_CORAL, 0.90, true)
		k.box(Vector3(0.84, 10.6, 1.65), Vector3(0.0, base_y + 11.8, front_z - 1.45), 0.0)
		return k

	# 2) 상영관 본체 (아르데코 계단식 정면 + 창 없는 벽돌/회벽 상영관 + 수직 플루트 필라스터)
	k.paint(deco_cream, 0.70, 0.0, 0.24)
	k.box(Vector3(body_w, hall_h, body_d), Vector3(0.0, base_y + hall_h * 0.5, body_z), 0.0)
	# 측면·후면 아르데코 적벽돌 상영관 외벽 리듬 (필라스터 + 비상구)
	k.paint(B.BRICK_DARK, 0.84, 0.0, 0.38)
	k.box(Vector3(body_w + 0.06, hall_h - 1.2, body_d - 2.2), Vector3(0.0, base_y + hall_h * 0.5, body_z + 1.1), 0.0)
	for sx: float in [-1.0, 1.0]:
		var fx: float = sx * (body_w * 0.5 + 0.08)
		for pz: float in [-1.8, 0.6, 3.0, 5.4]:
			k.paint(deco_cream, 0.68, 0.0, 0.24)
			k.box(Vector3(0.32, hall_h - 0.6, 0.55), Vector3(fx, base_y + hall_h * 0.5, pz), 0.0)
		# 측면 비상구 + 빨간 비상등
		k.paint(B.TRIM_DARK, 0.52, 0.45, 0.25)
		k.box(Vector3(0.16, 2.35, 1.45), Vector3(fx, base_y + 1.18, 4.2), 0.0)
		k.glow(Color("#ff3028"), 0.85, true)
		k.box(Vector3(0.18, 0.22, 0.46), Vector3(fx + sx * 0.06, base_y + 2.58, 4.2), 0.0)

	# 3) 정면(-Z) 아르데코 계단식 파사드(Ziggurat Crown) + 수직 청록·황동 장식대 + 네온 띠
	# 1층 테라조·버건디 타일 하부 파사드
	k.paint(deco_burgundy, 0.42, 0.12, 0.16)
	k.box(Vector3(body_w + 0.18, 3.75, 0.36), Vector3(0.0, base_y + 1.875, front_z - 0.06), 0.0)
	# 계단식 상부 아르데코 크라운 (3단 지그라트)
	k.paint(deco_cream, 0.64, 0.0, 0.20)
	k.box(Vector3(10.6, 1.55, 2.4), Vector3(0.0, base_y + hall_h + 0.775, front_z + 1.2), 0.0)
	k.box(Vector3(7.4, 1.45, 2.2), Vector3(0.0, base_y + hall_h + 2.25, front_z + 1.1), 0.0)
	k.box(Vector3(4.2, 1.25, 2.0), Vector3(0.0, base_y + hall_h + 3.55, front_z + 1.0), 0.0)
	# 정면 수직 아르데코 플루트 필라스터 + 황동·네온 세로 장식줄
	for sx: float in [-5.8, -4.4, -3.0, 3.0, 4.4, 5.8]:
		var ph: float = hall_h if absf(sx) > 4.6 else (hall_h + 1.4)
		k.paint(deco_cream.lightened(0.04), 0.62, 0.0, 0.18)
		k.box(Vector3(0.56, ph - 3.6, 0.42), Vector3(sx, base_y + 3.6 + (ph - 3.6) * 0.5, front_z - 0.16), 0.0)
		if lod == 0 and absf(sx) > 2.8 and absf(sx) < 5.0:
			k.glow(NEON_CYAN, 0.76, true)
			k.box(Vector3(0.10, ph - 4.4, 0.10), Vector3(sx, base_y + 4.2 + (ph - 4.4) * 0.5, front_z - 0.40), 0.0)
	# 상부 지그라트 가로 네온 쉐브론(도형 장식)
	k.glow(NEON_GOLD, 0.82, true)
	k.box(Vector3(10.2, 0.14, 0.12), Vector3(0.0, base_y + hall_h + 1.45, front_z - 0.06), 0.0)
	k.box(Vector3(7.0, 0.14, 0.12), Vector3(0.0, base_y + hall_h + 2.88, front_z - 0.06), 0.0)
	k.box(Vector3(3.8, 0.14, 0.12), Vector3(0.0, base_y + hall_h + 4.08, front_z - 0.06), 0.0)
	# 옥상 파라펫 + 영사실/공조기
	B.flat_roof_parapet(k, 0.0, body_z + 0.6, body_w, body_d - 1.2, base_y + hall_h, 0.85, B.BRICK_DARK, deco_cream, B.ROOF_TAR)
	B.rooftop_hvac(k, Vector3(-3.4, base_y + hall_h + 0.16, 4.2), 2.8, 1.2, 1.8)
	B.rooftop_penthouse(k, Vector3(3.4, base_y + hall_h + 0.16, 4.4), Vector3(3.4, 2.2, 2.8), B.BRICK_DARK, deco_cream)

	# 4) 1950년대 시그니처: 대형 돌출 마키 캐노피(Marquee Canopy) + 도형 간판 + 밑면 전구열!
	var mq_y: float = base_y + 4.55
	var mq_d: float = 3.25
	var mq_z: float = front_z - mq_d * 0.5  # -5.275
	# 사다리꼴 유선형 아르데코 마키 본체 (+PI/2 X회전으로 -Z 앞으로 정확히 돌출!)
	var mq_p: Array = [
		Vector2(-5.2, 0.0), Vector2(5.2, 0.0), Vector2(3.8, -mq_d), Vector2(-3.8, -mq_d)
	]
	var mk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, mq_y, front_z))
	k.paint(deco_teal, 0.36, 0.45, 0.14)
	k.extrude(mq_p, -0.82, 0.82, 0.35)
	k.xf = mk
	# 마키 앞면 발광 백라이트 게시판 + 도형으로 만든 영화 제목 막대(글자 금지 -> 순수 도형!)
	var f_mq_z: float = front_z - mq_d  # -6.90
	k.glow(Color("#fff2cc"), 0.62, true)
	k.box(Vector3(6.9, 1.08, 0.12), Vector3(0.0, mq_y, f_mq_z - 0.04), 0.0)
	# 게시판 위 순수 기하학 도형 막대 2줄 (1950년대 영화 포스터 간판 느낌)
	k.paint(deco_burgundy, 0.42, 0.10, 0.10)
	for bar: Array in [[-2.3, 0.24, 1.5], [-0.2, 0.24, 1.8], [1.9, 0.24, 1.6], [-1.8, -0.22, 2.2], [1.3, -0.22, 2.4]]:
		k.box(Vector3(float(bar[2]), 0.18, 0.08), Vector3(float(bar[0]), mq_y + float(bar[1]), f_mq_z - 0.12), 0.0)
	# 마키 양쪽 경사 측면 발광 게시판 + 도형 막대
	for sx: float in [-1.0, 1.0]:
		var ang_s: float = atan2(1.4, mq_d)
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, sx * ang_s), Vector3(sx * 4.52, mq_y, mq_z))
		k.glow(Color("#fff2cc"), 0.60, true)
		k.box(Vector3(0.12, 1.02, 2.75), Vector3(sx * 0.04, 0.0, 0.0), 0.0)
		k.paint(deco_teal, 0.42, 0.2, 0.12)
		k.box(Vector3(0.08, 0.16, 2.15), Vector3(sx * 0.11, 0.20, 0.0), 0.0)
		k.box(Vector3(0.08, 0.16, 1.75), Vector3(sx * 0.11, -0.20, 0.0), 0.0)
		if lod == 0:
			# 측면 마키 상·하단 전구열
			k.glow(NEON_GOLD, 0.72, true)
			for bi: int in range(7):
				var bz_l: float = -1.25 + float(bi) * 0.42
				k.ball(0.07, Vector3(sx * 0.10, 0.68, bz_l), 6)
				k.ball(0.07, Vector3(sx * 0.10, -0.68, bz_l), 6)
		k.xf = sk
	# 마키 상·하단 네온 코랄/시안 튜브 테두리 + 전면 체이싱 전구열 + 하부 전구 격자 (LOD 0)
	k.glow(NEON_CORAL, 0.72, true)
	k.box(Vector3(7.55, 0.14, 0.14), Vector3(0.0, mq_y + 0.74, f_mq_z - 0.06), 0.0)
	k.glow(NEON_CYAN, 0.68, true)
	k.box(Vector3(7.55, 0.14, 0.14), Vector3(0.0, mq_y - 0.74, f_mq_z - 0.06), 0.0)
	if lod == 0:
		# 전면 마키 상·하단 체이싱 전구열 (15개씩 x 2줄)
		k.glow(NEON_GOLD, 0.74, true)
		for bi: int in range(15):
			var bx_l: float = -3.5 + float(bi) * 0.5
			k.ball(0.07, Vector3(bx_l, mq_y + 0.74, f_mq_z - 0.14), 6)
			k.ball(0.07, Vector3(bx_l, mq_y - 0.74, f_mq_z - 0.14), 6)
		# 마키 천장 아래 촘촘한 1950년대 극장 전구 격자 (밤에 화려하게 빛남!)
		k.glow(Color("#ffe49e"), 0.78, true)
		for ix: int in range(-4, 5):
			for iz: int in range(4):
				var bx: float = float(ix) * 0.80
				var bz: float = front_z - 0.48 - float(iz) * 0.78
				if absf(bx) < 4.5 - float(iz) * 0.34:
					k.ball(0.075, Vector3(bx, mq_y - 0.86, bz), 6)
		# 마키 지지 인장 강봉 2개
		k.paint(GOLD_TRIM, 0.34, 0.78, 0.14)
		for sx: float in [-3.4, 3.4]:
			k.tube([Vector3(sx, mq_y + 2.45, front_z), Vector3(sx, mq_y + 0.80, f_mq_z + 0.45)], 0.045, 5)

	# 5) 핵심 상징: 높이 19.2m 세로 아르데코 네온 블레이드 간판 (글자 대신 기하학 네온 도형 6단!)
	var bl_y0: float = mq_y + 0.85   # 5.54m
	var bl_h: float = 12.2           # 꼭대기 17.74m (+ 별 장식 19.2m)
	var bl_z: float = front_z - 1.55
	# 세로 간판 본체 (짙은 청록 강철 핀 + 황동 계단 테두리)
	k.paint(deco_teal, 0.36, 0.48, 0.14)
	k.box(Vector3(0.68, bl_h, 2.35), Vector3(0.0, bl_y0 + bl_h * 0.5, bl_z), 0.02 if lod == 0 else 0.0)
	# 간판과 건물을 잇는 강철 브래킷 3개 (상단 지그라트 안으로 단단히 결속!)
	k.paint(B.TRIM_DARK, 0.40, 0.72, 0.18)
	for by: float in [bl_y0 + 1.8, bl_y0 + 5.2, bl_y0 + 8.6]:
		k.box(Vector3(0.32, 0.24, 1.85), Vector3(0.0, by, front_z - 0.45), 0.0)
	# 세로 간판 앞뒤 세로 네온 튜브 테두리 (시안 & 골드)
	k.glow(NEON_CYAN, 0.68, true)
	k.box(Vector3(0.76, bl_h - 0.4, 0.14), Vector3(0.0, bl_y0 + bl_h * 0.5, bl_z - 1.18), 0.0)
	k.glow(NEON_GOLD, 0.66, true)
	k.box(Vector3(0.76, bl_h - 0.4, 0.14), Vector3(0.0, bl_y0 + bl_h * 0.5, bl_z + 1.14), 0.0)
	if lod == 0:
		# 세로 간판 앞쪽 네온 체이싱 전구 20개 + 양쪽 황동 장식 세로 리브
		k.glow(NEON_CORAL, 0.72, true)
		for bi: int in range(18):
			var by_b: float = bl_y0 + 0.6 + float(bi) * 0.64
			k.ball(0.075, Vector3(0.0, by_b, bl_z - 1.24), 6)
		k.paint(GOLD_TRIM, 0.30, 0.82, 0.12)
		for sx: float in [-0.36, 0.36]:
			k.box(Vector3(0.08, bl_h, 0.14), Vector3(sx, bl_y0 + bl_h * 0.5, bl_z - 1.05), 0.0)
			k.box(Vector3(0.08, bl_h, 0.14), Vector3(sx, bl_y0 + bl_h * 0.5, bl_z + 1.05), 0.0)
	# 세로 간판 양면 기하학 네온 도형 심볼 6단 (글자 대신 마름모·원·가로바·쉐브론 도형!)
	var n_sym: int = 6 if lod == 0 else 3
	for si: int in range(n_sym):
		var sy: float = bl_y0 + 1.35 + float(si) * (10.0 / float(n_sym))
		var scol: Color = NEON_CORAL if si % 2 == 0 else NEON_GOLD
		k.glow(scol, 0.72, true)
		if si % 3 == 0:
			var dk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(0.0, sy, bl_z))
			k.box(Vector3(0.84, 0.82, 0.82), Vector3.ZERO, 0.0)
			k.xf = dk
		elif si % 3 == 1:
			k.cyl(0.54, 0.84, Vector3(0.0, sy, bl_z), "x", 12 if lod == 0 else 6)
		else:
			# 글자가 아닌 순수 아르데코 3단 계단형 수평 네온 도형 바
			k.box(Vector3(0.84, 0.16, 0.62), Vector3(0.0, sy + 0.32, bl_z), 0.0)
			k.box(Vector3(0.84, 0.20, 1.36), Vector3(0.0, sy, bl_z), 0.0)
			k.box(Vector3(0.84, 0.16, 0.62), Vector3(0.0, sy - 0.32, bl_z), 0.0)
	# 세로 네온 간판 꼭대기 아르데코 별/피니얼 크라운
	var tip_y: float = bl_y0 + bl_h
	k.paint(GOLD_TRIM, 0.30, 0.82, 0.12)
	k.box(Vector3(0.82, 0.35, 2.55), Vector3(0.0, tip_y + 0.18, bl_z), 0.0)
	k.glow(NEON_GOLD, 0.78, true)
	k.ball(0.46, Vector3(0.0, tip_y + 0.86, bl_z), 10 if lod == 0 else 6)
	k.paint(GOLD_TRIM, 0.30, 0.82, 0.12)
	k.cyl(0.06, 1.25, Vector3(0.0, tip_y + 1.55, bl_z), "y", 6)

	# 6) 1층 마키 아래: 중앙 8각 매표소 + 레드카펫 황동 줄기둥 + 포스터 쇼케이스 + 빈티지 가로등 2개
	var tb_z: float = front_z - 1.35
	k.paint(deco_burgundy, 0.42, 0.15, 0.16)
	k.cyl(0.88, 1.15, Vector3(0.0, base_y + 0.575, tb_z), "y", 8)
	B.set_glass(k, true, 0, 0.32)
	k.cyl(0.82, 1.45, Vector3(0.0, base_y + 1.85, tb_z), "y", 8)
	k.paint(GOLD_TRIM, 0.32, 0.80, 0.14)
	k.cyl(0.94, 0.24, Vector3(0.0, base_y + 2.68, tb_z), "y", 8)
	k.cyl(0.90, 0.12, Vector3(0.0, base_y + 1.18, tb_z), "y", 8)
	for sx: float in [-2.15, 2.15]:
		k.paint(GOLD_TRIM, 0.34, 0.78, 0.14)
		k.box(Vector3(1.85, 2.85, 0.24), Vector3(sx, base_y + 1.425, front_z - 0.18), 0.0)
		B.set_glass(k, true, 0, 0.32)
		k.box(Vector3(1.52, 2.48, 0.10), Vector3(sx, base_y + 1.40, front_z - 0.28), 0.0)
	var poster_cols: Array = [Color("#e85a38"), Color("#3498db"), Color("#e8b82e"), Color("#38a878")]
	var p_xs: Array = [-5.75, -4.15, 4.15, 5.75]
	for pi: int in range(4):
		var px: float = float(p_xs[pi])
		k.paint(GOLD_TRIM, 0.32, 0.80, 0.14)
		k.box(Vector3(1.22, 1.85, 0.22), Vector3(px, base_y + 1.82, front_z - 0.24), 0.0)
		k.glow(poster_cols[pi], 0.56, true)
		k.box(Vector3(0.98, 1.56, 0.10), Vector3(px, base_y + 1.82, front_z - 0.33), 0.0)
		if lod == 0:
			k.paint(Color("#1d2026"), 0.45, 0.0, 0.10)
			k.cyl(0.28, 0.06, Vector3(px, base_y + 1.96, front_z - 0.38), "z", 8)
			k.box(Vector3(0.68, 0.22, 0.06), Vector3(px, base_y + 1.38, front_z - 0.38), 0.0)
	if lod == 0:
		# 레드카펫 양쪽 황동 스탠션(벨벳 로프 차단봉) + 전면 코너 1950년대 가로등 2개
		for sx: float in [-2.65, 2.65]:
			var rp_pts: Array = []
			for zi: int in range(3):
				var rz: float = -7.05 + float(zi) * 1.15
				k.paint(GOLD_TRIM, 0.30, 0.84, 0.12)
				k.cyl(0.14, 0.06, Vector3(sx, base_y + 0.03, rz), "y", 8)
				k.cyl(0.035, 0.92, Vector3(sx, base_y + 0.48, rz), "y", 6)
				k.ball(0.065, Vector3(sx, base_y + 0.96, rz), 6)
				rp_pts.append(Vector3(sx, base_y + 0.82, rz))
			k.paint(deco_burgundy.lightened(0.12), 0.72, 0.0, 0.12)
			k.tube(rp_pts, 0.032, 6)
		B.lamp_1950_unit(k, Vector3(-6.45, base_y, -6.55), 0.0, 4.4)
		B.lamp_1950_unit(k, Vector3(6.45, base_y, -6.55), 0.0, 4.4)
	return k


# ==============================================================================
# 9. department_a: 모서리가 둥근 백화점 — 스트림라인 모던 곡면 코너 5층 백화점
#    터: 16x16m 안 (15.4x15.4m), 앞 -Z, 높이 ~22.6m
# ==============================================================================
static func _rrect_ring(w: float, d: float, y: float, r: float, per_corner: int, cz: float = 0.0) -> Array:
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	var cr: float = minf(r, minf(hw, hd) * 0.46)
	var out: Array = []
	var corners: Array = [
		[hw - cr, cz - hd + cr, -PI * 0.5],
		[hw - cr, cz + hd - cr, 0.0],
		[-hw + cr, cz + hd - cr, PI * 0.5],
		[-hw + cr, cz - hd + cr, PI]
	]
	for c: Array in corners:
		for i: int in range(per_corner + 1):
			var a: float = float(c[2]) + PI * 0.5 * float(i) / float(per_corner)
			out.append(Vector3(float(c[0]) + cos(a) * cr, y, float(c[1]) + sin(a) * cr))
	return out


static func _rrect_prism(k: MeshKit, w: float, d: float, y0: float, y1: float, r: float, pc: int, cz: float = 0.0, cap_t: bool = true, cap_b: bool = true) -> void:
	k.loft([_rrect_ring(w, d, y0, r, pc, cz), _rrect_ring(w, d, y1, r, pc, cz)], true, cap_b, cap_t, 0.45)


static func _department_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var w: float = 13.6
	var d: float = 13.2
	var cr: float = 2.65
	var g_h: float = 4.55
	var f_h: float = 3.35
	var floors: int = 4
	var roof_y: float = base_y + g_h + float(floors) * f_h  # 18.09m
	var pc: int = 6 if lod == 0 else (3 if lod == 1 else 2)
	var emp_stone := Color("#c4b69a")
	var emp_trim := Color("#7a5c34")
	var emp_dark := Color("#252a30")

	# 1) 깔끔한 화강암 백화점 보도 광장
	k.paint(B.GRANITE, 0.80, 0.0, 0.28)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 둥근 모서리 5층 본체 + 연속 유리 띠 + 1층 둥근 차양 + 옥상 로툰다 시계탑
		k.paint(emp_stone, 0.64, 0.0, 0.22)
		_rrect_prism(k, w, d, base_y, roof_y, cr, 2)
		B.set_glass(k, true, 0, 0.28)
		_rrect_prism(k, w + 0.12, d + 0.12, base_y + 0.6, base_y + g_h - 0.5, cr, 2, 0.0, false, false)
		for f: int in range(floors):
			var wy: float = base_y + g_h + float(f) * f_h + 0.95
			_rrect_prism(k, w + 0.10, d + 0.10, wy, wy + 1.65, cr, 2, 0.0, false, false)
		k.paint(emp_trim, 0.36, 0.72, 0.16)
		_rrect_prism(k, w + 1.35, d + 1.35, base_y + g_h - 0.35, base_y + g_h + 0.18, cr + 0.55, 2)
		# 옥상 둥근 파빌리온 + 돔
		k.paint(emp_stone, 0.62, 0.0, 0.20)
		_rrect_prism(k, 8.6, 8.2, roof_y, roof_y + 2.6, 1.8, 2)
		k.paint(COPPER_RICH, 0.44, 0.36, 0.22)
		k.cyl(2.2, 1.6, Vector3(0.0, roof_y + 3.4, -0.4), "y", 8)
		return k

	# 2) 1층 둥근 코너 대형 쇼윈도 아케이드 + 연속 감싸는 청동 캐노피 + 회전 유리 정문
	# 1층 화강암 걸레받이 + 내부 쇼윈도 유리 코어(야간 화려한 백화점 진열장 불빛!)
	k.paint(B.GRANITE_DARK, 0.72, 0.0, 0.26)
	_rrect_prism(k, w + 0.12, d + 0.12, base_y, base_y + 0.68, cr, pc)
	B.set_glass(k, true, 0, 0.34)
	_rrect_prism(k, w - 0.38, d - 0.38, base_y + 0.68, base_y + g_h, cr - 0.16, pc, 0.0, false, false)
	# 1층 외곽 화강암 기둥(직선부 배치, 둥근 코너는 탁 트인 곡면 쇼윈도 유지!)
	k.paint(emp_stone, 0.64, 0.0, 0.22)
	for sx: float in [-3.8, -1.8, 1.8, 3.8]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.56, g_h, 0.56), Vector3(sx, base_y + g_h * 0.5, sz * (d * 0.5 - 0.14)), 0.0)
	for sz: float in [-3.6, -1.2, 1.2, 3.6]:
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.56, g_h, 0.56), Vector3(sx * (w * 0.5 - 0.14), base_y + g_h * 0.5, sz), 0.0)
	# 1층 건물 전체 4면을 둥글게 감싸는 스트림라인 청동·유리 캐노피!
	k.paint(emp_trim, 0.34, 0.76, 0.14)
	_rrect_prism(k, w + 1.55, d + 1.55, base_y + g_h - 0.42, base_y + g_h + 0.14, cr + 0.68, pc)
	k.paint(GOLD_TRIM, 0.30, 0.84, 0.12)
	_rrect_prism(k, w + 1.66, d + 1.66, base_y + g_h - 0.16, base_y + g_h - 0.02, cr + 0.72, pc, 0.0, false, false)
	if lod == 0:
		# 캐노피 아래 따뜻한 쇼윈도 다운라이트 띠 + 정면 황동 회전 유리 출입구 + 코너 쇼윈도 진열대
		k.glow(Color("#ffe6aa"), 0.74, true)
		_rrect_prism(k, w + 0.75, d + 0.75, base_y + g_h - 0.48, base_y + g_h - 0.42, cr + 0.30, pc, 0.0, false, false)
		# 전면 중앙 황동 회전 출입구 프레임
		k.paint(GOLD_TRIM, 0.30, 0.82, 0.12)
		k.cyl(1.42, 3.05, Vector3(0.0, base_y + 1.525, -d * 0.5 + 0.12), "y", 14)
		B.set_glass(k, true, 0, 0.36)
		k.cyl(1.46, 2.55, Vector3(0.0, base_y + 1.48, -d * 0.5 + 0.12), "y", 14)
		# 캐노피 위 정면 중앙 백화점 황동 아치 사인 프레임(글자 대신 도형 문양)
		k.paint(emp_trim, 0.34, 0.78, 0.14)
		k.box(Vector3(4.6, 1.05, 0.24), Vector3(0.0, base_y + g_h + 0.66, -d * 0.5 - 0.65), 0.02)
		k.glow(Color("#fff0c6"), 0.82, true)
		k.box(Vector3(4.1, 0.68, 0.12), Vector3(0.0, base_y + g_h + 0.66, -d * 0.5 - 0.74), 0.0)
		k.paint(emp_dark, 0.40, 0.35, 0.12)
		for gi: int in range(-2, 3):
			k.box(Vector3(0.52, 0.28, 0.08), Vector3(float(gi) * 0.72, base_y + g_h + 0.66, -d * 0.5 - 0.80), 0.0)

	# 3) 2~5층 둥근 모서리 석회암·청동 연속 리본 파사드 (4개 층)
	# 내부 오목 유리 본체 (전체 유리 띠 코어 — 밤에 층별로 은은하게 점등!)
	for f: int in range(floors):
		var fy: float = base_y + g_h + float(f) * f_h
		# 층간 두꺼운 석회암 수평 띠 (스팬드럴)
		k.paint(emp_stone, 0.64, 0.0, 0.22)
		_rrect_prism(k, w, d, fy, fy + 1.15, cr, pc, 0.0, true, f == 0)
		# 수평 스트림라인 홈 띠 (스피드 라인 2줄, LOD 0)
		if lod == 0:
			k.paint(emp_stone.lightened(0.05), 0.58, 0.0, 0.18)
			_rrect_prism(k, w + 0.24, d + 0.24, fy + 0.18, fy + 0.34, cr + 0.10, pc, 0.0, false, false)
			_rrect_prism(k, w + 0.24, d + 0.24, fy + 0.86, fy + 1.02, cr + 0.10, pc, 0.0, false, false)
		# 오목 연속 곡면 유리창 띠 (층마다 65% 점등)
		var is_lit: bool = (f != 2)
		B.set_glass(k, is_lit, 0, 0.24)
		_rrect_prism(k, w - 0.34, d - 0.34, fy + 1.15, fy + f_h, cr - 0.15, pc, 0.0, false, false)
	# 최상부 스팬드럴 + 2단 둥근 처마 코니스
	k.paint(emp_stone, 0.62, 0.0, 0.20)
	_rrect_prism(k, w, d, roof_y - 0.55, roof_y, cr, pc, 0.0, true, false)
	_rrect_prism(k, w + 0.65, d + 0.65, roof_y, roof_y + 0.42, cr + 0.28, pc)
	k.paint(emp_stone.darkened(0.06), 0.66, 0.0, 0.24)
	_rrect_prism(k, w + 0.20, d + 0.20, roof_y + 0.42, roof_y + 1.15, cr + 0.08, pc)
	k.paint(B.ROOF_TAR, 0.86, 0.0, 0.38)
	_rrect_prism(k, w - 0.45, d - 0.45, roof_y + 0.42, roof_y + 0.60, cr - 0.20, pc)

	# 2~5층 외벽 수직 석재 기둥 & 둥근 모서리 청동 수직 멀리온 (깊은 입체감!)
	var upper_h: float = float(floors) * f_h
	var upper_cy: float = base_y + g_h + upper_h * 0.5
	k.paint(emp_stone.lightened(0.03), 0.62, 0.0, 0.20)
	for sx: float in [-3.8, -1.9, 0.0, 1.9, 3.8]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.46, upper_h, 0.44), Vector3(sx, upper_cy, sz * (d * 0.5 - 0.04)), 0.0)
	for sz: float in [-3.6, -1.8, 0.0, 1.8, 3.6]:
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.44, upper_h, 0.46), Vector3(sx * (w * 0.5 - 0.04), upper_cy, sz), 0.0)
	# 4개 둥근 모서리를 따라 세워진 청동 수직 창살 + 세로 장식 핀 (LOD 0)
	if lod == 0:
		k.paint(emp_trim, 0.34, 0.78, 0.14)
		var c_centers: Array = [
			[w * 0.5 - cr, -d * 0.5 + cr, -PI * 0.5],
			[w * 0.5 - cr, d * 0.5 - cr, 0.0],
			[-w * 0.5 + cr, d * 0.5 - cr, PI * 0.5],
			[-w * 0.5 + cr, -d * 0.5 + cr, PI]
		]
		for cc: Array in c_centers:
			for ci: int in range(1, 5):
				var a: float = float(cc[2]) + PI * 0.5 * float(ci) / 5.0
				var mx: float = float(cc[0]) + cos(a) * (cr - 0.08)
				var mz: float = float(cc[1]) + sin(a) * (cr - 0.08)
				k.cyl(0.085, upper_h, Vector3(mx, upper_cy, mz), "y", 6)
		# 전면 코너 강조용 황동 수직 장식 핀 2쌍 (정면 -Z 좌우 둥근 곡면 시작점)
		k.paint(GOLD_TRIM, 0.32, 0.80, 0.14)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.18, upper_h + 1.1, 0.32), Vector3(sx * (w * 0.5 - cr), upper_cy + 0.55, -d * 0.5 - 0.10), 0.0)

	# 4) 옥상 후퇴 6층 스카이 라운지(둥근 모서리 유리 온실) + 옥상 정원·시계 + 중앙 구리 돔 (높이 ~23.2m)
	var ph_y: float = roof_y + 1.15
	var ph_h: float = 2.65
	# 옥상 테라스 바닥(어두운 루프 데크가 1.15m 파라펫 위로 살짝 안쪽에 노출되게!)
	k.paint(B.ROOF_TAR, 0.86, 0.0, 0.38)
	_rrect_prism(k, w - 0.9, d - 0.9, roof_y + 1.14, roof_y + 1.24, cr - 0.35, pc)
	k.paint(emp_stone, 0.64, 0.0, 0.22)
	_rrect_prism(k, 8.8, 8.2, ph_y, ph_y + 0.72, 1.85, pc)
	B.set_glass(k, true, 0, 0.28)
	_rrect_prism(k, 8.5, 7.9, ph_y + 0.72, ph_y + ph_h - 0.38, 1.75, pc, 0.0, false, false)
	k.paint(emp_stone, 0.62, 0.0, 0.20)
	_rrect_prism(k, 9.1, 8.5, ph_y + ph_h - 0.38, ph_y + ph_h + 0.18, 1.95, pc)
	# LOD 0 정밀 백화점 디테일: 2~5층 창틀 멀리온, 옥상 테라스 조경 관목·난간, 정면 백화점 시계, 1층 가로등
	if lod == 0:
		# 2~5층 직선부 창문 내부 얇은 청동 세로·가로 멀리온 (모든 4면 백화점 디테일 밀도 상승!)
		k.paint(emp_trim, 0.34, 0.76, 0.14)
		for f: int in range(floors):
			var my: float = base_y + g_h + float(f) * f_h + 2.25
			for sx: float in [-2.85, -0.95, 0.95, 2.85]:
				for sz: float in [-1.0, 1.0]:
					k.box(Vector3(0.06, 2.15, 0.08), Vector3(sx, my, sz * (d * 0.5 - 0.14)), 0.0)
					k.box(Vector3(1.55, 0.06, 0.08), Vector3(sx, my + 0.32, sz * (d * 0.5 - 0.14)), 0.0)
			for sz: float in [-2.7, -0.9, 0.9, 2.7]:
				for sx: float in [-1.0, 1.0]:
					k.box(Vector3(0.08, 2.15, 0.06), Vector3(sx * (w * 0.5 - 0.14), my, sz), 0.0)
					k.box(Vector3(0.08, 0.06, 1.45), Vector3(sx * (w * 0.5 - 0.14), my + 0.32, sz), 0.0)
		# 옥상 스카이 라운지 수직 청동 멀리온 16개
		var ph_ring: Array = _rrect_ring(8.58, 7.98, ph_y + 1.50, 1.78, 3)
		for pt: Vector3 in ph_ring:
			k.cyl(0.055, ph_h - 1.0, pt, "y", 6)
		# 옥상 테라스 4코너 화단 + 관목 (도심 백화점 옥상 정원!)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var px_g: float = sx * 4.85
				var pz_g: float = sz * 4.65
				k.paint(emp_stone, 0.66, 0.0, 0.22)
				k.cyl(0.68, 0.56, Vector3(px_g, ph_y + 0.30, pz_g), "y", 10)
				B.bush(k, Vector3(px_g, ph_y + 0.58, pz_g), 0.62, 7900 + int(sx * 7 + sz * 3), B.FOLIAGE_B)
		# 옥상 파라펫 위 정면 중앙 대형 백화점 시계
		_clock_face(k, Vector3(0.0, ph_y + 0.72, -d * 0.5 + 0.05), 0.85, "z", -1.0, GOLD_TRIM)
		# 정면 코너 외곽 빈티지 청동 가로등 2개 + 1층 전면 황동 진열창 기둥 장식
		B.lamp_1950_unit(k, Vector3(-6.75, base_y, -6.75), 0.0, 4.3)
		B.lamp_1950_unit(k, Vector3(6.75, base_y, -6.75), 0.0, 4.3)
	# 중앙 원형 옥상 파빌리온 돔 (백화점의 고급스러운 왕관 실루엣!)
	var dom_y: float = ph_y + ph_h + 0.18
	k.paint(emp_stone, 0.62, 0.0, 0.20)
	k.cyl(2.15, 0.85, Vector3(0.0, dom_y + 0.425, -0.4), "y", 16 if lod == 0 else 8)
	k.glow(Color("#ffe2a0"), 0.55, true)
	k.cyl(2.18, 0.26, Vector3(0.0, dom_y + 0.52, -0.4), "y", 16 if lod == 0 else 8)
	k.paint(COPPER_RICH, 0.44, 0.36, 0.22)
	k.lathe([[0.0, 2.25], [0.7, 2.02], [1.4, 1.38], [1.85, 0.52], [2.05, 0.08]], Vector3(0.0, dom_y + 0.85, -0.4), "y", 16 if lod == 0 else 8, 0.8)
	if lod == 0:
		# 구리 돔 위 8개 황동 리브
		k.paint(GOLD_TRIM, 0.32, 0.80, 0.14)
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.tube([
				Vector3(cos(a) * 2.28, dom_y + 0.85, -0.4 + sin(a) * 2.28),
				Vector3(cos(a) * 1.44, dom_y + 2.25, -0.4 + sin(a) * 1.44),
				Vector3(0.0, dom_y + 2.90, -0.4)
			], 0.055, 5)
	k.brass()
	k.cyl(0.055, 2.2, Vector3(0.0, dom_y + 3.85, -0.4), "y", 6)
	k.paint(RED_FIRE, 0.72, 0.0, 0.12)
	k.box(Vector3(1.25, 0.68, 0.05), Vector3(0.65, dom_y + 4.55, -0.4), 0.0)
	return k


# ==============================================================================
# 10. tv_tower_a: 높이 90m 방송탑 — 3각 부벽 기단, 전망대 포드, 마이크로파 안테나, 적백 송신탑
#     터: 16x16m 안 (15.4x15.4m), 앞 -Z, 정확히 높이 90.0m
# ==============================================================================
static func _tv_tower_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var tower_white := Color("#cfd3d6")
	var tower_conc := Color("#a8aeb3")
	var tower_dark := Color("#2a3138")
	var av_red := Color("#c82b24")
	var av_white := Color("#e4e7ea")
	var seg: int = 24 if lod == 0 else (12 if lod == 1 else 8)

	# 1) 방송탑 광장 포장 (15.4m x 15.4m)
	k.paint(B.GRANITE, 0.80, 0.0, 0.26)
	k.box(Vector3(15.4, base_y, 15.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (600 삼각형 이하, 정확히 90m 높이 유지)
	if lod == 2:
		k.paint(tower_conc, 0.72, 0.0, 0.22)
		k.cyl(6.2, 4.4, Vector3(0.0, base_y + 2.2, 0.0), "y", 8)
		# 테이퍼 콘크리트 샤프트 (y: 4..53m)
		k.lathe([[4.0, 3.6], [20.0, 2.8], [53.0, 2.1]], Vector3.ZERO, "y", 8, 0.7)
		# 전망대 포드 (y: 52..65m)
		k.paint(tower_white, 0.40, 0.25, 0.12)
		k.lathe([[51.5, 2.1], [55.2, 7.2], [59.8, 7.6], [64.2, 6.0], [66.8, 2.4]], Vector3.ZERO, "y", 10, 0.5)
		B.set_glass(k, true, 1, 0.30)
		k.cyl(7.55, 3.4, Vector3(0.0, 57.6, 0.0), "y", 10)
		# 적백 송신 마스트 (y: 66.8 .. 90.0m)
		k.paint(av_red, 0.38, 0.25, 0.10)
		k.cone(1.15, 0.65, 11.5, Vector3(0.0, 72.5, 0.0), "y", 6)
		k.paint(av_white, 0.36, 0.25, 0.10)
		k.cone(0.65, 0.18, 11.5, Vector3(0.0, 84.0, 0.0), "y", 6)
		k.glow(Color("#ff2820"), 0.94, true)
		k.ball(0.45, Vector3(0.0, 89.55, 0.0), 6)
		return k

	# 2) 지상 방문객 원형 유리 로비 파빌리온 (y: 0.14 .. 4.9m) + 전면(-Z) 출입 캐노피
	k.paint(tower_conc, 0.74, 0.0, 0.24)
	k.cyl(6.55, 0.65, Vector3(0.0, base_y + 0.325, 0.0), "y", seg)
	B.set_glass(k, true, 1, 0.28)
	k.cyl(5.95, 3.65, Vector3(0.0, base_y + 0.65 + 1.825, 0.0), "y", seg)
	k.paint(tower_white, 0.42, 0.28, 0.14)
	k.cyl(6.45, 0.68, Vector3(0.0, base_y + 4.62, 0.0), "y", seg)
	# 전면 진입 캐노피(-Z)
	k.paint(tower_dark, 0.36, 0.72, 0.16)
	k.box(Vector3(4.6, 0.28, 2.2), Vector3(0.0, base_y + 3.65, -6.45), 0.0)
	if lod == 0:
		k.glow(Color("#e8f6ff"), 0.72, true)
		k.box(Vector3(3.8, 0.06, 1.4), Vector3(0.0, base_y + 3.48, -6.45), 0.0)
		# 지상 파빌리온 유리 수직 멀리온 16개
		k.paint(tower_dark, 0.34, 0.78, 0.14)
		for i: int in range(16):
			var a: float = TAU * float(i) / 16.0
			k.box(Vector3(0.09, 3.65, 0.14), Vector3(cos(a) * 6.02, base_y + 2.48, sin(a) * 6.02), 0.0)

	# 3) 3각 대칭 경사 콘크리트 버트레스(Tripod Buttresses, y: 0.14 .. 24.5m) + 슬림 콘크리트 샤프트(y: 4.5 .. 52.5m)
	k.paint(tower_conc, 0.72, 0.0, 0.24)
	k.lathe([
		[4.5, 3.35], [16.0, 2.85], [32.0, 2.42], [48.0, 2.15], [52.5, 2.10]
	], Vector3.ZERO, "y", seg, 0.8)
	# 3개 거대 경사 부벽 다리 (120도 간격, 전면 -Z를 비워 입구 확보!)
	for bi: int in range(3):
		var a: float = PI * 0.5 + float(bi) * (TAU / 3.0)  # +Z, -X-Z, +X-Z
		var bx0: float = cos(a) * 6.65
		var bz0: float = sin(a) * 6.65
		var bx1: float = cos(a) * 2.45
		var bz1: float = sin(a) * 2.45
		var butt_rings: Array = []
		var steps_b: int = 8 if lod == 0 else 4
		for s: int in range(steps_b + 1):
			var t: float = float(s) / float(steps_b)
			var y: float = lerpf(base_y, 24.5, t)
			var rad: float = lerpf(6.55, 2.35, pow(t, 0.78))
			var th: float = lerpf(0.75, 0.38, t)
			var dp: float = lerpf(1.45, 0.62, t)
			var dir := Vector3(cos(a), 0.0, sin(a))
			var tan_v := Vector3(-sin(a), 0.0, cos(a))
			var c := dir * rad + Vector3(0.0, y, 0.0)
			butt_rings.append([
				c + dir * dp * 0.5 + tan_v * th * 0.5,
				c + dir * dp * 0.5 - tan_v * th * 0.5,
				c - dir * dp * 0.5 - tan_v * th * 0.5,
				c - dir * dp * 0.5 + tan_v * th * 0.5
			])
		k.paint(tower_white, 0.64, 0.0, 0.20)
		k.loft(butt_rings, true, true, true, 0.4)
		if lod == 0:
			# 부벽과 샤프트를 묶는 수평 강철 링 보
			k.paint(tower_dark, 0.40, 0.70, 0.18)
			k.tube([Vector3(bx0 * 0.80, 9.5, bz0 * 0.80), Vector3(bx1, 9.5, bz1)], 0.16, 6)
			k.tube([Vector3(bx0 * 0.62, 16.5, bz0 * 0.62), Vector3(bx1, 16.5, bz1)], 0.14, 6)
	# 전면(-Z) 파노라마 유리 엘리베이터 샤프트 (야간 수직 빛줄기!)
	k.paint(tower_dark, 0.36, 0.76, 0.16)
	k.box(Vector3(1.55, 47.0, 1.05), Vector3(0.0, 28.5, -2.55), 0.0)
	B.set_glass(k, true, 1, 0.26)
	k.box(Vector3(1.15, 46.2, 0.25), Vector3(0.0, 28.5, -3.02), 0.0)
	if lod == 0:
		# 샤프트 외벽 6개 수직 리브 + 수평 야간 경관 조명 링 3단
		k.paint(tower_white, 0.58, 0.10, 0.18)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0 + PI / 6.0
			k.tube([
				Vector3(cos(a) * 3.15, 6.0, sin(a) * 3.15),
				Vector3(cos(a) * 2.52, 28.0, sin(a) * 2.52),
				Vector3(cos(a) * 2.18, 51.8, sin(a) * 2.18)
			], 0.14, 5)
		k.glow(NEON_CYAN, 0.68, true)
		for ly: float in [24.5, 36.0, 47.5]:
			var lr: float = lerpf(2.8, 2.2, (ly - 20.0) / 32.0)
			k.cyl(lr, 0.22, Vector3(0.0, ly, 0.0), "y", 18)

	# 4) 상부 다층 전망대·방송 포드 (Observation & Restaurant Pod, y: 51.8 .. 66.8m)
	# 하부 역원뿔 콘크리트 지지 쉘 (y: 51.8 .. 55.6, r: 2.15 -> 7.15m)
	k.paint(tower_white, 0.42, 0.26, 0.14)
	k.lathe([
		[51.5, 2.18], [52.8, 3.45], [54.2, 5.45], [55.4, 7.15], [55.8, 7.35]
	], Vector3.ZERO, "y", seg, 0.6)
	# 1단: 360도 파노라마 경사 유리 전망층 (y: 55.8 .. 59.6, r: 7.25 -> 7.65m)
	B.set_glass(k, true, 1, 0.32)
	k.lathe([[55.8, 7.18], [59.6, 7.55]], Vector3.ZERO, "y", seg, 0.6)
	# 전망층 상·하부 알루미늄 띠 + 야간 시안 LED 액센트 링
	k.paint(tower_white, 0.34, 0.45, 0.12)
	k.cyl(7.68, 0.62, Vector3(0.0, 59.85, 0.0), "y", seg)
	k.glow(NEON_CYAN, 0.78, true)
	k.cyl(7.74, 0.18, Vector3(0.0, 59.85, 0.0), "y", seg)
	# 2단: 회전 레스토랑·방송 스튜디오 층 (y: 60.2 .. 63.6, r: 6.15m)
	B.set_glass(k, true, 0, 0.32)
	k.cyl(6.05, 3.25, Vector3(0.0, 61.8, 0.0), "y", seg)
	k.paint(tower_white, 0.36, 0.42, 0.12)
	k.lathe([[63.4, 6.28], [64.6, 5.75], [65.8, 3.95], [66.8, 2.45]], Vector3.ZERO, "y", seg, 0.6)
	# LOD 0 정밀 포드 디테일: 경사 유리 멀리온 24개 + 하부 구조 리브 12개 + 야외 전망 난간 + 마이크로파 접시 6개!
	if lod == 0:
		k.paint(tower_dark, 0.34, 0.80, 0.14)
		for i: int in range(24):
			var a: float = TAU * float(i) / 24.0
			k.tube([
				Vector3(cos(a) * 7.22, 55.8, sin(a) * 7.22),
				Vector3(cos(a) * 7.60, 59.6, sin(a) * 7.60)
			], 0.065, 4)
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			# 하부 역원뿔 지지 리브
			k.paint(tower_conc, 0.62, 0.10, 0.18)
			k.tube([
				Vector3(cos(a) * 2.25, 51.6, sin(a) * 2.25),
				Vector3(cos(a) * 5.55, 54.2, sin(a) * 5.55),
				Vector3(cos(a) * 7.35, 55.7, sin(a) * 7.35)
			], 0.13, 5)
			# 2단 유리 수직 멀리온 + 야외 난간 기둥
			k.paint(tower_dark, 0.34, 0.78, 0.14)
			k.box(Vector3(0.08, 3.25, 0.12), Vector3(cos(a) * 6.12, 61.8, sin(a) * 6.12), 0.0)
			k.cyl(0.04, 1.05, Vector3(cos(a) * 7.45, 60.65, sin(a) * 7.45), "y", 5)
		k.bright_steel()
		# 전망대 2단 외곽 원형 난간 링
		var rail_pts: Array = []
		for i: int in range(25):
			var a: float = TAU * float(i) / 24.0
			rail_pts.append(Vector3(cos(a) * 7.45, 61.18, sin(a) * 7.45))
		k.tube(rail_pts, 0.045, 5)

	# 5) 방송 통신 장비 데크(y: 66.8 .. 70.5m) — 원형 철제 발코니 2단 + 파라볼라 마이크로파 접시 6개!
	k.paint(tower_dark, 0.42, 0.72, 0.20)
	k.cyl(3.85, 0.28, Vector3(0.0, 67.2, 0.0), "y", 16 if lod == 0 else 8)
	k.cyl(2.85, 0.24, Vector3(0.0, 70.2, 0.0), "y", 16 if lod == 0 else 8)
	if lod == 0:
		# 6개 파라볼라 마이크로파 송신 접시 안테나 (lathe 접시!)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0
			var dk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 3.75, 68.1, sin(a) * 3.75))
			k.paint(av_white, 0.36, 0.35, 0.10)
			k.lathe([[0.0, 0.12], [0.22, 0.65], [0.38, 0.85]], Vector3.ZERO, "x", 10, 0.7)
			k.paint(tower_dark, 0.40, 0.75, 0.16)
			k.cyl(0.06, 0.55, Vector3(0.28, 0.0, 0.0), "x", 6)
			k.xf = dk
		# 2단 발코니 지지 스트럿 6개
		k.paint(tower_dark, 0.42, 0.72, 0.20)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0 + PI / 6.0
			k.tube([Vector3(cos(a) * 2.2, 65.8, sin(a) * 2.2), Vector3(cos(a) * 3.6, 67.2, sin(a) * 3.6)], 0.08, 4)

	# 6) 높이 90.0m 적백 방송 안테나 마스트 (y: 66.8 .. 90.0m) + 붉은 항공 장애등 + 지상 조경!
	var seg_m: int = 12 if lod == 0 else 6
	var bands: Array = [
		[66.8, 71.2, 1.45, 1.12, true],
		[71.2, 75.6, 1.12, 0.84, false],
		[75.6, 80.0, 0.84, 0.58, true],
		[80.0, 84.4, 0.58, 0.36, false],
		[84.4, 88.2, 0.36, 0.18, true],
		[88.2, 89.6, 0.18, 0.08, false]
	]
	for b: Array in bands:
		k.paint(av_red if bool(b[4]) else av_white, 0.36, 0.32, 0.10)
		k.lathe([[float(b[0]), float(b[2])], [float(b[1]), float(b[3])]], Vector3.ZERO, "y", seg_m, 0.7)
	if lod == 0:
		# 마스트 측면 TV/FM 다이폴 송신 패널 어레이 (3단 x 4면) + 상단 발코니 난간
		k.paint(av_white, 0.36, 0.45, 0.10)
		for py: float in [73.4, 77.8, 82.2]:
			var pr: float = lerpf(1.05, 0.52, (py - 72.0) / 12.0)
			for i: int in range(4):
				var a: float = float(i) * PI * 0.5
				k.box(Vector3(0.24, 2.2, 0.14) if i % 2 == 0 else Vector3(0.14, 2.2, 0.24), Vector3(cos(a) * pr, py, sin(a) * pr), 0.0)
		# 방송탑 지상 광장 조경수 2그루 + 현대 가로등 4개 (16x16 터 안, LOD 0 밀도 보강!)
		B.tree_organic(k, Vector3(-5.8, base_y, -5.6), 4.8, 1.35, 8011, B.FOLIAGE_A, B.FOLIAGE_B)
		B.tree_organic(k, Vector3(5.8, base_y, -5.6), 4.6, 1.30, 8012, B.FOLIAGE_B, B.FOLIAGE_A)
		B.lamp_2000_unit(k, Vector3(-3.4, base_y, -6.4), PI, 4.8)
		B.lamp_2000_unit(k, Vector3(3.4, base_y, -6.4), PI, 4.8)
		B.lamp_2000_unit(k, Vector3(-5.8, base_y, 5.8), 0.0, 4.8)
		B.lamp_2000_unit(k, Vector3(5.8, base_y, 5.8), 0.0, 4.8)
	# 항공 장애등 (y = 70.5m 둘레 4개, 최정상 y = 89.72m -> 꼭대기 정확히 90.0m!)
	k.glow(Color("#ff241c"), 0.96, true)
	for i: int in range(4):
		var a: float = float(i) * PI * 0.5
		k.ball(0.22, Vector3(cos(a) * 2.85, 70.55, sin(a) * 2.85), 6)
	k.ball(0.28, Vector3(0.0, 89.72, 0.0), 8 if lod == 0 else 6)
	return k


# ==============================================================================
# 11. ferris_a: 높이 45m 대관람차 (바퀴는 고정) — 쌍둥이 A자 철골 지지대와 16개 관람차 캐빈
#     지상 기단·탑승장·A자 다리는 16x16m 터 안(15.4x14.0m), 바퀴 지름 38m, 정확히 높이 45.0m
# ==============================================================================
static func _ferris_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var hub_y: float = 25.32
	var r_out: float = 19.0   # 림 최상단 y = 44.32m (+ 림 장식등 y=45.00m 정확히 밀착!)
	var r_in: float = 17.5
	var rim_z: float = 1.35   # 바퀴 앞뒤 폭 2.7m (z: -1.35 .. +1.35)
	var wheel_white := Color("#d4d8dc")
	var wheel_teal := Color("#236675")
	var wheel_gold := Color("#d4a43b")
	var cabin_cols: Array = [Color("#c6342c"), Color("#286b8a"), Color("#d69a28"), Color("#2f7a54")]

	# 1) 지상 광장 & 고가 탑승 데크 (15.4m x 14.0m — 지상 풋프린트 16x16 터 엄수!)
	k.paint(B.GRANITE, 0.80, 0.0, 0.28)
	k.box(Vector3(15.4, base_y, 14.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 탑승 플랫폼 (y: 0.14 .. 2.75m, 최저 캐빈 바닥 y=3.1m 바로 아래!)
	var plat_y: float = 2.75
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.24)
	k.box(Vector3(10.8, plat_y - base_y, 5.4), Vector3(0.0, base_y + (plat_y - base_y) * 0.5, 0.0), 0.0)
	# 앞쪽(-Z) 작은 매표소 키오스크 + 탑승 계단 (좌우 x=±6.2)
	k.paint(wheel_teal, 0.42, 0.20, 0.16)
	k.box(Vector3(3.2, 2.55, 2.1), Vector3(0.0, base_y + 1.275, -4.6), 0.0)
	B.set_glass(k, true, 0, 0.32)
	k.box(Vector3(2.6, 1.15, 0.12), Vector3(0.0, base_y + 1.55, -5.66), 0.0)
	k.paint(wheel_gold, 0.34, 0.72, 0.14)
	k.box(Vector3(3.6, 0.26, 2.5), Vector3(0.0, base_y + 2.66, -4.6), 0.0)
	# 4개 A-프레임 강철 기둥 기초 석조 받침대 (x=±5.8, z=±4.4 -> 16x16 안!)
	k.paint(B.CONC_RAW, 0.80, 0.0, 0.30)
	for sx: float in [-5.8, 5.8]:
		for sz: float in [-4.4, 4.4]:
			k.box(Vector3(1.85, 1.35, 1.85), Vector3(sx, base_y + 0.675, sz), 0.0)

	# 2) 거대 쌍둥이 A-프레임 강철 지지 다리 (기초 -> 중앙 허브 y=25.0m, z=±2.35m)
	var leg_seg: int = 10 if lod == 0 else (6 if lod == 1 else 5)
	k.paint(wheel_white, 0.36, 0.72, 0.14)
	for sz: float in [-1.0, 1.0]:
		var hz: float = sz * 2.35
		for sx: float in [-1.0, 1.0]:
			k.tube([Vector3(sx * 5.8, base_y + 1.2, sz * 4.4), Vector3(sx * 0.55, hub_y, hz)], 0.44, leg_seg)
		# A-프레임 가로 보강보 2단 (y=11m, y=18.5m)
		var t1: float = (11.0 - 1.34) / (hub_y - 1.34)
		var x1: float = lerpf(5.8, 0.55, t1)
		var z1: float = lerpf(4.4, 2.35, t1)
		k.tube([Vector3(-x1, 11.0, sz * z1), Vector3(x1, 11.0, sz * z1)], 0.24, 6 if lod == 0 else 4)
		if lod < 2:
			var t2: float = (18.5 - 1.34) / (hub_y - 1.34)
			var x2: float = lerpf(5.8, 0.55, t2)
			var z2: float = lerpf(4.4, 2.35, t2)
			k.tube([Vector3(-x2, 18.5, sz * z2), Vector3(x2, 18.5, sz * z2)], 0.20, 6 if lod == 0 else 4)
	# 중앙 거대 강철 구동 축(Hub Axle) & 발광 중앙 장식 별 링
	k.paint(wheel_teal, 0.34, 0.75, 0.14)
	k.cyl(1.45, 5.4, Vector3(0.0, hub_y, 0.0), "z", 16 if lod == 0 else 8)
	k.paint(wheel_gold, 0.30, 0.82, 0.12)
	k.cyl(1.85, 0.55, Vector3(0.0, hub_y, -2.55), "z", 16 if lod == 0 else 8)
	k.cyl(1.85, 0.55, Vector3(0.0, hub_y, 2.55), "z", 16 if lod == 0 else 8)
	k.glow(NEON_GOLD, 0.84, true)
	k.cyl(1.20, 5.75, Vector3(0.0, hub_y, 0.0), "z", 14 if lod == 0 else 6)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 바퀴 링 16각 + 주요 살대 8개 + 8개 캐빈 덩어리
		var rim_pts2: Array = []
		for i: int in range(17):
			var a: float = TAU * float(i) / 16.0
			rim_pts2.append(Vector3(cos(a) * r_out, hub_y + sin(a) * r_out, 0.0))
		k.paint(wheel_white, 0.36, 0.72, 0.14)
		k.tube(rim_pts2, 0.65, 4)
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0
			k.tube([Vector3(0.0, hub_y, 0.0), Vector3(cos(a) * r_out, hub_y + sin(a) * r_out, 0.0)], 0.22, 3)
			var cx: float = cos(a) * r_out
			var cy: float = hub_y + sin(a) * r_out - 1.4
			k.paint(cabin_cols[i % 4], 0.42, 0.25, 0.12)
			k.box(Vector3(2.1, 2.3, 2.0), Vector3(cx, cy, 0.0), 0.0)
		return k

	# 3) 대관람차 거대 원형 강철 트러스 림 (외륜 r_out=19.0m, 내륜 r_in=17.5m, 앞뒤 z=±1.35m)
	var n_ring: int = 32 if lod == 0 else 16
	var r_tube_n: int = 6 if lod == 0 else 4
	k.paint(wheel_white, 0.34, 0.76, 0.12)
	for sz: float in [-1.0, 1.0]:
		var pts_out: Array = []
		var pts_in: Array = []
		for i: int in range(n_ring + 1):
			var a: float = TAU * float(i) / float(n_ring)
			pts_out.append(Vector3(cos(a) * r_out, hub_y + sin(a) * r_out, sz * rim_z))
			pts_in.append(Vector3(cos(a) * r_in, hub_y + sin(a) * r_in, sz * rim_z))
		k.tube(pts_out, 0.24, r_tube_n)
		k.tube(pts_in, 0.20, r_tube_n)
	# 중앙 내측 보조 원형 트러스 링 (r = 9.5m)
	if lod == 0:
		k.paint(wheel_teal, 0.36, 0.74, 0.14)
		for sz: float in [-1.0, 1.0]:
			var pts_mid: Array = []
			for i: int in range(25):
				var a: float = TAU * float(i) / 24.0
				pts_mid.append(Vector3(cos(a) * 9.6, hub_y + sin(a) * 9.6, sz * (rim_z * 0.92)))
			k.tube(pts_mid, 0.14, 5)

	# 4) 16쌍 방사형 인장 강철 스포크 + 외륜 지그재그 트러스 + 야간 림 발광 전구 (LOD 0)
	var n_spokes: int = 16 if lod == 0 else 8
	for i: int in range(n_spokes):
		var a: float = TAU * float(i) / float(n_spokes)
		var a_next: float = TAU * float(i + 1) / float(n_spokes)
		var ox: float = cos(a) * r_out
		var oy: float = hub_y + sin(a) * r_out
		var ix: float = cos(a) * r_in
		var iy: float = hub_y + sin(a) * r_in
		k.paint(wheel_white, 0.34, 0.78, 0.12)
		for sz: float in [-1.0, 1.0]:
			# 허브 -> 외륜 방사 스포크
			k.tube([Vector3(0.0, hub_y, sz * 1.1), Vector3(ox, oy, sz * rim_z)], 0.11, 5 if lod == 0 else 3)
			if lod == 0:
				# 외륜-내륜 지그재그 대각 트러스
				var nx: float = cos(a_next) * r_out
				var ny: float = hub_y + sin(a_next) * r_out
				k.tube([Vector3(ix, iy, sz * rim_z), Vector3(nx, ny, sz * rim_z)], 0.075, 4)
		# 앞뒤 림을 잇는 가로 축 핀 (캐빈이 매달리는 지점!)
		k.paint(wheel_gold, 0.32, 0.80, 0.12)
		k.tube([Vector3(ox, oy, -rim_z - 0.15), Vector3(ox, oy, rim_z + 0.15)], 0.11, 6 if lod == 0 else 4)
		if lod == 0:
			# 바퀴 외곽 장식 전구 (앞뒤 림을 잇는 황금 스템 위에 밀착 — 떠 있는 부품 0! 꼭대기 45.0m!)
			var a_mid: float = (a + a_next) * 0.5
			k.paint(wheel_gold, 0.32, 0.80, 0.12)
			k.tube([Vector3(ox, oy, 0.0), Vector3(cos(a) * (r_out + 0.42), hub_y + sin(a) * (r_out + 0.42), 0.0)], 0.055, 4)
			k.glow(NEON_GOLD if i % 2 == 0 else NEON_CYAN, 0.84, true)
			k.ball(0.26, Vector3(cos(a) * (r_out + 0.42), hub_y + sin(a) * (r_out + 0.42), 0.0), 6)
			k.glow(NEON_CORAL if i % 2 == 0 else NEON_GOLD, 0.80, true)
			for sz_b: float in [-rim_z, rim_z]:
				k.ball(0.20, Vector3(cos(a_mid) * (r_out + 0.22), hub_y + sin(a_mid) * (r_out + 0.22), sz_b), 6)

	# 5) 16개 관람차 캐빈(Gondola Cabins — 중력 방향으로 늘 수직 매달림, 유리 + 축제색 하부 + 야간 실내등!)
	var n_cab: int = 16 if lod == 0 else 8
	for i: int in range(n_cab):
		var a: float = TAU * float(i) / float(n_cab)
		var px: float = cos(a) * r_out
		var py: float = hub_y + sin(a) * r_out
		var c_col: Color = cabin_cols[i % 4]
		# 매달림 행거 바 (축에서 캐빈 지붕까지)
		k.paint(wheel_white, 0.36, 0.76, 0.14)
		k.cyl(0.06, 0.55, Vector3(px, py - 0.28, 0.0), "y", 5)
		# 캐빈 본체 (폭 2.1m, 높이 2.15m, 깊이 1.85m, 중심 py - 1.55m -> 최저 캐빈 바닥 y=3.37m!)
		var cy: float = py - 1.55
		# 캐빈 지붕 캡
		k.paint(wheel_white, 0.34, 0.35, 0.10)
		k.box(Vector3(2.15, 0.28, 1.92), Vector3(px, cy + 0.96, 0.0), 0.04 if lod == 0 else 0.0)
		# 파노라마 유리창 구간 (밤에 따뜻한 관람객 실내등 발광!)
		B.set_glass(k, true, 0, 0.30)
		k.box(Vector3(1.96, 1.02, 1.76), Vector3(px, cy + 0.30, 0.0), 0.0)
		# 축제 컬러 하부 껍데기
		k.paint(c_col, 0.34, 0.28, 0.10)
		k.box(Vector3(2.12, 0.86, 1.88), Vector3(px, cy - 0.62, 0.0), 0.05 if lod == 0 else 0.0)
		if lod == 0:
			# 캐빈 4모서리 기둥 프레임
			k.paint(wheel_white, 0.34, 0.55, 0.12)
			for cx_s: float in [-0.96, 0.96]:
				for cz_s: float in [-0.86, 0.86]:
					k.box(Vector3(0.08, 1.04, 0.08), Vector3(px + cx_s, cy + 0.30, cz_s), 0.0)

	# 6) 탑승장 양쪽 계단 + 안전 난간 + 광장 가로등 2개 (LOD 0)
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			# 계단 (x = ±5.4 .. ±7.2)
			k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.26)
			for st: int in range(6):
				var sh: float = (plat_y - base_y) * (1.0 - float(st) / 6.0)
				k.box(Vector3(0.32, sh, 2.2), Vector3(sx * (5.55 + float(st) * 0.30), base_y + sh * 0.5, -1.2), 0.0)
			# 플랫폼 안전 난간
			k.paint(wheel_teal, 0.36, 0.72, 0.14)
			k.tube([Vector3(sx * 5.2, plat_y + 1.0, -2.55), Vector3(sx * 5.2, plat_y + 1.0, 2.55)], 0.045, 5)
		k.tube([Vector3(-5.2, plat_y + 1.0, -2.55), Vector3(5.2, plat_y + 1.0, -2.55)], 0.045, 5)
		k.tube([Vector3(-5.2, plat_y + 1.0, 2.55), Vector3(5.2, plat_y + 1.0, 2.55)], 0.045, 5)
		# 전면 코너 2000년대 광장 가로등 2개
		B.lamp_2000_unit(k, Vector3(-6.4, base_y, -6.2), 0.0, 5.2)
		B.lamp_2000_unit(k, Vector3(6.4, base_y, -6.2), 0.0, 5.2)
	return k


# ==============================================================================
# 12. stadium_a: 터 두 칸 32x32 경기장 — 잔디 구장, 다단 관중석, 곡선 지붕, 4개 대형 조명탑
#     터: 32x32m 안 (31.2x31.2m), 앞 -Z, 높이 ~25.5m (LOD 0 최대 28,000 삼각형)
# ==============================================================================
static func _stadium_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var conc_st := Color("#b8b5ad")
	var conc_dark := Color("#6a6c6f")
	var roof_white := Color("#d2d6da")
	var steel_mast := Color("#46505a")
	var pc: int = 5 if lod == 0 else (3 if lod == 1 else 2)

	# 1) 32x32m 경기장 광장 (31.2m x 31.2m)
	k.paint(B.CONC_MID, 0.84, 0.0, 0.28)
	k.box(Vector3(31.2, base_y, 31.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# 2) 중앙 잔디 구장 (x: -9.0..+9.0 = 18.0m, z: -6.2..+6.2 = 12.4m) + 잔디 줄무늬 + 흰 라인 + 골대 2개!
	var pitch_y: float = base_y + 0.08
	k.paint(PITCH_GREEN, 0.90, 0.0, 0.12)
	k.box(Vector3(18.6, 0.16, 13.0), Vector3(0.0, base_y + 0.08, 0.0), 0.0)
	# 잔디 예초 줄무늬 (9칸 교차)
	var n_stripes: int = 9 if lod < 2 else 5
	var sw: float = 16.2 / float(n_stripes)
	for si: int in range(n_stripes):
		if si % 2 == 1:
			k.paint(PITCH_STRIPE, 0.90, 0.0, 0.10)
			k.box(Vector3(sw, 0.04, 10.8), Vector3(-8.1 + (float(si) + 0.5) * sw, pitch_y + 0.08, 0.0), 0.0)
	# 경기장 흰색 라인 (터치라인, 하프라인, 페널티 박스, 센터 서클)
	var ly: float = pitch_y + 0.12
	k.paint(Color("#eef2f4"), 0.55, 0.0, 0.06)
	k.box(Vector3(16.0, 0.03, 0.16), Vector3(0.0, ly, -5.2), 0.0)
	k.box(Vector3(16.0, 0.03, 0.16), Vector3(0.0, ly, 5.2), 0.0)
	k.box(Vector3(0.16, 0.03, 10.56), Vector3(-8.0, ly, 0.0), 0.0)
	k.box(Vector3(0.16, 0.03, 10.56), Vector3(8.0, ly, 0.0), 0.0)
	k.box(Vector3(0.16, 0.03, 10.4), Vector3(0.0, ly, 0.0), 0.0)
	if lod < 2:
		# 양쪽 페널티 박스 + 중앙 센터 서클
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, 0.03, 5.2), Vector3(sx * 5.6, ly, 0.0), 0.0)
			k.box(Vector3(2.4, 0.03, 0.14), Vector3(sx * 6.8, ly, -2.6), 0.0)
			k.box(Vector3(2.4, 0.03, 0.14), Vector3(sx * 6.8, ly, 2.6), 0.0)
		if lod == 0:
			var cc_n: int = 16
			for i: int in range(cc_n):
				var a0: float = TAU * float(i) / float(cc_n)
				var a1: float = TAU * float(i + 1) / float(cc_n)
				var p0 := Vector3(cos(a0) * 1.85, ly, sin(a0) * 1.85)
				var p1 := Vector3(cos(a1) * 1.85, ly, sin(a1) * 1.85)
				var mid: Vector3 = (p0 + p1) * 0.5
				var seg_l: float = p0.distance_to(p1)
				var gk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z)), mid)
				k.box(Vector3(0.14, 0.03, seg_l + 0.04), Vector3.ZERO, 0.0)
				k.xf = gk
		# 양쪽 3D 흰색 골대 2개 (x = ±8.0m)
		for sx: float in [-1.0, 1.0]:
			var gx: float = sx * 8.05
			k.paint(Color("#f0f4f8"), 0.35, 0.35, 0.08)
			k.tube([
				Vector3(gx, ly, -1.25), Vector3(gx, ly + 1.15, -1.25),
				Vector3(gx, ly + 1.15, 1.25), Vector3(gx, ly, 1.25)
			], 0.055, 5 if lod == 0 else 4)
			if lod == 0:
				for sz: float in [-1.25, 1.25]:
					k.tube([Vector3(gx, ly + 1.15, sz), Vector3(gx + sx * 0.65, ly, sz)], 0.035, 4)

	# LOD 2 초경량 실루엣 (600 삼각형 이하)
	if lod == 2:
		# 4면 관중석 덩어리 + 남북 곡선 지붕 + 4개 조명탑
		k.paint(conc_st, 0.78, 0.0, 0.28)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(24.0, 7.6, 5.2), Vector3(0.0, base_y + 3.8, sz * 9.8), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(4.8, 6.2, 16.0), Vector3(sx * 11.8, base_y + 3.1, 0.0), 0.0)
		k.paint(SEAT_BLUE, 0.68, 0.0, 0.16)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(21.0, 4.2, 3.2), Vector3(0.0, base_y + 2.8, sz * 8.4), 0.0)
		k.paint(roof_white, 0.38, 0.35, 0.12)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(24.4, 0.55, 6.6), Vector3(0.0, base_y + 10.6, sz * 9.4), 0.0)
		# 4개 코너 대형 조명탑
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.paint(steel_mast, 0.44, 0.72, 0.22)
				k.tube([Vector3(sx * 13.4, base_y, sz * 12.2), Vector3(sx * 12.2, base_y + 23.6, sz * 11.0)], 0.45, 5)
				k.glow(Color("#f4fbff"), 0.94, true)
				k.box(Vector3(3.2, 2.0, 0.65), Vector3(sx * 12.0, base_y + 23.6, sz * 10.8), 0.0)
		return k

	# 3) 4면 계단식 다단 관중석 보울 (Bowl Stands, y: base_y .. 8.6m)
	# 북(-Z)·남(+Z) 메인 관중석 (7단, x: -11.4 .. +11.4) + 동(+X)·서(-X) 엔드 관중석 (6단, z: -7.2 .. +7.2)
	var tiers_ns: int = 7 if lod == 0 else 4
	var tiers_ew: int = 6 if lod == 0 else 3
	# 메인 남북 관중석 계단 (파랑·빨강 좌석 띠 + 콘크리트 통로 계단!)
	for sz: float in [-1.0, 1.0]:
		for ti: int in range(tiers_ns):
			var frac: float = float(ti) / float(tiers_ns)
			var th: float = 1.05 + frac * 6.85
			var tz: float = sz * (6.75 + float(ti) * (5.2 / float(tiers_ns)))
			var td: float = (5.4 / float(tiers_ns)) + 0.16
			k.paint(conc_st, 0.80, 0.0, 0.28)
			k.box(Vector3(23.4, th, td), Vector3(0.0, base_y + th * 0.5, tz), 0.0)
			# 관중석 컬러 좌석 줄 (파랑/빨강 조합으로 실제 경기장 분위기!)
			k.paint(SEAT_BLUE if (ti % 3 != 1) else SEAT_RED, 0.62, 0.0, 0.14)
			k.box(Vector3(22.6, 0.26, td * 0.72), Vector3(0.0, base_y + th + 0.13, tz - sz * 0.06), 0.0)
		# 관중석 외벽 콘크리트 배면 + 입구 아치 리듬 + 계단 통로 줄무늬
		k.paint(conc_st, 0.78, 0.0, 0.28)
		k.box(Vector3(24.0, 8.6, 0.85), Vector3(0.0, base_y + 4.3, sz * 12.15), 0.0)
		# 전면(-Z) & 후면(+Z) 경기장 야간 발광 콘코스 게이트 띠
		B.set_glass(k, true, 1, 0.28)
		k.box(Vector3(21.2, 2.55, 0.22), Vector3(0.0, base_y + 1.55, sz * 12.58), 0.0)
		if lod == 0:
			# 외벽 구조 버트레스 핀 11개 + 관중석 세로 콘크리트 계단 통로 5줄
			k.paint(conc_st.lightened(0.05), 0.74, 0.0, 0.24)
			for fi: int in range(-5, 6):
				k.box(Vector3(0.42, 8.8, 0.95), Vector3(float(fi) * 2.25, base_y + 4.4, sz * 12.55), 0.0)
			for ai: int in range(-2, 3):
				var ax: float = float(ai) * 4.8
				k.paint(conc_dark, 0.82, 0.0, 0.28)
				var ak: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, sz * -0.84), Vector3(ax, base_y + 4.5, sz * 9.35))
				k.box(Vector3(0.75, 0.34, 7.6), Vector3.ZERO, 0.0)
				k.xf = ak

	# 동(+X)·서(-X) 엔드 관중석 (6단) + 4개 둥근 코너 연결 관중석 블록
	for sx: float in [-1.0, 1.0]:
		for ti: int in range(tiers_ew):
			var frac: float = float(ti) / float(tiers_ew)
			var th: float = 0.95 + frac * 5.45
			var tx: float = sx * (9.55 + float(ti) * (4.4 / float(tiers_ew)))
			var tw: float = (4.6 / float(tiers_ew)) + 0.16
			k.paint(conc_st, 0.80, 0.0, 0.28)
			k.box(Vector3(tw, th, 15.2), Vector3(tx, base_y + th * 0.5, 0.0), 0.0)
			k.paint(SEAT_RED if (ti % 2 == 0) else SEAT_BLUE, 0.62, 0.0, 0.14)
			k.box(Vector3(tw * 0.72, 0.26, 14.4), Vector3(tx - sx * 0.06, base_y + th + 0.13, 0.0), 0.0)
		k.paint(conc_st, 0.78, 0.0, 0.28)
		k.box(Vector3(0.85, 7.2, 16.0), Vector3(sx * 14.15, base_y + 3.6, 0.0), 0.0)
		B.set_glass(k, true, 1, 0.26)
		k.box(Vector3(0.22, 2.35, 13.4), Vector3(sx * 14.58, base_y + 1.45, 0.0), 0.0)
		if lod == 0:
			k.paint(conc_st.lightened(0.05), 0.74, 0.0, 0.24)
			for fi: int in range(-3, 4):
				k.box(Vector3(0.95, 7.4, 0.42), Vector3(sx * 14.55, base_y + 3.7, float(fi) * 2.4), 0.0)

	# 4개 코너 연결 콘크리트 관중석(보울을 끊김 없이 감싸는 모서리 스탠드 — 구장 안쪽으로 정밀 정렬!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cx_c: float = sx * 11.45
			var cz_c: float = sz * 9.55
			k.paint(conc_st, 0.80, 0.0, 0.28)
			k.box(Vector3(5.4, 7.2, 5.2), Vector3(cx_c, base_y + 3.6, cz_c), 0.0)
			k.paint(SEAT_BLUE, 0.62, 0.0, 0.14)
			k.box(Vector3(4.2, 0.26, 4.0), Vector3(cx_c - sx * 0.35, base_y + 7.28, cz_c - sz * 0.35), 0.0)

	# 경기장 내측 광고 보드 띠(순수 기하학 컬러 블록, 상표 없음!) + 선수 입장 터널
	if lod == 0:
		for sz: float in [-1.0, 1.0]:
			for bi: int in range(8):
				var bx: float = -8.75 + float(bi) * 2.5
				k.paint(SEAT_BLUE if bi % 2 == 0 else Color("#d4a43b"), 0.45, 0.0, 0.12)
				k.box(Vector3(2.42, 0.72, 0.16), Vector3(bx, pitch_y + 0.42, sz * 6.35), 0.0)
		# 중앙 북쪽(-Z) 선수 입장 어두운 터널 (관중석 벽면 안으로 깔끔하게 매립)
		k.paint(Color("#121417"), 0.90, 0.0, 0.20)
		k.box(Vector3(2.4, 2.2, 0.65), Vector3(0.0, pitch_y + 1.1, -6.95), 0.0)

	# 4) 동측(+X) 대형 발광 전광판(Scoreboard) — 어두운 화면 + 발광 점수 바 도형으로 야간 시인성 극대화!
	var sb_x: float = 14.15
	var sb_y: float = base_y + 9.8
	k.paint(steel_mast, 0.42, 0.74, 0.20)
	for sz: float in [-2.6, 2.6]:
		k.cyl(0.22, 4.6, Vector3(sb_x, base_y + 8.0, sz), "y", 8 if lod == 0 else 5)
	k.paint(Color("#1e2329"), 0.44, 0.55, 0.18)
	k.box(Vector3(0.68, 3.8, 8.4), Vector3(sb_x, sb_y, 0.0), 0.0)
	# 전광판 화면(비발광 짙은 네이비) + 선명히 빛나는 점수 도형 바
	k.paint(Color("#102234"), 0.25, 0.18, 0.05)
	k.box(Vector3(0.14, 3.2, 7.6), Vector3(sb_x - 0.36, sb_y, 0.0), 0.0)
	k.glow(NEON_GOLD, 0.68, true)
	k.box(Vector3(0.10, 0.55, 2.2), Vector3(sb_x - 0.44, sb_y + 0.82, -2.1), 0.0)
	k.box(Vector3(0.10, 0.55, 2.2), Vector3(sb_x - 0.44, sb_y + 0.82, 2.1), 0.0)
	k.glow(NEON_CYAN, 0.68, true)
	k.box(Vector3(0.10, 0.92, 0.92), Vector3(sb_x - 0.44, sb_y - 0.45, -1.6), 0.0)
	k.box(Vector3(0.10, 0.92, 0.92), Vector3(sb_x - 0.44, sb_y - 0.45, 1.6), 0.0)
	k.box(Vector3(0.10, 0.24, 0.85), Vector3(sb_x - 0.44, sb_y - 0.45, 0.0), 0.0)

	# 5) 북(-Z)·남(+Z) 메인 관중석 캔틸레버 곡선 강철 트러스 지붕 캐노피
	for sz: float in [-1.0, 1.0]:
		var rz: float = sz * 9.55
		# 지붕 지지 후면 경사 강철 기둥 7개
		k.paint(steel_mast, 0.40, 0.76, 0.18)
		var n_sup: int = 7 if lod == 0 else 4
		for i: int in range(n_sup):
			var rx: float = -11.2 + float(i) * (22.4 / float(n_sup - 1))
			k.tube([Vector3(rx, base_y + 8.3, sz * 12.15), Vector3(rx, base_y + 11.4, sz * 11.8)], 0.18, 6 if lod == 0 else 4)
			# 캔틸레버 강철 트러스 뼈대(지붕 위)
			k.tube([Vector3(rx, base_y + 11.8, sz * 12.2), Vector3(rx, base_y + 11.2, sz * 6.4)], 0.15, 6 if lod == 0 else 4)
			if lod == 0:
				k.tube([Vector3(rx, base_y + 10.6, sz * 11.9), Vector3(rx, base_y + 10.9, sz * 6.8)], 0.09, 4)
		# 경사 백색 금속 지붕판 (구장 쪽으로 살짝 치켜올라간 세련된 캔틸레버!)
		var rfk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, sz * -0.10), Vector3(0.0, base_y + 11.05, rz))
		k.paint(roof_white, 0.36, 0.42, 0.12)
		k.box(Vector3(24.2, 0.32, 6.4), Vector3.ZERO, 0.0)
		# 지붕 앞쪽(구장 쪽) 경기장 천장 조명 띠 (야간 구장 조명 효과!)
		k.glow(Color("#eef7ff"), 0.82, true)
		k.box(Vector3(21.6, 0.14, 0.32), Vector3(0.0, -0.20, -sz * 2.75), 0.0)
		k.xf = rfk
		# 지붕 위 대형 아치 튜브 트러스(경기장 실루엣의 백미!)
		if lod == 0:
			k.paint(roof_white, 0.34, 0.55, 0.12)
			var arch_pts: Array = []
			for s: int in range(15):
				var t: float = float(s) / 14.0
				var ax: float = lerpf(-12.0, 12.0, t)
				var ay: float = base_y + 11.45 + sin(t * PI) * 2.85
				arch_pts.append(Vector3(ax, ay, sz * 8.6))
			k.tube(arch_pts, 0.24, 8)
			# 아치 행거 케이블 7줄
			k.paint(steel_mast, 0.38, 0.78, 0.16)
			for i: int in range(1, 7):
				var t: float = float(i) / 7.0
				var ax: float = lerpf(-12.0, 12.0, t)
				var ay: float = base_y + 11.45 + sin(t * PI) * 2.85
				k.tube([Vector3(ax, ay, sz * 8.6), Vector3(ax, base_y + 11.2, sz * 8.6)], 0.06, 4)

	# 6) 4개 코너 높이 25.5m 대형 경기장 조명탑 (Floodlight Towers) — 멀리서도 경기장으로 즉각 인식!
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bx: float = sx * 13.75
			var bz: float = sz * 12.65
			var tx: float = sx * 12.35
			var tz: float = sz * 11.25
			var top_y: float = base_y + 23.6
			# 콘크리트 기초 받침대
			k.paint(B.CONC_RAW, 0.80, 0.0, 0.30)
			k.box(Vector3(1.8, 1.4, 1.8), Vector3(bx, base_y + 0.7, bz), 0.0)
			# 쌍둥이 경사 강철 트러스 기둥 (안쪽으로 살짝 숙여 구장을 비춤!)
			k.paint(steel_mast, 0.42, 0.74, 0.20)
			var mast_n: int = 8 if lod == 0 else 5
			k.tube([Vector3(bx - 0.38, base_y + 1.2, bz), Vector3(tx - 0.22, top_y, tz)], 0.26, mast_n)
			k.tube([Vector3(bx + 0.38, base_y + 1.2, bz), Vector3(tx + 0.22, top_y, tz)], 0.26, mast_n)
			# 기둥 사이 사다리·대각 가새 (LOD 0)
			if lod == 0:
				for si: int in range(8):
					var t0: float = float(si) / 8.0
					var t1: float = float(si + 1) / 8.0
					var y0: float = lerpf(base_y + 2.0, top_y - 1.0, t0)
					var y1: float = lerpf(base_y + 2.0, top_y - 1.0, t1)
					var x0: float = lerpf(bx, tx, t0)
					var z0: float = lerpf(bz, tz, t0)
					var x1: float = lerpf(bx, tx, t1)
					var z1: float = lerpf(bz, tz, t1)
					k.tube([Vector3(x0 - 0.30, y0, z0), Vector3(x1 + 0.30, y1, z1)], 0.065, 4)
					k.tube([Vector3(x0 + 0.30, y0, z0), Vector3(x1 - 0.30, y1, z1)], 0.065, 4)
			# 꼭대기 구장 중앙(0, 0, 0)을 향해 비스듬히 기울어진 대형 조명 패널(Floodlight Bank!)
			var aim_yaw: float = atan2(-tx, -tz)
			var fk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, aim_yaw) * Basis(Vector3.RIGHT, 0.42), Vector3(tx, top_y + 0.4, tz))
			k.paint(Color("#2a3038"), 0.42, 0.72, 0.18)
			k.box(Vector3(3.8, 2.25, 0.55), Vector3.ZERO, 0.02 if lod == 0 else 0.0)
			# 조명 반사판 + 3x5개 15구 고휘도 투광등 어레이 (LOD 0) / 발광판 (LOD 1)
			if lod == 0:
				k.glow(Color("#f4fbff"), 0.96, true)
				for lx_i: int in range(-2, 3):
					for ly_i: int in range(-1, 2):
						k.box(Vector3(0.56, 0.48, 0.16), Vector3(float(lx_i) * 0.68, float(ly_i) * 0.64, 0.32), 0.0)
			else:
				k.glow(Color("#f4fbff"), 0.94, true)
				k.box(Vector3(3.4, 1.85, 0.16), Vector3(0.0, 0.0, 0.32), 0.0)
			# 꼭대기 붉은 항공 장애등
			k.glow(Color("#ff241c"), 0.92, true)
			k.ball(0.18, Vector3(0.0, 1.32, 0.0), 6)
			k.xf = fk

	# 7) 전면(-Z) 주 출입구 광장 캐노피 & 가로등 4개 (LOD 0)
	if lod == 0:
		k.paint(roof_white, 0.38, 0.45, 0.14)
		k.box(Vector3(8.4, 0.32, 2.4), Vector3(0.0, base_y + 3.65, -13.6), 0.02)
		k.paint(steel_mast, 0.38, 0.76, 0.16)
		for sx: float in [-3.6, 3.6]:
			k.cyl(0.14, 3.6, Vector3(sx, base_y + 1.8, -14.4), "y", 8)
		k.glow(Color("#fff2d4"), 0.72, true)
		k.box(Vector3(7.2, 0.08, 1.4), Vector3(0.0, base_y + 3.46, -13.6), 0.0)
		for lx: float in [-11.2, -5.6, 5.6, 11.2]:
			B.lamp_2000_unit(k, Vector3(lx, base_y, -14.85), PI, 5.2)
	return k
