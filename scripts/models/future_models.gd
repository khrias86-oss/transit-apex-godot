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
	]


static func build(id: String, lod: int) -> MeshKit:
	match id:
		"b2035_house_a": return _b2035_house_a(lod)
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
