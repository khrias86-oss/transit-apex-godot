extends RefCounted

# 2000년대 현대 유리 고층·초고층·랜드마크 건물 (12종):
# condo (a, b, c), office (a, b, c), tower_2x2 (a, b), hospital_2x1 (a, b), stadium_2x2 (a, b)

const B := preload("res://scripts/models/building_models.gd")


static func names() -> Array:
	return [
		"b2000_condo_a", "b2000_condo_b", "b2000_condo_c",
		"b2000_office_a", "b2000_office_b", "b2000_office_c",
		"b2000_tower_2x2_a", "b2000_tower_2x2_b",
		"b2000_hospital_2x1_a", "b2000_hospital_2x1_b",
		"b2000_stadium_2x2_a", "b2000_stadium_2x2_b"
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b2000_condo_a": return _condo_a(lod)
		"b2000_condo_b": return _condo_b(lod)
		"b2000_condo_c": return _condo_c(lod)
		"b2000_office_a": return _office_a(lod)
		"b2000_office_b": return _office_b(lod)
		"b2000_office_c": return _office_c(lod)
		"b2000_tower_2x2_a": return _tower_2x2_a(lod)
		"b2000_tower_2x2_b": return _tower_2x2_b(lod)
		"b2000_hospital_2x1_a": return _hospital_2x1_a(lod)
		"b2000_hospital_2x1_b": return _hospital_2x1_b(lod)
		"b2000_stadium_2x2_a": return _stadium_2x2_a(lod)
		"b2000_stadium_2x2_b": return _stadium_2x2_b(lod)
	return null


# ===== 2000 콘도 18층 A: 유리 커튼월 + 유리 난간 코너 발코니 + 포디엄 + 옥상 파고라 크라운 =====
static func _condo_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.80, 0.0, 0.28)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	# 1~2층 유리 포디엄 로비 + 캐노피 (높이 6.2m)
	B.modern_lobby(k, 0.0, 0.2, 12.6, 11.4, 4.4, B.LIMESTONE, B.TRIM_ALUM, 1, 1.8)
	B.curtain_wall_block(k, Vector2(0.0, 0.2), 12.4, 11.2, 4.40, 1, 3.0, 5, 4, B.TRIM_ALUM, B.LIMESTONE, 1, 2001, {
		"fin_proj": 0.14, "fin_w": 0.14, "spandrel_h": 0.72, "lit_ratio": 0.55, "metal": 0.72
	})
	B.flat_roof_parapet(k, 0.0, 0.2, 12.4, 11.2, 7.40, 0.85, B.LIMESTONE, B.TRIM_ALUM, B.ROOF_GRAVEL)
	# 3~18층 주거 유리 타워 (16개 층, 층고 3.05m -> 총 약 56m)
	var fh: float = 3.05
	B.curtain_wall_block(k, Vector2(0.0, 0.4), 10.2, 9.4, 7.40, 16, fh, 5, 4, B.TRIM_ALUM, B.STUCCO_WHITE, 1, 2002, {
		"fin_proj": 0.16, "fin_w": 0.13, "spandrel_h": 0.68, "lit_ratio": 0.40, "metal": 0.70
	})
	# 리듬감 있는 캔틸레버 유리 난간 발코니 (앞뒤 2층마다 교차)
	if lod < 2:
		var step_f: int = 1 if lod == 0 else 3
		for f: int in range(0, 16, step_f):
			var fy: float = 7.40 + float(f) * fh
			var shift: float = -2.2 if f % 2 == 0 else 2.2
			B.balcony(k, Vector3(shift, fy, -4.30), 0.0, 4.4, 1.35, B.STUCCO_WHITE, B.TRIM_ALUM, true)
			B.balcony(k, Vector3(-shift, fy, 5.10), PI, 4.4, 1.25, B.STUCCO_WHITE, B.TRIM_ALUM, true)
	# 옥상 현대식 오픈 트렐리스 크라운 + 펜트하우스
	var top_y: float = 7.40 + 16.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.4, 10.2, 9.4, top_y, 1.15, B.STUCCO_WHITE, B.TRIM_ALUM, B.ROOF_TAR)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, 0.4), Vector3(5.6, 3.2, 5.0), B.STUCCO_WHITE, B.TRIM_ALUM)
	k.paint(B.TRIM_ALUM, 0.30, 0.80, 0.14)
	k.box(Vector3(10.8, 0.28, 10.0), Vector3(0.0, top_y + 3.45, 0.4), 0.0)
	if lod == 0:
		for sx: float in [-4.8, 4.8]:
			for sz: float in [-4.0, 4.8]:
				k.cyl(0.16, 3.4, Vector3(sx, top_y + 1.7, sz), "y", 8)
		k.glow(Color("#d8ecff"), 0.55, true)
		k.box(Vector3(10.4, 0.16, 9.6), Vector3(0.0, top_y + 3.22, 0.4), 0.0)
	return k


# ===== 2000 콘도 18층 B: 곡면 전면 흰 패널 + 청색 유리 타워 (loft 곡면 파사드 + 계단식 테라스) =====
static func _condo_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_LIGHT, 0.80, 0.0, 0.26)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.4, 12.2, 10.6, 4.4, B.STUCCO_WHITE, B.TRIM_ALUM, 3, 1.8)
	var fh: float = 3.05
	# 본체 뒤쪽 직각 타워 + 앞쪽 반원형 곡면 유리 베이
	B.curtain_wall_block(k, Vector2(0.0, 1.2), 11.4, 8.6, 4.40, 17, fh, 5, 4, B.STUCCO_WHITE, B.STUCCO_WHITE, 3, 2011, {
		"fin_proj": 0.16, "fin_w": 0.16, "spandrel_h": 0.78, "lit_ratio": 0.38, "metal": 0.45
	})
	# 전면 돌출 원통 곡면 유리 코어 + 층별 흰 곡면 슬래브 링
	var h_cyl: float = 17.0 * fh
	B.set_glass(k, false, 3)
	k.cyl(3.85, h_cyl - 0.1, Vector3(0.0, 4.40 + h_cyl * 0.5, -2.5), "y", 18 if lod == 0 else 10)
	if lod < 2:
		var step_f: int = 1 if lod == 0 else 3
		for f: int in range(0, 18, step_f):
			var fy: float = 4.40 + float(f) * fh
			k.paint(B.STUCCO_WHITE, 0.45, 0.15, 0.16)
			k.cyl(4.25, 0.32, Vector3(0.0, fy + 0.16, -2.5), "y", 18 if lod == 0 else 10)
			if lod == 0 and f < 17 and B.hash_lit(2015, f, 0, 0.48):
				B.set_glass(k, true, 3, 0.25)
				k.cyl(3.90, fh - 0.85, Vector3(0.0, fy + fh * 0.5, -2.5), "y", 16)
	var top_y: float = 4.40 + h_cyl
	k.paint(B.STUCCO_WHITE, 0.46, 0.15, 0.18)
	k.cyl(4.35, 1.6, Vector3(0.0, top_y + 0.8, -2.5), "y", 18 if lod == 0 else 8)
	k.glow(Color("#c4f0ff"), 0.60, true)
	k.cyl(4.40, 0.22, Vector3(0.0, top_y + 1.4, -2.5), "y", 18 if lod == 0 else 8)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.16, 1.6), Vector3(5.6, 3.0, 4.6), B.STUCCO_WHITE, B.TRIM_ALUM)
	return k


# ===== 2000 콘도 16층 C: 따뜻한 석회암 패널·다크 유리 고급 주거 (상부 3개 층 펜트하우스 후퇴) =====
static func _condo_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.30)
	k.box(Vector3(13.8, 0.14, 13.8), Vector3(0.0, 0.07, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.2, 12.2, 11.2, 4.6, B.SANDSTONE, B.TRIM_BRONZE, 1, 1.9)
	var fh: float = 3.08
	B.facade_block(k, Vector2(0.0, 0.2), 12.0, 10.8, 4.60, 12, fh, 5, 4, B.LIMESTONE, 0.62, 0.22, B.TRIM_DARK, 2021, {
		"recess": 0.24, "pier_w": 0.55, "corner_w": 0.82, "sill_h": 0.62, "head_h": 0.34,
		"max_win_w": 1.65, "lit_ratio": 0.40, "glass_style": 1, "mullions": false, "sills": false, "headers": false
	})
	# 상부 3개 층 펜트하우스 후퇴 + 야외 테라스
	var y13: float = 4.60 + 12.0 * fh
	B.flat_roof_parapet(k, 0.0, 0.2, 12.0, 10.8, y13, 1.05, B.LIMESTONE, B.TRIM_BRONZE, B.ROOF_GRAVEL)
	B.curtain_wall_block(k, Vector2(0.0, 0.4), 8.6, 7.8, y13, 3, 3.30, 4, 3, B.TRIM_BRONZE, B.LIMESTONE, 1, 2025, {
		"fin_proj": 0.16, "fin_w": 0.14, "spandrel_h": 0.72, "lit_ratio": 0.55, "metal": 0.75
	})
	var top_y: float = y13 + 9.90
	B.cornice(k, 0.0, 0.4, 8.6, 7.8, top_y, 0.55, B.LIMESTONE, 0.36, false)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.55, 0.4), Vector3(4.6, 2.8, 4.0), B.LIMESTONE, B.TRIM_BRONZE)
	return k


# ===== 2000 오피스 28층 A: 계단식 꼭대기(Stepped Ziggurat Crown) 청은색 유리 마천루 =====
static func _office_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.28)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	# 2층 높이 웅장한 유리 로비 (6.6m)
	B.modern_lobby(k, 0.0, 0.0, 12.8, 12.4, 6.6, B.TRIM_ALUM, B.TRIM_ALUM, 1, 1.8)
	var fh: float = 3.40
	# 1단: 18개 층 (총 20층 높이)
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.6, 12.2, 6.60, 18, fh, 6, 6, B.TRIM_ALUM, Color("#3a4e60"), 1, 2101, {
		"fin_proj": 0.20, "fin_w": 0.15, "spandrel_h": 0.82, "lit_ratio": 0.36, "metal": 0.82, "mech_floor": 11
	})
	# 2단 후퇴: 5개 층 (계단식 꼭대기 1단)
	var y1: float = 6.60 + 18.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 9.8, 9.4, y1, 5, fh, 5, 5, B.TRIM_ALUM, Color("#3a4e60"), 1, 2102, {
		"fin_proj": 0.18, "fin_w": 0.15, "spandrel_h": 0.80, "lit_ratio": 0.42, "metal": 0.84
	})
	# 3단 후퇴: 3개 층 (계단식 꼭대기 2단)
	var y2: float = y1 + 5.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 6.8, 6.6, y2, 3, fh, 4, 4, B.TRIM_ALUM, Color("#465d73"), 1, 2103, {
		"fin_proj": 0.18, "fin_w": 0.14, "spandrel_h": 0.78, "lit_ratio": 0.50, "metal": 0.86
	})
	# 꼭대기 유리 랜턴 크라운 + 조명 띠 + 첨탑
	var y3: float = y2 + 3.0 * fh
	k.paint(B.TRIM_ALUM, 0.28, 0.88, 0.12)
	k.box(Vector3(4.2, 4.2, 4.0), Vector3(0.0, y3 + 2.1, 0.0), 0.03 if lod == 0 else 0.0)
	k.glow(Color("#b8e4ff"), 0.72, true)
	k.box(Vector3(10.0, 0.24, 9.6), Vector3(0.0, y1 + 0.12, 0.0), 0.0)
	k.box(Vector3(7.0, 0.24, 6.8), Vector3(0.0, y2 + 0.12, 0.0), 0.0)
	k.box(Vector3(4.4, 0.30, 4.2), Vector3(0.0, y3 + 3.85, 0.0), 0.0)
	k.bright_steel()
	k.cone(0.28, 0.04, 14.0, Vector3(0.0, y3 + 4.2 + 7.0, 0.0), "y", 10 if lod == 0 else 6)
	k.glow(Color("#ff3b30"), 0.90, true)
	k.ball(0.28, Vector3(0.0, y3 + 18.2, 0.0), 6)
	return k


# ===== 2000 오피스 28층 B: 비대칭 경사·계단 크라운 + 대각 강철 브레이싱 유리 타워 =====
static func _office_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.28)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.6, 12.0, 6.4, B.TRIM_DARK, B.TRIM_ALUM, 3, 1.8)
	var fh: float = 3.40
	# 본체: 20개 층 + 비대칭 2단 계단 (뒤쪽이 높고 앞쪽이 계단식으로 내려오는 날렵한 실루엣)
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.4, 11.8, 6.40, 20, fh, 6, 5, B.TRIM_ALUM, B.TRIM_DARK, 3, 2111, {
		"fin_proj": 0.18, "fin_w": 0.14, "spandrel_h": 0.78, "lit_ratio": 0.35, "metal": 0.85, "mech_floor": 12
	})
	var y1: float = 6.40 + 20.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 1.4), 12.2, 8.8, y1, 4, fh, 6, 4, B.TRIM_ALUM, B.TRIM_DARK, 3, 2112, {
		"fin_proj": 0.18, "fin_w": 0.14, "spandrel_h": 0.78, "lit_ratio": 0.42, "metal": 0.85
	})
	var y2: float = y1 + 4.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 3.0), 12.0, 5.4, y2, 4, fh, 6, 3, B.TRIM_ALUM, B.TRIM_DARK, 3, 2113, {
		"fin_proj": 0.18, "fin_w": 0.14, "spandrel_h": 0.78, "lit_ratio": 0.50, "metal": 0.85
	})
	var y3: float = y2 + 4.0 * fh
	# 꼭대기 경사 유리 왕관(Sloped Crown) + 야간 발광 테두리
	k.paint(B.TRIM_ALUM, 0.28, 0.88, 0.14)
	var crown_r0: Array = [
		Vector3(-6.0, y3, 0.3), Vector3(6.0, y3, 0.3),
		Vector3(6.0, y3, 5.7), Vector3(-6.0, y3, 5.7)
	]
	var crown_r1: Array = [
		Vector3(-6.0, y3 + 0.6, 0.3), Vector3(6.0, y3 + 0.6, 0.3),
		Vector3(6.0, y3 + 7.2, 5.7), Vector3(-6.0, y3 + 7.2, 5.7)
	]
	k.loft([crown_r0, crown_r1], true, true, true, 0.35)
	k.glow(Color("#8ce6ff"), 0.78, true)
	k.box(Vector3(12.2, 0.32, 0.30), Vector3(0.0, y3 + 7.35, 5.7), 0.0)
	# 외벽 대각 X자 구조 브레이싱 (LOD 0 전용 하이테크 디테일!)
	if lod == 0:
		k.bright_steel()
		for seg: int in range(4):
			var sy0: float = 6.40 + float(seg) * (5.0 * fh)
			var sy1: float = sy0 + 5.0 * fh
			for sz: float in [-6.05, 6.05]:
				k.tube([Vector3(-5.9, sy0, sz), Vector3(5.9, sy1, sz)], 0.14, 5)
				k.tube([Vector3(5.9, sy0, sz), Vector3(-5.9, sy1, sz)], 0.14, 5)
	return k


# ===== 2000 오피스 26층 C: 스카이가든 노치 + 수평 스테인리스 루버 계단식 유리 타워 =====
static func _office_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.80, 0.0, 0.28)
	k.box(Vector3(13.8, 0.16, 13.8), Vector3(0.0, 0.08, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 12.6, 12.2, 6.0, B.CONC_LIGHT, B.TRIM_ALUM, 1, 1.8)
	var fh: float = 3.35
	# 하부 12개 층
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.4, 12.0, 6.0, 12, fh, 6, 6, B.TRIM_ALUM, B.CONC_LIGHT, 1, 2121, {
		"fin_proj": 0.16, "fin_w": 0.14, "spandrel_h": 0.86, "lit_ratio": 0.34, "metal": 0.78
	})
	# 중간 2층 높이 오목 스카이가든 노치 (건물 중간이 파여 나무가 보이는 현대 오피스!)
	var ym: float = 6.0 + 12.0 * fh
	k.paint(B.CONC_LIGHT, 0.76, 0.0, 0.25)
	k.box(Vector3(12.4, 0.45, 12.0), Vector3(0.0, ym + 0.22, 0.0), 0.0)
	B.set_glass(k, true, 1, 0.26)
	k.box(Vector3(9.0, 6.2, 8.8), Vector3(0.0, ym + 3.4, 0.0), 0.0)
	k.paint(B.TRIM_ALUM, 0.34, 0.80, 0.16)
	for sx: float in [-5.8, 5.8]:
		for sz: float in [-5.6, 5.6]:
			k.box(Vector3(0.65, 6.6, 0.65), Vector3(sx, ym + 3.3, sz), 0.0)
	if lod == 0:
		B.bush(k, Vector3(-3.8, ym + 0.48, -4.6), 0.85, 212, B.FOLIAGE_B)
		B.bush(k, Vector3(3.8, ym + 0.48, -4.6), 0.85, 213, B.FOLIAGE_A)
	# 상부 12개 층 (2단 계단 후퇴)
	var yu: float = ym + 6.6
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 11.4, 11.0, yu, 8, fh, 5, 5, B.TRIM_ALUM, B.CONC_LIGHT, 1, 2125, {
		"fin_proj": 0.16, "fin_w": 0.14, "spandrel_h": 0.84, "lit_ratio": 0.38, "metal": 0.80
	})
	var yt: float = yu + 8.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 8.2, 7.8, yt, 4, fh, 4, 4, B.TRIM_ALUM, B.CONC_LIGHT, 1, 2128, {
		"fin_proj": 0.16, "fin_w": 0.14, "spandrel_h": 0.84, "lit_ratio": 0.46, "metal": 0.82
	})
	var top_y: float = yt + 4.0 * fh
	k.glow(Color("#ffe2a8"), 0.64, true)
	k.box(Vector3(8.5, 0.28, 8.1), Vector3(0.0, top_y + 0.2, 0.0), 0.0)
	B.rooftop_penthouse(k, Vector3(0.0, top_y + 0.3, 0.0), Vector3(5.0, 2.8, 4.6), B.CONC_LIGHT, B.TRIM_ALUM)
	return k


# ===== 2000 초고층 2x2 타워 45층 A (28m x 28m, 높이 약 175m): 십자 계단식 초고층 + 조명 크라운 + 첨탑 =====
static func _tower_2x2_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 2x2 도시 광장 기단 (28.6m x 28.6m)
	k.paint(B.GRANITE_DARK, 0.80, 0.0, 0.26)
	k.box(Vector3(28.6, 0.24, 28.6), Vector3(0.0, 0.12, 0.0), 0.0)
	# 3층 높이 웅장한 유리 아트리움 포디엄 (높이 11.4m)
	B.modern_lobby(k, 0.0, 0.0, 24.4, 24.4, 7.2, B.GRANITE_DARK, B.TRIM_ALUM, 1, 2.4)
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 24.4, 24.4, 7.2, 1, 4.2, 8, 8, B.TRIM_ALUM, B.GRANITE_DARK, 1, 2200, {
		"fin_proj": 0.22, "fin_w": 0.20, "spandrel_h": 0.90, "lit_ratio": 0.55, "metal": 0.85
	})
	B.flat_roof_parapet(k, 0.0, 0.0, 24.4, 24.4, 11.4, 1.1, B.GRANITE_DARK, B.TRIM_ALUM, B.ROOF_GRAVEL)

	# 45층 초고층 본체: 4단 계단식 후퇴 + 4면 중앙 돌출 리브(십자형 메가타워 실루엣!)
	var fh: float = 3.35
	# Tier 1: 16개 층 (20.4m x 20.4m)
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 20.4, 20.4, 11.4, 16, fh, 7, 7, B.TRIM_ALUM, Color("#334759"), 1, 2201, {
		"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.86, "lit_ratio": 0.34, "metal": 0.86, "mech_floor": 10
	})
	# Tier 2: 12개 층 (16.4m x 16.4m)
	var y1: float = 11.4 + 16.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 16.4, 16.4, y1, 12, fh, 6, 6, B.TRIM_ALUM, Color("#3a5064"), 1, 2202, {
		"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.84, "lit_ratio": 0.38, "metal": 0.86, "mech_floor": 11
	})
	# Tier 3: 10개 층 (12.2m x 12.2m)
	var y2: float = y1 + 12.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 12.2, 12.2, y2, 10, fh, 5, 5, B.TRIM_ALUM, Color("#425c73"), 1, 2203, {
		"fin_proj": 0.22, "fin_w": 0.18, "spandrel_h": 0.84, "lit_ratio": 0.42, "metal": 0.88
	})
	# Tier 4: 5개 층 전망대 상부 (8.4m x 8.4m)
	var y3: float = y2 + 10.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 8.4, 8.4, y3, 5, fh, 4, 4, B.TRIM_ALUM, Color("#506c85"), 1, 2204, {
		"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.80, "lit_ratio": 0.58, "metal": 0.90
	})
	var y4: float = y3 + 5.0 * fh
	# 4면 중앙 수직 메가 스파인 핀 (건물 높이를 강조하는 은색 수직 날개)
	if lod < 2:
		k.bright_steel()
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(1.1, y3 - 11.4, 0.85), Vector3(0.0, (y3 + 11.4) * 0.5, sz * 10.4), 0.0)
			k.box(Vector3(0.85, y3 - 11.4, 1.1), Vector3(sz * 10.4, (y3 + 11.4) * 0.5, 0.0), 0.0)

	# 꼭대기 조명 크라운 링 (각 후퇴 단마다 + 꼭대기 발광 유리 랜턴 + 28m 첨탑 + 항공장애등)
	k.glow(Color("#a8e2ff"), 0.80, true)
	k.box(Vector3(20.8, 0.36, 20.8), Vector3(0.0, y1 + 0.18, 0.0), 0.0)
	k.box(Vector3(16.8, 0.36, 16.8), Vector3(0.0, y2 + 0.18, 0.0), 0.0)
	k.box(Vector3(12.6, 0.40, 12.6), Vector3(0.0, y3 + 0.20, 0.0), 0.0)
	# 꼭대기 발광 유리 랜턴 왕관
	k.paint(B.TRIM_ALUM, 0.25, 0.92, 0.10)
	k.cone(5.2, 2.2, 9.5, Vector3(0.0, y4 + 4.75, 0.0), "y", 4)
	k.glow(Color("#d0f0ff"), 0.86, true)
	k.box(Vector3(8.6, 0.55, 8.6), Vector3(0.0, y4 + 0.30, 0.0), 0.0)
	k.box(Vector3(4.6, 0.45, 4.6), Vector3(0.0, y4 + 9.4, 0.0), 0.0)
	# 초고층 첨탑 (높이 28m) + 붉은 항공등
	k.bright_steel()
	k.cone(0.95, 0.22, 12.0, Vector3(0.0, y4 + 9.5 + 6.0, 0.0), "y", 10 if lod == 0 else 6)
	k.cone(0.22, 0.05, 16.0, Vector3(0.0, y4 + 21.5 + 8.0, 0.0), "y", 8 if lod == 0 else 5)
	k.glow(Color("#ff3028"), 0.96, true)
	k.ball(0.45, Vector3(0.0, y4 + 37.6, 0.0), 8 if lod == 0 else 5)
	# 광장 코너 조경수 4그루
	if lod == 0:
		for sx: float in [-12.2, 12.2]:
			for sz: float in [-12.2, 12.2]:
				B.tree_organic(k, Vector3(sx, 0.24, sz), 5.6, 1.7, 2210 + int(sx + sz), B.FOLIAGE_A, B.FOLIAGE_B)
	return k


# ===== 2000 초고층 2x2 타워 45층 B (28m x 28m): 쌍둥이 첨탑·발광 수직 스파인 랜드마크 =====
static func _tower_2x2_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.GRANITE, 0.78, 0.0, 0.26)
	k.box(Vector3(28.6, 0.24, 28.6), Vector3(0.0, 0.12, 0.0), 0.0)
	B.modern_lobby(k, 0.0, 0.0, 24.8, 22.4, 7.6, B.MARBLE, B.TRIM_BRONZE, 3, 2.4)
	var fh: float = 3.35
	# 본체: 넓은 쌍날개 28층 + 중앙 타워 45층 + 꼭대기 쌍둥이 첨탑
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 23.6, 16.4, 7.6, 20, fh, 8, 5, B.TRIM_BRONZE, Color("#2b3b42"), 3, 2211, {
		"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.86, "lit_ratio": 0.34, "metal": 0.85, "mech_floor": 12
	})
	var y1: float = 7.6 + 20.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 17.6, 14.4, y1, 14, fh, 6, 5, B.TRIM_BRONZE, Color("#334852"), 3, 2212, {
		"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.84, "lit_ratio": 0.38, "metal": 0.85, "mech_floor": 12
	})
	var y2: float = y1 + 14.0 * fh
	B.curtain_wall_block(k, Vector2(0.0, 0.0), 11.6, 11.6, y2, 9, fh, 4, 4, B.TRIM_BRONZE, Color("#3d5763"), 3, 2213, {
		"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.82, "lit_ratio": 0.46, "metal": 0.88
	})
	var y3: float = y2 + 9.0 * fh
	# 꼭대기 따뜻한 금빛 조명 아치 크라운 + 쌍둥이 첨탑
	k.paint(B.TRIM_BRONZE, 0.32, 0.85, 0.14)
	k.box(Vector3(12.2, 4.8, 12.2), Vector3(0.0, y3 + 2.4, 0.0), 0.04 if lod == 0 else 0.0)
	k.glow(Color("#ffe29e"), 0.86, true)
	k.box(Vector3(12.5, 0.55, 12.5), Vector3(0.0, y3 + 4.4, 0.0), 0.0)
	k.box(Vector3(18.0, 0.36, 14.8), Vector3(0.0, y2 + 0.18, 0.0), 0.0)
	k.box(Vector3(24.0, 0.36, 16.8), Vector3(0.0, y1 + 0.18, 0.0), 0.0)
	for sx: float in [-3.4, 3.4]:
		k.bright_steel()
		k.cone(0.55, 0.05, 24.0, Vector3(sx, y3 + 4.8 + 12.0, 0.0), "y", 8 if lod == 0 else 5)
		k.glow(Color("#ff3028"), 0.94, true)
		k.ball(0.38, Vector3(sx, y3 + 28.9, 0.0), 6)
	return k


# ===== 2000 병원 2x1 A (28.4m x 13.6m): 병동 타워 + 응급실 구급차 캐노피 + 옥상 헬기장 =====
static func _hospital_2x1_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.24)
	k.box(Vector3(28.4, 0.16, 13.6), Vector3(0.0, 0.08, 0.0), 0.0)
	# 1~2층 진료·응급 포디엄 (폭 26.8m x 깊이 11.4m, 높이 7.8m)
	B.modern_lobby(k, -2.5, 0.6, 17.5, 10.6, 4.4, B.STUCCO_WHITE, B.TRIM_ALUM, 3, 1.8)
	B.facade_block(k, Vector2(0.0, 0.6), 26.8, 10.8, 4.40, 1, 3.40, 8, 3, B.STUCCO_WHITE, 0.56, 0.14, B.TRIM_ALUM, 2301, {
		"recess": 0.22, "pier_w": 0.62, "corner_w": 0.85, "sill_h": 0.82, "head_h": 0.42,
		"max_win_w": 2.25, "lit_ratio": 0.65, "glass_style": 3, "mullions": false, "sills": false, "headers": false
	})
	# 오른쪽 1층 응급실(ER) 구급차 진입 캐노피 (붉은 기하 안전띠 + 발광 천장)
	k.paint(B.STUCCO_WHITE, 0.52, 0.10, 0.16)
	k.box(Vector3(8.4, 4.4, 10.6), Vector3(9.2, 2.2, 0.6), 0.0)
	k.paint(Color("#a82c2c"), 0.42, 0.10, 0.12)
	k.box(Vector3(7.2, 0.56, 2.4), Vector3(9.2, 3.65, -5.6), 0.02 if lod == 0 else 0.0)
	k.glow(Color("#ff5252"), 0.72, true)
	k.box(Vector3(6.8, 0.16, 0.12), Vector3(9.2, 3.65, -6.82), 0.0)
	k.glow(Color("#eef6ff"), 0.70, true)
	k.box(Vector3(6.4, 0.06, 1.8), Vector3(9.2, 3.34, -5.6), 0.0)
	if lod < 2:
		k.steel()
		for cx: float in [6.0, 12.4]:
			k.cyl(0.18, 3.4, Vector3(cx, 1.8, -6.5), "y", 8)
	# 3~7층 중앙·좌측 입원 병동 (5개 층, 밝은 흰색·연청색 리본창)
	B.flat_roof_parapet(k, 0.0, 0.6, 26.8, 10.8, 7.80, 0.90, B.STUCCO_WHITE, B.TRIM_ALUM, B.ROOF_GRAVEL)
	B.curtain_wall_block(k, Vector2(-3.2, 0.6), 19.6, 9.6, 7.80, 5, 3.25, 7, 3, B.STUCCO_WHITE, Color("#b8cdd8"), 3, 2305, {
		"fin_proj": 0.16, "fin_w": 0.18, "spandrel_h": 0.95, "lit_ratio": 0.52, "metal": 0.35
	})
	var top_y: float = 7.80 + 5.0 * 3.25
	B.flat_roof_parapet(k, -3.2, 0.6, 19.6, 9.6, top_y, 1.05, B.STUCCO_WHITE, B.TRIM_ALUM, B.ROOF_TAR)
	# 옥상 고가 헬기장 (Helipad — 병원 상징! 8각 데크 + 야간 유도등 + 흰 원/H 기하 표지)
	var hy: float = top_y + 1.15
	k.paint(B.CONC_DARK, 0.82, 0.0, 0.30)
	k.cyl(3.85, 0.32, Vector3(-5.2, hy, 0.6), "y", 16 if lod == 0 else 8)
	if lod < 2:
		k.steel()
		for a_i: int in range(4):
			var a: float = float(a_i) * PI * 0.5 + PI * 0.25
			k.cyl(0.18, 1.1, Vector3(-5.2 + cos(a) * 2.5, top_y + 0.55, 0.6 + sin(a) * 2.5), "y", 6)
		# 헬기장 흰 원 & 십자/H 마킹 (글자 아닌 국제 규격 기하 표지)
		k.paint(Color("#e2cf46"), 0.60, 0.0, 0.12)
		k.cyl(3.25, 0.04, Vector3(-5.2, hy + 0.18, 0.6), "y", 16 if lod == 0 else 8)
		k.paint(B.CONC_DARK, 0.82, 0.0, 0.30)
		k.cyl(2.92, 0.06, Vector3(-5.2, hy + 0.185, 0.6), "y", 16 if lod == 0 else 8)
		k.paint(B.STUCCO_WHITE, 0.55, 0.0, 0.10)
		k.box(Vector3(0.42, 0.08, 2.45), Vector3(-6.05, hy + 0.19, 0.6), 0.0)
		k.box(Vector3(0.42, 0.08, 2.45), Vector3(-4.35, hy + 0.19, 0.6), 0.0)
		k.box(Vector3(1.85, 0.08, 0.42), Vector3(-5.2, hy + 0.19, 0.6), 0.0)
		if lod == 0:
			# 헬기장 외곽 녹색/황색 야간 유도등 8개
			k.glow(Color("#5cff9a"), 0.85, true)
			for i: int in range(8):
				var a: float = TAU * float(i) / 8.0
				k.ball(0.12, Vector3(-5.2 + cos(a) * 3.65, hy + 0.24, 0.6 + sin(a) * 3.65), 6)
	B.rooftop_penthouse(k, Vector3(2.8, top_y + 0.16, 0.6), Vector3(4.6, 2.8, 4.2), B.STUCCO_WHITE, B.TRIM_ALUM)
	B.rooftop_hvac(k, Vector3(9.4, 7.96, 0.6), 3.4, 1.4, 2.4)
	return k


# ===== 2000 병원 2x1 B (28.4m x 13.6m): 쌍둥이 병동 + 공중 유리 연결통로(스카이브리지) + 헬기장 =====
static func _hospital_2x1_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_LIGHT, 0.82, 0.0, 0.24)
	k.box(Vector3(28.4, 0.16, 13.6), Vector3(0.0, 0.08, 0.0), 0.0)
	# 왼쪽·오른쪽 6층 병동 2개
	for s_i: int in range(2):
		var sx: float = -8.4 if s_i == 0 else 8.4
		B.modern_lobby(k, sx, 0.4, 10.6, 11.2, 4.2, B.STUCCO_WHITE, B.TRIM_ALUM, 3, 1.6)
		B.curtain_wall_block(k, Vector2(sx, 0.4), 10.4, 11.0, 4.2, 5, 3.25, 4, 4, B.STUCCO_WHITE, Color("#b0c8d4"), 3, 2310 + s_i * 11, {
			"fin_proj": 0.16, "fin_w": 0.18, "spandrel_h": 0.92, "lit_ratio": 0.50, "metal": 0.35
		})
		B.flat_roof_parapet(k, sx, 0.4, 10.4, 11.0, 20.45, 0.95, B.STUCCO_WHITE, B.TRIM_ALUM, B.ROOF_TAR)
	# 중앙 1층 유리 아트리움 + 3~4층 공중 유리 스카이브리지
	B.modern_lobby(k, 0.0, 0.6, 6.6, 8.8, 5.2, B.STUCCO_WHITE, Color("#a82c2c"), 3, 1.8)
	k.paint(B.STUCCO_WHITE, 0.50, 0.1, 0.15)
	k.box(Vector3(6.8, 0.42, 4.6), Vector3(0.0, 10.8, 0.4), 0.0)
	k.box(Vector3(6.8, 0.42, 4.6), Vector3(0.0, 14.4, 0.4), 0.0)
	B.set_glass(k, true, 3, 0.34)
	k.box(Vector3(6.4, 3.2, 4.2), Vector3(0.0, 12.6, 0.4), 0.0)
	# 왼쪽 옥상 헬기장 + 오른쪽 공조설비
	var hy: float = 21.45
	k.paint(B.CONC_DARK, 0.82, 0.0, 0.30)
	k.cyl(3.6, 0.32, Vector3(-8.4, hy, 0.4), "y", 16 if lod == 0 else 8)
	if lod < 2:
		k.paint(Color("#e2cf46"), 0.60, 0.0, 0.12)
		k.cyl(3.0, 0.05, Vector3(-8.4, hy + 0.18, 0.4), "y", 14 if lod == 0 else 8)
		k.paint(B.CONC_DARK, 0.82, 0.0, 0.30)
		k.cyl(2.7, 0.07, Vector3(-8.4, hy + 0.185, 0.4), "y", 14 if lod == 0 else 8)
		k.paint(B.STUCCO_WHITE, 0.55, 0.0, 0.10)
		k.box(Vector3(0.38, 0.08, 2.2), Vector3(-9.15, hy + 0.19, 0.4), 0.0)
		k.box(Vector3(0.38, 0.08, 2.2), Vector3(-7.65, hy + 0.19, 0.4), 0.0)
		k.box(Vector3(1.65, 0.08, 0.38), Vector3(-8.4, hy + 0.19, 0.4), 0.0)
	B.rooftop_penthouse(k, Vector3(8.4, 20.6, 0.4), Vector3(4.2, 2.6, 3.8), B.STUCCO_WHITE, B.TRIM_ALUM)
	B.rooftop_hvac(k, Vector3(8.4, 20.6, -2.6), 3.0, 1.3, 2.0)
	return k


# ===== 2000 스타디움 2x2 A (28.8m x 28.8m): 타원형 경기장 보울 + 방사형 리브 + 캔틸레버 지붕 + 조명탑 4기 =====
static func _stadium_2x2_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	# 대지 포장
	k.paint(B.CONC_MID, 0.85, 0.0, 0.30)
	k.box(Vector3(28.8, 0.18, 28.8), Vector3(0.0, 0.09, 0.0), 0.0)
	var segs: int = 28 if lod == 0 else (16 if lod == 1 else 10)
	var rx_out: float = 13.8
	var rz_out: float = 11.4
	var rx_in: float = 8.4
	var rz_in: float = 6.2
	var wall_h: float = 8.8

	# 1. 내부 천연잔디 경기장(Pitch) + 흰 경기장 라인
	k.paint(Color("#2d6929"), 0.90, 0.0, 0.10)
	k.box(Vector3(15.6, 0.24, 11.2), Vector3(0.0, 0.22, 0.0), 0.0)
	if lod < 2:
		k.paint(B.STUCCO_WHITE, 0.72, 0.0, 0.05)
		k.box(Vector3(13.6, 0.04, 0.14), Vector3(0.0, 0.36, -4.4), 0.0)
		k.box(Vector3(13.6, 0.04, 0.14), Vector3(0.0, 0.36, 4.4), 0.0)
		k.box(Vector3(0.14, 0.04, 8.8), Vector3(-6.8, 0.36, 0.0), 0.0)
		k.box(Vector3(0.14, 0.04, 8.8), Vector3(6.8, 0.36, 0.0), 0.0)
		k.box(Vector3(0.14, 0.04, 8.8), Vector3(0.0, 0.36, 0.0), 0.0)
		k.cyl(1.45, 0.04, Vector3(0.0, 0.36, 0.0), "y", 16 if lod == 0 else 8)
		k.paint(Color("#2d6929"), 0.90, 0.0, 0.10)
		k.cyl(1.30, 0.06, Vector3(0.0, 0.365, 0.0), "y", 16 if lod == 0 else 8)

	# 2. 타원형 외곽 콘크리트/유리 보울 (loft: 바깥 벽 -> 상단 테두리 -> 안쪽 경사 관중석!)
	var rings: Array = []
	var profile_pts: Array = [
		[1.00, 0.18],        # 바깥 바닥
		[1.02, 3.80],        # 1층 콘코스
		[1.05, wall_h],      # 상단 외곽 림
		[0.98, wall_h + 0.3],# 상단 보행로
		[0.64, 1.35],        # 안쪽 경사 관중석 하단
		[0.62, 0.25]         # 필드 경계 벽
	]
	for pr: Array in profile_pts:
		var sc: float = float(pr[0])
		var py: float = float(pr[1])
		var ring: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			ring.append(Vector3(cos(a) * rx_out * sc, py, sin(a) * rz_out * sc))
		rings.append(ring)
	k.paint(B.CONC_LIGHT, 0.78, 0.0, 0.28)
	k.loft(rings, true, false, false, 0.45)

	# 3. 관중석 내부 계단식 좌석 띠 (청·적 포인트 색감, LOD 0/1)
	if lod < 2:
		for tier: int in range(3):
			var t: float = 0.22 + float(tier) * 0.26
			var sc: float = lerpf(0.66, 0.94, t)
			var py: float = lerpf(1.6, wall_h - 0.5, t)
			k.paint(B.TRIM_NAVY if tier != 1 else B.TRIM_BURGUNDY, 0.68, 0.0, 0.18)
			var sr0: Array = []
			var sr1: Array = []
			for i: int in range(segs):
				var a: float = TAU * float(i) / float(segs)
				sr0.append(Vector3(cos(a) * rx_out * sc, py, sin(a) * rz_out * sc))
				sr1.append(Vector3(cos(a) * rx_out * (sc + 0.05), py + 0.65, sin(a) * rz_out * (sc + 0.05)))
			k.loft([sr0, sr1], true, false, false, 0.5)

	# 4. 상부 캔틸레버 흰 텐션 지붕 링 (관중석 위만 덮고 중앙 필드는 개방!)
	var roof_rings: Array = []
	var r_prof: Array = [
		[1.08, wall_h + 1.8],
		[0.68, wall_h + 3.2],
		[0.68, wall_h + 3.65],
		[1.08, wall_h + 2.35],
		[1.08, wall_h + 1.8]
	]
	for pr: Array in r_prof:
		var sc: float = float(pr[0])
		var py: float = float(pr[1])
		var ring: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			ring.append(Vector3(cos(a) * rx_out * sc, py, sin(a) * rz_out * sc))
		roof_rings.append(ring)
	k.paint(B.STUCCO_WHITE, 0.45, 0.12, 0.14)
	k.loft(roof_rings, true, false, false, 0.45)

	# 5. 방사형 외곽 구조 기둥/트러스 리브 + 야간 발광 콘코스 유리띠
	if lod < 2:
		var nribs: int = 20 if lod == 0 else 10
		k.paint(B.TRIM_ALUM, 0.36, 0.72, 0.18)
		for i: int in range(nribs):
			var a: float = TAU * float(i) / float(nribs)
			var p_bot := Vector3(cos(a) * (rx_out + 0.4), 0.2, sin(a) * (rz_out + 0.4))
			var p_mid := Vector3(cos(a) * (rx_out * 1.09), wall_h + 2.1, sin(a) * (rz_out * 1.09))
			var p_top := Vector3(cos(a) * (rx_out * 0.72), wall_h + 3.7, sin(a) * (rz_out * 0.72))
			k.tube([p_bot, p_mid, p_top], 0.22 if lod == 0 else 0.18, 6 if lod == 0 else 4)
		# 야간 콘코스 조명 띠 (지붕 아래 안쪽 링 발광)
		k.glow(Color("#e2f2ff"), 0.72, true)
		var gr0: Array = []
		var gr1: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			gr0.append(Vector3(cos(a) * rx_out * 1.04, 3.6, sin(a) * rz_out * 1.04))
			gr1.append(Vector3(cos(a) * rx_out * 1.04, 4.4, sin(a) * rz_out * 1.04))
		k.loft([gr0, gr1], true, false, false, 0.4)

	# 6. 4모서리 경사 대형 야간 조명탑 (Floodlight Pylons — 경기장 상징 실루엣!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var base := Vector3(sx * 12.6, 0.2, sz * 11.2)
			var head := Vector3(sx * 10.2, 20.5, sz * 9.0)
			k.paint(B.TRIM_ALUM, 0.36, 0.78, 0.18)
			k.tube([base, base.lerp(head, 0.55) + Vector3(sx * 0.6, 0, sz * 0.6), head], 0.30, 6 if lod == 0 else 4)
			# 투광등 뱅크 (경기장 중앙을 향해 기울임)
			var fkeep: Transform3D = k.xf
			var yaw: float = atan2(-sx, -sz)
			k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.38), head)
			k.paint(B.TRIM_DARK, 0.45, 0.6, 0.2)
			k.box(Vector3(3.4, 1.8, 0.45), Vector3.ZERO, 0.0)
			k.glow(Color("#fff8e0"), 0.95, true)
			k.box(Vector3(3.0, 1.4, 0.12), Vector3(0.0, 0.0, 0.26), 0.0)
			k.xf = fkeep
	return k


# ===== 2000 스타디움 2x2 B (28.8m x 28.8m): 쌍둥이 포물선 강철 아치 지붕 랜드마크 경기장 =====
static func _stadium_2x2_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	k.paint(B.CONC_MID, 0.85, 0.0, 0.30)
	k.box(Vector3(28.8, 0.18, 28.8), Vector3(0.0, 0.09, 0.0), 0.0)
	var segs: int = 24 if lod == 0 else (14 if lod == 1 else 10)
	var rx: float = 13.6
	var rz: float = 11.6
	var wall_h: float = 9.2

	# 내부 잔디 필드
	k.paint(Color("#2d6929"), 0.90, 0.0, 0.10)
	k.box(Vector3(15.2, 0.24, 11.4), Vector3(0.0, 0.22, 0.0), 0.0)
	if lod < 2:
		k.paint(B.STUCCO_WHITE, 0.72, 0.0, 0.05)
		k.box(Vector3(13.2, 0.04, 0.14), Vector3(0.0, 0.36, -4.4), 0.0)
		k.box(Vector3(13.2, 0.04, 0.14), Vector3(0.0, 0.36, 4.4), 0.0)
		k.box(Vector3(0.14, 0.04, 8.8), Vector3(0.0, 0.36, 0.0), 0.0)

	# 둥근 경기장 보울 (외벽 + 경사 관중석)
	var rings: Array = []
	for pr: Array in [[0.98, 0.18], [1.04, wall_h], [0.96, wall_h + 0.3], [0.64, 1.3], [0.62, 0.24]]:
		var sc: float = float(pr[0])
		var py: float = float(pr[1])
		var ring: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			ring.append(Vector3(cos(a) * rx * sc, py, sin(a) * rz * sc))
		rings.append(ring)
	k.paint(B.STUCCO_WHITE, 0.62, 0.10, 0.20)
	k.loft(rings, true, false, false, 0.45)

	# 지붕 링 캐노피
	var r_rings: Array = []
	for pr: Array in [[1.06, wall_h + 1.2], [0.66, wall_h + 2.4], [0.66, wall_h + 2.85], [1.06, wall_h + 1.7], [1.06, wall_h + 1.2]]:
		var sc: float = float(pr[0])
		var py: float = float(pr[1])
		var ring: Array = []
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			ring.append(Vector3(cos(a) * rx * sc, py, sin(a) * rz * sc))
		r_rings.append(ring)
	k.paint(Color("#c4d4de"), 0.36, 0.25, 0.12)
	k.loft(r_rings, true, false, false, 0.45)

	# 쌍둥이 거대 포물선 강철 아치 (Twin Soaring Stadium Arches — 가로로 경기장을 가로지르는 상징 실루엣!)
	var arch_steps: int = 16 if lod == 0 else (10 if lod == 1 else 6)
	for sz: float in [-4.2, 4.2]:
		var pts: Array = []
		for i: int in range(arch_steps + 1):
			var u: float = float(i) / float(arch_steps) * 2.0 - 1.0
			var ax: float = u * 13.6
			var ay: float = 0.4 + (1.0 - u * u) * 19.6
			pts.append(Vector3(ax, ay, sz * (1.0 - 0.18 * (1.0 - u * u))))
		k.paint(B.STUCCO_WHITE, 0.32, 0.72, 0.12)
		k.tube(pts, 0.52, 8 if lod == 0 else 5)
		# 아치 상단 야간 발광 라인 + 현수 케이블
		if lod == 0:
			var gpts: Array = []
			for p: Vector3 in pts:
				gpts.append(p + Vector3(0.0, 0.56, 0.0))
			k.glow(Color("#7ee4ff"), 0.82, true)
			k.tube(gpts, 0.12, 4)
			k.bright_steel()
			for i: int in range(3, arch_steps - 2, 2):
				var ap: Vector3 = pts[i]
				k.tube([ap, Vector3(ap.x, wall_h + 2.6, sz * 1.45)], 0.07, 4)
	# 야간 내부 필드/콘코스 조명띠
	k.glow(Color("#fff4d8"), 0.82, true)
	var lr0: Array = []
	var lr1: Array = []
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		lr0.append(Vector3(cos(a) * rx * 0.68, wall_h + 2.1, sin(a) * rz * 0.68))
		lr1.append(Vector3(cos(a) * rx * 0.68, wall_h + 2.5, sin(a) * rz * 0.68))
	k.loft([lr0, lr1], true, false, false, 0.4)
	return k
