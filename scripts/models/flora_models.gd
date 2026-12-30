class_name FloraModels
extends RefCounted

# 땅(바이옴)마다 다른 나무·바위·자연 구조물 30종 3D 모형 묶음 (F1).
# 단위: 미터(1m), 앞은 -Z, 위는 +Y, 원점은 지면 중앙(iceberg_a/b는 수면 높이 y=0).
# 새 재질·이미지 없이 MeshKit 형태와 꼭짓점 색·거칠기(model_pbr.gdshader)만으로 구현한다.
# 삼각형 예산:
#   - 나무·식물: LOD 0 = 600~2,500 / LOD 1 <= 200 / LOD 2 <= 24
#   - 바위·빙산: LOD 0 = 200~1,500 / LOD 1 <= 25% / LOD 2 <= 120
#   - 집과 큰 것: LOD 0 = 2,000~6,000 / LOD 1 <= 25% / LOD 2 <= 500

# ===== 바이옴별 공용 색상 팔레트 (ACES 톤매핑 + model_pbr.gdshader 분류 고려) =====
# 사막
const CACTUS_DARK := Color("#1a3818")
const CACTUS_MID := Color("#254c20")
const CACTUS_LIT := Color("#33622b")
const CACTUS_FLOWER := Color("#c99d2e")
const PALM_BARK := Color("#463523")
const PALM_BARK_DARK := Color("#302317")
const PALM_LEAF_DARK := Color("#193412")
const PALM_LEAF_MID := Color("#254a18")
const PALM_LEAF_LIT := Color("#386422")
const PALM_DRY := Color("#4e4220")
const DATE_GOLD := Color("#9c6418")
const JOSHUA_BARK := Color("#473b2e")
const JOSHUA_LEAF_DARK := Color("#2a401c")
const JOSHUA_LEAF_LIT := Color("#455e2b")
const DEAD_WOOD_DARK := Color("#3d352d")
const DEAD_WOOD_LIT := Color("#5c5145")
const SAND_LIGHT := Color("#996e3e")
const SAND_WET := Color("#614526")
const SANDROCK_DARK := Color("#592717")
const SANDROCK_MID := Color("#78361f")
const SANDROCK_LIT := Color("#964928")
const SANDROCK_OCHRE := Color("#a36230")
const OASIS_WATER_DEEP := Color("#124c59")
const OASIS_WATER_SHALLOW := Color("#21737c")

# 북극
const SNOW_BRIGHT := Color("#d6e3ee")
const SNOW_SHADE := Color("#b0c5d8")
const ICE_WHITE := Color("#c5e2f0")
const ICE_CYAN := Color("#6cb5d6")
const ICE_DEEP := Color("#2b6d96")
const ICE_KEEL := Color("#18486e")
const BARK_ARCTIC := Color("#3b2c23")
const PINE_ARCTIC_DARK := Color("#112b20")
const PINE_ARCTIC_MID := Color("#1c3f2e")
const ARCTIC_SLATE_A := Color("#2a313b")
const ARCTIC_SLATE_B := Color("#1c2129")
const ARCTIC_SLATE_C := Color("#3a424f")
const LOG_WARM := Color("#6e4526")
const LOG_DARK := Color("#4c2e19")
const LOG_CUT := Color("#a88255")
const STONE_FOUND := Color("#56585c")

# 삼각주와 섬
const MANGROVE_BARK := Color("#4d3d2f")
const MANGROVE_ROOT := Color("#3c3026")
const MANGROVE_LEAF_DARK := Color("#102b14")
const MANGROVE_LEAF_MID := Color("#1a3e1d")
const MANGROVE_LEAF_LIT := Color("#275426")
const BAMBOO_DARK := Color("#23441b")
const BAMBOO_MID := Color("#345c22")
const BAMBOO_GOLD := Color("#596d2c")
const BAMBOO_LEAF_DARK := Color("#183814")
const BAMBOO_LEAF_LIT := Color("#2c5720")
const BANANA_STEM := Color("#30491c")
const BANANA_LEAF_DARK := Color("#173d14")
const BANANA_LEAF_MID := Color("#24541c")
const BANANA_LEAF_LIT := Color("#366c24")
const BANANA_FRUIT := Color("#788a20")
const BANANA_FLOWER := Color("#661930")
const PADDY_BUND := Color("#463d28")
const PADDY_GRASS := Color("#324f1c")
const PADDY_WATER := Color("#264f46")
const RICE_SHOOT_A := Color("#3d6b1c")
const RICE_SHOOT_B := Color("#568424")
const THATCH_DARK := Color("#4a381f")
const THATCH_MID := Color("#634d2a")
const THATCH_LIT := Color("#7c6236")
const STILT_WOOD := Color("#4f3823")
const BAMBOO_WALL := Color("#78613d")

# 산
const ALPINE_DARK := Color("#0e251c")
const ALPINE_MID := Color("#17382a")
const ALPINE_LIT := Color("#244f3b")
const GRANITE_A := Color("#3d4045")
const GRANITE_B := Color("#2a2c30")
const GRANITE_C := Color("#505359")
const MOSS_MTN_DARK := Color("#193414")
const MOSS_MTN_LIT := Color("#294c1d")
const WATERFALL_BLUE := Color("#246e8c")
const WATERFALL_FOAM := Color("#d2e6f0")
const CHALET_WOOD := Color("#7a502c")
const CHALET_DARK := Color("#472e1a")
const CHALET_PLASTER := Color("#c7bfb0")
const CHALET_ROOF := Color("#323740")
const SHRINE_STONE_A := Color("#4d5054")
const SHRINE_STONE_B := Color("#383a3e")
const SHRINE_WOOD := Color("#6b321e")
const SHRINE_ROOF := Color("#2a3138")

# 봄가을
const CHERRY_BARK := Color("#36201c")
const CHERRY_DARK := Color("#8c3856")
const CHERRY_MID := Color("#bd5c7e")
const CHERRY_LIT := Color("#d98ca8")
const MAPLE_BARK := Color("#42362d")
const MAPLE_DEEP := Color("#54120c")
const MAPLE_RED := Color("#851c12")
const MAPLE_ORANGE := Color("#a83c14")
const MAPLE_GOLD := Color("#ba6c18")
const WILLOW_BARK := Color("#423a2f")
const WILLOW_DARK := Color("#1c3a16")
const WILLOW_MID := Color("#2c531f")
const WILLOW_LIT := Color("#406e2b")
const APPLE_BARK := Color("#423022")
const APPLE_LEAF_DARK := Color("#143311")
const APPLE_LEAF_MID := Color("#204a18")
const APPLE_LEAF_LIT := Color("#306321")
const APPLE_RED := Color("#9e1812")


static func names() -> Array:
	return [
		"cactus_a", "cactus_b", "palm_a", "palm_b",
		"joshua_a", "dead_tree_a", "sandrock_a", "sandarch_a", "oasis_a",
		"snowpine_a", "snowpine_b", "iceberg_a", "iceberg_b",
		"igloo_a", "snowrock_a", "aurora_hut_a",
		"mangrove_a", "bamboo_a", "rice_field_a", "banana_a", "stilt_house_a",
		"alpine_fir_a", "boulder_a", "waterfall_a", "chalet_a", "shrine_a",
		"cherry_a", "maple_a", "willow_a", "apple_a",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"cactus_a": _cactus_a(k)
		"cactus_b": _cactus_b(k)
		"palm_a": _palm_a(k)
		"palm_b": _palm_b(k)
		"joshua_a": _joshua_a(k)
		"dead_tree_a": _dead_tree_a(k)
		"sandrock_a": _sandrock_a(k)
		"sandarch_a": _sandarch_a(k)
		"oasis_a": _oasis_a(k)
		"snowpine_a": _snowpine_a(k)
		"snowpine_b": _snowpine_b(k)
		"iceberg_a": _iceberg_a(k)
		"iceberg_b": _iceberg_b(k)
		"igloo_a": _igloo_a(k)
		"snowrock_a": _snowrock_a(k)
		"aurora_hut_a": _aurora_hut_a(k)
		"mangrove_a": _mangrove_a(k)
		"bamboo_a": _bamboo_a(k)
		"rice_field_a": _rice_field_a(k)
		"banana_a": _banana_a(k)
		"stilt_house_a": _stilt_house_a(k)
		"alpine_fir_a": _alpine_fir_a(k)
		"boulder_a": _boulder_a(k)
		"waterfall_a": _waterfall_a(k)
		"chalet_a": _chalet_a(k)
		"shrine_a": _shrine_a(k)
		"cherry_a": _cherry_a(k)
		"maple_a": _maple_a(k)
		"willow_a": _willow_a(k)
		"apple_a": _apple_a(k)
	return k


# ===== 공용 유기체·자연물 도우미 =====

static func _tint(base: Color, shade: float, hue_shift: float = 0.0) -> Color:
	return Color(
		clampf(base.r * shade + hue_shift * 0.028, 0.02, 0.96),
		clampf(base.g * shade + hue_shift * 0.015, 0.02, 0.96),
		clampf(base.b * shade - hue_shift * 0.020, 0.02, 0.96)
	)


# 울퉁불퉁한 닫힌 덩어리(잎 뭉치, 눈더미, 꽃송이 등). 삼각형 수 = lat * lon * 2.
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
		if is_pole and bump > 0.0:
			var py: float = -1.0 if i == 0 else 1.0
			pole_disp = clampf(1.0 + bump * 0.45 * sin(py * 2.7 + p2), 0.74, 1.26)
		var ring: Array = []
		for j: int in range(lon_steps):
			var theta: float = TAU * float(j) / float(lon_steps)
			var dx: float = cp * cos(theta)
			var dz: float = cp * sin(theta)
			var dy: float = sp
			var disp: float = pole_disp
			if not is_pole and bump > 0.0:
				var n1: float = sin(dx * 3.1 + p1) * cos(dy * 2.7 + p2) * sin(dz * 3.3 + p3)
				var n2: float = cos((dx + dz) * 5.2 + p2) * sin((dy - dx) * 4.6 + p1)
				disp = clampf(1.0 + bump * (0.62 * n1 + 0.38 * n2), 0.68, 1.32)
			var r_rad: float = maxf(0.0025, cp) * disp
			var y_val: float = dy * disp
			if y_val < 0.0 and flat_bottom > 0.0:
				y_val *= (1.0 - flat_bottom)
			var local := Vector3(r_rad * cos(theta) * radii.x, y_val * radii.y, r_rad * sin(theta) * radii.z)
			ring.append(center + b_rot * local)
		rings.append(ring)
	k.loft(rings, true, false, false, crease)


# parallel transport 기반 테이퍼 관(줄기·가지·뿌리·선인장). 꼬임·뒤집힘 0 보장.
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
			if root_flare > 0.0 and i <= 1:
				var flare_w: float = 1.0 if i == 0 else 0.38
				var lobe: float = 0.5 + 0.5 * cos(ang * 5.0 + ph)
				r_mod += root_flare * flare_w * (0.35 + 0.65 * lobe)
			if bark_bump > 0.0:
				r_mod += bark_bump * sin(ang * 3.0 + t_norm * 7.0 + ph)
			var off: Vector3 = (side_v * cos(ang) + top_v * sin(ang)) * (rad * r_mod)
			var pt: Vector3 = (pts[i] as Vector3) + off
			# 뿌리 플레어가 있는 지면 밑동은 기울어진 줄기라도 지면(y=0)에 수평으로 밀착시킨다
			if root_flare > 0.0 and i == 0 and absf((pts[0] as Vector3).y) < 0.02:
				pt.y = 0.0
			ring.append(pt)
		rings.append(ring)
	k.loft(rings, true, cap_bottom, cap_top, crease)


# 세로 골(주름)이 파인 선인장 전용 관(둥근 돔 끝마무리 포함).
static func _ribbed_cactus(
	k: MeshKit,
	pts: Array,
	radii: Array,
	ribs: int,
	rib_depth: float,
	sides: int,
	cap_bottom: bool = false,
	dome_top: bool = true
) -> void:
	var n_pts: int = pts.size()
	if n_pts < 2:
		return
	var ext_pts: Array = pts.duplicate()
	var ext_rads: Array = radii.duplicate()
	if dome_top:
		var last_p: Vector3 = pts[n_pts - 1]
		var prev_p: Vector3 = pts[n_pts - 2]
		var tip_dir: Vector3 = (last_p - prev_p).normalized()
		var tr: float = float(radii[n_pts - 1])
		ext_pts.append(last_p + tip_dir * (tr * 0.55))
		ext_rads.append(tr * 0.72)
		ext_pts.append(last_p + tip_dir * (tr * 0.92))
		ext_rads.append(tr * 0.25)
		ext_pts.append(last_p + tip_dir * (tr * 1.02))
		ext_rads.append(0.004)
	var m_pts: int = ext_pts.size()
	var rings: Array = []
	var prev_t := Vector3.ZERO
	var side_v := Vector3.RIGHT
	var top_v := Vector3.FORWARD
	for i: int in range(m_pts):
		var a: Vector3 = ext_pts[maxi(0, i - 1)]
		var b: Vector3 = ext_pts[mini(m_pts - 1, i + 1)]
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
		var rad: float = float(ext_rads[i])
		var rib_w: float = 1.0 if (not dome_top or i < n_pts) else (0.55 if i == n_pts else 0.0)
		var ring: Array = []
		for j: int in range(sides):
			var ang: float = TAU * float(j) / float(sides)
			var fluting: float = 1.0 + rib_depth * rib_w * cos(ang * float(ribs))
			var off: Vector3 = (side_v * cos(ang) + top_v * sin(ang)) * (rad * fluting)
			ring.append((ext_pts[i] as Vector3) + off)
		rings.append(ring)
	k.loft(rings, true, cap_bottom, not dome_top, 0.72)


# 3각 기둥 + 1삼각형 윗면 마감 = 정확히 7삼각형. 나무 LOD 2 예산(<=24)을 지키기 위해 사용한다.
static func _lod2_column(k: MeshKit, p0: Vector3, p1: Vector3, r0: float, r1: float) -> void:
	var tang: Vector3 = (p1 - p0).normalized()
	if tang.length_squared() < 1e-8:
		tang = Vector3.UP
	var ref := Vector3.RIGHT if absf(tang.x) < 0.85 else Vector3.FORWARD
	var s1: Vector3 = tang.cross(ref).normalized()
	var s2: Vector3 = tang.cross(s1).normalized()
	var b_ring: Array = []
	var t_ring: Array = []
	for j: int in range(3):
		var a: float = TAU * float(j) / 3.0
		var dir: Vector3 = s1 * cos(a) + s2 * sin(a)
		b_ring.append(p0 + dir * r0)
		t_ring.append(p1 + dir * r1)
	k.loft([b_ring, t_ring], true, false, false, 0.6)
	# 윗면 삼각형 하나(법선이 tang 방향을 보도록 감는 순서 자동 맞춤)
	var t0: Vector3 = t_ring[0]
	var t1: Vector3 = t_ring[1]
	var t2: Vector3 = t_ring[2]
	if (t2 - t0).cross(t1 - t0).dot(tang) >= 0.0:
		k.tri(t0, t1, t2)
	else:
		k.tri(t0, t2, t1)


# 아치형 3D V-단면 깃꼴 야자/바나나 잎줄기(종이판이 아닌 닫힌 입체 날개).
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
	seed_val: int,
	serrate_amp: float = 0.32
) -> void:
	var dir_xz := Vector3(cos(yaw), 0.0, sin(yaw))
	var right_xz := Vector3(-sin(yaw), 0.0, cos(yaw))
	var ph: float = float(seed_val * 37 % 197) * 0.03
	var rings: Array = []
	for i: int in range(segs_len + 1):
		var t: float = float(i) / float(segs_len)
		var fwd: float = length * t
		var y_arc: float = length * sin(pitch) * t - droop * t * t * (0.55 + 0.45 * t)
		var sway: float = sin(t * PI + ph) * 0.12 * length * t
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
		var w_env: float = sin(pow(t, 0.65) * PI)
		var serrate: float = (1.0 - serrate_amp) + serrate_amp * absf(sin(t * PI * 6.5 + ph))
		var hw: float = 0.004 if is_end else maxf(0.045, width * 0.5 * w_env * serrate)
		var th: float = 0.004 if is_end else maxf(0.025, 0.08 * (1.0 - 0.58 * t))
		var wd: float = 0.0 if is_end else hw * 0.40
		var ring: Array = []
		if ring_pts == 6:
			ring = [
				pos + up_v * th,
				pos - right_xz * (hw * 0.52) + up_v * (th * 0.42),
				pos - right_xz * hw - up_v * wd,
				pos - up_v * (th * 0.85),
				pos + right_xz * hw - up_v * wd,
				pos + right_xz * (hw * 0.52) + up_v * (th * 0.42),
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
				pos - right_xz * hw - up_v * (wd * 0.65),
				pos + right_xz * hw - up_v * (wd * 0.65),
			]
		rings.append(ring)
	k.loft(rings, true, false, false, 0.95)


# 각진 절리면·지층 단차가 살아 있는 자연 바위/빙산 덩어리.
static func _rock_chunk(
	k: MeshKit,
	center: Vector3,
	radii: Vector3,
	lat_steps: int,
	lon_steps: int,
	seed_val: int,
	angularity: float = 0.22,
	strata: float = 0.0,
	crease: float = 0.44,
	rot: Vector3 = Vector3.ZERO,
	ground_y: float = 0.0
) -> void:
	var b_rot := Basis.from_euler(rot)
	var p1: float = float(seed_val * 43 % 313) * 0.02
	var p2: float = float(seed_val * 79 % 313) * 0.02
	var p3: float = float(seed_val * 127 % 313) * 0.02
	var clamp_ground: bool = ground_y > -90.0
	var rings: Array = []
	for i: int in range(lat_steps + 1):
		var v: float = float(i) / float(lat_steps)
		var phi: float = -PI * 0.5 + PI * v
		var sp: float = sin(phi)
		var cp: float = cos(phi)
		var is_pole: bool = i == 0 or i == lat_steps
		var ring: Array = []
		for j: int in range(lon_steps):
			var theta: float = TAU * float(j) / float(lon_steps)
			var dx: float = cp * cos(theta)
			var dz: float = cp * sin(theta)
			var dy: float = sp
			var disp: float = 1.0
			if not is_pole:
				var r1: float = 1.0 - 2.0 * absf(sin(dx * 2.6 + p1) * cos(dz * 2.4 + p2))
				var r2: float = sin((dx * 3.8 - dy * 3.1) + p3) * cos((dz * 3.5 + dy * 2.9) + p1)
				var st: float = strata * sin(dy * 12.0 + dx * 1.6 + p2)
				var lo_lim: float = 0.84 if dy > 0.65 else 0.68
				disp = clampf(1.0 + angularity * (0.60 * r1 + 0.40 * r2) + st, lo_lim, 1.32)
			else:
				var py: float = -1.0 if i == 0 else 1.0
				disp = clampf(1.0 + angularity * 0.22 * sin(py * 2.8 + p2), 0.88, 1.18)
			var rr: float = maxf(0.003, cp) * disp
			var yy: float = dy * disp
			if clamp_ground and yy < 0.0:
				yy *= 0.28
				rr *= (1.0 + 0.22 * absf(dy))
			var wp: Vector3 = center + b_rot * Vector3(rr * cos(theta) * radii.x, yy * radii.y, rr * sin(theta) * radii.z)
			if clamp_ground:
				if i == 0:
					wp.y = ground_y
				elif dy < -0.25:
					wp.y = maxf(ground_y, ground_y + (wp.y - ground_y) * 0.35)
				else:
					wp.y = maxf(ground_y, wp.y)
			ring.append(wp)
		rings.append(ring)
	k.loft(rings, true, false, false, crease)


# ===== 1. 사막: cactus_a (팔 둘 사구아로 선인장, 높이 ~6.2m) =====
static func _cactus_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 주 기둥(7) + 좌팔(7) + 우팔(7) = 21 tris
		k.paint(CACTUS_MID, 0.86, 0.0, 0.08)
		_lod2_column(k, Vector3(0.0, 0.0, 0.0), Vector3(0.04, 6.1, 0.0), 0.42, 0.28)
		k.paint(CACTUS_LIT, 0.84, 0.0, 0.06)
		_lod2_column(k, Vector3(-0.22, 2.2, 0.0), Vector3(-1.35, 4.5, 0.12), 0.24, 0.18)
		_lod2_column(k, Vector3(0.22, 2.9, -0.05), Vector3(1.28, 5.2, -0.14), 0.23, 0.17)
		return

	if k.lod == 1:
		# 6각 주 기둥(60) + 좌팔 5각(50) + 우팔 5각(50) + 기저 돌(20) = 180 tris (<=200)
		k.paint(CACTUS_MID, 0.86, 0.0, 0.10)
		_taper_tube(k, [
			Vector3(0.0, 0.0, 0.0), Vector3(0.02, 2.0, 0.01),
			Vector3(0.04, 4.2, 0.0), Vector3(0.02, 5.95, -0.02), Vector3(0.02, 6.15, -0.02),
		], [0.40, 0.37, 0.34, 0.28, 0.10], 6, 0.12, 0.0, 101, false, true)
		k.paint(CACTUS_LIT, 0.84, 0.0, 0.08)
		_taper_tube(k, [
			Vector3(-0.18, 2.15, 0.02), Vector3(-0.98, 2.22, 0.10),
			Vector3(-1.34, 2.75, 0.14), Vector3(-1.38, 4.42, 0.16), Vector3(-1.38, 4.60, 0.16),
		], [0.23, 0.24, 0.25, 0.22, 0.08], 5, 0.0, 0.0, 102, false, true)
		_taper_tube(k, [
			Vector3(0.18, 2.85, -0.04), Vector3(0.92, 2.94, -0.14),
			Vector3(1.26, 3.45, -0.20), Vector3(1.28, 5.02, -0.22), Vector3(1.28, 5.18, -0.22),
		], [0.22, 0.23, 0.24, 0.21, 0.08], 5, 0.0, 0.0, 103, false, true)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
		_rock_chunk(k, Vector3(0.32, 0.16, 0.34), Vector3(0.50, 0.26, 0.42), 2, 5, 104, 0.18, 0.0, 0.45)
		return

	# LOD 0: 10줄 세로 골 파인 주 기둥(~440) + 팔 둘(~640) + 꽃눈 3개(96) + 사막 돌받침(128) ≈ 1,304 tris
	k.paint(CACTUS_MID, 0.85, 0.0, 0.10)
	_ribbed_cactus(k, [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.02, 1.0, 0.01),
		Vector3(0.04, 2.2, 0.02),
		Vector3(0.05, 3.6, 0.0),
		Vector3(0.03, 4.9, -0.02),
		Vector3(0.02, 5.85, -0.02),
	], [0.43, 0.37, 0.39, 0.36, 0.33, 0.28], 10, 0.12, 20, true, true)
	# 왼쪽 팔(낮게 뻗어 크게 꺾임)
	k.paint(CACTUS_LIT, 0.84, 0.0, 0.08)
	_ribbed_cactus(k, [
		Vector3(-0.18, 2.12, 0.04),
		Vector3(-0.68, 2.08, 0.09),
		Vector3(-1.12, 2.26, 0.14),
		Vector3(-1.35, 2.75, 0.17),
		Vector3(-1.39, 3.55, 0.18),
		Vector3(-1.37, 4.38, 0.18),
	], [0.22, 0.24, 0.26, 0.26, 0.24, 0.21], 8, 0.12, 16, false, true)
	# 오른쪽 팔(조금 높게 반대편으로 뻗음)
	k.paint(CACTUS_DARK, 0.86, 0.0, 0.09)
	_ribbed_cactus(k, [
		Vector3(0.18, 2.86, -0.04),
		Vector3(0.66, 2.82, -0.10),
		Vector3(1.08, 3.00, -0.16),
		Vector3(1.28, 3.48, -0.21),
		Vector3(1.30, 4.25, -0.23),
		Vector3(1.28, 4.96, -0.23),
	], [0.21, 0.23, 0.25, 0.25, 0.23, 0.20], 8, 0.12, 16, false, true)
	# 꼭대기 사막 노란 꽃눈
	k.paint(CACTUS_FLOWER, 0.72, 0.0, 0.02)
	_blob(k, Vector3(0.02, 6.18, -0.02), Vector3(0.14, 0.08, 0.14), 2, 6, 0.18, 111, 1.1)
	_blob(k, Vector3(-1.37, 4.62, 0.18), Vector3(0.11, 0.07, 0.11), 2, 6, 0.18, 112, 1.1)
	_blob(k, Vector3(1.28, 5.18, -0.23), Vector3(0.11, 0.07, 0.11), 2, 6, 0.18, 113, 1.1)
	# 밑동 모래·붉은 자갈 받침
	k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
	_rock_chunk(k, Vector3(0.38, 0.14, 0.34), Vector3(0.56, 0.28, 0.44), 4, 8, 114, 0.22, 0.0, 0.42)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.14)
	_rock_chunk(k, Vector3(-0.42, 0.11, -0.28), Vector3(0.44, 0.22, 0.38), 4, 8, 115, 0.22, 0.0, 0.42)


# ===== 2. 사막: cactus_b (오르간파이프 + 둥근 배럴 선인장 무리, 높이 ~4.4m) =====
static func _cactus_b(k: MeshKit) -> void:
	if k.lod == 2:
		# 3가닥 선인장 기둥 = 21 tris
		k.paint(CACTUS_MID, 0.86, 0.0, 0.08)
		_lod2_column(k, Vector3(0.0, 0.0, 0.0), Vector3(-0.15, 4.3, 0.08), 0.28, 0.20)
		k.paint(CACTUS_LIT, 0.84, 0.0, 0.06)
		_lod2_column(k, Vector3(0.32, 0.0, -0.18), Vector3(0.88, 3.2, -0.45), 0.24, 0.16)
		k.paint(CACTUS_DARK, 0.87, 0.0, 0.08)
		_lod2_column(k, Vector3(-0.35, 0.0, -0.22), Vector3(-0.92, 2.6, -0.52), 0.22, 0.15)
		return

	if k.lod == 1:
		# 4개 오르간파이프 기둥(4x30=120) + 배럴 선인장 2개(2x24=48) + 바위(20) = 188 tris (<=200)
		var stems1: Array = [
			[Vector3(0.0, 0.0, 0.0), Vector3(-0.12, 2.2, 0.08), Vector3(-0.16, 4.2, 0.10), 0.27, 0.20, CACTUS_MID],
			[Vector3(0.28, 0.0, -0.16), Vector3(0.68, 1.5, -0.34), Vector3(0.82, 3.25, -0.42), 0.23, 0.17, CACTUS_LIT],
			[Vector3(-0.30, 0.0, -0.20), Vector3(-0.74, 1.2, -0.40), Vector3(-0.88, 2.65, -0.48), 0.22, 0.16, CACTUS_DARK],
			[Vector3(0.14, 0.0, 0.34), Vector3(0.38, 1.1, 0.72), Vector3(0.45, 2.25, 0.85), 0.20, 0.15, CACTUS_MID],
		]
		for si: int in range(stems1.size()):
			var st: Array = stems1[si]
			k.paint(st[5], 0.85, 0.0, 0.08)
			var top_p: Vector3 = (st[2] as Vector3) + Vector3(0, 0.18, 0)
			_taper_tube(k, [st[0], st[1], st[2], top_p], [float(st[3]), float(st[3]) * 0.92, float(st[4]), 0.03], 5, 0.0, 0.0, 120 + si, false, false)
		k.paint(CACTUS_LIT, 0.84, 0.0, 0.06)
		_blob(k, Vector3(-0.72, 0.44, 0.56), Vector3(0.46, 0.44, 0.44), 2, 6, 0.10, 125, 1.0, Vector3.ZERO, 0.25)
		k.paint(CACTUS_MID, 0.86, 0.0, 0.08)
		_blob(k, Vector3(0.86, 0.32, 0.42), Vector3(0.34, 0.32, 0.34), 2, 6, 0.10, 126, 1.0, Vector3.ZERO, 0.25)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
		_rock_chunk(k, Vector3(-0.22, 0.14, 0.82), Vector3(0.48, 0.24, 0.40), 2, 5, 127, 0.18, 0.0, 0.45)
		return

	# LOD 0: 6가닥 세로 골 파인 오르간파이프(~1,080) + 둥근 배럴 선인장 2개(~240) + 꽃 + 사막 돌(~160) ≈ 1,480 tris
	var stems0: Array = [
		[[Vector3(0.0, 0.0, 0.0), Vector3(-0.08, 1.3, 0.05), Vector3(-0.14, 2.8, 0.08), Vector3(-0.15, 4.15, 0.09)], [0.28, 0.26, 0.24, 0.20], CACTUS_MID],
		[[Vector3(0.24, 0.0, -0.14), Vector3(0.56, 0.85, -0.28), Vector3(0.78, 2.05, -0.40), Vector3(0.84, 3.25, -0.44)], [0.24, 0.23, 0.21, 0.17], CACTUS_LIT],
		[[Vector3(-0.28, 0.0, -0.18), Vector3(-0.62, 0.72, -0.34), Vector3(-0.84, 1.72, -0.46), Vector3(-0.88, 2.70, -0.50)], [0.22, 0.21, 0.19, 0.16], CACTUS_DARK],
		[[Vector3(0.14, 0.0, 0.28), Vector3(0.32, 0.65, 0.58), Vector3(0.44, 1.48, 0.78), Vector3(0.46, 2.30, 0.84)], [0.20, 0.19, 0.17, 0.14], CACTUS_MID],
		[[Vector3(-0.18, 0.0, 0.26), Vector3(-0.46, 0.55, 0.48), Vector3(-0.56, 1.32, 0.62), Vector3(-0.58, 1.95, 0.64)], [0.18, 0.17, 0.15, 0.12], CACTUS_LIT],
		[[Vector3(0.42, 0.0, 0.12), Vector3(0.82, 0.50, 0.22), Vector3(1.06, 1.20, 0.26), Vector3(1.10, 1.80, 0.26)], [0.17, 0.16, 0.14, 0.11], CACTUS_DARK],
	]
	for st: Array in stems0:
		k.paint(st[2], 0.85, 0.0, 0.09)
		_ribbed_cactus(k, st[0], st[1], 7, 0.13, 14, true, true)
	# 둥근 배럴 선인장 2개 + 노란 꽃관
	k.paint(CACTUS_LIT, 0.84, 0.0, 0.08)
	_ribbed_cactus(k, [
		Vector3(-0.78, 0.0, 0.62), Vector3(-0.78, 0.26, 0.62), Vector3(-0.78, 0.56, 0.62),
	], [0.34, 0.46, 0.40], 10, 0.14, 18, true, true)
	k.paint(CACTUS_MID, 0.85, 0.0, 0.08)
	_ribbed_cactus(k, [
		Vector3(0.88, 0.0, 0.48), Vector3(0.88, 0.20, 0.48), Vector3(0.88, 0.42, 0.48),
	], [0.26, 0.35, 0.30], 8, 0.14, 16, true, true)
	k.paint(CACTUS_FLOWER, 0.72, 0.0, 0.02)
	_blob(k, Vector3(-0.78, 0.96, 0.62), Vector3(0.16, 0.07, 0.16), 2, 6, 0.16, 130, 1.1)
	_blob(k, Vector3(0.88, 0.72, 0.48), Vector3(0.13, 0.06, 0.13), 2, 6, 0.16, 131, 1.1)
	_blob(k, Vector3(-0.15, 4.38, 0.09), Vector3(0.10, 0.06, 0.10), 2, 5, 0.14, 132, 1.1)
	# 사막 자갈 받침 3개
	for rk: Array in [
		[Vector3(-0.15, 0.12, -0.68), Vector3(0.55, 0.26, 0.42), SANDROCK_MID, 133],
		[Vector3(0.62, 0.10, -0.78), Vector3(0.42, 0.20, 0.34), SANDROCK_DARK, 134],
		[Vector3(-0.34, 0.10, 0.96), Vector3(0.38, 0.18, 0.32), SANDROCK_LIT, 135],
	]:
		k.paint(rk[2], 0.94, 0.0, 0.12)
		_rock_chunk(k, rk[0], rk[1], 3, 7, int(rk[3]), 0.22, 0.0, 0.42)


# ===== 3. 사막: palm_a (곧게 솟은 대추야자, 높이 ~10.4m) =====
static func _palm_a(k: MeshKit) -> void:
	var pal: Array = [PALM_LEAF_DARK, PALM_LEAF_MID, PALM_LEAF_LIT]
	var top_pt := Vector3(0.42, 8.85, 0.24)
	if k.lod == 2:
		# 3각 줄기(6) + 4각 우산형 야자 수관(16) = 22 tris
		k.paint(PALM_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), top_pt], [0.36, 0.18], 3, 0.25, 0.0, 201, false, false)
		k.paint(PALM_LEAF_MID, 0.84, 0.0, 0.08)
		_blob(k, top_pt + Vector3(0.0, 0.35, 0.0), Vector3(3.6, 1.35, 3.6), 2, 4, 0.10, 202, 1.15, Vector3.ZERO, 0.35)
		return

	if k.lod == 1:
		# 5각 휜 줄기 4구간(40) + 수관핵(16) + 7개 3각 3구간 아치 잎(7x18=126) = 182 tris (<=200)
		k.paint(PALM_BARK, 0.94, 0.0, 0.32)
		var pts1: Array = []
		var rad1: Array = []
		for i: int in range(5):
			var t: float = float(i) / 4.0
			pts1.append(Vector3(0.42 * sin(t * PI * 0.58), lerpf(0.0, 8.85, t), 0.24 * sin(t * PI * 0.58)))
			rad1.append(lerpf(0.38, 0.18, t))
		_taper_tube(k, pts1, rad1, 5, 0.35, 0.0, 205, false, false)
		k.paint(PALM_BARK_DARK, 0.94, 0.0, 0.25)
		_blob(k, top_pt, Vector3(0.44, 0.36, 0.44), 2, 4, 0.08, 206, 1.0)
		for i: int in range(7):
			var yaw: float = float(i) * TAU / 7.0 + 0.2
			var high: bool = i % 2 == 0
			k.paint(PALM_LEAF_LIT if high else PALM_LEAF_MID, 0.84, 0.0, 0.08)
			_palm_frond(k, top_pt + Vector3(0, 0.12 if high else -0.05, 0), yaw, 0.78 if high else 0.45, 3.6 if high else 4.1, 1.48, 2.35 if high else 2.95, 3, 3, 210 + i, 0.28)
		return

	# LOD 0: 14단 마디 줄기(~240) + 마른 잎자루 치마(64) + 대추 송이 4개(96) + 14개 3D 깃꼴 아치 잎(~1,260) ≈ 1,660 tris
	k.paint(PALM_BARK, 0.94, 0.0, 0.35)
	var pts0: Array = []
	var rad0: Array = []
	for i: int in range(15):
		var t: float = float(i) / 14.0
		var bend: float = sin(t * PI * 0.58)
		pts0.append(Vector3(0.42 * bend, lerpf(0.0, 8.85, t), 0.24 * bend))
		var rib: float = 1.0 + (0.09 if i % 2 == 1 else -0.04)
		rad0.append(lerpf(0.40, 0.19, pow(t, 0.82)) * rib)
	_taper_tube(k, pts0, rad0, 8, 0.55, 0.02, 220, true, true, 0.72)
	# 대추야자 특유의 굵은 수관 밑 잎자루 뭉치
	k.paint(PALM_BARK_DARK, 0.94, 0.0, 0.25)
	_blob(k, top_pt + Vector3(0, -0.14, 0), Vector3(0.46, 0.42, 0.46), 4, 8, 0.20, 221, 0.95)
	# 늘어진 금빛 대추 송이 4개
	k.paint(DATE_GOLD, 0.52, 0.0, 0.08)
	for di: int in range(4):
		var da: float = float(di) * PI * 0.5 + 0.45
		var dp: Vector3 = top_pt + Vector3(cos(da) * 0.42, -0.46, sin(da) * 0.42)
		_blob(k, dp, Vector3(0.18, 0.28, 0.18), 3, 5, 0.14, 224 + di, 1.1)
	# 14개 3D 깃꼴 아치 잎(아래 마른/어두운 잎 4 + 중간 6 + 위 4)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.18
		k.paint(PALM_DRY if i % 2 == 0 else pal[0], 0.94, 0.0, 0.10)
		_palm_frond(k, top_pt + Vector3(0, -0.12, 0), yaw, 0.28, 4.1, 1.42, 3.35, 8, 6, 230 + i * 7, 0.34)
	for i: int in range(6):
		var yaw: float = float(i) * TAU / 6.0 + 0.55
		k.paint(_tint(pal[1], 0.93 + float(i % 3) * 0.05, float(i % 3 - 1) * 0.3), 0.84, 0.0, 0.08)
		_palm_frond(k, top_pt + Vector3(0, 0.05, 0), yaw, 0.68, 4.15, 1.52, 2.75, 8, 6, 250 + i * 11, 0.34)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.92
		k.paint(_tint(pal[2], 0.95 + float(i) * 0.02, 0.25), 0.82, 0.0, 0.06)
		_palm_frond(k, top_pt + Vector3(0, 0.20, 0), yaw, 1.04, 3.2, 1.24, 1.65, 8, 6, 270 + i * 13, 0.32)


# ===== 4. 사막: palm_b (바람에 크게 기운 야자수, 높이 ~8.3m, 기울어짐 ~3.2m) =====
static func _palm_b(k: MeshKit) -> void:
	var pal: Array = [PALM_LEAF_DARK, PALM_LEAF_MID, PALM_LEAF_LIT]
	var mid_pt := Vector3(1.55, 3.9, 0.78)
	var top_pt := Vector3(3.05, 7.15, 1.50)
	if k.lod == 2:
		# 2단 휜 3각 줄기(12) + 3각 우산 수관(12) = 24 tris
		k.paint(PALM_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), mid_pt, top_pt], [0.38, 0.24, 0.16], 3, 0.24, 0.0, 301, false, false)
		k.paint(PALM_LEAF_LIT, 0.84, 0.0, 0.08)
		_blob(k, top_pt + Vector3(0.25, 0.25, 0.12), Vector3(3.4, 1.25, 3.4), 2, 3, 0.10, 302, 1.15, Vector3(0.08, 0.4, -0.18), 0.32)
		return

	if k.lod == 1:
		# 5각 휜 줄기 5구간(50) + 수관핵(16) + 7개 3각 3구간 잎(126) = 192 tris (<=200)
		k.paint(PALM_BARK, 0.94, 0.0, 0.32)
		var pts1: Array = []
		var rad1: Array = []
		for i: int in range(6):
			var t: float = float(i) / 5.0
			var curve: float = pow(t, 1.18)
			pts1.append(Vector3(3.05 * curve, lerpf(0.0, 7.15, t), 1.50 * curve))
			rad1.append(lerpf(0.38, 0.16, t))
		_taper_tube(k, pts1, rad1, 5, 0.38, 0.0, 305, false, false)
		k.paint(PALM_BARK_DARK, 0.94, 0.0, 0.25)
		_blob(k, top_pt, Vector3(0.42, 0.34, 0.42), 2, 4, 0.08, 306, 1.0)
		for i: int in range(7):
			var yaw: float = float(i) * TAU / 7.0 + 0.45
			var high: bool = i % 2 == 0
			var wind_boost: float = 0.45 if cos(yaw - 0.46) > 0.2 else -0.25
			k.paint(PALM_LEAF_LIT if high else PALM_LEAF_MID, 0.84, 0.0, 0.08)
			_palm_frond(k, top_pt + Vector3(0, 0.10 if high else -0.04, 0), yaw, 0.72 if high else 0.40, (3.4 if high else 3.9) + wind_boost, 1.44, 2.25 if high else 2.85, 3, 3, 310 + i, 0.28)
		return

	# LOD 0: 크게 휜 14단 마디 줄기(~240) + 수관핵(64) + 코코넛(90) + 14개 바람 탄 깃꼴 잎(~1,260) ≈ 1,654 tris
	k.paint(PALM_BARK, 0.94, 0.0, 0.35)
	var pts0: Array = []
	var rad0: Array = []
	for i: int in range(15):
		var t: float = float(i) / 14.0
		# 밑동은 지면에서 거의 수직으로 솟았다가 위로 갈수록 크게 기울어 자연스럽게 안착한다
		var curve: float = pow(t, 1.18)
		pts0.append(Vector3(3.05 * curve, lerpf(0.0, 7.15, t), 1.50 * curve))
		var rib: float = 1.0 + (0.09 if i % 2 == 1 else -0.04)
		rad0.append(lerpf(0.40, 0.17, pow(t, 0.85)) * rib)
	_taper_tube(k, pts0, rad0, 8, 0.62, 0.02, 320, true, true, 0.72)
	k.paint(PALM_BARK_DARK, 0.94, 0.0, 0.25)
	_blob(k, top_pt + Vector3(-0.04, -0.10, -0.02), Vector3(0.42, 0.36, 0.42), 4, 7, 0.18, 321, 0.95)
	k.paint(Color("#4a331d"), 0.52, 0.0, 0.12)
	for ci: int in range(3):
		var ca: float = float(ci) * TAU / 3.0 + 0.3
		_blob(k, top_pt + Vector3(cos(ca) * 0.32, -0.34, sin(ca) * 0.32), Vector3(0.17, 0.21, 0.16), 3, 5, 0.08, 324 + ci, 1.2)
	# 기운 방향(+X, +Z, yaw≈0.46)으로 조금 더 길게 뻗고 처지는 14개 잎
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.25
		var wb: float = 0.45 * cos(yaw - 0.46)
		k.paint(PALM_DRY if i == 1 else pal[0], 0.94, 0.0, 0.10)
		_palm_frond(k, top_pt + Vector3(0, -0.10, 0), yaw, 0.32, 3.9 + wb, 1.44, 3.2, 8, 6, 330 + i * 7, 0.34)
	for i: int in range(6):
		var yaw: float = float(i) * TAU / 6.0 + 0.6
		var wb: float = 0.40 * cos(yaw - 0.46)
		k.paint(_tint(pal[1], 0.93 + float(i % 3) * 0.05, float(i % 3 - 1) * 0.3), 0.84, 0.0, 0.08)
		_palm_frond(k, top_pt + Vector3(0, 0.04, 0), yaw, 0.62, 3.9 + wb, 1.48, 2.65, 8, 6, 350 + i * 11, 0.34)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.95
		var wb: float = 0.30 * cos(yaw - 0.46)
		k.paint(_tint(pal[2], 0.95 + float(i) * 0.02, 0.25), 0.82, 0.0, 0.06)
		_palm_frond(k, top_pt + Vector3(0, 0.18, 0), yaw, 0.96, 3.0 + wb, 1.20, 1.65, 8, 6, 370 + i * 13, 0.32)


# ===== 조슈아트리 뾰족 잎송이 / 층리 사암 / 오아시스 야자 도우미 =====

# 가지 끝에서 사방으로 뾰족하게 뻗는 3D 칼잎 송이(조슈아트리).
static func _yucca_tuft(k: MeshKit, center: Vector3, axis_dir: Vector3, radius: float, blades: int, seed_val: int) -> void:
	var up_d: Vector3 = axis_dir.normalized()
	var ref := Vector3.RIGHT if absf(up_d.x) < 0.85 else Vector3.FORWARD
	var s1: Vector3 = up_d.cross(ref).normalized()
	var s2: Vector3 = up_d.cross(s1).normalized()
	# 밑동 마른 갈색 잎 치마
	k.paint(PALM_DRY, 0.94, 0.0, 0.12)
	_blob(k, center - up_d * (radius * 0.18), Vector3(radius * 0.42, radius * 0.36, radius * 0.42), 2, 5, 0.18, seed_val, 0.9)
	# 사방으로 뾰족하게 솟은 3D 단검 잎들
	for i: int in range(blades):
		var t_ring: float = float(i) / float(maxi(1, blades - 1))
		var elev: float = lerpf(-0.18, 1.18, t_ring)
		var yaw: float = float(i) * 2.39996 + float(seed_val % 17) * 0.3
		var dir: Vector3 = ((s1 * cos(yaw) + s2 * sin(yaw)) * cos(elev) + up_d * sin(elev)).normalized()
		var len_b: float = radius * (0.78 + 0.34 * absf(sin(float(seed_val + i * 11))))
		var p0: Vector3 = center + dir * (radius * 0.12)
		var p1: Vector3 = center + dir * len_b
		k.paint(JOSHUA_LEAF_LIT if elev > 0.45 else JOSHUA_LEAF_DARK, 0.85, 0.0, 0.06)
		_lod2_column(k, p0, p1, radius * 0.13, 0.012)


# 수평 퇴적 지층 단차가 또렷한 붉은 사암 암반(메사·뷰트).
# 평평한 꼭대기와 계단식 절벽 단차를 하나의 연속 메쉬로 깎아 우산 턱이 생기지 않게 한다.
static func _strata_rock(
	k: MeshKit,
	center: Vector3,
	rx: float,
	rz: float,
	height: float,
	tiers: int,
	lon: int,
	seed_val: int,
	rot_y: float = 0.0,
	top_scale: float = 0.42
) -> void:
	var b_rot := Basis(Vector3.UP, rot_y)
	var ph1: float = float(seed_val * 37 % 313) * 0.02
	var ph2: float = float(seed_val * 83 % 313) * 0.02
	var rings: Array = []
	for i: int in range(tiers + 1):
		var t: float = float(i) / float(tiers)
		var yy: float = height * t
		# 바닥은 넓고 위로 갈수록 자연스럽게 좁아지며, 지층 계단이 절벽처럼 깎인다
		var base_taper: float = lerpf(1.06, top_scale, pow(t, 0.72))
		var stair: float = 1.0 + 0.09 * sin(t * TAU * 3.0 + ph1) + 0.05 * cos(t * TAU * 6.0)
		var taper: float = base_taper * stair
		if i == tiers:
			taper = 0.015
		elif i == tiers - 1:
			taper = top_scale * 0.96
			yy = height * 0.985
		var ring: Array = []
		for j: int in range(lon):
			var a: float = TAU * float(j) / float(lon)
			var asym: float = 1.0 + 0.16 * cos(a * 2.0 + ph1) + 0.12 * sin(a * 3.0 + ph2) + 0.06 * cos(a * 5.0 - ph1)
			var crag: float = 1.0 + 0.07 * sin(a * 4.0 + t * 8.0 + ph2)
			var rr_x: float = rx * taper * asym * crag
			var rr_z: float = rz * taper * asym * crag
			var y_off: float = 0.0 if (i == 0 or i >= tiers - 1) else (0.10 * height / float(tiers) * sin(a * 3.0 + ph1))
			ring.append(center + b_rot * Vector3(cos(a) * rr_x, maxf(0.0, yy + y_off), sin(a) * rr_z))
		rings.append(ring)
	k.loft(rings, true, false, false, 0.36)


# 오아시스·해변 등에 재사용할 간결한 야자수 배치 도우미.
static func _oasis_palm(
	k: MeshKit,
	base: Vector3,
	lean_vec: Vector3,
	height: float,
	frond_count: int,
	frond_len: float,
	trunk_segs: int,
	trunk_sides: int,
	frond_segs: int,
	frond_ring: int,
	seed_val: int
) -> void:
	var pts: Array = []
	var rads: Array = []
	var top_pt: Vector3 = base + lean_vec + Vector3(0.0, height, 0.0)
	for i: int in range(trunk_segs + 1):
		var t: float = float(i) / float(trunk_segs)
		var c: float = pow(t, 1.15)
		pts.append(base + Vector3(lean_vec.x * c, height * t, lean_vec.z * c))
		var rib: float = 1.0 + (0.07 if (trunk_segs >= 8 and i % 2 == 1) else 0.0)
		rads.append(lerpf(0.32, 0.14, t) * rib)
	k.paint(PALM_BARK, 0.94, 0.0, 0.30)
	_taper_tube(k, pts, rads, trunk_sides, 0.45, 0.0, seed_val, false, true, 0.78)
	var pal: Array = [PALM_LEAF_DARK, PALM_LEAF_MID, PALM_LEAF_LIT]
	for i: int in range(frond_count):
		var yaw: float = float(i) * TAU / float(frond_count) + float(seed_val % 11) * 0.3
		var tier: int = i % 3
		var pitch: float = 0.35 if tier == 0 else (0.68 if tier == 1 else 0.98)
		var droop: float = frond_len * (0.78 if tier == 0 else (0.62 if tier == 1 else 0.46))
		var fl: float = frond_len * (0.95 if tier == 2 else 1.05)
		k.paint(pal[tier], 0.84, 0.0, 0.08)
		_palm_frond(k, top_pt + Vector3(0, float(tier - 1) * 0.08, 0), yaw, pitch, fl, fl * 0.34, droop, frond_segs, frond_ring, seed_val + i * 7, 0.30)


# ===== 5. 사막: joshua_a (가지 끝에 뾰족한 잎 조슈아트리, 높이 ~5.8m) =====
static func _joshua_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 3각 줄기(6) + 3각 갈래(6) + 3각 잎뭉치(12) = 24 tris
		k.paint(JOSHUA_BARK, 0.94, 0.0, 0.25)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(-0.35, 3.8, 0.15)], [0.34, 0.16], 3, 0.20, 0.0, 401, false, false)
		_taper_tube(k, [Vector3(-0.18, 2.2, 0.08), Vector3(1.15, 4.1, -0.35)], [0.20, 0.12], 3, 0.0, 0.0, 402, false, false)
		k.paint(JOSHUA_LEAF_LIT, 0.85, 0.0, 0.08)
		_blob(k, Vector3(0.25, 4.65, -0.05), Vector3(1.95, 1.35, 1.65), 2, 3, 0.18, 403, 0.9)
		return

	if k.lod == 1:
		# 5각 줄기(20) + 4갈래 가지(4x16=64) + 5개 뾰족 잎송이 2x5(100) = 184 tris (<=200)
		k.paint(JOSHUA_BARK, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(-0.08, 1.4, 0.04), Vector3(-0.16, 2.6, 0.08)], [0.36, 0.28, 0.24], 5, 0.32, 0.0, 405, false, false)
		var b1: Array = [
			[[Vector3(-0.16, 2.5, 0.08), Vector3(-1.05, 3.4, 0.45), Vector3(-1.32, 4.55, 0.58)], [0.20, 0.15, 0.11]],
			[[Vector3(-0.14, 2.55, 0.06), Vector3(0.85, 3.5, -0.38), Vector3(1.22, 4.75, -0.55)], [0.19, 0.14, 0.11]],
			[[Vector3(-0.15, 2.55, 0.08), Vector3(-0.12, 3.9, -0.68), Vector3(-0.18, 5.15, -0.82)], [0.18, 0.13, 0.10]],
			[[Vector3(-0.16, 2.45, 0.10), Vector3(0.32, 3.3, 0.88), Vector3(0.48, 4.25, 1.12)], [0.17, 0.12, 0.10]],
		]
		for bi: int in range(b1.size()):
			_taper_tube(k, b1[bi][0], b1[bi][1], 4, 0.0, 0.0, 410 + bi, false, false)
		for ti: int in range(4):
			var tip: Vector3 = (b1[ti][0] as Array)[2]
			k.paint(JOSHUA_LEAF_LIT if ti % 2 == 0 else JOSHUA_LEAF_DARK, 0.85, 0.0, 0.06)
			_blob(k, tip + Vector3(0, 0.22, 0), Vector3(0.72, 0.68, 0.72), 2, 5, 0.24, 420 + ti, 0.65)
		k.paint(JOSHUA_LEAF_LIT, 0.85, 0.0, 0.06)
		_blob(k, Vector3(0.0, 4.1, 0.0), Vector3(0.55, 0.52, 0.55), 2, 5, 0.22, 425, 0.65)
		return

	# LOD 0: 거친 섬유질 줄기 + 2단 분기 7갈래 가지(~420) + 가지 끝 뾰족한 칼잎 송이 8개(8x112=896) + 사막 돌(80) ≈ 1,396 tris
	k.paint(JOSHUA_BARK, 0.94, 0.0, 0.30)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(-0.04, 0.75, 0.02),
		Vector3(-0.12, 1.65, 0.06), Vector3(-0.18, 2.55, 0.09),
	], [0.38, 0.31, 0.27, 0.24], 7, 0.45, 0.09, 430, true, true, 0.85)
	var limbs0: Array = [
		# 주 가지 1 → 2갈래
		[[Vector3(-0.18, 2.45, 0.09), Vector3(-0.85, 3.05, 0.42), Vector3(-1.35, 3.78, 0.65), Vector3(-1.46, 4.55, 0.70)], [0.21, 0.17, 0.14, 0.11], 0.68],
		[[Vector3(-0.85, 3.05, 0.42), Vector3(-0.78, 3.85, 1.05), Vector3(-0.72, 4.52, 1.24)], [0.15, 0.12, 0.10], 0.58],
		# 주 가지 2 → 2갈래
		[[Vector3(-0.15, 2.50, 0.07), Vector3(0.68, 3.12, -0.30), Vector3(1.22, 3.92, -0.52), Vector3(1.36, 4.82, -0.60)], [0.20, 0.16, 0.13, 0.11], 0.70],
		[[Vector3(0.68, 3.12, -0.30), Vector3(1.38, 3.45, 0.35), Vector3(1.58, 4.18, 0.55)], [0.14, 0.12, 0.10], 0.56],
		# 주 가지 3(가장 높은 중앙)
		[[Vector3(-0.16, 2.52, 0.06), Vector3(-0.14, 3.55, -0.45), Vector3(-0.08, 4.58, -0.72), Vector3(-0.05, 5.38, -0.78)], [0.19, 0.15, 0.13, 0.10], 0.74],
		# 주 가지 4(낮은 앞쪽)
		[[Vector3(-0.16, 2.35, 0.10), Vector3(0.28, 2.95, 0.78), Vector3(0.46, 3.72, 1.15), Vector3(0.50, 4.32, 1.22)], [0.17, 0.14, 0.12, 0.10], 0.60],
		# 주 가지 5(뒤쪽)
		[[Vector3(-0.15, 2.48, 0.05), Vector3(-0.88, 3.18, -0.65), Vector3(-1.12, 4.02, -0.96)], [0.16, 0.13, 0.10], 0.58],
		# 낮은 곁가지
		[[Vector3(-0.10, 1.68, 0.06), Vector3(0.62, 2.15, 0.45), Vector3(0.86, 2.85, 0.58)], [0.14, 0.12, 0.10], 0.52],
	]
	for li: int in range(limbs0.size()):
		var pts: Array = limbs0[li][0]
		var rads: Array = limbs0[li][1]
		var tr: float = float(limbs0[li][2])
		k.paint(JOSHUA_BARK, 0.94, 0.0, 0.28)
		_taper_tube(k, pts, rads, 6, 0.0, 0.08, 440 + li, false, true, 0.85)
		var tip_p: Vector3 = pts[pts.size() - 1]
		var tip_d: Vector3 = (tip_p - (pts[pts.size() - 2] as Vector3)).normalized()
		_yucca_tuft(k, tip_p + tip_d * 0.12, tip_d, tr * 1.22, 16, 460 + li * 17)
	# 밑동 사막 자갈
	k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
	_rock_chunk(k, Vector3(0.42, 0.12, -0.32), Vector3(0.48, 0.22, 0.38), 3, 7, 490, 0.22, 0.0, 0.42)


# ===== 6. 사막: dead_tree_a (햇볕에 바랜 고사목, 높이 ~6.8m) =====
static func _dead_tree_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 3가닥 마른 기둥·가지 = 21 tris
		k.paint(DEAD_WOOD_LIT, 0.94, 0.0, 0.16)
		_lod2_column(k, Vector3(0.0, 0.0, 0.0), Vector3(-0.35, 6.2, 0.22), 0.38, 0.10)
		_lod2_column(k, Vector3(-0.18, 2.8, 0.10), Vector3(2.2, 5.4, -0.85), 0.18, 0.05)
		_lod2_column(k, Vector3(-0.22, 3.3, 0.12), Vector3(-2.1, 5.2, 1.05), 0.16, 0.05)
		return

	if k.lod == 1:
		# 5각 휜 줄기(40) + 4갈래 마른 가지(4x24=96) + 잔가지 2개(24) = 160 tris (<=200)
		k.paint(DEAD_WOOD_LIT, 0.94, 0.0, 0.18)
		_taper_tube(k, [
			Vector3(0.0, 0.0, 0.0), Vector3(-0.08, 1.6, 0.05),
			Vector3(-0.22, 3.4, 0.14), Vector3(-0.10, 5.2, -0.05), Vector3(-0.28, 6.65, -0.15),
		], [0.44, 0.30, 0.23, 0.14, 0.04], 5, 0.45, 0.0, 501, false, true)
		_taper_tube(k, [Vector3(-0.18, 2.75, 0.10), Vector3(1.05, 3.85, -0.45), Vector3(2.25, 4.95, -0.92), Vector3(2.65, 5.65, -1.05)], [0.19, 0.13, 0.08, 0.03], 4, 0.0, 0.0, 502, false, true)
		_taper_tube(k, [Vector3(-0.22, 3.25, 0.14), Vector3(-1.15, 4.15, 0.65), Vector3(-2.15, 4.95, 1.15), Vector3(-2.55, 5.55, 1.35)], [0.17, 0.12, 0.07, 0.03], 4, 0.0, 0.0, 503, false, true)
		_taper_tube(k, [Vector3(-0.16, 3.95, 0.06), Vector3(0.45, 4.85, 1.15), Vector3(0.92, 5.65, 1.75)], [0.14, 0.09, 0.03], 4, 0.0, 0.0, 504, false, true)
		_taper_tube(k, [Vector3(-0.12, 4.65, -0.02), Vector3(-0.78, 5.45, -1.05), Vector3(-1.18, 6.25, -1.48)], [0.12, 0.08, 0.03], 4, 0.0, 0.0, 505, false, true)
		return

	# LOD 0: 뒤틀린 고사목 줄기 + 드러난 뿌리 4가닥 + 굵은 가지 5개 + 부러진 잔가지 7개 + 사막 돌 ≈ 1,080 tris
	k.paint(DEAD_WOOD_LIT, 0.94, 0.0, 0.20)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(-0.04, 0.9, 0.04),
		Vector3(-0.16, 2.1, 0.12), Vector3(-0.24, 3.4, 0.16),
		Vector3(-0.12, 4.7, 0.02), Vector3(-0.18, 5.85, -0.10), Vector3(-0.34, 6.75, -0.18),
	], [0.46, 0.34, 0.29, 0.24, 0.17, 0.10, 0.03], 8, 0.58, 0.08, 510, true, true, 0.78)
	# 땅 위로 뻗어 나온 마른 뿌리 4가닥
	k.paint(DEAD_WOOD_DARK, 0.94, 0.0, 0.24)
	for ri: int in range(4):
		var ra: float = float(ri) * PI * 0.5 + 0.35
		_taper_tube(k, [
			Vector3(cos(ra) * 0.28, 0.55, sin(ra) * 0.28),
			Vector3(cos(ra) * 0.78, 0.22, sin(ra) * 0.78),
			Vector3(cos(ra) * 1.25, 0.03, sin(ra) * 1.25),
		], [0.16, 0.10, 0.035], 5, 0.0, 0.04, 515 + ri, false, true)
	# 주요 마른 가지 5개 + 꺾인 잔가지 7개
	var branches0: Array = [
		[[Vector3(-0.18, 2.65, 0.12), Vector3(0.65, 3.25, -0.25), Vector3(1.55, 4.10, -0.65), Vector3(2.35, 5.05, -0.95), Vector3(2.78, 5.82, -1.12)], [0.21, 0.16, 0.12, 0.07, 0.025], 6, DEAD_WOOD_LIT],
		[[Vector3(1.55, 4.10, -0.65), Vector3(1.98, 4.25, 0.18), Vector3(2.38, 4.78, 0.58)], [0.10, 0.06, 0.022], 5, DEAD_WOOD_DARK],
		[[Vector3(0.65, 3.25, -0.25), Vector3(0.92, 4.18, -0.98), Vector3(1.12, 4.95, -1.35)], [0.10, 0.06, 0.022], 5, DEAD_WOOD_LIT],
		[[Vector3(-0.22, 3.20, 0.15), Vector3(-0.92, 3.78, 0.55), Vector3(-1.75, 4.52, 0.96), Vector3(-2.45, 5.38, 1.32)], [0.19, 0.14, 0.09, 0.028], 6, DEAD_WOOD_LIT],
		[[Vector3(-1.75, 4.52, 0.96), Vector3(-2.22, 4.35, 0.35), Vector3(-2.65, 4.65, -0.05)], [0.09, 0.055, 0.02], 5, DEAD_WOOD_DARK],
		[[Vector3(-0.92, 3.78, 0.55), Vector3(-0.95, 4.75, 1.18), Vector3(-1.02, 5.55, 1.48)], [0.10, 0.06, 0.022], 5, DEAD_WOOD_LIT],
		[[Vector3(-0.18, 3.92, 0.08), Vector3(0.32, 4.55, 0.85), Vector3(0.82, 5.32, 1.52), Vector3(1.05, 6.02, 1.82)], [0.15, 0.11, 0.07, 0.024], 5, DEAD_WOOD_LIT],
		[[Vector3(0.32, 4.55, 0.85), Vector3(0.98, 4.88, 0.95), Vector3(1.42, 5.32, 1.05)], [0.08, 0.05, 0.02], 4, DEAD_WOOD_DARK],
		[[Vector3(-0.14, 4.62, 0.0), Vector3(-0.62, 5.25, -0.78), Vector3(-1.12, 5.95, -1.35), Vector3(-1.32, 6.52, -1.58)], [0.13, 0.09, 0.055, 0.022], 5, DEAD_WOOD_LIT],
		[[Vector3(-0.16, 5.45, -0.06), Vector3(0.45, 6.15, -0.42), Vector3(0.82, 6.72, -0.62)], [0.09, 0.055, 0.02], 4, DEAD_WOOD_DARK],
		[[Vector3(-0.12, 2.05, 0.10), Vector3(-0.85, 2.25, -0.62), Vector3(-1.28, 2.65, -0.95)], [0.11, 0.065, 0.025], 5, DEAD_WOOD_DARK],
		[[Vector3(2.35, 5.05, -0.95), Vector3(2.65, 5.35, -0.42), Vector3(2.92, 5.75, -0.15)], [0.065, 0.04, 0.018], 4, DEAD_WOOD_LIT],
		[[Vector3(-2.15, 4.95, 1.15), Vector3(-2.35, 5.55, 1.55), Vector3(-2.48, 6.08, 1.72)], [0.065, 0.04, 0.018], 4, DEAD_WOOD_LIT],
		[[Vector3(-0.62, 5.25, -0.78), Vector3(-1.25, 5.45, -0.42), Vector3(-1.62, 5.78, -0.18)], [0.075, 0.045, 0.018], 4, DEAD_WOOD_DARK],
	]
	for bi: int in range(branches0.size()):
		var b: Array = branches0[bi]
		k.paint(b[3], 0.94, 0.0, 0.18)
		_taper_tube(k, b[0], b[1], int(b[2]), 0.0, 0.04, 530 + bi, false, true, 0.78)
	# 밑동 붉은 사막 돌 2개
	k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
	_rock_chunk(k, Vector3(0.65, 0.16, 0.55), Vector3(0.62, 0.30, 0.48), 3, 7, 560, 0.22, 0.0, 0.42)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.14)
	_rock_chunk(k, Vector3(-0.72, 0.14, -0.52), Vector3(0.50, 0.24, 0.42), 3, 7, 561, 0.22, 0.0, 0.42)


# ===== 7. 사막: sandrock_a (층이 진 붉은 바위 8m, 높이 ~8.2m, 폭 ~9.2m) =====
static func _sandrock_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 주 층리 바위(36) + 옆 턱(24) = 60 tris (<=120)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
		_strata_rock(k, Vector3(-0.35, 0.0, 0.10), 3.3, 2.7, 8.1, 3, 6, 601, 0.2)
		k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
		_strata_rock(k, Vector3(2.45, 0.0, -0.45), 2.1, 1.85, 4.4, 2, 6, 602, 1.1)
		return

	if k.lod == 1:
		# 주 붉은 사암 탑(120) + 우측 턱(72) + 좌측 턱(60) = 252 tris (<=25% of ~1,200)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
		_strata_rock(k, Vector3(-0.35, 0.0, 0.10), 3.25, 2.65, 8.1, 6, 10, 605, 0.2)
		k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
		_strata_rock(k, Vector3(2.45, 0.0, -0.45), 2.15, 1.85, 4.5, 4, 9, 606, 1.1)
		k.paint(SANDROCK_LIT, 0.94, 0.0, 0.08)
		_strata_rock(k, Vector3(-2.65, 0.0, 1.15), 1.85, 1.55, 3.2, 4, 8, 607, 2.2)
		return

	# LOD 0: 연속 계단식 붉은 사암 메사 + 지층 띠 + 부속 암봉 2개 + 낙석 5개 (~1,280 tris, 바위 예산 200~1,500)
	# 하나의 연속 메사 절벽(12단)으로 우산 턱을 없애고, 바깥에 얇은 퇴적 띠를 둘러 지층 색 차이를 살린다
	k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
	_strata_rock(k, Vector3(-0.35, 0.0, 0.10), 3.45, 2.85, 8.20, 12, 16, 610, 0.2, 0.44)
	# 하단 짙은 붉은 사암 기단 띠 & 상단 황토 사암 지층 띠(본체에 밀착)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
	_strata_rock(k, Vector3(-0.35, 0.0, 0.10), 3.68, 3.05, 2.35, 4, 14, 610, 0.2, 0.80)
	k.paint(SANDROCK_OCHRE, 0.94, 0.0, 0.08)
	_strata_rock(k, Vector3(-0.33, 4.65, 0.09), 2.15, 1.78, 1.45, 3, 12, 611, 0.25, 0.84)
	# 우측 계단식 부속 암봉(5.1m)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.10)
	_strata_rock(k, Vector3(2.45, 0.0, -0.45), 2.25, 1.90, 5.15, 7, 12, 615, 1.1, 0.48)
	# 좌측 붉은 사암 턱(3.5m)
	k.paint(SANDROCK_LIT, 0.94, 0.0, 0.09)
	_strata_rock(k, Vector3(-2.55, 0.0, 1.05), 1.90, 1.58, 3.55, 6, 12, 617, 2.2, 0.50)
	# 주변에 굴러 떨어진 사암 덩어리 5개
	for fb: Array in [
		[Vector3(1.15, 0.42, 2.15), Vector3(1.15, 0.85, 0.92), SANDROCK_DARK, 620],
		[Vector3(-1.85, 0.35, -2.15), Vector3(1.05, 0.72, 0.86), SANDROCK_MID, 621],
		[Vector3(3.55, 0.28, 1.15), Vector3(0.88, 0.58, 0.72), SANDROCK_LIT, 622],
		[Vector3(-3.55, 0.26, -0.65), Vector3(0.82, 0.54, 0.68), SANDROCK_OCHRE, 623],
		[Vector3(0.25, 0.22, -2.55), Vector3(0.76, 0.46, 0.65), SANDROCK_DARK, 624],
	]:
		k.paint(fb[2], 0.94, 0.0, 0.12)
		_rock_chunk(k, fb[0], fb[1], 4, 8, int(fb[3]), 0.24, 0.12, 0.38, Vector3(0.05, float(int(fb[3]) % 6), -0.04))


# ===== 8. 사막: sandarch_a (자연 붉은 바위 아치 14m, 폭 ~14.4m, 높이 ~11.2m) =====
# 비대칭 풍화 사암 아치 교량 구간(열린 통로가 아래에 뚫려 있음).
static func _arch_span(k: MeshKit, segs: int, sides: int, seed_val: int) -> void:
	var rings: Array = []
	var prev_t := Vector3.ZERO
	var side_v := Vector3.FORWARD
	var up_v := Vector3.UP
	var ph: float = float(seed_val * 43 % 199) * 0.03
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		# x: -4.45 → +4.45 (전체 아치 폭 ~14.4m, 한 칸 16m 안에 안착), y: 1.3 → 10.6
		var ang_arc: float = lerpf(PI * 0.94, PI * 0.06, t)
		var cx: float = cos(ang_arc) * 4.55
		var cy: float = sin(ang_arc) * 8.55 + 1.15 + 0.32 * sin(t * PI * 2.0)
		var cz: float = sin(t * PI) * 0.38 - 0.12
		var pos := Vector3(cx, cy, cz)
		var dt: float = 0.02
		var t2: float = minf(1.0, t + dt)
		var a2: float = lerpf(PI * 0.94, PI * 0.06, t2)
		var p2 := Vector3(cos(a2) * 4.55, sin(a2) * 8.55 + 1.15 + 0.32 * sin(t2 * PI * 2.0), sin(t2 * PI) * 0.38 - 0.12)
		var tang: Vector3 = (p2 - pos).normalized()
		if i == segs:
			var t0: float = maxf(0.0, t - dt)
			var a0: float = lerpf(PI * 0.94, PI * 0.06, t0)
			var p0 := Vector3(cos(a0) * 4.55, sin(a0) * 8.55 + 1.15 + 0.32 * sin(t0 * PI * 2.0), sin(t0 * PI) * 0.38 - 0.12)
			tang = (pos - p0).normalized()
		if i == 0:
			side_v = Vector3.FORWARD
			up_v = tang.cross(side_v).normalized()
		else:
			var rot_axis: Vector3 = prev_t.cross(tang)
			var sin_a: float = rot_axis.length()
			if sin_a > 1e-5:
				var q := Basis(rot_axis / sin_a, atan2(sin_a, clampf(prev_t.dot(tang), -1.0, 1.0)))
				side_v = (q * side_v).normalized()
			side_v = (side_v - tang * side_v.dot(tang)).normalized()
			up_v = tang.cross(side_v).normalized()
		prev_t = tang
		var arch_mid: float = sin(t * PI)
		var w_rad: float = lerpf(2.05, 1.28, pow(arch_mid, 0.72)) * (1.0 + 0.08 * sin(t * TAU * 3.0 + ph))
		var h_rad: float = lerpf(1.85, 1.10, pow(arch_mid, 0.78)) * (1.0 + 0.10 * cos(t * TAU * 4.0 + ph))
		var ring: Array = []
		for j: int in range(sides):
			var a: float = TAU * float(j) / float(sides)
			var crag: float = 1.0 + 0.15 * sin(a * 3.0 + t * 8.0 + ph) + 0.09 * cos(a * 5.0 - t * 6.0)
			var ly: float = sin(a) * h_rad * crag
			var lx: float = cos(a) * w_rad * crag
			if ly > h_rad * 0.65:
				ly = h_rad * 0.65 + (ly - h_rad * 0.65) * 0.45
			ring.append(pos + side_v * lx + up_v * ly)
		rings.append(ring)
	k.loft(rings, true, true, true, 0.40)


static func _sandarch_a(k: MeshKit) -> void:
	if k.lod == 2:
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
		_arch_span(k, 6, 5, 701)
		k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
		_strata_rock(k, Vector3(-4.55, 0.0, 0.0), 2.35, 2.15, 5.2, 3, 6, 702, 0.2, 0.58)
		_strata_rock(k, Vector3(4.55, 0.0, 0.0), 2.25, 2.05, 4.9, 3, 6, 703, 1.3, 0.58)
		return

	if k.lod == 1:
		# 아치 본체(220) + 좌우 층리 기둥(140+140) + 부벽 2개(80) = ~580 tris (<=25% of ~2,550)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
		_arch_span(k, 11, 8, 705)
		k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
		_strata_rock(k, Vector3(-4.60, 0.0, 0.0), 2.55, 2.35, 5.8, 6, 10, 706, 0.2, 0.56)
		_strata_rock(k, Vector3(4.60, 0.0, 0.0), 2.45, 2.25, 5.5, 6, 10, 707, 1.3, 0.56)
		k.paint(SANDROCK_LIT, 0.94, 0.0, 0.09)
		_strata_rock(k, Vector3(-5.85, 0.0, 0.65), 1.45, 1.25, 3.8, 4, 8, 708, 1.2, 0.48)
		return

	# LOD 0: 14m 자연 사암 아치(~960) + 좌우 연속 층리 교대·부벽(~1,180) + 상단 지층 능선(~200) + 낙석·사막 덤불(~360) ≈ 2,700 tris
	k.paint(SANDROCK_MID, 0.94, 0.0, 0.10)
	_arch_span(k, 26, 16, 710)
	# 왼쪽 교대(연속 10단 사암 기둥 + 하단 기단 띠 + 바깥 부벽)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
	_strata_rock(k, Vector3(-4.65, 0.0, 0.0), 2.65, 2.45, 6.2, 10, 14, 711, 0.25, 0.54)
	k.paint(SANDROCK_LIT, 0.94, 0.0, 0.09)
	_strata_rock(k, Vector3(-5.95, 0.0, 0.65), 1.55, 1.38, 4.3, 6, 12, 713, 1.2, 0.46)
	# 오른쪽 교대(연속 10단 사암 기둥 + 바깥 사암 능선)
	k.paint(SANDROCK_DARK, 0.94, 0.0, 0.12)
	_strata_rock(k, Vector3(4.60, 0.0, -0.08), 2.55, 2.35, 5.9, 10, 14, 714, 1.35, 0.54)
	k.paint(SANDROCK_OCHRE, 0.94, 0.0, 0.08)
	_strata_rock(k, Vector3(5.85, 0.0, -0.60), 1.48, 1.30, 3.8, 6, 12, 716, 2.3, 0.46)
	# 아치 어깨와 꼭대기에 녹아든 층리 능선(따로 떠 보이지 않도록 깊이 파묻음)
	k.paint(SANDROCK_LIT, 0.94, 0.0, 0.09)
	_rock_chunk(k, Vector3(-2.45, 7.65, 0.12), Vector3(1.85, 1.25, 1.55), 5, 10, 718, 0.22, 0.12, 0.38, Vector3(0.03, 0.2, 0.45), -99.0)
	k.paint(SANDROCK_OCHRE, 0.94, 0.0, 0.08)
	_rock_chunk(k, Vector3(2.35, 7.45, 0.08), Vector3(1.75, 1.15, 1.48), 5, 10, 719, 0.22, 0.12, 0.38, Vector3(-0.02, -0.2, -0.45), -99.0)
	# 통로 양옆 낙석과 사막 건초 관목
	for nb: Array in [
		[Vector3(-2.85, 0.35, 1.65), Vector3(1.05, 0.72, 0.88), SANDROCK_LIT, 720],
		[Vector3(2.95, 0.32, -1.55), Vector3(1.02, 0.68, 0.84), SANDROCK_DARK, 721],
		[Vector3(-3.65, 0.28, -2.05), Vector3(0.92, 0.56, 0.76), SANDROCK_OCHRE, 722],
		[Vector3(3.75, 0.28, 1.95), Vector3(0.88, 0.54, 0.74), SANDROCK_MID, 723],
		[Vector3(-5.85, 0.24, -1.45), Vector3(0.82, 0.48, 0.70), SANDROCK_DARK, 724],
	]:
		k.paint(nb[2], 0.94, 0.0, 0.12)
		_rock_chunk(k, nb[0], nb[1], 4, 8, int(nb[3]), 0.24, 0.10, 0.40)
	for sb: Array in [
		[Vector3(-3.45, 0.34, 2.25), Vector3(0.65, 0.44, 0.58), 725],
		[Vector3(3.45, 0.32, -2.10), Vector3(0.58, 0.42, 0.54), 726],
	]:
		k.paint(JOSHUA_LEAF_DARK, 0.88, 0.0, 0.10)
		_blob(k, sb[0], sb[1], 3, 6, 0.24, int(sb[2]), 1.15, Vector3.ZERO, 0.42)


# ===== 9. 사막: oasis_a (지름 10m 웅덩이와 야자, 13.5x13.5m, 높이 ~9.4m) =====
# 사막 웅덩이 모래 둑 + 젖은 호안 + 맑은 물판(바닥에서 자연스럽게 솟은 둑).
static func _oasis_basin(k: MeshKit, segs: int, seed_val: int) -> void:
	var ph: float = float(seed_val * 31 % 199) * 0.03
	# 바깥 모래 둑 고리 (지면 y=0 → 둑 마루 y=0.58 → 젖은 호안 y=0.14)
	var sand_rings: Array = []
	var profile_sand: Array = [
		[6.45, 0.00], [5.85, 0.42], [5.25, 0.56], [4.75, 0.34], [4.30, 0.10],
	]
	for pi: int in range(profile_sand.size()):
		var r_base: float = float(profile_sand[pi][0])
		var y_base: float = float(profile_sand[pi][1])
		var ring: Array = []
		for j: int in range(segs):
			var a: float = TAU * float(j) / float(segs)
			var wobble: float = 1.0 + 0.07 * sin(a * 2.0 + ph) + 0.05 * cos(a * 3.0 - ph)
			var dy: float = 0.0 if pi == 0 else (0.14 * sin(a * 3.0 + ph) * (1.0 if pi == 2 else 0.5))
			ring.append(Vector3(cos(a) * r_base * wobble, maxf(0.0, y_base + dy), sin(a) * r_base * wobble))
		sand_rings.append(ring)
	k.paint(SAND_LIGHT, 0.94, 0.0, 0.06)
	k.loft(sand_rings, true, false, false, 0.85)
	# 젖은 어두운 모래 호안(r=4.65 → 3.70)
	var wet_rings: Array = []
	for wp: Array in [[4.72, 0.28], [4.25, 0.12], [3.60, 0.04]]:
		var ring: Array = []
		for j: int in range(segs):
			var a: float = TAU * float(j) / float(segs)
			var wobble: float = 1.0 + 0.07 * sin(a * 2.0 + ph) + 0.05 * cos(a * 3.0 - ph)
			ring.append(Vector3(cos(a) * float(wp[0]) * wobble, float(wp[1]), sin(a) * float(wp[0]) * wobble))
		wet_rings.append(ring)
	k.paint(SAND_WET, 0.94, 0.0, 0.10)
	k.loft(wet_rings, true, false, false, 0.9)
	# 맑은 에메랄드 물 표면(rough=0.16 → 매끈한 수면 반사, 유리 격자 없음)
	var water_rings: Array = []
	for wr: Array in [[4.82, 0.20], [3.10, 0.21], [0.05, 0.22]]:
		var ring: Array = []
		for j: int in range(segs):
			var a: float = TAU * float(j) / float(segs)
			var wobble: float = 1.0 + 0.07 * sin(a * 2.0 + ph) + 0.05 * cos(a * 3.0 - ph)
			ring.append(Vector3(cos(a) * float(wr[0]) * wobble, float(wr[1]), sin(a) * float(wr[0]) * wobble))
		water_rings.append(ring)
	k.paint(OASIS_WATER_SHALLOW, 0.16, 0.0, 0.0)
	k.loft([water_rings[0], water_rings[1]], true, false, false, 1.2)
	k.paint(OASIS_WATER_DEEP, 0.15, 0.0, 0.0)
	k.loft([water_rings[1], water_rings[2]], true, false, false, 1.2)


static func _oasis_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 웅덩이 둑·물(84) + 야자 2그루(22+22) = 128 tris (<=200)
		_oasis_basin(k, 7, 801)
		k.paint(PALM_BARK, 0.94, 0.0, 0.25)
		_taper_tube(k, [Vector3(-4.2, 0.3, -2.5), Vector3(-2.6, 8.2, -1.5)], [0.34, 0.15], 3, 0.2, 0.0, 802, false, false)
		k.paint(PALM_LEAF_MID, 0.84, 0.0, 0.08)
		_blob(k, Vector3(-2.5, 8.4, -1.4), Vector3(3.2, 1.15, 3.2), 2, 4, 0.10, 803, 1.1, Vector3.ZERO, 0.32)
		k.paint(PALM_BARK, 0.94, 0.0, 0.25)
		_taper_tube(k, [Vector3(4.1, 0.3, 2.2), Vector3(2.9, 6.2, 1.3)], [0.28, 0.13], 3, 0.2, 0.0, 804, false, false)
		k.paint(PALM_LEAF_LIT, 0.84, 0.0, 0.08)
		_blob(k, Vector3(2.8, 6.4, 1.2), Vector3(2.6, 1.0, 2.6), 2, 4, 0.10, 805, 1.1, Vector3.ZERO, 0.32)
		return

	if k.lod == 1:
		# 웅덩이(192) + 야자 3그루(~390) + 풀·바위(~160) = ~742 tris (<=25% of ~3,800)
		_oasis_basin(k, 14, 808)
		_oasis_palm(k, Vector3(-4.2, 0.32, -2.6), Vector3(1.5, 0.0, 1.0), 8.2, 6, 3.5, 4, 4, 3, 3, 810)
		_oasis_palm(k, Vector3(4.3, 0.30, 2.0), Vector3(-1.2, 0.0, -0.7), 6.2, 5, 2.9, 4, 4, 3, 3, 811)
		_oasis_palm(k, Vector3(-3.2, 0.30, 3.6), Vector3(0.9, 0.0, -0.9), 4.6, 5, 2.4, 3, 4, 2, 3, 812)
		for oi: int in range(5):
			var oa: float = float(oi) * TAU / 5.0 + 0.5
			k.paint(PALM_LEAF_MID if oi % 2 == 0 else PALM_LEAF_DARK, 0.86, 0.0, 0.06)
			_blob(k, Vector3(cos(oa) * 4.75, 0.55, sin(oa) * 4.75), Vector3(0.95, 0.62, 0.88), 2, 5, 0.18, 815 + oi, 1.15, Vector3.ZERO, 0.38)
		k.paint(SANDROCK_MID, 0.94, 0.0, 0.12)
		_rock_chunk(k, Vector3(3.4, 0.25, -3.5), Vector3(1.35, 0.95, 1.15), 3, 6, 820, 0.22, 0.0, 0.42)
		return

	# LOD 0: 지름 10m 오아시스 웅덩이(~384) + 야자 3그루(~2,250) + 물가 수풀·갈대(~640) + 바위(~320) + 나무 물긷는 발판·항아리(~180) ≈ 3,774 tris
	_oasis_basin(k, 24, 830)
	# 웅덩이 쪽으로 우아하게 몸을 기울인 대추야자 3그루(모래 둑에 뿌리를 깊이 내림)
	_oasis_palm(k, Vector3(-4.35, 0.18, -2.65), Vector3(1.65, 0.0, 1.05), 8.4, 11, 3.65, 10, 7, 6, 4, 831)
	_oasis_palm(k, Vector3(4.40, 0.18, 2.10), Vector3(-1.35, 0.0, -0.75), 6.6, 10, 3.05, 9, 6, 6, 4, 832)
	_oasis_palm(k, Vector3(-3.45, 0.18, 3.60), Vector3(1.05, 0.0, -0.95), 4.9, 9, 2.55, 8, 6, 5, 4, 833)
	# 물가 푸른 오아시스 관목·갈대 덤불(단일 반구 대신 불규칙 다중 뭉치 + 솟은 풀줄기)
	var bush_angles: Array = [0.25, 0.78, 1.35, 2.05, 2.75, 3.45, 4.18, 4.88, 5.55]
	for bi: int in range(bush_angles.size()):
		var ba: float = float(bush_angles[bi])
		var br: float = 4.65 + 0.30 * sin(float(bi) * 2.1)
		var bpos := Vector3(cos(ba) * br, 0.38, sin(ba) * br)
		var bs: float = 0.70 + 0.28 * absf(sin(float(bi) * 1.7 + 0.4))
		k.paint(PALM_LEAF_DARK, 0.86, 0.0, 0.06)
		_blob(k, bpos, Vector3(0.85 * bs, 0.50 * bs, 0.78 * bs), 3, 6, 0.26, 840 + bi * 7, 1.15, Vector3(0, ba, 0), 0.42)
		k.paint(PALM_LEAF_LIT if bi % 2 == 0 else PALM_LEAF_MID, 0.85, 0.0, 0.05)
		_blob(k, bpos + Vector3(cos(ba + 0.8) * 0.36, 0.22 * bs, sin(ba + 0.8) * 0.36), Vector3(0.58 * bs, 0.42 * bs, 0.52 * bs), 3, 5, 0.25, 845 + bi * 7, 1.15, Vector3(0, ba + 0.5, 0), 0.35)
		for ri: int in range(3):
			var ra: float = ba + float(ri - 1) * 0.45
			var rbase: Vector3 = bpos + Vector3(cos(ra) * 0.28, -0.06, sin(ra) * 0.28)
			var rtip: Vector3 = rbase + Vector3(-cos(ba) * 0.35 + cos(ra) * 0.22, 0.95 + float(ri % 2) * 0.32, -sin(ba) * 0.35 + sin(ra) * 0.22)
			k.paint(PALM_LEAF_LIT, 0.84, 0.0, 0.05)
			_lod2_column(k, rbase, rtip, 0.045, 0.01)
	# 물가 사암 바위 5개(일부는 물속에 발을 담금)
	for rk: Array in [
		[Vector3(3.45, 0.26, -3.45), Vector3(1.45, 1.05, 1.18), SANDROCK_MID, 860],
		[Vector3(4.55, 0.24, -2.55), Vector3(0.92, 0.68, 0.82), SANDROCK_LIT, 861],
		[Vector3(-4.85, 0.22, 0.85), Vector3(1.12, 0.78, 0.94), SANDROCK_DARK, 862],
		[Vector3(0.85, 0.14, 4.35), Vector3(0.88, 0.56, 0.76), SANDROCK_OCHRE, 863],
		[Vector3(-1.35, 0.16, -4.45), Vector3(0.95, 0.62, 0.82), SANDROCK_MID, 864],
	]:
		k.paint(rk[2], 0.94, 0.0, 0.10)
		_rock_chunk(k, rk[0], rk[1], 5, 9, int(rk[3]), 0.24, 0.08, 0.40, Vector3(0, float(int(rk[3]) % 6), 0))
	# -Z 물가 작은 나무 물긷는 발판 + 테라코타 물항아리 2개
	k.paint(PALM_BARK, 0.80, 0.0, 0.24)
	for pi: int in range(5):
		k.box(Vector3(1.45, 0.08, 0.24), Vector3(0.35, 0.42, -4.75 + float(pi) * 0.28), 0.015)
	for px: float in [-0.28, 0.98]:
		for pz: float in [-4.72, -3.62]:
			k.cyl(0.08, 0.52, Vector3(px, 0.20, pz), "y", 6)
	k.paint(Color("#a85836"), 0.72, 0.0, 0.08)
	k.lathe([[0.0, 0.12], [0.14, 0.24], [0.34, 0.22], [0.46, 0.11], [0.54, 0.15]], Vector3(1.42, 0.36, -4.55), "y", 10, 0.9)
	k.lathe([[0.0, 0.10], [0.12, 0.19], [0.28, 0.17], [0.38, 0.09], [0.44, 0.12]], Vector3(1.82, 0.34, -4.28), "y", 10, 0.9)


# ===== 침엽수 윤생층·LOD2 사각뿔·빙산 조각 도우미 =====

# 4각 닫힌 뿔(옆면 4삼각형 + 바닥 2삼각형 = 정확히 6삼각형). 침엽수 LOD 2(<=24) 전용.
static func _lod2_pyramid(k: MeshKit, center: Vector3, radius: float, height: float, yaw: float = 0.0) -> void:
	var apex: Vector3 = center + Vector3(0.0, height, 0.0)
	var b: Array = []
	for j: int in range(4):
		var a: float = yaw + float(j) * PI * 0.5
		b.append(center + Vector3(cos(a) * radius, 0.0, sin(a) * radius))
	for j: int in range(4):
		var p1: Vector3 = b[j]
		var p2: Vector3 = b[(j + 1) % 4]
		# 바깥쪽 법선 자동 검증
		var mid: Vector3 = (p1 + p2) * 0.5 - center
		if (p2 - apex).cross(p1 - apex).dot(mid) >= 0.0:
			k.tri(apex, p1, p2)
		else:
			k.tri(apex, p2, p1)
	# 바닥 2삼각형(-Y 방향)
	if (b[2] - b[0]).cross(b[1] - b[0]).y <= 0.0:
		k.tri(b[0], b[1], b[2])
		k.tri(b[0], b[2], b[3])
	else:
		k.tri(b[0], b[2], b[1])
		k.tri(b[0], b[3], b[2])


# 들쭉날쭉 처진 침엽수 윤생 가지층(눈 모자에도 재사용).
# rings=3(compact) → 2*lon*2 tris, rings=4(simple) → 3*lon*2 tris, rings=5(full) → 4*lon*2 tris.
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
	detail_mode: int = 2
) -> void:
	var b_rot := Basis.from_euler(tilt)
	var ph: float = float(seed_val * 41 % 313) * 0.02
	var ph2: float = float(seed_val * 83 % 313) * 0.02
	var profile: Array = []
	if detail_mode == 0:
		profile = [
			[-droop * 0.25, 0.004, 0.0, 0.0],
			[-droop * 0.10, 1.0, 0.72, 0.75],
			[height, 0.004, 0.0, 0.0],
		]
	elif detail_mode == 1:
		profile = [
			[-height * 0.14, 0.004, 0.0, 0.0],
			[-droop * 0.40, 1.0, 0.85, 0.80],
			[height * 0.48, 0.54, 0.36, 0.22],
			[height, 0.004, 0.0, 0.0],
		]
	else:
		profile = [
			[-height * 0.18, 0.004, 0.0, 0.0],
			[-droop * 0.65, 0.70, 0.38, 0.55],
			[0.0, 1.0, 1.0, 1.0],
			[height * 0.48, 0.54, 0.44, 0.24],
			[height, 0.004, 0.0, 0.0],
		]
	var rings: Array = []
	for pr: Array in profile:
		var y_base: float = float(pr[0])
		var r_base: float = float(pr[1])
		var lobe_w: float = float(pr[2])
		var droop_w: float = float(pr[3])
		var ring: Array = []
		for j: int in range(lon_steps):
			var ang: float = TAU * float(j) / float(lon_steps)
			var lv: float = 0.5 + 0.5 * cos(ang * float(lobes) + ph)
			var asym: float = 1.0 + 0.13 * sin(ang * 2.0 + ph2) + 0.08 * cos(ang * 3.0 - ph)
			var r_mod: float = (1.0 - 0.42 * lobe_w) + 0.42 * lobe_w * pow(lv, 1.25)
			var rr: float = maxf(0.003, radius * r_base * r_mod * asym)
			var yy: float = y_base - droop * droop_w * (0.25 + 0.75 * lv)
			if r_base < 0.02:
				rr = 0.003
				yy = y_base
			ring.append(center + b_rot * Vector3(cos(ang) * rr, yy, sin(ang) * rr))
		rings.append(ring)
	k.loft(rings, true, false, false, 1.02)


# 각진 결정면의 빙산 봉우리(물 위 봉우리 또는 수면 아래 용골).
static func _ice_spire(
	k: MeshKit,
	center: Vector3,
	rx: float,
	rz: float,
	y_bot: float,
	y_top: float,
	steps: int,
	lon: int,
	seed_val: int,
	top_scale: float = 0.04,
	bot_scale: float = 1.0,
	rot_y: float = 0.0
) -> void:
	var b_rot := Basis(Vector3.UP, rot_y)
	var ph1: float = float(seed_val * 37 % 313) * 0.02
	var ph2: float = float(seed_val * 73 % 313) * 0.02
	var rings: Array = []
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var yy: float = lerpf(y_bot, y_top, t)
		var taper: float = lerpf(bot_scale, top_scale, pow(t, 0.88))
		if i == 0 and bot_scale < 0.05:
			taper = 0.015
		elif i == steps and top_scale < 0.05:
			taper = 0.015
		var ring: Array = []
		for j: int in range(lon):
			var a: float = TAU * float(j) / float(lon)
			var crag: float = 1.0 + 0.22 * cos(a * 2.0 + ph1) + 0.16 * sin(a * 3.0 + ph2) + 0.10 * cos(a * 5.0 + t * 5.0)
			var ridge: float = 1.0 + 0.10 * sin(t * PI * 3.0 + a * 2.0 + ph1)
			var x_lean: float = sin(t * PI * 0.7) * 0.35 * rx * cos(ph1)
			var z_lean: float = sin(t * PI * 0.7) * 0.35 * rz * sin(ph2)
			var rr_x: float = maxf(0.01, rx * taper * crag * ridge)
			var rr_z: float = maxf(0.01, rz * taper * crag * ridge)
			ring.append(center + b_rot * Vector3(x_lean + cos(a) * rr_x, yy, z_lean + sin(a) * rr_z))
		rings.append(ring)
	k.loft(rings, true, bot_scale >= 0.05, top_scale >= 0.05, 0.26)


# ===== 10. 북극: snowpine_a (눈 덮인 뾰족 침엽수, 높이 ~15.8m) =====
static func _snowpine_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 3각 줄기(6) + 하단 침엽 4각뿔(6) + 중단 눈 4각뿔(6) + 상단 눈 4각뿔(6) = 24 tris
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.25)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.2, 0.0)], [0.40, 0.20], 3, 0.25, 0.0, 901, false, false)
		k.paint(PINE_ARCTIC_DARK, 0.88, 0.0, 0.08)
		_lod2_pyramid(k, Vector3(0.0, 2.2, 0.0), 3.15, 6.2, 0.0)
		k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
		_lod2_pyramid(k, Vector3(0.0, 5.8, 0.0), 2.45, 5.8, 0.45)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_lod2_pyramid(k, Vector3(0.0, 9.6, 0.0), 1.65, 6.1, 0.90)
		return

	if k.lod == 1:
		# 4각 줄기(16) + 3단 침엽(3x24=72) + 3단 눈 모자(3x24=72) + 눈 첨탑(24) = 184 tris (<=200)
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0, 5.0, 0), Vector3(0, 12.2, 0)], [0.42, 0.24, 0.07], 4, 0.35, 0.0, 905, false, false)
		for idx: int in range(3):
			var t: float = float(idx) / 2.0
			var y: float = lerpf(2.8, 9.6, t)
			var r: float = lerpf(3.2, 1.55, t)
			var h: float = lerpf(4.0, 3.6, t)
			k.paint(PINE_ARCTIC_DARK if idx < 2 else PINE_ARCTIC_MID, 0.88, 0.0, 0.06)
			_conifer_whorl(k, Vector3(0, y, 0), r, h, 5, 0.65, 6, 910 + idx * 7, Vector3(0, float(idx) * 0.9, 0), 0)
			k.paint(SNOW_BRIGHT if idx > 0 else SNOW_SHADE, 0.94, 0.0, 0.0)
			_conifer_whorl(k, Vector3(0, y + 0.35, 0), r * 0.96, h * 0.92, 5, 0.45, 6, 910 + idx * 7, Vector3(0, float(idx) * 0.9, 0), 0)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_conifer_whorl(k, Vector3(0, 12.4, 0), 0.92, 3.3, 5, 0.18, 6, 930, Vector3.ZERO, 0)
		return

	# LOD 0: 줄기(~100) + 9단 침엽(~864) + 9단 눈 모자(~864) + 눈 첨탑(60) + 바닥 눈더미(48) ≈ 1,936 tris
	k.paint(BARK_ARCTIC, 0.94, 0.0, 0.30)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.02, 2.2, 0.01),
		Vector3(0.03, 6.5, -0.02), Vector3(0.0, 13.8, 0.0),
	], [0.44, 0.30, 0.20, 0.04], 6, 0.48, 0.05, 940, true, true)
	# 밑동 소복한 눈더미 받침
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(0.0, 0.18, 0.0), Vector3(1.15, 0.36, 1.08), 3, 8, 0.18, 941, 1.15, Vector3.ZERO, 0.55)
	# 9단 침엽 + 눈이 소복이 내려앉은 북극 가문비(초록 바늘잎과 흰 눈이 어우러짐)
	for idx: int in range(9):
		var t: float = float(idx) / 8.0
		var y: float = lerpf(2.2, 13.3, t)
		var r: float = lerpf(3.30, 0.72, pow(t, 0.90)) * (0.94 + 0.12 * sin(float(idx) * 2.1))
		var h: float = lerpf(2.30, 1.70, t)
		var lobes: int = 6 if idx < 5 else 5
		var droop: float = lerpf(0.90, 0.22, t)
		var sd: int = 950 + idx * 17
		var tilt := Vector3(sin(float(idx) * 1.5) * 0.04, float(idx) * 2.39996, cos(float(idx) * 1.2) * 0.04)
		k.paint(_tint(PINE_ARCTIC_DARK if idx < 4 else PINE_ARCTIC_MID, 0.92 + t * 0.12, 0.0), 0.88, 0.0, 0.06)
		_conifer_whorl(k, Vector3(0, y, 0), r, h, lobes, droop, 12, sd, tilt, 2)
		# 가지 끝 초록 잎이 아래둘레로 또렷이 보이도록 눈 모자는 약간 안쪽(0.86)에 얹는다
		k.paint(SNOW_BRIGHT if idx >= 3 else SNOW_SHADE, 0.94, 0.0, 0.0)
		_conifer_whorl(k, Vector3(0, y + 0.30, 0), r * 0.86, h * 0.90, lobes, droop * 0.68, 12, sd, tilt, 1)
	k.paint(PINE_ARCTIC_MID, 0.88, 0.0, 0.06)
	_conifer_whorl(k, Vector3(0, 13.45, 0), 0.66, 2.2, 5, 0.14, 8, 989, Vector3.ZERO, 1)
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_conifer_whorl(k, Vector3(0, 13.72, 0), 0.54, 2.05, 5, 0.10, 8, 990, Vector3.ZERO, 1)


# ===== 11. 북극: snowpine_b (눈이 무겁게 쌓여 처진 북극 노목 침엽수, 높이 ~12.8m) =====
static func _snowpine_b(k: MeshKit) -> void:
	if k.lod == 2:
		# 약간 휜 3각 줄기(6) + 넓고 묵직한 눈 덮인 3단 4각뿔(18) = 24 tris
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.32, 5.2, -0.14)], [0.46, 0.22], 3, 0.28, 0.0, 1001, false, false)
		k.paint(PINE_ARCTIC_DARK, 0.88, 0.0, 0.08)
		_lod2_pyramid(k, Vector3(0.18, 3.2, -0.08), 3.35, 4.6, 0.25)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_lod2_pyramid(k, Vector3(0.28, 5.4, -0.12), 2.75, 4.4, 0.70)
		_lod2_pyramid(k, Vector3(0.20, 8.2, -0.08), 1.85, 4.5, 1.15)
		return

	if k.lod == 1:
		# 휜 4각 줄기(16) + 3단 침엽(72) + 3단 두꺼운 눈(72) + 꼭대기 눈봉(24) = 184 tris (<=200)
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.32, 4.5, -0.14), Vector3(0.18, 10.2, -0.06)], [0.46, 0.26, 0.08], 4, 0.35, 0.0, 1005, false, false)
		for idx: int in range(3):
			var t: float = float(idx) / 2.0
			var y: float = lerpf(3.4, 8.4, t)
			var ox: float = lerpf(0.28, 0.16, t)
			var r: float = lerpf(3.45, 1.75, t)
			var h: float = lerpf(3.2, 2.9, t)
			k.paint(PINE_ARCTIC_DARK, 0.88, 0.0, 0.06)
			_conifer_whorl(k, Vector3(ox, y, -0.10), r, h, 5, 0.95, 6, 1010 + idx * 9, Vector3(0.06, float(idx) * 1.1, -0.05), 0)
			k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
			_conifer_whorl(k, Vector3(ox, y + 0.32, -0.10), r * 1.02, h * 0.96, 5, 0.72, 6, 1010 + idx * 9, Vector3(0.06, float(idx) * 1.1, -0.05), 0)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_conifer_whorl(k, Vector3(0.14, 10.2, -0.05), 1.08, 2.6, 5, 0.28, 6, 1030, Vector3.ZERO, 0)
		return

	# LOD 0: 휜 아랫줄기 + 얼어붙은 마른 가지 3개 + 7단 무겁게 처진 눈 폭탄 침엽 + 눈 베개 뭉치 ≈ 1,860 tris
	k.paint(BARK_ARCTIC, 0.94, 0.0, 0.32)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.14, 1.8, -0.06),
		Vector3(0.36, 4.4, -0.16), Vector3(0.28, 7.8, -0.10), Vector3(0.12, 11.4, -0.04),
	], [0.50, 0.36, 0.28, 0.18, 0.05], 6, 0.52, 0.06, 1040, true, true)
	# 드러난 아랫줄기의 얼어붙은 마른 가지 3개
	for db: Array in [
		[Vector3(0.18, 2.0, -0.08), Vector3(1.15, 1.65, 0.55), 0.075],
		[Vector3(0.26, 2.7, -0.12), Vector3(-0.98, 2.35, 0.62), 0.070],
		[Vector3(0.32, 3.2, -0.14), Vector3(0.35, 2.85, -1.05), 0.065],
	]:
		_taper_tube(k, [db[0], db[1]], [float(db[2]), 0.022], 4, 0.0, 0.0, int((db[0] as Vector3).y * 10.0), false, true)
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(0.08, 0.20, -0.04), Vector3(1.35, 0.42, 1.25), 3, 8, 0.20, 1042, 1.15, Vector3.ZERO, 0.55)
	# 7단 눈이 두껍게 얹혀 처진 가지층(눈 모자가 넓고 두꺼워 폭설을 맞은 느낌)
	for idx: int in range(7):
		var t: float = float(idx) / 6.0
		var y: float = lerpf(3.4, 10.8, t)
		var ox: float = lerpf(0.34, 0.14, t) + sin(float(idx) * 2.1) * 0.12
		var oz: float = lerpf(-0.15, -0.04, t) + cos(float(idx) * 1.8) * 0.10
		var r: float = lerpf(3.45, 0.92, pow(t, 0.85)) * (0.92 + 0.16 * absf(sin(float(idx) * 1.7)))
		var h: float = lerpf(2.15, 1.65, t)
		var lobes: int = 6 if idx < 4 else 5
		var droop: float = lerpf(1.18, 0.35, t)
		var sd: int = 1050 + idx * 19
		var tilt := Vector3(sin(float(idx) * 1.9) * 0.08, float(idx) * 2.39996 + 0.5, cos(float(idx) * 1.4) * 0.08)
		k.paint(PINE_ARCTIC_DARK if idx < 3 else PINE_ARCTIC_MID, 0.88, 0.0, 0.06)
		_conifer_whorl(k, Vector3(ox, y, oz), r, h, lobes, droop, 12, sd, tilt, 2)
		k.paint(SNOW_BRIGHT if idx >= 2 else SNOW_SHADE, 0.94, 0.0, 0.0)
		_conifer_whorl(k, Vector3(ox, y + 0.24, oz), r * 1.03, h * 1.02, lobes, droop * 0.86, 12, sd, tilt, 2)
	# 꼭대기 눈 이불을 두껍게 뒤집어쓴 원뿔 설화 봉우리(공 모양 제거)
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_conifer_whorl(k, Vector3(0.12, 11.2, -0.04), 0.98, 2.25, 5, 0.30, 10, 1090, Vector3(0.05, 0.3, -0.08), 1)


# ===== 12. 북극: iceberg_a (물에 뜨는 빙산 A, 원점은 수면 y=0, 수면 위 ~8.6m / 아래 -2.6m) =====
static func _iceberg_a(k: MeshKit) -> void:
	if k.lod == 2:
		k.paint(ICE_WHITE, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(-0.3, 0.0, 0.0), 4.8, 3.9, 0.0, 8.4, 3, 6, 1101, 0.12, 1.0, 0.2)
		k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
		_ice_spire(k, Vector3(-0.3, 0.0, 0.0), 4.8, 3.9, -2.6, 0.0, 2, 6, 1101, 1.0, 0.12, 0.2)
		return

	if k.lod == 1:
		# 연속 주 빙봉(72) + 용골(36) + 동쪽 빙붕(48) + 청록 선반(36) = ~192 tris (<=25% of ~1,150)
		k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
		_ice_spire(k, Vector3(-0.35, 0.0, 0.08), 4.9, 4.0, -2.6, -0.20, 2, 7, 1105, 1.0, 0.14, 0.25)
		k.paint(ICE_DEEP, 0.25, 0.0, 0.0)
		_ice_spire(k, Vector3(-0.35, 0.0, 0.08), 5.0, 4.1, -0.25, 1.15, 2, 7, 1105, 0.94, 1.02, 0.25)
		k.paint(ICE_WHITE, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(-0.45, 0.0, 0.10), 4.1, 3.4, 0.80, 8.5, 4, 7, 1105, 0.08, 1.0, 0.25)
		k.paint(ICE_CYAN, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(2.85, 0.0, -0.65), 2.4, 2.0, -0.3, 4.3, 3, 6, 1106, 0.34, 1.0, 1.2)
		return

	# LOD 0: 매끈하게 이어지는 결정질 빙봉 + 파도 깎인 청록 흘수선 + 잠긴 용골 + 설원 능선 + 유빙 2개 (~1,160 tris)
	k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
	_ice_spire(k, Vector3(-0.35, 0.0, 0.08), 5.15, 4.25, -2.65, -0.25, 4, 14, 1110, 1.0, 0.15, 0.25)
	k.paint(ICE_DEEP, 0.25, 0.0, 0.0)
	_ice_spire(k, Vector3(-0.35, 0.0, 0.08), 5.25, 4.35, -0.30, 1.25, 3, 14, 1110, 0.94, 1.02, 0.25)
	# 연속 단일 결정질 주 빙봉(모자 경계선 없이 0.8m → 8.7m 일체형)
	k.paint(ICE_WHITE, 0.29, 0.0, 0.0)
	_ice_spire(k, Vector3(-0.55, 0.0, 0.12), 4.05, 3.30, 0.85, 8.70, 9, 14, 1111, 0.06, 1.0, 0.32)
	# 측면 청록 빙하 능선 2개(입체 요철 + 색 대비)
	k.paint(ICE_CYAN, 0.27, 0.0, 0.0)
	_ice_spire(k, Vector3(2.85, 0.0, -0.65), 2.55, 2.15, -0.85, 4.65, 6, 12, 1114, 0.34, 1.05, 1.25)
	_ice_spire(k, Vector3(-2.35, 0.0, 1.35), 2.15, 1.85, -0.65, 5.45, 5, 10, 1117, 0.14, 1.0, 2.40)
	# 경사면 설원 덮개
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_blob(k, Vector3(2.75, 4.35, -0.60), Vector3(1.45, 0.52, 1.25), 3, 8, 0.18, 1115, 0.65, Vector3(0.08, 0.5, -0.14), 0.45)
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(-1.45, 2.45, 2.15), Vector3(1.35, 0.48, 1.15), 3, 8, 0.18, 1116, 0.65, Vector3(-0.10, 1.2, 0.16), 0.45)
	# 주 빙산 옆 물에 뜬 유빙 2덩이
	for fl: Array in [
		[Vector3(-4.65, 0.0, 2.95), 1.35, 1.10, -0.55, 0.88, 1120],
		[Vector3(4.65, 0.0, 2.15), 1.15, 0.92, -0.45, 0.72, 1121],
	]:
		k.paint(ICE_DEEP, 0.26, 0.0, 0.0)
		_ice_spire(k, fl[0], float(fl[1]), float(fl[2]), float(fl[3]), 0.15, 2, 8, int(fl[5]), 1.0, 0.35, 0.5)
		k.paint(ICE_WHITE, 0.30, 0.0, 0.0)
		_ice_spire(k, fl[0], float(fl[1]) * 0.92, float(fl[2]) * 0.92, 0.10, float(fl[4]), 2, 8, int(fl[5]), 0.42, 1.0, 0.5)


# ===== 13. 북극: iceberg_b (쌍봉 첨탑 빙산 B, 원점은 수면 y=0, 수면 위 ~12.2m / 아래 -3.2m) =====
static func _iceberg_b(k: MeshKit) -> void:
	if k.lod == 2:
		k.paint(ICE_WHITE, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(-1.65, 0.0, 0.15), 3.1, 2.6, 0.0, 12.0, 3, 6, 1201, 0.05, 1.0, 0.3)
		k.paint(ICE_CYAN, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(2.25, 0.0, -0.40), 2.5, 2.1, 0.0, 7.6, 2, 6, 1202, 0.08, 1.0, 1.4)
		k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
		_ice_spire(k, Vector3(0.2, 0.0, -0.1), 5.2, 3.9, -3.1, 0.0, 2, 6, 1203, 1.0, 0.15, 0.2)
		return

	if k.lod == 1:
		# 용골(36) + 흘수선(36) + 주 첨탑(72) + 부 첨탑(54) = ~210 tris (<=25% of ~1,200)
		k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
		_ice_spire(k, Vector3(0.15, 0.0, -0.10), 5.2, 3.9, -3.1, -0.20, 2, 7, 1205, 1.0, 0.14, 0.2)
		k.paint(ICE_DEEP, 0.25, 0.0, 0.0)
		_ice_spire(k, Vector3(0.15, 0.0, -0.10), 5.4, 4.1, -0.25, 1.35, 2, 7, 1205, 0.92, 1.0, 0.2)
		k.paint(ICE_WHITE, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(-1.75, 0.0, 0.15), 2.9, 2.5, 0.85, 12.1, 4, 7, 1206, 0.04, 1.0, 0.35)
		k.paint(ICE_CYAN, 0.28, 0.0, 0.0)
		_ice_spire(k, Vector3(2.25, 0.0, -0.40), 2.4, 2.1, 0.75, 7.8, 3, 7, 1207, 0.06, 1.0, 1.4)
		return

	# LOD 0: 연속 결정질 쌍봉 빙산 + 청록 빙하 안장 + 파도 선반 + 깊은 용골 (~1,220 tris, 폭 ~14.2m)
	k.paint(ICE_KEEL, 0.30, 0.0, 0.0)
	_ice_spire(k, Vector3(0.15, 0.0, -0.10), 5.45, 4.05, -3.20, -0.25, 4, 14, 1210, 1.0, 0.15, 0.20)
	k.paint(ICE_DEEP, 0.25, 0.0, 0.0)
	_ice_spire(k, Vector3(0.15, 0.0, -0.10), 5.60, 4.15, -0.30, 1.45, 3, 14, 1210, 0.94, 1.02, 0.20)
	# 왼쪽 12.2m 연속 결정질 주 첨탑(단절 경계선 제거)
	k.paint(ICE_WHITE, 0.29, 0.0, 0.0)
	_ice_spire(k, Vector3(-1.75, 0.0, 0.16), 3.15, 2.65, 0.95, 12.25, 9, 13, 1211, 0.04, 1.0, 0.35)
	# 주 첨탑 측면 청록 빙벽 부벽
	k.paint(ICE_CYAN, 0.27, 0.0, 0.0)
	_ice_spire(k, Vector3(-3.35, 0.0, -0.45), 1.95, 1.65, -0.65, 6.45, 5, 10, 1212, 0.16, 1.0, 2.10)
	# 오른쪽 8.1m 연속 부 첨탑
	k.paint(ICE_CYAN, 0.27, 0.0, 0.0)
	_ice_spire(k, Vector3(2.25, 0.0, -0.40), 2.55, 2.15, 0.85, 8.10, 8, 12, 1213, 0.06, 1.0, 1.35)
	# 쌍봉 사이 파인 빙하 안장 + 눈더미 + 유빙 1개
	k.paint(ICE_DEEP, 0.26, 0.0, 0.0)
	_ice_spire(k, Vector3(0.30, 0.0, -0.15), 2.15, 1.75, 0.85, 3.85, 4, 10, 1215, 0.56, 1.0, 0.85)
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_blob(k, Vector3(0.30, 3.65, -0.10), Vector3(1.48, 0.52, 1.20), 3, 8, 0.20, 1216, 0.7, Vector3(0.05, 0.4, -0.10), 0.42)
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(-0.20, 1.55, 2.25), Vector3(1.55, 0.46, 1.10), 3, 8, 0.18, 1217, 0.7, Vector3(0.08, 0.2, 0.0), 0.45)
	k.paint(ICE_WHITE, 0.30, 0.0, 0.0)
	_ice_spire(k, Vector3(4.85, 0.0, 2.35), 1.18, 0.95, -0.55, 0.85, 3, 8, 1218, 0.35, 0.40, 0.8)


# ===== 소규모 자연 건축 공용 도우미 (박공지붕, 깊은 창틀, 등불) =====

# Z축으로 길게 뻗은 박공 지붕(좌·우 두 개의 볼록 사각 경사판으로 나누어 박공 삼각형이 막히지 않게 한다).
static func _gable_roof(
	k: MeshKit,
	center_x: float,
	eave_y: float,
	ridge_y: float,
	z0: float,
	z1: float,
	half_w: float,
	thick: float,
	roof_col: Color,
	roof_rough: float,
	roof_grime: float
) -> void:
	k.paint(roof_col, roof_rough, 0.0, roof_grime)
	# 왼쪽 경사판(볼록 4각형 단면)
	var left_prof: Array = [
		Vector2(center_x - half_w, eave_y),
		Vector2(center_x + 0.04, ridge_y),
		Vector2(center_x + 0.04, ridge_y + thick),
		Vector2(center_x - half_w, eave_y + thick),
	]
	# 오른쪽 경사판(볼록 4각형 단면)
	var right_prof: Array = [
		Vector2(center_x - 0.04, ridge_y),
		Vector2(center_x + half_w, eave_y),
		Vector2(center_x + half_w, eave_y + thick),
		Vector2(center_x - 0.04, ridge_y + thick),
	]
	k.extrude(left_prof, z0, z1, 0.35)
	k.extrude(right_prof, z0, z1, 0.35)


# 벽면에서 0.18~0.24m 안으로 들어간 깊은 창틀 + 십자 살 + 밤에 켜지는 유리(lit_glass).
# face: "front"(-Z), "back"(+Z), "left"(-X), "right"(+X).
static func _recessed_win(
	k: MeshKit,
	wall_pos: Vector3,
	w: float,
	h: float,
	face: String,
	frame_col: Color,
	depth: float = 0.22,
	mullion: bool = true
) -> void:
	var n_dir := Vector3(0, 0, -1)
	var right_v := Vector3(1, 0, 0)
	match face:
		"back":
			n_dir = Vector3(0, 0, 1)
			right_v = Vector3(-1, 0, 0)
		"left":
			n_dir = Vector3(-1, 0, 0)
			right_v = Vector3(0, 0, -1)
		"right":
			n_dir = Vector3(1, 0, 0)
			right_v = Vector3(0, 0, 1)
	var is_x_wall: bool = (face == "left" or face == "right")
	var frame_t: float = 0.09
	# 돌출 창틀(상·하·좌·우)과 창턱
	k.paint(frame_col, 0.80, 0.0, 0.22)
	var top_p: Vector3 = wall_pos + Vector3(0, h * 0.5 + frame_t * 0.45, 0) + n_dir * (depth * 0.35)
	var bot_p: Vector3 = wall_pos - Vector3(0, h * 0.5 + frame_t * 0.5, 0) + n_dir * (depth * 0.48)
	var l_p: Vector3 = wall_pos - right_v * (w * 0.5 + frame_t * 0.45) + n_dir * (depth * 0.35)
	var r_p: Vector3 = wall_pos + right_v * (w * 0.5 + frame_t * 0.45) + n_dir * (depth * 0.35)
	if is_x_wall:
		k.box(Vector3(depth, frame_t, w + frame_t * 2.2), top_p, 0.0)
		k.box(Vector3(depth * 1.3, frame_t * 1.15, w + frame_t * 2.6), bot_p, 0.0)
		k.box(Vector3(depth, h, frame_t), l_p, 0.0)
		k.box(Vector3(depth, h, frame_t), r_p, 0.0)
	else:
		k.box(Vector3(w + frame_t * 2.2, frame_t, depth), top_p, 0.0)
		k.box(Vector3(w + frame_t * 2.6, frame_t * 1.15, depth * 1.3), bot_p, 0.0)
		k.box(Vector3(frame_t, h, depth), l_p, 0.0)
		k.box(Vector3(frame_t, h, depth), r_p, 0.0)
	# 창 안쪽 깊은 유리(wall_pos보다 약간 안쪽, 밤에 따뜻하게 빛남)
	k.lit_glass()
	var g_pos: Vector3 = wall_pos - n_dir * 0.01
	if is_x_wall:
		k.box(Vector3(0.06, h, w), g_pos, 0.0)
	else:
		k.box(Vector3(w, h, 0.06), g_pos, 0.0)
	# 십자 창살
	if mullion and k.lod == 0:
		k.paint(frame_col, 0.80, 0.0, 0.18)
		var m_pos: Vector3 = wall_pos + n_dir * 0.04
		if is_x_wall:
			k.box(Vector3(0.05, h, 0.05), m_pos, 0.0)
			k.box(Vector3(0.05, 0.05, w), m_pos, 0.0)
		else:
			k.box(Vector3(0.05, h, 0.05), m_pos, 0.0)
			k.box(Vector3(w, 0.05, 0.05), m_pos, 0.0)


# 처마/현관에 매다는 따뜻한 야간 등불.
static func _lantern(k: MeshKit, pos: Vector3, scale: float = 1.0) -> void:
	k.iron()
	k.cyl(0.11 * scale, 0.07 * scale, pos + Vector3(0, 0.18 * scale, 0), "y", 6)
	k.cyl(0.09 * scale, 0.05 * scale, pos - Vector3(0, 0.15 * scale, 0), "y", 6)
	k.glow(Color("#ffbc64"), 0.85, true)
	k.cyl(0.075 * scale, 0.24 * scale, pos, "y", 6)


# ===== 14. 북극: igloo_a (얼음 블록 이글루 + 아치 출입구 + 썰매, 폭 ~7.5m, 높이 ~3.6m) =====
static func _igloo_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 반구 돔(60) + 입구 터널(24) + 따뜻한 입구 불빛(12) = 96 tris (<=150)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_blob(k, Vector3(0.0, 0.15, 0.2), Vector3(2.85, 3.05, 2.85), 4, 7, 0.04, 1301, 0.8, Vector3.ZERO, 0.85)
		k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
		k.extrude(MeshKit.arch_profile(1.75, 0.0, 0.85, 1.72, 4), -4.0, -2.0, 0.5)
		k.glow(Color("#ffae52"), 0.72, true)
		k.box(Vector3(1.15, 1.15, 0.18), Vector3(0.0, 0.62, -3.95), 0.0)
		return

	if k.lod == 1:
		# 5단 계단식 돔(200) + 아치 입구(72) + 안쪽 불빛(12) + 눈더미(72) + 썰매(48) = ~404 tris (<=25% of ~2,600)
		for ci: int in range(5):
			var t0: float = float(ci) / 5.0
			var t1: float = float(ci + 1) / 5.0
			var a0: float = t0 * PI * 0.48
			var a1: float = t1 * PI * 0.48
			var r0: float = cos(a0) * 2.85
			var r1: float = maxf(0.28, cos(a1) * 2.85)
			var y0: float = sin(a0) * 3.05
			var y1: float = sin(a1) * 3.05
			k.paint(SNOW_BRIGHT if ci % 2 == 0 else SNOW_SHADE, 0.94, 0.0, 0.0)
			k.lathe([[y0, r0], [y1, r1]], Vector3(0.0, 0.0, 0.2), "y", 10, 0.35, ci == 4)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		k.extrude(MeshKit.arch_profile(1.85, 0.0, 0.88, 1.78, 6), -4.15, -2.0, 0.4)
		k.glow(Color("#ffaa4c"), 0.75, true)
		k.box(Vector3(1.22, 1.18, 0.18), Vector3(0.0, 0.62, -4.02), 0.0)
		k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
		_blob(k, Vector3(-2.65, 0.25, 1.15), Vector3(1.45, 0.65, 1.65), 3, 6, 0.16, 1305, 1.1, Vector3.ZERO, 0.55)
		k.paint(LOG_WARM, 0.80, 0.0, 0.20)
		k.box(Vector3(0.85, 0.12, 2.05), Vector3(3.15, 0.32, -0.55), 0.0)
		return

	# LOD 0: 7단 개별 얼음 블록 돔(~1,580) + 아치형 얼음 블록 터널(~460) + 따뜻한 내부 불빛·얼음창(~120) + 썰매·예비 얼음블록·눈더미(~580) ≈ 2,740 tris
	# 1) 지면에 포근히 내려앉은 눈 언덕 받침
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(0.0, 0.12, -0.25), Vector3(4.15, 0.38, 4.45), 3, 12, 0.14, 1310, 1.1, Vector3.ZERO, 0.65)
	# 2) 속이 비지 않는 내부 돔 코어(블록 틈새가 검게 뚫리지 않게 얼음빛 시멘트 역할)
	k.paint(ICE_CYAN, 0.36, 0.0, 0.0)
	k.lathe([
		[0.0, 2.74], [0.58, 2.68], [1.18, 2.50], [1.76, 2.20],
		[2.28, 1.76], [2.70, 1.18], [2.98, 0.52], [3.10, 0.22],
	], Vector3(0.0, 0.0, 0.2), "y", 16, 0.85, true)
	# 3) 6단 엇갈려 쌓인 개별 얼음/눈 블록(Y축 회전 후 로컬 X축 안쪽 기울임으로 깔끔한 수평 돔 정렬!)
	var courses: Array = [
		[0.00, 0.56, 2.86, 14],
		[0.54, 1.12, 2.74, 14],
		[1.10, 1.66, 2.50, 12],
		[1.64, 2.16, 2.14, 11],
		[2.14, 2.60, 1.64, 9],
		[2.58, 2.96, 1.02, 7],
	]
	for ci: int in range(courses.size()):
		var y0: float = float(courses[ci][0])
		var y1: float = float(courses[ci][1])
		var rad: float = float(courses[ci][2])
		var cnt: int = int(courses[ci][3])
		var ym: float = (y0 + y1) * 0.5
		var bh: float = (y1 - y0) * 0.90
		var bw: float = TAU * rad / float(cnt) * 0.91
		var tilt_in: float = (float(ci) + 0.35) * 0.21
		for bi: int in range(cnt):
			var a: float = (float(bi) + (0.5 if ci % 2 == 1 else 0.0)) * TAU / float(cnt)
			# 앞쪽(-Z) 입구 터널 자리의 하단 2줄 블록은 생략해 입구와 자연스럽게 연결
			if ci < 2 and absf(cos(a)) < 0.36 and sin(a) < -0.5:
				continue
			var bx: float = cos(a) * rad
			var bz: float = 0.2 + sin(a) * rad
			var is_ice_win: bool = (ci == 2 and (bi == 2 or bi == 8))
			if is_ice_win:
				k.glow(Color("#ffbc70"), 0.55, true)
			else:
				var col_pick: Color = SNOW_BRIGHT if (ci + bi) % 3 != 0 else (SNOW_SHADE if bi % 2 == 0 else ICE_WHITE)
				k.paint(col_pick, 0.94 if col_pick != ICE_WHITE else 0.35, 0.0, 0.0)
			# 바깥 법선(rad_out)과 접선(tang_v)으로 정확한 돔 곡면 자세 계산
			var rad_out := Vector3(cos(a), 0.0, sin(a))
			var tang_v := Vector3(-sin(a), 0.0, cos(a))
			var up_b: Vector3 = (Vector3.UP * cos(tilt_in) - rad_out * sin(tilt_in)).normalized()
			var z_b: Vector3 = tang_v.cross(up_b).normalized()
			k.xf = Transform3D(Basis(tang_v, up_b, z_b), Vector3(bx, ym, bz))
			k.box(Vector3(bw, bh, 0.32), Vector3.ZERO, 0.0)
	k.home()
	# 4) 꼭대기 천장 굴뚝(환기구) 고리
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	k.lathe([[2.92, 0.62], [3.20, 0.54], [3.24, 0.34], [3.00, 0.30]], Vector3(0.0, 0.0, 0.2), "y", 10, 0.5)
	# 5) -Z 아치형 출입구 터널(4겹 볼록한 얼음 아치 늑골 + 안쪽 어두운 테두리 + 따뜻한 호박색 내부 불빛)
	for ti: int in range(4):
		var z_a: float = -2.25 - float(ti) * 0.48
		var z_b: float = z_a - 0.43
		var sc: float = 1.0 - float(ti) * 0.03
		k.paint(SNOW_BRIGHT if ti % 2 == 0 else SNOW_SHADE, 0.94, 0.0, 0.0)
		k.extrude(MeshKit.arch_profile(1.92 * sc, 0.0, 0.92 * sc, 1.84 * sc, 8), z_b, z_a, 0.38)
	# 출입구 어두운 문틀과 그 안쪽에 환하게 새어 나오는 따뜻한 불빛(밤에 명확히 보임)
	k.paint(Color("#241e1a"), 0.92, 0.0, 0.1)
	k.extrude(MeshKit.arch_profile(1.30, 0.0, 0.68, 1.36, 6), -4.14, -3.96, 0.5)
	k.glow(Color("#ffab4c"), 0.88, true)
	k.extrude(MeshKit.arch_profile(1.04, 0.04, 0.56, 1.14, 6), -4.18, -4.00, 0.5)
	# 6) 이글루 옆 나무 썰매(곡선 썰매날 2개 + 세로 프레임 + 가로 판자 + 짐꾸러미)
	k.paint(LOG_WARM, 0.80, 0.0, 0.22)
	for sx: float in [2.95, 3.65]:
		_taper_tube(k, [
			Vector3(sx, 0.08, 0.65), Vector3(sx, 0.08, -0.75),
			Vector3(sx, 0.18, -1.25), Vector3(sx, 0.48, -1.52),
		], [0.05, 0.05, 0.048, 0.042], 5, 0.0, 0.0, 1340, true, true)
		for sz: float in [-0.65, 0.0, 0.55]:
			k.box(Vector3(0.06, 0.26, 0.06), Vector3(sx, 0.21, sz), 0.0)
	for sp: int in range(6):
		k.box(Vector3(0.84, 0.05, 0.20), Vector3(3.30, 0.36, -0.82 + float(sp) * 0.30), 0.01)
	# 썰매 손잡이 + 묶인 짐꾸러미
	k.paint(LOG_DARK, 0.82, 0.0, 0.22)
	k.box(Vector3(0.06, 0.68, 0.06), Vector3(2.96, 0.68, 0.58), 0.0)
	k.box(Vector3(0.06, 0.68, 0.06), Vector3(3.64, 0.68, 0.58), 0.0)
	k.box(Vector3(0.76, 0.06, 0.06), Vector3(3.30, 0.98, 0.58), 0.0)
	k.paint(Color("#6b4a34"), 0.90, 0.0, 0.15)
	_blob(k, Vector3(3.30, 0.58, -0.15), Vector3(0.36, 0.24, 0.48), 3, 6, 0.14, 1345, 1.1, Vector3.ZERO, 0.35)
	# 7) 반대편 쌓아 둔 예비 얼음 블록 3개 + 눈더미
	for ib: Array in [
		[Vector3(-3.05, 0.22, -1.25), Vector3(0.72, 0.42, 0.44), 0.22, SNOW_BRIGHT],
		[Vector3(-3.18, 0.22, -0.68), Vector3(0.68, 0.42, 0.42), -0.15, ICE_WHITE],
		[Vector3(-3.10, 0.62, -0.95), Vector3(0.66, 0.40, 0.40), 0.10, SNOW_SHADE],
	]:
		k.paint(ib[3], 0.94 if ib[3] != ICE_WHITE else 0.34, 0.0, 0.0)
		k.at(ib[0], Vector3(0, float(ib[2]), 0))
		k.box(ib[1], Vector3.ZERO, 0.03)
	k.home()
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_blob(k, Vector3(-2.65, 0.32, 1.65), Vector3(1.45, 0.68, 1.55), 3, 7, 0.18, 1350, 1.1, Vector3.ZERO, 0.52)


# ===== 15. 북극: snowrock_a (눈이 두껍게 쌓인 북극 암반, 높이 ~3.3m, 폭 ~5.0m) =====
static func _snowrock_a(k: MeshKit) -> void:
	if k.lod == 2:
		k.paint(ARCTIC_SLATE_A, 0.94, 0.0, 0.10)
		_rock_chunk(k, Vector3(-0.3, 0.4, 0.0), Vector3(2.15, 2.75, 1.85), 3, 5, 1401, 0.24, 0.08, 0.38)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_blob(k, Vector3(-0.3, 2.75, 0.0), Vector3(1.55, 0.55, 1.35), 2, 5, 0.14, 1402, 1.1, Vector3.ZERO, 0.45)
		return

	if k.lod == 1:
		# 바위 3개(168) + 눈 모자 2개(52) = 220 tris (<=25% of ~1,160)
		k.paint(ARCTIC_SLATE_A, 0.94, 0.0, 0.10)
		_rock_chunk(k, Vector3(-0.35, 0.85, 0.12), Vector3(1.95, 2.35, 1.70), 5, 8, 1405, 0.25, 0.10, 0.38, Vector3(0.05, 0.3, -0.06))
		k.paint(ARCTIC_SLATE_B, 0.94, 0.0, 0.12)
		_rock_chunk(k, Vector3(1.45, 0.55, -0.45), Vector3(1.35, 1.55, 1.18), 4, 7, 1406, 0.24, 0.08, 0.38, Vector3(-0.06, 1.3, 0.06))
		k.paint(ARCTIC_SLATE_C, 0.94, 0.0, 0.08)
		_rock_chunk(k, Vector3(-1.35, 0.42, -1.05), Vector3(1.10, 1.15, 0.98), 4, 6, 1407, 0.24, 0.08, 0.38)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		_blob(k, Vector3(-0.40, 2.85, 0.12), Vector3(1.38, 0.48, 1.22), 3, 6, 0.18, 1408, 1.1, Vector3(0.08, 0.2, -0.08), 0.45)
		k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
		_blob(k, Vector3(1.38, 1.85, -0.42), Vector3(0.95, 0.36, 0.85), 2, 5, 0.16, 1409, 1.1, Vector3.ZERO, 0.45)
		return

	# LOD 0: 3개 각진 한대 편마암 바위 + 4개 파편 + 5개 두꺼운 눈 이불·설원 밑동 (~1,160 tris)
	k.paint(ARCTIC_SLATE_A, 0.94, 0.0, 0.10)
	_rock_chunk(k, Vector3(-0.35, 0.88, 0.12), Vector3(1.98, 2.38, 1.72), 9, 13, 1410, 0.25, 0.12, 0.36, Vector3(0.05, 0.35, -0.06))
	k.paint(ARCTIC_SLATE_B, 0.94, 0.0, 0.12)
	_rock_chunk(k, Vector3(1.48, 0.58, -0.46), Vector3(1.38, 1.58, 1.22), 8, 11, 1411, 0.25, 0.10, 0.36, Vector3(-0.07, 1.3, 0.06))
	k.paint(ARCTIC_SLATE_C, 0.94, 0.0, 0.08)
	_rock_chunk(k, Vector3(-1.38, 0.44, -1.08), Vector3(1.12, 1.18, 1.02), 7, 10, 1412, 0.24, 0.08, 0.38, Vector3(0.08, 2.2, 0.05))
	for ch: Array in [
		[Vector3(0.55, 0.28, 1.55), Vector3(0.88, 0.62, 0.76), ARCTIC_SLATE_C, 1413],
		[Vector3(-1.88, 0.25, 0.92), Vector3(0.76, 0.54, 0.68), ARCTIC_SLATE_B, 1414],
		[Vector3(2.15, 0.22, 0.72), Vector3(0.68, 0.48, 0.62), ARCTIC_SLATE_A, 1415],
		[Vector3(0.32, 0.20, -1.68), Vector3(0.72, 0.46, 0.64), ARCTIC_SLATE_B, 1416],
	]:
		k.paint(ch[2], 0.94, 0.0, 0.10)
		_rock_chunk(k, ch[0], ch[1], 5, 8, int(ch[3]), 0.24, 0.06, 0.38)
	# 바위 꼭대기와 바람받이 틈새에 푹신하고 넓게 쌓인 눈 이불 6개
	for sp: Array in [
		[Vector3(-0.36, 2.74, 0.10), Vector3(1.68, 0.68, 1.48), SNOW_BRIGHT, 1420],
		[Vector3(1.42, 1.84, -0.44), Vector3(1.18, 0.48, 1.02), SNOW_BRIGHT, 1421],
		[Vector3(-1.35, 1.38, -1.04), Vector3(0.95, 0.38, 0.86), SNOW_SHADE, 1422],
		[Vector3(0.52, 0.72, 1.52), Vector3(0.75, 0.28, 0.66), SNOW_BRIGHT, 1423],
		[Vector3(-0.15, 0.22, 1.95), Vector3(1.58, 0.42, 1.05), SNOW_SHADE, 1424],
		[Vector3(-1.62, 0.68, 0.88), Vector3(0.68, 0.26, 0.62), SNOW_BRIGHT, 1425],
	]:
		k.paint(sp[2], 0.94, 0.0, 0.0)
		_blob(k, sp[0], sp[1], 4, 7, 0.18, int(sp[3]), 1.15, Vector3(0.06, float(int(sp[3]) % 5), -0.06), 0.48)


# ===== 16. 북극: aurora_hut_a (통나무 오두막 + 눈 덮인 지붕 + 굴뚝 + 야간 창불, 9.6x9.2m, 높이 ~6.8m) =====
static func _aurora_hut_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 돌기단(12) + 통나무 몸체(12) + 눈 지붕(18) + 굴뚝(12) + 현관(12) + 창불 4면(48) = ~114 tris (<=200)
		k.paint(STONE_FOUND, 0.94, 0.0, 0.18)
		k.box(Vector3(6.8, 0.60, 7.6), Vector3(0.0, 0.30, -0.3), 0.0)
		k.paint(LOG_WARM, 0.80, 0.0, 0.22)
		k.box(Vector3(6.2, 2.85, 6.0), Vector3(0.0, 2.0, 0.4), 0.0)
		_gable_roof(k, 0.0, 3.10, 6.45, -4.35, 3.95, 4.15, 0.45, SNOW_BRIGHT, 0.94, 0.0)
		k.paint(STONE_FOUND, 0.94, 0.0, 0.15)
		k.box(Vector3(0.95, 2.4, 0.95), Vector3(2.25, 5.4, 1.45), 0.0)
		k.lit_glass()
		k.box(Vector3(1.1, 1.0, 0.10), Vector3(-1.35, 2.05, -2.62), 0.0)
		k.box(Vector3(0.10, 1.0, 1.4), Vector3(-3.12, 2.05, 0.4), 0.0)
		k.box(Vector3(0.10, 1.0, 1.4), Vector3(3.12, 2.05, 0.4), 0.0)
		k.box(Vector3(1.4, 1.0, 0.10), Vector3(0.0, 2.05, 3.42), 0.0)
		return

	if k.lod == 1:
		# 돌기단 + 통나무 본체 + 박공벽 + 지붕·눈 이불 + 현관 기둥 + 굴뚝 + 4면 깊은 창 (~520 tris, <=25% of ~3,500)
		k.paint(STONE_FOUND, 0.94, 0.0, 0.18)
		k.box(Vector3(6.8, 0.58, 8.2), Vector3(0.0, 0.29, -0.35), 0.0)
		k.paint(LOG_WARM, 0.80, 0.0, 0.22)
		k.box(Vector3(6.2, 2.95, 6.0), Vector3(0.0, 2.05, 0.4), 0.0)
		# 앞뒤 박공벽 삼각형
		k.extrude([Vector2(-3.1, 3.5), Vector2(3.1, 3.5), Vector2(0.0, 6.15)], -2.6, 3.4, 0.35)
		# 어두운 지붕판 + 두꺼운 흰 눈 덮개
		_gable_roof(k, 0.0, 3.05, 6.15, -4.45, 4.05, 4.15, 0.24, LOG_DARK, 0.84, 0.20)
		_gable_roof(k, 0.0, 3.28, 6.38, -4.52, 4.12, 4.22, 0.42, SNOW_BRIGHT, 0.94, 0.0)
		# 돌 굴뚝 + 눈 모자
		k.paint(STONE_FOUND, 0.94, 0.0, 0.15)
		k.box(Vector3(0.98, 2.6, 0.98), Vector3(2.25, 5.4, 1.45), 0.0)
		k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
		k.box(Vector3(1.12, 0.24, 1.12), Vector3(2.25, 6.76, 1.45), 0.0)
		# 현관 기둥 4개 + 계단
		k.paint(LOG_DARK, 0.82, 0.0, 0.22)
		for px: float in [-2.85, -0.95, 0.95, 2.85]:
			k.cyl(0.14, 2.8, Vector3(px, 1.95, -4.05), "y", 5)
		k.box(Vector3(1.9, 0.32, 0.75), Vector3(0.0, 0.16, -4.65), 0.0)
		# 4면 깊은 창
		_recessed_win(k, Vector3(-1.45, 2.05, -2.60), 1.15, 1.05, "front", LOG_DARK, 0.18, false)
		_recessed_win(k, Vector3(1.45, 2.05, -2.60), 1.15, 1.05, "front", LOG_DARK, 0.18, false)
		_recessed_win(k, Vector3(-3.10, 2.05, 0.45), 1.55, 1.05, "left", LOG_DARK, 0.18, false)
		_recessed_win(k, Vector3(3.10, 2.05, 0.45), 1.55, 1.05, "right", LOG_DARK, 0.18, false)
		_recessed_win(k, Vector3(0.0, 2.05, 3.40), 1.65, 1.05, "back", LOG_DARK, 0.18, false)
		_recessed_win(k, Vector3(0.0, 4.55, -2.60), 0.95, 0.85, "front", LOG_DARK, 0.18, false)
		return

	# LOD 0: 진짜 둥근 통나무 교차 조립 오두막 + 눈 덮인 지붕·고드름 + 돌굴뚝 + 현관·장작·등불 + 4면 깊은 창 (~3,700 tris)
	# 1) 돌 기단(지면 밀착) + 앞쪽 눈 언덕
	k.paint(STONE_FOUND, 0.94, 0.0, 0.22)
	k.box(Vector3(6.85, 0.62, 6.55), Vector3(0.0, 0.31, 0.40), 0.04)
	k.box(Vector3(6.65, 0.48, 1.85), Vector3(0.0, 0.24, -3.58), 0.03)
	k.paint(SNOW_SHADE, 0.94, 0.0, 0.0)
	_blob(k, Vector3(-3.65, 0.24, 1.65), Vector3(1.15, 0.52, 2.35), 3, 7, 0.18, 1501, 1.1, Vector3.ZERO, 0.55)
	_blob(k, Vector3(3.65, 0.22, -0.85), Vector3(1.10, 0.48, 2.05), 3, 7, 0.18, 1502, 1.1, Vector3.ZERO, 0.55)
	# 2) 내부 벽체 코어(통나무 틈새 차단) + 앞뒤 박공벽
	k.paint(LOG_DARK, 0.84, 0.0, 0.24)
	k.box(Vector3(6.02, 2.90, 5.82), Vector3(0.0, 2.05, 0.40), 0.0)
	k.paint(LOG_WARM, 0.80, 0.0, 0.20)
	k.extrude([Vector2(-3.08, 3.45), Vector2(3.08, 3.45), Vector2(0.0, 6.18)], -2.56, 3.36, 0.35)
	# 3) 8단 둥근 통나무 벽(네 모서리로 삐죽 튀어나온 전통 귀틀 맞춤!)
	for row: int in range(8):
		var ly: float = 0.78 + float(row) * 0.36
		var col_log: Color = LOG_WARM if row % 2 == 0 else _tint(LOG_WARM, 0.88, 0.05)
		k.paint(col_log, 0.80, 0.0, 0.22)
		# 앞(-Z)·뒤(+Z) 가로 통나무(모서리 밖으로 0.45m 돌출)
		k.cyl(0.20, 7.15, Vector3(0.0, ly, -2.52), "x", 7)
		k.cyl(0.20, 7.15, Vector3(0.0, ly, 3.32), "x", 7)
		# 좌(-X)·우(+X) 세로 통나무(반 단 엇갈림)
		k.cyl(0.20, 6.95, Vector3(-3.04, ly + 0.14, 0.40), "z", 7)
		k.cyl(0.20, 6.95, Vector3(3.04, ly + 0.14, 0.40), "z", 7)
		# 튀어나온 통나무 단면의 밝은 절단면(속살)
		if row % 2 == 0:
			k.paint(LOG_CUT, 0.84, 0.0, 0.08)
			for sx: float in [-3.59, 3.59]:
				k.cyl(0.15, 0.04, Vector3(sx, ly, -2.52), "x", 6)
				k.cyl(0.15, 0.04, Vector3(sx, ly, 3.32), "x", 6)
			for sz: float in [-3.09, 3.89]:
				k.cyl(0.15, 0.04, Vector3(-3.04, ly + 0.14, sz), "z", 6)
				k.cyl(0.15, 0.04, Vector3(3.04, ly + 0.14, sz), "z", 6)
	# 4) 지붕(어두운 목조 지붕판 + 서까래 + 두툼한 흰 눈 이불 + 고드름 10개)
	_gable_roof(k, 0.0, 3.05, 6.18, -4.55, 4.10, 4.18, 0.24, LOG_DARK, 0.84, 0.20)
	_gable_roof(k, 0.0, 3.28, 6.42, -4.64, 4.18, 4.28, 0.44, SNOW_BRIGHT, 0.94, 0.0)
	# 지붕 위 용마루를 포근하게 감싼 눈 덩어리(틈 없이 밀착)
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_blob(k, Vector3(0.0, 6.56, -0.22), Vector3(0.72, 0.28, 4.35), 3, 7, 0.12, 1510, 1.15, Vector3.ZERO, 0.45)
	# 앞뒤 처마 밑 노출 대들보·서까래
	k.paint(LOG_DARK, 0.82, 0.0, 0.22)
	k.cyl(0.14, 8.95, Vector3(0.0, 6.08, -0.22), "z", 6)
	for rx: float in [-2.65, 2.65]:
		k.cyl(0.11, 8.85, Vector3(rx, 4.02, -0.22), "z", 6)
	# 처마 끝에 매달린 반짝이는 고드름 10개
	k.paint(ICE_WHITE, 0.26, 0.0, 0.0)
	for ic: int in range(5):
		var iz: float = -3.85 + float(ic) * 1.85
		var il: float = 0.42 + float(ic % 3) * 0.16
		k.cone(0.012, 0.065, il, Vector3(-4.22, 3.22 - il * 0.5, iz), "y", 5)
		k.cone(0.012, 0.065, il * 0.9, Vector3(4.22, 3.22 - il * 0.45, iz + 0.4), "y", 5)
	# 5) 묵직한 북극 돌 굴뚝(지붕 뚫고 올라옴 + 눈 테두리)
	k.paint(STONE_FOUND, 0.94, 0.0, 0.20)
	k.box(Vector3(1.18, 3.6, 1.18), Vector3(2.35, 2.4, 1.55), 0.03)
	k.box(Vector3(0.96, 2.9, 0.96), Vector3(2.35, 5.45, 1.55), 0.03)
	k.box(Vector3(1.18, 0.22, 1.18), Vector3(2.35, 6.82, 1.55), 0.02)
	k.paint(SNOW_BRIGHT, 0.94, 0.0, 0.0)
	_blob(k, Vector3(2.35, 7.02, 1.55), Vector3(0.62, 0.20, 0.62), 3, 6, 0.15, 1515, 1.1, Vector3.ZERO, 0.45)
	# 6) -Z 전면 지붕 덮인 현관 데크 + 통나무 기둥 + 난간 + 나무 계단 + 장작 더미 + 등불
	k.paint(LOG_WARM, 0.80, 0.0, 0.24)
	k.box(Vector3(6.45, 0.14, 1.85), Vector3(0.0, 0.54, -3.55), 0.02)
	k.paint(LOG_DARK, 0.82, 0.0, 0.22)
	for px: float in [-2.95, -1.05, 1.05, 2.95]:
		k.cyl(0.13, 2.85, Vector3(px, 1.98, -4.22), "y", 6)
	# 현관 양쪽 나무 난간(가운데 계단 입구는 열어 둠)
	for side_x: float in [-2.0, 2.0]:
		k.box(Vector3(1.90, 0.10, 0.10), Vector3(side_x, 1.42, -4.22), 0.01)
		k.box(Vector3(1.90, 0.08, 0.08), Vector3(side_x, 0.98, -4.22), 0.01)
	# 나무 계단 3단(지면 y=0 연결)
	k.paint(LOG_WARM, 0.82, 0.0, 0.24)
	k.box(Vector3(2.05, 0.16, 0.42), Vector3(0.0, 0.40, -4.60), 0.015)
	k.box(Vector3(2.15, 0.16, 0.44), Vector3(0.0, 0.24, -4.92), 0.015)
	k.box(Vector3(2.25, 0.14, 0.46), Vector3(0.0, 0.07, -5.24), 0.015)
	# 현관 오른쪽 처마 아래 차곡차곡 쌓인 장작 더미
	k.paint(LOG_CUT, 0.82, 0.0, 0.15)
	for fi: int in range(8):
		var fx: float = 1.45 + float(fi % 4) * 0.24
		var fy: float = 0.72 + float(fi / 4) * 0.22
		k.cyl(0.10, 0.68, Vector3(fx, fy, -3.05), "z", 5)
	# 7) 전면 목조 문 + 네 면 깊은 창(0.22m 입체 창틀 + 밤에 켜지는 lit_glass) + 현관 등불
	k.paint(LOG_DARK, 0.82, 0.0, 0.20)
	k.box(Vector3(1.22, 2.15, 0.22), Vector3(0.0, 1.68, -2.62), 0.02)
	k.paint(LOG_WARM, 0.78, 0.0, 0.18)
	k.box(Vector3(0.98, 1.98, 0.12), Vector3(0.0, 1.66, -2.66), 0.015)
	k.brass()
	k.ball(0.06, Vector3(0.32, 1.62, -2.74), 6)
	_recessed_win(k, Vector3(-1.72, 2.02, -2.64), 1.08, 1.02, "front", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(1.72, 2.02, -2.64), 1.08, 1.02, "front", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(0.0, 4.48, -2.56), 0.96, 0.88, "front", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(-3.16, 2.02, -0.35), 1.15, 1.02, "left", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(-3.16, 2.02, 1.65), 1.15, 1.02, "left", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(3.16, 2.02, -0.55), 1.15, 1.02, "right", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(-1.15, 2.02, 3.44), 1.18, 1.02, "back", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(1.15, 2.02, 3.44), 1.18, 1.02, "back", LOG_DARK, 0.22, true)
	_recessed_win(k, Vector3(0.0, 4.48, 3.36), 0.96, 0.88, "back", LOG_DARK, 0.22, true)
	_lantern(k, Vector3(-0.78, 2.62, -2.88), 1.05)
	_lantern(k, Vector3(0.78, 2.62, -2.88), 1.05)


# ===== 활엽수 수관 뭉치 공용 도우미 =====

static func _foliage_clusters(
	k: MeshKit,
	clusters: Array,
	palette: Array,
	lat_steps: int,
	lon_steps: int,
	bump: float,
	rough: float = 0.86,
	grime: float = 0.10,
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
		var shade: float = 0.88 + float((sd * 53) % 100) * 0.0024
		var h_shift: float = float((sd * 31) % 21 - 10) * 0.08
		k.paint(_tint(base_col, shade, h_shift), rough, 0.0, grime)
		_blob(k, c, r, lat_steps, lon_steps, bump, sd, crease, rot, flat_bottom)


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
	y_jitter: float = 0.40,
	r_jitter: float = 0.24,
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
		var sc: float = 0.86 + float((sd * 61) % 100) * 0.0030
		var rad := Vector3(blob_r.x * sc, blob_r.y * (0.90 + h1 * 0.20), blob_r.z * sc)
		var rot := Vector3(h2 * 0.22, ang + h3 * 0.8, h1 * 0.20)
		var ci: int = ci_high if ((sd * 13) % 3 != 0) else ci_low
		out.append([pos, rad, rot, ci, sd])


# ===== 17. 삼각주와 섬: mangrove_a (버팀뿌리 얽힌 맹그로브, 높이 ~7.6m) =====
static func _mangrove_a(k: MeshKit) -> void:
	var pal: Array = [MANGROVE_LEAF_DARK, MANGROVE_LEAF_MID, MANGROVE_LEAF_LIT]
	if k.lod == 2:
		# 넓게 퍼진 3각 버팀뿌리 줄기(6) + 넓은 열대 우산 수관(16) = 22 tris
		k.paint(MANGROVE_ROOT, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 4.4, 0.0)], [1.15, 0.26], 3, 0.35, 0.0, 1601, false, false)
		k.paint(MANGROVE_LEAF_MID, 0.85, 0.0, 0.08)
		_blob(k, Vector3(0.0, 5.4, 0.0), Vector3(4.1, 2.1, 3.9), 2, 4, 0.14, 1602, 1.2, Vector3.ZERO, 0.32)
		return

	if k.lod == 1:
		# 5가닥 아치형 버팀뿌리(5x12=60) + 줄기(20) + 4개 넓은 수관 뭉치 2x6(96) = 176 tris (<=200)
		k.paint(MANGROVE_ROOT, 0.94, 0.0, 0.28)
		for ri: int in range(5):
			var a: float = float(ri) * TAU / 5.0 + 0.25
			_taper_tube(k, [
				Vector3(cos(a) * 0.16, 1.85, sin(a) * 0.16),
				Vector3(cos(a) * 1.15, 1.25, sin(a) * 1.15),
				Vector3(cos(a) * 1.85, 0.0, sin(a) * 1.85),
			], [0.13, 0.11, 0.09], 3, 0.0, 0.0, 1605 + ri, false, false)
		k.paint(MANGROVE_BARK, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0.0, 1.35, 0.0), Vector3(0.10, 3.2, 0.05), Vector3(-0.05, 4.8, -0.05)], [0.36, 0.28, 0.18], 5, 0.0, 0.0, 1612, false, false)
		var c1: Array = [
			[Vector3(-1.4, 5.1, 0.9), Vector3(2.35, 1.55, 2.25), Vector3(0.05, 0.3, 0.0), 0, 1615],
			[Vector3(1.5, 5.3, -0.8), Vector3(2.40, 1.60, 2.25), Vector3(-0.04, 1.2, 0.04), 1, 1616],
			[Vector3(-0.2, 5.2, -1.6), Vector3(2.15, 1.45, 2.05), Vector3(0.04, 2.1, -0.05), 1, 1617],
			[Vector3(0.2, 6.4, 0.2), Vector3(2.45, 1.45, 2.35), Vector3(0.0, 0.8, 0.0), 2, 1618],
		]
		_foliage_clusters(k, c1, pal, 2, 6, 0.18, 0.85, 0.08, 1.25, 0.28)
		return

	# LOD 0: 10가닥 아치형 얽힌 버팀뿌리 + 보조 기근 4가닥(~560) + 굵은 줄기·4주가지(~260) + 22개 울창한 열대 잎 뭉치(~1,056) ≈ 1,876 tris
	k.paint(MANGROVE_ROOT, 0.94, 0.0, 0.32)
	for ri: int in range(10):
		var a: float = float(ri) * TAU / 10.0 + sin(float(ri) * 2.1) * 0.14
		var h_start: float = 1.65 + float(ri % 3) * 0.42
		var reach: float = 1.65 + float((ri * 3) % 4) * 0.32
		var mid_r: float = reach * 0.62
		var mid_y: float = h_start * 0.72
		_taper_tube(k, [
			Vector3(cos(a) * 0.18, h_start, sin(a) * 0.18),
			Vector3(cos(a) * mid_r, mid_y, sin(a) * mid_r),
			Vector3(cos(a) * (reach * 0.92), mid_y * 0.48, sin(a) * (reach * 0.92)),
			Vector3(cos(a) * reach, 0.0, sin(a) * reach),
		], [0.14, 0.12, 0.10, 0.08], 5, 0.0, 0.03, 1620 + ri, false, false)
	# 가지에서 자연스럽게 휘며 수면(y=0)까지 내려오는 공중 기근 4가닥(수관 속 가지에 단단히 연결)
	for dr: int in range(4):
		var a: float = float(dr) * PI * 0.5 + 0.65
		var rr: float = 1.45 + float(dr % 2) * 0.35
		_taper_tube(k, [
			Vector3(cos(a) * (rr * 0.85), 4.75, sin(a) * (rr * 0.85)),
			Vector3(cos(a) * (rr * 1.02), 3.10, sin(a) * (rr * 1.02)),
			Vector3(cos(a) * (rr * 1.12), 1.45, sin(a) * (rr * 1.12)),
			Vector3(cos(a) * (rr * 1.18), 0.0, sin(a) * (rr * 1.18)),
		], [0.075, 0.062, 0.055, 0.050], 4, 0.0, 0.0, 1635 + dr, false, false)
	# 중앙 뒤틀린 줄기 + 4갈래 넓은 가지
	k.paint(MANGROVE_BARK, 0.94, 0.0, 0.30)
	_taper_tube(k, [
		Vector3(0.0, 1.35, 0.0), Vector3(0.08, 2.55, 0.04),
		Vector3(0.14, 3.65, 0.08), Vector3(0.0, 4.95, -0.04),
	], [0.38, 0.33, 0.28, 0.16], 7, 0.0, 0.05, 1640, true, true)
	for br: Array in [
		[Vector3(0.10, 3.35, 0.06), Vector3(-1.35, 4.25, 0.85), Vector3(-2.65, 5.05, 1.35)],
		[Vector3(0.12, 3.45, 0.05), Vector3(1.45, 4.35, -0.75), Vector3(2.75, 5.15, -1.25)],
		[Vector3(0.08, 3.65, 0.02), Vector3(-0.35, 4.55, -1.45), Vector3(-0.65, 5.25, -2.55)],
		[Vector3(0.06, 3.75, 0.06), Vector3(0.85, 4.60, 1.35), Vector3(1.55, 5.25, 2.35)],
	]:
		_taper_tube(k, br, [0.20, 0.14, 0.07], 5, 0.0, 0.0, 1645, false, true)
	# 26개 둥글고 촘촘한 열대 맹그로브 잎 뭉치(4x7 = 56 tris x 26 = 1,456 tris → 매끈한 구름형 수관)
	var c0: Array = [
		[Vector3(0.0, 5.15, 0.0), Vector3(1.95, 1.25, 1.85), Vector3(0, 0.3, 0), 0, 1650],
		[Vector3(0.1, 6.65, -0.1), Vector3(1.65, 1.05, 1.55), Vector3(0.04, 1.5, 0), 2, 1651],
	]
	_ring_blobs(c0, 8, 5.05, 2.45, Vector3(1.38, 1.05, 1.32), 0, 1, 1655, 0.2, 0.38, 0.24)
	_ring_blobs(c0, 10, 5.80, 2.75, Vector3(1.28, 0.98, 1.24), 1, 2, 1675, 0.55, 0.42, 0.24)
	_ring_blobs(c0, 6, 6.50, 1.45, Vector3(1.18, 0.92, 1.14), 1, 2, 1695, 0.15, 0.32, 0.20)
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.85, 0.08, 1.28, 0.28)


# ===== 18. 삼각주와 섬: bamboo_a (마디가 살아 있는 대나무 숲 무리, 높이 ~11.6m) =====
static func _bamboo_a(k: MeshKit) -> void:
	var pal: Array = [BAMBOO_LEAF_DARK, BAMBOO_LEAF_LIT]
	if k.lod == 2:
		# 2가닥 가늘고 긴 대나무 줄기(12) + 3각 깃털 수관(12) = 24 tris
		k.paint(BAMBOO_MID, 0.84, 0.0, 0.06)
		_taper_tube(k, [Vector3(-0.35, 0.0, 0.15), Vector3(-0.75, 10.6, 0.35)], [0.14, 0.05], 3, 0.0, 0.0, 1701, false, false)
		k.paint(BAMBOO_GOLD, 0.84, 0.0, 0.06)
		_taper_tube(k, [Vector3(0.40, 0.0, -0.20), Vector3(0.95, 9.2, -0.45)], [0.13, 0.05], 3, 0.0, 0.0, 1702, false, false)
		k.paint(BAMBOO_LEAF_LIT, 0.84, 0.0, 0.06)
		_blob(k, Vector3(0.05, 8.8, -0.05), Vector3(2.35, 3.15, 2.25), 2, 3, 0.16, 1703, 1.15, Vector3.ZERO, 0.12)
		return

	if k.lod == 1:
		# 5가닥 휘어진 4각 대나무 줄기(5x16=80) + 4개 깃털 잎 뭉치 2x6(96) = 176 tris (<=200)
		var culms1: Array = [
			[Vector3(-0.22, 0.0, 0.12), Vector3(-0.55, 5.8, 0.28), Vector3(-1.05, 11.2, 0.55), BAMBOO_MID],
			[Vector3(0.32, 0.0, -0.18), Vector3(0.72, 5.2, -0.40), Vector3(1.35, 9.8, -0.72), BAMBOO_GOLD],
			[Vector3(-0.58, 0.0, -0.35), Vector3(-1.02, 4.8, -0.62), Vector3(-1.55, 9.0, -0.95), BAMBOO_DARK],
			[Vector3(0.18, 0.0, 0.52), Vector3(0.42, 4.5, 0.92), Vector3(0.75, 8.4, 1.45), BAMBOO_MID],
			[Vector3(0.68, 0.0, 0.18), Vector3(1.18, 3.9, 0.35), Vector3(1.72, 7.2, 0.52), BAMBOO_DARK],
		]
		for ci: int in range(culms1.size()):
			var c: Array = culms1[ci]
			k.paint(c[3], 0.84, 0.0, 0.06)
			_taper_tube(k, [c[0], c[1], c[2]], [0.11, 0.08, 0.035], 4, 0.0, 0.0, 1705 + ci, false, false)
		var l1: Array = [
			[Vector3(-0.85, 9.8, 0.45), Vector3(1.75, 1.35, 1.65), Vector3(0.1, 0.3, 0.1), 1, 1710],
			[Vector3(1.15, 8.6, -0.60), Vector3(1.65, 1.25, 1.55), Vector3(-0.1, 1.4, -0.1), 0, 1711],
			[Vector3(-1.15, 7.6, -0.72), Vector3(1.55, 1.20, 1.48), Vector3(0.08, 2.2, 0.08), 0, 1712],
			[Vector3(0.65, 6.8, 0.95), Vector3(1.55, 1.15, 1.45), Vector3(-0.08, 0.9, -0.06), 1, 1713],
		]
		_foliage_clusters(k, l1, pal, 2, 6, 0.22, 0.84, 0.06, 1.2, 0.15)
		return

	# LOD 0: 9가닥 마디 살아 있는 대나무 줄기(~880) + 상단 마디에서 사방으로 흩날리는 깃털 대나무 잎 부채 60개(~1,080) ≈ 1,960 tris
	var culm_specs: Array = [
		[Vector2(-0.18, 0.10), Vector2(-1.15, 0.58), 11.5, 0.115, BAMBOO_MID],
		[Vector2(0.32, -0.18), Vector2(1.42, -0.75), 10.4, 0.105, BAMBOO_GOLD],
		[Vector2(-0.56, -0.34), Vector2(-1.58, -0.98), 9.8, 0.102, BAMBOO_DARK],
		[Vector2(0.16, 0.52), Vector2(0.82, 1.52), 9.2, 0.098, BAMBOO_MID],
		[Vector2(0.68, 0.20), Vector2(1.78, 0.58), 8.5, 0.094, BAMBOO_DARK],
		[Vector2(-0.74, 0.42), Vector2(-1.82, 1.12), 8.1, 0.090, BAMBOO_GOLD],
		[Vector2(0.05, -0.68), Vector2(0.28, -1.68), 9.5, 0.096, BAMBOO_MID],
		[Vector2(-0.28, -0.82), Vector2(-0.65, -1.85), 7.4, 0.086, BAMBOO_DARK],
		[Vector2(0.75, -0.58), Vector2(1.65, -1.25), 6.8, 0.082, BAMBOO_MID],
	]
	for ci: int in range(culm_specs.size()):
		var base_xz: Vector2 = culm_specs[ci][0]
		var tip_xz: Vector2 = culm_specs[ci][1]
		var h: float = float(culm_specs[ci][2])
		var r0: float = float(culm_specs[ci][3])
		var col: Color = culm_specs[ci][4]
		var pts: Array = []
		var rads: Array = []
		for s: int in range(11):
			var t: float = float(s) / 10.0
			var bend: float = pow(t, 1.55)
			var x: float = lerpf(base_xz.x, tip_xz.x, bend)
			var z: float = lerpf(base_xz.y, tip_xz.y, bend)
			pts.append(Vector3(x, h * t, z))
			var node_bulge: float = 1.16 if (s > 0 and s < 10 and s % 2 == 1) else 0.96
			rads.append(lerpf(r0, r0 * 0.30, t) * node_bulge)
		k.paint(col, 0.84, 0.0, 0.06)
		_taper_tube(k, pts, rads, 5, 0.0, 0.0, 1720 + ci, false, true, 0.65)
		# 버섯 모양 뭉치 대신, 각 대나무 위쪽 마디(6, 8, 10번)에서 가늘고 길게 휘어지며 흩날리는 깃털 대나무 잎 부채 배치!
		var node_indices: Array = [6, 8, 10] if ci < 5 else [7, 9]
		for ni: int in range(node_indices.size()):
			var np: Vector3 = pts[int(node_indices[ni])]
			var sprays: int = 3 if ni > 0 else 2
			for sp: int in range(sprays):
				var sd: int = 1750 + ci * 29 + ni * 11 + sp * 7
				var yaw: float = float(ci) * 1.1 + float(ni) * 1.7 + float(sp) * TAU / float(sprays)
				var pitch: float = 0.58 if ni == node_indices.size() - 1 else 0.28
				var flen: float = 1.55 + float(sd % 5) * 0.14
				var fwid: float = 0.58 + float(sd % 3) * 0.10
				k.paint(pal[1] if (ni + sp) % 2 == 0 else pal[0], 0.83, 0.0, 0.05)
				_palm_frond(k, np, yaw, pitch, flen, fwid, flen * 0.68, 3, 3, sd, 0.28)


# ===== 19. 삼각주와 섬: rice_field_a (16x16m 계단식 물 찬 논 + 벼 모종 + 수문·나무다리) =====
static func _rice_field_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 16x16m 논두렁(48) + 물판(12) + 벼띠 3줄(36) = 96 tris (<=200)
		k.paint(PADDY_GRASS, 0.88, 0.0, 0.08)
		k.box(Vector3(16.0, 0.42, 0.95), Vector3(0.0, 0.21, -7.52), 0.0)
		k.box(Vector3(16.0, 0.42, 0.95), Vector3(0.0, 0.21, 7.52), 0.0)
		k.box(Vector3(0.95, 0.42, 14.1), Vector3(-7.52, 0.21, 0.0), 0.0)
		k.box(Vector3(0.95, 0.42, 14.1), Vector3(7.52, 0.21, 0.0), 0.0)
		k.paint(PADDY_WATER, 0.16, 0.0, 0.0)
		k.box(Vector3(14.2, 0.26, 14.2), Vector3(0.0, 0.13, 0.0), 0.0)
		k.paint(RICE_SHOOT_B, 0.84, 0.0, 0.04)
		for rz: float in [-4.5, 0.0, 4.5]:
			k.box(Vector3(12.4, 0.36, 1.15), Vector3(0.0, 0.42, rz), 0.0)
		return

	if k.lod == 1:
		# 16x16m 바깥 논두렁 + 내부 2단 칸막이 논두렁 + 3단 물판 + 벼 이랑 18줄 + 나무다리 (~480 tris, <=25% of ~3,000)
		k.paint(PADDY_BUND, 0.94, 0.0, 0.12)
		k.box(Vector3(16.0, 0.30, 16.0), Vector3(0.0, 0.15, 0.0), 0.0)
		k.paint(PADDY_GRASS, 0.88, 0.0, 0.08)
		k.box(Vector3(16.0, 0.46, 0.92), Vector3(0.0, 0.25, -7.54), 0.0)
		k.box(Vector3(16.0, 0.56, 0.92), Vector3(0.0, 0.30, 7.54), 0.0)
		k.box(Vector3(0.92, 0.52, 14.2), Vector3(-7.54, 0.28, 0.0), 0.0)
		k.box(Vector3(0.92, 0.52, 14.2), Vector3(7.54, 0.28, 0.0), 0.0)
		k.box(Vector3(14.3, 0.48, 0.68), Vector3(0.0, 0.26, -2.35), 0.0)
		k.box(Vector3(14.3, 0.54, 0.68), Vector3(0.0, 0.29, 2.55), 0.0)
		# 3단 계단식 논 물판(앞쪽이 낮고 뒤쪽이 조금 높음)
		k.paint(PADDY_WATER, 0.16, 0.0, 0.0)
		k.box(Vector3(14.2, 0.08, 4.45), Vector3(0.0, 0.30, -4.92), 0.0)
		k.box(Vector3(14.2, 0.08, 4.30), Vector3(0.0, 0.36, 0.10), 0.0)
		k.box(Vector3(14.2, 0.08, 4.35), Vector3(0.0, 0.42, 5.05), 0.0)
		# 3개 논에 가지런히 심은 벼 줄기 이랑
		var zones: Array = [[-6.2, -3.5, 0.34], [-1.3, 1.5, 0.40], [3.6, 6.4, 0.46]]
		for zn: Array in zones:
			for ri: int in range(4):
				var z_row: float = lerpf(float(zn[0]), float(zn[1]), float(ri) / 3.0)
				k.paint(RICE_SHOOT_A if ri % 2 == 0 else RICE_SHOOT_B, 0.84, 0.0, 0.04)
				k.box(Vector3(12.6, 0.42, 0.28), Vector3(0.0, float(zn[2]) + 0.18, z_row), 0.0)
		k.paint(STILT_WOOD, 0.80, 0.0, 0.20)
		k.box(Vector3(1.15, 0.10, 1.85), Vector3(2.4, 0.56, -2.35), 0.0)
		return

	# LOD 0: 16x16m 정밀 계단식 물 찬 논(사다리꼴 논두렁 + 3단 물면 + 벼 모종 126포기 + 수문·물길·나무다리 + 원두막 지붕) ≈ 3,150 tris
	# 1) 바닥 흙 기반(지면 밀착, 틈 방지)
	k.paint(PADDY_BUND, 0.94, 0.0, 0.14)
	k.box(Vector3(16.0, 0.26, 16.0), Vector3(0.0, 0.13, 0.0), 0.0)
	# 2) 사다리꼴 경사 바깥 논두렁 4면(풀 덮인 윗면 + 젖은 흙 경사면)
	var bund_prof_x := [Vector2(-8.0, 0.0), Vector2(-7.05, 0.0), Vector2(-7.22, 0.56), Vector2(-7.82, 0.56)]
	var bund_prof_rx := [Vector2(7.05, 0.0), Vector2(8.0, 0.0), Vector2(7.82, 0.56), Vector2(7.22, 0.56)]
	k.paint(PADDY_GRASS, 0.88, 0.0, 0.08)
	k.extrude(bund_prof_x, -8.0, 8.0, 0.45)
	k.extrude(bund_prof_rx, -8.0, 8.0, 0.45)
	# 앞(-Z) · 뒤(+Z) 및 내부 계단식 논두렁 2줄
	for bz_spec: Array in [
		[-7.52, 0.48, 0.96, 16.0],
		[-2.35, 0.50, 0.72, 14.4],
		[2.55, 0.58, 0.72, 14.4],
		[7.52, 0.62, 0.96, 16.0],
	]:
		var bz: float = float(bz_spec[0])
		var bh: float = float(bz_spec[1])
		var bw: float = float(bz_spec[2])
		var bl: float = float(bz_spec[3])
		k.paint(PADDY_BUND, 0.94, 0.0, 0.12)
		k.box(Vector3(bl, bh * 0.72, bw), Vector3(0.0, bh * 0.36, bz), 0.0)
		k.paint(PADDY_GRASS, 0.88, 0.0, 0.08)
		k.box(Vector3(bl - 0.12, bh * 0.34, bw * 0.78), Vector3(0.0, bh * 0.84, bz), 0.0)
	# 3) 3단 계단식 맑은 물면(앞 y=0.30 → 중 y=0.38 → 뒤 y=0.46, rough=0.16 부드러운 수면 반사)
	k.paint(PADDY_WATER, 0.16, 0.0, 0.0)
	k.box(Vector3(14.3, 0.06, 4.48), Vector3(0.0, 0.30, -4.92), 0.0)
	k.box(Vector3(14.3, 0.06, 4.30), Vector3(0.0, 0.38, 0.10), 0.0)
	k.box(Vector3(14.3, 0.06, 4.35), Vector3(0.0, 0.46, 5.05), 0.0)
	# 4) 3단 논에 가지런한 격자로 심긴 108포기 푸른 벼 모종(각 포기 3가닥 뾰족 모종 = 21 tris → 108x21 = 2,268 tris)
	var paddy_zones: Array = [
		[-6.45, -3.35, 0.31, 4],
		[-1.45, 1.65, 0.39, 4],
		[3.55, 6.55, 0.47, 4],
	]
	for zi: int in range(paddy_zones.size()):
		var z0: float = float(paddy_zones[zi][0])
		var z1: float = float(paddy_zones[zi][1])
		var wy: float = float(paddy_zones[zi][2])
		var rows: int = int(paddy_zones[zi][3])
		for ri: int in range(rows):
			var pz: float = lerpf(z0, z1, float(ri) / float(rows - 1))
			for ci: int in range(9):
				var px: float = lerpf(-6.15, 6.15, float(ci) / 8.0)
				# 다리/수문 바로 아래 모종만 비워 둔다
				if zi == 1 and ci == 6 and ri == 0:
					continue
				var sd: int = 1800 + zi * 73 + ri * 19 + ci * 7
				var jx: float = float((sd * 37) % 100 - 50) * 0.0025
				var jz: float = float((sd * 53) % 100 - 50) * 0.0025
				var h_t: float = 0.56 + float((sd * 29) % 100) * 0.0024
				k.paint(RICE_SHOOT_B if (ri + ci) % 2 == 0 else RICE_SHOOT_A, 0.84, 0.0, 0.04)
				for b_i: int in range(3):
					var ba: float = float(b_i) * TAU / 3.0 + float(sd % 7) * 0.4
					var base_p := Vector3(px + jx, wy - 0.02, pz + jz)
					var tip_p: Vector3 = base_p + Vector3(cos(ba) * 0.24, h_t, sin(ba) * 0.24)
					_lod2_column(k, base_p, tip_p, 0.075, 0.014)
	# 5) 내부 논두렁 물꼬 수문 2개(물 떨어지는 하얀 물줄기 + 나무 물막이 판자)
	for sl: Array in [[-3.2, -2.35, 0.38], [3.4, 2.55, 0.46]]:
		var sx: float = float(sl[0])
		var sz: float = float(sl[1])
		var sy: float = float(sl[2])
		k.paint(STILT_WOOD, 0.80, 0.0, 0.22)
		k.box(Vector3(0.10, 0.62, 0.86), Vector3(sx - 0.34, sy + 0.14, sz), 0.0)
		k.box(Vector3(0.10, 0.62, 0.86), Vector3(sx + 0.34, sy + 0.14, sz), 0.0)
		k.box(Vector3(0.68, 0.14, 0.08), Vector3(sx, sy + 0.38, sz), 0.0)
		k.paint(WATERFALL_FOAM, 0.22, 0.0, 0.0)
		k.box(Vector3(0.52, 0.08, 0.92), Vector3(sx, sy + 0.02, sz - 0.06), 0.0)
	# 6) 논두렁 건너는 작은 나무 널다리 + 모서리 돌무더기 & 대나무 허수아비/표지말뚝
	k.paint(STILT_WOOD, 0.80, 0.0, 0.22)
	for pi: int in range(6):
		k.box(Vector3(1.18, 0.07, 0.24), Vector3(2.45, 0.58, -2.98 + float(pi) * 0.27), 0.0)
	k.box(Vector3(0.10, 0.09, 1.75), Vector3(1.98, 0.50, -2.30), 0.0)
	k.box(Vector3(0.10, 0.09, 1.75), Vector3(2.92, 0.50, -2.30), 0.0)
	# 모서리 작은 원두막형 짚 그늘막(논일 쉼터, 2.2x2.2m)
	var hx: float = -6.25
	var hz: float = 6.25
	k.paint(BAMBOO_GOLD, 0.84, 0.0, 0.10)
	for ox: float in [-0.85, 0.85]:
		for oz: float in [-0.85, 0.85]:
			k.cyl(0.06, 2.05, Vector3(hx + ox, 1.48, hz + oz), "y", 5)
	k.paint(STILT_WOOD, 0.80, 0.0, 0.18)
	k.box(Vector3(1.85, 0.12, 1.85), Vector3(hx, 0.92, hz), 0.0)
	k.paint(THATCH_MID, 0.94, 0.0, 0.08)
	k.cone(1.58, 0.08, 1.05, Vector3(hx, 2.95, hz), "y", 6)
	# 모서리 논두렁 둑 돌 3개
	k.paint(GRANITE_A, 0.94, 0.0, 0.12)
	_rock_chunk(k, Vector3(6.65, 0.42, -6.95), Vector3(0.55, 0.32, 0.46), 3, 6, 1890, 0.20, 0.0, 0.42, Vector3.ZERO, 0.35)
	_rock_chunk(k, Vector3(7.15, 0.38, -6.35), Vector3(0.42, 0.26, 0.38), 3, 6, 1891, 0.20, 0.0, 0.42, Vector3.ZERO, 0.35)


# ===== 20. 삼각주와 섬: banana_a (넓은 잎과 바나나 송이 열대 바나나나무, 높이 ~4.8m) =====
static func _banana_a(k: MeshKit) -> void:
	var pal: Array = [BANANA_LEAF_DARK, BANANA_LEAF_MID, BANANA_LEAF_LIT]
	if k.lod == 2:
		# 3각 굵은 녹색 가짜줄기(6) + 넓고 방사형 4각 잎 수관(16) = 22 tris
		k.paint(BANANA_STEM, 0.86, 0.0, 0.12)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 2.8, 0.0)], [0.34, 0.18], 3, 0.20, 0.0, 1901, false, false)
		k.paint(BANANA_LEAF_LIT, 0.82, 0.0, 0.06)
		_blob(k, Vector3(0.0, 3.35, 0.0), Vector3(2.85, 1.35, 2.85), 2, 4, 0.14, 1902, 1.15, Vector3.ZERO, 0.28)
		return

	if k.lod == 1:
		# 주 줄기(24) + 새끼 줄기(16) + 7장 넓은 3D 바나나 잎(7x18=126) + 바나나 송이(16) = 182 tris (<=200)
		k.paint(BANANA_STEM, 0.86, 0.0, 0.12)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.04, 1.4, 0.02), Vector3(0.08, 2.75, 0.05)], [0.32, 0.24, 0.16], 5, 0.25, 0.0, 1905, false, false)
		_taper_tube(k, [Vector3(0.45, 0, -0.35), Vector3(0.65, 1.35, -0.52)], [0.18, 0.11], 4, 0.20, 0.0, 1906, false, false)
		for i: int in range(7):
			var yaw: float = float(i) * TAU / 7.0 + 0.3
			var high: bool = i % 2 == 0
			k.paint(BANANA_LEAF_LIT if high else BANANA_LEAF_MID, 0.82, 0.0, 0.06)
			_palm_frond(k, Vector3(0.08, 2.68 if high else 2.48, 0.05), yaw, 0.92 if high else 0.56, 2.55 if high else 2.85, 1.15, 1.75 if high else 2.15, 3, 3, 1910 + i, 0.06)
		k.paint(BANANA_FRUIT, 0.65, 0.0, 0.04)
		_blob(k, Vector3(-0.38, 2.18, -0.25), Vector3(0.24, 0.36, 0.24), 2, 4, 0.10, 1920, 1.1)
		return

	# LOD 0: 굵은 주 줄기 + 새끼 줄기 2개(~200) + 12장 넓고 매끄러운 열대 바나나 잎(~1,080) + 늘어진 바나나 송이·보라 꽃봉오리(~180) ≈ 1,460 tris
	k.paint(BANANA_STEM, 0.86, 0.0, 0.14)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.03, 0.9, 0.02),
		Vector3(0.06, 1.9, 0.04), Vector3(0.08, 2.80, 0.05),
	], [0.34, 0.27, 0.22, 0.16], 8, 0.35, 0.04, 1930, true, true)
	# 밑동 새끼 바나나 줄기 2개
	_taper_tube(k, [Vector3(0.46, 0.0, -0.36), Vector3(0.62, 0.85, -0.48), Vector3(0.74, 1.55, -0.58)], [0.20, 0.15, 0.10], 6, 0.25, 0.0, 1931, true, true)
	_taper_tube(k, [Vector3(-0.42, 0.0, 0.42), Vector3(-0.56, 0.72, 0.56), Vector3(-0.68, 1.28, 0.68)], [0.17, 0.13, 0.09], 6, 0.25, 0.0, 1932, true, true)
	# 주 줄기 9장 넓고 매끄러운 부채꼴 바나나 잎(serrate_amp=0.05로 톱니 없이 매끈한 열대 넓은잎!)
	for i: int in range(3):
		var yaw: float = float(i) * TAU / 3.0 + 0.15
		k.paint(pal[0], 0.84, 0.0, 0.08)
		_palm_frond(k, Vector3(0.08, 2.46, 0.05), yaw, 0.42, 2.95, 1.22, 2.45, 7, 6, 1940 + i * 7, 0.06)
	for i: int in range(4):
		var yaw: float = float(i) * PI * 0.5 + 0.55
		k.paint(pal[1], 0.82, 0.0, 0.06)
		_palm_frond(k, Vector3(0.08, 2.66, 0.05), yaw, 0.78, 2.85, 1.18, 2.00, 7, 6, 1950 + i * 9, 0.05)
	for i: int in range(3):
		var yaw: float = float(i) * TAU / 3.0 + 1.05
		k.paint(pal[2], 0.80, 0.0, 0.05)
		_palm_frond(k, Vector3(0.08, 2.82, 0.05), yaw, 1.14, 2.25, 0.96, 1.22, 6, 6, 1960 + i * 11, 0.05)
	# 새끼 줄기 잎 3장
	for si: int in range(2):
		var yaw: float = 0.4 + float(si) * 2.2
		k.paint(pal[2], 0.81, 0.0, 0.05)
		_palm_frond(k, Vector3(0.74, 1.52, -0.58), yaw, 0.82, 1.65, 0.78, 1.15, 5, 4, 1970 + si, 0.05)
	k.paint(pal[1], 0.82, 0.0, 0.05)
	_palm_frond(k, Vector3(-0.68, 1.26, 0.68), 2.5, 0.78, 1.45, 0.72, 1.05, 5, 4, 1975, 0.05)
	# 늘어진 열매 줄기 + 층층이 달린 초록·연노랑 바나나 송이 + 끝의 자주빛 바나나 꽃봉오리
	k.paint(BANANA_STEM, 0.86, 0.0, 0.10)
	_taper_tube(k, [Vector3(-0.02, 2.58, -0.04), Vector3(-0.38, 2.38, -0.26), Vector3(-0.46, 1.58, -0.34)], [0.05, 0.045, 0.035], 5, 0.0, 0.0, 1980, false, true)
	k.paint(BANANA_FRUIT, 0.50, 0.0, 0.04)
	for bi: int in range(3):
		var by: float = 2.26 - float(bi) * 0.22
		_blob(k, Vector3(-0.43, by, -0.31), Vector3(0.24 - float(bi) * 0.03, 0.12, 0.24 - float(bi) * 0.03), 3, 6, 0.16, 1982 + bi, 1.0)
	k.paint(BANANA_FLOWER, 0.50, 0.0, 0.04)
	_blob(k, Vector3(-0.46, 1.54, -0.34), Vector3(0.11, 0.20, 0.11), 3, 5, 0.08, 1988, 1.1)


# ===== 21. 삼각주와 섬: stilt_house_a (물가 기둥 집 + 2단 초가 지붕 + 베란다 + 카누, 9.6x9.2m, 높이 ~7.4m) =====
static func _stilt_house_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 기둥 4개(24) + 마루(12) + 몸체(12) + 초가지붕(24) + 창 4면(48) = ~120 tris (<=200)
		k.paint(STILT_WOOD, 0.84, 0.0, 0.28)
		for px: float in [-2.6, 2.6]:
			for pz: float in [-3.2, 2.8]:
				k.cyl(0.18, 2.25, Vector3(px, 1.12, pz), "y", 4)
		k.box(Vector3(6.4, 0.24, 7.2), Vector3(0.0, 2.28, -0.2), 0.0)
		k.paint(BAMBOO_WALL, 0.82, 0.0, 0.18)
		k.box(Vector3(5.6, 2.55, 5.0), Vector3(0.0, 3.65, 0.65), 0.0)
		_gable_roof(k, 0.0, 4.55, 7.35, -3.95, 3.85, 4.15, 0.34, THATCH_MID, 0.94, 0.08)
		k.lit_glass()
		k.box(Vector3(1.1, 0.95, 0.10), Vector3(-1.35, 3.75, -1.86), 0.0)
		k.box(Vector3(0.10, 0.95, 1.2), Vector3(-2.82, 3.75, 0.65), 0.0)
		k.box(Vector3(0.10, 0.95, 1.2), Vector3(2.82, 3.75, 0.65), 0.0)
		k.box(Vector3(1.2, 0.95, 0.10), Vector3(0.0, 3.75, 3.16), 0.0)
		return

	if k.lod == 1:
		# 기둥 9개 + 마루 + 몸체 + 박공벽 + 2단 초가지붕 + 사다리 + 4면 창 (~520 tris, <=25% of ~3,200)
		k.paint(STILT_WOOD, 0.84, 0.0, 0.28)
		for px: float in [-2.8, 0.0, 2.8]:
			for pz: float in [-3.4, -0.3, 2.8]:
				k.cyl(0.16, 2.30, Vector3(px, 1.15, pz), "y", 5)
		k.box(Vector3(6.6, 0.26, 7.4), Vector3(0.0, 2.32, -0.30), 0.0)
		k.paint(BAMBOO_WALL, 0.82, 0.0, 0.18)
		k.box(Vector3(5.6, 2.65, 5.0), Vector3(0.0, 3.72, 0.65), 0.0)
		k.extrude([Vector2(-2.8, 5.0), Vector2(2.8, 5.0), Vector2(0.0, 7.15)], -1.85, 3.15, 0.35)
		_gable_roof(k, 0.0, 4.45, 7.35, -4.15, 3.95, 4.25, 0.34, THATCH_MID, 0.94, 0.08)
		_gable_roof(k, 0.0, 3.65, 4.75, -4.25, -1.75, 3.65, 0.24, THATCH_DARK, 0.94, 0.10)
		# 앞쪽 나무 사다리
		k.paint(STILT_WOOD, 0.82, 0.0, 0.22)
		k.box(Vector3(1.25, 0.12, 2.6), Vector3(0.0, 1.15, -4.55), 0.0)
		_recessed_win(k, Vector3(-1.35, 3.72, -1.85), 1.05, 0.95, "front", STILT_WOOD, 0.18, false)
		_recessed_win(k, Vector3(1.35, 3.72, -1.85), 1.05, 0.95, "front", STILT_WOOD, 0.18, false)
		_recessed_win(k, Vector3(-2.80, 3.72, 0.65), 1.35, 0.95, "left", STILT_WOOD, 0.18, false)
		_recessed_win(k, Vector3(2.80, 3.72, 0.65), 1.35, 0.95, "right", STILT_WOOD, 0.18, false)
		_recessed_win(k, Vector3(0.0, 3.72, 3.15), 1.35, 0.95, "back", STILT_WOOD, 0.18, false)
		return

	# LOD 0: 9개 수중 기둥·주춧돌·X가새 + 높은 마루·베란다·난간·계단 + 4면 대나무 벽·창·덧문 차양 + 2단 초가지붕 + 매어 둔 통나무배 + 등불 (~3,450 tris)
	# 1) 9개 묵직한 나무 기둥 + 바닥 돌 주춧돌 + 하부 가로보 & 대각선 가새
	for px: float in [-2.85, 0.0, 2.85]:
		for pz: float in [-3.45, -0.35, 2.85]:
			k.paint(GRANITE_B, 0.94, 0.0, 0.20)
			k.cyl(0.28, 0.26, Vector3(px, 0.13, pz), "y", 6)
			k.paint(STILT_WOOD, 0.84, 0.0, 0.32)
			k.cyl(0.16, 2.30, Vector3(px, 1.15, pz), "y", 7)
	# 기둥 사이 가로보 & X자 버팀목
	k.paint(STILT_WOOD, 0.84, 0.0, 0.28)
	for pz: float in [-3.45, -0.35, 2.85]:
		k.box(Vector3(6.2, 0.18, 0.18), Vector3(0.0, 2.12, pz), 0.0)
	for px: float in [-2.85, 0.0, 2.85]:
		k.box(Vector3(0.18, 0.18, 6.75), Vector3(px, 2.02, -0.30), 0.0)
	# 좌우 대각선 가새(기둥 집의 구조적 신뢰감)
	for side_x: float in [-2.85, 2.85]:
		_taper_tube(k, [Vector3(side_x, 0.35, -3.35), Vector3(side_x, 2.05, -0.45)], [0.065, 0.065], 4, 0.0, 0.0, 2001, false, false)
		_taper_tube(k, [Vector3(side_x, 0.35, 2.75), Vector3(side_x, 2.05, -0.25)], [0.065, 0.065], 4, 0.0, 0.0, 2002, false, false)
	# 2) 높은 마루 데크(널빤지 질감) + 앞쪽 베란다 기둥 & 대나무 난간
	k.paint(STILT_WOOD, 0.80, 0.0, 0.22)
	k.box(Vector3(6.85, 0.16, 7.65), Vector3(0.0, 2.32, -0.30), 0.02)
	# 앞쪽 베란다 기둥 4개(차양 지붕 아래에 딱 맞게 끝남) + 가로 난간 & 세로 대나무 살
	for vx: float in [-3.15, -1.05, 1.05, 3.15]:
		k.paint(STILT_WOOD, 0.82, 0.0, 0.22)
		k.cyl(0.11, 2.02, Vector3(vx, 3.36, -3.85), "y", 6)
	for side_x: float in [-2.10, 2.10]:
		k.paint(BAMBOO_GOLD, 0.84, 0.0, 0.12)
		k.box(Vector3(2.10, 0.08, 0.08), Vector3(side_x, 3.22, -3.85), 0.0)
		k.box(Vector3(2.10, 0.07, 0.07), Vector3(side_x, 2.72, -3.85), 0.0)
		for bal: int in range(4):
			var bx: float = side_x - 0.78 + float(bal) * 0.52
			k.cyl(0.032, 0.82, Vector3(bx, 2.80, -3.85), "y", 4)
	# 좌우 베란다 옆 난간
	for sx: float in [-3.15, 3.15]:
		k.paint(BAMBOO_GOLD, 0.84, 0.0, 0.12)
		k.box(Vector3(0.08, 0.08, 2.15), Vector3(sx, 3.22, -2.80), 0.0)
		k.box(Vector3(0.07, 0.07, 2.15), Vector3(sx, 2.72, -2.80), 0.0)
	# 전면 지면(y=0)으로 이어지는 경사 나무 계단(양쪽 측판 + 8개 디딤판)
	k.paint(STILT_WOOD, 0.82, 0.0, 0.24)
	for lx: float in [-0.62, 0.62]:
		_taper_tube(k, [Vector3(lx, 2.34, -3.95), Vector3(lx, 0.06, -5.55)], [0.07, 0.07], 4, 0.0, 0.0, 2005, true, true)
	for st: int in range(7):
		var frac: float = float(st + 1) / 8.0
		var sy: float = lerpf(2.30, 0.10, frac)
		var sz: float = lerpf(-3.98, -5.50, frac)
		k.box(Vector3(1.22, 0.07, 0.24), Vector3(0.0, sy, sz), 0.0)
	# 3) 대나무·목재 본체 벽 + 기둥 프레임 + 앞뒤 박공벽
	k.paint(BAMBOO_WALL, 0.82, 0.0, 0.18)
	k.box(Vector3(5.65, 2.68, 5.10), Vector3(0.0, 3.74, 0.65), 0.0)
	k.extrude([Vector2(-2.82, 5.05), Vector2(2.82, 5.05), Vector2(0.0, 7.15)], -1.90, 3.20, 0.35)
	# 네 모서리·벽 중간 목조 기둥 장식
	k.paint(STILT_WOOD, 0.82, 0.0, 0.22)
	for cx: float in [-2.85, 2.85]:
		for cz: float in [-1.92, 0.65, 3.22]:
			k.box(Vector3(0.18, 2.74, 0.18), Vector3(cx, 3.76, cz), 0.0)
	# 4) 2단 열대 초가지붕(가파른 주 지붕 + 베란다 차양 지붕 + 엇갈린 용마루 대나무 장식)
	_gable_roof(k, 0.0, 4.48, 7.22, -2.55, 3.98, 4.28, 0.22, THATCH_DARK, 0.94, 0.10)
	_gable_roof(k, 0.0, 4.68, 7.42, -2.62, 4.06, 4.36, 0.28, THATCH_MID, 0.94, 0.08)
	# 용마루 볏짚 덮개 + 앞뒤 교차 대나무 장식
	k.paint(THATCH_LIT, 0.94, 0.0, 0.06)
	k.cyl(0.20, 6.85, Vector3(0.0, 7.62, 0.72), "z", 6)
	k.paint(STILT_WOOD, 0.82, 0.0, 0.20)
	for gz: float in [-2.58, 4.02]:
		_taper_tube(k, [Vector3(-0.62, 7.28, gz), Vector3(0.38, 8.08, gz)], [0.06, 0.04], 4, 0.0, 0.0, 2010, true, true)
		_taper_tube(k, [Vector3(0.62, 7.28, gz), Vector3(-0.38, 8.08, gz)], [0.06, 0.04], 4, 0.0, 0.0, 2011, true, true)
	# 앞쪽 베란다 낮은 경사 차양 초가지붕(기둥 위를 깔끔하게 덮고 전면 창·등불이 보이게 여유 확보)
	var porch_prof: Array = [
		Vector2(-3.55, 4.62), Vector2(3.55, 4.62),
		Vector2(3.55, 4.86), Vector2(-3.55, 4.86),
	]
	k.paint(THATCH_MID, 0.94, 0.0, 0.08)
	k.extrude(porch_prof, -4.35, -1.85, 0.35, [
		[-4.35, 1.0, 1.0, -0.32],
		[-1.85, 1.0, 1.0, 0.28],
	])
	# 5) 문·4면 깊은 창(lit_glass) + 위로 받쳐 올린 열대 나무 차양 덧문 + 베란다 등불
	k.paint(STILT_WOOD, 0.82, 0.0, 0.20)
	k.box(Vector3(1.18, 2.08, 0.20), Vector3(0.0, 3.44, -1.90), 0.0)
	k.paint(LOG_WARM, 0.80, 0.0, 0.18)
	k.box(Vector3(0.96, 1.92, 0.12), Vector3(0.0, 3.42, -1.94), 0.0)
	_recessed_win(k, Vector3(-1.58, 3.76, -1.92), 1.02, 0.96, "front", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(1.58, 3.76, -1.92), 1.02, 0.96, "front", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(-2.85, 3.76, -0.25), 1.05, 0.96, "left", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(-2.85, 3.76, 1.75), 1.05, 0.96, "left", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(2.85, 3.76, -0.25), 1.05, 0.96, "right", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(2.85, 3.76, 1.75), 1.05, 0.96, "right", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(-1.05, 3.76, 3.22), 1.08, 0.96, "back", STILT_WOOD, 0.20, true)
	_recessed_win(k, Vector3(1.05, 3.76, 3.22), 1.08, 0.96, "back", STILT_WOOD, 0.20, true)
	# 좌우 창문 위로 비스듬히 받쳐 올린 열대 나무 덧문 차양
	k.paint(THATCH_DARK, 0.84, 0.0, 0.16)
	for wz: float in [-0.25, 1.75]:
		k.at(Vector3(-3.26, 4.18, wz), Vector3(0.0, 0.0, -0.58))
		k.box(Vector3(0.76, 0.06, 1.12), Vector3.ZERO, 0.0)
		k.at(Vector3(3.26, 4.18, wz), Vector3(0.0, 0.0, 0.58))
		k.box(Vector3(0.76, 0.06, 1.12), Vector3.ZERO, 0.0)
	k.home()
	# 베란다 어구 통발 바구니 2개 + 현관 양쪽 등불
	k.paint(THATCH_LIT, 0.90, 0.0, 0.10)
	k.lathe([[0.0, 0.22], [0.22, 0.30], [0.46, 0.24], [0.56, 0.18]], Vector3(-2.35, 2.40, -2.65), "y", 8, 0.7)
	k.lathe([[0.0, 0.18], [0.18, 0.24], [0.38, 0.20], [0.46, 0.15]], Vector3(-2.72, 2.40, -2.25), "y", 8, 0.7)
	_lantern(k, Vector3(-1.05, 4.02, -3.96), 1.15)
	_lantern(k, Vector3(1.05, 4.02, -3.96), 1.15)
	# 6) 기둥 옆(y=0 물가)에 매어 둔 작은 통나무 카누(볼록 5각 선체 단면으로 오목 끝면 뒤집힘 0 보장!)
	var boat_prof: Array = [
		Vector2(-0.46, 0.40), Vector2(-0.34, 0.05), Vector2(0.0, 0.0),
		Vector2(0.34, 0.05), Vector2(0.46, 0.40),
	]
	k.paint(LOG_WARM, 0.80, 0.0, 0.26)
	k.at(Vector3(3.95, 0.02, -0.35), Vector3(0.0, 0.14, 0.0))
	k.extrude(boat_prof, -1.95, 1.95, 0.45, [
		[-1.95, 0.12, 0.42, 0.28],
		[-1.35, 0.78, 0.90, 0.04],
		[0.0, 1.0, 1.0, 0.0],
		[1.35, 0.78, 0.90, 0.04],
		[1.95, 0.12, 0.42, 0.28],
	])
	# 배 안쪽 어두운 바닥 음영 + 좌우 뱃전 난간 테두리 + 노 젓는 의자 2개
	k.paint(LOG_DARK, 0.84, 0.0, 0.28)
	k.box(Vector3(0.68, 0.04, 2.35), Vector3(0.0, 0.40, 0.0), 0.0)
	k.paint(LOG_WARM, 0.80, 0.0, 0.20)
	k.box(Vector3(0.07, 0.10, 2.55), Vector3(-0.38, 0.44, 0.0), 0.0)
	k.box(Vector3(0.07, 0.10, 2.55), Vector3(0.38, 0.44, 0.0), 0.0)
	k.paint(LOG_DARK, 0.82, 0.0, 0.20)
	k.box(Vector3(0.74, 0.06, 0.24), Vector3(0.0, 0.46, -0.55), 0.0)
	k.box(Vector3(0.74, 0.06, 0.24), Vector3(0.0, 0.46, 0.55), 0.0)
	k.home()


# ===== 22. 산: alpine_fir_a (높고 날렵한 고산 전나무 첨탑, 높이 ~16.8m) =====
static func _alpine_fir_a(k: MeshKit) -> void:
	var pal: Array = [ALPINE_DARK, ALPINE_MID, ALPINE_LIT]
	if k.lod == 2:
		# 3각 줄기(6) + 좁고 뾰족한 3단 4각뿔(18) = 24 tris
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.2, 0.0)], [0.38, 0.18], 3, 0.25, 0.0, 2101, false, false)
		k.paint(ALPINE_DARK, 0.88, 0.0, 0.08)
		_lod2_pyramid(k, Vector3(0.0, 2.4, 0.0), 2.15, 6.2, 0.0)
		k.paint(ALPINE_MID, 0.88, 0.0, 0.08)
		_lod2_pyramid(k, Vector3(0.0, 6.6, 0.0), 1.65, 5.8, 0.45)
		k.paint(ALPINE_LIT, 0.86, 0.0, 0.06)
		_lod2_pyramid(k, Vector3(0.0, 10.6, 0.0), 1.15, 6.2, 0.90)
		return

	if k.lod == 1:
		# 4각 줄기(16) + 7단 좁고 뾰족한 고산 침엽(7x24=168) = 184 tris (<=200)
		k.paint(BARK_ARCTIC, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0, 5.5, 0), Vector3(0, 13.8, 0)], [0.40, 0.22, 0.06], 4, 0.38, 0.0, 2105, false, false)
		for idx: int in range(7):
			var t: float = float(idx) / 6.0
			var y: float = lerpf(2.6, 13.4, t)
			var r: float = lerpf(2.25, 0.52, pow(t, 0.92))
			var h: float = lerpf(3.1, 3.3, t)
			var ci: int = 0 if idx < 2 else (1 if idx < 5 else 2)
			k.paint(pal[ci], 0.88, 0.0, 0.08)
			_conifer_whorl(k, Vector3(0, y, 0), r, h, 5, lerpf(0.68, 0.14, t), 6, 2110 + idx * 7, Vector3(0, float(idx) * 1.1, 0), 0)
		return

	# LOD 0: 뿌리 플레어 곧은 고산 줄기 + 아랫 마른 가지 3개 + 13단 좁고 빽빽한 전나무 층 + 날카로운 침엽 첨탑 (~1,780 tris)
	k.paint(BARK_ARCTIC, 0.94, 0.0, 0.36)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.02, 1.8, 0.0),
		Vector3(0.03, 5.8, -0.02), Vector3(0.01, 10.8, 0.0), Vector3(0.0, 15.2, 0.0),
	], [0.42, 0.29, 0.21, 0.12, 0.035], 6, 0.52, 0.05, 2120, true, true)
	for sb: Array in [
		[Vector3(0.02, 1.65, 0.0), Vector3(0.75, 1.38, 0.42), 0.06],
		[Vector3(0.02, 2.05, 0.0), Vector3(-0.68, 1.80, -0.45), 0.055],
		[Vector3(0.02, 2.38, 0.0), Vector3(0.18, 2.12, -0.72), 0.05],
	]:
		_taper_tube(k, [sb[0], sb[1]], [float(sb[2]), 0.018], 4, 0.0, 0.0, int((sb[0] as Vector3).y * 10.0), false, true)
	# 13단 매우 좁고 날렵한 고산 전나무(폭 ~4.4m, 높이 ~16.8m)
	for idx: int in range(13):
		var t: float = float(idx) / 12.0
		var y: float = lerpf(2.55, 14.8, t)
		var r: float = lerpf(2.28, 0.38, pow(t, 0.88)) * (0.93 + 0.14 * sin(float(idx) * 2.3))
		var h: float = lerpf(1.95, 1.55, t)
		var lobes: int = 6 if idx < 7 else 5
		var droop: float = lerpf(0.76, 0.14, t)
		var ci: int = 0 if idx < 4 else (1 if idx < 9 else 2)
		var sd: int = 2130 + idx * 19
		var tilt := Vector3(sin(float(idx) * 1.6) * 0.04, float(idx) * 2.39996, cos(float(idx) * 1.3) * 0.04)
		k.paint(_tint(pal[ci], 0.90 + float((sd * 37) % 100) * 0.0022, 0.0), 0.88, 0.0, 0.08)
		_conifer_whorl(k, Vector3(0, y, 0), r, h, lobes, droop, 14, sd, tilt, 2)
	k.paint(ALPINE_LIT, 0.86, 0.0, 0.06)
	_conifer_whorl(k, Vector3(0, 15.1, 0), 0.32, 1.75, 5, 0.06, 8, 2190, Vector3.ZERO, 1)


# ===== 23. 산: boulder_a (금 간 거대 화강암 바위 무더기와 이끼, 높이 ~4.3m, 폭 ~5.8m) =====
static func _boulder_a(k: MeshKit) -> void:
	if k.lod == 2:
		k.paint(GRANITE_A, 0.94, 0.0, 0.16)
		_rock_chunk(k, Vector3(-0.45, 0.55, 0.12), Vector3(2.35, 3.65, 1.95), 3, 5, 2201, 0.24, 0.06, 0.34, Vector3(0.06, 0.2, -0.08))
		k.paint(GRANITE_B, 0.94, 0.0, 0.18)
		_rock_chunk(k, Vector3(1.75, 0.35, -0.55), Vector3(1.45, 2.05, 1.25), 3, 5, 2202, 0.24, 0.06, 0.34, Vector3(-0.08, 1.1, 0.10))
		return

	if k.lod == 1:
		# 주 거석(112) + 부 거석(70) + 깨진 돌 2개(56) = 238 tris (<=25% of ~1,240)
		k.paint(GRANITE_A, 0.94, 0.0, 0.16)
		_rock_chunk(k, Vector3(-0.48, 1.05, 0.15), Vector3(2.25, 3.15, 1.88), 6, 9, 2205, 0.26, 0.08, 0.32, Vector3(0.06, 0.25, -0.10))
		k.paint(GRANITE_B, 0.94, 0.0, 0.18)
		_rock_chunk(k, Vector3(1.75, 0.68, -0.52), Vector3(1.45, 1.82, 1.28), 5, 7, 2206, 0.26, 0.06, 0.34, Vector3(-0.08, 1.15, 0.10))
		k.paint(GRANITE_C, 0.94, 0.0, 0.14)
		_rock_chunk(k, Vector3(-1.55, 0.42, -1.35), Vector3(1.12, 1.18, 0.96), 4, 6, 2207, 0.24, 0.04, 0.34)
		k.paint(MOSS_MTN_LIT, 0.88, 0.0, 0.06)
		_blob(k, Vector3(-0.55, 3.85, 0.18), Vector3(0.85, 0.22, 0.72), 2, 5, 0.16, 2208, 1.1, Vector3.ZERO, 0.45)
		return

	# LOD 0: 웅장한 절리면 화강암 거석 + 기대선 부 바위 + 5개 산악 너덜 돌 + 고산 이끼 4개 (~1,240 tris)
	k.paint(GRANITE_A, 0.94, 0.0, 0.16)
	_rock_chunk(k, Vector3(-0.48, 1.12, 0.15), Vector3(2.28, 3.22, 1.92), 10, 14, 2210, 0.26, 0.08, 0.32, Vector3(0.06, 0.25, -0.10))
	k.paint(GRANITE_B, 0.94, 0.0, 0.18)
	_rock_chunk(k, Vector3(1.78, 0.72, -0.52), Vector3(1.48, 1.88, 1.32), 8, 12, 2211, 0.26, 0.08, 0.34, Vector3(-0.08, 1.2, 0.12))
	k.paint(GRANITE_C, 0.94, 0.0, 0.14)
	_rock_chunk(k, Vector3(-1.58, 0.48, -1.35), Vector3(1.18, 1.28, 1.02), 7, 10, 2212, 0.25, 0.06, 0.34, Vector3(0.08, 2.2, 0.06))
	for sc: Array in [
		[Vector3(0.68, 0.36, 1.85), Vector3(0.95, 0.76, 0.82), GRANITE_C, 2213],
		[Vector3(-2.25, 0.30, 1.05), Vector3(0.84, 0.64, 0.74), GRANITE_B, 2214],
		[Vector3(2.45, 0.26, 0.88), Vector3(0.76, 0.56, 0.66), GRANITE_A, 2215],
		[Vector3(0.35, 0.24, -1.95), Vector3(0.80, 0.52, 0.70), GRANITE_B, 2216],
		[Vector3(-0.85, 0.20, 2.22), Vector3(0.58, 0.38, 0.52), GRANITE_C, 2217],
	]:
		k.paint(sc[2], 0.94, 0.0, 0.16)
		_rock_chunk(k, sc[0], sc[1], 5, 8, int(sc[3]), 0.24, 0.05, 0.36)
	for mp: Array in [
		[Vector3(-0.56, 3.92, 0.16), Vector3(0.88, 0.22, 0.74), MOSS_MTN_LIT, 2220],
		[Vector3(1.62, 2.38, -0.46), Vector3(0.62, 0.18, 0.54), MOSS_MTN_DARK, 2221],
		[Vector3(-1.48, 1.56, -1.28), Vector3(0.52, 0.15, 0.46), MOSS_MTN_LIT, 2222],
		[Vector3(0.55, 0.98, 1.72), Vector3(0.42, 0.13, 0.38), MOSS_MTN_DARK, 2223],
	]:
		k.paint(mp[2], 0.88, 0.0, 0.06)
		_blob(k, mp[0], mp[1], 3, 7, 0.18, int(mp[3]), 1.15, Vector3(0.08, float(int(mp[3]) % 5), -0.06), 0.45)


# ===== 24. 산: waterfall_a (높이 12m 절벽 바위와 폭포 물줄기 + 물보라 + 웅덩이) =====
# 곡선으로 떨어지는 3D 입체 폭포 물줄기 리본(닫힌 단면).
static func _water_ribbon(k: MeshKit, pts: Array, widths: Array, thick: float, seg_sides: int = 4) -> void:
	var n_pts: int = pts.size()
	var rings: Array = []
	for i: int in range(n_pts):
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(n_pts - 1, i + 1)]
		var tang: Vector3 = (b - a).normalized()
		var side_v := Vector3.RIGHT
		var nrm_v: Vector3 = side_v.cross(tang).normalized()
		var hw: float = float(widths[i]) * 0.5
		var ht: float = thick * 0.5
		var p: Vector3 = pts[i]
		var ring: Array = []
		if seg_sides == 6:
			ring = [
				p - side_v * hw,
				p - side_v * (hw * 0.45) + nrm_v * (ht * 1.15),
				p + side_v * (hw * 0.45) + nrm_v * (ht * 1.15),
				p + side_v * hw,
				p + side_v * (hw * 0.45) - nrm_v * ht,
				p - side_v * (hw * 0.45) - nrm_v * ht,
			]
		else:
			ring = [
				p - side_v * hw,
				p + nrm_v * ht,
				p + side_v * hw,
				p - nrm_v * ht,
			]
		rings.append(ring)
	k.loft(rings, true, true, true, 0.95)


static func _waterfall_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 좌우 12m 절벽(72) + 폭포 물줄기(24) + 물보라·웅덩이(36) = ~132 tris (<=200)
		k.paint(GRANITE_B, 0.94, 0.0, 0.16)
		_strata_rock(k, Vector3(-2.85, 0.0, 1.35), 2.85, 2.55, 12.0, 3, 6, 2301, 0.2, 0.52)
		_strata_rock(k, Vector3(2.85, 0.0, 1.25), 2.75, 2.45, 11.4, 3, 6, 2302, 1.3, 0.52)
		_strata_rock(k, Vector3(0.0, 0.0, 2.55), 2.45, 1.95, 10.6, 2, 6, 2303, 0.6, 0.72)
		k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
		_water_ribbon(k, [Vector3(0.0, 10.4, 1.2), Vector3(0.0, 5.4, -0.35), Vector3(0.0, 0.15, -1.55)], [1.8, 2.4, 2.9], 0.35, 4)
		k.paint(WATERFALL_FOAM, 0.88, 0.0, 0.0)
		_blob(k, Vector3(0.0, 0.42, -1.65), Vector3(2.1, 0.65, 1.25), 2, 5, 0.18, 2304, 1.1, Vector3.ZERO, 0.5)
		k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
		k.cyl(3.6, 0.20, Vector3(0.0, 0.10, -2.55), "y", 7)
		return

	if k.lod == 1:
		# 3덩어리 12m 절벽(~240) + 2단 폭포 물줄기·거품(~120) + 웅덩이·바위(~160) = ~520 tris (<=25% of ~2,950)
		k.paint(GRANITE_B, 0.94, 0.0, 0.16)
		_strata_rock(k, Vector3(-2.95, 0.0, 1.35), 2.95, 2.65, 12.1, 5, 8, 2305, 0.2, 0.50)
		k.paint(GRANITE_A, 0.94, 0.0, 0.14)
		_strata_rock(k, Vector3(2.95, 0.0, 1.25), 2.85, 2.55, 11.5, 5, 8, 2306, 1.3, 0.50)
		_strata_rock(k, Vector3(0.0, 0.0, 2.65), 2.65, 2.15, 10.6, 4, 8, 2307, 0.6, 0.72)
		k.paint(MOSS_MTN_LIT, 0.88, 0.0, 0.06)
		_blob(k, Vector3(-2.9, 11.8, 1.3), Vector3(1.65, 0.45, 1.45), 2, 5, 0.18, 2308, 1.1, Vector3.ZERO, 0.45)
		_blob(k, Vector3(2.9, 11.2, 1.2), Vector3(1.55, 0.42, 1.38), 2, 5, 0.18, 2309, 1.1, Vector3.ZERO, 0.45)
		k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
		_water_ribbon(k, [
			Vector3(0.0, 10.55, 2.05), Vector3(0.0, 10.25, 0.75),
			Vector3(0.0, 7.2, -0.05), Vector3(0.0, 5.1, -0.45),
			Vector3(0.0, 2.2, -1.25), Vector3(0.0, 0.15, -1.75),
		], [1.75, 1.95, 2.15, 2.45, 2.75, 3.05], 0.36, 4)
		k.paint(WATERFALL_FOAM, 0.88, 0.0, 0.0)
		_blob(k, Vector3(0.0, 5.15, -0.58), Vector3(1.65, 0.52, 0.75), 2, 6, 0.22, 2310, 1.1)
		_blob(k, Vector3(0.0, 0.48, -1.78), Vector3(2.25, 0.72, 1.25), 3, 6, 0.22, 2311, 1.1, Vector3.ZERO, 0.48)
		k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
		k.cyl(3.85, 0.22, Vector3(0.0, 0.11, -2.65), "y", 10)
		return

	# LOD 0: 12.2m 계단식 협곡 절벽(4면 마감, ~1,480) + 2단 갈라지는 폭포·포말 물줄기(~580) + 물보라·폭포소 웅덩이·바위·이끼·절벽 관목(~1,180) ≈ 3,240 tris
	# 1) 12.2m 좌·우·중앙 뒤쪽 웅장한 절벽 암반(뒤쪽도 완벽한 산악 암벽으로 마감)
	k.paint(GRANITE_B, 0.94, 0.0, 0.18)
	_strata_rock(k, Vector3(-3.05, 0.0, 1.35), 3.15, 2.75, 12.25, 10, 14, 2320, 0.22, 0.48)
	k.paint(GRANITE_A, 0.94, 0.0, 0.16)
	_strata_rock(k, Vector3(3.05, 0.0, 1.25), 3.05, 2.65, 11.65, 10, 14, 2321, 1.35, 0.48)
	# 중앙 폭포 뒤쪽 수직 암벽(y=10.55까지 솟아 위쪽 물길 계곡을 이룸)
	k.paint(GRANITE_B, 0.94, 0.0, 0.20)
	_strata_rock(k, Vector3(0.0, 0.0, 2.75), 2.85, 2.25, 10.55, 8, 12, 2322, 0.65, 0.72)
	# 폭포 중간(y=5.1m) 물이 부딪혀 갈라지는 암반 선반 턱
	k.paint(GRANITE_C, 0.94, 0.0, 0.14)
	_rock_chunk(k, Vector3(0.12, 4.75, 0.35), Vector3(2.25, 0.92, 1.35), 5, 10, 2323, 0.24, 0.10, 0.36, Vector3.ZERO, -99.0)
	# 좌우 전방 계곡 암봉 부벽(깊은 협곡 프레임 형성, 뾰족한 암봉 꼭대기로 밋밋한 원판 방지)
	k.paint(GRANITE_C, 0.94, 0.0, 0.14)
	_strata_rock(k, Vector3(-4.65, 0.0, -0.55), 2.10, 1.88, 6.65, 6, 10, 2324, 2.1, 0.24)
	_strata_rock(k, Vector3(4.55, 0.0, -0.65), 1.98, 1.78, 6.05, 6, 10, 2325, 0.8, 0.24)
	# 2) 상단 계곡 물길 + 상단 주 폭포(10.6m→5.0m) + 하단 두 갈래 폭포(5.2m→0.2m) + 하얀 포말 줄기
	k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
	_water_ribbon(k, [
		Vector3(0.0, 10.58, 3.15), Vector3(0.0, 10.54, 1.75),
		Vector3(0.0, 10.22, 0.72), Vector3(0.0, 8.75, 0.18),
		Vector3(0.0, 6.85, -0.18), Vector3(0.0, 5.10, -0.42),
	], [1.65, 1.85, 2.05, 2.15, 2.35, 2.55], 0.34, 6)
	# 하단 좌·우 두 갈래로 시원하게 쏟아지는 폭포
	_water_ribbon(k, [
		Vector3(-0.55, 5.20, -0.35), Vector3(-0.85, 4.65, -0.92),
		Vector3(-1.05, 2.65, -1.45), Vector3(-1.12, 0.15, -1.78),
	], [1.25, 1.42, 1.62, 1.85], 0.30, 6)
	_water_ribbon(k, [
		Vector3(0.68, 5.15, -0.32), Vector3(0.95, 4.55, -0.88),
		Vector3(1.12, 2.55, -1.38), Vector3(1.18, 0.15, -1.70),
	], [1.05, 1.22, 1.42, 1.65], 0.28, 6)
	# 물줄기 표면을 따라 흐르는 밝은 흰 거품 줄무늬 3가닥
	k.paint(WATERFALL_FOAM, 0.86, 0.0, 0.0)
	_water_ribbon(k, [
		Vector3(-0.35, 10.28, 0.60), Vector3(-0.42, 7.65, -0.22), Vector3(-0.48, 5.15, -0.58),
	], [0.46, 0.56, 0.72], 0.18, 4)
	_water_ribbon(k, [
		Vector3(0.42, 10.25, 0.58), Vector3(0.48, 7.60, -0.20), Vector3(0.54, 5.12, -0.56),
	], [0.38, 0.48, 0.62], 0.16, 4)
	_water_ribbon(k, [
		Vector3(-0.98, 4.55, -1.05), Vector3(-1.08, 2.45, -1.58), Vector3(-1.15, 0.20, -1.92),
	], [0.58, 0.72, 0.92], 0.18, 4)
	_water_ribbon(k, [
		Vector3(1.02, 4.48, -1.00), Vector3(1.12, 2.38, -1.50), Vector3(1.18, 0.20, -1.84),
	], [0.52, 0.66, 0.84], 0.16, 4)
	# 3) 중간 선반 & 바닥 폭포소 피어오르는 하얀 물보라 거품 뭉치 8개
	for fm: Array in [
		[Vector3(0.0, 5.18, -0.62), Vector3(1.45, 0.48, 0.68), 2330],
		[Vector3(-1.15, 0.55, -1.88), Vector3(1.38, 0.68, 0.95), 2331],
		[Vector3(1.15, 0.52, -1.80), Vector3(1.28, 0.64, 0.88), 2332],
		[Vector3(0.0, 0.48, -2.02), Vector3(1.22, 0.58, 0.88), 2333],
		[Vector3(-2.15, 0.34, -2.15), Vector3(0.78, 0.36, 0.65), 2334],
		[Vector3(2.10, 0.32, -2.08), Vector3(0.72, 0.34, 0.62), 2335],
	]:
		k.paint(WATERFALL_FOAM, 0.88, 0.0, 0.0)
		_blob(k, fm[0], fm[1], 3, 7, 0.24, int(fm[2]), 1.15, Vector3.ZERO, 0.42)
	# 4) 하단 맑은 청록 폭포소 웅덩이 + 물가 둥근 바위 7개
	k.paint(OASIS_WATER_DEEP, 0.15, 0.0, 0.0)
	k.cyl(3.85, 0.24, Vector3(0.0, 0.12, -2.75), "y", 16)
	k.paint(WATERFALL_BLUE, 0.16, 0.0, 0.0)
	k.cyl(2.65, 0.28, Vector3(0.0, 0.14, -2.55), "y", 14)
	for pr: Array in [
		[Vector3(-3.65, 0.36, -2.55), Vector3(1.25, 0.88, 1.05), GRANITE_A, 2340],
		[Vector3(3.65, 0.34, -2.45), Vector3(1.18, 0.82, 0.98), GRANITE_B, 2341],
		[Vector3(-2.65, 0.26, -4.65), Vector3(1.12, 0.66, 0.92), GRANITE_C, 2342],
		[Vector3(2.45, 0.26, -4.75), Vector3(1.08, 0.64, 0.88), GRANITE_A, 2343],
		[Vector3(0.0, 0.20, -5.65), Vector3(1.35, 0.52, 0.82), GRANITE_B, 2344],
		[Vector3(-4.15, 0.28, -3.95), Vector3(0.95, 0.58, 0.82), GRANITE_C, 2345],
		[Vector3(4.05, 0.28, -3.85), Vector3(0.92, 0.54, 0.78), GRANITE_A, 2346],
	]:
		k.paint(pr[2], 0.94, 0.0, 0.14)
		_rock_chunk(k, pr[0], pr[1], 4, 8, int(pr[3]), 0.22, 0.06, 0.40)
	# 5) 절벽 꼭대기·측면 선반의 자연스러운 이끼 뭉치와 고산 관목
	for ms: Array in [
		[Vector3(-3.05, 11.95, 1.35), Vector3(1.55, 0.45, 1.35), MOSS_MTN_LIT, 2350],
		[Vector3(3.05, 11.35, 1.25), Vector3(1.48, 0.42, 1.28), MOSS_MTN_LIT, 2351],
		[Vector3(-4.45, 4.85, -0.85), Vector3(0.95, 0.36, 0.88), MOSS_MTN_DARK, 2352],
		[Vector3(4.35, 4.35, -0.92), Vector3(0.88, 0.34, 0.82), MOSS_MTN_LIT, 2353],
	]:
		k.paint(ms[2], 0.88, 0.0, 0.06)
		_blob(k, ms[0], ms[1], 3, 7, 0.22, int(ms[3]), 1.15, Vector3.ZERO, 0.45)
	# 절벽 위 작은 고산 관목 2그루
	for cb: Array in [[Vector3(-3.45, 12.25, 0.95), 2355], [Vector3(3.25, 11.65, 0.85), 2356]]:
		k.paint(ALPINE_MID, 0.88, 0.0, 0.06)
		_blob(k, cb[0], Vector3(0.95, 0.72, 0.88), 3, 6, 0.22, int(cb[1]), 1.15, Vector3.ZERO, 0.38)
		k.paint(ALPINE_LIT, 0.86, 0.0, 0.05)
		_blob(k, (cb[0] as Vector3) + Vector3(0.32, 0.35, -0.22), Vector3(0.68, 0.56, 0.64), 3, 6, 0.22, int(cb[1]) + 3, 1.15, Vector3.ZERO, 0.32)


# ===== 25. 산: chalet_a (알프스풍 돌·목조 산장 + 목조 발코니 + 화분 + 굴뚝, 10.6x9.8m, 높이 ~8.2m) =====
static func _chalet_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 1층 석조(12) + 2층 목조(12) + 발코니(12) + 넓은 산장 지붕(24) + 굴뚝(12) + 4면 창(48) = ~120 tris (<=200)
		k.paint(GRANITE_A, 0.94, 0.0, 0.16)
		k.box(Vector3(7.4, 2.65, 6.8), Vector3(0.0, 1.32, 0.35), 0.0)
		k.paint(CHALET_WOOD, 0.80, 0.0, 0.20)
		k.box(Vector3(7.6, 2.65, 7.0), Vector3(0.0, 3.95, 0.35), 0.0)
		k.box(Vector3(7.8, 0.95, 1.45), Vector3(0.0, 3.15, -3.75), 0.0)
		_gable_roof(k, 0.0, 4.95, 8.05, -4.75, 4.85, 5.15, 0.28, CHALET_ROOF, 0.84, 0.14)
		k.paint(GRANITE_B, 0.94, 0.0, 0.16)
		k.box(Vector3(0.95, 2.2, 0.95), Vector3(2.45, 7.15, 1.35), 0.0)
		k.lit_glass()
		k.box(Vector3(1.2, 1.0, 0.10), Vector3(-1.8, 3.95, -3.16), 0.0)
		k.box(Vector3(1.2, 1.0, 0.10), Vector3(1.8, 3.95, -3.16), 0.0)
		k.box(Vector3(0.10, 1.0, 1.6), Vector3(-3.82, 3.95, 0.35), 0.0)
		k.box(Vector3(0.10, 1.0, 1.6), Vector3(3.82, 3.95, 0.35), 0.0)
		return

	if k.lod == 1:
		# 1층 석조 + 2층 목조 + 박공벽 + 발코니 + 지붕 + 굴뚝 + 4면 창 (~560 tris, <=25% of ~3,500)
		k.paint(GRANITE_A, 0.94, 0.0, 0.18)
		k.box(Vector3(7.6, 2.70, 7.0), Vector3(0.0, 1.35, 0.35), 0.0)
		k.paint(CHALET_PLASTER, 0.90, 0.0, 0.12)
		k.box(Vector3(7.4, 2.55, 6.8), Vector3(0.0, 3.98, 0.35), 0.0)
		k.paint(CHALET_WOOD, 0.80, 0.0, 0.20)
		k.extrude([Vector2(-3.8, 5.2), Vector2(3.8, 5.2), Vector2(0.0, 7.85)], -3.15, 3.85, 0.35)
		k.box(Vector3(8.1, 0.18, 1.65), Vector3(0.0, 2.78, -3.85), 0.0)
		k.box(Vector3(8.1, 0.88, 0.14), Vector3(0.0, 3.30, -4.60), 0.0)
		_gable_roof(k, 0.0, 4.92, 8.02, -4.85, 4.95, 5.25, 0.28, CHALET_ROOF, 0.84, 0.14)
		k.paint(GRANITE_B, 0.94, 0.0, 0.16)
		k.box(Vector3(1.0, 2.4, 1.0), Vector3(2.45, 7.25, 1.35), 0.0)
		_recessed_win(k, Vector3(-1.85, 3.95, -3.06), 1.15, 1.05, "front", CHALET_DARK, 0.18, false)
		_recessed_win(k, Vector3(1.85, 3.95, -3.06), 1.15, 1.05, "front", CHALET_DARK, 0.18, false)
		_recessed_win(k, Vector3(-3.72, 3.95, 0.35), 1.45, 1.05, "left", CHALET_DARK, 0.18, false)
		_recessed_win(k, Vector3(3.72, 3.95, 0.35), 1.45, 1.05, "right", CHALET_DARK, 0.18, false)
		_recessed_win(k, Vector3(0.0, 3.95, 3.76), 1.55, 1.05, "back", CHALET_DARK, 0.18, false)
		_recessed_win(k, Vector3(0.0, 6.25, -3.15), 1.05, 0.92, "front", CHALET_DARK, 0.18, false)
		return

	# LOD 0: 석조 1층 + 목조/회벽 2층 + 전면 조각 발코니·꽃상자 + 넓은 알프스 지붕·서까래·돌굴뚝 + 장작 + 4면 덧문 창 + 등불 (~3,480 tris)
	# 1) 1층 묵직한 산악 석조 기단(지면 밀착) + 현관 돌계단
	k.paint(GRANITE_B, 0.94, 0.0, 0.22)
	k.box(Vector3(7.95, 0.45, 7.35), Vector3(0.0, 0.225, 0.35), 0.0)
	k.paint(GRANITE_A, 0.94, 0.0, 0.18)
	k.box(Vector3(7.55, 2.38, 6.95), Vector3(0.0, 1.62, 0.35), 0.0)
	# 1층 모서리 석재 코인(quoin) 블록 장식
	k.paint(GRANITE_C, 0.94, 0.0, 0.14)
	for cx: float in [-3.76, 3.76]:
		for cz: float in [-3.12, 3.82]:
			for qi: int in range(4):
				k.box(Vector3(0.32, 0.44, 0.32), Vector3(cx, 0.72 + float(qi) * 0.54, cz), 0.0)
	# 1층 현관 돌계단(-Z)
	k.paint(GRANITE_C, 0.94, 0.0, 0.16)
	k.box(Vector3(2.25, 0.24, 0.65), Vector3(0.0, 0.12, -3.48), 0.0)
	k.box(Vector3(2.05, 0.20, 0.45), Vector3(0.0, 0.34, -3.32), 0.0)
	# 2) 2층 회벽 + 따뜻한 꿀빛 목재 반목조(하프팀버) 프레임 + 앞뒤 목조 박공벽
	k.paint(CHALET_PLASTER, 0.90, 0.0, 0.10)
	k.box(Vector3(7.45, 2.48, 6.85), Vector3(0.0, 4.02, 0.35), 0.0)
	k.paint(CHALET_WOOD, 0.80, 0.0, 0.20)
	k.extrude([Vector2(-3.82, 5.22), Vector2(3.82, 5.22), Vector2(0.0, 7.82)], -3.14, 3.84, 0.35)
	# 2층 바닥·천장 가로 목재 띠 & 모서리·중간 기둥
	k.paint(CHALET_DARK, 0.82, 0.0, 0.22)
	k.box(Vector3(7.85, 0.22, 7.25), Vector3(0.0, 2.82, 0.35), 0.0)
	k.box(Vector3(7.85, 0.20, 7.25), Vector3(0.0, 5.22, 0.35), 0.0)
	for cx: float in [-3.76, 0.0, 3.76]:
		for cz: float in [-3.10, 3.80]:
			k.box(Vector3(0.20, 2.48, 0.20), Vector3(cx, 4.02, cz), 0.0)
	for cz: float in [-0.75, 1.45]:
		k.box(Vector3(0.20, 2.48, 0.20), Vector3(-3.76, 4.02, cz), 0.0)
		k.box(Vector3(0.20, 2.48, 0.20), Vector3(3.76, 4.02, cz), 0.0)
	# 3) -Z 전면 캔틸레버 알프스 목조 발코니(까치발 버팀보 + 데크 + 난간 살 + 꽃상자 2개)
	k.paint(CHALET_WOOD, 0.80, 0.0, 0.20)
	k.box(Vector3(8.25, 0.16, 1.65), Vector3(0.0, 2.80, -3.90), 0.0)
	k.paint(CHALET_DARK, 0.82, 0.0, 0.22)
	for bx: float in [-3.45, -1.75, 1.75, 3.45]:
		_taper_tube(k, [Vector3(bx, 1.85, -3.12), Vector3(bx, 2.74, -4.55)], [0.11, 0.10], 4, 0.0, 0.0, 2401, true, true)
	# 발코니 앞·옆 난간대 & 세로 난간살
	k.paint(CHALET_WOOD, 0.80, 0.0, 0.18)
	k.box(Vector3(8.25, 0.12, 0.14), Vector3(0.0, 3.76, -4.64), 0.0)
	k.box(Vector3(8.25, 0.10, 0.12), Vector3(0.0, 3.04, -4.64), 0.0)
	for bi: int in range(13):
		var bx: float = lerpf(-3.95, 3.95, float(bi) / 12.0)
		k.box(Vector3(0.14, 0.72, 0.08), Vector3(bx, 3.40, -4.64), 0.0)
	for sx: float in [-4.05, 4.05]:
		k.box(Vector3(0.12, 0.12, 1.62), Vector3(sx, 3.76, -3.88), 0.0)
		k.box(Vector3(0.12, 0.72, 0.12), Vector3(sx, 3.40, -4.64), 0.0)
		k.box(Vector3(0.12, 0.72, 0.12), Vector3(sx, 3.40, -3.88), 0.0)
	# 알프스 산장 상징인 발코니 난간 꽃상자 2개(초록 잎 + 붉은 제라늄 꽃)
	for fx: float in [-2.25, 2.25]:
		k.paint(CHALET_DARK, 0.82, 0.0, 0.20)
		k.box(Vector3(1.65, 0.24, 0.28), Vector3(fx, 3.76, -4.82), 0.0)
		k.paint(MOSS_MTN_LIT, 0.86, 0.0, 0.05)
		_blob(k, Vector3(fx, 3.94, -4.84), Vector3(0.76, 0.18, 0.18), 2, 6, 0.18, 2410 + int(fx), 1.1)
		k.paint(Color("#b02a38"), 0.50, 0.0, 0.02)
		for fl: int in range(4):
			_blob(k, Vector3(fx - 0.52 + float(fl) * 0.35, 4.05, -4.88), Vector3(0.12, 0.10, 0.11), 2, 5, 0.12, 2415 + fl, 1.1)
	# 4) 넓은 알프스 슬레이트 박공 지붕 + 노출 도리·서까래 + 용마루 + 돌 굴뚝
	_gable_roof(k, 0.0, 4.88, 7.92, -4.95, 5.05, 5.25, 0.26, CHALET_ROOF, 0.84, 0.14)
	k.paint(CHALET_DARK, 0.82, 0.0, 0.20)
	k.box(Vector3(0.32, 0.24, 10.2), Vector3(0.0, 8.20, 0.05), 0.0)
	# 앞뒤 처마 밑으로 길게 뻗어 나온 굵은 목재 도리(purlin) 5줄
	for pur: Array in [[0.0, 7.72], [-2.15, 6.45], [2.15, 6.45], [-4.15, 5.28], [4.15, 5.28]]:
		k.box(Vector3(0.22, 0.24, 10.1), Vector3(float(pur[0]), float(pur[1]), 0.05), 0.0)
	# 묵직한 석조 벽난로 굴뚝 + 빗물 막이 갓
	k.paint(GRANITE_B, 0.94, 0.0, 0.18)
	k.box(Vector3(1.12, 2.85, 1.12), Vector3(2.45, 7.15, 1.35), 0.0)
	k.paint(GRANITE_C, 0.94, 0.0, 0.12)
	k.box(Vector3(1.32, 0.18, 1.32), Vector3(2.45, 8.56, 1.35), 0.0)
	k.paint(CHALET_ROOF, 0.84, 0.0, 0.14)
	k.box(Vector3(1.24, 0.14, 1.24), Vector3(2.45, 8.95, 1.35), 0.0)
	for ox: float in [-0.42, 0.42]:
		for oz: float in [-0.42, 0.42]:
			k.box(Vector3(0.10, 0.34, 0.10), Vector3(2.45 + ox, 8.75, 1.35 + oz), 0.0)
	# 5) 1층 아치형 현관문 + 4면 깊은 창(lit_glass) + 목조 덧문 + 측면 장작더미 + 야간 등불
	k.paint(CHALET_DARK, 0.82, 0.0, 0.20)
	k.extrude(MeshKit.arch_profile(1.38, 0.42, 1.78, 2.42, 6), -3.24, -3.02, 0.4)
	k.paint(CHALET_WOOD, 0.78, 0.0, 0.18)
	k.extrude(MeshKit.arch_profile(1.14, 0.45, 1.72, 2.26, 6), -3.28, -3.08, 0.4)
	# 1층·2층·다락 4면 깊은 창
	_recessed_win(k, Vector3(-2.15, 1.65, -3.14), 1.05, 0.96, "front", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(2.15, 1.65, -3.14), 1.05, 0.96, "front", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(-1.95, 4.02, -3.10), 1.15, 1.05, "front", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(1.95, 4.02, -3.10), 1.15, 1.05, "front", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(0.0, 4.02, -3.10), 1.02, 1.92, "front", CHALET_DARK, 0.20, true)  # 발코니 유리문
	_recessed_win(k, Vector3(0.0, 6.22, -3.15), 1.08, 0.92, "front", CHALET_DARK, 0.20, true)
	# 좌·우·후면 1·2층 창
	for wz: float in [-1.05, 1.75]:
		_recessed_win(k, Vector3(-3.78, 1.65, wz), 1.02, 0.92, "left", CHALET_DARK, 0.20, true)
		_recessed_win(k, Vector3(-3.74, 4.02, wz), 1.12, 1.02, "left", CHALET_DARK, 0.20, true)
		_recessed_win(k, Vector3(3.78, 1.65, wz), 1.02, 0.92, "right", CHALET_DARK, 0.20, true)
		_recessed_win(k, Vector3(3.74, 4.02, wz), 1.12, 1.02, "right", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(-1.55, 4.02, 3.80), 1.15, 1.02, "back", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(1.55, 4.02, 3.80), 1.15, 1.02, "back", CHALET_DARK, 0.20, true)
	_recessed_win(k, Vector3(0.0, 6.22, 3.85), 1.08, 0.92, "back", CHALET_DARK, 0.20, true)
	# 측면 장작 보관대(-X 벽면, 바닥까지 내려오는 나무 받침 틀 포함)
	k.paint(CHALET_DARK, 0.82, 0.0, 0.22)
	k.box(Vector3(0.68, 0.08, 1.22), Vector3(-4.08, 0.42, 0.22), 0.0)
	k.box(Vector3(0.08, 0.98, 0.08), Vector3(-4.36, 0.49, -0.34), 0.0)
	k.box(Vector3(0.08, 0.98, 0.08), Vector3(-4.36, 0.49, 0.78), 0.0)
	k.box(Vector3(0.72, 0.06, 1.26), Vector3(-4.08, 0.98, 0.22), 0.0)
	k.paint(LOG_CUT, 0.82, 0.0, 0.14)
	for fi: int in range(8):
		k.cyl(0.11, 0.62, Vector3(-4.08, 0.56 + float(fi / 4) * 0.22, -0.15 + float(fi % 4) * 0.25), "x", 5)
	# 1층 현관 & 2층 발코니 따뜻한 야간 등불
	_lantern(k, Vector3(-0.92, 2.25, -3.32), 1.05)
	_lantern(k, Vector3(0.92, 2.25, -3.32), 1.05)
	_lantern(k, Vector3(0.0, 4.88, -4.45), 1.15)


# ===== 26. 산: shrine_a (작은 3층 돌탑 + 곡선 처마 목조 산신각·정자 + 석등, 8.2x8.2m, 높이 ~6.6m) =====
# 끝이 부드럽게 들린 사모/팔작 느낌의 곡선 기와 지붕(4방향 대칭 처마).
static func _curved_shrine_roof(k: MeshKit, center: Vector3, base_w: float, base_d: float, height: float, tiers: int) -> void:
	var rings: Array = []
	for i: int in range(tiers + 1):
		var t: float = float(i) / float(tiers)
		# 처마 끝은 살짝 위로 반전되고, 위로 갈수록 오목한 우아한 곡선으로 모아진다
		var w_scale: float = lerpf(1.0, 0.18, pow(t, 0.72))
		var d_scale: float = lerpf(1.0, 0.06, pow(t, 0.78))
		var y_curve: float = height * pow(t, 1.38)
		var eave_lift: float = (1.0 - t) * (1.0 - t) * 0.34
		var hw: float = base_w * 0.5 * w_scale
		var hd: float = base_d * 0.5 * d_scale
		# 모서리가 살짝 더 들린 8점 고리(전통 처마의 추녀 곡선!)
		var ring: Array = [
			center + Vector3(-hw, y_curve + eave_lift, -hd),
			center + Vector3(0.0, y_curve, -hd * 0.96),
			center + Vector3(hw, y_curve + eave_lift, -hd),
			center + Vector3(hw * 0.96, y_curve, 0.0),
			center + Vector3(hw, y_curve + eave_lift, hd),
			center + Vector3(0.0, y_curve, hd * 0.96),
			center + Vector3(-hw, y_curve + eave_lift, hd),
			center + Vector3(-hw * 0.96, y_curve, 0.0),
		]
		rings.append(ring)
	k.paint(SHRINE_ROOF, 0.84, 0.0, 0.14)
	k.loft(rings, true, true, true, 0.42)


static func _shrine_a(k: MeshKit) -> void:
	if k.lod == 2:
		# 돌 기단(12) + 정자 기둥 4개(24) + 곡선 처마 지붕(48) + 3층 돌탑(42) + 석등 불빛(12) = ~138 tris (<=200)
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.16)
		k.box(Vector3(7.4, 0.55, 7.0), Vector3(0.0, 0.275, 0.0), 0.0)
		k.paint(SHRINE_WOOD, 0.78, 0.0, 0.18)
		for ox: float in [-2.65, -0.15]:
			for oz: float in [-1.55, 1.55]:
				k.cyl(0.14, 2.75, Vector3(ox, 1.92, oz), "y", 4)
		_curved_shrine_roof(k, Vector3(-1.40, 3.15, 0.0), 4.65, 5.15, 2.35, 2)
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.16)
		k.box(Vector3(1.55, 0.85, 1.55), Vector3(2.15, 0.98, 0.35), 0.0)
		k.box(Vector3(1.15, 1.45, 1.15), Vector3(2.15, 2.15, 0.35), 0.0)
		k.cone(0.95, 0.08, 1.65, Vector3(2.15, 3.65, 0.35), "y", 4)
		k.glow(Color("#ffba60"), 0.82, true)
		k.box(Vector3(0.35, 0.35, 0.35), Vector3(1.65, 1.85, -2.55), 0.0)
		return

	if k.lod == 1:
		# 2단 돌 기단 + 계단 + 정자 기둥·지붕 + 3층 돌탑 + 석등 (~520 tris, <=25% of ~2,850)
		k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.18)
		k.box(Vector3(7.6, 0.34, 7.2), Vector3(0.0, 0.17, 0.0), 0.0)
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
		k.box(Vector3(6.8, 0.36, 6.4), Vector3(0.0, 0.52, 0.0), 0.0)
		k.box(Vector3(2.2, 0.42, 1.15), Vector3(-1.40, 0.21, -3.75), 0.0)
		# 목조 산신각·정자
		k.paint(SHRINE_WOOD, 0.78, 0.0, 0.18)
		for ox: float in [-2.68, -0.12]:
			for oz: float in [-1.58, 1.58]:
				k.cyl(0.14, 2.75, Vector3(ox, 2.06, oz), "y", 5)
		k.box(Vector3(2.75, 0.26, 3.35), Vector3(-1.40, 3.42, 0.0), 0.0)
		_curved_shrine_roof(k, Vector3(-1.40, 3.40, 0.0), 4.75, 5.25, 2.45, 4)
		# 3층 돌탑(기단 + 3층 옥개석 + 상륜부)
		var px: float = 2.15
		var pz: float = 0.35
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
		k.box(Vector3(1.65, 0.55, 1.65), Vector3(px, 0.96, pz), 0.0)
		for ti: int in range(3):
			var sc: float = 1.0 - float(ti) * 0.20
			var ty: float = 1.28 + float(ti) * 1.12
			k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.16)
			k.box(Vector3(0.88 * sc, 0.68, 0.88 * sc), Vector3(px, ty + 0.34, pz), 0.0)
			k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.12)
			k.cone(1.18 * sc, 0.52 * sc, 0.38, Vector3(px, ty + 0.86, pz), "y", 4)
		k.cone(0.28, 0.04, 0.72, Vector3(px, 4.92, pz), "y", 5)
		# 석등
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
		k.cyl(0.22, 1.15, Vector3(1.65, 1.25, -2.45), "y", 5)
		k.glow(Color("#ffba60"), 0.85, true)
		k.box(Vector3(0.32, 0.36, 0.32), Vector3(1.65, 1.98, -2.45), 0.0)
		k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.14)
		k.cone(0.54, 0.08, 0.42, Vector3(1.65, 2.38, -2.45), "y", 4)
		return

	# LOD 0: 2단 이끼 낀 화강암 기단·돌계단 + 곡선 처마·공포 목조 정자(산신각)·제단·등불 + 3층 석탑 + 석등 + 이끼 바위 (~2,920 tris)
	# 1) 2단 석조 기단 테라스 + 전면 4단 돌계단 & 소맷돌
	k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.20)
	k.box(Vector3(7.65, 0.36, 7.25), Vector3(0.0, 0.18, 0.0), 0.0)
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.15)
	k.box(Vector3(6.85, 0.38, 6.45), Vector3(0.0, 0.55, 0.0), 0.0)
	for st: int in range(4):
		var sy: float = 0.09 + float(st) * 0.17
		var sz: float = -4.25 + float(st) * 0.32
		k.paint(SHRINE_STONE_A if st % 2 == 0 else SHRINE_STONE_B, 0.94, 0.0, 0.16)
		k.box(Vector3(2.25, 0.18, 0.38), Vector3(-1.40, sy, sz), 0.0)
	# 계단 양옆 돌 소맷돌
	k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.18)
	for sx: float in [-2.65, -0.15]:
		k.box(Vector3(0.28, 0.62, 1.38), Vector3(sx, 0.31, -3.75), 0.0)
	# 2) 왼쪽(-X) 4기둥 전통 곡선 처마 목조 산신각·정자
	var sh_x: float = -1.40
	for ox: float in [-1.32, 1.32]:
		for oz: float in [-1.62, 1.62]:
			# 둥근 화강암 주춧돌 + 붉은 목조 기둥 + 상단 공포(브래킷) 2단
			k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.16)
			k.cyl(0.26, 0.24, Vector3(sh_x + ox, 0.84, oz), "y", 8)
			k.paint(SHRINE_WOOD, 0.78, 0.0, 0.18)
			k.cyl(0.15, 2.55, Vector3(sh_x + ox, 2.22, oz), "y", 8)
			k.paint(CHALET_DARK, 0.80, 0.0, 0.18)
			k.box(Vector3(0.46, 0.16, 0.46), Vector3(sh_x + ox, 3.44, oz), 0.0)
			k.box(Vector3(0.68, 0.14, 0.68), Vector3(sh_x + ox, 3.58, oz), 0.0)
	# 기둥 사이 상부 창방·평방 목조 보 + 뒤·양옆 반벽 목조 난간 + 내부 돌 제단
	k.paint(SHRINE_WOOD, 0.78, 0.0, 0.18)
	k.box(Vector3(2.95, 0.22, 0.22), Vector3(sh_x, 3.38, -1.62), 0.0)
	k.box(Vector3(2.95, 0.22, 0.22), Vector3(sh_x, 3.38, 1.62), 0.0)
	k.box(Vector3(0.22, 0.22, 3.55), Vector3(sh_x - 1.32, 3.38, 0.0), 0.0)
	k.box(Vector3(0.22, 0.22, 3.55), Vector3(sh_x + 1.32, 3.38, 0.0), 0.0)
	# 뒤쪽 목조 판벽(바람막이) + 좌우 낮은 나무 난간
	k.paint(CHALET_WOOD, 0.80, 0.0, 0.20)
	k.box(Vector3(2.55, 2.35, 0.16), Vector3(sh_x, 2.05, 1.56), 0.0)
	for side_o: float in [-1.32, 1.32]:
		k.box(Vector3(0.10, 0.10, 3.10), Vector3(sh_x + side_o, 1.52, 0.0), 0.0)
		for bi: int in range(5):
			k.box(Vector3(0.08, 0.68, 0.08), Vector3(sh_x + side_o, 1.14, -1.05 + float(bi) * 0.52), 0.0)
	# 내부 돌 제단 + 작은 공양 그릇 + 처마 아래 등불
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
	k.box(Vector3(1.55, 0.72, 0.78), Vector3(sh_x, 1.10, 0.92), 0.0)
	k.box(Vector3(1.75, 0.14, 0.92), Vector3(sh_x, 1.50, 0.92), 0.0)
	k.brass()
	k.lathe([[0.0, 0.12], [0.10, 0.20], [0.22, 0.18], [0.26, 0.22]], Vector3(sh_x, 1.58, 0.92), "y", 8, 0.6)
	_lantern(k, Vector3(sh_x, 3.05, -1.62), 1.05)
	# 처마 밑 방사형 서까래(전통 처마 밀도 보강) + 우아하게 휘어 올라간 기와 지붕 + 용마루·치미 장식
	k.paint(CHALET_WOOD, 0.80, 0.0, 0.18)
	k.box(Vector3(3.95, 0.16, 4.45), Vector3(sh_x, 3.66, 0.0), 0.0)
	for rf: int in range(7):
		var rz: float = lerpf(-2.05, 2.05, float(rf) / 6.0)
		k.cyl(0.055, 4.55, Vector3(sh_x, 3.62, rz), "x", 5)
	for rf2: int in range(6):
		var rx: float = lerpf(-1.75, 1.75, float(rf2) / 5.0)
		k.cyl(0.055, 5.05, Vector3(sh_x + rx, 3.62, 0.0), "z", 5)
	_curved_shrine_roof(k, Vector3(sh_x, 3.62, 0.0), 4.95, 5.45, 2.55, 8)
	# 기와 골 능선 장식(네 귀퉁이 추녀마루: 지붕 오목 곡선 식을 그대로 따라 틈 없이 밀착!)
	k.paint(SHRINE_ROOF, 0.82, 0.0, 0.12)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var r_pts: Array = []
			var r_rads: Array = []
			for ri: int in range(6):
				var t: float = float(ri) / 5.0
				var hw: float = 2.475 * lerpf(1.0, 0.18, pow(t, 0.72))
				var hd: float = 2.725 * lerpf(1.0, 0.06, pow(t, 0.78))
				var yc: float = 3.62 + 2.55 * pow(t, 1.38) + (1.0 - t) * (1.0 - t) * 0.34 + 0.03
				r_pts.append(Vector3(sh_x + cx * hw, yc, cz * hd))
				r_rads.append(lerpf(0.065, 0.085, t))
			_taper_tube(k, r_pts, r_rads, 4, 0.0, 0.0, 2465, true, true)
	# 용마루 기와 & 양끝 살짝 들린 장식
	k.box(Vector3(1.18, 0.26, 0.34), Vector3(sh_x, 6.26, 0.0), 0.0)
	for rx: float in [-0.62, 0.62]:
		k.box(Vector3(0.18, 0.42, 0.28), Vector3(sh_x + rx, 6.42, 0.0), 0.0)
	# 3) 오른쪽(+X) 정교한 3층 화강암 석탑(돌탑: 기단 → 3층 탑신+처마 옥개석 → 상륜부)
	var px: float = 2.15
	var pz: float = 0.45
	k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.18)
	k.box(Vector3(1.85, 0.34, 1.85), Vector3(px, 0.90, pz), 0.0)
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
	k.box(Vector3(1.42, 0.48, 1.42), Vector3(px, 1.30, pz), 0.0)
	k.box(Vector3(1.64, 0.14, 1.64), Vector3(px, 1.60, pz), 0.0)
	var cur_y: float = 1.67
	for ti: int in range(3):
		var sc: float = 1.0 - float(ti) * 0.20
		var body_h: float = 0.72 * sc
		var body_w: float = 0.92 * sc
		k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.16)
		k.box(Vector3(body_w, body_h, body_w), Vector3(px, cur_y + body_h * 0.5, pz), 0.0)
		cur_y += body_h
		# 층단 받침 + 넓게 뻗어 살짝 들린 화강암 옥개석 처마
		k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.12)
		k.box(Vector3(body_w * 1.18, 0.10, body_w * 1.18), Vector3(px, cur_y + 0.05, pz), 0.0)
		k.box(Vector3(1.46 * sc, 0.12, 1.46 * sc), Vector3(px, cur_y + 0.16, pz), 0.0)
		k.at(Vector3(px, cur_y + 0.36, pz), Vector3(0.0, PI * 0.25, 0.0))
		k.cone(1.04 * sc, 0.44 * sc, 0.30, Vector3.ZERO, "y", 4)
		k.home()
		cur_y += 0.50
	# 탑 꼭대기 상륜부(노반 + 복발 + 보주)
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.10)
	k.lathe([[0.0, 0.30], [0.16, 0.26], [0.34, 0.14], [0.52, 0.20], [0.76, 0.04]], Vector3(px, cur_y, pz), "y", 8, 0.6)
	# 4) 앞쪽(+X, -Z) 따뜻한 불빛이 새어 나오는 산악 석등(돌등불)
	var lx: float = 1.85
	var lz: float = -2.35
	k.paint(SHRINE_STONE_B, 0.94, 0.0, 0.16)
	k.cyl(0.46, 0.22, Vector3(lx, 0.85, lz), "y", 8)
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.14)
	k.cyl(0.18, 0.92, Vector3(lx, 1.40, lz), "y", 8)
	k.cyl(0.40, 0.16, Vector3(lx, 1.90, lz), "y", 8)
	# 석등 화사석(4기둥 + 안쪽 호박색 등불 발광!)
	for ox: float in [-0.18, 0.18]:
		for oz: float in [-0.18, 0.18]:
			k.box(Vector3(0.08, 0.44, 0.08), Vector3(lx + ox, 2.20, lz + oz), 0.0)
	k.glow(Color("#ffbc60"), 0.90, true)
	k.cyl(0.14, 0.38, Vector3(lx, 2.20, lz), "y", 6)
	k.paint(SHRINE_STONE_A, 0.94, 0.0, 0.12)
	k.at(Vector3(lx, 2.60, lz), Vector3(0.0, PI * 0.25, 0.0))
	k.cone(0.58, 0.12, 0.38, Vector3.ZERO, "y", 4)
	k.home()
	k.ball(0.10, Vector3(lx, 2.86, lz), 6)
	# 5) 기단 모서리 이끼 낀 자연석 4개 + 작은 고산 관목
	for mr: Array in [
		[Vector3(3.45, 0.26, -2.95), Vector3(0.75, 0.56, 0.68), 2480],
		[Vector3(-3.55, 0.24, 2.85), Vector3(0.78, 0.54, 0.66), 2481],
		[Vector3(3.55, 0.24, 2.95), Vector3(0.68, 0.48, 0.62), 2482],
		[Vector3(-3.55, 0.22, -2.85), Vector3(0.64, 0.44, 0.58), 2483],
	]:
		k.paint(GRANITE_B, 0.94, 0.0, 0.18)
		_rock_chunk(k, mr[0], mr[1], 4, 8, int(mr[2]), 0.24, 0.0, 0.38)
		k.paint(MOSS_MTN_LIT, 0.88, 0.0, 0.06)
		_blob(k, (mr[0] as Vector3) + Vector3(0, 0.42, 0), Vector3(0.42, 0.14, 0.38), 3, 6, 0.16, int(mr[2]) + 5, 1.1, Vector3.ZERO, 0.45)


# ===== 27. 봄가을: cherry_a (만개한 연분홍 벚나무, 높이 ~9.8m) =====
static func _cherry_a(k: MeshKit) -> void:
	var pal: Array = [CHERRY_DARK, CHERRY_MID, CHERRY_LIT]
	if k.lod == 2:
		# 3각 어두운 벚나무 줄기(6) + 넓게 퍼진 연분홍 4각 구름 수관(16) = 22 tris
		k.paint(CHERRY_BARK, 0.94, 0.0, 0.28)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.18, 5.2, 0.08)], [0.46, 0.18], 3, 0.25, 0.0, 2601, false, false)
		k.paint(CHERRY_MID, 0.94, 0.0, 0.02)
		_blob(k, Vector3(0.15, 6.75, 0.05), Vector3(4.55, 2.55, 4.35), 2, 4, 0.14, 2602, 1.25, Vector3.ZERO, 0.30)
		return

	if k.lod == 1:
		# 4각 줄기·3주가지(~56) + 5개 벚꽃 구름 뭉치 2x6(120) = ~176 tris (<=200)
		k.paint(CHERRY_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.12, 1.7, 0.05), Vector3(0.22, 3.2, 0.08)], [0.48, 0.34, 0.26], 4, 0.40, 0.0, 2605, false, false)
		_taper_tube(k, [Vector3(0.20, 2.9, 0.08), Vector3(-1.45, 4.3, 0.85), Vector3(-2.65, 5.4, 1.35)], [0.18, 0.12, 0.06], 4, 0.0, 0.0, 2606, false, false)
		_taper_tube(k, [Vector3(0.22, 3.0, 0.06), Vector3(1.55, 4.5, -0.75), Vector3(2.85, 5.6, -1.25)], [0.18, 0.12, 0.06], 4, 0.0, 0.0, 2607, false, false)
		_taper_tube(k, [Vector3(0.18, 3.1, 0.04), Vector3(-0.25, 4.7, -1.45), Vector3(-0.55, 5.8, -2.45)], [0.16, 0.10, 0.05], 4, 0.0, 0.0, 2608, false, false)
		var c1: Array = [
			[Vector3(-2.45, 5.75, 1.25), Vector3(2.35, 1.55, 2.20), Vector3(0.06, 0.3, 0.05), 1, 2610],
			[Vector3(2.65, 6.05, -1.15), Vector3(2.40, 1.60, 2.25), Vector3(-0.05, 1.2, -0.04), 1, 2611],
			[Vector3(-0.45, 6.10, -2.25), Vector3(2.15, 1.50, 2.05), Vector3(0.04, 2.1, -0.06), 0, 2612],
			[Vector3(0.85, 6.15, 2.05), Vector3(2.15, 1.48, 2.05), Vector3(-0.06, 2.8, 0.05), 1, 2613],
			[Vector3(0.15, 7.85, 0.0), Vector3(2.75, 1.65, 2.65), Vector3(0.0, 0.7, 0.0), 2, 2614],
		]
		_foliage_clusters(k, c1, pal, 2, 6, 0.18, 0.94, 0.02, 1.25, 0.28)
		return

	# LOD 0: 짙은 암갈색 곡선 줄기 + 넓게 뻗은 4주가지·2부가지(~320) + 30개 화사한 3톤 벚꽃 구름 뭉치(~1,680) + 바닥 꽃잎(~90) ≈ 2,090 tris
	k.paint(CHERRY_BARK, 0.94, 0.0, 0.34)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.08, 1.0, 0.04),
		Vector3(0.20, 2.2, 0.08), Vector3(0.24, 3.4, 0.08), Vector3(0.12, 4.9, 0.02),
	], [0.50, 0.36, 0.31, 0.25, 0.15], 7, 0.55, 0.05, 2620, true, true)
	for br: Array in [
		[[Vector3(0.20, 2.95, 0.08), Vector3(-1.15, 4.05, 0.65), Vector3(-2.45, 5.05, 1.25), Vector3(-3.45, 5.75, 1.65)], [0.21, 0.15, 0.10, 0.05], 6],
		[[Vector3(0.22, 3.10, 0.06), Vector3(1.25, 4.25, -0.58), Vector3(2.55, 5.25, -1.15), Vector3(3.55, 5.95, -1.55)], [0.20, 0.14, 0.09, 0.05], 6],
		[[Vector3(0.18, 3.25, 0.04), Vector3(-0.35, 4.45, -1.15), Vector3(-0.85, 5.45, -2.25), Vector3(-1.25, 6.15, -3.05)], [0.17, 0.12, 0.08, 0.04], 5],
		[[Vector3(0.18, 3.35, 0.07), Vector3(0.75, 4.55, 1.15), Vector3(1.45, 5.55, 2.15), Vector3(1.95, 6.20, 2.95)], [0.16, 0.11, 0.07, 0.04], 5],
		[[Vector3(0.12, 4.85, 0.02), Vector3(-0.85, 6.25, -0.45), Vector3(-1.55, 7.35, -0.85)], [0.13, 0.08, 0.04], 5],
		[[Vector3(0.12, 4.85, 0.02), Vector3(0.92, 6.35, 0.42), Vector3(1.65, 7.45, 0.78)], [0.13, 0.08, 0.04], 5],
	]:
		_taper_tube(k, br[0], br[1], int(br[2]), 0.0, 0.02, 2625, false, true)
	# 30개 우아하게 층진 벚꽃 구름(rough=0.94, grime=0.02 → 깨끗한 분홍 꽃잎 질감!)
	var c0: Array = [
		[Vector3(0.12, 5.55, 0.02), Vector3(2.05, 1.25, 1.95), Vector3(0, 0.3, 0), 0, 2630],
		[Vector3(0.15, 7.65, 0.0), Vector3(1.95, 1.30, 1.85), Vector3(0.04, 1.4, -0.03), 1, 2631],
		[Vector3(0.10, 8.95, -0.05), Vector3(1.38, 0.98, 1.32), Vector3(-0.03, 2.3, 0.04), 2, 2632],
	]
	_ring_blobs(c0, 6, 5.45, 2.45, Vector3(1.55, 1.05, 1.48), 0, 1, 2640, 0.20, 0.42, 0.24, Vector2(0.12, 0.02))
	_ring_blobs(c0, 9, 6.35, 3.35, Vector3(1.48, 1.08, 1.42), 1, 2, 2660, 0.55, 0.52, 0.24, Vector2(0.12, 0.02))
	_ring_blobs(c0, 7, 7.55, 2.25, Vector3(1.42, 1.05, 1.38), 1, 2, 2685, 0.15, 0.45, 0.22, Vector2(0.10, 0.0))
	_ring_blobs(c0, 5, 8.55, 1.25, Vector3(1.18, 0.92, 1.15), 2, 2, 2705, 0.70, 0.34, 0.20, Vector2(0.08, 0.0))
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.94, 0.02, 1.28, 0.26)
	# 뿌리 주변 땅에 흩날린 벚꽃잎 조각 3개
	for pd: Array in [
		[Vector3(-1.35, 0.04, 0.95), Vector3(0.75, 0.08, 0.58), CHERRY_LIT, 2720],
		[Vector3(1.55, 0.04, -0.75), Vector3(0.68, 0.07, 0.54), CHERRY_MID, 2721],
		[Vector3(0.25, 0.04, 1.65), Vector3(0.58, 0.07, 0.48), CHERRY_LIT, 2722],
	]:
		k.paint(pd[2], 0.94, 0.0, 0.01)
		_blob(k, pd[0], pd[1], 2, 5, 0.14, int(pd[3]), 1.1, Vector3.ZERO, 0.65)


# ===== 28. 봄가을: maple_a (붉고 황금빛으로 물든 단풍나무, 높이 ~10.8m) =====
static func _maple_a(k: MeshKit) -> void:
	var pal: Array = [MAPLE_DEEP, MAPLE_RED, MAPLE_ORANGE, MAPLE_GOLD]
	if k.lod == 2:
		# 3각 줄기(6) + 불타는 단풍 4각 수관(16) = 22 tris
		k.paint(MAPLE_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.06, 5.8, 0.02)], [0.48, 0.19], 3, 0.25, 0.0, 2801, false, false)
		k.paint(MAPLE_ORANGE, 0.52, 0.0, 0.04)
		_blob(k, Vector3(0.05, 7.45, 0.0), Vector3(4.35, 2.75, 4.15), 2, 4, 0.14, 2802, 1.25, Vector3.ZERO, 0.24)
		return

	if k.lod == 1:
		# 4각 줄기·3주가지(~56) + 5개 진홍~금빛 단풍 구름 2x6(120) = ~176 tris (<=200)
		k.paint(MAPLE_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.05, 1.9, 0.04), Vector3(0.08, 3.7, 0.06)], [0.50, 0.35, 0.25], 4, 0.42, 0.0, 2805, false, false)
		_taper_tube(k, [Vector3(0.07, 3.4, 0.05), Vector3(-1.35, 4.9, 0.72), Vector3(-2.45, 6.1, 1.20)], [0.19, 0.12, 0.06], 4, 0.0, 0.0, 2806, false, false)
		_taper_tube(k, [Vector3(0.08, 3.5, 0.05), Vector3(1.38, 5.1, -0.62), Vector3(2.55, 6.3, -1.12)], [0.18, 0.12, 0.06], 4, 0.0, 0.0, 2807, false, false)
		_taper_tube(k, [Vector3(0.06, 3.6, 0.04), Vector3(-0.22, 5.2, -1.35), Vector3(-0.52, 6.4, -2.25)], [0.16, 0.10, 0.05], 4, 0.0, 0.0, 2808, false, false)
		var c1: Array = [
			[Vector3(-2.35, 6.45, 1.15), Vector3(2.25, 1.65, 2.15), Vector3(0.06, 0.5, 0.04), 1, 2810],
			[Vector3(2.45, 6.65, -1.05), Vector3(2.30, 1.68, 2.18), Vector3(-0.06, 1.4, -0.05), 2, 2811],
			[Vector3(-0.45, 6.65, -2.15), Vector3(2.10, 1.55, 2.02), Vector3(0.05, 2.2, -0.06), 1, 2812],
			[Vector3(1.05, 6.70, 1.95), Vector3(2.12, 1.55, 2.02), Vector3(-0.05, 2.9, 0.05), 2, 2813],
			[Vector3(0.05, 8.75, 0.0), Vector3(2.55, 1.78, 2.45), Vector3(0.0, 0.7, 0.0), 3, 2814],
		]
		# rough=0.52 → model_pbr.gdshader에서 벽돌(stuff=1)이 아닌 매끈한 잎(stuff=0)으로 깔끔히 표현!
		_foliage_clusters(k, c1, pal, 2, 6, 0.18, 0.52, 0.04, 1.25, 0.24)
		return

	# LOD 0: 회갈색 줄기 + 4주가지·2상단가지(~320) + 30개 진홍→주홍→주황→황금빛 단풍 구름(~1,680) + 낙엽(~80) ≈ 2,080 tris
	k.paint(MAPLE_BARK, 0.94, 0.0, 0.34)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.03, 1.1, 0.02),
		Vector3(0.06, 2.4, 0.05), Vector3(0.08, 3.8, 0.06), Vector3(0.02, 5.4, 0.0),
	], [0.54, 0.38, 0.31, 0.25, 0.15], 7, 0.55, 0.04, 2820, true, true)
	for br: Array in [
		[[Vector3(0.07, 3.4, 0.05), Vector3(-1.05, 4.6, 0.62), Vector3(-2.15, 5.65, 1.12), Vector3(-3.05, 6.45, 1.52)], [0.21, 0.15, 0.10, 0.05], 6],
		[[Vector3(0.08, 3.5, 0.05), Vector3(1.12, 4.75, -0.52), Vector3(2.25, 5.82, -1.02), Vector3(3.15, 6.62, -1.42)], [0.20, 0.14, 0.09, 0.05], 6],
		[[Vector3(0.06, 3.7, 0.03), Vector3(-0.32, 4.92, -1.02), Vector3(-0.82, 5.95, -2.02), Vector3(-1.22, 6.72, -2.82)], [0.17, 0.12, 0.08, 0.04], 5],
		[[Vector3(0.06, 3.8, 0.05), Vector3(0.72, 5.02, 1.12), Vector3(1.42, 6.02, 2.02), Vector3(1.92, 6.82, 2.82)], [0.16, 0.11, 0.07, 0.04], 5],
		[[Vector3(0.02, 5.4, 0.0), Vector3(-0.62, 6.82, -0.52), Vector3(-1.12, 8.02, -0.92)], [0.12, 0.08, 0.04], 5],
		[[Vector3(0.02, 5.4, 0.0), Vector3(0.72, 6.92, 0.42), Vector3(1.32, 8.12, 0.72)], [0.12, 0.08, 0.04], 5],
	]:
		_taper_tube(k, br[0], br[1], int(br[2]), 0.0, 0.02, 2825, false, true)
	var c0: Array = [
		[Vector3(0.0, 6.05, 0.0), Vector3(2.05, 1.38, 1.95), Vector3(0, 0.3, 0), 0, 2830],
		[Vector3(0.0, 8.45, 0.0), Vector3(1.88, 1.36, 1.82), Vector3(0.04, 1.5, -0.04), 2, 2831],
		[Vector3(0.0, 9.95, -0.08), Vector3(1.30, 1.05, 1.24), Vector3(0, 2.4, 0.03), 3, 2832],
	]
	_ring_blobs(c0, 6, 5.95, 2.35, Vector3(1.52, 1.15, 1.48), 0, 1, 2840, 0.18, 0.45, 0.25)
	_ring_blobs(c0, 9, 7.05, 3.25, Vector3(1.52, 1.18, 1.48), 1, 2, 2860, 0.52, 0.55, 0.24)
	_ring_blobs(c0, 7, 8.25, 2.25, Vector3(1.42, 1.15, 1.38), 1, 3, 2885, 0.20, 0.48, 0.24)
	_ring_blobs(c0, 5, 9.35, 1.35, Vector3(1.22, 1.02, 1.18), 2, 3, 2905, 0.72, 0.38, 0.20)
	_foliage_clusters(k, c0, pal, 4, 7, 0.22, 0.52, 0.04, 1.28, 0.24)
	# 뿌리 옆 붉고 노란 가을 낙엽 뭉치 3개
	for fl: Array in [
		[Vector3(-1.25, 0.04, 0.92), Vector3(0.72, 0.08, 0.56), MAPLE_RED, 2920],
		[Vector3(1.42, 0.04, -0.82), Vector3(0.68, 0.08, 0.52), MAPLE_GOLD, 2921],
		[Vector3(0.32, 0.04, 1.52), Vector3(0.58, 0.07, 0.46), MAPLE_ORANGE, 2922],
	]:
		k.paint(fl[2], 0.52, 0.0, 0.02)
		_blob(k, fl[0], fl[1], 2, 5, 0.14, int(fl[3]), 1.1, Vector3.ZERO, 0.65)


# ===== 29. 봄가을: willow_a (길게 늘어진 수양버드나무, 높이 ~11.4m) =====
static func _willow_a(k: MeshKit) -> void:
	var pal: Array = [WILLOW_DARK, WILLOW_MID, WILLOW_LIT]
	if k.lod == 2:
		# 3각 굵은 줄기(6) + 길게 아래로 처진 눈물방울형 4각 수양버들 수관(16) = 22 tris
		k.paint(WILLOW_BARK, 0.94, 0.0, 0.32)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.32, 6.2, 0.14)], [0.54, 0.22], 3, 0.30, 0.0, 3001, false, false)
		k.paint(WILLOW_MID, 0.85, 0.0, 0.06)
		_blob(k, Vector3(0.28, 6.65, 0.12), Vector3(4.35, 4.45, 4.25), 2, 4, 0.12, 3002, 1.25, Vector3.ZERO, 0.12)
		return

	if k.lod == 1:
		# 4각 휜 줄기(24) + 상단 돔 2개(2x24=48) + 9줄기 길게 늘어진 버들 커튼(9x12=108) = 180 tris (<=200)
		k.paint(WILLOW_BARK, 0.94, 0.0, 0.34)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.18, 2.2, 0.08), Vector3(0.34, 4.6, 0.16), Vector3(0.22, 7.2, 0.10)], [0.58, 0.42, 0.32, 0.16], 4, 0.45, 0.0, 3005, false, false)
		k.paint(WILLOW_MID, 0.85, 0.0, 0.06)
		_blob(k, Vector3(0.25, 8.65, 0.10), Vector3(3.65, 2.15, 3.55), 2, 6, 0.16, 3006, 1.25, Vector3.ZERO, 0.25)
		k.paint(WILLOW_LIT, 0.84, 0.0, 0.05)
		_blob(k, Vector3(0.30, 10.15, 0.08), Vector3(2.45, 1.45, 2.35), 2, 6, 0.16, 3007, 1.25, Vector3.ZERO, 0.18)
		# 바깥둘레를 커튼처럼 길게 감싸 내려오는 9줄기 수양버들 잎타래
		for wi: int in range(9):
			var a: float = float(wi) * TAU / 9.0 + 0.2
			var rr: float = 3.15 + float(wi % 3) * 0.28
			var bx: float = 0.25 + cos(a) * rr
			var bz: float = 0.10 + sin(a) * rr
			var y_bot: float = 2.05 + float((wi * 7) % 5) * 0.36
			k.paint(WILLOW_LIT if wi % 2 == 0 else WILLOW_DARK, 0.84, 0.0, 0.05)
			_taper_tube(k, [
				Vector3(bx * 0.72, 8.45, bz * 0.72),
				Vector3(bx, 6.25, bz),
				Vector3(bx * 1.03, y_bot, bz * 1.03),
			], [0.52, 0.44, 0.08], 3, 0.0, 0.0, 3010 + wi, false, false)
		return

	# LOD 0: 굵고 휘어진 버들 줄기 + 아치형 4주가지(~280) + 상단 둥근 수관 14개(~784) + 26줄기 길게 늘어진 버들 커튼(~1,092) ≈ 2,156 tris
	k.paint(WILLOW_BARK, 0.94, 0.0, 0.38)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.14, 1.4, 0.06),
		Vector3(0.32, 3.1, 0.14), Vector3(0.38, 4.9, 0.16), Vector3(0.24, 6.9, 0.10),
	], [0.64, 0.48, 0.40, 0.32, 0.18], 8, 0.60, 0.07, 3020, true, true)
	for br: Array in [
		[Vector3(0.34, 4.5, 0.15), Vector3(-1.25, 6.1, 0.85), Vector3(-2.65, 7.2, 1.45)],
		[Vector3(0.36, 4.7, 0.14), Vector3(1.55, 6.3, -0.72), Vector3(2.85, 7.4, -1.25)],
		[Vector3(0.32, 4.9, 0.12), Vector3(-0.35, 6.5, -1.55), Vector3(-0.75, 7.5, -2.65)],
		[Vector3(0.30, 5.0, 0.16), Vector3(0.95, 6.5, 1.45), Vector3(1.75, 7.5, 2.55)],
	]:
		_taper_tube(k, br, [0.22, 0.14, 0.07], 5, 0.0, 0.03, 3025, false, true)
	# 상단 부드러운 돔형 버드나무 수관 14개
	var c0: Array = [
		[Vector3(0.25, 8.25, 0.10), Vector3(2.15, 1.45, 2.05), Vector3(0, 0.3, 0), 0, 3030],
		[Vector3(0.25, 10.15, 0.08), Vector3(1.85, 1.35, 1.78), Vector3(0.03, 1.4, -0.02), 2, 3031],
	]
	_ring_blobs(c0, 7, 8.15, 2.35, Vector3(1.62, 1.25, 1.56), 0, 1, 3040, 0.25, 0.45, 0.22, Vector2(0.25, 0.10))
	_ring_blobs(c0, 5, 9.65, 1.55, Vector3(1.45, 1.15, 1.40), 1, 2, 3060, 0.65, 0.38, 0.20, Vector2(0.24, 0.09))
	_foliage_clusters(k, c0, pal, 4, 7, 0.20, 0.85, 0.06, 1.28, 0.20)
	# 버드나무의 핵심 실루엣: 사방으로 물결치듯 길게 늘어진 32줄기 수양버들 잎타래(y=8.5m → y=1.5~3.0m!)
	for wi: int in range(32):
		var sd: int = 3080 + wi * 17
		var is_outer: bool = wi < 22
		var a: float = (float(wi) * TAU / 22.0 + 0.15) if is_outer else (float(wi - 22) * TAU / 10.0 + 0.55)
		var r_top: float = (2.15 if is_outer else 1.45) + float(sd % 5) * 0.12
		var r_out: float = (3.35 if is_outer else 2.25) + float((sd * 3) % 7) * 0.14
		var y_top: float = (8.35 if is_outer else 7.65) + float(sd % 4) * 0.22
		var y_bot: float = (1.55 if is_outer else 2.45) + float((sd * 11) % 9) * 0.20
		var sway_a: float = a + (0.08 if wi % 2 == 0 else -0.08)
		var cx: float = 0.25
		var cz: float = 0.10
		var p0 := Vector3(cx + cos(a) * r_top, y_top, cz + sin(a) * r_top)
		var p1 := Vector3(cx + cos(a) * r_out, lerpf(y_top, y_bot, 0.30), cz + sin(a) * r_out)
		var p2 := Vector3(cx + cos(sway_a) * (r_out * 1.04), lerpf(y_top, y_bot, 0.68), cz + sin(sway_a) * (r_out * 1.04))
		var p3 := Vector3(cx + cos(sway_a) * (r_out * 0.99), y_bot, cz + sin(sway_a) * (r_out * 0.99))
		var col_i: int = 2 if (is_outer and wi % 3 != 0) else (1 if is_outer else 0)
		k.paint(_tint(pal[col_i], 0.92 + float(sd % 10) * 0.015, 0.0), 0.84, 0.0, 0.05)
		_taper_tube(k, [p0, p1, p2, p3], [0.36, 0.42, 0.28, 0.04], 4, 0.0, 0.08, sd, false, true, 1.05)


# ===== 30. 봄가을: apple_a (붉은 사과가 주렁주렁 열린 과수원 사과나무, 높이 ~7.2m) =====
static func _apple_a(k: MeshKit) -> void:
	var pal: Array = [APPLE_LEAF_DARK, APPLE_LEAF_MID, APPLE_LEAF_LIT]
	if k.lod == 2:
		# 낮고 튼튼한 3각 줄기(6) + 둥글고 낮은 4각 과수원 수관(16) = 22 tris
		k.paint(APPLE_BARK, 0.94, 0.0, 0.30)
		_taper_tube(k, [Vector3(0.0, 0.0, 0.0), Vector3(0.04, 3.8, 0.0)], [0.40, 0.16], 3, 0.28, 0.0, 3101, false, false)
		k.paint(APPLE_LEAF_MID, 0.85, 0.0, 0.06)
		_blob(k, Vector3(0.0, 4.75, 0.0), Vector3(3.45, 2.35, 3.35), 2, 4, 0.14, 3102, 1.25, Vector3.ZERO, 0.22)
		return

	if k.lod == 1:
		# 짧은 줄기·3주가지(~44) + 4개 둥근 수관 2x6(96) + 3개 선명한 사과 무더기 2x4(48) = ~188 tris (<=200)
		k.paint(APPLE_BARK, 0.94, 0.0, 0.32)
		_taper_tube(k, [Vector3(0, 0, 0), Vector3(0.04, 1.2, 0.02), Vector3(0.06, 2.3, 0.04)], [0.42, 0.30, 0.23], 4, 0.42, 0.0, 3105, false, false)
		_taper_tube(k, [Vector3(0.05, 2.1, 0.03), Vector3(-1.15, 3.2, 0.65)], [0.16, 0.08], 4, 0.0, 0.0, 3106, false, false)
		_taper_tube(k, [Vector3(0.06, 2.2, 0.03), Vector3(1.18, 3.3, -0.58)], [0.16, 0.08], 4, 0.0, 0.0, 3107, false, false)
		_taper_tube(k, [Vector3(0.04, 2.2, 0.02), Vector3(-0.18, 3.4, -1.12)], [0.14, 0.07], 4, 0.0, 0.0, 3108, false, false)
		var c1: Array = [
			[Vector3(-1.45, 4.15, 0.85), Vector3(1.88, 1.52, 1.82), Vector3(0.05, 0.4, 0.04), 0, 3110],
			[Vector3(1.52, 4.30, -0.78), Vector3(1.92, 1.55, 1.85), Vector3(-0.04, 1.3, -0.05), 1, 3111],
			[Vector3(-0.25, 4.35, -1.45), Vector3(1.82, 1.48, 1.76), Vector3(0.04, 2.1, -0.04), 1, 3112],
			[Vector3(0.10, 5.65, 0.15), Vector3(2.15, 1.55, 2.08), Vector3(0.0, 0.8, 0.0), 2, 3113],
		]
		_foliage_clusters(k, c1, pal, 2, 6, 0.18, 0.85, 0.06, 1.25, 0.22)
		# LOD 1에서도 멀리서 사과나무임이 읽히도록 붉은 사과 포인트 3개
		k.paint(APPLE_RED, 0.30, 0.0, 0.0)
		for ap: Vector3 in [Vector3(-1.85, 4.45, 1.35), Vector3(1.95, 4.65, -1.05), Vector3(0.35, 5.45, 1.75)]:
			_blob(k, ap, Vector3(0.30, 0.28, 0.30), 2, 4, 0.06, 3115, 1.1)
		return

	# LOD 0: 낮고 튼튼한 과수원 줄기 + 4주가지(~240) + 21개 풍성한 둥근 수관(~1,176) + 26개 반짝이는 빨간 사과(26x24=624) ≈ 2,040 tris
	k.paint(APPLE_BARK, 0.94, 0.0, 0.36)
	_taper_tube(k, [
		Vector3(0.0, 0.0, 0.0), Vector3(0.03, 0.85, 0.02),
		Vector3(0.06, 1.75, 0.04), Vector3(0.05, 2.65, 0.02),
	], [0.46, 0.34, 0.28, 0.20], 7, 0.55, 0.05, 3120, true, true)
	for br: Array in [
		[Vector3(0.05, 2.05, 0.04), Vector3(-0.92, 2.95, 0.52), Vector3(-1.88, 3.85, 0.95)],
		[Vector3(0.06, 2.15, 0.03), Vector3(0.98, 3.08, -0.48), Vector3(1.95, 3.98, -0.88)],
		[Vector3(0.04, 2.25, 0.02), Vector3(-0.25, 3.22, -0.92), Vector3(-0.62, 4.10, -1.78)],
		[Vector3(0.04, 2.30, 0.04), Vector3(0.62, 3.25, 0.95), Vector3(1.22, 4.12, 1.75)],
	]:
		_taper_tube(k, br, [0.18, 0.12, 0.06], 5, 0.0, 0.02, 3125, false, true)
	# 낮고 둥근 과수원 사과나무 수관(높이 ~7.2m, 폭 ~6.8m)
	var c0: Array = [
		[Vector3(0.0, 4.15, 0.0), Vector3(1.65, 1.15, 1.60), Vector3(0, 0.2, 0), 0, 3130],
		[Vector3(0.0, 5.95, 0.0), Vector3(1.48, 1.12, 1.44), Vector3(0.03, 1.4, -0.02), 2, 3131],
	]
	_ring_blobs(c0, 6, 3.85, 1.95, Vector3(1.28, 0.98, 1.24), 0, 1, 3140, 0.20, 0.35, 0.20)
	_ring_blobs(c0, 8, 4.78, 2.32, Vector3(1.22, 1.02, 1.18), 1, 2, 3160, 0.55, 0.38, 0.20)
	_ring_blobs(c0, 5, 5.82, 1.22, Vector3(1.12, 0.92, 1.08), 1, 2, 3180, 0.15, 0.28, 0.18)
	_foliage_clusters(k, c0, pal, 4, 7, 0.21, 0.85, 0.06, 1.28, 0.22)
	# 수관 바깥면에 주렁주렁 달린 윤기 흐르는 빨간 사과 28개(잎 속에 파묻히지 않게 바깥둘레에 선명히 노출!)
	for ai: int in range(28):
		var sd: int = 3200 + ai * 19
		var a: float = float(ai) * 2.39996 + 0.3
		var elev: float = float(ai) / 27.0
		var rr: float = lerpf(3.22, 1.55, elev * elev) * (0.96 + 0.08 * sin(float(sd)))
		var yy: float = lerpf(3.85, 6.45, elev)
		var ap := Vector3(cos(a) * rr, yy, sin(a) * rr)
		var ar: float = 0.205 + float(sd % 5) * 0.012
		k.paint(_tint(APPLE_RED, 0.92 + float(ai % 3) * 0.06, 0.05), 0.30, 0.0, 0.0)
		_blob(k, ap, Vector3(ar, ar * 0.92, ar), 2, 6, 0.06, sd, 1.2)
	# 나무 밑에 굴러 떨어진 빨간 사과 3개
	for fa: Vector3 in [Vector3(-0.92, 0.14, 0.85), Vector3(1.05, 0.14, -0.62), Vector3(0.38, 0.14, 1.18)]:
		k.paint(APPLE_RED, 0.30, 0.0, 0.0)
		_blob(k, fa, Vector3(0.16, 0.14, 0.16), 2, 6, 0.06, 3250, 1.2)






