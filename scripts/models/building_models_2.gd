extends RefCounted

# 1950년대 주거 및 소규모 상가 (12종):
# house (a, b, c), row (a, b, c), shop (a, b, c), tenement (a, b, c)

const B := preload("res://scripts/models/building_models.gd")


static func names() -> Array:
	return [
		"b1950_house_a", "b1950_house_b", "b1950_house_c",
		"b1950_row_a", "b1950_row_b", "b1950_row_c",
		"b1950_shop_a", "b1950_shop_b", "b1950_shop_c",
		"b1950_tenement_a", "b1950_tenement_b", "b1950_tenement_c"
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b1950_house_a": return _house_a(lod)
		"b1950_house_b": return _house_b(lod)
		"b1950_house_c": return _house_c(lod)
		"b1950_row_a": return _row_a(lod)
		"b1950_row_b": return _row_b(lod)
		"b1950_row_c": return _row_c(lod)
		"b1950_shop_a": return _shop_a(lod)
		"b1950_shop_b": return _shop_b(lod)
		"b1950_shop_c": return _shop_c(lod)
		"b1950_tenement_a": return _tenement_a(lod)
		"b1950_tenement_b": return _tenement_b(lod)
		"b1950_tenement_c": return _tenement_c(lod)
	return null


# ===== 1950 주택 A: 적벽돌 + 크림 회벽 2층 박공지붕, 도머, 현관 포치, 피켓 울타리 =====
static func _house_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.15)
	k.box(Vector3(13.4, 0.12, 13.4), Vector3(0.0, 0.06, 0.0), 0.0)
	k.paint(B.GRANITE, 0.82, 0.0, 0.35)
	k.box(Vector3(1.55, 0.15, 4.4), Vector3(0.0, 0.075, -4.5), 0.0)
	k.paint(B.GRANITE, 0.78, 0.0, 0.42)
	k.box(Vector3(9.4, 0.58, 7.6), Vector3(0.0, 0.29, 0.7), 0.03 if lod == 0 else 0.0)

	B.facade_block(k, Vector2(0.0, 0.7), 9.0, 7.2, 0.58, 1, 2.85, 3, 2, B.BRICK_RED, 0.84, 0.40, B.TRIM_CREAM, 101, {
		"recess": 0.20, "pier_w": 0.75, "corner_w": 0.85, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.20, "lit_ratio": 0.50, "shutters": true, "shutter_col": B.TRIM_GREEN, "sides": [1, 2, 3]
	})
	if lod < 2:
		k.paint(B.BRICK_RED, 0.84, 0.0, 0.40)
		k.box(Vector3(9.0, 2.85, 0.32), Vector3(0.0, 0.58 + 1.425, -2.74), 0.0)
		for sx: float in [-2.85, 2.85]:
			B.window_unit(k, Vector3(sx, 0.58 + 1.56, -2.90), 0.0, 1.18, 1.56, B.TRIM_CREAM, sx < 0.0, 0, B.TRIM_GREEN, true)
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.26)
	k.box(Vector3(9.26, 0.20, 7.46), Vector3(0.0, 3.45, 0.7), 0.02 if lod == 0 else 0.0)
	B.facade_block(k, Vector2(0.0, 0.7), 9.0, 7.2, 3.55, 1, 2.75, 3, 2, B.STUCCO_CREAM, 0.80, 0.26, B.TRIM_WHITE, 102, {
		"recess": 0.20, "pier_w": 0.75, "corner_w": 0.85, "sill_h": 0.72, "head_h": 0.42,
		"max_win_w": 1.18, "lit_ratio": 0.45, "shutters": true, "shutter_col": B.TRIM_GREEN
	})
	B.gable_roof(k, 0.0, 0.7, 9.0, 7.2, 6.30, 3.05, B.ROOF_TILE, B.STUCCO_CREAM, B.TRIM_WHITE, "x", 0.48)
	B.dormer(k, Vector3(-2.1, 7.55, -1.75), 0.0, 1.25, 1.38, 1.55, B.STUCCO_CREAM, B.ROOF_TILE, true)
	B.dormer(k, Vector3(2.1, 7.55, -1.75), 0.0, 1.25, 1.38, 1.55, B.STUCCO_CREAM, B.ROOF_TILE, false)
	if lod == 0:
		for sx: float in [-1.0, 1.0]:
			B.window_unit(k, Vector3(sx * 4.50, 7.35, 0.7), PI * 0.5 if sx < 0.0 else -PI * 0.5, 0.85, 1.05, B.TRIM_WHITE, sx > 0.0, 0, Color(0, 0, 0, 0), true)
	B.chimney(k, Vector3(3.2, 6.4, 2.1), 0.88, 0.88, 3.75, B.BRICK_RED, 2)

	# 현관 포치
	k.paint(B.GRANITE, 0.76, 0.0, 0.36)
	k.box(Vector3(3.4, 0.56, 2.0), Vector3(0.0, 0.28, -3.85), 0.02 if lod == 0 else 0.0)
	if lod < 2:
		for st: int in range(3):
			var sd: float = 0.92 - float(st) * 0.26
			k.box(Vector3(1.65, 0.16, sd), Vector3(0.0, 0.08 + float(st) * 0.16, -4.85 - sd * 0.5), 0.0)
		k.paint(B.TRIM_WHITE, 0.55, 0.0, 0.18)
		for sx: float in [-1.45, 1.45]:
			k.box(Vector3(0.18, 2.75, 0.18), Vector3(sx, 0.56 + 1.375, -4.68), 0.0)
		B.fence_segment(k, Vector3(-1.45, 0.56, -4.68), Vector3(-1.45, 0.56, -2.95), 0.82, B.TRIM_WHITE, true, 0.36)
		B.fence_segment(k, Vector3(1.45, 0.56, -4.68), Vector3(1.45, 0.56, -2.95), 0.82, B.TRIM_WHITE, true, 0.36)
		B.fence_segment(k, Vector3(-1.45, 0.56, -4.68), Vector3(-0.82, 0.56, -4.68), 0.82, B.TRIM_WHITE, true, 0.36)
		B.fence_segment(k, Vector3(0.82, 0.56, -4.68), Vector3(1.45, 0.56, -4.68), 0.82, B.TRIM_WHITE, true, 0.36)
		B.gable_roof(k, 0.0, -3.82, 3.4, 2.15, 3.30, 0.95, B.ROOF_TILE, B.TRIM_WHITE, B.TRIM_WHITE, "z", 0.25)
		k.paint(Color("#4c2e1c"), 0.56, 0.0, 0.22)
		k.box(Vector3(1.12, 2.22, 0.14), Vector3(0.0, 0.58 + 1.11, -2.92), 0.0)
		B.set_glass(k, true, 0, 0.30)
		k.box(Vector3(0.68, 0.62, 0.06), Vector3(0.0, 0.58 + 1.62, -2.98), 0.0)
		if lod == 0:
			k.iron()
			k.box(Vector3(0.14, 0.22, 0.16), Vector3(0.78, 2.45, -2.98), 0.0)
			k.glow(Color("#ffe2a0"), 0.78, true)
			k.box(Vector3(0.10, 0.14, 0.10), Vector3(0.78, 2.43, -3.03), 0.0)

	B.fence_segment(k, Vector3(-6.4, 0.10, -6.4), Vector3(-1.0, 0.10, -6.4), 0.88, B.TRIM_WHITE, true, 0.44)
	B.fence_segment(k, Vector3(1.0, 0.10, -6.4), Vector3(6.4, 0.10, -6.4), 0.88, B.TRIM_WHITE, true, 0.44)
	B.fence_segment(k, Vector3(-6.4, 0.10, -6.4), Vector3(-6.4, 0.10, 6.4), 0.80, B.TRIM_CREAM, false)
	B.fence_segment(k, Vector3(6.4, 0.10, -6.4), Vector3(6.4, 0.10, 6.4), 0.80, B.TRIM_CREAM, false)
	B.fence_segment(k, Vector3(-6.4, 0.10, 6.4), Vector3(6.4, 0.10, 6.4), 0.80, B.TRIM_CREAM, false)
	B.bush(k, Vector3(-3.4, 0.12, -3.6), 0.56, 11, B.FOLIAGE_B)
	B.bush(k, Vector3(3.4, 0.12, -3.6), 0.54, 12, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(-5.1, 0.12, 4.4), 5.6, 1.75, 101, B.FOLIAGE_A, B.FOLIAGE_B)
	return k


# ===== 1950 주택 B: L자형 교차 박공 코티지 (황토 회벽 + 석조 기단, 돌출 베이창, 석조 담장) =====
static func _house_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.16)
	k.box(Vector3(13.4, 0.12, 13.4), Vector3(0.0, 0.06, 0.0), 0.0)
	k.paint(B.SANDSTONE, 0.82, 0.0, 0.34)
	k.box(Vector3(1.5, 0.15, 4.8), Vector3(1.4, 0.075, -4.2), 0.0)
	# 석재 기단
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.44)
	k.box(Vector3(9.8, 0.52, 6.2), Vector3(0.0, 0.26, 1.8), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(4.8, 0.52, 4.2), Vector3(-2.5, 0.26, -2.2), 0.02 if lod == 0 else 0.0)
	# 본채 (2층 황토 회벽, 가로 박공)
	B.facade_block(k, Vector2(0.0, 1.8), 9.4, 5.8, 0.52, 2, 2.75, 3, 2, B.STUCCO_OCHRE, 0.82, 0.32, B.TRIM_CREAM, 111, {
		"recess": 0.20, "pier_w": 0.72, "corner_w": 0.80, "sill_h": 0.75, "head_h": 0.40,
		"max_win_w": 1.15, "lit_ratio": 0.46, "shutters": true, "shutter_col": B.BROWNSTONE
	})
	B.gable_roof(k, 0.0, 1.8, 9.4, 5.8, 6.02, 2.85, B.ROOF_SLATE, B.STUCCO_OCHRE, B.TRIM_CREAM, "x", 0.45)
	# 왼쪽 돌출 L자 날개 (앞으로 뻗은 교차 박공)
	B.facade_block(k, Vector2(-2.5, -2.0), 4.4, 3.8, 0.52, 2, 2.75, 1, 1, B.STUCCO_OCHRE, 0.82, 0.32, B.TRIM_CREAM, 112, {
		"recess": 0.20, "pier_w": 0.65, "corner_w": 0.72, "sill_h": 0.75, "head_h": 0.40,
		"max_win_w": 1.40, "lit_ratio": 0.65, "sides": [0, 2, 3]
	})
	B.gable_roof(k, -2.5, -1.6, 4.4, 4.6, 6.02, 2.45, B.ROOF_SLATE, B.STUCCO_OCHRE, B.TRIM_CREAM, "z", 0.40)
	# 외벽 석조 굴뚝 (측면 돌출)
	B.chimney(k, Vector3(-4.95, 0.52, 1.8), 0.95, 1.25, 8.95, B.BRICK_OCHRE, 2)
	# 안쪽 코너 현관 지붕과 문 (오른쪽 앞)
	if lod < 2:
		k.paint(B.GRANITE, 0.78, 0.0, 0.36)
		k.box(Vector3(2.8, 0.50, 2.0), Vector3(1.4, 0.25, -2.1), 0.0)
		for st: int in range(3):
			var sd: float = 0.85 - float(st) * 0.24
			k.box(Vector3(1.45, 0.15, sd), Vector3(1.4, 0.075 + float(st) * 0.15, -3.1 - sd * 0.5), 0.0)
		k.paint(B.TIMBER_WARM, 0.68, 0.0, 0.25)
		for sx: float in [0.2, 2.6]:
			k.box(Vector3(0.18, 2.55, 0.18), Vector3(sx, 0.50 + 1.275, -2.95), 0.0)
		# 경사 현관 지붕
		var pkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(1.4, 3.25, -2.15))
		k.paint(B.ROOF_SLATE, 0.72, 0.05, 0.35)
		k.box(Vector3(3.2, 0.18, 2.55), Vector3.ZERO, 0.0)
		k.xf = pkeep
		# 현관문 & 등
		k.paint(B.TRIM_GREEN, 0.58, 0.0, 0.22)
		k.box(Vector3(1.08, 2.15, 0.14), Vector3(1.4, 0.52 + 1.075, -1.14), 0.0)
		if lod == 0:
			k.glow(Color("#ffe2a0"), 0.76, true)
			k.box(Vector3(0.14, 0.20, 0.14), Vector3(2.2, 2.38, -1.20), 0.0)
	# 낮은 석재 담장 + 마당 나무
	B.fence_segment(k, Vector3(-6.4, 0.10, -6.3), Vector3(0.4, 0.10, -6.3), 0.76, B.SANDSTONE, false)
	B.fence_segment(k, Vector3(2.4, 0.10, -6.3), Vector3(6.4, 0.10, -6.3), 0.76, B.SANDSTONE, false)
	B.fence_segment(k, Vector3(-6.4, 0.10, -6.3), Vector3(-6.4, 0.10, 6.3), 0.76, B.SANDSTONE, false)
	B.fence_segment(k, Vector3(6.4, 0.10, -6.3), Vector3(6.4, 0.10, 6.3), 0.76, B.SANDSTONE, false)
	B.fence_segment(k, Vector3(-6.4, 0.10, 6.3), Vector3(6.4, 0.10, 6.3), 0.76, B.SANDSTONE, false)
	B.bush(k, Vector3(-2.5, 0.12, -4.5), 0.62, 21, B.FOLIAGE_A)
	B.tree_organic(k, Vector3(4.8, 0.12, -4.2), 5.8, 1.85, 112, B.FOLIAGE_B, B.FOLIAGE_A)
	return k


# ===== 1950 주택 C: 슬레이트 블루 목조 크래프츠맨 2.5층 주택 (넓은 전면 베란다 + 모임지붕 + 차고) =====
static func _house_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.15)
	k.box(Vector3(13.4, 0.12, 13.4), Vector3(0.0, 0.06, 0.0), 0.0)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.35)
	k.box(Vector3(2.8, 0.14, 5.4), Vector3(4.1, 0.07, -3.6), 0.0)
	k.paint(B.GRANITE, 0.78, 0.0, 0.42)
	k.box(Vector3(8.4, 0.60, 7.8), Vector3(-1.2, 0.30, 0.9), 0.02 if lod == 0 else 0.0)
	# 본채 2층 슬레이트 블루 외벽
	B.facade_block(k, Vector2(-1.2, 0.9), 8.0, 7.4, 0.60, 2, 2.72, 3, 2, B.STUCCO_SLATE, 0.78, 0.25, B.TRIM_WHITE, 121, {
		"recess": 0.19, "pier_w": 0.68, "corner_w": 0.74, "sill_h": 0.74, "head_h": 0.40,
		"max_win_w": 1.12, "lit_ratio": 0.48
	})
	# 모임지붕 + 전면 큰 도머
	B.hip_roof(k, -1.2, 0.9, 8.0, 7.4, 6.04, 2.95, B.ROOF_DARK_TILE, B.TRIM_WHITE, 0.55)
	B.dormer(k, Vector3(-1.2, 7.35, -1.75), 0.0, 2.15, 1.35, 1.75, B.STUCCO_SLATE, B.ROOF_DARK_TILE, true)
	B.chimney(k, Vector3(-4.1, 6.2, 1.8), 0.85, 0.85, 3.3, B.BRICK_DARK, 1)
	# 넓은 전면 베란다 포치 (집 전면 전체를 가로지르는 지붕)
	k.paint(B.TIMBER_WARM, 0.72, 0.0, 0.26)
	k.box(Vector3(7.6, 0.58, 2.2), Vector3(-1.2, 0.29, -3.85), 0.0)
	if lod < 2:
		for st: int in range(3):
			var sd: float = 0.88 - float(st) * 0.24
			k.box(Vector3(1.8, 0.17, sd), Vector3(-1.2, 0.085 + float(st) * 0.17, -4.95 - sd * 0.5), 0.0)
		k.paint(B.TRIM_WHITE, 0.54, 0.0, 0.16)
		for sx: float in [-4.8, -2.2, -0.2, 2.4]:
			k.box(Vector3(0.20, 2.65, 0.20), Vector3(sx, 0.58 + 1.325, -4.82), 0.0)
			k.paint(B.BRICK_DARK, 0.82, 0.0, 0.35)
			k.box(Vector3(0.38, 0.95, 0.38), Vector3(sx, 0.58 + 0.475, -4.82), 0.0)
			k.paint(B.TRIM_WHITE, 0.54, 0.0, 0.16)
		var vkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(-1.2, 3.45, -3.90))
		k.paint(B.ROOF_DARK_TILE, 0.74, 0.04, 0.35)
		k.box(Vector3(8.2, 0.18, 2.65), Vector3.ZERO, 0.0)
		k.xf = vkeep
		k.paint(B.TIMBER_CEDAR, 0.55, 0.0, 0.20)
		k.box(Vector3(1.12, 2.20, 0.14), Vector3(-1.2, 0.60 + 1.10, -2.84), 0.0)
	# 오른쪽 부속 1층 차고
	k.paint(B.STUCCO_SLATE, 0.78, 0.0, 0.28)
	k.box(Vector3(3.6, 2.95, 5.4), Vector3(4.3, 1.475, 1.5), 0.0)
	B.gable_roof(k, 4.3, 1.5, 3.6, 5.4, 2.95, 1.35, B.ROOF_DARK_TILE, B.STUCCO_SLATE, B.TRIM_WHITE, "z", 0.30)
	if lod < 2:
		k.paint(B.TRIM_WHITE, 0.55, 0.0, 0.20)
		k.box(Vector3(2.65, 2.25, 0.10), Vector3(4.3, 1.18, -1.22), 0.0)
	B.fence_segment(k, Vector3(-6.4, 0.10, -6.3), Vector3(-2.3, 0.10, -6.3), 0.85, B.TRIM_WHITE, true, 0.45)
	B.fence_segment(k, Vector3(-0.1, 0.10, -6.3), Vector3(2.4, 0.10, -6.3), 0.85, B.TRIM_WHITE, true, 0.45)
	B.tree_organic(k, Vector3(-5.0, 0.12, -4.6), 5.2, 1.65, 122, B.FOLIAGE_A, B.FOLIAGE_B)
	return k


# ===== 1950 벽돌 연립 3층 A: 적벽돌 3연동 타운하우스 (석조 계단 현관 + 돌출 베이창 + 박공지붕) =====
static func _row_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.36)
	k.box(Vector3(13.8, 0.14, 13.6), Vector3(0.0, 0.07, 0.0), 0.0)
	# 3개 연립 동을 미세한 높이·색 차이로 붙여 실제 거리 풍경을 연출
	var cols: Array = [B.BRICK_RED, B.BRICK_OCHRE, B.BRICK_DARK]
	var heights: Array = [0.0, 0.35, -0.15]
	for idx: int in range(3):
		var ux: float = -4.35 + float(idx) * 4.35
		var uw: float = 4.34
		var ud: float = 10.2
		var base_h: float = 0.85
		var fh: float = 3.05 + float(heights[idx]) * 0.25
		var top_y: float = base_h + fh * 3.0
		# 석조 기단
		k.paint(B.GRANITE, 0.78, 0.0, 0.42)
		k.box(Vector3(uw, base_h, ud), Vector3(ux, base_h * 0.5, 0.6), 0.0)
		# 3층 벽돌 본체
		B.facade_block(k, Vector2(ux, 0.6), uw, ud, base_h, 3, fh, 2, 3, cols[idx], 0.84, 0.42, B.LIMESTONE, 200 + idx * 17, {
			"recess": 0.22, "pier_w": 0.55, "corner_w": 0.52, "sill_h": 0.82, "head_h": 0.42,
			"max_win_w": 1.05, "lit_ratio": 0.40,
			"sides": [0, 1, 2] if idx == 0 else ([0, 1, 3] if idx == 2 else [0, 1])
		})
		# 세대별 1층 석조 계단 현관 (스툽)
		if lod < 2:
			B.arched_entrance(k, Vector3(ux - 1.15, base_h * 0.5, -4.55), 0.0, 1.15, 2.45, 0.55, B.LIMESTONE, B.TRIM_DARK)
			# 오른쪽 1~2층 돌출 베이창 (Bay Window)
			k.paint(cols[idx], 0.82, 0.0, 0.38)
			k.box(Vector3(1.85, fh * 2.0 - 0.1, 0.72), Vector3(ux + 0.95, base_h + fh, -4.82), 0.0)
			for bf: int in range(2):
				B.window_unit(k, Vector3(ux + 0.95, base_h + float(bf) * fh + fh * 0.52, -5.18), 0.0, 1.32, 1.65, B.TRIM_CREAM, B.hash_lit(210 + idx, bf, 0, 0.5), 0, Color(0, 0, 0, 0), true)
			k.paint(B.LIMESTONE, 0.65, 0.0, 0.25)
			k.box(Vector3(2.05, 0.22, 0.88), Vector3(ux + 0.95, base_h + fh * 2.0 + 0.06, -4.84), 0.0)
		# 코니스 + 지붕 + 굴뚝
		B.cornice(k, ux, 0.6, uw, ud, top_y, 0.46, B.LIMESTONE, 0.28, true)
		B.gable_roof(k, ux, 0.6, uw, ud, top_y + 0.46, 2.25, B.ROOF_SLATE, cols[idx], B.TRIM_CREAM, "x", 0.22)
		B.chimney(k, Vector3(ux + 1.5, top_y + 0.6, 2.8), 0.75, 0.75, 2.9, cols[idx], 2)
	return k


# ===== 1950 벽돌 연립 3층 B: 브라운스톤 + 맨사드 지붕 도심 연립주택 =====
static func _row_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.85, 0.0, 0.40)
	k.box(Vector3(13.8, 0.14, 13.6), Vector3(0.0, 0.07, 0.0), 0.0)
	# 반지하 석조 기단 (1.35m)
	k.paint(B.BROWNSTONE.darkened(0.14), 0.80, 0.0, 0.46)
	k.box(Vector3(13.4, 1.35, 10.6), Vector3(0.0, 0.675, 0.7), 0.02 if lod == 0 else 0.0)
	# 3층 브라운스톤 본체
	B.facade_block(k, Vector2(0.0, 0.7), 13.2, 10.4, 1.35, 3, 3.15, 6, 3, B.BROWNSTONE, 0.78, 0.36, B.SANDSTONE, 221, {
		"recess": 0.24, "pier_w": 0.62, "corner_w": 0.78, "sill_h": 0.85, "head_h": 0.44,
		"max_win_w": 1.15, "lit_ratio": 0.38
	})
	# 전면 높은 석조 계단 현관 2개 (쌍둥이 브라운스톤 스툽)
	for sx: float in [-3.4, 3.4]:
		B.arched_entrance(k, Vector3(sx, 1.15, -4.55), 0.0, 1.45, 2.75, 0.62, B.SANDSTONE, Color("#3b2316"))
		if lod == 0:
			# 긴 스툽 계단과 주철 난간
			k.paint(B.SANDSTONE, 0.75, 0.0, 0.38)
			for st: int in range(6):
				var sy: float = 0.10 + float(st) * 0.19
				var sd: float = 2.05 - float(st) * 0.28
				k.box(Vector3(1.85, 0.19, sd), Vector3(sx, sy, -4.85 - sd * 0.5), 0.0)
			k.iron()
			for rs: float in [-0.95, 0.95]:
				k.tube([Vector3(sx + rs, 0.95, -6.75), Vector3(sx + rs, 2.15, -4.85)], 0.032, 5)
				k.box(Vector3(0.06, 0.90, 0.06), Vector3(sx + rs, 0.50, -6.75), 0.0)
	# 코니스 + 슬레이트 맨사드 지붕(도머창) + 굴뚝
	var top_y: float = 1.35 + 3.15 * 3.0
	B.cornice(k, 0.0, 0.7, 13.2, 10.4, top_y, 0.55, B.SANDSTONE, 0.38, true)
	B.mansard_roof(k, 0.0, 0.7, 13.2, 10.4, top_y + 0.55, 2.55, B.ROOF_SLATE, B.SANDSTONE, 4, 2, 222)
	B.chimney(k, Vector3(-4.5, top_y + 2.8, 2.2), 0.9, 0.9, 2.1, B.BRICK_DARK, 2)
	B.chimney(k, Vector3(4.5, top_y + 2.8, 2.2), 0.9, 0.9, 2.1, B.BRICK_DARK, 2)
	return k


# ===== 1950 벽돌 연립 3층 C: 유럽풍 크림·세이지 회벽 3층 연립 (2층 발코니 + 점토 기와 지붕) =====
static func _row_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.6), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.LIMESTONE, 0.72, 0.0, 0.35)
	k.box(Vector3(13.2, 0.75, 10.2), Vector3(0.0, 0.375, 0.5), 0.0)
	# 왼쪽 절반 크림 회벽, 오른쪽 절반 세이지 회벽
	B.facade_block(k, Vector2(-3.25, 0.5), 6.5, 10.0, 0.75, 3, 3.10, 3, 3, B.STUCCO_CREAM, 0.80, 0.28, B.TRIM_WHITE, 231, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.65, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.12, "lit_ratio": 0.42, "shutters": true, "shutter_col": B.TRIM_NAVY, "sides": [0, 1, 2]
	})
	B.facade_block(k, Vector2(3.25, 0.5), 6.5, 10.0, 0.75, 3, 3.10, 3, 3, B.STUCCO_SAGE, 0.80, 0.28, B.TRIM_CREAM, 232, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.65, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.12, "lit_ratio": 0.38, "shutters": true, "shutter_col": B.TRIM_DARK, "sides": [0, 1, 3]
	})
	# 중앙 아치 문 2개 + 2층 철제 발코니
	B.arched_entrance(k, Vector3(-3.25, 0.20, -4.52), 0.0, 1.38, 2.65, 0.55, B.LIMESTONE, B.TRIM_NAVY)
	B.arched_entrance(k, Vector3(3.25, 0.20, -4.52), 0.0, 1.38, 2.65, 0.55, B.LIMESTONE, B.TRIM_DARK)
	B.balcony(k, Vector3(-3.25, 3.85, -4.50), 0.0, 4.4, 1.05, B.LIMESTONE, B.TRIM_DARK, false)
	B.balcony(k, Vector3(3.25, 3.85, -4.50), 0.0, 4.4, 1.05, B.LIMESTONE, B.TRIM_DARK, false)
	var top_y: float = 0.75 + 3.10 * 3.0
	B.cornice(k, 0.0, 0.5, 13.0, 10.0, top_y, 0.48, B.TRIM_CREAM, 0.34, true)
	B.gable_roof(k, 0.0, 0.5, 13.0, 10.0, top_y + 0.48, 3.15, B.ROOF_TILE, B.STUCCO_CREAM, B.TRIM_WHITE, "x", 0.44)
	B.dormer(k, Vector3(-3.25, top_y + 1.85, -2.95), 0.0, 1.25, 1.35, 1.55, B.STUCCO_CREAM, B.ROOF_TILE, true)
	B.dormer(k, Vector3(3.25, top_y + 1.85, -2.95), 0.0, 1.25, 1.35, 1.55, B.STUCCO_SAGE, B.ROOF_TILE, false)
	B.chimney(k, Vector3(0.0, top_y + 2.1, 1.2), 0.95, 0.85, 2.8, B.BRICK_RED, 2)
	return k


# ===== 1950 상가 A: 1층 진열창+줄무늬 차양 + 위 2층 적벽돌 살림집 =====
static func _shop_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.35)
	k.box(Vector3(13.6, 0.14, 13.6), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 상가 본체 (높이 4.0m)
	k.paint(B.BRICK_RED, 0.84, 0.0, 0.42)
	k.box(Vector3(11.6, 4.0, 10.4), Vector3(0.0, 2.0, 0.5), 0.0)
	# 전면 진열창 2개 + 적/크림 줄무늬 차양 + 측면 1층 창문
	B.storefront_unit(k, Vector3(-2.75, 0.14, -4.68), 0.0, 5.1, 3.75, B.TRIM_DARK, B.TRIM_BURGUNDY, B.TRIM_CREAM, true)
	B.storefront_unit(k, Vector3(2.75, 0.14, -4.68), 0.0, 5.1, 3.75, B.TRIM_DARK, B.TRIM_BURGUNDY, B.TRIM_CREAM, true)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.2, 0.5, 3.2]:
				B.window_unit(k, Vector3(sx * 5.80, 2.25, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.35, 1.85, B.LIMESTONE, B.hash_lit(305, 0, int(bz + 4), 0.55), 0, Color(0, 0, 0, 0), true)
	# 1층 상단 돌림띠
	B.cornice(k, 0.0, 0.5, 11.6, 10.4, 4.0, 0.42, B.LIMESTONE, 0.30, false)
	# 2~3층 살림집 (적벽돌 + 세로 창 + 셔터)
	B.facade_block(k, Vector2(0.0, 0.5), 11.4, 10.2, 4.42, 2, 3.05, 4, 3, B.BRICK_RED, 0.84, 0.38, B.TRIM_CREAM, 301, {
		"recess": 0.22, "pier_w": 0.68, "corner_w": 0.78, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.18, "lit_ratio": 0.44, "shutters": true, "shutter_col": B.TRIM_GREEN
	})
	var top_y: float = 4.42 + 6.10
	B.cornice(k, 0.0, 0.5, 11.4, 10.2, top_y, 0.52, B.LIMESTONE, 0.36, true)
	B.gable_roof(k, 0.0, 0.5, 11.4, 10.2, top_y + 0.52, 2.85, B.ROOF_SLATE, B.BRICK_RED, B.TRIM_CREAM, "x", 0.36)
	B.dormer(k, Vector3(-2.6, top_y + 1.8, -2.9), 0.0, 1.25, 1.35, 1.5, B.TRIM_CREAM, B.ROOF_SLATE, true)
	B.dormer(k, Vector3(2.6, top_y + 1.8, -2.9), 0.0, 1.25, 1.35, 1.5, B.TRIM_CREAM, B.ROOF_SLATE, false)
	B.chimney(k, Vector3(4.1, top_y + 1.5, 2.6), 0.85, 0.85, 3.1, B.BRICK_DARK, 2)
	return k


# ===== 1950 상가 B: 코너 카페/빵집 (초록 목조 진열창 + 양면 차양 + 맨사드 지붕) =====
static func _shop_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.84, 0.0, 0.34)
	k.box(Vector3(13.4, 0.14, 13.4), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.STUCCO_CREAM, 0.80, 0.0, 0.32)
	k.box(Vector3(10.8, 3.9, 10.4), Vector3(0.4, 1.95, 0.4), 0.0)
	# 앞면(-Z)과 왼쪽(-X) 양면 진열창 + 녹색/크림 차양
	B.storefront_unit(k, Vector3(0.4, 0.14, -4.78), 0.0, 9.6, 3.70, B.TRIM_GREEN, B.TRIM_GREEN, B.TRIM_CREAM, true)
	B.storefront_unit(k, Vector3(-4.98, 0.14, 0.4), PI * 0.5, 9.2, 3.70, B.TRIM_GREEN, B.TRIM_GREEN, B.TRIM_CREAM, true)
	# 돌출 매달린 추상 간판 (글자 없음)
	if lod == 0:
		k.iron()
		k.tube([Vector3(-4.95, 3.85, -4.2), Vector3(-6.15, 3.85, -4.2)], 0.035, 6)
		k.paint(B.TRIM_GREEN, 0.45, 0.15, 0.2)
		k.box(Vector3(0.95, 0.68, 0.09), Vector3(-5.65, 3.45, -4.2), 0.015)
		k.brass()
		k.cyl(0.20, 0.11, Vector3(-5.65, 3.45, -4.2), "z", 12)
	B.cornice(k, 0.4, 0.4, 10.8, 10.4, 3.90, 0.40, B.LIMESTONE, 0.30, false)
	# 2층 살림집 (따뜻한 오커 회벽 + 2층 코너 발코니)
	B.facade_block(k, Vector2(0.4, 0.4), 10.6, 10.2, 4.30, 1, 3.25, 4, 3, B.STUCCO_OCHRE, 0.80, 0.28, B.TRIM_WHITE, 311, {
		"recess": 0.22, "pier_w": 0.65, "corner_w": 0.74, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.15, "lit_ratio": 0.50
	})
	B.balcony(k, Vector3(0.4, 4.32, -4.70), 0.0, 4.6, 0.95, B.LIMESTONE, B.TRIM_DARK, false)
	B.cornice(k, 0.4, 0.4, 10.6, 10.2, 7.55, 0.48, B.LIMESTONE, 0.34, true)
	B.mansard_roof(k, 0.4, 0.4, 10.6, 10.2, 8.03, 2.45, B.ROOF_COPPER, B.TRIM_CREAM, 3, 2, 312)
	B.chimney(k, Vector3(3.8, 10.1, 2.8), 0.8, 0.8, 1.9, B.BRICK_OCHRE, 2)
	return k


# ===== 1950 상가 C: 4층 대로변 상가 (1층 아치형 진열창 + 황토 벽돌 상부 + 계단식 파라펫) =====
static func _shop_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.35)
	k.box(Vector3(13.6, 0.14, 13.6), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 석조 상가 (4.2m)
	k.paint(B.LIMESTONE, 0.72, 0.0, 0.36)
	k.box(Vector3(12.2, 4.2, 10.8), Vector3(0.0, 2.1, 0.4), 0.0)
	B.storefront_unit(k, Vector3(-3.0, 0.14, -4.98), 0.0, 5.2, 3.85, B.TRIM_NAVY, B.TRIM_NAVY, B.TRIM_CREAM, true)
	B.storefront_unit(k, Vector3(3.0, 0.14, -4.98), 0.0, 5.2, 3.85, B.TRIM_NAVY, B.TRIM_NAVY, B.TRIM_CREAM, true)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.6, 0.4, 3.4]:
				B.window_unit(k, Vector3(sx * 6.10, 2.25, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.45, 1.95, B.SANDSTONE, B.hash_lit(325, 0, int(bz + 5), 0.55), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.4, 12.2, 10.8, 4.20, 0.45, B.SANDSTONE, 0.32, false)
	# 2~4층 황토벽돌 살림집/소규모 사무실
	B.facade_block(k, Vector2(0.0, 0.4), 12.0, 10.6, 4.65, 3, 3.05, 5, 4, B.BRICK_BUFF, 0.82, 0.36, B.LIMESTONE, 321, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.72, "sill_h": 0.82, "head_h": 0.44,
		"max_win_w": 1.12, "lit_ratio": 0.38
	})
	var top_y: float = 4.65 + 9.15
	B.cornice(k, 0.0, 0.4, 12.0, 10.6, top_y, 0.55, B.LIMESTONE, 0.38, true)
	B.flat_roof_parapet(k, 0.0, 0.4, 12.0, 10.6, top_y + 0.55, 0.95, B.BRICK_BUFF, B.LIMESTONE, B.ROOF_TAR)
	# 전면 중앙 장식 페디먼트(계단식 박공 파라펫)
	k.paint(B.LIMESTONE, 0.65, 0.0, 0.28)
	k.box(Vector3(4.6, 0.95, 0.42), Vector3(0.0, top_y + 1.90, -4.72), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(2.4, 0.55, 0.44), Vector3(0.0, top_y + 2.60, -4.72), 0.02 if lod == 0 else 0.0)
	B.rooftop_penthouse(k, Vector3(2.6, top_y + 0.65, 2.2), Vector3(3.2, 2.5, 3.0), B.BRICK_BUFF, B.LIMESTONE)
	B.rooftop_hvac(k, Vector3(-2.8, top_y + 0.65, 1.5), 2.2, 1.1, 1.5)
	return k


# ===== 1950 아파트 A: 5층 적벽돌 테네먼트 (외벽 철제 비상계단 + 옥상 목재 물탱크 + 석조 현관) =====
static func _tenement_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.86, 0.0, 0.40)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 석조 기단 (3.8m)
	k.paint(B.LIMESTONE.darkened(0.08), 0.74, 0.0, 0.42)
	k.box(Vector3(12.6, 3.8, 11.4), Vector3(0.0, 1.9, 0.4), 0.02 if lod == 0 else 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -5.32), 0.0, 1.85, 3.15, 0.65, B.LIMESTONE, B.TRIM_DARK)
	if lod < 2:
		for sx: float in [-4.0, -2.1, 2.1, 4.0]:
			B.window_unit(k, Vector3(sx, 2.05, -5.32), 0.0, 1.12, 1.72, B.LIMESTONE, B.hash_lit(401, 0, int(sx + 5), 0.5), 0, Color(0, 0, 0, 0), true)
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-3.1, -0.8, 1.5, 3.8]:
				B.window_unit(k, Vector3(sx * 6.30, 2.05, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.15, 1.72, B.LIMESTONE, B.hash_lit(403, 0, int(bz + 5), 0.45), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.4, 12.6, 11.4, 3.80, 0.38, B.LIMESTONE, 0.26, false)
	# 2~5층 적벽돌 본체 (4개 층, 층고 3.1m)
	B.facade_block(k, Vector2(0.0, 0.4), 12.4, 11.2, 4.18, 4, 3.10, 5, 4, B.BRICK_RED, 0.85, 0.48, B.LIMESTONE, 401, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.78, "sill_h": 0.84, "head_h": 0.42,
		"max_win_w": 1.15, "lit_ratio": 0.38
	})
	# 전면 외벽 철제 비상계단 (2층~5층)
	B.fire_escape(k, Vector3(-2.6, 4.28, -5.20), 0.0, 4, 3.10, 2.65, 1.05)
	B.fire_escape(k, Vector3(2.6, 4.28, -5.20), 0.0, 4, 3.10, 2.65, 1.05)
	# 옥상 코니스 + 파라펫 + 목재 물탱크 + 승강기탑 + 채광창
	var top_y: float = 4.18 + 12.40
	B.cornice(k, 0.0, 0.4, 12.4, 11.2, top_y, 0.62, B.BRICK_DARK, 0.44, true)
	B.flat_roof_parapet(k, 0.0, 0.4, 12.4, 11.2, top_y + 0.62, 1.05, B.BRICK_RED, B.LIMESTONE, B.ROOF_TAR)
	B.water_tank(k, Vector3(3.4, top_y + 0.72, 2.8), 1.05)
	B.rooftop_penthouse(k, Vector3(-2.4, top_y + 0.72, 1.8), Vector3(3.4, 2.8, 3.2), B.BRICK_RED, B.LIMESTONE)
	B.chimney(k, Vector3(-4.8, top_y + 0.72, -2.4), 0.95, 0.95, 2.4, B.BRICK_DARK, 2)
	return k


# ===== 1950 아파트 B: 6층 ㄷ자 중정형 황토벽돌 아파트 (외벽 비상계단 + 물탱크 + 돌림띠) =====
static func _tenement_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_RAW, 0.86, 0.0, 0.42)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 기단 (좌우 날개 + 뒤쪽 연결 ㄷ자)
	k.paint(B.SANDSTONE, 0.76, 0.0, 0.40)
	k.box(Vector3(12.8, 3.6, 7.6), Vector3(0.0, 1.8, 2.4), 0.0)
	for sx: float in [-4.2, 4.2]:
		k.box(Vector3(4.4, 3.6, 4.4), Vector3(sx, 1.8, -3.4), 0.0)
	# 중정 안쪽 석조 아치 현관 + 1층 외벽 창
	B.arched_entrance(k, Vector3(0.0, 0.14, -1.42), 0.0, 1.95, 3.10, 0.65, B.LIMESTONE, B.TRIM_DARK)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-3.4, 0.2, 2.6, 4.8]:
				B.window_unit(k, Vector3(sx * 6.40, 1.95, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.10, 1.65, B.LIMESTONE, B.hash_lit(412, 0, int(bz + 5), 0.45), 0, Color(0, 0, 0, 0), true)
			B.window_unit(k, Vector3(sx * 4.2, 1.95, -5.60), 0.0, 1.25, 1.65, B.LIMESTONE, sx < 0.0, 0, Color(0, 0, 0, 0), true)
	# 2~6층 ㄷ자 본체 (5개 층, 총 6층)
	var fh: float = 3.02
	B.facade_block(k, Vector2(0.0, 2.4), 12.6, 7.4, 3.60, 5, fh, 5, 3, B.BRICK_OCHRE, 0.84, 0.44, B.LIMESTONE, 411, {
		"recess": 0.22, "pier_w": 0.56, "corner_w": 0.72, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.12, "lit_ratio": 0.36
	})
	for s_i: int in range(2):
		var sx: float = -4.15 if s_i == 0 else 4.15
		B.facade_block(k, Vector2(sx, -3.35), 4.3, 4.3, 3.60, 5, fh, 2, 2, B.BRICK_OCHRE, 0.84, 0.44, B.LIMESTONE, 415 + s_i * 7, {
			"recess": 0.22, "pier_w": 0.50, "corner_w": 0.62, "sill_h": 0.80, "head_h": 0.42,
			"max_win_w": 1.05, "lit_ratio": 0.38, "sides": [0, 2, 3]
		})
	# 중간 4층 돌림띠
	k.paint(B.LIMESTONE, 0.66, 0.0, 0.28)
	k.box(Vector3(12.95, 0.26, 7.75), Vector3(0.0, 3.60 + fh * 3.0, 2.4), 0.0)
	for sx: float in [-4.15, 4.15]:
		k.box(Vector3(4.65, 0.26, 4.65), Vector3(sx, 3.60 + fh * 3.0, -3.35), 0.0)
	# 왼쪽 날개 앞면 비상계단
	B.fire_escape(k, Vector3(-4.15, 3.70, -5.50), 0.0, 5, fh, 2.4, 0.98)
	B.fire_escape(k, Vector3(4.15, 3.70, -5.50), 0.0, 5, fh, 2.4, 0.98)
	var top_y: float = 3.60 + fh * 5.0
	B.cornice(k, 0.0, 2.4, 12.6, 7.4, top_y, 0.55, B.LIMESTONE, 0.36, true)
	for sx: float in [-4.15, 4.15]:
		B.cornice(k, sx, -3.35, 4.3, 4.3, top_y, 0.55, B.LIMESTONE, 0.34, false)
	B.flat_roof_parapet(k, 0.0, 2.4, 12.6, 7.4, top_y + 0.55, 0.95, B.BRICK_OCHRE, B.LIMESTONE, B.ROOF_TAR)
	B.water_tank(k, Vector3(-3.6, top_y + 0.65, 2.6), 1.0)
	B.rooftop_penthouse(k, Vector3(2.4, top_y + 0.65, 2.4), Vector3(3.4, 2.8, 3.0), B.BRICK_OCHRE, B.LIMESTONE)
	return k


# ===== 1950 아파트 C: 5층 코너 어두운 클링커 벽돌 아파트 (모서리 출입구 + 양면 비상계단 + 물탱크) =====
static func _tenement_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.86, 0.0, 0.42)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 상가 겸 현관 기단
	k.paint(B.GRANITE, 0.78, 0.0, 0.44)
	k.box(Vector3(11.6, 3.9, 10.8), Vector3(0.0, 1.95, 0.4), 0.0)
	B.storefront_unit(k, Vector3(-2.4, 0.14, -4.98), 0.0, 5.2, 3.60, B.TRIM_DARK, B.TRIM_NAVY, B.TRIM_CREAM, true)
	B.arched_entrance(k, Vector3(3.1, 0.14, -5.02), 0.0, 1.65, 3.05, 0.60, B.LIMESTONE, B.TRIM_DARK)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.6, 0.4, 3.4]:
				B.window_unit(k, Vector3(sx * 5.80, 2.05, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.20, 1.72, B.SANDSTONE, B.hash_lit(423, 0, int(bz + 5), 0.45), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.4, 11.6, 10.8, 3.90, 0.42, B.SANDSTONE, 0.30, false)
	# 2~5층 클링커 벽돌 본체
	var fh: float = 3.12
	B.facade_block(k, Vector2(0.0, 0.4), 11.4, 10.6, 4.32, 4, fh, 5, 4, B.BRICK_CLINKER, 0.86, 0.50, B.SANDSTONE, 421, {
		"recess": 0.24, "pier_w": 0.56, "corner_w": 0.78, "sill_h": 0.84, "head_h": 0.44,
		"max_win_w": 1.08, "lit_ratio": 0.39
	})
	# 앞면(-Z)과 옆면(-X) 비상계단
	B.fire_escape(k, Vector3(-1.3, 4.42, -4.90), 0.0, 4, fh, 2.6, 0.98)
	B.fire_escape(k, Vector3(-5.70, 4.42, 0.6), PI * 0.5, 4, fh, 2.6, 0.98)
	var top_y: float = 4.32 + fh * 4.0
	B.cornice(k, 0.0, 0.4, 11.4, 10.6, top_y, 0.60, B.SANDSTONE, 0.40, true)
	B.flat_roof_parapet(k, 0.0, 0.4, 11.4, 10.6, top_y + 0.60, 1.05, B.BRICK_CLINKER, B.SANDSTONE, B.ROOF_TAR)
	B.water_tank(k, Vector3(-2.9, top_y + 0.70, 2.8), 1.05)
	B.rooftop_penthouse(k, Vector3(2.6, top_y + 0.70, 2.2), Vector3(3.2, 2.9, 3.0), B.BRICK_CLINKER, B.SANDSTONE)
	B.rooftop_hvac(k, Vector3(2.4, top_y + 0.70, -2.2), 2.2, 1.1, 1.5)
	return k
