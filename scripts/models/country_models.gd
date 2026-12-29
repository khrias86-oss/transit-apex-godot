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
		"barn_a",
		"silo_a",
		"windmill_a",
		"greenhouse_a",
		"watertower_a",
		"gasstation_a",
		"chapel_a",
		"camp_a",
		"lighthouse_a",
		"dock_a",
		"ruin_a",
		"windturbine_a",
		"solar_a",
		"pylon_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"farmhouse_a": return _farmhouse_a(lod)
		"barn_a": return _barn_a(lod)
		"silo_a": return _silo_a(lod)
		"windmill_a": return _windmill_a(lod)
		"greenhouse_a": return _greenhouse_a(lod)
		"watertower_a": return _watertower_a(lod)
		"gasstation_a": return _gasstation_a(lod)
		"chapel_a": return _chapel_a(lod)
		"camp_a": return _camp_a(lod)
		"lighthouse_a": return _lighthouse_a(lod)
		"dock_a": return _dock_a(lod)
		"ruin_a": return _ruin_a(lod)
		"windturbine_a": return _windturbine_a(lod)
		"solar_a": return _solar_a(lod)
		"pylon_a": return _pylon_a(lod)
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


# ==============================================================================
# 2. barn_a (큰 헛간과 건초 다락, 옆에 트랙터)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~10.8m
# ==============================================================================
static func _barn_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var bx: float = 2.05
	var bz: float = 0.65
	var bw: float = 8.8
	var bd: float = 11.4
	var fh: float = 0.48
	var wy0: float = base_y + fh      # 0.62
	var wall_h: float = 4.25          # 측벽 높이 (y: 0.62 .. 4.87)
	var roof_y: float = wy0 + wall_h  # 4.87
	var mid_h: float = 2.65           # 갬브렐 꺾임 높이
	var ridge_h: float = 4.45         # 용마루 총 상승 (y = 9.32)
	var roof_col := Color("#3a3e42")  # 바랜 어두운 아연 함석 지붕

	# 1) 농장 마당 바닥 (다져진 흙마당 + 가장자리 마른 풀)
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(DIRT_PATH, 0.95, 0.0, 0.58)
	k.box(Vector3(13.8, 0.04, 13.8), Vector3(-0.3, base_y + 0.02, -0.2), 0.0)

	# 갬브렐(2단 꺾임) 단면 프로필 (반시계 방향)
	var hw: float = bw * 0.5
	var mw: float = bw * 0.30
	var gam_prof: Array = [
		Vector2(-hw, roof_y),
		Vector2(hw, roof_y),
		Vector2(mw, roof_y + mid_h),
		Vector2(0.0, roof_y + ridge_h),
		Vector2(-mw, roof_y + mid_h),
	]

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
		k.box(Vector3(bw + 0.2, fh, bd + 0.2), Vector3(bx, base_y + fh * 0.5, bz), 0.0)
		k.paint(BARN_RED, 0.84, 0.0, 0.52)
		k.box(Vector3(bw, wall_h, bd), Vector3(bx, wy0 + wall_h * 0.5, bz), 0.0)
		var gkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, bz))
		k.extrude(gam_prof, -bd * 0.5, bd * 0.5, 0.35)
		k.xf = gkeep
		_gambrel_roof_plates(k, bx, bz, bw, bd, roof_y, mid_h, ridge_h, roof_col, 0.35, 0.58)
		k.paint(WOOD_PLANK, 0.82, 0.0, 0.46)
		k.box(Vector3(1.5, 1.1, 1.5), Vector3(bx, roof_y + ridge_h + 0.45, bz), 0.0)
		k.paint(roof_col, 0.68, 0.22, 0.56)
		k.cone(1.15, 0.08, 0.85, Vector3(bx, roof_y + ridge_h + 1.42, bz), "y", 4)
		# 옆에 트랙터 덩어리 + 건초 더미
		k.paint(Color("#365a38"), 0.64, 0.25, 0.50)
		k.box(Vector3(1.65, 1.35, 3.1), Vector3(-4.55, base_y + 1.05, -2.0), 0.0)
		k.paint(Color("#9e8442"), 0.94, 0.0, 0.46)
		k.cyl(0.75, 1.4, Vector3(-4.6, base_y + 0.75, 3.6), "z", 6)
		return k

	# 2) 헛간 본체: 자연석 기단 + 적갈색 판자벽 + 2단 꺾임(갬브렐) 지붕
	k.paint(STONE_FIELD, 0.88, 0.0, 0.58)
	k.box(Vector3(bw + 0.24, fh, bd + 0.24), Vector3(bx, base_y + fh * 0.5, bz), 0.0)
	k.paint(BARN_RED, 0.82, 0.0, 0.50)
	k.box(Vector3(bw, wall_h, bd), Vector3(bx, wy0 + wall_h * 0.5, bz), 0.0)
	var gkeep2: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, bz))
	k.extrude(gam_prof, -bd * 0.5, bd * 0.5, 0.35)
	k.xf = gkeep2
	_gambrel_roof_plates(k, bx, bz, bw, bd, roof_y, mid_h, ridge_h, roof_col, 0.46, 0.58)

	# 모서리 크림 목재 트림 + 수평 띠 (LOD 0: 측면 목재 수직 기둥 보강)
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.24, wall_h + 0.06, 0.24), Vector3(bx + sx * (hw - 0.04), wy0 + wall_h * 0.5, bz + sz * (bd * 0.5 - 0.04)), 0.0)
	k.box(Vector3(bw + 0.14, 0.16, bd + 0.14), Vector3(bx, roof_y - 0.04, bz), 0.0)
	if lod == 0:
		# 헛간 측면 나무 판자 세로 기둥 리브 + 박공 테두리판
		k.paint(BARN_RED.darkened(0.14), 0.84, 0.0, 0.54)
		for i: int in range(7):
			var pz: float = bz - bd * 0.46 + float(i) * (bd * 0.92 / 6.0)
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.08, wall_h, 0.12), Vector3(bx + sx * (hw + 0.02), wy0 + wall_h * 0.5, pz), 0.0)
		# 전면/후면 박공 수평 보
		k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(bw * 0.62, 0.14, 0.16), Vector3(bx, roof_y + mid_h, bz + sz * (bd * 0.5 + 0.02)), 0.0)

	# 3) 전면(-Z) 대형 미닫이 헛간 문 + X자 보강목 + 상부 건초 다락 개구부와 돌출 호이스트 빔
	var fz: float = bz - bd * 0.5
	var bz_back: float = bz + bd * 0.5
	k.paint(Color("#1e1812"), 0.92, 0.0, 0.65)
	k.box(Vector3(3.4, 3.55, 0.18), Vector3(bx, wy0 + 1.775, fz - 0.02), 0.0)
	k.paint(RUST_IRON, 0.64, 0.55, 0.58)
	k.box(Vector3(6.6, 0.12, 0.16), Vector3(bx, wy0 + 3.72, fz - 0.14), 0.0)
	for sx: float in [-1.0, 1.0]:
		var dx: float = bx + sx * 1.18
		k.paint(BARN_RED.darkened(0.06), 0.84, 0.0, 0.52)
		k.box(Vector3(1.85, 3.55, 0.12), Vector3(dx, wy0 + 1.775, fz - 0.12), 0.0)
		if lod == 0:
			# 바랜 흰색 테두리 + X자 가새 (문판보다 확실히 앞으로 띄워 z-fighting 제거)
			k.paint(WOOD_PLANK, 0.80, 0.0, 0.44)
			k.box(Vector3(1.88, 0.14, 0.08), Vector3(dx, wy0 + 3.48, fz - 0.18), 0.0)
			k.box(Vector3(1.88, 0.14, 0.08), Vector3(dx, wy0 + 0.08, fz - 0.18), 0.0)
			k.box(Vector3(1.88, 0.12, 0.08), Vector3(dx, wy0 + 1.78, fz - 0.18), 0.0)
			for ex: float in [-0.86, 0.86]:
				k.box(Vector3(0.14, 3.55, 0.08), Vector3(dx + ex, wy0 + 1.775, fz - 0.18), 0.0)
			for cy_x: float in [wy0 + 0.93, wy0 + 2.63]:
				var xk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.78), Vector3(dx, cy_x, fz - 0.19))
				k.box(Vector3(0.10, 2.20, 0.06), Vector3.ZERO, 0.0)
				k.xf = xk
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, -0.78), Vector3(dx, cy_x, fz - 0.19))
				k.box(Vector3(0.10, 2.20, 0.06), Vector3.ZERO, 0.0)
				k.xf = xk
	# 문 위 따뜻한 헛간 외등 (야간 포인트)
	k.paint(RUST_IRON, 0.60, 0.55, 0.55)
	k.cyl(0.22, 0.08, Vector3(bx, wy0 + 4.10, fz - 0.34), "y", 8 if lod == 0 else 5)
	k.glow(Color("#ffdf94"), 0.85, true)
	k.ball(0.14, Vector3(bx, wy0 + 4.00, fz - 0.34), 6)

	# 상부 건초 다락(Hayloft) 개구부 + 열린 덧문 + 금빛 건초 + 돌출 호이스트 보와 도르래
	var ly: float = roof_y + 1.65
	k.paint(Color("#241b12"), 0.94, 0.0, 0.62)
	k.box(Vector3(1.95, 2.05, 0.18), Vector3(bx, ly, fz - 0.02), 0.0)
	k.paint(Color("#a88b44"), 0.94, 0.0, 0.44)
	k.box(Vector3(1.45, 0.78, 0.65), Vector3(bx, ly - 0.58, fz - 0.22), 0.0)
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
	k.box(Vector3(2.25, 0.14, 0.20), Vector3(bx, ly - 1.08, fz - 0.08), 0.0)
	k.box(Vector3(2.25, 0.14, 0.20), Vector3(bx, ly + 1.08, fz - 0.08), 0.0)
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			var sk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, sx * 0.45), Vector3(bx + sx * 1.38, ly, fz - 0.28))
			k.paint(BARN_RED.darkened(0.08), 0.84, 0.0, 0.50)
			k.box(Vector3(0.95, 1.98, 0.10), Vector3.ZERO, 0.0)
			k.paint(WOOD_PLANK, 0.80, 0.0, 0.44)
			k.box(Vector3(0.98, 0.10, 0.12), Vector3(0.0, 0.94, 0.0), 0.0)
			k.box(Vector3(0.98, 0.10, 0.12), Vector3(0.0, -0.94, 0.0), 0.0)
			k.xf = sk
	# 돌출 건초 호이스트 지붕 갓(hay hood) + 도르래 빔
	k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
	k.box(Vector3(0.22, 0.22, 1.85), Vector3(bx, roof_y + ridge_h - 0.65, fz - 0.85), 0.0)
	_gable_roof(k, bx, fz - 0.65, 2.05, 1.55, roof_y + ridge_h - 0.95, 0.95, roof_col, BARN_RED, WOOD_PLANK, "z", 0.18, 0.20, 0.58)
	if lod == 0:
		k.paint(RUST_IRON, 0.65, 0.60, 0.56)
		k.cyl(0.16, 0.09, Vector3(bx, roof_y + ridge_h - 0.96, fz - 1.52), "x", 8)
		k.paint(DIRT_PATH, 0.90, 0.0, 0.48)
		k.cyl(0.02, 1.25, Vector3(bx, roof_y + ridge_h - 1.65, fz - 1.52), "y", 5)

	# 4) 측면 창문(좌·우 각 3개) + 후면 창문 + 옥상 중앙 환기 큐폴라
	for i: int in range(3):
		var wz: float = bz - 3.4 + float(i) * 3.4
		_rural_window(k, Vector3(bx - hw, wy0 + 2.25, wz), PI * 0.5, 1.05, 1.05, WOOD_PLANK, i == 1)
		_rural_window(k, Vector3(bx + hw, wy0 + 2.25, wz), -PI * 0.5, 1.05, 1.05, WOOD_PLANK, i != 1)
	_rural_window(k, Vector3(bx, wy0 + 2.35, bz_back), PI, 1.25, 1.15, WOOD_PLANK, true)
	_rural_window(k, Vector3(bx, ly, bz_back), PI, 1.25, 1.25, WOOD_PLANK, false)

	# 지붕 중앙 환기 큐폴라 + 풍향계
	var cup_y: float = roof_y + ridge_h - 0.08
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
	k.box(Vector3(1.55, 1.15, 1.55), Vector3(bx, cup_y + 0.575, bz), 0.0)
	if lod == 0:
		k.paint(WOOD_DARK, 0.84, 0.0, 0.52)
		for lvy: float in [0.32, 0.56, 0.80]:
			k.box(Vector3(1.62, 0.08, 1.10), Vector3(bx, cup_y + lvy, bz), 0.0)
			k.box(Vector3(1.10, 0.08, 1.62), Vector3(bx, cup_y + lvy, bz), 0.0)
	k.paint(roof_col, 0.66, 0.24, 0.56)
	k.cone(1.22, 0.06, 0.92, Vector3(bx, cup_y + 1.15 + 0.46, bz), "y", 4)
	if lod == 0:
		k.paint(RUST_IRON, 0.58, 0.60, 0.55)
		k.cyl(0.03, 0.72, Vector3(bx, cup_y + 2.30, bz), "y", 6)
		k.box(Vector3(0.62, 0.05, 0.04), Vector3(bx, cup_y + 2.52, bz), 0.0)

	# 5) 헛간 옆(-X, 잘 보이는 쪽) 야외 건초 더미(원형 롤 베일 3개 + 사각 베일) + 목재 울타리
	var hay_col := Color("#a28744")
	var hay_dark := Color("#887037")
	var hn: int = 10 if lod == 0 else 5
	k.paint(hay_col, 0.94, 0.0, 0.48)
	k.cyl(0.76, 1.38, Vector3(-4.2, base_y + 0.76, 3.8), "z", hn)
	k.paint(hay_dark, 0.94, 0.0, 0.50)
	k.cyl(0.76, 1.38, Vector3(-5.78, base_y + 0.76, 3.95), "z", hn)
	k.paint(hay_col.lightened(0.04), 0.94, 0.0, 0.46)
	k.cyl(0.74, 1.35, Vector3(-4.98, base_y + 2.02, 3.88), "z", hn)
	if lod == 0:
		k.paint(hay_dark, 0.94, 0.0, 0.48)
		k.box(Vector3(0.95, 0.52, 0.55), Vector3(-3.15, base_y + 0.26, 5.45), 0.0)
		k.box(Vector3(0.95, 0.52, 0.55), Vector3(-4.20, base_y + 0.26, 5.50), 0.0)
		k.box(Vector3(0.95, 0.52, 0.55), Vector3(-3.65, base_y + 0.78, 5.48), 0.0)
	_wood_fence(k, Vector3(-6.9, base_y, 6.6), Vector3(-2.8, base_y, 6.6), 1.05, WOOD_AGED, false)
	_wood_fence(k, Vector3(-6.9, base_y, 1.8), Vector3(-6.9, base_y, 6.6), 1.05, WOOD_AGED, false)

	# 6) 헛간 옆(-X 전면) 빈티지 1950 농장 트랙터 + 작은 쟁기/수레 (x = -4.65, z = -2.15, 앞 -Z)
	_vintage_tractor(k, Vector3(-4.65, base_y, -2.15), -0.22, lod)
	return k


# 갬브렐(2단 꺾임) 지붕 4개 경사판 도우미 (axis = z)
static func _gambrel_roof_plates(
	k: MeshKit,
	cx: float,
	cz: float,
	w: float,
	d: float,
	y0: float,
	mid_h: float,
	ridge_h: float,
	roof_col: Color,
	eave: float = 0.42,
	grime: float = 0.55
) -> void:
	var hw: float = w * 0.5
	var mw: float = w * 0.30
	var roof_len: float = d + eave * 2.0
	var thick: float = 0.18
	# 아래 급경사: (mw, y0+mid_h) -> (hw+eave, y0-drop)
	var dx1: float = hw - mw
	var ang1: float = atan2(mid_h, dx1)
	var drop1: float = eave * (mid_h / maxf(dx1, 0.1))
	var len1: float = sqrt((dx1 + eave) * (dx1 + eave) + (mid_h + drop1) * (mid_h + drop1))
	var mx1: float = (mw + hw + eave) * 0.5
	var my1: float = y0 + (mid_h - drop1) * 0.5 + thick * 0.45
	# 위 완경사: (0, y0+ridge_h) -> (mw, y0+mid_h)
	var dy2: float = ridge_h - mid_h
	var ang2: float = atan2(dy2, mw)
	var len2: float = sqrt(mw * mw + dy2 * dy2) + 0.18
	var mx2: float = mw * 0.5
	var my2: float = y0 + (ridge_h + mid_h) * 0.5 + thick * 0.50

	k.paint(roof_col, 0.72, 0.20, grime)
	for sx: float in [-1.0, 1.0]:
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang1), Vector3(cx + sx * mx1, my1, cz))
		k.box(Vector3(len1 + 0.14, thick, roof_len), Vector3.ZERO, 0.0)
		k.xf = rk
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang2), Vector3(cx + sx * mx2, my2, cz))
		k.box(Vector3(len2, thick, roof_len), Vector3.ZERO, 0.0)
		k.xf = rk
	if k.lod == 0:
		k.paint(roof_col.darkened(0.18), 0.68, 0.24, grime)
		k.box(Vector3(0.28, 0.16, roof_len + 0.06), Vector3(cx, y0 + ridge_h + 0.14, cz), 0.0)


# 빈티지 1950 농장 트랙터 (바닥 y=0 기준, 앞 -Z, 길이 ~3.4m)
static func _vintage_tractor(k: MeshKit, pos: Vector3, rot_y: float, lod: int) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var body_col := Color("#395c38")   # 바랜 농기계 진녹색
	var hub_col := Color("#b89c46")    # 바랜 황토 휠 허브
	if lod == 1:
		# LOD 1 경량 트랙터 (바퀴 4개 + 본체 + 배기관)
		for sx: float in [-1.0, 1.0]:
			k.paint(Color("#222426"), 0.90, 0.0, 0.60)
			k.cyl(0.74, 0.36, Vector3(sx * 0.88, 0.74, 0.85), "x", 6)
			k.cyl(0.39, 0.22, Vector3(sx * 0.72, 0.39, -1.25), "x", 6)
		k.paint(body_col, 0.62, 0.22, 0.48)
		k.box(Vector3(0.84, 0.85, 2.25), Vector3(0.0, 1.18, -0.35), 0.0)
		k.paint(RUST_IRON, 0.66, 0.55, 0.62)
		k.cyl(0.05, 0.85, Vector3(-0.24, 1.98, -0.82), "y", 5)
		k.xf = keep
		return
	var wn: int = 12

	# 큰 뒷바퀴 2개 (r = 0.74m, z = +0.85) + 작은 앞바퀴 2개 (r = 0.39m, z = -1.25)
	for sx: float in [-1.0, 1.0]:
		k.paint(Color("#222426"), 0.90, 0.0, 0.60)
		k.cyl(0.74, 0.36, Vector3(sx * 0.88, 0.74, 0.85), "x", wn)
		k.paint(hub_col, 0.62, 0.15, 0.45)
		k.cyl(0.42, 0.40, Vector3(sx * 0.88, 0.74, 0.85), "x", wn)
		# 앞바퀴
		k.paint(Color("#222426"), 0.90, 0.0, 0.60)
		k.cyl(0.39, 0.22, Vector3(sx * 0.72, 0.39, -1.25), "x", wn)
		k.paint(hub_col, 0.62, 0.15, 0.45)
		k.cyl(0.21, 0.25, Vector3(sx * 0.72, 0.39, -1.25), "x", wn)
		# 뒷바퀴 흙받이 휀더
		k.paint(body_col, 0.64, 0.20, 0.48)
		k.box(Vector3(0.40, 0.09, 1.15), Vector3(sx * 0.88, 1.56, 0.88), 0.0)

	# 차축 + 하부 섀시 프레임
	k.paint(Color("#2f3336"), 0.72, 0.55, 0.58)
	k.cyl(0.11, 1.75, Vector3(0.0, 0.74, 0.85), "x", 8)
	k.cyl(0.08, 1.45, Vector3(0.0, 0.39, -1.25), "x", 8)
	k.box(Vector3(0.56, 0.34, 2.35), Vector3(0.0, 0.76, -0.15), 0.0)

	# 좁고 긴 트랙터 엔진 보닛(둥근 상단) + 전면 라디에이터 그릴
	k.paint(body_col, 0.60, 0.22, 0.46)
	var hood_p: Array = MeshKit.body_profile(0.76, 0.88, 1.62, 0.22, 0.05, 4 if lod == 0 else 2)
	k.extrude(hood_p, -1.52, 0.28, 0.5)
	k.paint(Color("#24272a"), 0.72, 0.50, 0.55)
	k.box(Vector3(0.54, 0.56, 0.08), Vector3(0.0, 1.24, -1.54), 0.0)

	# 수직 배기관 + 운전석 의자 + 운전대 + 전조등
	k.paint(RUST_IRON, 0.66, 0.55, 0.62)
	k.cyl(0.045, 0.85, Vector3(-0.24, 1.98, -0.82), "y", 6)
	k.cyl(0.075, 0.34, Vector3(-0.24, 1.88, -0.82), "y", 6)
	# 운전석 시트 + 조향 기둥과 핸들
	k.paint(Color("#3b3026"), 0.82, 0.0, 0.55)
	k.box(Vector3(0.46, 0.12, 0.42), Vector3(0.0, 1.32, 0.92), 0.0)
	k.box(Vector3(0.46, 0.36, 0.09), Vector3(0.0, 1.50, 1.10), 0.0)
	k.paint(Color("#2b2e31"), 0.68, 0.50, 0.52)
	k.tube([Vector3(0.0, 1.20, 0.22), Vector3(0.0, 1.72, 0.58)], 0.032, 5)
	if lod == 0:
		# 핸들 림 + 전조등 2개 + 후면 견인 바
		k.cyl(0.22, 0.045, Vector3(0.0, 1.74, 0.60), "y", 8)
		for sx: float in [-0.46, 0.46]:
			k.paint(body_col.darkened(0.15), 0.60, 0.35, 0.46)
			k.cyl(0.095, 0.16, Vector3(sx, 1.36, -1.28), "z", 6)
			k.glow(Color("#ffeab0"), 0.50, true)
			k.cyl(0.08, 0.04, Vector3(sx, 1.36, -1.36), "z", 6)
		k.paint(RUST_IRON, 0.68, 0.55, 0.58)
		k.box(Vector3(0.85, 0.08, 0.12), Vector3(0.0, 0.62, 1.55), 0.0)
	k.xf = keep


# ==============================================================================
# 3. silo_a (곡물 저장탑 셋과 벨트)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~15.8m
# ==============================================================================
static func _silo_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var silo_r: float = 1.92
	var silo_h: float = 10.6
	var cone_h: float = 2.05
	var silo_z: float = 2.15
	var silo_xs: Array = [-4.45, 0.0, 4.45]
	var sn: int = 16 if lod == 0 else (9 if lod == 1 else 7)

	# 1) 자갈·콘크리트 곡물 저장소 부지 + 트럭 하역 차로
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.54)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_FIELD, 0.86, 0.0, 0.56)
	k.box(Vector3(13.6, 0.24, 5.2), Vector3(0.0, base_y + 0.12, silo_z), 0.0)
	k.paint(ASPHALT_OLD, 0.90, 0.0, 0.58)
	k.box(Vector3(12.8, 0.04, 3.6), Vector3(0.0, base_y + 0.02, -4.6), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		for sx: float in silo_xs:
			k.paint(CORR_TIN, 0.58, 0.24, 0.54)
			k.cyl(silo_r, silo_h, Vector3(sx, base_y + 0.24 + silo_h * 0.5, silo_z), "y", sn)
			k.paint(CORR_DARK, 0.56, 0.28, 0.52)
			k.cone(silo_r + 0.14, 0.24, cone_h, Vector3(sx, base_y + 0.24 + silo_h + cone_h * 0.5, silo_z), "y", sn)
		# 중앙 엘리베이터 탑 + 상부 가로 벨트 브릿지 + 경사 벨트
		k.paint(STEEL_DULL, 0.54, 0.55, 0.52)
		k.box(Vector3(1.1, 14.8, 1.1), Vector3(0.0, base_y + 7.4, -1.1), 0.0)
		k.box(Vector3(9.6, 0.72, 0.95), Vector3(0.0, base_y + silo_h + cone_h + 1.0, silo_z), 0.0)
		k.tube([Vector3(0.0, base_y + 0.4, -5.0), Vector3(0.0, base_y + 13.8, -1.1)], 0.34, 4)
		return k

	# 2) 곡물 저장탑 3기 (골판 아연도금 강판 + 수평 보강 링 + 원뿔 지붕 + 상부 환기구)
	var py0: float = base_y + 0.24
	for idx: int in range(silo_xs.size()):
		var sx: float = float(silo_xs[idx])
		var sh: float = silo_h + (0.85 if idx == 1 else 0.0)
		# 콘크리트 기초 링
		k.paint(STONE_DARK, 0.88, 0.0, 0.60)
		k.cyl(silo_r + 0.14, 0.45, Vector3(sx, py0 + 0.225, silo_z), "y", sn)
		# 골판 원통 저장탑 (metal 0.24, rough 0.56 -> 셰이더 골판+녹 무늬!)
		k.paint(CORR_TIN if idx != 1 else CORR_TIN.lightened(0.04), 0.56, 0.24, 0.54)
		k.cyl(silo_r, sh, Vector3(sx, py0 + 0.45 + sh * 0.5, silo_z), "y", sn)
		# 원뿔 지붕 + 환기 캡
		var top_y: float = py0 + 0.45 + sh
		k.paint(CORR_DARK, 0.54, 0.28, 0.50)
		k.cone(silo_r + 0.15, 0.26, cone_h, Vector3(sx, top_y + cone_h * 0.5, silo_z), "y", sn)
		k.paint(STEEL_DULL, 0.52, 0.60, 0.50)
		k.cyl(0.32, 0.42, Vector3(sx, top_y + cone_h + 0.20, silo_z), "y", 8)
		# 수평 강철 보강 띠 + 하부 배출문 (LOD 0)
		if lod == 0:
			k.paint(STEEL_DULL, 0.50, 0.65, 0.52)
			for r_i: int in range(5):
				var ry: float = py0 + 1.4 + float(r_i) * (sh / 5.2)
				k.cyl(silo_r + 0.045, 0.08, Vector3(sx, ry, silo_z), "y", sn)
			# 하부 점검문
			k.paint(RUST_IRON, 0.62, 0.55, 0.58)
			k.box(Vector3(0.75, 1.35, 0.16), Vector3(sx, py0 + 1.12, silo_z - silo_r - 0.02), 0.0)

	# 3) 중앙 버킷 엘리베이터 탑 + 상부 가로 컨베이어 브릿지 + 3기 분배 슈트
	var el_z: float = -1.15
	var el_h: float = 15.2
	k.paint(STEEL_DULL, 0.52, 0.62, 0.52)
	k.box(Vector3(1.05, el_h, 0.95), Vector3(0.0, base_y + el_h * 0.5, el_z), 0.0)
	# 엘리베이터 헤드 하우징 + 상부 점검 플랫폼 + 야간 경고등
	var head_y: float = base_y + el_h
	k.paint(CORR_DARK, 0.56, 0.35, 0.50)
	k.box(Vector3(1.55, 1.15, 1.45), Vector3(0.0, head_y + 0.45, el_z), 0.0)
	k.glow(Color("#ff5238"), 0.85, true)
	k.ball(0.14, Vector3(0.0, head_y + 1.18, el_z), 6)

	# 상부 수평 컨베이어 벨트 브릿지 (3개 저장탑 꼭대기를 잇는 보행 통로와 벨트 덮개)
	var br_y: float = py0 + 0.45 + silo_h + cone_h + 1.05   # ~14.1m
	k.paint(STEEL_DULL, 0.52, 0.60, 0.52)
	k.box(Vector3(9.8, 0.18, 1.05), Vector3(0.0, br_y, silo_z), 0.0)
	# 브릿지 위 반원형/사각 벨트 커버 + 지지 기둥
	k.paint(CORR_TIN, 0.56, 0.28, 0.50)
	k.box(Vector3(9.4, 0.58, 0.62), Vector3(0.0, br_y + 0.46, silo_z), 0.0)
	# 엘리베이터 탑 <-> 브릿지 연결 횡단 덕트
	k.box(Vector3(0.88, 0.68, silo_z - el_z + 0.4), Vector3(0.0, br_y + 0.46, (silo_z + el_z) * 0.5), 0.0)
	# 브릿지에서 각 사일로 꼭대기로 내려가는 투입 슈트 + 지지 다리
	for idx: int in range(silo_xs.size()):
		var sx: float = float(silo_xs[idx])
		var target_y: float = py0 + 0.45 + silo_h + (0.85 if idx == 1 else 0.0) + cone_h + 0.25
		k.paint(STEEL_DULL, 0.54, 0.60, 0.52)
		k.tube([Vector3(sx, br_y + 0.15, silo_z), Vector3(sx, target_y, silo_z)], 0.22, 6)
		if lod == 0:
			# 브릿지 지지 수직 트러스 프레임 (원뿔 지붕 속까지 깊이 안착시켜 떠 보임 제거)
			for ox: float in [-0.72, 0.72]:
				k.tube([Vector3(sx + ox, target_y - 1.38, silo_z), Vector3(sx + ox, br_y, silo_z)], 0.065, 5)
	if lod == 0:
		# 브릿지 안전 난간
		k.paint(RUST_IRON, 0.60, 0.55, 0.55)
		for sz: float in [-0.48, 0.48]:
			k.box(Vector3(9.8, 0.05, 0.05), Vector3(0.0, br_y + 0.96, silo_z + sz), 0.0)
			for i: int in range(8):
				var px: float = -4.7 + float(i) * (9.4 / 7.0)
				k.box(Vector3(0.05, 0.96, 0.05), Vector3(px, br_y + 0.48, silo_z + sz), 0.0)

	# 4) 지상 곡물 투입구(호퍼)에서 엘리베이터 상단으로 오르는 경사 컨베이어 벨트
	var pit_z: float = -5.15
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	k.box(Vector3(2.8, 0.42, 2.2), Vector3(0.0, base_y + 0.21, pit_z), 0.0)
	k.paint(Color("#222528"), 0.85, 0.45, 0.62)
	k.box(Vector3(2.2, 0.12, 1.5), Vector3(0.0, base_y + 0.42, pit_z), 0.0)
	# 경사 벨트 본체 (앞 하역 피트 -> 중앙 사일로 상부 엘리베이터)
	var b_start := Vector3(0.0, base_y + 0.55, pit_z)
	var b_end := Vector3(0.0, head_y - 1.25, el_z - 0.35)
	var b_mid: Vector3 = (b_start + b_end) * 0.5
	var b_vec: Vector3 = b_end - b_start
	var b_len: float = b_vec.length()
	var b_ang: float = atan2(b_vec.y, b_vec.z)
	var bk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -b_ang), b_mid)
	# 강철 벨트 트러스 측면 레일 + 고무 벨트 + 상부 보호 후드
	k.paint(STEEL_DULL, 0.54, 0.60, 0.52)
	for sx: float in [-0.42, 0.42]:
		k.box(Vector3(0.08, 0.36, b_len), Vector3(sx, 0.0, 0.0), 0.0)
	k.paint(Color("#232527"), 0.88, 0.0, 0.55)
	k.box(Vector3(0.72, 0.08, b_len - 0.1), Vector3(0.0, 0.02, 0.0), 0.0)
	if lod == 0:
		# 벨트 위 롤러 & 상부 반원 아치형 덮개 프레임
		k.paint(CORR_TIN, 0.56, 0.28, 0.50)
		for i: int in range(6):
			var rz: float = -b_len * 0.42 + float(i) * (b_len * 0.84 / 5.0)
			k.box(Vector3(0.84, 0.38, 0.12), Vector3(0.0, 0.26, rz), 0.0)
	k.xf = bk
	# 경사 벨트 중간 A자 강철 지지탑
	var sup_p: Vector3 = b_start.lerp(b_end, 0.48)
	k.paint(STEEL_DULL, 0.54, 0.62, 0.54)
	for sx: float in [-0.55, 0.55]:
		k.tube([Vector3(sx * 1.4, base_y, sup_p.z), Vector3(sx, sup_p.y - 0.12, sup_p.z)], 0.08, 5)
	k.box(Vector3(1.2, 0.14, 0.22), Vector3(0.0, sup_p.y - 0.14, sup_p.z), 0.0)

	# 5) 측면 작은 제어실 창고 + 작업등 + 점검 사다리 (LOD 0)
	k.paint(CORR_TIN.darkened(0.08), 0.60, 0.26, 0.56)
	k.box(Vector3(3.1, 2.55, 2.6), Vector3(-4.85, base_y + 1.275, -2.95), 0.0)
	var sk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(-4.85, base_y + 2.68, -2.95))
	k.paint(CORR_DARK, 0.58, 0.28, 0.56)
	k.box(Vector3(3.4, 0.12, 2.95), Vector3.ZERO, 0.0)
	k.xf = sk
	_rural_window(k, Vector3(-4.85, base_y + 1.45, -4.25), 0.0, 0.85, 0.72, WOOD_DARK, true)
	# 야간 하역 작업등 2개
	k.glow(Color("#ffe29a"), 0.82, true)
	k.ball(0.14, Vector3(-3.2, base_y + 2.45, -4.22), 6)
	k.ball(0.14, Vector3(0.0, base_y + 4.4, -1.68), 6)
	if lod == 0:
		# 중앙 사일로 측면 수직 사다리
		k.paint(RUST_IRON, 0.60, 0.55, 0.55)
		var lad_x: float = 1.98
		for oz: float in [-0.20, 0.20]:
			k.cyl(0.028, silo_h + 0.6, Vector3(lad_x, py0 + 0.45 + silo_h * 0.5, silo_z + oz), "y", 5)
		for r: int in range(18):
			k.box(Vector3(0.04, 0.03, 0.42), Vector3(lad_x, py0 + 0.85 + float(r) * 0.58, silo_z), 0.0)
	return k


# ==============================================================================
# 4. windmill_a (돌 풍차, 날개는 고정)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~15.8m (날개 끝 ~16.8m)
# ==============================================================================
static func _windmill_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var tz: float = 0.85
	var tower_h: float = 10.6
	var cap_y: float = base_y + tower_h     # 10.74
	var hub_y: float = cap_y + 1.25         # 11.99
	var tn: int = 16 if lod == 0 else (10 if lod == 1 else 7)

	# 1) 풀밭 언덕 바닥 + 돌길 진입로
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_DARK, 0.90, 0.0, 0.60)
	k.cyl(4.45, 0.24, Vector3(0.0, base_y + 0.12, tz), "y", tn)
	k.paint(DIRT_PATH, 0.94, 0.0, 0.56)
	k.box(Vector3(2.4, 0.04, 5.2), Vector3(0.0, base_y + 0.02, -4.8), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(STONE_FIELD, 0.88, 0.0, 0.60)
		k.lathe([[0.0, 3.65], [4.0, 3.10], [tower_h, 2.28]], Vector3(0.0, base_y + 0.20, tz), "y", tn)
		k.paint(ROOF_SHINGLE, 0.80, 0.0, 0.54)
		k.lathe([[0.0, 2.48], [1.4, 2.05], [2.7, 0.95], [3.4, 0.10]], Vector3(0.0, cap_y, tz), "y", tn)
		_windmill_sails(k, Vector3(0.0, hub_y, tz - 2.38), 5.65, lod)
		return k

	# 2) 위로 갈수록 좁아지는 바랜 자연석 원통 탑신 + 석재 돌림띠
	var mill_stone := Color("#656158")
	k.paint(mill_stone, 0.90, 0.0, 0.64)
	k.lathe([
		[0.0, 3.72],
		[1.2, 3.55],
		[4.6, 3.05],
		[9.8, 2.34],
		[tower_h, 2.28],
	], Vector3(0.0, base_y + 0.20, tz), "y", tn, 0.6)
	# 상부 회전 링 트랙(석재 코니스) + 하단 석조 기단 링
	k.paint(STONE_WARM, 0.86, 0.0, 0.58)
	k.cyl(2.52, 0.36, Vector3(0.0, cap_y - 0.10, tz), "y", tn)
	k.paint(STONE_DARK, 0.90, 0.0, 0.62)
	k.cyl(3.82, 0.65, Vector3(0.0, base_y + 0.50, tz), "y", tn)

	# 3) 나무 외곽 전망 데크(갤러리, y = 3.9m) + 경사 목재 버팀대 + 난간
	var gal_y: float = base_y + 3.85
	var gal_r: float = 3.85
	k.paint(WOOD_AGED, 0.84, 0.0, 0.54)
	k.cyl(gal_r, 0.20, Vector3(0.0, gal_y, tz), "y", tn)
	var n_sup: int = 10 if lod == 0 else 6
	for i: int in range(n_sup):
		var a: float = TAU * float(i) / float(n_sup)
		var p_in := Vector3(cos(a) * 3.18, gal_y - 1.35, tz + sin(a) * 3.18)
		var p_out := Vector3(cos(a) * (gal_r - 0.12), gal_y - 0.05, tz + sin(a) * (gal_r - 0.12))
		k.paint(WOOD_DARK, 0.86, 0.0, 0.56)
		k.tube([p_in, p_out], 0.085, 5)
		if lod == 0:
			# 난간 기둥 + 상단/중단 원형 가로대
			var p_top := Vector3(cos(a) * (gal_r - 0.08), gal_y + 0.98, tz + sin(a) * (gal_r - 0.08))
			k.tube([p_out + Vector3(0, 0.10, 0), p_top], 0.055, 5)
			var a2: float = TAU * float((i + 1) % n_sup) / float(n_sup)
			for rh: float in [0.52, 0.94]:
				k.tube([
					Vector3(cos(a) * (gal_r - 0.08), gal_y + rh, tz + sin(a) * (gal_r - 0.08)),
					Vector3(cos(a2) * (gal_r - 0.08), gal_y + rh, tz + sin(a2) * (gal_r - 0.08))
				], 0.042, 4)

	# 4) 지상 방앗간 아치형 목재 출입구 + 돌 계단 + 나선형 작은 창문
	var door_z: float = tz - 3.55
	k.paint(STONE_WARM, 0.86, 0.0, 0.56)
	k.box(Vector3(1.85, 2.55, 0.55), Vector3(0.0, base_y + 0.20 + 1.275, door_z), 0.0)
	k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
	k.box(Vector3(1.22, 2.15, 0.14), Vector3(0.0, base_y + 0.20 + 1.075, door_z - 0.24), 0.0)
	k.glow(Color("#ffdf94"), 0.78, true)
	k.ball(0.13, Vector3(0.85, base_y + 2.38, door_z - 0.34), 6)
	# 탑신 나선 창문 4개
	_rural_window(k, Vector3(-3.08, base_y + 5.65, tz), PI * 0.5, 0.78, 1.02, WOOD_DARK, true)
	_rural_window(k, Vector3(2.85, base_y + 7.20, tz), -PI * 0.5, 0.76, 0.98, WOOD_DARK, true)
	_rural_window(k, Vector3(0.0, base_y + 8.60, tz + 2.58), PI, 0.74, 0.94, WOOD_DARK, false)
	_rural_window(k, Vector3(0.0, base_y + 6.20, tz - 2.94), 0.0, 0.76, 0.98, WOOD_DARK, true)

	# 5) 둥근 오지(Ogee) 지붕 회전 캡 + 꼭대기 장식구 + 뒤쪽 방향 조종대(Tailpole)
	k.paint(ROOF_SHINGLE, 0.82, 0.0, 0.58)
	k.lathe([
		[0.0, 2.54],
		[0.45, 2.50],
		[1.10, 2.30],
		[1.80, 1.88],
		[2.45, 1.28],
		[3.05, 0.62],
		[3.55, 0.16],
		[3.80, 0.05],
	], Vector3(0.0, cap_y, tz), "y", tn, 0.8)
	k.paint(RUST_IRON, 0.62, 0.55, 0.56)
	k.ball(0.18, Vector3(0.0, cap_y + 3.88, tz), 6)
	# 앞쪽 주축 돌출 목재 하우징
	k.paint(WOOD_DARK, 0.82, 0.0, 0.52)
	k.box(Vector3(1.15, 1.15, 1.25), Vector3(0.0, hub_y, tz - 2.02), 0.0)
	# 뒤쪽(+Z) 나무 꼬리 지주대(Tailpole) — 캡을 바람 방향으로 돌리는 전통 장치
	k.paint(WOOD_AGED, 0.84, 0.0, 0.54)
	k.tube([Vector3(0.0, cap_y + 1.05, tz + 2.1), Vector3(0.0, gal_y + 0.35, tz + 3.65)], 0.12, 6)
	if lod == 0:
		for sx: float in [-0.95, 0.95]:
			k.tube([Vector3(sx, cap_y + 0.65, tz + 2.0), Vector3(0.0, gal_y + 1.2, tz + 3.35)], 0.065, 5)
		# 앞마당 맷돌 두 개 + 밀가루 포대 3개
		k.paint(STONE_WARM, 0.88, 0.0, 0.58)
		k.cyl(0.56, 0.22, Vector3(-2.6, base_y + 0.58, -3.1), "z", 10)
		k.cyl(0.54, 0.22, Vector3(-2.2, base_y + 0.22, -3.8), "y", 10)
		k.paint(WOOD_PLANK, 0.92, 0.0, 0.48)
		for sp: Vector3 in [Vector3(2.2, base_y + 0.36, -2.5), Vector3(2.75, base_y + 0.34, -2.2), Vector3(2.45, base_y + 0.35, -2.95)]:
			k.ball(0.32, sp, 6, Vector3(0.85, 1.18, 0.72))

	# 6) 4날개 전통 격자 풍차 날개 (고정, 45도 X자 배치로 지면 여유 확보)
	_windmill_sails(k, Vector3(0.0, hub_y, tz - 2.65), 5.85, lod)
	return k


# 풍차 4날개 격자+천 돛 도우미 (앞 -Z 면에 고정)
static func _windmill_sails(k: MeshKit, hub: Vector3, blade_len: float, lod: int) -> void:
	# 주축 + 철제 허브 캡
	k.paint(RUST_IRON, 0.62, 0.55, 0.56)
	k.cyl(0.28, 0.78, hub + Vector3(0.0, 0.0, 0.15), "z", 10 if lod == 0 else 6)
	k.paint(WOOD_DARK, 0.82, 0.0, 0.52)
	k.cone(0.30, 0.12, 0.36, hub + Vector3(0.0, 0.0, -0.32), "z", 8 if lod == 0 else 6)

	for i: int in range(4):
		var ang: float = PI * 0.25 + float(i) * (PI * 0.5)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), hub + Vector3(0.0, 0.0, -0.10))
		# 주 날개 뼈대(stock)
		k.paint(WOOD_DARK, 0.82, 0.0, 0.52)
		k.box(Vector3(0.18, blade_len, 0.16), Vector3(0.0, blade_len * 0.5, 0.0), 0.0)
		# 날개 천(돛) — 바랜 린넨 베이지, 살짝 비튼 각도
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, 0.18), Vector3(0.54, blade_len * 0.56, 0.04))
		k.paint(WOOD_PLANK, 0.88, 0.0, 0.45)
		k.box(Vector3(0.96, blade_len * 0.76, 0.045), Vector3.ZERO, 0.0)
		if lod == 0:
			# 나무 격자 프레임 (가로 살 8개 + 세로 테두리 2개)
			k.paint(WOOD_AGED, 0.84, 0.0, 0.50)
			k.box(Vector3(0.06, blade_len * 0.78, 0.08), Vector3(0.48, 0.0, 0.02), 0.0)
			k.box(Vector3(0.06, blade_len * 0.78, 0.08), Vector3(-0.04, 0.0, 0.02), 0.0)
			for r: int in range(8):
				var ry: float = -blade_len * 0.38 + float(r) * (blade_len * 0.76 / 7.0)
				k.box(Vector3(1.04, 0.055, 0.085), Vector3(0.0, ry, 0.02), 0.0)
		k.xf = sk
		k.xf = bk


# ==============================================================================
# 5. greenhouse_a (유리 온실 두 동)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~4.4m
# ==============================================================================
static func _greenhouse_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var gw: float = 5.15
	var gd: float = 11.4
	var gz: float = 0.45
	var knee_h: float = 0.88
	var eave_h: float = 2.38
	var rise_h: float = 1.62
	var gxs: Array = [-3.65, 3.65]

	# 1) 농원 바닥 (자갈길 + 가장자리 풀밭)
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.54)
	k.box(Vector3(13.8, 0.04, 13.8), Vector3(0.0, base_y + 0.02, 0.0), 0.0)

	# 온실 유리 단면 프로필 (반시계: 무릎벽 위 -> 처마 -> 용마루)
	var hw: float = gw * 0.5
	var glass_prof: Array = [
		Vector2(-hw + 0.06, base_y + knee_h),
		Vector2(hw - 0.06, base_y + knee_h),
		Vector2(hw - 0.06, base_y + eave_h),
		Vector2(0.0, base_y + eave_h + rise_h),
		Vector2(-hw + 0.06, base_y + eave_h),
	]

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		for idx: int in range(2):
			var gx: float = float(gxs[idx])
			k.paint(BRICK_OLD, 0.86, 0.0, 0.58)
			k.box(Vector3(gw, knee_h, gd), Vector3(gx, base_y + knee_h * 0.5, gz), 0.0)
			if idx == 0:
				k.lit_glass()
				k._uv2.x = 0.5 + 0.22
			else:
				k.paint(Color("#1d322c"), 0.08, 0.0, 0.0)
			var gk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(gx, 0.0, gz))
			k.extrude(glass_prof, -gd * 0.5 + 0.06, gd * 0.5 - 0.06, 0.35)
			k.xf = gk
		return k

	# 2) 유리 온실 두 동 (낮은 벽돌 무릎벽 + 유리 본체 + 촘촘한 백색/철제 서까래 프레임 + 열린 지붕 환기창)
	var slope_len: float = sqrt(hw * hw + rise_h * rise_h)
	var slope_ang: float = atan2(rise_h, hw)
	for idx: int in range(2):
		var gx: float = float(gxs[idx])
		# 벽돌 무릎벽 + 상부 석재 턱
		k.paint(BRICK_OLD, 0.86, 0.0, 0.58)
		k.box(Vector3(gw, knee_h, gd), Vector3(gx, base_y + knee_h * 0.5, gz), 0.0)
		k.paint(STONE_WARM, 0.82, 0.0, 0.52)
		k.box(Vector3(gw + 0.12, 0.10, gd + 0.12), Vector3(gx, base_y + knee_h + 0.03, gz), 0.0)
		# 유리 본체 (왼쪽 동은 야간 육묘 보온등 점등, 은은한 황금빛)
		if idx == 0:
			k.paint(Color("#243e33"), 0.08, 0.0, 0.0)
			k._uv2.x = 0.5 + 0.11
		else:
			k.paint(Color("#1a2f29"), 0.08, 0.0, 0.0)
		var gk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(gx, 0.0, gz))
		k.extrude(glass_prof, -gd * 0.5 + 0.08, gd * 0.5 - 0.08, 0.35)
		k.xf = gk

		# 금속·백색 바랜 온실 골조 프레임 (처마 보, 용마루 보, 가로/경사 리브)
		k.paint(WOOD_PLANK, 0.72, 0.12, 0.42)
		k.box(Vector3(0.14, 0.14, gd + 0.08), Vector3(gx, base_y + eave_h + rise_h + 0.04, gz), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.12, 0.12, gd + 0.06), Vector3(gx + sx * (hw - 0.02), base_y + eave_h, gz), 0.0)
		var nbays: int = 9 if lod == 0 else 3
		for b: int in range(nbays):
			var bz_rib: float = gz - gd * 0.5 + 0.04 + float(b) * ((gd - 0.08) / float(nbays - 1))
			# 좌우 수직 프레임
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.08, eave_h - knee_h, 0.08), Vector3(gx + sx * (hw - 0.02), base_y + (knee_h + eave_h) * 0.5, bz_rib), 0.0)
				# 경사 지붕 서까래
				var rk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * slope_ang), Vector3(gx + sx * hw * 0.5, base_y + eave_h + rise_h * 0.5 + 0.02, bz_rib))
				k.box(Vector3(slope_len + 0.06, 0.08, 0.08), Vector3.ZERO, 0.0)
				k.xf = rk

		# 전면(-Z) 출입구 문틀 + 박공 유리 창살(LOD 0)
		var fz_g: float = gz - gd * 0.5
		if lod == 0:
			k.paint(WOOD_PLANK, 0.74, 0.12, 0.42)
			for sx: float in [-0.62, 0.62]:
				k.box(Vector3(0.10, 2.22, 0.12), Vector3(gx + sx, base_y + 1.11, fz_g - 0.02), 0.0)
			k.box(Vector3(1.36, 0.10, 0.12), Vector3(gx, base_y + 2.22, fz_g - 0.02), 0.0)
			k.paint(WOOD_AGED, 0.80, 0.0, 0.46)
			k.box(Vector3(1.12, 0.78, 0.08), Vector3(gx, base_y + 0.39, fz_g + 0.02), 0.0)
			# 앞·뒤 박공면 유리창 격자 살
			k.paint(WOOD_PLANK, 0.72, 0.12, 0.40)
			for end_z: float in [fz_g - 0.01, gz + gd * 0.5 + 0.01]:
				k.box(Vector3(gw - 0.10, 0.065, 0.07), Vector3(gx, base_y + eave_h, end_z), 0.0)
				k.box(Vector3(gw * 0.52, 0.06, 0.07), Vector3(gx, base_y + eave_h + rise_h * 0.48, end_z), 0.0)
				for mx: float in [-1.55, -0.62, 0.0, 0.62, 1.55]:
					var top_m: float = base_y + eave_h + rise_h * (1.0 - absf(mx) / hw)
					var bot_m: float = base_y + knee_h if (end_z > gz or absf(mx) > 0.7) else base_y + 2.22
					if top_m - bot_m > 0.25:
						k.box(Vector3(0.06, top_m - bot_m, 0.07), Vector3(gx + mx, (top_m + bot_m) * 0.5, end_z), 0.0)
			# 측면·지붕 중간 가로 창살 + 열어 둔 지붕 환기창 3개
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.06, 0.06, gd), Vector3(gx + sx * (hw - 0.01), base_y + (knee_h + eave_h) * 0.5, gz), 0.0)
				k.box(Vector3(0.06, 0.06, gd), Vector3(gx + sx * hw * 0.5, base_y + eave_h + rise_h * 0.5 + 0.04, gz), 0.0)
			for vz: float in [gz - 3.0, gz + 0.0, gz + 3.0]:
				var vk: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.18), Vector3(gx + 0.58, base_y + eave_h + rise_h - 0.16, vz))
				k.paint(WOOD_PLANK, 0.74, 0.12, 0.40)
				k.box(Vector3(1.05, 0.07, 1.55), Vector3.ZERO, 0.0)
				k.xf = vk

	# 3) 두 온실 사이 야외 모종 재배대, 화분, 빗물통, 뒤쪽 작은 난방 보일러 굴뚝
	if lod == 0:
		# 중앙 야외 목재 모종대 2개 + 녹색 묘목·테라코타 화분
		for tz_bed: float in [-2.6, 2.4]:
			k.paint(WOOD_AGED, 0.84, 0.0, 0.52)
			k.box(Vector3(1.25, 0.16, 3.2), Vector3(0.0, base_y + 0.78, tz_bed), 0.0)
			for lx: float in [-0.52, 0.52]:
				for lz: float in [-1.35, 1.35]:
					k.box(Vector3(0.09, 0.76, 0.09), Vector3(lx, base_y + 0.38, tz_bed + lz), 0.0)
			k.paint(SOIL_DARK, 0.96, 0.0, 0.62)
			k.box(Vector3(1.10, 0.10, 3.0), Vector3(0.0, base_y + 0.88, tz_bed), 0.0)
			for pi: int in range(4):
				var pz_p: float = tz_bed - 1.05 + float(pi) * 0.70
				k.paint(ROOF_CLAY, 0.82, 0.0, 0.48)
				k.cone(0.14, 0.18, 0.22, Vector3(-0.24, base_y + 1.02, pz_p), "y", 7)
				k.cone(0.14, 0.18, 0.22, Vector3(0.24, base_y + 1.02, pz_p), "y", 7)
				k.paint(LEAF_MID if pi % 2 == 0 else LEAF_WARM, 0.92, 0.0, 0.36)
				k.ball(0.20, Vector3(-0.24, base_y + 1.20, pz_p), 5)
				k.ball(0.20, Vector3(0.24, base_y + 1.20, pz_p), 5)
		# 앞쪽 나무 상자 더미 + 빗물 통
		k.paint(WOOD_PINE, 0.84, 0.0, 0.50)
		k.box(Vector3(0.72, 0.46, 0.54), Vector3(-0.35, base_y + 0.23, -5.85), 0.0)
		k.box(Vector3(0.68, 0.46, 0.52), Vector3(0.45, base_y + 0.23, -5.75), 0.0)
		k.box(Vector3(0.66, 0.44, 0.50), Vector3(0.05, base_y + 0.68, -5.80), 0.0)
		k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
		k.cyl(0.36, 0.92, Vector3(-0.62, base_y + 0.46, -4.45), "y", 8)
		# 뒤쪽 작은 온수 보일러 통 + 연통
		k.paint(BRICK_OLD, 0.88, 0.0, 0.60)
		k.box(Vector3(1.55, 1.45, 1.35), Vector3(0.0, base_y + 0.725, 5.75), 0.0)
		k.paint(RUST_IRON, 0.64, 0.55, 0.60)
		k.cyl(0.14, 3.2, Vector3(0.0, base_y + 2.85, 5.85), "y", 8)
		# 앞쪽 출입구 외등
		k.glow(Color("#ffe29a"), 0.75, true)
		k.ball(0.12, Vector3(-3.65, base_y + 2.42, gz - gd * 0.5 - 0.14), 6)
	return k


# ==============================================================================
# 6. watertower_a (철제 급수탑 20m)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 정확히 20.0m
# ==============================================================================
static func _watertower_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var tower_col := Color("#626d70")       # 바랜 청회 철제 탱크
	var tower_band := Color("#4c5659")
	var leg_col := Color("#545b5f")
	var tn: int = 18 if lod == 0 else (10 if lod == 1 else 7)

	# 1) 자갈 부지 + 4개 철제 다리 콘크리트 기초 + 중앙 배관실
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.56)
	k.box(Vector3(12.4, 0.05, 12.4), Vector3(0.0, base_y + 0.025, 0.0), 0.0)

	# 탱크·다리 높이 정밀 치수 (총 높이 = 20.00m)
	var leg_y0: float = base_y + 0.52       # 0.66
	var deck_y: float = 13.05               # 탱크 하단 발코니
	var tank_r: float = 3.45
	var tank_top_y: float = 17.15           # 원통 탱크 상단
	var roof_tip_y: float = 19.35           # 원뿔 지붕 꼭대기 (항공등 포함 20.00m)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		# 4개 경사 다리 + 중앙 수직 급수관
		k.paint(leg_col, 0.58, 0.55, 0.56)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.tube([Vector3(sx * 3.55, leg_y0, sz * 3.55), Vector3(sx * 2.38, deck_y, sz * 2.38)], 0.24, 4)
		k.cyl(0.62, deck_y - base_y, Vector3(0.0, (deck_y + base_y) * 0.5, 0.0), "y", 6)
		# 반구형 바닥 + 원통 탱크 + 원뿔 지붕 + 피니얼
		k.paint(tower_col, 0.56, 0.35, 0.54)
		k.lathe([
			[11.35, 0.62],
			[12.00, 2.35],
			[deck_y, tank_r],
			[tank_top_y, tank_r],
			[roof_tip_y, 0.22],
			[19.95, 0.06],
		], Vector3.ZERO, "y", tn, 0.5)
		return k

	# 콘크리트 기초 패드 4개 + 중앙 밸브 피트
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	var b_rad: float = 3.60
	var t_rad: float = 2.40
	var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c: Vector2 in corners:
		k.box(Vector3(1.15, 0.58, 1.15), Vector3(c.x * b_rad, base_y + 0.29, c.y * b_rad), 0.0)
	k.cyl(1.15, 0.62, Vector3(0.0, base_y + 0.31, 0.0), "y", 10 if lod == 0 else 6)

	# 2) 4개 경사 철제 다리 + 3단 수평 거더 + 4면 X자 대각 가새(트러스)
	k.paint(leg_col, 0.56, 0.62, 0.56)
	for c: Vector2 in corners:
		k.tube([Vector3(c.x * b_rad, leg_y0, c.y * b_rad), Vector3(c.x * t_rad, deck_y + 0.15, c.y * t_rad)], 0.22, 7 if lod == 0 else 5)
	var tiers: Array = [0.0, 0.34, 0.68, 1.0]
	for t_idx: int in range(tiers.size()):
		var t: float = float(tiers[t_idx])
		var ty: float = lerpf(leg_y0 + 0.35, deck_y - 0.15, t)
		var tr: float = lerpf(b_rad, t_rad, t)
		# 수평 테두리 빔 (t > 0)
		if t_idx > 0:
			for i: int in range(4):
				var ca: Vector2 = corners[i]
				var cb: Vector2 = corners[(i + 1) % 4]
				k.tube([Vector3(ca.x * tr, ty, ca.y * tr), Vector3(cb.x * tr, ty, cb.y * tr)], 0.11, 5)
		# 각 구간 X자 가새 (LOD 0 전용: LOD 1은 수평 거더만 남겨 25% 이하 확보)
		if t_idx < tiers.size() - 1 and lod == 0:
			var t_next: float = float(tiers[t_idx + 1])
			var ty2: float = lerpf(leg_y0 + 0.35, deck_y - 0.15, t_next)
			var tr2: float = lerpf(b_rad, t_rad, t_next)
			k.paint(RUST_IRON, 0.62, 0.58, 0.58)
			for i: int in range(4):
				var ca: Vector2 = corners[i]
				var cb: Vector2 = corners[(i + 1) % 4]
				k.tube([Vector3(ca.x * tr, ty, ca.y * tr), Vector3(cb.x * tr2, ty2, cb.y * tr2)], 0.048, 4)
				k.tube([Vector3(cb.x * tr, ty, cb.y * tr), Vector3(ca.x * tr2, ty2, ca.y * tr2)], 0.048, 4)
			k.paint(leg_col, 0.56, 0.62, 0.56)

	# 3) 중앙 두꺼운 동파 방지 급수관(Riser Pipe) + 플랜지 링
	k.paint(tower_band, 0.58, 0.52, 0.56)
	k.cyl(0.62, deck_y - base_y - 0.4, Vector3(0.0, base_y + 0.4 + (deck_y - base_y - 0.4) * 0.5, 0.0), "y", 10 if lod == 0 else 6)
	if lod == 0:
		k.paint(RUST_IRON, 0.62, 0.58, 0.58)
		for fy: float in [3.2, 6.2, 9.2, 11.4]:
			k.cyl(0.70, 0.12, Vector3(0.0, fy, 0.0), "y", 10)

	# 4) 반구형 하부 + 리벳 철판 원통 탱크 + 원뿔 지붕 + 상부 환기구와 항공등(20.00m)
	k.paint(tower_col, 0.54, 0.38, 0.54)
	k.lathe([
		[11.20, 0.62],
		[11.55, 1.85],
		[12.15, 2.90],
		[deck_y, tank_r],
		[tank_top_y, tank_r],
	], Vector3.ZERO, "y", tn, 0.7)
	# 탱크 가운데 어두운 도색 띠 + 상·하 리벳 보강 테두리
	k.paint(tower_band, 0.56, 0.38, 0.56)
	k.cyl(tank_r + 0.04, 0.95, Vector3(0.0, 15.15, 0.0), "y", tn)
	# 원뿔 강판 지붕 + 중앙 환기 갓 + 빨간 항공 장애등 (정확히 y = 20.00m)
	k.paint(CORR_DARK, 0.56, 0.35, 0.54)
	k.cone(tank_r + 0.24, 0.26, roof_tip_y - tank_top_y, Vector3(0.0, (tank_top_y + roof_tip_y) * 0.5, 0.0), "y", tn)
	k.paint(STEEL_DULL, 0.52, 0.62, 0.50)
	k.cyl(0.32, 0.38, Vector3(0.0, roof_tip_y + 0.16, 0.0), "y", 8)
	k.cyl(0.06, 0.42, Vector3(0.0, roof_tip_y + 0.44, 0.0), "y", 6)
	k.glow(Color("#ff4430"), 0.90, true)
	k.ball(0.14, Vector3(0.0, 19.86, 0.0), 6)

	# 5) 탱크 둘레 원형 점검 보행로(캣워크) + 안전 난간 + 경사 강철 사다리 (LOD 0)
	var cat_r: float = tank_r + 0.68
	k.paint(leg_col, 0.58, 0.60, 0.56)
	k.cyl(cat_r, 0.14, Vector3(0.0, deck_y + 0.04, 0.0), "y", tn)
	if lod == 0:
		# 원형 보행로 난간 (12분할 기둥 + 상단/중단 링)
		k.paint(RUST_IRON, 0.60, 0.58, 0.56)
		var rn: int = 12
		for i: int in range(rn):
			var a: float = TAU * float(i) / float(rn)
			var a2: float = TAU * float((i + 1) % rn) / float(rn)
			var px: float = cos(a) * (cat_r - 0.06)
			var pz: float = sin(a) * (cat_r - 0.06)
			k.cyl(0.032, 1.05, Vector3(px, deck_y + 0.58, pz), "y", 4)
			for rh: float in [0.55, 1.04]:
				k.tube([
					Vector3(px, deck_y + rh, pz),
					Vector3(cos(a2) * (cat_r - 0.06), deck_y + rh, sin(a2) * (cat_r - 0.06))
				], 0.028, 4)
			# 보행로 지지 브래킷
			k.tube([Vector3(cos(a) * (tank_r - 0.12), deck_y - 0.58, sin(a) * (tank_r - 0.12)), Vector3(px, deck_y, pz)], 0.042, 4)
		# 앞쪽 왼쪽 다리를 따라 오르는 강철 사다리 + 발코니에서 지붕까지 보조 사다리
		var la0 := Vector3(-b_rad - 0.15, leg_y0, -b_rad - 0.15)
		var la1 := Vector3(-t_rad - 0.35, deck_y + 0.05, -t_rad - 0.35)
		var l_side := Vector3(0.20, 0.0, -0.20)
		k.tube([la0 - l_side, la1 - l_side], 0.032, 4)
		k.tube([la0 + l_side, la1 + l_side], 0.032, 4)
		for st: int in range(1, 22):
			var lp: Vector3 = la0.lerp(la1, float(st) / 22.0)
			k.tube([lp - l_side, lp + l_side], 0.022, 4)
		# 탱크 옆면 수직 사다리
		for sx: float in [-0.20, 0.20]:
			k.cyl(0.03, tank_top_y - deck_y + 0.2, Vector3(sx, (tank_top_y + deck_y) * 0.5, -tank_r - 0.24), "y", 4)
		for st: int in range(8):
			k.box(Vector3(0.42, 0.035, 0.04), Vector3(0.0, deck_y + 0.45 + float(st) * 0.52, -tank_r - 0.24), 0.0)

	# 6) 지면 한쪽 작은 콘크리트 펌프실 + 경계 말뚝 (LOD 0/1)
	k.paint(STONE_FIELD, 0.86, 0.0, 0.58)
	k.box(Vector3(2.8, 2.35, 2.4), Vector3(-4.55, base_y + 1.175, 4.45), 0.0)
	k.paint(STONE_DARK, 0.86, 0.0, 0.58)
	k.box(Vector3(3.05, 0.18, 2.65), Vector3(-4.55, base_y + 2.42, 4.45), 0.0)
	if lod == 0:
		k.paint(RUST_IRON, 0.64, 0.55, 0.58)
		k.box(Vector3(0.88, 1.85, 0.08), Vector3(-4.55, base_y + 0.925, 3.23), 0.0)
		k.glow(Color("#ffe29c"), 0.72, true)
		k.ball(0.11, Vector3(-4.55, base_y + 2.08, 3.16), 6)
		# 부지 외곽 철제 울타리 기둥
		_wood_fence(k, Vector3(-6.2, base_y, -6.2), Vector3(-1.8, base_y, -6.2), 1.15, STEEL_DULL, false)
		_wood_fence(k, Vector3(1.8, base_y, -6.2), Vector3(6.2, base_y, -6.2), 1.15, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.2, base_y, -6.2), Vector3(6.2, base_y, 6.2), 1.15, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.2, base_y, 6.2), Vector3(-6.2, base_y, 6.2), 1.15, STEEL_DULL, false)
		_wood_fence(k, Vector3(-6.2, base_y, 6.2), Vector3(-6.2, base_y, -6.2), 1.15, STEEL_DULL, false)
	return k


# ==============================================================================
# 7. gasstation_a (1960 주유소, 글자는 도형)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~7.4m
# ==============================================================================
static func _gasstation_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var retro_cream := Color("#beb59e")     # 바랜 1960 크림 법랑벽
	var retro_teal := Color("#396362")      # 바랜 1960 청록 띠
	var retro_red := Color("#8a342a")       # 바랜 1960 주유소 빨강
	var bz: float = 3.25
	var bw: float = 11.4
	var bd: float = 5.2
	var bh: float = 3.65

	# 1) 낡은 아스팔트 주유 광장 + 보도 연석 + 뒤쪽 흙 가장자리
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(ASPHALT_OLD, 0.90, 0.0, 0.58)
	k.box(Vector3(14.4, 0.05, 13.6), Vector3(0.0, base_y + 0.025, -0.4), 0.0)
	# 중앙 콘크리트 주유기 섬(Island)
	var isl_z: float = -2.55
	k.paint(STONE_WARM, 0.84, 0.0, 0.54)
	k.box(Vector3(6.6, 0.22, 1.65), Vector3(0.6, base_y + 0.11, isl_z), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		# 본관 + 청록/적색 띠
		k.paint(retro_cream, 0.72, 0.0, 0.42)
		k.box(Vector3(bw, bh, bd), Vector3(0.0, base_y + bh * 0.5, bz), 0.0)
		k.paint(retro_teal, 0.64, 0.05, 0.42)
		k.box(Vector3(bw + 0.12, 0.55, bd + 0.12), Vector3(0.0, base_y + bh - 0.35, bz), 0.0)
		k.lit_glass()
		k.box(Vector3(4.2, 1.9, 0.12), Vector3(-2.6, base_y + 1.55, bz - bd * 0.5 - 0.03), 0.0)
		# 앞쪽 주유 캐노피 + 기둥 2개 + 주유기 2대
		k.paint(retro_cream, 0.70, 0.05, 0.42)
		k.box(Vector3(8.2, 0.45, 4.4), Vector3(0.6, base_y + 3.85, isl_z), 0.0)
		k.paint(retro_red, 0.64, 0.05, 0.42)
		k.box(Vector3(8.3, 0.22, 4.5), Vector3(0.6, base_y + 4.02, isl_z), 0.0)
		for px: float in [-1.8, 3.0]:
			k.paint(STEEL_DULL, 0.55, 0.55, 0.50)
			k.cyl(0.16, 3.6, Vector3(px, base_y + 2.0, isl_z), "y", 6)
		for px: float in [-0.7, 1.9]:
			k.paint(retro_red, 0.58, 0.10, 0.42)
			k.box(Vector3(0.68, 1.52, 0.52), Vector3(px, base_y + 0.98, isl_z), 0.0)
		# 세로 간판 탑(도형)
		k.paint(STEEL_DULL, 0.58, 0.55, 0.52)
		k.cyl(0.14, 6.4, Vector3(-5.6, base_y + 3.2, -5.2), "y", 6)
		k.paint(retro_red, 0.56, 0.05, 0.38)
		k.cyl(1.15, 0.28, Vector3(-5.6, base_y + 6.4, -5.2), "z", 8)
		return k

	# 2) 1960 주유소 사무실 + 정비소 1베이 본관 (z: 0.65 .. 5.85)
	k.paint(STONE_DARK, 0.88, 0.0, 0.58)
	k.box(Vector3(bw + 0.4, 0.22, bd + 0.5), Vector3(0.0, base_y + 0.11, bz), 0.0)
	var by0: float = base_y + 0.22
	k.paint(retro_cream, 0.72, 0.0, 0.42)
	k.box(Vector3(bw, bh, bd), Vector3(0.0, by0 + bh * 0.5, bz), 0.0)
	# 상부 파라펫 2색 1960 띠 (청록 + 바랜 법랑 빨강: rough 0.48로 법랑 도장면 유지)
	k.paint(retro_teal, 0.50, 0.08, 0.42)
	k.box(Vector3(bw + 0.16, 0.52, bd + 0.16), Vector3(0.0, by0 + bh - 0.32, bz), 0.0)
	k.paint(retro_red, 0.48, 0.08, 0.40)
	k.box(Vector3(bw + 0.22, 0.18, bd + 0.22), Vector3(0.0, by0 + bh - 0.02, bz), 0.0)
	# 평지붕 타르 방수 + 옥상 환기 유닛(LOD 0)
	k.paint(ASPHALT_OLD, 0.90, 0.0, 0.60)
	k.box(Vector3(bw - 0.4, 0.12, bd - 0.4), Vector3(0.0, by0 + bh + 0.04, bz), 0.0)
	if lod == 0:
		k.paint(STEEL_DULL, 0.56, 0.50, 0.54)
		k.box(Vector3(1.65, 0.78, 1.25), Vector3(2.8, by0 + bh + 0.42, bz + 0.6), 0.0)
		k.cyl(0.32, 0.26, Vector3(2.8, by0 + bh + 0.88, bz + 0.6), "y", 10)
		k.cyl(0.18, 0.85, Vector3(-3.6, by0 + bh + 0.45, bz + 1.4), "y", 8)
		k.cone(0.34, 0.05, 0.26, Vector3(-3.6, by0 + bh + 0.96, bz + 1.4), "y", 8)

	# 좌측 사무실 대형 쇼윈도 + 출입문 (야간 따뜻한 점등)
	var fz_b: float = bz - bd * 0.5
	k.paint(STEEL_DULL, 0.50, 0.60, 0.46)
	k.box(Vector3(4.85, 2.35, 0.18), Vector3(-2.75, by0 + 1.38, fz_b - 0.02), 0.0)
	k.lit_glass()
	k._uv2.x = 0.5 + 0.24
	k.box(Vector3(4.55, 1.98, 0.08), Vector3(-2.75, by0 + 1.48, fz_b - 0.09), 0.0)
	if lod == 0:
		# 쇼윈도 멀리온 + 출입문 + 측면 코너창
		k.paint(STEEL_GALV, 0.46, 0.65, 0.42)
		for mx: float in [-4.05, -2.55, -1.45]:
			k.box(Vector3(0.07, 2.02, 0.10), Vector3(mx, by0 + 1.48, fz_b - 0.11), 0.0)
		k.box(Vector3(4.60, 0.07, 0.10), Vector3(-2.75, by0 + 2.08, fz_b - 0.11), 0.0)
		# 좌측 측면 창
		k.lit_glass()
		k._uv2.x = 0.5 + 0.22
		k.box(Vector3(0.08, 1.85, 2.45), Vector3(-bw * 0.5 - 0.04, by0 + 1.45, bz - 0.6), 0.0)
	# 우측 정비소(Garage Bay) 섹셔널 셔터 문
	k.paint(Color("#2a2e32"), 0.86, 0.15, 0.56)
	k.box(Vector3(3.45, 2.85, 0.22), Vector3(2.95, by0 + 1.425, fz_b + 0.02), 0.0)
	k.paint(retro_cream.darkened(0.08), 0.70, 0.15, 0.46)
	for p: int in range(4):
		var py: float = by0 + 0.34 + float(p) * 0.68
		k.box(Vector3(3.25, 0.60, 0.10), Vector3(2.95, py, fz_b - 0.02), 0.0)
	if lod == 0:
		# 셔터 상단 작은 채광창 4칸
		k.lit_glass()
		for w_i: int in range(4):
			k.box(Vector3(0.58, 0.34, 0.06), Vector3(1.80 + float(w_i) * 0.76, by0 + 2.38, fz_b - 0.06), 0.0)

	# 3) 앞으로 뻗은 1960 경사 캔틸레버 캐노피 + V자 강관 기둥 + 하부 형광등
	var can_x: float = 0.55
	var can_y: float = by0 + 3.68
	var ck: Transform3D = k.xf
	# 1960년대 미드센추리 특유의 앞쪽이 살짝 들린 날렵한 경사 캐노피 (-Z가 높음 -> +X 회전)
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.065), Vector3(can_x, can_y, isl_z + 0.35))
	k.paint(retro_cream, 0.52, 0.05, 0.42)
	k.box(Vector3(8.6, 0.34, 5.15), Vector3.ZERO, 0.0)
	k.paint(retro_red, 0.48, 0.08, 0.40)
	k.box(Vector3(8.68, 0.18, 5.22), Vector3(0.0, 0.14, 0.0), 0.0)
	k.paint(retro_teal, 0.50, 0.08, 0.42)
	k.box(Vector3(8.66, 0.11, 5.20), Vector3(0.0, -0.06, 0.0), 0.0)
	# 캐노피 정면 도형 로고판 (순수 기하학: 마름모 + 수평 바 3줄 — 글자 없음!)
	k.paint(retro_cream, 0.52, 0.0, 0.36)
	k.box(Vector3(3.4, 0.64, 0.14), Vector3(0.0, 0.52, -2.50), 0.0)
	k.glow(Color("#ffda8a"), 0.65, true)
	k.box(Vector3(0.54, 0.44, 0.08), Vector3(-1.15, 0.52, -2.58), 0.0)
	k.paint(retro_red, 0.48, 0.0, 0.36)
	k.box(Vector3(1.85, 0.14, 0.08), Vector3(0.45, 0.62, -2.58), 0.0)
	k.paint(retro_teal, 0.50, 0.0, 0.36)
	k.box(Vector3(1.45, 0.12, 0.08), Vector3(0.25, 0.40, -2.58), 0.0)
	# 캐노피 아래 야간 형광등 띠 2줄 + 강철 보 리브(LOD 0)
	k.glow(Color("#fff2d4"), 0.88, true)
	k.box(Vector3(6.8, 0.06, 0.24), Vector3(0.0, -0.19, -0.85), 0.0)
	k.box(Vector3(6.8, 0.06, 0.24), Vector3(0.0, -0.19, 0.85), 0.0)
	if lod == 0:
		k.paint(STEEL_DULL, 0.54, 0.55, 0.48)
		for rx: float in [-3.4, -1.7, 0.0, 1.7, 3.4]:
			k.box(Vector3(0.10, 0.08, 4.85), Vector3(rx, -0.18, 0.0), 0.0)
	k.xf = ck
	# V자 1960 강관 기둥 2쌍
	k.paint(STEEL_GALV, 0.50, 0.62, 0.48)
	for px: float in [-2.05, 3.15]:
		k.tube([Vector3(px, base_y + 0.20, isl_z), Vector3(px - 0.38, can_y - 0.10, isl_z)], 0.11, 8 if lod == 0 else 5)
		k.tube([Vector3(px, base_y + 0.20, isl_z), Vector3(px + 0.38, can_y - 0.10, isl_z)], 0.11, 8 if lod == 0 else 5)

	# 4) 빈티지 1960 둥근 주유기 3대 (빨강·청록·빨강, 야간 계기판 발광 + 고무 호스)
	var pump_xs: Array = [-1.0, 0.6, 2.2] if lod == 0 else [-0.65, 1.75]
	for i: int in range(pump_xs.size()):
		var px: float = float(pump_xs[i])
		var p_col: Color = retro_red if i % 2 == 0 else retro_teal
		k.paint(p_col, 0.46, 0.12, 0.40)
		if lod == 1:
			k.box(Vector3(0.68, 1.56, 0.52), Vector3(px, base_y + 1.0, isl_z), 0.0)
			continue
		var pp: Array = MeshKit.body_profile(0.68, base_y + 0.22, base_y + 1.82, 0.18, 0.04, 5)
		var pk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(px, 0.0, isl_z))
		k.extrude(pp, -0.26, 0.26, 0.5)
		# 중앙 크림 계기판 + 야간 발광 눈금창 + 크롬 베젤
		k.paint(retro_cream, 0.50, 0.05, 0.34)
		k.box(Vector3(0.50, 0.54, 0.56), Vector3(0.0, base_y + 1.32, 0.0), 0.0)
		k.glow(Color("#ffefc4"), 0.72, true)
		k.box(Vector3(0.38, 0.30, 0.58), Vector3(0.0, base_y + 1.38, 0.0), 0.0)
		# 꼭대기 둥근 유리 글로브 장식 + 측면 고무 주유 호스 + 노즐(꺾임 반전 없이 완만한 곡선)
		k.glow(Color("#ffdf94"), 0.76, true)
		k.cyl(0.18, 0.10, Vector3(0.0, base_y + 1.98, 0.0), "z", 10)
		k.paint(Color("#202225"), 0.88, 0.0, 0.55)
		k.tube([
			Vector3(0.35, base_y + 1.48, 0.0),
			Vector3(0.49, base_y + 1.24, 0.05),
			Vector3(0.50, base_y + 0.94, 0.04),
			Vector3(0.42, base_y + 0.72, 0.02)
		], 0.028, 6)
		k.box(Vector3(0.09, 0.18, 0.09), Vector3(0.37, base_y + 1.10, 0.0), 0.0)
		k.xf = pk

	# 5) 길가 높은 1960 도형 간판 탑 (x = -5.65, z = -5.25, 높이 7.4m — 글자 없이 순수 기하학!)
	var sx_p: float = -5.65
	var sz_p: float = -5.25
	k.paint(STONE_DARK, 0.88, 0.0, 0.58)
	k.box(Vector3(1.15, 0.42, 0.85), Vector3(sx_p, base_y + 0.21, sz_p), 0.0)
	k.paint(STEEL_DULL, 0.54, 0.60, 0.50)
	for ox: float in [-0.26, 0.26]:
		k.cyl(0.09, 6.15, Vector3(sx_p + ox, base_y + 3.25, sz_p), "y", 8 if lod == 0 else 5)
	# 상부 원형 + 마름모 도형 엠블럼 간판 (법랑 도장 rough 0.48!)
	var sign_y: float = base_y + 6.15
	k.paint(retro_red, 0.48, 0.08, 0.38)
	k.cyl(1.15, 0.28, Vector3(sx_p, sign_y, sz_p), "z", 16 if lod == 0 else 7)
	k.glow(Color("#fff0cc"), 0.78, true)
	k.cyl(0.86, 0.32, Vector3(sx_p, sign_y, sz_p), "z", 16 if lod == 0 else 7)
	var dk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.25), Vector3(sx_p, sign_y, sz_p))
	k.paint(retro_teal, 0.48, 0.08, 0.36)
	k.box(Vector3(0.76, 0.76, 0.36), Vector3.ZERO, 0.0)
	k.xf = dk
	# 하단 도형 가격표 패널 (순수 색 막대 3줄)
	k.paint(retro_cream, 0.52, 0.05, 0.40)
	k.box(Vector3(1.55, 1.35, 0.20), Vector3(sx_p, base_y + 4.05, sz_p), 0.0)
	if lod == 0:
		for r: int in range(3):
			var bar_col: Color = retro_red if r == 0 else (retro_teal if r == 1 else WOOD_DARK)
			k.paint(bar_col, 0.48, 0.0, 0.38)
			k.box(Vector3(1.15, 0.16, 0.24), Vector3(sx_p, base_y + 4.42 - float(r) * 0.36, sz_p), 0.0)
		# 주유섬 양끝 U자형 보호 볼라드 4개 (안전 황토색, 수직 원통+상부 가로봉으로 면 뒤집힘 없음)
		k.paint(Color("#a88430"), 0.50, 0.35, 0.46)
		for bx_u: float in [-2.55, 3.75]:
			var dx_u: float = -0.32 if bx_u < 0 else 0.32
			for bz_u: float in [-0.52, 0.52]:
				k.cyl(0.055, 0.84, Vector3(bx_u, base_y + 0.64, isl_z + bz_u), "y", 6)
				k.cyl(0.055, 0.84, Vector3(bx_u + dx_u, base_y + 0.64, isl_z + bz_u), "y", 6)
				k.cyl(0.055, 0.40, Vector3(bx_u + dx_u * 0.5, base_y + 1.05, isl_z + bz_u), "x", 6)
		# 정비소 앞 쌓아둔 낡은 타이어 4개 + 오일 드럼통 3개 + 공기주입기 + 1960 공중전화 부스
		k.paint(Color("#232527"), 0.90, 0.0, 0.62)
		for ti: int in range(4):
			k.cyl(0.34, 0.22, Vector3(5.95, base_y + 0.11 + float(ti) * 0.22, 0.15), "y", 12)
		for dr: Array in [[5.95, -0.78, retro_teal], [5.28, -0.88, retro_red], [5.68, -1.48, STEEL_DULL]]:
			k.paint(dr[2], 0.50, 0.35, 0.48)
			k.cyl(0.28, 0.88, Vector3(float(dr[0]), base_y + 0.44, float(dr[1])), "y", 10)
			k.paint(RUST_IRON, 0.62, 0.55, 0.56)
			k.cyl(0.295, 0.05, Vector3(float(dr[0]), base_y + 0.30, float(dr[1])), "y", 10)
			k.cyl(0.295, 0.05, Vector3(float(dr[0]), base_y + 0.60, float(dr[1])), "y", 10)
		# 공기·물 주입기 스탠드 (우측 앞)
		k.paint(retro_teal, 0.48, 0.30, 0.44)
		k.cyl(0.14, 1.45, Vector3(5.75, base_y + 0.725, -4.65), "y", 10)
		k.cyl(0.24, 0.16, Vector3(5.75, base_y + 1.52, -4.65), "z", 10)
		k.paint(Color("#202224"), 0.88, 0.0, 0.58)
		k.tube([Vector3(5.75, base_y + 1.32, -4.65), Vector3(6.02, base_y + 0.92, -4.60), Vector3(5.85, base_y + 0.55, -4.70)], 0.028, 5)
		# 1960 복고 유리·적색 공중전화 부스 (좌측 본관 앞)
		var pbx: float = -6.05
		var pbz: float = 0.05
		k.paint(retro_red, 0.48, 0.25, 0.42)
		k.box(Vector3(1.05, 0.18, 1.05), Vector3(pbx, base_y + 0.09, pbz), 0.0)
		k.box(Vector3(1.08, 0.24, 1.08), Vector3(pbx, base_y + 2.28, pbz), 0.0)
		for cx_p: float in [-0.46, 0.46]:
			for cz_p: float in [-0.46, 0.46]:
				k.box(Vector3(0.10, 2.15, 0.10), Vector3(pbx + cx_p, base_y + 1.15, pbz + cz_p), 0.0)
		k.lit_glass()
		k._uv2.x = 0.5 + 0.22
		k.box(Vector3(0.86, 1.85, 0.86), Vector3(pbx, base_y + 1.15, pbz), 0.0)
		# 오일 캔 진열대 (사무실 창 앞)
		k.paint(STEEL_DULL, 0.54, 0.55, 0.50)
		k.box(Vector3(1.25, 1.15, 0.42), Vector3(-4.2, base_y + 0.78, 0.15), 0.0)
		for ci: int in range(4):
			k.paint(retro_red if ci % 2 == 0 else Color("#a88430"), 0.50, 0.30, 0.42)
			k.cyl(0.09, 0.24, Vector3(-4.58 + float(ci) * 0.25, base_y + 1.48, 0.15), "y", 8)
		# 주유섬 끝 휴지통
		k.paint(STEEL_DULL, 0.58, 0.55, 0.52)
		k.box(Vector3(0.46, 0.82, 0.46), Vector3(-2.15, base_y + 0.63, isl_z), 0.0)
	return k


# ==============================================================================
# 8. chapel_a (시골 예배당과 작은 묘지)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~13.8m
# ==============================================================================
static func _chapel_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var cx: float = -2.35
	var cz: float = -0.05
	var cw: float = 6.3
	var cd: float = 10.0
	var wall_h: float = 4.35
	var roof_y: float = base_y + 0.36 + wall_h    # 4.85
	var wy0: float = base_y + 0.36

	# 1) 이끼 낀 풀밭 언덕 + 돌길 진입로
	k.paint(GRASS_MOSS, 0.94, 0.0, 0.48)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.58)
	k.box(Vector3(2.2, 0.04, 4.2), Vector3(cx, base_y + 0.02, -5.5), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(STONE_FIELD, 0.88, 0.0, 0.60)
		k.box(Vector3(cw, wall_h + 0.36, cd), Vector3(cx, base_y + (wall_h + 0.36) * 0.5, cz), 0.0)
		_gable_roof(k, cx, cz, cw, cd, roof_y, 2.85, ROOF_SLATE, STONE_FIELD, WOOD_DARK, "z", 0.32, 0.0, 0.56)
		# 앞쪽 종탑과 뾰족한 첨탑
		var tz_s: float = cz - cd * 0.5 + 1.35
		k.paint(WOOD_PLANK, 0.82, 0.0, 0.46)
		k.box(Vector3(2.0, 3.2, 2.0), Vector3(cx, roof_y + 2.8, tz_s), 0.0)
		k.paint(ROOF_SLATE, 0.80, 0.0, 0.54)
		k.cone(1.25, 0.06, 4.4, Vector3(cx, roof_y + 6.6, tz_s), "y", 4)
		# 오른쪽 묘지 돌담 + 대표 비석 4개 + 측백나무
		k.paint(STONE_DARK, 0.90, 0.0, 0.62)
		k.box(Vector3(4.6, 0.72, 0.35), Vector3(4.4, base_y + 0.36, -3.4), 0.0)
		for gi: int in range(4):
			k.paint(STONE_WARM, 0.88, 0.0, 0.60)
			k.box(Vector3(0.55, 1.05, 0.22), Vector3(3.1 + float(gi % 2) * 2.1, base_y + 0.52, -1.2 + float(gi / 2) * 2.8), 0.0)
		k.paint(LEAF_DARK, 0.92, 0.0, 0.42)
		k.cone(1.15, 0.14, 5.2, Vector3(5.3, base_y + 3.2, 4.6), "y", 6)
		return k

	# 2) 석조 시골 예배당 본채 + 측면 부벽(버트레스) + 가파른 슬레이트 박공지붕 + 뒤쪽 앱스(성가대실)
	k.paint(STONE_DARK, 0.90, 0.0, 0.62)
	k.box(Vector3(cw + 0.26, 0.36, cd + 0.26), Vector3(cx, base_y + 0.18, cz), 0.0)
	k.paint(STONE_FIELD, 0.88, 0.0, 0.60)
	k.box(Vector3(cw, wall_h, cd), Vector3(cx, wy0 + wall_h * 0.5, cz), 0.0)
	# 뒤쪽 작은 반팔각 제단 돌출부(Apse) + 측면 돌 부벽 4쌍 (LOD 0 전용으로 LOD 1 25% 이하 확보)
	if lod == 0:
		k.cyl(2.15, wall_h * 0.82, Vector3(cx, wy0 + wall_h * 0.41, cz + cd * 0.5 + 0.45), "y", 6)
		k.paint(ROOF_SLATE, 0.82, 0.0, 0.56)
		k.cone(2.35, 0.08, 1.85, Vector3(cx, wy0 + wall_h * 0.82 + 0.925, cz + cd * 0.5 + 0.45), "y", 6)
		k.paint(STONE_WARM, 0.88, 0.0, 0.60)
		for i: int in range(4):
			var bz_b: float = cz - 3.9 + float(i) * 2.6
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.42, wall_h * 0.84, 0.46), Vector3(cx + sx * (cw * 0.5 + 0.18), wy0 + wall_h * 0.42, bz_b), 0.0)
				k.box(Vector3(0.56, wall_h * 0.35, 0.52), Vector3(cx + sx * (cw * 0.5 + 0.24), wy0 + wall_h * 0.175, bz_b), 0.0)

	# 가파른 슬레이트 박공지붕
	_gable_roof(k, cx, cz, cw, cd, roof_y, 2.95, ROOF_SLATE, STONE_FIELD, WOOD_DARK, "z", 0.38, 0.0, 0.56)

	# 3) 전면 돌 현관 포치 + 아치형 나무 쌍여닫이 문 + 원형 장미창 + 측면 아치 스테인드글라스 창
	var fz_c: float = cz - cd * 0.5
	k.paint(STONE_FIELD, 0.88, 0.0, 0.60)
	k.box(Vector3(2.85, 2.75, 1.45), Vector3(cx, wy0 + 1.375, fz_c - 0.68), 0.0)
	_gable_roof(k, cx, fz_c - 0.68, 2.85, 1.45, wy0 + 2.75, 1.25, ROOF_SLATE, STONE_FIELD, WOOD_DARK, "z", 0.22, 0.0, 0.56)
	# 아치 나무 문 + 돌 계단 2단 + 문 위 외등
	k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
	if lod == 0:
		var dp: Array = MeshKit.arch_profile(1.48, 0.0, 1.55, 2.28, 8)
		var dpk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(cx, wy0, fz_c - 1.42))
		k.extrude(dp, -0.08, 0.12, 0.4)
		k.xf = dpk
	else:
		k.box(Vector3(1.44, 2.15, 0.12), Vector3(cx, wy0 + 1.075, fz_c - 1.42), 0.0)
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	k.box(Vector3(2.2, 0.20, 0.72), Vector3(cx, base_y + 0.10, fz_c - 1.68), 0.0)
	k.glow(Color("#ffdf94"), 0.80, true)
	k.ball(0.12, Vector3(cx, wy0 + 2.52, fz_c - 1.52), 6)

	# 전면 박공 원형 창(Oculus / Rose Window) — 야간 따뜻한 빛
	var rose_y: float = roof_y + 0.92
	k.paint(STONE_WARM, 0.84, 0.0, 0.54)
	k.cyl(0.82, 0.22, Vector3(cx, rose_y, fz_c - 0.02), "z", 12 if lod == 0 else 7)
	k.lit_glass()
	k._uv2.x = 0.5 + 0.28
	k.cyl(0.64, 0.26, Vector3(cx, rose_y, fz_c - 0.04), "z", 12 if lod == 0 else 7)
	if lod == 0:
		k.paint(WOOD_DARK, 0.80, 0.0, 0.48)
		k.box(Vector3(1.24, 0.08, 0.30), Vector3(cx, rose_y, fz_c - 0.04), 0.0)
		k.box(Vector3(0.08, 1.24, 0.30), Vector3(cx, rose_y, fz_c - 0.04), 0.0)

	# 측면 아치형 예배당 창문 3쌍 (LOD 1은 경량 사각 발광창으로 25% 이하 유지)
	for i: int in range(3):
		var wz_c: float = cz - 2.6 + float(i) * 2.6
		for sx: float in [-1.0, 1.0]:
			if lod == 1:
				k.lit_glass()
				k._uv2.x = 0.5 + 0.28
				k.box(Vector3(0.08, 1.95, 0.86), Vector3(cx + sx * (cw * 0.5 + 0.04), wy0 + 2.15, wz_c), 0.0)
				continue
			var rot_w: float = PI * 0.5 if sx < 0.0 else -PI * 0.5
			var wk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_w), Vector3(cx + sx * (cw * 0.5), wy0 + 1.15, wz_c))
			k.paint(STONE_WARM, 0.84, 0.0, 0.54)
			var op: Array = MeshKit.arch_profile(1.06, 0.0, 1.65, 2.25, 8)
			k.extrude(op, -0.14, 0.08, 0.4)
			k.lit_glass()
			k._uv2.x = 0.5 + 0.28
			var ip: Array = MeshKit.arch_profile(0.80, 0.08, 1.62, 2.08, 8)
			k.extrude(ip, -0.16, 0.04, 0.4)
			k.paint(WOOD_DARK, 0.80, 0.0, 0.48)
			k.box(Vector3(0.05, 1.95, 0.05), Vector3(0.0, 1.05, -0.17), 0.0)
			k.box(Vector3(0.78, 0.05, 0.05), Vector3(0.0, 1.15, -0.17), 0.0)
			k.box(Vector3(1.18, 0.14, 0.26), Vector3(0.0, -0.02, -0.08), 0.0)
			k.xf = wk

	# 4) 지붕 앞쪽 흰 회벽 종탑(Steeple) + 개방 종실(청동 종) + 날렵한 첨탑 + 철제 십자가 (총 높이 ~13.8m)
	var st_z: float = cz - cd * 0.5 + 1.55
	var st_y0: float = roof_y + 1.35
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
	k.box(Vector3(2.15, 2.35, 2.15), Vector3(cx, st_y0 + 1.175, st_z), 0.0)
	var bel_y: float = st_y0 + 2.35
	# 종실 4개 모서리 기둥 + 가운데 매달린 청동 종(LOD 0 전용으로 LOD 1 25% 이하 여유 확보)
	for sx: float in [-0.78, 0.78]:
		for sz: float in [-0.78, 0.78]:
			k.box(Vector3(0.24, 1.45, 0.24), Vector3(cx + sx, bel_y + 0.725, st_z + sz), 0.0)
	if lod == 0:
		k.paint(Color("#7c6838"), 0.46, 0.72, 0.44)
		k.cone(0.38, 0.14, 0.62, Vector3(cx, bel_y + 0.78, st_z), "y", 8)
	# 종실 처마 + 뾰족한 8각 슬레이트 첨탑 + 꼭대기 십자가
	var sp_y: float = bel_y + 1.45
	k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
	k.box(Vector3(2.32, 0.22, 2.32), Vector3(cx, sp_y + 0.11, st_z), 0.0)
	k.paint(ROOF_SLATE, 0.80, 0.0, 0.54)
	k.cone(1.18, 0.06, 4.15, Vector3(cx, sp_y + 0.22 + 2.075, st_z), "y", 8 if lod == 0 else 4)
	# 꼭대기 소박한 철제 십자가
	k.paint(RUST_IRON, 0.60, 0.58, 0.52)
	k.box(Vector3(0.08, 1.05, 0.08), Vector3(cx, sp_y + 4.82, st_z), 0.0)
	k.box(Vector3(0.64, 0.08, 0.08), Vector3(cx, sp_y + 5.02, st_z), 0.0)

	# 5) 오른쪽 작은 시골 묘지 (낮은 이끼 돌담 + 다양한 비석 10기 + 측백나무 2그루)
	var gy_x0: float = 2.05
	var gy_x1: float = 6.95
	var gy_z0: float = -3.85
	var gy_z1: float = 6.15
	# 낮은 자연석 돌담 (앞쪽 작은 입구 비워둠)
	k.paint(STONE_DARK, 0.90, 0.0, 0.62)
	k.box(Vector3(1.5, 0.78, 0.34), Vector3(gy_x0 + 0.75, base_y + 0.39, gy_z0), 0.0)
	k.box(Vector3(1.7, 0.78, 0.34), Vector3(gy_x1 - 0.85, base_y + 0.39, gy_z0), 0.0)
	k.box(Vector3(0.34, 0.78, gy_z1 - gy_z0), Vector3(gy_x1, base_y + 0.39, (gy_z0 + gy_z1) * 0.5), 0.0)
	k.box(Vector3(gy_x1 - gy_x0, 0.78, 0.34), Vector3((gy_x0 + gy_x1) * 0.5, base_y + 0.39, gy_z1), 0.0)
	# 입구 돌 기둥 2개 + 철제 묘지 아치문(LOD 0)
	for gx_p: float in [gy_x0 + 1.55, gy_x1 - 1.75]:
		k.paint(STONE_WARM, 0.88, 0.0, 0.58)
		k.box(Vector3(0.42, 1.15, 0.42), Vector3(gx_p, base_y + 0.575, gy_z0), 0.0)
	if lod == 0:
		var gate_mid: float = (gy_x0 + 1.55 + gy_x1 - 1.75) * 0.5
		k.paint(RUST_IRON, 0.62, 0.58, 0.56)
		k.box(Vector3(1.55, 0.06, 0.06), Vector3(gate_mid, base_y + 0.92, gy_z0), 0.0)
		k.box(Vector3(1.55, 0.06, 0.06), Vector3(gate_mid, base_y + 0.28, gy_z0), 0.0)
		for gi_b: int in range(6):
			k.box(Vector3(0.04, 0.95, 0.04), Vector3(gate_mid - 0.65 + float(gi_b) * 0.26, base_y + 0.55, gy_z0), 0.0)
		# 묘지 돌 벤치 + 묘지 주변 작은 꽃덤불
		k.paint(STONE_WARM, 0.88, 0.0, 0.58)
		k.box(Vector3(1.35, 0.12, 0.44), Vector3(5.65, base_y + 0.46, 3.35), 0.0)
		for bx_s: float in [5.15, 6.15]:
			k.box(Vector3(0.18, 0.42, 0.36), Vector3(bx_s, base_y + 0.21, 3.35), 0.0)
		k.paint(LEAF_MID, 0.92, 0.0, 0.40)
		k.ball(0.45, Vector3(2.45, base_y + 0.35, 5.45), 6, Vector3(1.2, 0.78, 1.1))
		k.ball(0.38, Vector3(-5.95, base_y + 0.32, -4.45), 6, Vector3(1.1, 0.80, 1.1))

	# 비석들 (둥근 비석, 십자가 비석, 작은 오벨리스크 — 세월감 있게 살짝씩 기울임)
	var graves: Array = [
		[2.95, -2.1, 0, 0.05], [4.35, -2.2, 1, -0.06], [5.85, -2.0, 0, 0.03],
		[3.05, -0.1, 1, -0.04], [4.55, 0.1, 2, 0.02], [5.95, -0.2, 0, 0.07],
		[2.95, 2.0, 0, -0.05], [4.45, 2.2, 0, 0.04], [5.85, 1.9, 1, -0.03],
		[3.35, 4.1, 0, 0.06],
	]
	var g_count: int = graves.size() if lod == 0 else 4
	for i: int in range(g_count):
		var g: Array = graves[i]
		var gx: float = float(g[0])
		var gz: float = float(g[1])
		var gtype: int = int(g[2])
		var tilt: float = float(g[3])
		var gk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(gx, base_y, gz))
		k.paint(STONE_WARM if i % 2 == 0 else STONE_FIELD, 0.88, 0.0, 0.62)
		k.box(Vector3(0.72, 0.16, 0.36), Vector3(0.0, 0.08, 0.0), 0.0)
		if gtype == 0:
			k.box(Vector3(0.56, 0.72, 0.16), Vector3(0.0, 0.50, 0.0), 0.0)
			if lod == 0:
				k.cyl(0.28, 0.16, Vector3(0.0, 0.86, 0.0), "z", 8)
		elif gtype == 1:
			k.box(Vector3(0.18, 1.05, 0.16), Vector3(0.0, 0.68, 0.0), 0.0)
			k.box(Vector3(0.62, 0.16, 0.16), Vector3(0.0, 0.92, 0.0), 0.0)
		else:
			k.box(Vector3(0.52, 0.42, 0.52), Vector3(0.0, 0.36, 0.0), 0.0)
			k.cone(0.22, 0.05, 1.25, Vector3(0.0, 1.18, 0.0), "y", 4)
		k.xf = gk

	# 묘지 뒤쪽 짙은 측백나무 2그루 (시골 교회 묘지 특유의 실루엣)
	for ct: Array in [[5.45, 4.75, 5.4, 1.05], [3.65, 5.35, 4.2, 0.88]]:
		var tx: float = float(ct[0])
		var tz_t: float = float(ct[1])
		var th: float = float(ct[2])
		var tr: float = float(ct[3])
		k.paint(WOOD_DARK, 0.88, 0.0, 0.58)
		k.cyl(0.14, 1.1, Vector3(tx, base_y + 0.55, tz_t), "y", 6)
		k.paint(LEAF_DARK, 0.92, 0.0, 0.42)
		k.cone(tr, 0.10, th * 0.82, Vector3(tx, base_y + 0.9 + th * 0.41, tz_t), "y", 8 if lod == 0 else 5)
	return k


# ==============================================================================
# 9. camp_a (야영장: 천막 셋, 모닥불 자리, 자동차 하나)
#    터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~6.2m
# ==============================================================================
static func _camp_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var tent_olive := Color("#566341")      # 바랜 국방 올리브 캔버스
	var tent_ochre := Color("#997b3f")      # 바랜 황토 캔버스
	var tent_rust := Color("#824834")       # 바랜 적갈 캔버스
	var car_col := Color("#435a68")         # 바랜 슬레이트 블루 왜건

	# 1) 숲속 야영지 풀밭 + 중앙 모닥불 흙터 + 좌측 앞 자갈 주차 자리
	k.paint(GRASS_MOSS, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(DIRT_PATH, 0.95, 0.0, 0.58)
	k.cyl(3.3, 0.04, Vector3(0.5, base_y + 0.02, 0.2), "y", 12 if lod == 0 else 7)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.56)
	k.box(Vector3(4.6, 0.05, 5.4), Vector3(-4.1, base_y + 0.025, -4.1), 0.0)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		# 천막 셋
		_aframe_tent(k, Vector3(-4.1, base_y, 2.5), 0.55, 2.5, 3.2, 1.85, tent_olive, lod)
		_dome_tent(k, Vector3(0.8, base_y, 4.4), 0.0, 1.55, 1.65, tent_ochre, lod)
		_aframe_tent(k, Vector3(4.8, base_y, 1.2), -0.85, 2.1, 2.7, 1.55, tent_rust, lod)
		# 모닥불 자리
		k.paint(STONE_DARK, 0.90, 0.0, 0.62)
		k.cyl(0.82, 0.24, Vector3(0.5, base_y + 0.12, 0.1), "y", 7)
		k.glow(Color("#ff7b24"), 0.90, true)
		k.cone(0.35, 0.05, 0.65, Vector3(0.5, base_y + 0.45, 0.1), "y", 5)
		# 자동차 덩어리 + 나무 2그루
		k.paint(car_col, 0.58, 0.25, 0.46)
		k.box(Vector3(1.85, 1.45, 4.2), Vector3(-4.1, base_y + 0.88, -4.1), 0.0)
		_pine_tree(k, Vector3(-5.8, base_y, 5.5), 5.8, 1.9, lod)
		_pine_tree(k, Vector3(5.6, base_y, 5.2), 5.0, 1.7, lod)
		return k

	# 2) 천막 셋 (A자 리지 텐트 2동 + 둥근 돔 텐트 1동, 모닥불을 둘러싸는 배치)
	_aframe_tent(k, Vector3(-4.1, base_y, 2.5), 0.55, 2.5, 3.2, 1.85, tent_olive, lod)
	_dome_tent(k, Vector3(0.8, base_y, 4.4), -0.10, 1.62, 1.72, tent_ochre, lod)
	_aframe_tent(k, Vector3(4.8, base_y, 1.2), -0.85, 2.1, 2.7, 1.55, tent_rust, lod)

	# 3) 중앙 모닥불 자리 (돌 화덕 10개 + 엇갈린 장작 + 타오르는 불꽃·잉걸불 + 삼각 주전자 걸이 + 통나무 의자 2개)
	var fx: float = 0.55
	var fz: float = 0.15
	k.paint(Color("#2a241f"), 0.96, 0.0, 0.70)
	k.cyl(0.68, 0.08, Vector3(fx, base_y + 0.04, fz), "y", 10 if lod == 0 else 6)
	var n_stones: int = 10 if lod == 0 else 0
	for i: int in range(n_stones):
		var a: float = TAU * float(i) / float(n_stones)
		k.paint(STONE_FIELD if i % 2 == 0 else STONE_DARK, 0.90, 0.0, 0.62)
		k.ball(0.20, Vector3(fx + cos(a) * 0.72, base_y + 0.14, fz + sin(a) * 0.72), 6, Vector3(1.25, 0.72, 1.10))
	if lod == 1:
		k.paint(STONE_DARK, 0.90, 0.0, 0.62)
		k.cyl(0.84, 0.24, Vector3(fx, base_y + 0.12, fz), "y", 7)
	# 엇갈려 쌓은 장작 4개
	k.paint(WOOD_DARK, 0.90, 0.0, 0.66)
	for i: int in range(4 if lod == 0 else 2):
		var a: float = float(i) * (PI * 0.5) + 0.35
		k.tube([
			Vector3(fx + cos(a) * 0.52, base_y + 0.10, fz + sin(a) * 0.52),
			Vector3(fx - cos(a) * 0.25, base_y + 0.44, fz - sin(a) * 0.25)
		], 0.07, 5)
	# 따뜻한 불꽃·잉걸불 (야간에 활활 빛나는 캠프파이어 포인트!)
	k.glow(Color("#ff6218"), 0.92, true)
	k.ball(0.32, Vector3(fx, base_y + 0.24, fz), 6, Vector3(1.1, 0.65, 1.1))
	k.glow(Color("#ffaa28"), 0.95, true)
	k.cone(0.24, 0.04, 0.68, Vector3(fx, base_y + 0.56, fz), "y", 6)
	if lod == 0:
		k.glow(Color("#ffd95c"), 0.90, true)
		k.cone(0.14, 0.03, 0.46, Vector3(fx + 0.09, base_y + 0.46, fz - 0.06), "y", 5)
		# 모닥불 위 삼각 나무 걸이와 검은 무쇠 냄비
		k.paint(WOOD_DARK, 0.86, 0.0, 0.58)
		for i: int in range(3):
			var a: float = TAU * float(i) / 3.0 + 0.4
			k.tube([Vector3(fx + cos(a) * 0.82, base_y, fz + sin(a) * 0.82), Vector3(fx, base_y + 1.48, fz)], 0.032, 5)
		k.paint(Color("#25272a"), 0.62, 0.65, 0.62)
		k.cyl(0.018, 0.58, Vector3(fx, base_y + 1.18, fz), "y", 5)
		k.ball(0.20, Vector3(fx, base_y + 0.82, fz), 8, Vector3(1.0, 0.82, 1.0))
		# 쪼개 놓은 장작더미 + 나무 그루터기 + 야영장 나무 이정표
		k.paint(WOOD_AGED, 0.88, 0.0, 0.58)
		k.cyl(0.26, 0.46, Vector3(-1.85, base_y + 0.23, 3.85), "y", 8)
		for lg: int in range(6):
			var row_l: int = lg / 3
			var col_l: int = lg % 3
			k.cyl(0.09, 0.58, Vector3(-2.65 + float(col_l) * 0.20 + float(row_l) * 0.08, base_y + 0.10 + float(row_l) * 0.16, 4.15), "z", 6)
		# 입구 나무 안내판(글자 없이 화살표 도형)
		k.paint(WOOD_DARK, 0.86, 0.0, 0.56)
		k.cyl(0.08, 1.85, Vector3(1.45, base_y + 0.925, -5.85), "y", 6)
		k.paint(WOOD_PINE, 0.84, 0.0, 0.50)
		k.box(Vector3(1.15, 0.34, 0.08), Vector3(1.45, base_y + 1.55, -5.85), 0.0)
		k.box(Vector3(0.88, 0.26, 0.08), Vector3(1.62, base_y + 1.18, -5.85), 0.0)
		# 접이식 캠핑 의자 2개 (모닥불 옆)
		for ch: Array in [[2.35, -0.35, -1.1], [1.95, 1.85, -2.1]]:
			var ck_c: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, float(ch[2])), Vector3(float(ch[0]), base_y, float(ch[1])))
			k.paint(STEEL_DULL, 0.56, 0.58, 0.50)
			for sx_c: float in [-0.26, 0.26]:
				k.tube([Vector3(sx_c, 0.0, -0.24), Vector3(sx_c, 0.45, 0.24)], 0.022, 4)
				k.tube([Vector3(sx_c, 0.0, 0.24), Vector3(sx_c, 0.85, -0.22)], 0.022, 4)
			k.paint(tent_olive, 0.94, 0.0, 0.44)
			k.box(Vector3(0.54, 0.05, 0.46), Vector3(0.0, 0.44, 0.02), 0.0)
			k.box(Vector3(0.54, 0.40, 0.05), Vector3(0.0, 0.68, -0.20), 0.0)
			k.xf = ck_c

	# 모닥불 옆 통나무 걸상 2개 + 나무 피크닉 테이블 1개
	k.paint(WOOD_AGED, 0.86, 0.0, 0.58)
	k.cyl(0.24, 2.05, Vector3(fx + 0.2, base_y + 0.24, fz - 1.95), "x", 8 if lod == 0 else 5)
	k.cyl(0.24, 1.95, Vector3(fx - 1.95, base_y + 0.24, fz + 0.2), "z", 8 if lod == 0 else 5)
	# 우측 앞 나무 피크닉 테이블 (x = 4.2, z = -3.4)
	var ptx: float = 4.25
	var ptz: float = -3.45
	k.paint(WOOD_PINE, 0.84, 0.0, 0.52)
	k.box(Vector3(1.95, 0.10, 0.95), Vector3(ptx, base_y + 0.78, ptz), 0.0)
	for sz: float in [-0.76, 0.76]:
		k.box(Vector3(1.95, 0.08, 0.34), Vector3(ptx, base_y + 0.44, ptz + sz), 0.0)
	if lod == 0:
		k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
		for sx: float in [-0.68, 0.68]:
			k.tube([Vector3(ptx + sx, base_y, ptz - 0.68), Vector3(ptx + sx, base_y + 0.76, ptz + 0.38)], 0.05, 4)
			k.tube([Vector3(ptx + sx, base_y, ptz + 0.68), Vector3(ptx + sx, base_y + 0.76, ptz - 0.38)], 0.05, 4)
		# 테이블 위 캠핑 랜턴 + 보온병
		k.glow(Color("#ffe290"), 0.80, true)
		k.cyl(0.08, 0.22, Vector3(ptx - 0.35, base_y + 0.95, ptz), "y", 6)
		k.paint(BARN_RED, 0.60, 0.1, 0.42)
		k.box(Vector3(0.42, 0.30, 0.28), Vector3(ptx + 0.38, base_y + 0.98, ptz), 0.0)

	# 4) 주차된 야영객 스테이션 왜건 자동차 1대 (x = -4.1, z = -4.1, 루프랙+짐 포함)
	_camp_wagon(k, Vector3(-4.05, base_y, -4.05), 0.28, car_col, lod)

	# 5) 야영장 뒤쪽 침엽수 소나무 2그루 (자연 캠핑장 실루엣, 15.2m 안쪽 엄수)
	_pine_tree(k, Vector3(-5.50, base_y, 5.45), 6.0, 1.85, lod)
	_pine_tree(k, Vector3(5.55, base_y, 5.15), 5.1, 1.70, lod)
	return k


# A자 리지 천막 도우미 (천 질감 rough 0.94로 나뭇결 오인 방지)
static func _aframe_tent(k: MeshKit, pos: Vector3, rot_y: float, w: float, d: float, h: float, col: Color, lod: int) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	k.paint(col, 0.94, 0.0, 0.44)
	k.extrude([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw * 0.88, 0.24), Vector2(0.0, h), Vector2(-hw * 0.88, 0.24)], -hd, hd, 0.35)
	if lod < 2:
		k.paint(Color("#1e1a16"), 0.94, 0.0, 0.62)
		k.extrude([Vector2(-hw * 0.52, 0.04), Vector2(hw * 0.52, 0.04), Vector2(0.0, h * 0.78)], -hd - 0.05, -hd + 0.05, 0.3)
		k.paint(WOOD_AGED, 0.84, 0.0, 0.52)
		k.cyl(0.035, h + 0.14, Vector3(0.0, (h + 0.14) * 0.5, -hd - 0.04), "y", 6)
		k.cyl(0.035, h + 0.14, Vector3(0.0, (h + 0.14) * 0.5, hd + 0.04), "y", 6)
		if lod == 0:
			k.paint(DIRT_PATH, 0.90, 0.0, 0.45)
			k.tube([Vector3(0.0, h, -hd - 0.04), Vector3(0.0, 0.05, -hd - 0.78)], 0.015, 4)
			k.tube([Vector3(0.0, h, hd + 0.04), Vector3(0.0, 0.05, hd + 0.78)], 0.015, 4)
			k.paint(WOOD_PLANK, 0.94, 0.0, 0.42)
			k.box(Vector3(0.75, 0.06, 0.72), Vector3(0.0, 0.03, -hd - 0.12), 0.0)
	k.xf = keep


# 둥근 돔 천막 도우미 (야간 실내 랜턴 불빛 포함, 천 질감 rough 0.94)
static func _dome_tent(k: MeshKit, pos: Vector3, rot_y: float, r: float, h: float, col: Color, lod: int) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var dn: int = 12 if lod == 0 else (7 if lod == 1 else 6)
	k.paint(col, 0.94, 0.0, 0.42)
	k.lathe([
		[0.0, r],
		[h * 0.38, r * 0.94],
		[h * 0.72, r * 0.72],
		[h * 0.92, r * 0.34],
		[h, 0.06],
	], Vector3.ZERO, "y", dn, 0.8)
	if lod < 2:
		k.glow(Color("#ffcf78"), 0.56, true)
		var ap: Array = MeshKit.arch_profile(0.92, 0.06, 0.58, 1.05, 6 if lod == 0 else 4)
		k.extrude(ap, -r - 0.08, -r + 0.35, 0.4)
		if lod == 0:
			k.paint(col.darkened(0.18), 0.94, 0.0, 0.46)
			k.lathe([
				[h * 0.62, r * 0.84],
				[h * 0.88, r * 0.46],
				[h + 0.06, 0.06],
			], Vector3.ZERO, "y", dn, 0.8)
	k.xf = keep


# 야영객 스테이션 왜건 자동차 (상표 없는 1970년대 일반 왜건, 길이 ~4.2m)
static func _camp_wagon(k: MeshKit, pos: Vector3, rot_y: float, body_col: Color, lod: int) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	if lod == 1:
		k.paint(body_col, 0.56, 0.25, 0.46)
		k.box(Vector3(1.78, 0.72, 4.15), Vector3(0.0, 0.68, 0.0), 0.0)
		k.box(Vector3(1.56, 0.62, 2.35), Vector3(0.0, 1.32, 0.42), 0.0)
		k.paint(Color("#202225"), 0.90, 0.0, 0.60)
		for sx: float in [-0.84, 0.84]:
			for sz: float in [-1.25, 1.25]:
				k.cyl(0.35, 0.22, Vector3(sx, 0.35, sz), "x", 6)
		k.xf = keep
		return

	# 하부 차체 + 스테이션 왜건 긴 지붕 실루엣
	k.paint(body_col, 0.54, 0.25, 0.44)
	var low_p: Array = MeshKit.body_profile(1.80, 0.32, 1.02, 0.14, 0.08, 4)
	k.extrude(low_p, -2.08, 2.08, 0.5)
	# 캐빈(유리 창문대 + 지붕)
	k.paint(Color("#1e2b33"), 0.10, 0.15, 0.0)
	var cab_p: Array = MeshKit.body_profile(1.56, 1.00, 1.56, 0.16, 0.04, 3)
	k.extrude(cab_p, -0.78, 1.82, 0.5)
	k.paint(body_col.lightened(0.05), 0.54, 0.25, 0.42)
	k.box(Vector3(1.58, 0.10, 2.52), Vector3(0.0, 1.58, 0.52), 0.0)
	# 기둥 필러 (A/B/C/D)
	for pz: float in [-0.74, 0.12, 1.02, 1.78]:
		for sx: float in [-0.76, 0.76]:
			k.box(Vector3(0.07, 0.56, 0.09), Vector3(sx, 1.28, pz), 0.0)
	# 범퍼 + 그릴 + 전조등/후미등
	k.paint(STEEL_GALV, 0.42, 0.75, 0.40)
	k.box(Vector3(1.86, 0.16, 0.16), Vector3(0.0, 0.42, -2.12), 0.0)
	k.box(Vector3(1.86, 0.16, 0.16), Vector3(0.0, 0.42, 2.12), 0.0)
	k.paint(Color("#25282c"), 0.72, 0.45, 0.52)
	k.box(Vector3(1.25, 0.26, 0.08), Vector3(0.0, 0.72, -2.10), 0.0)
	for sx: float in [-0.68, 0.68]:
		k.glow(Color("#ffeab5"), 0.45, true)
		k.cyl(0.10, 0.06, Vector3(sx, 0.74, -2.10), "z", 8)
		k.paint(BARN_RED, 0.50, 0.0, 0.35)
		k.box(Vector3(0.24, 0.18, 0.06), Vector3(sx, 0.72, 2.10), 0.0)
	# 4바퀴 (고무 타이어 + 스틸 휠캡)
	for sx: float in [-0.84, 0.84]:
		for sz: float in [-1.28, 1.28]:
			k.paint(Color("#202224"), 0.90, 0.0, 0.60)
			k.cyl(0.36, 0.22, Vector3(sx, 0.36, sz), "x", 10)
			k.paint(STEEL_GALV, 0.44, 0.70, 0.42)
			k.cyl(0.19, 0.25, Vector3(sx, 0.36, sz), "x", 10)
	# 지붕 루프랙 + 묶인 캠핑 짐(방수포 묶음 & 매트)
	k.paint(RUST_IRON, 0.56, 0.58, 0.50)
	for sx: float in [-0.60, 0.60]:
		k.box(Vector3(0.05, 0.12, 1.85), Vector3(sx, 1.68, 0.58), 0.0)
	for rz: float in [-0.22, 0.58, 1.38]:
		k.box(Vector3(1.24, 0.05, 0.05), Vector3(0.0, 1.72, rz), 0.0)
	k.paint(WOOD_AGED, 0.86, 0.0, 0.48)
	k.box(Vector3(1.05, 0.34, 1.15), Vector3(0.0, 1.90, 0.72), 0.0)
	k.paint(Color("#7a5c32"), 0.88, 0.0, 0.46)
	k.cyl(0.16, 1.08, Vector3(0.0, 1.88, -0.05), "x", 8)
	k.xf = keep


# 침엽수 소나무 도우미 (삼각형 절약형 3단 원뿔 수관)
static func _pine_tree(k: MeshKit, pos: Vector3, h: float, r: float, lod: int) -> void:
	var n: int = 8 if lod == 0 else (5 if lod == 1 else 5)
	k.paint(WOOD_DARK, 0.88, 0.0, 0.58)
	k.cone(0.22, 0.10, h * 0.36, pos + Vector3(0.0, h * 0.18, 0.0), "y", n)
	if lod >= 1:
		k.paint(LEAF_DARK, 0.92, 0.0, 0.40)
		k.cone(r, 0.08, h * 0.74, pos + Vector3(0.0, h * 0.28 + h * 0.37, 0.0), "y", n)
		return
	var tiers: Array = [
		[0.24, 0.56, r * 1.00, LEAF_DARK],
		[0.44, 0.78, r * 0.78, LEAF_MID],
		[0.64, 1.00, r * 0.52, LEAF_DARK.lightened(0.04)],
	]
	for t: Array in tiers:
		var y0: float = h * float(t[0])
		var y1: float = h * float(t[1])
		k.paint(t[3], 0.92, 0.0, 0.40)
		k.cone(float(t[2]), 0.08, y1 - y0, pos + Vector3(0.0, (y0 + y1) * 0.5, 0.0), "y", n)


# ==============================================================================
# 10. lighthouse_a (등대 28m와 관리인 집)
#     터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 정확히 28.00m
# ==============================================================================
static func _lighthouse_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var lx: float = -2.45
	var lz: float = -1.15
	var sea_red := Color("#8a2f26")        # 바랜 등대 적색 띠 (rough 0.48로 도장면 유지)
	var sea_white := Color("#beb8a8")      # 바랜 등대 회벽 흰색
	var tn: int = 18 if lod == 0 else (10 if lod == 1 else 7)

	# 1) 바닷가 바위 언덕 지반 + 돌담 테두리 + 진입 계단
	k.paint(STONE_DARK, 0.92, 0.0, 0.64)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRASS_DRY, 0.94, 0.0, 0.48)
	k.box(Vector3(13.8, 0.24, 13.8), Vector3(0.0, base_y + 0.12, 0.0), 0.0)
	var gy0: float = base_y + 0.24         # 0.38
	# 등대 아래 자연석 바위 기초 단(y: 0.38 .. 1.68)
	k.paint(STONE_FIELD, 0.90, 0.0, 0.62)
	k.lathe([[0.0, 3.65], [0.75, 3.35], [1.30, 3.05]], Vector3(lx, gy0, lz), "y", tn, 0.5)
	var tw_y0: float = gy0 + 1.30          # 1.68
	var gal_y: float = 22.15               # 등대 전망대 데크 높이

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		# 흰-빨강-흰-빨강-흰 등대 탑신 + 전망대 + 발광 등실 + 돔 (총 28.00m)
		k.paint(sea_white, 0.78, 0.0, 0.48)
		k.lathe([[tw_y0, 2.90], [gal_y, 1.75]], Vector3(lx, 0.0, lz), "y", tn)
		k.paint(sea_red, 0.48, 0.05, 0.46)
		k.cyl(2.58, 3.6, Vector3(lx, 8.2, lz), "y", tn)
		k.cyl(2.14, 3.6, Vector3(lx, 16.4, lz), "y", tn)
		k.paint(STONE_DARK, 0.86, 0.0, 0.58)
		k.cyl(2.45, 0.45, Vector3(lx, gal_y, lz), "y", tn)
		k.glow(Color("#fff0b5"), 1.0, false)
		k.cyl(1.48, 2.55, Vector3(lx, gal_y + 1.50, lz), "y", tn)
		k.paint(sea_red, 0.48, 0.15, 0.46)
		k.cone(1.68, 0.10, 2.20, Vector3(lx, gal_y + 3.85, lz), "y", tn)
		k.cyl(0.08, 0.90, Vector3(lx, 27.55, lz), "y", 5)
		# 관리인 집 실루엣
		k.paint(sea_white, 0.80, 0.0, 0.48)
		k.box(Vector3(6.0, 3.2, 5.2), Vector3(3.15, gy0 + 1.6, 2.35), 0.0)
		_gable_roof(k, 3.15, 2.35, 6.0, 5.2, gy0 + 3.2, 1.85, ROOF_SLATE, sea_white, WOOD_DARK, "x", 0.30, 0.0, 0.54)
		return k

	# 2) 테이퍼 등대 탑신 (바랜 흰색 + 2개의 넓은 바랜 적색 해양 띠)
	# 5구간 분할로 흰-빨강-흰-빨강-흰 줄무늬가 z-fighting 없이 깔끔하게 이어진다
	var bands: Array = [
		[tw_y0, 6.2, sea_white, 0.80],
		[6.2, 10.2, sea_red, 0.48],
		[10.2, 14.4, sea_white, 0.80],
		[14.4, 18.2, sea_red, 0.48],
		[18.2, gal_y - 0.55, sea_white, 0.80],
	]
	for b: Array in bands:
		var y0: float = float(b[0])
		var y1: float = float(b[1])
		var r0: float = lerpf(2.92, 1.76, (y0 - tw_y0) / (gal_y - tw_y0))
		var r1: float = lerpf(2.92, 1.76, (y1 - tw_y0) / (gal_y - tw_y0))
		k.paint(b[2], float(b[3]), 0.05, 0.48)
		k.lathe([[y0, r0], [y1, r1]], Vector3(lx, 0.0, lz), "y", tn, 0.6)

	# 등대 나선형 작은 채광 창문 4개 (일부 야간 점등)
	var win_specs: Array = [
		[5.2, -0.35, true], [9.4, 1.25, false], [13.8, -1.85, true], [18.8, 0.25, true]
	]
	for ws: Array in win_specs:
		var wy: float = float(ws[0])
		var wang: float = float(ws[1])
		var wr: float = lerpf(2.92, 1.76, (wy - tw_y0) / (gal_y - tw_y0))
		var wpos := Vector3(lx + sin(wang) * wr, wy, lz - cos(wang) * wr)
		_rural_window(k, wpos, -wang, 0.62, 0.88, WOOD_DARK, bool(ws[2]))

	# 3) 상부 돌출 석조 코벨 전망대 데크(y = 22.15m) + 검은 철제 난간 + 발광 등실(Fresnel) + 돔 + 피뢰침(28.00m)
	k.paint(STONE_DARK, 0.86, 0.0, 0.58)
	k.lathe([
		[gal_y - 0.85, 1.78],
		[gal_y - 0.20, 2.52],
		[gal_y + 0.14, 2.58],
	], Vector3(lx, 0.0, lz), "y", tn, 0.5)
	if lod == 0:
		# 전망대 검은 철제 난간 12기둥 + 2단 원형 링
		k.paint(Color("#272b2f"), 0.56, 0.65, 0.52)
		var rn: int = 12
		for i: int in range(rn):
			var a: float = TAU * float(i) / float(rn)
			var a2: float = TAU * float((i + 1) % rn) / float(rn)
			var pr: float = 2.46
			k.cyl(0.032, 1.08, Vector3(lx + cos(a) * pr, gal_y + 0.68, lz + sin(a) * pr), "y", 4)
			for rh: float in [0.58, 1.16]:
				k.tube([
					Vector3(lx + cos(a) * pr, gal_y + rh, lz + sin(a) * pr),
					Vector3(lx + cos(a2) * pr, gal_y + rh, lz + sin(a2) * pr)
				], 0.028, 4)

	# 등실 하부 철제 벽 + 강한 발광 등대 유리창(낮에도 맑은 광채, 밤에 눈부신 등대빛!) + 수직 창살
	var lan_y0: float = gal_y + 0.14       # 22.29
	k.paint(sea_red.darkened(0.15), 0.48, 0.30, 0.46)
	k.cyl(1.62, 0.82, Vector3(lx, lan_y0 + 0.41, lz), "y", tn)
	# 발광 등대 코어 (강한 등불) + 바깥 유리 프레임
	k.glow(Color("#fff0b0"), 1.0, true)
	k.cyl(1.42, 2.15, Vector3(lx, lan_y0 + 0.82 + 1.075, lz), "y", tn)
	if lod == 0:
		# 등실 수직 금속 창살 10개 + 상/하 링
		k.paint(Color("#272b2f"), 0.52, 0.70, 0.48)
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0
			k.box(Vector3(0.07, 2.20, 0.07), Vector3(lx + cos(a) * 1.48, lan_y0 + 1.90, lz + sin(a) * 1.48), 0.0)
		k.cyl(1.56, 0.12, Vector3(lx, lan_y0 + 1.90, lz), "y", 14)
	# 적색 구리/강철 등실 돔 지붕 + 환기구 볼 + 피뢰침 (정확히 28.00m!)
	var dome_y: float = lan_y0 + 2.97      # 25.26
	k.paint(sea_red, 0.48, 0.28, 0.46)
	k.lathe([
		[0.0, 1.78],
		[0.22, 1.70],
		[0.85, 1.42],
		[1.45, 0.82],
		[1.82, 0.22],
	], Vector3(lx, dome_y, lz), "y", tn, 0.8)
	k.paint(Color("#8c7238"), 0.44, 0.75, 0.40)
	k.ball(0.24, Vector3(lx, dome_y + 1.96, lz), 8 if lod == 0 else 5)
	k.cyl(0.045, 0.72, Vector3(lx, 27.64, lz), "y", 6)

	# 4) 등대 관리인 집 (x = 3.15, z = 2.35, 등대와 짧은 석조 통로로 연결)
	var kx: float = 3.15
	var kz: float = 2.35
	var kw: float = 6.2
	var kd: float = 5.2
	var kh: float = 3.15
	# 연결 복도 (등대 <-> 관리인 집)
	k.paint(sea_white, 0.82, 0.0, 0.50)
	k.box(Vector3(3.0, 2.55, 2.0), Vector3(0.15, gy0 + 1.275, 0.85), 0.0)
	_gable_roof(k, 0.15, 0.85, 3.0, 2.0, gy0 + 2.55, 0.72, ROOF_SLATE, sea_white, WOOD_DARK, "x", 0.16, 0.0, 0.54)
	# 관리인 집 본채
	k.paint(STONE_DARK, 0.90, 0.0, 0.60)
	k.box(Vector3(kw + 0.20, 0.40, kd + 0.20), Vector3(kx, gy0 + 0.20, kz), 0.0)
	k.paint(sea_white, 0.82, 0.0, 0.48)
	k.box(Vector3(kw, kh, kd), Vector3(kx, gy0 + 0.40 + kh * 0.5, kz), 0.0)
	_gable_roof(k, kx, kz, kw, kd, gy0 + 0.40 + kh, 1.95, ROOF_SLATE, sea_white, WOOD_DARK, "x", 0.36, 0.0, 0.54)
	_chimney(k, Vector3(kx + 1.85, gy0 + 0.40 + kh, kz + 0.6), 0.68, 0.68, 2.55, BRICK_OLD)
	# 관리인 집 창문 + 현관문 + 등대 입구 문
	_rural_window(k, Vector3(kx - 1.45, gy0 + 1.85, kz - kd * 0.5), 0.0, 0.98, 1.12, WOOD_DARK, true, sea_red)
	_rural_window(k, Vector3(kx + 1.55, gy0 + 1.85, kz - kd * 0.5), 0.0, 0.98, 1.12, WOOD_DARK, true, sea_red)
	_rural_window(k, Vector3(kx + kw * 0.5, gy0 + 1.85, kz), -PI * 0.5, 0.95, 1.08, WOOD_DARK, false, sea_red)
	_rural_window(k, Vector3(kx, gy0 + 1.85, kz + kd * 0.5), PI, 1.05, 1.12, WOOD_DARK, true, sea_red)
	# 현관문 + 외등
	k.paint(sea_red, 0.50, 0.05, 0.46)
	k.box(Vector3(1.02, 2.02, 0.14), Vector3(kx + 0.05, gy0 + 1.41, kz - kd * 0.5 - 0.04), 0.0)
	k.glow(Color("#ffdf94"), 0.80, true)
	k.ball(0.11, Vector3(kx + 0.72, gy0 + 2.25, kz - kd * 0.5 - 0.12), 6)

	# 5) 바닷가 소품: 붉은 기름 창고/무적(Foghorn) 나팔 + 부지 낮은 돌담 + 해안 바위 덩어리(LOD 0)
	if lod == 0:
		# 해안 낮은 돌담 (앞·우측 경계)
		k.paint(STONE_FIELD, 0.90, 0.0, 0.62)
		k.box(Vector3(6.8, 0.72, 0.38), Vector3(3.4, gy0 + 0.36, -6.55), 0.0)
		k.box(Vector3(0.38, 0.72, 12.8), Vector3(6.75, gy0 + 0.36, -0.25), 0.0)
		# 무적(안개 경적) 나팔 스탠드 (등대 앞 좌측)
		k.paint(STEEL_DULL, 0.56, 0.62, 0.54)
		k.cyl(0.11, 1.55, Vector3(-5.35, gy0 + 0.775, -4.85), "y", 6)
		k.paint(Color("#8c7238"), 0.46, 0.72, 0.44)
		k.cone(0.32, 0.08, 0.82, Vector3(-5.35, gy0 + 1.58, -5.25), "z", 8)
		# 해안 바위 4개
		for rk_p: Array in [[-5.8, -5.9, 0.85], [-6.2, 4.8, 1.05], [-4.5, 5.6, 0.78], [1.2, -5.6, 0.68]]:
			k.paint(STONE_DARK, 0.92, 0.0, 0.66)
			k.ball(float(rk_p[2]), Vector3(float(rk_p[0]), gy0 + float(rk_p[2]) * 0.42, float(rk_p[1])), 6, Vector3(1.25, 0.65, 1.08))
	return k


# ==============================================================================
# 11. dock_a (나무 잔교와 고깃배 두 척, 바닥이 물 높이 y = 0)
#     터: 15.2x15.2m (16x16 안), 앞 -Z가 바다, +Z가 해안, 원점 y=0이 수면!
# ==============================================================================
static func _dock_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var deck_y: float = 1.02               # 수면(y=0) 위 1.02m 나무 잔교 높이
	var pile_bot: float = -0.60            # 물속으로 잠기는 말뚝 깊이
	var deck_w: float = 3.25               # 주 잔교 폭
	var head_w: float = 10.6               # 앞쪽 T자 잔교 폭

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(WOOD_AGED, 0.86, 0.0, 0.58)
		k.box(Vector3(deck_w, 0.22, 12.2), Vector3(0.0, deck_y, 1.3), 0.0)
		k.box(Vector3(head_w, 0.22, 2.8), Vector3(0.0, deck_y, -4.4), 0.0)
		k.paint(WOOD_DARK, 0.88, 0.0, 0.64)
		for pz: float in [-4.4, 1.2, 6.6]:
			for sx: float in [-1.3, 1.3]:
				k.box(Vector3(0.28, deck_y - pile_bot + 0.30, 0.28), Vector3(sx, (deck_y + pile_bot + 0.30) * 0.5, pz), 0.0)
		k.paint(WOOD_GREY, 0.84, 0.0, 0.58)
		k.box(Vector3(2.35, 2.05, 2.15), Vector3(-0.35, deck_y + 1.04, 5.75), 0.0)
		# 고깃배 2척 초경량 실루엣 (선체+조타실+마스트)
		for bp: Array in [[-4.45, 1.65, 7.0, 2.3, Color("#3a5364")], [4.35, 1.25, 6.0, 2.1, Color("#425c47")]]:
			var bx_b: float = float(bp[0])
			var bz_b: float = float(bp[1])
			var bl: float = float(bp[2])
			var bb: float = float(bp[3])
			k.paint(bp[4], 0.50, 0.05, 0.50)
			k.box(Vector3(bb, 1.05, bl), Vector3(bx_b, 0.15, bz_b), 0.0)
			k.paint(WOOD_PLANK, 0.78, 0.0, 0.44)
			k.box(Vector3(bb * 0.66, 1.35, bl * 0.28), Vector3(bx_b, 1.35, bz_b - bl * 0.06), 0.0)
			k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
			k.box(Vector3(0.12, 3.0, 0.12), Vector3(bx_b, 2.6, bz_b + bl * 0.08), 0.0)
		return k

	# 1) 나무 잔교 말뚝(Pilings) + 가로 들보(Stringers)
	var main_zs: Array = [-4.8, -3.2, -1.0, 1.4, 3.8, 6.4] if lod == 0 else [-4.4, 0.5, 6.2]
	var pn: int = 8 if lod == 0 else 5
	for pz: float in main_zs:
		for sx: float in [-1.32, 1.32]:
			var top_h: float = deck_y + (0.68 if (pz < -2.5 or pz > 5.0) else 0.18)
			k.paint(WOOD_DARK, 0.88, 0.0, 0.66)
			k.cyl(0.15, top_h - pile_bot, Vector3(sx, (top_h + pile_bot) * 0.5, pz), "y", pn)
		if lod == 0:
			k.paint(WOOD_AGED.darkened(0.10), 0.86, 0.0, 0.60)
			k.box(Vector3(deck_w + 0.16, 0.18, 0.22), Vector3(0.0, deck_y - 0.14, pz), 0.0)
	# 앞쪽 T자 잔교 양쪽 날개 말뚝 (x = ±3.2, ±5.0)
	var wing_xs: Array = [-5.0, -3.2, 3.2, 5.0] if lod == 0 else [-4.9, 4.9]
	for sx: float in wing_xs:
		for pz: float in [-5.45, -3.35]:
			var top_h: float = deck_y + (0.72 if absf(sx) > 4.5 else 0.16)
			k.paint(WOOD_DARK, 0.88, 0.0, 0.66)
			k.cyl(0.15, top_h - pile_bot, Vector3(sx, (top_h + pile_bot) * 0.5, pz), "y", pn)
		if lod == 0:
			k.paint(WOOD_AGED.darkened(0.10), 0.86, 0.0, 0.60)
			k.box(Vector3(0.22, 0.18, 2.55), Vector3(sx, deck_y - 0.14, -4.40), 0.0)
	# 길이방향 세로 들보
	k.paint(WOOD_DARK, 0.86, 0.0, 0.60)
	for sx: float in [-1.25, 0.0, 1.25]:
		k.box(Vector3(0.18, 0.18, 12.6), Vector3(sx, deck_y - 0.16, 1.1), 0.0)
	for pz: float in [-5.35, -3.45]:
		k.box(Vector3(head_w - 0.2, 0.18, 0.18), Vector3(0.0, deck_y - 0.16, pz), 0.0)

	# 2) 잔교 상판 나무 널빤지 (LOD 0: 개별 널빤지 질감 강조, LOD 1: 단순 판자)
	if lod == 0:
		var n_planks: int = 24
		for i: int in range(n_planks):
			var pz: float = -3.0 + float(i) * (10.2 / float(n_planks - 1))
			var col_p: Color = WOOD_AGED if i % 3 == 0 else (WOOD_GREY if i % 3 == 1 else WOOD_AGED.darkened(0.06))
			k.paint(col_p, 0.84, 0.0, 0.56)
			k.box(Vector3(deck_w, 0.09, 0.36), Vector3(0.0, deck_y + 0.02, pz), 0.0)
		# 앞 T자 헤드 널빤지
		var nh: int = 22
		for i: int in range(nh):
			var px: float = -head_w * 0.5 + 0.24 + float(i) * ((head_w - 0.48) / float(nh - 1))
			var col_p: Color = WOOD_GREY if i % 2 == 0 else WOOD_AGED
			k.paint(col_p, 0.84, 0.0, 0.56)
			k.box(Vector3(0.42, 0.09, 2.75), Vector3(px, deck_y + 0.02, -4.40), 0.0)
		# 가장자리 목재 방충 턱(Curb) + 검은 타이어 방충재 + 주철 계류 볼라드 + 밧줄
		k.paint(WOOD_DARK, 0.86, 0.0, 0.60)
		k.box(Vector3(head_w + 0.08, 0.14, 0.16), Vector3(0.0, deck_y + 0.10, -5.72), 0.0)
		for sx: float in [-1.58, 1.58]:
			k.box(Vector3(0.14, 0.14, 10.2), Vector3(sx, deck_y + 0.10, 2.1), 0.0)
		# 검은 폐타이어 방충재(잔교 옆면) + 주철 볼라드 4개
		k.paint(Color("#202224"), 0.90, 0.0, 0.64)
		for sz_t: float in [-1.4, 1.2, 3.6]:
			k.cyl(0.26, 0.14, Vector3(-1.68, deck_y - 0.32, sz_t), "x", 8)
			k.cyl(0.26, 0.14, Vector3(1.68, deck_y - 0.32, sz_t), "x", 8)
		k.paint(RUST_IRON, 0.62, 0.60, 0.60)
		for bp: Vector3 in [Vector3(-1.42, deck_y + 0.22, 0.2), Vector3(1.42, deck_y + 0.22, 0.6), Vector3(-4.6, deck_y + 0.22, -5.45), Vector3(4.6, deck_y + 0.22, -5.45)]:
			k.cyl(0.11, 0.30, bp, "y", 7)
			k.cyl(0.16, 0.07, bp + Vector3(0, 0.16, 0), "y", 7)
		# 잔교 끝 나무 가로등 2개 (야간 포구 따뜻한 불빛)
		for sx: float in [-4.95, 4.95]:
			k.paint(WOOD_DARK, 0.84, 0.0, 0.56)
			k.cyl(0.075, 2.65, Vector3(sx, deck_y + 1.32, -5.40), "y", 6)
			k.box(Vector3(0.45, 0.08, 0.08), Vector3(sx + (-0.18 if sx > 0 else 0.18), deck_y + 2.55, -5.40), 0.0)
			k.glow(Color("#ffda88"), 0.88, true)
			k.ball(0.14, Vector3(sx + (-0.34 if sx > 0 else 0.34), deck_y + 2.38, -5.40), 6)
		# 해안쪽 작은 어구 창고 오두막 + 생선 상자 + 나무 통 + 어망 더미
		k.paint(WOOD_GREY, 0.84, 0.0, 0.58)
		k.box(Vector3(2.35, 2.05, 2.15), Vector3(-0.35, deck_y + 1.04, 5.75), 0.0)
		_gable_roof(k, -0.35, 5.75, 2.35, 2.15, deck_y + 2.06, 0.78, CORR_DARK, WOOD_GREY, WOOD_DARK, "z", 0.20, 0.22, 0.58)
		_rural_window(k, Vector3(-0.35, deck_y + 1.18, 4.67), 0.0, 0.65, 0.62, WOOD_DARK, true)
		# 어상자 3개 + 나무 통 2개 + 묶인 갈색 어망
		k.paint(WOOD_PINE, 0.84, 0.0, 0.52)
		k.box(Vector3(0.75, 0.42, 0.48), Vector3(-2.6, deck_y + 0.26, -4.3), 0.0)
		k.box(Vector3(0.72, 0.42, 0.46), Vector3(-2.5, deck_y + 0.68, -4.35), 0.0)
		k.box(Vector3(0.74, 0.42, 0.46), Vector3(2.8, deck_y + 0.26, -4.5), 0.0)
		k.paint(WOOD_DARK, 0.84, 0.0, 0.58)
		k.cyl(0.28, 0.78, Vector3(3.65, deck_y + 0.44, -4.15), "y", 8)
		k.cyl(0.26, 0.72, Vector3(4.18, deck_y + 0.41, -4.45), "y", 8)
		k.paint(Color("#5a523e"), 0.94, 0.0, 0.54)
		k.ball(0.45, Vector3(-3.65, deck_y + 0.24, -4.15), 6, Vector3(1.35, 0.55, 1.15))
	else:
		k.paint(WOOD_AGED, 0.86, 0.0, 0.58)
		k.box(Vector3(deck_w, 0.14, 12.2), Vector3(0.0, deck_y + 0.02, 1.3), 0.0)
		k.box(Vector3(head_w, 0.14, 2.8), Vector3(0.0, deck_y + 0.02, -4.4), 0.0)
		k.paint(WOOD_GREY, 0.84, 0.0, 0.58)
		k.box(Vector3(2.35, 2.05, 2.15), Vector3(-0.35, deck_y + 1.04, 5.75), 0.0)

	# 3) 나무 잔교 좌우에 정박된 고깃배 두 척 (수면 y = 0.0 기준 흘수선 배치!)
	_fishing_boat(k, Vector3(-4.45, 0.0, 1.65), 0.08, 7.2, 2.38, Color("#3a5364"), lod)
	_fishing_boat(k, Vector3(4.35, 0.0, 1.25), PI - 0.10, 6.2, 2.18, Color("#425c47"), lod)
	return k


# 소형 목조 연안 고깃배 도우미 (수면 y = 0.0, 앞 -Z, 곡선 loft 선체 + 조타실 + 마스트)
static func _fishing_boat(k: MeshKit, pos: Vector3, rot_y: float, length: float, beam: float, hull_col: Color, lod: int) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var hl: float = length * 0.5
	var hb: float = beam * 0.5

	# 곡선 선체 (LOD 0: 5단면 loft, LOD 1: 3단면 경량 loft로 25% 이하 확보)
	var stations: Array = [
		[-hl, 0.04, 0.08, 0.96],
		[-hl * 0.55, hb * 0.68, 0.76, 0.84],
		[0.0, hb * 1.00, 1.00, 0.72],
		[hl * 0.62, hb * 0.94, 0.95, 0.70],
		[hl, hb * 0.76, 0.80, 0.76],
	] if lod == 0 else [
		[-hl, 0.06, 0.08, 0.94],
		[0.0, hb * 1.00, 1.00, 0.72],
		[hl, hb * 0.78, 0.80, 0.76],
	]
	var rings_bot: Array = []
	var rings_top: Array = []
	for st: Array in stations:
		var sz: float = float(st[0])
		var hw: float = float(st[1])
		var fb: float = float(st[3])
		var keel_y: float = -0.42 if sz > -hl * 0.8 else -0.10
		rings_bot.append([
			Vector3(0.0, keel_y, sz),
			Vector3(hw * 0.72, -0.22, sz),
			Vector3(hw * 0.92, 0.05, sz),
			Vector3(-hw * 0.92, 0.05, sz),
			Vector3(-hw * 0.72, -0.22, sz),
		])
		rings_top.append([
			Vector3(hw * 0.92, 0.05, sz),
			Vector3(hw * 1.02, fb, sz),
			Vector3(-hw * 1.02, fb, sz),
			Vector3(-hw * 0.92, 0.05, sz),
		])
	# 방오도료 하부(rough 0.48로 벽돌 무늬 오인 방지!) + 도장 선체 상부
	k.paint(Color("#6b2b24"), 0.48, 0.05, 0.62)
	k.loft(rings_bot, true, true, true, 0.6)
	k.paint(hull_col, 0.50, 0.05, 0.50)
	k.loft(rings_top, true, true, true, 0.6)
	# 갑판 목재 바닥
	k.paint(WOOD_AGED, 0.84, 0.0, 0.54)
	k.box(Vector3(beam * 0.82, 0.08, length * 0.76), Vector3(0.0, 0.68, 0.25), 0.0)

	# 조타실(Wheelhouse) + 경사 유리창 + 지붕
	var cab_w: float = beam * 0.66
	var cab_d: float = length * 0.28
	var cab_z: float = -length * 0.08
	k.paint(WOOD_PLANK, 0.76, 0.0, 0.44)
	k.box(Vector3(cab_w, 1.38, cab_d), Vector3(0.0, 0.72 + 0.69, cab_z), 0.0)
	k.paint(hull_col.darkened(0.10), 0.72, 0.05, 0.46)
	k.box(Vector3(cab_w + 0.22, 0.12, cab_d + 0.26), Vector3(0.0, 2.16, cab_z - 0.04), 0.0)
	k.lit_glass()
	k._uv2.x = 0.5 + 0.24
	k.box(Vector3(cab_w * 0.76, 0.52, cab_d + 0.05), Vector3(0.0, 1.66, cab_z), 0.0)
	k.box(Vector3(cab_w + 0.05, 0.52, cab_d * 0.68), Vector3(0.0, 1.66, cab_z), 0.0)

	# 마스트 + 붐대 + 항해등 (LOD 0/1)
	if lod < 2:
		k.paint(WOOD_DARK, 0.84, 0.0, 0.54)
		k.cyl(0.065, 3.15, Vector3(0.0, 2.65, cab_z + cab_d * 0.45), "y", 6)
		k.tube([Vector3(0.0, 2.45, cab_z + cab_d * 0.45), Vector3(0.0, 3.55, hl * 0.78)], 0.045, 5)
		k.glow(Color("#ffe29a"), 0.82, true)
		k.ball(0.09, Vector3(0.0, 4.25, cab_z + cab_d * 0.45), 5)
		if lod == 0:
			# 갑판 위 어구 상자 + 구명부환(바랜 주황) + 현측 난간(Gunwale)
			k.paint(WOOD_PINE, 0.84, 0.0, 0.52)
			k.box(Vector3(0.75, 0.46, 0.56), Vector3(-0.28, 0.94, hl * 0.55), 0.0)
			k.box(Vector3(0.58, 0.42, 0.48), Vector3(0.38, 0.92, hl * 0.48), 0.0)
			k.paint(Color("#a84a28"), 0.62, 0.0, 0.42)
			k.cyl(0.24, 0.09, Vector3(cab_w * 0.5 + 0.05, 1.25, cab_z), "x", 8)
			k.paint(WOOD_PLANK, 0.80, 0.0, 0.46)
			for sx: float in [-hb * 0.92, hb * 0.92]:
				k.box(Vector3(0.10, 0.24, length * 0.70), Vector3(sx, 0.84, 0.25), 0.0)
	k.xf = keep


# ==============================================================================
# 12. ruin_a (무너진 성벽과 탑)
#     터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~12.0m
# ==============================================================================
static func _ruin_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var tx: float = -3.35
	var tz: float = 1.65
	var r_stone_a := Color("#6a6458")      # 이끼·세월이 깃든 따뜻한 성벽 회갈석
	var r_stone_b := Color("#545047")
	var r_stone_c := Color("#7d7566")

	# 1) 이끼 낀 야산 풀밭 + 성터 기단 언덕 + 오래된 돌길
	k.paint(GRASS_MOSS, 0.94, 0.0, 0.50)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(DIRT_PATH, 0.95, 0.0, 0.60)
	k.box(Vector3(2.8, 0.04, 6.2), Vector3(0.85, base_y + 0.02, -3.8), 0.0)
	# 낮은 자연석 폐허 기단
	k.paint(r_stone_b, 0.92, 0.0, 0.66)
	k.box(Vector3(11.6, 0.42, 10.4), Vector3(0.2, base_y + 0.21, 0.45), 0.0)
	var gy0: float = base_y + 0.42

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(r_stone_a, 0.90, 0.0, 0.64)
		k.lathe([[0.0, 3.25], [1.4, 2.90], [8.8, 2.75]], Vector3(tx, gy0, tz), "y", 9)
		k.box(Vector3(2.6, 2.6, 2.6), Vector3(tx - 0.9, gy0 + 9.8, tz + 0.9), 0.0)
		k.box(Vector3(8.4, 4.8, 1.3), Vector3(1.6, gy0 + 2.4, 3.0), 0.0)
		k.box(Vector3(2.6, 6.6, 2.6), Vector3(4.8, gy0 + 3.3, 2.6), 0.0)
		k.box(Vector3(1.2, 3.6, 5.2), Vector3(-4.0, gy0 + 1.8, -2.2), 0.0)
		_country_tree(k, Vector3(3.1, gy0, -0.7), 5.6, 1.9, 8401, LEAF_DARK, LEAF_MID)
		return k

	# 2) 중세 원형 석조 망루 (tx=-3.35, tz=1.65): 경사 원통 기단 + 속이 빈 상부 석벽(수평 계단식 무너짐!)
	var tn: int = 16 if lod == 0 else 9
	# 하부 온전한 경사(battered) 원통 기단 (y: 0 .. 5.2m) + 내부 어두운 돌바닥
	k.paint(r_stone_b, 0.92, 0.0, 0.66)
	k.lathe([[0.0, 3.35], [1.65, 2.96], [5.20, 2.86]], Vector3(tx, gy0, tz), "y", tn, 0.6)
	k.paint(Color("#2d2b26"), 0.94, 0.0, 0.70)
	k.cyl(2.22, 0.14, Vector3(tx, gy0 + 5.22, tz), "y", tn)
	# 상부 속이 빈 원형 석벽: tn개 호 블록을 수평 윗면으로 층층이 무너뜨려 진짜 빈 석조 망루 표현!
	var r_out: float = 2.85
	var r_in: float = 2.18
	for j: int in range(tn):
		var a0: float = TAU * float(j) / float(tn)
		var a1: float = TAU * float(j + 1) / float(tn)
		var amid: float = (a0 + a1) * 0.5
		# 뒤-좌측(amid ≈ 2.25)은 높이 10.6m까지 남고, 앞-우측(amid ≈ -0.89)은 5.6m까지 무너져 속이 보임!
		var intact: float = 0.5 - 0.5 * cos(amid - 2.25)
		var h_top: float = 5.45 + floor(intact * 6.0) * 0.88 + (0.28 if j % 2 == 0 else 0.0)
		var seg_h: float = h_top - 5.15
		if seg_h < 0.35:
			continue
		var col_s: Color = r_stone_a if j % 3 == 0 else (r_stone_c if j % 3 == 1 else r_stone_b)
		k.paint(col_s, 0.92, 0.0, 0.66)
		var q_bot: Array = [
			Vector3(tx + cos(a0) * r_out, gy0 + 5.15, tz + sin(a0) * r_out),
			Vector3(tx + cos(a1) * r_out, gy0 + 5.15, tz + sin(a1) * r_out),
			Vector3(tx + cos(a1) * r_in, gy0 + 5.15, tz + sin(a1) * r_in),
			Vector3(tx + cos(a0) * r_in, gy0 + 5.15, tz + sin(a0) * r_in),
		]
		var q_top: Array = [
			Vector3(tx + cos(a0) * r_out, gy0 + h_top, tz + sin(a0) * r_out),
			Vector3(tx + cos(a1) * r_out, gy0 + h_top, tz + sin(a1) * r_out),
			Vector3(tx + cos(a1) * r_in, gy0 + h_top, tz + sin(a1) * r_in),
			Vector3(tx + cos(a0) * r_in, gy0 + h_top, tz + sin(a0) * r_in),
		]
		k.loft([q_bot, q_top], true, true, true, 0.4)
		# 온전한 상단 구간에만 흉벽 코벨 + 성가퀴 치형 돌(Merlons)
		if lod == 0 and intact > 0.68 and j % 2 == 0:
			var mk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -amid), Vector3(tx + cos(amid) * 2.62, gy0 + h_top, tz + sin(amid) * 2.62))
			k.paint(r_stone_c, 0.90, 0.0, 0.64)
			k.box(Vector3(0.76, 0.30, 1.08), Vector3(0.0, 0.14, 0.0), 0.0)
			k.box(Vector3(0.46, 0.86, 0.66), Vector3(0.14, 0.72, 0.0), 0.0)
			k.xf = mk
	if lod == 0:
		# 망루 외벽 좁은 중세 화살구멍(Arrow Slit) 3개 + 석재 허리 돌림띠
		k.paint(r_stone_c, 0.90, 0.0, 0.64)
		k.cyl(2.94, 0.24, Vector3(tx, gy0 + 5.18, tz), "y", tn)
		for ang_s: float in [-0.35, -1.65, 1.15]:
			var sk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, -ang_s), Vector3(tx + cos(ang_s) * 2.86, gy0 + 3.25, tz + sin(ang_s) * 2.86))
			k.paint(Color("#1e1d1a"), 0.94, 0.0, 0.68)
			k.box(Vector3(0.18, 1.35, 0.24), Vector3.ZERO, 0.0)
			k.box(Vector3(0.18, 0.20, 0.65), Vector3(0.0, 0.18, 0.0), 0.0)
			k.xf = sk

	# 3) 뒤쪽 주 성벽(수평 석재 단차 무너짐) + 우측 뒤 사각 포탑 + 정통 아치형 석조 성문!
	var bsegs: Array = [
		[-0.8, 0.4, 5.8, r_stone_a],
		[0.4, 1.5, 4.4, r_stone_b],
		[1.5, 2.7, 3.1, r_stone_a],
		[2.7, 3.9, 4.8, r_stone_c],
	]
	for bs: Array in bsegs:
		var x0_b: float = float(bs[0])
		var x1_b: float = float(bs[1])
		var bh: float = float(bs[2])
		k.paint(bs[3], 0.90, 0.0, 0.66)
		k.box(Vector3(x1_b - x0_b + 0.04, bh, 1.30), Vector3((x0_b + x1_b) * 0.5, gy0 + bh * 0.5, 3.05), 0.0)
	if lod == 0:
		k.paint(r_stone_c, 0.90, 0.0, 0.62)
		for mx: float in [-0.45, 0.15, 3.45]:
			var my_t: float = 5.8 if mx < 1.0 else 4.8
			k.box(Vector3(0.64, 0.78, 0.46), Vector3(mx, gy0 + my_t + 0.39, 2.66), 0.0)
	# 우측 뒤 작은 무너진 사각 포탑 (x = 4.75, z = 2.65, 높이 6.8m)
	k.paint(r_stone_b, 0.90, 0.0, 0.66)
	k.box(Vector3(2.55, 5.4, 2.55), Vector3(4.75, gy0 + 2.7, 2.65), 0.0)
	k.paint(r_stone_a, 0.90, 0.0, 0.65)
	k.box(Vector3(1.55, 1.65, 2.55), Vector3(5.25, gy0 + 6.0, 2.65), 0.0)
	if lod == 0:
		k.paint(r_stone_c, 0.90, 0.0, 0.64)
		k.box(Vector3(0.65, 0.72, 0.65), Vector3(5.65, gy0 + 7.18, 3.55), 0.0)
		k.box(Vector3(0.65, 0.72, 0.65), Vector3(5.65, gy0 + 7.18, 1.75), 0.0)

	# 앞쪽 정통 중세 아치 성문 (x = 0.85, z = -3.65) — 수직 문주 + 수평 상단 볼록 스팬드럴(버섯 돌출 없음!)
	var gx_a: float = 0.85
	var gz_a: float = -3.65
	var arch_r: float = 1.22
	var arch_spring: float = 2.25
	var gate_top: float = 4.15
	var gmk: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(gx_a, gy0, gz_a))
	# 좌·우 수직 문주 (x: -2.35..-1.22, +1.22..+2.35, y: 0..gate_top)
	k.paint(r_stone_a, 0.90, 0.0, 0.65)
	k.box(Vector3(1.14, gate_top, 1.28), Vector3(-1.79, gate_top * 0.5, 0.0), 0.0)
	k.box(Vector3(1.14, gate_top - 0.35, 1.28), Vector3(1.79, (gate_top - 0.35) * 0.5, 0.0), 0.0)
	# 아치 개구부 상단 스팬드럴 (수직 X구간을 6등분한 볼록 사다리꼴 — 아래는 반원 아치, 위는 수평 성벽!)
	var n_sp: int = 6 if lod == 0 else 4
	for s: int in range(n_sp):
		var a0: float = PI - float(s) * (PI / float(n_sp))
		var a1: float = PI - float(s + 1) * (PI / float(n_sp))
		var x0_s: float = cos(a0) * arch_r
		var y0_s: float = arch_spring + sin(a0) * arch_r
		var x1_s: float = cos(a1) * arch_r
		var y1_s: float = arch_spring + sin(a1) * arch_r
		k.paint(r_stone_a if s % 2 == 0 else r_stone_c, 0.90, 0.0, 0.65)
		k.extrude([
			Vector2(x0_s, y0_s), Vector2(x1_s, y1_s),
			Vector2(x1_s, gate_top), Vector2(x0_s, gate_top)
		], -0.64, 0.64, 0.4)
	# 아치 위 수평 단차 성벽 잔해 (좌측이 더 높게 남음)
	k.paint(r_stone_b, 0.90, 0.0, 0.66)
	k.box(Vector3(2.25, 0.72, 1.22), Vector3(-1.15, gate_top + 0.36, 0.0), 0.0)
	k.box(Vector3(1.25, 0.48, 1.20), Vector3(0.45, gate_top + 0.24, 0.0), 0.0)
	if lod == 0:
		k.paint(r_stone_c.lightened(0.04), 0.88, 0.0, 0.62)
		k.box(Vector3(0.44, 0.58, 1.44), Vector3(0.0, arch_spring + arch_r + 0.22, 0.0), 0.0)
		k.paint(r_stone_b, 0.92, 0.0, 0.68)
		k.box(Vector3(1.28, 0.48, 1.46), Vector3(-1.80, 0.24, 0.0), 0.0)
		k.box(Vector3(1.28, 0.48, 1.46), Vector3(1.80, 0.24, 0.0), 0.0)
	k.xf = gmk

	# 좌측 연결 성벽(수평 석재 계단식 3구간 무너짐) + 우측 무너진 낮은 성벽
	k.paint(r_stone_a, 0.90, 0.0, 0.66)
	k.box(Vector3(1.22, 4.85, 1.65), Vector3(-4.05, gy0 + 2.425, -0.75), 0.0)
	k.paint(r_stone_b, 0.90, 0.0, 0.66)
	k.box(Vector3(1.20, 3.45, 1.55), Vector3(-4.05, gy0 + 1.725, -2.25), 0.0)
	k.paint(r_stone_c, 0.90, 0.0, 0.66)
	k.box(Vector3(1.18, 2.05, 1.35), Vector3(-4.05, gy0 + 1.025, -3.55), 0.0)
	k.box(Vector3(2.25, 1.65, 1.18), Vector3(-2.45, gy0 + 0.825, -3.65), 0.0)
	k.paint(r_stone_b, 0.90, 0.0, 0.66)
	k.box(Vector3(1.18, 2.55, 3.6), Vector3(5.05, gy0 + 1.275, -0.35), 0.0)
	k.box(Vector3(1.95, 1.35, 1.15), Vector3(4.15, gy0 + 0.675, -3.65), 0.0)

	# 4) 굴러떨어진 돌무더기 잔해 + 쓰러진 돌기둥 + 벽을 타고 자라는 이끼 덩굴 + 성터 고목 (LOD 0)
	if lod == 0:
		# 무너진 돌덩이·바위 잔해 16개 (부드러운 둥근 돌 + 각진 석재 혼합)
		var rubble: Array = [
			[-0.8, 0.4, 0.68, 0.42, 0.56, 0.3], [0.1, -0.3, 0.54, 0.36, 0.48, -0.4],
			[-1.4, -1.8, 0.66, 0.44, 0.60, 0.5], [4.1, -2.4, 0.76, 0.50, 0.62, -0.2],
			[4.7, -3.0, 0.50, 0.34, 0.46, 0.8], [2.4, 1.7, 0.62, 0.40, 0.54, -0.6],
			[-5.4, -3.1, 0.64, 0.44, 0.52, 0.2], [5.8, 2.4, 0.68, 0.46, 0.58, -0.3],
			[1.9, -4.5, 0.52, 0.34, 0.44, 0.4], [-1.8, 4.3, 0.72, 0.46, 0.56, -0.5],
		]
		for rb: Array in rubble:
			var rbk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, float(rb[5])), Vector3(float(rb[0]), gy0 + float(rb[3]) * 0.42, float(rb[1])))
			k.paint(r_stone_c if float(rb[5]) > 0.0 else r_stone_b, 0.92, 0.0, 0.68)
			k.box(Vector3(float(rb[2]), float(rb[3]), float(rb[4])), Vector3.ZERO, 0.0)
			k.xf = rbk
		# 마당에 쓰러져 부러진 석조 원기둥 조각 2개 + 오래된 우물 흔적
		k.paint(r_stone_c, 0.90, 0.0, 0.64)
		k.cyl(0.38, 1.65, Vector3(-0.35, gy0 + 0.36, -1.25), "x", 10)
		k.cyl(0.36, 0.95, Vector3(1.45, gy0 + 0.34, 0.65), "z", 10)
		# 성벽과 망루 틈새를 타고 자라는 이끼·담쟁이 덤불 (14덩어리로 폐허 정취 극대화!)
		var moss_pts: Array = [
			[-5.6, 2.8, 0.85, 0.52], [-4.8, 3.8, 0.72, 0.48], [-1.4, 3.6, 0.68, 0.46],
			[2.2, 2.8, 0.75, 3.15], [3.4, 2.5, 0.68, 0.45], [5.4, 1.1, 0.74, 0.46],
			[5.2, -1.6, 0.66, 0.42], [3.9, -3.4, 0.62, 1.35], [-3.8, -3.8, 0.68, 0.45],
			[-2.2, -3.5, 0.58, 0.42], [-0.9, 1.4, 0.65, 4.45], [-2.5, 4.2, 0.78, 0.50],
			[0.4, 2.7, 0.62, 0.42], [4.6, 4.0, 0.70, 0.48],
		]
		for mp: Array in moss_pts:
			k.paint(LEAF_DARK if float(mp[0]) < 0.0 else LEAF_MID, 0.94, 0.0, 0.48)
			k.ball(float(mp[2]), Vector3(float(mp[0]), gy0 + float(mp[3]), float(mp[1])), 7, Vector3(1.25, 0.74, 1.15))
		# 유적지 입구 소박한 야간 바닥 등 2개 + 나무 안내 말뚝
		for lx_u: float in [-0.45, 2.15]:
			k.paint(RUST_IRON, 0.62, 0.55, 0.56)
			k.cyl(0.08, 0.55, Vector3(lx_u, base_y + 0.275, -5.65), "y", 6)
			k.glow(Color("#ffcf80"), 0.72, true)
			k.ball(0.11, Vector3(lx_u, base_y + 0.58, -5.65), 6)

	# 성터 안쪽 오래된 나무 한 그루 + 바깥쪽 작은 나무 한 그루
	_country_tree(k, Vector3(2.95, gy0, -0.75), 5.6, 1.88, 8401, LEAF_DARK, LEAF_MID)
	if lod == 0:
		_country_tree(k, Vector3(-5.65, base_y, -5.25), 4.2, 1.42, 8409, LEAF_MID, LEAF_WARM)
	return k



# ==============================================================================
# 13. windturbine_a (높이 80m 풍력 발전기, 날개는 고정)
#     터: 지상 기반 15.2x15.2m (16x16 안), 공중 날개 끝 높이 정확히 80.00m
# ==============================================================================
static func _windturbine_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var hub_y: float = 56.20               # 허브 중심 높이
	var blade_len: float = 23.80           # 56.20 + 23.80 = 80.00m!
	var turb_white := Color("#b8bcb8")     # 바랜 풍력 발전기 회백 도장 (새것처럼 눈부시지 않게)
	var turb_red := Color("#8c3028")       # 바랜 항공 경고 적색 띠 (rough 0.48)
	var tn: int = 18 if lod == 0 else (10 if lod == 1 else 6)

	# 1) 자갈 정비 마당 + 팔각 콘크리트 기초 패드 + 변압기 함
	k.paint(GRASS_DRY, 0.94, 0.0, 0.46)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.56)
	k.box(Vector3(12.2, 0.05, 12.2), Vector3(0.0, base_y + 0.025, 0.0), 0.0)
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	k.lathe([[0.0, 3.85], [0.55, 3.45], [0.85, 2.55]], Vector3(0.0, base_y, 0.0), "y", 8 if lod < 2 else 6, 0.5)

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(turb_white, 0.52, 0.18, 0.38)
		k.lathe([[0.85, 2.15], [hub_y - 0.8, 1.15]], Vector3.ZERO, "y", tn)
		k.box(Vector3(2.8, 2.6, 6.4), Vector3(0.0, hub_y, 0.6), 0.0)
		k.cone(1.25, 0.18, 2.4, Vector3(0.0, hub_y, -3.7), "z", 6)
		_turbine_blades(k, Vector3(0.0, hub_y, -3.1), blade_len, turb_white, turb_red, lod)
		return k

	# 2) 가늘어지는 55m 강철 원통 타워 (하단 이음 플랜지 + 점검문 + 계단, metal 0.05로 골판 오인 방지)
	var mast_n: int = 22 if lod == 0 else 10
	k.paint(turb_white, 0.50, 0.05, 0.38)
	k.lathe([
		[0.85, 2.22],
		[1.15, 2.15],
		[18.0, 1.82],
		[38.0, 1.44],
		[hub_y - 1.1, 1.14],
	], Vector3.ZERO, "y", mast_n, 0.7)
	# 타워 하단 점검 철문 + 계단 + 외등 + 중간 볼트 이음 링 3개 + 마당 울타리 (LOD 0)
	if lod == 0:
		k.paint(STEEL_DULL, 0.52, 0.60, 0.52)
		for sy: float in [14.0, 28.0, 42.0]:
			var sr: float = lerpf(2.15, 1.14, (sy - 1.15) / (hub_y - 2.25)) + 0.04
			k.cyl(sr, 0.14, Vector3(0.0, sy, 0.0), "y", mast_n)
		# 하단 출입문과 철제 계단 플랫폼 + 4단 계단
		k.paint(Color("#464d52"), 0.56, 0.55, 0.52)
		k.box(Vector3(0.95, 2.05, 0.36), Vector3(0.0, 2.15, -2.14), 0.0)
		k.paint(STEEL_GALV, 0.50, 0.65, 0.48)
		k.box(Vector3(1.55, 0.12, 0.95), Vector3(0.0, 1.10, -2.65), 0.0)
		for st: int in range(4):
			k.box(Vector3(0.92, 0.06, 0.24), Vector3(0.0, 0.28 + float(st) * 0.24, -3.95 + float(st) * 0.26), 0.0)
		for sx_r: float in [-0.72, 0.72]:
			k.cyl(0.03, 0.95, Vector3(sx_r, 1.60, -3.05), "y", 5)
			k.cyl(0.03, 0.95, Vector3(sx_r, 1.60, -2.25), "y", 5)
			k.box(Vector3(0.04, 0.04, 0.85), Vector3(sx_r, 2.05, -2.65), 0.0)
		k.glow(Color("#ffe4a0"), 0.78, true)
		k.ball(0.11, Vector3(0.0, 3.38, -2.30), 6)
		# 부지 외곽 아연도금 안전 울타리
		_wood_fence(k, Vector3(-6.1, base_y, -6.1), Vector3(-1.8, base_y, -6.1), 1.10, STEEL_DULL, false)
		_wood_fence(k, Vector3(1.8, base_y, -6.1), Vector3(6.1, base_y, -6.1), 1.10, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.1, base_y, -6.1), Vector3(6.1, base_y, 6.1), 1.10, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.1, base_y, 6.1), Vector3(-6.1, base_y, 6.1), 1.10, STEEL_DULL, false)
		_wood_fence(k, Vector3(-6.1, base_y, 6.1), Vector3(-6.1, base_y, -6.1), 1.10, STEEL_DULL, false)

	# 3) 상부 나셀(Nacelle) 하우징 + 냉각기 루버 + 풍향·풍속계 + 항공 장애등 + 스피너 노즈콘
	var nac_k: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, Vector3(0.0, hub_y, 0.65))
	k.paint(turb_white, 0.48, 0.05, 0.38)
	var nac_p: Array = MeshKit.body_profile(2.85, -1.35, 1.45, 0.58, 0.38, 6 if lod == 0 else 2)
	k.extrude(nac_p, -3.15, 3.65, 0.6)
	# 뒤쪽 방열 냉각기 블록 + 기상 센서 마스트 + 적색 야간 항공 경고등 2개 + 점검 난간(LOD 0)
	k.paint(STEEL_DULL, 0.54, 0.55, 0.48)
	k.box(Vector3(2.35, 0.75, 1.65), Vector3(0.0, 1.62, 2.45), 0.0)
	if lod == 0:
		for sx_nr: float in [-1.18, 1.18]:
			k.box(Vector3(0.05, 0.05, 3.6), Vector3(sx_nr, 2.25, 0.2), 0.0)
			for pz_nr: float in [-1.5, -0.3, 0.9, 2.0]:
				k.cyl(0.03, 0.85, Vector3(sx_nr, 1.82, pz_nr), "y", 5)
	for sx_a: float in [-0.72, 0.72]:
		k.cyl(0.045, 1.65, Vector3(sx_a, 2.45, 3.05), "y", 6)
		k.glow(Color("#ff3a28"), 0.96, true)
		k.ball(0.22, Vector3(sx_a, 3.36, 3.05), 6)
	k.xf = nac_k

	# 유선형 노즈콘 스피너 허브 (-Z 앞쪽)
	k.paint(turb_white, 0.46, 0.05, 0.36)
	k.lathe([
		[-4.95, 0.06],
		[-4.65, 0.52],
		[-4.10, 0.96],
		[-3.45, 1.24],
		[-2.45, 1.28],
	], Vector3(0.0, hub_y, 0.0), "z", mast_n, 0.8)

	# 4) 3개 에어포일 고정 날개 (위쪽 날개 끝 정확히 y = 80.00m!)
	_turbine_blades(k, Vector3(0.0, hub_y, -3.15), blade_len, turb_white, turb_red, lod)

	# 5) 지상 소형 승압 변압기 키오스크 + 보호 볼라드 (x = 4.5, z = 4.2)
	k.paint(STONE_DARK, 0.88, 0.0, 0.58)
	k.box(Vector3(2.65, 0.24, 2.15), Vector3(4.55, base_y + 0.12, 4.25), 0.0)
	k.paint(Color("#546158"), 0.56, 0.35, 0.48)
	k.box(Vector3(2.35, 1.85, 1.80), Vector3(4.55, base_y + 0.24 + 0.925, 4.25), 0.0)
	k.paint(STEEL_DULL, 0.52, 0.55, 0.50)
	k.box(Vector3(2.50, 0.14, 1.95), Vector3(4.55, base_y + 2.14, 4.25), 0.0)
	if lod == 0:
		# 변압기 방열핀 + 보호 볼라드 4개 + 지중 케이블 배관
		k.paint(Color("#3a423d"), 0.58, 0.50, 0.52)
		for fi: int in range(6):
			k.box(Vector3(0.06, 1.35, 0.22), Vector3(3.65 + float(fi) * 0.36, base_y + 1.15, 3.28), 0.0)
		k.paint(Color("#a88430"), 0.50, 0.35, 0.46)
		for bx_v: float in [3.15, 5.95]:
			for bz_v: float in [2.95, 5.55]:
				k.cyl(0.065, 0.85, Vector3(bx_v, base_y + 0.425, bz_v), "y", 6)
	return k


# 3개 에어포일 테이퍼 풍력 날개 도우미 (0도, 120도, 240도 고정, 매끈한 복합소재 도장 metal=0.05!)
static func _turbine_blades(k: MeshKit, hub: Vector3, length: float, col: Color, tip_col: Color, lod: int) -> void:
	var prof_n: int = 16 if lod == 0 else (6 if lod == 1 else 4)
	var stations: Array = [
		[0.0, 0.46, 0.46, 0.0],
		[length * 0.08, 0.52, 0.44, 0.14],
		[length * 0.16, 0.78, 0.36, 0.28],
		[length * 0.28, 1.12, 0.28, 0.22],
		[length * 0.44, 0.96, 0.23, 0.17],
		[length * 0.62, 0.74, 0.18, 0.12],
		[length * 0.82, 0.48, 0.13, 0.08],
	] if lod == 0 else [
		[0.0, 0.48, 0.42, 0.0],
		[length * 0.30, 1.05, 0.26, 0.18],
		[length * 0.82, 0.46, 0.12, 0.06],
	]
	var tip_st: Array = [
		[length * 0.82, 0.48, 0.13, 0.08],
		[length * 0.91, 0.36, 0.10, 0.06],
		[length * 0.97, 0.22, 0.07, 0.04],
		[length, 0.08, 0.04, 0.02],
	] if lod == 0 else [
		[length * 0.82, 0.46, 0.12, 0.06],
		[length, 0.08, 0.04, 0.02],
	]
	for b_i: int in range(3):
		var ang: float = float(b_i) * (TAU / 3.0)
		var bk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, ang), hub)
		# 흰색 주 날개 구간 (0% .. 82%, 매끈한 복합소재 도장)
		k.paint(col, 0.46, 0.05, 0.36)
		_loft_blade_part(k, stations, prof_n)
		# 항공 경고 적색 팁 구간 (82% .. 100%)
		k.paint(tip_col, 0.46, 0.05, 0.36)
		_loft_blade_part(k, tip_st, prof_n)
		k.xf = bk


static func _loft_blade_part(k: MeshKit, sts: Array, segs: int) -> void:
	var rings: Array = []
	for st: Array in sts:
		var y: float = float(st[0])
		var rx: float = float(st[1])
		var rz: float = float(st[2])
		var twist: float = float(st[3])
		var cs: float = cos(twist)
		var sn: float = sin(twist)
		var ring: Array = []
		for j: int in range(segs):
			var a: float = TAU * float(j) / float(segs)
			# 앞전은 둥글고 뒷전은 약간 뾰족한 에어포일 단면
			var lx: float = cos(a) * rx
			var lz: float = sin(a) * rz * (1.0 - 0.25 * maxf(0.0, -cos(a)))
			var wx: float = lx * cs - lz * sn
			var wz: float = lx * sn + lz * cs
			ring.append(Vector3(wx, y, wz))
		rings.append(ring)
	k.loft(rings, true, true, true, 0.9)


# ==============================================================================
# 14. solar_a (태양광 판 밭)
#     터: 15.2x15.2m (16x16 안), 앞 -Z, 높이 ~3.2m
# ==============================================================================
static func _solar_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var pv_cell := Color("#152438")        # 깊은 남청 태양전지 유리셀 (rough 0.08 -> 맑은 유리 반사)
	var pv_frame := Color("#8a9196")       # 바랜 알루미늄 패널 테두리
	var tilt_ang: float = -0.46            # 앞(-Z)으로 26도 기울어 햇빛을 받음

	# 1) 마른 들판 + 자갈 정비 바닥
	k.paint(GRASS_DRY, 0.94, 0.0, 0.48)
	k.box(Vector3(15.2, base_y, 15.2), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(GRAVEL_PALE, 0.94, 0.0, 0.56)
	k.box(Vector3(13.8, 0.04, 13.8), Vector3(0.0, base_y + 0.02, 0.0), 0.0)

	# 4열 대형 태양광 패널 어레이 (z = -4.6, -1.5, +1.6, +4.7)
	var row_zs: Array = [-4.55, -1.45, 1.65, 4.75]

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		for rz: float in row_zs:
			var rk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt_ang), Vector3(0.6, base_y + 1.18, rz))
			k.paint(pv_frame, 0.50, 0.65, 0.44)
			k.box(Vector3(11.6, 0.10, 2.05), Vector3.ZERO, 0.0)
			k.paint(pv_cell, 0.08, 0.25, 0.30)
			k.box(Vector3(11.4, 0.06, 1.92), Vector3(0.0, 0.06, 0.0), 0.0)
			k.xf = rk
		k.paint(STEEL_DULL, 0.56, 0.55, 0.50)
		k.box(Vector3(1.4, 1.7, 1.2), Vector3(-5.8, base_y + 0.85, -4.4), 0.0)
		return k

	# 2) 4열 태양광 패널 + 아연도금 강철 지주 + 패널 격자 프레임
	for r_idx: int in range(row_zs.size()):
		var rz: float = float(row_zs[r_idx])
		var row_x: float = 0.75 if r_idx == 0 else 0.0
		var row_w: float = 10.6 if r_idx == 0 else 12.2
		var n_posts: int = 5 if lod == 0 else 3
		# 지면 콘크리트 기초 + 아연도금 강철 H지주 + 뒷받침 경사 버팀대
		for p: int in range(n_posts):
			var px: float = row_x - row_w * 0.44 + float(p) * (row_w * 0.88 / float(n_posts - 1))
			k.paint(STONE_DARK, 0.88, 0.0, 0.58)
			k.box(Vector3(0.32, 0.18, 0.32), Vector3(px, base_y + 0.09, rz), 0.0)
			k.paint(STEEL_GALV, 0.50, 0.65, 0.48)
			k.box(Vector3(0.10, 1.20, 0.10), Vector3(px, base_y + 0.62, rz), 0.0)
			if lod == 0:
				k.tube([Vector3(px, base_y + 0.30, rz + 0.05), Vector3(px, base_y + 1.48, rz + 0.62)], 0.032, 4)
				k.tube([Vector3(px, base_y + 0.30, rz - 0.05), Vector3(px, base_y + 0.85, rz - 0.56)], 0.032, 4)
		# 기울어진 태양광 패널 판 + 수평 레일 + 개별 모듈 알루미늄 격자 프레임(LOD 0)
		var rk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt_ang), Vector3(row_x, base_y + 1.22, rz))
		k.paint(STEEL_DULL, 0.52, 0.62, 0.48)
		for oz: float in [-0.55, 0.55]:
			k.box(Vector3(row_w - 0.10, 0.09, 0.09), Vector3(0.0, -0.07, oz), 0.0)
		k.paint(pv_frame, 0.48, 0.65, 0.44)
		k.box(Vector3(row_w, 0.08, 2.08), Vector3.ZERO, 0.0)
		k.paint(pv_cell, 0.08, 0.25, 0.30)
		k.box(Vector3(row_w - 0.16, 0.05, 1.94), Vector3(0.0, 0.045, 0.0), 0.0)
		if lod == 0:
			# 가로 중앙 분할 바 + 10~12장 개별 모듈 세로 알루미늄 프레임
			k.paint(pv_frame, 0.46, 0.68, 0.40)
			k.box(Vector3(row_w - 0.06, 0.035, 0.06), Vector3(0.0, 0.072, 0.0), 0.0)
			var n_mods: int = 10 if r_idx == 0 else 12
			for m: int in range(1, n_mods):
				var mx: float = -row_w * 0.5 + float(m) * (row_w / float(n_mods))
				k.box(Vector3(0.055, 0.035, 2.04), Vector3(mx, 0.072, 0.0), 0.0)
		k.xf = rk

	# 3) 좌측 앞 인버터·배전반 캐비닛 + 소형 야간 보안등 + 부지 외곽 말뚝 울타리
	var ix: float = -5.75
	var iz: float = -4.65
	k.paint(STONE_DARK, 0.88, 0.0, 0.58)
	k.box(Vector3(1.85, 0.22, 1.45), Vector3(ix, base_y + 0.11, iz), 0.0)
	k.paint(STEEL_GALV, 0.52, 0.55, 0.48)
	k.box(Vector3(1.45, 1.65, 1.05), Vector3(ix, base_y + 0.22 + 0.825, iz), 0.0)
	k.paint(STEEL_DULL, 0.54, 0.58, 0.50)
	k.box(Vector3(1.56, 0.10, 1.16), Vector3(ix, base_y + 1.92, iz), 0.0)
	# 야간 녹색 가동 표시등 + 짧은 보안등 기둥
	k.glow(Color("#48ff7a"), 0.85, true)
	k.box(Vector3(0.12, 0.12, 0.06), Vector3(ix - 0.35, base_y + 1.42, iz - 0.54), 0.0)
	k.paint(STEEL_DULL, 0.54, 0.62, 0.50)
	k.cyl(0.06, 3.05, Vector3(-6.45, base_y + 1.525, -5.85), "y", 6)
	k.glow(Color("#e8f2ff"), 0.80, true)
	k.box(Vector3(0.32, 0.08, 0.18), Vector3(-6.32, base_y + 3.02, -5.85), 0.0)
	if lod == 0:
		# 인버터 케이블 전선관 + 방열 루버
		k.paint(RUST_IRON, 0.60, 0.55, 0.54)
		for cx_p: float in [-0.35, 0.0, 0.35]:
			k.cyl(0.035, 0.95, Vector3(ix + cx_p, base_y + 0.50, iz + 0.58), "y", 5)
		# 부지 외곽 아연도금 철제 울타리
		_wood_fence(k, Vector3(-6.8, base_y, -6.8), Vector3(-2.6, base_y, -6.8), 1.25, STEEL_DULL, false)
		_wood_fence(k, Vector3(0.4, base_y, -6.8), Vector3(6.8, base_y, -6.8), 1.25, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.8, base_y, -6.8), Vector3(6.8, base_y, 6.8), 1.25, STEEL_DULL, false)
		_wood_fence(k, Vector3(6.8, base_y, 6.8), Vector3(-6.8, base_y, 6.8), 1.25, STEEL_DULL, false)
		_wood_fence(k, Vector3(-6.8, base_y, 6.8), Vector3(-6.8, base_y, -6.8), 1.25, STEEL_DULL, false)
	return k


# ==============================================================================
# 15. pylon_a (송전탑 30m, 폭 8m)
#     터: 기초 6.2x6.2m (16x16 안), 완금 폭 정확히 8.00m, 총 높이 정확히 30.00m
# ==============================================================================
static func _pylon_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var steel_col := Color("#7b8286")       # 바랜 아연도금 송전탑 강철
	var steel_dark := Color("#5b6166")
	var ins_col := Color("#465d63")         # 바랜 청회색 유리·자기 애자
	var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

	# 송전탑 단계별 높이·반폭 테이블 (y=0.0..27.4m 본체 + y=27.4..30.0m 피뢰침 정점!)
	var levels: Array = [
		[0.45, 2.45],
		[5.20, 1.98],
		[10.20, 1.54],
		[15.40, 1.18],
		[20.20, 0.96],
		[24.60, 0.78],
		[27.40, 0.62],
	]

	# 콘크리트 앵커 기초 4개 (지면 y=0..0.55)
	k.paint(STONE_DARK, 0.88, 0.0, 0.60)
	for c: Vector2 in corners:
		k.box(Vector3(0.95, 0.55, 0.95), Vector3(c.x * 2.45, 0.275, c.y * 2.45), 0.0)

	# 완금 3단 치수: [y높이, 한쪽 반폭(최대 3.96m + 튜브 반지름 -> 전체 폭 정확히 8.00m!), 트러스 높이]
	var arms: Array = [
		[16.80, 3.60, 1.25],
		[21.60, 3.96, 1.35],
		[26.20, 3.22, 1.15],
	]

	# LOD 2 초경량 실루엣 (<= 300 삼각형)
	if lod == 2:
		k.paint(steel_col, 0.52, 0.65, 0.48)
		for c: Vector2 in corners:
			k.tube([Vector3(c.x * 2.45, 0.45, c.y * 2.45), Vector3(c.x * 1.18, 15.4, c.y * 1.18), Vector3(0.0, 29.96, 0.0)], 0.14, 3)
		for ar: Array in arms:
			var ay: float = float(ar[0])
			var aw: float = float(ar[1])
			k.box(Vector3(aw * 2.0, 0.34, 0.42), Vector3(0.0, ay, 0.0), 0.0)
			k.paint(ins_col, 0.35, 0.15, 0.36)
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.26, 1.45, 0.26), Vector3(sx * (aw - 0.16), ay - 0.85, 0.0), 0.0)
			k.paint(steel_col, 0.52, 0.65, 0.48)
		return k

	# LOD 1 경량 격자 송전탑 (<= 25% of LOD 0: 연속 다리 4개 + 수평 링 4단 + X가새 2단 + 경량 완금/애자)
	if lod == 1:
		k.paint(steel_col, 0.50, 0.68, 0.48)
		for c: Vector2 in corners:
			k.tube([Vector3(c.x * 2.45, 0.45, c.y * 2.45), Vector3(c.x * 1.18, 15.4, c.y * 1.18), Vector3(c.x * 0.62, 27.4, c.y * 0.62), Vector3(0.0, 29.85, 0.0)], 0.12, 4)
		for lv_i: int in [1, 3, 5, 6]:
			var ly: float = float(levels[lv_i][0])
			var lr: float = float(levels[lv_i][1])
			for side: int in range(4):
				var ca: Vector2 = corners[side]
				var cb: Vector2 = corners[(side + 1) % 4]
				k.tube([Vector3(ca.x * lr, ly, ca.y * lr), Vector3(cb.x * lr, ly, cb.y * lr)], 0.065, 3)
		for ar: Array in arms:
			var ay: float = float(ar[0])
			var aw: float = float(ar[1])
			var ah: float = float(ar[2])
			var body_r: float = lerpf(1.18, 0.62, clampf((ay - 15.4) / 12.0, 0.0, 1.0))
			for sx: float in [-1.0, 1.0]:
				var tip := Vector3(sx * aw, ay, 0.0)
				k.tube([Vector3(sx * body_r, ay, 0.0), tip], 0.09, 4)
				k.tube([Vector3(sx * body_r, ay + ah, 0.0), tip], 0.08, 4)
				k.paint(ins_col, 0.34, 0.18, 0.34)
				k.cyl(0.16, 1.55, Vector3(sx * (aw - 0.16), ay - 0.82, 0.0), "y", 5)
				k.paint(steel_col, 0.50, 0.68, 0.48)
		k.glow(Color("#ff3a28"), 0.94, true)
		k.ball(0.18, Vector3(0.0, 29.82, 0.0), 5)
		return k

	# 1) 4개 주 강철 다리 기둥 + 6단 수평 보 + 4면 X자 격자 트러스
	var seg_l: int = 5 if lod == 0 else 4
	k.paint(steel_col, 0.50, 0.68, 0.48)
	for i: int in range(levels.size() - 1):
		var y0: float = float(levels[i][0])
		var r0: float = float(levels[i][1])
		var y1: float = float(levels[i + 1][0])
		var r1: float = float(levels[i + 1][1])
		# 4개 모서리 주 기둥 구간
		for c: Vector2 in corners:
			k.tube([Vector3(c.x * r0, y0, c.y * r0), Vector3(c.x * r1, y1, c.y * r1)], 0.13 if i < 2 else 0.10, seg_l)
		# 상단 수평 링 거더
		for side: int in range(4):
			var ca: Vector2 = corners[side]
			var cb: Vector2 = corners[(side + 1) % 4]
			k.tube([Vector3(ca.x * r1, y1, ca.y * r1), Vector3(cb.x * r1, y1, cb.y * r1)], 0.07, 4)
		# 4면 X자 대각 격자 가새 (LOD 0: 전체 6단, LOD 1: 짝수 단만 유지해 25% 이하 확보)
		if lod == 0 or i % 2 == 0:
			k.paint(steel_dark, 0.54, 0.65, 0.52)
			for side: int in range(4):
				var ca: Vector2 = corners[side]
				var cb: Vector2 = corners[(side + 1) % 4]
				k.tube([Vector3(ca.x * r0, y0, ca.y * r0), Vector3(cb.x * r1, y1, cb.y * r1)], 0.048, 4)
				k.tube([Vector3(cb.x * r0, y0, cb.y * r0), Vector3(ca.x * r1, y1, ca.y * r1)], 0.048, 4)
			k.paint(steel_col, 0.50, 0.68, 0.48)

	# 최상단 피뢰 지선(Earth-wire Peak) 삼각 뿔 + 빨간 항공 장애등 (정확히 30.00m!)
	var top_r: float = 0.62
	var top_y: float = 27.40
	for c: Vector2 in corners:
		k.tube([Vector3(c.x * top_r, top_y, c.y * top_r), Vector3(0.0, 29.75, 0.0)], 0.08, 4)
	k.glow(Color("#ff3a28"), 0.94, true)
	k.ball(0.18, Vector3(0.0, 29.82, 0.0), 6)

	# 2) 3단 뾰족한 트러스 완금(Cross-arms, 중부 최대 폭 정확히 8.00m!) + 현수 애자(Insulators) 6개
	for ar: Array in arms:
		var ay: float = float(ar[0])
		var aw: float = float(ar[1])
		var ah: float = float(ar[2])
		var body_r: float = lerpf(1.18, 0.62, clampf((ay - 15.4) / 12.0, 0.0, 1.0))
		k.paint(steel_col, 0.50, 0.68, 0.48)
		for sx: float in [-1.0, 1.0]:
			var tip := Vector3(sx * aw, ay, 0.0)
			# 하부 수평 주보 2줄 + 상부 경사 인장보 2줄 (뾰족한 진짜 송전탑 완금 실루엣!)
			for sz: float in [-1.0, 1.0]:
				var bot_in := Vector3(sx * body_r, ay, sz * body_r)
				var top_in := Vector3(sx * body_r, ay + ah, sz * body_r)
				k.tube([bot_in, tip], 0.075, 4)
				k.tube([top_in, tip], 0.068, 4)
			if lod == 0:
				# 완금 내부 대각 트러스 웹 + 수직 보강재
				var mid_x: float = sx * (body_r + aw) * 0.52
				k.paint(steel_dark, 0.54, 0.65, 0.52)
				k.tube([Vector3(mid_x, ay, -body_r * 0.45), Vector3(mid_x, ay + ah * 0.46, -body_r * 0.45)], 0.038, 4)
				k.tube([Vector3(mid_x, ay, body_r * 0.45), Vector3(mid_x, ay + ah * 0.46, body_r * 0.45)], 0.038, 4)
				k.tube([Vector3(mid_x, ay, -body_r * 0.45), Vector3(mid_x, ay, body_r * 0.45)], 0.038, 4)
			# 완금 끝 아래로 매달린 현수 애자(Insulator String) — 다단 리브 자기 디스크!
			var ins_x: float = sx * (aw - 0.16)
			k.paint(ins_col, 0.34, 0.18, 0.34)
			if lod == 0:
				k.cyl(0.055, 1.65, Vector3(ins_x, ay - 0.85, 0.0), "y", 6)
				for di: int in range(6):
					k.cyl(0.18, 0.09, Vector3(ins_x, ay - 0.28 - float(di) * 0.22, 0.0), "y", 8)
				# 하부 전선 고정 클램프 요크
				k.paint(STEEL_DULL, 0.50, 0.65, 0.48)
				k.box(Vector3(0.24, 0.18, 0.32), Vector3(ins_x, ay - 1.68, 0.0), 0.0)
			else:
				k.cyl(0.16, 1.55, Vector3(ins_x, ay - 0.82, 0.0), "y", 5)

	# 3) 하부 점검 사다리 + 등반 방지 안전 가드 + 위험 표지 도형판 (LOD 0)
	if lod == 0:
		k.paint(steel_dark, 0.56, 0.62, 0.54)
		var l0 := Vector3(-2.45, 0.55, -2.45)
		var l1 := Vector3(-1.18, 15.40, -1.18)
		for st: int in range(1, 24):
			var p: Vector3 = l0.lerp(l1, float(st) / 24.0)
			k.box(Vector3(0.38, 0.04, 0.04), p + Vector3(-0.14, 0.0, 0.0), 0.0)
		# 하부 노란/빨간 고압 경고 도형 표지판 (글자 없음)
		k.paint(Color("#a88430"), 0.52, 0.15, 0.44)
		k.box(Vector3(0.68, 0.52, 0.08), Vector3(0.0, 3.65, -2.14), 0.0)
		k.paint(Color("#25272a"), 0.60, 0.10, 0.48)
		k.cone(0.16, 0.02, 0.34, Vector3(0.0, 3.65, -2.19), "y", 3)
	return k
