class_name BuildingModels
extends RefCounted

# 도시 건물 및 거리 소품 모형 묶음(M3) — 공용 건축 도우미 및 레지스트리.
# 한 칸은 16m x 16m. 1x1 건물은 14m x 14m 안, _2x1은 최대 30m x 14m, _2x2는 최대 30m x 30m 안에 둔다.
# 회사 색(livery)은 쓰지 않고 벽돌·석재·콘크리트·회벽·유리의 고유 재질로 구성한다.
# 세부 시대별 구현은 building_models_2.gd ~ building_models_6.gd에 분리한다.

const M2 := preload("res://scripts/models/building_models_2.gd")
const M3 := preload("res://scripts/models/building_models_3.gd")
const M4 := preload("res://scripts/models/building_models_4.gd")
const M5 := preload("res://scripts/models/building_models_5.gd")
const M6 := preload("res://scripts/models/building_models_6.gd")

# ===== 공용 색상 팔레트 (ACES 톤매핑 + 직사광선 기준 보정) =====
const BRICK_RED := Color("#6b2d22")
const BRICK_DARK := Color("#4e231c")
const BRICK_OCHRE := Color("#8c5b34")
const BRICK_BUFF := Color("#9e7e56")
const BRICK_CLINKER := Color("#472e28")

const LIMESTONE := Color("#bfb49e")
const SANDSTONE := Color("#a88f6d")
const BROWNSTONE := Color("#5c3f33")
const GRANITE := Color("#686b6a")
const GRANITE_DARK := Color("#3d4044")
const MARBLE := Color("#d0c9bc")

const CONC_LIGHT := Color("#b3afa6")
const CONC_MID := Color("#8c8981")
const CONC_RAW := Color("#74726c")
const CONC_WARM := Color("#a39784")
const CONC_DARK := Color("#4d4e4b")

const STUCCO_CREAM := Color("#cac0aa")
const STUCCO_OCHRE := Color("#ba9362")
const STUCCO_SAGE := Color("#7e8d7b")
const STUCCO_SLATE := Color("#536675")
const STUCCO_WHITE := Color("#d2d0c9")

const ROOF_SLATE := Color("#2a3038")
const ROOF_TILE := Color("#783422")
const ROOF_DARK_TILE := Color("#4d281f")
const ROOF_COPPER := Color("#456e5e")
const ROOF_TAR := Color("#323438")
const ROOF_GRAVEL := Color("#66645f")
const ROOF_METAL := Color("#656d75")

const TRIM_WHITE := Color("#d4cec2")
const TRIM_CREAM := Color("#c4b9a3")
const TRIM_DARK := Color("#23272c")
const TRIM_BRONZE := Color("#4c3b2a")
const TRIM_ALUM := Color("#969fa8")
const TRIM_GREEN := Color("#233d31")
const TRIM_BURGUNDY := Color("#5e2226")
const TRIM_NAVY := Color("#213448")
const TIMBER_WARM := Color("#754d2c")
const TIMBER_CEDAR := Color("#8a5a32")

const FOLIAGE_A := Color("#2c4f26")
const FOLIAGE_B := Color("#3b6431")
const FOLIAGE_C := Color("#1f3b1c")
const LAWN_GREEN := Color("#3d5c30")
const WATER_BLUE := Color("#215d78")


# ===== 결정적 난수 (밤 창문 점등 패턴용) =====
static func hash_lit(seed_val: int, floor_idx: int, bay_idx: int, ratio: float = 0.36) -> bool:
	var h: int = (seed_val * 73856093) ^ (floor_idx * 19349663) ^ (bay_idx * 83492791)
	h = ((h >> 16) ^ h) * 73244475
	h = (h >> 16) ^ h
	return float(absi(h) % 1000) / 1000.0 < ratio


static func office_lit(seed_val: int, floor_idx: int, bay_idx: int, ratio: float = 0.34) -> bool:
	var cluster_on: bool = hash_lit(seed_val + 17, floor_idx, bay_idx / 3, ratio * 0.78)
	if cluster_on:
		return hash_lit(seed_val + 53, floor_idx, bay_idx, 0.78)
	return hash_lit(seed_val + 97, floor_idx, bay_idx, ratio * 0.32)


# ===== 유리 재질 도우미 =====
# style: 0=고전 어두운 유리, 1=현대 청회색 커튼월, 2=1975 브론즈/스모크 유리, 3=2020 청록 에코/랩 유리
static func set_glass(k: MeshKit, is_lit: bool, style: int = 0, strength: float = 0.22) -> void:
	match style:
		1:
			k.paint(Color("#203e56") if is_lit else Color("#142a3c"), 0.06, 0.34, 0.0)
			if is_lit:
				k._uv2.x = 0.5 + strength
		2:
			k.paint(Color("#2e2920") if is_lit else Color("#1b1813"), 0.07, 0.34, 0.0)
			if is_lit:
				k._uv2.x = 0.5 + strength * 0.9
		3:
			k.paint(Color("#254652") if is_lit else Color("#18333e"), 0.05, 0.38, 0.0)
			if is_lit:
				k._uv2.x = 0.5 + strength * 1.05
		_:
			if is_lit:
				k.lit_glass()
				k._uv2.x = 0.5 + strength
			else:
				k.glass()


# ===== 개별 오목 창문 유닛 (벽면 바깥쪽 -Z 기준) =====
static func window_unit(
	k: MeshKit,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	is_lit: bool,
	glass_style: int = 0,
	shutter_col: Color = Color(0, 0, 0, 0),
	mullions: bool = true
) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var ft: float = 0.09
	var fd: float = 0.14
	if k.lod == 1:
		set_glass(k, is_lit, glass_style, 0.25)
		k.box(Vector3(w, h, 0.06), Vector3(0.0, 0.0, -0.05), 0.0)
		k.xf = keep
		return
	k.paint(frame_col, 0.55, 0.0, 0.18)
	k.box(Vector3(w + ft * 2.0, ft, fd), Vector3(0.0, h * 0.5 + ft * 0.5, -fd * 0.5), 0.0)
	k.box(Vector3(w + ft * 2.0, ft, fd), Vector3(0.0, -h * 0.5 - ft * 0.5, -fd * 0.5), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(-w * 0.5 - ft * 0.5, 0.0, -fd * 0.5), 0.0)
	k.box(Vector3(ft, h, fd), Vector3(w * 0.5 + ft * 0.5, 0.0, -fd * 0.5), 0.0)
	set_glass(k, is_lit, glass_style, 0.25)
	k.box(Vector3(w, h, 0.04), Vector3(0.0, 0.0, -0.04), 0.0)
	k.paint(frame_col, 0.62, 0.0, 0.22)
	k.box(Vector3(w + ft * 3.2, 0.11, fd + 0.08), Vector3(0.0, -h * 0.5 - ft - 0.04, -(fd + 0.08) * 0.5), 0.0)
	k.box(Vector3(w + ft * 3.0, 0.14, fd + 0.04), Vector3(0.0, h * 0.5 + ft + 0.06, -(fd + 0.04) * 0.5), 0.0)
	if mullions:
		k.paint(TRIM_WHITE, 0.48, 0.0, 0.12)
		k.box(Vector3(0.05, h, 0.05), Vector3(0.0, 0.0, -0.07), 0.0)
		k.box(Vector3(w, 0.05, 0.05), Vector3(0.0, h * 0.08, -0.07), 0.0)
	if shutter_col.a > 0.5:
		k.paint(shutter_col, 0.68, 0.0, 0.2)
		var sw: float = minf(w * 0.38, 0.42)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(sw, h + ft * 1.4, 0.055), Vector3(sx * (w * 0.5 + ft + sw * 0.5 + 0.02), 0.0, -0.05), 0.0)
	k.xf = keep


# ===== 깊이 있는 벽면 창문 격자 (실제 0.18~0.35m 요철 구조) =====
static func facade_block(
	k: MeshKit,
	center_xz: Vector2,
	w: float,
	d: float,
	y0: float,
	floors: int,
	floor_h: float,
	bays_x: int,
	bays_z: int,
	wall_col: Color,
	wall_rough: float,
	wall_grime: float,
	trim_col: Color,
	seed_val: int,
	opts: Dictionary = {}
) -> void:
	var h_total: float = float(floors) * floor_h
	var recess: float = float(opts.get("recess", 0.22))
	var pier_w: float = float(opts.get("pier_w", 0.55))
	var corner_w: float = float(opts.get("corner_w", maxf(pier_w * 1.35, 0.62)))
	var sill_h: float = float(opts.get("sill_h", 0.85))
	var head_h: float = float(opts.get("head_h", 0.45))
	var glass_style: int = int(opts.get("glass_style", 0))
	var lit_ratio: float = float(opts.get("lit_ratio", 0.36))
	var is_office: bool = bool(opts.get("office_mode", false))
	var add_mullions: bool = bool(opts.get("mullions", true))
	var add_sills: bool = bool(opts.get("sills", true))
	var add_headers: bool = bool(opts.get("headers", true))
	var add_shutters: bool = bool(opts.get("shutters", false))
	var shutter_col: Color = opts.get("shutter_col", TRIM_GREEN)
	var spandrel_col: Color = opts.get("spandrel_col", wall_col)
	var spandrel_proj: float = float(opts.get("spandrel_proj", 0.0))
	var max_win_w: float = float(opts.get("max_win_w", 99.0))
	var open_sides: Array = opts.get("sides", [0, 1, 2, 3])
	var cx: float = center_xz.x
	var cz: float = center_xz.y

	if k.lod >= 2:
		k.paint(wall_col, wall_rough, 0.0, wall_grime)
		k.box(Vector3(w, h_total, d), Vector3(cx, y0 + h_total * 0.5, cz), 0.0)
		var bands: int = mini(floors, 4)
		for b: int in range(bands):
			var fy: float = y0 + (float(b) + 0.5) * (h_total / float(bands))
			var bh: float = minf(floor_h * 0.42, (h_total / float(bands)) * 0.38)
			set_glass(k, hash_lit(seed_val, b, 0, 0.65), glass_style)
			if open_sides.has(0) or open_sides.has(1):
				k.box(Vector3(w * 0.80, bh, d + 0.06), Vector3(cx, fy, cz), 0.0)
			if open_sides.has(2) or open_sides.has(3):
				k.box(Vector3(w + 0.06, bh, d * 0.80), Vector3(cx, fy, cz), 0.0)
		return

	var core_w: float = maxf(0.4, w - recess * 2.0)
	var core_d: float = maxf(0.4, d - recess * 2.0)
	k.paint(Color("#191c20"), 0.85, 0.0, 0.1)
	k.box(Vector3(core_w, h_total - 0.04, core_d), Vector3(cx, y0 + h_total * 0.5, cz), 0.0)

	k.paint(wall_col, wall_rough, 0.0, wall_grime)
	var c_bevel: float = 0.025 if k.lod == 0 else 0.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(
				Vector3(corner_w, h_total, corner_w),
				Vector3(cx + sx * (w * 0.5 - corner_w * 0.5), y0 + h_total * 0.5, cz + sz * (d * 0.5 - corner_w * 0.5)),
				c_bevel
			)

	var sp_h: float = sill_h + head_h
	var sp_bevel: float = 0.018 if k.lod == 0 else 0.0
	k.paint(spandrel_col, wall_rough, 0.0, wall_grime)
	k.box(Vector3(w + spandrel_proj * 2.0, sill_h, d + spandrel_proj * 2.0), Vector3(cx, y0 + sill_h * 0.5, cz), sp_bevel)
	for f: int in range(1, floors):
		var sy: float = y0 + float(f) * floor_h + (sill_h - head_h) * 0.5
		k.box(Vector3(w + spandrel_proj * 2.0, sp_h, d + spandrel_proj * 2.0), Vector3(cx, sy, cz), sp_bevel)
	k.box(Vector3(w + spandrel_proj * 2.0, head_h, d + spandrel_proj * 2.0), Vector3(cx, y0 + h_total - head_h * 0.5, cz), sp_bevel)

	k.paint(wall_col, wall_rough, 0.0, wall_grime)
	if not open_sides.has(0):
		k.box(Vector3(w, h_total, recess + 0.08), Vector3(cx, y0 + h_total * 0.5, cz - d * 0.5 + (recess + 0.08) * 0.5), 0.0)
	if not open_sides.has(1):
		k.box(Vector3(w, h_total, recess + 0.08), Vector3(cx, y0 + h_total * 0.5, cz + d * 0.5 - (recess + 0.08) * 0.5), 0.0)
	if not open_sides.has(2):
		k.box(Vector3(recess + 0.08, h_total, d), Vector3(cx - w * 0.5 + (recess + 0.08) * 0.5, y0 + h_total * 0.5, cz), 0.0)
	if not open_sides.has(3):
		k.box(Vector3(recess + 0.08, h_total, d), Vector3(cx + w * 0.5 - (recess + 0.08) * 0.5, y0 + h_total * 0.5, cz), 0.0)

	var win_h: float = maxf(0.45, floor_h - sill_h - head_h)
	for side_id: int in open_sides:
		var is_z_face: bool = side_id == 0 or side_id == 1
		var dir: float = -1.0 if (side_id == 0 or side_id == 2) else 1.0
		var face_len: float = w if is_z_face else d
		var span: float = face_len - corner_w * 2.0
		var half_n: float = (d if is_z_face else w) * 0.5
		var nbays: int = bays_x if is_z_face else bays_z
		if nbays <= 0 or span <= 0.4:
			continue
		var raw_bay_w: float = (span - float(nbays - 1) * pier_w) / float(nbays)
		var bay_w: float = clampf(raw_bay_w, 0.42, max_win_w)
		var eff_pier: float = pier_w
		var side_pad: float = 0.0
		if raw_bay_w > max_win_w:
			var extra: float = (raw_bay_w - max_win_w) * float(nbays)
			eff_pier = pier_w + extra / float(nbays + 1)
			side_pad = extra / float(nbays + 1)
		var step: float = bay_w + eff_pier
		var start_t: float = -span * 0.5 + side_pad + bay_w * 0.5

		k.paint(wall_col, wall_rough, 0.0, wall_grime)
		var p_depth: float = recess + 0.06
		if side_pad > 0.02:
			for es: float in [-1.0, 1.0]:
				var et: float = es * (span * 0.5 - side_pad * 0.5)
				var e_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - p_depth * 0.5, et, y0 + h_total * 0.5)
				var e_sz: Vector3 = Vector3(side_pad + 0.02, h_total, p_depth) if is_z_face else Vector3(p_depth, h_total, side_pad + 0.02)
				k.box(e_sz, e_pos, 0.0)

		for p: int in range(1, nbays):
			var t: float = start_t + float(p - 1) * step + bay_w * 0.5 + eff_pier * 0.5
			var p_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - p_depth * 0.5, t, y0 + h_total * 0.5)
			var p_sz: Vector3 = Vector3(eff_pier, h_total, p_depth) if is_z_face else Vector3(p_depth, h_total, eff_pier)
			k.box(p_sz, p_pos, 0.012 if k.lod == 0 else 0.0)

		for f: int in range(floors):
			var wy: float = y0 + float(f) * floor_h + sill_h + win_h * 0.5
			if k.lod == 1:
				# LOD 1: 층당 최대 2구간 유리띠로 합쳐 삼각형 수를 20% 이하로 유지
				var g_chunks: int = mini(nbays, 2)
				var chunk_span: float = span - side_pad * 2.0
				var cw: float = chunk_span / float(g_chunks)
				for c: int in range(g_chunks):
					var ct: float = -chunk_span * 0.5 + (float(c) + 0.5) * cw
					var lit: bool = office_lit(seed_val + side_id * 11, f, c, lit_ratio) if is_office else hash_lit(seed_val + side_id * 11, f, c, lit_ratio)
					set_glass(k, lit, glass_style)
					var g_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - recess + 0.025, ct, wy)
					var g_sz: Vector3 = Vector3(cw + 0.02, win_h + 0.03, 0.04) if is_z_face else Vector3(0.04, win_h + 0.03, cw + 0.02)
					k.box(g_sz, g_pos, 0.0)
				continue

			for b: int in range(nbays):
				var t: float = start_t + float(b) * step
				var lit: bool = office_lit(seed_val + side_id * 11, f, b, lit_ratio) if is_office else hash_lit(seed_val + side_id * 11, f, b, lit_ratio)
				set_glass(k, lit, glass_style)
				var g_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - recess + 0.025, t, wy)
				var g_sz: Vector3 = Vector3(bay_w + 0.03, win_h + 0.03, 0.04) if is_z_face else Vector3(0.04, win_h + 0.03, bay_w + 0.03)
				k.box(g_sz, g_pos, 0.0)

				if add_mullions:
					k.paint(trim_col, 0.42, 0.15 if glass_style > 0 else 0.0, 0.12)
					var m_n: float = half_n - recess + 0.055
					var vm_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, m_n, t, wy)
					k.box(Vector3(0.055, win_h, 0.055), vm_pos, 0.0)
					var hm_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, m_n, t, wy + win_h * 0.10)
					k.box(Vector3(bay_w, 0.05, 0.055) if is_z_face else Vector3(0.055, 0.05, bay_w), hm_pos, 0.0)

				if add_sills:
					k.paint(trim_col, 0.65, 0.0, 0.24)
					var s_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - recess * 0.35 + 0.04, t, wy - win_h * 0.5 - 0.04)
					var s_sz: Vector3 = Vector3(bay_w + 0.18, 0.10, recess + 0.12) if is_z_face else Vector3(recess + 0.12, 0.10, bay_w + 0.18)
					k.box(s_sz, s_pos, 0.0)

				if add_headers:
					k.paint(trim_col, 0.65, 0.0, 0.22)
					var hd_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n - 0.02, t, wy + win_h * 0.5 + 0.07)
					var hd_sz: Vector3 = Vector3(bay_w + 0.20, 0.14, 0.12) if is_z_face else Vector3(0.12, 0.14, bay_w + 0.20)
					k.box(hd_sz, hd_pos, 0.0)

				if add_shutters and eff_pier >= 0.45:
					k.paint(shutter_col, 0.68, 0.0, 0.2)
					var sh_w: float = minf(bay_w * 0.34, eff_pier * 0.42)
					for ss: float in [-1.0, 1.0]:
						var sh_pos: Vector3 = _face_pt(cx, cz, is_z_face, dir, half_n + 0.03, t + ss * (bay_w * 0.5 + sh_w * 0.5 + 0.02), wy)
						var sh_sz: Vector3 = Vector3(sh_w, win_h + 0.04, 0.05) if is_z_face else Vector3(0.05, win_h + 0.04, sh_w)
						k.box(sh_sz, sh_pos, 0.0)


# ===== 고층 유리 커튼월 타워 블록 (1975/2000/2020 고층 빌딩 전용) =====
# 깊은 금속 수직 멀리온 핀 + 층간 스팬드럴 띠 + 오목 유리창 격자로 20~45층도 2만 삼각형 안에 정밀하게 만든다.
static func curtain_wall_block(
	k: MeshKit,
	center_xz: Vector2,
	w: float,
	d: float,
	y0: float,
	floors: int,
	floor_h: float,
	bays_x: int,
	bays_z: int,
	mullion_col: Color,
	spandrel_col: Color,
	glass_style: int,
	seed_val: int,
	opts: Dictionary = {}
) -> void:
	var h_total: float = float(floors) * floor_h
	var cx: float = center_xz.x
	var cz: float = center_xz.y
	var fin_proj: float = float(opts.get("fin_proj", 0.18))
	var fin_w: float = float(opts.get("fin_w", 0.14))
	var spandrel_h: float = float(opts.get("spandrel_h", 0.92))
	var lit_ratio: float = float(opts.get("lit_ratio", 0.35))
	var metal_val: float = float(opts.get("metal", 0.72))
	var mech_floor: int = int(opts.get("mech_floor", -1))  # 기계실 층(어두운 루버 띠)

	if k.lod >= 2:
		set_glass(k, false, glass_style)
		k.box(Vector3(w, h_total, d), Vector3(cx, y0 + h_total * 0.5, cz), 0.0)
		var nb: int = mini(floors, 6)
		for b: int in range(nb):
			var fy: float = y0 + (float(b) + 0.5) * (h_total / float(nb))
			if hash_lit(seed_val, b, 1, 0.65):
				set_glass(k, true, glass_style, 0.22)
				k.box(Vector3(w + 0.06, (h_total / float(nb)) * 0.32, d + 0.06), Vector3(cx, fy, cz), 0.0)
		return

	# 안쪽 유리 코어 (꺼진 유리 기본 바탕)
	set_glass(k, false, glass_style)
	k.box(Vector3(w - 0.12, h_total - 0.04, d - 0.12), Vector3(cx, y0 + h_total * 0.5, cz), 0.0)

	# 네 모서리 금속 기둥
	k.paint(mullion_col, 0.32, metal_val, 0.15)
	var cw: float = maxf(fin_w * 2.4, 0.36)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(cw, h_total, cw), Vector3(cx + sx * (w * 0.5 - cw * 0.35), y0 + h_total * 0.5, cz + sz * (d * 0.5 - cw * 0.35)), 0.0)

	# 층간 스팬드럴 띠 (슬래브 앞면)
	k.paint(spandrel_col, 0.36, metal_val * 0.7, 0.18)
	for f: int in range(floors + 1):
		var sy: float = y0 + float(f) * floor_h
		if f == floors:
			sy -= spandrel_h * 0.45
		elif f == 0:
			sy += spandrel_h * 0.35
		k.box(Vector3(w + 0.08, spandrel_h, d + 0.08), Vector3(cx, sy, cz), 0.0)

	# 기계실 층 (어두운 오목 루버 띠)
	if mech_floor >= 0 and mech_floor < floors:
		var my: float = y0 + (float(mech_floor) + 0.5) * floor_h
		k.paint(Color("#252a30"), 0.55, 0.5, 0.30)
		k.box(Vector3(w - 0.36, floor_h - 0.12, d - 0.36), Vector3(cx, my, cz), 0.0)

	# 수직 멀리온 핀 (LOD 0: 전체 칸, LOD 1: 2칸마다 1개)
	var step_mul: int = 1 if k.lod == 0 else 2
	k.paint(mullion_col, 0.30, metal_val, 0.14)
	for i: int in range(1, bays_x, step_mul):
		var tx: float = cx - w * 0.5 + float(i) * (w / float(bays_x))
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(fin_w, h_total, fin_proj + 0.12), Vector3(tx, y0 + h_total * 0.5, cz + sz * (d * 0.5 + fin_proj * 0.35)), 0.0)
	for j: int in range(1, bays_z, step_mul):
		var tz: float = cz - d * 0.5 + float(j) * (d / float(bays_z))
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(fin_proj + 0.12, h_total, fin_w), Vector3(cx + sx * (w * 0.5 + fin_proj * 0.35), y0 + h_total * 0.5, tz), 0.0)

	# 야간 점등 창 패치 (꺼진 창은 안쪽 코어를 그대로 써서 삼각형을 절반 이상 절약!)
	var win_h: float = maxf(0.6, floor_h - spandrel_h - 0.08)
	var bay_wx: float = w / float(bays_x)
	var bay_wz: float = d / float(bays_z)
	# LOD 0 전용: 층별 유리 중간 얇은 수평 창살(트랜섬)로 고층 파사드 정밀도 향상
	if k.lod == 0:
		k.paint(mullion_col, 0.34, metal_val, 0.14)
		for f: int in range(floors):
			if f == mech_floor:
				continue
			var ty: float = y0 + float(f) * floor_h + floor_h * 0.62
			k.box(Vector3(w + fin_proj * 0.6, 0.07, d + fin_proj * 0.6), Vector3(cx, ty, cz), 0.0)
	for f: int in range(floors):
		if f == mech_floor:
			continue
		var wy: float = y0 + float(f) * floor_h + floor_h * 0.5
		if k.lod == 1:
			# LOD 1: 층별 점등 구간 1~2개만
			if office_lit(seed_val, f, 0, lit_ratio * 1.15):
				set_glass(k, true, glass_style, 0.22)
				k.box(Vector3(w * 0.55, win_h, 0.04), Vector3(cx - w * 0.12, wy, cz - d * 0.5 + 0.05), 0.0)
				k.box(Vector3(w * 0.45, win_h, 0.04), Vector3(cx + w * 0.14, wy, cz + d * 0.5 - 0.05), 0.0)
			if office_lit(seed_val + 7, f, 1, lit_ratio * 1.15):
				set_glass(k, true, glass_style, 0.22)
				k.box(Vector3(0.04, win_h, d * 0.52), Vector3(cx - w * 0.5 + 0.05, wy, cz + d * 0.10), 0.0)
				k.box(Vector3(0.04, win_h, d * 0.48), Vector3(cx + w * 0.5 - 0.05, wy, cz - d * 0.12), 0.0)
			continue
		# LOD 0: 개별 오피스 창 점등
		for sz_i: int in range(2):
			var sz: float = -1.0 if sz_i == 0 else 1.0
			for b: int in range(bays_x):
				if office_lit(seed_val + sz_i * 19, f, b, lit_ratio):
					var bx: float = cx - w * 0.5 + (float(b) + 0.5) * bay_wx
					set_glass(k, true, glass_style, 0.24)
					k.box(Vector3(bay_wx - fin_w * 0.8, win_h, 0.04), Vector3(bx, wy, cz + sz * (d * 0.5 - 0.04)), 0.0)
		for sx_i: int in range(2):
			var sx: float = -1.0 if sx_i == 0 else 1.0
			for b: int in range(bays_z):
				if office_lit(seed_val + 41 + sx_i * 19, f, b, lit_ratio):
					var bz: float = cz - d * 0.5 + (float(b) + 0.5) * bay_wz
					set_glass(k, true, glass_style, 0.24)
					k.box(Vector3(0.04, win_h, bay_wz - fin_w * 0.8), Vector3(cx + sx * (w * 0.5 - 0.04), wy, bz), 0.0)


static func _face_pt(cx: float, cz: float, is_z_face: bool, dir: float, dist_n: float, along: float, y: float) -> Vector3:
	if is_z_face:
		return Vector3(cx + along, y, cz + dir * dist_n)
	return Vector3(cx + dir * dist_n, y, cz + along)


# ===== 처마 돌림띠 (3단 건축 코니스) =====
static func cornice(k: MeshKit, cx: float, cz: float, w: float, d: float, y: float, h: float, col: Color, overhang: float = 0.34, dentils: bool = true) -> void:
	k.paint(col, 0.62, 0.0, 0.28)
	if k.lod >= 1:
		k.box(Vector3(w + overhang * 2.0, h, d + overhang * 2.0), Vector3(cx, y + h * 0.5, cz), 0.0)
		return
	k.box(Vector3(w + overhang * 0.7, h * 0.28, d + overhang * 0.7), Vector3(cx, y + h * 0.14, cz), 0.0)
	if dentils:
		var dy: float = y + h * 0.46
		var dh: float = h * 0.34
		var step: float = 0.65
		var nx: int = maxi(2, int((w + overhang) / step))
		for i: int in range(nx):
			var x: float = cx - w * 0.5 + (float(i) + 0.5) * (w / float(nx))
			for sz: float in [-1.0, 1.0]:
				k.box(Vector3(0.18, dh, overhang * 0.65), Vector3(x, dy, cz + sz * (d * 0.5 + overhang * 0.32)), 0.0)
		var nz: int = maxi(2, int((d + overhang) / step))
		for i: int in range(nz):
			var z: float = cz - d * 0.5 + (float(i) + 0.5) * (d / float(nz))
			for sx: float in [-1.0, 1.0]:
				k.box(Vector3(overhang * 0.65, dh, 0.18), Vector3(cx + sx * (w * 0.5 + overhang * 0.32), dy, z), 0.0)
	k.box(Vector3(w + overhang * 2.0, h * 0.38, d + overhang * 2.0), Vector3(cx, y + h * 0.81, cz), 0.025)


# ===== 평지붕 옥상 난간(파라펫)과 바닥 슬래브 =====
static func flat_roof_parapet(k: MeshKit, cx: float, cz: float, w: float, d: float, y: float, parapet_h: float, wall_col: Color, cap_col: Color, deck_col: Color = ROOF_TAR) -> void:
	k.paint(deck_col, 0.88, 0.0, 0.45)
	k.box(Vector3(w - 0.12, 0.16, d - 0.12), Vector3(cx, y + 0.08, cz), 0.0)
	if k.lod >= 1:
		k.paint(wall_col, 0.72, 0.0, 0.3)
		k.box(Vector3(w, parapet_h, d), Vector3(cx, y + parapet_h * 0.5, cz), 0.0)
		return
	var t: float = 0.30
	k.paint(wall_col, 0.74, 0.0, 0.32)
	k.box(Vector3(w, parapet_h, t), Vector3(cx, y + parapet_h * 0.5, cz - d * 0.5 + t * 0.5), 0.0)
	k.box(Vector3(w, parapet_h, t), Vector3(cx, y + parapet_h * 0.5, cz + d * 0.5 - t * 0.5), 0.0)
	k.box(Vector3(t, parapet_h, d - t * 2.0), Vector3(cx - w * 0.5 + t * 0.5, y + parapet_h * 0.5, cz), 0.0)
	k.box(Vector3(t, parapet_h, d - t * 2.0), Vector3(cx + w * 0.5 - t * 0.5, y + parapet_h * 0.5, cz), 0.0)
	k.paint(cap_col, 0.58, 0.0, 0.25)
	var ct: float = t + 0.10
	var ch: float = 0.11
	var cy: float = y + parapet_h + ch * 0.5
	k.box(Vector3(w + 0.10, ch, ct), Vector3(cx, cy, cz - d * 0.5 + t * 0.5), 0.0)
	k.box(Vector3(w + 0.10, ch, ct), Vector3(cx, cy, cz + d * 0.5 - t * 0.5), 0.0)
	k.box(Vector3(ct, ch, d - t * 2.0), Vector3(cx - w * 0.5 + t * 0.5, cy, cz), 0.0)
	k.box(Vector3(ct, ch, d - t * 2.0), Vector3(cx + w * 0.5 - t * 0.5, cy, cz), 0.0)


# ===== 박공지붕 (완전 볼록 2경사판 + 삼각 박공벽) =====
static func gable_roof(
	k: MeshKit,
	cx: float,
	cz: float,
	w: float,
	d: float,
	y0: float,
	rise: float,
	roof_col: Color,
	gable_wall_col: Color,
	trim_col: Color = TRIM_WHITE,
	axis: String = "z",
	eave: float = 0.42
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
	var thick: float = 0.20
	var roof_len: float = span_l + eave * 2.0

	k.paint(gable_wall_col, 0.80, 0.0, 0.28)
	k.extrude([Vector2(-hw, y0), Vector2(hw, y0), Vector2(0.0, y0 + rise)], -hl, hl, 0.3)

	var mid_x_abs: float = ohw * 0.5
	var mid_y: float = y0 + (rise - eave_drop) * 0.5 + thick * 0.55
	k.paint(roof_col, 0.72, 0.04, 0.35)
	for sx: float in [-1.0, 1.0]:
		var rkeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x_abs, mid_y, 0.0))
		k.box(Vector3(slope_len + 0.10, thick, roof_len), Vector3.ZERO, 0.0)
		k.xf = rkeep

	if k.lod == 0:
		k.paint(roof_col.darkened(0.20), 0.65, 0.05, 0.30)
		k.box(Vector3(0.26, 0.18, roof_len + 0.06), Vector3(0.0, y0 + rise + thick * 0.85, 0.0), 0.02)
		k.paint(trim_col, 0.55, 0.0, 0.16)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, 0.20, roof_len + 0.04), Vector3(sx * (ohw + 0.02), y0 - eave_drop + 0.08, 0.0), 0.0)
			for sz: float in [-1.0, 1.0]:
				var bkeep: Transform3D = k.xf
				k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x_abs, mid_y - 0.04, sz * (hl + eave - 0.02)))
				k.box(Vector3(slope_len + 0.10, 0.22, 0.07), Vector3.ZERO, 0.0)
				k.xf = bkeep
		if slope_len > 1.8:
			k.paint(roof_col.darkened(0.14), 0.74, 0.0, 0.35)
			var nribs: int = clampi(int(span_l / 1.35), 4, 10)
			for i: int in range(nribs):
				var rz: float = -hl - eave * 0.72 + (float(i) + 0.5) * ((span_l + eave * 1.44) / float(nribs))
				for sx: float in [-1.0, 1.0]:
					var rkeep: Transform3D = k.xf
					k.xf = k.xf * Transform3D(Basis(Vector3.FORWARD, sx * ang), Vector3(sx * mid_x_abs, mid_y + thick * 0.52, rz))
					k.box(Vector3(slope_len + 0.06, 0.045, 0.06), Vector3.ZERO, 0.0)
					k.xf = rkeep

	k.xf = keep


# ===== 모임지붕 (Hip Roof) =====
static func hip_roof(k: MeshKit, cx: float, cz: float, w: float, d: float, y0: float, rise: float, roof_col: Color, trim_col: Color = TRIM_WHITE, eave: float = 0.42) -> void:
	var ow: float = w + eave * 2.0
	var od: float = d + eave * 2.0
	var inset: float = minf(ow, od) * 0.42
	var tw: float = maxf(0.18, ow - inset * 2.0)
	var td: float = maxf(0.18, od - inset * 2.0)
	if k.lod == 0:
		k.paint(trim_col, 0.58, 0.0, 0.18)
		k.box(Vector3(ow + 0.06, 0.16, od + 0.06), Vector3(cx, y0 + 0.04, cz), 0.0)
	k.paint(roof_col, 0.72, 0.05, 0.35)
	var r0: Array = [
		Vector3(cx - ow * 0.5, y0 + 0.10, cz - od * 0.5),
		Vector3(cx + ow * 0.5, y0 + 0.10, cz - od * 0.5),
		Vector3(cx + ow * 0.5, y0 + 0.10, cz + od * 0.5),
		Vector3(cx - ow * 0.5, y0 + 0.10, cz + od * 0.5)
	]
	var r1: Array = [
		Vector3(cx - tw * 0.5, y0 + rise, cz - td * 0.5),
		Vector3(cx + tw * 0.5, y0 + rise, cz - td * 0.5),
		Vector3(cx + tw * 0.5, y0 + rise, cz + td * 0.5),
		Vector3(cx - tw * 0.5, y0 + rise, cz + td * 0.5)
	]
	k.loft([r0, r1], true, true, true, 0.35)
	if k.lod == 0:
		k.paint(roof_col.darkened(0.18), 0.65, 0.05, 0.28)
		k.box(Vector3(tw + 0.16, 0.14, td + 0.16), Vector3(cx, y0 + rise + 0.04, cz), 0.02)


# ===== 맨사드 지붕 =====
static func mansard_roof(k: MeshKit, cx: float, cz: float, w: float, d: float, y0: float, h: float, roof_col: Color, trim_col: Color, dormers_x: int = 3, dormers_z: int = 2, seed_val: int = 11) -> void:
	var inset: float = minf(w, d) * 0.14
	var tw: float = w - inset * 2.0
	var td: float = d - inset * 2.0
	k.paint(roof_col, 0.62, 0.12, 0.32)
	var r0: Array = [
		Vector3(cx - w * 0.5, y0, cz - d * 0.5),
		Vector3(cx + w * 0.5, y0, cz - d * 0.5),
		Vector3(cx + w * 0.5, y0, cz + d * 0.5),
		Vector3(cx - w * 0.5, y0, cz + d * 0.5)
	]
	var r1: Array = [
		Vector3(cx - tw * 0.5, y0 + h, cz - td * 0.5),
		Vector3(cx + tw * 0.5, y0 + h, cz - td * 0.5),
		Vector3(cx + tw * 0.5, y0 + h, cz + td * 0.5),
		Vector3(cx - tw * 0.5, y0 + h, cz + td * 0.5)
	]
	k.loft([r0, r1], true, true, true, 0.35)
	if k.lod >= 1:
		return
	k.paint(trim_col, 0.45, 0.35, 0.2)
	k.box(Vector3(tw + 0.14, 0.18, td + 0.14), Vector3(cx, y0 + h + 0.09, cz), 0.02)
	var dh: float = minf(h * 0.62, 1.48)
	var dw: float = 0.98
	var dy: float = y0 + h * 0.44
	for i: int in range(dormers_x):
		var tx: float = cx - tw * 0.42 + (float(i) + 0.5) * (tw * 0.84 / float(maxi(1, dormers_x)))
		for sz: float in [-1.0, 1.0]:
			dormer(k, Vector3(tx, dy, cz + sz * (d * 0.5 - inset * 0.35)), 0.0 if sz < 0.0 else PI, dw, dh, inset + 0.55, trim_col, roof_col, hash_lit(seed_val, 9, i + (10 if sz > 0 else 0), 0.4))
	for i: int in range(dormers_z):
		var tz: float = cz - td * 0.42 + (float(i) + 0.5) * (td * 0.84 / float(maxi(1, dormers_z)))
		for sx: float in [-1.0, 1.0]:
			dormer(k, Vector3(cx + sx * (w * 0.5 - inset * 0.35), dy, tz), PI * 0.5 if sx < 0.0 else -PI * 0.5, dw, dh, inset + 0.55, trim_col, roof_col, hash_lit(seed_val + 3, 9, i + (10 if sx > 0 else 0), 0.4))


# ===== 지붕창(도머) =====
static func dormer(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, depth: float, wall_col: Color, roof_col: Color, is_lit: bool) -> void:
	if k.lod >= 1:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(wall_col, 0.72, 0.0, 0.22)
	k.box(Vector3(w, h, depth), Vector3(0.0, 0.0, depth * 0.35), 0.0)
	window_unit(k, Vector3(0.0, -0.02, -depth * 0.15), 0.0, w * 0.64, h * 0.58, TRIM_WHITE, is_lit, 0, Color(0, 0, 0, 0), true)
	gable_roof(k, 0.0, depth * 0.35, w, depth, h * 0.48, h * 0.42, roof_col, wall_col, TRIM_WHITE, "z", 0.16)
	k.xf = keep


# ===== 벽돌 굴뚝과 굴뚝 화분 =====
static func chimney(k: MeshKit, pos: Vector3, w: float, d: float, h: float, col: Color = BRICK_RED, pots: int = 2) -> void:
	k.paint(col, 0.84, 0.0, 0.48)
	k.box(Vector3(w, h, d), pos + Vector3(0.0, h * 0.5, 0.0), 0.02 if k.lod == 0 else 0.0)
	if k.lod >= 1:
		return
	k.paint(LIMESTONE, 0.72, 0.0, 0.38)
	k.box(Vector3(w + 0.16, 0.14, d + 0.16), pos + Vector3(0.0, h + 0.07, 0.0), 0.0)
	k.paint(ROOF_TILE.darkened(0.15), 0.78, 0.0, 0.55)
	for i: int in range(pots):
		var off: float = 0.0 if pots == 1 else (float(i) - float(pots - 1) * 0.5) * (w * 0.48)
		k.cyl(0.10, 0.34, pos + Vector3(off, h + 0.30, 0.0), "y", 10)
		k.cyl(0.125, 0.07, pos + Vector3(off, h + 0.46, 0.0), "y", 10)


# ===== 아치 출입구 =====
static func arched_entrance(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, depth: float, stone_col: Color, door_col: Color = Color("#422818")) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	var arch_r: float = w * 0.5
	var side_h: float = maxf(1.4, h - arch_r)
	k.paint(stone_col, 0.65, 0.0, 0.26)
	var outer_p: Array = MeshKit.arch_profile(w + 0.72, 0.0, side_h, h + 0.36, 10 if k.lod == 0 else 5)
	k.extrude(outer_p, -depth * 0.5, depth * 0.5, 0.4)
	k.paint(Color("#191b1f"), 0.85, 0.0, 0.2)
	var inner_p: Array = MeshKit.arch_profile(w - 0.04, 0.04, side_h, h - 0.02, 10 if k.lod == 0 else 5)
	k.extrude(inner_p, -depth * 0.54, depth * 0.15, 0.4)
	k.paint(door_col, 0.55, 0.05, 0.2)
	k.box(Vector3(w * 0.86, minf(2.45, side_h), 0.12), Vector3(0.0, minf(2.45, side_h) * 0.5 + 0.06, -depth * 0.20), 0.0)
	set_glass(k, true, 0, 0.28)
	var fan_p: Array = MeshKit.arch_profile(w * 0.82, minf(2.45, side_h), side_h, h - 0.10, 8 if k.lod == 0 else 5)
	k.extrude(fan_p, -depth * 0.28, -depth * 0.16, 0.4)
	if k.lod == 0:
		k.paint(stone_col.lightened(0.08), 0.60, 0.0, 0.2)
		k.box(Vector3(0.32, 0.44, depth + 0.16), Vector3(0.0, h + 0.24, 0.0), 0.02)
		k.brass()
		for sx: float in [-0.14, 0.14]:
			k.box(Vector3(0.04, 0.32, 0.08), Vector3(sx, 1.15, -depth * 0.30), 0.0)
		k.paint(GRANITE, 0.72, 0.0, 0.35)
		for st: int in range(3):
			var sy: float = 0.07 + float(st) * 0.14
			var sd: float = 1.05 - float(st) * 0.28
			k.box(Vector3(w + 1.1 - float(st) * 0.12, 0.14, sd), Vector3(0.0, sy, -depth * 0.5 - sd * 0.5), 0.0)
		for sx: float in [-1.0, 1.0]:
			var lx: float = sx * (w * 0.5 + 0.52)
			k.iron()
			k.box(Vector3(0.14, 0.26, 0.18), Vector3(lx, 2.35, -depth * 0.5 - 0.10), 0.0)
			k.glow(Color("#ffe2a8"), 0.72, true)
			k.box(Vector3(0.11, 0.18, 0.12), Vector3(lx, 2.33, -depth * 0.5 - 0.16), 0.0)
	k.xf = keep


# ===== 1층 상점 진열창과 줄무늬 차양 =====
static func storefront_unit(k: MeshKit, pos: Vector3, rot_y: float, w: float, h: float, frame_col: Color, awning_a: Color, awning_b: Color, lit: bool = true) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(frame_col, 0.52, 0.08, 0.28)
	k.box(Vector3(w, 0.62, 0.30), Vector3(0.0, 0.31, 0.0), 0.0)
	k.box(Vector3(w + 0.10, 0.52, 0.36), Vector3(0.0, h - 0.26, -0.02), 0.02 if k.lod == 0 else 0.0)
	for sx: float in [-1.0, 1.0]:
		k.box(Vector3(0.28, h, 0.34), Vector3(sx * (w * 0.5 - 0.14), h * 0.5, 0.0), 0.0)
	set_glass(k, lit, 0, 0.34)
	k.box(Vector3(w - 0.52, h - 1.12, 0.08), Vector3(0.0, 0.62 + (h - 1.12) * 0.5, 0.10), 0.0)
	k.paint(frame_col.darkened(0.15), 0.5, 0.1, 0.25)
	k.box(Vector3(1.15, 2.25, 0.18), Vector3(0.0, 1.125, 0.06), 0.0)
	set_glass(k, lit, 0, 0.28)
	k.box(Vector3(0.86, 1.45, 0.06), Vector3(0.0, 1.42, 0.02), 0.0)

	var aw_y: float = h - 0.48
	var aw_d: float = 1.48
	var aw_drop: float = 0.56
	var slope_len: float = sqrt(aw_d * aw_d + aw_drop * aw_drop)
	var tilt: float = atan2(aw_drop, aw_d)
	if k.lod == 1:
		k.paint(awning_a, 0.76, 0.0, 0.22)
		var akeep: Transform3D = k.xf
		k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0.0, aw_y - aw_drop * 0.5, -0.18 - aw_d * 0.5))
		k.box(Vector3(w - 0.20, 0.14, slope_len), Vector3.ZERO, 0.0)
		k.xf = akeep
	else:
		var stripes: int = maxi(4, int(w / 0.56))
		var sw: float = (w - 0.24) / float(stripes)
		for i: int in range(stripes):
			var sx: float = -(w - 0.24) * 0.5 + (float(i) + 0.5) * sw
			k.paint(awning_a if i % 2 == 0 else awning_b, 0.78, 0.0, 0.20)
			var skeep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(sx, aw_y - aw_drop * 0.5, -0.18 - aw_d * 0.5))
			k.box(Vector3(sw + 0.005, 0.11, slope_len), Vector3.ZERO, 0.0)
			k.xf = skeep
			k.box(Vector3(sw + 0.005, 0.28, 0.07), Vector3(sx, aw_y - aw_drop - 0.14, -0.18 - aw_d), 0.0)
		k.iron()
		for sx: float in [-w * 0.44, w * 0.44]:
			k.tube([Vector3(sx, aw_y - 0.90, -0.16), Vector3(sx, aw_y - aw_drop - 0.02, -0.18 - aw_d * 0.88)], 0.032, 6)
	k.xf = keep


# ===== 현대 건물 1층 로비 =====
static func modern_lobby(k: MeshKit, cx: float, cz: float, w: float, d: float, h: float, col_mat: Color, canopy_col: Color, glass_style: int = 1, canopy_depth: float = 2.1) -> void:
	var inset: float = minf(1.2, minf(w, d) * 0.12)
	set_glass(k, true, glass_style, 0.26)
	k.box(Vector3(w - inset * 2.0, h - 0.15, d - inset * 2.0), Vector3(cx, h * 0.5, cz), 0.0)
	if k.lod >= 2:
		k.paint(col_mat, 0.65, 0.08, 0.25)
		k.box(Vector3(w, 0.45, d), Vector3(cx, h - 0.225, cz), 0.0)
		return
	k.paint(col_mat, 0.65, 0.08, 0.25)
	var cw: float = 0.55
	var nx: int = clampi(int(w / 3.4) + 1, 2, 7)
	var nz: int = clampi(int(d / 3.4) + 1, 2, 7)
	for i: int in range(nx):
		var x: float = cx - w * 0.5 + cw * 0.5 + float(i) * ((w - cw) / float(nx - 1))
		for sz: float in [-1.0, 1.0]:
			k.box(Vector3(cw, h, cw), Vector3(x, h * 0.5, cz + sz * (d * 0.5 - cw * 0.5)), 0.02 if k.lod == 0 else 0.0)
	for j: int in range(1, nz - 1):
		var z: float = cz - d * 0.5 + cw * 0.5 + float(j) * ((d - cw) / float(nz - 1))
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(cw, h, cw), Vector3(cx + sx * (w * 0.5 - cw * 0.5), h * 0.5, z), 0.02 if k.lod == 0 else 0.0)
	k.box(Vector3(w + 0.06, 0.42, d + 0.06), Vector3(cx, h - 0.21, cz), 0.0)
	var can_w: float = clampf(w * 0.46, 3.2, 8.5)
	var can_y: float = minf(h - 0.65, 3.35)
	var tile_lim: float = 14.85 if d > 14.0 else 6.85
	var eff_cd: float = minf(canopy_depth, maxf(0.95, tile_lim - (d * 0.5 - cz)))
	k.paint(canopy_col, 0.35, 0.65, 0.15)
	k.box(Vector3(can_w, 0.22, eff_cd), Vector3(cx, can_y, cz - d * 0.5 - eff_cd * 0.42), 0.02 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.glow(Color("#fff2d6"), 0.55, true)
		k.box(Vector3(can_w * 0.78, 0.05, eff_cd * 0.55), Vector3(cx, can_y - 0.12, cz - d * 0.5 - eff_cd * 0.42), 0.0)
		k.bright_steel()
		for sx: float in [-can_w * 0.38, can_w * 0.38]:
			k.tube([Vector3(cx + sx, h - 0.25, cz - d * 0.5), Vector3(cx + sx, can_y + 0.08, cz - d * 0.5 - eff_cd * 0.82)], 0.025, 6)
		k.paint(TRIM_ALUM, 0.28, 0.85, 0.1)
		k.cyl(1.15, 2.45, Vector3(cx, 1.225, cz - d * 0.5 + inset * 0.5), "y", 14)
		set_glass(k, true, glass_style, 0.30)
		k.cyl(1.18, 2.15, Vector3(cx, 1.225, cz - d * 0.5 + inset * 0.5), "y", 14)
		k.paint(TRIM_DARK, 0.35, 0.7, 0.15)
		var nlm: int = clampi(int(w / 1.8), 3, 10)
		for i: int in range(nlm):
			var lx: float = cx - (w - inset * 2.0) * 0.48 + (float(i) + 0.5) * ((w - inset * 2.0) * 0.96 / float(nlm))
			k.box(Vector3(0.06, h - 0.3, 0.08), Vector3(lx, h * 0.5, cz - d * 0.5 + inset - 0.02), 0.0)


# ===== 발코니 =====
static func balcony(k: MeshKit, pos: Vector3, rot_y: float, w: float, depth: float, slab_col: Color, rail_col: Color, glass_rail: bool = false) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(slab_col, 0.75, 0.0, 0.28)
	k.box(Vector3(w, 0.18, depth), Vector3(0.0, 0.09, -depth * 0.5), 0.0)
	if k.lod == 1:
		k.paint(rail_col, 0.45, 0.4, 0.2)
		k.box(Vector3(w, 0.96, 0.07), Vector3(0.0, 0.66, -depth + 0.05), 0.0)
		k.xf = keep
		return
	var rh: float = 1.05
	if glass_rail:
		k.paint(Color("#446b80"), 0.08, 0.35, 0.0)
		k.box(Vector3(w - 0.08, rh - 0.12, 0.05), Vector3(0.0, 0.18 + (rh - 0.12) * 0.5, -depth + 0.06), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, rh - 0.12, depth - 0.08), Vector3(sx * (w * 0.5 - 0.05), 0.18 + (rh - 0.12) * 0.5, -depth * 0.5), 0.0)
		k.paint(rail_col, 0.30, 0.75, 0.12)
		k.box(Vector3(w, 0.06, 0.08), Vector3(0.0, 0.18 + rh, -depth + 0.06), 0.0)
	else:
		k.paint(rail_col, 0.52, 0.45, 0.25)
		k.box(Vector3(w, 0.06, 0.06), Vector3(0.0, 0.18 + rh, -depth + 0.05), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, 0.06, depth), Vector3(sx * (w * 0.5 - 0.04), 0.18 + rh, -depth * 0.5), 0.0)
			k.box(Vector3(0.06, rh, 0.06), Vector3(sx * (w * 0.5 - 0.04), 0.18 + rh * 0.5, -depth + 0.05), 0.0)
		var nbars: int = maxi(3, int(w / 0.38))
		for i: int in range(1, nbars):
			var bx: float = -w * 0.5 + float(i) * (w / float(nbars))
			k.box(Vector3(0.03, rh, 0.03), Vector3(bx, 0.18 + rh * 0.5, -depth + 0.05), 0.0)
		k.box(Vector3(w, 0.035, 0.035), Vector3(0.0, 0.18 + rh * 0.25, -depth + 0.05), 0.0)
	k.xf = keep


# ===== 외벽 철제 비상계단 =====
static func fire_escape(k: MeshKit, pos: Vector3, rot_y: float, floors: int, floor_h: float, w: float = 2.6, depth: float = 1.05) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.iron()
	for f: int in range(floors):
		var fy: float = float(f) * floor_h
		k.box(Vector3(w, 0.08, depth), Vector3(0.0, fy, -depth * 0.5), 0.0)
		k.box(Vector3(w, 0.045, 0.045), Vector3(0.0, fy + 0.96, -depth + 0.04), 0.0)
		for sx: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, 0.96, 0.05), Vector3(sx * (w * 0.5 - 0.04), fy + 0.48, -depth + 0.04), 0.0)
			k.box(Vector3(0.045, 0.045, depth), Vector3(sx * (w * 0.5 - 0.04), fy + 0.96, -depth * 0.5), 0.0)
		if k.lod == 0:
			for i: int in range(1, 6):
				var bx: float = -w * 0.5 + float(i) * (w / 6.0)
				k.box(Vector3(0.025, 0.92, 0.025), Vector3(bx, fy + 0.46, -depth + 0.04), 0.0)
			if f < floors - 1:
				var dir: float = 1.0 if f % 2 == 0 else -1.0
				var p0 := Vector3(-dir * (w * 0.34), fy + 0.05, -depth * 0.65)
				var p1 := Vector3(dir * (w * 0.34), fy + floor_h - 0.05, -depth * 0.65)
				k.tube([p0 + Vector3(0, 0, -0.18), p1 + Vector3(0, 0, -0.18)], 0.032, 5)
				k.tube([p0 + Vector3(0, 0, 0.18), p1 + Vector3(0, 0, 0.18)], 0.032, 5)
				k.tube([p0 + Vector3(0, 0.85, -0.18), p1 + Vector3(0, 0.85, -0.18)], 0.022, 5)
				for st: int in range(1, 7):
					var t: float = float(st) / 7.0
					k.box(Vector3(0.24, 0.035, 0.38), p0.lerp(p1, t), 0.0)
	if k.lod == 0:
		for sx: float in [-0.18, 0.18]:
			k.tube([Vector3(sx, -1.6, -depth * 0.82), Vector3(sx, 0.95, -depth * 0.82)], 0.024, 5)
		for r: int in range(7):
			k.box(Vector3(0.38, 0.025, 0.03), Vector3(0.0, -1.45 + float(r) * 0.34, -depth * 0.82), 0.0)
	k.xf = keep


# ===== 옥상 목재 물탱크 =====
static func water_tank(k: MeshKit, pos: Vector3, scale: float = 1.0) -> void:
	if k.lod >= 2:
		return
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.from_scale(Vector3.ONE * scale), pos)
	var leg_h: float = 1.75
	k.iron()
	var leg_r: float = 0.82
	var leg_top: float = 0.68
	var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	if k.lod == 0:
		for c: Vector2 in corners:
			k.tube([Vector3(c.x * leg_r, 0.0, c.y * leg_r), Vector3(c.x * leg_top, leg_h, c.y * leg_top)], 0.055, 6)
		for i: int in range(4):
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			k.tube([Vector3(a.x * leg_r * 0.92, 0.25, a.y * leg_r * 0.92), Vector3(b.x * leg_top * 0.95, leg_h - 0.1, b.y * leg_top * 0.95)], 0.028, 5)
		k.cyl(0.11, leg_h, Vector3(0.0, leg_h * 0.5, 0.0), "y", 8)
	else:
		k.box(Vector3(1.3, leg_h, 1.3), Vector3(0.0, leg_h * 0.5, 0.0), 0.0)
	k.box(Vector3(1.65, 0.12, 1.65), Vector3(0.0, leg_h, 0.0), 0.0)
	var tank_r: float = 0.95
	var tank_h: float = 1.95
	k.wood(Color("#785535"))
	k.cyl(tank_r, tank_h, Vector3(0.0, leg_h + 0.06 + tank_h * 0.5, 0.0), "y", 16 if k.lod == 0 else 8)
	if k.lod == 0:
		k.iron()
		for i: int in range(4):
			k.cyl(tank_r + 0.025, 0.05, Vector3(0.0, leg_h + 0.32 + float(i) * 0.48, 0.0), "y", 16)
	k.paint(ROOF_SLATE, 0.70, 0.1, 0.4)
	k.cone(tank_r + 0.14, 0.04, 0.85, Vector3(0.0, leg_h + 0.06 + tank_h + 0.42, 0.0), "y", 16 if k.lod == 0 else 8)
	k.xf = keep


# ===== 옥상 승강기탑 / 계단실 =====
static func rooftop_penthouse(k: MeshKit, pos: Vector3, size: Vector3, wall_col: Color, cap_col: Color = CONC_LIGHT) -> void:
	k.paint(wall_col, 0.76, 0.0, 0.35)
	k.box(size, pos + Vector3(0.0, size.y * 0.5, 0.0), 0.02 if k.lod == 0 else 0.0)
	if k.lod >= 1:
		return
	k.paint(cap_col, 0.62, 0.0, 0.25)
	k.box(Vector3(size.x + 0.18, 0.14, size.z + 0.18), pos + Vector3(0.0, size.y + 0.07, 0.0), 0.0)
	k.paint(TRIM_DARK, 0.55, 0.5, 0.35)
	k.box(Vector3(0.92, 2.05, 0.08), pos + Vector3(0.0, 1.025, -size.z * 0.5 - 0.02), 0.0)
	k.steel()
	k.box(Vector3(minf(1.2, size.x * 0.45), 0.55, 0.08), pos + Vector3(0.0, size.y * 0.72, size.z * 0.5 + 0.02), 0.0)


# ===== 옥상 공조기(HVAC) =====
static func rooftop_hvac(k: MeshKit, pos: Vector3, w: float = 2.4, h: float = 1.15, d: float = 1.6) -> void:
	if k.lod >= 1:
		return
	k.paint(Color("#9aa0a6"), 0.52, 0.45, 0.35)
	k.box(Vector3(w, h, d), pos + Vector3(0.0, h * 0.5, 0.0), 0.02)
	k.iron()
	var nfans: int = 2 if w >= 1.8 else 1
	for i: int in range(nfans):
		var fx: float = 0.0 if nfans == 1 else (float(i) - 0.5) * (w * 0.48)
		k.cyl(minf(d * 0.34, 0.42), 0.12, pos + Vector3(fx, h + 0.06, 0.0), "y", 10)
	k.paint(Color("#5c636a"), 0.55, 0.5, 0.35)
	for s: int in range(3):
		k.box(Vector3(w * 0.78, 0.08, 0.06), pos + Vector3(0.0, 0.30 + float(s) * 0.24, -d * 0.5 - 0.02), 0.0)
	k.steel()
	k.box(Vector3(0.45, 0.38, 0.95), pos + Vector3(w * 0.5 + 0.22, 0.32, 0.0), 0.0)


# ===== 유기적 가로수 / 공원 나무 =====
static func tree_organic(k: MeshKit, pos: Vector3, height: float = 6.8, crown_r: float = 2.4, seed_val: int = 7, leaf_a: Color = FOLIAGE_A, leaf_b: Color = FOLIAGE_B) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis.IDENTITY, pos)
	var trunk_h: float = height * 0.44
	var trunk_r: float = clampf(height * 0.036, 0.12, 0.34)
	k.wood(Color("#4c3626"))
	k.cone(trunk_r * 1.25, trunk_r * 0.68, trunk_h, Vector3(0.0, trunk_h * 0.5, 0.0), "y", 7 if k.lod == 0 else 5)

	if k.lod >= 1:
		var seg: int = 6 if k.lod == 1 else 5
		k.paint(leaf_a, 0.90, 0.0, 0.18)
		k.ball(crown_r * 0.88, Vector3(0.0, trunk_h + crown_r * 0.65, 0.0), seg, Vector3(1.0, 0.85, 1.0))
		if k.lod == 1:
			k.paint(leaf_b, 0.90, 0.0, 0.15)
			k.ball(crown_r * 0.62, Vector3(crown_r * 0.24, trunk_h + crown_r * 1.12, -crown_r * 0.16), seg, Vector3(1.0, 0.82, 1.0))
			k.paint(leaf_a.darkened(0.15), 0.90, 0.0, 0.15)
			k.ball(crown_r * 0.56, Vector3(-crown_r * 0.28, trunk_h + crown_r * 0.85, crown_r * 0.20), seg, Vector3(1.0, 0.82, 1.0))
		k.xf = keep
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + rng.randf_range(-0.25, 0.25)
		var out_r: float = crown_r * rng.randf_range(0.42, 0.62)
		var tip_y: float = trunk_h + crown_r * rng.randf_range(0.55, 0.95)
		k.wood(Color("#543d2b"))
		k.tube([
			Vector3(0.0, trunk_h * 0.78, 0.0),
			Vector3(cos(a) * out_r * 0.55, trunk_h + (tip_y - trunk_h) * 0.5, sin(a) * out_r * 0.55),
			Vector3(cos(a) * out_r, tip_y, sin(a) * out_r)
		], trunk_r * 0.42, 5)

	var leaf_c: Color = leaf_a.darkened(0.18)
	for i: int in range(11):
		var ring_t: float = float(i) / 11.0
		var ang: float = float(i) * 2.39996 + rng.randf_range(-0.2, 0.2)
		var dist: float = crown_r * (0.10 if i == 0 else (0.58 * sqrt(ring_t)))
		var cy: float = trunk_h + crown_r * (1.16 if i == 0 else rng.randf_range(0.42, 1.12))
		var cr: float = crown_r * (0.48 if i == 0 else rng.randf_range(0.32, 0.50))
		var col: Color = leaf_b if i % 3 == 0 else (leaf_a if i % 3 == 1 else leaf_c)
		k.paint(col, 0.90, 0.0, 0.16)
		var sq := Vector3(rng.randf_range(0.86, 1.16), rng.randf_range(0.68, 0.90), rng.randf_range(0.86, 1.16))
		k.ball(cr, Vector3(cos(ang) * dist, cy, sin(ang) * dist), 7, sq)
	k.xf = keep


# ===== 작은 관목 =====
static func bush(k: MeshKit, pos: Vector3, r: float = 0.65, seed_val: int = 3, col: Color = FOLIAGE_B) -> void:
	if k.lod >= 1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(3):
		var a: float = TAU * float(i) / 3.0
		var off := Vector3(cos(a) * r * 0.35, r * rng.randf_range(0.35, 0.55), sin(a) * r * 0.35) if i > 0 else Vector3(0.0, r * 0.52, 0.0)
		k.paint(col if i % 2 == 0 else col.darkened(0.16), 0.90, 0.0, 0.15)
		k.ball(r * rng.randf_range(0.55, 0.78), pos + off, 6, Vector3(1.1, 0.78, 1.1))


# ===== 재사용 거리 소품: 1950 가로등 / 2000 가로등 / 벤치 =====
static func lamp_1950_unit(k: MeshKit, pos: Vector3, rot_y: float = 0.0, h: float = 4.6) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.iron()
	if k.lod >= 2:
		k.cyl(0.11, h, Vector3(0.0, h * 0.5, 0.0), "y", 6)
		k.glow(Color("#ffe4a8"), 0.82, true)
		k.ball(0.24, Vector3(0.0, h + 0.16, 0.0), 6)
		k.xf = keep
		return
	k.lathe([
		[0.0, 0.28], [0.16, 0.26], [0.22, 0.21], [0.75, 0.17],
		[0.85, 0.20], [0.95, 0.13], [h * 0.82, 0.08], [h * 0.86, 0.12], [h * 0.92, 0.075]
	], Vector3.ZERO, "y", 10 if k.lod == 0 else 6, 0.5)
	var arm_z: float = -0.68
	k.tube([
		Vector3(0.0, h * 0.88, 0.0),
		Vector3(0.0, h * 0.98, arm_z * 0.45),
		Vector3(0.0, h * 0.96, arm_z)
	], 0.036, 7 if k.lod == 0 else 5)
	if k.lod == 0:
		k.tube([
			Vector3(0.0, h * 0.74, -0.06),
			Vector3(0.0, h * 0.84, arm_z * 0.42),
			Vector3(0.0, h * 0.94, arm_z * 0.78)
		], 0.022, 6)
	k.lathe([[0.0, 0.26], [0.14, 0.16], [0.26, 0.05], [0.40, 0.01]], Vector3(0.0, h * 0.94, arm_z), "y", 8 if k.lod == 0 else 6)
	k.glow(Color("#ffe2a0"), 0.85, true)
	k.lathe([[-0.36, 0.11], [-0.26, 0.17], [-0.02, 0.21]], Vector3(0.0, h * 0.94, arm_z), "y", 8 if k.lod == 0 else 6)
	k.iron()
	k.cyl(0.11, 0.07, Vector3(0.0, h * 0.94 - 0.39, arm_z), "y", 8 if k.lod == 0 else 6)
	k.xf = keep


static func lamp_2000_unit(k: MeshKit, pos: Vector3, rot_y: float = 0.0, h: float = 6.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	k.paint(TRIM_ALUM, 0.32, 0.82, 0.15)
	if k.lod >= 2:
		k.cyl(0.09, h, Vector3(0.0, h * 0.5, 0.0), "y", 6)
		k.box(Vector3(0.28, 0.12, 0.95), Vector3(0.0, h, -0.45), 0.0)
		k.glow(Color("#e8f2ff"), 0.85, true)
		k.box(Vector3(0.24, 0.06, 0.55), Vector3(0.0, h - 0.08, -0.62), 0.0)
		k.xf = keep
		return
	k.lathe([[0.0, 0.18], [0.22, 0.15], [0.30, 0.11], [h * 0.82, 0.065]], Vector3.ZERO, "y", 12 if k.lod == 0 else 6, 0.7)
	k.tube([
		Vector3(0.0, h * 0.80, 0.0),
		Vector3(0.0, h * 0.93, -0.22),
		Vector3(0.0, h * 1.00, -0.78),
		Vector3(0.0, h * 0.99, -1.35)
	], 0.052, 8 if k.lod == 0 else 5)
	k.paint(Color("#4c535b"), 0.36, 0.75, 0.15)
	k.box(Vector3(0.32, 0.09, 0.72), Vector3(0.0, h * 0.99, -1.55), 0.02 if k.lod == 0 else 0.0)
	k.glow(Color("#edf5ff"), 0.88, true)
	k.box(Vector3(0.24, 0.04, 0.56), Vector3(0.0, h * 0.99 - 0.055, -1.58), 0.0)
	k.xf = keep


static func bench_unit(k: MeshKit, pos: Vector3, rot_y: float = 0.0) -> void:
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, rot_y), pos)
	if k.lod >= 2:
		k.wood(TIMBER_WARM)
		k.box(Vector3(2.0, 0.46, 0.58), Vector3(0.0, 0.23, 0.0), 0.0)
		k.box(Vector3(2.0, 0.42, 0.08), Vector3(0.0, 0.64, 0.26), 0.0)
		k.xf = keep
		return
	k.iron()
	var legs: Array = [-0.82, 0.0, 0.82] if k.lod == 0 else [-0.82, 0.82]
	for lx: float in legs:
		k.box(Vector3(0.06, 0.44, 0.07), Vector3(lx, 0.22, -0.22), 0.01 if k.lod == 0 else 0.0)
		k.box(Vector3(0.06, 0.44, 0.07), Vector3(lx, 0.22, 0.22), 0.01 if k.lod == 0 else 0.0)
		k.box(Vector3(0.055, 0.06, 0.52), Vector3(lx, 0.43, 0.0), 0.0)
		k.tube([Vector3(lx, 0.42, 0.22), Vector3(lx, 0.88, 0.34)], 0.03, 6 if k.lod == 0 else 4)
		if absf(lx) > 0.5 and k.lod == 0:
			k.tube([
				Vector3(lx, 0.44, -0.22),
				Vector3(lx, 0.64, -0.18),
				Vector3(lx, 0.66, 0.06),
				Vector3(lx, 0.62, 0.26)
			], 0.026, 6)
	k.wood(TIMBER_WARM)
	if k.lod == 0:
		for i: int in range(4):
			var sz: float = -0.21 + float(i) * 0.135
			k.box(Vector3(2.05, 0.04, 0.105), Vector3(0.0, 0.47, sz), 0.008)
		for i: int in range(3):
			var by: float = 0.58 + float(i) * 0.135
			var bz: float = 0.25 + float(i) * 0.036
			var bkeep: Transform3D = k.xf
			k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0.0, by, bz))
			k.box(Vector3(2.05, 0.105, 0.038), Vector3.ZERO, 0.008)
			k.xf = bkeep
	else:
		k.box(Vector3(2.02, 0.05, 0.52), Vector3(0.0, 0.47, 0.0), 0.0)
		k.box(Vector3(2.02, 0.38, 0.05), Vector3(0.0, 0.72, 0.28), 0.0)
	k.xf = keep


# ===== 울타리 =====
static func fence_segment(k: MeshKit, a: Vector3, b: Vector3, h: float = 0.92, col: Color = TRIM_WHITE, picket: bool = true, spacing: float = 0.42) -> void:
	if k.lod >= 1:
		return
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.2:
		return
	var mid: Vector3 = (a + b) * 0.5
	var ang: float = atan2(d.x, d.z)
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, ang), mid)
	k.paint(col, 0.72, 0.0, 0.22)
	if not picket:
		k.box(Vector3(0.18, h, length), Vector3(0.0, h * 0.5, 0.0), 0.0)
	else:
		k.box(Vector3(0.06, 0.06, length), Vector3(0.0, h * 0.28, 0.0), 0.0)
		k.box(Vector3(0.06, 0.06, length), Vector3(0.0, h * 0.76, 0.0), 0.0)
		for sz: float in [-length * 0.5, length * 0.5]:
			k.box(Vector3(0.12, h + 0.10, 0.12), Vector3(0.0, (h + 0.10) * 0.5, sz), 0.0)
		var n: int = maxi(2, int(length / spacing))
		for i: int in range(1, n):
			var pz: float = -length * 0.5 + float(i) * (length / float(n))
			k.box(Vector3(0.035, h, 0.10), Vector3(0.0, h * 0.5, pz), 0.0)
	k.xf = keep


# ===== 등록 및 빌드 위임 =====
static func names() -> Array:
	var out: Array = []
	out.append_array(M2.names())
	out.append_array(M3.names())
	out.append_array(M4.names())
	out.append_array(M5.names())
	out.append_array(M6.names())
	return out


static func build(id: String, lod: int) -> MeshKit:
	for mod: GDScript in [M2, M3, M4, M5, M6]:
		var k: MeshKit = mod.call("build", id, lod)
		if k != null:
			return k
	return MeshKit.new(lod)
