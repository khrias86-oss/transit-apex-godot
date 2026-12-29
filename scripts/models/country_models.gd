class_name CountryModels
extends RefCounted

# 빈 들판을 채우는 시골과 바닷가 소품 모형 묶음(P8, 15종).
# 좌표 규약: 단위 미터, 앞은 -Z, 위는 +Y, 원점은 바닥(dock_a는 물 높이) 가운데.
# 모든 모형은 터 한 칸(16x16m) 안의 바닥을 지키며(풍력 날개 등 공중 돌출 예외),
# 실제 상표와 특정 건물을 베끼지 않고 바랜 자연색(grime 0.3~0.7)으로 만든다.

# ===== P8 전용 바랜 자연색 팔레트 (ACES 톤매핑 보정, grime 0.3~0.7 전제) =====
const GRASS_DRY := Color("#485332")
const GRASS_MOSS := Color("#3c482b")
const SOIL_DARK := Color("#3f3124")
const SOIL_ROW := Color("#4c3c2b")
const DIRT_PATH := Color("#746755")
const GRAVEL_PALE := Color("#7d7669")
const ASPHALT_OLD := Color("#36383b")

const WOOD_AGED := Color("#6b4f35")
const WOOD_DARK := Color("#473423")
const WOOD_GREY := Color("#6f675b")
const WOOD_PINE := Color("#836442")
const WOOD_PLANK := Color("#a89d86")      # 바랜 크림 회벽/판자

const BARN_RED := Color("#6f2c24")        # 바랜 헛간 적갈색
const RUST_IRON := Color("#5e3c2c")
const CORR_TIN := Color("#6e7274")        # 바랜 골판 함석
const CORR_DARK := Color("#4c5154")
const STEEL_DULL := Color("#6c7278")
const STEEL_GALV := Color("#899094")

const STONE_FIELD := Color("#726e65")     # 들판 자연석
const STONE_DARK := Color("#56534c")
const STONE_WARM := Color("#8c816f")
const BRICK_OLD := Color("#743b2c")
const STUCCO_OLD := Color("#b6ac97")
const STUCCO_CREAM := Color("#c0b59e")

const ROOF_SHINGLE := Color("#3b3d3f")
const ROOF_CLAY := Color("#7a412e")
const ROOF_SLATE := Color("#3c434a")
const SHUTTER_GREEN := Color("#3b5241")
const LEAF_DARK := Color("#324c28")
const LEAF_MID := Color("#436133")
const LEAF_WARM := Color("#5a6c34")


static func names() -> Array:
	return [
		"farmhouse_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"farmhouse_a": return _farmhouse_a(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공용 시골 건축·자연 소품 도우미 (모든 재질 grime 0.3~0.7 유지)
# ==============================================================================

# 결정적 해시 (창문 점등·나뭇잎 배치용)
static func _hash(a: int, b: int, c: int = 0) -> float:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = ((h >> 16) ^ h) * 73244475
	h = (h >> 16) ^ h
	return float(absi(h) % 1000) / 1000.0


# 바랜 시골 박공지붕 (완전 볼록 2경사판 + 박공 삼각벽 + 처마 서까래/용마루)
static func _gable_roof(
	k: MeshKit,
	cx: float,
	cz: float,
	w: float,
	d: float,
	y0: float,
	rise: float,
	roof_col: Color,
	gable_col: Color,
	trim_col: Color = WOOD_DARK,
	axis: String = "z",
	eave: float = 0.42,
	roof_metal: float = 0.0,
	grime: float = 0.52
) -> void:
	var keep: Transform3D = k.xf
	var span_w: float = w if axis == "z" else d
	var span_l: float = d if axis == "z" else w
	if axis == "x":
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx, 0.0, cz))
	else:
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz))

	var hw: float = span_w * 0.5
	var hl: float = span_l * 0.5
	var ohw: float = hw + eave
	var eave_drop: float = eave * (rise / maxf(hw, 0.1))
	var full_rise: float = rise + eave_drop
	var slope_len: float = sqrt(ohw * ohw + full_rise * full_rise)
	var ang: float = atan2(full_rise, ohw)
	var thick: float = 0.18
	var roof_len: float = span_l + eave * 2.0

	# 삼각 박공벽
	k.paint(gable_col, 0.82, 0.0, grime)
	k.extrude([Vector2(-hw, y0), Vector2(hw, y0), Vector2(0.0, y0 + rise)], -hl, hl, 0.3)

	# 양쪽 경사 지붕판
	var mid_x: float = ohw * 0.5
	var mid_y: float = y0 + (rise - eave_drop) * 0.5 + thick * 0.55
	k.paint(roof_col, 0.78, roof_metal, grime)
	for sx: float in [-1.0, 1.0]:
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x, mid_y, 0.0))
		k.box(Vector3(slope_len + 0.08, thick, roof_len), Vector3.ZERO, 0.0)
		k.xf = rk

	if k.lod == 0:
		# 용마루 덮개
		k.paint(roof_col.darkened(0.18), 0.74, roof_metal, grime)
		k.box(Vector3(0.24, 0.16, roof_len + 0.06), Vector3(0.0, y0 + rise + thick * 0.82, 0.0), 0.0)
		# 처마 돌림판·박공 테두리판(bargeboard)
		k.paint(trim_col, 0.80, 0.0, clampf(grime, 0.35, 0.65))
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, 0.18, roof_len + 0.04), Vector3(sx * (ohw + 0.01), y0 - eave_drop + 0.08, 0.0), 0.0)
			for sz: float in [-1.0, 1.0]:
				var bk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x, mid_y - 0.03, sz * (hl + eave - 0.02)))
				k.box(Vector3(slope_len + 0.08, 0.20, 0.07), Vector3.ZERO, 0.0)
				k.xf = bk
		# 지붕 골(능선) 리브
		if slope_len > 1.5:
			k.paint(roof_col.darkened(0.12), 0.80, roof_metal, grime)
			var nribs: int = clampi(int(span_l / 1.15), 4, 9)
			for i: int in range(nribs):
				var rz: float = -hl - eave * 0.7 + (float(i) + 0.5) * ((span_l + eave * 1.4) / float(nribs))
				for sx: float in [-1.0, 1.0]:
					var rk2: Transform3D = k.xf
					k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x, mid_y + thick * 0.52, rz))
					k.box(Vector3(slope_len + 0.04, 0.04, 0.055), Vector3.ZERO, 0.0)
					k.xf = rk2
	k.xf = keep


# 오목 시골 창문 (바깥쪽 -Z 기준, 덧문 선택)
static func _rural_window(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	is_lit: bool,
	shutter_col: Color = Color(0, 0, 0, 0)
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	if k.lod == 1:
		if is_lit:
			k.lit_glass()
		else:
			k.glass()
		k.box(Vector3(w, h, 0.06), Vector3(0.0, 0.0, -0.05), 0.0)
		k.xf = keep
		return
	var ft: float = 0.085
	var fd: float = 0.13
	# 창틀 4변 (실제 요철 깊이)
	k.paint(frame_col, 0.76, 0.0, 0.42)
	k.box(Vector3(w + ft * 2.0, ft, fd), Vector3(0.0, h * 0.5 + ft * 0.5, -fd * 0.5), 0.0)
	k.box(Vector3(w + ft * 2.0, ft, fd), Vector3(0.0, -h * 0.5 - ft * 0.5, -fd * 0.5), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(-w * 0.5 - ft * 0.5, 0.0, -fd * 0.5), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(w * 0.5 + ft * 0.5, 0.0, -fd * 0.5), 0.0)
	# 창턱 + 상부 인방
	k.paint(frame_col.darkened(0.08), 0.78, 0.0, 0.48)
	k.box(Vector3(w + ft * 3.0, 0.10, fd + 0.07), Vector3(0.0, -h * 0.5 - ft - 0.04, -(fd + 0.07) * 0.5), 0.0)
	k.box(Vector3(w + ft * 2.6, 0.12, fd + 0.04), Vector3(0.0, h * 0.5 + ft + 0.05, -(fd + 0.04) * 0.5), 0.0)
	# 안으로 들어간 유리 + 십자 창살
	if is_lit:
		k.lit_glass()
		k._uv2.x = 0.5 + 0.25
	else:
		k.glass()
	k.box(Vector3(w, h, 0.04), Vector3(0.0, 0.0, -0.04), 0.0)
	k.paint(frame_col, 0.74, 0.0, 0.36)
	k.box(Vector3(0.045, h, 0.045), Vector3(0.0, 0.0, -0.07), 0.0)
	k.box(Vector3(w, 0.045, 0.045), Vector3(0.0, h * 0.08, -0.07), 0.0)
	# 목재 덧문
	if shutter_col.a > 0.5:
		k.paint(shutter_col, 0.78, 0.0, 0.44)
		var sw: float = clampf(w * 0.40, 0.28, 0.42)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(sw, h + ft * 1.4, 0.05), Vector3(sx * (w * 0.5 + ft + sw * 0.5 + 0.02), 0.0, -0.05), 0.0)
	k.xf = keep


# 시골 벽돌 굴뚝 (화분 포함)
static func _chimney(k: MeshKit, pos: Vector3, w: float, d: float, h: float, col: Color = BRICK_OLD) -> void:
	k.paint(col, 0.86, 0.0, 0.58)
	k.box(Vector3(w, h, d), pos + Vector3(0.0, h * 0.5, 0.0), 0.0)
	if k.lod >= 1:
		return
	k.paint(STONE_WARM, 0.80, 0.0, 0.52)
	k.box(Vector3(w + 0.16, 0.14, d + 0.16), pos + Vector3(0.0, h + 0.07, 0.0), 0.0)
	k.paint(ROOF_CLAY.darkened(0.18), 0.84, 0.0, 0.62)
	k.cyl(0.11, 0.34, pos + Vector3(0.0, h + 0.28, 0.0), "y", 8)
	k.cyl(0.135, 0.07, pos + Vector3(0.0, h + 0.44, 0.0), "y", 8)


# 나무 말뚝 울타리 한 구간 (a -> b)
static func _wood_fence(k: MeshKit, a: Vector3, b: Vector3, h: float = 1.0, col: Color = WOOD_AGED, picket: bool = false, spacing: float = 0.46) -> void:
	if k.lod >= 2:
		return
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.2:
		return
	var mid: Vector3 = (a + b) * 0.5
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	k.paint(col, 0.82, 0.0, 0.50)
	if k.lod == 1:
		k.box(Vector3(0.08, h * 0.22, length), Vector3(0.0, h * 0.68, 0.0), 0.0)
		k.box(Vector3(0.08, h * 0.22, length), Vector3(0.0, h * 0.30, 0.0), 0.0)
		for sz: float in [-length * 0.5, 0.0, length * 0.5]:
			k.box(Vector3(0.12, h + 0.08, 0.12), Vector3(0.0, (h + 0.08) * 0.5, sz), 0.0)
		k.xf = keep
		return
	# 가로 2단 널빤지
	k.box(Vector3(0.05, 0.09, length), Vector3(0.0, h * 0.32, 0.0), 0.0)
	k.box(Vector3(0.05, 0.09, length), Vector3(0.0, h * 0.74, 0.0), 0.0)
	# 기둥 (2.0m 간격)
	var nposts: int = maxi(2, int(round(length / 1.9)) + 1)
	for i: int in range(nposts):
		var pz: float = -length * 0.5 + float(i) * (length / float(nposts - 1))
		k.paint(col.darkened(0.10), 0.84, 0.0, 0.54)
		k.box(Vector3(0.11, h + 0.12, 0.11), Vector3(0.0, (h + 0.12) * 0.5, pz), 0.0)
	if picket:
		k.paint(col.lightened(0.04), 0.80, 0.0, 0.44)
		var np: int = maxi(3, int(length / spacing))
		for i: int in range(1, np):
			var pz: float = -length * 0.5 + float(i) * (length / float(np))
			k.box(Vector3(0.03, h * 0.96, 0.10), Vector3(0.0, h * 0.48, pz), 0.0)
	k.xf = keep


# 경량 시골 나무 (삼각형 절약형, 자연스러운 유기 실루엣)
static func _country_tree(k: MeshKit, pos: Vector3, h: float = 5.4, r: float = 1.9, seed_val: int = 11, leaf_a: Color = LEAF_DARK, leaf_b: Color = LEAF_MID) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, pos)
	var th: float = h * 0.42
	var tr: float = clampf(h * 0.038, 0.11, 0.28)
	k.paint(WOOD_DARK, 0.88, 0.0, 0.58)
	k.cone(tr * 1.3, tr * 0.65, th, Vector3(0.0, th * 0.5, 0.0), "y", 7 if k.lod == 0 else 5)
	if k.lod >= 1:
		k.paint(leaf_a, 0.92, 0.0, 0.36)
		k.ball(r * 0.90, Vector3(0.0, th + r * 0.68, 0.0), 6 if k.lod == 1 else 5, Vector3(1.05, 0.84, 1.05))
		k.xf = keep
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(3):
		var a: float = TAU * float(i) / 3.0 + rng.randf_range(-0.3, 0.3)
		k.tube([
			Vector3(0.0, th * 0.78, 0.0),
			Vector3(cos(a) * r * 0.48, th + r * 0.62, sin(a) * r * 0.48)
		], tr * 0.42, 5)
	for i: int in range(7):
		var ang: float = float(i) * 2.39996 + rng.randf_range(-0.2, 0.2)
		var dist: float = 0.08 * r if i == 0 else r * 0.52 * sqrt(float(i) / 7.0)
		var cy: float = th + r * (1.08 if i == 0 else rng.randf_range(0.45, 0.98))
		var cr: float = r * (0.50 if i == 0 else rng.randf_range(0.36, 0.52))
		k.paint(leaf_b if i % 2 == 0 else leaf_a, 0.92, 0.0, 0.35)
		k.ball(cr, Vector3(cos(ang) * dist, cy, sin(ang) * dist), 7, Vector3(1.12, 0.78, 1.06))
	k.xf = keep


# ==============================================================================
# 1. farmhouse_a (1950 농가: 본채, 우물, 텃밭 울타리)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~8.2m
# ==============================================================================
static func _farmhouse_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var hx: float = -2.35
	var hz: float = 1.65
	var hw: float = 8.4
	var hd: float = 6.2
	var found_h: float = 0.52
	var wy0: float = base_y + found_h   # 0.66
	var wall_h: float = 4.65            # 2층 높이 (y: 0.66 .. 5.31)
	var roof_y: float = wy0 + wall_h    # 5.31

	# 1) 시골 마당 바닥 + 흙길 진입로
	k.paint(GRASS_DRY, 0.94, 0.0, 0.44)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	# 흙/자갈 진입로 (앞 -Z에서 현관과 우물까지 이어짐)
	k.paint(DIRT_PATH, 0.95, 0.0, 0.56)
	k.box(Vector3(2.8, 0.04, 4.4), Vector3(-2.35, base_y + 0.02, -5.2), 0.0)
	k.box(Vector3(6.8, 0.04, 2.3), Vector3(0.8, base_y + 0.02, -3.7), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		# 본채 + 지붕 + 현관 차양 + 굴뚝
		k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
		k.box(Vector3(hw + 0.16, found_h, hd + 0.16), Vector3(hx, base_y + found_h * 0.5, hz), 0.0)
		k.paint(WOOD_PLANK, 0.82, 0.0, 0.44)
		k.box(Vector3(hw, wall_h, hd), Vector3(hx, wy0 + wall_h * 0.5, hz), 0.0)
		k.lit_glass()
		k.box(Vector3(hw * 0.68, 1.0, hd + 0.06), Vector3(hx, wy0 + 1.45, hz), 0.0)
		k.box(Vector3(hw * 0.58, 0.9, hd + 0.06), Vector3(hx, wy0 + 3.55, hz), 0.0)
		_gable_roof(k, hx, hz, hw, hd, roof_y, 2.65, ROOF_SHINGLE, WOOD_PLANK, WOOD_DARK, "x", 0.36, 0.0, 0.54)
		# 전면 현관 지붕
		k.paint(ROOF_SHINGLE, 0.82, 0.0, 0.54)
		k.box(Vector3(6.4, 0.24, 1.9), Vector3(hx, wy0 + 2.55, hz - hd * 0.5 - 0.95), 0.0)
		_chimney(k, Vector3(hx - 2.6, roof_y + 0.4, hz + 0.5), 0.72, 0.72, 2.6, BRICK_OLD)
		# 우물 실루엣
		k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
		k.cyl(0.90, 0.92, Vector3(4.5, base_y + 0.46, -3.5), "y", 6)
		k.paint(ROOF_SHINGLE, 0.82, 0.0, 0.52)
		k.cone(1.20, 0.10, 0.85, Vector3(4.5, base_y + 2.65, -3.5), "y", 4)
		# 텃밭 흙덩어리 + 나무 1그루
		k.paint(SOIL_DARK, 0.96, 0.0, 0.62)
		k.box(Vector3(4.4, 0.22, 6.2), Vector3(4.6, base_y + 0.11, 2.8), 0.0)
		_country_tree(k, Vector3(-5.85, base_y, 5.45), 5.2, 1.85, 8101)
		return k

	# 2) 농가 본채: 자연석 기초 + 바랜 크림 판자벽 + 2층 박공지붕 + 전면 지붕창 + 측벽 굴뚝
	k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
	k.box(Vector3(hw + 0.20, found_h, hd + 0.20), Vector3(hx, base_y + found_h * 0.5, hz), 0.0)
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.42)
	k.box(Vector3(hw, wall_h, hd), Vector3(hx, wy0 + wall_h * 0.5, hz), 0.0)

	# 판자 수평 이음선(clapboard trim) & 모서리 나무 기둥 (LOD 0)
	if lod == 0:
		k.paint(WOOD_AGED, 0.80, 0.0, 0.48)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.20, wall_h + 0.04, 0.20), Vector3(hx + sx * (hw * 0.5 - 0.04), wy0 + wall_h * 0.5, hz + sz * (hd * 0.5 - 0.04)), 0.0)
		# 1~2층 사이 목재 허리띠
		k.paint(WOOD_PLANK.darkened(0.08), 0.80, 0.0, 0.46)
		k.box(Vector3(hw + 0.12, 0.14, hd + 0.12), Vector3(hx, wy0 + 2.52, hz), 0.0)

	# 박공지붕 (X축 용마루: 정면 -Z와 후면 +Z로 경사짐, 1950 농가 전형 비율)
	_gable_roof(k, hx, hz, hw, hd, roof_y, 2.65, ROOF_SHINGLE, WOOD_PLANK, WOOD_DARK, "x", 0.44, 0.0, 0.52)

	# 전면 중앙 지붕창(도머) + 다락 창문
	var dorm_y: float = roof_y + 1.08
	var dorm_z: float = hz - hd * 0.5 + 1.45
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.42)
	k.box(Vector3(1.55, 1.15, 1.85), Vector3(hx, dorm_y, dorm_z), 0.0)
	_gable_roof(k, hx, dorm_z, 1.55, 1.85, dorm_y + 0.55, 0.68, ROOF_SHINGLE, WOOD_PLANK, WOOD_DARK, "z", 0.18, 0.0, 0.52)
	_rural_window(k, Vector3(hx, dorm_y + 0.02, dorm_z - 0.94), 0.0, 0.78, 0.76, WOOD_DARK, true)

	# 측면 벽돌 굴뚝 (박공 중앙선에 맞춰 외벽에 밀착해 지붕 위로 솟음)
	_chimney(k, Vector3(hx - hw * 0.5 - 0.34, base_y, hz), 0.76, 0.94, roof_y + 3.10 - base_y, BRICK_OLD)

	# 3) 전면 덮개 나무 베란다(현관 포치, z: hz-hd*0.5-1.85 .. hz-hd*0.5)
	var pz0: float = hz - hd * 0.5 - 1.85   # -3.30
	var pz_mid: float = hz - hd * 0.5 - 0.925
	var pw: float = 7.4
	# 베란다 마루 + 기초 기둥
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	for px: float in [hx - 3.3, hx - 1.1, hx + 1.1, hx + 3.3]:
		k.box(Vector3(0.32, found_h - 0.08, 0.32), Vector3(px, base_y + (found_h - 0.08) * 0.5, pz0 + 0.22), 0.0)
	k.paint(WOOD_AGED, 0.82, 0.0, 0.52)
	k.box(Vector3(pw, 0.16, 1.92), Vector3(hx, wy0 - 0.06, pz_mid), 0.0)
	# 전면 나무 계단 3단 (중앙 출입구 앞)
	for st: int in range(3):
		var sy: float = base_y + float(st + 1) * ((wy0 - base_y) / 3.0) - 0.06
		var sz: float = pz0 - 0.72 + float(st) * 0.26
		k.paint(WOOD_AGED.darkened(0.06), 0.84, 0.0, 0.54)
		k.box(Vector3(1.85, 0.12, 0.30), Vector3(hx, sy, sz), 0.0)
	# 베란다 기둥 4개 + 가로 보 + 앞으로 자연스럽게 내려가는 경사 차양 지붕
	k.paint(WOOD_PLANK.darkened(0.05), 0.78, 0.0, 0.44)
	for px: float in [hx - 3.45, hx - 1.05, hx + 1.05, hx + 3.45]:
		k.box(Vector3(0.16, 2.34, 0.16), Vector3(px, wy0 + 1.17, pz0 + 0.16), 0.0)
	k.box(Vector3(pw - 0.12, 0.14, 0.18), Vector3(hx, wy0 + 2.34, pz0 + 0.16), 0.0)
	# 베란다 경사 지붕 (벽면 +Z가 높고, 앞쪽 -Z가 낮도록 -p_ang 회전!)
	var p_ang: float = atan2(0.46, 2.15)
	var pk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -p_ang), Vector3(hx, wy0 + 2.62, pz_mid - 0.08))
	k.paint(ROOF_SHINGLE, 0.80, 0.0, 0.52)
	k.box(Vector3(pw + 0.52, 0.14, 2.30), Vector3.ZERO, 0.0)
	k.xf = pk
	# 베란다 난간 (계단 입구 좌우)
	if lod == 0:
		k.paint(WOOD_PLANK.darkened(0.04), 0.78, 0.0, 0.44)
		for seg: Array in [[hx - 3.45, hx - 1.05], [hx + 1.05, hx + 3.45]]:
			var sx0: float = float(seg[0])
			var sx1: float = float(seg[1])
			var sm: float = (sx0 + sx1) * 0.5
			var sl: float = sx1 - sx0
			k.box(Vector3(sl, 0.07, 0.08), Vector3(sm, wy0 + 0.86, pz0 + 0.16), 0.0)
			k.box(Vector3(sl, 0.06, 0.07), Vector3(sm, wy0 + 0.16, pz0 + 0.16), 0.0)
			for b: int in range(1, 7):
				var bx: float = sx0 + float(b) * (sl / 7.0)
				k.box(Vector3(0.045, 0.68, 0.045), Vector3(bx, wy0 + 0.51, pz0 + 0.16), 0.0)
		# 좌우 끝 난간
		for sx: float in [-3.45, 3.45]:
			k.box(Vector3(0.08, 0.07, 1.72), Vector3(hx + sx, wy0 + 0.86, pz_mid + 0.08), 0.0)
			k.box(Vector3(0.07, 0.06, 1.72), Vector3(hx + sx, wy0 + 0.16, pz_mid + 0.08), 0.0)
			for b: int in range(1, 5):
				var bz: float = pz0 + 0.16 + float(b) * (1.72 / 5.0)
				k.box(Vector3(0.045, 0.68, 0.045), Vector3(hx + sx, wy0 + 0.51, bz), 0.0)
		# 현관문 + 따뜻한 야간 현관등
		var door_z: float = hz - hd * 0.5
		k.paint(WOOD_DARK, 0.78, 0.0, 0.48)
		k.box(Vector3(1.12, 2.12, 0.14), Vector3(hx, wy0 + 1.06, door_z - 0.03), 0.0)
		k.lit_glass()
		k._uv2.x = 0.5 + 0.28
		k.box(Vector3(0.56, 0.72, 0.05), Vector3(hx, wy0 + 1.48, door_z - 0.09), 0.0)
		k.paint(RUST_IRON, 0.62, 0.5, 0.52)
		k.box(Vector3(0.14, 0.22, 0.16), Vector3(hx + 0.78, wy0 + 1.88, door_z - 0.10), 0.0)
		k.glow(Color("#ffdf9a"), 0.80, true)
		k.box(Vector3(0.12, 0.18, 0.12), Vector3(hx + 0.78, wy0 + 1.84, door_z - 0.14), 0.0)
		# 베란다 아래 나무 흔들의자/벤치 하나
		k.paint(WOOD_PINE, 0.80, 0.0, 0.45)
		k.box(Vector3(1.25, 0.08, 0.48), Vector3(hx - 2.25, wy0 + 0.44, pz_mid + 0.25), 0.0)
		k.box(Vector3(1.25, 0.46, 0.07), Vector3(hx - 2.25, wy0 + 0.72, pz_mid + 0.46), 0.0)
		for lx: float in [-0.52, 0.52]:
			k.box(Vector3(0.07, 0.44, 0.42), Vector3(hx - 2.25 + lx, wy0 + 0.22, pz_mid + 0.25), 0.0)

	# 4) 본채 4면 창문 (덧문 포함, 자연스러운 점등)
	var fz: float = hz - hd * 0.5
	var bz: float = hz + hd * 0.5
	var lx_wall: float = hx - hw * 0.5
	var rx_wall: float = hx + hw * 0.5
	# 정면 1·2층
	_rural_window(k, Vector3(hx - 2.35, wy0 + 1.32, fz), 0.0, 1.05, 1.25, WOOD_DARK, true, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx + 2.35, wy0 + 1.32, fz), 0.0, 1.05, 1.25, WOOD_DARK, true, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx - 2.35, wy0 + 3.62, fz), 0.0, 0.98, 1.15, WOOD_DARK, false, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx + 2.35, wy0 + 3.62, fz), 0.0, 0.98, 1.15, WOOD_DARK, true, SHUTTER_GREEN)
	# 후면 1·2층
	_rural_window(k, Vector3(hx - 2.1, wy0 + 1.32, bz), PI, 1.05, 1.25, WOOD_DARK, false, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx + 2.1, wy0 + 1.32, bz), PI, 1.05, 1.25, WOOD_DARK, true, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx - 2.1, wy0 + 3.62, bz), PI, 0.98, 1.15, WOOD_DARK, true, SHUTTER_GREEN)
	_rural_window(k, Vector3(hx + 2.1, wy0 + 3.62, bz), PI, 0.98, 1.15, WOOD_DARK, false, SHUTTER_GREEN)
	# 좌·우 측면 창 (박공 다락창 포함)
	_rural_window(k, Vector3(rx_wall, wy0 + 1.32, hz - 1.1), -PI * 0.5, 1.00, 1.22, WOOD_DARK, true, SHUTTER_GREEN)
	_rural_window(k, Vector3(rx_wall, wy0 + 3.62, hz + 0.0), -PI * 0.5, 0.95, 1.12, WOOD_DARK, false, SHUTTER_GREEN)
	_rural_window(k, Vector3(lx_wall, wy0 + 3.62, hz - 1.3), PI * 0.5, 0.92, 1.10, WOOD_DARK, true, SHUTTER_GREEN)
	if lod == 0:
		_rural_window(k, Vector3(rx_wall, roof_y + 1.05, hz), -PI * 0.5, 0.68, 0.72, WOOD_DARK, false)
		_rural_window(k, Vector3(lx_wall, roof_y + 1.05, hz - 1.1), PI * 0.5, 0.68, 0.72, WOOD_DARK, false)

	# 5) 뒤쪽 부엌·장작 창고 증축부(lean-to, z: hz+hd*0.5 .. hz+hd*0.5+1.9) + 뒷문 + 장작더미
	var ax: float = hx - 1.2
	var az: float = hz + hd * 0.5 + 0.95
	k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
	k.box(Vector3(4.2, found_h, 1.9), Vector3(ax, base_y + found_h * 0.5, az), 0.0)
	k.paint(WOOD_AGED, 0.82, 0.0, 0.52)
	k.box(Vector3(4.1, 2.18, 1.85), Vector3(ax, wy0 + 1.09, az), 0.0)
	# 뒤로 내려가는 경사 함석 지붕 (벽면 -Z가 높고 뒤쪽 +Z가 낮도록 +ang 회전!)
	var ak: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, atan2(0.48, 2.05)), Vector3(ax, wy0 + 2.38, az + 0.08))
	k.paint(CORR_TIN, 0.65, 0.22, 0.56)
	k.box(Vector3(4.5, 0.12, 2.25), Vector3.ZERO, 0.0)
	k.xf = ak
	if lod == 0:
		# 창고 뒷문 + 작은 채광창
		k.paint(WOOD_DARK, 0.82, 0.0, 0.52)
		k.box(Vector3(0.92, 1.85, 0.10), Vector3(ax - 0.85, wy0 + 0.925, az + 0.94), 0.0)
		_rural_window(k, Vector3(ax + 0.85, wy0 + 1.20, az + 0.93), PI, 0.72, 0.68, WOOD_DARK, true)
		# 처마 밑 장작더미 (원통 통나무 2단 10개)
		for row: int in range(2):
			for lg: int in range(5):
				k.paint(WOOD_DARK if (row + lg) % 2 == 0 else WOOD_AGED, 0.86, 0.0, 0.58)
				k.cyl(0.11, 0.62, Vector3(hx + 1.6 + float(lg) * 0.24 + float(row) * 0.08, base_y + 0.12 + float(row) * 0.19, bz + 0.36), "z", 6)

	# 6) 마당 우물 (x = 4.5, z = -3.5) — 오목한 돌 우물벽 + 나무 지붕 + 두레박 도르래
	var wx: float = 4.55
	var wz: float = -3.55
	var wn: int = 12 if lod == 0 else 7
	# 둥근 돌 바닥 깔판
	k.paint(STONE_DARK, 0.90, 0.0, 0.60)
	k.cyl(1.42, 0.10, Vector3(wx, base_y + 0.05, wz), "y", wn)
	# 원형 돌 우물벽 (속이 깊은 테두리 형태: 바깥벽 + 위 턱 + 안쪽 깊은 우물통)
	k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
	k.lathe([[0.0, 0.94], [0.84, 0.88], [0.96, 0.95], [0.96, 0.72], [0.46, 0.70]], Vector3(wx, base_y + 0.10, wz), "y", wn, 0.5)
	k.paint(Color("#15252e"), 0.22, 0.0, 0.30)
	k.cyl(0.70, 0.06, Vector3(wx, base_y + 0.58, wz), "y", wn)
	# 우물 양쪽 기둥 + 삼각 지붕
	k.paint(WOOD_DARK, 0.84, 0.0, 0.55)
	for sx: float in [-0.78, 0.78]:
		k.box(Vector3(0.14, 1.85, 0.14), Vector3(wx + sx, base_y + 0.96 + 0.925, wz), 0.0)
	_gable_roof(k, wx, wz, 1.85, 1.75, base_y + 2.58, 0.82, ROOF_SHINGLE, WOOD_AGED, WOOD_DARK, "x", 0.22, 0.0, 0.54)
	if lod == 0:
		# 도르래 축 + 손잡이 크랭크 + 줄 + 매달린 나무 두레박
		k.paint(WOOD_PINE, 0.80, 0.0, 0.46)
		k.cyl(0.085, 1.48, Vector3(wx, base_y + 2.02, wz), "x", 8)
		k.paint(RUST_IRON, 0.68, 0.55, 0.58)
		k.tube([
			Vector3(wx + 0.78, base_y + 2.02, wz),
			Vector3(wx + 1.02, base_y + 2.02, wz),
			Vector3(wx + 1.02, base_y + 1.76, wz),
			Vector3(wx + 1.22, base_y + 1.76, wz)
		], 0.024, 5)
		k.paint(DIRT_PATH, 0.90, 0.0, 0.45)
		k.cyl(0.02, 0.62, Vector3(wx, base_y + 1.70, wz), "y", 5)
		k.paint(WOOD_AGED, 0.82, 0.0, 0.52)
		k.cone(0.17, 0.22, 0.34, Vector3(wx, base_y + 1.24, wz), "y", 8)
		# 우물 옆 나무 물통 하나
		k.cone(0.18, 0.22, 0.36, Vector3(wx - 1.15, base_y + 0.28, wz - 0.35), "y", 8)

	# 7) 텃밭과 나무 울타리 (x: 2.3..6.9, z: -0.3..6.5)
	var gx0: float = 2.45
	var gx1: float = 6.85
	var gz0: float = -0.25
	var gz1: float = 6.45
	var gcx: float = (gx0 + gx1) * 0.5
	var gcz: float = (gz0 + gz1) * 0.5
	# 갈아엎은 텃밭 흙바닥 + 밭고랑 5줄
	k.paint(SOIL_DARK, 0.96, 0.0, 0.64)
	k.box(Vector3(gx1 - gx0 - 0.35, 0.14, gz1 - gz0 - 0.35), Vector3(gcx, base_y + 0.07, gcz), 0.0)
	var nrows: int = 5 if lod == 0 else 3
	for r: int in range(nrows):
		var rz: float = gz0 + 0.85 + float(r) * ((gz1 - gz0 - 1.7) / float(maxi(1, nrows - 1)))
		k.paint(SOIL_ROW, 0.95, 0.0, 0.60)
		k.box(Vector3(gx1 - gx0 - 1.1, 0.18, 0.52), Vector3(gcx, base_y + 0.18, rz), 0.0)
		if lod == 0:
			# 각 고랑 위 작물(배추·호박 잎 덩어리)
			for c: int in range(5):
				var vx: float = gx0 + 0.95 + float(c) * ((gx1 - gx0 - 1.9) / 4.0)
				k.paint(LEAF_MID if (r + c) % 2 == 0 else LEAF_WARM, 0.92, 0.0, 0.38)
				k.ball(0.24, Vector3(vx, base_y + 0.35, rz), 5, Vector3(1.15, 0.72, 1.15))
	# 콩 덩굴 지주대 삼각대 (텃밭 뒤쪽 구석, LOD 0)
	if lod == 0:
		var tx: float = gx1 - 1.05
		var tz: float = gz1 - 1.05
		k.paint(WOOD_AGED, 0.86, 0.0, 0.55)
		for i: int in range(3):
			var a: float = TAU * float(i) / 3.0 + 0.3
			k.tube([
				Vector3(tx + cos(a) * 0.52, base_y + 0.10, tz + sin(a) * 0.52),
				Vector3(tx, base_y + 1.85, tz)
			], 0.032, 4)
		k.paint(LEAF_DARK, 0.92, 0.0, 0.40)
		k.ball(0.42, Vector3(tx, base_y + 1.05, tz), 6, Vector3(0.9, 1.25, 0.9))

	# 텃밭을 감싸는 나무 울타리 (전면 쪽문 열어 둠)
	_wood_fence(k, Vector3(gx0, base_y, gz0), Vector3(gx0 + 1.3, base_y, gz0), 0.95, WOOD_AGED, true, 0.42)
	_wood_fence(k, Vector3(gx0 + 2.5, base_y, gz0), Vector3(gx1, base_y, gz0), 0.95, WOOD_AGED, true, 0.42)
	_wood_fence(k, Vector3(gx1, base_y, gz0), Vector3(gx1, base_y, gz1), 0.95, WOOD_AGED, true, 0.42)
	_wood_fence(k, Vector3(gx1, base_y, gz1), Vector3(gx0, base_y, gz1), 0.95, WOOD_AGED, true, 0.42)
	_wood_fence(k, Vector3(gx0, base_y, gz1), Vector3(gx0, base_y, gz0), 0.95, WOOD_AGED, true, 0.42)
	# 살짝 열린 나무 쪽문
	if lod == 0:
		_wood_fence(k, Vector3(gx0 + 1.3, base_y, gz0), Vector3(gx0 + 2.15, base_y, gz0 - 0.68), 0.92, WOOD_PINE, true, 0.34)
		# 진입로 앞 시골 우체통
		k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
		k.box(Vector3(0.11, 1.12, 0.11), Vector3(-0.65, base_y + 0.56, -6.55), 0.0)
		k.paint(STEEL_DULL, 0.60, 0.45, 0.50)
		k.box(Vector3(0.24, 0.24, 0.48), Vector3(-0.65, base_y + 1.22, -6.55), 0.0)
		k.cyl(0.12, 0.48, Vector3(-0.65, base_y + 1.34, -6.55), "z", 8)
		k.paint(BARN_RED, 0.62, 0.0, 0.42)
		k.box(Vector3(0.03, 0.18, 0.06), Vector3(-0.51, base_y + 1.34, -6.48), 0.0)

	# 8) 뒤쪽 좌측 모퉁이 시골 나무 (전면 현관을 가리지 않으면서 실루엣 균형 완성)
	_country_tree(k, Vector3(-5.85, base_y, 5.45), 5.4, 1.85, 8101, LEAF_DARK, LEAF_MID)
	if lod == 0:
		# 현관 옆 낮은 꽃관목 하나
		k.paint(LEAF_MID, 0.92, 0.0, 0.36)
		k.ball(0.48, Vector3(-6.25, base_y + 0.38, -2.55), 6, Vector3(1.15, 0.78, 1.15))
		k.paint(LEAF_DARK, 0.92, 0.0, 0.36)
		k.ball(0.36, Vector3(-5.85, base_y + 0.32, -2.95), 6, Vector3(1.1, 0.80, 1.1))
	return k
