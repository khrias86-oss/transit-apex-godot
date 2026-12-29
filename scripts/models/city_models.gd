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
		"b2000_shop_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b2000_shop_a": return _b2000_shop_a(lod)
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
