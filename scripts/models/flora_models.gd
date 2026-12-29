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
const JOSHUA_BARK := Color("#5c4e3e")
const JOSHUA_LEAF_DARK := Color("#364d26")
const JOSHUA_LEAF_LIT := Color("#566e38")
const DEAD_WOOD_DARK := Color("#5e564c")
const DEAD_WOOD_LIT := Color("#8c8478")
const SAND_LIGHT := Color("#c6975e")
const SAND_WET := Color("#82623c")
const SANDROCK_DARK := Color("#783e26")
const SANDROCK_MID := Color("#9b5434")
const SANDROCK_LIT := Color("#bc6f44")
const SANDROCK_OCHRE := Color("#c4884c")
const OASIS_WATER_DEEP := Color("#165c6b")
const OASIS_WATER_SHALLOW := Color("#288891")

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
const ARCTIC_SLATE_A := Color("#3a424d")
const ARCTIC_SLATE_B := Color("#282e36")
const ARCTIC_SLATE_C := Color("#4f5866")
const LOG_WARM := Color("#6e4526")
const LOG_DARK := Color("#4c2e19")
const LOG_CUT := Color("#a88255")
const STONE_FOUND := Color("#56585c")

# 삼각주와 섬
const MANGROVE_BARK := Color("#4d3d2f")
const MANGROVE_ROOT := Color("#3c3026")
const MANGROVE_LEAF_DARK := Color("#14381a")
const MANGROVE_LEAF_MID := Color("#215226")
const MANGROVE_LEAF_LIT := Color("#366d34")
const BAMBOO_DARK := Color("#2c5422")
const BAMBOO_MID := Color("#43732c")
const BAMBOO_GOLD := Color("#6e8438")
const BAMBOO_LEAF_DARK := Color("#20471a")
const BAMBOO_LEAF_LIT := Color("#3c6e2c")
const BANANA_STEM := Color("#3d5924")
const BANANA_LEAF_DARK := Color("#204f1c")
const BANANA_LEAF_MID := Color("#326d26")
const BANANA_LEAF_LIT := Color("#4a8732")
const BANANA_FRUIT := Color("#889928")
const BANANA_FLOWER := Color("#6e1f36")
const PADDY_BUND := Color("#4a422c")
const PADDY_GRASS := Color("#3b5a22")
const PADDY_WATER := Color("#2f5c52")
const RICE_SHOOT_A := Color("#4a7c24")
const RICE_SHOOT_B := Color("#68992e")
const THATCH_DARK := Color("#665232")
const THATCH_MID := Color("#856d42")
const THATCH_LIT := Color("#a18652")
const STILT_WOOD := Color("#59402a")
const BAMBOO_WALL := Color("#8c734c")

# 산
const ALPINE_DARK := Color("#0e251c")
const ALPINE_MID := Color("#17382a")
const ALPINE_LIT := Color("#244f3b")
const GRANITE_A := Color("#585a5e")
const GRANITE_B := Color("#3e4044")
const GRANITE_C := Color("#727478")
const MOSS_MTN_DARK := Color("#1e3d18")
const MOSS_MTN_LIT := Color("#325924")
const WATERFALL_BLUE := Color("#2f7e9e")
const WATERFALL_FOAM := Color("#d8eaf2")
const CHALET_WOOD := Color("#7a502c")
const CHALET_DARK := Color("#472e1a")
const CHALET_PLASTER := Color("#cfc7b8")
const CHALET_ROOF := Color("#383d45")
const SHRINE_STONE_A := Color("#66686b")
const SHRINE_STONE_B := Color("#4d4f52")
const SHRINE_WOOD := Color("#6e3622")
const SHRINE_ROOF := Color("#2e353d")

# 봄가을
const CHERRY_BARK := Color("#3d2723")
const CHERRY_DARK := Color("#b4647e")
const CHERRY_MID := Color("#d991a8")
const CHERRY_LIT := Color("#ecc0cf")
const MAPLE_BARK := Color("#4a3e35")
const MAPLE_DEEP := Color("#6b1c14")
const MAPLE_RED := Color("#992818")
const MAPLE_ORANGE := Color("#bc4e1a")
const MAPLE_GOLD := Color("#cc8222")
const WILLOW_BARK := Color("#4a4236")
const WILLOW_DARK := Color("#294d22")
const WILLOW_MID := Color("#406d2e")
const WILLOW_LIT := Color("#5c8a3c")
const APPLE_BARK := Color("#4a3626")
const APPLE_LEAF_DARK := Color("#1e4219")
const APPLE_LEAF_MID := Color("#2e5c24")
const APPLE_LEAF_LIT := Color("#447832")
const APPLE_RED := Color("#ad221c")


static func names() -> Array:
	return [
		"cactus_a", "cactus_b", "palm_a", "palm_b",
	]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"cactus_a": _cactus_a(k)
		"cactus_b": _cactus_b(k)
		"palm_a": _palm_a(k)
		"palm_b": _palm_b(k)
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
