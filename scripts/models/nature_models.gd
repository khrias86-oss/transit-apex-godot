class_name NatureModels
extends RefCounted

# 나무·관목·갈대·바위·통나무 3D 모형 묶음 (T1).
# 단위: 미터(1m), 위는 +Y, 원점은 뿌리/지면 중앙.
# 텍스처 없이 MeshKit 형태와 꼭짓점 색·거칠기만으로 입체감과 종별 실루엣을 만든다.
# 삼각형 예산: LOD 0 = 1,500~3,000 / LOD 1 = 250~400 / LOD 2 = 40~70.

# ===== 공용 색상 팔레트 (ACES 톤매핑 + 직사광선 보정: 깊은 자연 색감) =====
const BARK_OAK := Color("#3a291c")
const BARK_OAK_DARK := Color("#281c13")
const BARK_BIRCH := Color("#cfc8ba")
const BARK_BIRCH_MARK := Color("#23211e")
const BARK_POPLAR := Color("#464037")
const BARK_MAPLE := Color("#473b31")
const BARK_SPRUCE := Color("#3b271c")
const BARK_PINE := Color("#653a24")
const BARK_PALM := Color("#574532")

const LEAF_OAK_DARK := Color("#162d11")
const LEAF_OAK_MID := Color("#234319")
const LEAF_OAK_LIT := Color("#345a22")

const LEAF_OAKB_DARK := Color("#132b17")
const LEAF_OAKB_MID := Color("#1e4022")
const LEAF_OAKB_LIT := Color("#2d572d")

const LEAF_BIRCH_DARK := Color("#264517")
const LEAF_BIRCH_MID := Color("#3b6221")
const LEAF_BIRCH_LIT := Color("#537d2c")

const LEAF_POPLAR_DARK := Color("#1b3516")
const LEAF_POPLAR_MID := Color("#2b4f21")
const LEAF_POPLAR_LIT := Color("#3f682d")

const LEAF_MAPLE_DEEP := Color("#52110c")
const LEAF_MAPLE_RED := Color("#851d12")
const LEAF_MAPLE_ORANGE := Color("#ad3d15")
const LEAF_MAPLE_GOLD := Color("#be6f19")

const LEAF_SPRUCE_DARK := Color("#0e2416")
const LEAF_SPRUCE_MID := Color("#16331f")
const LEAF_SPRUCE_LIT := Color("#23472c")

const LEAF_BSPRUCE_DARK := Color("#102623")
const LEAF_BSPRUCE_MID := Color("#1a3934")
const LEAF_BSPRUCE_LIT := Color("#284e47")

const LEAF_PINE_DARK := Color("#152c15")
const LEAF_PINE_MID := Color("#21401e")
const LEAF_PINE_LIT := Color("#325728")

const LEAF_PALM_DARK := Color("#24421a")
const LEAF_PALM_MID := Color("#335922")
const LEAF_PALM_LIT := Color("#4b732d")
const COCONUT_COL := Color("#4a331d")

const LEAF_BUSH_DARK := Color("#173314")
const LEAF_BUSH_MID := Color("#264b1d")
const LEAF_BUSH_LIT := Color("#3b6628")
const LEAF_BUSHB_DARK := Color("#183520")
const LEAF_BUSHB_MID := Color("#264c2e")
const LEAF_BUSHB_LIT := Color("#38643c")
const BLOSSOM_CREAM := Color("#bfa672")
const BLOSSOM_ROSE := Color("#9e2e40")
const BLOSSOM_CORAL := Color("#b04a28")

const REED_STEM := Color("#2e481c")
const REED_BLADE := Color("#3d5922")
const REED_CATTAIL := Color("#422212")
const REED_PLUME := Color("#94815c")
const REED_BASE := Color("#233815")


static func names() -> Array:
	return [
		"oak_a", "oak_b", "birch_a", "poplar_a", "maple_a",
		"spruce_a", "spruce_b", "pine_a", "palm_a",
		"bush_a", "bush_b", "reed_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"oak_a": _oak_a(k)
		"oak_b": _oak_b(k)
		"birch_a": _birch_a(k)
		"poplar_a": _poplar_a(k)
		"maple_a": _maple_a(k)
		"spruce_a": _spruce_a(k)
		"spruce_b": _spruce_b(k)
		"pine_a": _pine_a(k)
		"palm_a": _palm_a(k)
		"bush_a": _bush_a(k)
		"bush_b": _bush_b(k)
		"reed_a": _reed_a(k)
	return k


# ===== 공용 유기체 지오메트리 도우미 =====

# 덩어리마다 결정적 명암·색조 편차를 주어 수관 내부에 자연스러운 음영을 만든다.
static func _tint_leaf(base: Color, shade: float, hue_shift: float) -> Color:
	var r: float = clampf(base.r * shade + hue_shift * 0.028, 0.02, 0.96)
	var g: float = clampf(base.g * shade + hue_shift * 0.015, 0.02, 0.96)
	var b: float = clampf(base.b * shade - hue_shift * 0.020, 0.02, 0.96)
	return Color(r, g, b)


# 울퉁불퉁한 닫힌 덩어리(잎 뭉치, 관목, 바위).
# 삼각형 수 = lat_steps * lon_steps * 2 (극점 미세 고리로 닫아 뒤집힌 면 0 보장).
static func _blob(
	k: MeshKit,
	center: Vector3,
	radii: Vector3,
	lat_steps: int,
	lon_steps: int,
	bump: float,
	seed_val: int,
	crease: float = 1.25,
	rot: Vector3 = Vector3.ZERO,
	flat_bottom: float = 0.0
) -> void:
	var b_rot := Basis.from_euler(rot)
	var p1: float = float(seed_val * 37 % 313) * 0.02
	var p2: float = float(seed_val * 71 % 313) * 0.02
	var p3: float = float(seed_val * 113 % 313) * 0.02
	var rings: Array = []
	for i: int in range(lat_steps + 1):
		var v: float = float(i) / float(lat_steps)
		var phi: float = -PI * 0.5 + PI * v
		var sp: float = sin(phi)
		var cp: float = cos(phi)
		var is_pole: bool = i == 0 or i == lat_steps
		var pole_disp: float = 1.0
		if is_pole:
			var py: float = -1.0 if i == 0 else 1.0
			var pn1: float = sin(p1) * cos(py * 2.7 + p2) * sin(p3)
			var pn2: float = cos(p2) * sin(py * 4.7 + p1)
			pole_disp = clampf(1.0 + bump * (0.65 * pn1 + 0.35 * pn2), 0.70, 1.30)
		var ring: Array = []
		for j: int in range(lon_steps):
			var theta: float = TAU * float(j) / float(lon_steps)
			var dx: float = cp * cos(theta)
			var dz: float = cp * sin(theta)
			var dy: float = sp
			var disp: float = pole_disp
			if not is_pole:
				var n1: float = sin(dx * 3.1 + p1) * cos(dy * 2.7 + p2) * sin(dz * 3.3 + p3)
				var n2: float = cos((dx + dz) * 5.2 + p2) * sin((dy - dx) * 4.6 + p1)
				disp = clampf(1.0 + bump * (0.62 * n1 + 0.38 * n2), 0.66, 1.34)
			var r_rad: float = maxf(0.0025, cp) * disp
			var y_val: float = dy * disp
			if y_val < 0.0 and flat_bottom > 0.0:
				y_val *= (1.0 - flat_bottom)
			var local := Vector3(r_rad * cos(theta) * radii.x, y_val * radii.y, r_rad * sin(theta) * radii.z)
			ring.append(center + b_rot * local)
		rings.append(ring)
	k.loft(rings, true, false, false, crease)


# 테이퍼링 + 뿌리 플레어 + 수피 요철이 있는 유기적 줄기/가지 관.
# parallel transport로 직교 프레임을 이어 가 급격한 방향 전환에서도 꼬임·뒤집힘을 방지한다.
static func _taper_tube(
	k: MeshKit,
	pts: Array,
	radii: Array,
	sides: int,
	root_flare: float = 0.0,
	bark_bump: float = 0.0,
	seed_val: int = 1,
	cap_bottom: bool = true,
	cap_top: bool = true,
	crease: float = 1.15
) -> void:
	var n_pts: int = pts.size()
	if n_pts < 2:
		return
	var rings: Array = []
	var prev_t := Vector3.ZERO
	var side_v := Vector3.RIGHT
	var top_v := Vector3.FORWARD
	var ph: float = float(seed_val * 29 % 199) * 0.03
	for i: int in range(n_pts):
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(n_pts - 1, i + 1)]
		var tang: Vector3 = (b - a).normalized()
		if tang.length_squared() < 1e-8:
			tang = Vector3.UP
		if i == 0:
			var ref := Vector3.RIGHT if absf(tang.x) < 0.85 else Vector3.FORWARD
			side_v = tang.cross(ref).normalized()
			top_v = tang.cross(side_v).normalized()
		else:
			var rot_axis: Vector3 = prev_t.cross(tang)
			var sin_a: float = rot_axis.length()
			if sin_a > 1e-5:
				var cos_a: float = clampf(prev_t.dot(tang), -1.0, 1.0)
				var q := Basis(rot_axis / sin_a, atan2(sin_a, cos_a))
				side_v = (q * side_v).normalized()
			side_v = (side_v - tang * side_v.dot(tang)).normalized()
			top_v = tang.cross(side_v).normalized()
		prev_t = tang
		var rad: float = float(radii[i])
		var ring: Array = []
		var t_norm: float = float(i) / float(n_pts - 1)
		for j: int in range(sides):
			var ang: float = TAU * float(j) / float(sides)
			var r_mod: float = 1.0
			# 밑동에서 뿌리 능선이 5갈래로 퍼져 지면에 안정적으로 박히게 한다
			if root_flare > 0.0 and i <= 1:
				var flare_w: float = 1.0 if i == 0 else 0.38
				var lobe: float = 0.5 + 0.5 * cos(ang * 5.0 + ph)
				r_mod += root_flare * flare_w * (0.35 + 0.65 * lobe)
			if bark_bump > 0.0:
				r_mod += bark_bump * sin(ang * 3.0 + t_norm * 7.0 + ph)
			var off: Vector3 = (side_v * cos(ang) + top_v * sin(ang)) * (rad * r_mod)
			ring.append((pts[i] as Vector3) + off)
		rings.append(ring)
	k.loft(rings, true, cap_bottom, cap_top, crease)


# 구름형 활엽수 잎 뭉치 배치: [center, radii, rot, color_idx(0=어둠,1=중간,2=밝음), seed] 목록.
static func _foliage_clusters(
	k: MeshKit,
	clusters: Array,
	palette: Array,
	lat_steps: int,
	lon_steps: int,
	bump: float,
	rough: float = 0.86,
	grime: float = 0.14,
	crease: float = 1.25,
	flat_bottom: float = 0.18
) -> void:
	for entry: Array in clusters:
		var c: Vector3 = entry[0]
		var r: Vector3 = entry[1]
		var rot: Vector3 = entry[2]
		var ci: int = int(entry[3])
		var sd: int = int(entry[4])
		var base_col: Color = palette[clampi(ci, 0, palette.size() - 1)]
		var shade: float = 0.86 + float((sd * 53) % 100) * 0.0028
		var h_shift: float = float((sd * 31) % 21 - 10) * 0.1
		k.paint(_tint_leaf(base_col, shade, h_shift), rough, 0.0, grime)
		_blob(k, c, r, lat_steps, lon_steps, bump, sd, crease, rot, flat_bottom)


# 잎 뭉치 원형 층을 결정적 난수로 자연스럽게 흩뿌린다(구슬 격자 느낌 방지).
static func _ring_blobs(
	out: Array,
	count: int,
	center_y: float,
	ring_r: float,
	blob_r: Vector3,
	ci_low: int,
	ci_high: int,
	seed_base: int,
	angle_offset: float = 0.0,
	y_jitter: float = 0.45,
	r_jitter: float = 0.25,
	offset_xz: Vector2 = Vector2.ZERO
) -> void:
	for i: int in range(count):
		var sd: int = seed_base + i * 17
		var h1: float = float((sd * 43) % 100) * 0.01 - 0.5
		var h2: float = float((sd * 79) % 100) * 0.01 - 0.5
		var h3: float = float((sd * 107) % 100) * 0.01 - 0.5
		var ang: float = angle_offset + TAU * float(i) / float(count) + h1 * 0.42
		var rr: float = ring_r * (1.0 + h2 * r_jitter)
		var pos := Vector3(offset_xz.x + cos(ang) * rr, center_y + h3 * y_jitter, offset_xz.y + sin(ang) * rr)
		var sc: float = 0.84 + float((sd * 61) % 100) * 0.0034
		var rad := Vector3(blob_r.x * sc, blob_r.y * (0.9 + h1 * 0.22), blob_r.z * sc)
		var rot := Vector3(h2 * 0.25, ang + h3 * 0.8, h1 * 0.22)
		var ci: int = ci_high if ((sd * 13) % 3 != 0) else ci_low
		out.append([pos, rad, rot, ci, sd])


# ===== 1. oak_a (14m, 웅장한 넓적 참나무) =====
static func _oak_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_OAK_DARK, LEAF_OAK_MID, LEAF_OAK_LIT]
	if k.lod == 2:
		# LOD 2: 4각 줄기(8) + 둥근 주 수관 3x5(30) + 상단 수관 3x5(30) = 68 tris
		k.paint(BARK_OAK, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.05, 8.2, 0.0)], [0.68, 0.28], 4, 0.30, 0.0, 1, false, false)
		k.paint(LEAF_OAK_MID, 0.88, 0.0, 0.14)
		_blob(k, Vector3(-0.2, 8.9, 0.1), Vector3(5.3, 3.2, 5.0), 3, 5, 0.14, 11, 1.25, Vector3.ZERO, 0.25)
		k.paint(LEAF_OAK_LIT, 0.86, 0.0, 0.12)
		_blob(k, Vector3(0.4, 11.4, -0.2), Vector3(3.8, 2.5, 3.6), 3, 5, 0.14, 17, 1.25, Vector3(0, 0.7, 0), 0.16)
		return

	if k.lod == 1:
		# LOD 1: 줄기 + 3 주가지 (~100) + 잎 뭉치 8개 3x6(288) = ~388 tris
		k.paint(BARK_OAK, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.08, 2.6, 0.05), Vector3(0.15, 5.4, 0.12), Vector3(0.05, 7.8, -0.05)], [0.66, 0.47, 0.36, 0.22], 6, 0.50, 0.04, 3, false, true)
		_taper_tube(k, [Vector3(0.12, 4.6, 0.10), Vector3(-1.5, 6.2, 0.8), Vector3(-2.9, 7.6, 1.3)], [0.28, 0.18, 0.10], 4, 0.0, 0.0, 5, false, true)
		_taper_tube(k, [Vector3(0.14, 5.0, 0.08), Vector3(1.6, 6.6, -0.7), Vector3(3.1, 8.1, -1.2)], [0.27, 0.17, 0.10], 4, 0.0, 0.0, 7, false, true)
		_taper_tube(k, [Vector3(0.10, 5.3, 0.02), Vector3(-0.3, 7.0, -1.6), Vector3(-0.5, 8.5, -2.7)], [0.23, 0.15, 0.09], 4, 0.0, 0.0, 9, false, true)
		var c1: Array = [
			[Vector3(0.0, 8.3, 0.1), Vector3(3.5, 2.3, 3.3), Vector3(0.0, 0.2, 0.0), 0, 21],
			[Vector3(-3.1, 8.2, 1.4), Vector3(2.9, 2.1, 2.7), Vector3(0.1, 0.6, 0.05), 1, 22],
			[Vector3(3.2, 8.6, -1.2), Vector3(2.9, 2.1, 2.7), Vector3(-0.1, 1.2, 0.0), 1, 23],
			[Vector3(-0.6, 8.6, -2.8), Vector3(2.7, 2.0, 2.5), Vector3(0.05, 2.1, -0.1), 0, 24],
			[Vector3(1.6, 8.7, 2.5), Vector3(2.6, 1.9, 2.4), Vector3(-0.08, 0.9, 0.1), 1, 25],
			[Vector3(-1.8, 10.6, -0.8), Vector3(2.8, 2.1, 2.7), Vector3(0.0, 1.5, 0.08), 2, 26],
			[Vector3(1.7, 10.9, 0.6), Vector3(2.8, 2.1, 2.6), Vector3(0.1, 2.4, -0.05), 2, 27],
			[Vector3(0.0, 12.1, -0.1), Vector3(2.6, 1.8, 2.5), Vector3(0.0, 0.4, 0.0), 2, 28],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.18, 0.86, 0.14, 1.25, 0.22)
		return

	# LOD 0: 굵은 뿌리 플레어 + 줄기 + 4 주가지 + 3 부가지 (~410) + 잎 뭉치 38개 4x7(2,128) ≈ 2,540 tris
	k.paint(BARK_OAK, 0.92, 0.0, 0.48)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.06, 1.1, 0.03),
		Vector3(0.14, 2.8, 0.08),
		Vector3(0.18, 4.7, 0.10),
		Vector3(0.08, 6.7, 0.0),
		Vector3(-0.06, 8.6, -0.15),
	], [0.74, 0.52, 0.45, 0.39, 0.28, 0.15], 9, 0.65, 0.07, 3, true, true)
	k.paint(BARK_OAK_DARK, 0.91, 0.0, 0.42)
	_taper_tube(k, [Vector3(0.14, 4.2, 0.09), Vector3(-1.2, 5.5, 0.7), Vector3(-2.6, 6.8, 1.3), Vector3(-4.0, 7.7, 1.8)], [0.30, 0.22, 0.15, 0.08], 7, 0.0, 0.04, 11, false, true)
	_taper_tube(k, [Vector3(0.16, 4.6, 0.08), Vector3(1.5, 5.9, -0.5), Vector3(2.9, 7.2, -1.1), Vector3(4.2, 8.1, -1.5)], [0.29, 0.21, 0.14, 0.08], 7, 0.0, 0.04, 13, false, true)
	_taper_tube(k, [Vector3(0.13, 5.0, 0.04), Vector3(-0.2, 6.4, -1.3), Vector3(-0.7, 7.6, -2.6), Vector3(-1.2, 8.5, -3.6)], [0.25, 0.18, 0.12, 0.07], 6, 0.0, 0.04, 17, false, true)
	_taper_tube(k, [Vector3(0.11, 5.3, 0.07), Vector3(0.9, 6.6, 1.3), Vector3(1.8, 7.7, 2.5), Vector3(2.4, 8.5, 3.5)], [0.24, 0.17, 0.11, 0.07], 6, 0.0, 0.04, 19, false, true)
	_taper_tube(k, [Vector3(-1.2, 5.5, 0.7), Vector3(-2.1, 7.0, -0.3), Vector3(-3.0, 8.3, -1.2)], [0.16, 0.11, 0.06], 5, 0.0, 0.0, 23, false, true)
	_taper_tube(k, [Vector3(1.5, 5.9, -0.5), Vector3(2.4, 7.3, 0.6), Vector3(3.2, 8.6, 1.5)], [0.15, 0.10, 0.06], 5, 0.0, 0.0, 29, false, true)
	_taper_tube(k, [Vector3(0.08, 6.7, 0.0), Vector3(0.8, 8.4, -0.4), Vector3(1.4, 10.0, -0.6)], [0.19, 0.13, 0.07], 5, 0.0, 0.0, 31, false, true)

	# 38개 크고 작은 불규칙 잎 뭉치(하단 그늘 → 중단 풍성한 외곽 → 상단 햇빛 → 최상단 잔가지 뭉치)
	var c0: Array = [
		[Vector3(0.0, 7.9, 0.0), Vector3(2.7, 1.8, 2.5), Vector3(0.0, 0.3, 0.0), 0, 101],
		[Vector3(-0.2, 10.6, 0.1), Vector3(2.3, 1.7, 2.2), Vector3(0.05, 1.2, 0.0), 1, 102],
		[Vector3(0.2, 12.6, -0.1), Vector3(1.6, 1.25, 1.5), Vector3(0.0, 2.1, 0.04), 2, 103],
	]
	_ring_blobs(c0, 7, 7.6, 2.8, Vector3(1.9, 1.4, 1.8), 0, 0, 110, 0.2, 0.55, 0.28)
	_ring_blobs(c0, 10, 8.9, 4.1, Vector3(1.8, 1.45, 1.7), 0, 1, 130, 0.55, 0.70, 0.26)
	_ring_blobs(c0, 9, 10.5, 3.0, Vector3(1.7, 1.4, 1.65), 1, 2, 155, 0.15, 0.65, 0.28)
	_ring_blobs(c0, 6, 11.8, 1.8, Vector3(1.45, 1.2, 1.4), 1, 2, 180, 0.70, 0.50, 0.25)
	_ring_blobs(c0, 3, 12.5, 0.95, Vector3(1.15, 1.0, 1.1), 2, 2, 195, 0.30, 0.35, 0.22)
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.86, 0.14, 1.28, 0.22)


# ===== 2. oak_b (14m, 비대칭 쌍둥이 수관 노거수 참나무) =====
static func _oak_b(k: MeshKit) -> void:
	var pal: Array = [LEAF_OAKB_DARK, LEAF_OAKB_MID, LEAF_OAKB_LIT]
	if k.lod == 2:
		k.paint(BARK_OAK_DARK, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(-0.2, 7.6, 0.1)], [0.72, 0.30], 4, 0.32, 0.0, 4, false, false)
		k.paint(LEAF_OAKB_MID, 0.88, 0.0, 0.14)
		_blob(k, Vector3(-2.1, 9.2, 0.5), Vector3(4.1, 2.9, 3.9), 3, 5, 0.15, 31, 1.25, Vector3(0.05, 0.3, 0), 0.22)
		k.paint(LEAF_OAKB_LIT, 0.86, 0.0, 0.12)
		_blob(k, Vector3(2.0, 10.6, -0.5), Vector3(3.9, 2.8, 3.7), 3, 5, 0.15, 37, 1.25, Vector3(-0.05, 1.1, 0), 0.20)
		return

	if k.lod == 1:
		k.paint(BARK_OAK_DARK, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(-0.18, 2.3, 0.08), Vector3(-0.30, 4.4, 0.12)], [0.72, 0.52, 0.42], 6, 0.50, 0.04, 6, false, true)
		_taper_tube(k, [Vector3(-0.28, 4.1, 0.10), Vector3(-1.8, 6.2, 0.9), Vector3(-3.3, 8.2, 1.4)], [0.32, 0.22, 0.11], 4, 0.0, 0.0, 8, false, true)
		_taper_tube(k, [Vector3(-0.25, 4.2, 0.10), Vector3(1.1, 6.5, -0.6), Vector3(2.5, 9.0, -1.1)], [0.30, 0.21, 0.11], 4, 0.0, 0.0, 10, false, true)
		_taper_tube(k, [Vector3(-0.28, 4.3, 0.12), Vector3(-0.4, 6.8, -1.8), Vector3(-0.7, 8.6, -3.0)], [0.22, 0.14, 0.08], 4, 0.0, 0.0, 12, false, true)
		var c1: Array = [
			[Vector3(-3.2, 8.4, 1.4), Vector3(3.1, 2.3, 2.9), Vector3(0.08, 0.4, 0.06), 1, 41],
			[Vector3(-1.2, 8.3, -2.5), Vector3(2.6, 2.0, 2.5), Vector3(-0.06, 1.2, 0.0), 0, 42],
			[Vector3(2.8, 9.1, -1.2), Vector3(3.2, 2.4, 2.9), Vector3(0.05, 1.9, -0.08), 1, 43],
			[Vector3(1.6, 8.4, 2.3), Vector3(2.5, 1.9, 2.4), Vector3(-0.1, 2.6, 0.06), 0, 44],
			[Vector3(-2.6, 10.5, 0.4), Vector3(2.8, 2.1, 2.6), Vector3(0.04, 0.8, -0.05), 2, 45],
			[Vector3(2.2, 11.3, -0.6), Vector3(2.9, 2.2, 2.7), Vector3(-0.08, 1.7, 0.05), 2, 46],
			[Vector3(0.2, 10.3, 0.2), Vector3(2.7, 2.0, 2.6), Vector3(0.0, 2.3, 0.0), 1, 47],
			[Vector3(1.2, 12.3, -0.3), Vector3(2.2, 1.6, 2.1), Vector3(0.05, 0.2, 0.05), 2, 48],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.19, 0.86, 0.14, 1.25, 0.22)
		return

	# LOD 0: 굵은 밑동이 4m에서 쌍둥이로 크게 갈라진 노거수 (줄기 ~420 + 잎 38개 ~2,128 ≈ 2,550 tris)
	k.paint(BARK_OAK_DARK, 0.92, 0.0, 0.50)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(-0.12, 1.3, 0.05),
		Vector3(-0.26, 2.8, 0.10),
		Vector3(-0.30, 4.3, 0.12),
	], [0.78, 0.56, 0.49, 0.45], 9, 0.68, 0.08, 14, true, true)
	k.paint(BARK_OAK, 0.91, 0.0, 0.44)
	_taper_tube(k, [Vector3(-0.30, 4.0, 0.12), Vector3(-1.5, 5.5, 0.7), Vector3(-2.9, 7.1, 1.2), Vector3(-4.1, 8.5, 1.7)], [0.35, 0.27, 0.20, 0.10], 7, 0.0, 0.05, 15, false, true)
	_taper_tube(k, [Vector3(-0.24, 4.1, 0.10), Vector3(1.0, 5.8, -0.4), Vector3(2.2, 7.7, -0.9), Vector3(3.2, 9.6, -1.2)], [0.34, 0.26, 0.19, 0.10], 7, 0.0, 0.05, 16, false, true)
	_taper_tube(k, [Vector3(-0.28, 4.2, 0.08), Vector3(-0.6, 5.8, -1.3), Vector3(-1.1, 7.3, -2.6), Vector3(-1.5, 8.5, -3.6)], [0.24, 0.18, 0.12, 0.07], 6, 0.0, 0.04, 18, false, true)
	_taper_tube(k, [Vector3(1.0, 5.8, -0.4), Vector3(1.6, 7.0, 1.1), Vector3(2.3, 8.1, 2.4)], [0.20, 0.14, 0.08], 6, 0.0, 0.0, 20, false, true)
	_taper_tube(k, [Vector3(-1.5, 5.5, 0.7), Vector3(-2.5, 7.2, -0.5), Vector3(-3.3, 8.8, -1.4)], [0.18, 0.13, 0.07], 5, 0.0, 0.0, 22, false, true)
	_taper_tube(k, [Vector3(2.2, 7.7, -0.9), Vector3(3.5, 8.7, 0.3), Vector3(4.4, 9.5, 1.1)], [0.16, 0.11, 0.06], 5, 0.0, 0.0, 24, false, true)

	# 왼쪽 낮은 수관(14개) + 중앙 연결(5개) + 오른쪽 높은 주봉 수관(19개) = 38개
	var c0: Array = [
		[Vector3(-3.7, 8.4, 1.1), Vector3(2.2, 1.55, 2.1), Vector3(0.05, 0.5, 0.0), 0, 201],
		[Vector3(-3.6, 10.3, 0.6), Vector3(1.65, 1.3, 1.6), Vector3(-0.04, 1.4, 0.05), 2, 202],
		[Vector3(0.1, 8.4, -0.2), Vector3(2.2, 1.6, 2.1), Vector3(0.0, 2.1, 0.0), 0, 203],
		[Vector3(-0.4, 9.7, -1.8), Vector3(2.0, 1.5, 1.9), Vector3(0.06, 0.9, -0.05), 1, 204],
		[Vector3(0.4, 9.4, 2.2), Vector3(1.9, 1.5, 1.85), Vector3(-0.05, 1.8, 0.05), 1, 205],
		[Vector3(-1.3, 8.2, -3.2), Vector3(1.85, 1.4, 1.8), Vector3(0.08, 2.6, -0.04), 0, 206],
		[Vector3(2.4, 9.5, -0.8), Vector3(2.3, 1.7, 2.2), Vector3(0.0, 0.2, 0.0), 1, 207],
		[Vector3(2.1, 12.6, -0.5), Vector3(1.55, 1.25, 1.5), Vector3(0.04, 1.3, -0.03), 2, 208],
	]
	_ring_blobs(c0, 7, 8.3, 2.45, Vector3(1.7, 1.3, 1.65), 0, 1, 215, 0.3, 0.55, 0.25, Vector2(-3.6, 1.0))
	_ring_blobs(c0, 5, 9.8, 1.55, Vector3(1.45, 1.2, 1.4), 1, 2, 235, 0.8, 0.45, 0.22, Vector2(-3.4, 0.7))
	_ring_blobs(c0, 8, 9.1, 2.8, Vector3(1.8, 1.45, 1.7), 0, 1, 255, 0.1, 0.65, 0.26, Vector2(2.4, -0.7))
	_ring_blobs(c0, 6, 10.9, 2.1, Vector3(1.65, 1.35, 1.6), 1, 2, 275, 0.6, 0.55, 0.24, Vector2(2.2, -0.6))
	_ring_blobs(c0, 4, 12.1, 1.2, Vector3(1.35, 1.15, 1.3), 2, 2, 295, 0.2, 0.40, 0.20, Vector2(2.0, -0.5))
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.86, 0.14, 1.28, 0.22)


# ===== 3. birch_a (12m, 흰 줄기 자작나무) =====
static func _birch_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_BIRCH_DARK, LEAF_BIRCH_MID, LEAF_BIRCH_LIT]
	if k.lod == 2:
		k.paint(BARK_BIRCH, 0.82, 0.0, 0.12)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.20, 7.0, -0.1)], [0.34, 0.14], 4, 0.22, 0.0, 7, false, false)
		k.paint(LEAF_BIRCH_MID, 0.84, 0.0, 0.10)
		_blob(k, Vector3(0.1, 7.4, 0.0), Vector3(2.9, 2.7, 2.8), 3, 5, 0.15, 51, 1.25, Vector3.ZERO, 0.12)
		k.paint(LEAF_BIRCH_LIT, 0.82, 0.0, 0.10)
		_blob(k, Vector3(0.2, 10.1, -0.1), Vector3(2.1, 2.0, 2.0), 3, 5, 0.15, 53, 1.25, Vector3(0, 0.6, 0), 0.10)
		return

	if k.lod == 1:
		k.paint(BARK_BIRCH_MARK, 0.90, 0.0, 0.40)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.05, 1.3, -0.02)], [0.38, 0.24], 5, 0.45, 0.05, 8, false, false)
		k.paint(BARK_BIRCH, 0.78, 0.0, 0.10)
		_taper_tube(k, [Vector3(0.05, 1.25, -0.02), Vector3(0.24, 4.3, -0.10), Vector3(0.32, 7.4, -0.05), Vector3(0.14, 10.2, 0.04)], [0.24, 0.19, 0.13, 0.06], 5, 0.0, 0.02, 9, false, true)
		_taper_tube(k, [Vector3(0.24, 4.4, -0.10), Vector3(-0.9, 6.2, 0.7), Vector3(-1.8, 7.8, 1.2)], [0.11, 0.08, 0.04], 4, 0.0, 0.0, 10, false, true)
		_taper_tube(k, [Vector3(0.28, 5.2, -0.08), Vector3(1.1, 7.0, -0.8), Vector3(1.9, 8.7, -1.2)], [0.10, 0.07, 0.04], 4, 0.0, 0.0, 11, false, true)
		var c1: Array = [
			[Vector3(-1.6, 6.5, 0.9), Vector3(1.9, 1.7, 1.8), Vector3(0.08, 0.5, 0.05), 0, 61],
			[Vector3(1.7, 7.0, -0.9), Vector3(1.9, 1.7, 1.8), Vector3(-0.06, 1.3, 0.04), 1, 62],
			[Vector3(-0.4, 7.2, -1.7), Vector3(1.8, 1.6, 1.7), Vector3(0.05, 2.0, -0.06), 0, 63],
			[Vector3(0.7, 7.5, 1.6), Vector3(1.8, 1.6, 1.7), Vector3(-0.08, 2.7, 0.05), 1, 64],
			[Vector3(-1.1, 9.0, 0.5), Vector3(1.8, 1.6, 1.7), Vector3(0.06, 0.9, -0.04), 2, 65],
			[Vector3(1.2, 9.3, -0.6), Vector3(1.8, 1.6, 1.7), Vector3(-0.05, 1.8, 0.06), 2, 66],
			[Vector3(0.0, 10.2, 0.0), Vector3(1.7, 1.5, 1.6), Vector3(0.0, 2.4, 0.0), 2, 67],
			[Vector3(0.1, 11.1, 0.0), Vector3(1.25, 1.1, 1.2), Vector3(0.04, 0.3, 0.04), 2, 68],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.19, 0.84, 0.10, 1.25, 0.12)
		return

	# LOD 0: 어두운 밑동 + 우아하게 휜 은백색 줄기 + 선명한 검은 수피 가로 띠 7개 + 가는 가지 + 36개 가벼운 잎 뭉치
	k.paint(BARK_BIRCH_MARK, 0.92, 0.0, 0.42)
	_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.04, 0.7, -0.02), Vector3(0.08, 1.35, -0.04)], [0.40, 0.27, 0.24], 8, 0.52, 0.06, 30, true, false)
	k.paint(BARK_BIRCH, 0.76, 0.0, 0.08)
	_taper_tube(k, [
		Vector3(0.08, 1.30, -0.04),
		Vector3(0.22, 3.0, -0.10),
		Vector3(0.32, 4.9, -0.11),
		Vector3(0.30, 6.9, -0.05),
		Vector3(0.20, 8.8, 0.02),
		Vector3(0.08, 10.7, 0.06),
	], [0.24, 0.21, 0.175, 0.135, 0.09, 0.04], 8, 0.0, 0.02, 31, false, true)
	# 자작나무 특유의 검은 가로 껍질 띠 (멀리서도 읽히도록 두께·간격 보강)
	k.paint(BARK_BIRCH_MARK, 0.88, 0.0, 0.20)
	for band: Array in [
		[Vector3(0.13, 1.9, -0.06), 0.238, 0.14],
		[Vector3(0.19, 2.6, -0.09), 0.226, 0.11],
		[Vector3(0.25, 3.5, -0.10), 0.208, 0.15],
		[Vector3(0.29, 4.3, -0.11), 0.192, 0.12],
		[Vector3(0.32, 5.1, -0.10), 0.178, 0.14],
		[Vector3(0.31, 6.0, -0.08), 0.160, 0.12],
		[Vector3(0.29, 6.9, -0.05), 0.145, 0.11],
	]:
		var bp: Vector3 = band[0]
		var br: float = float(band[1])
		var bh: float = float(band[2])
		_taper_tube(k, [bp - Vector3(0, bh * 0.5, 0), bp + Vector3(0, bh * 0.5, 0)], [br, br * 0.98], 7, 0.0, 0.03, int(bp.y * 10.0), false, false, 0.7)
	# 흰 주가지 5갈래
	k.paint(BARK_BIRCH, 0.78, 0.0, 0.08)
	_taper_tube(k, [Vector3(0.29, 4.0, -0.10), Vector3(-0.6, 5.3, 0.5), Vector3(-1.6, 6.7, 1.1), Vector3(-2.3, 7.8, 1.4)], [0.115, 0.085, 0.055, 0.03], 6, 0.0, 0.0, 32, false, true)
	_taper_tube(k, [Vector3(0.32, 4.6, -0.10), Vector3(1.1, 6.0, -0.6), Vector3(1.9, 7.5, -1.1), Vector3(2.5, 8.7, -1.4)], [0.11, 0.08, 0.05, 0.03], 6, 0.0, 0.0, 33, false, true)
	_taper_tube(k, [Vector3(0.31, 5.4, -0.09), Vector3(-0.3, 6.7, -1.1), Vector3(-0.8, 8.0, -1.9)], [0.095, 0.065, 0.035], 5, 0.0, 0.0, 34, false, true)
	_taper_tube(k, [Vector3(0.30, 5.9, -0.07), Vector3(0.7, 7.1, 1.0), Vector3(1.1, 8.3, 1.9)], [0.09, 0.06, 0.03], 5, 0.0, 0.0, 35, false, true)
	_taper_tube(k, [Vector3(0.25, 7.4, -0.02), Vector3(-0.8, 8.9, 0.4), Vector3(-1.4, 10.0, 0.6)], [0.075, 0.05, 0.025], 5, 0.0, 0.0, 36, false, true)

	# 성글고 가벼운 작은 잎 뭉치 36개 (높이 ~12.2m)
	var c0: Array = [
		[Vector3(0.2, 7.6, -0.05), Vector3(1.3, 1.15, 1.25), Vector3(0.0, 0.4, 0.0), 0, 301],
		[Vector3(0.15, 9.6, 0.0), Vector3(1.25, 1.15, 1.2), Vector3(0.04, 1.5, -0.04), 1, 302],
		[Vector3(0.1, 11.4, 0.02), Vector3(0.85, 0.85, 0.85), Vector3(-0.04, 2.2, 0.03), 2, 303],
	]
	_ring_blobs(c0, 6, 6.2, 1.85, Vector3(1.15, 1.0, 1.1), 0, 1, 310, 0.25, 0.65, 0.28, Vector2(0.15, -0.05))
	_ring_blobs(c0, 9, 7.5, 2.25, Vector3(1.2, 1.05, 1.15), 0, 1, 330, 0.60, 0.70, 0.30, Vector2(0.18, -0.04))
	_ring_blobs(c0, 8, 8.9, 1.85, Vector3(1.15, 1.05, 1.1), 1, 2, 355, 0.10, 0.60, 0.28, Vector2(0.15, 0.0))
	_ring_blobs(c0, 6, 10.1, 1.25, Vector3(1.05, 0.95, 1.0), 1, 2, 380, 0.50, 0.45, 0.25, Vector2(0.12, 0.02))
	_ring_blobs(c0, 4, 11.0, 0.65, Vector3(0.85, 0.80, 0.82), 2, 2, 395, 0.20, 0.35, 0.22, Vector2(0.10, 0.02))
	_foliage_clusters(k, c0, pal, 4, 7, 0.23, 0.84, 0.10, 1.28, 0.10)


# ===== 4. poplar_a (18m, 길쭉한 촛불형 미루나무/포플러) =====
static func _poplar_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_POPLAR_DARK, LEAF_POPLAR_MID, LEAF_POPLAR_LIT]
	if k.lod == 2:
		k.paint(BARK_POPLAR, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0, 5.8, 0)], [0.46, 0.22], 4, 0.28, 0.0, 12, false, false)
		k.paint(LEAF_POPLAR_MID, 0.86, 0.0, 0.12)
		_blob(k, Vector3(0.0, 9.2, 0.0), Vector3(2.2, 5.4, 2.2), 3, 5, 0.12, 71, 1.25, Vector3.ZERO, 0.06)
		k.paint(LEAF_POPLAR_LIT, 0.84, 0.0, 0.10)
		_blob(k, Vector3(0.04, 14.9, -0.04), Vector3(1.4, 3.2, 1.4), 3, 5, 0.12, 73, 1.25, Vector3(0, 0.5, 0), 0.0)
		return

	if k.lod == 1:
		k.paint(BARK_POPLAR, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.04, 3.4, 0.02), Vector3(0.06, 9.5, -0.02), Vector3(0.0, 15.2, 0.0)], [0.48, 0.32, 0.19, 0.06], 5, 0.45, 0.04, 13, false, true)
		var c1: Array = [
			[Vector3(-0.6, 5.5, 0.5), Vector3(1.5, 1.9, 1.45), Vector3(0.05, 0.3, 0.04), 0, 81],
			[Vector3(0.65, 6.2, -0.5), Vector3(1.5, 1.9, 1.45), Vector3(-0.04, 1.2, -0.05), 0, 82],
			[Vector3(-0.7, 8.3, -0.6), Vector3(1.6, 2.0, 1.55), Vector3(0.06, 2.0, 0.04), 1, 83],
			[Vector3(0.7, 9.0, 0.6), Vector3(1.6, 2.0, 1.55), Vector3(-0.06, 2.8, -0.05), 1, 84],
			[Vector3(-0.5, 11.4, 0.4), Vector3(1.45, 1.9, 1.4), Vector3(0.04, 0.8, 0.06), 1, 85],
			[Vector3(0.5, 12.2, -0.4), Vector3(1.4, 1.85, 1.35), Vector3(-0.05, 1.7, -0.04), 2, 86],
			[Vector3(0.0, 14.5, 0.1), Vector3(1.2, 1.8, 1.2), Vector3(0.03, 2.5, 0.03), 2, 87],
			[Vector3(0.0, 16.7, 0.0), Vector3(0.80, 1.35, 0.80), Vector3(0.0, 0.4, 0.0), 2, 88],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.17, 0.85, 0.12, 1.25, 0.06)
		return

	# LOD 0: 꼿꼿한 줄기 + 바짝 위로 오르는 4가지 + 40개 자연 비율 잎 뭉치(알약 느낌 제거, 높이 18m)
	k.paint(BARK_POPLAR, 0.92, 0.0, 0.48)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.02, 1.5, 0.01),
		Vector3(0.05, 4.2, 0.03),
		Vector3(0.07, 8.0, 0.0),
		Vector3(0.04, 12.0, -0.03),
		Vector3(0.0, 15.8, 0.0),
	], [0.50, 0.36, 0.30, 0.22, 0.13, 0.05], 8, 0.55, 0.06, 40, true, true)
	_taper_tube(k, [Vector3(0.04, 3.0, 0.02), Vector3(-0.7, 5.2, 0.5), Vector3(-1.1, 8.2, 0.7)], [0.16, 0.11, 0.05], 5, 0.0, 0.0, 41, false, true)
	_taper_tube(k, [Vector3(0.05, 3.4, 0.02), Vector3(0.7, 5.8, -0.5), Vector3(1.1, 8.8, -0.8)], [0.16, 0.11, 0.05], 5, 0.0, 0.0, 42, false, true)
	_taper_tube(k, [Vector3(0.06, 4.2, 0.01), Vector3(-0.5, 6.8, -0.8), Vector3(-0.9, 10.2, -1.0)], [0.14, 0.09, 0.04], 5, 0.0, 0.0, 43, false, true)
	_taper_tube(k, [Vector3(0.06, 4.8, 0.01), Vector3(0.5, 7.6, 0.8), Vector3(0.9, 11.0, 1.0)], [0.14, 0.09, 0.04], 5, 0.0, 0.0, 44, false, true)

	# 42개 잎 뭉치를 나선형으로 촘촘히 겹쳐 층 경계 없이 매끄러운 촛불 실루엣 형성
	var c0: Array = [
		[Vector3(0.0, 7.6, 0.0), Vector3(1.35, 1.5, 1.35), Vector3(0.0, 0.5, 0.0), 0, 401],
		[Vector3(0.0, 11.4, 0.0), Vector3(1.2, 1.45, 1.2), Vector3(0.0, 1.4, 0.0), 1, 402],
		[Vector3(0.0, 16.4, 0.0), Vector3(0.66, 0.92, 0.66), Vector3(0.0, 2.1, 0.0), 2, 403],
		[Vector3(0.0, 17.35, 0.0), Vector3(0.42, 0.72, 0.42), Vector3(0.0, 0.8, 0.0), 2, 404],
	]
	for idx: int in range(38):
		var t: float = float(idx) / 37.0
		var y_pos: float = lerpf(4.4, 16.1, t)
		# 0.28 지점(~7.7m)이 가장 두껍고 위아래로 자연스럽게 좁아지는 포플러 윤곽
		var env: float = sin(pow(t, 0.78) * PI)
		var ring_rad: float = 0.28 + 1.18 * env
		var ang: float = float(idx) * 2.3999632 + 0.4  # 황금각 나선 배치로 가로 마디 제거
		var sd: int = 410 + idx * 13
		var h1: float = float((sd * 37) % 100) * 0.01 - 0.5
		var h2: float = float((sd * 73) % 100) * 0.01 - 0.5
		var br: float = 0.62 + 0.56 * env + h1 * 0.14
		var pos := Vector3(cos(ang) * ring_rad, y_pos + h2 * 0.35, sin(ang) * ring_rad)
		var rad := Vector3(br, br * 1.24, br * 0.96)
		var ci: int = 0 if t < 0.28 else (1 if t < 0.68 else 2)
		if (sd % 5) == 0 and ci < 2:
			ci += 1
		c0.append([pos, rad, Vector3(h1 * 0.2, ang, h2 * 0.2), ci, sd])
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.85, 0.12, 1.28, 0.08)


# ===== 5. maple_a (11m, 화려한 단풍색 단풍나무) =====
static func _maple_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_MAPLE_DEEP, LEAF_MAPLE_RED, LEAF_MAPLE_ORANGE, LEAF_MAPLE_GOLD]
	if k.lod == 2:
		k.paint(BARK_MAPLE, 0.90, 0.0, 0.40)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.05, 6.2, 0)], [0.50, 0.20], 4, 0.28, 0.0, 15, false, false)
		k.paint(LEAF_MAPLE_RED, 0.84, 0.0, 0.12)
		_blob(k, Vector3(0.0, 6.7, 0.0), Vector3(4.3, 2.5, 4.1), 3, 5, 0.14, 91, 1.25, Vector3.ZERO, 0.24)
		k.paint(LEAF_MAPLE_ORANGE, 0.82, 0.0, 0.10)
		_blob(k, Vector3(0.2, 8.9, -0.1), Vector3(3.1, 2.0, 3.0), 3, 5, 0.14, 93, 1.25, Vector3(0, 0.6, 0), 0.16)
		return

	if k.lod == 1:
		k.paint(BARK_MAPLE, 0.90, 0.0, 0.42)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.04, 1.9, 0.04), Vector3(0.08, 3.8, 0.06)], [0.52, 0.35, 0.26], 6, 0.46, 0.03, 16, false, true)
		_taper_tube(k, [Vector3(0.07, 3.5, 0.05), Vector3(-1.3, 5.0, 0.7), Vector3(-2.4, 6.2, 1.2)], [0.20, 0.13, 0.07], 4, 0.0, 0.0, 17, false, true)
		_taper_tube(k, [Vector3(0.08, 3.6, 0.05), Vector3(1.3, 5.2, -0.6), Vector3(2.4, 6.4, -1.1)], [0.19, 0.13, 0.07], 4, 0.0, 0.0, 18, false, true)
		_taper_tube(k, [Vector3(0.07, 3.7, 0.04), Vector3(-0.2, 5.3, -1.3), Vector3(-0.5, 6.5, -2.2)], [0.17, 0.11, 0.06], 4, 0.0, 0.0, 19, false, true)
		var c1: Array = [
			[Vector3(0.0, 6.1, 0.0), Vector3(2.8, 1.8, 2.7), Vector3(0.0, 0.2, 0.0), 0, 101],
			[Vector3(-2.5, 6.3, 1.1), Vector3(2.3, 1.7, 2.2), Vector3(0.08, 0.7, 0.05), 1, 102],
			[Vector3(2.5, 6.5, -1.0), Vector3(2.4, 1.7, 2.2), Vector3(-0.08, 1.4, -0.05), 1, 103],
			[Vector3(-0.5, 6.5, -2.3), Vector3(2.2, 1.6, 2.1), Vector3(0.05, 2.2, -0.06), 1, 104],
			[Vector3(1.2, 6.6, 2.0), Vector3(2.2, 1.6, 2.1), Vector3(-0.06, 2.9, 0.06), 2, 105],
			[Vector3(-1.4, 8.1, -0.6), Vector3(2.3, 1.7, 2.2), Vector3(0.06, 1.1, -0.04), 2, 106],
			[Vector3(1.4, 8.3, 0.6), Vector3(2.3, 1.7, 2.2), Vector3(-0.05, 2.0, 0.05), 3, 107],
			[Vector3(0.0, 9.4, 0.0), Vector3(2.0, 1.45, 1.9), Vector3(0.0, 0.5, 0.0), 3, 108],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.18, 0.84, 0.11, 1.25, 0.22)
		return

	# LOD 0: 매끈한 회갈색 줄기 + 4갈래 주가지 + 2 부가지 + 37개 진홍~금빛 단풍 잎 뭉치 (높이 ~11m)
	k.paint(BARK_MAPLE, 0.89, 0.0, 0.40)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.03, 1.0, 0.02),
		Vector3(0.06, 2.4, 0.05),
		Vector3(0.08, 3.8, 0.06),
		Vector3(0.02, 5.4, 0.0),
	], [0.55, 0.39, 0.32, 0.26, 0.16], 8, 0.55, 0.04, 50, true, true)
	_taper_tube(k, [Vector3(0.07, 3.4, 0.05), Vector3(-1.0, 4.6, 0.6), Vector3(-2.1, 5.6, 1.1), Vector3(-3.0, 6.4, 1.5)], [0.22, 0.16, 0.11, 0.06], 7, 0.0, 0.03, 51, false, true)
	_taper_tube(k, [Vector3(0.08, 3.5, 0.05), Vector3(1.1, 4.7, -0.5), Vector3(2.2, 5.8, -1.0), Vector3(3.1, 6.6, -1.4)], [0.21, 0.15, 0.10, 0.06], 7, 0.0, 0.03, 52, false, true)
	_taper_tube(k, [Vector3(0.06, 3.7, 0.03), Vector3(-0.3, 4.9, -1.0), Vector3(-0.8, 5.9, -2.0), Vector3(-1.2, 6.7, -2.8)], [0.18, 0.13, 0.09, 0.05], 6, 0.0, 0.0, 53, false, true)
	_taper_tube(k, [Vector3(0.06, 3.8, 0.05), Vector3(0.7, 5.0, 1.1), Vector3(1.4, 6.0, 2.0), Vector3(1.9, 6.8, 2.8)], [0.17, 0.12, 0.08, 0.05], 6, 0.0, 0.0, 54, false, true)
	_taper_tube(k, [Vector3(0.02, 5.4, 0.0), Vector3(-0.6, 6.8, -0.5), Vector3(-1.1, 8.0, -0.9)], [0.13, 0.09, 0.05], 5, 0.0, 0.0, 55, false, true)
	_taper_tube(k, [Vector3(0.02, 5.4, 0.0), Vector3(0.7, 6.9, 0.4), Vector3(1.3, 8.1, 0.7)], [0.13, 0.09, 0.05], 5, 0.0, 0.0, 56, false, true)

	var c0: Array = [
		[Vector3(0.0, 6.0, 0.0), Vector3(2.1, 1.4, 2.0), Vector3(0.0, 0.3, 0.0), 0, 501],
		[Vector3(0.0, 8.4, 0.0), Vector3(1.9, 1.4, 1.85), Vector3(0.04, 1.5, -0.04), 2, 502],
		[Vector3(0.0, 9.9, -0.1), Vector3(1.3, 1.05, 1.25), Vector3(0.0, 2.4, 0.03), 3, 503],
	]
	_ring_blobs(c0, 7, 5.9, 2.3, Vector3(1.55, 1.15, 1.5), 0, 1, 510, 0.15, 0.45, 0.26)
	_ring_blobs(c0, 10, 7.0, 3.3, Vector3(1.55, 1.2, 1.5), 1, 2, 530, 0.50, 0.55, 0.25)
	_ring_blobs(c0, 8, 8.2, 2.35, Vector3(1.45, 1.18, 1.4), 1, 3, 555, 0.20, 0.50, 0.25)
	_ring_blobs(c0, 6, 9.2, 1.45, Vector3(1.25, 1.05, 1.2), 2, 3, 580, 0.70, 0.40, 0.22)
	_ring_blobs(c0, 3, 9.8, 0.72, Vector3(1.0, 0.88, 0.95), 2, 3, 595, 0.30, 0.30, 0.20)
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.84, 0.11, 1.28, 0.24)


# ===== 침엽수·야자 전용 헬퍼 =====

# 별형으로 갈라져 끝이 살짝 처진 바늘잎나무 윤생 가지층(단순 원뿔이 아닌 들쭉날쭉 침엽 실루엣).
# 삼각형 수 = (3 또는 4) * lon_steps * 2.
static func _conifer_whorl(
	k: MeshKit,
	center: Vector3,
	radius: float,
	height: float,
	lobes: int,
	droop: float,
	lon_steps: int,
	seed_val: int,
	tilt: Vector3 = Vector3.ZERO,
	simple: bool = false
) -> void:
	var b_rot := Basis.from_euler(tilt)
	var ph: float = float(seed_val * 41 % 313) * 0.02
	var ph2: float = float(seed_val * 83 % 313) * 0.02
	var rings: Array = []
	var profile: Array = [
		[-height * 0.18, 0.004, 0.0, 0.0],
		[-droop * 0.65, 0.68, 0.35, 0.55],
		[0.0, 1.0, 1.0, 1.0],
		[height * 0.48, 0.54, 0.45, 0.25],
		[height, 0.004, 0.0, 0.0],
	] if not simple else [
		[-height * 0.15, 0.004, 0.0, 0.0],
		[-droop * 0.4, 1.0, 0.85, 0.8],
		[height * 0.45, 0.52, 0.35, 0.2],
		[height, 0.004, 0.0, 0.0],
	]
	for pr: Array in profile:
		var y_base: float = float(pr[0])
		var r_base: float = float(pr[1])
		var lobe_w: float = float(pr[2])
		var droop_w: float = float(pr[3])
		var ring: Array = []
		for j: int in range(lon_steps):
			var ang: float = TAU * float(j) / float(lon_steps)
			var lv: float = 0.5 + 0.5 * cos(ang * float(lobes) + ph)
			var asym: float = 1.0 + 0.14 * sin(ang * 2.0 + ph2) + 0.09 * cos(ang * 3.0 - ph)
			var r_mod: float = (1.0 - 0.44 * lobe_w) + 0.44 * lobe_w * pow(lv, 1.25)
			var rr: float = maxf(0.003, radius * r_base * r_mod * asym)
			var yy: float = y_base - droop * droop_w * (0.25 + 0.75 * lv)
			if r_base < 0.02:
				rr = 0.003
				yy = y_base
			ring.append(center + b_rot * Vector3(cos(ang) * rr, yy, sin(ang) * rr))
		rings.append(ring)
	k.loft(rings, true, false, false, 1.05)


# 아치형 3D V-단면 깃꼴 야자 잎줄기(종이판이 아닌 닫힌 입체 날개).
static func _palm_frond(
	k: MeshKit,
	origin: Vector3,
	yaw: float,
	pitch: float,
	length: float,
	width: float,
	droop: float,
	segs_len: int,
	ring_pts: int,
	seed_val: int
) -> void:
	var dir_xz := Vector3(cos(yaw), 0.0, sin(yaw))
	var right_xz := Vector3(-sin(yaw), 0.0, cos(yaw))
	var ph: float = float(seed_val * 37 % 197) * 0.03
	var rings: Array = []
	for i: int in range(segs_len + 1):
		var t: float = float(i) / float(segs_len)
		# 처음엔 위로 솟았다가 포물선으로 우아하게 아래로 휘어지는 곡선
		var fwd: float = length * t
		var y_arc: float = length * sin(pitch) * t - droop * t * t * (0.55 + 0.45 * t)
		var sway: float = sin(t * PI + ph) * 0.14 * length * t
		var pos: Vector3 = origin + dir_xz * fwd + Vector3(0.0, y_arc, 0.0) + right_xz * sway
		var dt: float = 0.01
		var t2: float = minf(1.0, t + dt)
		var y2: float = length * sin(pitch) * t2 - droop * t2 * t2 * (0.55 + 0.45 * t2)
		var tang: Vector3 = (dir_xz * (length * (t2 - t)) + Vector3(0.0, y2 - y_arc, 0.0)).normalized()
		if i == segs_len:
			var t0: float = maxf(0.0, t - dt)
			var y0: float = length * sin(pitch) * t0 - droop * t0 * t0 * (0.55 + 0.45 * t0)
			tang = (dir_xz * (length * (t - t0)) + Vector3(0.0, y_arc - y0, 0.0)).normalized()
		var up_v: Vector3 = right_xz.cross(tang).normalized()
		var is_end: bool = i == 0 or i == segs_len
		var w_env: float = sin(pow(t, 0.68) * PI)
		var serrate: float = 0.64 + 0.36 * absf(sin(t * PI * 6.5 + ph))
		var hw: float = 0.004 if is_end else maxf(0.05, width * 0.5 * w_env * serrate)
		var th: float = 0.004 if is_end else maxf(0.03, 0.085 * (1.0 - 0.60 * t))
		var wd: float = 0.0 if is_end else hw * 0.42
		var ring: Array = []
		if ring_pts == 6:
			ring = [
				pos + up_v * th,
				pos - right_xz * (hw * 0.52) + up_v * (th * 0.45),
				pos - right_xz * hw - up_v * wd,
				pos - up_v * (th * 0.85),
				pos + right_xz * hw - up_v * wd,
				pos + right_xz * (hw * 0.52) + up_v * (th * 0.45),
			]
		elif ring_pts == 4:
			ring = [
				pos + up_v * th,
				pos - right_xz * hw - up_v * wd,
				pos - up_v * (th * 0.85),
				pos + right_xz * hw - up_v * wd,
			]
		else:
			ring = [
				pos + up_v * th,
				pos - right_xz * hw - up_v * (wd * 0.7),
				pos + right_xz * hw - up_v * (wd * 0.7),
			]
		rings.append(ring)
	k.loft(rings, true, false, false, 0.95)


# ===== 6. spruce_a (17m, 풍성한 북유럽 가문비나무) =====
static func _spruce_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_SPRUCE_DARK, LEAF_SPRUCE_MID, LEAF_SPRUCE_LIT]
	if k.lod == 2:
		# 줄기 4각(8) + 하단 층 3x5(30) + 상단 층 2x5(20) = 58 tris
		k.paint(BARK_SPRUCE, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0, 5.0, 0)], [0.44, 0.24], 4, 0.25, 0.0, 61, false, false)
		k.paint(LEAF_SPRUCE_DARK, 0.88, 0.0, 0.14)
		_conifer_whorl(k, Vector3(0, 3.6, 0), 3.4, 8.2, 5, 0.7, 5, 62, Vector3.ZERO, true)
		k.paint(LEAF_SPRUCE_LIT, 0.86, 0.0, 0.12)
		_conifer_whorl(k, Vector3(0, 8.4, 0), 2.3, 8.6, 5, 0.45, 5, 63, Vector3(0, 0.6, 0), true)
		return

	if k.lod == 1:
		k.paint(BARK_SPRUCE, 0.92, 0.0, 0.45)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.03, 4.5, 0), Vector3(0, 13.0, 0)], [0.46, 0.28, 0.08], 5, 0.40, 0.03, 64, false, true)
		for idx: int in range(5):
			var t: float = float(idx) / 4.0
			var y: float = lerpf(2.8, 12.2, t)
			var r: float = lerpf(3.4, 1.15, t)
			var h: float = lerpf(3.8, 4.8, t)
			var ci: int = 0 if idx < 2 else (1 if idx < 4 else 2)
			k.paint(_tint_leaf(pal[ci], 0.92 + float(idx) * 0.03, float(idx % 3 - 1) * 0.4), 0.87, 0.0, 0.14)
			_conifer_whorl(k, Vector3(0, y, 0), r, h, 6, lerpf(0.85, 0.25, t), 10, 65 + idx * 7, Vector3(0, float(idx) * 0.85, 0), true)
		return

	# LOD 0: 뿌리 플레어 곧은 줄기 + 14겹 들쭉날쭉 처진 윤생층 + 첨탑 (≈ 2,170 tris)
	k.paint(BARK_SPRUCE, 0.92, 0.0, 0.50)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.02, 1.4, 0.01),
		Vector3(0.05, 4.5, 0.02),
		Vector3(0.03, 9.5, -0.02),
		Vector3(0.0, 15.2, 0.0),
	], [0.48, 0.34, 0.26, 0.15, 0.04], 7, 0.52, 0.05, 601, true, true)
	# 아랫줄기 마른 가지 그루터기 2개
	_taper_tube(k, [Vector3(0.03, 1.7, 0.01), Vector3(0.7, 1.5, 0.5)], [0.07, 0.025], 5, 0.0, 0.0, 602, false, true)
	_taper_tube(k, [Vector3(0.03, 2.0, 0.01), Vector3(-0.6, 1.8, -0.4)], [0.065, 0.025], 5, 0.0, 0.0, 603, false, true)
	# 14겹 침엽 윤생층 (높이 2.1m → 15.3m, 꼭대기 17.1m)
	for idx: int in range(14):
		var t: float = float(idx) / 13.0
		var y: float = lerpf(2.3, 15.1, t)
		var r: float = lerpf(3.45, 0.52, pow(t, 0.92)) * (0.93 + 0.14 * sin(float(idx) * 2.1))
		var h: float = lerpf(2.1, 1.9, t)
		var lobes: int = 7 if idx < 5 else (6 if idx < 11 else 5)
		var droop: float = lerpf(0.95, 0.18, t)
		var ci: int = 0 if idx < 4 else (1 if idx < 10 else 2)
		var sd: int = 610 + idx * 19
		var shade: float = 0.88 + float((sd * 37) % 100) * 0.0024
		var h_shift: float = float((sd * 23) % 15 - 7) * 0.08
		var tilt := Vector3(sin(float(idx) * 1.7) * 0.05, float(idx) * 2.39996, cos(float(idx) * 1.3) * 0.05)
		k.paint(_tint_leaf(pal[ci], shade, h_shift), 0.88, 0.0, 0.14)
		_conifer_whorl(k, Vector3(0.03 * (1.0 - t), y, 0.0), r, h, lobes, droop, 18, sd, tilt, false)
	# 꼭대기 뾰족한 침엽 새순 첨탑
	k.paint(LEAF_SPRUCE_LIT, 0.85, 0.0, 0.10)
	_conifer_whorl(k, Vector3(0, 15.6, 0), 0.42, 1.55, 5, 0.08, 10, 699, Vector3.ZERO, true)


# ===== 7. spruce_b (17m, 고산 노목 블루 스프루스 — 드러난 아랫줄기, 비대칭 수관) =====
static func _spruce_b(k: MeshKit) -> void:
	var pal: Array = [LEAF_BSPRUCE_DARK, LEAF_BSPRUCE_MID, LEAF_BSPRUCE_LIT]
	if k.lod == 2:
		k.paint(BARK_SPRUCE, 0.92, 0.0, 0.48)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.18, 6.2, -0.08)], [0.48, 0.24], 4, 0.30, 0.0, 71, false, false)
		k.paint(LEAF_BSPRUCE_DARK, 0.88, 0.0, 0.14)
		_conifer_whorl(k, Vector3(0.16, 5.2, -0.06), 3.1, 7.4, 5, 0.8, 5, 72, Vector3(0.04, 0.2, -0.03), true)
		k.paint(LEAF_BSPRUCE_LIT, 0.86, 0.0, 0.12)
		_conifer_whorl(k, Vector3(0.05, 9.5, 0.0), 2.05, 7.5, 5, 0.40, 5, 73, Vector3(-0.03, 1.0, 0.04), true)
		return

	if k.lod == 1:
		k.paint(BARK_SPRUCE, 0.92, 0.0, 0.48)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.18, 4.8, -0.08), Vector3(0.12, 10.2, -0.04), Vector3(-0.05, 14.5, 0.05)], [0.50, 0.30, 0.17, 0.06], 5, 0.45, 0.04, 74, false, true)
		for idx: int in range(5):
			var t: float = float(idx) / 4.0
			var y: float = lerpf(4.6, 13.0, t)
			var r: float = lerpf(3.2, 1.05, t)
			var h: float = lerpf(3.2, 4.0, t)
			var ox: float = lerpf(0.22, -0.05, t)
			var ci: int = 0 if idx < 2 else (1 if idx < 4 else 2)
			k.paint(_tint_leaf(pal[ci], 0.92 + float(idx) * 0.03, float(idx % 3 - 1) * 0.3), 0.87, 0.0, 0.14)
			_conifer_whorl(k, Vector3(ox, y, -0.05 * (1.0 - t)), r, h, 6, lerpf(0.9, 0.25, t), 10, 75 + idx * 9, Vector3(0.04, float(idx) * 1.1, -0.04), true)
		return

	# LOD 0: 하단 4m가 훤히 드러난 휜 노목 줄기 + 마른 가지 4개 + 불규칙 13겹 블루 스프루스 수관
	k.paint(BARK_SPRUCE, 0.93, 0.0, 0.52)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.08, 1.6, -0.03),
		Vector3(0.22, 4.4, -0.10),
		Vector3(0.18, 8.2, -0.06),
		Vector3(0.04, 12.0, 0.02),
		Vector3(-0.08, 15.6, 0.06),
	], [0.52, 0.37, 0.29, 0.20, 0.12, 0.04], 7, 0.58, 0.06, 701, true, true)
	# 고산 노목의 부러진 마른 아랫가지들
	for dead: Array in [
		[Vector3(0.12, 2.2, -0.05), Vector3(1.1, 1.85, 0.6), 0.08],
		[Vector3(0.17, 2.9, -0.07), Vector3(-1.0, 2.6, 0.7), 0.075],
		[Vector3(0.20, 3.6, -0.09), Vector3(0.4, 3.3, -1.1), 0.07],
		[Vector3(0.21, 4.1, -0.10), Vector3(-0.9, 3.9, -0.6), 0.065],
	]:
		_taper_tube(k, [dead[0], dead[1]], [float(dead[2]), 0.022], 5, 0.0, 0.0, int((dead[0] as Vector3).y * 10.0), false, true)
	# 13겹 불규칙 청회녹색 윤생층 (4.3m → 15.6m, 꼭대기 17.1m)
	for idx: int in range(13):
		var t: float = float(idx) / 12.0
		var y: float = lerpf(4.4, 15.4, t)
		var pulse: float = 0.84 + 0.30 * absf(sin(float(idx) * 1.9 + 0.5))
		var r: float = lerpf(3.25, 0.48, pow(t, 0.88)) * pulse
		var h: float = lerpf(1.9, 1.65, t)
		var lobes: int = 6 if idx < 8 else 5
		var droop: float = lerpf(1.05, 0.20, t)
		var ox: float = lerpf(0.22, -0.08, t) + sin(float(idx) * 2.5) * 0.14
		var oz: float = lerpf(-0.09, 0.06, t) + cos(float(idx) * 2.1) * 0.14
		var ci: int = 0 if idx < 4 else (1 if idx < 9 else 2)
		var sd: int = 710 + idx * 23
		var shade: float = 0.86 + float((sd * 41) % 100) * 0.0028
		var h_shift: float = float((sd * 19) % 15 - 7) * 0.08
		var tilt := Vector3(sin(float(idx) * 2.2) * 0.09, float(idx) * 2.39996 + 0.7, cos(float(idx) * 1.6) * 0.09)
		k.paint(_tint_leaf(pal[ci], shade, h_shift), 0.88, 0.0, 0.14)
		_conifer_whorl(k, Vector3(ox, y, oz), r, h, lobes, droop, 18, sd, tilt, false)
	k.paint(LEAF_BSPRUCE_LIT, 0.85, 0.0, 0.10)
	_conifer_whorl(k, Vector3(-0.08, 15.7, 0.06), 0.40, 1.45, 5, 0.08, 10, 799, Vector3.ZERO, true)


# ===== 8. pine_a (15m, 위쪽에 넓게 펼쳐진 우산소나무/적송) =====
static func _pine_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_PINE_DARK, LEAF_PINE_MID, LEAF_PINE_LIT]
	if k.lod == 2:
		# S자 휜 붉은 줄기 2단 4각(16) + 넓고 납작한 우산 수관 3x5(30) + 상단 2x5(20) = 66 tris
		k.paint(BARK_PINE, 0.90, 0.0, 0.42)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.45, 6.0, 0.2), Vector3(-0.1, 11.8, -0.1)], [0.56, 0.36, 0.22], 4, 0.28, 0.0, 81, false, false)
		k.paint(LEAF_PINE_MID, 0.88, 0.0, 0.14)
		_blob(k, Vector3(0.0, 12.6, 0.0), Vector3(5.4, 1.9, 5.1), 3, 5, 0.12, 82, 1.25, Vector3.ZERO, 0.45)
		k.paint(LEAF_PINE_LIT, 0.86, 0.0, 0.12)
		_blob(k, Vector3(0.2, 13.8, -0.1), Vector3(3.8, 1.35, 3.6), 2, 5, 0.12, 83, 1.25, Vector3(0, 0.6, 0), 0.35)
		return

	if k.lod == 1:
		k.paint(BARK_PINE, 0.90, 0.0, 0.42)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.42, 4.5, 0.18), Vector3(0.20, 8.8, 0.05), Vector3(-0.08, 11.2, -0.05)], [0.58, 0.40, 0.31, 0.20], 5, 0.45, 0.04, 84, false, true)
		_taper_tube(k, [Vector3(0.14, 9.2, 0.02), Vector3(-1.8, 10.8, 1.1), Vector3(-3.6, 12.0, 1.7)], [0.22, 0.14, 0.08], 4, 0.0, 0.0, 85, false, true)
		_taper_tube(k, [Vector3(0.10, 9.5, 0.0), Vector3(2.0, 11.0, -1.0), Vector3(3.8, 12.2, -1.5)], [0.21, 0.14, 0.08], 4, 0.0, 0.0, 86, false, true)
		_taper_tube(k, [Vector3(0.05, 9.8, -0.02), Vector3(-0.3, 11.3, -2.0), Vector3(-0.6, 12.3, -3.5)], [0.19, 0.12, 0.07], 4, 0.0, 0.0, 87, false, true)
		var c1: Array = [
			[Vector3(0.0, 12.4, 0.0), Vector3(3.5, 1.5, 3.3), Vector3(0, 0.2, 0), 0, 88],
			[Vector3(-3.4, 12.4, 1.5), Vector3(2.7, 1.35, 2.5), Vector3(0.05, 0.7, 0.05), 1, 89],
			[Vector3(3.5, 12.6, -1.3), Vector3(2.8, 1.35, 2.6), Vector3(-0.05, 1.5, -0.04), 1, 90],
			[Vector3(-0.6, 12.7, -3.2), Vector3(2.6, 1.3, 2.5), Vector3(0.04, 2.2, -0.05), 1, 91],
			[Vector3(1.4, 12.6, 2.8), Vector3(2.6, 1.3, 2.4), Vector3(-0.06, 2.9, 0.06), 1, 92],
			[Vector3(-1.4, 13.7, -0.6), Vector3(2.7, 1.25, 2.6), Vector3(0.03, 1.1, 0.04), 2, 93],
			[Vector3(1.5, 13.9, 0.5), Vector3(2.6, 1.25, 2.5), Vector3(-0.04, 2.0, -0.04), 2, 94],
		]
		_foliage_clusters(k, c1, pal, 3, 6, 0.17, 0.86, 0.13, 1.25, 0.45)
		return

	# LOD 0: 구불구불한 적갈색 소나무 줄기(X·Z 양방향 S곡선) + 5갈래 굵은 우산 가지 + 36개 입체 우산 솔잎 뭉치
	k.paint(BARK_PINE, 0.90, 0.0, 0.45)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.20, 1.7, 0.25),
		Vector3(0.50, 4.4, 0.68),
		Vector3(0.32, 7.2, 0.36),
		Vector3(0.06, 9.5, -0.10),
		Vector3(-0.12, 11.4, -0.22),
	], [0.64, 0.46, 0.40, 0.35, 0.29, 0.18], 8, 0.60, 0.08, 801, true, true)
	# 중간 잘려 나간 옹이 가지 2개
	_taper_tube(k, [Vector3(0.46, 4.9, 0.62), Vector3(1.15, 5.2, 1.05)], [0.10, 0.04], 5, 0.0, 0.0, 802, false, true)
	_taper_tube(k, [Vector3(0.26, 7.6, 0.28), Vector3(-0.65, 8.0, -0.35)], [0.095, 0.035], 5, 0.0, 0.0, 803, false, true)
	# 상단 우산을 받치는 5갈래 굵은 가지 + 2 부가지
	_taper_tube(k, [Vector3(0.12, 9.0, 0.0), Vector3(-1.3, 10.3, 0.9), Vector3(-2.9, 11.5, 1.6), Vector3(-4.3, 12.2, 2.0)], [0.23, 0.17, 0.12, 0.06], 6, 0.0, 0.04, 804, false, true)
	_taper_tube(k, [Vector3(0.08, 9.3, -0.05), Vector3(1.5, 10.5, -0.8), Vector3(3.1, 11.6, -1.5), Vector3(4.5, 12.3, -1.8)], [0.22, 0.16, 0.11, 0.06], 6, 0.0, 0.04, 805, false, true)
	_taper_tube(k, [Vector3(0.04, 9.6, -0.10), Vector3(-0.4, 10.8, -1.6), Vector3(-0.9, 11.8, -3.2), Vector3(-1.3, 12.4, -4.2)], [0.20, 0.14, 0.10, 0.05], 6, 0.0, 0.04, 806, false, true)
	_taper_tube(k, [Vector3(0.04, 9.8, -0.08), Vector3(1.1, 10.9, 1.6), Vector3(2.2, 11.9, 3.0), Vector3(3.0, 12.4, 3.9)], [0.19, 0.14, 0.09, 0.05], 6, 0.0, 0.04, 807, false, true)
	_taper_tube(k, [Vector3(-0.04, 10.5, -0.15), Vector3(-2.1, 11.5, -1.2), Vector3(-3.8, 12.3, -2.0)], [0.17, 0.12, 0.06], 5, 0.0, 0.0, 808, false, true)
	_taper_tube(k, [Vector3(-0.10, 11.2, -0.20), Vector3(1.8, 12.2, 0.8), Vector3(3.4, 12.7, 1.4)], [0.15, 0.10, 0.05], 5, 0.0, 0.0, 809, false, true)

	# 36개 입체감 있는 우산 솔잎 구름(아래 처진 뭉치 + 넓은 우산 + 둥근 상단 돔, 높이 ~15.2m)
	var c0: Array = [
		[Vector3(0.0, 12.0, 0.0), Vector3(2.6, 1.15, 2.4), Vector3(0.0, 0.3, 0.0), 0, 810],
		[Vector3(0.1, 14.0, -0.1), Vector3(2.4, 1.25, 2.3), Vector3(0.04, 1.4, -0.03), 2, 811],
		[Vector3(-0.2, 14.6, 0.1), Vector3(1.75, 0.95, 1.65), Vector3(-0.03, 2.3, 0.04), 2, 812],
	]
	_ring_blobs(c0, 8, 11.9, 3.0, Vector3(1.9, 1.0, 1.8), 0, 0, 820, 0.2, 0.45, 0.24)
	_ring_blobs(c0, 12, 12.6, 4.4, Vector3(1.85, 1.05, 1.75), 0, 1, 840, 0.5, 0.55, 0.22)
	_ring_blobs(c0, 8, 13.7, 3.1, Vector3(1.85, 1.12, 1.75), 1, 2, 865, 0.15, 0.48, 0.22)
	_ring_blobs(c0, 5, 14.4, 1.65, Vector3(1.6, 0.98, 1.55), 2, 2, 885, 0.65, 0.35, 0.20)
	_foliage_clusters(k, c0, pal, 4, 7, 0.21, 0.86, 0.13, 1.25, 0.38)


# ===== 9. palm_a (9m, 휘어진 마디 줄기와 3D 아치 깃꼴 잎 야자수) =====
static func _palm_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_PALM_DARK, LEAF_PALM_MID, LEAF_PALM_LIT]
	var top_pt := Vector3(1.10, 7.35, 0.95)
	if k.lod == 2:
		# 휜 줄기 2단 4각(16) + 4개 3D 아치 잎 2단 3각(48) = 64 tris
		k.paint(BARK_PALM, 0.90, 0.0, 0.38)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.62, 3.8, 0.55), top_pt], [0.36, 0.23, 0.16], 4, 0.28, 0.0, 91, false, false)
		for i: int in range(4):
			var yaw: float = float(i) * PI * 0.5 + 0.35
			k.paint(LEAF_PALM_MID if i % 2 == 0 else LEAF_PALM_LIT, 0.82, 0.0, 0.10)
			_palm_frond(k, top_pt, yaw, 0.65, 3.9, 1.85, 2.5, 2, 3, 92 + i)
		return

	if k.lod == 1:
		k.paint(BARK_PALM, 0.90, 0.0, 0.38)
		var tpts1: Array = []
		var trad1: Array = []
		for i: int in range(7):
			var t: float = float(i) / 6.0
			tpts1.append(Vector3(1.10 * sin(t * PI * 0.62), lerpf(0.0, 7.35, t), 0.95 * sin(t * PI * 0.62)))
			trad1.append(lerpf(0.36, 0.15, t) * (1.0 + 0.07 * sin(float(i) * PI)))
		_taper_tube(k, tpts1, trad1, 6, 0.42, 0.0, 95, false, true)
		k.paint(LEAF_PALM_DARK, 0.86, 0.0, 0.15)
		_blob(k, top_pt, Vector3(0.45, 0.35, 0.45), 3, 5, 0.12, 96, 1.1)
		for i: int in range(7):
			var yaw: float = float(i) * TAU / 7.0 + 0.2
			var high: bool = i % 2 == 0
			k.paint(LEAF_PALM_LIT if high else LEAF_PALM_MID, 0.82, 0.0, 0.10)
			_palm_frond(k, top_pt + Vector3(0, 0.12 if high else -0.04, 0), yaw, 0.78 if high else 0.46, 3.4 if high else 4.0, 1.45, 2.3 if high else 2.9, 4, 4, 97 + i)
		return

	# LOD 0: 14단 마디 주름 휜 줄기(~240) + 코코넛 4알(120) + 수관핵(56) + 14개 풍성한 3D 깃꼴 아치 잎(1,512) ≈ 1,928 tris
	k.paint(BARK_PALM, 0.90, 0.0, 0.40)
	var tpts: Array = []
	var trad: Array = []
	for i: int in range(15):
		var t: float = float(i) / 14.0
		var bend: float = sin(t * PI * 0.62)
		tpts.append(Vector3(1.10 * bend, lerpf(0.0, 7.35, t), 0.95 * bend))
		var ring_rib: float = 1.0 + (0.09 if i % 2 == 1 else -0.04)
		trad.append(lerpf(0.38, 0.16, pow(t, 0.85)) * ring_rib)
	_taper_tube(k, tpts, trad, 8, 0.55, 0.02, 901, true, true, 0.75)
	k.paint(Color("#473624"), 0.92, 0.0, 0.30)
	_blob(k, top_pt + Vector3(0, -0.05, 0), Vector3(0.42, 0.34, 0.42), 4, 7, 0.18, 902, 1.0)
	k.paint(COCONUT_COL, 0.72, 0.0, 0.20)
	for c_i: int in range(4):
		var ca: float = float(c_i) * PI * 0.5 + 0.4
		var cpos: Vector3 = top_pt + Vector3(cos(ca) * 0.34, -0.34 - (0.05 if c_i % 2 == 0 else 0.0), sin(ca) * 0.34)
		_blob(k, cpos, Vector3(0.18, 0.22, 0.17), 3, 5, 0.08, 905 + c_i, 1.2)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.15
		k.paint(_tint_leaf(pal[0], 0.94 + float(i) * 0.03, -0.2), 0.84, 0.0, 0.14)
		_palm_frond(k, top_pt + Vector3(0, -0.08, 0), yaw, 0.38, 4.3, 1.55, 3.3, 9, 6, 910 + i * 7)
	for i: int in range(6):
		var yaw: float = float(i) * TAU / 6.0 + 0.55
		k.paint(_tint_leaf(pal[1], 0.92 + float(i % 3) * 0.05, float(i % 3 - 1) * 0.3), 0.81, 0.0, 0.10)
		_palm_frond(k, top_pt + Vector3(0, 0.04, 0), yaw, 0.66, 4.0, 1.50, 2.75, 9, 6, 930 + i * 11)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.88
		k.paint(_tint_leaf(pal[2], 0.95 + float(i) * 0.02, 0.3), 0.78, 0.0, 0.08)
		_palm_frond(k, top_pt + Vector3(0, 0.16, 0), yaw, 1.00, 3.1, 1.22, 1.65, 9, 6, 960 + i * 13)


# ===== 10. bush_a (2m, 낮고 넓게 퍼진 야생 활엽 관목) =====
static func _bush_a(k: MeshKit) -> void:
	var pal: Array = [LEAF_BUSH_DARK, LEAF_BUSH_MID, LEAF_BUSH_LIT]
	if k.lod == 2:
		# 땅에 바짝 붙은 2개 울퉁불퉁 관목 덩어리 (3x5=30 x 2 = 60 tris)
		k.paint(LEAF_BUSH_MID, 0.88, 0.0, 0.08)
		_blob(k, Vector3(-0.32, 0.56, 0.14), Vector3(1.52, 0.92, 1.32), 3, 5, 0.18, 1001, 1.25, Vector3.ZERO, 0.38)
		k.paint(LEAF_BUSH_LIT, 0.85, 0.0, 0.06)
		_blob(k, Vector3(0.58, 0.72, -0.20), Vector3(1.18, 1.05, 1.08), 3, 5, 0.18, 1002, 1.25, Vector3(0, 0.7, 0), 0.32)
		return

	if k.lod == 1:
		# 땅에 단단히 닿은 9개 잎 뭉치 3x6(324) + 밑동 가지 2개(24) = ~348 tris
		k.paint(BARK_OAK_DARK, 0.92, 0.0, 0.30)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(-0.5, 0.38, 0.2)], [0.09, 0.04], 4, 0.0, 0.0, 1003, false, true)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.55, 0.42, -0.2)], [0.09, 0.04], 4, 0.0, 0.0, 1004, false, true)
		var c1: Array = [
			[Vector3(0.0, 0.52, 0.0), Vector3(1.05, 0.72, 0.96), Vector3(0, 0.2, 0), 0, 1010],
			[Vector3(0.38, 1.12, -0.15), Vector3(0.84, 0.68, 0.78), Vector3(0.05, 1.3, 0), 2, 1011],
			[Vector3(-0.58, 0.96, 0.28), Vector3(0.78, 0.62, 0.74), Vector3(-0.04, 2.2, 0), 2, 1012],
		]
		_ring_blobs(c1, 6, 0.44, 0.98, Vector3(0.72, 0.58, 0.68), 0, 1, 1015, 0.3, 0.18, 0.24)
		_foliage_clusters(k, c1, pal, 3, 6, 0.20, 0.86, 0.08, 1.25, 0.35)
		return

	# LOD 0: 밑동 5갈래 잔가지(~130) + 32개 땅에 밀착해 넓게 퍼진 잎 뭉치 4x7(1,792) ≈ 1,922 tris (높이 ~1.9m, 폭 ~3.3m)
	k.paint(BARK_OAK_DARK, 0.92, 0.0, 0.32)
	for bi: int in range(5):
		var ba: float = float(bi) * TAU / 5.0 + 0.25
		_taper_tube(k, [
			Vector3(0.0, 0.0, 0.0),
			Vector3(cos(ba) * 0.48, 0.32, sin(ba) * 0.48),
			Vector3(cos(ba) * 0.96, 0.66, sin(ba) * 0.96),
		], [0.09, 0.06, 0.03], 5, 0.20, 0.0, 1020 + bi, true, true)
	var c0: Array = [
		[Vector3(0.0, 0.50, 0.0), Vector3(0.86, 0.62, 0.82), Vector3(0, 0.4, 0), 0, 1030],
		[Vector3(0.42, 1.10, -0.18), Vector3(0.68, 0.56, 0.64), Vector3(0.05, 1.2, 0), 2, 1031],
		[Vector3(-0.55, 0.92, 0.26), Vector3(0.66, 0.52, 0.62), Vector3(-0.04, 2.0, 0), 1, 1032],
		[Vector3(0.28, 1.46, -0.12), Vector3(0.46, 0.40, 0.44), Vector3(0.03, 0.8, 0), 2, 1033],
	]
	_ring_blobs(c0, 9, 0.34, 1.08, Vector3(0.58, 0.46, 0.55), 0, 1, 1040, 0.2, 0.16, 0.28)
	_ring_blobs(c0, 9, 0.72, 0.88, Vector3(0.54, 0.46, 0.52), 0, 1, 1060, 0.6, 0.22, 0.26)
	_ring_blobs(c0, 7, 1.06, 0.58, Vector3(0.48, 0.42, 0.46), 1, 2, 1080, 0.1, 0.20, 0.24, Vector2(0.18, -0.06))
	_ring_blobs(c0, 3, 1.34, 0.32, Vector3(0.38, 0.36, 0.36), 2, 2, 1095, 0.5, 0.14, 0.20, Vector2(0.22, -0.08))
	_foliage_clusters(k, c0, pal, 4, 7, 0.23, 0.86, 0.08, 1.28, 0.36)


# ===== 11. bush_b (2m, 선명한 꽃송이가 점점이 핀 2봉 정원 관목) =====
static func _bush_b(k: MeshKit) -> void:
	var pal: Array = [LEAF_BUSHB_DARK, LEAF_BUSHB_MID, LEAF_BUSHB_LIT]
	var fpal: Array = [BLOSSOM_CREAM, BLOSSOM_ROSE, BLOSSOM_CORAL]
	if k.lod == 2:
		# 땅에 밀착한 2봉 덤불(30+20) + 꽃 포인트(16) = 66 tris
		k.paint(LEAF_BUSHB_MID, 0.86, 0.0, 0.08)
		_blob(k, Vector3(-0.28, 0.72, 0.12), Vector3(1.12, 1.15, 1.08), 3, 5, 0.14, 1101, 1.25, Vector3.ZERO, 0.38)
		k.paint(LEAF_BUSHB_LIT, 0.84, 0.0, 0.06)
		_blob(k, Vector3(0.62, 0.54, -0.26), Vector3(0.86, 0.82, 0.84), 2, 5, 0.14, 1102, 1.25, Vector3(0, 0.8, 0), 0.38)
		k.paint(BLOSSOM_ROSE, 0.74, 0.0, 0.04)
		_blob(k, Vector3(-0.22, 1.56, 0.32), Vector3(0.36, 0.28, 0.34), 2, 4, 0.10, 1103, 1.1)
		return

	if k.lod == 1:
		# 땅에 단단히 닿은 7개 잎 뭉치 3x6(252) + 4개 꽃 송이 2x5(80) + 밑동 가지 2개(24) = 356 tris
		k.paint(BARK_MAPLE, 0.90, 0.0, 0.30)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(-0.25, 0.45, 0.1)], [0.08, 0.04], 4, 0.0, 0.0, 1108, false, true)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.45, 0.38, -0.2)], [0.08, 0.04], 4, 0.0, 0.0, 1109, false, true)
		var c1: Array = [
			[Vector3(-0.18, 0.62, 0.08), Vector3(0.86, 0.82, 0.82), Vector3(0, 0.2, 0), 0, 1110],
			[Vector3(-0.28, 1.38, 0.12), Vector3(0.66, 0.62, 0.64), Vector3(0.05, 1.2, 0), 2, 1111],
		]
		_ring_blobs(c1, 5, 0.50, 0.74, Vector3(0.62, 0.60, 0.60), 0, 1, 1115, 0.4, 0.22, 0.22)
		_foliage_clusters(k, c1, pal, 3, 6, 0.18, 0.85, 0.08, 1.25, 0.36)
		for fi: int in range(4):
			var fa: float = float(fi) * PI * 0.5 + 0.35
			var frad: float = 0.68 if fi % 2 == 0 else 0.56
			k.paint(fpal[fi % 3], 0.72, 0.0, 0.04)
			_blob(k, Vector3(-0.15 + cos(fa) * frad, 0.88 + float(fi % 2) * 0.42, 0.06 + sin(fa) * frad), Vector3(0.20, 0.17, 0.19), 2, 5, 0.14, 1125 + fi, 1.1)
		return

	# LOD 0: 4갈래 밑동 가지(~104) + 26개 2봉 덤불 잎 뭉치(1,456) + 16개 겉면 꽃송이(480) ≈ 2,040 tris
	k.paint(BARK_MAPLE, 0.90, 0.0, 0.30)
	for bi: int in range(4):
		var ba: float = float(bi) * PI * 0.5 + 0.4
		_taper_tube(k, [
			Vector3(0.0, 0.0, 0.0),
			Vector3(cos(ba) * 0.32, 0.38, sin(ba) * 0.32),
			Vector3(cos(ba) * 0.62, 0.82, sin(ba) * 0.62),
		], [0.085, 0.055, 0.028], 5, 0.20, 0.0, 1130 + bi, true, true)
	var c0: Array = [
		[Vector3(-0.22, 0.60, 0.08), Vector3(0.76, 0.74, 0.74), Vector3(0, 0.3, 0), 0, 1140],
		[Vector3(0.62, 0.52, -0.34), Vector3(0.66, 0.62, 0.64), Vector3(0.04, 1.4, 0), 1, 1141],
		[Vector3(-0.28, 1.56, 0.12), Vector3(0.52, 0.48, 0.50), Vector3(-0.03, 2.2, 0), 2, 1142],
	]
	_ring_blobs(c0, 7, 0.42, 0.82, Vector3(0.52, 0.50, 0.50), 0, 1, 1145, 0.2, 0.16, 0.22)
	_ring_blobs(c0, 8, 0.88, 0.70, Vector3(0.48, 0.46, 0.46), 1, 2, 1160, 0.7, 0.20, 0.22, Vector2(-0.14, 0.05))
	_ring_blobs(c0, 5, 1.32, 0.48, Vector3(0.42, 0.40, 0.40), 1, 2, 1175, 0.3, 0.18, 0.20, Vector2(-0.22, 0.10))
	_ring_blobs(c0, 3, 1.66, 0.26, Vector3(0.32, 0.30, 0.31), 2, 2, 1185, 0.9, 0.14, 0.18, Vector2(-0.24, 0.10))
	_foliage_clusters(k, c0, pal, 4, 7, 0.21, 0.85, 0.08, 1.28, 0.36)
	# 관목 바깥면에 선명하게 피어난 꽃송이 16개 (잎에 묻히지 않게 표면에 밀착 배치)
	for fi: int in range(16):
		var sd: int = 1200 + fi * 19
		var fa: float = float(fi) * 2.39996 + 0.3
		var elev: float = float(fi) / 15.0
		var rr: float = lerpf(1.20, 0.38, elev)
		var yy: float = lerpf(0.62, 1.82, elev)
		var ox: float = lerpf(0.0, -0.24, elev)
		var fp := Vector3(ox + cos(fa) * rr, yy, sin(fa) * rr)
		var fr: float = 0.15 + float((sd * 37) % 100) * 0.0007
		k.paint(_tint_leaf(fpal[fi % 3], 0.94 + float(fi % 3) * 0.04, 0.05), 0.72, 0.0, 0.03)
		_blob(k, fp, Vector3(fr * 1.15, fr * 0.92, fr * 1.1), 3, 5, 0.16, sd, 1.15)


# ===== 12. reed_a (물가 갈대·부들 무더기, 1.8m) =====
static func _reed_blade(k: MeshKit, base: Vector3, yaw: float, height: float, bend: float, width: float, segs: int, ring_pts: int) -> void:
	var dir_xz := Vector3(cos(yaw), 0.0, sin(yaw))
	var right_xz := Vector3(-sin(yaw), 0.0, cos(yaw))
	var rings: Array = []
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var reach: float = bend * t * t
		var yy: float = height * (t - 0.18 * t * t * t)
		var pos: Vector3 = base + dir_xz * reach + Vector3(0.0, yy, 0.0)
		var is_tip: bool = i == segs
		var hw: float = 0.003 if is_tip else maxf(0.012, width * 0.5 * (1.0 - 0.82 * t))
		var th: float = 0.003 if is_tip else maxf(0.008, 0.022 * (1.0 - 0.75 * t))
		var ring: Array = []
		if ring_pts == 4:
			ring = [
				pos + dir_xz * th,
				pos - right_xz * hw,
				pos - dir_xz * th,
				pos + right_xz * hw,
			]
		else:
			ring = [
				pos + dir_xz * th,
				pos - right_xz * hw - dir_xz * (th * 0.6),
				pos + right_xz * hw - dir_xz * (th * 0.6),
			]
		rings.append(ring)
	k.loft(rings, true, false, false, 0.95)


static func _reed_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 3가닥 굵은 갈대 잎(36) + 줄기에 붙은 2개 부들 줄기·이삭(24) = 60 tris (공중 부유 0)
		for i: int in range(3):
			var a: float = float(i) * TAU / 3.0 + 0.3
			k.paint(REED_BLADE if i % 2 == 0 else REED_STEM, 0.82, 0.0, 0.06)
			_reed_blade(k, Vector3(cos(a) * 0.14, 0.0, sin(a) * 0.14), a, 1.55, 0.58, 0.30, 2, 3)
		for i: int in range(2):
			var a: float = float(i) * PI + 0.9
			var base_p := Vector3(cos(a) * 0.12, 0.0, sin(a) * 0.12)
			var tip_p := Vector3(cos(a) * 0.24, 1.58 + float(i) * 0.14, sin(a) * 0.24)
			k.paint(REED_STEM, 0.84, 0.0, 0.06)
			_taper_tube(k, [base_p, tip_p], [0.036, 0.022], 3, 0.0, 0.0, 1245 + i, false, false)
			k.paint(REED_CATTAIL, 0.92, 0.0, 0.05)
			_taper_tube(k, [tip_p - Vector3(0, 0.26, 0), tip_p + Vector3(0, 0.06, 0)], [0.062, 0.048], 3, 0.0, 0.0, 1250 + i, false, false)
		return

	if k.lod == 1:
		# 밑동 짧은 풀잎 4장(48) + 7가닥 줄기(168) + 5개 부들/갈대 이삭(100) + 2장 긴 잎(24) = 340 tris
		for i: int in range(7):
			var a: float = float(i) * 2.39996 + 0.2
			var rr: float = 0.06 + float(i % 3) * 0.10
			var h: float = lerpf(1.25, 1.72, float(i) / 6.0)
			var lean: float = 0.15 + float(i % 3) * 0.09
			var p0 := Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			var p1 := p0 + Vector3(cos(a) * lean * 0.4, h * 0.52, sin(a) * lean * 0.4)
			var p2 := p0 + Vector3(cos(a) * lean, h, sin(a) * lean)
			k.paint(_tint_leaf(REED_STEM, 0.92 + float(i % 3) * 0.06, 0.0), 0.84, 0.0, 0.06)
			_taper_tube(k, [p0, p1, p2], [0.028, 0.020, 0.011], 4, 0.0, 0.0, 1260 + i, false, false)
			if i < 5:
				var is_plume: bool = i >= 3
				k.paint(REED_PLUME if is_plume else REED_CATTAIL, 0.90, 0.0, 0.05)
				var head_pos: Vector3 = p2 + Vector3(cos(a) * 0.02, -0.14 if not is_plume else 0.0, sin(a) * 0.02)
				var hr := Vector3(0.052, 0.19, 0.052) if is_plume else Vector3(0.044, 0.16, 0.044)
				_blob(k, head_pos, hr, 2, 5, 0.16 if is_plume else 0.06, 1270 + i, 1.1)
		for j: int in range(6):
			var a: float = float(j) * TAU / 6.0 + 0.4
			k.paint(REED_BLADE if j % 2 == 0 else REED_BASE, 0.80, 0.0, 0.06)
			_reed_blade(k, Vector3(cos(a) * 0.16, 0.0, sin(a) * 0.16), a, 0.72 if j < 3 else 1.20, 0.48 if j < 3 else 0.62, 0.15, 2, 3)
		return

	# LOD 0: 15가닥 휜 줄기(540) + 18장 3D 칼날 잎(576) + 부들 9개(432) + 뾰족한 갈대 이삭 6개(288) ≈ 1,836 tris (높이 ~1.82m)
	for i: int in range(15):
		var sd: int = 1310 + i * 17
		var a: float = float(i) * 2.39996 + 0.15
		var rr: float = 0.04 + 0.24 * sqrt(float(i) / 14.0)
		var h: float = lerpf(1.16, 1.74, float((sd * 37) % 100) * 0.01)
		var lean: float = 0.14 + 0.24 * (rr / 0.28)
		var p0 := Vector3(cos(a) * rr, 0.0, sin(a) * rr)
		var p1 := p0 + Vector3(cos(a) * lean * 0.18, h * 0.35, sin(a) * lean * 0.18)
		var p2 := p0 + Vector3(cos(a) * lean * 0.55, h * 0.70, sin(a) * lean * 0.55)
		var p3 := p0 + Vector3(cos(a) * lean, h, sin(a) * lean)
		k.paint(_tint_leaf(REED_STEM, 0.88 + float((sd * 23) % 100) * 0.0024, float(i % 3 - 1) * 0.2), 0.84, 0.0, 0.06)
		_taper_tube(k, [p0, p1, p2, p3], [0.025, 0.020, 0.015, 0.008], 4, 0.0, 0.0, sd, false, true)
		var tip_dir: Vector3 = (p3 - p2).normalized()
		var tip_rot := Vector3(tip_dir.z * 0.42, a, -tip_dir.x * 0.42)
		if i < 9:
			# 짙은 벨벳 갈색 부들(cattail) 이삭
			k.paint(_tint_leaf(REED_CATTAIL, 0.92 + float(i % 3) * 0.06, 0.0), 0.93, 0.0, 0.05)
			var cpos: Vector3 = p3 - tip_dir * 0.15
			_blob(k, cpos, Vector3(0.038, 0.145, 0.038), 4, 6, 0.05, sd + 3, 1.2, tip_rot)
		else:
			# 뾰족하고 따뜻한 베이지 갈대 깃털 이삭(면봉 느낌 제거)
			k.paint(_tint_leaf(REED_PLUME, 0.90 + float(i % 3) * 0.05, 0.15), 0.88, 0.0, 0.05)
			var ppos: Vector3 = p3 + tip_dir * 0.02
			_conifer_whorl(k, ppos - tip_dir * 0.12, 0.062, 0.24, 5, 0.04, 6, sd + 5, tip_rot, false)
	# 18장 사방으로 뻗어 밑동부터 풍성하게 감싸는 3D 칼날 잎
	for j: int in range(18):
		var sd: int = 1360 + j * 13
		var a: float = float(j) * TAU / 18.0 + 0.22
		var is_low: bool = j % 3 == 0
		var rr: float = 0.06 + float(j % 3) * 0.09
		var bh: float = (0.58 + float((sd * 31) % 100) * 0.0032) if is_low else (0.92 + float((sd * 43) % 100) * 0.0050)
		var bend: float = (0.42 + float((sd * 53) % 100) * 0.0030) if is_low else (0.46 + float((sd * 61) % 100) * 0.0040)
		k.paint(_tint_leaf(REED_BASE if is_low else REED_BLADE, 0.86 + float(j % 4) * 0.06, float(j % 3 - 1) * 0.2), 0.80, 0.0, 0.06)
		_reed_blade(k, Vector3(cos(a) * rr, 0.0, sin(a) * rr), a, bh, bend, 0.115 if is_low else 0.105, 4, 4)
