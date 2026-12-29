extends RefCounted

# 1950년대 오피스·공공·문화·산업 건물 (17종):
# office (a, b, c), church (a, b), school (a, b), townhall (a, b),
# hotel (a, b), cinema (a, b), warehouse (a, b), gas (a, b)

const B := preload("res://scripts/models/building_models.gd")


static func names() -> Array:
	return [
		"b1950_office_a", "b1950_office_b", "b1950_office_c",
		"b1950_church_a", "b1950_church_b",
		"b1950_school_a", "b1950_school_b",
		"b1950_townhall_a", "b1950_townhall_b",
		"b1950_hotel_a", "b1950_hotel_b",
		"b1950_cinema_a", "b1950_cinema_b",
		"b1950_warehouse_a", "b1950_warehouse_b",
		"b1950_gas_a", "b1950_gas_b"
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b1950_office_a": return _office_a(lod)
		"b1950_office_b": return _office_b(lod)
		"b1950_office_c": return _office_c(lod)
		"b1950_church_a": return _church_a(lod)
		"b1950_church_b": return _church_b(lod)
		"b1950_school_a": return _school_a(lod)
		"b1950_school_b": return _school_b(lod)
		"b1950_townhall_a": return _townhall_a(lod)
		"b1950_townhall_b": return _townhall_b(lod)
		"b1950_hotel_a": return _hotel_a(lod)
		"b1950_hotel_b": return _hotel_b(lod)
		"b1950_cinema_a": return _cinema_a(lod)
		"b1950_cinema_b": return _cinema_b(lod)
		"b1950_warehouse_a": return _warehouse_a(lod)
		"b1950_warehouse_b": return _warehouse_b(lod)
		"b1950_gas_a": return _gas_a(lod)
		"b1950_gas_b": return _gas_b(lod)
	return null


# ===== 1950 오피스 A: 8층 석조 보자르 오피스 (2층 석조 기단, 아치 출입구, 돌림띠, 중후한 코니스) =====
static func _office_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.85, 0.0, 0.38)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1~2층 석조 기단부 (총 7.2m)
	k.paint(B.GRANITE, 0.72, 0.0, 0.36)
	k.box(Vector3(12.8, 4.2, 11.4), Vector3(0.0, 2.1, 0.6), 0.02 if lod == 0 else 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -5.12), 0.0, 2.6, 3.65, 0.85, B.LIMESTONE, B.TRIM_BRONZE)
	if lod < 2:
		for sx: float in [-4.2, -2.5, 2.5, 4.2]:
			B.window_unit(k, Vector3(sx, 2.25, -5.12), 0.0, 1.25, 2.15, B.LIMESTONE, B.hash_lit(501, 0, int(sx + 6), 0.55), 0, Color(0, 0, 0, 0), true)
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-3.0, -0.6, 1.8, 4.2]:
				B.window_unit(k, Vector3(sx * 6.40, 2.25, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.25, 2.15, B.LIMESTONE, B.hash_lit(502, 0, int(bz + 5), 0.5), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.6, 12.8, 11.4, 4.20, 0.45, B.LIMESTONE, 0.32, false)
	# 2층~7층 석회암 본체 (6개 층, 층고 3.35m)
	B.facade_block(k, Vector2(0.0, 0.6), 12.4, 11.0, 4.65, 6, 3.35, 5, 5, B.LIMESTONE, 0.68, 0.30, B.TRIM_DARK, 501, {
		"recess": 0.26, "pier_w": 0.62, "corner_w": 0.88, "sill_h": 0.86, "head_h": 0.46,
		"max_win_w": 1.18, "lit_ratio": 0.34, "office_mode": true
	})
	# 4층·7층 수평 돌림띠 (벨트 코스)
	k.paint(B.MARBLE, 0.60, 0.0, 0.22)
	k.box(Vector3(12.85, 0.32, 11.45), Vector3(0.0, 4.65 + 3.35 * 2.0, 0.6), 0.0)
	k.box(Vector3(12.90, 0.36, 11.50), Vector3(0.0, 4.65 + 3.35 * 5.0, 0.6), 0.0)
	# 8층 최상층(아틱 층) + 웅장한 코니스
	var y7: float = 4.65 + 3.35 * 6.0
	B.facade_block(k, Vector2(0.0, 0.6), 12.4, 11.0, y7, 1, 3.55, 5, 5, B.LIMESTONE.lightened(0.04), 0.66, 0.26, B.TRIM_BRONZE, 509, {
		"recess": 0.28, "pier_w": 0.65, "corner_w": 0.90, "sill_h": 0.90, "head_h": 0.50,
		"max_win_w": 1.18, "lit_ratio": 0.40, "office_mode": true
	})
	var top_y: float = y7 + 3.55
	B.cornice(k, 0.0, 0.6, 12.4, 11.0, top_y, 0.88, B.MARBLE, 0.48, true)
	B.flat_roof_parapet(k, 0.0, 0.6, 12.4, 11.0, top_y + 0.88, 1.05, B.LIMESTONE, B.MARBLE, B.ROOF_TAR)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 1.0, 1.8), Vector3(5.2, 3.4, 4.2), B.LIMESTONE, B.MARBLE)
	B.water_tank(k, Vector3(-3.6, top_y + 1.0, -1.8), 0.95)
	B.rooftop_hvac(k, Vector3(3.2, top_y + 1.0, -2.0), 2.5, 1.2, 1.8)
	return k


# ===== 1950 오피스 B: 10층 아르데코 계단식 석조·테라코타 타워 (수직 핀 + 아치 포털 + 상부 후퇴) =====
static func _office_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.36)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 화강암 포털 기단 (4.6m)
	k.paint(B.GRANITE_DARK, 0.62, 0.08, 0.32)
	k.box(Vector3(12.6, 4.6, 11.4), Vector3(0.0, 2.3, 0.5), 0.02 if lod == 0 else 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -5.22), 0.0, 2.8, 4.0, 0.88, B.SANDSTONE, B.TRIM_BRONZE)
	if lod < 2:
		for sx: float in [-4.2, -2.4, 2.4, 4.2]:
			B.window_unit(k, Vector3(sx, 2.35, -5.22), 0.0, 1.25, 2.35, B.TRIM_BRONZE, B.hash_lit(511, 0, int(sx + 6), 0.6), 0, Color(0, 0, 0, 0), true)
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-3.1, -0.7, 1.7, 4.1]:
				B.window_unit(k, Vector3(sx * 6.30, 2.35, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.25, 2.35, B.TRIM_BRONZE, B.hash_lit(512, 0, int(bz + 5), 0.45), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.5, 12.6, 11.4, 4.60, 0.42, B.SANDSTONE, 0.28, false)
	# 2~7층 본체 (6개 층, 수직 아르데코 피어 강조)
	B.facade_block(k, Vector2(0.0, 0.5), 12.2, 11.0, 5.02, 6, 3.30, 5, 5, B.SANDSTONE, 0.68, 0.30, B.TRIM_BRONZE, 515, {
		"recess": 0.28, "pier_w": 0.68, "corner_w": 0.95, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.15, "lit_ratio": 0.34, "office_mode": true, "spandrel_col": B.BROWNSTONE
	})
	# 8~10층 후퇴 상부 타워 (3개 층, 계단식 아르데코 실루엣)
	var y7: float = 5.02 + 3.30 * 6.0
	B.flat_roof_parapet(k, 0.0, 0.5, 12.2, 11.0, y7, 0.95, B.SANDSTONE, B.MARBLE, B.ROOF_TAR)
	B.facade_block(k, Vector2(0.0, 0.5), 9.4, 8.6, y7, 3, 3.30, 4, 4, B.SANDSTONE, 0.66, 0.26, B.TRIM_BRONZE, 518, {
		"recess": 0.26, "pier_w": 0.62, "corner_w": 0.88, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.12, "lit_ratio": 0.40, "office_mode": true, "spandrel_col": B.BROWNSTONE
	})
	# 아르데코 계단식 크라운 & 첨탑
	var y10: float = y7 + 3.30 * 3.0
	B.cornice(k, 0.0, 0.5, 9.4, 8.6, y10, 0.62, B.MARBLE, 0.35, true)
	k.paint(B.SANDSTONE, 0.65, 0.0, 0.24)
	k.box(Vector3(6.2, 3.0, 5.8), Vector3(0.0, y10 + 0.62 + 1.5, 0.5), 0.04 if lod == 0 else 0.0)
	k.paint(B.MARBLE, 0.56, 0.0, 0.18)
	k.box(Vector3(3.8, 1.8, 3.5), Vector3(0.0, y10 + 3.62 + 0.9, 0.5), 0.03 if lod == 0 else 0.0)
	# 꼭대기 아르데코 조명 띠 + 황동 첨탑
	k.glow(Color("#ffe2a8"), 0.58, true)
	k.box(Vector3(4.0, 0.26, 3.7), Vector3(0.0, y10 + 4.95, 0.5), 0.0)
	k.brass()
	k.cone(0.32, 0.04, 4.6, Vector3(0.0, y10 + 5.42 + 2.3, 0.5), "y", 10 if lod == 0 else 6)
	return k


# ===== 1950 오피스 C: 9층 화강암·벽돌 상업 오피스 (코너 아치 + 구리 맨사드 왕관) =====
static func _office_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.85, 0.0, 0.38)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1~2층 화강암 상업 기단 (6.8m)
	k.paint(B.GRANITE, 0.72, 0.0, 0.36)
	k.box(Vector3(12.4, 4.0, 11.0), Vector3(0.0, 2.0, 0.6), 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -4.92), 0.0, 2.4, 3.55, 0.75, B.MARBLE, B.TRIM_DARK)
	B.storefront_unit(k, Vector3(-4.0, 0.14, -4.90), 0.0, 3.5, 3.55, B.TRIM_DARK, B.TRIM_GREEN, B.TRIM_CREAM, true)
	B.storefront_unit(k, Vector3(4.0, 0.14, -4.90), 0.0, 3.5, 3.55, B.TRIM_DARK, B.TRIM_GREEN, B.TRIM_CREAM, true)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.6, -0.4, 1.8, 4.0]:
				B.window_unit(k, Vector3(sx * 6.20, 2.15, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.25, 2.05, B.LIMESTONE, B.hash_lit(521, 0, int(bz + 5), 0.5), 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.6, 12.4, 11.0, 4.0, 0.44, B.LIMESTONE, 0.32, false)
	# 2~8층 적갈색 벽돌 + 석회암 돌림띠 (7개 층)
	B.facade_block(k, Vector2(0.0, 0.6), 12.0, 10.6, 4.44, 7, 3.22, 5, 4, B.BRICK_DARK, 0.82, 0.38, B.LIMESTONE, 525, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.85, "sill_h": 0.84, "head_h": 0.44,
		"max_win_w": 1.15, "lit_ratio": 0.35, "office_mode": true
	})
	k.paint(B.LIMESTONE, 0.65, 0.0, 0.26)
	k.box(Vector3(12.45, 0.30, 11.05), Vector3(0.0, 4.44 + 3.22 * 3.0, 0.6), 0.0)
	k.box(Vector3(12.45, 0.30, 11.05), Vector3(0.0, 4.44 + 3.22 * 6.0, 0.6), 0.0)
	var top_y: float = 4.44 + 3.22 * 7.0
	B.cornice(k, 0.0, 0.6, 12.0, 10.6, top_y, 0.68, B.LIMESTONE, 0.42, true)
	# 9층 녹청 구리 맨사드 왕관
	B.mansard_roof(k, 0.0, 0.6, 12.0, 10.6, top_y + 0.68, 3.45, B.ROOF_COPPER, B.LIMESTONE, 4, 3, 529)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 4.10, 0.8), Vector3(4.2, 2.4, 3.6), B.LIMESTONE, B.ROOF_COPPER)
	return k


# ===== 1950 교회 A: 석조 고딕 교구 교회 (박공 본당 + 부벽 + 아치 색유리 + 높은 종탑과 첨탑) =====
static func _church_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.16)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.GRANITE, 0.80, 0.0, 0.36)
	k.box(Vector3(3.4, 0.18, 4.0), Vector3(0.0, 0.09, -4.8), 0.0)
	# 본당(Nave) 석조 기단 + 벽체
	k.paint(B.LIMESTONE.darkened(0.06), 0.78, 0.0, 0.40)
	k.box(Vector3(8.6, 0.72, 11.2), Vector3(0.0, 0.36, 0.6), 0.0)
	k.paint(B.LIMESTONE, 0.76, 0.0, 0.36)
	k.box(Vector3(8.2, 7.2, 10.6), Vector3(0.0, 0.72 + 3.6, 0.6), 0.03 if lod == 0 else 0.0)
	# 높은 가파른 박공 지붕 (슬레이트)
	B.gable_roof(k, 0.0, 0.6, 8.2, 10.6, 7.92, 4.85, B.ROOF_SLATE, B.LIMESTONE, B.MARBLE, "z", 0.36)
	# 측면 부벽(버트레스) + 아치형 스테인드글라스 창 (양옆 4칸씩)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for i: int in range(5):
				var bz: float = -3.8 + float(i) * 2.2
				k.paint(B.LIMESTONE.darkened(0.04), 0.76, 0.0, 0.38)
				k.box(Vector3(0.68, 6.8, 0.56), Vector3(sx * 4.35, 3.8, bz), 0.02 if lod == 0 else 0.0)
				k.box(Vector3(0.95, 3.2, 0.68), Vector3(sx * 4.48, 2.0, bz), 0.0)
			for i: int in range(4):
				var wz: float = -2.7 + float(i) * 2.2
				B.window_unit(k, Vector3(sx * 4.10, 4.65, wz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.05, 3.35, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
	# 전면 중앙 높은 석조 종탑 (Bell Tower, 높이 25m)
	k.paint(B.LIMESTONE, 0.74, 0.0, 0.34)
	k.box(Vector3(4.2, 16.5, 4.0), Vector3(0.0, 8.25, -3.7), 0.04 if lod == 0 else 0.0)
	# 종탑 단차 돌림띠 2개
	for ty: float in [8.2, 13.0, 16.5]:
		B.cornice(k, 0.0, -3.7, 4.2, 4.0, ty, 0.42, B.MARBLE, 0.28, lod == 0 and ty > 15.0)
	# 종탑 전면 아치 출입구 + 장미창(Rose Window) + 상부 루버 종실 창
	B.arched_entrance(k, Vector3(0.0, 0.16, -5.72), 0.0, 2.1, 3.65, 0.72, B.MARBLE, Color("#3e2416"))
	if lod < 2:
		# 원형 장미창 (밤에 따뜻하게 발광)
		k.paint(B.MARBLE, 0.64, 0.0, 0.25)
		k.cyl(1.12, 0.22, Vector3(0.0, 6.25, -5.70), "z", 18 if lod == 0 else 10)
		B.set_glass(k, true, 0, 0.34)
		k.cyl(0.88, 0.26, Vector3(0.0, 6.25, -5.72), "z", 16 if lod == 0 else 10)
		# 종실 아치 루버 창 4면
		for side: int in range(4):
			var ang: float = float(side) * PI * 0.5
			var off := Vector3(sin(ang) * 2.10, 14.8, -3.7 - cos(ang) * 2.00)
			B.window_unit(k, off, -ang, 1.15, 2.25, B.MARBLE, false, 0, Color(0, 0, 0, 0), true)
	# 종탑 8각 첨탑 (Spire) + 꼭대기 십자/피니얼
	k.paint(B.ROOF_COPPER, 0.52, 0.25, 0.30)
	k.cone(1.95, 0.08, 8.2, Vector3(0.0, 16.92 + 4.1, -3.7), "y", 8)
	k.brass()
	k.cyl(0.05, 1.65, Vector3(0.0, 25.6, -3.7), "y", 6)
	k.box(Vector3(0.85, 0.10, 0.10), Vector3(0.0, 26.0, -3.7), 0.0)
	# 앞마당 나무 2그루
	B.tree_organic(k, Vector3(-5.0, 0.14, -4.4), 5.6, 1.65, 601, B.FOLIAGE_A, B.FOLIAGE_B)
	B.tree_organic(k, Vector3(5.0, 0.14, -4.4), 5.4, 1.60, 602, B.FOLIAGE_B, B.FOLIAGE_A)
	return k


# ===== 1950 교회 B: 적벽돌·석회암 쌍둥이 탑 예배당 (아치 주랑 + 구리 돔) =====
static func _church_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.16)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.GRANITE, 0.80, 0.0, 0.36)
	k.box(Vector3(10.6, 0.65, 11.4), Vector3(0.0, 0.325, 0.4), 0.0)
	# 적벽돌 본당
	B.facade_block(k, Vector2(0.0, 0.8), 10.2, 10.2, 0.65, 1, 7.1, 3, 4, B.BRICK_RED, 0.82, 0.38, B.LIMESTONE, 611, {
		"recess": 0.24, "pier_w": 0.72, "corner_w": 0.90, "sill_h": 1.65, "head_h": 1.35,
		"max_win_w": 1.15, "lit_ratio": 0.85, "sides": [1, 2, 3]
	})
	B.gable_roof(k, 0.0, 0.8, 10.2, 10.2, 7.75, 3.65, B.ROOF_SLATE, B.BRICK_RED, B.LIMESTONE, "z", 0.34)
	# 전면 아치 현관 포르티코 + 쌍둥이 탑 (좌우)
	k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
	k.box(Vector3(4.6, 7.2, 2.8), Vector3(0.0, 4.25, -4.3), 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.65, -5.72), 0.0, 2.25, 3.75, 0.68, B.LIMESTONE, Color("#422618"))
	for sx: float in [-3.85, 3.85]:
		k.paint(B.BRICK_RED, 0.82, 0.0, 0.36)
		k.box(Vector3(2.9, 13.8, 2.9), Vector3(sx, 7.55, -4.15), 0.03 if lod == 0 else 0.0)
		B.cornice(k, sx, -4.15, 2.9, 2.9, 14.45, 0.42, B.LIMESTONE, 0.24, false)
		# 구리 큐폴라 돔
		k.paint(B.ROOF_COPPER, 0.48, 0.25, 0.28)
		k.lathe([[0.0, 1.32], [0.6, 1.25], [1.4, 0.96], [2.1, 0.45], [2.45, 0.05]], Vector3(sx, 14.87, -4.15), "y", 12 if lod == 0 else 6)
		k.brass()
		k.cyl(0.04, 1.2, Vector3(sx, 17.85, -4.15), "y", 6)
	# 중앙 지붕 위 구리 랜턴 돔
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.25)
	k.cyl(1.45, 2.2, Vector3(0.0, 11.4, 0.6), "y", 12 if lod == 0 else 6)
	k.paint(B.ROOF_COPPER, 0.48, 0.25, 0.28)
	k.lathe([[0.0, 1.55], [0.8, 1.42], [1.6, 0.92], [2.15, 0.06]], Vector3(0.0, 12.5, 0.6), "y", 12 if lod == 0 else 6)
	return k


# ===== 1950 학교 A: 3층 대칭 H자 적벽돌 학교 (석조 포르티코 + 종탑 큐폴라 + 앞 계단) =====
static func _school_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.32)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.LIMESTONE, 0.72, 0.0, 0.36)
	k.box(Vector3(13.0, 0.85, 9.6), Vector3(0.0, 0.425, 0.8), 0.0)
	# 중앙 3층 본체
	B.facade_block(k, Vector2(0.0, 0.8), 12.8, 8.6, 0.85, 3, 3.25, 6, 3, B.BRICK_RED, 0.82, 0.34, B.LIMESTONE, 621, {
		"recess": 0.22, "pier_w": 0.56, "corner_w": 0.76, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.25, "lit_ratio": 0.28
	})
	# 좌우 약간 돌출된 날개(리잘리트)
	for sx: float in [-4.75, 4.75]:
		B.facade_block(k, Vector2(sx, -3.55), 3.3, 1.2, 0.85, 3, 3.25, 1, 1, B.BRICK_RED, 0.82, 0.34, B.LIMESTONE, 625, {
			"recess": 0.20, "pier_w": 0.52, "corner_w": 0.65, "sill_h": 0.82, "head_h": 0.42,
			"max_win_w": 1.45, "lit_ratio": 0.32, "sides": [0]
		})
	# 중앙 석조 기둥 포르티코 + 삼각 박공 페디먼트
	k.paint(B.LIMESTONE, 0.66, 0.0, 0.28)
	k.box(Vector3(4.6, 0.85, 2.2), Vector3(0.0, 0.425, -4.45), 0.0)
	if lod < 2:
		for st: int in range(4):
			k.box(Vector3(4.2, 0.20, 1.3 - float(st) * 0.28), Vector3(0.0, 0.10 + float(st) * 0.20, -5.55 - (1.3 - float(st) * 0.28) * 0.5), 0.0)
		for cx: float in [-1.85, -0.65, 0.65, 1.85]:
			k.cyl(0.20, 4.1, Vector3(cx, 0.85 + 2.05, -5.25), "y", 10 if lod == 0 else 6)
		k.box(Vector3(4.8, 0.48, 2.3), Vector3(0.0, 5.18, -4.45), 0.0)
		B.gable_roof(k, 0.0, -4.45, 4.8, 2.3, 5.42, 1.35, B.ROOF_SLATE, B.LIMESTONE, B.MARBLE, "z", 0.20)
		B.arched_entrance(k, Vector3(0.0, 0.85, -3.52), 0.0, 1.9, 3.0, 0.48, B.MARBLE, B.TRIM_GREEN)
	# 모임지붕 + 옥상 시계/종탑 큐폴라
	var top_y: float = 0.85 + 3.25 * 3.0
	B.cornice(k, 0.0, 0.8, 12.8, 8.6, top_y, 0.54, B.LIMESTONE, 0.38, true)
	B.hip_roof(k, 0.0, 0.8, 12.8, 8.6, top_y + 0.54, 2.95, B.ROOF_SLATE, B.TRIM_WHITE, 0.42)
	# 중앙 큐폴라
	k.paint(B.TRIM_WHITE, 0.58, 0.0, 0.20)
	k.box(Vector3(2.4, 2.1, 2.4), Vector3(0.0, top_y + 3.45 + 1.05, 0.8), 0.02 if lod == 0 else 0.0)
	k.cyl(0.95, 1.55, Vector3(0.0, top_y + 5.55 + 0.77, 0.8), "y", 10 if lod == 0 else 6)
	k.paint(B.ROOF_COPPER, 0.50, 0.25, 0.26)
	k.cone(1.12, 0.06, 1.85, Vector3(0.0, top_y + 7.10 + 0.92, 0.8), "y", 10 if lod == 0 else 6)
	# 앞마당 깃대
	if lod == 0:
		k.bright_steel()
		k.cyl(0.055, 7.8, Vector3(-5.2, 3.9, -5.6), "y", 8)
		k.paint(B.TRIM_NAVY, 0.78, 0.0, 0.1)
		k.box(Vector3(1.15, 0.68, 0.04), Vector3(-4.60, 7.35, -5.6), 0.0)
	return k


# ===== 1950 학교 B: 2층 L자 모던 벽돌·콘크리트 학교 (넓은 교실창 + 열주 현관 + 시계탑) =====
static func _school_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.92, 0.0, 0.16)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.CONC_LIGHT, 0.84, 0.0, 0.30)
	k.box(Vector3(6.4, 0.16, 6.2), Vector3(2.8, 0.08, -2.6), 0.0)
	# 주 교사동 (2층 황토벽돌 + 넓은 교실창)
	B.facade_block(k, Vector2(0.0, 2.8), 12.8, 6.2, 0.25, 2, 3.45, 5, 2, B.BRICK_BUFF, 0.82, 0.34, B.CONC_LIGHT, 631, {
		"recess": 0.22, "pier_w": 0.52, "corner_w": 0.68, "sill_h": 0.85, "head_h": 0.42,
		"max_win_w": 1.75, "lit_ratio": 0.28, "spandrel_col": B.CONC_LIGHT
	})
	B.flat_roof_parapet(k, 0.0, 2.8, 12.8, 6.2, 7.15, 0.75, B.BRICK_BUFF, B.CONC_LIGHT, B.ROOF_GRAVEL)
	# 왼쪽 L자 강당/도서관 날개
	B.facade_block(k, Vector2(-3.6, -2.6), 5.6, 5.2, 0.25, 2, 3.45, 2, 2, B.BRICK_BUFF, 0.82, 0.34, B.CONC_LIGHT, 632, {
		"recess": 0.22, "pier_w": 0.52, "corner_w": 0.68, "sill_h": 0.85, "head_h": 0.42,
		"max_win_w": 1.75, "lit_ratio": 0.32, "sides": [0, 2, 3], "spandrel_col": B.CONC_LIGHT
	})
	B.flat_roof_parapet(k, -3.6, -2.6, 5.6, 5.2, 7.15, 0.75, B.BRICK_BUFF, B.CONC_LIGHT, B.ROOF_GRAVEL)
	# 모서리 시계/계단탑 (높이 13.5m)
	k.paint(B.CONC_LIGHT, 0.74, 0.0, 0.28)
	k.box(Vector3(3.2, 12.6, 3.2), Vector3(-0.6, 6.3, -0.4), 0.03 if lod == 0 else 0.0)
	if lod < 2:
		k.paint(B.TRIM_DARK, 0.45, 0.5, 0.2)
		k.cyl(0.86, 0.14, Vector3(-0.6, 10.6, -2.02), "z", 14 if lod == 0 else 8)
		k.glow(Color("#fff0cf"), 0.52, true)
		k.cyl(0.74, 0.16, Vector3(-0.6, 10.6, -2.04), "z", 14 if lod == 0 else 8)
	# 현관 캐노피
	k.paint(B.CONC_LIGHT, 0.72, 0.0, 0.26)
	k.box(Vector3(4.4, 0.24, 2.4), Vector3(2.8, 3.45, -1.45), 0.0)
	if lod < 2:
		k.steel()
		for cx: float in [1.0, 4.6]:
			k.cyl(0.11, 3.35, Vector3(cx, 1.72, -2.45), "y", 8)
	B.tree_organic(k, Vector3(4.6, 0.14, -4.8), 5.4, 1.65, 633, B.FOLIAGE_A, B.FOLIAGE_B)
	return k


# ===== 1950 시청 A: 신고전주의 석회암 시청 (6기둥 포르티코 + 웅장한 계단 + 리브 구리 돔) =====
static func _townhall_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.80, 0.0, 0.32)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	# 석조 기단 (1.5m) + 전면 중앙 대계단
	k.paint(B.GRANITE, 0.72, 0.0, 0.34)
	k.box(Vector3(13.2, 1.5, 10.4), Vector3(0.0, 0.75, 0.8), 0.02 if lod == 0 else 0.0)
	if lod < 2:
		for st: int in range(6):
			var sd: float = 2.4 - float(st) * 0.34
			k.box(Vector3(7.4, 0.24, sd), Vector3(0.0, 0.12 + float(st) * 0.24, -4.4 - sd * 0.5), 0.0)
	# 본관 2층 석회암 (높이 9.2m)
	B.facade_block(k, Vector2(0.0, 0.8), 12.8, 10.0, 1.50, 2, 4.25, 5, 4, B.LIMESTONE, 0.66, 0.26, B.MARBLE, 641, {
		"recess": 0.28, "pier_w": 0.68, "corner_w": 0.92, "sill_h": 0.95, "head_h": 0.55,
		"max_win_w": 1.25, "lit_ratio": 0.48
	})
	# 전면 6기둥 신고전 포르티코 + 삼각 박공 페디먼트
	k.paint(B.MARBLE, 0.62, 0.0, 0.22)
	k.box(Vector3(7.8, 1.5, 2.2), Vector3(0.0, 0.75, -5.2), 0.0)
	var col_n: int = 6 if lod == 0 else 4
	for i: int in range(col_n):
		var cx: float = -3.3 + float(i) * (6.6 / float(col_n - 1))
		k.cyl(0.28, 7.8, Vector3(cx, 1.5 + 3.9, -5.95), "y", 12 if lod == 0 else 6)
		k.box(Vector3(0.72, 0.26, 0.72), Vector3(cx, 1.63, -5.95), 0.0)
		k.box(Vector3(0.74, 0.30, 0.74), Vector3(cx, 9.35, -5.95), 0.0)
	k.box(Vector3(8.2, 0.72, 2.6), Vector3(0.0, 9.86, -5.2), 0.03 if lod == 0 else 0.0)
	B.gable_roof(k, 0.0, -5.2, 8.2, 2.6, 10.22, 2.15, B.MARBLE, B.LIMESTONE, B.MARBLE, "z", 0.24)
	B.arched_entrance(k, Vector3(0.0, 1.50, -4.22), 0.0, 2.35, 3.85, 0.60, B.MARBLE, B.TRIM_BRONZE)
	# 본관 코니스 + 파라펫
	var top_y: float = 10.0
	B.cornice(k, 0.0, 0.8, 12.8, 10.0, top_y, 0.78, B.MARBLE, 0.48, true)
	B.flat_roof_parapet(k, 0.0, 0.8, 12.8, 10.0, top_y + 0.78, 1.05, B.LIMESTONE, B.MARBLE, B.ROOF_TAR)
	# 중앙 원통 드럼(열주 창) + 웅장한 구리 돔 + 꼭대기 랜턴
	var dy: float = top_y + 0.88
	k.paint(B.LIMESTONE, 0.65, 0.0, 0.24)
	k.box(Vector3(6.2, 2.2, 6.2), Vector3(0.0, dy + 1.1, 0.8), 0.03 if lod == 0 else 0.0)
	k.paint(B.MARBLE, 0.62, 0.0, 0.22)
	k.cyl(2.85, 3.2, Vector3(0.0, dy + 2.2 + 1.6, 0.8), "y", 18 if lod == 0 else 8)
	if lod == 0:
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0
			k.cyl(0.16, 3.0, Vector3(cos(a) * 2.95, dy + 3.8, 0.8 + sin(a) * 2.95), "y", 8)
		k.glow(Color("#ffe4a8"), 0.42, true)
		k.cyl(2.88, 0.95, Vector3(0.0, dy + 3.9, 0.8), "y", 16)
	# 반구형 구리 돔 (lathe)
	k.paint(B.ROOF_COPPER, 0.45, 0.28, 0.26)
	k.lathe([
		[0.0, 3.05], [0.7, 2.95], [1.5, 2.65], [2.4, 2.10], [3.2, 1.32], [3.75, 0.65], [4.0, 0.12]
	], Vector3(0.0, dy + 5.4, 0.8), "y", 20 if lod == 0 else 8, 0.8)
	# 꼭대기 돔 랜턴
	k.paint(B.MARBLE, 0.58, 0.0, 0.18)
	k.cyl(0.68, 1.6, Vector3(0.0, dy + 9.4 + 0.8, 0.8), "y", 10 if lod == 0 else 6)
	k.glow(Color("#ffe8b0"), 0.68, true)
	k.cyl(0.55, 0.85, Vector3(0.0, dy + 10.2, 0.8), "y", 10 if lod == 0 else 6)
	k.brass()
	k.cone(0.76, 0.05, 1.85, Vector3(0.0, dy + 11.0 + 0.92, 0.8), "y", 10 if lod == 0 else 6)
	return k


# ===== 1950 시청 B: 벽돌·석회암 시계탑 시청 (1층 아치 아케이드 + 높은 시계탑 + 맨사드 날개) =====
static func _townhall_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.82, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 석조 아케이드 기단 (4.4m) + 측면 창
	k.paint(B.LIMESTONE, 0.70, 0.0, 0.34)
	k.box(Vector3(12.8, 4.4, 10.2), Vector3(0.0, 2.2, 0.8), 0.0)
	for sx: float in [-4.0, 0.0, 4.0]:
		B.arched_entrance(k, Vector3(sx, 0.14, -4.32), 0.0, 2.2, 3.65, 0.65, B.MARBLE, B.TRIM_DARK)
	if lod < 2:
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.2, 0.8, 3.8]:
				B.window_unit(k, Vector3(sx * 6.40, 2.35, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.30, 2.10, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
	# 2~3층 적벽돌 의회동
	B.facade_block(k, Vector2(0.0, 0.8), 13.0, 10.0, 4.40, 2, 3.55, 5, 4, B.BRICK_RED, 0.82, 0.34, B.LIMESTONE, 651, {
		"recess": 0.24, "pier_w": 0.62, "corner_w": 0.84, "sill_h": 0.85, "head_h": 0.45,
		"max_win_w": 1.25, "lit_ratio": 0.45
	})
	var top_y: float = 4.40 + 7.10
	B.cornice(k, 0.0, 0.8, 13.0, 10.0, top_y, 0.62, B.LIMESTONE, 0.42, true)
	B.mansard_roof(k, 0.0, 0.8, 13.0, 10.0, top_y + 0.62, 2.85, B.ROOF_SLATE, B.LIMESTONE, 4, 2, 652)
	# 중앙 시계탑 (높이 24m, 4면 발광 시계 문자판)
	k.paint(B.BRICK_RED, 0.80, 0.0, 0.32)
	k.box(Vector3(4.4, 18.8, 4.4), Vector3(0.0, 9.4, -2.4), 0.03 if lod == 0 else 0.0)
	B.cornice(k, 0.0, -2.4, 4.4, 4.4, 15.2, 0.46, B.LIMESTONE, 0.30, false)
	B.cornice(k, 0.0, -2.4, 4.4, 4.4, 18.8, 0.56, B.LIMESTONE, 0.36, true)
	# 4면 시계 문자판 (야간 발광)
	for side: int in range(4):
		var a: float = float(side) * PI * 0.5
		var pos := Vector3(sin(a) * 2.24, 17.1, -2.4 - cos(a) * 2.24)
		var axis_s: String = "z" if side % 2 == 0 else "x"
		k.paint(B.LIMESTONE, 0.58, 0.0, 0.2)
		k.cyl(1.18, 0.14, pos, axis_s, 14 if lod == 0 else 8)
		k.glow(Color("#fff2cc"), 0.68, true)
		k.cyl(1.00, 0.18, pos, axis_s, 14 if lod == 0 else 8)
		if lod == 0:
			k.iron()
			k.box(Vector3(0.08, 0.65, 0.24) if axis_s == "z" else Vector3(0.24, 0.65, 0.08), pos + Vector3(0, 0.22, 0), 0.0)
	# 시계탑 피라미드 구리 지붕
	k.paint(B.ROOF_COPPER, 0.48, 0.26, 0.28)
	k.cone(2.55, 0.12, 4.8, Vector3(0.0, 19.36 + 2.4, -2.4), "y", 4)
	k.brass()
	k.cyl(0.06, 1.8, Vector3(0.0, 24.9, -2.4), "y", 6)
	return k


# ===== 1950 호텔 A: 7층 그랜드 호텔 (황동 캐노피 입구 + 프렌치 발코니 + 녹청 구리 맨사드) =====
static func _hotel_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 화강암 호텔 로비 (4.6m) + 황동 테두리 돌출 캐노피
	k.paint(B.LIMESTONE, 0.68, 0.0, 0.30)
	k.box(Vector3(12.6, 4.6, 10.6), Vector3(0.0, 2.3, 0.9), 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -4.42), 0.0, 2.6, 3.7, 0.72, B.MARBLE, B.TRIM_BRONZE)
	# 그랜드 호텔 캐노피 (-Z 돌출)
	k.paint(B.TRIM_BURGUNDY, 0.65, 0.05, 0.2)
	k.box(Vector3(4.6, 0.52, 2.1), Vector3(0.0, 3.65, -5.45), 0.02 if lod == 0 else 0.0)
	k.brass()
	k.box(Vector3(4.72, 0.10, 2.22), Vector3(0.0, 3.92, -5.45), 0.0)
	if lod == 0:
		k.glow(Color("#ffe6b0"), 0.64, true)
		k.box(Vector3(4.1, 0.06, 1.65), Vector3(0.0, 3.36, -5.45), 0.0)
		for sx: float in [-2.1, 2.1]:
			k.cyl(0.08, 3.5, Vector3(sx, 1.82, -6.32), "y", 8)
	if lod < 2:
		for sx: float in [-4.2, 4.2]:
			B.window_unit(k, Vector3(sx, 2.35, -4.42), 0.0, 1.65, 2.35, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.4, 0.0, 2.4, 4.4]:
				B.window_unit(k, Vector3(sx * 6.30, 2.35, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.25, 2.25, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.9, 12.6, 10.6, 4.60, 0.48, B.MARBLE, 0.34, false)
	# 2~6층 객실부 (5개 층, 따뜻한 크림 석회암 + 황동/철제 발코니)
	B.facade_block(k, Vector2(0.0, 0.9), 12.4, 10.4, 5.08, 5, 3.15, 5, 4, B.STUCCO_CREAM, 0.72, 0.28, B.MARBLE, 661, {
		"recess": 0.24, "pier_w": 0.58, "corner_w": 0.85, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.15, "lit_ratio": 0.42
	})
	# 2층·5층 중앙 프렌치 발코니
	B.balcony(k, Vector3(0.0, 5.15, -4.30), 0.0, 5.2, 0.95, B.MARBLE, B.TRIM_DARK, false)
	B.balcony(k, Vector3(0.0, 5.15 + 3.15 * 3.0, -4.30), 0.0, 5.2, 0.95, B.MARBLE, B.TRIM_DARK, false)
	var top_y: float = 5.08 + 3.15 * 5.0
	B.cornice(k, 0.0, 0.9, 12.4, 10.4, top_y, 0.68, B.MARBLE, 0.44, true)
	# 7층 높은 구리 맨사드 지붕 + 도머
	B.mansard_roof(k, 0.0, 0.9, 12.4, 10.4, top_y + 0.68, 3.65, B.ROOF_COPPER, B.MARBLE, 4, 3, 662)
	B.chimney(k, Vector3(-3.8, top_y + 4.1, 2.8), 0.95, 0.95, 2.2, B.LIMESTONE, 2)
	B.chimney(k, Vector3(3.8, top_y + 4.1, 2.8), 0.95, 0.95, 2.2, B.LIMESTONE, 2)
	return k


# ===== 1950 호텔 B: 8층 아르데코 리조트·도심 그랜드 호텔 (쌍날개 U자 + 옥상 파고라 + 조명 캐노피) =====
static func _hotel_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.82, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1~2층 포디엄 (6.4m) + 측면 창
	k.paint(B.SANDSTONE, 0.70, 0.0, 0.30)
	k.box(Vector3(12.4, 4.4, 10.6), Vector3(0.0, 2.2, 0.9), 0.0)
	B.arched_entrance(k, Vector3(0.0, 0.14, -4.42), 0.0, 2.8, 3.8, 0.72, B.MARBLE, B.TRIM_NAVY)
	k.paint(B.TRIM_NAVY, 0.55, 0.15, 0.2)
	k.box(Vector3(5.2, 0.58, 2.0), Vector3(0.0, 3.72, -5.42), 0.0)
	if lod == 0:
		k.glow(Color("#ffe6b2"), 0.62, true)
		k.box(Vector3(4.8, 0.10, 2.08), Vector3(0.0, 3.72, -5.42), 0.0)
	if lod < 2:
		for sx: float in [-4.2, 4.2]:
			B.window_unit(k, Vector3(sx, 2.25, -4.42), 0.0, 1.55, 2.25, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
		for sx: float in [-1.0, 1.0]:
			for bz: float in [-2.2, 0.4, 3.0, 4.8]:
				B.window_unit(k, Vector3(sx * 6.20, 2.25, bz), PI * 0.5 if sx < 0.0 else -PI * 0.5, 1.25, 2.15, B.MARBLE, true, 0, Color(0, 0, 0, 0), true)
	B.cornice(k, 0.0, 0.9, 12.4, 10.6, 4.40, 0.44, B.MARBLE, 0.32, false)
	# 2~7층 본체 (6개 층) + 8층 펜트하우스 후퇴
	B.facade_block(k, Vector2(0.0, 0.9), 11.8, 10.2, 4.84, 6, 3.12, 5, 4, B.BRICK_BUFF, 0.78, 0.32, B.MARBLE, 671, {
		"recess": 0.24, "pier_w": 0.56, "corner_w": 0.84, "sill_h": 0.78, "head_h": 0.42,
		"max_win_w": 1.15, "lit_ratio": 0.44
	})
	var y7: float = 4.84 + 3.12 * 6.0
	B.cornice(k, 0.0, 0.9, 11.8, 10.2, y7, 0.56, B.MARBLE, 0.38, true)
	B.flat_roof_parapet(k, 0.0, 0.9, 11.8, 10.2, y7 + 0.56, 0.95, B.BRICK_BUFF, B.MARBLE, B.ROOF_TAR)
	B.facade_block(k, Vector2(0.0, 1.0), 8.2, 7.2, y7 + 0.65, 1, 3.40, 3, 2, B.MARBLE, 0.64, 0.22, B.TRIM_BRONZE, 675, {
		"recess": 0.22, "pier_w": 0.58, "corner_w": 0.75, "sill_h": 0.68, "head_h": 0.42,
		"max_win_w": 1.45, "lit_ratio": 0.65
	})
	B.cornice(k, 0.0, 1.0, 8.2, 7.2, y7 + 4.05, 0.48, B.MARBLE, 0.32, false)
	B.water_tank(k, Vector3(2.4, y7 + 4.55, 2.0), 0.88)
	return k


# ===== 1950 극장 A: 아르데코 무비 팰리스 (기하 추상 무늬 조명 마키 + 수직 핀 타워 + 매표소) =====
static func _cinema_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 상영관 주 몸체 (창 없는 두꺼운 벽돌·석조 극장 홀, 높이 11.2m)
	k.paint(B.BRICK_OCHRE, 0.82, 0.0, 0.36)
	k.box(Vector3(12.2, 11.2, 11.2), Vector3(0.0, 5.6, 0.8), 0.03 if lod == 0 else 0.0)
	# 측면 장식 수직 필라스터 리듬 (밋밋하지 않게)
	if lod < 2:
		k.paint(B.LIMESTONE, 0.68, 0.0, 0.28)
		for sx: float in [-1.0, 1.0]:
			for i: int in range(5):
				var pz: float = -3.4 + float(i) * 2.1
				k.box(Vector3(0.32, 10.6, 0.62), Vector3(sx * 6.18, 5.5, pz), 0.0)
	# 전면 아르데코 계단식 파사드 (크림 석조 + 수직 기하 핀 + 추상 셰브론 장식)
	k.paint(B.LIMESTONE, 0.64, 0.0, 0.24)
	k.box(Vector3(12.6, 12.6, 1.6), Vector3(0.0, 6.3, -4.4), 0.03 if lod == 0 else 0.0)
	k.box(Vector3(7.4, 2.2, 1.8), Vector3(0.0, 13.7, -4.4), 0.03 if lod == 0 else 0.0)
	k.box(Vector3(4.2, 1.8, 1.9), Vector3(0.0, 15.7, -4.4), 0.03 if lod == 0 else 0.0)
	# 중앙 아르데코 수직 조명 핀 타워 (글자 없이 순수 기하학 조명띠만!)
	k.paint(B.TRIM_BURGUNDY, 0.42, 0.25, 0.18)
	k.box(Vector3(1.55, 10.4, 1.85), Vector3(0.0, 11.6, -5.65), 0.02 if lod == 0 else 0.0)
	k.brass()
	k.box(Vector3(0.32, 11.2, 2.05), Vector3(0.0, 11.8, -5.75), 0.0)
	# 야간 기하 발광 스트라이프 (추상 무늬)
	k.glow(Color("#ffcf6e"), 0.85, true)
	for sx: float in [-0.55, 0.55]:
		k.box(Vector3(0.14, 9.2, 1.95), Vector3(sx, 11.6, -5.72), 0.0)
	for gy: float in [7.8, 9.6, 11.4, 13.2, 15.0]:
		k.glow(Color("#ff8a4c"), 0.72, true)
		k.box(Vector3(1.68, 0.16, 1.92), Vector3(0.0, gy, -5.70), 0.0)
	# 전면 대형 돌출 마키 캐노피 (사다리꼴 형상, 14m 대지 안)
	k.paint(B.TRIM_BURGUNDY, 0.45, 0.20, 0.20)
	var m_r0: Array = [
		Vector3(-4.5, 3.85, -5.0), Vector3(4.5, 3.85, -5.0),
		Vector3(3.3, 3.85, -6.8), Vector3(-3.3, 3.85, -6.8)
	]
	var m_r1: Array = [
		Vector3(-4.5, 5.15, -5.0), Vector3(4.5, 5.15, -5.0),
		Vector3(3.3, 5.15, -6.8), Vector3(-3.3, 5.15, -6.8)
	]
	k.loft([m_r0, m_r1], true, true, true, 0.35)
	k.glow(Color("#fff2c8"), 0.82, true)
	k.box(Vector3(6.0, 0.72, 0.10), Vector3(0.0, 4.50, -6.82), 0.0)
	if lod == 0:
		k.paint(B.TRIM_BURGUNDY, 0.45, 0.20, 0.18)
		for di: int in range(-2, 3):
			k.box(Vector3(0.24, 0.46, 0.14), Vector3(float(di) * 1.12, 4.50, -6.84), 0.0)
		# 마키 테두리 조명 전구 줄 + 아르데코 플루팅 기둥
		k.glow(Color("#ffe29e"), 0.85, true)
		for bi: int in range(-5, 6):
			k.ball(0.09, Vector3(float(bi) * 0.58, 3.82, -6.78), 6)
			k.ball(0.09, Vector3(float(bi) * 0.58, 5.18, -6.78), 6)
		k.paint(B.MARBLE, 0.58, 0.0, 0.20)
		for sx: float in [-5.8, -5.2, 5.2, 5.8]:
			k.cyl(0.24, 12.2, Vector3(sx, 6.2, -5.22), "y", 10)
	# 1층 오목 로비 + 중앙 8각 매표소 + 추상 포스터 액자
	k.paint(Color("#1c1a1c"), 0.8, 0.0, 0.2)
	k.box(Vector3(8.2, 3.6, 1.4), Vector3(0.0, 1.9, -4.6), 0.0)
	B.set_glass(k, true, 0, 0.36)
	k.box(Vector3(6.8, 2.8, 0.12), Vector3(0.0, 1.55, -4.45), 0.0)
	if lod < 2:
		# 중앙 매표소 키오스크
		k.brass()
		k.cyl(0.72, 1.05, Vector3(0.0, 0.66, -5.85), "y", 8)
		B.set_glass(k, true, 0, 0.38)
		k.cyl(0.66, 1.25, Vector3(0.0, 1.80, -5.85), "y", 8)
		k.paint(B.TRIM_BURGUNDY, 0.48, 0.2, 0.2)
		k.cyl(0.78, 0.38, Vector3(0.0, 2.60, -5.85), "y", 8)
		# 좌우 추상 기하 포스터 라이트박스
		for sx: float in [-4.6, 4.6]:
			k.brass()
			k.box(Vector3(1.35, 1.95, 0.14), Vector3(sx, 2.05, -5.22), 0.0)
			k.glow(Color("#ffe4b8"), 0.58, true)
			k.box(Vector3(1.12, 1.70, 0.16), Vector3(sx, 2.05, -5.25), 0.0)
			if lod == 0:
				k.paint(B.TRIM_NAVY if sx < 0.0 else B.TRIM_BURGUNDY, 0.5, 0.0, 0.1)
				k.box(Vector3(0.72, 0.68, 0.18), Vector3(sx, 2.25, -5.27), 0.0)
	B.flat_roof_parapet(k, 0.0, 0.8, 12.2, 11.2, 11.2, 0.85, B.BRICK_OCHRE, B.LIMESTONE, B.ROOF_TAR)
	B.rooftop_hvac(k, Vector3(2.4, 11.3, 2.5), 2.8, 1.3, 1.8)
	return k


# ===== 1950 극장 B: 유선형 모던(Streamline Moderne) 코너 극장 (곡면 파사드 + 둥근 마키) =====
static func _cinema_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.34)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.STUCCO_CREAM, 0.72, 0.0, 0.26)
	k.box(Vector3(11.0, 10.4, 10.0), Vector3(0.6, 5.2, 1.2), 0.03 if lod == 0 else 0.0)
	# 측면 유선형 수평 밴드 + 수직 리브 (옆면 밋밋함 해소)
	if lod == 0:
		k.paint(B.TRIM_NAVY, 0.42, 0.32, 0.18)
		for sy: float in [4.2, 7.6, 9.8]:
			k.box(Vector3(11.24, 0.26, 10.24), Vector3(0.6, sy, 1.2), 0.0)
		k.paint(B.MARBLE, 0.62, 0.0, 0.22)
		for i: int in range(5):
			var pz: float = -2.4 + float(i) * 2.0
			for sx: float in [-4.95, 6.15]:
				k.cyl(0.22, 9.6, Vector3(sx, 5.0, pz), "y", 8)
	# 앞쪽 둥근 원통 타워 코너 + 수평 띠 장식 (14m 대지 안)
	k.paint(B.STUCCO_CREAM, 0.68, 0.0, 0.24)
	k.cyl(2.9, 12.6, Vector3(-2.4, 6.3, -2.4), "y", 18 if lod == 0 else 8)
	if lod < 2:
		for sy: float in [6.8, 8.2, 9.6, 11.2]:
			k.paint(B.TRIM_NAVY, 0.42, 0.35, 0.16)
			k.cyl(3.02, 0.24, Vector3(-2.4, sy, -2.4), "y", 18 if lod == 0 else 8)
	k.glow(Color("#7ae2ff"), 0.68, true)
	k.cyl(3.06, 0.18, Vector3(-2.4, 12.1, -2.4), "y", 18 if lod == 0 else 8)
	# 곡면 돌출 마키 캐노피
	k.paint(B.TRIM_NAVY, 0.40, 0.30, 0.18)
	k.cyl(4.15, 1.15, Vector3(-2.4, 4.35, -2.4), "y", 18 if lod == 0 else 8)
	k.glow(Color("#fff2cc"), 0.84, true)
	k.cyl(4.22, 0.56, Vector3(-2.4, 4.35, -2.4), "y", 18 if lod == 0 else 8)
	# 1층 유리 로비 입구
	B.set_glass(k, true, 0, 0.36)
	k.cyl(2.96, 3.2, Vector3(-2.4, 1.75, -2.4), "y", 16 if lod == 0 else 8)
	k.paint(B.TRIM_ALUM, 0.32, 0.82, 0.14)
	k.box(Vector3(5.8, 0.35, 0.35), Vector3(2.8, 4.2, -3.82), 0.0)
	B.flat_roof_parapet(k, 0.6, 1.2, 11.0, 10.0, 10.4, 0.78, B.STUCCO_CREAM, B.TRIM_NAVY, B.ROOF_TAR)
	B.rooftop_hvac(k, Vector3(2.6, 10.5, 2.6), 2.6, 1.2, 1.7)
	return k


# ===== 1950 창고 A: 3층 적벽돌 물류 창고 (하역장 도크 + 미닫이 철문 + 호이스트 빔 + 물탱크) =====
static func _warehouse_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_RAW, 0.88, 0.0, 0.46)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 높은 콘크리트 하역 도크 플랫폼 (높이 1.15m, 트럭 짐칸 높이)
	k.paint(B.CONC_MID, 0.84, 0.0, 0.44)
	k.box(Vector3(12.6, 1.15, 12.0), Vector3(0.0, 0.575, 0.2), 0.02 if lod == 0 else 0.0)
	# 1층 하역장 벽 + 대형 철제 롤업/미닫이 화물문 3개 + 철제 차양
	k.paint(B.BRICK_DARK, 0.86, 0.0, 0.54)
	k.box(Vector3(12.2, 3.9, 10.2), Vector3(0.0, 1.15 + 1.95, 1.0), 0.0)
	if lod < 2:
		for sx: float in [-3.6, 0.0, 3.6]:
			k.paint(B.CONC_DARK, 0.75, 0.2, 0.45)
			k.box(Vector3(2.55, 3.15, 0.24), Vector3(sx, 1.15 + 1.575, -4.12), 0.0)
			k.paint(B.ROOF_METAL, 0.55, 0.65, 0.42)
			k.box(Vector3(2.25, 2.95, 0.14), Vector3(sx, 1.15 + 1.475, -4.18), 0.0)
		# 하역장 철제 비막이 캐노피
		var ckeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0.0, 4.72, -5.0))
		k.paint(B.ROOF_METAL, 0.55, 0.58, 0.40)
		k.box(Vector3(12.4, 0.12, 2.1), Vector3.ZERO, 0.0)
		k.xf = ckeep
	# 2~3층 적벽돌 산업용 창고 본체 (격자형 넓은 공장창)
	B.facade_block(k, Vector2(0.0, 1.0), 12.2, 10.2, 5.05, 2, 3.35, 4, 3, B.BRICK_RED, 0.86, 0.52, B.TRIM_DARK, 701, {
		"recess": 0.24, "pier_w": 0.68, "corner_w": 0.84, "sill_h": 0.85, "head_h": 0.45,
		"max_win_w": 1.75, "lit_ratio": 0.30
	})
	var top_y: float = 5.05 + 6.70
	B.flat_roof_parapet(k, 0.0, 1.0, 12.2, 10.2, top_y, 0.95, B.BRICK_RED, B.CONC_MID, B.ROOF_TAR)
	# 전면 중앙 호이스트(도르래) 돌출 박공과 철골 빔
	k.paint(B.BRICK_RED, 0.86, 0.0, 0.48)
	k.box(Vector3(2.8, 1.65, 0.42), Vector3(0.0, top_y + 1.55, -3.95), 0.0)
	if lod < 2:
		k.iron()
		k.box(Vector3(0.18, 0.22, 2.4), Vector3(0.0, top_y + 1.65, -4.95), 0.0)
	B.water_tank(k, Vector3(-3.6, top_y + 0.16, 3.2), 1.0)
	B.rooftop_penthouse(k, Vector3(3.2, top_y + 0.16, 2.8), Vector3(3.0, 2.4, 2.8), B.BRICK_DARK, B.CONC_MID)
	return k


# ===== 1950 창고 B: 톱니지붕(Sawtooth) 채광 공장형 창고 + 벽돌 굴뚝 + 화물 도크 =====
static func _warehouse_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_RAW, 0.88, 0.0, 0.46)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 단층 높은 산업용 홀 본체 (높이 5.4m)
	B.facade_block(k, Vector2(0.0, 0.6), 12.6, 11.2, 0.20, 1, 5.2, 4, 4, B.BRICK_CLINKER, 0.86, 0.54, B.CONC_MID, 711, {
		"recess": 0.22, "pier_w": 0.65, "corner_w": 0.82, "sill_h": 1.65, "head_h": 0.65,
		"max_win_w": 1.85, "lit_ratio": 0.35, "sides": [1, 2, 3]
	})
	# 앞면 화물 출입구 2개 + 사무실 입구
	k.paint(B.BRICK_CLINKER, 0.86, 0.0, 0.52)
	k.box(Vector3(12.6, 5.2, 0.45), Vector3(0.0, 2.80, -4.78), 0.0)
	if lod < 2:
		for sx: float in [-3.4, 0.4]:
			k.paint(B.ROOF_METAL, 0.56, 0.65, 0.42)
			k.box(Vector3(2.85, 3.65, 0.18), Vector3(sx, 2.02, -5.02), 0.0)
		B.window_unit(k, Vector3(4.2, 2.85, -5.02), 0.0, 1.85, 1.65, B.CONC_LIGHT, true, 0, Color(0, 0, 0, 0), true)
	# 3연속 톱니지붕(Sawtooth Roof) + 북향 채광 유리
	var bay_d: float = 11.2 / 3.0
	for i: int in range(3):
		var z0: float = -5.0 + float(i) * bay_d
		var z1: float = z0 + bay_d
		# 직각삼각 톱니 단면 (수직 채광면은 -Z쪽, 완만한 경사 지붕은 +Z쪽)
		k.paint(B.ROOF_METAL, 0.64, 0.42, 0.45)
		var sp: Array = [Vector2(z0, 5.40), Vector2(z1, 5.40), Vector2(z0, 7.65)]
		var skeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.0, 0.0))
		k.extrude(sp, -6.35, 6.35, 0.3)
		k.xf = skeep
		# 수직 채광 유리창 (밤에 작업장 불빛)
		if lod < 2:
			B.set_glass(k, true, 0, 0.28)
			k.box(Vector3(11.8, 1.55, 0.08), Vector3(0.0, 6.50, z0 - 0.04), 0.0)
	# 뒤편 붉은 벽돌 굴뚝
	k.paint(B.BRICK_RED, 0.84, 0.0, 0.55)
	k.cone(0.72, 0.42, 13.8, Vector3(5.2, 6.9, 5.2), "y", 12 if lod == 0 else 6)
	k.paint(B.LIMESTONE, 0.72, 0.0, 0.42)
	k.cyl(0.48, 0.26, Vector3(5.2, 13.8, 5.2), "y", 12 if lod == 0 else 6)
	return k


# ===== 1950 주유소 A: 복고풍 유선형 흰 법랑·청록 주유소 (돌출 평지붕 캐노피 + 복고 주유기 + 추상 사인폴) =====
static func _gas_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 아스팔트/콘크리트 주유소 마당
	k.paint(B.CONC_DARK, 0.90, 0.0, 0.44)
	k.box(Vector3(13.6, 0.12, 13.6), Vector3(0.0, 0.06, 0.0), 0.0)
	# 뒤편 정비소·사무실 건물 (흰 법랑 패널 + 청록 줄무늬)
	k.paint(B.STUCCO_WHITE, 0.40, 0.12, 0.20)
	k.box(Vector3(11.6, 4.1, 5.0), Vector3(0.0, 2.15, 3.6), 0.03 if lod == 0 else 0.0)
	# 상단 청록·적색 장식 띠 (상표 없는 순수 복고 줄무늬)
	k.paint(B.ROOF_COPPER, 0.36, 0.20, 0.15)
	k.box(Vector3(11.82, 0.46, 5.22), Vector3(0.0, 3.85, 3.6), 0.0)
	k.paint(B.TRIM_BURGUNDY, 0.40, 0.15, 0.15)
	k.box(Vector3(11.86, 0.18, 5.26), Vector3(0.0, 3.45, 3.6), 0.0)
	# 왼쪽 유리 사무실 + 오른쪽 정비 차고 2칸
	B.set_glass(k, true, 0, 0.36)
	k.box(Vector3(3.8, 2.35, 0.10), Vector3(-3.3, 1.85, 1.08), 0.0)
	if lod < 2:
		for gx: float in [0.6, 3.8]:
			k.paint(B.CONC_MID, 0.65, 0.2, 0.35)
			k.box(Vector3(2.65, 2.85, 0.16), Vector3(gx, 1.55, 1.08), 0.0)
			B.set_glass(k, true, 0, 0.24)
			k.box(Vector3(2.25, 0.65, 0.20), Vector3(gx, 2.25, 1.07), 0.0)
	# 앞쪽 대형 돌출 캐노피 지붕 (주유소 핵심 실루엣!)
	k.paint(B.STUCCO_WHITE, 0.38, 0.15, 0.18)
	k.box(Vector3(10.6, 0.62, 5.2), Vector3(-0.6, 4.35, -2.0), 0.04 if lod == 0 else 0.0)
	k.paint(B.ROOF_COPPER, 0.35, 0.22, 0.14)
	k.box(Vector3(10.76, 0.22, 5.36), Vector3(-0.6, 4.35, -2.0), 0.0)
	k.glow(Color("#fff2d4"), 0.78, true)
	k.box(Vector3(9.4, 0.08, 4.0), Vector3(-0.6, 4.02, -2.0), 0.0)
	# 캐노피 기둥 2개 + 주유 섬(Pump Island) + 복고풍 둥근 주유기 3대
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.34)
	k.box(Vector3(8.6, 0.22, 1.35), Vector3(-0.6, 0.23, -2.0), 0.02 if lod == 0 else 0.0)
	k.paint(B.STUCCO_WHITE, 0.40, 0.2, 0.22)
	for px: float in [-3.9, 2.7]:
		k.cyl(0.22, 3.85, Vector3(px, 2.15, -2.0), "y", 10 if lod == 0 else 6)
	if lod < 2:
		for px: float in [-2.4, -0.6, 1.2]:
			k.paint(B.TRIM_BURGUNDY, 0.35, 0.2, 0.2)
			k.box(Vector3(0.56, 1.48, 0.42), Vector3(px, 1.08, -2.0), 0.04 if lod == 0 else 0.0)
			k.paint(B.STUCCO_WHITE, 0.35, 0.1, 0.1)
			k.box(Vector3(0.42, 0.46, 0.46), Vector3(px, 1.36, -2.0), 0.0)
			k.glow(Color("#ffeab8"), 0.65, true)
			k.cyl(0.18, 0.14, Vector3(px, 2.02, -2.0), "z", 10 if lod == 0 else 6)
			if lod == 0:
				# 주유 호스 + 안전 볼라드
				k.rubber()
				k.tube([Vector3(px + 0.30, 1.35, -2.0), Vector3(px + 0.46, 0.95, -2.0), Vector3(px + 0.32, 0.68, -2.0)], 0.025, 6)
		if lod == 0:
			k.paint(Color("#c4962c"), 0.48, 0.2, 0.25)
			for bx: float in [-4.5, 3.3]:
				for bz: float in [-2.45, -1.55]:
					k.cyl(0.09, 0.95, Vector3(bx, 0.58, bz), "y", 8)
			B.rooftop_hvac(k, Vector3(-2.4, 4.20, 3.8), 2.1, 0.95, 1.4)
	# 앞쪽 모서리 추상 사인 폴 (글자 없는 원반+기하 사인)
	k.paint(B.ROOF_METAL, 0.42, 0.65, 0.25)
	k.cyl(0.16, 7.2, Vector3(5.6, 3.6, -5.2), "y", 10 if lod == 0 else 6)
	k.paint(B.TRIM_BURGUNDY, 0.38, 0.2, 0.15)
	k.cyl(1.15, 0.24, Vector3(5.6, 6.8, -5.2), "z", 16 if lod == 0 else 8)
	k.glow(Color("#fff0c8"), 0.78, true)
	k.cyl(0.88, 0.28, Vector3(5.6, 6.8, -5.2), "z", 14 if lod == 0 else 8)
	return k


# ===== 1950 주유소 B: 미드센추리 나비날개(Butterfly) V자 경사 캐노피 주유소 =====
static func _gas_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_DARK, 0.90, 0.0, 0.44)
	k.box(Vector3(13.6, 0.12, 13.6), Vector3(0.0, 0.06, 0.0), 0.0)
	# 뒤편 따뜻한 크림·벽돌 정비소
	k.paint(B.STUCCO_CREAM, 0.72, 0.0, 0.28)
	k.box(Vector3(11.2, 3.9, 4.8), Vector3(0.0, 2.05, 3.8), 0.02 if lod == 0 else 0.0)
	k.paint(B.BRICK_OCHRE, 0.82, 0.0, 0.36)
	k.box(Vector3(11.4, 1.1, 5.0), Vector3(0.0, 0.65, 3.8), 0.0)
	B.set_glass(k, true, 0, 0.36)
	k.box(Vector3(4.2, 2.15, 0.10), Vector3(3.0, 2.15, 1.38), 0.0)
	if lod < 2:
		k.paint(B.ROOF_METAL, 0.56, 0.6, 0.38)
		k.box(Vector3(3.2, 2.85, 0.14), Vector3(-2.6, 1.55, 1.38), 0.0)
	# V자 나비날개 경사 캐노피 (미드센추리 상징!)
	k.paint(B.STUCCO_OCHRE, 0.48, 0.1, 0.20)
	for sz: float in [-1.0, 1.0]:
		var bkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -sz * 0.22), Vector3(0.0, 4.45, -2.2 + sz * 1.45))
		k.box(Vector3(10.8, 0.26, 3.1), Vector3.ZERO, 0.0)
		k.xf = bkeep
	k.glow(Color("#ffeec8"), 0.76, true)
	k.box(Vector3(9.2, 0.08, 1.8), Vector3(0.0, 4.02, -2.2), 0.0)
	# 중앙 V자 강철 기둥 2쌍 + 주유 섬 + 주유기 3대
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.34)
	k.box(Vector3(8.2, 0.22, 1.35), Vector3(0.0, 0.23, -2.2), 0.0)
	k.paint(B.TRIM_DARK, 0.45, 0.65, 0.25)
	for px: float in [-3.4, 3.4]:
		k.tube([Vector3(px, 0.2, -2.2), Vector3(px, 4.3, -3.2)], 0.12, 6)
		k.tube([Vector3(px, 0.2, -2.2), Vector3(px, 4.3, -1.2)], 0.12, 6)
	if lod < 2:
		for px: float in [-1.8, 0.0, 1.8]:
			k.paint(B.TRIM_NAVY, 0.36, 0.2, 0.2)
			k.box(Vector3(0.56, 1.45, 0.42), Vector3(px, 1.06, -2.2), 0.03 if lod == 0 else 0.0)
			k.glow(Color("#ffeab8"), 0.65, true)
			k.cyl(0.18, 0.14, Vector3(px, 1.98, -2.2), "z", 10 if lod == 0 else 6)
			if lod == 0:
				k.rubber()
				k.tube([Vector3(px + 0.30, 1.32, -2.2), Vector3(px + 0.46, 0.92, -2.2), Vector3(px + 0.32, 0.66, -2.2)], 0.025, 6)
		if lod == 0:
			k.paint(Color("#c4962c"), 0.48, 0.2, 0.25)
			for bx: float in [-3.9, 3.9]:
				for bz: float in [-2.65, -1.75]:
					k.cyl(0.09, 0.95, Vector3(bx, 0.58, bz), "y", 8)
			B.rooftop_hvac(k, Vector3(2.2, 4.00, 3.8), 2.0, 0.9, 1.3)
	return k
