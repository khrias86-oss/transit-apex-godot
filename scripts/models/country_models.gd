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
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"farmhouse_a": return _farmhouse_a(lod)
		"barn_a": return _barn_a(lod)
		"silo_a": return _silo_a(lod)
		"windmill_a": return _windmill_a(lod)
		"greenhouse_a": return _greenhouse_a(lod)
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
