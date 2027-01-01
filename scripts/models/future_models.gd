class_name FutureModels
extends RefCounted

# 2035년 도시 건물 모형 묶음(H1, 15종).
# "번쩍이는 네온 도시가 아니라 나무, 식물, 햇빛이 많은 따뜻한 앞날."
# 단위: 미터, 앞 -Z, 위 +Y, 원점은 터 가운데 바닥(y=0). 건물 터는 한 칸 16x16m 안.
# 실제 상표·회사 표시·유명 건물을 베끼지 않고, 간판과 표지는 글자 대신 순수 도형만 쓴다.

const B := preload("res://scripts/models/building_models.gd")

# ===== 2035 바이오필릭·솔라펑크 공용 팔레트 (model_pbr.gdshader 분류 규칙 맞춤) =====
# 흙·점토·석회(sat < 0.55 -> 콘크리트/회벽 질감), 목재(sat > 0.55, r/g < 2.3 -> 나무결 자동 적용!)
const CLAY_WARM := Color("#c0926c")       # 3D 프린팅 황토벽 주색 (따뜻한 흙빛, sat~0.44)
const CLAY_SAND := Color("#cfa984")       # 밝은 모래 점토 (sat~0.36)
const CLAY_TERRA := Color("#ae6f4f")      # 테라코타 점토 강조
const PLASTER_CREAM := Color("#dcd5c5")   # 따뜻한 석회 회벽
const STONE_WARM := Color("#b4ac9b")      # 따뜻한 석재 기단·광장
const STONE_PAVE := Color("#c7c0b2")      # 밝은 보도블록
const STONE_DARK := Color("#545759")      # 어두운 현무암 포인트

const TIMBER_CLT := Color("#9e622b")      # 집성목(CLT) 구조재 (나무결)
const TIMBER_LIGHT := Color("#bf8442")    # 밝은 삼나무/가문비 루버 (나무결)
const TIMBER_DARK := Color("#5e3a1a")     # 짙은 호두나무 창틀/데크 (나무결)
const BRONZE_CHAMP := Color("#a89474")    # 샴페인 브론즈 금속
const ALUM_WARM := Color("#b5b8b6")       # 따뜻한 실버 알루미늄
const SOLAR_WARM := Color("#1c354c")      # 저반사 태양광 패널

const LEAF_BRIGHT := Color("#4e8034")     # 햇빛 받은 밝은 잎 (rough >= 0.85 -> 식물 입자)
const LEAF_MID := Color("#36642a")        # 풍성한 숲 초록
const LEAF_DEEP := Color("#24471e")       # 짙은 그늘 잎
const LAWN_SUN := Color("#466e32")        # 따뜻한 잔디
const SOIL_DARK := Color("#4d3826")       # 텃밭 흙
const CROP_GREEN := Color("#5c8f36")      # 채소/허브 이랑
const CROP_GOLD := Color("#cfa03c")       # 꽃/밀/열매 황금 포인트
const CROP_BERRY := Color("#b84c3a")      # 토마토/과실 포인트
const WATER_CLEAR := Color("#2a6f82")     # 생태 연못·수경 물빛

# 따뜻한 야간 조명 색 (네온 대신 햇빛·전구빛)
const LIGHT_WARM := Color("#ffe5b4")
const LIGHT_AMBER := Color("#ffd28a")
const LIGHT_GROW := Color("#ffcfdf")      # 수직농장 은은한 식물 생장등
const LIGHT_GUIDE := Color("#9ee6cf")     # 드론패드 절제된 유도등


static func names() -> Array:
	return [
		"b2035_house_a",
		"b2035_house_b",
		"b2035_slab_a",
		"b2035_slab_b",
		"b2035_shop_a",
		"b2035_shop_b",
		"b2035_market_a",
		"b2035_farm_a",
		"b2035_tower_a",
		"b2035_tower_b",
		"b2035_tower_c",
		"b2035_office_a",
		"b2035_townhall_a",
		"b2035_station_plaza_a",
		"b2035_dronepad_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b2035_house_a": return _b2035_house_a(lod)
		"b2035_house_b": return _b2035_house_b(lod)
		"b2035_slab_a": return _b2035_slab_a(lod)
		"b2035_slab_b": return _b2035_slab_b(lod)
		"b2035_shop_a": return _b2035_shop_a(lod)
		"b2035_shop_b": return _b2035_shop_b(lod)
		"b2035_market_a": return _b2035_market_a(lod)
		"b2035_farm_a": return _b2035_farm_a(lod)
		"b2035_tower_a": return _b2035_tower_a(lod)
		"b2035_tower_b": return _b2035_tower_b(lod)
		"b2035_tower_c": return _b2035_tower_c(lod)
		"b2035_office_a": return _b2035_office_a(lod)
		"b2035_townhall_a": return _b2035_townhall_a(lod)
		"b2035_station_plaza_a": return _b2035_station_plaza_a(lod)
		"b2035_dronepad_a": return _b2035_dronepad_a(lod)
	return MeshKit.new(lod)


# ==============================================================================
# 공용 기하·건축 도우미
# ==============================================================================

# 둥근 모서리 사각 단면 고리 (y 높이, xz 중심, 반지름 r, 코너당 분할 수 pc)
static func _rounded_ring(cx: float, cz: float, w: float, d: float, y: float, r: float, pc: int, rot_y: float = 0.0) -> Array:
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	var cr: float = minf(r, minf(hw, hd) * 0.48)
	var pts2: Array = []
	var corners: Array = [
		[hw - cr, -hd + cr, -PI * 0.5],
		[hw - cr, hd - cr, 0.0],
		[-hw + cr, hd - cr, PI * 0.5],
		[-hw + cr, -hd + cr, PI]
	]
	for c: Array in corners:
		for i: int in range(pc + 1):
			var a: float = float(c[2]) + PI * 0.5 * float(i) / float(pc)
			pts2.append(Vector2(float(c[0]) + cos(a) * cr, float(c[1]) + sin(a) * cr))
	var cs: float = cos(rot_y)
	var sn: float = sin(rot_y)
	var out: Array = []
	for p: Vector2 in pts2:
		out.append(Vector3(cx + p.x * cs - p.y * sn, y, cz + p.x * sn + p.y * cs))
	return out


# 3D 프린팅 적층 황토/점토 둥근 벽 볼륨 (수평 적층 리브가 살아 있는 부드러운 곡면)
static func _printed_clay_body(
	k: MeshKit,
	cx: float,
	cz: float,
	w: float,
	d: float,
	y0: float,
	h: float,
	corner_r: float,
	col: Color,
	taper: float = 0.02
) -> void:
	var pc: int = 4 if k.lod == 0 else (2 if k.lod == 1 else 1)
	var rings: Array = []
	if k.lod == 0:
		# 3D 프린팅 점토의 층층이 쌓인 수평 물결 질감을 실제 기하 리브로 표현
		var layers: int = clampi(int(h / 0.30), 6, 14)
		for i: int in range(layers + 1):
			var t: float = float(i) / float(layers)
			var y: float = y0 + t * h
			var wave: float = sin(float(i) * PI) * 0.045
			var bulge: float = (0.04 if i % 2 == 1 else -0.02) if (i > 0 and i < layers) else 0.0
			var sc: float = 1.0 - taper * t + (bulge + wave) * 0.14
			rings.append(_rounded_ring(cx, cz, w * sc + bulge, d * sc + bulge, y, corner_r * sc, pc))
	elif k.lod == 1:
		for i: int in range(4):
			var t: float = float(i) / 3.0
			var sc: float = 1.0 - taper * t
			rings.append(_rounded_ring(cx, cz, w * sc, d * sc, y0 + t * h, corner_r * sc, pc))
	else:
		rings.append(_rounded_ring(cx, cz, w, d, y0, corner_r, pc))
		rings.append(_rounded_ring(cx, cz, w * (1.0 - taper), d * (1.0 - taper), y0 + h, corner_r * (1.0 - taper), pc))
	k.paint(col, 0.80, 0.0, 0.18)
	k.loft(rings, true, true, true, 0.55)


# 따뜻한 2035년용 오목 목재 창문 (벽면 바깥쪽 -Z 기준, 깊은 돌출 목재 창틀로 0.22m 오목감 구현)
static func _warm_window(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	is_lit: bool = true,
	recess: float = 0.22,
	mullions: int = 1,
	arch_top: bool = false
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var ft: float = 0.10
	if k.lod == 1:
		# 중간 거리: 틀 + 벽 바깥 밀착 유리
		k.paint(TIMBER_DARK, 0.72, 0.0, 0.16)
		k.box(Vector3(w + ft * 1.8, h + ft * 1.8, 0.14), Vector3(0.0, 0.0, -0.05), 0.0)
		B.set_glass(k, is_lit, 3, 0.30)
		k.box(Vector3(w, h, 0.06), Vector3(0.0, 0.0, -0.10), 0.0)
		k.xf = keep
		return
	# 외벽 바깥(-Z)으로 0.06m 띄운 위치에 유리를 배치하고, 목재 케이싱이 그 앞으로 recess만큼 깊게 돌출!
	var glass_z: float = -0.07
	var frame_front: float = glass_z - recess
	var fd: float = recess + 0.12
	var fz: float = (frame_front + 0.05) * 0.5
	# 어두운 창호 배면 테두리 + 안쪽 호두나무 창틀
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.16)
	k.box(Vector3(w + 0.06, h + 0.06, 0.08), Vector3(0.0, 0.0, glass_z + 0.03), 0.0)
	# 실제 유리면 (밤에는 따뜻한 실내 불빛)
	B.set_glass(k, is_lit, 3, 0.32)
	k.box(Vector3(w - 0.04, h - 0.04, 0.05), Vector3(0.0, 0.0, glass_z - 0.01), 0.0)
	# 상·하·좌·우 깊은 집성목 창틀 (0.22m 그림자 깊이!)
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	k.box(Vector3(w + ft * 2.4, ft, fd), Vector3(0.0, h * 0.5 + ft * 0.5, fz), 0.0)
	k.box(Vector3(w + ft * 3.0, ft * 1.25, fd + 0.08), Vector3(0.0, -h * 0.5 - ft * 0.55, fz - 0.04), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(-w * 0.5 - ft * 0.5, 0.0, fz), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(w * 0.5 + ft * 0.5, 0.0, fz), 0.0)
	# 세로·가로 목재 창살(멀리온)
	if mullions > 0:
		k.paint(TIMBER_DARK, 0.74, 0.0, 0.14)
		for i: int in range(1, mullions + 1):
			var mx: float = -w * 0.5 + float(i) * (w / float(mullions + 1))
			k.box(Vector3(0.055, h - 0.02, 0.07), Vector3(mx, 0.0, glass_z - 0.05), 0.0)
		k.box(Vector3(w - 0.02, 0.05, 0.06), Vector3(0.0, h * 0.18, glass_z - 0.05), 0.0)
	# 상단 햇빛 차양 처마
	if arch_top:
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
		k.box(Vector3(w + ft * 3.2, 0.09, fd + 0.22), Vector3(0.0, h * 0.5 + ft + 0.05, fz - 0.10), 0.0)
	k.xf = keep


# 지붕/테라스 텃밭 상자 (목재 틀 + 기름진 흙 + 채소/허브 이랑 + 열매 포인트)
static func _garden_bed(k: MeshKit, pos: Vector3, rot_y: float, w: float, d: float, h: float = 0.48, seed_val: int = 11) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 목재 텃밭 상자
	k.paint(TIMBER_CLT, 0.72, 0.0, 0.22)
	k.box(Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), 0.0)
	# 윗면 흙
	k.paint(SOIL_DARK, 0.94, 0.0, 0.28)
	k.box(Vector3(w - 0.14, 0.08, d - 0.14), Vector3(0.0, h + 0.02, 0.0), 0.0)
	if k.lod == 2:
		k.paint(CROP_GREEN, 0.90, 0.0, 0.12)
		k.box(Vector3(w - 0.18, 0.30, d - 0.18), Vector3(0.0, h + 0.18, 0.0), 0.0)
		k.xf = keep
		return
	if k.lod == 1:
		k.paint(CROP_GREEN, 0.90, 0.0, 0.12)
		k.box(Vector3(w - 0.20, 0.32, d - 0.22), Vector3(0.0, h + 0.20, 0.0), 0.0)
		k.xf = keep
		return
	# LOD 0: 줄지어 자란 채소/허브 이랑 + 토마토/꽃 포인트
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var rows: int = maxi(2, int(d / 0.44))
	var cols: int = maxi(3, int(w / 0.44))
	for r: int in range(rows):
		var rz: float = -d * 0.36 + (float(r) + 0.5) * (d * 0.72 / float(rows))
		for c: int in range(cols):
			var cx: float = -w * 0.40 + (float(c) + 0.5) * (w * 0.80 / float(cols))
			var col: Color = CROP_GREEN if (r + c) % 3 == 0 else (LEAF_BRIGHT if (r + c) % 3 == 1 else LEAF_MID)
			k.paint(col, 0.90, 0.0, 0.12)
			var cr: float = rng.randf_range(0.14, 0.22)
			k.ball(cr, Vector3(cx, h + cr * 0.78, rz), 5, Vector3(1.15, 0.82, 1.15))
			# 간간이 노란 꽃이나 빨간 토마토 열매
			if (r * 5 + c * 3 + seed_val) % 7 == 0:
				k.paint(CROP_BERRY if c % 2 == 0 else CROP_GOLD, 0.78, 0.0, 0.08)
				k.ball(0.075, Vector3(cx + 0.05, h + cr * 1.35, rz - 0.03), 5)
	k.xf = keep


# 경사 태양광 패널 어레이 (금속 지지대 + 격자 반사판, -Z 남향 경사)
static func _solar_panel(k: MeshKit, pos: Vector3, rot_y: float, w: float, d: float, tilt: float = 0.28) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var mid_y: float = 0.18 + sin(tilt) * d * 0.42
	var leg_z: float = d * 0.35
	var h_front: float = maxf(0.08, mid_y - sin(tilt) * leg_z - 0.03)
	var h_back: float = maxf(0.12, mid_y + sin(tilt) * leg_z - 0.03)
	# 지지대 다리 (경사판 아래에 정확히 맞물려 뚫고 나오지 않음)
	k.paint(ALUM_WARM, 0.38, 0.72, 0.15)
	for sx: float in [-w * 0.38, w * 0.38]:
		k.box(Vector3(0.06, h_front, 0.06), Vector3(sx, h_front * 0.5, -leg_z), 0.0)
		k.box(Vector3(0.06, h_back, 0.06), Vector3(sx, h_back * 0.5, leg_z), 0.0)
	# 경사 패널 판 (-tilt: -Z 앞쪽이 낮고 +Z 뒤쪽이 높음)
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -tilt), Vector3(0.0, mid_y, 0.0))
	k.paint(ALUM_WARM, 0.34, 0.78, 0.12)
	k.box(Vector3(w, 0.06, d), Vector3.ZERO, 0.0)
	k.paint(SOLAR_WARM, 0.11, 0.42, 0.04)
	k.box(Vector3(w - 0.10, 0.07, d - 0.10), Vector3(0.0, 0.015, 0.0), 0.0)
	if k.lod == 0:
		k.paint(ALUM_WARM, 0.30, 0.80, 0.10)
		var divs: int = maxi(2, int(w / 1.0))
		for i: int in range(1, divs):
			var lx: float = -w * 0.5 + float(i) * (w / float(divs))
			k.box(Vector3(0.03, 0.08, d - 0.08), Vector3(lx, 0.02, 0.0), 0.0)
		k.box(Vector3(w - 0.08, 0.08, 0.03), Vector3(0.0, 0.02, 0.0), 0.0)
	k.xf = keep


# 따뜻한 목재 파고라 (기둥 4본 + 서까래 루버 + 야간 줄조명)
static func _wood_pergola(k: MeshKit, pos: Vector3, w: float, d: float, h: float, glass_top: bool = false, warm_light: bool = true) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, pos)
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.18)
	var pw: float = 0.18
	for sx: float in [-w * 0.46, w * 0.46]:
		for sz: float in [-d * 0.46, d * 0.46]:
			k.box(Vector3(pw, h, pw), Vector3(sx, h * 0.5, sz), 0.0)
	# 상부 보
	k.box(Vector3(w + 0.25, 0.18, 0.16), Vector3(0.0, h - 0.06, -d * 0.46), 0.0)
	k.box(Vector3(w + 0.25, 0.18, 0.16), Vector3(0.0, h - 0.06, d * 0.46), 0.0)
	if k.lod == 0:
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
		var n_rafters: int = maxi(4, int(w / 0.52))
		for i: int in range(n_rafters):
			var rx: float = -w * 0.48 + float(i) * (w * 0.96 / float(maxi(1, n_rafters - 1)))
			k.box(Vector3(0.075, 0.14, d + 0.36), Vector3(rx, h + 0.06, 0.0), 0.0)
		if warm_light:
			k.glow(LIGHT_WARM, 0.46, true)
			k.box(Vector3(w * 0.76, 0.05, 0.10), Vector3(0.0, h - 0.18, 0.0), 0.0)
	else:
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.16)
		k.box(Vector3(w + 0.25, 0.12, d + 0.25), Vector3(0.0, h + 0.04, 0.0), 0.0)
	if glass_top and k.lod < 2:
		B.set_glass(k, false, 3, 0.15)
		k.box(Vector3(w + 0.15, 0.04, d + 0.15), Vector3(0.0, h + 0.15, 0.0), 0.0)
	k.xf = keep


# 원형/타원형 3D 프린팅 적층 황토 타워 (수평 물결 층리)
static func _printed_oval_body(k: MeshKit, cx: float, cz: float, rx: float, rz: float, y0: float, h: float, col: Color, taper: float = 0.03) -> void:
	var seg: int = 20 if k.lod == 0 else (10 if k.lod == 1 else 7)
	var layers: int = clampi(int(h / 0.32), 6, 14) if k.lod == 0 else (3 if k.lod == 1 else 1)
	var rings: Array = []
	for i: int in range(layers + 1):
		var t: float = float(i) / float(layers)
		var y: float = y0 + t * h
		var bulge: float = (0.045 if i % 2 == 1 else -0.02) if (k.lod == 0 and i > 0 and i < layers) else 0.0
		var sc: float = 1.0 - taper * t
		var ring: Array = []
		for j: int in range(seg):
			var a: float = TAU * float(j) / float(seg)
			ring.append(Vector3(cx + cos(a) * (rx * sc + bulge), y, cz + sin(a) * (rz * sc + bulge)))
		rings.append(ring)
	k.paint(col, 0.80, 0.0, 0.18)
	k.loft(rings, true, true, true, 0.65)


# 발코니·테라스 전용 경량 수직숲 나무 (삼각형 절약하면서 층마다 풍성한 숲 표현!)
static func _balcony_tree(k: MeshKit, pos: Vector3, h: float = 2.6, r: float = 0.92, seed_val: int = 11) -> void:
	if k.lod >= 2:
		return
	var th: float = h * 0.48
	k.paint(TIMBER_DARK, 0.84, 0.0, 0.25)
	k.cone(r * 0.13, r * 0.07, th, pos + Vector3(0.0, th * 0.5, 0.0), "y", 5)
	if k.lod == 1:
		k.paint(LEAF_BRIGHT if seed_val % 2 == 0 else LEAF_MID, 0.90, 0.0, 0.14)
		k.ball(r * 0.86, pos + Vector3(0.0, th + r * 0.52, 0.0), 5, Vector3(1.05, 0.82, 1.05))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	# LOD 0: 3개 겹친 유기적 잎 덩어리 (~90 tris, 풍성하면서도 고층 수직숲에 최적!)
	var cols: Array = [LEAF_BRIGHT, LEAF_MID, LEAF_DEEP]
	k.paint(cols[seed_val % 3], 0.90, 0.0, 0.14)
	k.ball(r * 0.72, pos + Vector3(0.0, th + r * 0.80, 0.0), 5, Vector3(1.05, 0.86, 1.05))
	for i: int in range(2):
		var a: float = float(i) * PI + rng.randf_range(-0.4, 0.4)
		var d: float = r * 0.42
		k.paint(cols[(seed_val + i + 1) % 3], 0.90, 0.0, 0.14)
		k.ball(r * rng.randf_range(0.50, 0.62), pos + Vector3(cos(a) * d, th + r * rng.randf_range(0.38, 0.62), sin(a) * d), 5, Vector3(1.12, 0.84, 1.12))


# 수직숲 캔틸레버 화단 발코니 (로컬 -Z 방향 돌출, 목재 소핏 + 화단 난간 + 나무·관목)
static func _green_balcony(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	depth: float,
	planter_col: Color,
	seed_val: int,
	with_tree: bool = true,
	tree_side: float = 0.0
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 따뜻한 목재 바닥 슬래브(소핏)
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	k.box(Vector3(w, 0.20, depth), Vector3(0.0, 0.10, -depth * 0.5), 0.0)
	# 앞쪽·양옆 화단 난간 박스
	var ph: float = 0.68
	var pd: float = minf(0.62, depth * 0.48)
	k.paint(planter_col, 0.76, 0.0, 0.16)
	k.box(Vector3(w, ph, pd), Vector3(0.0, 0.20 + ph * 0.5, -depth + pd * 0.5), 0.0)
	# 상단 목재 캡 + 흙
	k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
	k.box(Vector3(w + 0.06, 0.07, pd + 0.06), Vector3(0.0, 0.20 + ph + 0.035, -depth + pd * 0.5), 0.0)
	k.paint(SOIL_DARK, 0.94, 0.0, 0.25)
	k.box(Vector3(w - 0.18, 0.08, pd - 0.16), Vector3(0.0, 0.20 + ph + 0.02, -depth + pd * 0.5), 0.0)
	# 측면 유리 보호 난간
	if k.lod == 0:
		k.paint(Color("#4c7482"), 0.08, 0.32, 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, 0.88, depth - pd), Vector3(sx * (w * 0.5 - 0.05), 0.64, -(depth - pd) * 0.5), 0.0)
	# 화단 위 관목 & 발코니 숲 나무!
	var py: float = 0.20 + ph + 0.04
	var pz: float = -depth + pd * 0.5
	if k.lod == 1:
		k.paint(LEAF_BRIGHT if seed_val % 2 == 0 else LEAF_MID, 0.90, 0.0, 0.14)
		k.box(Vector3(w - 0.30, 0.58, pd + 0.12), Vector3(0.0, py + 0.28, pz), 0.0)
		if with_tree:
			_balcony_tree(k, Vector3(tree_side * w * 0.26, py, pz), 2.5, 0.85, seed_val)
	else:
		# 화단 관목 2덩어리 + 작은 나무 1그루 (수직숲 풍성함 유지 + 삼각형 최적화)
		var nb: int = 2 if w >= 4.2 else 1
		for bi: int in range(nb):
			var bx: float = (-w * 0.28 + float(bi) * w * 0.56) if nb == 2 else 0.0
			k.paint(LEAF_BRIGHT if (bi + seed_val) % 2 == 0 else LEAF_MID, 0.90, 0.0, 0.14)
			k.ball(0.46, Vector3(bx, py + 0.28, pz), 5, Vector3(1.30, 0.78, 1.05))
		if with_tree:
			var tx: float = tree_side * w * 0.28
			_balcony_tree(k, Vector3(tx, py, pz), 2.75, 0.95, seed_val)
	k.xf = keep


# ==============================================================================
# 1. b2035_house_a: 흙과 나무로 찍어 낸 둥근 벽 집 + 지붕 텃밭
#    터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~10.2m
# ==============================================================================
static func _b2035_house_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var f1_h: float = 3.55
	var f2_h: float = 3.25
	var y1: float = base_y + f1_h          # 3.71
	var y2: float = y1 + f2_h              # 6.96

	# 1) 대지 받침: 따뜻한 화강석 기단 + 잔디 마당 + 곡선 목재·석재 데크
	k.paint(STONE_WARM, 0.82, 0.0, 0.22)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(13.6, 0.06, 13.6), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	# 전면 현관 목재 데크 + 디딤석 산책로
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(5.6, 0.10, 2.6), Vector3(-1.1, base_y + 0.07, -4.6), 0.0)
	if lod < 2:
		k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
		for i: int in range(4):
			k.cyl(0.55, 0.08, Vector3(-1.3 + float(i) * 0.18, base_y + 0.06, -6.1 + float(i) * 0.08 - float(i) * 0.36 + 0.9), "y", 10 if lod == 0 else 6)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		_printed_clay_body(k, 0.0, 0.65, 10.6, 9.2, base_y, f1_h, 2.2, CLAY_WARM, 0.02)
		_printed_clay_body(k, 0.75, 1.35, 8.2, 7.2, y1, f2_h, 1.8, CLAY_SAND, 0.02)
		# 처마 띠 + 야간 점등 창 띠
		k.paint(TIMBER_CLT, 0.72, 0.0, 0.18)
		k.box(Vector3(11.0, 0.24, 9.6), Vector3(0.0, y1, 0.65), 0.0)
		k.box(Vector3(8.6, 0.24, 7.6), Vector3(0.75, y2, 1.35), 0.0)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(4.8, 1.8, 9.3), Vector3(-0.6, base_y + 1.8, 0.65), 0.0)
		k.box(Vector3(4.0, 1.6, 7.3), Vector3(0.75, y1 + 1.65, 1.35), 0.0)
		# 지붕 텃밭 녹지 + 파고라 + 마당 나무 1그루
		k.paint(CROP_GREEN, 0.90, 0.0, 0.12)
		k.box(Vector3(6.4, 0.45, 5.4), Vector3(0.75, y2 + 0.34, 1.35), 0.0)
		_wood_pergola(k, Vector3(2.2, y2 + 0.12, 2.4), 3.2, 2.8, 2.35, false, false)
		B.tree_organic(k, Vector3(5.0, base_y + 0.06, -4.6), 5.6, 1.85, 7101, LEAF_BRIGHT, LEAF_MID)
		return k

	# 2) 1층 3D 프린팅 황토 둥근 벽 본체 (적층 리브가 살아 있는 곡면)
	_printed_clay_body(k, 0.0, 0.65, 10.6, 9.2, base_y, f1_h, 2.25, CLAY_WARM, 0.022)
	# 1층 바닥 석재 물끊기 걸레받이(땅과 벽의 묵직한 접합)
	k.paint(STONE_DARK, 0.80, 0.0, 0.24)
	var pc_base: int = 4 if lod == 0 else 2
	var br0: Array = _rounded_ring(0.0, 0.65, 10.76, 9.36, base_y, 2.30, pc_base)
	var br1: Array = _rounded_ring(0.0, 0.65, 10.68, 9.28, base_y + 0.38, 2.28, pc_base)
	k.loft([br0, br1], true, false, true, 0.45)

	# 1층 상부 따뜻한 집성목(CLT) 둥근 처마 링 (1층과 2층을 잇는 수평 띠 + 배수 처마)
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	var e1_0: Array = _rounded_ring(0.0, 0.65, 11.2, 9.8, y1 - 0.18, 2.45, pc_base)
	var e1_1: Array = _rounded_ring(0.0, 0.65, 11.3, 9.9, y1 + 0.14, 2.48, pc_base)
	k.loft([e1_0, e1_1], true, true, true, 0.45)

	# 1층 정면(-Z) 따뜻한 목재 아치형 현관 포치 + 사람 키 출입문 + 대형 거실 창
	var f1_front: float = 0.65 - 9.2 * 0.5  # -3.95
	var f1_back: float = 0.65 + 9.2 * 0.5   # +5.25
	# 현관 목재 포치 프레임 & 차양 (x = -1.6)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(2.8, 0.22, 1.85), Vector3(-1.6, base_y + 2.85, f1_front - 0.85), 0.02 if lod == 0 else 0.0)
	for sx: float in [-2.85, -0.35]:
		k.cyl(0.11, 2.75, Vector3(sx, base_y + 1.42, f1_front - 1.55), "y", 10 if lod == 0 else 6)
	# 현관문(따뜻한 목재 + 유리창 + 황동 손잡이 + 야간 현관등 — 벽 바깥쪽에 정확히 안착)
	k.paint(TIMBER_DARK, 0.72, 0.0, 0.16)
	k.box(Vector3(1.56, 2.48, 0.26), Vector3(-1.6, base_y + 1.24, f1_front - 0.11), 0.0)
	k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
	k.box(Vector3(1.24, 2.30, 0.14), Vector3(-1.6, base_y + 1.18, f1_front - 0.16), 0.0)
	B.set_glass(k, true, 3, 0.36)
	k.box(Vector3(0.56, 1.62, 0.06), Vector3(-1.6, base_y + 1.32, f1_front - 0.22), 0.0)
	if lod == 0:
		k.glow(LIGHT_WARM, 0.62, true)
		k.box(Vector3(1.8, 0.06, 0.45), Vector3(-1.6, base_y + 2.72, f1_front - 0.85), 0.0)
		k.brass()
		k.box(Vector3(0.05, 0.34, 0.08), Vector3(-1.12, base_y + 1.12, f1_front - 0.26), 0.0)
	# 1층 거실 대형 오목 창(정면 우측) + 측면/후면 4면 오목 창문!
	_warm_window(k, Vector3(1.55, base_y + 1.72, f1_front), 0.0, 2.65, 2.15, true, 0.25, 2, true)
	# 우측(+X) 큰 창 2개
	_warm_window(k, Vector3(5.26, base_y + 1.72, -0.55), -PI * 0.5, 2.15, 2.00, true, 0.24, 1, true)
	_warm_window(k, Vector3(5.26, base_y + 1.72, 2.15), -PI * 0.5, 1.85, 1.85, false, 0.24, 1, false)
	# 좌측(-X) 큰 창 2개 + 목재 수직 루버 차양
	_warm_window(k, Vector3(-5.26, base_y + 1.72, -0.45), PI * 0.5, 2.05, 2.00, true, 0.24, 1, true)
	_warm_window(k, Vector3(-5.26, base_y + 1.72, 2.25), PI * 0.5, 1.80, 1.80, true, 0.24, 1, false)
	# 후면(+Z) 정원 쪽 파노라마 창 2개
	_warm_window(k, Vector3(-1.65, base_y + 1.72, f1_back), PI, 2.25, 2.00, true, 0.24, 2, true)
	_warm_window(k, Vector3(1.65, base_y + 1.72, f1_back), PI, 2.25, 2.00, false, 0.24, 2, true)

	# 3) 2층 둥근 황토 벽 볼륨 (약간 뒤·우측 오프셋 -> 1층 앞쪽에 넓은 2층 녹지 테라스 형성!)
	var c2x: float = 0.75
	var c2z: float = 1.35
	var w2: float = 8.2
	var d2: float = 7.2
	_printed_clay_body(k, c2x, c2z, w2, d2, y1 + 0.12, f2_h - 0.12, 1.85, CLAY_SAND, 0.025)

	# 2층 4면 오목 창문 (앞·뒤·좌·우 모두 마감!)
	var f2_front: float = c2z - d2 * 0.5  # -2.25
	var f2_back: float = c2z + d2 * 0.5   # +4.95
	_warm_window(k, Vector3(c2x - 1.15, y1 + 1.72, f2_front), 0.0, 2.05, 1.95, true, 0.24, 1, true)
	_warm_window(k, Vector3(c2x + 1.55, y1 + 1.72, f2_front), 0.0, 1.55, 1.85, true, 0.24, 1, false)
	_warm_window(k, Vector3(c2x - w2 * 0.5, y1 + 1.72, c2z - 0.25), PI * 0.5, 2.20, 1.85, true, 0.24, 2, true)
	_warm_window(k, Vector3(c2x + w2 * 0.5, y1 + 1.72, c2z + 0.10), -PI * 0.5, 2.15, 1.85, false, 0.24, 1, true)
	_warm_window(k, Vector3(c2x - 0.85, y1 + 1.72, f2_back), PI, 2.00, 1.80, true, 0.24, 1, false)
	_warm_window(k, Vector3(c2x + 1.65, y1 + 1.72, f2_back), PI, 1.65, 1.80, false, 0.24, 1, false)

	# 2층 좌측 전면 삼나무 수직 프라이버시 루버(따뜻한 나무 감성!)
	if lod == 0:
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
		for i: int in range(7):
			var lx: float = -3.45 + float(i) * 0.26
			k.box(Vector3(0.07, 2.65, 0.18), Vector3(lx, y1 + 1.65, f2_front - 0.12), 0.0)

	# 1층 앞쪽 지붕 위 2층 테라스(목재 데크 + 투명 난간 + 허브 화단 — 처마 안쪽 정합)
	k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
	k.box(Vector3(6.8, 0.08, 1.65), Vector3(-0.7, y1 + 0.18, -3.12), 0.0)
	# 테라스 목재·유리 난간 (전면 및 좌측 직각 정합)
	k.paint(Color("#4c7482"), 0.08, 0.32, 0.0)
	k.box(Vector3(6.6, 0.90, 0.05), Vector3(-1.1, y1 + 0.64, -3.88), 0.0)
	k.box(Vector3(0.05, 0.90, 4.8), Vector3(-4.40, y1 + 0.64, -1.48), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(6.72, 0.08, 0.10), Vector3(-1.1, y1 + 1.11, -3.88), 0.0)
	k.box(Vector3(0.10, 0.08, 4.92), Vector3(-4.40, y1 + 1.11, -1.48), 0.0)
	for post_p: Vector3 in [Vector3(-4.40, y1 + 0.62, -3.88), Vector3(-1.1, y1 + 0.62, -3.88), Vector3(2.2, y1 + 0.62, -3.88), Vector3(-4.40, y1 + 0.62, 0.92)]:
		k.box(Vector3(0.09, 0.96, 0.09), post_p, 0.0)
	_garden_bed(k, Vector3(-2.95, y1 + 0.16, -3.05), 0.0, 2.0, 0.95, 0.46, 7102)
	_garden_bed(k, Vector3(-3.85, y1 + 0.16, -0.35), PI * 0.5, 2.2, 0.86, 0.46, 7103)

	# 4) 핵심 상징: 2층 지붕 텃밭 (둥근 흙벽 파라펫 + 목재 텃밭 상자 3줄 + 아치 목재 온실 파고라 + 태양광 + 빗물 탱크!)
	# 2층 둥근 목재 처마 + 낮은 흙 파라펫
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	var e2_0: Array = _rounded_ring(c2x, c2z, w2 + 0.55, d2 + 0.55, y2 - 0.14, 1.98, pc_base)
	var e2_1: Array = _rounded_ring(c2x, c2z, w2 + 0.65, d2 + 0.65, y2 + 0.12, 2.02, pc_base)
	k.loft([e2_0, e2_1], true, true, true, 0.45)
	# 옥상 바닥 녹색 매트 + 목재 산책로 + 둥근 입체 목재 난간
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(w2 - 1.2, 0.14, d2 - 1.2), Vector3(c2x, y2 + 0.16, c2z), 0.0)
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(1.1, 0.16, d2 - 1.4), Vector3(c2x - 0.25, y2 + 0.17, c2z), 0.0)
	# 옥상 테두리 입체 튜브 목재 난간(어느 각도에서도 뒷면 컬링 없이 단단히 보임!)
	if lod == 0:
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		var r_top_pts: Array = _rounded_ring(c2x, c2z, w2 - 0.20, d2 - 0.20, y2 + 0.96, 1.72, 3)
		r_top_pts.append(r_top_pts[0])
		k.tube(r_top_pts, 0.045, 6)
		var r_mid_pts: Array = _rounded_ring(c2x, c2z, w2 - 0.20, d2 - 0.20, y2 + 0.54, 1.72, 3)
		r_mid_pts.append(r_mid_pts[0])
		k.tube(r_mid_pts, 0.028, 5)
		for idx: int in range(0, r_top_pts.size() - 1, 2):
			var p: Vector3 = r_top_pts[idx]
			k.box(Vector3(0.08, 0.86, 0.08), Vector3(p.x, y2 + 0.53, p.z), 0.0)
	else:
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		var rl_pts: Array = _rounded_ring(c2x, c2z, w2 - 0.20, d2 - 0.20, y2 + 0.92, 1.72, 2)
		rl_pts.append(rl_pts[0])
		k.tube(rl_pts, 0.05, 4)
		for idx: int in range(0, rl_pts.size() - 1, 2):
			var p: Vector3 = rl_pts[idx]
			k.box(Vector3(0.09, 0.82, 0.09), Vector3(p.x, y2 + 0.51, p.z), 0.0)

	# 지붕 위 풍성한 목재 텃밭 상자 3개 (좌측 2줄 + 앞쪽 허브 1줄)
	_garden_bed(k, Vector3(c2x - 1.95, y2 + 0.20, c2z - 1.15), 0.0, 2.35, 1.35, 0.52, 7111)
	_garden_bed(k, Vector3(c2x - 1.95, y2 + 0.20, c2z + 1.05), 0.0, 2.35, 1.55, 0.52, 7112)
	_garden_bed(k, Vector3(c2x + 1.45, y2 + 0.20, c2z - 1.55), 0.0, 2.20, 1.25, 0.50, 7113)
	# 지붕 우측 뒤 목재 온실 파고라 + 경사 태양광 지붕 + 빗물 저장 목재 통!
	_wood_pergola(k, Vector3(c2x + 1.55, y2 + 0.20, c2z + 0.95), 2.95, 2.75, 2.45, true, true)
	_solar_panel(k, Vector3(c2x + 1.55, y2 + 2.75, c2z + 0.95), 0.0, 2.75, 2.25, 0.22)
	# 빗물 저장 탱크 (목재 슬랫 통 + 구리 급수관)
	k.paint(TIMBER_DARK, 0.76, 0.0, 0.20)
	k.cyl(0.46, 1.18, Vector3(c2x - 0.15, y2 + 0.79, c2z + 2.35), "y", 12 if lod == 0 else 6)
	k.paint(CLAY_TERRA, 0.65, 0.0, 0.18)
	k.cyl(0.49, 0.10, Vector3(c2x - 0.15, y2 + 1.40, c2z + 2.35), "y", 12 if lod == 0 else 6)
	if lod == 0:
		k.copper()
		k.cyl(0.475, 0.05, Vector3(c2x - 0.15, y2 + 0.55, c2z + 2.35), "y", 12)
		k.cyl(0.475, 0.05, Vector3(c2x - 0.15, y2 + 1.05, c2z + 2.35), "y", 12)
		# 옥상 계단 해치(따뜻한 목재 채광 박스)
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
		k.box(Vector3(1.55, 1.05, 1.35), Vector3(c2x + 1.55, y2 + 0.72, c2z + 1.45), 0.0)
		B.set_glass(k, true, 3, 0.26)
		k.box(Vector3(1.25, 0.68, 0.08), Vector3(c2x + 1.55, y2 + 0.80, c2z + 0.76), 0.0)

	# 5) 마당 조경: 낮은 둥근 황토 담장(좌·우·뒤), 조경수 2그루, 관목, 마당 벤치, 야간 볼라드등
	k.paint(CLAY_WARM, 0.84, 0.0, 0.22)
	k.box(Vector3(0.32, 0.92, 11.2), Vector3(-6.85, base_y + 0.46, 1.1), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(0.32, 0.92, 11.2), Vector3(6.85, base_y + 0.46, 1.1), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(13.9, 0.92, 0.32), Vector3(0.0, base_y + 0.46, 6.75), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(3.8, 0.82, 0.32), Vector3(-4.95, base_y + 0.41, -4.6), 0.02 if lod == 0 else 0.0)
	k.box(Vector3(3.4, 0.82, 0.32), Vector3(5.15, base_y + 0.41, -4.6), 0.02 if lod == 0 else 0.0)
	# 마당 나무 2그루 + 전면 관목 + 야간 따뜻한 정원 볼라드등
	B.tree_organic(k, Vector3(5.05, base_y + 0.06, -5.2), 5.6, 1.85, 7121, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(-5.25, base_y + 0.06, 5.15), 5.2, 1.65, 7122, LEAF_MID, LEAF_BRIGHT)
	if lod == 0:
		B.bush(k, Vector3(-4.6, base_y + 0.06, -5.4), 0.65, 7123, LEAF_BRIGHT)
		B.bush(k, Vector3(3.2, base_y + 0.06, -5.6), 0.58, 7124, LEAF_MID)
		B.bush(k, Vector3(5.4, base_y + 0.06, 5.2), 0.72, 7125, LEAF_BRIGHT)
		B.bench_unit(k, Vector3(2.4, base_y + 0.06, -5.8), 0.0)
		# 진입로 양쪽 따뜻한 목재 볼라드등 2기
		for bx: float in [-2.65, 0.35]:
			k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
			k.cyl(0.08, 0.68, Vector3(bx, base_y + 0.34, -6.2), "y", 8)
			k.glow(LIGHT_WARM, 0.68, true)
			k.cyl(0.075, 0.14, Vector3(bx, base_y + 0.62, -6.2), "y", 8)
	return k


# ==============================================================================
# 2. b2035_house_b: 흙과 나무로 찍어 낸 쌍둥이 둥근 벽 집 + 계단식 지붕 텃밭
#    터: 14.4 x 14.4m (16x16m 안), 앞 -Z, 높이 ~9.6m
# ==============================================================================
static func _b2035_house_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var h_left: float = 6.75     # 좌측 2층 원형 흙벽 동
	var h_right: float = 3.65    # 우측 1층 둥근 흙벽 동
	var y_r: float = base_y + h_right
	var y_l: float = base_y + h_left

	# 1) 대지 기단 + 잔디 마당 + 앞쪽 생태 연못·목재 데크 다리
	k.paint(STONE_WARM, 0.82, 0.0, 0.22)
	k.box(Vector3(14.4, base_y, 14.4), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(13.6, 0.06, 13.6), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	# 생태 연못(좌측 앞) + 목재 데크 산책로(중앙~우측)
	k.paint(STONE_DARK, 0.78, 0.0, 0.22)
	k.cyl(2.15, 0.10, Vector3(-3.6, base_y + 0.05, -4.6), "y", 16 if lod == 0 else 8)
	k.paint(WATER_CLEAR, 0.07, 0.24, 0.0)
	k.cyl(1.88, 0.11, Vector3(-3.6, base_y + 0.06, -4.6), "y", 16 if lod == 0 else 8)
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(3.2, 0.12, 3.6), Vector3(0.0, base_y + 0.08, -4.4), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		_printed_oval_body(k, -2.55, 0.95, 3.45, 3.35, base_y, h_left, CLAY_TERRA, 0.03)
		_printed_clay_body(k, 2.75, 0.85, 5.8, 7.6, base_y, h_right, 1.85, CLAY_WARM, 0.02)
		# 중앙 목재 연결 브리지
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.18)
		k.box(Vector3(2.8, 3.5, 4.4), Vector3(0.0, base_y + 1.75, 0.65), 0.0)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(2.0, 2.2, 4.55), Vector3(0.0, base_y + 1.65, 0.65), 0.0)
		k.box(Vector3(3.4, 1.8, 7.7), Vector3(2.75, base_y + 1.85, 0.85), 0.0)
		# 지붕 텃밭 2곳 + 파고라 + 마당 나무 1그루
		k.paint(CROP_GREEN, 0.90, 0.0, 0.12)
		k.cyl(2.65, 0.42, Vector3(-2.55, y_l + 0.22, 0.95), "y", 7)
		k.box(Vector3(4.6, 0.45, 5.8), Vector3(2.75, y_r + 0.25, 0.85), 0.0)
		_wood_pergola(k, Vector3(2.75, y_r + 0.10, 2.35), 3.6, 2.6, 2.35, false, false)
		B.tree_organic(k, Vector3(4.8, base_y + 0.06, -4.8), 5.2, 1.75, 7201, LEAF_BRIGHT, LEAF_MID)
		return k

	# 2) 좌측 2층 원형 3D 프린팅 테라코타 황토 동 (rx=3.45, rz=3.35, h=6.75m)
	var lx: float = -2.55
	var lz: float = 0.95
	_printed_oval_body(k, lx, lz, 3.45, 3.35, base_y, h_left, CLAY_TERRA, 0.03)
	# 원형 동 1·2층 구분 목재 띠 & 옥상 목재 처마 링
	var seg_o: int = 20 if lod == 0 else 10
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	k.cyl(3.62, 0.22, Vector3(lx, base_y + 3.45, lz), "y", seg_o)
	k.cyl(3.68, 0.26, Vector3(lx, y_l, lz), "y", seg_o)
	# 원형 동 4방위 1·2층 오목 목재 창문 (곡면 법선 각도에 맞춰 배치!)
	for fl: int in range(2):
		var wy: float = base_y + 1.72 + float(fl) * 3.32
		# 앞(-Z), 좌(-X), 뒤(+Z), 좌전면(-45도)
		_warm_window(k, Vector3(lx, wy, lz - 3.32), 0.0, 1.75, 1.85, fl == 0 or true, 0.20, 1, true)
		_warm_window(k, Vector3(lx - 3.42, wy, lz), PI * 0.5, 1.65, 1.80, fl == 1, 0.20, 1, false)
		_warm_window(k, Vector3(lx, wy, lz + 3.32), PI, 1.75, 1.80, fl == 0, 0.20, 1, false)
		if fl == 1:
			# 2층 우측(+X) 지붕 텃밭으로 나가는 테라스 유리문
			_warm_window(k, Vector3(lx + 3.36, wy, lz), -PI * 0.5, 1.55, 2.05, true, 0.20, 1, true)

	# 3) 우측 1층 둥근 황토 동 (x=+2.75, z=+0.85, w=5.8, d=7.6, h=3.65m)
	var rx_c: float = 2.75
	var rz_c: float = 0.85
	var rw: float = 5.8
	var rd: float = 7.6
	_printed_clay_body(k, rx_c, rz_c, rw, rd, base_y, h_right, 1.85, CLAY_WARM, 0.02)
	var pc_r: int = 4 if lod == 0 else 2
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	var re0: Array = _rounded_ring(rx_c, rz_c, rw + 0.50, rd + 0.50, y_r - 0.14, 1.98, pc_r)
	var re1: Array = _rounded_ring(rx_c, rz_c, rw + 0.60, rd + 0.60, y_r + 0.14, 2.02, pc_r)
	k.loft([re0, re1], true, true, true, 0.45)
	# 우측 동 앞·우·뒤 오목 창문
	_warm_window(k, Vector3(rx_c, base_y + 1.78, rz_c - rd * 0.5), 0.0, 2.45, 2.05, true, 0.22, 2, true)
	_warm_window(k, Vector3(rx_c + rw * 0.5, base_y + 1.78, rz_c - 1.3), -PI * 0.5, 1.85, 1.90, true, 0.22, 1, true)
	_warm_window(k, Vector3(rx_c + rw * 0.5, base_y + 1.78, rz_c + 1.5), -PI * 0.5, 1.75, 1.85, false, 0.22, 1, false)
	_warm_window(k, Vector3(rx_c, base_y + 1.78, rz_c + rd * 0.5), PI, 2.35, 1.95, true, 0.22, 2, false)

	# 4) 중앙 따뜻한 목재·유리 아치 연결 홀 & 현관 (좌·우 대칭으로 단정히 정합!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	var arch_p: Array = MeshKit.arch_profile(2.9, base_y, base_y + 2.55, base_y + 3.80, 10 if lod == 0 else 5)
	k.extrude(arch_p, -2.55, 3.25, 0.45)
	# 중앙 전면·후면 대칭 유리 아치 개구부 & 사람 키 현관문
	B.set_glass(k, true, 3, 0.34)
	var glass_p: Array = MeshKit.arch_profile(2.15, base_y + 0.15, base_y + 2.38, base_y + 3.40, 10 if lod == 0 else 5)
	k.extrude(glass_p, -2.62, 3.32, 0.45)
	# 중앙 현관 돌출 목재 문틀 + 양옆 대칭 목재 필라스터 + 야간 따뜻한 아치 간접등
	k.paint(TIMBER_DARK, 0.72, 0.0, 0.16)
	k.box(Vector3(1.36, 2.32, 0.20), Vector3(0.0, base_y + 1.18, -2.64), 0.0)
	for sx: float in [-0.98, 0.98]:
		k.box(Vector3(0.14, 2.40, 0.18), Vector3(sx, base_y + 1.20, -2.65), 0.0)
	B.set_glass(k, true, 3, 0.36)
	k.box(Vector3(0.86, 1.78, 0.08), Vector3(0.0, base_y + 1.24, -2.73), 0.0)
	if lod == 0:
		k.glow(LIGHT_WARM, 0.58, true)
		k.box(Vector3(1.85, 0.07, 0.32), Vector3(0.0, base_y + 2.58, -2.76), 0.0)
		# 전면 아치 상단 목재 루버 차양
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
		for i: int in range(5):
			k.box(Vector3(2.6, 0.06, 0.14), Vector3(0.0, base_y + 2.65 + float(i) * 0.14, -2.78 - float(i) * 0.05), 0.0)

	# 5) 계단식 지붕 텃밭: (A) 우측 1층 지붕 텃밭 + 온실 파고라·태양광, (B) 좌측 2층 원형 지붕 허브 정원
	# (A) 우측 1층 지붕 텃밭
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(rw - 1.0, 0.12, rd - 1.0), Vector3(rx_c, y_r + 0.16, rz_c), 0.0)
	_garden_bed(k, Vector3(rx_c - 0.1, y_r + 0.18, rz_c - 1.95), 0.0, 3.4, 1.35, 0.50, 7211)
	_garden_bed(k, Vector3(rx_c - 0.95, y_r + 0.18, rz_c + 0.15), 0.0, 1.95, 1.35, 0.50, 7212)
	_wood_pergola(k, Vector3(rx_c + 0.15, y_r + 0.18, rz_c + 1.85), 3.6, 2.55, 2.40, true, true)
	_solar_panel(k, Vector3(rx_c + 0.15, y_r + 2.68, rz_c + 1.85), 0.0, 3.3, 2.2, 0.24)
	# 우측 지붕 목재 튜브 난간
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	var rr_pts: Array = _rounded_ring(rx_c, rz_c, rw - 0.18, rd - 0.18, y_r + 0.96, 1.72, 3 if lod == 0 else 2)
	rr_pts.append(rr_pts[0])
	k.tube(rr_pts, 0.045, 5)
	for idx: int in range(0, rr_pts.size() - 1, 2):
		var p: Vector3 = rr_pts[idx]
		k.box(Vector3(0.08, 0.84, 0.08), Vector3(p.x, y_r + 0.54, p.z), 0.0)

	# (B) 좌측 2층 원형 지붕 허브 텃밭 + 원형 목재 난간 + 빗물 통 + 태양광(간섭 없이 배치)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.cyl(3.05, 0.14, Vector3(lx, y_l + 0.14, lz), "y", seg_o)
	_garden_bed(k, Vector3(lx - 0.65, y_l + 0.18, lz - 0.95), 0.18, 2.0, 1.10, 0.48, 7215)
	_garden_bed(k, Vector3(lx + 0.55, y_l + 0.18, lz + 0.85), -0.15, 2.0, 1.10, 0.48, 7216)
	# 2층 원형 튜브 목재 난간
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	var cr_pts: Array = []
	var cseg: int = 16 if lod == 0 else 8
	for i: int in range(cseg + 1):
		var a: float = TAU * float(i) / float(cseg)
		cr_pts.append(Vector3(lx + cos(a) * 3.22, y_l + 0.94, lz + sin(a) * 3.12))
	k.tube(cr_pts, 0.045, 5)
	for i: int in range(0, cseg, 2):
		var p: Vector3 = cr_pts[i]
		k.box(Vector3(0.08, 0.84, 0.08), Vector3(p.x, y_l + 0.52, p.z), 0.0)
	if lod == 0:
		# 2층 옥상 작은 태양광 패널(좌측 뒤 여유 공간) + 목재 빗물 통
		_solar_panel(k, Vector3(lx - 1.35, y_l + 0.18, lz + 1.15), 0.0, 1.45, 1.05, 0.25)
		k.paint(TIMBER_DARK, 0.76, 0.0, 0.20)
		k.cyl(0.38, 1.05, Vector3(lx + 1.65, y_l + 0.70, lz - 0.95), "y", 10)

	# 6) 마당 낮은 황토 담장(좌·우·뒤), 조경수 2그루, 벤치, 연못가 관목, 볼라드등
	k.paint(CLAY_SAND, 0.84, 0.0, 0.22)
	k.box(Vector3(0.32, 0.86, 11.4), Vector3(-6.85, base_y + 0.43, 1.0), 0.0)
	k.box(Vector3(0.32, 0.86, 11.4), Vector3(6.85, base_y + 0.43, 1.0), 0.0)
	k.box(Vector3(13.9, 0.86, 0.32), Vector3(0.0, base_y + 0.43, 6.75), 0.0)
	B.tree_organic(k, Vector3(4.9, base_y + 0.06, -5.0), 5.4, 1.75, 7221, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(-5.1, base_y + 0.06, 5.1), 5.0, 1.65, 7222, LEAF_MID, LEAF_BRIGHT)
	if lod == 0:
		B.bush(k, Vector3(-5.4, base_y + 0.06, -3.4), 0.65, 7223, LEAF_BRIGHT)
		B.bush(k, Vector3(-1.9, base_y + 0.06, -5.6), 0.56, 7224, LEAF_MID)
		B.bench_unit(k, Vector3(2.5, base_y + 0.06, -5.7), 0.0)
		for bx: float in [-1.45, 1.45]:
			k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
			k.cyl(0.08, 0.66, Vector3(bx, base_y + 0.33, -6.1), "y", 8)
			k.glow(LIGHT_WARM, 0.68, true)
			k.cyl(0.075, 0.14, Vector3(bx, base_y + 0.60, -6.1), "y", 8)
	return k


# ==============================================================================
# 3. b2035_slab_a: 층마다 숲이 있는 아파트 (14층, 수직 숲 캔틸레버 발코니 + 8층 공중 정원)
#    터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~50.5m
# ==============================================================================
static func _b2035_slab_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var lob_h: float = 4.40
	var f_h: float = 3.12
	var low_fl: int = 6       # 2~7층
	var mid_h: float = 4.20   # 8층 공중 공유 숲 라운지 노치
	var high_fl: int = 6      # 9~14층 (총 14층!)
	var y_low: float = base_y + lob_h
	var y_mid: float = y_low + float(low_fl) * f_h           # 23.28m
	var y_high: float = y_mid + mid_h                        # 27.48m
	var top_y: float = y_high + float(high_fl) * f_h         # 46.20m
	var bw: float = 10.6
	var bd: float = 9.4
	var cz: float = 0.35

	# 1) 생태 공원 기단 + 전면 보도블록 광장
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
	k.box(Vector3(11.6, 0.08, 4.4), Vector3(0.0, base_y + 0.04, -4.6), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(PLASTER_CREAM, 0.72, 0.0, 0.18)
		k.box(Vector3(bw, y_mid - base_y, bd), Vector3(0.0, (base_y + y_mid) * 0.5, cz), 0.0)
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.18)
		k.box(Vector3(bw - 1.4, mid_h, bd - 1.4), Vector3(0.0, y_mid + mid_h * 0.5, cz), 0.0)
		k.paint(PLASTER_CREAM, 0.72, 0.0, 0.18)
		k.box(Vector3(bw, top_y - y_high, bd), Vector3(0.0, (y_high + top_y) * 0.5, cz), 0.0)
		# 수직 숲 녹지 발코니 실루엣 띠 + 야간 점등 창 띠
		for band: int in range(5):
			var by: float = y_low + 1.8 + float(band) * 8.2
			var sx: float = -2.2 if band % 2 == 0 else 2.2
			k.paint(LEAF_MID if band % 2 == 0 else LEAF_BRIGHT, 0.90, 0.0, 0.14)
			k.box(Vector3(6.2, 1.35, 1.65), Vector3(sx, by, cz - bd * 0.5 - 0.75), 0.0)
			k.box(Vector3(6.2, 1.35, 1.65), Vector3(-sx, by, cz + bd * 0.5 + 0.75), 0.0)
			B.set_glass(k, band % 2 == 0, 3, 0.28)
			k.box(Vector3(bw * 0.86, 2.0, bd + 0.08), Vector3(0.0, by + 2.2, cz), 0.0)
		# 옥상 녹지 + 파고라 + 기계실
		k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
		k.box(Vector3(bw, 0.45, bd), Vector3(0.0, top_y + 0.22, cz), 0.0)
		_wood_pergola(k, Vector3(-2.0, top_y + 0.2, cz - 1.2), 4.6, 3.6, 2.8, false, false)
		k.paint(PLASTER_CREAM, 0.72, 0.0, 0.18)
		k.box(Vector3(3.6, 2.6, 3.2), Vector3(2.4, top_y + 1.5, cz + 1.8), 0.0)
		return k

	# 2) 1층 주민 공유 온실 로비 + 집성목 열주 + 목재 캐노피 + 마당 조경수
	B.modern_lobby(k, 0.0, cz, bw + 0.8, bd + 0.6, lob_h, TIMBER_CLT, TIMBER_CLT, 3, 2.1)
	if lod == 0:
		# 전면 입구 양옆 목재 화단 & 자전거 거치대
		for sx: float in [-4.8, 4.8]:
			k.paint(CLAY_WARM, 0.80, 0.0, 0.18)
			k.box(Vector3(2.6, 0.56, 1.15), Vector3(sx, base_y + 0.32, -5.6), 0.0)
			B.bush(k, Vector3(sx, base_y + 0.62, -5.6), 0.62, 7301 + int(sx), LEAF_BRIGHT)
		B.bench_unit(k, Vector3(-3.4, base_y + 0.08, -6.3), 0.0)
		B.bench_unit(k, Vector3(3.4, base_y + 0.08, -6.3), 0.0)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.8), 5.2, 1.70, 7305, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, 5.4), 5.0, 1.65, 7306, LEAF_MID, LEAF_BRIGHT)

	# 3) 하부 6층(2~7층) + 8층 공중 숲 라운지 노치 + 상부 6층(9~14층)
	B.curtain_wall_block(k, Vector2(0.0, cz), bw, bd, y_low, low_fl, f_h, 4, 4, TIMBER_CLT, PLASTER_CREAM, 3, 7310, {
		"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.66, "lit_ratio": 0.44, "metal": 0.06
	})
	# 8층 공중 공유 숲 라운지 노치 (오목 유리 코어 + 목재 기둥 + 4면 개방 하늘 정원 나무!)
	k.paint(PLASTER_CREAM, 0.72, 0.0, 0.16)
	k.box(Vector3(bw + 0.28, 0.36, bd + 0.28), Vector3(0.0, y_mid + 0.18, cz), 0.0)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(bw - 0.1, 0.10, bd - 0.1), Vector3(0.0, y_mid + 0.40, cz), 0.0)
	B.set_glass(k, true, 3, 0.34)
	k.box(Vector3(bw - 3.0, mid_h - 0.56, bd - 3.0), Vector3(0.0, y_mid + mid_h * 0.5, cz), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.54, mid_h, 0.54), Vector3(sx * (bw * 0.5 - 0.35), y_mid + mid_h * 0.5, cz + sz * (bd * 0.5 - 0.35)), 0.0)
	if lod < 2:
		for sx: float in [-3.4, 3.4]:
			_balcony_tree(k, Vector3(sx, y_mid + 0.42, cz - bd * 0.5 + 0.65), 3.1, 1.05, 7320 + int(sx))
			_balcony_tree(k, Vector3(sx, y_mid + 0.42, cz + bd * 0.5 - 0.65), 2.9, 0.98, 7325 + int(sx))
		if lod == 0:
			k.glow(LIGHT_WARM, 0.48, true)
			k.box(Vector3(bw - 0.6, 0.08, bd - 0.6), Vector3(0.0, y_mid + mid_h - 0.12, cz), 0.0)
	# 상부 6층 (9~14층)
	B.curtain_wall_block(k, Vector2(0.0, cz), bw, bd, y_high, high_fl, f_h, 4, 4, TIMBER_CLT, PLASTER_CREAM, 3, 7330, {
		"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.66, "lit_ratio": 0.46, "metal": 0.06
	})

	# 4) 핵심 상징: 매 층 4면을 감싸며 엇갈려 솟아난 수직 숲 캔틸레버 발코니 & 수목!
	var f_front: float = cz - bd * 0.5
	var f_back: float = cz + bd * 0.5
	var all_ys: Array = []
	for f: int in range(low_fl):
		all_ys.append(y_low + float(f) * f_h)
	for f: int in range(high_fl):
		all_ys.append(y_high + float(f) * f_h)

	var f_step: int = 1 if lod == 0 else 3
	for idx: int in range(0, all_ys.size(), f_step):
		var fy: float = float(all_ys[idx])
		var alt: float = -1.0 if idx % 2 == 0 else 1.0
		var p_col: Color = CLAY_SAND if idx % 2 == 0 else PLASTER_CREAM
		# 전면(-Z) 엇갈린 대형 수직숲 테라스 발코니 (폭 5.6m, 깊이 1.65m)
		_green_balcony(k, Vector3(alt * 1.95, fy, f_front), 0.0, 5.6, 1.65, p_col, 7340 + idx * 3, true, alt)
		# 후면(+Z) 반대쪽 엇갈린 수직숲 발코니
		_green_balcony(k, Vector3(-alt * 1.95, fy, f_back), PI, 5.4, 1.55, p_col, 7360 + idx * 3, true, -alt)
		# 좌·우 측면 번갈아 가며 수직숲 발코니 (4면 모두 푸른 숲!)
		if idx % 2 == 0:
			_green_balcony(k, Vector3(-bw * 0.5, fy, cz - 1.2), PI * 0.5, 4.6, 1.45, p_col, 7380 + idx * 3, true, -1.0)
			_green_balcony(k, Vector3(bw * 0.5, fy, cz + 1.4), -PI * 0.5, 4.2, 1.35, p_col, 7390 + idx * 3, idx % 4 == 0, 1.0)
		else:
			_green_balcony(k, Vector3(bw * 0.5, fy, cz - 1.2), -PI * 0.5, 4.6, 1.45, p_col, 7400 + idx * 3, true, 1.0)
			_green_balcony(k, Vector3(-bw * 0.5, fy, cz + 1.4), PI * 0.5, 4.2, 1.35, p_col, 7410 + idx * 3, idx % 4 == 1, -1.0)

	# 5) 옥상 숲 정원 + 목재 파고라 + 태양광 패널 2열 + 기계실 + 항공장애등
	B.flat_roof_parapet(k, 0.0, cz, bw, bd, top_y, 0.95, PLASTER_CREAM, TIMBER_CLT, LAWN_SUN)
	_wood_pergola(k, Vector3(-1.95, top_y + 0.16, cz - 1.35), 4.8, 3.8, 2.85, true, true)
	_solar_panel(k, Vector3(-1.95, top_y + 3.10, cz - 1.35), 0.0, 4.5, 3.2, 0.20)
	B.rooftop_penthouse(k, Vector3(2.45, top_y + 0.16, cz + 1.95), Vector3(4.2, 2.95, 3.4), PLASTER_CREAM, TIMBER_CLT)
	B.rooftop_hvac(k, Vector3(-2.5, top_y + 0.16, cz + 2.4), 2.2, 1.15, 1.5)
	_garden_bed(k, Vector3(2.6, top_y + 0.16, cz - 2.4), 0.0, 3.0, 1.35, 0.52, 7420)
	B.tree_organic(k, Vector3(-3.6, top_y + 0.16, cz + 0.6), 4.6, 1.55, 7421, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(3.4, top_y + 0.16, cz - 0.8), 4.2, 1.45, 7422, LEAF_MID, LEAF_BRIGHT)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.06, 2.6, Vector3(2.45, top_y + 3.1 + 1.3, cz + 1.95), "y", 6)
		k.glow(Color("#ff3a28"), 0.86, true)
		k.ball(0.22, Vector3(2.45, top_y + 5.75, cz + 1.95), 6)
	return k


# ==============================================================================
# 4. b2035_slab_b: 층마다 숲이 있는 계단식 테라스 아파트 (18층, 3단 스텝백 하늘 숲)
#    터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~62.5m
# ==============================================================================
static func _b2035_slab_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var lob_h: float = 4.50
	var f_h: float = 3.06
	# 1층 로비 + 3단 계단식 주거 17층(6+6+5 = 총 18층!)
	var y1: float = base_y + lob_h                 # 4.66
	var y2: float = y1 + 6.0 * f_h                 # 23.02 (7층 단차 숲 테라스)
	var y3: float = y2 + 6.0 * f_h                 # 41.38 (13층 단차 숲 테라스)
	var top_y: float = y3 + 5.0 * f_h              # 56.68 (18층 옥상 숲 정원)

	# 1) 따뜻한 화강석·잔디 기단
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.92, 0.0, 0.14)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)

	# 3개 단차의 크기와 Z 중심 (위로 갈수록 뒤쪽 +Z로 물러나며 넓은 앞쪽 숲 테라스가 열림!)
	var tiers: Array = [
		[6, 11.4, 11.0, 0.35, y1],
		[6, 10.2, 8.6, 1.55, y2],
		[5, 8.8, 6.4, 2.65, y3],
	]

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		for ti: int in range(tiers.size()):
			var fl: int = int(tiers[ti][0])
			var tw: float = float(tiers[ti][1])
			var td: float = float(tiers[ti][2])
			var tz: float = float(tiers[ti][3])
			var ty: float = float(tiers[ti][4])
			var th: float = float(fl) * f_h + (lob_h if ti == 0 else 0.0)
			var y0: float = base_y if ti == 0 else ty
			k.paint(CLAY_SAND if ti % 2 == 0 else PLASTER_CREAM, 0.74, 0.0, 0.18)
			k.box(Vector3(tw, th, td), Vector3(0.0, y0 + th * 0.5, tz), 0.0)
			# 단차 상단 숲 테라스 띠 + 야간 창 띠
			k.paint(LEAF_BRIGHT if ti % 2 == 0 else LEAF_MID, 0.90, 0.0, 0.14)
			k.box(Vector3(tw + 0.6, 1.15, td + 0.6), Vector3(0.0, y0 + th + 0.45, tz), 0.0)
			B.set_glass(k, ti != 1, 3, 0.28)
			k.box(Vector3(tw * 0.84, 2.2, td + 0.08), Vector3(0.0, y0 + th * 0.48, tz), 0.0)
		# 옥상 크라운 프레임
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
		k.box(Vector3(9.2, 2.4, 6.8), Vector3(0.0, top_y + 1.4, 2.65), 0.0)
		return k

	# 2) 1층 목재 콜로네이드 아케이드 & 유리 로비
	B.modern_lobby(k, 0.0, 0.35, 11.8, 11.4, lob_h, TIMBER_CLT, TIMBER_LIGHT, 3, 1.8)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.8), 5.0, 1.65, 7501, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, -5.8), 4.6, 1.55, 7502, LEAF_MID, LEAF_BRIGHT)

	# 3) 3단 계단식 주거 매스 + 단차 공중 숲 테라스 + 층별 코너 녹지 발코니
	for ti: int in range(tiers.size()):
		var fl: int = int(tiers[ti][0])
		var tw: float = float(tiers[ti][1])
		var td: float = float(tiers[ti][2])
		var tz: float = float(tiers[ti][3])
		var ty: float = float(tiers[ti][4])
		var th: float = float(fl) * f_h
		var sp_col: Color = CLAY_SAND if ti == 0 else (PLASTER_CREAM if ti == 1 else CLAY_WARM)
		B.curtain_wall_block(k, Vector2(0.0, tz), tw, td, ty, fl, f_h, 4, maxi(3, int(td / 2.6)), TIMBER_CLT, sp_col, 3, 7510 + ti * 13, {
			"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.68, "lit_ratio": 0.44, "metal": 0.06
		})
		# 층별 엇갈린 수직 숲 발코니 (앞·뒤·좌·우 4면!)
		var step_f: int = 1 if lod == 0 else 3
		for f: int in range(0, fl, step_f):
			var fy: float = ty + float(f) * f_h
			var alt: float = -1.0 if (f + ti) % 2 == 0 else 1.0
			var bw_f: float = tw * 0.50
			_green_balcony(k, Vector3(alt * (tw * 0.22), fy, tz - td * 0.5), 0.0, bw_f, 1.50, sp_col, 7520 + ti * 30 + f * 3, true, alt)
			_green_balcony(k, Vector3(-alt * (tw * 0.20), fy, tz + td * 0.5), PI, bw_f * 0.92, 1.40, sp_col, 7540 + ti * 30 + f * 3, f % 2 == 0, -alt)
			# 측면 발코니 (교차 배치)
			var side_x: float = (-tw * 0.5) if (f + ti) % 2 == 0 else (tw * 0.5)
			var side_rot: float = (PI * 0.5) if side_x < 0.0 else (-PI * 0.5)
			_green_balcony(k, Vector3(side_x, fy, tz), side_rot, td * 0.54, 1.35, sp_col, 7560 + ti * 30 + f * 3, true, alt)

		# 단차 상단 옥상 숲 테라스 (7층, 13층, 18층 옥상 모두 녹지 정원으로!)
		var roof_y: float = ty + th
		B.flat_roof_parapet(k, 0.0, tz, tw, td, roof_y, 0.90, sp_col, TIMBER_CLT, LAWN_SUN)
		if ti < 2:
			# 앞쪽 열린 테라스 데크 위 큰 하늘 정원 나무 2그루 + 관목 + 목재 벤치
			var front_edge: float = tz - td * 0.5 + 1.15
			_balcony_tree(k, Vector3(-tw * 0.30, roof_y + 0.16, front_edge), 3.9, 1.30, 7580 + ti * 5)
			_balcony_tree(k, Vector3(tw * 0.30, roof_y + 0.16, front_edge), 3.6, 1.22, 7582 + ti * 5)
			if lod == 0:
				B.bush(k, Vector3(0.0, roof_y + 0.16, front_edge), 0.72, 7584 + ti, LEAF_BRIGHT)
				B.bench_unit(k, Vector3(0.0, roof_y + 0.16, front_edge + 0.85), 0.0)

	# 4) 18층 최상단 목재 포털 크라운 + 옥상 정원 + 태양광 + 기계실 + 항공등
	var tw3: float = 8.8
	var td3: float = 6.4
	var tz3: float = 2.65
	var cr_h: float = 3.25
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	# 4모서리 튼튼한 집성목 기둥 + 상부 목재 크라운 프레임(LOD 0/1 모두 떠 있지 않게 지지!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.46, cr_h, 0.46), Vector3(sx * (tw3 * 0.5 - 0.25), top_y + cr_h * 0.5, tz3 + sz * (td3 * 0.5 - 0.25)), 0.0)
	k.box(Vector3(tw3 + 0.25, 0.38, 0.42), Vector3(0.0, top_y + cr_h, tz3 - td3 * 0.5 + 0.22), 0.0)
	k.box(Vector3(tw3 + 0.25, 0.38, 0.42), Vector3(0.0, top_y + cr_h, tz3 + td3 * 0.5 - 0.22), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.42, 0.38, td3 + 0.20), Vector3(sx * (tw3 * 0.5 - 0.22), top_y + cr_h, tz3), 0.0)
	if lod == 0:
		# 크라운 상단 목재 루버 서까래 + 야간 따뜻한 간접 조명 띠
		k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
		for ix: int in range(-3, 4):
			k.box(Vector3(0.14, 0.24, td3 + 0.10), Vector3(float(ix) * 1.25, top_y + cr_h + 0.10, tz3), 0.0)
		k.glow(LIGHT_WARM, 0.48, true)
		k.box(Vector3(tw3 - 0.4, 0.12, 0.12), Vector3(0.0, top_y + cr_h - 0.20, tz3 - td3 * 0.5 + 0.18), 0.0)
		k.box(Vector3(tw3 - 0.4, 0.12, 0.12), Vector3(0.0, top_y + cr_h - 0.20, tz3 + td3 * 0.5 - 0.18), 0.0)
	# 옥상 기계실 + 태양광 어레이 + 옥상 나무 2그루 + 항공장애등
	B.rooftop_penthouse(k, Vector3(1.8, top_y + 0.16, tz3 + 0.8), Vector3(3.6, 2.75, 2.8), PLASTER_CREAM, TIMBER_CLT)
	_solar_panel(k, Vector3(-1.8, top_y + cr_h + 0.22, tz3), 0.0, 4.2, 3.2, 0.20)
	_balcony_tree(k, Vector3(-2.6, top_y + 0.16, tz3 - 1.4), 3.8, 1.25, 7591)
	_balcony_tree(k, Vector3(2.4, top_y + 0.16, tz3 - 1.5), 3.4, 1.15, 7592)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.06, 2.8, Vector3(1.8, top_y + cr_h + 1.4, tz3 + 0.8), "y", 6)
		k.glow(Color("#ff3a28"), 0.86, true)
		k.ball(0.22, Vector3(1.8, top_y + cr_h + 2.85, tz3 + 0.8), 6)
	return k


# ==============================================================================
# 상업 공용 도우미: 2035 따뜻한 목재·도형 간판 및 1층 쇼윈도
# ==============================================================================

# 글자 없는 2035 도형 간판 (따뜻한 나무 테두리 + 은은한 야간 발광 도형 심볼)
static func _future_sign(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, bg_col: Color, accent_col: Color, motif: int = 0) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(TIMBER_DARK, 0.70, 0.0, 0.16)
	k.box(Vector3(w + 0.10, h + 0.10, 0.14), Vector3(0.0, 0.0, -0.07), 0.0)
	k.glow(bg_col, 0.08, true)
	k.box(Vector3(w, h, 0.05), Vector3(0.0, 0.0, -0.14), 0.0)
	if k.lod == 0:
		var zf: float = -0.175
		k.glow(accent_col, 0.34, true)
		if motif % 3 == 0:
			# 잎사귀/태양 원형 심볼 + 가로 막대 2개
			k.cyl(minf(h * 0.32, 0.24), 0.04, Vector3(-w * 0.34, 0.0, zf), "z", 10)
			k.glow(LIGHT_WARM, 0.28, true)
			k.box(Vector3(w * 0.44, h * 0.18, 0.03), Vector3(w * 0.08, h * 0.14, zf), 0.0)
			k.box(Vector3(w * 0.30, h * 0.14, 0.03), Vector3(w * 0.01, -h * 0.16, zf), 0.0)
		elif motif % 3 == 1:
			# 마름모 심볼 + 균형 막대
			var dk: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(-w * 0.32, 0.0, zf))
			var ds: float = minf(h * 0.42, 0.32)
			k.box(Vector3(ds, ds, 0.035), Vector3.ZERO, 0.0)
			k.xf = dk
			k.glow(LIGHT_WARM, 0.28, true)
			k.box(Vector3(w * 0.46, h * 0.20, 0.03), Vector3(w * 0.10, 0.0, zf), 0.0)
		else:
			# 삼연 원형 도형 (농산물/장터 심볼)
			for i: int in range(-1, 2):
				k.cyl(minf(h * 0.26, 0.20), 0.04, Vector3(float(i) * w * 0.24, 0.0, zf), "z", 8)
	k.xf = keep


# 2035 1층 대형 목재·유리 상점 전면 (로컬 -Z 방향 정면, y=0 바닥 기준)
static func _future_storefront(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, door_off: float = 0.0, with_canopy: bool = true) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	# 외곽 목재 프레임
	k.paint(TIMBER_DARK, 0.72, 0.0, 0.16)
	k.box(Vector3(w, 0.18, 0.24), Vector3(0.0, h - 0.09, -0.08), 0.0)
	k.box(Vector3(w, 0.32, 0.24), Vector3(0.0, 0.16, -0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.20, h, 0.24), Vector3(sx * (w * 0.5 - 0.10), h * 0.5, -0.08), 0.0)
	# 대형 통유리 (벽 바깥 밀착 + 따뜻한 실내등)
	B.set_glass(k, true, 3, 0.34)
	k.box(Vector3(w - 0.36, h - 0.48, 0.06), Vector3(0.0, 0.32 + (h - 0.48) * 0.5, -0.09), 0.0)
	# 사람 키 출입문(2.25m) + 세로 창살
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
	k.box(Vector3(1.24, 2.30, 0.14), Vector3(door_off, 1.15, -0.14), 0.0)
	B.set_glass(k, true, 3, 0.36)
	k.box(Vector3(0.96, 1.98, 0.06), Vector3(door_off, 1.14, -0.20), 0.0)
	if k.lod == 0:
		k.brass()
		k.box(Vector3(0.04, 0.36, 0.08), Vector3(door_off + 0.38, 1.08, -0.24), 0.0)
		k.paint(TIMBER_DARK, 0.72, 0.0, 0.14)
		var divs: int = maxi(2, int(w / 1.6))
		for i: int in range(1, divs):
			var mx: float = -w * 0.5 + float(i) * (w / float(divs))
			if absf(mx - door_off) > 0.72:
				k.box(Vector3(0.06, h - 0.48, 0.10), Vector3(mx, 0.32 + (h - 0.48) * 0.5, -0.13), 0.0)
	# 목재 루버 햇빛 차양 캐노피
	if with_canopy:
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
		k.box(Vector3(w - 0.10, 0.12, 1.15), Vector3(0.0, h - 0.16, -0.64), 0.0)
		if k.lod == 0:
			k.glow(LIGHT_WARM, 0.46, true)
			k.box(Vector3(w - 0.60, 0.04, 0.30), Vector3(0.0, h - 0.24, -0.60), 0.0)
	k.xf = keep


# ==============================================================================
# 5. b2035_shop_a: 2035 목조·유리 에코 상가 (3층, 곡선 목재 루버 + 옥상 햇빛 파고라 정원)
#    터: 14.6 x 14.6m (16x16m 안), 앞 -Z, 높이 ~16.2m
# ==============================================================================
static func _b2035_shop_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var g_h: float = 4.25
	var f_h: float = 3.45
	var y_up: float = base_y + g_h             # 4.39
	var roof_y: float = y_up + f_h * 2.0       # 11.29 (3층 + 옥상 카페 정원)
	var bw: float = 12.2
	var bd: float = 10.6
	var cz: float = 0.65
	var f_front: float = cz - bd * 0.5         # -4.65
	var f_back: float = cz + bd * 0.5          # +5.95

	# 1) 밝은 화강석 보도블록 대지 + 전면 야외 목재 카페 데크
	k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(12.8, 0.08, 2.3), Vector3(0.0, base_y + 0.04, -5.85), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		k.paint(PLASTER_CREAM, 0.74, 0.0, 0.18)
		k.box(Vector3(bw, g_h + f_h * 2.0, bd), Vector3(0.0, base_y + (g_h + f_h * 2.0) * 0.5, cz), 0.0)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(bw * 0.88, g_h * 0.76, bd + 0.08), Vector3(0.0, base_y + 1.9, cz), 0.0)
		for f: int in range(2):
			var fy: float = y_up + float(f) * f_h + 1.75
			k.box(Vector3(bw * 0.86, 2.15, bd + 0.08), Vector3(0.0, fy, cz), 0.0)
			k.box(Vector3(bw + 0.08, 2.15, bd * 0.80), Vector3(0.0, fy, cz), 0.0)
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.16)
		k.box(Vector3(5.8, f_h * 2.0, 0.35), Vector3(2.8, y_up + f_h, f_front - 0.20), 0.0)
		k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
		k.box(Vector3(bw, 0.35, bd), Vector3(0.0, roof_y + 0.18, cz), 0.0)
		_wood_pergola(k, Vector3(-2.0, roof_y + 0.2, cz + 0.4), 5.6, 4.4, 2.8, false, false)
		B.tree_organic(k, Vector3(3.6, roof_y + 0.2, cz - 1.8), 4.2, 1.45, 7601, LEAF_BRIGHT, LEAF_MID)
		return k

	# 2) 1층 따뜻한 석회·목재 상가 + 양면 대형 통유리 쇼윈도 + 도형 간판 + 카페 벤치/화단
	k.paint(PLASTER_CREAM, 0.74, 0.0, 0.18)
	k.box(Vector3(bw, g_h, bd), Vector3(0.0, base_y + g_h * 0.5, cz), 0.0)
	_future_storefront(k, Vector3(-3.1, base_y, f_front), 0.0, 5.2, 3.55, 1.0, true)
	_future_storefront(k, Vector3(3.1, base_y, f_front), 0.0, 5.2, 3.55, -1.0, true)
	_future_storefront(k, Vector3(-bw * 0.5, base_y, cz - 1.6), PI * 0.5, 5.0, 3.55, 0.0, true)
	_future_storefront(k, Vector3(bw * 0.5, base_y, cz - 1.6), -PI * 0.5, 5.0, 3.55, 0.0, true)
	# 측면 뒤쪽·후면 창문 및 출입문(4면 마감!)
	_warm_window(k, Vector3(-bw * 0.5, base_y + 2.0, cz + 3.0), PI * 0.5, 2.4, 2.1, true, 0.20, 1, false)
	_warm_window(k, Vector3(bw * 0.5, base_y + 2.0, cz + 3.0), -PI * 0.5, 2.4, 2.1, false, 0.20, 1, false)
	_warm_window(k, Vector3(-2.6, base_y + 2.0, f_back), PI, 2.6, 2.0, true, 0.20, 2, false)
	_warm_window(k, Vector3(1.2, base_y + 2.0, f_back), PI, 2.2, 2.0, false, 0.20, 1, false)
	if lod == 0:
		k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
		k.box(Vector3(1.3, 2.3, 0.16), Vector3(4.2, base_y + 1.15, f_back + 0.05), 0.0)
		B.bench_unit(k, Vector3(-3.4, base_y + 0.08, -6.25), 0.0)
		B.bench_unit(k, Vector3(3.4, base_y + 0.08, -6.25), 0.0)
		for px: float in [-5.8, 0.0, 5.8]:
			k.paint(CLAY_WARM, 0.80, 0.0, 0.18)
			k.box(Vector3(1.35, 0.52, 0.80), Vector3(px, base_y + 0.30, -6.20), 0.0)
			B.bush(k, Vector3(px, base_y + 0.56, -6.20), 0.48, 7610 + int(px), LEAF_BRIGHT)
	_future_sign(k, Vector3(-3.1, base_y + 3.92, f_front), 0.0, 4.2, 0.58, Color("#2c5e4c"), Color("#ffe6a8"), 0)
	_future_sign(k, Vector3(3.1, base_y + 3.92, f_front), 0.0, 4.2, 0.58, CLAY_TERRA, Color("#fff2cc"), 1)

	# 3) 2~3층 넓은 오목 유리 파사드 + 물결치듯 깊이가 변하는 따뜻한 삼나무 수직 루버 + 화단 띠!
	B.facade_block(k, Vector2(0.0, cz), bw, bd, y_up, 2, f_h, 4, 3, PLASTER_CREAM, 0.74, 0.16, TIMBER_DARK, 7620, {
		"recess": 0.26, "pier_w": 0.46, "corner_w": 0.68, "sill_h": 0.48, "head_h": 0.36,
		"max_win_w": 2.40, "lit_ratio": 0.62, "glass_style": 3, "office_mode": true,
		"mullions": true, "sills": true, "headers": true,
		"spandrel_col": TIMBER_CLT, "spandrel_proj": 0.10
	})
	# 전면·측면 유기적 곡선 깊이 삼나무 핀 루버 (2층 우측·3층 좌측 교차 배치로 큰 유리와 나무가 50:50 조화!)
	var step_l: float = 0.34 if lod == 0 else 0.78
	k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
	for f: int in range(2):
		var fy: float = y_up + float(f) * f_h
		var lx0: float = 0.25 if f == 0 else -5.55
		var lx1: float = 5.55 if f == 0 else -0.25
		var x: float = lx0
		while x <= lx1 + 0.01:
			var t: float = (x - lx0) / maxf(0.1, lx1 - lx0)
			var wave_d: float = 0.20 + 0.26 * sin(t * PI)
			k.box(Vector3(0.08, f_h - 0.36, wave_d), Vector3(x, fy + f_h * 0.5, f_front - wave_d * 0.5 - 0.04), 0.0)
			x += step_l
	# 2·3층 전면 녹지 화단 발코니 (루버 반대쪽 열린 유리창 앞에 배치!)
	_green_balcony(k, Vector3(-2.8, y_up, f_front), 0.0, 4.8, 1.15, CLAY_SAND, 7625, false, 0.0)
	_green_balcony(k, Vector3(2.8, y_up + f_h, f_front), 0.0, 4.8, 1.15, CLAY_SAND, 7626, false, 0.0)

	# 4) 옥상 햇빛 파고라 카페 정원 (유리 난간 + 목재 데크 + 잔디 + 대형 목재 파고라 + 태양광 + 나무 2그루)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(bw - 0.2, 0.22, bd - 0.2), Vector3(0.0, roof_y + 0.11, cz), 0.0)
	k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
	k.box(Vector3(bw - 1.2, 0.26, 4.6), Vector3(0.0, roof_y + 0.13, f_front + 2.8), 0.0)
	# 옥상 강화유리 난간 + 집성목 핸드레일
	k.paint(Color("#4c7482"), 0.08, 0.32, 0.0)
	k.box(Vector3(bw - 0.16, 1.02, 0.05), Vector3(0.0, roof_y + 0.72, f_front + 0.08), 0.0)
	k.box(Vector3(bw - 0.16, 1.02, 0.05), Vector3(0.0, roof_y + 0.72, f_back - 0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 1.02, bd - 0.20), Vector3(sx * (bw * 0.5 - 0.08), roof_y + 0.72, cz), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(bw, 0.08, 0.10), Vector3(0.0, roof_y + 1.25, f_front + 0.08), 0.0)
	k.box(Vector3(bw, 0.08, 0.10), Vector3(0.0, roof_y + 1.25, f_back - 0.08), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.10, 0.08, bd), Vector3(sx * (bw * 0.5 - 0.08), roof_y + 1.25, cz), 0.0)
	# 옥상 파고라 + 태양광 + 계단실 + 공조기 + 나무 2그루 + 텃밭
	_wood_pergola(k, Vector3(-2.1, roof_y + 0.22, cz + 0.6), 5.6, 4.6, 2.85, true, true)
	_solar_panel(k, Vector3(-2.1, roof_y + 3.16, cz + 0.6), 0.0, 5.1, 3.8, 0.20)
	B.rooftop_penthouse(k, Vector3(3.6, roof_y + 0.22, cz + 2.6), Vector3(3.4, 2.75, 3.0), PLASTER_CREAM, TIMBER_CLT)
	B.rooftop_hvac(k, Vector3(3.6, roof_y + 0.22, cz - 0.3), 2.0, 1.05, 1.4)
	_garden_bed(k, Vector3(0.2, roof_y + 0.22, f_front + 1.35), 0.0, 3.6, 1.15, 0.48, 7630)
	B.tree_organic(k, Vector3(-4.0, roof_y + 0.22, f_front + 1.8), 4.2, 1.45, 7631, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(3.9, roof_y + 0.22, f_front + 1.8), 3.9, 1.35, 7632, LEAF_MID, LEAF_BRIGHT)
	return k


# ==============================================================================
# 6. b2035_shop_b: 2035 둥근 테라코타·목재 아트리움 상가 (4층, 계단식 오픈 테라스 + 채광 천창)
#    터: 14.6 x 14.6m (16x16m 안), 앞 -Z, 높이 ~19.0m
# ==============================================================================
static func _b2035_shop_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.14
	var f1_h: float = 4.20
	var f2_h: float = 3.50
	var f3_h: float = 3.45
	var f4_h: float = 3.45
	var y2: float = base_y + f1_h              # 4.34
	var y3: float = y2 + f2_h                  # 7.84
	var roof_y: float = y3 + f3_h + f4_h       # 14.74

	# 1) 따뜻한 화강석 광장 바닥
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.6, base_y, 14.6), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
	k.box(Vector3(13.6, 0.06, 13.6), Vector3(0.0, base_y + 0.03, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		_printed_clay_body(k, 0.0, 0.2, 12.6, 11.4, base_y, f1_h + f2_h, 1.8, CLAY_TERRA, 0.01)
		_printed_clay_body(k, 0.0, 1.35, 11.4, 8.8, y3, f3_h + f4_h, 1.6, CLAY_SAND, 0.01)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(10.0, 2.8, 11.5), Vector3(0.0, base_y + 2.0, 0.2), 0.0)
		k.box(Vector3(9.2, 2.2, 8.9), Vector3(0.0, y3 + 3.2, 1.35), 0.0)
		# 옥상 유리 아치 아트리움 천창
		B.set_glass(k, true, 3, 0.32)
		var ap2: Array = MeshKit.arch_profile(5.4, roof_y, roof_y + 0.8, roof_y + 2.4, 5)
		k.extrude(ap2, -1.6, 4.2, 0.5)
		k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
		k.box(Vector3(10.4, 0.32, 2.4), Vector3(0.0, y3 + 0.16, -4.1), 0.0)
		return k

	# 2) 1~2층 넓은 둥근 테라코타 포디엄 (w=12.6, d=11.4, cz=0.2)
	var pw: float = 12.6
	var pd: float = 11.4
	var pcz: float = 0.20
	var p_front: float = pcz - pd * 0.5        # -5.50
	var p_back: float = pcz + pd * 0.5         # +5.90
	var pc_b: int = 4 if lod == 0 else 2
	# 1층 테라코타 아케이드 몸체 + 전면·측면 통유리 쇼윈도
	k.paint(CLAY_TERRA, 0.78, 0.0, 0.18)
	var p1_0: Array = _rounded_ring(0.0, pcz, pw, pd, base_y, 1.85, pc_b)
	var p1_1: Array = _rounded_ring(0.0, pcz, pw, pd, y2, 1.85, pc_b)
	k.loft([p1_0, p1_1], true, true, true, 0.5)
	_future_storefront(k, Vector3(-2.35, base_y, p_front), 0.0, 4.4, 3.55, 0.8, true)
	_future_storefront(k, Vector3(2.35, base_y, p_front), 0.0, 4.4, 3.55, -0.8, true)
	_future_storefront(k, Vector3(-pw * 0.5, base_y, pcz - 1.2), PI * 0.5, 4.8, 3.55, 0.0, false)
	_future_storefront(k, Vector3(pw * 0.5, base_y, pcz - 1.2), -PI * 0.5, 4.8, 3.55, 0.0, false)
	_warm_window(k, Vector3(-pw * 0.5, base_y + 2.0, pcz + 2.6), PI * 0.5, 2.2, 2.0, true, 0.20, 1, false)
	_warm_window(k, Vector3(pw * 0.5, base_y + 2.0, pcz + 2.6), -PI * 0.5, 2.2, 2.0, false, 0.20, 1, false)
	_warm_window(k, Vector3(-2.2, base_y + 2.0, p_back), PI, 2.6, 2.0, true, 0.20, 2, false)
	_warm_window(k, Vector3(2.2, base_y + 2.0, p_back), PI, 2.6, 2.0, false, 0.20, 2, false)
	_future_sign(k, Vector3(0.0, base_y + 3.92, p_front), 0.0, 5.2, 0.58, TIMBER_DARK, Color("#ffe29a"), 2)

	# 2층 둥근 황토 몸체 + 4면 오목 큰 창 + 목재 수평 처마 띠
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, pcz, pw + 0.4, pd + 0.4, y2 - 0.12, 1.95, pc_b), _rounded_ring(0.0, pcz, pw + 0.4, pd + 0.4, y2 + 0.14, 1.95, pc_b)], true, true, true, 0.45)
	k.paint(CLAY_WARM, 0.78, 0.0, 0.18)
	k.loft([_rounded_ring(0.0, pcz, pw - 0.2, pd - 0.2, y2 + 0.12, 1.80, pc_b), _rounded_ring(0.0, pcz, pw - 0.2, pd - 0.2, y3, 1.80, pc_b)], true, true, true, 0.5)
	if lod == 0:
		for sx: float in [-2.6, 0.0, 2.6]:
			_warm_window(k, Vector3(sx, y2 + 1.85, p_front + 0.10), 0.0, 2.05, 2.20, sx <= 0.5, 0.22, 1, true)
			_warm_window(k, Vector3(sx, y2 + 1.85, p_back - 0.10), PI, 2.05, 2.10, sx >= -0.5, 0.22, 1, false)
		for sz: float in [-2.1, 0.4, 2.9]:
			_warm_window(k, Vector3(-pw * 0.5 + 0.10, y2 + 1.85, sz), PI * 0.5, 1.95, 2.15, sz < 1.0, 0.22, 1, true)
			_warm_window(k, Vector3(pw * 0.5 - 0.10, y2 + 1.85, sz), -PI * 0.5, 1.95, 2.15, sz > -1.0, 0.22, 1, true)
	else:
		# LOD 1 경량 창 띠 (25% 이하 예산 엄수)
		B.set_glass(k, true, 3, 0.28)
		k.box(Vector3(7.6, 2.1, pd - 0.08), Vector3(0.0, y2 + 1.85, pcz), 0.0)
		k.box(Vector3(pw - 0.08, 2.1, 6.8), Vector3(0.0, y2 + 1.85, pcz), 0.0)

	# 3) 3층 전면 후퇴 오픈 테라스(z = -5.4 ~ -2.8) + 3~4층 둥근 크림·목재 상층부!
	var uw: float = 11.4
	var ud: float = 8.6
	var ucz: float = 1.45
	var u_front: float = ucz - ud * 0.5        # -2.85
	var u_back: float = ucz + ud * 0.5         # +5.75
	# 3층 전면 테라스 목재 데크 + 강화유리 난간 + 화단 + 테라스 나무 2그루
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, pcz, pw + 0.35, pd + 0.35, y3 - 0.12, 1.92, pc_b), _rounded_ring(0.0, pcz, pw + 0.35, pd + 0.35, y3 + 0.16, 1.92, pc_b)], true, true, true, 0.45)
	k.paint(Color("#4c7482"), 0.08, 0.32, 0.0)
	k.box(Vector3(9.4, 0.96, 0.05), Vector3(0.0, y3 + 0.64, p_front + 0.18), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(9.5, 0.08, 0.10), Vector3(0.0, y3 + 1.14, p_front + 0.18), 0.0)
	_garden_bed(k, Vector3(-2.6, y3 + 0.16, p_front + 1.15), 0.0, 2.8, 1.05, 0.48, 7641)
	_garden_bed(k, Vector3(2.6, y3 + 0.16, p_front + 1.15), 0.0, 2.8, 1.05, 0.48, 7642)
	_balcony_tree(k, Vector3(-4.4, y3 + 0.16, p_front + 1.45), 3.2, 1.05, 7643)
	_balcony_tree(k, Vector3(4.4, y3 + 0.16, p_front + 1.45), 3.0, 1.00, 7644)
	if lod == 0:
		B.bench_unit(k, Vector3(0.0, y3 + 0.16, p_front + 1.45), 0.0)
		B.bench_unit(k, Vector3(-3.8, base_y + 0.06, -6.25), 0.0)
		B.bench_unit(k, Vector3(3.8, base_y + 0.06, -6.25), 0.0)
	_future_sign(k, Vector3(0.0, y3 + 0.02, p_front - 0.14), 0.0, 4.4, 0.48, Color("#2c5e4c"), Color("#ffe6a8"), 0)

	# 3~4층 둥근 상층부 몸체 + 4면 오목 창 + 목재 루버
	k.paint(CLAY_SAND, 0.76, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, ucz, uw, ud, y3 + 0.14, 1.65, pc_b), _rounded_ring(0.0, ucz, uw, ud, roof_y, 1.65, pc_b)], true, true, true, 0.5)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, ucz, uw + 0.35, ud + 0.35, y3 + f3_h - 0.12, 1.72, pc_b), _rounded_ring(0.0, ucz, uw + 0.35, ud + 0.35, y3 + f3_h + 0.12, 1.72, pc_b)], true, true, true, 0.45)
	if lod == 0:
		for f: int in range(2):
			var wy: float = y3 + 1.80 + float(f) * f3_h
			for sx: float in [-2.7, 0.0, 2.7]:
				_warm_window(k, Vector3(sx, wy, u_front), 0.0, 1.95, 2.05, (f + int(sx)) % 2 == 0, 0.22, 1, true)
				_warm_window(k, Vector3(sx, wy, u_back), PI, 1.95, 2.00, (f + int(sx)) % 2 != 0, 0.22, 1, false)
			for sz: float in [-0.6, 2.5]:
				_warm_window(k, Vector3(-uw * 0.5, wy, sz), PI * 0.5, 2.10, 2.05, f == 0, 0.22, 1, true)
				_warm_window(k, Vector3(uw * 0.5, wy, sz), -PI * 0.5, 2.10, 2.05, f == 1, 0.22, 1, true)
	else:
		for f: int in range(2):
			var wy: float = y3 + 1.80 + float(f) * f3_h
			B.set_glass(k, f == 0, 3, 0.28)
			k.box(Vector3(7.4, 2.0, ud + 0.08), Vector3(0.0, wy, ucz), 0.0)
			k.box(Vector3(uw + 0.08, 2.0, 5.2), Vector3(0.0, wy, ucz), 0.0)

	# 4) 옥상 중앙 목재·유리 아치 아트리움 채광 천창 + 옥상 정원 + 태양광 + 공조기
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, ucz, uw + 0.45, ud + 0.45, roof_y - 0.12, 1.75, pc_b), _rounded_ring(0.0, ucz, uw + 0.50, ud + 0.50, roof_y + 0.20, 1.78, pc_b)], true, true, true, 0.45)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(uw - 1.4, 0.14, ud - 1.4), Vector3(0.0, roof_y + 0.22, ucz), 0.0)
	# 중앙 유리 아치 아트리움 (밤에 따뜻하게 빛나는 유리 채광 지붕!)
	B.set_glass(k, true, 3, 0.34)
	var atr_p: Array = MeshKit.arch_profile(5.2, roof_y + 0.20, roof_y + 0.85, roof_y + 2.65, 10 if lod == 0 else 5)
	k.extrude(atr_p, ucz - 2.6, ucz + 2.6, 0.5)
	if lod == 0:
		# 아트리움 외부 목재 아치 리브 5개
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
		var rib_p: Array = MeshKit.arch_profile(5.45, roof_y + 0.20, roof_y + 0.90, roof_y + 2.78, 10)
		for iz: int in range(-2, 3):
			var rz: float = ucz + float(iz) * 1.25
			k.extrude(rib_p, rz - 0.07, rz + 0.07, 0.4)
	_solar_panel(k, Vector3(-3.6, roof_y + 0.26, ucz + 0.6), 0.0, 2.2, 3.6, 0.24)
	B.rooftop_hvac(k, Vector3(3.6, roof_y + 0.26, ucz + 1.4), 1.9, 1.05, 1.4)
	_balcony_tree(k, Vector3(3.6, roof_y + 0.26, ucz - 1.8), 3.4, 1.15, 7649)
	return k


# ==============================================================================
# 7. b2035_market_a: 2035 그물 지붕 장터 (유기적 목재 그리드셸 지붕 + 노점 6개 + 광장 나무)
#    터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~11.8m
# ==============================================================================
static func _market_roof_y(x: float, z: float) -> float:
	# 사방 처마는 낮고 중앙과 대각선이 우아하게 솟아오르는 유기적 물결 그물 지붕 높이 함수
	var r2: float = (x * x + z * z) / 56.0
	var dome: float = maxf(0.0, 1.0 - r2 * 0.58) * 3.1
	var wave: float = 0.65 * cos(x * 0.48) * cos(z * 0.48)
	return 5.45 + dome + wave


static func _b2035_market_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16

	# 1) 2색 따뜻한 화강석·목재 장터 광장 바닥
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
	k.box(Vector3(13.8, 0.06, 13.8), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	# 중앙 십자 목재 보행로
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(3.2, 0.08, 14.0), Vector3(0.0, base_y + 0.04, 0.0), 0.0)
	k.box(Vector3(14.0, 0.08, 3.2), Vector3(0.0, base_y + 0.04, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		# 4모서리 V-기둥 + 곡면 그물 지붕 쉘 + 노점 덩어리
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.18)
		for sx: float in [-5.2, 5.2]:
			for sz: float in [-5.2, 5.2]:
				k.cyl(0.24, 5.8, Vector3(sx, base_y + 2.9, sz), "y", 5)
		# 5x5 물결 지붕 판
		var g2: int = 4
		var r2: Array = []
		for iz: int in range(g2 + 1):
			var row: Array = []
			var pz: float = -6.6 + float(iz) * (13.2 / float(g2))
			for ix: int in range(g2 + 1):
				var px: float = -6.6 + float(ix) * (13.2 / float(g2))
				row.append(Vector3(px, _market_roof_y(px, pz), pz))
			r2.append(row)
		k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.16)
		for iz: int in range(g2):
			for ix: int in range(g2):
				var a: Vector3 = r2[iz][ix]
				var b: Vector3 = r2[iz][ix + 1]
				var c: Vector3 = r2[iz + 1][ix + 1]
				var d: Vector3 = r2[iz + 1][ix]
				k.quad(a, b, c, d)
				k.quad(d, c, b, a)
		# 노점 4덩어리 + 야간 따뜻한 중심 불빛
		for sx: float in [-4.0, 4.0]:
			for sz: float in [-3.4, 3.4]:
				k.paint(CLAY_TERRA if sx < 0 else LEAF_BRIGHT, 0.78, 0.0, 0.16)
				k.box(Vector3(2.8, 1.5, 2.2), Vector3(sx, base_y + 0.8, sz), 0.0)
		k.glow(LIGHT_WARM, 0.55, true)
		k.cyl(1.4, 0.4, Vector3(0.0, 6.2, 0.0), "y", 6)
		return k

	# 2) 핵심 상징 1: V자형 분지 목재 기둥(Tree Columns, 6기) — 그물 지붕을 우아하게 지지!
	var col_bases: Array = [
		Vector2(-5.4, -4.8), Vector2(5.4, -4.8),
		Vector2(-5.4, 0.0), Vector2(5.4, 0.0),
		Vector2(-5.4, 4.8), Vector2(5.4, 4.8)
	]
	for cb: Vector2 in col_bases:
		# 화강석 주춧돌 받침
		k.paint(STONE_DARK, 0.78, 0.0, 0.24)
		k.cyl(0.42, 0.55, Vector3(cb.x, base_y + 0.28, cb.y), "y", 10 if lod == 0 else 6)
		# 밑동 집성목 기둥 -> 중간(y=3.2m)에서 3갈래 나뭇가지처럼 지붕 그물에 접합!
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		var fork_y: float = 3.15
		k.cyl(0.24, fork_y - base_y - 0.35, Vector3(cb.x, base_y + 0.35 + (fork_y - base_y - 0.35) * 0.5, cb.y), "y", 10 if lod == 0 else 6)
		var branches: Array = [
			Vector2(cb.x * 0.72, cb.y),
			Vector2(cb.x, cb.y - 1.45),
			Vector2(cb.x, cb.y + 1.45)
		] if lod == 0 else [Vector2(cb.x * 0.74, cb.y), Vector2(cb.x, cb.y + (1.3 if cb.y <= 0.0 else -1.3))]
		for br: Vector2 in branches:
			var bx: float = clampf(br.x, -6.5, 6.5)
			var bz: float = clampf(br.y, -6.5, 6.5)
			var top_pt := Vector3(bx, _market_roof_y(bx, bz) - 0.04, bz)
			k.tube([Vector3(cb.x, fork_y, cb.y), top_pt], 0.13, 6 if lod == 0 else 4)

	# 3) 핵심 상징 2: 유기적 목재 그물 지붕 (외골격 Timber Gridshell이 스킨 위·아래 모두 선명히 드러남!)
	var g_n: int = 8 if lod == 0 else 4
	var half_span: float = 6.75
	var grid_pts: Array = []
	for iz: int in range(g_n + 1):
		var row: Array = []
		var pz: float = -half_span + float(iz) * (half_span * 2.0 / float(g_n))
		for ix: int in range(g_n + 1):
			var px: float = -half_span + float(ix) * (half_span * 2.0 / float(g_n))
			row.append(Vector3(px, _market_roof_y(px, pz), pz))
		grid_pts.append(row)

	# (A) 채광 유리 막을 먼저 그물 갈비뼈 중앙 높이(y - 0.04)에 깔고, 그 위(+0.06)로 목재 그물망이 입체적으로 솟아오르게!
	for iz: int in range(g_n):
		for ix: int in range(g_n):
			var a: Vector3 = grid_pts[iz][ix] - Vector3(0.0, 0.04, 0.0)
			var b: Vector3 = grid_pts[iz][ix + 1] - Vector3(0.0, 0.04, 0.0)
			var c: Vector3 = grid_pts[iz + 1][ix + 1] - Vector3(0.0, 0.04, 0.0)
			var d: Vector3 = grid_pts[iz + 1][ix] - Vector3(0.0, 0.04, 0.0)
			var is_center: bool = ix >= 1 and ix < g_n - 1 and iz >= 1 and iz < g_n - 1
			if is_center:
				# 중앙 채광 유리 막 (밤에 균일하고 은은한 따뜻한 불빛이 그물 격자 사이로 배어 나옴!)
				B.set_glass(k, true, 3, 0.18)
			else:
				k.paint(PLASTER_CREAM, 0.56, 0.05, 0.10)
			k.quad(a, b, c, d)
			k.quad(d - Vector3(0, 0.05, 0), c - Vector3(0, 0.05, 0), b - Vector3(0, 0.05, 0), a - Vector3(0, 0.05, 0))

	# (B) X방향·Z방향 교차 목재 격자 그물 갈비뼈(스킨 위 +0.06m로 뚜렷이 돌출된 외골격 그물!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
	var rib_r: float = 0.11 if lod == 0 else 0.12
	var t_seg: int = 6 if lod == 0 else 4
	for iz: int in range(g_n + 1):
		var pts_x: Array = []
		for ix: int in range(g_n + 1):
			pts_x.append(grid_pts[iz][ix] + Vector3(0.0, 0.06, 0.0))
		k.tube(pts_x, rib_r if (iz == 0 or iz == g_n) else rib_r * 0.88, t_seg)
	for ix: int in range(g_n + 1):
		var pts_z: Array = []
		for iz: int in range(g_n + 1):
			pts_z.append(grid_pts[iz][ix] + Vector3(0.0, 0.06, 0.0))
		k.tube(pts_z, rib_r if (ix == 0 or ix == g_n) else rib_r * 0.88, t_seg)

	# (C) LOD 0 전용: 전체 칸을 교차하는 대각선 다이아그리드 목재 그물망! (위·옆 어디서 봐도 선명한 그물 지붕!)
	if lod == 0:
		k.paint(TIMBER_DARK, 0.70, 0.0, 0.14)
		for iz: int in range(0, g_n, 2):
			for ix: int in range(0, g_n, 2):
				var off := Vector3(0.0, 0.09, 0.0)
				var p00: Vector3 = grid_pts[iz][ix] + off
				var p11: Vector3 = grid_pts[iz + 1][ix + 1] + off
				var p22: Vector3 = grid_pts[iz + 2][ix + 2] + off
				var p20: Vector3 = grid_pts[iz][ix + 2] + off
				var p02: Vector3 = grid_pts[iz + 2][ix] + off
				k.tube([p00, p11, p22], 0.072, 4)
				k.tube([p20, p11, p02], 0.072, 4)

	# 4) 그물 지붕 아래 활기찬 친환경 장터 노점(Stalls) 4구역 + 중앙 원형 쉼터 화단 & 나무 + 야간 펜던트 등!
	# 중앙 원형 석조 벤치 화단 + 작은 실내 장터 나무
	k.paint(CLAY_SAND, 0.78, 0.0, 0.18)
	k.cyl(1.65, 0.52, Vector3(0.0, base_y + 0.26, 0.0), "y", 16 if lod == 0 else 8)
	k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
	k.cyl(1.75, 0.10, Vector3(0.0, base_y + 0.54, 0.0), "y", 16 if lod == 0 else 8)
	_balcony_tree(k, Vector3(0.0, base_y + 0.56, 0.0), 4.4, 1.45, 7701)

	# 4개 코너 구역 노점 가판대 (과일/채소/꽃/베이커리 — 색색 농산물 상자 + 목재 매대 + 야간 따뜻한 펜던트 등!)
	var stall_pos: Array = [
		[Vector3(-3.3, base_y + 0.06, -3.5), 0.0, CROP_BERRY, CROP_GOLD],
		[Vector3(3.3, base_y + 0.06, -3.5), 0.0, CROP_GREEN, LEAF_BRIGHT],
		[Vector3(-3.3, base_y + 0.06, 3.5), PI, CROP_GOLD, CLAY_TERRA],
		[Vector3(3.3, base_y + 0.06, 3.5), PI, LEAF_BRIGHT, CROP_BERRY],
	]
	for si: int in range(stall_pos.size()):
		var sp: Vector3 = stall_pos[si][0]
		var srot: float = float(stall_pos[si][1])
		var ca: Color = stall_pos[si][2]
		var cb_c: Color = stall_pos[si][3]
		var sk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, srot), sp)
		# 목재 카운터 매대 + 뒤쪽 진열 선반
		k.paint(TIMBER_CLT, 0.72, 0.0, 0.18)
		k.box(Vector3(3.0, 0.96, 1.35), Vector3(0.0, 0.48, 0.0), 0.0)
		k.paint(TIMBER_LIGHT, 0.68, 0.0, 0.14)
		k.box(Vector3(3.15, 0.10, 1.48), Vector3(0.0, 1.00, 0.0), 0.0)
		# 노점 뒤쪽 목재 프레임 & 도형 표지판
		for sx: float in [-1.4, 1.4]:
			k.box(Vector3(0.10, 2.35, 0.10), Vector3(sx, 1.18, 0.55), 0.0)
		k.box(Vector3(3.0, 0.12, 0.12), Vector3(0.0, 2.35, 0.55), 0.0)
		if lod == 0:
			# 경사진 농산물 나무 상자 3개 + 과일/채소 더미
			for ci: int in range(-1, 2):
				var cx_s: float = float(ci) * 0.92
				k.paint(TIMBER_DARK, 0.76, 0.0, 0.20)
				k.box(Vector3(0.76, 0.22, 0.85), Vector3(cx_s, 1.14, -0.05), 0.0)
				k.paint(ca if ci % 2 == 0 else cb_c, 0.82, 0.0, 0.10)
				k.ball(0.28, Vector3(cx_s, 1.32, -0.05), 5, Vector3(1.25, 0.68, 1.25))
			# 노점 위 따뜻한 펜던트 등 2개
			for lx: float in [-0.75, 0.75]:
				k.iron()
				k.cyl(0.02, 0.55, Vector3(lx, 2.65, -0.15), "y", 5)
				k.glow(LIGHT_WARM, 0.72, true)
				k.ball(0.16, Vector3(lx, 2.34, -0.15), 6)
		else:
			k.paint(ca, 0.82, 0.0, 0.12)
			k.box(Vector3(2.6, 0.36, 0.90), Vector3(0.0, 1.22, -0.05), 0.0)
		k.xf = sk
	# 정면(-Z)과 후면(+Z) 입구 지붕 처마에 견고히 매달린 장터 도형 안내 간판 (현수 봉 2개 연결, 떠 있지 않음!)
	for sz_s: float in [-1.0, 1.0]:
		var sign_z: float = sz_s * 6.05
		var sign_y: float = 4.95
		var rot_s: float = 0.0 if sz_s < 0.0 else PI
		_future_sign(k, Vector3(0.0, sign_y, sign_z), rot_s, 3.6, 0.64, Color("#2c5e4c"), Color("#ffe6a8"), 2)
		k.iron()
		for hx: float in [-1.45, 1.45]:
			var roof_h: float = _market_roof_y(hx, sign_z)
			var bar_h: float = maxf(0.4, roof_h - sign_y - 0.30)
			k.cyl(0.045, bar_h, Vector3(hx, sign_y + 0.30 + bar_h * 0.5, sign_z), "y", 5)
	if lod == 0:
		for sx: float in [-5.8, 5.8]:
			B.bush(k, Vector3(sx, base_y + 0.06, -6.2), 0.65, 7720 + int(sx), LEAF_BRIGHT)
			B.bush(k, Vector3(sx, base_y + 0.06, 6.2), 0.65, 7725 + int(sx), LEAF_MID)
		# 그물 지붕 아래 중앙 따뜻한 링 조명 (밤에 그물 지붕 전체를 포근하게 밝힘!)
		k.glow(LIGHT_AMBER, 0.65, true)
		var ring_pts: Array = []
		for i: int in range(13):
			var a: float = TAU * float(i) / 12.0
			ring_pts.append(Vector3(cos(a) * 2.4, 5.45, sin(a) * 2.4))
		k.tube(ring_pts, 0.075, 5)
	return k


# ==============================================================================
# 8. b2035_farm_a: 2035 유리 벽 속 층층이 밭 (높이 40m 수직 스마트 농장 타워)
#    터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~40.5m
# ==============================================================================
static func _b2035_farm_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var lob_h: float = 4.60
	var f_h: float = 3.45
	var n_floors: int = 9       # 2~10층 = 9개 수직 재배층 (4.76 + 31.05 = 35.81m + 4.4m 유리 온실 = ~40.2m!)
	var y_farm: float = base_y + lob_h
	var roof_y: float = y_farm + float(n_floors) * f_h   # 35.81m
	var bw: float = 11.4
	var bd: float = 10.6
	var cz: float = 0.30

	# 1) 따뜻한 화강석·잔디 기단
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하)
	if lod == 2:
		# 유리 코어 + 층층이 초록 밭 띠 + 목재 코너 기둥 + 상부 유리 온실 돔
		B.set_glass(k, false, 3)
		k.box(Vector3(bw, roof_y - base_y, bd), Vector3(0.0, (base_y + roof_y) * 0.5, cz), 0.0)
		for f: int in range(0, n_floors, 2):
			var fy: float = y_farm + float(f) * f_h + 1.4
			k.paint(CROP_GREEN if f % 4 == 0 else LEAF_BRIGHT, 0.90, 0.0, 0.10)
			k.box(Vector3(bw + 0.12, 1.35, bd + 0.12), Vector3(0.0, fy, cz), 0.0)
			k.glow(LIGHT_GROW, 0.32, true)
			k.box(Vector3(bw + 0.14, 0.22, bd + 0.14), Vector3(0.0, fy + 1.05, cz), 0.0)
		k.paint(TIMBER_CLT, 0.70, 0.0, 0.16)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.75, roof_y - base_y, 0.75), Vector3(sx * (bw * 0.5), (base_y + roof_y) * 0.5, cz + sz * (bd * 0.5)), 0.0)
		B.set_glass(k, true, 3, 0.28)
		var dome2: Array = MeshKit.arch_profile(bw - 1.0, roof_y, roof_y + 1.2, roof_y + 4.4, 5)
		k.extrude(dome2, cz - bd * 0.44, cz + bd * 0.44, 0.5)
		return k

	# 2) 1층 농산물 직거래 마켓 & 투명 유리 로비 + 도형 간판 + 조경수
	B.modern_lobby(k, 0.0, cz, bw + 0.6, bd + 0.4, lob_h, TIMBER_CLT, TIMBER_LIGHT, 3, 1.9)
	_future_sign(k, Vector3(0.0, base_y + lob_h - 0.52, cz - bd * 0.5 - 0.24), 0.0, 4.8, 0.60, Color("#295c38"), Color("#c8ff9e"), 2)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.8), 4.8, 1.55, 7801, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, -5.8), 4.4, 1.45, 7802, LEAF_MID, LEAF_BRIGHT)

	# 3) 핵심 상징: 유리 벽 속 층층이 밭 (9개 재배층, 높이 35.8m)
	# 안쪽 중앙 작업·공조 코어 (작게 두어 사방 바깥쪽 재배 선반이 깊고 입체적으로 드러남!)
	k.paint(PLASTER_CREAM, 0.74, 0.0, 0.16)
	k.box(Vector3(4.2, float(n_floors) * f_h, 3.8), Vector3(0.0, y_farm + float(n_floors) * f_h * 0.5, cz), 0.0)

	# 4모서리 굵은 집성목·알루미늄 구조 기둥 + 유리 코너 윙
	var h_farm: float = float(n_floors) * f_h
	var cy_farm: float = y_farm + h_farm * 0.5
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.68, h_farm, 0.68), Vector3(sx * (bw * 0.5 - 0.20), cy_farm, cz + sz * (bd * 0.5 - 0.20)), 0.0)
	# 외곽 수직 투명 유리 멀리온 & 알루미늄 커튼월 기둥 (4면 모두 유리 온실 프레임 느낌!)
	k.paint(ALUM_WARM, 0.34, 0.76, 0.12)
	for ix: int in [-2, -1, 0, 1, 2]:
		var px: float = float(ix) * (bw * 0.19)
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.14, h_farm, 0.22), Vector3(px, cy_farm, cz + sz * (bd * 0.5 + 0.04)), 0.0)
	for iz: int in [-2, -1, 0, 1, 2]:
		var pz: float = cz + float(iz) * (bd * 0.19)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.22, h_farm, 0.14), Vector3(sx * (bw * 0.5 + 0.04), cy_farm, pz), 0.0)

	# 매 층 바닥 슬래브 + 유리 난간 띠 + 안쪽 2단 수경재배 선반 + 풍성한 초록 작물 열 + 은은한 식물 생장등!
	var step_f: int = 1 if lod == 0 else 2
	for f: int in range(n_floors):
		var fy: float = y_farm + float(f) * f_h
		# 층간 화이트/목재 바닥 슬래브
		k.paint(PLASTER_CREAM, 0.72, 0.0, 0.16)
		k.box(Vector3(bw + 0.16, 0.28, bd + 0.16), Vector3(0.0, fy + 0.14, cz), 0.0)
		# 층 하단·상단 청록 유리 커튼월 띠 (유리 벽의 반짝이는 질감을 확실히 전달!)
		B.set_glass(k, false, 3)
		k.box(Vector3(bw + 0.06, 0.62, bd + 0.06), Vector3(0.0, fy + 0.58, cz), 0.0)
		k.box(Vector3(bw + 0.06, 0.34, bd + 0.06), Vector3(0.0, fy + f_h - 0.18, cz), 0.0)
		# 안쪽으로 들어간 층층이 수경재배 밭 선반 (하단 밭 + 상단 밭 2단!)
		if f % step_f != 0 and lod == 1:
			continue
		var tiers_in_floor: Array = [0.68, 1.88] if lod == 0 else [1.15]
		for ti: int in range(tiers_in_floor.size()):
			var ty: float = fy + float(tiers_in_floor[ti])
			# 흰색 수경재배 트레이 링(앞·뒤·좌·우 4면 둘레에 빈틈없이!)
			k.paint(PLASTER_CREAM, 0.55, 0.10, 0.10)
			k.box(Vector3(bw - 1.2, 0.16, 1.45), Vector3(0.0, ty, cz - bd * 0.5 + 1.15), 0.0)
			k.box(Vector3(bw - 1.2, 0.16, 1.45), Vector3(0.0, ty, cz + bd * 0.5 - 1.15), 0.0)
			k.box(Vector3(1.45, 0.16, bd - 2.6), Vector3(-bw * 0.5 + 1.15, ty, cz), 0.0)
			k.box(Vector3(1.45, 0.16, bd - 2.6), Vector3(bw * 0.5 - 1.15, ty, cz), 0.0)
			# 트레이 위 풍성한 초록 작물 이랑 (4면 어디서 봐도 초록 밭이 층층이 보임!)
			var crop_col: Color = CROP_GREEN if (f + ti) % 3 == 0 else (LEAF_BRIGHT if (f + ti) % 3 == 1 else LEAF_MID)
			k.paint(crop_col, 0.90, 0.0, 0.08)
			k.box(Vector3(bw - 1.4, 0.52, 1.22), Vector3(0.0, ty + 0.32, cz - bd * 0.5 + 1.15), 0.0)
			k.box(Vector3(bw - 1.4, 0.52, 1.22), Vector3(0.0, ty + 0.32, cz + bd * 0.5 - 1.15), 0.0)
			k.box(Vector3(1.22, 0.52, bd - 2.8), Vector3(-bw * 0.5 + 1.15, ty + 0.32, cz), 0.0)
			k.box(Vector3(1.22, 0.52, bd - 2.8), Vector3(bw * 0.5 - 1.15, ty + 0.32, cz), 0.0)
			# LOD 0 전용: 트레이 위 둥근 작물 덩어리 + 천장 은은한 생장 LED 바(밤에 유리 타워 속 밭이 환상적으로 빛남!)
			if lod == 0:
				for ci: int in range(-2, 3):
					var cx_p: float = float(ci) * 1.85
					k.paint(LEAF_BRIGHT if (ci + f) % 2 == 0 else CROP_GREEN, 0.90, 0.0, 0.08)
					k.ball(0.36, Vector3(cx_p, ty + 0.58, cz - bd * 0.5 + 1.15), 5, Vector3(1.5, 0.75, 1.1))
					k.ball(0.36, Vector3(cx_p, ty + 0.58, cz + bd * 0.5 - 1.15), 5, Vector3(1.5, 0.75, 1.1))
			# 식물 생장등 LED 스트립 (따뜻한 햇빛색/연분홍, 밤에도 층층이 밭이 또렷이 빛나도록!)
			var led_col: Color = LIGHT_WARM if f % 2 == 0 else LIGHT_GROW
			k.glow(led_col, 0.56, true)
			k.box(Vector3(bw - 1.5, 0.14, 0.22), Vector3(0.0, ty + 0.96, cz - bd * 0.5 + 0.72), 0.0)
			k.box(Vector3(bw - 1.5, 0.14, 0.22), Vector3(0.0, ty + 0.96, cz + bd * 0.5 - 0.72), 0.0)
			k.box(Vector3(0.22, 0.14, bd - 2.6), Vector3(-bw * 0.5 + 0.72, ty + 0.96, cz), 0.0)
			k.box(Vector3(0.22, 0.14, bd - 2.6), Vector3(bw * 0.5 - 0.72, ty + 0.96, cz), 0.0)
	# 중앙 재배 코어 외벽 은은한 야간 반사 빛 (유리 벽 속 층층이 밭이 밤에도 깊이감 있게 보임!)
	k.glow(LIGHT_WARM, 0.22, true)
	k.box(Vector3(4.32, float(n_floors) * f_h - 0.4, 3.92), Vector3(0.0, y_farm + float(n_floors) * f_h * 0.5, cz), 0.0)

	# 우측(+X) 외부 수직 유리 승강기 샤프트 + 구리 양액·빗물 순환 파이프 2줄!
	B.set_glass(k, true, 3, 0.28)
	k.box(Vector3(1.35, h_farm + 2.2, 2.35), Vector3(bw * 0.5 + 0.55, cy_farm + 1.1, cz), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(1.48, 0.32, 2.50), Vector3(bw * 0.5 + 0.55, roof_y + 2.2, cz), 0.0)
	if lod == 0:
		k.copper()
		for dz: float in [-1.55, 1.55]:
			k.cyl(0.13, h_farm, Vector3(bw * 0.5 + 0.35, cy_farm, cz + dz), "y", 8)

	# 4) 옥상 대형 아치형 유리 온실 돔(35.8m -> 40.3m!) + 빗물 탱크 + 태양광 + 항공등
	k.paint(PLASTER_CREAM, 0.72, 0.0, 0.16)
	k.box(Vector3(bw + 0.24, 0.32, bd + 0.24), Vector3(0.0, roof_y + 0.16, cz), 0.0)
	B.set_glass(k, true, 3, 0.30)
	var gh_p: Array = MeshKit.arch_profile(bw - 1.4, roof_y + 0.30, roof_y + 1.35, roof_y + 4.45, 12 if lod == 0 else 6)
	k.extrude(gh_p, cz - bd * 0.42, cz + bd * 0.42, 0.5)
	# 온실 외부 집성목 아치 리브
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
	var gr_p: Array = MeshKit.arch_profile(bw - 1.1, roof_y + 0.30, roof_y + 1.40, roof_y + 4.60, 12 if lod == 0 else 6)
	var n_ribs: int = 5 if lod == 0 else 3
	for ri: int in range(n_ribs):
		var rz: float = cz - bd * 0.40 + float(ri) * (bd * 0.80 / float(n_ribs - 1))
		k.extrude(gr_p, rz - 0.09, rz + 0.09, 0.4)
	# 옥상 좌측 구석 빗물 탱크 + 상단 태양광 + 항공등 (아치 정면과 겹치지 않게 좌측 뒤 배치)
	k.paint(ALUM_WARM, 0.34, 0.78, 0.14)
	k.cyl(0.75, 2.0, Vector3(-4.85, roof_y + 1.3, cz + bd * 0.42), "y", 12 if lod == 0 else 6)
	_solar_panel(k, Vector3(0.0, roof_y + 4.65, cz), 0.0, 4.4, 5.2, 0.16)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.06, 2.0, Vector3(0.0, roof_y + 5.6, cz + 2.4), "y", 6)
		k.glow(Color("#ff3a28"), 0.86, true)
		k.ball(0.20, Vector3(0.0, roof_y + 6.65, cz + 2.4), 6)
	return k


# ==============================================================================
# 9. b2035_tower_a: 가운데가 뚫린 탑 (150m, 거대한 바람길 포털 아치 + 공중 숲 테라스)
#    터: 15.0 x 15.0m (16x16m 안), 앞 -Z, 높이 ~151m
# ==============================================================================
static func _b2035_tower_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.20
	var lob_h: float = 6.20
	var f_h: float = 3.40
	# 하부 12층(6.4 ~ 47.2m), 개구부 양쪽 기둥 17층(47.2 ~ 105.0m, 가운데 4.6m 폭 뻥 뚫림!), 상부 통합 11층(105.0 ~ 142.4m), 옥상 크라운·첨탑(~151m)
	var y_low: float = base_y + lob_h                 # 6.40
	var y_hole0: float = y_low + 12.0 * f_h           # 47.20
	var y_hole1: float = y_hole0 + 17.0 * f_h         # 105.00
	var top_y: float = y_hole1 + 11.0 * f_h           # 142.40
	var bw: float = 12.6
	var bd: float = 10.4
	var cz: float = 0.20

	# 1) 따뜻한 화강석·잔디 기단
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(15.0, base_y, 15.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.2, 0.06, 14.2), Vector3(0.0, base_y + 0.03, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 가운데 뚫린 실루엣 그대로 유지!)
	if lod == 2:
		# 하부 통합 매스
		B.set_glass(k, false, 3)
		k.box(Vector3(bw, y_hole0 - base_y, bd), Vector3(0.0, (base_y + y_hole0) * 0.5, cz), 0.0)
		# 중부 좌·우 갈라진 쌍둥이 기둥 (가운데 뚫림!)
		for sx: float in [-4.25, 4.25]:
			k.box(Vector3(4.1, y_hole1 - y_hole0, bd - 0.6), Vector3(sx, (y_hole0 + y_hole1) * 0.5, cz), 0.0)
		# 상부 통합 매스
		k.box(Vector3(bw - 0.4, top_y - y_hole1, bd - 0.8), Vector3(0.0, (y_hole1 + top_y) * 0.5, cz), 0.0)
		# 개구부 바닥 공중 숲 + 따뜻한 스톤·목재 외곽 띠 + 야간 점등 창 띠
		k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
		k.box(Vector3(4.6, 0.9, bd - 0.8), Vector3(0.0, y_hole0 + 0.45, cz), 0.0)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		k.box(Vector3(bw + 0.3, 1.2, bd + 0.3), Vector3(0.0, y_hole0, cz), 0.0)
		k.box(Vector3(bw + 0.1, 1.2, bd - 0.3), Vector3(0.0, y_hole1, cz), 0.0)
		k.box(Vector3(bw - 0.2, 2.8, bd - 0.6), Vector3(0.0, top_y + 1.4, cz), 0.0)
		B.set_glass(k, true, 3, 0.28)
		for by: float in [18.0, 34.0, 118.0, 132.0]:
			k.box(Vector3(bw - 0.2, 3.2, bd + 0.08), Vector3(0.0, by, cz), 0.0)
		for sx: float in [-4.25, 4.25]:
			k.box(Vector3(4.2, 4.0, bd - 0.4), Vector3(sx, 72.0, cz), 0.0)
		k.bright_steel()
		k.cone(0.28, 0.04, 6.0, Vector3(0.0, top_y + 5.8, cz), "y", 5)
		return k

	# 2) 1층 에코 로비 + 전면 정원수
	B.modern_lobby(k, 0.0, cz, bw + 0.4, bd + 0.4, lob_h, TIMBER_CLT, BRONZE_CHAMP, 3, 2.0)
	B.tree_organic(k, Vector3(-5.8, base_y + 0.06, -5.8), 5.4, 1.75, 8101, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.8, base_y + 0.06, -5.8), 5.0, 1.65, 8102, LEAF_MID, LEAF_BRIGHT)

	# 3) 하부 통합 12층(6.4 ~ 47.2m) + 개구부 양쪽 다리 17층 + 상부 통합 11층
	# LOD 0은 정밀 커튼월, LOD 1은 4층 단위 경량 스팬드럴/창띠로 25% 이하 예산 완벽 준수!
	var leg_w: float = 3.6
	var leg_d: float = 9.8
	var leg_x: float = 4.50  # 가운데 개구부 폭 5.4m로 시원하게 개방!
	if lod == 0:
		B.curtain_wall_block(k, Vector2(0.0, cz), bw, bd, y_low, 12, f_h, 5, 4, TIMBER_CLT, PLASTER_CREAM, 3, 8110, {
			"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.72, "lit_ratio": 0.40, "metal": 0.08
		})
		for side_i: int in range(2):
			var sx: float = -leg_x if side_i == 0 else leg_x
			B.curtain_wall_block(k, Vector2(sx, cz), leg_w, leg_d, y_hole0, 17, f_h, 2, 4, TIMBER_CLT, PLASTER_CREAM, 3, 8120 + side_i * 19, {
				"fin_proj": 0.22, "fin_w": 0.16, "spandrel_h": 0.70, "lit_ratio": 0.42, "metal": 0.08
			})
		B.curtain_wall_block(k, Vector2(0.0, cz), bw - 0.4, leg_d - 0.2, y_hole1 + 0.60, 11, f_h, 5, 4, TIMBER_CLT, PLASTER_CREAM, 3, 8140, {
			"fin_proj": 0.24, "fin_w": 0.18, "spandrel_h": 0.72, "lit_ratio": 0.44, "metal": 0.08
		})
	else:
		# LOD 1 경량 커튼월 (실루엣·개구부·야간 점등 그대로 유지하면서 삼각형 60% 절약!)
		B.set_glass(k, false, 3)
		k.box(Vector3(bw - 0.1, y_hole0 - y_low, bd - 0.1), Vector3(0.0, (y_low + y_hole0) * 0.5, cz), 0.0)
		for sx: float in [-leg_x, leg_x]:
			k.box(Vector3(leg_w - 0.1, y_hole1 - y_hole0, leg_d - 0.1), Vector3(sx, (y_hole0 + y_hole1) * 0.5, cz), 0.0)
		k.box(Vector3(bw - 0.5, top_y - y_hole1, leg_d - 0.3), Vector3(0.0, (y_hole1 + top_y) * 0.5 + 0.3, cz), 0.0)
		for f: int in range(0, 12, 3):
			var fy: float = y_low + float(f) * f_h
			k.paint(PLASTER_CREAM, 0.70, 0.0, 0.16)
			k.box(Vector3(bw + 0.12, 0.85, bd + 0.12), Vector3(0.0, fy, cz), 0.0)
			if f % 6 == 0:
				B.set_glass(k, true, 3, 0.26)
				k.box(Vector3(bw + 0.04, 2.2, bd + 0.04), Vector3(0.0, fy + 1.8, cz), 0.0)
		for f: int in range(0, 17, 4):
			var fy: float = y_hole0 + float(f) * f_h
			for sx: float in [-leg_x, leg_x]:
				k.paint(PLASTER_CREAM, 0.70, 0.0, 0.16)
				k.box(Vector3(leg_w + 0.12, 0.85, leg_d + 0.12), Vector3(sx, fy, cz), 0.0)
				if f % 8 == 0:
					B.set_glass(k, true, 3, 0.26)
					k.box(Vector3(leg_w + 0.04, 2.2, leg_d + 0.04), Vector3(sx, fy + 1.8, cz), 0.0)
		for f: int in range(0, 11, 3):
			var fy: float = y_hole1 + 0.6 + float(f) * f_h
			k.paint(PLASTER_CREAM, 0.70, 0.0, 0.16)
			k.box(Vector3(bw - 0.28, 0.85, leg_d - 0.08), Vector3(0.0, fy, cz), 0.0)
			if f % 6 == 0:
				B.set_glass(k, true, 3, 0.26)
				k.box(Vector3(bw - 0.34, 2.2, leg_d - 0.14), Vector3(0.0, fy + 1.8, cz), 0.0)
	# 개구부 바닥(y = 47.2m): 공중 숲 테라스(잔디 데크 + 목재 난간 + 하늘 나무 3그루 + 야간 따뜻한 조명!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(bw + 0.45, 0.65, bd + 0.45), Vector3(0.0, y_hole0 + 0.18, cz), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(5.5, 0.20, leg_d - 0.6), Vector3(0.0, y_hole0 + 0.56, cz), 0.0)
	# 개구부 앞뒤 강화유리 안전 난간
	k.paint(Color("#4c7482"), 0.08, 0.32, 0.0)
	k.box(Vector3(5.4, 1.15, 0.08), Vector3(0.0, y_hole0 + 1.22, cz - leg_d * 0.5 + 0.25), 0.0)
	k.box(Vector3(5.4, 1.15, 0.08), Vector3(0.0, y_hole0 + 1.22, cz + leg_d * 0.5 - 0.25), 0.0)
	_balcony_tree(k, Vector3(-1.3, y_hole0 + 0.62, cz - 2.6), 4.8, 1.55, 8131)
	_balcony_tree(k, Vector3(1.3, y_hole0 + 0.62, cz + 0.2), 5.4, 1.75, 8132)
	_balcony_tree(k, Vector3(-0.7, y_hole0 + 0.62, cz + 2.8), 4.4, 1.45, 8133)

	# 개구부 안쪽 천장(y = 99 ~ 105m): 우아한 목재 곡면 아치 코벨링 (폭 5.4m 포털 아치!)
	k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
	var arch_steps: int = 5 if lod == 0 else 3
	for ai: int in range(arch_steps):
		var t: float = float(ai) / float(arch_steps)
		var ay: float = y_hole1 - 5.6 + t * 5.6
		var reach: float = 0.55 + 2.15 * pow(t, 1.75)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(reach, 1.20, leg_d + 0.12), Vector3(sx * (2.72 - reach * 0.5), ay, cz), 0.0)
	# 개구부 상단 따뜻한 야간 포털 간접 조명 (밤에도 거대한 빈 구멍 실루엣이 은은하게 빛남!)
	k.glow(LIGHT_WARM, 0.56, true)
	k.box(Vector3(5.2, 0.24, leg_d - 0.8), Vector3(0.0, y_hole1 - 0.12, cz), 0.0)
	k.box(Vector3(5.2, 0.16, 0.20), Vector3(0.0, y_hole0 + 0.52, cz - leg_d * 0.5 + 0.18), 0.0)
	k.box(Vector3(5.2, 0.16, 0.20), Vector3(0.0, y_hole0 + 0.52, cz + leg_d * 0.5 - 0.18), 0.0)

	# 5) 상부 통합부 바닥 보
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(bw + 0.25, 0.72, leg_d + 0.35), Vector3(0.0, y_hole1 + 0.36, cz), 0.0)

	# 타워 외곽 좌·우 4개 모서리를 바닥부터 꼭대기까지 수직으로 잇는 굵은 집성목·샴페인 브론즈 외골격 리브!
	if lod == 0:
		k.paint(BRONZE_CHAMP, 0.34, 0.74, 0.12)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.56, top_y - y_low, 0.56), Vector3(sx * (bw * 0.5 - 0.15), (y_low + top_y) * 0.5, cz + sz * (leg_d * 0.5 - 0.15)), 0.0)

	# 6) 옥상 목재·브론즈 개방형 크라운 + 하늘 숲 정원 + 태양광 + 항공장애등 마스트(~151m!)
	var top_w: float = bw - 0.4
	var top_d: float = leg_d - 0.2
	var cr_h: float = 4.60
	B.flat_roof_parapet(k, 0.0, cz, top_w, top_d, top_y + 0.60, 1.05, PLASTER_CREAM, TIMBER_CLT, LAWN_SUN)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.62, cr_h, 0.62), Vector3(sx * (top_w * 0.5 - 0.30), top_y + 0.60 + cr_h * 0.5, cz + sz * (top_d * 0.5 - 0.30)), 0.0)
	k.box(Vector3(top_w + 0.35, 0.55, 0.60), Vector3(0.0, top_y + 0.60 + cr_h, cz - top_d * 0.5 + 0.30), 0.0)
	k.box(Vector3(top_w + 0.35, 0.55, 0.60), Vector3(0.0, top_y + 0.60 + cr_h, cz + top_d * 0.5 - 0.30), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.60, 0.55, top_d + 0.25), Vector3(sx * (top_w * 0.5 - 0.30), top_y + 0.60 + cr_h, cz), 0.0)
	k.glow(LIGHT_WARM, 0.62, true)
	k.box(Vector3(top_w + 0.40, 0.22, 0.14), Vector3(0.0, top_y + 0.60 + cr_h, cz - top_d * 0.5 - 0.02), 0.0)
	k.box(Vector3(top_w + 0.40, 0.22, 0.14), Vector3(0.0, top_y + 0.60 + cr_h, cz + top_d * 0.5 + 0.02), 0.0)
	_solar_panel(k, Vector3(-2.4, top_y + 0.90 + cr_h, cz), 0.0, 4.6, 5.4, 0.18)
	_balcony_tree(k, Vector3(3.2, top_y + 0.76, cz - 2.0), 4.4, 1.45, 8151)
	_balcony_tree(k, Vector3(-3.2, top_y + 0.76, cz + 2.0), 4.2, 1.40, 8152)
	B.rooftop_penthouse(k, Vector3(2.2, top_y + 0.76, cz + 1.6), Vector3(4.0, 3.2, 3.2), PLASTER_CREAM, TIMBER_CLT)
	k.bright_steel()
	k.cone(0.30, 0.05, 6.2, Vector3(0.0, top_y + 0.60 + cr_h + 3.1, cz), "y", 8 if lod == 0 else 5)
	k.glow(Color("#ff3a28"), 0.92, true)
	k.ball(0.28, Vector3(0.0, top_y + 0.60 + cr_h + 6.3, cz), 6)
	return k


# ==============================================================================
# 10. b2035_tower_b: 세 갈래가 공중 다리로 이어진 탑 (120m, 트라이포드 3동 + 공중 정원 다리 3개)
#     터: 15.0 x 15.0m (16x16m 안), 앞 -Z, 높이 ~122m
# ==============================================================================
static func _skybridge(k: MeshKit, p0: Vector3, p1: Vector3, y: float, w: float = 2.6, h: float = 3.8, seed_val: int = 8201) -> void:
	var d: Vector3 = p1 - p0
	var length: float = Vector2(d.x, d.z).length()
	var mid := Vector3((p0.x + p1.x) * 0.5, y, (p0.z + p1.z) * 0.5)
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	# 하부 집성목 트러스 데크 + 상부 목재 지붕 슬래브
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(w + 0.25, 0.45, length), Vector3(0.0, 0.22, 0.0), 0.0)
	k.box(Vector3(w + 0.25, 0.35, length), Vector3(0.0, h - 0.18, 0.0), 0.0)
	# 양옆 유리 통로 (밤에 따뜻하게 점등되어 세 탑을 잇는 공중 다리가 한눈에 읽힘!)
	B.set_glass(k, true, 3, 0.36)
	k.box(Vector3(w - 0.15, h - 0.80, length - 0.20), Vector3(0.0, h * 0.5, 0.0), 0.0)
	if k.lod == 0:
		# 목재 세로 리브 + 하부 은은한 간접 조명
		k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
		var n_r: int = maxi(3, int(length / 1.4))
		for i: int in range(n_r):
			var rz: float = -length * 0.42 + float(i) * (length * 0.84 / float(maxi(1, n_r - 1)))
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.12, h - 0.60, 0.14), Vector3(sx * (w * 0.5 + 0.02), h * 0.5, rz), 0.0)
		k.glow(LIGHT_WARM, 0.50, true)
		k.box(Vector3(w * 0.65, 0.10, length * 0.85), Vector3(0.0, -0.05, 0.0), 0.0)
	# 공중 다리 지붕 위 작은 공중 정원 잔디 + 나무 1그루!
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(w - 0.25, 0.18, length - 0.6), Vector3(0.0, h + 0.09, 0.0), 0.0)
	if k.lod < 2:
		_balcony_tree(k, Vector3(0.0, h + 0.18, 0.0), 3.1, 1.05, seed_val)
	k.xf = keep


static func _b2035_tower_b(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.20
	# 15x15m 안에 삼각형으로 시원하게 간격을 벌린 세 갈래 둥근 타워 (공중 다리 3.6m 이상 뚜렷이 드러남!)
	var shafts: Array = [
		[Vector2(-4.30, -3.55), 2.45, 92.0, PLASTER_CREAM, 8210],
		[Vector2(4.30, -3.55), 2.45, 106.0, CLAY_SAND, 8220],
		[Vector2(0.0, 4.10), 2.60, 118.0, PLASTER_CREAM, 8230],
	]

	# 1) 따뜻한 화강석·잔디 기단 + 중앙 생태 연못 광장
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(15.0, base_y, 15.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.2, 0.06, 14.2), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	k.paint(WATER_CLEAR, 0.07, 0.24, 0.0)
	k.cyl(2.4, 0.10, Vector3(0.0, base_y + 0.06, -0.2), "y", 14 if lod == 0 else 7)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 세 갈래 + 공중 다리 3개 선명히!)
	if lod == 2:
		for si: int in range(3):
			var pos2: Vector2 = shafts[si][0]
			var rad: float = float(shafts[si][1])
			var th: float = float(shafts[si][2])
			B.set_glass(k, false, 3)
			k.cyl(rad, th, Vector3(pos2.x, base_y + th * 0.5, pos2.y), "y", 7)
			k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
			k.cyl(rad + 0.15, 1.4, Vector3(pos2.x, base_y + th + 0.7, pos2.y), "y", 7)
			B.set_glass(k, true, 3, 0.28)
			k.cyl(rad + 0.06, 4.5, Vector3(pos2.x, base_y + th * 0.38, pos2.y), "y", 7)
			k.cyl(rad + 0.06, 4.5, Vector3(pos2.x, base_y + th * 0.72, pos2.y), "y", 7)
		var pA := Vector3(-4.30, 0.0, -3.55)
		var pB := Vector3(4.30, 0.0, -3.55)
		var pC := Vector3(0.0, 0.0, 4.10)
		_skybridge(k, pA, pB, 36.0, 2.4, 3.6, 8241)
		_skybridge(k, pB, pC, 64.0, 2.4, 3.6, 8242)
		_skybridge(k, pC, pA, 82.0, 2.4, 3.6, 8243)
		return k

	# 2) 세 갈래 둥근 목재·유리 타워 각각 건설 (4면·전방위 마감!)
	var f_h: float = 3.40
	var seg: int = 12 if lod == 0 else 8
	for si: int in range(3):
		var pos2: Vector2 = shafts[si][0]
		var rad: float = float(shafts[si][1])
		var th: float = float(shafts[si][2])
		var sp_col: Color = shafts[si][3]
		var s_seed: int = int(shafts[si][4])
		var lob_h: float = 5.4
		var n_fl: int = int((th - lob_h) / f_h)
		var actual_top: float = base_y + lob_h + float(n_fl) * f_h

		# 1층 유리 원형 로비 + 목재 기둥 링
		B.set_glass(k, true, 3, 0.30)
		k.cyl(rad - 0.35, lob_h, Vector3(pos2.x, base_y + lob_h * 0.5, pos2.y), "y", seg)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		var n_cols: int = 6 if lod == 0 else 4
		for ci: int in range(n_cols):
			var a: float = TAU * float(ci) / float(n_cols)
			k.box(Vector3(0.42, lob_h, 0.42), Vector3(pos2.x + cos(a) * (rad - 0.12), base_y + lob_h * 0.5, pos2.y + sin(a) * (rad - 0.12)), 0.0)

		# 본체 원통 유리 커튼월 코어 (위로 아주 미세하게 테이퍼링 4%)
		B.set_glass(k, false, 3)
		k.cone(rad - 0.08, (rad - 0.08) * 0.94, actual_top - (base_y + lob_h), Vector3(pos2.x, (base_y + lob_h + actual_top) * 0.5, pos2.y), "y", seg)

		# 층별 수평 크림/황토 슬래브 링 + 야간 점등 오피스 띠
		var step_f: int = 1 if lod == 0 else 4
		for f: int in range(0, n_fl + 1, step_f):
			var t: float = float(f) / float(n_fl)
			var fy: float = base_y + lob_h + float(f) * f_h
			var rf: float = rad * (1.0 - 0.06 * t)
			k.paint(sp_col, 0.72, 0.0, 0.16)
			k.cyl(rf + 0.10, 0.62, Vector3(pos2.x, fy + 0.30, pos2.y), "y", seg)
			if f < n_fl and B.office_lit(s_seed, f, si, 0.42):
				B.set_glass(k, true, 3, 0.28)
				k.cyl(rf - 0.02, f_h - 0.76, Vector3(pos2.x, fy + f_h * 0.5 + 0.10, pos2.y), "y", seg)

		# 수직 집성목 외골격 핀 6본 (LOD 0/1)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.14)
		var n_fins: int = 6 if lod == 0 else 3
		for fi: int in range(n_fins):
			var a: float = TAU * float(fi) / float(n_fins) + float(si) * 0.4
			var r0: float = rad + 0.08
			var r1: float = rad * 0.94 + 0.08
			k.tube([
				Vector3(pos2.x + cos(a) * r0, base_y + lob_h, pos2.y + sin(a) * r0),
				Vector3(pos2.x + cos(a) * r1, actual_top + 1.8, pos2.y + sin(a) * r1)
			], 0.17, 5 if lod == 0 else 4)

		# 각 타워 옥상 원형 숲 정원 + 목재 크라운 링 + 나무 + 태양광
		var rt: float = rad * 0.94
		k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
		k.cyl(rt - 0.15, 0.24, Vector3(pos2.x, actual_top + 0.12, pos2.y), "y", seg)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		k.cyl(rt + 0.18, 0.42, Vector3(pos2.x, actual_top + 1.85, pos2.y), "y", seg)
		k.glow(LIGHT_WARM, 0.56, true)
		k.cyl(rt + 0.22, 0.16, Vector3(pos2.x, actual_top + 1.85, pos2.y), "y", seg)
		_balcony_tree(k, Vector3(pos2.x - 0.7, actual_top + 0.24, pos2.y - 0.5), 3.6, 1.15, s_seed + 5)
		if si == 2:
			# 최고층 C동(118m) 상단 태양광 + 항공장애등 마스트(~122.5m)
			_solar_panel(k, Vector3(pos2.x, actual_top + 2.15, pos2.y), 0.0, 3.2, 2.8, 0.18)
			k.bright_steel()
			k.cone(0.22, 0.04, 4.2, Vector3(pos2.x, actual_top + 4.2, pos2.y), "y", 6)
			k.glow(Color("#ff3a28"), 0.92, true)
			k.ball(0.25, Vector3(pos2.x, actual_top + 6.4, pos2.y), 6)

	# 3) 핵심 상징: 세 갈래를 입체적으로 연결하는 4개의 공중 정원 다리(Skybridges)!
	var pA := Vector3(-4.30, 0.0, -3.55)
	var pB := Vector3(4.30, 0.0, -3.55)
	var pC := Vector3(0.0, 0.0, 4.10)
	_skybridge(k, pA, pB, 34.0, 2.5, 3.8, 8251)     # 하부 A-B 정면 공중 다리
	_skybridge(k, pB, pC, 58.0, 2.5, 3.8, 8252)     # 중부 B-C 우측 공중 다리
	_skybridge(k, pC, pA, 78.0, 2.5, 3.8, 8253)     # 상부 C-A 좌측 공중 다리
	_skybridge(k, pA, pB, 88.0, 2.3, 3.4, 8254)     # 최상부 A옥상-B 연결 전망 다리
	# 1층 중앙 광장 조경수 2그루
	B.tree_organic(k, Vector3(0.0, base_y + 0.06, -5.6), 5.2, 1.70, 8261, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, 4.8), 4.8, 1.55, 8262, LEAF_MID, LEAF_BRIGHT)
	return k


# ==============================================================================
# 11. b2035_tower_c: 나무 구조가 드러난 탑 (90m, 초대형 집성목 X-브레이싱 외골격 + 코너 공중 정원)
#     터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~91m
# ==============================================================================
static func _b2035_tower_c(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.18
	var lob_h: float = 5.40
	var f_h: float = 3.30
	var n_fl: int = 24       # 2~25층 = 79.2m -> 84.78m + 목재 파고라 크라운 ~90.8m!
	var y_up: float = base_y + lob_h
	var top_y: float = y_up + float(n_fl) * f_h   # 84.78m
	var bw: float = 11.4
	var bd: float = 10.6
	var cz: float = 0.20

	# 1) 따뜻한 화강석·잔디 기단
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 나무 구조 외골격 느낌 유지!)
	if lod == 2:
		B.set_glass(k, false, 3)
		k.box(Vector3(bw - 0.5, top_y - base_y, bd - 0.5), Vector3(0.0, (base_y + top_y) * 0.5, cz), 0.0)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.85, top_y - base_y + 4.2, 0.85), Vector3(sx * (bw * 0.5), (base_y + top_y + 4.2) * 0.5, cz + sz * (bd * 0.5)), 0.0)
		for bi: int in range(6):
			var by: float = y_up + float(bi) * 4.0 * f_h
			k.box(Vector3(bw + 0.35, 0.85, bd + 0.35), Vector3(0.0, by, cz), 0.0)
			if bi % 2 == 1:
				B.set_glass(k, true, 3, 0.28)
				k.box(Vector3(bw - 0.35, 3.2, bd - 0.35), Vector3(0.0, by + 4.5, cz), 0.0)
				k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		k.box(Vector3(bw + 0.35, 0.75, bd + 0.35), Vector3(0.0, top_y + 4.2, cz), 0.0)
		return k

	# 2) 1층 굵은 집성목 열주 로비 + 전면 정원수
	B.modern_lobby(k, 0.0, cz, bw + 0.4, bd + 0.4, lob_h, TIMBER_CLT, TIMBER_LIGHT, 3, 2.0)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.8), 5.2, 1.65, 8301, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, -5.8), 4.8, 1.55, 8302, LEAF_MID, LEAF_BRIGHT)

	# 3) 안쪽으로 0.35m 깊이 들어간 투명 유리 커튼월 타워 (LOD 1은 경량 코어로 25% 이하 예산 엄수!)
	var gw: float = bw - 0.85
	var gd: float = bd - 0.85
	if lod == 0:
		B.curtain_wall_block(k, Vector2(0.0, cz), gw, gd, y_up, n_fl, f_h, 4, 4, TIMBER_DARK, TIMBER_LIGHT, 3, 8310, {
			"fin_proj": 0.14, "fin_w": 0.12, "spandrel_h": 0.56, "lit_ratio": 0.42, "metal": 0.05
		})
	else:
		B.set_glass(k, false, 3)
		k.box(Vector3(gw, float(n_fl) * f_h, gd), Vector3(0.0, y_up + float(n_fl) * f_h * 0.5, cz), 0.0)
		for f: int in range(0, n_fl, 4):
			var fy: float = y_up + float(f) * f_h + 1.8
			B.set_glass(k, true, 3, 0.28)
			k.box(Vector3(gw + 0.06, 2.3, gd + 0.06), Vector3(0.0, fy, cz), 0.0)

	# 4) 핵심 상징: 건물 4면 바깥으로 선명히 드러난 초대형 집성목(CLT) 구조 외골격!
	# (A) 4모서리 + 각 면 중앙의 굵은 집성목 수직 기둥 (총 8본, 단면 0.62~0.72m)
	var h_exo: float = top_y - y_up
	var cy_exo: float = y_up + h_exo * 0.5
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.72, h_exo, 0.72), Vector3(sx * (bw * 0.5 - 0.10), cy_exo, cz + sz * (bd * 0.5 - 0.10)), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.52, h_exo, 0.48), Vector3(sx * (bw * 0.5 - 0.08), cy_exo, cz), 0.0)
	for sz: float in [-1.0, 1.0]:
		k.box(Vector3(0.48, h_exo, 0.52), Vector3(0.0, cy_exo, cz + sz * (bd * 0.5 - 0.08)), 0.0)

	# (B) LOD 0: 4층마다 6단 X-브레이싱, LOD 1: 8층마다 3단 X-브레이싱(외골격 실루엣 유지 + LOD 1 25% 이하 엄수!)
	var seg_fl: int = 4 if lod == 0 else 8
	var n_blocks: int = n_fl / seg_fl  # LOD 0: 6단, LOD 1: 3단 초대형 X-브레이스!
	var hx: float = bw * 0.5 - 0.06
	var hz: float = bd * 0.5 - 0.06
	var b_rad: float = 0.24 if lod == 0 else 0.28
	var b_seg: int = 6 if lod == 0 else 3
	for bi: int in range(n_blocks):
		var y0: float = y_up + float(bi * seg_fl) * f_h
		var y1: float = y_up + float((bi + 1) * seg_fl) * f_h
		# 수평 굵은 목재 링 거더
		k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
		k.box(Vector3(bw + 0.24, 0.64, 0.52), Vector3(0.0, y1, cz - hz), 0.0)
		k.box(Vector3(bw + 0.24, 0.64, 0.52), Vector3(0.0, y1, cz + hz), 0.0)
		k.box(Vector3(0.52, 0.64, bd + 0.24), Vector3(-hx, y1, cz), 0.0)
		k.box(Vector3(0.52, 0.64, bd + 0.24), Vector3(hx, y1, cz), 0.0)
		# 대각선 초대형 집성목 X-브레이싱 (4면 모두!)
		k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
		for sz: float in [-1.0, 1.0]:
			var fz: float = cz + sz * hz
			k.tube([Vector3(-hx, y0, fz), Vector3(hx, y1, fz)], b_rad, b_seg)
			k.tube([Vector3(hx, y0, fz), Vector3(-hx, y1, fz)], b_rad, b_seg)
		for sx: float in [-1.0, 1.0]:
			var fx: float = sx * hx
			k.tube([Vector3(fx, y0, cz - hz), Vector3(fx, y1, cz + hz)], b_rad, b_seg)
			k.tube([Vector3(fx, y0, cz + hz), Vector3(fx, y1, cz - hz)], b_rad, b_seg)
		# LOD 0 전용: 각 X-브레이스 교차점 강철 접합 노드 + 층별 목재 녹지 포켓 테라스(2단·4단)!
		if lod == 0:
			var ym: float = (y0 + y1) * 0.5
			k.paint(BRONZE_CHAMP, 0.34, 0.78, 0.12)
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.68, 0.68, 0.62), Vector3(0.0, ym, cz + sz * hz), 0.0)
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(0.62, 0.68, 0.68), Vector3(sx * hx, ym, cz), 0.0)
		if bi == 1 or bi == 3:
			# 9층, 17층 전면·측면 목재 스카이 화단 데크 & 나무!
			var alt: float = -1.0 if bi == 1 else 1.0
			_green_balcony(k, Vector3(alt * 2.4, y0, cz - hz), 0.0, 4.6, 1.35, TIMBER_CLT, 8340 + bi, true, alt)
			_green_balcony(k, Vector3(-alt * 2.4, y0, cz + hz), PI, 4.6, 1.35, TIMBER_CLT, 8350 + bi, true, -alt)

	# 5) 옥상 대형 목재 격자 파고라 크라운(84.8 -> 90.8m) + 옥상 숲정원 + 태양광 + 항공등
	var cr_h: float = 4.20
	B.flat_roof_parapet(k, 0.0, cz, bw, bd, top_y, 1.0, TIMBER_CLT, TIMBER_LIGHT, LAWN_SUN)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.72, cr_h, 0.72), Vector3(sx * (bw * 0.5 - 0.10), top_y + cr_h * 0.5, cz + sz * (bd * 0.5 - 0.10)), 0.0)
	k.box(Vector3(bw + 0.45, 0.56, 0.58), Vector3(0.0, top_y + cr_h, cz - hz), 0.0)
	k.box(Vector3(bw + 0.45, 0.56, 0.58), Vector3(0.0, top_y + cr_h, cz + hz), 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.58, 0.56, bd + 0.45), Vector3(sx * hx, top_y + cr_h, cz), 0.0)
	if lod == 0:
		# 크라운 상단 목재 루버 보 + 야간 따뜻한 크라운 띠
		k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
		for ix: int in range(-4, 5):
			k.box(Vector3(0.18, 0.32, bd + 0.20), Vector3(float(ix) * 1.25, top_y + cr_h + 0.16, cz), 0.0)
		k.glow(LIGHT_WARM, 0.55, true)
		k.box(Vector3(bw - 0.4, 0.16, 0.14), Vector3(0.0, top_y + cr_h - 0.24, cz - hz - 0.22), 0.0)
		k.box(Vector3(bw - 0.4, 0.16, 0.14), Vector3(0.0, top_y + cr_h - 0.24, cz + hz + 0.22), 0.0)
	_solar_panel(k, Vector3(-2.2, top_y + cr_h + 0.32, cz), 0.0, 4.4, 5.2, 0.18)
	B.rooftop_penthouse(k, Vector3(2.4, top_y + 0.16, cz + 1.8), Vector3(3.8, 3.0, 3.2), PLASTER_CREAM, TIMBER_CLT)
	_balcony_tree(k, Vector3(-3.4, top_y + 0.16, cz - 2.4), 4.2, 1.40, 8361)
	_balcony_tree(k, Vector3(3.4, top_y + 0.16, cz - 2.4), 3.8, 1.30, 8362)
	if lod == 0:
		k.bright_steel()
		k.cyl(0.07, 2.2, Vector3(2.4, top_y + cr_h + 1.1, cz + 1.8), "y", 6)
		k.glow(Color("#ff3a28"), 0.88, true)
		k.ball(0.24, Vector3(2.4, top_y + cr_h + 2.3, cz + 1.8), 6)
	return k


# ==============================================================================
# 12. b2035_office_a: 물결 지붕 6층 오피스 (우아하게 출렁이는 이중 곡면 목재·태양광 물결 지붕!)
#     터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~26.2m
# ==============================================================================
static func _office_wave_y(x: float, z: float, base_h: float) -> float:
	# X축으로 2개의 부드러운 파동, Z축으로 완만한 아치 곡선을 그리는 물결 지붕 (최저점도 충분히 높게 확보!)
	return base_h + 1.45 * sin(x * 0.48 + 0.35) + 0.55 * cos(z * 0.32)


static func _b2035_office_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var lob_h: float = 4.40
	var f_h: float = 3.35
	var n_up: int = 5         # 1층 로비 + 2~6층 = 총 6층!
	var y_up: float = base_y + lob_h
	var roof_base: float = y_up + float(n_up) * f_h   # 21.31m
	var wave_mid: float = roof_base + 3.15            # 물결 중심 24.46m (최저 골짜기 22.46m, 최고 마루 26.46m!)
	var bw: float = 12.0
	var bd: float = 10.4
	var cz: float = 0.45

	# 1) 따뜻한 화강석 광장 + 전면 거울 수경 연못(Reflection Pool) + 목재 데크 브리지
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.80, 0.0, 0.20)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	# 전면 양옆 수경 연못 + 중앙 목재 진입 데크
	k.paint(WATER_CLEAR, 0.06, 0.26, 0.0)
	k.box(Vector3(4.2, 0.09, 2.2), Vector3(-4.2, base_y + 0.05, -5.8), 0.0)
	k.box(Vector3(4.2, 0.09, 2.2), Vector3(4.2, base_y + 0.05, -5.8), 0.0)
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(3.6, 0.12, 2.8), Vector3(0.0, base_y + 0.07, -5.7), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 물결 지붕 실루엣 뚜렷이 유지!)
	if lod == 2:
		k.paint(PLASTER_CREAM, 0.74, 0.0, 0.18)
		k.box(Vector3(bw, roof_base - base_y, bd), Vector3(0.0, (base_y + roof_base) * 0.5, cz), 0.0)
		B.set_glass(k, true, 3, 0.28)
		for f: int in range(3):
			var fy: float = y_up + 1.8 + float(f) * 6.2
			k.box(Vector3(bw + 0.08, 2.2, bd * 0.84), Vector3(0.0, fy, cz), 0.0)
			k.box(Vector3(bw * 0.88, 2.2, bd + 0.08), Vector3(0.0, fy, cz), 0.0)
		# 단순 6x3 물결 지붕 판
		var nx2: int = 6
		var nz2: int = 3
		var pts2: Array = []
		for iz: int in range(nz2 + 1):
			var row: Array = []
			var pz: float = cz - 5.9 + float(iz) * (11.8 / float(nz2))
			for ix: int in range(nx2 + 1):
				var px: float = -6.8 + float(ix) * (13.6 / float(nx2))
				row.append(Vector3(px, _office_wave_y(px, pz - cz, wave_mid), pz))
			pts2.append(row)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		for iz: int in range(nz2):
			for ix: int in range(nx2):
				var a: Vector3 = pts2[iz][ix]
				var b: Vector3 = pts2[iz][ix + 1]
				var c: Vector3 = pts2[iz + 1][ix + 1]
				var d: Vector3 = pts2[iz + 1][ix]
				k.quad(a, b, c, d)
				k.quad(d - Vector3(0, 0.45, 0), c - Vector3(0, 0.45, 0), b - Vector3(0, 0.45, 0), a - Vector3(0, 0.45, 0))
		return k

	# 2) 1층 목재·유리 개방 로비 + 전면 조경수
	B.modern_lobby(k, 0.0, cz, bw + 0.4, bd + 0.4, lob_h, TIMBER_CLT, TIMBER_LIGHT, 3, 1.8)
	B.tree_organic(k, Vector3(-6.0, base_y + 0.06, -5.2), 5.0, 1.60, 8401, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(6.0, base_y + 0.06, 5.2), 4.8, 1.55, 8402, LEAF_MID, LEAF_BRIGHT)

	# 3) 2~6층 따뜻한 석회·집성목·청록 유리 커튼월 오피스 + 엇갈린 녹지 테라스 발코니
	B.curtain_wall_block(k, Vector2(0.0, cz), bw, bd, y_up, n_up, f_h, 5, 4, TIMBER_CLT, PLASTER_CREAM, 3, 8410, {
		"fin_proj": 0.24, "fin_w": 0.16, "spandrel_h": 0.68, "lit_ratio": 0.48, "metal": 0.06
	})
	# 전면·후면 교차 녹지 발코니 3개 (따뜻한 2035 에코 오피스 감성)
	_green_balcony(k, Vector3(-2.6, y_up + f_h, cz - bd * 0.5), 0.0, 5.2, 1.35, CLAY_SAND, 8421, true, -1.0)
	_green_balcony(k, Vector3(2.6, y_up + f_h * 3.0, cz - bd * 0.5), 0.0, 5.2, 1.35, CLAY_SAND, 8422, true, 1.0)
	_green_balcony(k, Vector3(0.0, y_up + f_h * 2.0, cz + bd * 0.5), PI, 5.6, 1.30, CLAY_SAND, 8423, true, 0.0)

	# 4) 6층 옥상 위 맞춤형 곡선 고측창 유리 라운지(물결 지붕 아래에 100% 밀착, 절대 뚫지 않음!) + 지지 목재 기둥
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(bw - 0.2, 0.18, bd - 0.2), Vector3(0.0, roof_base + 0.09, cz), 0.0)
	# X축 분할별로 물결 지붕 밑면 높이에 정확히 맞춘 유리 고측창 라운지!
	var cl_segs: int = 10 if lod == 0 else 5
	var cl_w: float = (bw - 2.2) / float(cl_segs)
	var cl_d: float = bd - 2.4
	B.set_glass(k, true, 3, 0.34)
	for ci: int in range(cl_segs):
		var px: float = -(bw - 2.2) * 0.5 + (float(ci) + 0.5) * cl_w
		# 해당 X 구간에서 앞/뒤 중 가장 낮은 지붕 밑면 높이 아래로 0.08m 여유 두고 밀착!
		var h_low: float = minf(_office_wave_y(px, -cl_d * 0.5, wave_mid), _office_wave_y(px, cl_d * 0.5, wave_mid)) - 0.52
		var gh: float = maxf(0.45, h_low - roof_base)
		k.box(Vector3(cl_w + 0.02, gh, cl_d), Vector3(px, roof_base + gh * 0.5, cz), 0.0)
	# 물결 지붕을 바닥에서 정확히 받치는 집성목 기둥 10본 (떠 있는 느낌 0!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	for px: float in [-5.4, -2.7, 0.0, 2.7, 5.4]:
		for sz: float in [-1.0, 1.0]:
			var pz: float = cz + sz * (bd * 0.5 - 0.35)
			var top_h: float = _office_wave_y(px, pz - cz, wave_mid) - 0.25
			var ch: float = maxf(0.4, top_h - roof_base)
			k.box(Vector3(0.32, ch, 0.32), Vector3(px, roof_base + ch * 0.5, pz), 0.0)

	# 5) 핵심 상징: 두 파동으로 넘실거리는 대형 목재·태양광 물결 지붕(Wave Roof, 처마 돌출 13.8 x 12.0m!)
	var nx: int = 16 if lod == 0 else 6
	var nz: int = 8 if lod == 0 else 3
	var rw: float = 13.8
	var rd: float = 12.0
	var thick: float = 0.44
	var top_grid: Array = []
	var bot_grid: Array = []
	for iz: int in range(nz + 1):
		var rt: Array = []
		var rb: Array = []
		var pz: float = cz - rd * 0.5 + float(iz) * (rd / float(nz))
		for ix: int in range(nx + 1):
			var px: float = -rw * 0.5 + float(ix) * (rw / float(nx))
			var wy: float = _office_wave_y(px, pz - cz, wave_mid)
			rt.append(Vector3(px, wy, pz))
			rb.append(Vector3(px, wy - thick, pz))
		top_grid.append(rt)
		bot_grid.append(rb)

	# (A) 물결 지붕 윗면 (능선은 따뜻한 크림·태양광 밴드, 물결 골짜기는 푸른 잔디 옥상 녹화 띠!)
	for iz: int in range(nz):
		for ix: int in range(nx):
			var a: Vector3 = top_grid[iz][ix]
			var b: Vector3 = top_grid[iz][ix + 1]
			var c: Vector3 = top_grid[iz + 1][ix + 1]
			var d: Vector3 = top_grid[iz + 1][ix]
			var avg_y: float = (a.y + b.y + c.y + d.y) * 0.25
			var is_edge: bool = ix == 0 or ix == nx - 1 or iz == 0 or iz == nz - 1
			if is_edge:
				k.paint(PLASTER_CREAM, 0.52, 0.12, 0.12)
			elif avg_y > wave_mid + 0.65:
				# 파동 마루(높은 곳): 태양광 솔라 지붕판!
				k.paint(SOLAR_WARM, 0.12, 0.44, 0.05)
			elif avg_y < wave_mid - 0.35:
				# 파동 골짜기(낮은 곳): 빗물이 모이는 푸른 옥상 잔디·정원 띠!
				k.paint(LAWN_SUN, 0.90, 0.0, 0.12)
			else:
				k.paint(PLASTER_CREAM, 0.58, 0.08, 0.12)
			k.quad(a, b, c, d)

	# (B) 물결 지붕 아랫면(따뜻한 집성목 소핏 천장!)
	k.paint(TIMBER_LIGHT, 0.66, 0.0, 0.14)
	for iz: int in range(nz):
		for ix: int in range(nx):
			k.quad(bot_grid[iz + 1][ix], bot_grid[iz + 1][ix + 1], bot_grid[iz][ix + 1], bot_grid[iz][ix])

	# (C) 물결 지붕 4면 측면 테두리(두께 0.44m 완전 밀봉, 뚫린 면 0!)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.14)
	for ix: int in range(nx):
		# 앞쪽(-Z) 테두리
		k.quad(bot_grid[0][ix], bot_grid[0][ix + 1], top_grid[0][ix + 1], top_grid[0][ix])
		# 뒤쪽(+Z) 테두리
		k.quad(top_grid[nz][ix], top_grid[nz][ix + 1], bot_grid[nz][ix + 1], bot_grid[nz][ix])
	for iz: int in range(nz):
		# 좌측(-X) 테두리
		k.quad(top_grid[iz][0], top_grid[iz + 1][0], bot_grid[iz + 1][0], bot_grid[iz][0])
		# 우측(+X) 테두리
		k.quad(bot_grid[iz][nx], bot_grid[iz + 1][nx], top_grid[iz + 1][nx], top_grid[iz][nx])

	# (D) LOD 0 전용: 물결 지붕 아래 노출 목재 서까래 리브 + 처마 야간 따뜻한 물결 빛줄기!
	if lod == 0:
		k.paint(TIMBER_DARK, 0.70, 0.0, 0.14)
		for iz: int in range(0, nz + 1, 2):
			var rib_pts: Array = []
			for ix: int in range(nx + 1):
				rib_pts.append(bot_grid[iz][ix] - Vector3(0.0, 0.06, 0.0))
			k.tube(rib_pts, 0.09, 5)
		# 전면·후면 물결 처마를 따라 흐르는 은은한 따뜻한 간접등
		k.glow(LIGHT_WARM, 0.56, true)
		var g_front: Array = []
		var g_back: Array = []
		for ix: int in range(nx + 1):
			g_front.append(bot_grid[0][ix] + Vector3(0.0, 0.12, -0.06))
			g_back.append(bot_grid[nz][ix] + Vector3(0.0, 0.12, 0.06))
		k.tube(g_front, 0.06, 4)
		k.tube(g_back, 0.06, 4)
	return k


# ==============================================================================
# 13. b2035_townhall_a: 2035 친환경 시민청 (목재 열주 회랑 + 중앙 채광 목조 돔 + 시계탑)
#     터: 15.0 x 15.0m (16x16m 안), 앞 -Z, 높이 ~25.5m
# ==============================================================================
static func _b2035_townhall_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.20
	var deck_y: float = base_y + 0.60          # 3단 화강석 시민 계단 기단
	var hall_h: float = 11.40                  # 1~3층 본관 (y = 0.80 ~ 12.20m)
	var roof_y: float = deck_y + hall_h        # 12.20m
	var bw: float = 12.8
	var bd: float = 9.8
	var cz: float = 1.25                       # 앞쪽 -Z에 넓은 시민 계단 광장 확보!

	# 1) 넓은 시민 광장 바닥 + 3단 화강석 계단 기단
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(15.0, base_y, 15.0), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.78, 0.0, 0.18)
	k.box(Vector3(14.2, 0.06, 14.2), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	for st: int in range(3):
		var sh: float = 0.20
		var sy: float = base_y + float(st) * sh + sh * 0.5
		var sd: float = 11.8 - float(st) * 0.55
		var sw: float = 13.8 - float(st) * 0.35
		k.paint(STONE_PAVE if st % 2 == 0 else STONE_WARM, 0.78, 0.0, 0.20)
		k.box(Vector3(sw, sh, sd), Vector3(0.0, sy, cz - 0.55 + float(st) * 0.22), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 본관 + 중앙 돔 + 우측 시계탑!)
	if lod == 2:
		k.paint(PLASTER_CREAM, 0.74, 0.0, 0.18)
		k.box(Vector3(bw, hall_h, bd), Vector3(0.0, deck_y + hall_h * 0.5, cz), 0.0)
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(bw * 0.82, hall_h * 0.65, bd + 0.08), Vector3(0.0, deck_y + hall_h * 0.48, cz), 0.0)
		# 중앙 채광 돔
		B.set_glass(k, true, 3, 0.34)
		k.lathe([[0.0, 3.8], [1.4, 3.5], [3.0, 2.5], [4.2, 1.1], [4.6, 0.1]], Vector3(-0.6, roof_y, cz), "y", 8, 0.7)
		# 우측 시민 시계탑
		k.paint(CLAY_SAND, 0.74, 0.0, 0.18)
		k.box(Vector3(2.5, 23.0, 2.5), Vector3(5.2, deck_y + 11.5, cz - 3.6), 0.0)
		k.glow(LIGHT_WARM, 0.62, true)
		k.box(Vector3(1.5, 1.5, 2.6), Vector3(5.2, deck_y + 19.8, cz - 3.6), 0.0)
		return k

	# 2) 본관(1~3층): 따뜻한 석회·목재 시민청 + 4면 깊은 오목 유리 + 전면 대형 목재 열주 회랑(Colonnade)!
	# 안쪽 유리 아트리움 코어 + 3개 층 슬래브
	var f_h: float = hall_h / 3.0
	B.curtain_wall_block(k, Vector2(0.0, cz), bw - 1.2, bd - 1.2, deck_y, 3, f_h, 5, 3, TIMBER_CLT, PLASTER_CREAM, 3, 8510, {
		"fin_proj": 0.18, "fin_w": 0.15, "spandrel_h": 0.68, "lit_ratio": 0.56, "metal": 0.06
	})
	# 본관 외곽을 두르는 웅장한 집성목 2층 높이 열주(Colonnade) 기둥 + 3층 돌출 처마 링!
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	var col_h: float = hall_h - 0.55
	var nx_col: int = 7 if lod == 0 else 5
	for i: int in range(nx_col):
		var px: float = -bw * 0.48 + float(i) * (bw * 0.96 / float(nx_col - 1))
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.38, col_h, 0.42), Vector3(px, deck_y + col_h * 0.5, cz + sz * (bd * 0.5 - 0.22)), 0.0)
	for iz: int in [-1, 0, 1]:
		var pz: float = cz + float(iz) * (bd * 0.30)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.42, col_h, 0.38), Vector3(sx * (bw * 0.5 - 0.22), deck_y + col_h * 0.5, pz), 0.0)
	# 전면 현관 포치 목재 캐노피 + 도형 시민청 엠블럼(글자 없는 동심원·잎 심볼)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	k.box(Vector3(bw + 0.65, 0.62, bd + 0.65), Vector3(0.0, roof_y - 0.28, cz), 0.0)
	k.box(Vector3(5.6, 0.32, 2.2), Vector3(-0.6, deck_y + 4.05, cz - bd * 0.5 - 0.85), 0.0)
	for sx: float in [-3.1, 1.9]:
		k.cyl(0.16, 4.0, Vector3(sx, deck_y + 2.0, cz - bd * 0.5 - 1.75), "y", 10 if lod == 0 else 6)
	_future_sign(k, Vector3(-0.6, deck_y + 4.50, cz - bd * 0.5 - 0.22), 0.0, 4.2, 0.68, Color("#295848"), LIGHT_WARM, 0)

	# 3) 핵심 상징 1: 옥상 시민 숲 정원 + 중앙 목재 격자 채광 돔(열린 의회당, y = 12.2 ~ 18.6m!)
	B.flat_roof_parapet(k, 0.0, cz, bw + 0.4, bd + 0.4, roof_y, 0.88, PLASTER_CREAM, TIMBER_CLT, LAWN_SUN)
	var dx: float = -0.6
	var dz: float = cz
	var seg_d: int = 16 if lod == 0 else 8
	# 돔 하부 원형 목재 드럼 + 유리 채광 돔(밤에 포근히 빛나는 열린 의회당!)
	k.paint(PLASTER_CREAM, 0.72, 0.0, 0.16)
	k.cyl(4.15, 0.85, Vector3(dx, roof_y + 0.50, dz), "y", seg_d)
	B.set_glass(k, true, 3, 0.34)
	k.lathe([
		[0.0, 3.85], [1.1, 3.72], [2.2, 3.25], [3.3, 2.42], [4.2, 1.35], [4.75, 0.55]
	], Vector3(dx, roof_y + 0.90, dz), "y", seg_d, 0.8)
	# 돔 꼭대기 채광 랜턴(따뜻한 목재 링 + 발광 링)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.cyl(0.95, 0.75, Vector3(dx, roof_y + 5.85, dz), "y", seg_d)
	k.glow(LIGHT_WARM, 0.62, true)
	k.cyl(0.80, 0.45, Vector3(dx, roof_y + 5.75, dz), "y", seg_d)
	# LOD 0 전용: 돔 바깥을 감싸는 방사형 집성목 아치 리브 8본!
	if lod == 0:
		k.paint(TIMBER_CLT, 0.66, 0.0, 0.14)
		for ri: int in range(8):
			var a: float = TAU * float(ri) / 8.0
			var pts: Array = []
			for st_p: Array in [[0.0, 3.92], [1.1, 3.80], [2.2, 3.33], [3.3, 2.50], [4.2, 1.42], [4.75, 0.62]]:
				pts.append(Vector3(dx + cos(a) * float(st_p[1]), roof_y + 0.90 + float(st_p[0]), dz + sin(a) * float(st_p[1])))
			k.tube(pts, 0.12, 5)
	_balcony_tree(k, Vector3(-4.8, roof_y + 0.16, cz - 2.6), 3.8, 1.25, 8521)
	_balcony_tree(k, Vector3(-4.8, roof_y + 0.16, cz + 2.6), 3.5, 1.15, 8522)
	_solar_panel(k, Vector3(4.6, roof_y + 0.16, cz + 2.4), 0.0, 3.2, 2.4, 0.22)

	# 4) 핵심 상징 2: 우측 전면 슬림 목재·석재 현대 시민 시계탑 (높이 ~25.5m!)
	var tx: float = 5.15
	var tz: float = cz - 3.65
	var tw: float = 2.45
	var tower_h: float = 21.8
	var t_top: float = deck_y + tower_h  # 22.6m
	# 시계탑 몸체(따뜻한 점토석 + 4모서리 집성목 기둥 + 세로 채광 슬릿 유리)
	k.paint(CLAY_SAND, 0.74, 0.0, 0.16)
	k.box(Vector3(tw, tower_h, tw), Vector3(tx, deck_y + tower_h * 0.5, tz), 0.02 if lod == 0 else 0.0)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(0.32, tower_h + 2.4, 0.32), Vector3(tx + sx * (tw * 0.5), deck_y + (tower_h + 2.4) * 0.5, tz + sz * (tw * 0.5)), 0.0)
	# 시계탑 4면 상부 도형 시계판 (글자 없는 원형 발광 시계 + 12·3·6·9 눈금 + 시침/분침!)
	var cy_clk: float = t_top - 2.35
	for face_i: int in range(4):
		var rot_f: float = float(face_i) * PI * 0.5
		var fk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_f), Vector3(tx, cy_clk, tz))
		var zc: float = -tw * 0.5 - 0.06
		k.paint(BRONZE_CHAMP, 0.32, 0.78, 0.12)
		k.cyl(0.92, 0.10, Vector3(0.0, 0.0, zc), "z", 14 if lod == 0 else 8)
		k.glow(LIGHT_WARM, 0.58, true)
		k.cyl(0.80, 0.12, Vector3(0.0, 0.0, zc - 0.02), "z", 14 if lod == 0 else 8)
		if lod == 0:
			# 시침과 분침 (순수 도형 막대)
			k.paint(TIMBER_DARK, 0.45, 0.40, 0.10)
			k.box(Vector3(0.08, 0.52, 0.06), Vector3(0.0, 0.22, zc - 0.09), 0.0)
			k.box(Vector3(0.42, 0.08, 0.06), Vector3(0.18, 0.0, zc - 0.09), 0.0)
		k.xf = fk
	# 시계탑 최상단 개방형 목재 지붕 파빌리온 + 피뢰침 (~25.8m)
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	k.box(Vector3(tw + 0.65, 0.32, tw + 0.65), Vector3(tx, t_top + 2.4, tz), 0.0)
	k.glow(LIGHT_WARM, 0.62, true)
	k.box(Vector3(1.1, 1.4, 1.1), Vector3(tx, t_top + 1.1, tz), 0.0)

	# 5) 전면 시민 광장 조경: 나무 2그루, 도형 깃대 2기, 벤치 2개, 야간 볼라드등
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.4), 5.6, 1.80, 8531, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, -5.8), 5.0, 1.65, 8532, LEAF_MID, LEAF_BRIGHT)
	if lod == 0:
		B.bench_unit(k, Vector3(-3.2, base_y + 0.06, -5.8), 0.0)
		B.bench_unit(k, Vector3(2.2, base_y + 0.06, -5.8), 0.0)
		# 전면 좌측 도형 깃대 2기 (캐노피와 여유 있게 분리 배치, 회사 색/공공 녹색 배너, 글자 없음)
		for fi: int in range(2):
			var fx: float = -5.5 + float(fi) * 1.05
			k.bright_steel()
			k.cyl(0.055, 6.4, Vector3(fx, base_y + 3.2, -5.8), "y", 6)
			if fi == 0:
				k.livery(1, 0.45, 0.0, 0.10)
			else:
				k.paint(Color("#2e6b4f"), 0.55, 0.0, 0.10)
			k.box(Vector3(0.06, 1.05, 1.45), Vector3(fx, base_y + 5.6, -5.05), 0.0)
		for bx: float in [-2.2, 0.8]:
			k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
			k.cyl(0.08, 0.68, Vector3(bx, base_y + 0.34, -6.3), "y", 8)
			k.glow(LIGHT_WARM, 0.70, true)
			k.cyl(0.075, 0.14, Vector3(bx, base_y + 0.62, -6.3), "y", 8)
	return k


# ==============================================================================
# 14. b2035_station_plaza_a: 2035 역전 광장 (목재 나무우산 캐노피 3기 + 분수·키오스크·자전거)
#     터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~9.6m
# ==============================================================================
static func _tree_canopy(k: MeshKit, pos: Vector3, h: float, r_top: float, with_solar: bool = true) -> void:
	# 바닥에서 솟아올라 위로 넓게 펼쳐지는 유기적 목재 나무우산 캐노피 (lathe 깔때기!)
	if k.lod == 2:
		# LOD 2 초경량 실루엣 (기둥 + 역원뿔 우산 = 약 48 tris, 전체 500 이하 엄수!)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		k.cyl(0.38, h * 0.72, pos + Vector3(0.0, h * 0.36, 0.0), "y", 5)
		k.cone(0.42, r_top, h * 0.34, pos + Vector3(0.0, h * 0.85, 0.0), "y", 6)
		if with_solar:
			k.paint(SOLAR_WARM, 0.12, 0.44, 0.05)
		else:
			B.set_glass(k, true, 3, 0.26)
		k.cyl(r_top * 0.80, 0.10, pos + Vector3(0.0, h + 0.08, 0.0), "y", 6)
		return
	var seg: int = 16 if k.lod == 0 else 8
	# 석재 기둥 받침
	k.paint(STONE_DARK, 0.78, 0.0, 0.22)
	k.cyl(0.55, 0.50, pos + Vector3(0.0, 0.25, 0.0), "y", seg)
	# 목재 깔때기 본체(아랫면은 따뜻한 나무, 윗면은 유리/태양광 채광 링!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.lathe([
		[0.45, 0.34], [h * 0.48, 0.36], [h * 0.68, 0.72],
		[h * 0.84, r_top * 0.56], [h * 0.94, r_top * 0.92],
		[h, r_top], [h + 0.20, r_top * 0.98], [h + 0.18, r_top * 0.22], [h * 0.82, 0.24]
	], pos, "y", seg, 0.65)
	# 윗면 채광 유리 / 태양광 링
	if with_solar:
		k.paint(SOLAR_WARM, 0.12, 0.44, 0.05)
	else:
		B.set_glass(k, true, 3, 0.26)
	k.cyl(r_top * 0.78, 0.08, pos + Vector3(0.0, h + 0.22, 0.0), "y", seg)
	# 야간 우산 처마 테두리 따뜻한 간접 조명 링 (밤에도 세 우산이 은은하게 빛남!)
	k.glow(LIGHT_WARM, 0.60, true)
	k.cyl(r_top * 1.01, 0.12, pos + Vector3(0.0, h + 0.06, 0.0), "y", seg)
	# LOD 0 전용: 깔때기 아래 방사형 목재 리브 8본
	if k.lod == 0:
		k.paint(TIMBER_DARK, 0.70, 0.0, 0.14)
		for ri: int in range(8):
			var a: float = TAU * float(ri) / 8.0
			k.tube([
				pos + Vector3(cos(a) * 0.38, h * 0.55, sin(a) * 0.38),
				pos + Vector3(cos(a) * (r_top * 0.55), h * 0.82, sin(a) * (r_top * 0.55)),
				pos + Vector3(cos(a) * (r_top * 0.96), h - 0.02, sin(a) * (r_top * 0.96))
			], 0.065, 4)


static func _b2035_station_plaza_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16

	# 1) 2색 따뜻한 화강석·목재 역전 광장 바닥 + 원형 수경 분수 섬
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.78, 0.0, 0.18)
	k.box(Vector3(13.8, 0.06, 13.8), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	# 동서·남북 보행 목재 덱
	k.paint(TIMBER_DARK, 0.74, 0.0, 0.18)
	k.box(Vector3(14.0, 0.08, 3.0), Vector3(0.0, base_y + 0.04, -3.2), 0.0)
	k.box(Vector3(3.0, 0.08, 14.0), Vector3(-2.6, base_y + 0.04, 0.0), 0.0)
	# 우측 앞 원형 생태 수경 분수대 (STONE_WARM 테두리 + 맑은 물 + 야간 수중 조명!)
	var fx: float = 3.2
	var fz: float = -3.0
	k.paint(CLAY_SAND, 0.76, 0.0, 0.18)
	k.cyl(2.25, 0.42, Vector3(fx, base_y + 0.21, fz), "y", 16 if lod == 0 else 8)
	k.paint(WATER_CLEAR, 0.06, 0.26, 0.0)
	k.cyl(1.92, 0.45, Vector3(fx, base_y + 0.225, fz), "y", 16 if lod == 0 else 8)
	k.glow(LIGHT_WARM, 0.44, true)
	k.cyl(0.65, 0.48, Vector3(fx, base_y + 0.24, fz), "y", 10 if lod == 0 else 6)
	if lod == 0:
		k.paint(Color("#c4ecfa"), 0.10, 0.12, 0.0)
		k.cone(0.32, 0.06, 1.45, Vector3(fx, base_y + 1.15, fz), "y", 8)

	# 2) 핵심 상징: 높낮이가 어우러진 유기적 목재 나무우산 캐노피 3기!
	_tree_canopy(k, Vector3(-3.2, base_y + 0.06, -1.8), 7.2, 3.4, true)
	_tree_canopy(k, Vector3(0.4, base_y + 0.06, 2.2), 8.6, 3.8, false)
	_tree_canopy(k, Vector3(4.0, base_y + 0.06, 2.4), 6.8, 3.0, true)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 우산 3기 + 안내 파빌리온 + 나무!)
	if lod == 2:
		# 환승 안내 파빌리온
		B.set_glass(k, true, 3, 0.30)
		k.box(Vector3(3.8, 3.0, 2.6), Vector3(-3.8, base_y + 1.5, 3.8), 0.0)
		k.livery(1, 0.36, 0.15, 0.12)
		k.box(Vector3(4.1, 0.38, 2.9), Vector3(-3.8, base_y + 3.15, 3.8), 0.0)
		B.tree_organic(k, Vector3(5.2, base_y + 0.06, -5.2), 5.8, 1.9, 8601, LEAF_BRIGHT, LEAF_MID)
		return k

	# 3) 환승 안내·매표 유리 파빌리온(좌측 뒤, 회사 색 livery(1) 포인트 띠 + 도형 노선 안내판!)
	var kx: float = -3.8
	var kz: float = 3.8
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(4.2, 0.22, 3.0), Vector3(kx, base_y + 0.11, kz), 0.0)
	B.set_glass(k, true, 3, 0.34)
	k.box(Vector3(3.6, 2.85, 2.4), Vector3(kx, base_y + 1.62, kz), 0.0)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	for sx: float in [-1.85, 1.85]:
		for sz: float in [-1.25, 1.25]:
			k.box(Vector3(0.18, 3.0, 0.18), Vector3(kx + sx, base_y + 1.60, kz + sz), 0.0)
	k.box(Vector3(4.5, 0.28, 3.3), Vector3(kx, base_y + 3.15, kz), 0.0)
	# 회사 색 포인트 띠 (livery 1) — 역전 광장만의 교통 정체성!
	k.livery(1, 0.34, 0.15, 0.12)
	k.box(Vector3(4.56, 0.24, 3.36), Vector3(kx, base_y + 3.36, kz), 0.0)
	# 전면 도형 노선 안내 키오스크 토템 (글자 대신 원·선 도형 노선도)
	k.paint(TIMBER_DARK, 0.70, 0.0, 0.16)
	k.box(Vector3(1.15, 2.25, 0.22), Vector3(-0.2, base_y + 1.15, -4.8), 0.0)
	k.glow(Color("#d8f4ec"), 0.42, true)
	k.box(Vector3(0.92, 1.45, 0.26), Vector3(-0.2, base_y + 1.38, -4.8), 0.0)
	k.livery(1, 0.34, 0.10, 0.10)
	k.box(Vector3(1.18, 0.22, 0.25), Vector3(-0.2, base_y + 2.25, -4.8), 0.0)

	# 4) 공유 전기자전거 거치대(우측 뒤) + 광장 큰 느티나무 2그루 + 벤치 4개 + 볼라드등
	if lod == 0:
		# 공유 자전거 충전 도크 + 깔끔한 기하 자전거 4대
		k.paint(ALUM_WARM, 0.34, 0.78, 0.14)
		k.box(Vector3(4.2, 0.18, 0.45), Vector3(3.6, base_y + 0.14, 5.4), 0.0)
		for bi: int in range(4):
			var bx: float = 2.0 + float(bi) * 1.05
			# 앞뒤 바퀴 + 삼각 프레임 + 핸들바
			k.rubber()
			k.cyl(0.32, 0.06, Vector3(bx, base_y + 0.38, 4.95), "x", 8)
			k.cyl(0.32, 0.06, Vector3(bx, base_y + 0.38, 5.85), "x", 8)
			k.livery(1, 0.36, 0.25, 0.12)
			k.tube([Vector3(bx, base_y + 0.38, 4.95), Vector3(bx, base_y + 0.86, 5.20), Vector3(bx, base_y + 0.38, 5.85)], 0.032, 4)
			k.paint(TIMBER_DARK, 0.70, 0.0, 0.16)
			k.box(Vector3(0.46, 0.04, 0.05), Vector3(bx, base_y + 0.94, 5.05), 0.0)
		# 광장 목재 벤치 4개 + 볼라드등 4기
		B.bench_unit(k, Vector3(-5.0, base_y + 0.06, -4.6), 0.35)
		B.bench_unit(k, Vector3(-1.2, base_y + 0.06, 0.4), 0.0)
		B.bench_unit(k, Vector3(2.4, base_y + 0.06, 0.6), -0.45)
		B.bench_unit(k, Vector3(5.4, base_y + 0.06, -0.4), -PI * 0.5)
		for lp: Vector2 in [Vector2(-5.8, -5.8), Vector2(0.8, -5.8), Vector2(-5.8, 1.2), Vector2(5.8, 1.2)]:
			k.paint(TIMBER_DARK, 0.72, 0.0, 0.18)
			k.cyl(0.08, 0.75, Vector3(lp.x, base_y + 0.38, lp.y), "y", 8)
			k.glow(LIGHT_WARM, 0.72, true)
			k.cyl(0.075, 0.16, Vector3(lp.x, base_y + 0.70, lp.y), "y", 8)
		# 화단 관목
		for bp: Vector2 in [Vector2(-5.6, -3.2), Vector2(5.6, -2.6), Vector2(0.8, 5.8)]:
			k.paint(CLAY_WARM, 0.80, 0.0, 0.18)
			k.box(Vector3(1.6, 0.48, 1.2), Vector3(bp.x, base_y + 0.24, bp.y), 0.0)
			B.bush(k, Vector3(bp.x, base_y + 0.50, bp.y), 0.58, 8620 + int(bp.x * 3), LEAF_BRIGHT)
	# 풍성한 광장 느티나무 2그루
	B.tree_organic(k, Vector3(5.2, base_y + 0.06, -5.4), 6.4, 2.15, 8631, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(-5.2, base_y + 0.06, 5.4), 5.8, 1.95, 8632, LEAF_MID, LEAF_BRIGHT)
	return k


# ==============================================================================
# 15. b2035_dronepad_a: 2035 드론 배송 탑 (나선 돌출 원형 이착륙 패드 4기 + 메인 데크 + 드론 2기)
#     터: 14.8 x 14.8m (16x16m 안), 앞 -Z, 높이 ~27.8m
# ==============================================================================
static func _drone_pad_arm(k: MeshKit, y: float, angle: float, reach: float, pad_r: float) -> void:
	# 코어에서 바깥으로 뻗은 집성목·강철 캔틸레버 암 + 원형 드론 이착륙 패드 + 도형 착륙 링 + 유도등!
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, angle), Vector3(0.0, y, 0.0))
	var pz: float = -reach
	# 캔틸레버 지지 암 (본체에서 패드 하부까지 단단히 연결, 떠 있지 않음!)
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.box(Vector3(1.15, 0.42, reach), Vector3(0.0, -0.22, -reach * 0.5), 0.0)
	if k.lod == 2:
		# LOD 2 초경량 원형 패드 (500 이하 엄수!)
		k.paint(STONE_DARK, 0.62, 0.25, 0.16)
		k.cyl(pad_r, 0.34, Vector3(0.0, 0.0, pz), "y", 6)
		k.paint(LIGHT_AMBER, 0.45, 0.05, 0.06)
		k.box(Vector3(pad_r * 0.8, 0.06, 0.22), Vector3(0.0, 0.19, pz), 0.0)
		k.xf = keep
		return
	var seg: int = 16 if k.lod == 0 else 7
	if k.lod == 0:
		k.paint(ALUM_WARM, 0.34, 0.78, 0.14)
		for sx: float in [-0.45, 0.45]:
			k.tube([Vector3(sx, -2.05, -0.8), Vector3(sx, -0.22, -reach * 0.85)], 0.11, 5)
	# 원형 드론 이착륙 패드 데크 (바닥 + 회사 색 테두리 띠 + 착륙 유도 도형!)
	k.paint(STONE_DARK, 0.62, 0.25, 0.16)
	k.cyl(pad_r, 0.32, Vector3(0.0, 0.0, pz), "y", seg)
	k.livery(1, 0.34, 0.15, 0.12)
	k.cyl(pad_r + 0.06, 0.18, Vector3(0.0, 0.02, pz), "y", seg)
	if k.lod == 0:
		k.paint(PLASTER_CREAM, 0.52, 0.05, 0.08)
		k.cyl(pad_r * 0.68, 0.04, Vector3(0.0, 0.17, pz), "y", seg)
		k.paint(STONE_DARK, 0.62, 0.20, 0.14)
		k.cyl(pad_r * 0.56, 0.05, Vector3(0.0, 0.175, pz), "y", seg)
		k.glow(LIGHT_GUIDE, 0.65, true)
		for li: int in range(6):
			var a: float = TAU * float(li) / 6.0
			k.ball(0.11, Vector3(cos(a) * (pad_r - 0.16), 0.24, pz + sin(a) * (pad_r - 0.16)), 5)
	k.paint(LIGHT_AMBER, 0.45, 0.05, 0.06)
	k.box(Vector3(pad_r * 0.72, 0.05, 0.18), Vector3(0.0, 0.185, pz), 0.0)
	k.box(Vector3(0.18, 0.05, pad_r * 0.72), Vector3(0.0, 0.185, pz), 0.0)
	k.xf = keep


static func _delivery_drone(k: MeshKit, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0) -> void:
	# 대기 중인 친환경 배송 쿼드콥터 드론 소품 (LOD 0 전용, 상표/글자 없음)
	if k.lod >= 1:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y) * Basis.from_scale(Vector3.ONE * scale), pos)
	# 착륙 스키드 2개
	k.iron()
	for sx: float in [-0.42, 0.42]:
		k.box(Vector3(0.05, 0.05, 0.85), Vector3(sx, 0.04, 0.0), 0.0)
		k.box(Vector3(0.05, 0.26, 0.05), Vector3(sx, 0.18, -0.22), 0.0)
		k.box(Vector3(0.05, 0.26, 0.05), Vector3(sx, 0.18, 0.22), 0.0)
	# 중앙 화물 포드 + 유선형 동체 (회사 색 포인트)
	k.paint(TIMBER_LIGHT, 0.64, 0.0, 0.14)
	k.box(Vector3(0.62, 0.34, 0.72), Vector3(0.0, 0.26, 0.0), 0.0)
	k.paint(PLASTER_CREAM, 0.34, 0.22, 0.08)
	k.ball(0.46, Vector3(0.0, 0.56, 0.0), 8 if k.lod == 0 else 5, Vector3(1.15, 0.45, 1.35))
	k.livery(1, 0.32, 0.15, 0.08)
	k.box(Vector3(0.54, 0.14, 0.76), Vector3(0.0, 0.56, 0.0), 0.0)
	# 4개 X자 로터 암 + 보호 링 + 로터 디스크
	var arm_r: float = 0.82
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			var tip := Vector3(dx * arm_r, 0.62, dz * arm_r)
			k.paint(ALUM_WARM, 0.34, 0.80, 0.12)
			k.tube([Vector3(0.0, 0.56, 0.0), tip], 0.045, 5 if k.lod == 0 else 3)
			k.iron()
			k.cyl(0.36, 0.08, tip + Vector3(0.0, 0.04, 0.0), "y", 8 if k.lod == 0 else 5)
			k.paint(PLASTER_CREAM, 0.25, 0.40, 0.05)
			k.cyl(0.30, 0.03, tip + Vector3(0.0, 0.09, 0.0), "y", 8 if k.lod == 0 else 5)
	# 전방 유도등
	k.glow(LIGHT_GUIDE, 0.72, true)
	k.ball(0.07, Vector3(0.0, 0.56, -0.58), 5)
	k.xf = keep


static func _b2035_dronepad_a(lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var base_y: float = 0.16
	var pod_h: float = 7.20          # 1~2층 무인 택배 픽업 라운지 & 자동 보관함 도크
	var core_top: float = 23.40      # 수직 리프트 코어 꼭대기 (메인 이착륙 데크!)
	var seg: int = 16 if lod == 0 else (8 if lod == 1 else 6)

	# 1) 따뜻한 화강석·잔디 기단 + 전면 화물/픽업 진입 데크
	k.paint(STONE_WARM, 0.80, 0.0, 0.22)
	k.box(Vector3(14.8, base_y, 14.8), Vector3(0.0, base_y * 0.5, 0.0), 0.0)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.box(Vector3(14.0, 0.06, 14.0), Vector3(0.0, base_y + 0.03, 0.0), 0.0)
	k.paint(STONE_PAVE, 0.78, 0.0, 0.18)
	k.box(Vector3(12.2, 0.08, 12.2), Vector3(0.0, base_y + 0.04, 0.0), 0.0)

	# LOD 2 초경량 실루엣 (500 삼각형 이하 — 코어 + 돌출 패드 4기 + 메인 데크!)
	if lod == 2:
		k.paint(PLASTER_CREAM, 0.72, 0.0, 0.18)
		k.cyl(4.6, pod_h, Vector3(0.0, base_y + pod_h * 0.5, 0.0), "y", 7)
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		k.cyl(2.65, core_top - base_y - pod_h, Vector3(0.0, base_y + pod_h + (core_top - base_y - pod_h) * 0.5, 0.0), "y", 7)
		# 돌출 패드 4기 + 메인 데크
		_drone_pad_arm(k, 10.6, 0.35, 4.4, 2.2)
		_drone_pad_arm(k, 14.2, 1.92, 4.4, 2.2)
		_drone_pad_arm(k, 17.6, 3.50, 4.4, 2.2)
		_drone_pad_arm(k, 20.6, 5.05, 4.4, 2.2)
		k.paint(STONE_DARK, 0.62, 0.25, 0.16)
		k.cyl(3.8, 0.45, Vector3(0.0, core_top, 0.0), "y", 7)
		k.livery(1, 0.34, 0.15, 0.12)
		k.cyl(3.9, 0.22, Vector3(0.0, core_top + 0.02, 0.0), "y", 7)
		return k

	# 2) 1~2층 둥근 목재·유리 드론 픽업 라운지 & 자동 보관함 포디엄 (r = 4.65m, h = 7.2m)
	var pc_p: int = 4 if lod == 0 else 2
	k.paint(PLASTER_CREAM, 0.74, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, 0.0, 9.6, 9.2, base_y, 2.4, pc_p), _rounded_ring(0.0, 0.0, 9.4, 9.0, base_y + pod_h, 2.4, pc_p)], true, true, true, 0.5)
	# 1층 전면·측면 픽업 쇼윈도 + 자동 보관함 베이 + 2층 수평 목재 띠 + 회사 색 포인트!
	_future_storefront(k, Vector3(0.0, base_y, -4.6), 0.0, 4.8, 3.45, 0.0, true)
	_warm_window(k, Vector3(-4.75, base_y + 1.85, 0.0), PI * 0.5, 3.2, 2.25, true, 0.20, 2, false)
	_warm_window(k, Vector3(4.75, base_y + 1.85, 0.0), -PI * 0.5, 3.2, 2.25, true, 0.20, 2, false)
	_warm_window(k, Vector3(0.0, base_y + 1.85, 4.6), PI, 3.4, 2.20, false, 0.20, 2, false)
	# 2층 유리 띠 & 회사 색 띠 + 포디엄 옥상 녹지 정원
	k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
	k.loft([_rounded_ring(0.0, 0.0, 9.9, 9.5, base_y + 3.65, 2.5, pc_p), _rounded_ring(0.0, 0.0, 9.9, 9.5, base_y + 3.95, 2.5, pc_p)], true, true, true, 0.45)
	B.set_glass(k, true, 3, 0.28)
	k.loft([_rounded_ring(0.0, 0.0, 9.52, 9.12, base_y + 4.35, 2.42, pc_p), _rounded_ring(0.0, 0.0, 9.52, 9.12, base_y + 6.45, 2.42, pc_p)], true, false, false, 0.5)
	k.livery(1, 0.34, 0.15, 0.12)
	k.loft([_rounded_ring(0.0, 0.0, 9.75, 9.35, base_y + pod_h - 0.32, 2.48, pc_p), _rounded_ring(0.0, 0.0, 9.75, 9.35, base_y + pod_h + 0.08, 2.48, pc_p)], true, true, true, 0.45)
	k.paint(LAWN_SUN, 0.90, 0.0, 0.14)
	k.cyl(4.2, 0.16, Vector3(0.0, base_y + pod_h + 0.14, 0.0), "y", seg)

	# 3) 중앙 둥근 목재·유리 수직 물류 리프트 코어 (y = 7.36 ~ 23.4m, 지름 5.2m)
	var core_h: float = core_top - (base_y + pod_h)
	var core_cy: float = base_y + pod_h + core_h * 0.5
	k.paint(PLASTER_CREAM, 0.72, 0.0, 0.16)
	k.cyl(2.55, core_h, Vector3(0.0, core_cy, 0.0), "y", seg)
	# 4방위 투명 유리 수직 화물 리프트 창 + 수직 녹지 벽면 패널 + 집성목 외골격 리브 6본!
	B.set_glass(k, true, 3, 0.30)
	for a_deg: float in [0.0, 90.0, 180.0, 270.0]:
		var a: float = deg_to_rad(a_deg)
		var lk: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.UP, a), Vector3(0.0, core_cy, 0.0))
		k.box(Vector3(1.15, core_h - 0.6, 0.16), Vector3(0.0, 0.0, -2.52), 0.0)
		k.xf = lk
	# 코어 수직 집성목 리브 (LOD 0: 6본, LOD 1: 4본) + 중간 녹지 벽면 화분 띠 2단
	k.paint(TIMBER_CLT, 0.66, 0.0, 0.16)
	var n_rib: int = 6 if lod == 0 else 4
	for ri: int in range(n_rib):
		var a: float = TAU * float(ri) / float(n_rib) + 0.52
		k.tube([Vector3(cos(a) * 2.65, base_y + pod_h, sin(a) * 2.65), Vector3(cos(a) * 2.65, core_top, sin(a) * 2.65)], 0.18, 5 if lod == 0 else 3)
	for gy: float in [11.8, 18.8]:
		k.paint(LEAF_BRIGHT, 0.90, 0.0, 0.12)
		k.cyl(2.74, 0.65, Vector3(0.0, gy, 0.0), "y", seg)

	# 4) 핵심 상징: 사방 나선형 돌출 원형 드론 이착륙 패드 4기 + 최상단 대형 메인 데크(y=23.4m)!
	# 반경 최대 reach(4.65) + pad_r(2.25) = 6.90m -> 13.8m < 16m 한 칸 안 완벽 유지!
	_drone_pad_arm(k, 10.6, 0.35, 4.55, 2.25)     # 1번 패드 (전면 좌측)
	_drone_pad_arm(k, 14.2, 1.92, 4.55, 2.25)     # 2번 패드 (좌측 뒤)
	_drone_pad_arm(k, 17.6, 3.50, 4.55, 2.25)     # 3번 패드 (후면 우측)
	_drone_pad_arm(k, 20.6, 5.05, 4.55, 2.25)     # 4번 패드 (전면 우측)

	# 최상단 대형 메인 원형 이착륙 데크 (지름 7.8m, y = 23.4m) + 하부 경사 목재 지지 스트럿!
	if lod == 0:
		k.paint(TIMBER_CLT, 0.68, 0.0, 0.16)
		for ri: int in range(6):
			var a: float = TAU * float(ri) / 6.0 + 0.52
			k.tube([
				Vector3(cos(a) * 2.55, core_top - 2.2, sin(a) * 2.55),
				Vector3(cos(a) * 3.65, core_top - 0.18, sin(a) * 3.65)
			], 0.14, 5)
	k.paint(STONE_DARK, 0.62, 0.25, 0.16)
	k.cyl(3.90, 0.44, Vector3(0.0, core_top, 0.0), "y", seg)
	k.livery(1, 0.34, 0.15, 0.12)
	k.cyl(3.98, 0.24, Vector3(0.0, core_top + 0.04, 0.0), "y", seg)
	# 메인 데크 착륙 유도 동심원 + 십자 도형 마크 + 둘레 유도등 8점
	if lod == 0:
		k.paint(PLASTER_CREAM, 0.52, 0.05, 0.08)
		k.cyl(2.75, 0.05, Vector3(0.0, core_top + 0.24, 0.0), "y", seg)
		k.paint(STONE_DARK, 0.62, 0.20, 0.14)
		k.cyl(2.35, 0.06, Vector3(0.0, core_top + 0.245, 0.0), "y", seg)
		k.glow(LIGHT_GUIDE, 0.68, true)
		for li: int in range(8):
			var a: float = TAU * float(li) / 8.0
			k.ball(0.14, Vector3(cos(a) * 3.68, core_top + 0.32, sin(a) * 3.68), 5)
	k.paint(LIGHT_AMBER, 0.45, 0.05, 0.06)
	k.box(Vector3(2.90, 0.06, 0.26), Vector3(0.0, core_top + 0.26, 0.0), 0.0)
	k.box(Vector3(0.26, 0.06, 2.90), Vector3(0.0, core_top + 0.26, 0.0), 0.0)

	# 5) 대기 중인 배송 드론 2기(메인 데크 1기 + 전면 1번 패드 1기) + 관제/기상 마스트(~27.8m) + 태양광 + 마당 나무
	_delivery_drone(k, Vector3(0.0, core_top + 0.28, 0.0), 0.45, 1.15)
	var p1_ang: float = 0.35
	_delivery_drone(k, Vector3(-sin(p1_ang) * 4.55, 10.6 + 0.20, -cos(p1_ang) * 4.55), 0.35, 0.92)
	# 관제/기상 통신 마스트 (메인 데크 뒤쪽 가장자리) + 항공장애등
	k.bright_steel()
	k.cyl(0.12, 4.2, Vector3(0.0, core_top + 2.1, 3.45), "y", 8 if lod == 0 else 5)
	k.paint(PLASTER_CREAM, 0.42, 0.25, 0.10)
	k.cyl(0.42, 0.55, Vector3(0.0, core_top + 3.2, 3.45), "y", 10 if lod == 0 else 6)
	k.glow(Color("#ff3a28"), 0.90, true)
	k.ball(0.20, Vector3(0.0, core_top + 4.30, 3.45), 6)
	# 포디엄 지붕 위 태양광 패널 2기 + 1층 마당 조경수 2그루
	_solar_panel(k, Vector3(-2.6, base_y + pod_h + 0.20, 2.4), 0.0, 2.6, 2.0, 0.22)
	_solar_panel(k, Vector3(2.6, base_y + pod_h + 0.20, 2.4), 0.0, 2.6, 2.0, 0.22)
	B.tree_organic(k, Vector3(-5.6, base_y + 0.06, -5.6), 5.2, 1.65, 8701, LEAF_BRIGHT, LEAF_MID)
	B.tree_organic(k, Vector3(5.6, base_y + 0.06, -5.6), 4.8, 1.55, 8702, LEAF_MID, LEAF_BRIGHT)
	return k
