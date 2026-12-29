extends RefCounted

# 1975년대 모더니즘·브루탈리즘·고층 커튼월 건물 (13종):
# slab (a, b, c), office (a, b, c), mall_2x1 (a, b), parking (a, b), tower (a, b, c)

const B := preload("res://scripts/models/building_models.gd")


static func names() -> Array:
	return [
		"b1975_slab_a", "b1975_slab_b", "b1975_slab_c",
		"b1975_office_a", "b1975_office_b", "b1975_office_c",
		"b1975_mall_2x1_a", "b1975_mall_2x1_b",
		"b1975_parking_a", "b1975_parking_b",
		"b1975_tower_a", "b1975_tower_b", "b1975_tower_c"
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b1975_slab_a": return _slab_a(lod)
		"b1975_slab_b": return _slab_b(lod)
		"b1975_slab_c": return _slab_c(lod)
		"b1975_office_a": return _office_a(lod)
		"b1975_office_b": return _office_b(lod)
		"b1975_office_c": return _office_c(lod)
		"b1975_mall_2x1_a": return _mall_2x1_a(lod)
		"b1975_mall_2x1_b": return _mall_2x1_b(lod)
		"b1975_parking_a": return _parking_a(lod)
		"b1975_parking_b": return _parking_b(lod)
		"b1975_tower_a": return _tower_a(lod)
		"b1975_tower_b": return _tower_b(lod)
		"b1975_tower_c": return _tower_c(lod)
	return null


# ===== 1975 판상 아파트 12층 A: 수평 발코니 띠 + 콘크리트 칸막이 + 1층 필로티 로비 =====
static func _slab_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.36)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 필로티 콘크리트 기둥 + 유리 현관 로비 (높이 3.6m)
	B.modern_lobby(k, 0.0, 0.4, 12.8, 8.6, 3.6, B.CONC_LIGHT, B.CONC_DARK, 2, 1.8)
	# 2~12층 판상 아파트 본체 (11개 층, 층고 2.95m -> 총 약 36m)
	var fh: float = 2.95
	B.facade_block(k, Vector2(0.0, 0.4), 12.8, 8.4, 3.60, 11, fh, 4, 2, B.CONC_LIGHT, 0.82, 0.36, B.TRIM_BRONZE, 751, {
		"recess": 0.24, "pier_w": 0.56, "corner_w": 0.72, "sill_h": 0.72, "head_h": 0.38,
		"max_win_w": 2.40, "lit_ratio": 0.36, "glass_style": 2, "mullions": false, "sills": false, "headers": false
	})
	# 전면(-Z)과 후면(+Z) 층별 연속 콘크리트 발코니 + 수직 세대 칸막이 (판상 아파트의 핵심 리듬!)
	if lod < 2:
		var step_f: int = 1 if lod == 0 else 2
		for f: int in range(0, 11, step_f):
			var fy: float = 3.60 + float(f) * fh
			# 앞면 돌출 발코니 슬래브 + 콘크리트 난간 벽
			k.paint(B.CONC_WARM, 0.80, 0.0, 0.34)
			k.box(Vector3(12.2, 0.20, 1.35), Vector3(0.0, fy + 0.10, -4.45), 0.0)
			k.paint(B.CONC_LIGHT.darkened(0.06), 0.80, 0.0, 0.36)
			k.box(Vector3(12.2, 0.96, 0.14), Vector3(0.0, fy + 0.64, -5.06), 0.0)
			# 뒤면 작은 발코니
			k.paint(B.CONC_WARM, 0.80, 0.0, 0.34)
			k.box(Vector3(11.6, 0.18, 0.92), Vector3(0.0, fy + 0.09, 5.02), 0.0)
			k.box(Vector3(11.6, 0.88, 0.12), Vector3(0.0, fy + 0.58, 5.42), 0.0)
			if lod == 0:
				# 발코니 상단 금속 난간봉 + 세대간 콘크리트 칸막이
				k.paint(B.TRIM_DARK, 0.48, 0.5, 0.25)
				k.box(Vector3(12.24, 0.06, 0.06), Vector3(0.0, fy + 1.16, -5.06), 0.0)
				k.paint(B.CONC_MID, 0.82, 0.0, 0.38)
				for dx: float in [-6.02, -2.0, 2.0, 6.02]:
					k.box(Vector3(0.18, fh - 0.15, 1.30), Vector3(dx, fy + fh * 0.5, -4.45), 0.0)
	var top_y: float = 3.60 + 11.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.4, 12.8, 8.4, top_y, 1.05, B.CONC_LIGHT, B.CONC_MID, B.ROOF_GRAVEL)
	B.rooftop_penthouse(k, Vector3(-3.2, top_y + 0.16, 0.5), Vector3(3.4, 3.2, 3.6), B.CONC_MID, B.CONC_LIGHT)
	B.rooftop_penthouse(k, Vector3(3.2, top_y + 0.16, 0.5), Vector3(3.4, 3.2, 3.6), B.CONC_MID, B.CONC_LIGHT)
	B.rooftop_hvac(k, Vector3(0.0, top_y + 0.16, 0.8), 2.4, 1.2, 1.6)
	# 옥상 TV 안테나 마스트
	if lod == 0:
		k.steel()
		k.cyl(0.05, 4.4, Vector3(-3.2, top_y + 3.4 + 2.2, 0.5), "y", 6)
		k.box(Vector3(1.6, 0.06, 0.06), Vector3(-3.2, top_y + 7.2, 0.5), 0.0)
	return k


# ===== 1975 판상 아파트 12층 B: 엇갈린 쌍둥이 날개 프리캐스트 아파트 + 유리 계단실 코어 =====
static func _slab_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LAWN_GREEN, 0.90, 0.0, 0.16)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.34)
	k.box(Vector3(4.6, 0.16, 5.2), Vector3(0.0, 0.08, -4.1), 0.0)
	var fh: float = 2.95
	# 왼쪽 날개(앞쪽 -Z로 돌출) + 오른쪽 날개(뒤쪽 +Z로 어긋남)
	B.facade_block(k, Vector2(-3.4, -1.2), 6.2, 7.2, 0.20, 12, fh, 2, 2, B.CONC_WARM, 0.82, 0.38, B.TRIM_BRONZE, 761, {
		"recess": 0.24, "pier_w": 0.52, "corner_w": 0.68, "sill_h": 0.72, "head_h": 0.38,
		"max_win_w": 2.20, "lit_ratio": 0.35, "glass_style": 2, "mullions": false, "sills": false, "headers": false
	})
	B.facade_block(k, Vector2(3.4, 1.4), 6.2, 7.2, 0.20, 12, fh, 2, 2, B.CONC_WARM.darkened(0.04), 0.82, 0.38, B.TRIM_BRONZE, 762, {
		"recess": 0.24, "pier_w": 0.52, "corner_w": 0.68, "sill_h": 0.72, "head_h": 0.38,
		"max_win_w": 2.20, "lit_ratio": 0.38, "glass_style": 2, "mullions": false, "sills": false, "headers": false
	})
	# 중앙 수직 유리 계단실 타워 (밤에 은은하게 켜지는 수직 코어)
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.42)
	k.box(Vector3(2.8, 12.0 * fh + 3.2, 3.8), Vector3(0.0, (12.0 * fh + 3.2) * 0.5, 0.1), 0.0)
	B.set_glass(k, true, 2, 0.24)
	k.box(Vector3(1.55, 11.2 * fh, 0.10), Vector3(0.0, 3.4 + 5.6 * fh, -1.82), 0.0)
	# 입구 캐노피
	k.paint(B.CONC_DARK, 0.78, 0.0, 0.36)
	k.box(Vector3(3.4, 0.26, 2.2), Vector3(0.0, 3.35, -2.75), 0.0)
	# 교차 리듬 발코니 (앞면 짝수층·홀수층 교차 배치)
	if lod < 2:
		var step_f: int = 1 if lod == 0 else 2
		for f: int in range(1, 12, step_f):
			var fy: float = 0.20 + float(f) * fh
			B.balcony(k, Vector3(-3.4, fy, -4.80), 0.0, 4.8, 1.15, B.CONC_LIGHT, B.TRIM_BRONZE, false)
			B.balcony(k, Vector3(3.4, fy, -2.20), 0.0, 4.8, 1.15, B.CONC_LIGHT, B.TRIM_BRONZE, false)
	var top_y: float = 0.20 + 12.0 * fh
	B.flat_roof_parapet(k, -3.4, -1.2, 6.2, 7.2, top_y, 0.95, B.CONC_WARM, B.CONC_LIGHT, B.ROOF_GRAVEL)
	B.flat_roof_parapet(k, 3.4, 1.4, 6.2, 7.2, top_y, 0.95, B.CONC_WARM, B.CONC_LIGHT, B.ROOF_GRAVEL)
	B.rooftop_hvac(k, Vector3(3.4, top_y + 0.16, 1.4), 2.4, 1.15, 1.6)
	return k


# ===== 1975 판상 아파트 10층 C: 깊은 콘크리트 차양띠(브리즈 솔레이유) + 1층 상가 포디엄 =====
static func _slab_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.36)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 유리 상가·로비 포디엄 (3.9m)
	B.modern_lobby(k, 0.0, 0.3, 13.0, 10.2, 3.9, B.CONC_RAW, B.TRIM_BRONZE, 2, 1.8)
	# 2~10층 테라스형 판상 아파트 (9개 층, 층간 깊은 수평 차양 슬래브 돌출)
	var fh: float = 3.00
	B.facade_block(k, Vector2(0.0, 0.4), 12.4, 9.2, 3.90, 9, fh, 5, 3, B.CONC_MID, 0.84, 0.40, B.TRIM_DARK, 771, {
		"recess": 0.28, "pier_w": 0.50, "corner_w": 0.72, "sill_h": 0.68, "head_h": 0.36,
		"max_win_w": 2.0, "lit_ratio": 0.38, "glass_style": 2, "spandrel_col": B.CONC_LIGHT, "spandrel_proj": 0.48,
		"mullions": false, "sills": false, "headers": false
	})
	# 측면 발코니 + 옥상 설비
	if lod < 2:
		for f: int in range(1, 9, 2):
			var fy: float = 3.90 + float(f) * fh
			B.balcony(k, Vector3(-3.0, fy, -4.20), 0.0, 4.4, 1.10, B.CONC_LIGHT, B.TRIM_DARK, false)
			B.balcony(k, Vector3(3.0, fy, -4.20), 0.0, 4.4, 1.10, B.CONC_LIGHT, B.TRIM_DARK, false)
	var top_y: float = 3.90 + 9.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.4, 12.4, 9.2, top_y, 1.05, B.CONC_MID, B.CONC_LIGHT, B.ROOF_TAR)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, 0.8), Vector3(5.2, 3.1, 3.6), B.CONC_RAW, B.CONC_LIGHT)
	B.rooftop_hvac(k, Vector3(-3.8, top_y + 0.16, 0.5), 2.2, 1.15, 1.5)
	return k


# ===== 1975 오피스 A: 14층 브루탈리즘 격자(와플) 콘크리트 오피스 =====
static func _office_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_RAW, 0.86, 0.0, 0.40)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1층 안으로 물러난 브루탈리즘 필로티 로비 (높이 4.6m)
	B.modern_lobby(k, 0.0, 0.0, 12.4, 12.0, 4.6, B.CONC_RAW, B.CONC_DARK, 2, 1.8)
	# 2층 캔틸레버 콘크리트 보 (상부 13층을 떠받치는 육중한 전이 보)
	k.paint(B.CONC_MID, 0.82, 0.0, 0.38)
	k.box(Vector3(13.2, 0.95, 12.8), Vector3(0.0, 5.05, 0.0), 0.04 if lod == 0 else 0.0)
	# 2~14층 깊은 와플 격자 콘크리트 본체 (13개 층, recess=0.38m + 돌출 스팬드럴 0.16m!)
	var fh: float = 3.35
	B.facade_block(k, Vector2(0.0, 0.0), 12.8, 12.4, 5.52, 13, fh, 5, 5, B.CONC_LIGHT, 0.84, 0.42, B.TRIM_BRONZE, 781, {
		"recess": 0.38, "pier_w": 0.62, "corner_w": 0.95, "sill_h": 0.86, "head_h": 0.48,
		"max_win_w": 1.65, "lit_ratio": 0.34, "office_mode": true, "glass_style": 2,
		"spandrel_col": B.CONC_MID, "spandrel_proj": 0.16,
		"mullions": false, "sills": false, "headers": false
	})
	# 브루탈리즘 육중한 최상단 기계실 크라운 (14층 위 오버행 리브)
	var top_y: float = 5.52 + 13.0 * fh
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.44)
	k.box(Vector3(13.4, 2.8, 13.0), Vector3(0.0, top_y + 1.4, 0.0), 0.04 if lod == 0 else 0.0)
	if lod == 0:
		# 크라운 수직 루버 리브
		k.paint(B.CONC_DARK, 0.78, 0.0, 0.45)
		for i: int in range(-5, 6):
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.24, 2.2, 0.30), Vector3(float(i) * 1.15, top_y + 1.4, sz * 6.62), 0.0)
				k.box(Vector3(0.30, 2.2, 0.24), Vector3(sz * 6.82, top_y + 1.4, float(i) * 1.10), 0.0)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 2.8, 0.0), Vector3(6.4, 2.6, 5.8), B.CONC_MID, B.CONC_LIGHT)
	return k


# ===== 1975 오피스 B: 14층 수직 프리캐스트 핀 & 브론즈 유리 오피스 =====
static func _office_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.84, 0.0, 0.36)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.2, 12.4, 11.4, 4.8, B.CONC_WARM, B.TRIM_BRONZE, 2, 1.9)
	# 2~14층 깊은 수직 프리캐스트 핀 커튼월 (13개 층, 8층에 오목 기계층)
	var fh: float = 3.35
	B.curtain_wall_block(k, Vector2(0.0, 0.2), 12.2, 11.2, 4.80, 13, fh, 6, 5, B.CONC_WARM, B.CONC_WARM.darkened(0.08), 2, 791, {
		"fin_proj": 0.42, "fin_w": 0.34, "spandrel_h": 1.05, "lit_ratio": 0.35, "metal": 0.0, "mech_floor": 7
	})
	var top_y: float = 4.80 + 13.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.2, 12.4, 11.4, top_y, 1.45, B.CONC_WARM, B.CONC_LIGHT, B.ROOF_GRAVEL)
	B.rooftop_penthouse(k, Vector3(-2.4, top_y + 0.16, 1.6), Vector3(4.6, 3.2, 4.2), B.CONC_RAW, B.CONC_LIGHT)
	B.rooftop_hvac(k, Vector3(2.8, top_y + 0.16, -1.8), 3.0, 1.45, 2.0)
	return k


# ===== 1975 오피스 C: 12층 3층 포디엄 + 모따기 코너 콘크리트 격자 오피스 =====
static func _office_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.38)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1~3층 넓은 콘크리트 포디엄
	B.modern_lobby(k, 0.0, 0.0, 13.0, 12.4, 4.2, B.CONC_MID, B.CONC_DARK, 2, 1.6)
	B.facade_block(k, Vector2(0.0, 0.0), 13.0, 12.4, 4.20, 2, 3.40, 6, 5, B.CONC_RAW, 0.84, 0.40, B.TRIM_DARK, 801, {
		"recess": 0.30, "pier_w": 0.56, "corner_w": 0.88, "sill_h": 0.80, "head_h": 0.42,
		"max_win_w": 1.60, "lit_ratio": 0.40, "office_mode": true, "glass_style": 2,
		"mullions": false, "sills": false, "headers": false
	})
	B.flat_roof_parapet(k, 0.0, 0.0, 13.0, 12.4, 11.0, 0.85, B.CONC_RAW, B.CONC_LIGHT, B.ROOF_GRAVEL)
	# 4~12층 후퇴 콘크리트 격자 타워 (9개 층)
	B.facade_block(k, Vector2(0.0, 0.4), 9.6, 9.2, 11.0, 9, 3.35, 4, 4, B.CONC_LIGHT, 0.82, 0.36, B.TRIM_BRONZE, 805, {
		"recess": 0.34, "pier_w": 0.56, "corner_w": 0.86, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 1.55, "lit_ratio": 0.35, "office_mode": true, "glass_style": 2,
		"spandrel_col": B.CONC_MID, "spandrel_proj": 0.12,
		"mullions": false, "sills": false, "headers": false
	})
	var top_y: float = 11.0 + 9.0 * 3.35
	B.flat_roof_parapet(k, 0.0, 0.4, 9.6, 9.2, top_y, 1.35, B.CONC_LIGHT, B.CONC_MID, B.ROOF_TAR)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, 0.4), Vector3(4.8, 3.0, 4.4), B.CONC_RAW, B.CONC_LIGHT)
	return k


# ===== 1975 쇼핑몰 2x1 A (28.4m x 13.6m): 콘크리트·벽돌 2층 복합몰 + 아트리움 채광창 + 대형 캐노피 =====
static func _mall_2x1_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.86, 0.0, 0.34)
	k.box(Vector3(28.4, 0.16, 13.6), Vector3(0.0, 0.08, 0.0), 0.0)
	# 1층 넓은 유리 쇼윈도 아케이드 + 벽돌 기둥 (높이 4.8m)
	B.modern_lobby(k, 0.0, 0.5, 26.8, 11.4, 4.8, B.BRICK_OCHRE, B.CONC_LIGHT, 2, 2.2)
	# 2층 프리캐스트 리브 콘크리트 + 넓은 쇼룸 창 (높이 5.2m)
	B.facade_block(k, Vector2(0.0, 0.5), 27.2, 11.8, 4.80, 1, 5.20, 8, 3, B.CONC_WARM, 0.82, 0.34, B.TRIM_BRONZE, 811, {
		"recess": 0.32, "pier_w": 0.85, "corner_w": 1.25, "sill_h": 1.45, "head_h": 1.15,
		"max_win_w": 2.40, "lit_ratio": 0.65, "glass_style": 2, "mullions": true, "sills": false, "headers": false
	})
	# 전면 중앙 돌출 유리 아트리움 현관 파빌리온
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.28)
	k.box(Vector3(8.6, 10.6, 2.2), Vector3(0.0, 5.3, -5.6), 0.03 if lod == 0 else 0.0)
	B.set_glass(k, true, 2, 0.34)
	k.box(Vector3(7.2, 8.6, 0.16), Vector3(0.0, 4.8, -6.72), 0.0)
	if lod == 0:
		# 아트리움 수직 알루미늄 프레임 + 추상 기하 로고 띠
		k.paint(B.TRIM_BRONZE, 0.38, 0.7, 0.18)
		for mx: float in [-2.4, 0.0, 2.4]:
			k.box(Vector3(0.12, 8.6, 0.22), Vector3(mx, 4.8, -6.74), 0.0)
		k.glow(Color("#ffe4a8"), 0.65, true)
		k.box(Vector3(7.6, 0.28, 0.20), Vector3(0.0, 9.65, -6.72), 0.0)
	# 옥상 파라펫 + 중앙 길게 뻗은 유리 채광 천창(Skylight) + 공조기 3대
	B.flat_roof_parapet(k, 0.0, 0.5, 27.2, 11.8, 10.0, 1.15, B.CONC_WARM, B.CONC_LIGHT, B.ROOF_GRAVEL)
	# 중앙 채광 아트리움 박공 유리 지붕
	var sk_prof: Array = [Vector2(-2.2, 10.16), Vector2(2.2, 10.16), Vector2(0.0, 12.15)]
	var skeep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.0, 0.5))
	B.set_glass(k, true, 1, 0.26)
	k.extrude(sk_prof, -9.2, 9.2, 0.3)
	k.xf = skeep
	if lod == 0:
		k.paint(B.TRIM_ALUM, 0.35, 0.75, 0.18)
		for sx: float in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
			k.box(Vector3(0.14, 2.05, 4.5), Vector3(sx, 11.15, 0.5), 0.0)
	B.rooftop_hvac(k, Vector3(-10.2, 10.16, 2.2), 3.0, 1.35, 2.2)
	B.rooftop_hvac(k, Vector3(10.2, 10.16, 2.2), 3.0, 1.35, 2.2)
	B.rooftop_hvac(k, Vector3(10.2, 10.16, -2.2), 2.6, 1.25, 1.8)
	return k


# ===== 1975 쇼핑몰 2x1 B (28.4m x 13.6m): 브루탈리즘 백화점 몰 (오버행 리브 상부 + 1층 아케이드) =====
static func _mall_2x1_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_RAW, 0.86, 0.0, 0.38)
	k.box(Vector3(28.4, 0.16, 13.6), Vector3(0.0, 0.08, 0.0), 0.0)
	# 1층 깊게 들어간 유리 쇼윈도 아케이드 (높이 4.6m)
	B.modern_lobby(k, 0.0, 0.2, 25.4, 10.4, 4.6, B.CONC_RAW, B.TRIM_BRONZE, 2, 1.8)
	# 2~3층 앞으로 크게 튀어나온(오버행) 브루탈리즘 백화점 상자 (27.6m x 12.6m)
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.38)
	k.box(Vector3(27.6, 7.6, 12.6), Vector3(0.0, 4.6 + 3.8, 0.2), 0.04 if lod == 0 else 0.0)
	# 수직 프리캐스트 콘크리트 리브(깊은 음영) + 가로 띠창
	if lod < 2:
		var rib_step: float = 1.6 if lod == 0 else 3.2
		var nrx: int = int(26.4 / rib_step)
		k.paint(B.CONC_MID, 0.80, 0.0, 0.36)
		for i: int in range(nrx + 1):
			var rx: float = -13.2 + float(i) * (26.4 / float(nrx))
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.32, 7.2, 0.48), Vector3(rx, 8.4, 0.2 + sz * 6.45), 0.0)
		var nrz: int = int(11.4 / rib_step)
		for j: int in range(nrz + 1):
			var rz: float = 0.2 - 5.7 + float(j) * (11.4 / float(nrz))
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.48, 7.2, 0.32), Vector3(sx * 13.95, 8.4, rz), 0.0)
	# 백화점 상부 수평 리본창 (2층·3층)
	B.set_glass(k, true, 2, 0.26)
	k.box(Vector3(27.7, 1.05, 12.7), Vector3(0.0, 6.8, 0.2), 0.0)
	B.set_glass(k, true, 2, 0.22)
	k.box(Vector3(27.7, 1.05, 12.7), Vector3(0.0, 10.1, 0.2), 0.0)
	# 옥상 파라펫 + 대형 냉각탑·공조기 스크린
	B.flat_roof_parapet(k, 0.0, 0.2, 27.6, 12.6, 12.2, 1.05, B.CONC_LIGHT, B.CONC_MID, B.ROOF_TAR)
	B.rooftop_penthouse(k, Vector3(-7.0, 12.36, 0.4), Vector3(6.2, 2.8, 4.6), B.CONC_RAW, B.CONC_LIGHT)
	B.rooftop_hvac(k, Vector3(3.5, 12.36, 0.4), 3.6, 1.5, 2.4)
	B.rooftop_hvac(k, Vector3(8.5, 12.36, 0.4), 3.6, 1.5, 2.4)
	return k


# ===== 1975 주차타워 A: 5층 개방형 콘크리트 주차장 (층별 범퍼 난간 + 내부 경사로 + 유리 계단탑 + 차단기) =====
static func _parking_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_DARK, 0.88, 0.0, 0.44)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	var floors: int = 5
	var fh: float = 3.05
	var w: float = 12.8
	var d: float = 11.8
	# 내부 어두운 주차 데크 코어(각 층 바닥이 개방되어 보임)
	if lod >= 2:
		k.paint(B.CONC_MID, 0.84, 0.0, 0.40)
		k.box(Vector3(w, float(floors) * fh, d), Vector3(0.0, float(floors) * fh * 0.5, 0.3), 0.0)
		k.paint(B.CONC_DARK, 0.88, 0.0, 0.4)
		for f: int in range(floors):
			k.box(Vector3(w + 0.08, 1.2, d + 0.08), Vector3(0.0, float(f) * fh + 1.85, 0.3), 0.0)
		return k

	# 층별 개방 바닥 슬래브 + 콘크리트 범퍼 난간벽 (주차장 특유의 줄무늬 개방 구조!)
	for f: int in range(floors):
		var fy: float = float(f) * fh + 0.14
		# 바닥 슬래브
		k.paint(B.CONC_DARK, 0.88, 0.0, 0.44)
		k.box(Vector3(w, 0.30, d), Vector3(0.0, fy + 0.15, 0.3), 0.0)
		if f > 0:
			# 4면 콘크리트 범퍼 난간벽 (1.05m 높이 — 그 위 1.7m는 개방!)
			k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.38)
			k.box(Vector3(w, 1.05, 0.32), Vector3(0.0, fy + 0.82, 0.3 - d * 0.5 + 0.16), 0.0)
			k.box(Vector3(w, 1.05, 0.32), Vector3(0.0, fy + 0.82, 0.3 + d * 0.5 - 0.16), 0.0)
			k.box(Vector3(0.32, 1.05, d - 0.64), Vector3(-w * 0.5 + 0.16, fy + 0.82, 0.3), 0.0)
			k.box(Vector3(0.32, 1.05, d - 0.64), Vector3(w * 0.5 - 0.16, fy + 0.82, 0.3), 0.0)
			# 층별 내부 형광등 천장 조명 띠 (밤에 주차장 층마다 환하게 켜짐!)
			if lod == 0:
				k.glow(Color("#e8f2ff"), 0.55, true)
				k.box(Vector3(w - 2.4, 0.12, d - 2.4), Vector3(0.0, fy - 0.08, 0.3), 0.0)
	# 옥상 주차 데크 난간 + 조명 기둥
	var top_y: float = float(floors) * fh + 0.14
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.38)
	k.box(Vector3(w, 0.30, d), Vector3(0.0, top_y + 0.15, 0.3), 0.0)
	B.flat_roof_parapet(k, 0.0, 0.3, w, d, top_y + 0.30, 1.05, B.CONC_LIGHT, B.CONC_MID, B.CONC_DARK)

	# 외곽 노출 콘크리트 기둥 열주 (전층 관통)
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.42)
	for ix: int in range(5):
		var px: float = -w * 0.5 + 0.35 + float(ix) * ((w - 0.70) / 4.0)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.55, top_y + 0.8, 0.55), Vector3(px, (top_y + 0.8) * 0.5, 0.3 + sz * (d * 0.5 - 0.35)), 0.02 if lod == 0 else 0.0)
	for iz: int in range(1, 4):
		var pz: float = 0.3 - d * 0.5 + 0.35 + float(iz) * ((d - 0.70) / 4.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.55, top_y + 0.8, 0.55), Vector3(sx * (w * 0.5 - 0.35), (top_y + 0.8) * 0.5, pz), 0.02 if lod == 0 else 0.0)

	# 내부 경사로(Ramp) — 층간 대각 콘크리트 슬래브가 밖에서 보임!
	for f: int in range(floors):
		var rkeep: Transform3D = k.xf
		var ry: float = float(f) * fh + fh * 0.5 + 0.25
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, 0.34 if f % 2 == 0 else -0.34), Vector3(0.0, ry, 2.2))
		k.paint(B.CONC_MID, 0.84, 0.0, 0.40)
		k.box(Vector3(8.2, 0.24, 3.6), Vector3.ZERO, 0.0)
		k.xf = rkeep

	# 앞왼쪽 모서리 유리 승강기/계단 타워
	k.paint(B.CONC_RAW, 0.80, 0.0, 0.38)
	k.box(Vector3(3.2, top_y + 3.2, 3.2), Vector3(-4.8, (top_y + 3.2) * 0.5, -4.1), 0.0)
	B.set_glass(k, true, 1, 0.28)
	k.box(Vector3(1.85, top_y + 1.4, 0.14), Vector3(-4.8, (top_y + 1.4) * 0.5 + 0.6, -5.72), 0.0)
	# 1층 입출차 정산 부스 + 노란 차단기 바
	if lod == 0:
		k.paint(B.TRIM_NAVY, 0.45, 0.2, 0.2)
		k.box(Vector3(1.4, 2.35, 1.8), Vector3(0.2, 1.32, -5.5), 0.0)
		k.paint(Color("#d4a428"), 0.42, 0.2, 0.18)
		k.box(Vector3(2.4, 0.10, 0.10), Vector3(2.2, 1.05, -5.6), 0.0)
		# 옥상 주차장 가로등 2개
		B.lamp_2000_unit(k, Vector3(-4.5, top_y + 0.30, 3.2), 0.0, 4.2)
		B.lamp_2000_unit(k, Vector3(4.5, top_y + 0.30, -2.5), PI, 4.2)
	return k


# ===== 1975 주차타워 B: 6층 스플릿레벨 + 측면 원통 나선형 램프 드럼 =====
static func _parking_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_DARK, 0.88, 0.0, 0.44)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	var floors: int = 6
	var fh: float = 2.95
	var top_y: float = float(floors) * fh + 0.14
	# 주 주차동 (오른쪽 x=+1.5, 폭 9.2m x 깊이 11.6m)
	if lod >= 2:
		k.paint(B.CONC_WARM, 0.82, 0.0, 0.38)
		k.box(Vector3(9.2, top_y, 11.6), Vector3(1.8, top_y * 0.5, 0.2), 0.0)
		k.cyl(3.2, top_y + 0.6, Vector3(-3.4, (top_y + 0.6) * 0.5, 0.2), "y", 10)
		return k
	for f: int in range(floors + 1):
		var fy: float = float(f) * fh + 0.14
		k.paint(B.CONC_DARK, 0.88, 0.0, 0.42)
		k.box(Vector3(9.2, 0.28, 11.6), Vector3(1.8, fy + 0.14, 0.2), 0.0)
		if f > 0:
			k.paint(B.CONC_WARM, 0.80, 0.0, 0.36)
			k.box(Vector3(9.2, 1.02, 0.30), Vector3(1.8, fy + 0.78, -5.45), 0.0)
			k.box(Vector3(9.2, 1.02, 0.30), Vector3(1.8, fy + 0.78, 5.85), 0.0)
			k.box(Vector3(0.30, 1.02, 11.0), Vector3(6.25, fy + 0.78, 0.2), 0.0)
			if lod == 0:
				k.glow(Color("#ffefc8"), 0.46, true)
				k.box(Vector3(7.4, 0.10, 9.6), Vector3(1.8, fy - 0.06, 0.2), 0.0)
	# 외곽 수직 리브 기둥
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.42)
	for ix: int in range(4):
		var px: float = -2.4 + float(ix) * 2.85
		for sz: float in [-5.45, 5.85]:
			k.box(Vector3(0.50, top_y + 1.0, 0.50), Vector3(px, (top_y + 1.0) * 0.5, sz), 0.0)
	# 왼쪽 원통 나선형 램프 드럼 (Spiral Ramp Tower — 한눈에 주차타워로 읽히는 상징 실루엣!)
	k.paint(B.CONC_RAW, 0.84, 0.0, 0.40)
	k.cyl(1.15, top_y + 1.2, Vector3(-3.4, (top_y + 1.2) * 0.5, 0.2), "y", 12 if lod == 0 else 6)
	for f: int in range(floors + 1):
		var fy: float = float(f) * fh + 0.25
		k.paint(B.CONC_WARM, 0.80, 0.0, 0.36)
		k.cyl(3.25, 1.05, Vector3(-3.4, fy + 0.55, 0.2), "y", 18 if lod == 0 else 10)
		k.paint(B.CONC_DARK, 0.86, 0.0, 0.42)
		k.cyl(3.05, 0.24, Vector3(-3.4, fy, 0.2), "y", 16 if lod == 0 else 10)
	# 나선 램프 수직 외곽 기둥 6개
	if lod == 0:
		k.paint(B.CONC_RAW, 0.82, 0.0, 0.40)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0
			k.box(Vector3(0.42, top_y + 1.1, 0.42), Vector3(-3.4 + cos(a) * 3.25, (top_y + 1.1) * 0.5, 0.2 + sin(a) * 3.25), 0.0)
	return k


# ===== 1975 유리 커튼월 타워 24층 A: 브론즈 유리 국제주의 마천루 (중간 기계층 + 냉각탑) =====
static func _tower_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.82, 0.0, 0.32)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	# 2층 높이 대리석·브론즈 필로티 로비 (높이 6.2m)
	B.modern_lobby(k, 0.0, 0.0, 12.2, 11.4, 6.2, B.GRANITE_DARK, B.TRIM_BRONZE, 2, 2.0)
	# 2~24층 브론즈 유리 커튼월 (23개 층, 12층 기계층 루버) -> 총 약 84m
	var fh: float = 3.35
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.2, 11.4, 6.20, 23, fh, 6, 5, B.TRIM_BRONZE, B.TRIM_DARK, 2, 821, {
		"fin_proj": 0.18, "fin_w": 0.16, "spandrel_h": 0.92, "lit_ratio": 0.36, "metal": 0.78, "mech_floor": 11
	})
	var top_y: float = 6.20 + 23.0 * fh
	# 옥상 기계층 스크린(루버 왕관) + 냉각탑 + 안테나 마스트
	k.paint(B.TRIM_BRONZE, 0.42, 0.72, 0.24)
	k.box(Vector3(12.2, 3.6, 11.4), Vector3(0.0, top_y + 1.8, 0.0), 0.03 if lod == 0 else 0.0)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 3.6, 0.0), Vector3(7.6, 2.8, 6.8), B.CONC_DARK, B.TRIM_BRONZE)
	B.rooftop_hvac(k, Vector3(-2.6, top_y + 6.4, 0.0), 2.8, 1.4, 2.2)
	k.steel()
	k.cone(0.24, 0.04, 11.5, Vector3(0.0, top_y + 6.4 + 5.75, 0.0), "y", 8 if lod == 0 else 5)
	k.glow(Color("#ff3b30"), 0.90, true)
	k.ball(0.24, Vector3(0.0, top_y + 17.9, 0.0), 6)
	return k


# ===== 1975 유리 커튼월 타워 24층 B: 미스 반 데어 로에풍 흑강철 I빔 커튼월 마천루 =====
static func _tower_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.80, 0.0, 0.30)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.2, 11.6, 11.6, 6.4, B.TRIM_DARK, B.TRIM_DARK, 1, 1.8)
	var fh: float = 3.35
	B.curtain_wall_block(k, Vector2(0.0, 0.2), 11.6, 11.6, 6.40, 23, fh, 7, 7, B.TRIM_DARK, Color("#1f242b"), 1, 831, {
		"fin_proj": 0.24, "fin_w": 0.14, "spandrel_h": 0.85, "lit_ratio": 0.34, "metal": 0.85, "mech_floor": 22
	})
	var top_y: float = 6.40 + 23.0 * fh
	k.paint(B.TRIM_DARK, 0.36, 0.82, 0.22)
	k.box(Vector3(11.9, 1.45, 11.9), Vector3(0.0, top_y + 0.72, 0.2), 0.02 if lod == 0 else 0.0)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 1.45, 0.2), Vector3(6.8, 3.2, 6.4), B.TRIM_DARK, B.TRIM_ALUM)
	# 옥상 외벽 청소용 다빗 크레인 2기
	if lod == 0:
		k.steel()
		for sx: float in [-3.4, 3.4]:
			k.tube([Vector3(sx, top_y + 1.45, -2.6), Vector3(sx, top_y + 4.0, -3.6), Vector3(sx, top_y + 3.6, -5.4)], 0.09, 6)
	return k


# ===== 1975 유리 커튼월 타워 22층 C: 트래버틴 석재+청록 유리 H자 노치 쌍축 타워 =====
static func _tower_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.LIMESTONE, 0.78, 0.0, 0.28)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.6, 11.8, 5.6, B.LIMESTONE, B.TRIM_ALUM, 3, 2.0)
	var fh: float = 3.30
	# 주 몸통 (폭 12.4 x 깊이 7.6) + 앞뒤 중앙 돌출 코어 (폭 7.4 x 깊이 11.4) -> 십자/노치 실루엣!
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.4, 7.6, 5.60, 21, fh, 6, 3, B.TRIM_ALUM, B.LIMESTONE, 3, 841, {
		"fin_proj": 0.18, "fin_w": 0.16, "spandrel_h": 0.96, "lit_ratio": 0.35, "metal": 0.65, "mech_floor": 10
	})
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 7.2, 11.4, 5.60, 22, fh, 3, 5, B.TRIM_ALUM, B.LIMESTONE, 3, 845, {
		"fin_proj": 0.18, "fin_w": 0.16, "spandrel_h": 0.96, "lit_ratio": 0.38, "metal": 0.65, "mech_floor": 10
	})
	var top_y: float = 5.60 + 22.0 * fh
	k.paint(B.LIMESTONE, 0.65, 0.0, 0.24)
	k.box(Vector3(7.4, 2.6, 11.6), Vector3(0.0, top_y + 1.3, 0.0), 0.03 if lod == 0 else 0.0)
	k.glow(Color("#c4f0ff"), 0.55, true)
	k.box(Vector3(7.6, 0.24, 11.8), Vector3(0.0, top_y + 2.35, 0.0), 0.0)
	return k
