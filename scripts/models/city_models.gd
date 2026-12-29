class_name CityModels
extends RefCounted

# 1975·2000·2020년 도시의 평범한 건물 모형 묶음(B8, 14종).
# 좌표: 미터, 앞은 -Z, 위는 +Y, 원점은 터 가운데 바닥(y=0).
# 한 칸 16x16m 안에 두며, 네 면을 모두 마무리하고 지붕을 비워 두지 않는다.
# 실제 건물·상표·회사 표시를 베끼지 않고, 간판은 글자 대신 순수 도형만 쓴다.

const B := preload("res://scripts/models/building_models.gd")

# ===== B8 공용 색상 팔레트 (ACES 톤매핑 기준 보정) =====
const STONE_WARM := Color("#b8ae9b")
const STONE_BEIGE := Color("#c2b8a3")
const STONE_GRAY := Color("#8a8d91")
const STONE_DARK := Color("#45494f")
const TILE_CREAM := Color("#c7bfb0")
const TILE_RED := Color("#7d382b")
const TILE_BROWN := Color("#694736")
const TILE_TERRACOTTA := Color("#995439")
const WALL_IVORY := Color("#cec8bc")
const WALL_PEACH := Color("#c4a88c")
const WALL_CHARCOAL := Color("#30353c")
const ROOF_GREEN := Color("#36664c")
const ROOF_BLUE := Color("#2a4d6e")
const TANK_BLUE := Color("#2e668a")
const TANK_STEEL := Color("#aeb5bc")
const SOLAR_BLUE := Color("#162c4a")

# 상가 도형 간판용 팔레트 (글자 없는 기하학 간판)
const SIGN_TEAL := Color("#1e6f73")
const SIGN_ORANGE := Color("#b85424")
const SIGN_NAVY := Color("#233d63")
const SIGN_GREEN := Color("#2b6b42")
const SIGN_AMBER := Color("#b88224")
const SIGN_BURGUNDY := Color("#7d2630")
const SIGN_CORAL := Color("#a83c32")


static func names() -> Array:
	return [
		"b1975_house_a",
		"b1975_house_b",
		"b1975_shop_a",
		"b1975_mart_a",
		"b2000_house_a",
		"b2000_shop_a",
		"b2000_shop_b",
		"b2000_villa_a",
		"b2000_hotel_a",
		"b2020_house_a",
		"b2020_shop_a",
		"b2020_shop_b",
		"b2020_condo_a",
		"b2020_condo_b",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b1975_house_a": return _b1975_house_a(lod)
		"b1975_house_b": return _b1975_house_b(lod)
		"b1975_shop_a": return _b1975_shop_a(lod)
		"b1975_mart_a": return _b1975_mart_a(lod)
		"b2000_house_a": return _b2000_house_a(lod)
		"b2000_shop_a": return _b2000_shop_a(lod)
		"b2000_shop_b": return _b2000_shop_b(lod)
		"b2000_villa_a": return _b2000_villa_a(lod)
		"b2000_hotel_a": return _b2000_hotel_a(lod)
		"b2020_house_a": return _b2020_house_a(lod)
		"b2020_shop_a": return _b2020_shop_a(lod)
		"b2020_shop_b": return _b2020_shop_b(lod)
		"b2020_condo_a": return _b2020_condo_a(lod)
		"b2020_condo_b": return _b2020_condo_b(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공용 건축 부품 도우미
# ==============================================================================

# 도형 간판 (로컬 -Z 방향 정면, 글자 없이 원·막대·마름모·분할색 도형만 사용)
# motif: 0=원+가로막대, 1=좌측분할+이중막대, 2=마름모+점, 3=알약형 막대3개
static func _geo_sign(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	depth: float,
	bg_col: Color,
	accent_col: Color,
	motif: int = 0,
	lit: bool = true
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 알루미늄 외곽 테두리
	k.paint(B.TRIM_DARK, 0.42, 0.55, 0.16)
	k.box(Vector3(w + 0.08, h + 0.08, depth), Vector3(0.0, 0.0, -depth * 0.5), 0.0)
	# 간판 바탕면 (낮에는 선명한 고유색, 밤에는 은은하게 색을 유지하며 과다 발광 방지)
	if lit:
		k.glow(bg_col, 0.10, true)
	else:
		k.paint(bg_col, 0.44, 0.05, 0.14)
	k.box(Vector3(w, h, 0.05), Vector3(0.0, 0.0, -depth - 0.015), 0.0)
	if k.lod == 0:
		var zf: float = -depth - 0.045
		match motif % 4:
			0:
				# 왼쪽 원형 엠블럼 + 오른쪽 길이 다른 수평 막대 2개
				k.glow(accent_col, 0.34, true) if lit else k.paint(accent_col, 0.36, 0.0, 0.08)
				k.cyl(minf(h * 0.30, 0.26), 0.04, Vector3(-w * 0.34, 0.0, zf), "z", 10)
				k.glow(Color("#f2efe8"), 0.28, true) if lit else k.paint(Color("#ebe6dc"), 0.38, 0.0, 0.08)
				k.box(Vector3(w * 0.46, h * 0.20, 0.03), Vector3(w * 0.08, h * 0.14, zf), 0.0)
				k.box(Vector3(w * 0.32, h * 0.14, 0.03), Vector3(w * 0.01, -h * 0.16, zf), 0.0)
			1:
				# 좌측 색분할 블록 + 우측 기하 막대
				k.glow(accent_col, 0.28, true) if lit else k.paint(accent_col, 0.38, 0.0, 0.10)
				k.box(Vector3(w * 0.24, h * 0.84, 0.03), Vector3(-w * 0.35, 0.0, zf), 0.0)
				k.glow(Color("#f2efe8"), 0.28, true) if lit else k.paint(Color("#ebe6dc"), 0.38, 0.0, 0.08)
				k.box(Vector3(w * 0.52, h * 0.18, 0.03), Vector3(w * 0.12, h * 0.13, zf), 0.0)
				k.box(Vector3(w * 0.38, h * 0.14, 0.03), Vector3(w * 0.05, -h * 0.15, zf), 0.0)
			2:
				# 회전된 마름모 도형 + 대칭 점 2개 + 가로 막대
				k.glow(accent_col, 0.34, true) if lit else k.paint(accent_col, 0.36, 0.0, 0.08)
				var dk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-w * 0.32, 0.0, zf))
				var ds: float = minf(h * 0.44, 0.36)
				k.box(Vector3(ds, ds, 0.035), Vector3.ZERO, 0.0)
				k.xf = dk
				k.glow(Color("#f2efe8"), 0.28, true) if lit else k.paint(Color("#ebe6dc"), 0.38, 0.0, 0.08)
				k.box(Vector3(w * 0.44, h * 0.22, 0.03), Vector3(w * 0.10, 0.0, zf), 0.0)
				k.box(Vector3(h * 0.20, h * 0.20, 0.03), Vector3(w * 0.40, 0.0, zf), 0.0)
			_:
				# 기하 도형 3개 나열(막대 + 원 + 막대)
				k.glow(Color("#f2efe8"), 0.28, true) if lit else k.paint(Color("#ebe6dc"), 0.38, 0.0, 0.08)
				k.box(Vector3(w * 0.22, h * 0.22, 0.03), Vector3(-w * 0.28, 0.0, zf), 0.0)
				k.glow(accent_col, 0.34, true) if lit else k.paint(accent_col, 0.36, 0.0, 0.08)
				k.cyl(minf(h * 0.28, 0.24), 0.04, Vector3(0.0, 0.0, zf), "z", 10)
				k.glow(Color("#f2efe8"), 0.28, true) if lit else k.paint(Color("#ebe6dc"), 0.38, 0.0, 0.08)
				k.box(Vector3(w * 0.26, h * 0.22, 0.03), Vector3(w * 0.28, 0.0, zf), 0.0)
	k.xf = keep


# 세로 돌출 간판 (로컬 -X 쪽으로 돌출, 앞뒤로 기하 도형 발광)
static func _blade_sign(
	k: MeshKit,
	wall_pos: Vector3,
	rot_y: float,
	out_len: float,
	height: float,
	thick: float,
	colors: Array
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), wall_pos)
	var cx: float = -out_len * 0.5 - 0.16
	# 벽 고정 브래킷
	k.iron()
	var n_br: int = 3 if height > 5.0 else 2
	for i: int in range(n_br):
		var by: float = -height * 0.38 + float(i) * (height * 0.76 / float(maxi(1, n_br - 1)))
		k.box(Vector3(0.24, 0.10, 0.12), Vector3(-0.10, by, 0.0), 0.0)
	# 외곽 금속 틀
	k.paint(B.TRIM_DARK, 0.42, 0.65, 0.16)
	k.box(Vector3(out_len, height, thick), Vector3(cx, 0.0, 0.0), 0.0)
	# 층별 분할 발광 도형 블록 (바탕은 은은하게, 기하 도형만 또렷하게 발광)
	var n_seg: int = maxi(1, colors.size())
	var seg_h: float = (height - 0.20) / float(n_seg)
	for i: int in range(n_seg):
		var sy: float = -height * 0.5 + 0.10 + (float(i) + 0.5) * seg_h
		var col: Color = colors[i]
		k.glow(col, 0.11, true)
		k.box(Vector3(out_len - 0.12, seg_h - 0.08, thick + 0.04), Vector3(cx, sy, 0.0), 0.0)
		if k.lod == 0:
			k.glow(Color("#fff2d4"), 0.36, true)
			if i % 3 == 0:
				k.cyl(minf(out_len, seg_h) * 0.26, thick + 0.07, Vector3(cx, sy, 0.0), "z", 8)
			elif i % 3 == 1:
				k.box(Vector3(out_len * 0.55, seg_h * 0.22, thick + 0.07), Vector3(cx, sy + seg_h * 0.10, 0.0), 0.0)
				k.box(Vector3(out_len * 0.36, seg_h * 0.16, thick + 0.07), Vector3(cx, sy - seg_h * 0.14, 0.0), 0.0)
			else:
				var dk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(cx, sy, 0.0))
				var ds: float = minf(out_len, seg_h) * 0.34
				k.box(Vector3(ds, ds, thick + 0.07), Vector3.ZERO, 0.0)
				k.xf = dk
	k.xf = keep


# 에어컨 실외기 (소형/중형 상업·주거용, 팬 그릴 + 받침대)
static func _ac_unit(k: MeshKit, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0) -> void:
	if k.lod >= 1:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y) * Basis.from_scale(Vector3.ONE * scale), pos)
	# 철제 받침 다리
	k.iron()
	k.box(Vector3(0.76, 0.08, 0.34), Vector3(0.0, 0.04, 0.0), 0.0)
	# 본체 케이싱
	k.paint(Color("#c4c7ca"), 0.48, 0.35, 0.25)
	k.box(Vector3(0.86, 0.68, 0.36), Vector3(0.0, 0.42, 0.0), 0.0)
	# 원형 환기 팬 그릴 (-Z 전면)
	k.paint(Color("#2d3238"), 0.58, 0.45, 0.30)
	k.cyl(0.24, 0.04, Vector3(-0.14, 0.42, -0.185), "z", 8)
	# 우측 제어 패널 & 배관 연결부
	k.paint(Color("#70767d"), 0.50, 0.50, 0.28)
	k.box(Vector3(0.20, 0.46, 0.03), Vector3(0.26, 0.42, -0.18), 0.0)
	k.xf = keep


# 옥상 원통형 스테인리스/FRP 물탱크 (1975·2000년대 한국/동아시아 도시 옥상 상징)
static func _metal_water_tank(k: MeshKit, pos: Vector3, radius: float = 0.85, height: float = 1.65, col: Color = TANK_BLUE, stand_h: float = 0.55) -> void:
	if k.lod >= 2:
		return
	var n: int = 14 if k.lod == 0 else 7
	var is_steel: bool = col == TANK_STEEL
	# 철제 받침 프레임
	k.iron()
	if k.lod == 0:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.09, stand_h, 0.09), pos + Vector3(sx * radius * 0.68, stand_h * 0.5, sz * radius * 0.68), 0.0)
	k.box(Vector3(radius * 1.55, 0.10, radius * 1.55), pos + Vector3(0.0, stand_h, 0.0), 0.0)
	# 원통 탱크 몸체
	k.paint(col, 0.30 if is_steel else 0.46, 0.82 if is_steel else 0.06, 0.20)
	var by: float = pos.y + stand_h + 0.05
	k.cyl(radius, height, Vector3(pos.x, by + height * 0.5, pos.z), "y", n)
	# 돔형 뚜껑 + 점검구 맨홀
	k.cone(radius * 1.02, radius * 0.28, 0.26, Vector3(pos.x, by + height + 0.13, pos.z), "y", n)
	if k.lod == 0:
		k.paint(col.darkened(0.18), 0.38, 0.72 if is_steel else 0.10, 0.22)
		for ri: int in range(2):
			k.cyl(radius + 0.025, 0.05, Vector3(pos.x, by + height * (0.30 + float(ri) * 0.40), pos.z), "y", n)
		k.cyl(0.24, 0.14, Vector3(pos.x + radius * 0.32, by + height + 0.24, pos.z), "y", 8)
		# 급수 배관
		k.steel()
		k.tube([
			Vector3(pos.x - radius * 0.85, by + 0.22, pos.z),
			Vector3(pos.x - radius * 1.15, by + 0.22, pos.z),
			Vector3(pos.x - radius * 1.15, pos.y + 0.05, pos.z)
		], 0.045, 5)


# 사람 키에 맞춘 현대 상가 1층 진열창·출입문 유닛 (로컬 -Z 방향 정면, y=0 바닥 기준)
static func _shop_front_modern(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	glass_style: int = 1,
	door_offset: float = 0.0,
	canopy_col: Color = Color(0, 0, 0, 0),
	lit: bool = true
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var recess: float = 0.22
	# 외곽 알루미늄/스틸 틀 (상하좌우)
	k.paint(frame_col, 0.36, 0.65, 0.16)
	k.box(Vector3(w, 0.16, recess + 0.08), Vector3(0.0, h - 0.08, -recess * 0.35), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.16, h, recess + 0.06), Vector3(sx * (w * 0.5 - 0.08), h * 0.5, -recess * 0.35), 0.0)
	# 하부 석재/금속 킥플레이트 (진열창 아래 0.38m, 출입문 구간은 바닥까지 개방)
	var door_w: float = clampf(w * 0.34, 1.25, 1.85)
	var door_h: float = minf(2.25, h - 0.45)  # 사람 키(약 1.7m)에 맞는 2.25m 출입문!
	var dx: float = clampf(door_offset, -w * 0.5 + door_w * 0.5 + 0.25, w * 0.5 - door_w * 0.5 - 0.25)
	# 오목한 대형 진열창 유리
	B.set_glass(k, lit, glass_style, 0.34)
	k.box(Vector3(w - 0.28, h - 0.24, 0.05), Vector3(0.0, h * 0.5, 0.02), 0.0)
	# 출입문 프레임 & 손잡이 + 상부 트랜섬 바
	k.paint(frame_col, 0.34, 0.68, 0.14)
	k.box(Vector3(w - 0.24, 0.09, 0.10), Vector3(0.0, door_h + 0.045, -0.02), 0.0)
	for ds: float in [-1.0, 1.0]:
		k.box(Vector3(0.09, door_h, 0.12), Vector3(dx + ds * (door_w * 0.5), door_h * 0.5, -0.03), 0.0)
	# 출입문 좌우 진열창 하단 낮은 걸레받이(bulkhead)
	var left_w: float = (dx - door_w * 0.5) - (-w * 0.5 + 0.16)
	if left_w > 0.25:
		k.paint(STONE_DARK, 0.68, 0.05, 0.24)
		k.box(Vector3(left_w, 0.42, 0.18), Vector3(-w * 0.5 + 0.16 + left_w * 0.5, 0.21, -0.04), 0.0)
	var right_w: float = (w * 0.5 - 0.16) - (dx + door_w * 0.5)
	if right_w > 0.25:
		k.paint(STONE_DARK, 0.68, 0.05, 0.24)
		k.box(Vector3(right_w, 0.42, 0.18), Vector3(dx + door_w * 0.5 + right_w * 0.5, 0.21, -0.04), 0.0)
	if k.lod == 0:
		# 양개/단개 유리문 중앙 분할선 + 스테인리스 바 손잡이
		k.paint(frame_col, 0.34, 0.70, 0.14)
		k.box(Vector3(0.05, door_h, 0.09), Vector3(dx, door_h * 0.5, -0.04), 0.0)
		k.bright_steel()
		for hs: float in [-0.11, 0.11]:
			k.cyl(0.022, 0.52, Vector3(dx + hs, 1.08, -0.10), "y", 6)
		# 진열창 중간 세로 멀리온
		k.paint(frame_col, 0.36, 0.65, 0.14)
		if left_w > 1.8:
			k.box(Vector3(0.06, h - 0.24, 0.08), Vector3(-w * 0.5 + 0.16 + left_w * 0.5, h * 0.5, -0.02), 0.0)
		if right_w > 1.8:
			k.box(Vector3(0.06, h - 0.24, 0.08), Vector3(dx + door_w * 0.5 + right_w * 0.5, h * 0.5, -0.02), 0.0)
	# 선택적 전면 얇은 금속 차양 캐노피 + 야간 하부등
	if canopy_col.a > 0.5:
		k.paint(canopy_col, 0.38, 0.55, 0.16)
		k.box(Vector3(w + 0.12, 0.14, 0.92), Vector3(0.0, h - 0.14, -0.52), 0.0)
		if k.lod == 0:
			k.glow(Color("#fff1d4"), 0.62, true)
			k.box(Vector3(w * 0.72, 0.04, 0.26), Vector3(0.0, h - 0.22, -0.52), 0.0)
	k.xf = keep


# 외벽 콘크리트·철제 계단 (근린상가 옆면/뒷면 외부 계단, 로컬 +X로 돌출, Z축을 따라 오르내림)
static func _exterior_staircase(
	k: MeshKit,
	base_pos: Vector3,
	rot_y: float,
	floors: int,
	y_start: float,
	first_h: float,
	floor_h: float,
	stair_w: float = 1.65,
	span_z: float = 6.2,
	slab_col: Color = B.CONC_MID,
	rail_col: Color = B.TRIM_DARK
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), base_pos)
	var half_z: float = span_z * 0.5
	var top_y: float = y_start + first_h + float(floors - 1) * floor_h

	# 외곽 강철 지지 기둥 3본 (앞·중간·뒤, 최상부 비막이 캐노피까지 빈틈없이 연결!)
	var canopy_y: float = top_y + 2.45
	k.paint(rail_col, 0.42, 0.68, 0.22)
	for pz: float in [-half_z + 0.12, 0.0, half_z - 0.12]:
		k.box(Vector3(0.18, canopy_y - y_start, 0.18), Vector3(stair_w - 0.10, (canopy_y + y_start) * 0.5, pz), 0.0)

	# 층별 참(Landing) + 경사 계단(Flights) + 난간
	for f: int in range(floors):
		var y0: float = y_start if f == 0 else (y_start + first_h + float(f - 1) * floor_h)
		var y1: float = y_start + first_h + float(f) * floor_h
		var dir: float = 1.0 if f % 2 == 0 else -1.0
		var z_from: float = -dir * (half_z - 1.25)
		var z_to: float = dir * (half_z - 1.25)
		# 상부 층 참 슬래브 (출입문 앞)
		k.paint(slab_col, 0.78, 0.0, 0.30)
		k.box(Vector3(stair_w, 0.20, 1.50), Vector3(stair_w * 0.5, y1, dir * (half_z - 0.75)), 0.0)
		# 참 안전 난간
		k.paint(rail_col, 0.44, 0.62, 0.20)
		k.box(Vector3(0.06, 0.06, 1.50), Vector3(stair_w - 0.06, y1 + 1.05, dir * (half_z - 0.75)), 0.0)
		k.box(Vector3(stair_w, 0.06, 0.06), Vector3(stair_w * 0.5, y1 + 1.05, dir * (half_z - 0.06)), 0.0)
		if k.lod == 0:
			# 참 난간 중간 가로봉 + 세로 살대
			k.box(Vector3(0.04, 0.04, 1.46), Vector3(stair_w - 0.06, y1 + 0.55, dir * (half_z - 0.75)), 0.0)
			for bi: int in range(4):
				var bz: float = dir * (half_z - 1.38 + float(bi) * 0.42)
				k.box(Vector3(0.035, 0.96, 0.035), Vector3(stair_w - 0.06, y1 + 0.55, bz), 0.0)
			# 각 층 외부 계단실 출입문 + 센서등
			k.paint(Color("#474f57"), 0.50, 0.45, 0.24)
			k.box(Vector3(0.08, 2.05, 0.92), Vector3(0.02, y1 + 1.08, dir * (half_z - 0.75)), 0.0)
			k.glow(Color("#fff0cc"), 0.62, true)
			k.box(Vector3(0.12, 0.14, 0.22), Vector3(0.10, y1 + 2.30, dir * (half_z - 0.75)), 0.0)

		# 경사 계단 스트링거(옆판) + 디딤판
		var p0 := Vector3(stair_w * 0.5, y0 + 0.06, z_from)
		var p1 := Vector3(stair_w * 0.5, y1 - 0.06, z_to)
		var dv: Vector3 = p1 - p0
		var slen: float = dv.length()
		var pitch: float = atan2(dv.y, absf(dv.z))
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -dir * pitch), (p0 + p1) * 0.5)
		k.paint(slab_col.darkened(0.06), 0.78, 0.0, 0.30)
		k.box(Vector3(stair_w - 0.16, 0.20, slen), Vector3(0.0, -0.10, 0.0), 0.0)
		# 경사 핸드레일
		k.paint(rail_col, 0.42, 0.65, 0.20)
		k.box(Vector3(0.06, 0.06, slen), Vector3(stair_w * 0.5 - 0.06, 0.98, 0.0), 0.0)
		k.box(Vector3(0.04, 0.04, slen), Vector3(stair_w * 0.5 - 0.06, 0.52, 0.0), 0.0)
		k.xf = sk
		if k.lod == 0:
			var nsteps: int = 8
			k.paint(slab_col.lightened(0.04), 0.80, 0.0, 0.28)
			for st: int in range(1, nsteps):
				var t: float = float(st) / float(nsteps)
				var sp: Vector3 = p0.lerp(p1, t)
				k.box(Vector3(stair_w - 0.22, 0.07, 0.34), sp + Vector3(0.0, 0.02, 0.0), 0.0)
				if st % 2 == 0:
					k.paint(rail_col, 0.44, 0.62, 0.20)
					k.box(Vector3(0.035, 0.96, 0.035), Vector3(stair_w - 0.06, sp.y + 0.50, sp.z), 0.0)
					k.paint(slab_col.lightened(0.04), 0.80, 0.0, 0.28)
	# 최상층 계단 위 비막이 캐노피 (3본 기둥 위에 밀착 + 본체 벽과 연결)
	k.paint(rail_col, 0.40, 0.68, 0.20)
	k.box(Vector3(stair_w + 0.14, 0.14, span_z + 0.16), Vector3(stair_w * 0.5 - 0.02, canopy_y, 0.0), 0.0)
	k.xf = keep


# ==============================================================================
# 5a. b2000_shop_a (시범 모형): 6층 근린상가, 층마다 도형 간판, 측면 외부 계단
#     터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~23.2m
# ==============================================================================
static func _b2000_shop_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 3.95
	var f_h: float = 3.15
	var upper_floors: int = 5  # 2~6층 (총 6층)
	var upper_y: float = base_y + g_h        # 4.09
	var roof_y: float = upper_y + f_h * float(upper_floors)  # 19.84

	# 주 건물 치수: X 중심을 살짝 -0.75로 두어 +X쪽 외부 계단(폭 1.65m)이 14.6m 대지 안에 여유 있게 들어오게 한다!
	var cx: float = -0.75
	var cz: float = 0.40
	var bw: float = 11.4
	var bd: float = 10.4

	# 1) 화강암 보도 포장 대지 (14.6m x 14.6m, 16x16m 터 안)
	k.paint(B.GRANITE, 0.84, 0.0, 0.28)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 전면 연석 및 아스팔트 진입 띠
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.26)
	k.box(Vector3(13.8, 0.04, 2.2), Vector3(0.0, base_y + 0.02, -5.9), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(STONE_DARK, 0.72, 0.05, 0.26)
		k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
		B.set_glass(k, true, 1, 0.32)
		k.box(Vector3(bw * 0.86, 2.4, bd + 0.08), Vector3(cx, base_y + 1.5, cz), 0.0)
		k.paint(STONE_BEIGE, 0.74, 0.0, 0.26)
		k.box(Vector3(bw, f_h * float(upper_floors), bd), Vector3(cx, upper_y + f_h * float(upper_floors) * 0.5, cz), 0.0)
		# 층별 간판 컬러 띠 (앞면) + 창문 띠
		var s_cols: Array = [SIGN_TEAL, SIGN_ORANGE, SIGN_NAVY, SIGN_GREEN, SIGN_AMBER]
		for f: int in range(upper_floors):
			var fy: float = upper_y + float(f) * f_h
			B.set_glass(k, B.hash_lit(801, f, 0, 0.65), 1, 0.24)
			k.box(Vector3(bw * 0.84, 1.35, bd + 0.08), Vector3(cx, fy + 1.65, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.35, bd * 0.74), Vector3(cx, fy + 1.65, cz), 0.0)
			k.glow((s_cols[f] as Color).lightened(0.18), 0.42, true)
			k.box(Vector3(bw * 0.86, 0.62, 0.14), Vector3(cx, fy + 0.38, cz - bd * 0.5 - 0.08), 0.0)
		# 측면 외부 계단 단순 블록 + 세로 간판
		k.paint(B.CONC_MID, 0.80, 0.0, 0.30)
		k.box(Vector3(1.65, roof_y - base_y, 6.2), Vector3(cx + bw * 0.5 + 0.82, base_y + (roof_y - base_y) * 0.5, cz), 0.0)
		k.glow(SIGN_ORANGE, 0.50, true)
		k.box(Vector3(0.75, 11.0, 0.26), Vector3(cx - bw * 0.5 - 0.45, upper_y + 7.2, cz - bd * 0.5 + 0.4), 0.0)
		# 옥상 파라펫 + 계단실 펜트하우스 + 물탱크
		k.paint(STONE_BEIGE, 0.74, 0.0, 0.26)
		k.box(Vector3(bw, 0.95, bd), Vector3(cx, roof_y + 0.475, cz), 0.0)
		k.paint(B.CONC_MID, 0.78, 0.0, 0.30)
		k.box(Vector3(3.4, 2.7, 3.4), Vector3(cx + 2.8, roof_y + 1.35, cz + 1.6), 0.0)
		k.paint(TANK_STEEL, 0.32, 0.80, 0.20)
		k.cyl(0.95, 1.8, Vector3(cx - 2.6, roof_y + 1.4, cz + 2.2), "y", 6)
		return k

	# 2) 1층 근린상가 기단 (어두운 화강암 기둥 + 사람 키에 맞춘 진열창 2칸 + 상가 로비 입구)
	k.paint(STONE_DARK, 0.68, 0.06, 0.28)
	k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
	# 전면(-Z) 1층 좌·중앙 상점 2칸 + 우측 상가 로비 입구
	var front_z: float = cz - bd * 0.5
	_shop_front_modern(k, Vector3(cx - 3.35, base_y, front_z), 0.0, 4.15, 3.05, B.TRIM_DARK, 1, -0.85, B.TRIM_DARK, true)
	_shop_front_modern(k, Vector3(cx + 0.95, base_y, front_z), 0.0, 3.95, 3.05, SIGN_TEAL, 1, 0.75, SIGN_TEAL, true)
	# 우측 상가 공용 로비 출입구 (사람 키 2.3m 유리문 + 돌출 캐노피)
	_shop_front_modern(k, Vector3(cx + 4.35, base_y, front_z), 0.0, 2.15, 2.85, B.TRIM_ALUM, 1, 0.0, B.TRIM_ALUM, true)
	# 1층 전면 상단 가로 도형 간판 2개 (상점별 구분)
	_geo_sign(k, Vector3(cx - 3.35, base_y + 3.50, front_z), 0.0, 4.20, 0.72, 0.20, SIGN_BURGUNDY, Color("#f2c864"), 0, true)
	_geo_sign(k, Vector3(cx + 0.95, base_y + 3.50, front_z), 0.0, 4.00, 0.72, 0.20, SIGN_TEAL, Color("#8ce8e0"), 1, true)
	_geo_sign(k, Vector3(cx + 4.35, base_y + 3.45, front_z), 0.0, 1.90, 0.56, 0.16, B.TRIM_DARK, Color("#ffe6a8"), 3, true)

	# 좌측(-X) 1층 코너 진열창 2칸 + 후면(+Z) 1층 창문·뒷문·설비함 (네 면 마감!)
	var left_x: float = cx - bw * 0.5
	_shop_front_modern(k, Vector3(left_x, base_y, cz - 2.35), PI * 0.5, 4.20, 3.05, B.TRIM_DARK, 1, 0.95, B.TRIM_DARK, true)
	B.window_unit(k, Vector3(left_x, base_y + 2.05, cz + 2.55), PI * 0.5, 2.40, 1.85, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
	_geo_sign(k, Vector3(left_x, base_y + 3.50, cz - 2.35), PI * 0.5, 4.20, 0.72, 0.20, SIGN_BURGUNDY, Color("#f2c864"), 2, true)
	# 후면(+Z) 1층 창문 2개 + 관리/하역 철문 + 계량기함
	var back_z: float = cz + bd * 0.5
	B.window_unit(k, Vector3(cx - 3.0, base_y + 2.15, back_z), PI, 1.85, 1.55, B.TRIM_DARK, false, 1, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(cx + 0.5, base_y + 2.15, back_z), PI, 1.85, 1.55, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
	if lod == 0:
		# 후면 철문 + 조명 + 배전함 + 전면 볼라드 3개
		k.paint(Color("#4c535b"), 0.50, 0.45, 0.28)
		k.box(Vector3(1.15, 2.20, 0.14), Vector3(cx + 3.6, base_y + 1.10, back_z + 0.04), 0.0)
		k.paint(B.TRIM_ALUM, 0.42, 0.60, 0.22)
		k.box(Vector3(0.85, 1.10, 0.26), Vector3(cx - 4.7, base_y + 1.35, back_z + 0.13), 0.0)
		for bx: float in [-5.8, -1.2, 3.4]:
			k.paint(STONE_DARK, 0.55, 0.25, 0.20)
			k.cyl(0.08, 0.76, Vector3(bx, base_y + 0.38, -6.55), "y", 8)
			k.glow(Color("#ffe8b0"), 0.65, true)
			k.cyl(0.085, 0.10, Vector3(bx, base_y + 0.68, -6.55), "y", 8)

	# 1~2층 구분 석재 돌림띠
	k.paint(STONE_WARM, 0.68, 0.0, 0.24)
	k.box(Vector3(bw + 0.24, 0.24, bd + 0.24), Vector3(cx, upper_y, cz), 0.0)

	# 3) 2~6층 근린상가 본체 (오목 0.24m 창 + 창틀·창턱·멀리온, 네 면 모두 창 마감!)
	# 외부 계단이 붙는 +X 면(side 3)은 계단 참 뒤쪽 벽과 간섭 없이 2베이 창문을 열어 자연 채광 확보
	B.facade_block(k, Vector2(cx, cz), bw, bd, upper_y, upper_floors, f_h, 4, 3, STONE_BEIGE, 0.74, 0.26, B.TRIM_DARK, 8101, {
		"recess": 0.24, "pier_w": 0.54, "corner_w": 0.76, "sill_h": 0.86, "head_h": 0.44,
		"max_win_w": 1.85, "lit_ratio": 0.56, "glass_style": 1, "office_mode": true,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": STONE_WARM.darkened(0.04), "spandrel_proj": 0.04
	})

	# 4) 층마다 도형 간판 (2~6층 스팬드럴 띠에 전면(-Z) + 좌측 코너(-X) 랩어라운드 + 세로 돌출 간판)
	var floor_signs: Array = [
		[SIGN_ORANGE, Color("#ffe082"), 0, SIGN_NAVY, Color("#9ad8ff"), 2],
		[SIGN_GREEN, Color("#c8f5a4"), 1, SIGN_AMBER, Color("#fff0b0"), 3],
		[SIGN_NAVY, Color("#7ae0ff"), 2, SIGN_CORAL, Color("#ffd2c2"), 0],
		[SIGN_TEAL, Color("#b8ffef"), 3, SIGN_ORANGE, Color("#ffe29e"), 1],
		[SIGN_BURGUNDY, Color("#ffd09e"), 0, SIGN_GREEN, Color("#b8f5c4"), 2]
	]
	for f: int in range(upper_floors):
		var sy: float = upper_y + float(f) * f_h + 0.42
		var cfg: Array = floor_signs[f]
		# 전면(-Z) 좌측 대형 도형 간판 + 우측 보조 도형 간판
		_geo_sign(k, Vector3(cx - 2.35, sy, front_z - 0.04), 0.0, 5.10, 0.70, 0.18, cfg[0], cfg[1], int(cfg[2]), true)
		_geo_sign(k, Vector3(cx + 2.95, sy, front_z - 0.04), 0.0, 4.10, 0.70, 0.18, cfg[3], cfg[4], int(cfg[5]), f != 3)
		# 좌측면(-X) 앞쪽 베이에 연계 도형 간판 (세로 돌출 간판과 여유 간격 확보)
		_geo_sign(k, Vector3(left_x - 0.04, sy, cz - 1.55), PI * 0.5, 3.85, 0.68, 0.18, cfg[0], cfg[1], int(cfg[2]) + 1, f % 2 == 0)
		# 후면(+Z) 2~5층 외벽 에어컨 실외기 거치대 (생활감 있는 뒷면 마감)
		if lod == 0 and f < 4:
			var ax: float = cx - 3.6 if f % 2 == 0 else cx + 2.8
			_ac_unit(k, Vector3(ax, sy - 0.20, back_z + 0.26), PI, 0.92)

	# 전면 좌측 모서리 세로 돌출 간판 (2~5층 높이, 4단 도형 라이트박스)
	_blade_sign(
		k,
		Vector3(left_x - 0.04, upper_y + f_h * 2.55, front_z + 0.65),
		0.0,
		0.88,
		11.6,
		0.24,
		[SIGN_TEAL, SIGN_ORANGE, SIGN_NAVY, SIGN_AMBER]
	)

	# 5) +X 측면 외부 계단 (1층~6층 전층 연결, 16x16m 터 안: max x = -0.75 + 5.7 + 1.65 = 6.60m!)
	_exterior_staircase(
		k,
		Vector3(cx + bw * 0.5, 0.0, cz),
		0.0,
		upper_floors,
		base_y,
		g_h,
		f_h,
		1.65,
		6.2,
		B.CONC_LIGHT,
		B.TRIM_DARK
	)

	# 6) 옥상 마감 (비워 두지 않는다!): 녹색 우레탄 방수바닥 + 전면 단차 크라운 파라펫 + 계단실 펜트하우스 + 실외기 4대 + 스텐 물탱크 + 환기구
	B.flat_roof_parapet(k, cx, cz, bw, bd, roof_y, 1.02, STONE_BEIGE, STONE_DARK, ROOF_GREEN)
	# 전면 중앙 단차 장식 크라운 (2000년대 근린상가 특유의 상단 건축 실루엣)
	k.paint(STONE_WARM, 0.70, 0.0, 0.22)
	k.box(Vector3(7.6, 0.72, 0.36), Vector3(cx, roof_y + 1.38, front_z + 0.18), 0.0)
	k.paint(STONE_DARK, 0.52, 0.20, 0.20)
	k.box(Vector3(7.8, 0.12, 0.44), Vector3(cx, roof_y + 1.78, front_z + 0.18), 0.0)
	# 옥상 계단/엘리베이터 탑 (+X 뒤쪽, 외부 계단과 동선 정합)
	B.rooftop_penthouse(k, Vector3(cx + 2.85, roof_y + 0.16, cz + 1.85), Vector3(3.4, 2.75, 3.4), STONE_WARM, STONE_DARK)
	# 옥상 스텐 원통 물탱크 + 공조기 + 실외기 4대 열
	_metal_water_tank(k, Vector3(cx - 3.05, roof_y + 0.16, cz + 2.45), 0.92, 1.75, TANK_STEEL, 0.60)
	B.rooftop_hvac(k, Vector3(cx - 2.65, roof_y + 0.16, cz - 1.85), 2.5, 1.15, 1.6)
	if lod == 0:
		# 상가 층별 에어컨 실외기 4대 일렬 배치 (옥상 강철 거치대 위)
		k.iron()
		k.box(Vector3(4.2, 0.12, 0.55), Vector3(cx + 2.2, roof_y + 0.22, cz - 2.85), 0.0)
		for i: int in range(4):
			_ac_unit(k, Vector3(cx + 0.65 + float(i) * 1.02, roof_y + 0.28, cz - 2.85), 0.0, 1.0)
		# 옥상 배기 굴뚝/환기 팬 2개 + TV/통신 안테나 + 전면 파라펫 은은한 야간 라인등
		k.steel()
		for vx: float in [cx - 4.4, cx - 3.4]:
			k.cyl(0.22, 0.72, Vector3(vx, roof_y + 0.52, cz - 3.6), "y", 8)
			k.cone(0.32, 0.08, 0.22, Vector3(vx, roof_y + 0.96, cz - 3.6), "y", 8)
		k.cyl(0.05, 3.2, Vector3(cx + 2.85, roof_y + 2.91 + 1.6, cz + 1.85), "y", 6)
		k.box(Vector3(1.1, 0.05, 0.05), Vector3(cx + 2.85, roof_y + 5.7, cz + 1.85), 0.0)
		k.glow(Color("#ffecc4"), 0.24, true)
		k.box(Vector3(7.2, 0.10, 0.08), Vector3(cx, roof_y + 1.50, front_z - 0.03), 0.0)
	return k


# ==============================================================================
# 1975 주택·상가·슈퍼용 추가 도우미
# ==============================================================================

# 벽돌/석조 담장 한 구간 (a -> b, 기단 + 벽체 + 기와/석재 두겁 + 옵션 구멍블록)
static func _yard_wall(k: MeshKit, a: Vector3, b: Vector3, h: float, wall_col: Color, cap_col: Color, breeze_top: bool = false) -> void:
	if k.lod >= 2:
		return
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.25:
		return
	var mid: Vector3 = (a + b) * 0.5
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	if k.lod == 1:
		k.paint(wall_col, 0.84, 0.0, 0.34)
		k.box(Vector3(0.24, h, length), Vector3(0.0, h * 0.5, 0.0), 0.0)
		k.xf = keep
		return
	# 하부 화강암 기단
	k.paint(B.GRANITE, 0.80, 0.0, 0.36)
	k.box(Vector3(0.28, 0.30, length), Vector3(0.0, 0.15, 0.0), 0.0)
	# 주 벽돌/석조 담장
	var main_h: float = h - (0.58 if breeze_top else 0.36)
	k.paint(wall_col, 0.84, 0.0, 0.36)
	k.box(Vector3(0.22, main_h, length), Vector3(0.0, 0.30 + main_h * 0.5, 0.0), 0.0)
	# 상단 구멍블록(1970년대 양옥 담장 특징)
	if breeze_top:
		var by: float = 0.30 + main_h
		k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.28)
		var nb: int = maxi(2, int(length / 0.44))
		for i: int in range(nb):
			var pz: float = -length * 0.5 + (float(i) + 0.5) * (length / float(nb))
			k.box(Vector3(0.18, 0.22, 0.08), Vector3(0.0, by + 0.11, pz - 0.14), 0.0)
			k.box(Vector3(0.18, 0.22, 0.08), Vector3(0.0, by + 0.11, pz + 0.14), 0.0)
		k.box(Vector3(0.22, 0.06, length), Vector3(0.0, by + 0.24, 0.0), 0.0)
	# 두겁 (기와/석재 캡)
	k.paint(cap_col, 0.68, 0.04, 0.28)
	k.box(Vector3(0.32, 0.10, length + 0.04), Vector3(0.0, h - 0.03, 0.0), 0.0)
	# 중간 보강 기둥
	var np: int = maxi(2, int(length / 3.4) + 1)
	k.paint(wall_col.darkened(0.06), 0.82, 0.0, 0.36)
	for i: int in range(np):
		var pz: float = -length * 0.5 + float(i) * (length / float(np - 1))
		k.box(Vector3(0.32, h + 0.08, 0.32), Vector3(0.0, (h + 0.08) * 0.5, pz), 0.0)
	k.xf = keep


# 양옥 대문 (기둥 2본 + 철제 양개 대문 + 기둥 문주등)
static func _iron_gate(k: MeshKit, pos: Vector3, w: float, h: float, pillar_col: Color, gate_col: Color = Color("#243036")) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, pos)
	var ph: float = h + 0.28
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * (w * 0.5 + 0.24)
		k.paint(pillar_col, 0.78, 0.0, 0.32)
		k.box(Vector3(0.46, ph, 0.46), Vector3(px, ph * 0.5, 0.0), 0.0)
		k.paint(B.LIMESTONE, 0.66, 0.0, 0.24)
		k.box(Vector3(0.56, 0.12, 0.56), Vector3(px, ph + 0.06, 0.0), 0.0)
		if k.lod == 0:
			# 문주등 (야간 점등)
			k.iron()
			k.box(Vector3(0.22, 0.08, 0.22), Vector3(px, ph + 0.16, 0.0), 0.0)
			k.glow(Color("#ffe2a0"), 0.52, true)
			k.box(Vector3(0.18, 0.22, 0.18), Vector3(px, ph + 0.31, 0.0), 0.0)
			k.iron()
			k.cone(0.17, 0.03, 0.10, Vector3(px, ph + 0.46, 0.0), "y", 4)
	# 철제 양개 대문 문짝
	k.paint(gate_col, 0.48, 0.55, 0.24)
	if k.lod == 1:
		k.box(Vector3(w, h, 0.08), Vector3(0.0, h * 0.5, 0.0), 0.0)
		k.xf = keep
		return
	# 하부 철판 + 상부 세로 창살
	k.box(Vector3(w - 0.08, h * 0.48, 0.07), Vector3(0.0, h * 0.26, 0.0), 0.0)
	k.box(Vector3(w, 0.07, 0.08), Vector3(0.0, h - 0.035, 0.0), 0.0)
	k.box(Vector3(w, 0.07, 0.08), Vector3(0.0, h * 0.52, 0.0), 0.0)
	k.box(Vector3(0.08, h, 0.08), Vector3(0.0, h * 0.5, 0.0), 0.0)
	var nbars: int = maxi(6, int(w / 0.24))
	for i: int in range(1, nbars):
		var bx: float = -w * 0.5 + float(i) * (w / float(nbars))
		k.box(Vector3(0.03, h * 0.48, 0.035), Vector3(bx, h * 0.76, 0.0), 0.0)
	k.xf = keep


# 아래로 자연스럽게 경사진 줄무늬 천막/차양 (로컬 -Z 방향으로 앞으로 내려옴)
static func _striped_awning(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	depth: float,
	drop: float,
	col_a: Color,
	col_b: Color,
	stripes_count: int = 8,
	valance_h: float = 0.28,
	poles: bool = false,
	pole_ground_y: float = 0.0
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var slope_len: float = sqrt(depth * depth + drop * drop)
	# Godot에서 +X(Vector3.RIGHT) 기준 음수 회전(-tilt)이 -Z 방향을 아래(-Y)로 기울인다
	var tilt: float = -atan2(drop, depth)
	var n_st: int = stripes_count if k.lod == 0 else maxi(4, stripes_count / 2)
	var sw: float = w / float(n_st)
	for i: int in range(n_st):
		var sx: float = -w * 0.5 + (float(i) + 0.5) * sw
		k.paint(col_a if i % 2 == 0 else col_b, 0.78, 0.0, 0.20)
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(sx, -drop * 0.5, -depth * 0.5))
		k.box(Vector3(sw + 0.004, 0.08, slope_len), Vector3.ZERO, 0.0)
		k.xf = sk
		if valance_h > 0.02:
			k.box(Vector3(sw + 0.004, valance_h, 0.055), Vector3(sx, -drop - valance_h * 0.5, -depth), 0.0)
	if poles:
		var pole_top: float = -drop - 0.02
		var pole_h: float = maxf(0.5, (pos.y + pole_top) - pole_ground_y)
		k.paint(B.TRIM_ALUM, 0.38, 0.72, 0.22)
		var px_list: Array = [-w * 0.48, -w * 0.18, w * 0.18, w * 0.48] if w > 8.0 else [-w * 0.46, w * 0.46]
		for px: float in px_list:
			k.cyl(0.052, pole_h, Vector3(px, pole_top - pole_h * 0.5, -depth + 0.08), "y", 8 if k.lod == 0 else 5)
		k.box(Vector3(w, 0.075, 0.075), Vector3(0.0, pole_top - 0.02, -depth + 0.08), 0.0)
	elif k.lod == 0:
		# 벽 고정 경사 지지대 2본
		k.iron()
		for sx: float in [-w * 0.44, w * 0.44]:
			k.tube([Vector3(sx, -drop - 0.35, -0.04), Vector3(sx, -drop - 0.02, -depth * 0.90)], 0.028, 5)
	k.xf = keep


# 1975 양옥 특유의 옥상 처마 기와 띠(Mansard-like short ceramic tile skirt around flat roof)
static func _tile_eave_skirt(k: MeshKit, cx: float, cz: float, w: float, d: float, y0: float, h: float, overhang: float, tile_col: Color) -> void:
	var ow: float = w + overhang * 2.0
	var od: float = d + overhang * 2.0
	k.paint(tile_col, 0.54, 0.08, 0.26)
	var r0: Array = [
		Vector3(cx - ow * 0.5, y0, cz - od * 0.5),
		Vector3(cx + ow * 0.5, y0, cz - od * 0.5),
		Vector3(cx + ow * 0.5, y0, cz + od * 0.5),
		Vector3(cx - ow * 0.5, y0, cz + od * 0.5)
	]
	var r1: Array = [
		Vector3(cx - w * 0.5, y0 + h, cz - d * 0.5),
		Vector3(cx + w * 0.5, y0 + h, cz - d * 0.5),
		Vector3(cx + w * 0.5, y0 + h, cz + d * 0.5),
		Vector3(cx - w * 0.5, y0 + h, cz + d * 0.5)
	]
	k.loft([r0, r1], true, true, true, 0.35)
	if k.lod == 0:
		# 기와 골 리브 장식 (경사면에 밀착, Vector3.BACK = +Z 기준으로 부호 정확히 정합)
		k.paint(tile_col.darkened(0.18), 0.58, 0.06, 0.28)
		var slope_len: float = sqrt(overhang * overhang + h * h) * 0.90
		var ang: float = atan2(overhang, h)
		var nx: int = clampi(int(w / 0.85), 4, 12)
		for i: int in range(nx):
			var rx: float = cx - w * 0.44 + (float(i) + 0.5) * (w * 0.88 / float(nx))
			for sz: float in [-1.0, 1.0]:
				var rk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -sz * ang), Vector3(rx, y0 + h * 0.5, cz + sz * (d * 0.5 + overhang * 0.52)))
				k.box(Vector3(0.055, slope_len, 0.06), Vector3.ZERO, 0.0)
				k.xf = rk
		var nz: int = clampi(int(d / 0.85), 3, 10)
		for j: int in range(nz):
			var rz: float = cz - d * 0.44 + (float(j) + 0.5) * (d * 0.88 / float(nz))
			for sx: float in [-1.0, 1.0]:
				var rk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.BACK, sx * ang), Vector3(cx + sx * (w * 0.5 + overhang * 0.52), y0 + h * 0.5, rz))
				k.box(Vector3(0.06, slope_len, 0.055), Vector3.ZERO, 0.0)
				k.xf = rk


# ==============================================================================
# 1a. b1975_house_a: 1975 적벽돌 2층 양옥, 옥상 파란 물탱크와 벽돌 담장·철제 대문
#     터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~10.2m
# ==============================================================================
static func _b1975_house_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_h: float = 0.54
	var f1_y: float = base_y + plinth_h  # 0.68
	var f1_h: float = 2.95
	var f2_y: float = f1_y + f1_h        # 3.63
	var f2_h: float = 2.85
	var roof_y: float = f2_y + f2_h      # 6.48
	var hx: float = -0.25
	var hz: float = 1.35
	var hw: float = 9.0
	var hd: float = 7.4

	# 1) 대지 바닥(마당 콘크리트 + 좌측 작은 화단 잔디)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.34)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.16)
	k.box(Vector3(4.6, 0.08, 3.8), Vector3(-4.0, base_y + 0.04, -4.4), 0.0)
	k.box(Vector3(2.4, 0.08, 5.4), Vector3(5.2, base_y + 0.04, 1.2), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(B.GRANITE, 0.80, 0.0, 0.36)
		k.box(Vector3(hw + 0.3, plinth_h, hd + 0.3), Vector3(hx, base_y + plinth_h * 0.5, hz), 0.0)
		k.paint(B.BRICK_RED, 0.84, 0.0, 0.38)
		k.box(Vector3(hw, f1_h + f2_h, hd), Vector3(hx, f1_y + (f1_h + f2_h) * 0.5, hz), 0.0)
		k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.28)
		k.box(Vector3(hw + 0.5, 0.28, hd + 0.5), Vector3(hx, f2_y, hz), 0.0)
		k.box(Vector3(hw + 0.5, 0.85, hd + 0.5), Vector3(hx, roof_y + 0.425, hz), 0.0)
		B.set_glass(k, true, 0, 0.26)
		for fy: float in [f1_y + 1.55, f2_y + 1.45]:
			k.box(Vector3(hw * 0.78, 1.25, hd + 0.08), Vector3(hx, fy, hz), 0.0)
			k.box(Vector3(hw + 0.08, 1.25, hd * 0.70), Vector3(hx, fy, hz), 0.0)
		# 옥상 파란 물탱크 + 담장 단순 띠
		k.paint(TANK_BLUE, 0.48, 0.08, 0.20)
		k.cyl(0.85, 1.55, Vector3(hx + 2.4, roof_y + 1.35, hz + 1.4), "y", 6)
		k.paint(B.BRICK_DARK, 0.84, 0.0, 0.38)
		k.box(Vector3(14.0, 1.45, 0.28), Vector3(0.0, base_y + 0.725, -6.9), 0.0)
		k.box(Vector3(14.0, 1.45, 0.28), Vector3(0.0, base_y + 0.725, 6.9), 0.0)
		k.box(Vector3(0.28, 1.45, 13.6), Vector3(-6.9, base_y + 0.725, 0.0), 0.0)
		k.box(Vector3(0.28, 1.45, 13.6), Vector3(6.9, base_y + 0.725, 0.0), 0.0)
		return k

	# 2) 화강암 기단 + 1층 적벽돌 본체 (네 면 모두 오목 창문 마감)
	k.paint(B.GRANITE, 0.80, 0.0, 0.38)
	k.box(Vector3(hw + 0.32, plinth_h, hd + 0.32), Vector3(hx, base_y + plinth_h * 0.5, hz), 0.0)
	B.facade_block(k, Vector2(hx, hz), hw, hd, f1_y, 1, f1_h, 3, 2, B.BRICK_RED, 0.84, 0.38, B.TRIM_CREAM, 8201, {
		"recess": 0.22, "pier_w": 0.65, "corner_w": 0.78, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.65, "lit_ratio": 0.65, "mullions": true, "sills": true, "headers": true,
		"sides": [1, 2, 3]
	})
	# 전면 1층: 좌측 넓은 거실창 + 우측 현관 포치와 사람 키 현관문(2.18m)
	var front_z: float = hz - hd * 0.5
	k.paint(B.BRICK_RED, 0.84, 0.0, 0.38)
	k.box(Vector3(hw, f1_h, 0.34), Vector3(hx, f1_y + f1_h * 0.5, front_z + 0.17), 0.0)
	B.window_unit(k, Vector3(hx - 2.15, f1_y + 1.56, front_z), 0.0, 2.55, 1.58, B.TRIM_CREAM, true, 0, Color(0, 0, 0, 0), true)
	# 현관 포치 계단 + 캐노피 + 원목 유리문
	var porch_x: float = hx + 2.35
	k.paint(B.GRANITE, 0.78, 0.0, 0.34)
	k.box(Vector3(2.8, plinth_h, 1.75), Vector3(porch_x, base_y + plinth_h * 0.5, front_z - 0.85), 0.0)
	for st: int in range(3):
		var sd: float = 0.82 - float(st) * 0.24
		k.box(Vector3(1.65, 0.17, sd), Vector3(porch_x, base_y + 0.085 + float(st) * 0.17, front_z - 1.72 - sd * 0.5), 0.0)
	k.paint(Color("#4c2e1c"), 0.56, 0.0, 0.22)
	k.box(Vector3(1.16, 2.18, 0.14), Vector3(porch_x, f1_y + 1.09, front_z - 0.03), 0.0)
	B.set_glass(k, true, 0, 0.30)
	k.box(Vector3(0.54, 1.25, 0.06), Vector3(porch_x, f1_y + 1.32, front_z - 0.09), 0.0)
	k.paint(B.CONC_LIGHT, 0.74, 0.0, 0.26)
	k.box(Vector3(3.0, 0.22, 1.90), Vector3(porch_x, f2_y - 0.06, front_z - 0.90), 0.0)
	k.iron()
	k.cyl(0.08, f1_h - 0.15, Vector3(porch_x + 1.32, f1_y + (f1_h - 0.15) * 0.5, front_z - 1.68), "y", 8)
	if lod == 0:
		k.glow(Color("#ffe2a4"), 0.65, true)
		k.box(Vector3(0.16, 0.22, 0.14), Vector3(porch_x - 0.86, f1_y + 2.02, front_z - 0.08), 0.0)

	# 1~2층 테라조 콘크리트 슬래브 띠 (0.28m 돌출)
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.28)
	k.box(Vector3(hw + 0.48, 0.28, hd + 0.48), Vector3(hx, f2_y, hz), 0.0)

	# 3) 2층 적벽돌·크림 콘크리트 본체 + 전면 발코니
	B.facade_block(k, Vector2(hx, hz), hw, hd, f2_y, 1, f2_h, 3, 2, B.BRICK_RED, 0.84, 0.36, B.TRIM_CREAM, 8202, {
		"recess": 0.22, "pier_w": 0.62, "corner_w": 0.76, "sill_h": 0.76, "head_h": 0.42,
		"max_win_w": 1.60, "lit_ratio": 0.52, "mullions": true, "sills": true, "headers": true
	})
	B.balcony(k, Vector3(hx - 1.95, f2_y + 0.04, front_z), 0.0, 3.65, 1.10, B.CONC_LIGHT, B.TRIM_WHITE, false)

	# 4) 옥상 (녹색 방수 바닥 + 파라펫 + 파란 FRP 물탱크 + 옥탑 계단실 + 벽돌 굴뚝 + TV 안테나 + 실외기)
	B.flat_roof_parapet(k, hx, hz, hw, hd, roof_y, 0.96, B.CONC_LIGHT, TILE_RED, ROOF_GREEN)
	B.rooftop_penthouse(k, Vector3(hx - 2.3, roof_y + 0.16, hz + 1.45), Vector3(2.5, 2.25, 2.6), B.CONC_LIGHT, TILE_RED)
	_metal_water_tank(k, Vector3(hx + 2.45, roof_y + 0.16, hz + 1.35), 0.86, 1.55, TANK_BLUE, 0.55)
	B.chimney(k, Vector3(hx + 3.4, roof_y + 0.16, hz - 1.8), 0.68, 0.68, 2.15, B.BRICK_DARK, 1)
	if lod == 0:
		_ac_unit(k, Vector3(hx - 2.6, roof_y + 0.16, hz - 2.2), 0.0, 0.95)
		_ac_unit(k, Vector3(hx + 0.6, roof_y + 0.16, hz - 2.2), 0.0, 0.95)
		# 옥상 TV 야기 안테나 + 장독대/화분 2개
		k.steel()
		k.cyl(0.04, 2.8, Vector3(hx - 2.3, roof_y + 2.41 + 1.4, hz + 1.45), "y", 6)
		k.box(Vector3(1.25, 0.04, 0.04), Vector3(hx - 2.3, roof_y + 4.95, hz + 1.45), 0.0)
		k.box(Vector3(0.85, 0.04, 0.04), Vector3(hx - 2.3, roof_y + 4.55, hz + 1.45), 0.0)
		# 옥상 화분
		k.paint(TILE_TERRACOTTA, 0.78, 0.0, 0.25)
		k.box(Vector3(1.6, 0.42, 0.52), Vector3(hx - 0.3, roof_y + 0.37, hz - 2.8), 0.0)
		B.bush(k, Vector3(hx - 0.3, roof_y + 0.58, hz - 2.8), 0.48, 8211, B.FOLIAGE_B)

	# 5) 4면 벽돌 담장 + 전면 철제 대문 + 마당 나무와 관목
	var wz: float = 6.9
	_yard_wall(k, Vector3(-6.9, base_y, -wz), Vector3(0.45, base_y, -wz), 1.55, B.BRICK_RED, TILE_RED, false)
	_yard_wall(k, Vector3(3.75, base_y, -wz), Vector3(6.9, base_y, -wz), 1.55, B.BRICK_RED, TILE_RED, false)
	_iron_gate(k, Vector3(2.10, base_y, -wz), 2.80, 1.65, B.BRICK_DARK, Color("#24333a"))
	_yard_wall(k, Vector3(-6.9, base_y, -wz), Vector3(-6.9, base_y, wz), 1.55, B.BRICK_RED, TILE_RED, false)
	_yard_wall(k, Vector3(6.9, base_y, -wz), Vector3(6.9, base_y, wz), 1.55, B.BRICK_RED, TILE_RED, false)
	_yard_wall(k, Vector3(-6.9, base_y, wz), Vector3(6.9, base_y, wz), 1.55, B.BRICK_RED, TILE_RED, false)
	B.tree_organic(k, Vector3(-4.6, base_y + 0.08, -4.6), 5.0, 1.62, 8221, B.FOLIAGE_A, B.FOLIAGE_B)
	B.bush(k, Vector3(-2.4, base_y + 0.08, -5.6), 0.56, 8222, B.FOLIAGE_B)
	B.bush(k, Vector3(5.3, base_y + 0.08, -4.2), 0.54, 8223, B.FOLIAGE_A)
	return k


# ==============================================================================
# 1b. b1975_house_b: 1975 L자 양옥(청기와 처마 띠, 스텐 물탱크, 구멍블록 담장)
#     터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~10.4m
# ==============================================================================
static func _b1975_house_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_h: float = 0.48
	var f1_y: float = base_y + plinth_h  # 0.62
	var f1_h: float = 2.95
	var f2_y: float = f1_y + f1_h        # 3.57
	var f2_h: float = 2.85
	var roof_y: float = f2_y + f2_h      # 6.42

	# 1) 대지 바닥 + 전면 진입로 + 마당 잔디
	k.paint(B.CONC_LIGHT, 0.85, 0.0, 0.30)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.15)
	k.box(Vector3(5.0, 0.08, 3.6), Vector3(3.6, base_y + 0.04, -4.4), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(STONE_WARM, 0.80, 0.0, 0.32)
		k.box(Vector3(9.6, f1_h + plinth_h, 6.4), Vector3(0.0, base_y + (f1_h + plinth_h) * 0.5, 1.9), 0.0)
		k.box(Vector3(4.6, f1_h + plinth_h, 3.4), Vector3(-2.5, base_y + (f1_h + plinth_h) * 0.5, -2.5), 0.0)
		k.paint(TILE_CREAM, 0.78, 0.0, 0.28)
		k.box(Vector3(9.6, f2_h, 6.4), Vector3(0.0, f2_y + f2_h * 0.5, 1.9), 0.0)
		k.box(Vector3(4.6, f2_h, 3.4), Vector3(-2.5, f2_y + f2_h * 0.5, -2.5), 0.0)
		B.set_glass(k, true, 0, 0.26)
		k.box(Vector3(8.2, 1.25, 6.5), Vector3(0.0, f2_y + 1.45, 1.9), 0.0)
		k.box(Vector3(9.7, 1.25, 4.8), Vector3(0.0, f2_y + 1.45, 1.9), 0.0)
		_tile_eave_skirt(k, 0.0, 1.9, 9.6, 6.4, roof_y - 0.1, 0.92, 0.55, ROOF_BLUE)
		_tile_eave_skirt(k, -2.5, -2.5, 4.6, 3.4, roof_y - 0.1, 0.92, 0.45, ROOF_BLUE)
		k.paint(TANK_STEEL, 0.32, 0.80, 0.20)
		k.cyl(0.82, 1.55, Vector3(2.8, roof_y + 1.35, 2.2), "y", 6)
		k.paint(STONE_WARM, 0.82, 0.0, 0.32)
		k.box(Vector3(14.0, 1.45, 0.28), Vector3(0.0, base_y + 0.725, -6.9), 0.0)
		k.box(Vector3(14.0, 1.45, 0.28), Vector3(0.0, base_y + 0.725, 6.9), 0.0)
		k.box(Vector3(0.28, 1.45, 13.6), Vector3(-6.9, base_y + 0.725, 0.0), 0.0)
		k.box(Vector3(0.28, 1.45, 13.6), Vector3(6.9, base_y + 0.725, 0.0), 0.0)
		return k

	# 2) L자 1층 석재 기단 + 황토벽돌 본채(뒤) + 좌측 돌출 차고/응접실 날개(앞)
	k.paint(B.GRANITE, 0.80, 0.0, 0.36)
	k.box(Vector3(9.8, plinth_h, 6.6), Vector3(0.0, base_y + plinth_h * 0.5, 1.9), 0.0)
	k.box(Vector3(4.8, plinth_h, 3.6), Vector3(-2.5, base_y + plinth_h * 0.5, -2.5), 0.0)
	B.facade_block(k, Vector2(0.0, 1.9), 9.6, 6.4, f1_y, 1, f1_h, 3, 2, B.BRICK_OCHRE, 0.84, 0.36, B.TRIM_CREAM, 8251, {
		"recess": 0.22, "pier_w": 0.62, "corner_w": 0.74, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.55, "lit_ratio": 0.58, "mullions": true, "sills": true, "headers": true
	})
	B.facade_block(k, Vector2(-2.5, -2.5), 4.6, 3.4, f1_y, 1, f1_h, 1, 1, B.BRICK_OCHRE, 0.84, 0.36, B.TRIM_CREAM, 8252, {
		"recess": 0.22, "pier_w": 0.55, "corner_w": 0.68, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 2.20, "lit_ratio": 0.75, "mullions": true, "sills": true, "headers": true,
		"sides": [0, 2, 3]
	})
	# 안쪽 코너 현관 (x = +1.4, z = -1.3) + 계단 + 현관문
	k.paint(B.GRANITE, 0.76, 0.0, 0.34)
	k.box(Vector3(2.4, plinth_h, 1.55), Vector3(1.5, base_y + plinth_h * 0.5, -2.05), 0.0)
	for st: int in range(3):
		var sd: float = 0.78 - float(st) * 0.22
		k.box(Vector3(1.55, 0.16, sd), Vector3(1.5, base_y + 0.08 + float(st) * 0.16, -2.82 - sd * 0.5), 0.0)
	k.paint(Color("#473022"), 0.54, 0.0, 0.22)
	k.box(Vector3(1.12, 2.18, 0.14), Vector3(1.5, f1_y + 1.09, -1.32), 0.0)
	B.set_glass(k, true, 0, 0.28)
	k.box(Vector3(0.56, 1.25, 0.06), Vector3(1.5, f1_y + 1.32, -1.38), 0.0)

	# 3) 2층 크림 회벽(테라조) 본채 + 좌측 돌출 날개 + 코너 발코니
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.26)
	k.box(Vector3(9.9, 0.24, 6.7), Vector3(0.0, f2_y, 1.9), 0.0)
	k.box(Vector3(4.9, 0.24, 3.7), Vector3(-2.5, f2_y, -2.5), 0.0)
	B.facade_block(k, Vector2(0.0, 1.9), 9.6, 6.4, f2_y, 1, f2_h, 3, 2, TILE_CREAM, 0.78, 0.28, B.TRIM_DARK, 8255, {
		"recess": 0.22, "pier_w": 0.60, "corner_w": 0.74, "sill_h": 0.76, "head_h": 0.42,
		"max_win_w": 1.55, "lit_ratio": 0.52, "mullions": true, "sills": true, "headers": true
	})
	B.facade_block(k, Vector2(-2.5, -2.5), 4.6, 3.4, f2_y, 1, f2_h, 1, 1, TILE_CREAM, 0.78, 0.28, B.TRIM_DARK, 8256, {
		"recess": 0.22, "pier_w": 0.55, "corner_w": 0.68, "sill_h": 0.76, "head_h": 0.42,
		"max_win_w": 2.15, "lit_ratio": 0.62, "mullions": true, "sills": true, "headers": true,
		"sides": [0, 2, 3]
	})
	B.balcony(k, Vector3(2.2, f2_y + 0.04, -1.30), 0.0, 4.4, 1.25, B.CONC_LIGHT, B.TRIM_DARK, false)

	# 4) 옥상: 1975 양옥 특유의 청기와 처마 띠 + 평옥상 + 스텐 물탱크 + 계단실 + 굴뚝 + 실외기
	_tile_eave_skirt(k, 0.0, 1.9, 9.6, 6.4, roof_y - 0.10, 0.95, 0.54, ROOF_BLUE)
	_tile_eave_skirt(k, -2.5, -2.5, 4.6, 3.4, roof_y - 0.10, 0.95, 0.46, ROOF_BLUE)
	k.paint(ROOF_GREEN, 0.66, 0.0, 0.24)
	k.box(Vector3(9.2, 0.16, 6.0), Vector3(0.0, roof_y + 0.85, 1.9), 0.0)
	k.box(Vector3(4.2, 0.16, 3.0), Vector3(-2.5, roof_y + 0.85, -2.5), 0.0)
	B.rooftop_penthouse(k, Vector3(-2.4, roof_y + 0.93, 2.3), Vector3(2.3, 2.15, 2.4), TILE_CREAM, ROOF_BLUE)
	_metal_water_tank(k, Vector3(2.6, roof_y + 0.93, 2.1), 0.84, 1.55, TANK_STEEL, 0.55)
	B.chimney(k, Vector3(3.6, roof_y + 0.93, 0.2), 0.64, 0.64, 2.05, B.BRICK_OCHRE, 1)
	if lod == 0:
		_ac_unit(k, Vector3(-2.5, roof_y + 0.93, -2.4), 0.0, 0.95)
		k.steel()
		k.cyl(0.04, 2.6, Vector3(-2.4, roof_y + 3.08 + 1.3, 2.3), "y", 6)
		k.box(Vector3(1.15, 0.04, 0.04), Vector3(-2.4, roof_y + 5.4, 2.3), 0.0)
		# 옥상 빨래 건조대(생활감)
		for lx: float in [0.1, 1.5]:
			k.cyl(0.03, 1.35, Vector3(lx, roof_y + 1.60, 0.2), "y", 6)
		k.cyl(0.025, 1.45, Vector3(0.8, roof_y + 2.24, 0.2), "x", 6)

	# 5) 구멍블록 장식 황토/석재 담장 + 철제 대문 + 정원 나무
	var wz: float = 6.9
	_yard_wall(k, Vector3(-6.9, base_y, -wz), Vector3(-0.35, base_y, -wz), 1.62, STONE_WARM, ROOF_BLUE, true)
	_yard_wall(k, Vector3(3.15, base_y, -wz), Vector3(6.9, base_y, -wz), 1.62, STONE_WARM, ROOF_BLUE, true)
	_iron_gate(k, Vector3(1.40, base_y, -wz), 2.90, 1.65, B.BRICK_OCHRE, Color("#2c3840"))
	_yard_wall(k, Vector3(-6.9, base_y, -wz), Vector3(-6.9, base_y, wz), 1.58, STONE_WARM, ROOF_BLUE, true)
	_yard_wall(k, Vector3(6.9, base_y, -wz), Vector3(6.9, base_y, wz), 1.58, STONE_WARM, ROOF_BLUE, true)
	_yard_wall(k, Vector3(-6.9, base_y, wz), Vector3(6.9, base_y, wz), 1.58, STONE_WARM, ROOF_BLUE, true)
	B.tree_organic(k, Vector3(4.6, base_y + 0.08, -4.4), 5.2, 1.68, 8261, B.FOLIAGE_B, B.FOLIAGE_A)
	B.bush(k, Vector3(2.4, base_y + 0.08, -5.6), 0.56, 8262, B.FOLIAGE_A)
	B.bush(k, Vector3(-5.6, base_y + 0.08, -5.2), 0.55, 8263, B.FOLIAGE_B)
	return k


# ==============================================================================
# 2. b1975_shop_a: 1975 3층 근린상가, 돌출 간판(도형), 옥상 실외기 다수
#    터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~13.8m
# ==============================================================================
static func _b1975_shop_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 3.85
	var f_h: float = 3.10
	var upper_y: float = base_y + g_h         # 3.99
	var roof_y: float = upper_y + f_h * 2.0   # 10.19
	var cx: float = 0.0
	var cz: float = 0.45
	var bw: float = 11.8
	var bd: float = 10.2
	var front_z: float = cz - bd * 0.5
	var back_z: float = cz + bd * 0.5

	# 1) 보도 콘크리트 대지
	k.paint(B.CONC_MID, 0.86, 0.0, 0.36)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.28)
	k.box(Vector3(13.6, 0.04, 2.0), Vector3(0.0, base_y + 0.02, -5.8), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(B.CONC_RAW, 0.82, 0.0, 0.38)
		k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
		B.set_glass(k, true, 0, 0.32)
		k.box(Vector3(bw * 0.86, 2.35, bd + 0.08), Vector3(cx, base_y + 1.45, cz), 0.0)
		k.paint(TILE_CREAM, 0.80, 0.0, 0.34)
		k.box(Vector3(bw, f_h * 2.0, bd), Vector3(cx, upper_y + f_h, cz), 0.0)
		for f: int in range(2):
			B.set_glass(k, f == 0, 2, 0.25)
			k.box(Vector3(bw * 0.82, 1.30, bd + 0.08), Vector3(cx, upper_y + float(f) * f_h + 1.55, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.30, bd * 0.72), Vector3(cx, upper_y + float(f) * f_h + 1.55, cz), 0.0)
		# 돌출 간판 + 옥상 계단실·물탱크·실외기 덩어리
		k.glow(SIGN_ORANGE, 0.28, true)
		k.box(Vector3(0.85, 6.2, 0.24), Vector3(-bw * 0.5 - 0.50, upper_y + 3.1, front_z + 0.4), 0.0)
		k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.32)
		k.box(Vector3(bw, 0.95, bd), Vector3(cx, roof_y + 0.475, cz), 0.0)
		k.box(Vector3(3.2, 2.5, 3.0), Vector3(3.2, roof_y + 1.25, 2.0), 0.0)
		k.paint(TANK_BLUE, 0.48, 0.08, 0.20)
		k.cyl(0.85, 1.6, Vector3(-3.2, roof_y + 1.2, 2.2), "y", 6)
		return k

	# 2) 1층 1975 상가 (좌측 복고 줄무늬 차양 상점 + 중앙 진열창 상점 + 우측 2·3층 계단 입구)
	k.paint(B.CONC_RAW, 0.82, 0.0, 0.38)
	k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
	_shop_front_modern(k, Vector3(-3.45, base_y, front_z), 0.0, 4.25, 3.05, B.TRIM_GREEN, 0, 0.85, Color(0, 0, 0, 0), true)
	_striped_awning(k, Vector3(-3.45, base_y + 3.08, front_z - 0.04), 0.0, 4.25, 1.35, 0.48, SIGN_GREEN, B.TRIM_CREAM, 8, 0.24, false, base_y)
	_shop_front_modern(k, Vector3(1.15, base_y, front_z), 0.0, 4.20, 3.05, B.TRIM_BRONZE, 2, -0.75, Color("#6e4c36"), true)
	# 우측 계단실 출입구 (사람 키 2.2m 유리문 + 세로 채광 유리블록)
	_shop_front_modern(k, Vector3(4.55, base_y, front_z), 0.0, 2.00, 2.75, B.TRIM_DARK, 0, 0.0, B.CONC_MID, true)
	# 1층 전면 간판 (오른쪽 상점 위 + 계단 입구 위)
	_geo_sign(k, Vector3(1.15, base_y + 3.45, front_z), 0.0, 4.25, 0.68, 0.20, SIGN_AMBER, Color("#fff2b8"), 0, true)
	_geo_sign(k, Vector3(-3.45, base_y + 3.55, front_z), 0.0, 4.25, 0.62, 0.18, SIGN_GREEN, Color("#d4f5b8"), 3, true)
	# 측면·후면 1층 마감
	for sx: float in [-1.0, 1.0]:
		for bz: float in [-2.0, 2.2]:
			B.window_unit(k, Vector3(sx * bw * 0.5, base_y + 2.05, cz + bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.85, 1.65, B.TRIM_DARK, bz < 0.0, 2, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(-2.6, base_y + 2.05, back_z), PI, 1.95, 1.55, B.TRIM_DARK, false, 2, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(1.0, base_y + 2.05, back_z), PI, 1.95, 1.55, B.TRIM_DARK, true, 2, Color(0, 0, 0, 0), true)
	if lod == 0:
		# 후면 철문 + 배수 파이프
		k.paint(Color("#474d54"), 0.55, 0.45, 0.30)
		k.box(Vector3(1.10, 2.15, 0.12), Vector3(4.1, base_y + 1.08, back_z + 0.04), 0.0)
		k.steel()
		k.cyl(0.06, roof_y - base_y, Vector3(-5.5, base_y + (roof_y - base_y) * 0.5, back_z + 0.12), "y", 6)

	# 3) 2~3층 적갈색/크림 모자이크 타일 상가 본체 + 수평 차양 콘크리트 띠 + 오목 창문 4면 마감
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.32)
	k.box(Vector3(bw + 0.34, 0.26, bd + 0.34), Vector3(cx, upper_y, cz), 0.0)
	B.facade_block(k, Vector2(cx, cz), bw, bd, upper_y, 2, f_h, 4, 3, TILE_CREAM, 0.80, 0.34, B.TRIM_BRONZE, 8301, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.78, "sill_h": 0.84, "head_h": 0.44,
		"max_win_w": 1.85, "lit_ratio": 0.55, "glass_style": 2,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": TILE_BROWN, "spandrel_proj": 0.06
	})
	# 2·3층 가로 도형 간판 + 좌·우 돌출 간판 2기!
	_geo_sign(k, Vector3(-2.6, upper_y + 0.42, front_z - 0.06), 0.0, 5.2, 0.68, 0.18, SIGN_NAVY, Color("#98dcff"), 1, true)
	_geo_sign(k, Vector3(3.0, upper_y + 0.42, front_z - 0.06), 0.0, 4.4, 0.68, 0.18, SIGN_CORAL, Color("#ffe0b2"), 2, true)
	_geo_sign(k, Vector3(0.0, upper_y + f_h + 0.42, front_z - 0.06), 0.0, 8.8, 0.68, 0.18, SIGN_TEAL, Color("#b8ffec"), 0, true)
	# 좌측 세로 돌출 간판 (2~3층 관통) + 우측 소형 돌출 사각 간판
	_blade_sign(k, Vector3(-bw * 0.5 - 0.06, upper_y + f_h * 1.05, front_z + 0.65), 0.0, 0.92, 6.2, 0.24, [SIGN_ORANGE, SIGN_NAVY, SIGN_AMBER])
	_blade_sign(k, Vector3(bw * 0.5 + 0.06, upper_y + f_h * 0.65, front_z + 0.85), PI, 0.80, 2.6, 0.22, [SIGN_BURGUNDY, SIGN_TEAL])

	# 4) 옥상: 옥상 실외기 5대(강철 가대+덕트) + 계단실 펜트하우스 + 파란 물탱크 + 옥상 기하 간판 프레임 + 환기구
	B.flat_roof_parapet(k, cx, cz, bw, bd, roof_y, 0.96, TILE_CREAM, TILE_BROWN, ROOF_GREEN)
	B.rooftop_penthouse(k, Vector3(3.4, roof_y + 0.16, 2.2), Vector3(3.2, 2.55, 3.0), B.CONC_LIGHT, TILE_BROWN)
	_metal_water_tank(k, Vector3(-3.3, roof_y + 0.16, 2.3), 0.88, 1.65, TANK_BLUE, 0.55)
	B.rooftop_hvac(k, Vector3(-0.2, roof_y + 0.16, 2.0), 2.3, 1.10, 1.5)
	# 옥상 전면 대형 실외기 5대 일렬 배치 (1975 상가 옥상 실외기 특징!)
	if lod < 2:
		k.iron()
		k.box(Vector3(6.4, 0.14, 0.65), Vector3(-1.4, roof_y + 0.23, -2.4), 0.0)
	if lod == 0:
		for i: int in range(5):
			_ac_unit(k, Vector3(-3.8 + float(i) * 1.20, roof_y + 0.30, -2.4), 0.0, 1.12)
		# 실외기 연결 냉매 덕트 + 옥상 환기통 2개
		k.paint(Color("#7c848c"), 0.50, 0.55, 0.28)
		k.box(Vector3(6.2, 0.20, 0.22), Vector3(-1.4, roof_y + 0.36, -1.85), 0.0)
		for vx: float in [3.2, 4.3]:
			k.cyl(0.20, 0.65, Vector3(vx, roof_y + 0.48, -2.6), "y", 8)
			k.cone(0.30, 0.06, 0.22, Vector3(vx, roof_y + 0.90, -2.6), "y", 8)
		# 뒤쪽 벽면 외벽 실외기 2대 추가
		_ac_unit(k, Vector3(-3.2, upper_y + 0.35, back_z + 0.26), PI, 0.95)
		_ac_unit(k, Vector3(2.2, upper_y + f_h + 0.35, back_z + 0.26), PI, 0.95)
		# 옥상 전면 소형 철골 도형 사인 프레임 (글자 없음)
		k.iron()
		for sx: float in [1.4, 4.6]:
			k.box(Vector3(0.10, 1.95, 0.10), Vector3(sx, roof_y + 1.85, front_z + 0.25), 0.0)
		_geo_sign(k, Vector3(3.0, roof_y + 2.20, front_z + 0.12), 0.0, 3.6, 1.10, 0.18, SIGN_ORANGE, Color("#fff0b0"), 0, true)
	return k


# ==============================================================================
# 3. b1975_mart_a: 1975 동네 슈퍼마켓, 넓게 뻗은 줄무늬 천막과 야외 진열대
#    터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~9.6m
# ==============================================================================
static func _b1975_mart_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 4.15
	var f2_h: float = 2.95
	var bw: float = 12.6
	var bd: float = 9.0
	var cz: float = 1.55
	var front_z: float = cz - bd * 0.5  # -2.95
	var back_z: float = cz + bd * 0.5   # +6.05
	var f1_top: float = base_y + g_h    # 4.29

	# 1) 아스팔트·콘크리트 앞마당 (천막 아래 진열 공간 확보)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.34)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.26)
	k.box(Vector3(13.6, 0.04, 3.8), Vector3(0.0, base_y + 0.02, -4.8), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(WALL_IVORY, 0.78, 0.0, 0.30)
		k.box(Vector3(bw, g_h, bd), Vector3(0.0, base_y + g_h * 0.5, cz), 0.0)
		B.set_glass(k, true, 0, 0.34)
		k.box(Vector3(11.4, 2.55, 0.10), Vector3(0.0, base_y + 1.55, front_z - 0.02), 0.0)
		# 넓은 줄무늬 천막 단순 사면 + 상단 큰 슈퍼 간판
		var tk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0.0, 3.15, front_z - 1.55))
		k.paint(SIGN_ORANGE, 0.74, 0.0, 0.20)
		k.box(Vector3(12.2, 0.16, 3.25), Vector3.ZERO, 0.0)
		k.xf = tk
		k.glow(SIGN_CORAL, 0.26, true)
		k.box(Vector3(12.2, 1.05, 0.24), Vector3(0.0, f1_top + 0.52, front_z - 0.06), 0.0)
		# 뒤쪽 2층 살림/창고층 + 옥상 물탱크
		k.paint(B.BRICK_OCHRE, 0.82, 0.0, 0.34)
		k.box(Vector3(9.4, f2_h, 5.6), Vector3(-0.8, f1_top + f2_h * 0.5, 2.9), 0.0)
		k.paint(TANK_BLUE, 0.48, 0.08, 0.20)
		k.cyl(0.82, 1.55, Vector3(4.6, f1_top + 1.25, 2.8), "y", 6)
		return k

	# 2) 1층 슈퍼마켓 본체 (사람 키에 맞는 넓은 자동/미닫이 유리문 + 대형 진열창 + 4면 마감)
	k.paint(WALL_IVORY, 0.78, 0.0, 0.30)
	k.box(Vector3(bw, g_h, bd), Vector3(0.0, base_y + g_h * 0.5, cz), 0.0)
	# 전면 대형 진열창 & 중앙 양개 출입문 (폭 11.4m x 높이 3.1m)
	_shop_front_modern(k, Vector3(-3.75, base_y, front_z), 0.0, 3.9, 3.05, SIGN_ORANGE, 0, -1.2, Color(0, 0, 0, 0), true)
	_shop_front_modern(k, Vector3(0.0, base_y, front_z), 0.0, 3.4, 3.05, B.TRIM_DARK, 0, 0.0, Color(0, 0, 0, 0), true)
	_shop_front_modern(k, Vector3(3.75, base_y, front_z), 0.0, 3.9, 3.05, SIGN_ORANGE, 0, 1.2, Color(0, 0, 0, 0), true)
	# 측면 진열창 + 후면 납품용 창고 철문과 창
	for sx: float in [-1.0, 1.0]:
		for bz: float in [-1.4, 2.0, 4.4]:
			B.window_unit(k, Vector3(sx * bw * 0.5, base_y + 2.15, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.95, 1.65, B.TRIM_DARK, bz < 1.0, 0, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(-3.6, base_y + 2.25, back_z), PI, 2.0, 1.45, B.TRIM_DARK, false, 0, Color(0, 0, 0, 0), true)
	if lod == 0:
		# 후면 납품 롤업 셔터문 + 철제 차양 + 창고 팔레트 상자
		k.paint(B.ROOF_METAL, 0.55, 0.62, 0.36)
		k.box(Vector3(2.8, 2.75, 0.16), Vector3(1.8, base_y + 1.38, back_z + 0.05), 0.0)
		k.iron()
		k.box(Vector3(3.2, 0.12, 1.10), Vector3(1.8, base_y + 2.95, back_z + 0.55), 0.0)
		k.paint(B.TIMBER_WARM, 0.78, 0.0, 0.34)
		k.box(Vector3(1.15, 0.78, 0.85), Vector3(4.6, base_y + 0.39, back_z + 0.52), 0.0)
		k.box(Vector3(0.95, 0.68, 0.75), Vector3(4.6, base_y + 1.12, back_z + 0.52), 0.0)

	# 3) 핵심 상징: 앞으로 길게 내려뻗은 줄무늬 대형 천막 (z: -2.95 .. -6.00, 폭 12.2m!)
	var aw_w: float = 12.2
	var aw_d: float = 3.05
	var aw_y0: float = base_y + 3.58
	var aw_drop: float = 0.88
	_striped_awning(k, Vector3(0.0, aw_y0, front_z - 0.02), 0.0, aw_w, aw_d, aw_drop, SIGN_ORANGE, B.TRIM_CREAM, 16, 0.34, true, base_y)
	# 천막 하부 야간 형광등 + 야외 과일/채소 진열대 & 상자 (슈퍼 분위기 핵심!)
	if lod == 0:
		k.glow(Color("#fff3d4"), 0.55, true)
		for lx: float in [-4.0, 0.0, 4.0]:
			k.box(Vector3(2.2, 0.06, 0.18), Vector3(lx, aw_y0 - aw_drop + 0.22, front_z - aw_d * 0.55), 0.0)
		# 좌·우 야외 과일/채소 경사 진열대 + 컬러 상자
		var crate_cols: Array = [Color("#b83a2c"), Color("#d48a28"), Color("#3e7a36"), Color("#c4a832")]
		for side_x: float in [-4.0, 4.0]:
			# 목재 진열대 테이블
			k.paint(B.TIMBER_WARM, 0.76, 0.0, 0.28)
			k.box(Vector3(3.3, 0.62, 1.05), Vector3(side_x, base_y + 0.31, front_z - 1.35), 0.0)
			for ci: int in range(4):
				var cx_c: float = side_x - 1.2 + float(ci) * 0.80
				# 플라스틱 박스
				k.paint(Color("#2e587a") if ci % 2 == 0 else Color("#5c4430"), 0.58, 0.0, 0.22)
				k.box(Vector3(0.68, 0.26, 0.76), Vector3(cx_c, base_y + 0.74, front_z - 1.35), 0.0)
				# 박스 안 알록달록 과일/채소 덩어리
				k.paint(crate_cols[(ci + (0 if side_x < 0.0 else 2)) % 4], 0.76, 0.0, 0.10)
				k.ball(0.28, Vector3(cx_c, base_y + 0.90, front_z - 1.35), 6, Vector3(1.1, 0.55, 1.2))
		# 출입구 옆 음료/아이스크림 냉장 쇼케이스 1대
		k.paint(B.STUCCO_WHITE, 0.40, 0.20, 0.16)
		k.box(Vector3(1.15, 0.92, 0.68), Vector3(-1.85, base_y + 0.46, front_z - 0.55), 0.0)
		B.set_glass(k, true, 1, 0.26)
		k.box(Vector3(1.02, 0.06, 0.54), Vector3(-1.85, base_y + 0.94, front_z - 0.55), 0.0)

	# 4) 전면 대형 슈퍼 가로 간판 보드 (천막 바로 위, 폭 12.2m, 순수 도형 엠블럼!)
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.28)
	k.box(Vector3(bw + 0.18, 1.28, 0.34), Vector3(0.0, f1_top + 0.60, front_z + 0.12), 0.0)
	_geo_sign(k, Vector3(0.0, f1_top + 0.62, front_z - 0.06), 0.0, 11.8, 1.05, 0.22, SIGN_CORAL, Color("#ffe682"), 0, true)
	# 좌측 돌출 소형 사인
	_blade_sign(k, Vector3(-bw * 0.5 - 0.04, f1_top + 0.45, front_z + 0.55), 0.0, 0.82, 1.85, 0.20, [SIGN_AMBER, SIGN_GREEN])

	# 5) 1층 옥상 녹색 방수바닥 + 뒤편 2층 주인집/창고동(단차 실루엣) + 옥상 설비(비워 두지 않음!)
	B.flat_roof_parapet(k, 0.0, cz, bw, bd, f1_top, 0.85, WALL_IVORY, B.CONC_MID, ROOF_GREEN)
	# 2층 후면 살림/창고동 (폭 9.4 x 깊이 5.4, z 중심 = +3.1)
	B.facade_block(k, Vector2(-1.1, 3.1), 9.4, 5.4, f1_top, 1, f2_h, 3, 2, B.BRICK_OCHRE, 0.84, 0.36, B.TRIM_CREAM, 8351, {
		"recess": 0.22, "pier_w": 0.60, "corner_w": 0.74, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.50, "lit_ratio": 0.55, "mullions": true, "sills": true, "headers": true
	})
	var f2_top: float = f1_top + f2_h
	B.flat_roof_parapet(k, -1.1, 3.1, 9.4, 5.4, f2_top, 0.76, B.BRICK_OCHRE, B.CONC_LIGHT, ROOF_GREEN)
	# 옥상 설비: 1층 우측 테라스에 파란 물탱크 + 실외기 2대, 2층 옥상에 대형 공조기 + 환기구 + 안테나
	_metal_water_tank(k, Vector3(4.65, f1_top + 0.16, 3.2), 0.85, 1.55, TANK_BLUE, 0.52)
	B.rooftop_hvac(k, Vector3(-2.6, f2_top + 0.16, 3.1), 2.3, 1.05, 1.5)
	B.chimney(k, Vector3(2.2, f2_top + 0.16, 4.4), 0.64, 0.64, 1.85, B.BRICK_DARK, 1)
	if lod == 0:
		_ac_unit(k, Vector3(4.5, f1_top + 0.16, -0.6), 0.0, 1.05)
		_ac_unit(k, Vector3(3.1, f1_top + 0.16, -0.6), 0.0, 1.05)
		_ac_unit(k, Vector3(1.2, f2_top + 0.16, 2.2), 0.0, 0.95)
		# 1층 테라스 간이 화분 2개 + 2층 옥상 안테나
		k.paint(TILE_TERRACOTTA, 0.76, 0.0, 0.24)
		for px: float in [-4.2, -2.0]:
			k.box(Vector3(1.3, 0.44, 0.54), Vector3(px, f1_top + 0.38, -1.2), 0.0)
			B.bush(k, Vector3(px, f1_top + 0.60, -1.2), 0.46, 8360 + int(px), B.FOLIAGE_B)
		k.steel()
		k.cyl(0.04, 2.5, Vector3(-4.2, f2_top + 1.3, 4.4), "y", 6)
		k.box(Vector3(1.1, 0.04, 0.04), Vector3(-4.2, f2_top + 3.5, 4.4), 0.0)
	return k


# ==============================================================================
# 2000·2020년 공용 추가 도우미 (태양광 패널 어레이)
# ==============================================================================

# 경사 태양광 패널 어레이 (남향 -Z쪽으로 기울임, 철제 가대 + 셀 격자선)
static func _solar_array(k: MeshKit, pos: Vector3, rot_y: float, w: float, d: float, tilt: float = 0.36, cols: int = 3) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var mid_h: float = 0.24 + sin(tilt) * d * 0.5
	# 철제 삼각 지지 프레임 (앞쪽 낮고 뒤쪽 높음)
	k.paint(B.TRIM_ALUM, 0.38, 0.72, 0.18)
	var h_front: float = 0.22
	var h_back: float = 0.22 + sin(tilt) * d * 0.85
	var n_legs: int = maxi(2, cols)
	for i: int in range(n_legs):
		var lx: float = -w * 0.42 + float(i) * (w * 0.84 / float(n_legs - 1))
		k.box(Vector3(0.06, h_front, 0.06), Vector3(lx, h_front * 0.5, -d * 0.38), 0.0)
		k.box(Vector3(0.06, h_back, 0.06), Vector3(lx, h_back * 0.5, d * 0.38), 0.0)
	# 경사 패널 프레임 (-tilt로 -Z쪽이 낮게)
	var pk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -tilt), Vector3(0.0, mid_h, 0.0))
	k.paint(B.TRIM_ALUM, 0.34, 0.78, 0.14)
	k.box(Vector3(w, 0.06, d), Vector3.ZERO, 0.0)
	# 짙은 남청색 태양광 셀 유리면
	k.paint(SOLAR_BLUE, 0.10, 0.45, 0.04)
	k.box(Vector3(w - 0.10, 0.04, d - 0.10), Vector3(0.0, 0.025, 0.0), 0.0)
	if k.lod == 0:
		# 알루미늄 패널 분할 격자
		k.paint(B.TRIM_ALUM, 0.34, 0.76, 0.12)
		for c: int in range(1, cols):
			var gx: float = -w * 0.5 + float(c) * (w / float(cols))
			k.box(Vector3(0.045, 0.055, d - 0.04), Vector3(gx, 0.028, 0.0), 0.0)
		k.box(Vector3(w - 0.04, 0.05, 0.04), Vector3(0.0, 0.028, 0.0), 0.0)
	k.xf = pk
	k.xf = keep


# ==============================================================================
# 4. b2000_house_a: 2000 박공 단독주택과 부속 차고
#    터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~10.2m
# ==============================================================================
static func _b2000_house_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var plinth_h: float = 0.42
	var f1_y: float = base_y + plinth_h  # 0.56
	var f1_h: float = 2.88
	var f2_y: float = f1_y + f1_h        # 3.44
	var f2_h: float = 2.75
	var eave_y: float = f2_y + f2_h      # 6.19

	# 1) 깔끔한 잔디 마당 + 차고 진입 콘크리트 드라이브웨이 + 현관 보도
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.14)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.84, 0.0, 0.28)
	k.box(Vector3(4.0, 0.05, 6.2), Vector3(3.65, base_y + 0.025, -4.1), 0.0)
	k.box(Vector3(1.65, 0.05, 4.4), Vector3(-2.15, base_y + 0.025, -4.9), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(WALL_IVORY, 0.78, 0.0, 0.24)
		k.box(Vector3(8.0, f1_h + f2_h + plinth_h, 7.6), Vector3(-1.9, base_y + (f1_h + f2_h + plinth_h) * 0.5, 1.2), 0.0)
		B.set_glass(k, true, 1, 0.26)
		k.box(Vector3(6.8, 1.25, 7.7), Vector3(-1.9, f1_y + 1.45, 1.2), 0.0)
		k.box(Vector3(6.8, 1.25, 7.7), Vector3(-1.9, f2_y + 1.35, 1.2), 0.0)
		B.gable_roof(k, -1.9, 1.2, 8.0, 7.6, eave_y, 2.95, B.ROOF_SLATE, WALL_IVORY, B.TRIM_WHITE, "x", 0.45)
		# 부속 차고 + 차고 박공지붕 + 차고문
		k.paint(WALL_IVORY, 0.78, 0.0, 0.24)
		k.box(Vector3(4.5, 3.25, 6.2), Vector3(3.75, base_y + 1.625, 0.8), 0.0)
		k.paint(B.TRIM_WHITE, 0.55, 0.0, 0.18)
		k.box(Vector3(3.15, 2.25, 0.12), Vector3(3.75, base_y + 1.15, -2.32), 0.0)
		B.gable_roof(k, 3.75, 0.8, 4.5, 6.2, base_y + 3.25, 1.75, B.ROOF_SLATE, WALL_IVORY, B.TRIM_WHITE, "z", 0.34)
		return k

	# 2) 본채 2층 석재 기단 + 1층 웜 스톤/아이보리 벽체 + 2층 아이보리 회벽 (4면 오목 창 마감)
	k.paint(STONE_WARM, 0.78, 0.0, 0.32)
	k.box(Vector3(8.2, plinth_h, 7.8), Vector3(-1.9, base_y + plinth_h * 0.5, 1.2), 0.0)
	B.facade_block(k, Vector2(-1.9, 1.2), 7.9, 7.5, f1_y, 1, f1_h, 3, 2, STONE_BEIGE, 0.76, 0.28, B.TRIM_DARK, 8401, {
		"recess": 0.22, "pier_w": 0.62, "corner_w": 0.76, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.35, "lit_ratio": 0.62, "glass_style": 1, "mullions": true, "sills": true, "headers": true,
		"sides": [1, 2]
	})
	# 전면 1층 벽 + 거실창 + 사람 키 목재 현관문(2.2m) + 현관 박공 포치
	var front_z: float = 1.2 - 7.5 * 0.5  # -2.55
	k.paint(STONE_BEIGE, 0.76, 0.0, 0.28)
	k.box(Vector3(7.9, f1_h, 0.32), Vector3(-1.9, f1_y + f1_h * 0.5, front_z + 0.16), 0.0)
	B.window_unit(k, Vector3(-4.15, f1_y + 1.52, front_z), 0.0, 1.75, 1.58, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(0.45, f1_y + 1.52, front_z), 0.0, 1.45, 1.58, B.TRIM_DARK, false, 1, Color(0, 0, 0, 0), true)
	# 현관 포치 (x=-2.15)
	k.paint(STONE_WARM, 0.78, 0.0, 0.30)
	k.box(Vector3(2.8, plinth_h, 1.70), Vector3(-2.15, base_y + plinth_h * 0.5, front_z - 0.85), 0.0)
	for st: int in range(3):
		var sd: float = 0.78 - float(st) * 0.22
		k.box(Vector3(1.55, 0.14, sd), Vector3(-2.15, base_y + 0.07 + float(st) * 0.14, front_z - 1.70 - sd * 0.5), 0.0)
	k.paint(B.TIMBER_CEDAR, 0.58, 0.0, 0.18)
	k.box(Vector3(1.12, 2.20, 0.14), Vector3(-2.15, f1_y + 1.10, front_z - 0.02), 0.0)
	B.set_glass(k, true, 0, 0.30)
	k.box(Vector3(0.46, 1.15, 0.06), Vector3(-2.15, f1_y + 1.38, front_z - 0.08), 0.0)
	# 포치 기둥 2본 + 박공 포치 지붕
	k.paint(B.TRIM_WHITE, 0.55, 0.0, 0.16)
	for sx: float in [-3.35, -0.95]:
		k.box(Vector3(0.18, f1_h - 0.05, 0.18), Vector3(sx, f1_y + (f1_h - 0.05) * 0.5, front_z - 1.55), 0.0)
	B.gable_roof(k, -2.15, front_z - 0.85, 2.95, 1.85, f2_y - 0.05, 0.92, B.ROOF_SLATE, WALL_IVORY, B.TRIM_WHITE, "z", 0.24)
	if lod == 0:
		k.glow(Color("#ffe2a0"), 0.62, true)
		k.box(Vector3(0.14, 0.22, 0.14), Vector3(-1.35, f1_y + 1.98, front_z - 0.08), 0.0)

	# 2층 본채 (아이보리 회벽 + 4면 창문 + 교차 박공지붕)
	k.paint(B.TRIM_WHITE, 0.60, 0.0, 0.18)
	k.box(Vector3(8.1, 0.18, 7.7), Vector3(-1.9, f2_y, 1.2), 0.0)
	B.facade_block(k, Vector2(-1.9, 1.2), 7.9, 7.5, f2_y, 1, f2_h, 3, 2, WALL_IVORY, 0.78, 0.22, B.TRIM_DARK, 8402, {
		"recess": 0.22, "pier_w": 0.62, "corner_w": 0.76, "sill_h": 0.76, "head_h": 0.40,
		"max_win_w": 1.32, "lit_ratio": 0.48, "glass_style": 1, "mullions": true, "sills": true, "headers": true
	})
	# 주 박공지붕(가로 마루) + 앞쪽 교차 박공 도머 + 벽돌 굴뚝 + 지붕 환기구/채광창
	B.gable_roof(k, -1.9, 1.2, 7.9, 7.5, eave_y, 3.05, B.ROOF_SLATE, WALL_IVORY, B.TRIM_WHITE, "x", 0.48)
	B.dormer(k, Vector3(-4.0, eave_y + 1.30, -1.15), 0.0, 1.32, 1.35, 1.65, WALL_IVORY, B.ROOF_SLATE, true)
	B.chimney(k, Vector3(-4.6, eave_y + 0.60, 2.8), 0.78, 0.78, 3.25, B.BRICK_DARK, 1)
	if lod == 0:
		# 측면 박공 삼각벽 다락창 + 지붕 남향 경사면 채광 천창
		for sx: float in [-1.0, 1.0]:
			B.window_unit(k, Vector3(-1.9 + sx * 3.95, eave_y + 1.05, 1.2), PI * 0.5 if sx < 0.0 else -PI * 0.5, 0.78, 0.92, B.TRIM_WHITE, sx < 0.0, 1, Color(0, 0, 0, 0), true)
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -atan2(3.05, 3.95)), Vector3(-0.3, eave_y + 1.68, -0.82))
		k.paint(B.TRIM_DARK, 0.40, 0.60, 0.16)
		k.box(Vector3(1.25, 0.10, 1.45), Vector3.ZERO, 0.0)
		B.set_glass(k, true, 1, 0.24)
		k.box(Vector3(1.05, 0.12, 1.25), Vector3(0.0, 0.02, 0.0), 0.0)
		k.xf = sk

	# 3) 우측 부속 차고 (x = +3.75, 폭 4.5m x 깊이 6.4m, 높이 3.35m + 독립 박공지붕)
	var gx: float = 3.75
	var gz: float = 0.85
	var gw: float = 4.55
	var gd: float = 6.40
	var gh: float = 3.30
	k.paint(STONE_WARM, 0.78, 0.0, 0.30)
	k.box(Vector3(gw + 0.18, 0.32, gd + 0.18), Vector3(gx, base_y + 0.16, gz), 0.0)
	k.paint(WALL_IVORY, 0.78, 0.0, 0.24)
	k.box(Vector3(gw, gh, gd), Vector3(gx, base_y + gh * 0.5, gz), 0.0)
	# 차고 박공지붕 (앞뒤 마루, axis="z") + 지붕 위 소형 태양광 온수기/환기통
	B.gable_roof(k, gx, gz, gw, gd, base_y + gh, 1.75, B.ROOF_SLATE, WALL_IVORY, B.TRIM_WHITE, "z", 0.34)
	# 전면 오목 섹셔널 차고문 (3.16m x 2.32m, 3면 외곽 틀 + 밝은 흰색 4단 패널 + 상단 유리 4칸 + 양옆 벽등)
	var g_front: float = gz - gd * 0.5
	# 차고문 외곽 석재 틀 (좌·우·상단 3면, 중앙 문짝을 가리지 않도록 개구부 구성!)
	k.paint(STONE_DARK, 0.65, 0.05, 0.24)
	k.box(Vector3(3.48, 0.20, 0.20), Vector3(gx, base_y + 2.42, g_front - 0.02), 0.0)
	for fs: float in [-1.0, 1.0]:
		k.box(Vector3(0.18, 2.40, 0.20), Vector3(gx + fs * 1.66, base_y + 1.20, g_front - 0.02), 0.0)
	# 밝은 흰색 섹셔널 차고문 문짝 (벽에서 살짝 안쪽)
	k.paint(B.TRIM_WHITE, 0.48, 0.06, 0.14)
	k.box(Vector3(3.16, 2.32, 0.08), Vector3(gx, base_y + 1.16, g_front + 0.02), 0.0)
	if lod == 0:
		# 차고문 가로 4단 패널 홈 + 상단 4칸 채광 유리창 + 양옆 차고 외등
		k.paint(B.CONC_MID, 0.62, 0.0, 0.20)
		for row: int in range(1, 4):
			k.box(Vector3(3.14, 0.045, 0.04), Vector3(gx, base_y + float(row) * 0.56, g_front - 0.025), 0.0)
		for wi: int in range(4):
			var wx: float = gx - 1.12 + float(wi) * 0.74
			k.paint(B.TRIM_DARK, 0.45, 0.45, 0.15)
			k.box(Vector3(0.60, 0.38, 0.04), Vector3(wx, base_y + 2.02, g_front - 0.02), 0.0)
			B.set_glass(k, true, 1, 0.24)
			k.box(Vector3(0.52, 0.30, 0.04), Vector3(wx, base_y + 2.02, g_front - 0.035), 0.0)
		for ls: float in [-1.92, 1.92]:
			k.iron()
			k.box(Vector3(0.14, 0.24, 0.16), Vector3(gx + ls, base_y + 2.22, g_front - 0.08), 0.0)
			k.glow(Color("#ffe4a8"), 0.58, true)
			k.box(Vector3(0.10, 0.16, 0.12), Vector3(gx + ls, base_y + 2.20, g_front - 0.12), 0.0)
		# 차고 측면·후면 창문 & 측면 실외기 + 박공 통풍 루버
		B.window_unit(k, Vector3(gx + gw * 0.5, base_y + 1.85, gz + 0.6), -PI * 0.5, 1.25, 1.10, B.TRIM_DARK, false, 1, Color(0, 0, 0, 0), true)
		B.window_unit(k, Vector3(gx, base_y + 1.85, gz + gd * 0.5), PI, 1.35, 1.10, B.TRIM_DARK, false, 1, Color(0, 0, 0, 0), true)
		_ac_unit(k, Vector3(gx + gw * 0.5 + 0.28, base_y, gz - 1.6), -PI * 0.5, 0.92)
		k.paint(B.TRIM_DARK, 0.52, 0.20, 0.20)
		k.box(Vector3(0.75, 0.42, 0.10), Vector3(gx, base_y + gh + 0.82, g_front - 0.02), 0.0)

	# 4) 낮은 정원 목재 울타리 + 우편함 + 마당 나무와 관목
	B.fence_segment(k, Vector3(-6.8, base_y, -6.8), Vector3(-3.2, base_y, -6.8), 0.85, B.TIMBER_WARM, true, 0.42)
	B.fence_segment(k, Vector3(-1.1, base_y, -6.8), Vector3(1.4, base_y, -6.8), 0.85, B.TIMBER_WARM, true, 0.42)
	B.fence_segment(k, Vector3(-6.8, base_y, -6.8), Vector3(-6.8, base_y, 6.8), 0.92, B.TIMBER_WARM, false)
	B.fence_segment(k, Vector3(6.8, base_y, -2.5), Vector3(6.8, base_y, 6.8), 0.92, B.TIMBER_WARM, false)
	B.fence_segment(k, Vector3(-6.8, base_y, 6.8), Vector3(6.8, base_y, 6.8), 0.92, B.TIMBER_WARM, false)
	B.tree_organic(k, Vector3(-5.0, base_y, -4.6), 5.3, 1.68, 8411, B.FOLIAGE_B, B.FOLIAGE_A)
	B.bush(k, Vector3(-4.6, base_y, -3.1), 0.58, 8412, B.FOLIAGE_A)
	B.bush(k, Vector3(0.6, base_y, -3.2), 0.52, 8413, B.FOLIAGE_B)
	return k


# ==============================================================================
# 5b. b2000_shop_b: 5층 코너 단차 근린상가(적갈벽돌·화강암), 층마다 도형 간판, -X 외부 계단
#     터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~20.4m
# ==============================================================================
static func _b2000_shop_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 4.00
	var f_h: float = 3.15
	var upper_y: float = base_y + g_h        # 4.14
	var f4_top: float = upper_y + f_h * 3.0  # 13.59 (4층 옥상 / 5층 테라스 바닥)
	var roof_y: float = f4_top + f_h         # 16.74 (5층 옥상)

	# X 중심을 +0.75로 두어 -X 쪽 외부 계단(폭 1.60m)이 14.6m 대지 안에 여유 있게 들어오게 한다!
	var cx: float = 0.75
	var cz: float = 0.40
	var bw: float = 11.4
	var bd: float = 10.4
	var front_z: float = cz - bd * 0.5
	var back_z: float = cz + bd * 0.5
	var right_x: float = cx + bw * 0.5

	# 1) 대지 포장
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.30)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.24)
	k.box(Vector3(13.8, 0.04, 2.1), Vector3(0.0, base_y + 0.02, -5.9), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(STONE_DARK, 0.70, 0.08, 0.26)
		k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
		B.set_glass(k, true, 1, 0.32)
		k.box(Vector3(bw * 0.86, 2.4, bd + 0.08), Vector3(cx, base_y + 1.5, cz), 0.0)
		k.paint(TILE_RED, 0.82, 0.0, 0.30)
		k.box(Vector3(bw, f_h * 3.0, bd), Vector3(cx, upper_y + f_h * 1.5, cz), 0.0)
		# 5층 후퇴 상부 블록
		k.box(Vector3(bw, f_h, bd - 2.6), Vector3(cx, f4_top + f_h * 0.5, cz + 1.3), 0.0)
		var s_cols: Array = [SIGN_NAVY, SIGN_AMBER, SIGN_TEAL]
		for f: int in range(3):
			var fy: float = upper_y + float(f) * f_h
			B.set_glass(k, f != 1, 1, 0.25)
			k.box(Vector3(bw * 0.84, 1.35, bd + 0.08), Vector3(cx, fy + 1.65, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.35, bd * 0.74), Vector3(cx, fy + 1.65, cz), 0.0)
			k.glow((s_cols[f] as Color), 0.26, true)
			k.box(Vector3(bw * 0.86, 0.62, 0.14), Vector3(cx, fy + 0.38, front_z - 0.08), 0.0)
		# -X 외부 계단 블록 + 우측 세로 간판 + 옥상 설비
		k.paint(B.CONC_MID, 0.80, 0.0, 0.30)
		k.box(Vector3(1.60, f4_top - base_y, 6.0), Vector3(cx - bw * 0.5 - 0.80, base_y + (f4_top - base_y) * 0.5, cz), 0.0)
		k.glow(SIGN_TEAL, 0.28, true)
		k.box(Vector3(0.76, 9.2, 0.24), Vector3(right_x + 0.44, upper_y + 5.2, front_z + 0.5), 0.0)
		k.paint(STONE_WARM, 0.74, 0.0, 0.26)
		k.box(Vector3(3.2, 2.5, 3.0), Vector3(cx - 2.6, roof_y + 1.25, cz + 2.2), 0.0)
		k.paint(TANK_STEEL, 0.32, 0.80, 0.20)
		k.cyl(0.86, 1.65, Vector3(cx + 2.8, roof_y + 1.25, cz + 2.2), "y", 6)
		return k

	# 2) 1층 다크 화강암 코너 상가 (전면 2개 상점 + 로비 입구 + 우측면 코너 진열창)
	k.paint(STONE_DARK, 0.68, 0.08, 0.26)
	k.box(Vector3(bw, g_h, bd), Vector3(cx, base_y + g_h * 0.5, cz), 0.0)
	_shop_front_modern(k, Vector3(cx - 4.30, base_y, front_z), 0.0, 2.15, 2.85, B.TRIM_ALUM, 1, 0.0, B.TRIM_ALUM, true)
	_shop_front_modern(k, Vector3(cx - 0.90, base_y, front_z), 0.0, 4.10, 3.05, B.TRIM_DARK, 1, -0.80, Color(0, 0, 0, 0), true)
	_striped_awning(k, Vector3(cx - 0.90, base_y + 3.08, front_z - 0.04), 0.0, 4.10, 1.25, 0.44, SIGN_NAVY, B.TRIM_CREAM, 8, 0.22, false, base_y)
	_shop_front_modern(k, Vector3(cx + 3.45, base_y, front_z), 0.0, 4.00, 3.05, SIGN_AMBER, 1, 0.75, SIGN_AMBER, true)
	# 1층 간판
	_geo_sign(k, Vector3(cx - 4.30, base_y + 3.45, front_z), 0.0, 1.95, 0.56, 0.16, B.TRIM_DARK, Color("#ffe6a8"), 3, true)
	_geo_sign(k, Vector3(cx - 0.90, base_y + 3.55, front_z), 0.0, 4.10, 0.68, 0.18, SIGN_NAVY, Color("#98dcff"), 2, true)
	_geo_sign(k, Vector3(cx + 3.45, base_y + 3.55, front_z), 0.0, 4.00, 0.68, 0.18, SIGN_AMBER, Color("#fff2b8"), 0, true)
	# 우측(+X) 코너 상점 진열창 + 후면(+Z) 창문·철문 마감
	_shop_front_modern(k, Vector3(right_x, base_y, cz - 2.25), -PI * 0.5, 4.20, 3.05, SIGN_AMBER, 1, -0.85, SIGN_AMBER, true)
	_geo_sign(k, Vector3(right_x, base_y + 3.55, cz - 2.25), -PI * 0.5, 4.15, 0.68, 0.18, SIGN_AMBER, Color("#fff2b8"), 1, true)
	B.window_unit(k, Vector3(right_x, base_y + 2.05, cz + 2.55), -PI * 0.5, 2.35, 1.80, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(cx - 2.6, base_y + 2.10, back_z), PI, 1.90, 1.55, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
	B.window_unit(k, Vector3(cx + 1.2, base_y + 2.10, back_z), PI, 1.90, 1.55, B.TRIM_DARK, false, 1, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(Color("#474d54"), 0.52, 0.45, 0.28)
		k.box(Vector3(1.15, 2.20, 0.14), Vector3(cx + 3.9, base_y + 1.10, back_z + 0.04), 0.0)

	# 3) 2~4층 적갈색 벽돌·석재 띠 본체 (오목 0.24m 창 + 창틀·창턱, 4면 마감)
	k.paint(STONE_WARM, 0.70, 0.0, 0.24)
	k.box(Vector3(bw + 0.24, 0.24, bd + 0.24), Vector3(cx, upper_y, cz), 0.0)
	B.facade_block(k, Vector2(cx, cz), bw, bd, upper_y, 3, f_h, 4, 3, TILE_RED, 0.82, 0.30, B.TRIM_DARK, 8501, {
		"recess": 0.24, "pier_w": 0.56, "corner_w": 0.78, "sill_h": 0.86, "head_h": 0.44,
		"max_win_w": 1.80, "lit_ratio": 0.54, "glass_style": 1, "office_mode": true,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": STONE_WARM, "spandrel_proj": 0.05
	})

	# 4) 5층 후퇴 상부층 (전면 2.6m 후퇴하여 오픈 테라스 상가 형성!)
	var d5: float = bd - 2.6
	var cz5: float = cz + 1.3
	B.flat_roof_parapet(k, cx, cz, bw, bd, f4_top, 0.24, STONE_WARM, STONE_DARK, B.CONC_LIGHT)
	B.facade_block(k, Vector2(cx, cz5), bw, d5, f4_top, 1, f_h, 4, 2, STONE_BEIGE, 0.72, 0.22, B.TRIM_DARK, 8505, {
		"recess": 0.24, "pier_w": 0.56, "corner_w": 0.76, "sill_h": 0.70, "head_h": 0.42,
		"max_win_w": 1.85, "lit_ratio": 0.68, "glass_style": 1,
		"mullions": true, "sills": true, "headers": true
	})
	# 5층 전면 오픈 테라스 유리 난간 + 화분 2개
	if lod < 2:
		k.paint(Color("#40687d"), 0.08, 0.35, 0.0)
		k.box(Vector3(bw - 0.30, 0.96, 0.06), Vector3(cx, f4_top + 0.68, front_z + 0.14), 0.0)
		k.paint(B.TRIM_DARK, 0.36, 0.70, 0.14)
		k.box(Vector3(bw - 0.24, 0.07, 0.09), Vector3(cx, f4_top + 1.18, front_z + 0.14), 0.0)
		if lod == 0:
			for px: float in [cx - 3.6, cx + 3.6]:
				k.paint(STONE_DARK, 0.68, 0.0, 0.22)
				k.box(Vector3(1.8, 0.46, 0.58), Vector3(px, f4_top + 0.40, front_z + 0.58), 0.0)
				B.bush(k, Vector3(px, f4_top + 0.64, front_z + 0.58), 0.50, 8510 + int(px), B.FOLIAGE_B)

	# 5) 층마다 도형 간판 (2~5층 + 우측 세로 돌출 간판)
	var signs_b: Array = [
		[SIGN_TEAL, Color("#b8ffec"), 1, SIGN_CORAL, Color("#ffe0b8"), 0],
		[SIGN_BURGUNDY, Color("#ffd8a8"), 2, SIGN_NAVY, Color("#98dcff"), 3],
		[SIGN_GREEN, Color("#c8f5a4"), 0, SIGN_ORANGE, Color("#ffe296"), 1]
	]
	for f: int in range(3):
		var sy: float = upper_y + float(f) * f_h + 0.42
		var cfg: Array = signs_b[f]
		_geo_sign(k, Vector3(cx - 2.65, sy, front_z - 0.05), 0.0, 4.8, 0.68, 0.18, cfg[0], cfg[1], int(cfg[2]), true)
		_geo_sign(k, Vector3(cx + 2.65, sy, front_z - 0.05), 0.0, 4.8, 0.68, 0.18, cfg[3], cfg[4], int(cfg[5]), f != 1)
		_geo_sign(k, Vector3(right_x + 0.05, sy, cz - 1.55), -PI * 0.5, 3.8, 0.66, 0.18, cfg[3], cfg[4], int(cfg[5]) + 1, f % 2 == 0)
		if lod == 0:
			_ac_unit(k, Vector3(cx + (2.8 if f % 2 == 0 else -3.2), sy - 0.18, back_z + 0.26), PI, 0.92)
	# 5층 상부 파사드 가로 간판 (테라스 유리 난간에 가리지 않게 5층 상단 파라펫에 배치) + 우측(+X) 세로 돌출 간판
	_geo_sign(k, Vector3(cx, roof_y + 0.48, cz5 - d5 * 0.5 - 0.04), 0.0, 7.6, 0.68, 0.18, SIGN_TEAL, Color("#b8ffec"), 2, true)
	_blade_sign(k, Vector3(right_x + 0.05, upper_y + f_h * 1.55, front_z + 0.65), PI, 0.86, 8.8, 0.24, [SIGN_AMBER, SIGN_TEAL, SIGN_BURGUNDY])

	# 6) -X 측면 외부 계단 (rot_y = PI로 -X 방향 돌출, 1층~4층/5층 테라스 연결!)
	_exterior_staircase(
		k,
		Vector3(cx - bw * 0.5, 0.0, cz),
		PI,
		3,
		base_y,
		g_h,
		f_h,
		1.60,
		6.0,
		B.CONC_LIGHT,
		B.TRIM_DARK
	)

	# 7) 5층 옥상 설비 (파라펫 + 계단실 + 스텐 물탱크 + 실외기 4대 + 공조기 + 환기구)
	B.flat_roof_parapet(k, cx, cz5, bw, d5, roof_y, 0.96, STONE_BEIGE, STONE_DARK, ROOF_GREEN)
	B.rooftop_penthouse(k, Vector3(cx - 2.8, roof_y + 0.16, cz5 + 1.0), Vector3(3.2, 2.55, 3.0), STONE_WARM, STONE_DARK)
	_metal_water_tank(k, Vector3(cx + 3.0, roof_y + 0.16, cz5 + 1.2), 0.86, 1.65, TANK_STEEL, 0.55)
	B.rooftop_hvac(k, Vector3(cx + 0.3, roof_y + 0.16, cz5 + 1.1), 2.2, 1.08, 1.5)
	if lod == 0:
		k.iron()
		k.box(Vector3(4.2, 0.12, 0.55), Vector3(cx + 0.6, roof_y + 0.22, cz5 - 2.0), 0.0)
		for i: int in range(4):
			_ac_unit(k, Vector3(cx - 0.9 + float(i) * 1.02, roof_y + 0.28, cz5 - 2.0), 0.0, 0.98)
		k.steel()
		k.cyl(0.05, 2.8, Vector3(cx - 2.8, roof_y + 2.71 + 1.4, cz5 + 1.0), "y", 6)
		k.box(Vector3(1.0, 0.05, 0.05), Vector3(cx - 2.8, roof_y + 5.2, cz5 + 1.0), 0.0)
	return k


# ==============================================================================
# 6. b2000_villa_a: 2000 필로티 다세대주택 (1층 개방 필로티 주차장 + 2~5층 벽돌/석재 주거)
#    터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~19.0m
# ==============================================================================
static func _b2000_villa_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var pil_h: float = 3.25
	var f_h: float = 2.95
	var upper_y: float = base_y + pil_h         # 3.39
	var roof_y: float = upper_y + f_h * 4.0     # 15.19 (총 5층: 1F 필로티 + 2~5F 주거)
	var bw: float = 11.8
	var bd: float = 10.6
	var cz: float = 0.55
	var front_z: float = cz - bd * 0.5          # -4.75
	var back_z: float = cz + bd * 0.5           # +5.85

	# 1) 아스팔트/콘크리트 필로티 주차장 바닥
	k.paint(Color("#363a40"), 0.88, 0.0, 0.34)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 주차장 내부 밝은 콘크리트 패드
	k.paint(B.CONC_MID, 0.86, 0.0, 0.32)
	k.box(Vector3(12.2, 0.04, 11.2), Vector3(0.0, base_y + 0.02, cz), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		# 1층 필로티 기둥 6개 + 우측 계단실 코어 (아래가 뚫려 보이는 필로티 실루엣 유지!)
		k.paint(STONE_DARK, 0.72, 0.0, 0.28)
		for px: float in [-5.4, -1.6, 2.2]:
			for pz: float in [front_z + 0.45, back_z - 0.45]:
				k.box(Vector3(0.62, pil_h, 0.62), Vector3(px, base_y + pil_h * 0.5, pz), 0.0)
		k.paint(STONE_BEIGE, 0.76, 0.0, 0.26)
		k.box(Vector3(3.6, pil_h, 5.4), Vector3(4.0, base_y + pil_h * 0.5, 1.8), 0.0)
		# 2~5층 본체 + 4면 창띠 + 경사 지붕 테두리
		k.paint(TILE_RED, 0.82, 0.0, 0.30)
		k.box(Vector3(bw, f_h * 4.0, bd), Vector3(0.0, upper_y + f_h * 2.0, cz), 0.0)
		for f: int in range(4):
			B.set_glass(k, B.hash_lit(860, f, 0, 0.6), 1, 0.24)
			k.box(Vector3(bw * 0.82, 1.25, bd + 0.08), Vector3(0.0, upper_y + float(f) * f_h + 1.5, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.25, bd * 0.72), Vector3(0.0, upper_y + float(f) * f_h + 1.5, cz), 0.0)
		_tile_eave_skirt(k, 0.0, cz, bw, bd, roof_y - 0.1, 1.15, 0.48, B.ROOF_SLATE)
		k.paint(STONE_BEIGE, 0.76, 0.0, 0.26)
		k.box(Vector3(3.4, 2.4, 3.2), Vector3(3.8, roof_y + 1.8, 2.2), 0.0)
		return k

	# 2) 핵심 상징: 1층 개방 필로티 주차장 + 우측 뒤 계단실/로비 코어!
	# 필로티 상부 천장 슬래브 & 보
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.28)
	k.box(Vector3(bw, 0.34, bd), Vector3(0.0, upper_y - 0.17, cz), 0.0)
	# 필로티 지지 기둥 6본 (화강암/석재 마감, 좌측·중앙 주차 구역 완전히 개방!)
	k.paint(STONE_DARK, 0.68, 0.04, 0.26)
	var col_xs: Array = [-5.45, -1.65, 2.15]
	var col_zs: Array = [front_z + 0.45, cz + 0.4, back_z - 0.45]
	for px: float in col_xs:
		for pz: float in col_zs:
			if px > 1.5 and pz > 0.0:
				continue  # 우측 뒤 코어 내부 기둥 생략
			k.box(Vector3(0.56, pil_h - 0.30, 0.56), Vector3(px, base_y + (pil_h - 0.30) * 0.5, pz), 0.0)
			if lod == 0:
				# 기둥 하부 노란/검정 안전 보호대
				k.paint(Color("#c99824"), 0.55, 0.0, 0.20)
				k.box(Vector3(0.60, 0.52, 0.60), Vector3(px, base_y + 0.42, pz), 0.0)
				k.paint(STONE_DARK, 0.68, 0.04, 0.26)

	# 주차 구획선(흰 페인트 3면) + 카스토퍼 + 필로티 천장 야간 형광등 3줄!
	if lod == 0:
		k.paint(Color("#e2e5e8"), 0.72, 0.0, 0.12)
		for lx: float in [-4.8, -2.3, 0.2, 2.1]:
			k.box(Vector3(0.11, 0.03, 5.2), Vector3(lx, base_y + 0.05, cz + 1.4), 0.0)
		k.box(Vector3(7.0, 0.03, 0.11), Vector3(-1.35, base_y + 0.05, cz + 4.0), 0.0)
		# 콘크리트 카스토퍼 (주차 바퀴 멈춤턱 3쌍)
		k.paint(Color("#d4a62a"), 0.60, 0.0, 0.20)
		for sx: float in [-3.55, -1.05, 1.15]:
			k.box(Vector3(1.55, 0.14, 0.18), Vector3(sx, base_y + 0.11, cz + 3.45), 0.0)
		# 필로티 천장 야간 형광등 3줄 (밤에 아래 주차장이 환하게 비쳐 필로티가 한눈에 읽힘!)
		k.glow(Color("#eaf4ff"), 0.54, true)
		for lx: float in [-3.6, -0.4, 2.6]:
			k.box(Vector3(0.24, 0.07, 4.4), Vector3(lx, upper_y - 0.36, cz - 1.2), 0.0)
		# 주차장 뒷벽 낮은 안전 연석 + 분리수거함 2개
		k.paint(B.CONC_MID, 0.80, 0.0, 0.32)
		k.box(Vector3(7.6, 0.55, 0.24), Vector3(-1.8, base_y + 0.275, back_z - 0.12), 0.0)
		k.paint(SIGN_GREEN, 0.52, 0.1, 0.22)
		k.box(Vector3(0.65, 0.92, 0.55), Vector3(-4.2, base_y + 0.46, back_z - 0.65), 0.0)
		k.paint(SIGN_NAVY, 0.52, 0.1, 0.22)
		k.box(Vector3(0.65, 0.92, 0.55), Vector3(-3.4, base_y + 0.46, back_z - 0.65), 0.0)

	# 우측 뒤 1층 공동 현관 & 계단실 코어 (x: +2.3 .. +5.8, z: -1.4 .. +5.8)
	k.paint(STONE_BEIGE, 0.72, 0.0, 0.26)
	k.box(Vector3(3.5, pil_h - 0.20, 7.1), Vector3(4.10, base_y + (pil_h - 0.20) * 0.5, 2.25), 0.0)
	# 공동현관 사람 키 유리 출입문 (2.2m) + 우편함 + 캐노피 + 센서등
	_shop_front_modern(k, Vector3(4.10, base_y, -1.30), 0.0, 2.25, 2.55, B.TRIM_DARK, 1, 0.0, B.TRIM_ALUM, true)
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.36, 0.72, 0.16)
		k.box(Vector3(0.75, 0.92, 0.18), Vector3(2.58, base_y + 1.35, -1.36), 0.0)
		k.glow(Color("#ffe8b0"), 0.55, true)
		k.box(Vector3(0.32, 0.10, 0.14), Vector3(4.10, base_y + 2.68, -1.38), 0.0)
		# 1층 계단실 코어 측면(+X) 채광창과 후면(+Z) 관리 철문 (4면 마감)
		B.window_unit(k, Vector3(5.85, base_y + 1.75, 2.25), -PI * 0.5, 1.35, 1.45, B.TRIM_DARK, true, 1, Color(0, 0, 0, 0), true)
		k.paint(Color("#474d54"), 0.50, 0.45, 0.26)
		k.box(Vector3(1.05, 2.05, 0.12), Vector3(4.10, base_y + 1.04, 5.82), 0.0)

	# 3) 2~5층 다세대 주거 본체 (적갈벽돌 + 베이지 석재 띠, 오목 0.22m 창 4면 마감)
	k.paint(STONE_BEIGE, 0.72, 0.0, 0.24)
	k.box(Vector3(bw + 0.26, 0.24, bd + 0.26), Vector3(0.0, upper_y, cz), 0.0)
	B.facade_block(k, Vector2(0.0, cz), bw, bd, upper_y, 4, f_h, 4, 3, TILE_RED, 0.82, 0.30, B.TRIM_WHITE, 8601, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.76, "sill_h": 0.80, "head_h": 0.40,
		"max_win_w": 1.68, "lit_ratio": 0.48, "glass_style": 1,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": STONE_BEIGE, "spandrel_proj": 0.04
	})
	# 전면 좌·중앙 세대별 돌출 작은 발코니 & 실외기 거치대 + 우측 세로 계단실 통창 강조
	if lod < 2:
		for f: int in range(4):
			var fy: float = upper_y + float(f) * f_h
			B.balcony(k, Vector3(-2.65, fy + 0.04, front_z), 0.0, 3.85, 0.85, STONE_BEIGE, B.TRIM_DARK, false)
			if lod == 0:
				# 세대별 에어컨 실외기 (측면·후면 발코니 밖 철제 거치대)
				_ac_unit(k, Vector3(1.15, fy + 0.16, back_z + 0.26), PI, 0.88)
				_ac_unit(k, Vector3(-3.35, fy + 0.16, back_z + 0.26), PI, 0.88)
				if f % 2 == 0:
					_ac_unit(k, Vector3(-bw * 0.5 - 0.26, fy + 0.16, cz - 1.2), PI * 0.5, 0.88)
	# 우측 계단실 세로 석재 프레임 & 수직 유리 띠 (다세대 주택 특유의 계단실 코어 표정)
	k.paint(STONE_BEIGE, 0.72, 0.0, 0.22)
	k.box(Vector3(2.35, f_h * 4.0 + 0.2, 0.28), Vector3(4.15, upper_y + f_h * 2.0, front_z - 0.12), 0.0)
	B.set_glass(k, true, 1, 0.22)
	k.box(Vector3(1.25, f_h * 3.8, 0.12), Vector3(4.15, upper_y + f_h * 2.0, front_z - 0.22), 0.0)
	if lod == 0:
		k.paint(B.TRIM_DARK, 0.42, 0.60, 0.16)
		for f: int in range(1, 4):
			k.box(Vector3(1.30, 0.12, 0.16), Vector3(4.15, upper_y + float(f) * f_h, front_z - 0.24), 0.0)

	# 4) 옥상: 2000년대 다세대 빌라 특유의 사방 경사 슬레이트 처마 띠 + 평옥상 설비
	_tile_eave_skirt(k, 0.0, cz, bw, bd, roof_y - 0.10, 1.15, 0.52, B.ROOF_SLATE)
	k.paint(ROOF_GREEN, 0.66, 0.0, 0.24)
	k.box(Vector3(bw - 0.4, 0.16, bd - 0.4), Vector3(0.0, roof_y + 1.04, cz), 0.0)
	B.rooftop_penthouse(k, Vector3(3.6, roof_y + 1.12, 2.2), Vector3(3.3, 2.55, 3.2), STONE_BEIGE, B.ROOF_SLATE)
	_metal_water_tank(k, Vector3(-3.2, roof_y + 1.12, 2.4), 0.88, 1.65, TANK_STEEL, 0.55)
	if lod == 0:
		_ac_unit(k, Vector3(-3.4, roof_y + 1.12, -2.0), 0.0, 0.98)
		_ac_unit(k, Vector3(-2.1, roof_y + 1.12, -2.0), 0.0, 0.98)
		_ac_unit(k, Vector3(-0.8, roof_y + 1.12, -2.0), 0.0, 0.98)
		# 옥상 배기구 + 공동 TV 안테나
		k.steel()
		for vx: float in [0.8, 1.8]:
			k.cyl(0.18, 0.62, Vector3(vx, roof_y + 1.43, -2.4), "y", 8)
			k.cone(0.28, 0.06, 0.20, Vector3(vx, roof_y + 1.82, -2.4), "y", 8)
		k.cyl(0.045, 2.6, Vector3(3.6, roof_y + 3.67 + 1.3, 2.2), "y", 6)
		k.box(Vector3(1.15, 0.04, 0.04), Vector3(3.6, roof_y + 6.0, 2.2), 0.0)
	return k


# ==============================================================================
# 7. b2000_hotel_a: 2000 유리와 돌 9층 비즈니스 호텔, 돌출 유리·강철 입구 캐노피
#    터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~35.2m
# ==============================================================================
static func _b2000_hotel_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var lob_h: float = 4.65
	var f_h: float = 3.15
	var guest_floors: int = 8  # 2~9층 (총 9층)
	var upper_y: float = base_y + lob_h            # 4.79
	var roof_y: float = upper_y + f_h * float(guest_floors)  # 29.99
	var bw: float = 12.2
	var bd: float = 10.6
	var cz: float = 0.80
	var front_z: float = cz - bd * 0.5             # -4.50
	var back_z: float = cz + bd * 0.5              # +6.10

	# 1) 화강암 호텔 광장 + 전면 차량 승하차 진입로
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.26)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_BEIGE, 0.74, 0.0, 0.22)
	k.box(Vector3(13.6, 0.05, 2.8), Vector3(0.0, base_y + 0.025, -5.85), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(STONE_WARM, 0.68, 0.0, 0.24)
		k.box(Vector3(bw, lob_h + f_h * float(guest_floors), bd), Vector3(0.0, base_y + (lob_h + f_h * float(guest_floors)) * 0.5, cz), 0.0)
		# 중앙 전면 세로 유리 아트리움 띠 + 좌우 객실 유리 띠
		B.set_glass(k, true, 1, 0.28)
		k.box(Vector3(3.6, f_h * float(guest_floors) + lob_h * 0.8, 0.45), Vector3(0.0, base_y + (lob_h + f_h * float(guest_floors)) * 0.5, front_z - 0.12), 0.0)
		for f: int in range(0, guest_floors, 2):
			var fy: float = upper_y + float(f) * f_h + 1.5
			B.set_glass(k, B.hash_lit(870, f, 0, 0.7), 1, 0.24)
			k.box(Vector3(bw * 0.86, 1.45, bd + 0.08), Vector3(0.0, fy, cz), 0.0)
			k.box(Vector3(bw + 0.08, 1.45, bd * 0.74), Vector3(0.0, fy, cz), 0.0)
		# 돌출 입구 캐노피 + 옥상 크라운 + 펜트하우스
		k.paint(B.TRIM_DARK, 0.36, 0.75, 0.16)
		k.box(Vector3(6.6, 0.34, 2.55), Vector3(0.0, 3.65, front_z - 1.25), 0.0)
		k.paint(STONE_WARM, 0.66, 0.0, 0.22)
		k.box(Vector3(bw + 0.35, 1.45, bd + 0.35), Vector3(0.0, roof_y + 0.72, cz), 0.0)
		k.box(Vector3(5.2, 3.0, 4.4), Vector3(0.0, roof_y + 2.5, cz + 0.6), 0.0)
		return k

	# 2) 1층 석재+유리 호텔 로비 + 돌출 강철·유리 입구 캐노피 (입구 캐노피 핵심!)
	k.paint(STONE_DARK, 0.66, 0.06, 0.24)
	k.box(Vector3(bw, lob_h, bd), Vector3(0.0, base_y + lob_h * 0.5, cz), 0.0)
	# 전면 로비: 중앙 회전/양개 유리 정문 + 좌·우 대형 로비 라운지 유리창
	_shop_front_modern(k, Vector3(-4.15, base_y, front_z), 0.0, 3.35, 3.65, B.TRIM_BRONZE, 1, -0.9, Color(0, 0, 0, 0), true)
	_shop_front_modern(k, Vector3(4.15, base_y, front_z), 0.0, 3.35, 3.65, B.TRIM_BRONZE, 1, 0.9, Color(0, 0, 0, 0), true)
	# 중앙 호텔 로비 유리문 (사람 키 2.4m) + 원형 회전 도어 프레임
	_shop_front_modern(k, Vector3(0.0, base_y, front_z), 0.0, 3.90, 3.65, B.TRIM_BRONZE, 1, 0.0, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(B.TRIM_BRONZE, 0.32, 0.78, 0.12)
		k.cyl(1.08, 2.45, Vector3(0.0, base_y + 1.225, front_z - 0.12), "y", 12)
		B.set_glass(k, true, 1, 0.34)
		k.cyl(1.11, 2.15, Vector3(0.0, base_y + 1.225, front_z - 0.12), "y", 12)
	# 측면·후면 1층 호텔 레스토랑/라운지 창문 마감
	for sx: float in [-1.0, 1.0]:
		for bz: float in [-2.4, 0.8, 3.8]:
			B.window_unit(k, Vector3(sx * bw * 0.5, base_y + 2.35, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 2.15, 2.45, B.TRIM_BRONZE, true, 1, Color(0, 0, 0, 0), true)
	for bx: float in [-3.4, 0.0]:
		B.window_unit(k, Vector3(bx, base_y + 2.35, back_z), PI, 2.15, 2.25, B.TRIM_BRONZE, bx == 0.0, 1, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(Color("#474d54"), 0.50, 0.48, 0.26)
		k.box(Vector3(1.6, 2.35, 0.14), Vector3(3.6, base_y + 1.18, back_z + 0.04), 0.0)

	# 호텔 상징: 대형 캔틸레버 유리·브론즈 입구 캐노피 (z: -4.50 .. -7.00, 16x16m 터 안!)
	var can_w: float = 6.60
	var can_d: float = 2.45
	var can_y: float = base_y + 3.65
	k.paint(B.TRIM_BRONZE, 0.32, 0.78, 0.14)
	k.box(Vector3(can_w, 0.28, can_d), Vector3(0.0, can_y, front_z - can_d * 0.5), 0.0)
	# 캐노피 상면 채광 유리 인서트 + 하부 따뜻한 로비 천장 조명 + 기하 엠블럼(글자 없음!)
	B.set_glass(k, false, 1)
	k.box(Vector3(can_w - 0.70, 0.08, can_d - 0.65), Vector3(0.0, can_y + 0.14, front_z - can_d * 0.5), 0.0)
	k.glow(Color("#ffecc2"), 0.58, true)
	k.box(Vector3(can_w - 1.2, 0.05, can_d - 0.95), Vector3(0.0, can_y - 0.16, front_z - can_d * 0.5), 0.0)
	# 캐노피 지지 석재 기둥 2본 + 인장 강봉 2본
	k.paint(STONE_WARM, 0.68, 0.0, 0.22)
	for sx: float in [-2.85, 2.85]:
		k.box(Vector3(0.42, can_y - base_y - 0.14, 0.42), Vector3(sx, base_y + (can_y - base_y - 0.14) * 0.5, front_z - can_d + 0.30), 0.0)
	if lod == 0:
		k.bright_steel()
		for sx: float in [-2.55, 2.55]:
			k.tube([Vector3(sx, upper_y + 0.15, front_z), Vector3(sx, can_y + 0.10, front_z - can_d + 0.32)], 0.032, 6)
		# 캐노피 정면 중앙 호텔 기하 엠블럼 명판 (글자 없는 브론즈 명판 + 황금 다이아몬드·수평 바)
		k.paint(B.TRIM_DARK, 0.38, 0.65, 0.14)
		k.box(Vector3(2.25, 0.46, 0.12), Vector3(0.0, can_y + 0.35, front_z - can_d + 0.08), 0.0)
		k.brass()
		var ek: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0.0, can_y + 0.35, front_z - can_d - 0.01))
		k.box(Vector3(0.26, 0.26, 0.05), Vector3.ZERO, 0.0)
		k.xf = ek
		k.box(Vector3(0.52, 0.06, 0.05), Vector3(-0.62, can_y + 0.35, front_z - can_d - 0.01), 0.0)
		k.box(Vector3(0.52, 0.06, 0.05), Vector3(0.62, can_y + 0.35, front_z - can_d - 0.01), 0.0)
		k.glow(Color("#ffe4a4"), 0.42, true)
		k.box(Vector3(can_w - 0.4, 0.07, 0.06), Vector3(0.0, can_y, front_z - can_d - 0.03), 0.0)
		# 전면 좌우 석조 화단 + 가로 볼라드등
		for sx: float in [-5.1, 5.1]:
			k.paint(STONE_DARK, 0.68, 0.0, 0.24)
			k.box(Vector3(1.95, 0.55, 1.15), Vector3(sx, base_y + 0.275, front_z - 1.35), 0.0)
			B.bush(k, Vector3(sx, base_y + 0.55, front_z - 1.35), 0.58, 8710 + int(sx), B.FOLIAGE_B)
		for bx: float in [-4.0, -1.6, 1.6, 4.0]:
			k.paint(B.TRIM_DARK, 0.40, 0.65, 0.16)
			k.cyl(0.07, 0.72, Vector3(bx, base_y + 0.36, -6.95), "y", 8)
			k.glow(Color("#ffe6b0"), 0.62, true)
			k.cyl(0.075, 0.10, Vector3(bx, base_y + 0.64, -6.95), "y", 8)

	# 3) 2~8층 유리와 돌의 조화 (따뜻한 라임스톤 석재 프레임 + 깊은 청회색 오목 유리창 + 중앙 유리 아트리움 베이!)
	k.paint(STONE_WARM, 0.66, 0.0, 0.22)
	k.box(Vector3(bw + 0.32, 0.32, bd + 0.32), Vector3(0.0, upper_y, cz), 0.0)
	B.facade_block(k, Vector2(0.0, cz), bw, bd, upper_y, guest_floors - 1, f_h, 5, 4, STONE_BEIGE, 0.68, 0.22, B.TRIM_BRONZE, 8701, {
		"recess": 0.26, "pier_w": 0.56, "corner_w": 0.84, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.55, "lit_ratio": 0.48, "glass_style": 1,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": STONE_WARM, "spandrel_proj": 0.06
	})
	# 전면 중앙 돌출 유리 커튼월 베이 (2~9층 관통, 유리와 돌의 대비를 선명하게!)
	var bay_h: float = f_h * float(guest_floors)
	B.curtain_wall_block(k, Vector2(0.0, front_z - 0.12), 3.65, 0.72, upper_y, guest_floors, f_h, 3, 1, B.TRIM_BRONZE, STONE_DARK, 1, 8705, {
		"fin_proj": 0.16, "fin_w": 0.11, "spandrel_h": 0.68, "lit_ratio": 0.56, "metal": 0.72
	})
	# 9층 최상층 스카이 라운지(전체 유리 커튼월 + 석재 모서리 기둥 + 상단 석재 왕관 코니스)
	var y9: float = upper_y + f_h * float(guest_floors - 1)
	B.curtain_wall_block(k, Vector2(0.0, cz), bw - 0.16, bd - 0.16, y9, 1, f_h, 5, 4, B.TRIM_BRONZE, STONE_DARK, 1, 8709, {
		"fin_proj": 0.14, "fin_w": 0.14, "spandrel_h": 0.55, "lit_ratio": 0.72, "metal": 0.75
	})
	# 네 모서리 9층 석재 기둥
	k.paint(STONE_WARM, 0.66, 0.0, 0.22)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.92, f_h, 0.92), Vector3(sx * (bw * 0.5 - 0.42), y9 + f_h * 0.5, cz + sz * (bd * 0.5 - 0.42)), 0.0)

	# 4) 상단 석재 크라운 + 야간 온백색 간접조명 띠 + 옥상 설비(비워 두지 않음!)
	B.cornice(k, 0.0, cz, bw, bd, roof_y, 0.62, STONE_WARM, 0.36, false)
	B.flat_roof_parapet(k, 0.0, cz, bw, bd, roof_y + 0.62, 1.15, STONE_BEIGE, B.TRIM_BRONZE, B.ROOF_GRAVEL)
	if lod == 0:
		k.glow(Color("#ffe4a8"), 0.34, true)
		k.box(Vector3(bw + 0.22, 0.14, bd + 0.22), Vector3(0.0, roof_y + 0.52, cz), 0.0)
	# 옥상 기계실 펜트하우스 + 유리 채광 천창 + 대형 공조기 2대 + 항공등
	var rdeck: float = roof_y + 0.78
	B.rooftop_penthouse(k, Vector3(0.0, rdeck, cz + 1.8), Vector3(5.6, 3.05, 4.2), STONE_WARM, B.TRIM_BRONZE)
	B.rooftop_hvac(k, Vector3(-3.3, rdeck, cz - 2.2), 2.8, 1.35, 1.9)
	B.rooftop_hvac(k, Vector3(3.3, rdeck, cz - 2.2), 2.8, 1.35, 1.9)
	# 중앙 유리 피라미드 채광 천창
	B.set_glass(k, true, 1, 0.26)
	k.cone(1.65, 0.12, 1.25, Vector3(0.0, rdeck + 0.62, cz - 2.1), "y", 4)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.06, 2.2, Vector3(0.0, rdeck + 3.05 + 1.1, cz + 1.8), "y", 6)
		k.glow(Color("#ff3830"), 0.85, true)
		k.ball(0.16, Vector3(0.0, rdeck + 5.3, cz + 1.8), 6)
	return k


# ==============================================================================
# 8. b2020_house_a: 2020 현대 평지붕 주택, 캔틸레버 2층 + 지붕 태양광 패널 어레이
#    터: 16x16m 안 (14.4 x 14.4m), 앞 -Z, 높이 ~8.2m
# ==============================================================================
static func _b2020_house_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var f1_h: float = 3.15
	var f2_y: float = base_y + f1_h   # 3.29
	var f2_h: float = 2.95
	var roof_y: float = f2_y + f2_h   # 6.24

	# 1) 깔끔한 현대 조경 대지 (잔디 + 대형 화강암 디딤석 + 우측 카포트 포장)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.22)
	k.box(Vector3(4.2, 0.05, 8.6), Vector3(3.2, base_y + 0.025, -2.2), 0.0)
	k.paint(STONE_GRAY, 0.78, 0.0, 0.24)
	k.box(Vector3(7.6, 0.06, 2.2), Vector3(-1.8, base_y + 0.03, -3.6), 0.0)
	if lod == 0:
		for si: int in range(3):
			k.box(Vector3(1.5, 0.06, 0.62), Vector3(-1.4, base_y + 0.03, -5.1 - float(si) * 0.82), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(WALL_CHARCOAL, 0.74, 0.05, 0.22)
		k.box(Vector3(7.8, f1_h, 7.6), Vector3(-1.6, base_y + f1_h * 0.5, 1.4), 0.0)
		B.set_glass(k, true, 3, 0.28)
		k.box(Vector3(6.8, 2.1, 7.7), Vector3(-1.6, base_y + 1.45, 1.4), 0.0)
		# 앞으로 뻗어 나온 2층 흰색 캔틸레버 박스 + 우측 카포트 기둥
		k.paint(B.STUCCO_WHITE, 0.68, 0.0, 0.16)
		k.box(Vector3(11.4, f2_h, 8.8), Vector3(-0.2, f2_y + f2_h * 0.5, 0.6), 0.0)
		k.paint(WALL_CHARCOAL, 0.50, 0.45, 0.20)
		k.box(Vector3(0.32, f1_h, 0.32), Vector3(5.0, base_y + f1_h * 0.5, -3.4), 0.0)
		k.box(Vector3(0.32, f1_h, 0.32), Vector3(5.0, base_y + f1_h * 0.5, 4.6), 0.0)
		B.set_glass(k, true, 3, 0.26)
		k.box(Vector3(9.8, 1.45, 8.9), Vector3(-0.2, f2_y + 1.55, 0.6), 0.0)
		# 지붕 위 경사 태양광 패널 2열
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-0.2, roof_y + 0.95, 0.6))
		k.paint(SOLAR_BLUE, 0.12, 0.45, 0.05)
		k.box(Vector3(8.8, 0.12, 5.4), Vector3.ZERO, 0.0)
		k.xf = sk
		return k

	# 2) 1층 차콜 노출 콘크리트·석재 본체(x=-1.6, 폭 7.8 x 깊이 7.6) + 우측 2층 하부 개방 카포트!
	B.facade_block(k, Vector2(-1.6, 1.4), 7.8, 7.6, base_y, 1, f1_h, 3, 2, WALL_CHARCOAL, 0.76, 0.24, B.TRIM_DARK, 8801, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.74, "sill_h": 0.45, "head_h": 0.42,
		"max_win_w": 1.85, "lit_ratio": 0.68, "glass_style": 3, "mullions": true, "sills": true, "headers": true,
		"sides": [1, 2, 3]
	})
	# 전면 1층: 넓은 통유리 거실창 + 사람 키 목재 현관문(2.25m) + 우드 포인트 벽면
	var f1_front: float = 1.4 - 7.6 * 0.5  # -2.40
	k.paint(WALL_CHARCOAL, 0.76, 0.0, 0.24)
	k.box(Vector3(7.8, f1_h, 0.34), Vector3(-1.6, base_y + f1_h * 0.5, f1_front + 0.17), 0.0)
	_shop_front_modern(k, Vector3(-3.35, base_y, f1_front), 0.0, 3.65, 2.55, B.TRIM_DARK, 3, -0.95, Color(0, 0, 0, 0), true)
	# 현관 목재 벽 패널 + 사람 키 목재 현관문 + 수직 LED 라인등
	k.paint(B.TIMBER_CEDAR, 0.64, 0.0, 0.18)
	k.box(Vector3(2.85, f1_h - 0.15, 0.12), Vector3(0.45, base_y + (f1_h - 0.15) * 0.5, f1_front - 0.03), 0.0)
	k.paint(Color("#473020"), 0.50, 0.0, 0.16)
	k.box(Vector3(1.12, 2.25, 0.10), Vector3(0.45, base_y + 1.125, f1_front - 0.09), 0.0)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.02, 0.65, Vector3(0.06, base_y + 1.15, f1_front - 0.16), "y", 6)
		k.glow(Color("#ffe8b8"), 0.58, true)
		k.box(Vector3(0.07, 2.10, 0.06), Vector3(1.16, base_y + 1.15, f1_front - 0.11), 0.0)
	# 우측 개방 카포트 지지 강철 H기둥 2본 + 목재 소핏 천장 + 주차 스토퍼
	k.paint(B.TRIM_DARK, 0.42, 0.68, 0.18)
	for pz: float in [-3.4, 4.6]:
		k.box(Vector3(0.28, f1_h, 0.28), Vector3(5.05, base_y + f1_h * 0.5, pz), 0.0)
	# 캔틸레버 하부 따뜻한 삼나무(cedar) 소핏 천장
	k.paint(B.TIMBER_CEDAR, 0.68, 0.0, 0.16)
	k.box(Vector3(11.3, 0.14, 8.7), Vector3(-0.2, f2_y - 0.07, 0.6), 0.0)
	if lod == 0:
		k.glow(Color("#fff0cc"), 0.52, true)
		for lx: float in [-3.2, 0.4, 3.6]:
			k.cyl(0.10, 0.04, Vector3(lx, f2_y - 0.15, -3.15), "y", 8)
		# 카포트 벽면 EV 충전기 + 뒤쪽 실외기
		k.paint(B.STUCCO_WHITE, 0.36, 0.25, 0.10)
		k.box(Vector3(0.24, 0.52, 0.36), Vector3(2.42, base_y + 1.25, 0.2), 0.0)
		k.glow(Color("#48e8a8"), 0.62, true)
		k.box(Vector3(0.26, 0.14, 0.12), Vector3(2.42, base_y + 1.38, 0.2), 0.0)
		_ac_unit(k, Vector3(2.58, base_y, 3.8), -PI * 0.5, 0.92)

	# 3) 2층 앞으로 뻗은 화이트 스타코 캔틸레버 박스(11.4m x 8.8m) + 목재 수직 루버 + 유리 난간 발코니
	B.facade_block(k, Vector2(-0.2, 0.6), 11.4, 8.8, f2_y, 1, f2_h, 4, 3, B.STUCCO_WHITE, 0.68, 0.16, B.TRIM_DARK, 8805, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.80, "sill_h": 0.68, "head_h": 0.40,
		"max_win_w": 1.95, "lit_ratio": 0.54, "glass_style": 3, "mullions": true, "sills": true, "headers": true
	})
	# 전면 우측 세로 삼나무 목재 루버 프라이버시 스크린 + 전면 좌측 유리 난간 발코니
	var f2_front: float = 0.6 - 8.8 * 0.5  # -3.80
	B.balcony(k, Vector3(-2.6, f2_y + 0.04, f2_front), 0.0, 5.2, 1.05, B.STUCCO_WHITE, B.TRIM_DARK, true)
	if lod == 0:
		k.paint(B.TIMBER_CEDAR, 0.66, 0.0, 0.16)
		for i: int in range(10):
			var lx: float = 1.65 + float(i) * 0.28
			k.box(Vector3(0.07, f2_h - 0.30, 0.16), Vector3(lx, f2_y + f2_h * 0.5, f2_front - 0.12), 0.0)

	# 4) 평지붕 옥상 (핵심: 2열 대형 경사 태양광 패널 어레이 + 채광 천창 + 옥상 녹지 화단 + 파라펫!)
	B.flat_roof_parapet(k, -0.2, 0.6, 11.4, 8.8, roof_y, 0.68, B.STUCCO_WHITE, B.TRIM_DARK, B.ROOF_GRAVEL)
	# 태양광 패널 어레이 2열 (남향 -Z 경사, 총 폭 9.0m x 2열)
	_solar_array(k, Vector3(-0.2, roof_y + 0.16, -1.25), 0.0, 8.8, 2.35, 0.34, 4)
	_solar_array(k, Vector3(-0.2, roof_y + 0.16, 2.15), 0.0, 8.8, 2.35, 0.34, 4)
	if lod == 0:
		# 옥상 측면 유리 채광 천창 + 소형 세덤 화단 + 환기구
		k.paint(B.TRIM_DARK, 0.38, 0.68, 0.14)
		k.box(Vector3(1.65, 0.28, 1.35), Vector3(-4.2, roof_y + 0.30, 3.8), 0.0)
		B.set_glass(k, true, 3, 0.24)
		k.box(Vector3(1.45, 0.10, 1.15), Vector3(-4.2, roof_y + 0.45, 3.8), 0.0)
		k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
		k.box(Vector3(1.2, 0.18, 7.6), Vector3(4.65, roof_y + 0.25, 0.6), 0.0)
		_ac_unit(k, Vector3(4.5, roof_y + 0.16, 3.6), PI, 0.92)

	# 5) 현대 목재 슬랫 낮은 담장 + 볼라드등 + 정원수
	if lod == 0:
		for bx: float in [-4.8, -2.5, -0.2]:
			k.paint(B.TRIM_DARK, 0.40, 0.65, 0.16)
			k.cyl(0.06, 0.58, Vector3(bx, base_y + 0.29, -6.55), "y", 8)
			k.glow(Color("#ffe6b0"), 0.55, true)
			k.cyl(0.065, 0.09, Vector3(bx, base_y + 0.50, -6.55), "y", 8)
	B.fence_segment(k, Vector3(-6.8, base_y, -6.8), Vector3(-6.8, base_y, 6.8), 1.05, B.TIMBER_CEDAR, false)
	B.fence_segment(k, Vector3(6.8, base_y, -3.5), Vector3(6.8, base_y, 6.8), 1.05, B.TIMBER_CEDAR, false)
	B.fence_segment(k, Vector3(-6.8, base_y, 6.8), Vector3(6.8, base_y, 6.8), 1.05, B.TIMBER_CEDAR, false)
	B.tree_organic(k, Vector3(-5.0, base_y, -4.8), 5.0, 1.62, 8811, B.FOLIAGE_B, B.FOLIAGE_A)
	B.bush(k, Vector3(-3.0, base_y, -5.6), 0.54, 8812, B.FOLIAGE_A)
	B.bush(k, Vector3(-5.6, base_y, -2.2), 0.52, 8813, B.FOLIAGE_B)
	return k


# ==============================================================================
# 9. b2020_shop_a: 2020 4층 트렌디 상가(따뜻한 나무 루버 + 큰 유리 + 옥상 정원·파고라)
#    터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~19.0m
# ==============================================================================
static func _b2020_shop_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 4.20
	var f_h: float = 3.35
	var upper_y: float = base_y + g_h          # 4.34
	var roof_y: float = upper_y + f_h * 3.0    # 14.39 (총 4층 + 옥상 정원)
	var bw: float = 12.2
	var bd: float = 10.8
	var cz: float = 0.55
	var front_z: float = cz - bd * 0.5         # -4.85
	var back_z: float = cz + bd * 0.5          # +5.95

	# 1) 밝은 화강암 보도블록 대지 + 전면 목재 데크 카페 존
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.22)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.18)
	k.box(Vector3(12.6, 0.06, 2.0), Vector3(0.0, base_y + 0.03, -5.85), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(WALL_CHARCOAL, 0.70, 0.10, 0.22)
		k.box(Vector3(bw, g_h + f_h * 3.0, bd), Vector3(0.0, base_y + (g_h + f_h * 3.0) * 0.5, cz), 0.0)
		B.set_glass(k, true, 3, 0.28)
		k.box(Vector3(bw * 0.88, g_h * 0.78, bd + 0.08), Vector3(0.0, base_y + 1.85, cz), 0.0)
		for f: int in range(3):
			var fy: float = upper_y + float(f) * f_h + 1.7
			k.box(Vector3(bw * 0.88, 2.15, bd + 0.08), Vector3(0.0, fy, cz), 0.0)
			k.box(Vector3(bw + 0.08, 2.15, bd * 0.80), Vector3(0.0, fy, cz), 0.0)
		# 전면 나무 루버 패널 + 옥상 정원 녹지·나무 2그루·파고라
		k.paint(B.TIMBER_CEDAR, 0.68, 0.0, 0.16)
		k.box(Vector3(5.2, f_h * 3.0, 0.26), Vector3(-2.6, upper_y + f_h * 1.5, front_z - 0.14), 0.0)
		k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
		k.box(Vector3(bw - 0.2, 0.35, bd - 0.2), Vector3(0.0, roof_y + 0.18, cz), 0.0)
		B.tree_organic(k, Vector3(-3.2, roof_y + 0.3, -1.6), 4.4, 1.45, 8901, B.FOLIAGE_B, B.FOLIAGE_A)
		B.tree_organic(k, Vector3(3.4, roof_y + 0.3, -1.4), 4.0, 1.35, 8902, B.FOLIAGE_A, B.FOLIAGE_B)
		k.paint(WALL_CHARCOAL, 0.70, 0.1, 0.20)
		k.box(Vector3(3.4, 2.6, 3.2), Vector3(3.4, roof_y + 1.5, 3.2), 0.0)
		return k

	# 2) 1층 큰 통유리 쇼윈도 & 사람 키 출입문 + 삼나무 천장 소핏 + 전면 벤치/화분
	k.paint(WALL_CHARCOAL, 0.70, 0.10, 0.22)
	k.box(Vector3(bw, g_h, bd), Vector3(0.0, base_y + g_h * 0.5, cz), 0.0)
	_shop_front_modern(k, Vector3(-3.25, base_y, front_z), 0.0, 5.10, 3.50, B.TRIM_DARK, 3, 1.15, B.TIMBER_CEDAR, true)
	_shop_front_modern(k, Vector3(2.95, base_y, front_z), 0.0, 5.35, 3.50, B.TRIM_DARK, 3, -1.25, B.TIMBER_CEDAR, true)
	# 좌·우측 1층 대형 유리 진열창 + 후면 1층 창문·출입문 (네 면 마감!)
	_shop_front_modern(k, Vector3(-bw * 0.5, base_y, cz - 1.8), PI * 0.5, 5.20, 3.50, B.TRIM_DARK, 3, -1.2, B.TIMBER_CEDAR, true)
	B.window_unit(k, Vector3(-bw * 0.5, base_y + 2.15, cz + 2.8), PI * 0.5, 2.65, 2.25, B.TRIM_DARK, true, 3, Color(0, 0, 0, 0), true)
	for bz: float in [-2.2, 0.8, 3.6]:
		B.window_unit(k, Vector3(bw * 0.5, base_y + 2.15, bz), -PI * 0.5, 2.25, 2.25, B.TRIM_DARK, bz < 2.0, 3, Color(0, 0, 0, 0), true)
	for bx: float in [-3.4, 0.2]:
		B.window_unit(k, Vector3(bx, base_y + 2.15, back_z), PI, 2.25, 1.95, B.TRIM_DARK, bx > -1.0, 3, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(B.TRIM_DARK, 0.45, 0.55, 0.22)
		k.box(Vector3(1.25, 2.25, 0.14), Vector3(3.8, base_y + 1.125, back_z + 0.04), 0.0)
		# 전면 카페 벤치 1개 + 모던 화분 2개
		B.bench_unit(k, Vector3(-3.6, base_y + 0.06, -6.15), 0.0)
		for px: float in [4.6, -5.4]:
			k.paint(WALL_CHARCOAL, 0.70, 0.0, 0.20)
			k.box(Vector3(1.25, 0.56, 0.78), Vector3(px, base_y + 0.34, -6.10), 0.0)
			B.bush(k, Vector3(px, base_y + 0.62, -6.10), 0.48, 8910 + int(px), B.FOLIAGE_B)
	# 절제된 2020 도형 간판 2개 (1층 상단)
	_geo_sign(k, Vector3(-3.25, base_y + 3.85, front_z), 0.0, 4.4, 0.56, 0.16, WALL_CHARCOAL, Color("#ffdf9e"), 0, true)
	_geo_sign(k, Vector3(2.95, base_y + 3.85, front_z), 0.0, 4.4, 0.56, 0.16, SIGN_TEAL, Color("#b8ffec"), 2, true)

	# 3) 2~4층 큰 오목 유리(0.26m) + 다크 스틸·화이트 프레임 + 핵심 상징 '따뜻한 나무 루버(Wood Louvers)'!
	B.facade_block(k, Vector2(0.0, cz), bw, bd, upper_y, 3, f_h, 4, 3, WALL_CHARCOAL, 0.70, 0.18, B.TRIM_DARK, 8901, {
		"recess": 0.26, "pier_w": 0.44, "corner_w": 0.66, "sill_h": 0.46, "head_h": 0.36,
		"max_win_w": 2.45, "lit_ratio": 0.62, "glass_style": 3, "office_mode": true,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": B.STUCCO_WHITE, "spandrel_proj": 0.08
	})
	# 핵심 상징: 전면(-Z)과 좌측면(-X)에 리듬감 있게 배치된 수직 삼나무 루버 스크린!
	var louver_step: float = 0.28 if lod == 0 else 0.72
	k.paint(B.TIMBER_CEDAR, 0.66, 0.0, 0.14)
	# 전면 2~4층 교차 배치 루버 구역 (2·4층 좌측, 3층 우측, 측면 2~4층 중앙 -> 큰 유리가 반쯤 비치며 입체감 극대화!)
	for f: int in range(3):
		var fy: float = upper_y + float(f) * f_h
		var lx0: float = -5.45 if f % 2 == 0 else 0.25
		var lx1: float = -0.15 if f % 2 == 0 else 5.45
		# 상·하 루버 지지 횡바
		k.paint(B.TRIM_DARK, 0.40, 0.68, 0.16)
		k.box(Vector3(lx1 - lx0 + 0.12, 0.07, 0.22), Vector3((lx0 + lx1) * 0.5, fy + 0.26, front_z - 0.16), 0.0)
		k.box(Vector3(lx1 - lx0 + 0.12, 0.07, 0.22), Vector3((lx0 + lx1) * 0.5, fy + f_h - 0.22, front_z - 0.16), 0.0)
		k.paint(B.TIMBER_CEDAR, 0.66, 0.0, 0.14)
		var x: float = lx0
		while x <= lx1 + 0.01:
			k.box(Vector3(0.075, f_h - 0.48, 0.20), Vector3(x, fy + f_h * 0.5, front_z - 0.18), 0.0)
			x += louver_step
		# 좌측면(-X)과 우측면(+X)에도 층별 교차 나무 루버 스크린 (네 면 일관 디자인!)
		var side_x: float = -bw * 0.5 - 0.18 if f % 2 == 0 else bw * 0.5 + 0.18
		var lz0: float = cz - 4.4
		var lz1: float = cz + 0.8
		var z: float = lz0
		while z <= lz1 + 0.01:
			k.box(Vector3(0.20, f_h - 0.48, 0.075), Vector3(side_x, fy + f_h * 0.5, z), 0.0)
			z += louver_step * 1.15
	# 후면(+Z) 깔끔한 수평 알루미늄 차양 루버 3단
	if lod == 0:
		k.paint(B.TIMBER_WARM, 0.68, 0.0, 0.16)
		for f: int in range(3):
			k.box(Vector3(bw - 0.6, 0.08, 0.36), Vector3(0.0, upper_y + float(f) * f_h + f_h - 0.30, back_z + 0.18), 0.0)

	# 4) 핵심 상징: 풍성한 옥상 정원 (Rooftop Garden — 유리 난간, 목재 데크, 잔디, 나무 2그루, 파고라, 카페 벤치, 조명!)
	# 옥상 바닥: 푸른 잔디 + 전면 목재 데크 산책로
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.14)
	k.box(Vector3(bw - 0.20, 0.22, bd - 0.20), Vector3(0.0, roof_y + 0.11, cz), 0.0)
	k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.18)
	k.box(Vector3(bw - 1.2, 0.26, 4.4), Vector3(0.0, roof_y + 0.13, front_z + 2.8), 0.0)
	# 옥상 외곽 투명 강화유리 난간 + 다크 스틸 핸드레일 (정원이 밖에서 잘 보이게!)
	k.paint(Color("#446c80"), 0.08, 0.36, 0.0)
	k.box(Vector3(bw - 0.16, 1.05, 0.06), Vector3(0.0, roof_y + 0.74, front_z + 0.08), 0.0)
	k.box(Vector3(bw - 0.16, 1.05, 0.06), Vector3(0.0, roof_y + 0.74, back_z - 0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 1.05, bd - 0.20), Vector3(sx * (bw * 0.5 - 0.08), roof_y + 0.74, cz), 0.0)
	k.paint(B.TRIM_DARK, 0.36, 0.72, 0.14)
	k.box(Vector3(bw, 0.08, 0.10), Vector3(0.0, roof_y + 1.28, front_z + 0.08), 0.0)
	k.box(Vector3(bw, 0.08, 0.10), Vector3(0.0, roof_y + 1.28, back_z - 0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.10, 0.08, bd), Vector3(sx * (bw * 0.5 - 0.08), roof_y + 1.28, cz), 0.0)

	# 옥상 계단실 펜트하우스(우측 뒤) + 좌측 목재 정원 파고라(Pergola) + 나무 2그루 + 화단 관목
	B.rooftop_penthouse(k, Vector3(3.6, roof_y + 0.22, cz + 2.8), Vector3(3.4, 2.75, 3.2), WALL_CHARCOAL, B.TIMBER_CEDAR)
	# 옥상 목재 파고라 (x=-2.2, z=+1.8, 폭 4.6 x 깊이 3.8 x 높이 2.75)
	var pg_x: float = -2.2
	var pg_z: float = cz + 1.8
	k.paint(B.TIMBER_CEDAR, 0.68, 0.0, 0.16)
	for sx: float in [-2.1, 2.1]:
		for sz: float in [-1.7, 1.7]:
			k.box(Vector3(0.18, 2.75, 0.18), Vector3(pg_x + sx, roof_y + 0.22 + 1.375, pg_z + sz), 0.0)
	k.box(Vector3(4.6, 0.18, 0.18), Vector3(pg_x, roof_y + 2.95, pg_z - 1.7), 0.0)
	k.box(Vector3(4.6, 0.18, 0.18), Vector3(pg_x, roof_y + 2.95, pg_z + 1.7), 0.0)
	if lod == 0:
		for ri: int in range(-4, 5):
			k.box(Vector3(0.08, 0.14, 3.8), Vector3(pg_x + float(ri) * 0.52, roof_y + 3.06, pg_z), 0.0)
		# 파고라 아래 야간 따뜻한 카페 조명 바 + 벤치 2개 + 차폐된 옥상 실외기
		k.glow(Color("#ffe29e"), 0.55, true)
		k.box(Vector3(3.6, 0.06, 0.12), Vector3(pg_x, roof_y + 2.82, pg_z), 0.0)
		B.bench_unit(k, Vector3(pg_x, roof_y + 0.24, pg_z + 0.65), 0.0)
		B.bench_unit(k, Vector3(1.6, roof_y + 0.26, front_z + 2.2), PI)
		_ac_unit(k, Vector3(3.8, roof_y + 0.22, cz - 0.2), -PI * 0.5, 0.98)
		_ac_unit(k, Vector3(3.8, roof_y + 0.22, cz - 1.3), -PI * 0.5, 0.98)
	# 옥상 정원 나무 2그루 + 화단 관목 4개
	B.tree_organic(k, Vector3(-3.8, roof_y + 0.22, front_z + 1.65), 4.2, 1.48, 8921, B.FOLIAGE_B, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(3.8, roof_y + 0.22, front_z + 1.65), 3.8, 1.38, 8922, B.FOLIAGE_A, B.FOLIAGE_B)
	if lod == 0:
		for px: float in [-1.2, 1.2]:
			k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.18)
			k.box(Vector3(1.8, 0.45, 0.68), Vector3(px, roof_y + 0.45, front_z + 0.75), 0.0)
			B.bush(k, Vector3(px, roof_y + 0.68, front_z + 0.75), 0.52, 8925 + int(px), B.FOLIAGE_B)
	return k


# ==============================================================================
# 10. b2020_shop_b: 2020 4층 계단형 상업 건물 (층마다 뒤로 물러나는 테라스 + 외부 계단 + 태양광)
#     터: 16x16m 안 (14.6 x 14.6m), 앞 -Z, 높이 ~16.8m
# ==============================================================================
static func _b2020_shop_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var f1_h: float = 4.00
	var f2_h: float = 3.35
	var f3_h: float = 3.30
	var f4_h: float = 3.25
	var y1: float = base_y + f1_h          # 4.14 (2층 바닥 / 2층 테라스)
	var y2: float = y1 + f2_h              # 7.49 (3층 바닥 / 3층 테라스)
	var y3: float = y2 + f3_h              # 10.79 (4층 바닥 / 4층 테라스)
	var y4: float = y3 + f4_h              # 14.04 (최상부 옥상)

	# 4개 층의 계단식 치수 [폭, 깊이, cz] (뒤쪽 +Z 기준선 z=+6.20을 맞추며 앞쪽 -Z에서 계단처럼 후퇴!)
	var back_edge: float = 6.20
	var w1: float = 12.6; var d1: float = 11.4; var cz1: float = back_edge - d1 * 0.5  # z: -5.2 .. +6.2
	var w2: float = 12.2; var d2: float = 9.0;  var cz2: float = back_edge - d2 * 0.5  # z: -2.8 .. +6.2
	var w3: float = 11.4; var d3: float = 6.6;  var cz3: float = back_edge - d3 * 0.5  # z: -0.4 .. +6.2
	var w4: float = 9.8;  var d4: float = 4.6;  var cz4: float = back_edge - d4 * 0.5  # z: +1.6 .. +6.2

	# 1) 깔끔한 도시 광장 포장 대지
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.22)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 계단형 실루엣 유지!)
	if lod == 2:
		var specs: Array = [
			[w1, f1_h, d1, base_y, cz1, B.CONC_LIGHT],
			[w2, f2_h, d2, y1, cz2, WALL_IVORY],
			[w3, f3_h, d3, y2, cz3, B.CONC_LIGHT],
			[w4, f4_h, d4, y3, cz4, WALL_CHARCOAL]
		]
		for i: int in range(specs.size()):
			var sp: Array = specs[i]
			var sw: float = float(sp[0]); var sh: float = float(sp[1]); var sd: float = float(sp[2])
			var sy: float = float(sp[3]); var scz: float = float(sp[4])
			k.paint(sp[5], 0.72, 0.05, 0.20)
			k.box(Vector3(sw, sh, sd), Vector3(0.0, sy + sh * 0.5, scz), 0.0)
			B.set_glass(k, true, 3, 0.26)
			k.box(Vector3(sw * 0.86, sh * 0.58, sd + 0.08), Vector3(0.0, sy + sh * 0.52, scz), 0.0)
			k.box(Vector3(sw + 0.08, sh * 0.58, sd * 0.74), Vector3(0.0, sy + sh * 0.52, scz), 0.0)
		k.paint(B.TIMBER_CEDAR, 0.68, 0.0, 0.16)
		k.box(Vector3(w4 + 0.6, 0.28, d4 + 0.8), Vector3(0.0, y4 + 0.14, cz4 - 0.2), 0.0)
		return k

	# 2) 1층 노출 콘크리트 + 다크 스틸 대형 상업 아케이드 (전면·양측면 진열창, 후면 창·출입문)
	var f1_front: float = cz1 - d1 * 0.5  # -5.20
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.22)
	k.box(Vector3(w1, f1_h, d1), Vector3(0.0, base_y + f1_h * 0.5, cz1), 0.0)
	_shop_front_modern(k, Vector3(-3.35, base_y, f1_front), 0.0, 5.20, 3.35, B.TRIM_DARK, 3, 1.15, B.TRIM_DARK, true)
	_shop_front_modern(k, Vector3(3.15, base_y, f1_front), 0.0, 5.35, 3.35, B.TRIM_DARK, 3, -1.15, B.TRIM_DARK, true)
	_geo_sign(k, Vector3(-3.35, base_y + 3.68, f1_front), 0.0, 4.6, 0.54, 0.16, SIGN_NAVY, Color("#a8e4ff"), 1, true)
	_geo_sign(k, Vector3(3.15, base_y + 3.68, f1_front), 0.0, 4.6, 0.54, 0.16, SIGN_ORANGE, Color("#ffe49e"), 0, true)
	# 1층 측면·후면 마감
	for sx: float in [-1.0, 1.0]:
		_shop_front_modern(k, Vector3(sx * w1 * 0.5, base_y, cz1 - 2.2), PI * 0.5 if sx < 0.0 else -PI * 0.5, 4.8, 3.35, B.TRIM_DARK, 3, 0.0, B.TRIM_DARK, true)
		B.window_unit(k, Vector3(sx * w1 * 0.5, base_y + 2.1, cz1 + 2.8), PI * 0.5 if sx < 0.0 else -PI * 0.5, 2.5, 2.1, B.TRIM_DARK, true, 3, Color(0, 0, 0, 0), true)
	for bx: float in [-3.4, 0.2]:
		B.window_unit(k, Vector3(bx, base_y + 2.1, back_edge), PI, 2.3, 1.9, B.TRIM_DARK, bx > -1.0, 3, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(B.TRIM_DARK, 0.48, 0.55, 0.22)
		k.box(Vector3(1.25, 2.25, 0.14), Vector3(3.8, base_y + 1.125, back_edge + 0.04), 0.0)

	# 3) 2층·3층·4층 계단형 후퇴 매스 + 층별 오픈 테라스(목재 데크 + 강화유리 난간 + 화단 + 야외 연결 계단!)
	var tier_cfgs: Array = [
		[w2, d2, cz2, y1, f2_h, 4, 3, WALL_IVORY, B.TIMBER_CEDAR, 8952, w1, d1, cz1],
		[w3, d3, cz3, y2, f3_h, 4, 2, B.CONC_LIGHT, WALL_CHARCOAL, 8953, w2, d2, cz2],
		[w4, d4, cz4, y3, f4_h, 3, 2, WALL_CHARCOAL, B.TIMBER_CEDAR, 8954, w3, d3, cz3]
	]
	for ti: int in range(tier_cfgs.size()):
		var tc: Array = tier_cfgs[ti]
		var tw: float = float(tc[0]); var td: float = float(tc[1]); var tcz: float = float(tc[2])
		var ty: float = float(tc[3]); var tfh: float = float(tc[4])
		var bx: int = int(tc[5]); var bz: int = int(tc[6])
		var wall_c: Color = tc[7]; var accent_c: Color = tc[8]; var seed_v: int = int(tc[9])
		var prev_w: float = float(tc[10]); var prev_d: float = float(tc[11]); var prev_cz: float = float(tc[12])
		var prev_front: float = prev_cz - prev_d * 0.5
		var cur_front: float = tcz - td * 0.5

		# 아래층 테라스 목재 데크 바닥 + 앞쪽 유리 난간 + 화단
		var ter_d: float = cur_front - prev_front
		k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.16)
		k.box(Vector3(prev_w - 0.16, 0.18, ter_d + 0.24), Vector3(0.0, ty + 0.09, prev_front + ter_d * 0.5), 0.0)
		# 테라스 외곽 강화유리 난간 + 핸드레일
		k.paint(Color("#446c80"), 0.08, 0.36, 0.0)
		k.box(Vector3(prev_w - 0.20, 1.02, 0.06), Vector3(0.0, ty + 0.69, prev_front + 0.08), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, 1.02, ter_d + 0.10), Vector3(sx * (prev_w * 0.5 - 0.08), ty + 0.69, prev_front + ter_d * 0.5), 0.0)
		k.paint(B.TRIM_DARK, 0.36, 0.72, 0.14)
		k.box(Vector3(prev_w - 0.12, 0.07, 0.09), Vector3(0.0, ty + 1.22, prev_front + 0.08), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.09, 0.07, ter_d + 0.14), Vector3(sx * (prev_w * 0.5 - 0.08), ty + 1.22, prev_front + ter_d * 0.5), 0.0)

		# 현재 층 오목 창문 파사드 (0.24m 오목 + 창틀·창턱, 네 면 마감)
		B.facade_block(k, Vector2(0.0, tcz), tw, td, ty, 1, tfh, bx, bz, wall_c, 0.72, 0.18, B.TRIM_DARK, seed_v, {
			"recess": 0.24, "pier_w": 0.48, "corner_w": 0.70, "sill_h": 0.50, "head_h": 0.38,
			"max_win_w": 2.25, "lit_ratio": 0.62, "glass_style": 3,
			"mullions": true, "sills": true, "headers": true,
			"spandrel_col": accent_c, "spandrel_proj": 0.06
		})
		# 층별 테라스 상부 슬림 차양 캐노피 + 야간 하부등 + 화단 + 테라스 연결 계단!
		if lod == 0:
			var can_cx: float = -tw * 0.18 if ti % 2 == 0 else tw * 0.18
			k.paint(B.TIMBER_CEDAR, 0.68, 0.0, 0.16)
			k.box(Vector3(tw * 0.52, 0.14, 1.15), Vector3(can_cx, ty + tfh - 0.22, cur_front - 0.56), 0.0)
			k.glow(Color("#ffecc4"), 0.46, true)
			k.box(Vector3(tw * 0.42, 0.04, 0.22), Vector3(can_cx, ty + tfh - 0.31, cur_front - 0.56), 0.0)
			# 테라스 화단과 관목
			for side_s: float in [-1.0, 1.0]:
				var px: float = side_s * (prev_w * 0.34)
				k.paint(WALL_CHARCOAL, 0.72, 0.0, 0.20)
				k.box(Vector3(1.65, 0.46, 0.58), Vector3(px, ty + 0.41, prev_front + 0.56), 0.0)
				B.bush(k, Vector3(px, ty + 0.64, prev_front + 0.56), 0.48, seed_v + int(px * 3.0), B.FOLIAGE_B if ti % 2 == 0 else B.FOLIAGE_A)
			# 2층->3층, 3층->4층 테라스 간 외부 연결 계단 (ti 0, 1만 배치, 월드 좌표 tube 핸드레일로 기둥과 100% 정합!)
			if ti < 2:
				var st_side: float = -1.0 if ti == 0 else 1.0
				var st_x: float = st_side * (tw * 0.5 - 0.78)
				var st_p0 := Vector3(st_x, ty + 0.22, prev_front + 0.45)
				var st_p1 := Vector3(st_x, ty + tfh + 0.08, cur_front - 0.08)
				var sdv: Vector3 = st_p1 - st_p0
				var slen: float = sdv.length()
				var spitch: float = atan2(sdv.y, absf(sdv.z))
				var sk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -spitch), (st_p0 + st_p1) * 0.5)
				k.paint(B.TRIM_DARK, 0.42, 0.68, 0.16)
				k.box(Vector3(1.16, 0.16, slen), Vector3.ZERO, 0.0)
				k.xf = sk
				# 바깥쪽 핸드레일 + 중간 가로봉 (수직 기둥 꼭대기와 정확히 일치!)
				var rx: float = st_side * 0.54
				k.paint(B.TRIM_DARK, 0.42, 0.68, 0.16)
				k.tube([st_p0 + Vector3(rx, 0.94, 0.0), st_p1 + Vector3(rx, 0.94, 0.0)], 0.032, 5)
				k.tube([st_p0 + Vector3(rx, 0.48, 0.0), st_p1 + Vector3(rx, 0.48, 0.0)], 0.022, 4)
				for st: int in range(1, 7):
					var t: float = float(st) / 7.0
					var sp: Vector3 = st_p0.lerp(st_p1, t)
					k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.22)
					k.box(Vector3(1.06, 0.07, 0.30), sp + Vector3(0.0, 0.06, 0.0), 0.0)
					if st == 1 or st == 3 or st == 6:
						k.paint(B.TRIM_DARK, 0.42, 0.68, 0.16)
						k.box(Vector3(0.045, 0.94, 0.045), sp + Vector3(rx, 0.47, 0.0), 0.0)
		# 3층·4층 테라스 앞쪽 슬래브 띠에 절제된 2020 도형 간판 (1층 간판·차양과 겹침 0!)
		if ti >= 1:
			_geo_sign(k, Vector3(0.0, ty + 0.18, prev_front - 0.04), 0.0, 4.4, 0.46, 0.14, SIGN_TEAL if ti == 1 else SIGN_BURGUNDY, Color("#ffe8b0"), ti + 1, true)

	# 4) 4층 최상부 캔틸레버 지붕 처마(목재 소핏) + 옥상 설비(비워 두지 않음!: 태양광 + 채광창 + 실외기)
	k.paint(WALL_CHARCOAL, 0.44, 0.55, 0.16)
	k.box(Vector3(w4 + 0.85, 0.26, d4 + 1.05), Vector3(0.0, y4 + 0.13, cz4 - 0.25), 0.0)
	k.paint(B.TIMBER_CEDAR, 0.66, 0.0, 0.14)
	k.box(Vector3(w4 + 0.72, 0.08, d4 + 0.92), Vector3(0.0, y4 - 0.02, cz4 - 0.25), 0.0)
	B.flat_roof_parapet(k, 0.0, cz4, w4, d4, y4 + 0.26, 0.62, WALL_CHARCOAL, B.TRIM_ALUM, B.ROOF_GRAVEL)
	_solar_array(k, Vector3(-2.1, y4 + 0.42, cz4), 0.0, 4.4, 2.25, 0.32, 3)
	B.rooftop_hvac(k, Vector3(2.8, y4 + 0.42, cz4 + 0.3), 2.2, 1.05, 1.5)
	if lod == 0:
		# 중앙 유리 채광 천창 + 실외기 2대 + 전면 간접조명 띠
		k.paint(B.TRIM_DARK, 0.38, 0.68, 0.14)
		k.box(Vector3(1.5, 0.28, 1.25), Vector3(0.8, y4 + 0.56, cz4 - 0.6), 0.0)
		B.set_glass(k, true, 3, 0.24)
		k.box(Vector3(1.3, 0.10, 1.05), Vector3(0.8, y4 + 0.72, cz4 - 0.6), 0.0)
		_ac_unit(k, Vector3(2.0, y4 + 0.42, cz4 - 1.35), 0.0, 0.95)
		_ac_unit(k, Vector3(3.2, y4 + 0.42, cz4 - 1.35), 0.0, 0.95)
		k.glow(Color("#ffecc4"), 0.34, true)
		k.box(Vector3(w4 + 0.5, 0.08, 0.08), Vector3(0.0, y4 + 0.10, cz4 - d4 * 0.5 - 0.78), 0.0)
	return k


# ==============================================================================
# 2020 고층 주상복합 전용 가변 발코니 도우미
# ==============================================================================

# 2020 주상복합용 유리 난간 + 목재/금속 소핏 발코니 (로컬 -Z 방향 돌출)
static func _condo_balcony(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	depth: float,
	slab_col: Color,
	soffit_col: Color,
	rail_col: Color,
	planter: bool = false,
	screen_side: int = 0  # -1=좌측, 1=우측 수직 프라이버시 루버
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 바닥 슬래브
	k.paint(slab_col, 0.62, 0.08, 0.14)
	k.box(Vector3(w, 0.22, depth), Vector3(0.0, 0.11, -depth * 0.5), 0.0)
	if k.lod == 1:
		k.paint(Color("#3b6478"), 0.08, 0.35, 0.0)
		k.box(Vector3(w - 0.08, 0.96, 0.06), Vector3(0.0, 0.70, -depth + 0.06), 0.0)
		k.xf = keep
		return
	# 밑면 소핏 (목재/브론즈 포인트)
	k.paint(soffit_col, 0.66, 0.08, 0.14)
	k.box(Vector3(w - 0.08, 0.06, depth - 0.06), Vector3(0.0, -0.02, -depth * 0.5), 0.0)
	# 강화유리 난간 3면 + 상단 금속 핸드레일
	var rh: float = 1.02
	k.paint(Color("#3e687c"), 0.07, 0.36, 0.0)
	k.box(Vector3(w - 0.06, rh, 0.05), Vector3(0.0, 0.22 + rh * 0.5, -depth + 0.05), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, rh, depth - 0.08), Vector3(sx * (w * 0.5 - 0.04), 0.22 + rh * 0.5, -depth * 0.5), 0.0)
	k.paint(rail_col, 0.32, 0.72, 0.12)
	k.box(Vector3(w, 0.06, 0.08), Vector3(0.0, 0.22 + rh + 0.03, -depth + 0.05), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.07, 0.06, depth), Vector3(sx * (w * 0.5 - 0.04), 0.22 + rh + 0.03, -depth * 0.5), 0.0)
	if screen_side != 0:
		# 한쪽 끝 세로 프라이버시 목재/금속 스크린
		var ex: float = float(screen_side) * (w * 0.5 - 0.08)
		k.paint(soffit_col, 0.52, 0.35, 0.14)
		for si: int in range(3):
			var sz: float = -0.25 - float(si) * ((depth - 0.40) / 2.0)
			k.box(Vector3(0.06, 2.55, 0.14), Vector3(ex, 1.50, sz), 0.0)
	if planter and w >= 3.2:
		# 발코니 녹지 화단 (2020 주상복합 바이오필릭 포인트)
		k.paint(WALL_CHARCOAL, 0.72, 0.0, 0.18)
		k.box(Vector3(1.15, 0.40, 0.42), Vector3(w * 0.28, 0.42, -depth + 0.34), 0.0)
		k.paint(B.FOLIAGE_B, 0.90, 0.0, 0.14)
		k.ball(0.36, Vector3(w * 0.28, 0.74, -depth + 0.34), 6, Vector3(1.4, 0.72, 0.9))
	k.xf = keep


# ==============================================================================
# 11a. b2020_condo_a: 2020 20층 주상복합(화이트·목재 소핏, 층마다 물결처럼 변하는 가변 발코니)
#      터: 16x16m 안 (14.8 x 14.8m), 앞 -Z, 높이 ~68.6m
# ==============================================================================
static func _b2020_condo_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var p1_h: float = 4.20
	var p2_h: float = 3.25
	var pod_top: float = base_y + p1_h + p2_h  # 7.61 (1~2층 상가 포디엄)
	var f_h: float = 3.05
	var tower_floors: int = 18                 # 3~20층 (총 20층)
	var top_y: float = pod_top + float(tower_floors) * f_h  # 62.51m

	var pw: float = 12.8
	var pd: float = 12.0
	var tw: float = 9.4
	var td: float = 8.6
	var cz: float = 0.20

	# 1) 도시 광장 화강암 기단
	k.paint(B.GRANITE, 0.80, 0.0, 0.24)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 포디엄 + 20층 타워 + 가변 발코니 리듬 + 크라운)
	if lod == 2:
		k.paint(WALL_CHARCOAL, 0.72, 0.08, 0.22)
		k.box(Vector3(pw, p1_h + p2_h, pd), Vector3(0.0, base_y + (p1_h + p2_h) * 0.5, cz), 0.0)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(pw + 0.08, 2.8, pd * 0.82), Vector3(0.0, base_y + 1.8, cz), 0.0)
		k.box(Vector3(pw * 0.84, 2.8, pd + 0.08), Vector3(0.0, base_y + 1.8, cz), 0.0)
		k.paint(B.STUCCO_WHITE, 0.66, 0.0, 0.16)
		k.box(Vector3(tw, float(tower_floors) * f_h, td), Vector3(0.0, pod_top + float(tower_floors) * f_h * 0.5, cz), 0.0)
		# 3층마다 물결 발코니 실루엣 띠 + 야간 점등 창띠
		for f: int in range(0, tower_floors, 3):
			var fy: float = pod_top + float(f) * f_h
			var ox: float = sin(float(f) * 0.85) * 1.9
			k.paint(B.STUCCO_WHITE, 0.64, 0.0, 0.14)
			k.box(Vector3(5.2, 0.95, 1.35), Vector3(ox, fy + 0.55, cz - td * 0.5 - 0.68), 0.0)
			k.box(Vector3(5.2, 0.95, 1.35), Vector3(-ox, fy + 0.55, cz + td * 0.5 + 0.68), 0.0)
			B.set_glass(k, B.hash_lit(901, f, 0, 0.72), 3, 0.25)
			k.box(Vector3(tw * 0.84, 1.65, td + 0.08), Vector3(0.0, fy + 1.75, cz), 0.0)
			k.box(Vector3(tw + 0.08, 1.65, td * 0.76), Vector3(0.0, fy + 1.75, cz), 0.0)
		# 옥상 포털 크라운 (4모서리 기둥 + 상단 프레임, 떠 보이지 않게 연결!) + 펜트하우스
		k.paint(B.STUCCO_WHITE, 0.62, 0.0, 0.14)
		k.box(Vector3(tw + 0.4, 0.55, td + 0.4), Vector3(0.0, top_y + 3.4, cz), 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.62, 3.4, 0.62), Vector3(sx * (tw * 0.5 - 0.25), top_y + 1.7, cz + sz * (td * 0.5 - 0.25)), 0.0)
		k.box(Vector3(4.6, 3.1, 4.2), Vector3(0.0, top_y + 1.55, cz + 0.6), 0.0)
		return k

	# 2) 1~2층 주상복합 상가 포디엄 (1층 사람 키 상점가 + 입주민 로비 캐노피, 2층 근린상가 유리 파사드)
	var p_front: float = cz - pd * 0.5  # -5.80
	var p_back: float = cz + pd * 0.5   # +6.20
	k.paint(WALL_CHARCOAL, 0.70, 0.08, 0.22)
	k.box(Vector3(pw, p1_h, pd), Vector3(0.0, base_y + p1_h * 0.5, cz), 0.0)
	# 1층 전면: 좌·우 상가 진열창 + 중앙 입주민 전용 유리 로비 & 캔틸레버 캐노피
	_shop_front_modern(k, Vector3(-4.15, base_y, p_front), 0.0, 3.80, 3.40, B.TRIM_DARK, 3, -0.75, B.TIMBER_CEDAR, true)
	_shop_front_modern(k, Vector3(0.0, base_y, p_front), 0.0, 3.45, 3.40, B.TRIM_ALUM, 3, 0.0, B.STUCCO_WHITE, true)
	_shop_front_modern(k, Vector3(4.15, base_y, p_front), 0.0, 3.80, 3.40, B.TRIM_DARK, 3, 0.75, B.TIMBER_CEDAR, true)
	_geo_sign(k, Vector3(-4.15, base_y + 3.78, p_front), 0.0, 3.4, 0.50, 0.15, SIGN_TEAL, Color("#b8ffec"), 0, true)
	_geo_sign(k, Vector3(4.15, base_y + 3.78, p_front), 0.0, 3.4, 0.50, 0.15, SIGN_ORANGE, Color("#ffe49e"), 2, true)
	# 1층 측면·후면 상가 진열창 마감
	for sx: float in [-1.0, 1.0]:
		_shop_front_modern(k, Vector3(sx * pw * 0.5, base_y, cz - 2.3), PI * 0.5 if sx < 0.0 else -PI * 0.5, 4.6, 3.40, B.TRIM_DARK, 3, 0.0, B.TIMBER_CEDAR, true)
		B.window_unit(k, Vector3(sx * pw * 0.5, base_y + 2.15, cz + 2.8), PI * 0.5 if sx < 0.0 else -PI * 0.5, 2.8, 2.2, B.TRIM_DARK, true, 3, Color(0, 0, 0, 0), true)
	for bx: float in [-3.4, 0.2]:
		B.window_unit(k, Vector3(bx, base_y + 2.15, p_back), PI, 2.4, 2.0, B.TRIM_DARK, true, 3, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(B.TRIM_DARK, 0.45, 0.55, 0.22)
		k.box(Vector3(1.5, 2.35, 0.14), Vector3(4.0, base_y + 1.18, p_back + 0.04), 0.0)
		for bx: float in [-4.5, -1.8, 1.8, 4.5]:
			k.paint(B.TRIM_DARK, 0.40, 0.65, 0.16)
			k.cyl(0.07, 0.68, Vector3(bx, base_y + 0.34, -7.05), "y", 6)
			k.glow(Color("#ffe8b0"), 0.55, true)
			k.cyl(0.075, 0.09, Vector3(bx, base_y + 0.60, -7.05), "y", 6)

	# 2층 상가 포디엄 (오목 유리 파사드 4면 + 포디엄 옥상 녹지 테라스 + 유리 난간)
	B.facade_block(k, Vector2(0.0, cz), pw, pd, base_y + p1_h, 1, p2_h, 5, 4, B.STUCCO_WHITE, 0.68, 0.16, B.TRIM_DARK, 9002, {
		"recess": 0.24, "pier_w": 0.46, "corner_w": 0.70, "sill_h": 0.52, "head_h": 0.36,
		"max_win_w": 2.05, "lit_ratio": 0.65, "glass_style": 3, "mullions": true, "sills": true, "headers": true
	})
	B.flat_roof_parapet(k, 0.0, cz, pw, pd, pod_top, 0.24, B.STUCCO_WHITE, B.TRIM_DARK, B.LAWN_GREEN)
	if lod == 0:
		# 포디엄 옥상 외곽 유리 난간 + 코너 관목 4개
		k.paint(Color("#40687d"), 0.08, 0.35, 0.0)
		k.box(Vector3(pw - 0.2, 0.98, 0.06), Vector3(0.0, pod_top + 0.70, p_front + 0.08), 0.0)
		k.box(Vector3(pw - 0.2, 0.98, 0.06), Vector3(0.0, pod_top + 0.70, p_back - 0.08), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, 0.98, pd - 0.2), Vector3(sx * (pw * 0.5 - 0.08), pod_top + 0.70, cz), 0.0)
			for sz: float in [-1.0, 1.0]:
				B.bush(k, Vector3(sx * (pw * 0.5 - 0.95), pod_top + 0.22, cz + sz * (pd * 0.5 - 0.95)), 0.58, 9010 + int(sx * 3 + sz * 5), B.FOLIAGE_B)

	# 3) 3~20층 주상복합 주거 타워 (18개 층, 오목 유리 커튼월 + 화이트 프레임)
	B.curtain_wall_block(k, Vector2(0.0, cz), tw, td, pod_top, tower_floors, f_h, 4, 4, B.TRIM_DARK, B.STUCCO_WHITE, 3, 9005, {
		"fin_proj": 0.20, "fin_w": 0.14, "spandrel_h": 0.68, "lit_ratio": 0.42, "metal": 0.55
	})
	# 모서리 화이트 건축 콘크리트 수직 프레임 강조
	k.paint(B.STUCCO_WHITE, 0.62, 0.0, 0.14)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.62, float(tower_floors) * f_h, 0.62), Vector3(sx * (tw * 0.5 - 0.16), pod_top + float(tower_floors) * f_h * 0.5, cz + sz * (td * 0.5 - 0.16)), 0.0)

	# 4) 핵심 상징: 층마다 위치·폭·깊이가 조금씩 달라지는 파도형 캔틸레버 발코니 (4면 모두!)
	var step_f: int = 1 if lod == 0 else 3
	var t_front: float = cz - td * 0.5
	var t_back: float = cz + td * 0.5
	for f: int in range(0, tower_floors, step_f):
		var fy: float = pod_top + float(f) * f_h
		var phase: float = float(f) * 0.68
		# 앞면(-Z): 층마다 좌우 위치(-2.1~+2.1m), 폭(3.9~5.6m), 깊이(1.10~1.58m)가 매끄럽게 변화!
		var fw: float = 4.75 + sin(phase * 1.3) * 0.85
		var fx: float = sin(phase) * (tw * 0.5 - fw * 0.5 - 0.28)
		var fd: float = 1.32 + cos(phase * 0.9) * 0.24
		_condo_balcony(k, Vector3(fx, fy, t_front), 0.0, fw, fd, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.TRIM_DARK, f % 3 == 0, 1 if f % 4 == 0 else (-1 if f % 4 == 2 else 0))
		# 뒷면(+Z): 반대 위상으로 변화
		var bw_f: float = 4.65 + cos(phase * 1.1) * 0.80
		var bx: float = -sin(phase + 0.6) * (tw * 0.5 - bw_f * 0.5 - 0.28)
		var bd_f: float = 1.28 + sin(phase * 0.8) * 0.22
		_condo_balcony(k, Vector3(bx, fy, t_back), PI, bw_f, bd_f, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.TRIM_DARK, f % 4 == 1, 0)
		# 좌·우 측면(-X, +X): 짝수/홀수 층마다 교차하며 Z 위치와 폭이 달라지는 측면 발코니!
		var sw: float = 3.65 + sin(phase * 1.5) * 0.70
		var sz_off: float = cos(phase * 0.85) * (td * 0.5 - sw * 0.5 - 0.35)
		var sd: float = 1.15 + sin(phase) * 0.20
		if f % 2 == 0:
			_condo_balcony(k, Vector3(-tw * 0.5, fy, cz + sz_off), PI * 0.5, sw, sd, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.TRIM_DARK, f % 6 == 0, 0)
		else:
			_condo_balcony(k, Vector3(tw * 0.5, fy, cz - sz_off), -PI * 0.5, sw, sd, B.STUCCO_WHITE, B.TIMBER_CEDAR, B.TRIM_DARK, f % 6 == 3, 0)

	# 5) 옥상 스카이 라운지 테라스 & 아키텍처 포털 크라운 (비워 두지 않음!)
	B.flat_roof_parapet(k, 0.0, cz, tw, td, top_y, 1.05, B.STUCCO_WHITE, B.TRIM_DARK, B.LAWN_GREEN)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, cz + 1.4), Vector3(4.8, 3.1, 4.0), B.STUCCO_WHITE, B.TRIM_DARK)
	B.rooftop_hvac(k, Vector3(-2.4, top_y + 0.16, cz - 2.0), 2.4, 1.15, 1.6)
	# 옥상 상부 화이트·목재 포털 크라운 프레임 (높이 +3.8m)
	var cr_y: float = top_y + 3.85
	k.paint(B.STUCCO_WHITE, 0.56, 0.08, 0.12)
	k.box(Vector3(tw + 0.45, 0.44, 1.35), Vector3(0.0, cr_y, t_front + 0.55), 0.0)
	k.box(Vector3(tw + 0.45, 0.44, 1.35), Vector3(0.0, cr_y, t_back - 0.55), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(1.10, 0.44, td + 0.45), Vector3(sx * (tw * 0.5 - 0.35), cr_y, cz), 0.0)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.56, 3.85, 0.56), Vector3(sx * (tw * 0.5 - 0.25), top_y + 1.92, cz + sz * (td * 0.5 - 0.25)), 0.0)
	if lod == 0:
		# 크라운 목재 파고라 서까래 + 야간 은은한 크라운 조명 + 옥상 정원 나무 1그루 + 항공장애등
		k.paint(B.TIMBER_CEDAR, 0.66, 0.0, 0.14)
		for ri: int in range(-3, 4):
			k.box(Vector3(0.14, 0.18, td - 0.4), Vector3(float(ri) * 1.18, cr_y - 0.12, cz), 0.0)
		k.glow(Color("#ffe6b2"), 0.44, true)
		k.box(Vector3(tw + 0.50, 0.14, 0.10), Vector3(0.0, cr_y, t_front - 0.14), 0.0)
		k.box(Vector3(tw + 0.50, 0.14, 0.10), Vector3(0.0, cr_y, t_back + 0.14), 0.0)
		B.tree_organic(k, Vector3(2.4, top_y + 0.16, cz - 2.1), 3.6, 1.25, 9021, B.FOLIAGE_B, B.FOLIAGE_A)
		k.bright_steel()
		k.cyl(0.06, 2.6, Vector3(0.0, cr_y + 1.3, cz + 1.4), "y", 6)
		k.glow(Color("#ff3428"), 0.88, true)
		k.ball(0.20, Vector3(0.0, cr_y + 2.65, cz + 1.4), 6)
	return k


# ==============================================================================
# 11b. b2020_condo_b: 2020 24층 주상복합(웜스톤·브론즈, 층마다 엇갈린 코너 L발코니 + 스카이가든 노치)
#      터: 16x16m 안 (14.8 x 14.8m), 앞 -Z, 높이 ~82.2m
# ==============================================================================
static func _b2020_condo_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var p1_h: float = 4.30
	var p2_h: float = 3.25
	var p3_h: float = 3.15
	var pod_top: float = base_y + p1_h + p2_h + p3_h  # 10.86 (1~3층 계단식 상가 포디엄)
	var f_h: float = 3.05
	var low_floors: int = 10   # 4~13층
	var notch_h: float = 4.10  # 14층 공중 스카이가든 라운지 노치
	var high_floors: int = 10  # 15~24층 (총 24층!)
	var y_notch: float = pod_top + float(low_floors) * f_h           # 41.36m
	var y_upper: float = y_notch + notch_h                           # 45.46m
	var top_y: float = y_upper + float(high_floors) * f_h            # 75.96m

	var pw: float = 13.0
	var pd: float = 12.2
	var tw: float = 9.6
	var td: float = 9.0
	var cz: float = 0.25

	# 1) 화강암 도시 광장 기단
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.26)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(STONE_DARK, 0.72, 0.06, 0.24)
		k.box(Vector3(pw, p1_h + p2_h, pd), Vector3(0.0, base_y + (p1_h + p2_h) * 0.5, cz), 0.0)
		k.paint(STONE_WARM, 0.70, 0.0, 0.22)
		k.box(Vector3(pw - 1.2, p3_h, pd - 1.2), Vector3(0.0, base_y + p1_h + p2_h + p3_h * 0.5, cz), 0.0)
		# 하부 10층 + 스카이가든 노치 + 상부 10층
		k.paint(STONE_BEIGE, 0.68, 0.0, 0.20)
		k.box(Vector3(tw, float(low_floors) * f_h, td), Vector3(0.0, pod_top + float(low_floors) * f_h * 0.5, cz), 0.0)
		k.paint(B.TRIM_BRONZE, 0.40, 0.70, 0.16)
		k.box(Vector3(tw - 1.6, notch_h, td - 1.6), Vector3(0.0, y_notch + notch_h * 0.5, cz), 0.0)
		k.paint(STONE_BEIGE, 0.68, 0.0, 0.20)
		k.box(Vector3(tw, float(high_floors) * f_h, td), Vector3(0.0, y_upper + float(high_floors) * f_h * 0.5, cz), 0.0)
		# 엇갈린 발코니 실루엣 띠 + 야간 점등 창띠
		for band: int in range(6):
			var by: float = pod_top + 3.0 + float(band) * 11.2
			var sx: float = -2.2 if band % 2 == 0 else 2.2
			k.paint(STONE_WARM, 0.66, 0.0, 0.20)
			k.box(Vector3(4.8, 1.05, 1.35), Vector3(sx, by, cz - td * 0.5 - 0.65), 0.0)
			B.set_glass(k, band % 2 == 0, 1, 0.25)
			k.box(Vector3(tw * 0.84, 2.2, td + 0.08), Vector3(0.0, by + 2.4, cz), 0.0)
			k.box(Vector3(tw + 0.08, 2.2, td * 0.78), Vector3(0.0, by + 2.4, cz), 0.0)
		# 상단 브론즈 크라운
		k.paint(B.TRIM_BRONZE, 0.34, 0.76, 0.14)
		k.box(Vector3(tw + 0.4, 3.2, td + 0.4), Vector3(0.0, top_y + 1.6, cz), 0.0)
		return k

	# 2) 1~3층 계단식 상가 포디엄 (1층 다크 화강암 아케이드 + 입구 캐노피, 2~3층 오목 유리 상가)
	var p_front: float = cz - pd * 0.5  # -5.85
	var p_back: float = cz + pd * 0.5   # +6.35
	k.paint(STONE_DARK, 0.68, 0.06, 0.24)
	k.box(Vector3(pw, p1_h, pd), Vector3(0.0, base_y + p1_h * 0.5, cz), 0.0)
	_shop_front_modern(k, Vector3(-4.20, base_y, p_front), 0.0, 3.90, 3.45, B.TRIM_BRONZE, 1, -0.8, B.TRIM_BRONZE, true)
	_shop_front_modern(k, Vector3(0.0, base_y, p_front), 0.0, 3.55, 3.55, B.TRIM_BRONZE, 1, 0.0, Color(0, 0, 0, 0), true)
	_shop_front_modern(k, Vector3(4.20, base_y, p_front), 0.0, 3.90, 3.45, B.TRIM_BRONZE, 1, 0.8, B.TRIM_BRONZE, true)
	# 중앙 입주민 로비 돌출 브론즈 캐노피
	k.paint(B.TRIM_BRONZE, 0.34, 0.76, 0.14)
	k.box(Vector3(4.0, 0.24, 1.55), Vector3(0.0, base_y + 3.48, p_front - 0.76), 0.0)
	if lod == 0:
		k.glow(Color("#ffecc2"), 0.56, true)
		k.box(Vector3(3.4, 0.05, 0.95), Vector3(0.0, base_y + 3.33, p_front - 0.76), 0.0)
	_geo_sign(k, Vector3(-4.20, base_y + 3.85, p_front), 0.0, 3.5, 0.52, 0.15, SIGN_NAVY, Color("#a8e4ff"), 1, true)
	_geo_sign(k, Vector3(4.20, base_y + 3.85, p_front), 0.0, 3.5, 0.52, 0.15, SIGN_BURGUNDY, Color("#ffe0a8"), 3, true)
	# 1층 측면·후면 마감
	for sx: float in [-1.0, 1.0]:
		_shop_front_modern(k, Vector3(sx * pw * 0.5, base_y, cz - 2.3), PI * 0.5 if sx < 0.0 else -PI * 0.5, 4.7, 3.45, B.TRIM_BRONZE, 1, 0.0, B.TRIM_BRONZE, true)
		B.window_unit(k, Vector3(sx * pw * 0.5, base_y + 2.20, cz + 2.9), PI * 0.5 if sx < 0.0 else -PI * 0.5, 2.8, 2.2, B.TRIM_BRONZE, true, 1, Color(0, 0, 0, 0), true)
	for bx: float in [-3.4, 0.2]:
		B.window_unit(k, Vector3(bx, base_y + 2.20, p_back), PI, 2.4, 2.0, B.TRIM_BRONZE, bx > -1.0, 1, Color(0, 0, 0, 0), true)
	if lod == 0:
		k.paint(B.TRIM_DARK, 0.45, 0.55, 0.22)
		k.box(Vector3(1.5, 2.35, 0.14), Vector3(4.1, base_y + 1.18, p_back + 0.04), 0.0)

	# 2층 상가 + 3층 약간 후퇴한 상가/커뮤니티층 (계단식 포디엄!)
	B.facade_block(k, Vector2(0.0, cz), pw, pd, base_y + p1_h, 1, p2_h, 5, 4, STONE_WARM, 0.70, 0.20, B.TRIM_BRONZE, 9102, {
		"recess": 0.24, "pier_w": 0.48, "corner_w": 0.72, "sill_h": 0.52, "head_h": 0.36,
		"max_win_w": 2.05, "lit_ratio": 0.62, "glass_style": 1, "mullions": true, "sills": true, "headers": true
	})
	var y_p3: float = base_y + p1_h + p2_h
	B.flat_roof_parapet(k, 0.0, cz, pw, pd, y_p3, 0.22, STONE_WARM, B.TRIM_BRONZE, B.ROOF_GRAVEL)
	B.facade_block(k, Vector2(0.0, cz), pw - 1.2, pd - 1.2, y_p3, 1, p3_h, 4, 4, STONE_BEIGE, 0.68, 0.18, B.TRIM_BRONZE, 9103, {
		"recess": 0.24, "pier_w": 0.50, "corner_w": 0.72, "sill_h": 0.52, "head_h": 0.36,
		"max_win_w": 2.00, "lit_ratio": 0.58, "glass_style": 1, "mullions": true, "sills": true, "headers": true
	})
	B.flat_roof_parapet(k, 0.0, cz, pw - 1.2, pd - 1.2, pod_top, 0.24, STONE_BEIGE, B.TRIM_BRONZE, B.LAWN_GREEN)

	# 3) 하부 10층(4~13층) + 14층 스카이가든 노치 + 상부 10층(15~24층) 주거 타워!
	B.curtain_wall_block(k, Vector2(0.0, cz), tw, td, pod_top, low_floors, f_h, 4, 4, B.TRIM_BRONZE, STONE_WARM, 1, 9105, {
		"fin_proj": 0.20, "fin_w": 0.15, "spandrel_h": 0.70, "lit_ratio": 0.42, "metal": 0.68
	})
	# 14층 공중 스카이가든 라운지 노치 (건물 허리가 오목하게 파여 녹지·조명이 드러남!)
	k.paint(STONE_WARM, 0.68, 0.0, 0.18)
	k.box(Vector3(tw + 0.16, 0.34, td + 0.16), Vector3(0.0, y_notch + 0.17, cz), 0.0)
	B.set_glass(k, true, 1, 0.30)
	k.box(Vector3(tw - 2.4, notch_h - 0.50, td - 2.4), Vector3(0.0, y_notch + notch_h * 0.5, cz), 0.0)
	k.paint(B.TRIM_BRONZE, 0.34, 0.76, 0.14)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.58, notch_h, 0.58), Vector3(sx * (tw * 0.5 - 0.35), y_notch + notch_h * 0.5, cz + sz * (td * 0.5 - 0.35)), 0.0)
	if lod == 0:
		k.glow(Color("#ffe2a4"), 0.52, true)
		k.box(Vector3(tw - 0.4, 0.10, td - 0.4), Vector3(0.0, y_notch + notch_h - 0.12, cz), 0.0)
		for sx: float in [-2.8, 2.8]:
			B.bush(k, Vector3(sx, y_notch + 0.36, cz - td * 0.5 + 0.65), 0.64, 9120 + int(sx), B.FOLIAGE_B)
			B.bush(k, Vector3(sx, y_notch + 0.36, cz + td * 0.5 - 0.65), 0.64, 9125 + int(sx), B.FOLIAGE_A)
	# 상부 10층 (15~24층)
	B.curtain_wall_block(k, Vector2(0.0, cz), tw, td, y_upper, high_floors, f_h, 4, 4, B.TRIM_BRONZE, STONE_WARM, 1, 9108, {
		"fin_proj": 0.20, "fin_w": 0.15, "spandrel_h": 0.70, "lit_ratio": 0.44, "metal": 0.68
	})

	# 4) 핵심 상징: 층마다 엇갈린 코너형·분할형 가변 발코니 (4면 모두 층마다 조금씩 다름!)
	var step_f: int = 1 if lod == 0 else 3
	var t_front: float = cz - td * 0.5
	var t_back: float = cz + td * 0.5
	var floor_ys: Array = []
	for f: int in range(low_floors):
		floor_ys.append(pod_top + float(f) * f_h)
	for f: int in range(high_floors):
		floor_ys.append(y_upper + float(f) * f_h)

	for idx: int in range(0, floor_ys.size(), step_f):
		var fy: float = float(floor_ys[idx])
		var pat: int = idx % 5
		var depth_mod: float = 1.15 + float((idx * 3) % 4) * 0.14  # 1.15 ~ 1.57m
		match pat:
			0:
				# 전면 좌측 코너 + 후면 우측 코너 + 좌측면 앞쪽
				_condo_balcony(k, Vector3(-2.15, fy, t_front), 0.0, 4.9, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, true, -1)
				_condo_balcony(k, Vector3(2.15, fy, t_back), PI, 4.9, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 1)
				_condo_balcony(k, Vector3(-tw * 0.5, fy, cz - 1.9), PI * 0.5, 4.2, depth_mod * 0.90, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
			1:
				# 전면 우측 코너 + 후면 좌측 코너 + 우측면 앞쪽
				_condo_balcony(k, Vector3(2.15, fy, t_front), 0.0, 4.9, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 1)
				_condo_balcony(k, Vector3(-2.15, fy, t_back), PI, 4.9, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, true, -1)
				_condo_balcony(k, Vector3(tw * 0.5, fy, cz - 1.7), -PI * 0.5, 4.2, depth_mod * 0.90, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
			2:
				# 전면 중앙 넓은 발코니 + 좌·우 측면 중앙 교차
				_condo_balcony(k, Vector3(0.0, fy, t_front), 0.0, 6.2, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, true, 0)
				_condo_balcony(k, Vector3(0.0, fy, t_back), PI, 5.4, depth_mod * 0.92, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
				_condo_balcony(k, Vector3(-tw * 0.5, fy, cz + 1.6), PI * 0.5, 3.8, depth_mod * 0.88, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
			3:
				# 전면 좌·우 쌍둥이 분할 발코니 + 우측면 뒤쪽
				_condo_balcony(k, Vector3(-2.75, fy, t_front), 0.0, 3.3, depth_mod * 0.95, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
				_condo_balcony(k, Vector3(2.75, fy, t_front), 0.0, 3.3, depth_mod * 0.95, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, true, 0)
				_condo_balcony(k, Vector3(tw * 0.5, fy, cz + 1.8), -PI * 0.5, 4.0, depth_mod * 0.90, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
			_:
				# 비대칭 오프셋 + 후면 쌍둥이 분할
				_condo_balcony(k, Vector3(-1.1, fy, t_front), 0.0, 5.5, depth_mod, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, true, 1)
				_condo_balcony(k, Vector3(-2.7, fy, t_back), PI, 3.3, depth_mod * 0.92, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
				_condo_balcony(k, Vector3(2.7, fy, t_back), PI, 3.3, depth_mod * 0.92, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)
				_condo_balcony(k, Vector3(-tw * 0.5, fy, cz), PI * 0.5, 4.4, depth_mod * 0.88, STONE_BEIGE, B.TRIM_BRONZE, B.TRIM_BRONZE, false, 0)

	# 5) 옥상 2단 브론즈·스톤 크라운 + 기계실 + 태양광 + 공조기 + 항공장애등 (비워 두지 않음!)
	B.flat_roof_parapet(k, 0.0, cz, tw, td, top_y, 1.15, STONE_WARM, B.TRIM_BRONZE, B.ROOF_GRAVEL)
	# 브론즈 건축 크라운 리브 프레임 (높이 3.4m, LOD 0/1 모두 4모서리 기둥으로 견고히 지지!)
	var cr_top: float = top_y + 3.45
	k.paint(B.TRIM_BRONZE, 0.34, 0.78, 0.14)
	k.box(Vector3(tw + 0.36, 0.42, 0.48), Vector3(0.0, cr_top, t_front), 0.0)
	k.box(Vector3(tw + 0.36, 0.42, 0.48), Vector3(0.0, cr_top, t_back), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.48, 0.42, td + 0.36), Vector3(sx * tw * 0.5, cr_top, cz), 0.0)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.46, 3.45, 0.46), Vector3(sx * (tw * 0.5 - 0.12), top_y + 1.725, cz + sz * (td * 0.5 - 0.12)), 0.0)
	if lod == 0:
		# 크라운 수직 브론즈 핀 + 야간 금빛 발광 크라운 띠
		for ix: int in range(-3, 4):
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.18, 2.35, 0.24), Vector3(float(ix) * 1.45, top_y + 2.28, cz + sz * (td * 0.5)), 0.0)
		for iz: int in range(-2, 3):
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.24, 2.35, 0.18), Vector3(sx * (tw * 0.5), top_y + 2.28, cz + float(iz) * 1.65), 0.0)
		k.glow(Color("#ffe29a"), 0.50, true)
		k.box(Vector3(tw + 0.42, 0.18, 0.10), Vector3(0.0, cr_top, t_front - 0.24), 0.0)
		k.box(Vector3(tw + 0.42, 0.18, 0.10), Vector3(0.0, cr_top, t_back + 0.24), 0.0)
	# 옥상 기계실 펜트하우스 + 태양광 패널 + 공조기 + 쌍둥이 항공등
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, cz + 1.5), Vector3(5.2, 3.1, 3.8), STONE_WARM, B.TRIM_BRONZE)
	_solar_array(k, Vector3(-1.8, top_y + 0.16, cz - 2.1), 0.0, 4.2, 2.2, 0.34, 3)
	B.rooftop_hvac(k, Vector3(2.4, top_y + 0.16, cz - 2.1), 2.4, 1.25, 1.7)
	if lod == 0:
		k.bright_steel()
		for sx: float in [-2.2, 2.2]:
			k.cyl(0.06, 2.8, Vector3(sx, cr_top + 1.4, cz + 1.5), "y", 6)
			k.glow(Color("#ff3428"), 0.88, true)
			k.ball(0.22, Vector3(sx, cr_top + 2.85, cz + 1.5), 6)
	return k
