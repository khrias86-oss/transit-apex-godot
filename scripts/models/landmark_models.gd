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
		"library_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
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
