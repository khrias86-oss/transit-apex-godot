class_name PeopleModels
extends RefCounted

# 가까이서 보아도 자연스러운 시대별 사람 모형 12종.
# 1950년대 4종(person_1950_a~d), 오늘날 6종(person_mod_a~f), 우주복 2종(person_space_a~b).
# 단위: 미터, 앞: -Z, 위: +Y, 원점: 바닥(y=0) 가운데.
# 겉옷(또는 우주복 포인트 띠)에 livery(1)을 써서 개체마다 다른 옷 색을 표현한다.
# 삼각형 예산: LOD 0 <= 2,500 / LOD 1 <= 400 (LOD 0의 25% 이하) / LOD 2 <= 120.

const ERA_1950: Array = ["person_1950_a", "person_1950_b", "person_1950_c", "person_1950_d"]
const ERA_MODERN: Array = ["person_mod_a", "person_mod_b", "person_mod_c", "person_mod_d", "person_mod_e", "person_mod_f"]
const ERA_SPACE: Array = ["person_space_a", "person_space_b"]

static var _cache: Dictionary = {}


static func names() -> Array:
	return [
		"person_1950_a", "person_1950_b", "person_1950_c", "person_1950_d",
		"person_mod_a", "person_mod_b", "person_mod_c", "person_mod_d", "person_mod_e", "person_mod_f",
		"person_space_a", "person_space_b",
	]


static func has_model(id: String) -> bool:
	return names().has(id)


static func pool_for(era: int, space: bool) -> Array:
	if space:
		return ERA_SPACE
	return ERA_1950 if era <= 2 else ERA_MODERN


static func mesh(id: String, lod: int) -> Mesh:
	if ModelLib.names().has(id):
		return ModelLib.mesh(id, lod)
	var key: String = "%s_lod%d" % [id, lod]
	if not _cache.has(key):
		_cache[key] = build(id, lod).commit()
	return _cache[key]


static func forget() -> void:
	_cache.clear()


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"person_1950_a": _person_1950_a(k)
		"person_1950_b": _person_1950_b(k)
		"person_1950_c": _person_1950_c(k)
		"person_1950_d": _person_1950_d(k)
		"person_mod_a": _person_mod_a(k)
		"person_mod_b": _person_mod_b(k)
		"person_mod_c": _person_mod_c(k)
		"person_mod_d": _person_mod_d(k)
		"person_mod_e": _person_mod_e(k)
		"person_mod_f": _person_mod_f(k)
		"person_space_a": _person_space_a(k)
		"person_space_b": _person_space_b(k)
	return k


# =========================================================================
# 공통 재질 도우미
# - model_pbr.gdshader에서 rough > 0.93이면 무광 알갱이(stuff=7)로 처리되어
#   울·니트·면 직물이 플라스틱 광택이나 콘크리트 줄눈 없이 부드럽게 보인다.
# - 단, 채도 높은 붉은 주황(r > g * 2.3)은 벽돌(stuff=1)이 되므로 피한다.
# =========================================================================

# 무광 직물(울·면·니트). livery 1/2도 rough=0.94로 플라스틱 반사를 없앤다
static func _coat_livery(k: MeshKit, which: int = 1, shade: float = 1.0, grime: float = 0.06) -> void:
	k.livery(which, 0.94, 0.0, grime, shade)


# 약간의 광택이 있는 합성섬유·방풍재킷·패딩용 livery
static func _sheen_livery(k: MeshKit, which: int = 1, shade: float = 1.0, grime: float = 0.05) -> void:
	k.livery(which, 0.46, 0.0, grime, shade)


# 무광 옷감(바지·스웨터·스카프·모자 천)
static func _fabric(k: MeshKit, color: Color, grime: float = 0.06) -> void:
	k.paint(color, 0.94, 0.0, grime)


# 피부(rough=0.94 -> stuff=7 무광 유기질. rough<0.55의 도장면 3m 격자 이음매가 얼굴 중앙에 생기는 현상을 방지)
static func _skin(k: MeshKit, color: Color) -> void:
	k.paint(color, 0.94, 0.0, 0.01)


# 머리카락(은은한 무광, 알갱이 과다 방지)
static func _hair(k: MeshKit, color: Color) -> void:
	k.paint(color, 0.94, 0.0, 0.04)


# 가죽(구두·서류가방·벨트)
static func _leather(k: MeshKit, color: Color, grime: float = 0.08) -> void:
	k.paint(color, 0.36, 0.0, grime)


# =========================================================================
# 공통 기하 도우미 (인체·옷·신발·가방)
# =========================================================================

# 두 점을 잇는 오른손 좌표계 직육면체 막대
static func _bar(k: MeshKit, a: Vector3, b: Vector3, w: float, d: float, bevel: float = 0.0) -> void:
	var diff: Vector3 = b - a
	var length: float = diff.length()
	if length < 0.001:
		return
	var dir: Vector3 = diff / length
	var ref: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(dir).normalized()
	var sz: Vector3 = sx.cross(dir).normalized()
	var keep: Transform3D = k.xf
	k.xf = k.xf * Transform3D(Basis(sx, dir, sz), (a + b) * 0.5)
	k.box(Vector3(w, length, d), Vector3.ZERO, bevel)
	k.xf = keep


# 여러 관절 점과 반지름을 부드럽게 잇는 타원/원형 팔·다리 로프트 (관절 틈 없음)
# pts: [Vector3, ...], rads: [float 또는 Vector2(rx, rz), ...]
static func _limb_loft(k: MeshKit, pts: Array, rads: Array, n: int = 8, cap_a: bool = true, cap_b: bool = true) -> void:
	var rings: Array = []
	var count: int = pts.size()
	var prev_sx := Vector3.RIGHT
	for i: int in range(count):
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(count - 1, i + 1)]
		var d: Vector3 = (b - a).normalized()
		if d.length_squared() < 1e-6:
			d = Vector3.UP
		var sx: Vector3
		if i == 0:
			var ref: Vector3 = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
			sx = ref.cross(d).normalized()
		else:
			# 연속 프레임을 유지해 꼬임(비틀림)을 막는다
			sx = (prev_sx - d * prev_sx.dot(d)).normalized()
			if sx.length_squared() < 1e-6:
				sx = Vector3.RIGHT.cross(d).normalized()
		prev_sx = sx
		var sz: Vector3 = sx.cross(d).normalized()
		var rv: Variant = rads[i]
		var rx: float = rv.x if rv is Vector2 else float(rv)
		var rz: float = rv.y if rv is Vector2 else float(rv)
		var ring: Array = []
		for j: int in range(n):
			var ang: float = TAU * float(j) / float(n)
			ring.append((pts[i] as Vector3) + sx * (cos(ang) * rx) + sz * (sin(ang) * rz))
		rings.append(ring)
	k.loft(rings, true, cap_a, cap_b, 1.15)


# 타원 단면을 쌓아 올린 상체·치마·코트 로프트
# stations: [[y, z_offset, rx, rz], ...] (아래→위 순서)
static func _oval_loft(k: MeshKit, stations: Array, n: int = 10, cx: float = 0.0, cap_a: bool = true, cap_b: bool = true, crease: float = 1.05) -> void:
	var rings: Array = []
	for st: Array in stations:
		var y: float = float(st[0])
		var zc: float = float(st[1])
		var rx: float = float(st[2])
		var rz: float = float(st[3])
		var ring: Array = []
		for j: int in range(n):
			var a: float = TAU * float(j) / float(n)
			ring.append(Vector3(cx + cos(a) * rx, y, zc + sin(a) * rz))
		rings.append(ring)
	k.loft(rings, true, cap_a, cap_b, crease)


# 고리(목깃·소매단·벨트·발목 링)를 타원 관으로 감싼다
static func _oval_ring(k: MeshKit, y0: float, y1: float, zc: float, rx0: float, rz0: float, rx1: float, rz1: float, n: int = 10, cx: float = 0.0) -> void:
	_oval_loft(k, [[y0, zc, rx0, rz0], [y1, zc, rx1, rz1]], n, cx, true, true, 0.7)


# 정교한 구두/신발(밑창, 굽, 발등, 둥근 앞코 구분, 지면 y=0 접지)
# style: "oxford", "heel", "sneaker", "boot", "space"
static func _shoe(k: MeshKit, ankle: Vector3, sc: float, pitch: float, upper_col: Color, sole_col: Color, style: String = "oxford") -> void:
	var keep: Transform3D = k.xf
	# 발바닥 기준 위치를 잡되, 들린 발은 살짝 기울이고 디딘 발은 y=0에 정확히 닿게 한다
	var ground_y: float = maxf(0.0, ankle.y - 0.068 * sc)
	k.xf = k.xf * Transform3D(Basis.from_euler(Vector3(pitch, 0.0, 0.0)), Vector3(ankle.x, ground_y, ankle.z - 0.032 * sc))
	var w: float = 0.098 * sc
	var l_shoe: float = 0.255 * sc
	if style == "space":
		w = 0.130 * sc
		l_shoe = 0.300 * sc
	elif style == "boot":
		w = 0.106 * sc
		l_shoe = 0.268 * sc

	# 1. 밑창(앞창 + 굽 분리)
	if style == "sneaker":
		_fabric(k, sole_col, 0.04)
		k.box(Vector3(w * 1.04, 0.026 * sc, l_shoe * 0.96), Vector3(0.0, 0.013 * sc, -0.008 * sc), 0.0)
	else:
		k.rubber()
		if sole_col != Color.BLACK:
			_leather(k, sole_col, 0.10)
		# 앞창
		k.box(Vector3(w * 1.02, 0.015 * sc, l_shoe * 0.62), Vector3(0.0, 0.008 * sc, -l_shoe * 0.16), 0.0)
		# 굽(oxford/heel/boot/space)
		var heel_h: float = 0.036 * sc if style == "heel" else (0.026 * sc if style == "boot" or style == "space" else 0.022 * sc)
		k.box(Vector3(w * (0.78 if style == "heel" else 0.96), heel_h, l_shoe * 0.28), Vector3(0.0, heel_h * 0.5, l_shoe * 0.30), 0.0)

	# 2. 발등·갑피(뒤꿈치→발등→둥근 앞코 로프트)
	if style == "sneaker" or style == "space":
		_fabric(k, upper_col, 0.05)
	else:
		_leather(k, upper_col, 0.06)
	var base_y: float = 0.018 * sc
	var instep_h: float = 0.072 * sc if style == "boot" or style == "space" else 0.058 * sc
	var rings: Array = []
	var profile_z: Array = [
		[l_shoe * 0.44,  w * 0.42, base_y,           base_y + instep_h * 0.92],
		[l_shoe * 0.16,  w * 0.46, base_y,           base_y + instep_h * 1.02],
		[-l_shoe * 0.16, w * 0.48, base_y * 0.8,     base_y + instep_h * 0.72],
		[-l_shoe * 0.40, w * 0.41, base_y * 0.75,    base_y + instep_h * 0.46],
		[-l_shoe * 0.51, w * 0.24, base_y * 0.80,    base_y + instep_h * 0.24],
	]
	for pr: Array in profile_z:
		var z: float = float(pr[0])
		var rx: float = float(pr[1])
		var y0: float = float(pr[2])
		var y1: float = float(pr[3])
		var ym: float = lerpf(y0, y1, 0.45)
		rings.append([
			Vector3(-rx * 0.88, y0, z),
			Vector3(-rx, ym, z),
			Vector3(-rx * 0.62, y1, z),
			Vector3(rx * 0.62, y1, z),
			Vector3(rx, ym, z),
			Vector3(rx * 0.88, y0, z),
		])
	k.loft(rings, true, true, true, 0.75)

	# 3. 발목 칼라(신발 입구 테두리)
	if style == "boot" or style == "space":
		k.cyl(w * 0.48, 0.065 * sc, Vector3(0.0, base_y + instep_h + 0.025 * sc, l_shoe * 0.18), "y", 8)
	elif style == "oxford":
		# 발등 혀·끈 줄 표현
		_leather(k, upper_col.darkened(0.22), 0.06)
		k.box(Vector3(w * 0.44, 0.012 * sc, l_shoe * 0.24), Vector3(0.0, base_y + instep_h * 0.84, -l_shoe * 0.04), 0.0)
	k.xf = keep


# 단순하지만 자연스러운 손(손바닥 + 엄지 돌출)
static func _hand(k: MeshKit, pos: Vector3, dir_fwd: Vector3, side: float, sc: float, skin_col: Color) -> void:
	var keep: Transform3D = k.xf
	var fwd: Vector3 = dir_fwd.normalized() if dir_fwd.length_squared() > 1e-5 else Vector3(0, -1, 0)
	var ref: Vector3 = Vector3.RIGHT if absf(fwd.x) < 0.9 else Vector3.FORWARD
	var sx: Vector3 = ref.cross(fwd).normalized()
	var sz: Vector3 = sx.cross(fwd).normalized()
	k.xf = k.xf * Transform3D(Basis(sx, fwd, sz), pos)
	_skin(k, skin_col)
	k.ball(0.033 * sc, Vector3(0, 0.026 * sc, 0), 7, Vector3(0.72, 1.38, 0.98))
	k.ball(0.014 * sc, Vector3(-side * 0.015 * sc, 0.014 * sc, -0.020 * sc), 5, Vector3(0.82, 1.30, 0.90))
	k.xf = keep


# 앞가슴 V자 셔츠/이너 쐐기 + 좌우 라펠(코트 가슴 곡선을 따라 밀착해 겹침 없이 열림)
static func _v_shirt_and_lapels(k: MeshKit, y_bot: float, y_top: float, z_bot: float, z_top: float, w_top: float, sc: float, shirt_col: Color, tie_col: Color, with_tie: bool, lapel_shade: float = 0.86) -> void:
	# 1. 안쪽 셔츠 V자 면(3단 곡면 쐐기: 가슴 볼록면을 따라 코트가 뚫고 나오지 않게 한다)
	_fabric(k, shirt_col, 0.02)
	var t_in: float = 0.018 * sc
	var w_bot: float = 0.020 * sc
	var w_mid: float = lerpf(w_bot, w_top, 0.58)
	var y_mid: float = lerpf(y_bot, y_top, 0.52)
	var z_mid: float = lerpf(z_bot, z_top, 0.52) - 0.018 * sc
	k.loft([
		[Vector3(-w_bot, y_bot, z_bot + t_in), Vector3(w_bot, y_bot, z_bot + t_in), Vector3(w_bot, y_bot, z_bot - 0.010 * sc), Vector3(-w_bot, y_bot, z_bot - 0.010 * sc)],
		[Vector3(-w_mid, y_mid, z_mid + t_in), Vector3(w_mid, y_mid, z_mid + t_in), Vector3(w_mid, y_mid, z_mid - 0.010 * sc), Vector3(-w_mid, y_mid, z_mid - 0.010 * sc)],
		[Vector3(-w_top, y_top, z_top + t_in), Vector3(w_top, y_top, z_top + t_in), Vector3(w_top, y_top, z_top - 0.010 * sc), Vector3(-w_top, y_top, z_top - 0.010 * sc)],
	], true, true, true, 0.5)
	# 2. 접힌 셔츠 목깃 좌우(목에 감겨 깔끔하게 내려옴)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.036 * sc, y_top + 0.004 * sc, z_top + 0.008 * sc), Vector3(0.18, s * 0.48, -s * 0.28))
		k.box(Vector3(0.054, 0.034, 0.014) * sc, Vector3.ZERO, 0.0)
		k.home()
	# 3. 넥타이(셔츠 앞면 곡선보다 앞으로 0.012m 또렷이 위치)
	if with_tie:
		_fabric(k, tie_col, 0.04)
		var knot_y: float = y_top - 0.012 * sc
		var knot_z: float = z_top - 0.016 * sc
		k.box(Vector3(0.024, 0.024, 0.016) * sc, Vector3(0.0, knot_y, knot_z), 0.0)
		_bar(k, Vector3(0.0, knot_y - 0.008 * sc, knot_z - 0.003 * sc), Vector3(0.0, y_mid, z_mid - 0.016 * sc), 0.028 * sc, 0.011 * sc)
		_bar(k, Vector3(0.0, y_mid, z_mid - 0.016 * sc), Vector3(0.0, y_bot + 0.016 * sc, z_bot - 0.016 * sc), 0.032 * sc, 0.011 * sc)
	# 4. 좌우 코트 라펠(목깃에서 V자 아래 끝까지 가슴 곡면에 밀착해 대각선으로 내려옴)
	_coat_livery(k, 1, lapel_shade, 0.06)
	for s: float in [-1.0, 1.0]:
		var p_top := Vector3(s * (w_top + 0.014 * sc), y_top + 0.002 * sc, z_top - 0.004 * sc)
		var p_mid := Vector3(s * (w_mid + 0.026 * sc), y_mid + 0.008 * sc, z_mid - 0.008 * sc)
		var p_bot := Vector3(s * (w_bot + 0.010 * sc), y_bot - 0.008 * sc, z_bot - 0.008 * sc)
		_bar(k, p_top, p_mid, 0.048 * sc, 0.014 * sc)
		_bar(k, p_mid, p_bot, 0.042 * sc, 0.014 * sc)


# 단순하지만 입체적인 머리·목·귀(얼굴 이목구비는 생략하고 턱선과 두개골 곡선만 살린다)
static func _head_base(k: MeshKit, y_neck: float, y_head: float, head_r: float, sc: float, skin_col: Color) -> void:
	_skin(k, skin_col)
	# 목
	_oval_loft(k, [
		[y_neck - 0.025 * sc, 0.008 * sc, 0.056 * sc, 0.054 * sc],
		[y_neck + 0.035 * sc, 0.006 * sc, 0.049 * sc, 0.048 * sc],
		[y_head - head_r * 0.72, 0.002 * sc, 0.052 * sc, 0.052 * sc],
	], 8)
	# 턱선→광대→이마→정수리 계란형 두상 (앞 -Z 쪽 턱이 살짝 들어가고 둥글다)
	_oval_loft(k, [
		[y_head - head_r * 1.06, -0.012 * sc, head_r * 0.36, head_r * 0.42],
		[y_head - head_r * 0.72, -0.014 * sc, head_r * 0.68, head_r * 0.78],
		[y_head - head_r * 0.20, -0.010 * sc, head_r * 0.86, head_r * 0.96],
		[y_head + head_r * 0.30,  0.000 * sc, head_r * 0.90, head_r * 1.00],
		[y_head + head_r * 0.78,  0.008 * sc, head_r * 0.76, head_r * 0.86],
		[y_head + head_r * 1.06,  0.010 * sc, head_r * 0.38, head_r * 0.44],
	], 10)
	# 양쪽 작은 귀(가까이서 볼 때 머리가 공처럼 보이지 않게 실루엣을 살린다)
	for s: float in [-1.0, 1.0]:
		k.ball(head_r * 0.20, Vector3(s * head_r * 0.88, y_head - head_r * 0.05, 0.012 * sc), 6, Vector3(0.55, 1.35, 0.85))


# LOD 1/2 공통 간략 인체 골격(삼각형 예산을 지키면서 나이·몸집·모자·가방 실루엣을 보존)
static func _simple_person(k: MeshKit, cfg: Dictionary) -> void:
	var h: float = float(cfg["h"])
	var sc: float = h / 1.75
	var head_r: float = float(cfg["head_r"])
	var sh_w: float = float(cfg["sh_w"])
	var hip_w: float = float(cfg["hip_w"])
	var stride: float = float(cfg.get("stride", 1.0))
	var skin_col: Color = cfg["skin"]
	var hair_col: Color = cfg["hair"]
	var pants_col: Color = cfg["pants"]
	var shoe_col: Color = cfg["shoe"]
	var hem_y: float = float(cfg.get("hem_y", h * 0.48))
	var coat_w: float = float(cfg.get("coat_w", sh_w * 0.98))

	var y_ankle: float = 0.068 * sc
	var y_hip: float = h * 0.505
	var y_chest: float = h * 0.730
	var y_sh: float = h * 0.808
	var y_neck: float = h * 0.842
	var y_head: float = h - head_r * 1.12

	# LOD 2: <= 108 tris (다리 2 + 상체 + 팔 2 + 머리 + 모자/머리 + 가방)
	if k.lod >= 2:
		_fabric(k, pants_col)
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var fwd: float = -s * stride
			_bar(k, Vector3(s * hip_w, y_hip, 0.0), Vector3(s * hip_w, 0.02, fwd * 0.16 * sc), 0.11 * sc, 0.12 * sc)
		_coat_livery(k, 1)
		k.box(Vector3(coat_w * 2.0, y_sh - hem_y + 0.04 * sc, 0.24 * sc), Vector3(0.0, (y_sh + hem_y) * 0.5, 0.0), 0.0)
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var af: float = s * stride * 0.14 * sc
			_bar(k, Vector3(s * sh_w, y_sh - 0.03 * sc, 0.0), Vector3(s * (sh_w + 0.03 * sc), y_hip, af), 0.08 * sc, 0.08 * sc)
		_skin(k, skin_col)
		k.box(Vector3(head_r * 1.7, head_r * 2.05, head_r * 1.8), Vector3(0.0, y_head, 0.0), 0.0)
		if cfg.has("hat_col"):
			_fabric(k, cfg["hat_col"])
			k.box(Vector3(head_r * 2.6, head_r * 0.85, head_r * 2.7), Vector3(0.0, y_head + head_r * 0.85, 0.0), 0.0)
		else:
			_hair(k, hair_col)
			k.box(Vector3(head_r * 1.85, head_r * 0.95, head_r * 1.95), Vector3(0.0, y_head + head_r * 0.58, 0.015 * sc), 0.0)
		if cfg.has("bag_box"):
			var bb: Array = cfg["bag_box"]
			_leather(k, bb[2])
			k.box(bb[0], bb[1], 0.0)
		return

	# LOD 1: ~260 ~ 360 tris (<= 400 tris, <= 25% of LOD 0)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip, 0.0)
		var knee := Vector3(s * hip_w, h * 0.275, (fwd * 0.10 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.02 * sc if fwd > 0.0 else 0.0), fwd * 0.19 * sc)
		_fabric(k, pants_col)
		_limb_loft(k, [hip, knee, ankle], [0.072 * sc, 0.058 * sc, 0.048 * sc], 5)
		_leather(k, shoe_col)
		k.box(Vector3(0.098, 0.064, 0.23) * sc, Vector3(ankle.x, maxf(0.032 * sc, ankle.y - 0.032 * sc), ankle.z - 0.035 * sc), 0.0)
	_coat_livery(k, 1)
	_oval_loft(k, [
		[hem_y, 0.0, coat_w * 1.08, 0.165 * sc],
		[y_hip + 0.04 * sc, 0.0, coat_w * 0.88, 0.132 * sc],
		[y_chest, 0.0, sh_w * 0.96, 0.132 * sc],
		[y_sh + 0.01 * sc, 0.0, sh_w * 0.92, 0.108 * sc],
		[y_neck, 0.0, 0.068 * sc, 0.066 * sc],
	], 6)
	# 옷깃 띠
	if cfg.has("collar_col"):
		_fabric(k, cfg["collar_col"])
		k.box(Vector3(0.14 * sc, 0.09 * sc, 0.05 * sc), Vector3(0.0, y_sh - 0.03 * sc, -0.115 * sc), 0.0)
	# 양팔 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry_r: bool = bool(cfg.get("carry_r", false)) and s > 0.0
		var carry_l: bool = bool(cfg.get("carry_l", false)) and s < 0.0
		var af: float = 0.06 if (carry_r or carry_l) else s * stride
		var sh_p := Vector3(s * (sh_w * 0.94), y_sh - 0.035 * sc, 0.0)
		var elb_p := Vector3(s * (sh_w + 0.025 * sc), h * 0.61, af * 0.08 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.035 * sc), y_hip + 0.02 * sc, af * 0.20 * sc)
		_coat_livery(k, 1)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.052 * sc, 0.044 * sc, 0.036 * sc], 5)
		_skin(k, skin_col)
		k.box(Vector3(0.055, 0.068, 0.058) * sc, wr_p + Vector3(0, -0.028 * sc, -0.01 * sc), 0.0)
	# 머리 + 머리카락/모자
	_skin(k, skin_col)
	k.cyl(0.046 * sc, 0.08 * sc, Vector3(0.0, y_neck + 0.025 * sc, 0.0), "y", 5)
	k.ball(head_r, Vector3(0.0, y_head, -0.005 * sc), 6, Vector3(0.90, 1.12, 0.98))
	_hair(k, hair_col)
	k.ball(head_r * 1.03, Vector3(0.0, y_head + head_r * 0.26, 0.018 * sc), 6, Vector3(0.96, 0.92, 1.04))
	if cfg.has("hat_col"):
		_fabric(k, cfg["hat_col"])
		k.cyl(head_r * 1.52, 0.018 * sc, Vector3(0.0, y_head + head_r * 0.62, 0.0), "y", 8)
		k.cyl(head_r * 1.04, head_r * 0.92, Vector3(0.0, y_head + head_r * 1.02, 0.0), "y", 6)
	if cfg.has("bag_box"):
		var bb: Array = cfg["bag_box"]
		_leather(k, bb[2])
		k.box(bb[0], bb[1], 0.0)


# =========================================================================
# 1. person_1950_a : 1950년대 중년 여행객 (1.80m, 건장한 체격)
#    페도라 중절모 + 더블 오버코트(넓은 라펠·셔츠 깃·넥타이·단추·소매단)
#    + 주름 울 바지(밑단 접힘) + 옥스퍼드 구두 + 모서리 보강 가죽 여행가방
# =========================================================================
static func _person_1950_a(k: MeshKit) -> void:
	var h: float = 1.80
	var sc: float = h / 1.75
	var head_r: float = 0.110
	var sh_w: float = 0.238
	var hip_w: float = 0.108
	var stride: float = 0.96
	var skin_col := Color("#e4aa80")
	var hair_col := Color("#3d332c")
	var hat_col := Color("#46423d")
	var hat_band := Color("#231e1b")
	var pants_col := Color("#3b3f47")
	var shirt_col := Color("#ece8de")
	var tie_col := Color("#6a282c")
	var shoe_col := Color("#2b1c14")
	var bag_col := Color("#6a4024")
	var bag_strap := Color("#3c2313")

	var y_ankle: float = 0.072 * sc
	var y_knee: float = h * 0.275
	var y_hip: float = h * 0.502
	var y_waist: float = h * 0.595
	var y_chest: float = h * 0.728
	var y_sh: float = h * 0.806
	var y_neck: float = h * 0.842
	var y_head: float = h - head_r * 1.16

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "hat_col": hat_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_knee + 0.16 * sc, "coat_w": sh_w * 0.96,
			"collar_col": shirt_col, "carry_r": true,
			"bag_box": [Vector3(0.14, 0.34, 0.46), Vector3(sh_w + 0.08, y_hip - 0.22, -0.02), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 주름 울 바지 다리 2개(골반→허벅지→무릎→발목 4단 로프트 + 접힌 바지 밑단) + 옥스퍼드 구두
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.03 * sc, 0.0)
		var thigh := Vector3(s * hip_w, lerpf(y_hip, y_knee, 0.48), fwd * 0.055 * sc)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.115 - 0.022) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.020 * sc if fwd > 0.0 else 0.0), fwd * 0.195 * sc)
		_fabric(k, pants_col, 0.07)
		_limb_loft(k, [hip, thigh, knee, ankle], [
			Vector2(0.088 * sc, 0.095 * sc),
			Vector2(0.078 * sc, 0.084 * sc),
			Vector2(0.068 * sc, 0.072 * sc),
			Vector2(0.058 * sc, 0.062 * sc),
		], 8)
		# 바지 밑단 접힘(턴업 커프)
		var cuff_top: Vector3 = ankle + Vector3(0.0, 0.048 * sc, 0.0)
		_fabric(k, pants_col.darkened(0.08), 0.08)
		_limb_loft(k, [ankle, cuff_top], [Vector2(0.063 * sc, 0.067 * sc), Vector2(0.063 * sc, 0.067 * sc)], 8)
		var pitch: float = 0.14 if fwd > 0.0 else -0.02
		_shoe(k, ankle, sc, pitch, shoe_col, Color("#18120e"), "oxford")

	# 2. 더블 오버코트 몸통(무릎 위 기장→허리→가슴→자연스러운 어깨 경사 7단 로프트, livery 1)
	_coat_livery(k, 1, 1.0, 0.06)
	_oval_loft(k, [
		[y_knee + 0.15 * sc,  0.006 * sc, 0.236 * sc, 0.194 * sc],
		[y_hip - 0.01 * sc,   0.004 * sc, 0.212 * sc, 0.160 * sc],
		[y_waist + 0.01 * sc, 0.002 * sc, 0.194 * sc, 0.145 * sc],
		[y_chest,             0.000 * sc, 0.224 * sc, 0.152 * sc],
		[y_sh - 0.024 * sc,   0.002 * sc, sh_w * 0.98, 0.130 * sc],
		[y_sh + 0.008 * sc,   0.005 * sc, sh_w * 0.72, 0.104 * sc],
		[y_neck - 0.002 * sc, 0.008 * sc, 0.080 * sc, 0.076 * sc],
	], 10)
	# 허리 벨트 + 황동 버클
	_coat_livery(k, 1, 0.80, 0.08)
	_oval_ring(k, y_waist - 0.022 * sc, y_waist + 0.022 * sc, 0.002 * sc, 0.201 * sc, 0.153 * sc, 0.201 * sc, 0.153 * sc, 10)
	k.brass()
	k.box(Vector3(0.052, 0.048, 0.018) * sc, Vector3(-0.022 * sc, y_waist, -0.154 * sc), 0.0)
	# 코트 앞 여밈 단추 2열(4개) + 좌우 주머니 덮개
	_leather(k, Color("#241b16"), 0.06)
	for by: float in [y_waist + 0.05 * sc, y_hip + 0.055 * sc]:
		for bx: float in [-0.048 * sc, 0.048 * sc]:
			k.cyl(0.012 * sc, 0.010 * sc, Vector3(bx, by, -0.152 * sc), "z", 6)
	_coat_livery(k, 1, 0.86, 0.07)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.132 * sc, y_hip + 0.022 * sc, -0.122 * sc), Vector3(0.0, s * 0.52, -s * 0.08))
		k.box(Vector3(0.112, 0.034, 0.016) * sc, Vector3.ZERO, 0.0)
		k.home()

	# 3. 옷깃 구분: 코트 목 뒤 깃 + 코트 앞면에 밀착한 V자 셔츠·넥타이·넓은 라펠
	_coat_livery(k, 1, 0.86, 0.06)
	_oval_ring(k, y_neck - 0.022 * sc, y_neck + 0.024 * sc, 0.018 * sc, 0.092 * sc, 0.084 * sc, 0.100 * sc, 0.090 * sc, 10)
	_v_shirt_and_lapels(k, y_chest - 0.035 * sc, y_neck - 0.008 * sc, -0.150 * sc, -0.078 * sc, 0.066 * sc, sc, shirt_col, tie_col, true, 0.84)

	# 4. 양팔 + 소매단(커프스 + 흰 셔츠 소매 끝) + 손
	var hand_r_pos := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry: bool = (s > 0.0)
		var af: float = 0.05 if carry else s * stride
		var sh_p := Vector3(s * (sh_w * 0.85), y_sh - 0.056 * sc, 0.004 * sc)
		var mid_u := Vector3(s * (sh_w + 0.016 * sc), lerpf(y_sh, y_waist, 0.52), af * 0.04 * sc + 0.015 * sc)
		var elb_p := Vector3(s * (sh_w + 0.028 * sc), y_waist + 0.032 * sc, af * 0.085 * sc + 0.025 * sc)
		var wr_p := Vector3(s * (sh_w + (0.040 if carry else 0.026) * sc), y_hip + (0.004 if carry else 0.024) * sc, af * 0.21 * sc - (0.012 * sc if carry else 0.03 * sc))
		_coat_livery(k, 1, 1.0, 0.06)
		k.ball(0.056 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, mid_u, elb_p, wr_p], [0.058 * sc, 0.052 * sc, 0.047 * sc, 0.044 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.84, 0.07)
		_limb_loft(k, [wr_p - arm_dir * (0.050 * sc), wr_p], [0.049 * sc, 0.050 * sc], 8)
		_fabric(k, shirt_col, 0.02)
		_limb_loft(k, [wr_p, wr_p + arm_dir * (0.018 * sc)], [0.038 * sc, 0.036 * sc], 7)
		var h_pos: Vector3 = wr_p + arm_dir * (0.020 * sc)
		_hand(k, h_pos, arm_dir, s, sc, skin_col)
		if carry:
			hand_r_pos = h_pos + arm_dir * (0.030 * sc)

	# 5. 단순한 얼굴 + 귀 + 단정한 옆·뒷머리 + 1950년대 페도라 중절모(챙·크라운·리본)
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.54, 0.044 * sc, head_r * 0.64, head_r * 0.60],
		[y_head - head_r * 0.18, 0.032 * sc, head_r * 0.86, head_r * 0.88],
		[y_head + head_r * 0.28, 0.020 * sc, head_r * 0.94, head_r * 0.96],
		[y_head + head_r * 0.56, 0.012 * sc, head_r * 0.86, head_r * 0.90],
	], 8)
	var hat_y: float = y_head + head_r * 0.54
	k.at(Vector3(0.0, hat_y, -0.004 * sc), Vector3(-0.08, 0.0, 0.0))
	_fabric(k, hat_col, 0.07)
	_oval_loft(k, [
		[-0.006 * sc, -0.004 * sc, head_r * 1.60, head_r * 1.76],
		[0.010 * sc,  -0.002 * sc, head_r * 1.62, head_r * 1.78],
		[0.016 * sc,   0.000 * sc, head_r * 1.06, head_r * 1.16],
	], 10)
	_fabric(k, hat_band, 0.05)
	_oval_ring(k, 0.012 * sc, 0.044 * sc, 0.0, head_r * 1.06, head_r * 1.16, head_r * 1.03, head_r * 1.12, 10)
	_fabric(k, hat_col, 0.07)
	_oval_loft(k, [
		[0.042 * sc, 0.0, head_r * 1.02, head_r * 1.11],
		[0.095 * sc, 0.0, head_r * 0.92, head_r * 1.04],
		[0.128 * sc, 0.0, head_r * 0.72, head_r * 0.88],
	], 10)
	k.home()

	# 6. 1950년대 하드 가죽 여행가방(오른손에 딱 맞게 연결, 모서리 보강·스트랩·황동 잠금쇠)
	var bx: float = hand_r_pos.x + 0.014 * sc
	var by: float = hand_r_pos.y - 0.240 * sc
	var bz: float = hand_r_pos.z - 0.010 * sc
	var bw: float = 0.145 * sc
	var bh: float = 0.350 * sc
	var bl: float = 0.495 * sc
	_leather(k, bag_col, 0.09)
	k.box(Vector3(bw, bh, bl), Vector3(bx, by, bz), 0.014 * sc)
	_leather(k, bag_strap, 0.08)
	for sz: float in [-bl * 0.28, bl * 0.28]:
		k.box(Vector3(bw + 0.012 * sc, bh + 0.010 * sc, 0.030 * sc), Vector3(bx, by, bz + sz), 0.0)
	var top_y: float = by + bh * 0.5
	var handle_y: float = hand_r_pos.y - 0.010 * sc
	_bar(k, Vector3(bx, top_y, bz - 0.068 * sc), Vector3(bx, handle_y, bz - 0.050 * sc), 0.020 * sc, 0.020 * sc)
	_bar(k, Vector3(bx, top_y, bz + 0.068 * sc), Vector3(bx, handle_y, bz + 0.050 * sc), 0.020 * sc, 0.020 * sc)
	_bar(k, Vector3(bx, handle_y, bz - 0.054 * sc), Vector3(bx, handle_y, bz + 0.054 * sc), 0.026 * sc, 0.024 * sc)
	_leather(k, bag_strap, 0.07)
	for cy: float in [-bh * 0.44, bh * 0.44]:
		for cz: float in [-bl * 0.45, bl * 0.45]:
			k.box(Vector3(bw + 0.014 * sc, 0.048 * sc, 0.048 * sc), Vector3(bx, by + cy, bz + cz), 0.0)
	k.brass()
	for sz: float in [-bl * 0.28, bl * 0.28]:
		k.box(Vector3(bw + 0.018 * sc, 0.024 * sc, 0.036 * sc), Vector3(bx, top_y - 0.022 * sc, bz + sz), 0.0)


# =========================================================================
# 2. person_1950_b : 1950년대 청년 산책객 (1.66m, 날씬한 체격)
#    기울여 쓴 펠트 베레모 + 안으로 말린 단발 보브 헤어 + 넓은 둥근 숄 칼라
#    + 허리 벨트 A라인 재킷(7부 소매·접힌 커프스·장갑/팔목) + 주름 미디 치마
#    + 낮은 굽 스트랩 구두 + 팔에 건 클래식 잠금 핸드백
# =========================================================================
static func _person_1950_b(k: MeshKit) -> void:
	var h: float = 1.66
	var sc: float = h / 1.75
	var head_r: float = 0.104
	var sh_w: float = 0.194
	var hip_w: float = 0.092
	var stride: float = -0.88
	var skin_col := Color("#ebc09c")
	var hair_col := Color("#4c2e1e")
	var hat_col := Color("#5c2d34")
	var skirt_col := Color("#2e3748")
	var scarf_col := Color("#ebe2cd")
	var shoe_col := Color("#2b1e1b")
	var bag_col := Color("#743e24")

	var y_ankle: float = 0.070 * sc
	var y_knee: float = h * 0.278
	var y_hip: float = h * 0.502
	var y_waist: float = h * 0.602
	var y_chest: float = h * 0.730
	var y_sh: float = h * 0.808
	var y_neck: float = h * 0.844
	var y_head: float = h - head_r * 1.14

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "hat_col": hat_col, "pants": skirt_col,
			"shoe": shoe_col, "hem_y": y_knee + 0.06 * sc, "coat_w": sh_w * 1.06,
			"collar_col": scarf_col, "carry_r": true,
			"bag_box": [Vector3(0.11, 0.22, 0.27), Vector3(sh_w + 0.07, y_hip - 0.08, -0.06), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 종아리·발목 + 낮은 굽 스트랩 구두
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.10 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.020 * sc if fwd > 0.0 else 0.0), fwd * 0.185 * sc)
		_skin(k, skin_col)
		_limb_loft(k, [hip, knee, ankle], [0.060 * sc, 0.048 * sc, 0.036 * sc], 8)
		var pitch: float = 0.14 if fwd > 0.0 else -0.02
		_shoe(k, ankle, sc * 0.94, pitch, shoe_col, Color("#181210"), "heel")
		# 발등 스트랩(메리제인 느낌)
		_leather(k, shoe_col.darkened(0.15), 0.05)
		k.box(Vector3(0.092, 0.014, 0.022) * sc, Vector3(ankle.x, maxf(0.062 * sc, ankle.y - 0.012 * sc), ankle.z - 0.038 * sc), 0.0)

	# 2. 종아리 중간 기장의 A라인 미디 치마(재킷 밑단 안쪽으로 여유 있게 넣어 Z-fighting 제거)
	_fabric(k, skirt_col, 0.05)
	_oval_loft(k, [
		[y_knee - 0.03 * sc,  0.008 * sc, 0.256 * sc, 0.232 * sc],
		[y_knee + 0.14 * sc,  0.006 * sc, 0.216 * sc, 0.188 * sc],
		[y_hip - 0.03 * sc,   0.004 * sc, 0.172 * sc, 0.140 * sc],
		[y_waist + 0.01 * sc, 0.000 * sc, 0.132 * sc, 0.104 * sc],
	], 12)
	# 치마 밑단 트림 띠
	_fabric(k, skirt_col.darkened(0.12), 0.06)
	_oval_ring(k, y_knee - 0.032 * sc, y_knee - 0.008 * sc, 0.008 * sc, 0.260 * sc, 0.236 * sc, 0.254 * sc, 0.230 * sc, 12)

	# 3. 허리 잘록 벨트 A라인 페플럼 재킷(livery 1) + 넓은 둥근 숄 칼라 + 스카프
	_coat_livery(k, 1, 1.0, 0.05)
	_oval_loft(k, [
		[y_hip - 0.045 * sc,  0.004 * sc, 0.208 * sc, 0.172 * sc],
		[y_waist,             0.000 * sc, 0.148 * sc, 0.118 * sc],
		[y_chest,            -0.004 * sc, 0.184 * sc, 0.132 * sc],
		[y_sh - 0.022 * sc,   0.000 * sc, sh_w * 0.98, 0.112 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.70, 0.090 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.068 * sc, 0.066 * sc],
	], 10)
	# 가는 가죽 허리 벨트 + 황동 버클
	_leather(k, bag_col.darkened(0.15), 0.06)
	_oval_ring(k, y_waist - 0.016 * sc, y_waist + 0.016 * sc, 0.0, 0.156 * sc, 0.125 * sc, 0.156 * sc, 0.125 * sc, 10)
	k.brass()
	k.box(Vector3(0.036, 0.034, 0.016) * sc, Vector3(0.0, y_waist, -0.128 * sc), 0.0)
	# 크림색 목 스카프(목 둘레에 부드럽게 감기고 앞가슴에 자연스럽게 매듭)
	_fabric(k, scarf_col, 0.03)
	_oval_ring(k, y_neck - 0.036 * sc, y_neck + 0.012 * sc, -0.002 * sc, 0.088 * sc, 0.084 * sc, 0.076 * sc, 0.074 * sc, 10)
	k.ball(0.034 * sc, Vector3(0.0, y_neck - 0.038 * sc, -0.082 * sc), 6, Vector3(1.15, 0.85, 0.75))
	# 넓은 둥근 숄 칼라(어깨 위로 넓게 덮임)
	_coat_livery(k, 1, 0.86, 0.05)
	_oval_loft(k, [
		[y_sh - 0.032 * sc, 0.006 * sc, sh_w * 0.82, 0.122 * sc],
		[y_sh - 0.002 * sc, 0.006 * sc, sh_w * 0.78, 0.114 * sc],
		[y_neck + 0.008 * sc, 0.010 * sc, 0.084 * sc, 0.080 * sc],
	], 10)
	# 재킷 앞 단추 3개
	_leather(k, Color("#241b16"), 0.06)
	for by: float in [y_waist + 0.05 * sc, y_waist + 0.11 * sc, y_hip + 0.04 * sc]:
		k.cyl(0.011 * sc, 0.010 * sc, Vector3(0.0, by, -0.124 * sc), "z", 6)

	# 4. 7부 플레어 소매 + 접힌 커프스 + 드러난 팔목/손 (오른팔은 핸드백을 걸기 위해 살짝 굽힘)
	var bag_anchor := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry: bool = (s > 0.0)
		var af: float = 0.0 if carry else s * stride
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.022 * sc), y_waist + 0.04 * sc, (0.01 * sc if carry else af * 0.08 * sc + 0.02 * sc))
		var cuff_p := Vector3(s * (sh_w + 0.028 * sc), y_waist - (0.02 * sc if carry else 0.06 * sc), (-0.095 * sc if carry else af * 0.16 * sc - 0.01 * sc))
		var wr_p := cuff_p + (cuff_p - elb_p).normalized() * (0.075 * sc)
		# 7부 소매 + 넓은 커프스 링
		_coat_livery(k, 1, 1.0, 0.05)
		k.ball(0.048 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, cuff_p], [0.049 * sc, 0.045 * sc, 0.054 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.84, 0.06)
		_limb_loft(k, [cuff_p - arm_dir * (0.040 * sc), cuff_p], [0.058 * sc, 0.060 * sc], 8)
		# 7부 소매 아래로 드러난 맨팔목 + 손
		_skin(k, skin_col)
		_limb_loft(k, [cuff_p - arm_dir * (0.01 * sc), wr_p], [0.032 * sc, 0.028 * sc], 7)
		_hand(k, wr_p, arm_dir, s, sc * 0.92, skin_col)
		if carry:
			bag_anchor = lerpf(0.0, 1.0, 0.5) * (cuff_p + wr_p)

	# 5. 단순한 얼굴 + 1950년대 안으로 말린 보브 헤어 + 기울여 쓴 베레모
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	# 정수리·뒷머리·양 볼 옆 안으로 말린 풍성한 보브 실루엣
	_oval_loft(k, [
		[y_head - head_r * 0.95, 0.038 * sc, head_r * 1.12, head_r * 1.06],
		[y_head - head_r * 0.42, 0.030 * sc, head_r * 1.16, head_r * 1.10],
		[y_head + head_r * 0.25, 0.018 * sc, head_r * 1.04, head_r * 1.05],
		[y_head + head_r * 0.88, 0.008 * sc, head_r * 0.78, head_r * 0.84],
	], 10)
	# 앞머리 웨이브(이마 옆으로 살짝 넘김)
	k.ball(head_r * 0.56, Vector3(-head_r * 0.36, y_head + head_r * 0.68, -head_r * 0.64), 6, Vector3(1.25, 0.68, 0.75))
	# 살짝 비스듬히 쓴 펠트 베레모 + 꼭지
	k.at(Vector3(head_r * 0.16, y_head + head_r * 0.82, 0.012 * sc), Vector3(-0.10, 0.0, -0.26))
	_fabric(k, hat_col, 0.06)
	_oval_loft(k, [
		[-0.012 * sc, 0.0, head_r * 1.04, head_r * 1.06],
		[0.022 * sc,  0.0, head_r * 1.38, head_r * 1.38],
		[0.056 * sc,  0.0, head_r * 1.16, head_r * 1.16],
		[0.072 * sc,  0.0, head_r * 0.42, head_r * 0.42],
	], 10)
	k.cyl(0.010 * sc, 0.022 * sc, Vector3(0.0, 0.080 * sc, 0.0), "y", 5)
	k.home()

	# 6. 클래식 프레임 가죽 핸드백(오른쪽 팔목에 걸림, 사다리꼴 몸통·쌍손잡이·황동 잠금쇠)
	var bx: float = bag_anchor.x + 0.025 * sc
	var by: float = bag_anchor.y - 0.195 * sc
	var bz: float = bag_anchor.z - 0.015 * sc
	_leather(k, bag_col, 0.07)
	# 아래가 넓고 위가 살짝 좁은 사다리꼴 가방 몸체
	k.loft([
		[Vector3(bx - 0.058 * sc, by - 0.100 * sc, bz - 0.135 * sc), Vector3(bx + 0.058 * sc, by - 0.100 * sc, bz - 0.135 * sc), Vector3(bx + 0.058 * sc, by - 0.100 * sc, bz + 0.135 * sc), Vector3(bx - 0.058 * sc, by - 0.100 * sc, bz + 0.135 * sc)],
		[Vector3(bx - 0.042 * sc, by + 0.100 * sc, bz - 0.112 * sc), Vector3(bx + 0.042 * sc, by + 0.100 * sc, bz - 0.112 * sc), Vector3(bx + 0.042 * sc, by + 0.100 * sc, bz + 0.112 * sc), Vector3(bx - 0.042 * sc, by + 0.100 * sc, bz + 0.112 * sc)],
	], true, true, true, 0.5)
	# 덮개 플랩 + 황동 잠금쇠
	_leather(k, bag_col.darkened(0.14), 0.07)
	k.box(Vector3(0.094, 0.052, 0.228) * sc, Vector3(bx, by + 0.074 * sc, bz), 0.0)
	k.brass()
	k.box(Vector3(0.102, 0.026, 0.036) * sc, Vector3(bx, by + 0.048 * sc, bz), 0.0)
	# 팔목까지 올라가는 가죽 스트랩 아치
	var top_y: float = by + 0.098 * sc
	var arch_y: float = bag_anchor.y + 0.008 * sc
	_leather(k, bag_col.darkened(0.18), 0.07)
	_bar(k, Vector3(bx, top_y, bz - 0.068 * sc), Vector3(bag_anchor.x, arch_y, bz - 0.042 * sc), 0.016 * sc, 0.014 * sc)
	_bar(k, Vector3(bx, top_y, bz + 0.068 * sc), Vector3(bag_anchor.x, arch_y, bz + 0.042 * sc), 0.016 * sc, 0.014 * sc)
	_bar(k, Vector3(bag_anchor.x, arch_y, bz - 0.046 * sc), Vector3(bag_anchor.x, arch_y, bz + 0.046 * sc), 0.018 * sc, 0.016 * sc)


# =========================================================================
# 3. person_1950_c : 1950년대 어르신 통행인 (1.64m, 차분하고 다부진 체격)
#    트위드 헌팅캡(플랫캡) + 은발 옆·뒷머리 + 니트 숄 칼라 가디건(livery 1)
#    + 안쪽 조끼·셔츠 깃 + 골지 소매단 + 여유 있는 바지 + 갈색 더비 구두
#    + 노끈 묶은 종이 꾸러미(왼팔) + 나무 지팡이(오른손, 바닥 y=0 접지)
# =========================================================================
static func _person_1950_c(k: MeshKit) -> void:
	var h: float = 1.64
	var sc: float = h / 1.75
	var head_r: float = 0.108
	var sh_w: float = 0.214
	var hip_w: float = 0.104
	var stride: float = 0.68
	var skin_col := Color("#deb08e")
	var hair_col := Color("#c6c4be")
	var cap_col := Color("#5b5346")
	var pants_col := Color("#464038")
	var vest_col := Color("#6a5a44")
	var shirt_col := Color("#ede8dc")
	var shoe_col := Color("#4a2d1b")
	var parcel_col := Color("#b68d5c")

	var y_ankle: float = 0.070 * sc
	var y_knee: float = h * 0.275
	var y_hip: float = h * 0.500
	var y_waist: float = h * 0.594
	var y_chest: float = h * 0.722
	var y_sh: float = h * 0.798
	var y_neck: float = h * 0.834
	var y_head: float = h - head_r * 1.16

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "hat_col": cap_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.05 * sc, "coat_w": sh_w * 0.98,
			"collar_col": vest_col, "carry_r": true, "carry_l": true,
			"bag_box": [Vector3(0.18, 0.24, 0.26), Vector3(-sh_w - 0.04, y_waist - 0.02, -0.06), parcel_col]
		})
		return

	# === LOD 0 ===
	# 1. 여유 있는 울 바지 + 갈색 더비 구두
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var thigh := Vector3(s * hip_w, lerpf(y_hip, y_knee, 0.5), fwd * 0.04 * sc)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.09 - 0.015) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.016 * sc if fwd > 0.0 else 0.0), fwd * 0.155 * sc)
		_fabric(k, pants_col, 0.07)
		_limb_loft(k, [hip, thigh, knee, ankle], [0.088 * sc, 0.080 * sc, 0.070 * sc, 0.060 * sc], 8)
		_shoe(k, ankle, sc, 0.10 if fwd > 0.0 else -0.02, shoe_col, Color("#241710"), "oxford")
	# 골반
	_fabric(k, pants_col, 0.07)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.07 * sc, 0.0, 0.194 * sc, 0.142 * sc, 0.198 * sc, 0.146 * sc, 10)

	# 2. 두툼한 니트 가디건(livery 1, 살짝 굽은 편안한 어르신 체형, 앞 V자 안쪽 조끼+셔츠)
	_coat_livery(k, 1, 1.0, 0.07)
	_oval_loft(k, [
		[y_hip - 0.04 * sc,   0.008 * sc, 0.214 * sc, 0.168 * sc],
		[y_waist,             0.002 * sc, 0.218 * sc, 0.172 * sc],
		[y_chest,            -0.006 * sc, 0.216 * sc, 0.162 * sc],
		[y_sh - 0.022 * sc,  -0.012 * sc, sh_w * 0.98, 0.132 * sc],
		[y_sh + 0.010 * sc,  -0.012 * sc, sh_w * 0.72, 0.104 * sc],
		[y_neck - 0.002 * sc, -0.010 * sc, 0.076 * sc, 0.074 * sc],
	], 10)
	# 니트 밑단 골지 띠
	_coat_livery(k, 1, 0.84, 0.08)
	_oval_ring(k, y_hip - 0.046 * sc, y_hip - 0.008 * sc, 0.008 * sc, 0.218 * sc, 0.172 * sc, 0.218 * sc, 0.172 * sc, 10)
	# 안쪽 니트 조끼 + 흰 셔츠 칼라 + 두툼한 숄 칼라(가디건 앞가슴 곡선에 맞춰 돌출)
	_v_shirt_and_lapels(k, y_waist + 0.030 * sc, y_neck - 0.008 * sc, -0.184 * sc, -0.108 * sc, 0.068 * sc, sc, vest_col, shirt_col, false, 0.82)
	_fabric(k, shirt_col, 0.03)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.036 * sc, y_neck + 0.004 * sc, -0.090 * sc), Vector3(0.20, s * 0.45, -s * 0.25))
		k.box(Vector3(0.054, 0.034, 0.014) * sc, Vector3.ZERO, 0.0)
		k.home()
	_coat_livery(k, 1, 0.84, 0.07)
	_oval_ring(k, y_neck - 0.022 * sc, y_neck + 0.022 * sc, 0.004 * sc, 0.094 * sc, 0.086 * sc, 0.098 * sc, 0.090 * sc, 10)
	# 앞 단추 3개
	_leather(k, Color("#3a2718"), 0.06)
	for by: float in [y_hip + 0.02 * sc, y_waist - 0.01 * sc, y_waist + 0.06 * sc]:
		k.cyl(0.013 * sc, 0.010 * sc, Vector3(0.0, by, -0.174 * sc), "z", 6)

	# 3. 양팔 + 골지 소매단 (오른손은 지팡이 쥠, 왼팔은 꾸러미를 옆구리에 안음)
	var hand_r := Vector3.ZERO
	var arm_l_mid := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.052 * sc, -0.008 * sc)
		var elb_p := Vector3(s * (sh_w + 0.032 * sc), y_waist + 0.03 * sc, 0.018 * sc if s > 0.0 else 0.012 * sc)
		var wr_p: Vector3
		if s > 0.0:
			# 오른손: 앞으로 약간 내밀어 지팡이 손잡이를 쥠
			wr_p = Vector3(sh_w + 0.045 * sc, y_hip + 0.035 * sc, -0.145 * sc)
		else:
			# 왼팔: 꾸러미를 감싸 안은 각도
			wr_p = Vector3(-sh_w - 0.015 * sc, y_waist - 0.045 * sc, -0.155 * sc)
		_coat_livery(k, 1, 1.0, 0.07)
		k.ball(0.054 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.056 * sc, 0.048 * sc, 0.043 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		# 니트 골지 소매단
		_coat_livery(k, 1, 0.82, 0.08)
		_limb_loft(k, [wr_p - arm_dir * (0.048 * sc), wr_p], [0.047 * sc, 0.045 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.95, skin_col)
		if s > 0.0:
			hand_r = wr_p + arm_dir * (0.025 * sc)
		else:
			arm_l_mid = lerpf(0.0, 1.0, 0.52) * (elb_p + wr_p)

	# 4. 머리 + 은발 옆·뒷머리 + 트위드 플랫캡(헌팅캡)
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.58, 0.042 * sc, head_r * 0.72, head_r * 0.68],
		[y_head - head_r * 0.14, 0.032 * sc, head_r * 0.92, head_r * 0.92],
		[y_head + head_r * 0.36, 0.020 * sc, head_r * 0.96, head_r * 0.96],
	], 8)
	# 트위드 플랫캡 (납작하고 앞쪽 챙이 부드럽게 나온 1950년대 모자)
	k.at(Vector3(0.0, y_head + head_r * 0.52, -0.008 * sc), Vector3(-0.10, 0.0, 0.0))
	_fabric(k, cap_col, 0.08)
	_oval_loft(k, [
		[-0.004 * sc,  0.008 * sc, head_r * 1.05, head_r * 1.15],
		[0.028 * sc,  -0.012 * sc, head_r * 1.24, head_r * 1.44],
		[0.064 * sc,   0.000 * sc, head_r * 1.12, head_r * 1.26],
		[0.080 * sc,   0.010 * sc, head_r * 0.64, head_r * 0.74],
	], 10)
	# 앞쪽 뻣뻣한 모자 챙(visor)
	_fabric(k, cap_col.darkened(0.15), 0.08)
	k.box(Vector3(head_r * 1.55, 0.014 * sc, head_r * 0.78), Vector3(0.0, 0.004 * sc, -head_r * 1.08), 0.0)
	k.home()

	# 5. 오른손 나무 지팡이(지팡이 끝이 정확히 y=0에 접지!)
	var cane_top := Vector3(hand_r.x + 0.010 * sc, hand_r.y + 0.012 * sc, hand_r.z - 0.010 * sc)
	var cane_tip := Vector3(cane_top.x + 0.025 * sc, 0.016 * sc, cane_top.z - 0.045 * sc)
	k.wood(Color("#5e361c"))
	_limb_loft(k, [cane_tip, cane_top], [0.012 * sc, 0.015 * sc], 7)
	# 곡선 손잡이(갈고리 모양)
	var h1: Vector3 = cane_top + Vector3(0.0, 0.028 * sc, 0.025 * sc)
	var h2: Vector3 = cane_top + Vector3(0.0, 0.026 * sc, 0.072 * sc)
	var h3: Vector3 = cane_top + Vector3(0.0, -0.008 * sc, 0.088 * sc)
	_limb_loft(k, [cane_top, h1, h2, h3], [0.015 * sc, 0.015 * sc, 0.014 * sc, 0.013 * sc], 6)
	# 고무 바닥 팁(y=0 접지)
	k.rubber()
	k.cyl(0.015 * sc, 0.026 * sc, Vector3(cane_tip.x, 0.013 * sc, cane_tip.z), "y", 6)

	# 6. 왼팔에 안은 노끈 묶은 크라프트 종이 꾸러미
	var px: float = arm_l_mid.x + 0.025 * sc
	var py: float = arm_l_mid.y + 0.025 * sc
	var pz: float = arm_l_mid.z - 0.010 * sc
	k.at(Vector3(px, py, pz), Vector3(0.08, 0.14, 0.18))
	_fabric(k, parcel_col, 0.07)
	k.box(Vector3(0.165, 0.215, 0.255) * sc, Vector3.ZERO, 0.012 * sc)
	# 십자 노끈 + 위쪽 매듭
	_fabric(k, Color("#dcd2bc"), 0.05)
	k.box(Vector3(0.172, 0.222, 0.016) * sc, Vector3.ZERO, 0.0)
	k.box(Vector3(0.016, 0.222, 0.262) * sc, Vector3.ZERO, 0.0)
	k.ball(0.018 * sc, Vector3(0.0, 0.114 * sc, 0.0), 5)
	k.home()


# =========================================================================
# 4. person_1950_d : 1950년대 학생 어린이 (1.28m, 작고 활발한 체격)
#    모자 없는 단정한 가르마 숏컷(앞머리 포함) + 둥근 피터팬 칼라 더플 재킷(livery 1)
#    + 나무 토글 단추·소매단 + 반바지 + 니삭스(무릎 양말) + 스트랩 학생 구두
#    + 등 뒤에 멘 가죽 책가방(쌍 어깨끈·황동 버클)
# =========================================================================
static func _person_1950_d(k: MeshKit) -> void:
	var h: float = 1.28
	var sc: float = h / 1.75
	var head_r: float = 0.104
	var sh_w: float = 0.162
	var hip_w: float = 0.082
	var stride: float = 1.08
	var skin_col := Color("#e9ba94")
	var hair_col := Color("#332218")
	var shorts_col := Color("#2e3c52")
	var sock_col := Color("#e8e4d8")
	var collar_col := Color("#efeae0")
	var shoe_col := Color("#2c1e16")
	var bag_col := Color("#6b3c1f")

	var y_ankle: float = 0.068 * sc
	var y_knee: float = h * 0.280
	var y_hip: float = h * 0.492
	var y_waist: float = h * 0.585
	var y_chest: float = h * 0.710
	var y_sh: float = h * 0.785
	var y_neck: float = h * 0.822
	var y_head: float = h - head_r * 1.12

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": shorts_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.02 * sc, "coat_w": sh_w * 1.04,
			"collar_col": collar_col,
			"bag_box": [Vector3(0.24, 0.27, 0.11), Vector3(0.0, y_chest - 0.04, 0.145), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 반바지 + 맨무릎 + 니삭스(무릎 아래까지 올라온 크림 양말 + 윗단 띠) + 학생 구두
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var short_hem := Vector3(s * hip_w, lerpf(y_hip, y_knee, 0.68), fwd * 0.08 * sc)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.12 - 0.02) * sc)
		var sock_top := Vector3(s * hip_w, lerpf(y_knee, y_ankle, 0.22), fwd * 0.14 * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.024 * sc if fwd > 0.0 else 0.0), fwd * 0.22 * sc)
		# 반바지 통
		_fabric(k, shorts_col, 0.06)
		_limb_loft(k, [hip, short_hem], [0.078 * sc, 0.074 * sc], 8)
		# 맨무릎
		_skin(k, skin_col)
		_limb_loft(k, [short_hem, knee, sock_top], [0.056 * sc, 0.052 * sc, 0.048 * sc], 8)
		# 니삭스(양말) + 윗단 접힘 띠
		_fabric(k, sock_col, 0.04)
		_limb_loft(k, [sock_top, ankle], [0.052 * sc, 0.044 * sc], 8)
		_fabric(k, shorts_col, 0.05)
		_limb_loft(k, [sock_top - Vector3(0, 0.022 * sc, 0), sock_top], [0.055 * sc, 0.055 * sc], 8)
		_shoe(k, ankle, sc * 1.04, 0.18 if fwd > 0.0 else -0.04, shoe_col, Color("#1b1410"), "oxford")
	_fabric(k, shorts_col, 0.06)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.155 * sc, 0.118 * sc, 0.158 * sc, 0.120 * sc, 10)

	# 2. 1950년대 더플 재킷(livery 1) + 둥근 피터팬 흰 옷깃 + 나무 토글 단추 3개
	_coat_livery(k, 1, 1.0, 0.06)
	_oval_loft(k, [
		[y_hip - 0.03 * sc,   0.004 * sc, 0.174 * sc, 0.136 * sc],
		[y_waist,             0.002 * sc, 0.168 * sc, 0.130 * sc],
		[y_chest,             0.000 * sc, 0.176 * sc, 0.134 * sc],
		[y_sh - 0.018 * sc,   0.002 * sc, sh_w * 1.02, 0.114 * sc],
		[y_sh + 0.008 * sc,   0.004 * sc, sh_w * 0.72, 0.092 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.062 * sc, 0.060 * sc],
	], 10)
	# 둥근 피터팬 셔츠 옷깃(목 둘레를 감싸고 앞쪽에 둥글게 내려옴)
	_fabric(k, collar_col, 0.03)
	_oval_ring(k, y_neck - 0.026 * sc, y_neck + 0.012 * sc, 0.004 * sc, 0.088 * sc, 0.082 * sc, 0.072 * sc, 0.070 * sc, 10)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * 0.050 * sc, y_neck - 0.020 * sc, -0.068 * sc), Vector3(0.32, s * 0.30, -s * 0.18))
		k.box(Vector3(0.066, 0.044, 0.016) * sc, Vector3.ZERO, 0.0)
		k.home()
	# 나무 토글 단추 3쌍 + 밧줄 고리
	for ty: float in [y_chest + 0.02 * sc, y_waist + 0.04 * sc, y_waist - 0.04 * sc]:
		_fabric(k, Color("#cbb892"), 0.05)
		k.box(Vector3(0.095, 0.012, 0.012) * sc, Vector3(0.0, ty, -0.135 * sc), 0.0)
		k.wood(Color("#5c361a"))
		k.cyl(0.011 * sc, 0.046 * sc, Vector3(0.0, ty, -0.142 * sc), "x", 6)

	# 3. 활발히 흔드는 양팔 + 소매단 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = s * stride
		var sh_p := Vector3(s * (sh_w * 0.88), y_sh - 0.042 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.024 * sc), y_waist + 0.03 * sc, af * 0.09 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.030 * sc), y_hip + 0.03 * sc, af * 0.25 * sc - 0.02 * sc)
		_coat_livery(k, 1, 1.0, 0.06)
		k.ball(0.046 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.048 * sc, 0.042 * sc, 0.038 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.84, 0.07)
		_limb_loft(k, [wr_p - arm_dir * (0.042 * sc), wr_p], [0.043 * sc, 0.044 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.98, skin_col)

	# 4. 어린이 머리 + 자연스럽게 가르마 탄 앞머리·옆머리 숏컷(모자 없음)
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	# 기본 머리카락 볼륨
	_oval_loft(k, [
		[y_head - head_r * 0.48, 0.036 * sc, head_r * 0.78, head_r * 0.74],
		[y_head - head_r * 0.06, 0.026 * sc, head_r * 0.96, head_r * 0.98],
		[y_head + head_r * 0.42, 0.012 * sc, head_r * 1.02, head_r * 1.05],
		[y_head + head_r * 0.94, 0.004 * sc, head_r * 0.82, head_r * 0.88],
		[y_head + head_r * 1.14, 0.002 * sc, head_r * 0.42, head_r * 0.46],
	], 10)
	# 앞머리 덩어리(가르마 느낌으로 좌우 비대칭)
	k.ball(head_r * 0.56, Vector3(-head_r * 0.28, y_head + head_r * 0.66, -head_r * 0.66), 6, Vector3(1.30, 0.62, 0.78))
	k.ball(head_r * 0.42, Vector3(head_r * 0.42, y_head + head_r * 0.58, -head_r * 0.62), 6, Vector3(1.05, 0.58, 0.72))

	# 5. 클래식 사각 가죽 책가방(등에 밀착, 덮개·벨트 2줄·황동 버클·앞쪽 어깨끈 2줄)
	var bz: float = 0.145 * sc
	var by: float = y_chest - 0.045 * sc
	_leather(k, bag_col, 0.08)
	k.box(Vector3(0.245, 0.265, 0.105) * sc, Vector3(0.0, by, bz), 0.012 * sc)
	# 덮개 플랩
	_leather(k, bag_col.darkened(0.14), 0.07)
	k.box(Vector3(0.252, 0.125, 0.114) * sc, Vector3(0.0, by + 0.072 * sc, bz + 0.005 * sc), 0.0)
	# 세로 가죽 끈 2줄 + 황동 버클
	_leather(k, bag_col.darkened(0.24), 0.07)
	for sx: float in [-0.072 * sc, 0.072 * sc]:
		k.box(Vector3(0.024, 0.225, 0.018) * sc, Vector3(sx, by - 0.005 * sc, bz + 0.060 * sc), 0.0)
	k.brass()
	for sx: float in [-0.072 * sc, 0.072 * sc]:
		k.box(Vector3(0.032, 0.028, 0.022) * sc, Vector3(sx, by - 0.022 * sc, bz + 0.064 * sc), 0.0)
	# 어깨를 넘어 앞가슴으로 이어지는 쌍 어깨끈
	_leather(k, bag_col.darkened(0.22), 0.07)
	for s: float in [-1.0, 1.0]:
		var sx: float = s * 0.105 * sc
		_bar(k, Vector3(sx, by + 0.11 * sc, bz - 0.04 * sc), Vector3(sx, y_sh - 0.004 * sc, -0.02 * sc), 0.024 * sc, 0.014 * sc)
		_bar(k, Vector3(sx, y_sh - 0.008 * sc, -0.02 * sc), Vector3(sx, y_waist + 0.03 * sc, -0.132 * sc), 0.024 * sc, 0.014 * sc)
		_bar(k, Vector3(sx, y_waist + 0.03 * sc, -0.132 * sc), Vector3(sx, by - 0.08 * sc, bz - 0.04 * sc), 0.022 * sc, 0.014 * sc)


# =========================================================================
# 5. person_mod_a : 오늘날 청년 통근객 (1.78m, 키 크고 날씬한 체격)
#    옆으로 넘긴 레이어드 헤어 + 슬림 모던 재킷(livery 1)·목폴라 니트·좁은 라펠
#    + 손목시계·소매단 + 발목 드러나는 치노 바지 + 흰 밑창 미니멀 스니커즈
#    + 가슴 가로지르는 끈의 크로스 노트북 메신저백
# =========================================================================
static func _person_mod_a(k: MeshKit) -> void:
	var h: float = 1.78
	var sc: float = h / 1.75
	var head_r: float = 0.107
	var sh_w: float = 0.222
	var hip_w: float = 0.100
	var stride: float = 1.02
	var skin_col := Color("#dfa47a")
	var hair_col := Color("#231c18")
	var pants_col := Color("#9b8c76")
	var inner_col := Color("#2d3138")
	var shoe_col := Color("#e2e0da")
	var bag_col := Color("#363d48")

	var y_ankle: float = 0.068 * sc
	var y_knee: float = h * 0.278
	var y_hip: float = h * 0.506
	var y_waist: float = h * 0.600
	var y_chest: float = h * 0.730
	var y_sh: float = h * 0.808
	var y_neck: float = h * 0.844
	var y_head: float = h - head_r * 1.14

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.10 * sc, "coat_w": sh_w * 0.94,
			"collar_col": inner_col,
			"bag_box": [Vector3(0.11, 0.27, 0.36), Vector3(-sh_w - 0.05, y_hip - 0.08, 0.03), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 슬림 테이퍼드 치노 바지 + 발목 양말 + 미니멀 흰 밑창 스니커즈
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.11 - 0.02) * sc)
		var hem := Vector3(s * hip_w, y_ankle + 0.055 * sc + (0.018 * sc if fwd > 0.0 else 0.0), fwd * 0.19 * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.020 * sc if fwd > 0.0 else 0.0), fwd * 0.205 * sc)
		_fabric(k, pants_col, 0.06)
		_limb_loft(k, [hip, knee, hem], [0.082 * sc, 0.064 * sc, 0.052 * sc], 8)
		_fabric(k, Color("#242830"), 0.05)
		_limb_loft(k, [hem, ankle], [0.044 * sc, 0.042 * sc], 7)
		_shoe(k, ankle, sc, 0.16 if fwd > 0.0 else -0.02, shoe_col, Color("#f2f0ea"), "sneaker")
	_fabric(k, pants_col, 0.06)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.180 * sc, 0.128 * sc, 0.184 * sc, 0.130 * sc, 10)

	# 2. 슬림 모던 재킷(livery 1) + 짙은 목폴라 니트 + 좁은 모던 라펠
	_coat_livery(k, 1, 1.0, 0.05)
	_oval_loft(k, [
		[y_hip - 0.09 * sc,   0.004 * sc, 0.200 * sc, 0.150 * sc],
		[y_waist,             0.002 * sc, 0.178 * sc, 0.134 * sc],
		[y_chest,             0.000 * sc, 0.208 * sc, 0.144 * sc],
		[y_sh - 0.022 * sc,   0.002 * sc, sh_w * 0.98, 0.122 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.70, 0.098 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.074 * sc, 0.070 * sc],
	], 10)
	# 높은 목폴라 니트 깃 + 가슴 V자 안감 + 좁은 라펠(가슴 곡선에 맞춰 겹침 없이 돌출)
	_fabric(k, inner_col, 0.05)
	_oval_ring(k, y_neck - 0.020 * sc, y_neck + 0.044 * sc, 0.004 * sc, 0.068 * sc, 0.066 * sc, 0.064 * sc, 0.062 * sc, 10)
	_v_shirt_and_lapels(k, y_waist + 0.04 * sc, y_neck - 0.006 * sc, -0.150 * sc, -0.098 * sc, 0.058 * sc, sc, inner_col, inner_col, false, 0.86)
	# 재킷 목 뒤 깃
	_coat_livery(k, 1, 0.86, 0.05)
	_oval_ring(k, y_neck - 0.022 * sc, y_neck + 0.018 * sc, 0.016 * sc, 0.086 * sc, 0.078 * sc, 0.092 * sc, 0.082 * sc, 10)

	# 3. 양팔 + 소매단 + 왼손목 시계 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = s * stride
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.050 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.024 * sc), y_waist + 0.03 * sc, af * 0.085 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.026 * sc), y_hip + 0.025 * sc, af * 0.22 * sc - 0.02 * sc)
		_coat_livery(k, 1, 1.0, 0.05)
		k.ball(0.052 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.054 * sc, 0.045 * sc, 0.038 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.86, 0.06)
		_limb_loft(k, [wr_p - arm_dir * (0.042 * sc), wr_p], [0.042 * sc, 0.042 * sc], 8)
		if s < 0.0:
			# 왼손목 메탈 시계
			k.steel()
			_limb_loft(k, [wr_p, wr_p + arm_dir * (0.018 * sc)], [0.037 * sc, 0.037 * sc], 7)
		_hand(k, wr_p + arm_dir * (0.014 * sc), arm_dir, s, sc * 0.96, skin_col)

	# 4. 머리 + 옆으로 넘긴 현대식 레이어드 헤어
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.48, 0.040 * sc, head_r * 0.72, head_r * 0.68],
		[y_head - head_r * 0.04, 0.028 * sc, head_r * 0.94, head_r * 0.96],
		[y_head + head_r * 0.45, 0.014 * sc, head_r * 1.02, head_r * 1.06],
		[y_head + head_r * 0.96, 0.004 * sc, head_r * 0.84, head_r * 0.90],
		[y_head + head_r * 1.18, 0.000 * sc, head_r * 0.42, head_r * 0.48],
	], 10)
	# 비대칭으로 쓸어 넘긴 앞머리 볼륨
	k.ball(head_r * 0.58, Vector3(-head_r * 0.24, y_head + head_r * 0.84, -head_r * 0.56), 6, Vector3(1.42, 0.66, 0.84))
	k.ball(head_r * 0.44, Vector3(head_r * 0.42, y_head + head_r * 0.70, -head_r * 0.52), 6, Vector3(1.05, 0.58, 0.74))

	# 5. 크로스 노트북 메신저백(왼쪽 골반 옆 + 오른쪽 어깨에서 대각선 스트랩)
	var bx: float = -sh_w - 0.045 * sc
	var by: float = y_hip - 0.085 * sc
	var bz: float = 0.035 * sc
	_fabric(k, bag_col, 0.07)
	k.box(Vector3(0.105, 0.270, 0.365) * sc, Vector3(bx, by, bz), 0.012 * sc)
	# 앞 덮개 + 금속 버클
	_fabric(k, bag_col.darkened(0.16), 0.06)
	k.box(Vector3(0.114, 0.140, 0.372) * sc, Vector3(bx - 0.004 * sc, by + 0.066 * sc, bz), 0.0)
	k.steel()
	for sz: float in [-0.095 * sc, 0.095 * sc]:
		k.box(Vector3(0.120, 0.028, 0.028) * sc, Vector3(bx - 0.004 * sc, by - 0.005 * sc, bz + sz), 0.0)
	# 대각선 크로스바디 스트랩(오른쪽 어깨 → 앞가슴·등 외곽 → 왼쪽 가방)
	_fabric(k, Color("#20242a"), 0.06)
	var sh_r := Vector3(0.130 * sc, y_sh - 0.004 * sc, 0.0)
	_bar(k, sh_r, Vector3(0.02 * sc, y_chest - 0.03 * sc, -0.158 * sc), 0.036 * sc, 0.014 * sc)
	_bar(k, Vector3(0.02 * sc, y_chest - 0.03 * sc, -0.158 * sc), Vector3(bx + 0.02 * sc, by + 0.11 * sc, bz - 0.12 * sc), 0.036 * sc, 0.014 * sc)
	_bar(k, sh_r, Vector3(0.02 * sc, y_chest - 0.02 * sc, 0.156 * sc), 0.036 * sc, 0.014 * sc)
	_bar(k, Vector3(0.02 * sc, y_chest - 0.02 * sc, 0.156 * sc), Vector3(bx + 0.02 * sc, by + 0.11 * sc, bz + 0.12 * sc), 0.036 * sc, 0.014 * sc)


# =========================================================================
# 6. person_mod_b : 오늘날 배낭 여행객/대학생 (1.72m, 탄탄한 보통 체격)
#    높이 묶은 포니테일 + 후드 집업(livery 1, 뒤로 젖힌 후드 깃·흰 조임끈·골지 소매단)
#    + 카고 바지(허벅지 옆 주머니·접힌 밑단) + 두툼한 러닝화 + 대형 데이팩 배낭
# =========================================================================
static func _person_mod_b(k: MeshKit) -> void:
	var h: float = 1.72
	var sc: float = h / 1.75
	var head_r: float = 0.105
	var sh_w: float = 0.208
	var hip_w: float = 0.098
	var stride: float = -0.98
	var skin_col := Color("#c48a62")
	var hair_col := Color("#1e1714")
	var pants_col := Color("#4b5440")
	var inner_col := Color("#e8e6de")
	var shoe_col := Color("#364558")
	var bag_col := Color("#2f4860")

	var y_ankle: float = 0.068 * sc
	var y_knee: float = h * 0.278
	var y_hip: float = h * 0.504
	var y_waist: float = h * 0.598
	var y_chest: float = h * 0.728
	var y_sh: float = h * 0.806
	var y_neck: float = h * 0.842
	var y_head: float = h - head_r * 1.14

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.04 * sc, "coat_w": sh_w * 0.98,
			"collar_col": inner_col,
			"bag_box": [Vector3(0.30, 0.42, 0.17), Vector3(0.0, y_chest - 0.05, 0.20), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 카고 바지(허벅지 옆 패치 주머니 + 밑단 접힘) + 두툼한 러닝화
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.11 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.022 * sc if fwd > 0.0 else 0.0), fwd * 0.20 * sc)
		_fabric(k, pants_col, 0.07)
		_limb_loft(k, [hip, knee, ankle], [0.088 * sc, 0.074 * sc, 0.058 * sc], 8)
		# 허벅지 옆 카고 주머니
		_fabric(k, pants_col.darkened(0.10), 0.07)
		k.box(Vector3(0.030, 0.125, 0.105) * sc, Vector3(s * (hip_w + 0.080 * sc), lerpf(y_hip, y_knee, 0.48), fwd * 0.045 * sc), 0.0)
		_shoe(k, ankle, sc, 0.16 if fwd > 0.0 else -0.02, shoe_col, Color("#eceae2"), "sneaker")
	_fabric(k, pants_col, 0.07)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.184 * sc, 0.136 * sc, 0.186 * sc, 0.138 * sc, 10)

	# 2. 집업 후드티(livery 1) + 골지 밑단 + 안쪽 흰 티셔츠 + 뒤로 넘긴 후드 깃 + 조임끈
	_coat_livery(k, 1, 1.0, 0.06)
	_oval_loft(k, [
		[y_hip - 0.04 * sc,   0.004 * sc, 0.194 * sc, 0.146 * sc],
		[y_waist,             0.002 * sc, 0.190 * sc, 0.142 * sc],
		[y_chest,             0.000 * sc, 0.202 * sc, 0.146 * sc],
		[y_sh - 0.020 * sc,   0.002 * sc, sh_w * 0.98, 0.124 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.72, 0.098 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.074 * sc, 0.072 * sc],
	], 10)
	# 골지 허리단
	_coat_livery(k, 1, 0.84, 0.07)
	_oval_ring(k, y_hip - 0.045 * sc, y_hip - 0.005 * sc, 0.004 * sc, 0.198 * sc, 0.150 * sc, 0.198 * sc, 0.150 * sc, 10)
	# 중앙 지퍼 줄 + 안쪽 흰 라운드 티셔츠
	_fabric(k, inner_col, 0.03)
	k.box(Vector3(0.076, 0.082, 0.022) * sc, Vector3(0.0, y_neck - 0.025 * sc, -0.090 * sc), 0.0)
	k.steel()
	k.box(Vector3(0.012, y_sh - y_hip - 0.06 * sc, 0.012) * sc, Vector3(0.0, (y_chest + y_hip) * 0.5, -0.146 * sc), 0.0)
	# 목 둘레 둥근 후드 깃(뒤쪽으로 풍성하게 접혀 있음) + 흰 후드 조임끈 2줄
	_coat_livery(k, 1, 0.88, 0.06)
	_oval_loft(k, [
		[y_sh - 0.020 * sc,  0.042 * sc, 0.142 * sc, 0.128 * sc],
		[y_neck + 0.006 * sc, 0.032 * sc, 0.128 * sc, 0.118 * sc],
		[y_neck + 0.030 * sc, 0.022 * sc, 0.096 * sc, 0.094 * sc],
	], 10)
	_fabric(k, inner_col, 0.03)
	for s: float in [-1.0, 1.0]:
		_bar(k, Vector3(s * 0.038 * sc, y_neck - 0.018 * sc, -0.104 * sc), Vector3(s * 0.046 * sc, y_chest - 0.04 * sc, -0.148 * sc), 0.010 * sc, 0.010 * sc)

	# 3. 래글런 후드 소매 + 골지 소매단 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = s * stride
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.028 * sc), y_waist + 0.03 * sc, af * 0.09 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.030 * sc), y_hip + 0.02 * sc, af * 0.23 * sc - 0.02 * sc)
		_coat_livery(k, 1, 1.0, 0.06)
		k.ball(0.052 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.054 * sc, 0.048 * sc, 0.043 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.84, 0.07)
		_limb_loft(k, [wr_p - arm_dir * (0.046 * sc), wr_p], [0.046 * sc, 0.042 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.94, skin_col)

	# 4. 머리 + 높이 묶은 포니테일 + 머리끈
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.42, 0.036 * sc, head_r * 0.78, head_r * 0.76],
		[y_head + head_r * 0.15, 0.020 * sc, head_r * 0.98, head_r * 1.02],
		[y_head + head_r * 0.78, 0.006 * sc, head_r * 0.92, head_r * 0.98],
		[y_head + head_r * 1.12, 0.002 * sc, head_r * 0.50, head_r * 0.54],
	], 10)
	# 머리끈 + 뒤로 곡선 그리며 내려오는 포니테일 꼬리
	_fabric(k, Color("#c45c44"), 0.04)
	var tie_p := Vector3(0.0, y_head + head_r * 0.52, head_r * 1.04)
	k.ball(0.024 * sc, tie_p, 6)
	_hair(k, hair_col)
	_limb_loft(k, [
		tie_p,
		tie_p + Vector3(0.0, 0.015 * sc, 0.068 * sc),
		tie_p + Vector3(0.0, -0.085 * sc, 0.115 * sc),
		tie_p + Vector3(0.0, -0.205 * sc, 0.105 * sc),
	], [0.028 * sc, 0.046 * sc, 0.042 * sc, 0.018 * sc], 7)

	# 5. 대형 현대식 데이팩 배낭(둥근 윗면·앞 주머니·상단 손잡이·쌍 어깨끈)
	var bz: float = 0.215 * sc
	var by: float = y_chest - 0.055 * sc
	_fabric(k, bag_col, 0.07)
	_oval_loft(k, [
		[by - 0.195 * sc, bz, 0.155 * sc, 0.095 * sc],
		[by - 0.060 * sc, bz, 0.165 * sc, 0.105 * sc],
		[by + 0.120 * sc, bz - 0.008 * sc, 0.150 * sc, 0.095 * sc],
		[by + 0.205 * sc, bz - 0.020 * sc, 0.105 * sc, 0.068 * sc],
	], 10)
	# 앞쪽 지퍼 주머니 + 포인트 지퍼줄
	_fabric(k, bag_col.darkened(0.18), 0.07)
	k.box(Vector3(0.220, 0.175, 0.058) * sc, Vector3(0.0, by - 0.075 * sc, bz + 0.102 * sc), 0.0)
	_fabric(k, Color("#d4963c"), 0.05)
	k.box(Vector3(0.200, 0.016, 0.016) * sc, Vector3(0.0, by - 0.010 * sc, bz + 0.132 * sc), 0.0)
	# 상단 고리 + 쌍 어깨끈
	_fabric(k, Color("#1f242c"), 0.06)
	k.box(Vector3(0.070, 0.036, 0.020) * sc, Vector3(0.0, by + 0.220 * sc, bz - 0.020 * sc), 0.0)
	for s: float in [-1.0, 1.0]:
		var sx: float = s * 0.132 * sc
		_bar(k, Vector3(sx, by + 0.15 * sc, bz - 0.06 * sc), Vector3(sx, y_sh - 0.006 * sc, -0.01 * sc), 0.036 * sc, 0.016 * sc)
		_bar(k, Vector3(sx, y_sh - 0.010 * sc, -0.01 * sc), Vector3(sx, y_chest - 0.04 * sc, -0.142 * sc), 0.036 * sc, 0.016 * sc)
		_bar(k, Vector3(sx, y_chest - 0.04 * sc, -0.142 * sc), Vector3(s * 0.185 * sc, y_waist + 0.01 * sc, 0.01 * sc), 0.028 * sc, 0.014 * sc)
		_bar(k, Vector3(s * 0.185 * sc, y_waist + 0.01 * sc, 0.01 * sc), Vector3(sx, by - 0.14 * sc, bz - 0.05 * sc), 0.028 * sc, 0.014 * sc)


# =========================================================================
# 7. person_mod_c : 오늘날 중년 외출객 (1.74m, 다부지고 통통한 체격)
#    풍성한 곱슬 헤어 실루엣 + 가로 퀼팅 다운 패딩 재킷(livery 1, 높은 하이넥 칼라·탄력 소매단)
#    + 여유 있는 와이드 팬츠 + 발목 워킹 부츠 + 오른 어깨에 멘 장바구니 캔버스 토트백
# =========================================================================
static func _person_mod_c(k: MeshKit) -> void:
	var h: float = 1.74
	var sc: float = h / 1.75
	var head_r: float = 0.108
	var sh_w: float = 0.238
	var hip_w: float = 0.112
	var stride: float = 0.86
	var skin_col := Color("#a8704e")
	var hair_col := Color("#1a1513")
	var pants_col := Color("#2a2f3a")
	var shoe_col := Color("#3d2c22")
	var tote_col := Color("#dcd2bc")

	var y_ankle: float = 0.070 * sc
	var y_knee: float = h * 0.276
	var y_hip: float = h * 0.502
	var y_waist: float = h * 0.596
	var y_chest: float = h * 0.726
	var y_sh: float = h * 0.804
	var y_neck: float = h * 0.840
	var y_head: float = h - head_r * 1.15

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.06 * sc, "coat_w": sh_w * 1.04,
			"carry_r": true,
			"bag_box": [Vector3(0.14, 0.34, 0.32), Vector3(sh_w + 0.06, y_hip - 0.06, 0.02), tote_col]
		})
		return

	# === LOD 0 ===
	# 1. 와이드 팬츠 + 발목 워킹 부츠
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.10 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.018 * sc if fwd > 0.0 else 0.0), fwd * 0.185 * sc)
		_fabric(k, pants_col, 0.07)
		_limb_loft(k, [hip, knee, ankle], [0.098 * sc, 0.086 * sc, 0.074 * sc], 8)
		_shoe(k, ankle, sc, 0.14 if fwd > 0.0 else -0.02, shoe_col, Color("#1c1614"), "boot")
	_fabric(k, pants_col, 0.07)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.214 * sc, 0.162 * sc, 0.218 * sc, 0.165 * sc, 10)

	# 2. 가로 퀼팅 다운 패딩 재킷(livery 1, 볼록한 가로 배플 4단 + 높은 스탠드 칼라)
	_coat_livery(k, 1, 1.0, 0.05)
	_oval_loft(k, [
		[y_hip - 0.06 * sc,   0.004 * sc, 0.236 * sc, 0.186 * sc],
		[y_hip + 0.02 * sc,   0.003 * sc, 0.246 * sc, 0.194 * sc],
		[y_waist - 0.02 * sc, 0.002 * sc, 0.232 * sc, 0.182 * sc],
		[y_waist + 0.05 * sc, 0.000 * sc, 0.248 * sc, 0.194 * sc],
		[y_chest - 0.04 * sc, 0.000 * sc, 0.234 * sc, 0.182 * sc],
		[y_chest + 0.04 * sc, 0.000 * sc, 0.248 * sc, 0.186 * sc],
		[y_sh - 0.020 * sc,   0.002 * sc, sh_w * 1.02, 0.146 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.72, 0.114 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.088 * sc, 0.084 * sc],
	], 10)
	# 높은 패딩 스탠드 칼라 + 앞 중앙 짙은 지퍼 여밈대
	_coat_livery(k, 1, 0.88, 0.05)
	_oval_loft(k, [
		[y_neck - 0.018 * sc, 0.006 * sc, 0.096 * sc, 0.092 * sc],
		[y_neck + 0.024 * sc, 0.004 * sc, 0.104 * sc, 0.100 * sc],
		[y_neck + 0.052 * sc, 0.004 * sc, 0.098 * sc, 0.094 * sc],
	], 10)
	_fabric(k, Color("#20242a"), 0.05)
	k.box(Vector3(0.022, y_neck - y_hip + 0.06 * sc, 0.016) * sc, Vector3(0.0, (y_neck + y_hip) * 0.5 - 0.01 * sc, -0.190 * sc), 0.0)

	# 3. 도톰한 패딩 소매(배플 링 2단) + 탄력 밴드 소매단 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = 0.08 if s > 0.0 else s * stride
		var sh_p := Vector3(s * (sh_w * 0.88), y_sh - 0.050 * sc, 0.004 * sc)
		var mid_u := Vector3(s * (sh_w + 0.026 * sc), lerpf(y_sh, y_waist, 0.48), af * 0.04 * sc + 0.015 * sc)
		var elb_p := Vector3(s * (sh_w + 0.042 * sc), y_waist + 0.025 * sc, af * 0.09 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.045 * sc), y_hip + 0.015 * sc, af * 0.21 * sc - 0.02 * sc)
		_coat_livery(k, 1, 1.0, 0.05)
		k.ball(0.066 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, mid_u, elb_p, wr_p], [0.066 * sc, 0.068 * sc, 0.058 * sc, 0.054 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_fabric(k, Color("#22262c"), 0.06)
		_limb_loft(k, [wr_p - arm_dir * (0.036 * sc), wr_p], [0.048 * sc, 0.044 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.98, skin_col)

	# 4. 머리 + 풍성한 곱슬 헤어 볼륨(아프로/컬리 헤일로 실루엣)
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.30, 0.036 * sc, head_r * 1.08, head_r * 1.08],
		[y_head + head_r * 0.25, 0.022 * sc, head_r * 1.32, head_r * 1.32],
		[y_head + head_r * 0.85, 0.010 * sc, head_r * 1.24, head_r * 1.26],
		[y_head + head_r * 1.32, 0.004 * sc, head_r * 0.78, head_r * 0.82],
	], 10)
	# 곱슬 외곽 텍스처 덩어리(4개 보조 구체로 부드러운 곱슬 윤곽)
	for pos: Vector3 in [
		Vector3(-head_r * 0.85, y_head + head_r * 0.78, -head_r * 0.20),
		Vector3(head_r * 0.85, y_head + head_r * 0.78, -head_r * 0.20),
		Vector3(0.0, y_head + head_r * 1.12, -head_r * 0.38),
		Vector3(0.0, y_head + head_r * 0.55, head_r * 0.98),
	]:
		k.ball(head_r * 0.54, pos, 6)

	# 5. 오른 어깨에 멘 넓은 캔버스 토트백(장바구니 꾸러미·녹색 채소 잎 살짝 보임)
	var tx: float = sh_w + 0.088 * sc
	var ty: float = y_hip - 0.055 * sc
	var tz: float = 0.030 * sc
	_fabric(k, tote_col, 0.06)
	k.loft([
		[Vector3(tx - 0.062 * sc, ty - 0.165 * sc, tz - 0.145 * sc), Vector3(tx + 0.062 * sc, ty - 0.165 * sc, tz - 0.145 * sc), Vector3(tx + 0.062 * sc, ty - 0.165 * sc, tz + 0.145 * sc), Vector3(tx - 0.062 * sc, ty - 0.165 * sc, tz + 0.145 * sc)],
		[Vector3(tx - 0.072 * sc, ty + 0.165 * sc, tz - 0.175 * sc), Vector3(tx + 0.072 * sc, ty + 0.165 * sc, tz - 0.175 * sc), Vector3(tx + 0.072 * sc, ty + 0.165 * sc, tz + 0.175 * sc), Vector3(tx - 0.072 * sc, ty + 0.165 * sc, tz + 0.175 * sc)],
	], true, true, true, 0.5)
	# 토트백 포인트 가로줄 + 안쪽 종이봉투·바게트/채소 끝
	_fabric(k, Color("#3a5a48"), 0.06)
	k.box(Vector3(0.142, 0.042, 0.325) * sc, Vector3(tx, ty + 0.04 * sc, tz), 0.0)
	_fabric(k, Color("#c6985a"), 0.06)
	k.at(Vector3(tx, ty + 0.195 * sc, tz - 0.05 * sc), Vector3(0.15, 0.0, -0.10))
	k.cyl(0.032 * sc, 0.14 * sc, Vector3.ZERO, "y", 6)
	k.home()
	_fabric(k, Color("#4b7844"), 0.06)
	k.ball(0.046 * sc, Vector3(tx, ty + 0.185 * sc, tz + 0.055 * sc), 6, Vector3(0.8, 1.1, 1.0))
	# 어깨·팔 바깥쪽으로 자연스럽게 걸리는 캔버스 손잡이 끈 2줄
	_fabric(k, tote_col.darkened(0.12), 0.06)
	var sh_top := Vector3(sh_w * 0.92, y_sh - 0.010 * sc, 0.01 * sc)
	_bar(k, Vector3(tx, ty + 0.155 * sc, tz - 0.095 * sc), sh_top + Vector3(0.025 * sc, -0.02 * sc, -0.045 * sc), 0.022 * sc, 0.012 * sc)
	_bar(k, Vector3(tx, ty + 0.155 * sc, tz + 0.095 * sc), sh_top + Vector3(0.025 * sc, -0.02 * sc, 0.045 * sc), 0.022 * sc, 0.012 * sc)


# =========================================================================
# 8. person_mod_d : 오늘날 어르신 여행객 (1.62m, 아담하고 단정한 체격)
#    단정한 은발 웨이브 단발 + 경량 방풍 재킷(livery 1)·접힌 셔츠 칼라·니트 머플러
#    + 소매 탭 커프스 + 편한 일자 바지 + 쿠션 워킹화
#    + 오른손으로 끌고 가는 현대식 바퀴 달린 기내용 캐리어(바퀴 y=0 접지!)
# =========================================================================
static func _person_mod_d(k: MeshKit) -> void:
	var h: float = 1.62
	var sc: float = h / 1.75
	var head_r: float = 0.104
	var sh_w: float = 0.198
	var hip_w: float = 0.096
	var stride: float = -0.74
	var skin_col := Color("#e8bc9a")
	var hair_col := Color("#d0cec8")
	var pants_col := Color("#39404b")
	var scarf_col := Color("#b85d48")
	var shoe_col := Color("#2a2d34")
	var case_col := Color("#3d6278")

	var y_ankle: float = 0.068 * sc
	var y_knee: float = h * 0.278
	var y_hip: float = h * 0.502
	var y_waist: float = h * 0.596
	var y_chest: float = h * 0.726
	var y_sh: float = h * 0.804
	var y_neck: float = h * 0.840
	var y_head: float = h - head_r * 1.14

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.06 * sc, "coat_w": sh_w * 0.98,
			"collar_col": scarf_col, "carry_r": true,
			"bag_box": [Vector3(0.24, 0.44, 0.34), Vector3(sh_w + 0.11, 0.25, 0.38), case_col]
		})
		return

	# === LOD 0 ===
	# 1. 일자 바지 + 쿠션 워킹화
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.09 - 0.015) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.016 * sc if fwd > 0.0 else 0.0), fwd * 0.165 * sc)
		_fabric(k, pants_col, 0.06)
		_limb_loft(k, [hip, knee, ankle], [0.082 * sc, 0.070 * sc, 0.058 * sc], 8)
		_shoe(k, ankle, sc, 0.12 if fwd > 0.0 else -0.02, shoe_col, Color("#e4e2dc"), "sneaker")
	_fabric(k, pants_col, 0.06)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.178 * sc, 0.132 * sc, 0.180 * sc, 0.134 * sc, 10)

	# 2. 경량 방풍 재킷(livery 1) + 접힌 칼라 + 따뜻한 니트 머플러
	_coat_livery(k, 1, 1.0, 0.05)
	_oval_loft(k, [
		[y_hip - 0.06 * sc,   0.004 * sc, 0.198 * sc, 0.152 * sc],
		[y_waist,             0.002 * sc, 0.190 * sc, 0.146 * sc],
		[y_chest,             0.000 * sc, 0.198 * sc, 0.146 * sc],
		[y_sh - 0.020 * sc,   0.002 * sc, sh_w * 0.98, 0.122 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.70, 0.096 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.072 * sc, 0.068 * sc],
	], 10)
	# 접힌 재킷 칼라
	_coat_livery(k, 1, 0.85, 0.05)
	_oval_ring(k, y_neck - 0.022 * sc, y_neck + 0.022 * sc, 0.012 * sc, 0.088 * sc, 0.082 * sc, 0.096 * sc, 0.088 * sc, 10)
	# 목에 둘러 앞으로 늘어뜨린 니트 머플러(줄무늬 끝장식 포함)
	_fabric(k, scarf_col, 0.05)
	_oval_ring(k, y_neck - 0.036 * sc, y_neck + 0.018 * sc, -0.002 * sc, 0.096 * sc, 0.092 * sc, 0.086 * sc, 0.084 * sc, 10)
	_bar(k, Vector3(-0.022 * sc, y_neck - 0.022 * sc, -0.092 * sc), Vector3(-0.030 * sc, y_waist + 0.04 * sc, -0.155 * sc), 0.064 * sc, 0.022 * sc)
	_fabric(k, Color("#e4d6be"), 0.04)
	k.box(Vector3(0.066, 0.022, 0.024) * sc, Vector3(-0.028 * sc, y_waist + 0.06 * sc, -0.152 * sc), 0.0)

	# 3. 양팔 + 탭 소매단 (오른손은 뒤로 살짝 뻗어 캐리어 손잡이를 쥠)
	var grip_pos := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p: Vector3
		var wr_p: Vector3
		if s > 0.0:
			elb_p = Vector3(sh_w + 0.030 * sc, y_waist + 0.025 * sc, 0.065 * sc)
			wr_p = Vector3(sh_w + 0.042 * sc, y_hip + 0.025 * sc, 0.175 * sc)
		else:
			var af: float = s * stride
			elb_p = Vector3(-sh_w - 0.024 * sc, y_waist + 0.03 * sc, af * 0.08 * sc + 0.02 * sc)
			wr_p = Vector3(-sh_w - 0.028 * sc, y_hip + 0.02 * sc, af * 0.20 * sc - 0.02 * sc)
		_coat_livery(k, 1, 1.0, 0.05)
		k.ball(0.048 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.050 * sc, 0.044 * sc, 0.039 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 0.84, 0.06)
		_limb_loft(k, [wr_p - arm_dir * (0.042 * sc), wr_p], [0.044 * sc, 0.044 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.94, skin_col)
		if s > 0.0:
			grip_pos = wr_p + arm_dir * (0.024 * sc)

	# 4. 머리 + 단정한 은발 짧은 웨이브 단발
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.72, 0.034 * sc, head_r * 1.04, head_r * 1.02],
		[y_head - head_r * 0.22, 0.026 * sc, head_r * 1.12, head_r * 1.10],
		[y_head + head_r * 0.36, 0.014 * sc, head_r * 1.08, head_r * 1.08],
		[y_head + head_r * 0.92, 0.004 * sc, head_r * 0.84, head_r * 0.88],
		[y_head + head_r * 1.14, 0.002 * sc, head_r * 0.44, head_r * 0.48],
	], 10)
	k.ball(head_r * 0.52, Vector3(head_r * 0.30, y_head + head_r * 0.72, -head_r * 0.62), 6, Vector3(1.22, 0.64, 0.72))

	# 5. 바퀴 달린 현대식 기내용 하드 캐리어(뒤쪽 기울임 + 2단 텔레스코픽 손잡이가 오른손에 정확히 연결 + 바퀴 y=0 접지)
	var cx: float = grip_pos.x + 0.030 * sc
	var wheel_r: float = 0.030 * sc
	var wheel_z: float = grip_pos.z + 0.245 * sc
	# 바퀴 2개(정확히 y=wheel_r 중심 -> 바닥 y=0 접지!)
	k.rubber()
	for sx: float in [-0.088 * sc, 0.088 * sc]:
		k.cyl(wheel_r, 0.026 * sc, Vector3(cx + sx, wheel_r, wheel_z), "x", 8)
	# 약간 기울어진 캐리어 본체(가로 리브 무늬)
	var body_c := Vector3(cx, 0.245 * sc, wheel_z - 0.055 * sc)
	k.at(body_c, Vector3(-0.34, 0.0, 0.0))
	_fabric(k, case_col, 0.04)
	k.box(Vector3(0.240, 0.410, 0.195) * sc, Vector3.ZERO, 0.014 * sc)
	# 중앙 지퍼 테두리 + 가로 리브 2줄
	_fabric(k, Color("#1f242a"), 0.05)
	k.box(Vector3(0.246, 0.416, 0.018) * sc, Vector3.ZERO, 0.0)
	_fabric(k, case_col.lightened(0.14), 0.04)
	for ry: float in [-0.08 * sc, 0.08 * sc]:
		k.box(Vector3(0.248, 0.022, 0.160) * sc, Vector3(0.0, ry, 0.0), 0.0)
	k.home()
	# 캐리어 상단에서 오른손까지 이어지는 쌍 알루미늄 텔레스코픽 손잡이 봉 + 그립
	k.steel()
	var top_case := Vector3(cx, 0.435 * sc, wheel_z - 0.125 * sc)
	for sx: float in [-0.052 * sc, 0.052 * sc]:
		_bar(k, top_case + Vector3(sx, 0, 0), grip_pos + Vector3(sx + 0.025 * sc, 0, 0), 0.013 * sc, 0.013 * sc)
	k.rubber()
	k.box(Vector3(0.130, 0.026, 0.026) * sc, grip_pos + Vector3(0.025 * sc, 0.0, 0.0), 0.0)


# =========================================================================
# 9. person_mod_e : 오늘날 청소년/학생 (1.38m, 활기찬 체격)
#    접힌 니트 비니 모자 + 앞머리·뒷머리 + 투톤 래글런 점퍼(livery 1 몸통 + 크림 소매)
#    + 줄무늬 골지 옷깃·소매단·허리단 + 접힌 데님 청바지 + 하이탑 캔버스 운동화
#    + 등 뒤 드로스트링 슬링 짐색
# =========================================================================
static func _person_mod_e(k: MeshKit) -> void:
	var h: float = 1.38
	var sc: float = h / 1.75
	var head_r: float = 0.104
	var sh_w: float = 0.172
	var hip_w: float = 0.086
	var stride: float = 1.06
	var skin_col := Color("#d59a72")
	var hair_col := Color("#261c16")
	var beanie_col := Color("#b86b2e")
	var sleeve_col := Color("#e4dfd4")
	var jeans_col := Color("#304c74")
	var shoe_col := Color("#24272e")
	var bag_col := Color("#2e6e7a")

	var y_ankle: float = 0.068 * sc
	var y_knee: float = h * 0.280
	var y_hip: float = h * 0.498
	var y_waist: float = h * 0.590
	var y_chest: float = h * 0.716
	var y_sh: float = h * 0.794
	var y_neck: float = h * 0.830
	var y_head: float = h - head_r * 1.13

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "hat_col": beanie_col, "pants": jeans_col,
			"shoe": shoe_col, "hem_y": y_hip - 0.03 * sc, "coat_w": sh_w * 1.02,
			"collar_col": sleeve_col,
			"bag_box": [Vector3(0.22, 0.28, 0.09), Vector3(0.0, y_chest - 0.04, 0.135), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 인디고 청바지(밑단 밝은 안감 롤업 커프) + 하이탑 캔버스 운동화(흰 앞코·흰 밑창)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.12 - 0.02) * sc)
		var hem := Vector3(s * hip_w, y_ankle + 0.060 * sc + (0.020 * sc if fwd > 0.0 else 0.0), fwd * 0.20 * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.024 * sc if fwd > 0.0 else 0.0), fwd * 0.215 * sc)
		_fabric(k, jeans_col, 0.07)
		_limb_loft(k, [hip, knee, hem], [0.080 * sc, 0.066 * sc, 0.056 * sc], 8)
		# 청바지 롤업 밑단
		_fabric(k, Color("#8ea4c2"), 0.06)
		_limb_loft(k, [hem - Vector3(0, 0.032 * sc, 0), hem], [0.060 * sc, 0.060 * sc], 8)
		# 하이탑 발목 칼라 + 스니커즈
		_fabric(k, shoe_col, 0.05)
		_limb_loft(k, [hem - Vector3(0, 0.028 * sc, 0), ankle], [0.052 * sc, 0.050 * sc], 8)
		_shoe(k, ankle, sc * 1.04, 0.18 if fwd > 0.0 else -0.04, shoe_col, Color("#f0eee8"), "sneaker")
		# 흰 고무 앞코(캔버스화 특징)
		_fabric(k, Color("#f0eee8"), 0.04)
		k.ball(0.038 * sc, Vector3(ankle.x, maxf(0.040 * sc, ankle.y - 0.025 * sc), ankle.z - 0.125 * sc), 6, Vector3(1.1, 0.65, 0.9))
	_fabric(k, jeans_col, 0.07)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.06 * sc, 0.0, 0.160 * sc, 0.120 * sc, 0.162 * sc, 0.122 * sc, 10)

	# 2. 투톤 래글런 점퍼 몸통(livery 1) + 줄무늬 골지 칼라·허리단 + 스냅 단추줄
	_coat_livery(k, 1, 1.0, 0.06)
	_oval_loft(k, [
		[y_hip - 0.02 * sc,   0.004 * sc, 0.178 * sc, 0.138 * sc],
		[y_waist,             0.002 * sc, 0.176 * sc, 0.136 * sc],
		[y_chest,             0.000 * sc, 0.186 * sc, 0.140 * sc],
		[y_sh - 0.018 * sc,   0.002 * sc, sh_w * 1.00, 0.118 * sc],
		[y_sh + 0.008 * sc,   0.004 * sc, sh_w * 0.72, 0.094 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.066 * sc, 0.064 * sc],
	], 10)
	# 줄무늬 골지 허리단·목깃
	_fabric(k, Color("#242933"), 0.05)
	_oval_ring(k, y_hip - 0.032 * sc, y_hip + 0.006 * sc, 0.004 * sc, 0.182 * sc, 0.142 * sc, 0.182 * sc, 0.142 * sc, 10)
	_oval_ring(k, y_neck - 0.020 * sc, y_neck + 0.020 * sc, 0.006 * sc, 0.078 * sc, 0.076 * sc, 0.074 * sc, 0.072 * sc, 10)
	_fabric(k, sleeve_col, 0.04)
	_oval_ring(k, y_hip - 0.018 * sc, y_hip - 0.008 * sc, 0.004 * sc, 0.185 * sc, 0.145 * sc, 0.185 * sc, 0.145 * sc, 10)
	_oval_ring(k, y_neck - 0.004 * sc, y_neck + 0.006 * sc, 0.006 * sc, 0.080 * sc, 0.078 * sc, 0.079 * sc, 0.077 * sc, 10)
	# 앞 스냅 단추 4개
	_fabric(k, sleeve_col, 0.04)
	for i: int in range(4):
		var by: float = lerpf(y_hip + 0.04 * sc, y_chest + 0.05 * sc, float(i) / 3.0)
		k.cyl(0.010 * sc, 0.008 * sc, Vector3(0.0, by, -0.140 * sc), "z", 5)

	# 3. 대비색 크림 래글런 소매 + 줄무늬 골지 소매단 + 손
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = s * stride
		var sh_p := Vector3(s * (sh_w * 0.88), y_sh - 0.042 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.024 * sc), y_waist + 0.03 * sc, af * 0.095 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.030 * sc), y_hip + 0.03 * sc, af * 0.25 * sc - 0.02 * sc)
		_fabric(k, sleeve_col, 0.05)
		k.ball(0.050 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.050 * sc, 0.044 * sc, 0.040 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_fabric(k, Color("#242933"), 0.05)
		_limb_loft(k, [wr_p - arm_dir * (0.042 * sc), wr_p], [0.044 * sc, 0.040 * sc], 8)
		_hand(k, wr_p, arm_dir, s, sc * 0.98, skin_col)

	# 4. 머리 + 앞·뒷머리 살짝 보이는 접힌 니트 비니 모자
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_head - head_r * 0.48, 0.036 * sc, head_r * 0.78, head_r * 0.74],
		[y_head + head_r * 0.28, 0.022 * sc, head_r * 0.94, head_r * 0.96],
	], 8)
	k.ball(head_r * 0.48, Vector3(-head_r * 0.20, y_head + head_r * 0.46, -head_r * 0.68), 6, Vector3(1.35, 0.48, 0.68))
	# 니트 비니 (접힌 테두리 띠 + 뒤로 살짝 늘어진 둥근 크라운)
	k.at(Vector3(0.0, y_head + head_r * 0.45, 0.014 * sc), Vector3(0.18, 0.0, 0.0))
	_fabric(k, beanie_col.darkened(0.12), 0.07)
	_oval_ring(k, -0.010 * sc, 0.036 * sc, 0.0, head_r * 1.12, head_r * 1.16, head_r * 1.14, head_r * 1.18, 10)
	_fabric(k, beanie_col, 0.07)
	_oval_loft(k, [
		[0.032 * sc, 0.000 * sc, head_r * 1.06, head_r * 1.10],
		[0.088 * sc, 0.012 * sc, head_r * 0.94, head_r * 0.98],
		[0.132 * sc, 0.024 * sc, head_r * 0.56, head_r * 0.60],
	], 10)
	k.home()

	# 5. 등 뒤 드로스트링 짐색(삼각 주름 실루엣 + 조임 끈 2줄)
	var bz: float = 0.145 * sc
	var by: float = y_chest - 0.045 * sc
	_fabric(k, bag_col, 0.06)
	_oval_loft(k, [
		[by - 0.135 * sc, bz, 0.135 * sc, 0.056 * sc],
		[by + 0.010 * sc, bz, 0.122 * sc, 0.052 * sc],
		[by + 0.125 * sc, bz - 0.012 * sc, 0.076 * sc, 0.038 * sc],
	], 8)
	_fabric(k, Color("#e8e4da"), 0.04)
	for s: float in [-1.0, 1.0]:
		var sx: float = s * 0.110 * sc
		_bar(k, Vector3(s * 0.055 * sc, by + 0.115 * sc, bz - 0.01 * sc), Vector3(sx, y_sh - 0.008 * sc, -0.01 * sc), 0.014 * sc, 0.012 * sc)
		_bar(k, Vector3(sx, y_sh - 0.012 * sc, -0.01 * sc), Vector3(sx, y_waist + 0.02 * sc, -0.136 * sc), 0.014 * sc, 0.012 * sc)
		_bar(k, Vector3(sx, y_waist + 0.02 * sc, -0.136 * sc), Vector3(s * 0.115 * sc, by - 0.115 * sc, bz - 0.01 * sc), 0.014 * sc, 0.012 * sc)


# =========================================================================
# 10. person_mod_f : 오늘날 장거리 외출객 (1.82m, 키 크고 슬림한 체격)
#     어깨 길이 생머리(가운데 가르마) + 긴 오픈 롱코트(livery 1)·안쪽 크림 니트+셔츠 깃
#     + 접어 올린 대비색 소매 커프스 + 슬림 바지 + 가죽 첼시 부츠
#     + 왼손에 든 원통형 캔버스 위켄더 더플백
# =========================================================================
static func _person_mod_f(k: MeshKit) -> void:
	var h: float = 1.82
	var sc: float = h / 1.75
	var head_r: float = 0.106
	var sh_w: float = 0.214
	var hip_w: float = 0.098
	var stride: float = -1.00
	var skin_col := Color("#ebbfa0")
	var hair_col := Color("#3d281b")
	var pants_col := Color("#232730")
	var knit_col := Color("#e4ddd0")
	var cuff_col := Color("#c6bcac")
	var shoe_col := Color("#2b1c15")
	var bag_col := Color("#4e5a46")

	var y_ankle: float = 0.070 * sc
	var y_knee: float = h * 0.278
	var y_hip: float = h * 0.506
	var y_waist: float = h * 0.602
	var y_chest: float = h * 0.732
	var y_sh: float = h * 0.810
	var y_neck: float = h * 0.846
	var y_head: float = h - head_r * 1.14

	if k.lod > 0:
		_simple_person(k, {
			"h": h, "head_r": head_r, "sh_w": sh_w, "hip_w": hip_w, "stride": stride,
			"skin": skin_col, "hair": hair_col, "pants": pants_col,
			"shoe": shoe_col, "hem_y": y_knee + 0.04 * sc, "coat_w": sh_w * 0.98,
			"collar_col": knit_col, "carry_l": true,
			"bag_box": [Vector3(0.20, 0.22, 0.46), Vector3(-sh_w - 0.10, y_hip - 0.18, 0.02), bag_col]
		})
		return

	# === LOD 0 ===
	# 1. 슬림 바지 + 가죽 첼시 부츠(옆면 탄력 고어 패널 표현)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.11 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.020 * sc if fwd > 0.0 else 0.0), fwd * 0.20 * sc)
		_fabric(k, pants_col, 0.06)
		_limb_loft(k, [hip, knee, ankle], [0.080 * sc, 0.064 * sc, 0.050 * sc], 8)
		_shoe(k, ankle, sc, 0.14 if fwd > 0.0 else -0.02, shoe_col, Color("#16110e"), "boot")

	# 2. 종아리 윗선까지 내려오는 오픈 롱코트(livery 1) + 앞 중앙 크림 니트 세로 패널 + 라펠
	_coat_livery(k, 1, 1.0, 0.06)
	_oval_loft(k, [
		[y_knee + 0.04 * sc,  0.008 * sc, 0.242 * sc, 0.206 * sc],
		[y_hip - 0.02 * sc,   0.005 * sc, 0.206 * sc, 0.160 * sc],
		[y_waist,             0.002 * sc, 0.182 * sc, 0.138 * sc],
		[y_chest,             0.000 * sc, 0.204 * sc, 0.144 * sc],
		[y_sh - 0.022 * sc,   0.002 * sc, sh_w * 0.98, 0.122 * sc],
		[y_sh + 0.010 * sc,   0.004 * sc, sh_w * 0.70, 0.096 * sc],
		[y_neck - 0.002 * sc, 0.006 * sc, 0.072 * sc, 0.068 * sc],
	], 10)
	# 오픈 코트 안쪽 크림 니트 스웨터(앞가슴~허리까지 열려 보임) + 셔츠 칼라 + 롱 라펠
	_fabric(k, knit_col, 0.04)
	k.loft([
		[Vector3(-0.052 * sc, y_hip - 0.01 * sc, -0.145 * sc), Vector3(0.052 * sc, y_hip - 0.01 * sc, -0.145 * sc), Vector3(0.052 * sc, y_hip - 0.01 * sc, -0.168 * sc), Vector3(-0.052 * sc, y_hip - 0.01 * sc, -0.168 * sc)],
		[Vector3(-0.056 * sc, y_waist, -0.125 * sc), Vector3(0.056 * sc, y_waist, -0.125 * sc), Vector3(0.056 * sc, y_waist, -0.152 * sc), Vector3(-0.056 * sc, y_waist, -0.152 * sc)],
		[Vector3(-0.062 * sc, y_chest, -0.130 * sc), Vector3(0.062 * sc, y_chest, -0.130 * sc), Vector3(0.062 * sc, y_chest, -0.156 * sc), Vector3(-0.062 * sc, y_chest, -0.156 * sc)],
		[Vector3(-0.056 * sc, y_neck - 0.01 * sc, -0.062 * sc), Vector3(0.056 * sc, y_neck - 0.01 * sc, -0.062 * sc), Vector3(0.056 * sc, y_neck - 0.01 * sc, -0.088 * sc), Vector3(-0.056 * sc, y_neck - 0.01 * sc, -0.088 * sc)],
	], true, true, true, 0.5)
	# 스웨터 목 둥근 크루넥 + 좌우 코트 롱 라펠
	_fabric(k, Color("#f2efe6"), 0.03)
	_oval_ring(k, y_neck - 0.018 * sc, y_neck + 0.014 * sc, 0.002 * sc, 0.072 * sc, 0.070 * sc, 0.066 * sc, 0.064 * sc, 10)
	_coat_livery(k, 1, 0.85, 0.06)
	_oval_ring(k, y_neck - 0.022 * sc, y_neck + 0.024 * sc, 0.018 * sc, 0.088 * sc, 0.080 * sc, 0.096 * sc, 0.086 * sc, 10)
	for s: float in [-1.0, 1.0]:
		_bar(k, Vector3(s * 0.072 * sc, y_neck - 0.008 * sc, -0.086 * sc), Vector3(s * 0.074 * sc, y_chest, -0.158 * sc), 0.044 * sc, 0.016 * sc)
		_bar(k, Vector3(s * 0.074 * sc, y_chest, -0.158 * sc), Vector3(s * 0.066 * sc, y_hip - 0.01 * sc, -0.168 * sc), 0.038 * sc, 0.015 * sc)

	# 3. 양팔 + 접어 올린 대비색 안감 커프스 (왼손에 위켄더 더플백 들기)
	var hand_l := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry: bool = (s < 0.0)
		var af: float = 0.04 if carry else s * stride
		var sh_p := Vector3(s * (sh_w * 0.86), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.026 * sc), y_waist + 0.03 * sc, af * 0.085 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + (0.046 if carry else 0.026) * sc), y_hip + (0.005 if carry else 0.025) * sc, af * 0.21 * sc - (0.01 * sc if carry else 0.025 * sc))
		_coat_livery(k, 1, 1.0, 0.06)
		k.ball(0.050 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.052 * sc, 0.046 * sc, 0.043 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		# 접어 올린 대비색 커프스
		_fabric(k, cuff_col, 0.05)
		_limb_loft(k, [wr_p - arm_dir * (0.056 * sc), wr_p], [0.049 * sc, 0.050 * sc], 8)
		var h_pos: Vector3 = wr_p + arm_dir * (0.012 * sc)
		_hand(k, h_pos, arm_dir, s, sc * 0.94, skin_col)
		if carry:
			hand_l = h_pos + arm_dir * (0.028 * sc)

	# 4. 머리 + 어깨까지 내려오는 생머리(양옆으로 부드럽게 흘러내려 목·어깨를 감쌈)
	_head_base(k, y_neck, y_head, head_r, sc, skin_col)
	_hair(k, hair_col)
	_oval_loft(k, [
		[y_sh + 0.005 * sc,  0.044 * sc, head_r * 1.18, head_r * 1.06],
		[y_neck + 0.010 * sc, 0.036 * sc, head_r * 1.16, head_r * 1.08],
		[y_head - head_r * 0.25, 0.026 * sc, head_r * 1.14, head_r * 1.10],
		[y_head + head_r * 0.35, 0.014 * sc, head_r * 1.08, head_r * 1.08],
		[y_head + head_r * 0.95, 0.004 * sc, head_r * 0.84, head_r * 0.88],
		[y_head + head_r * 1.16, 0.002 * sc, head_r * 0.44, head_r * 0.48],
	], 10)
	# 양쪽 뺨 옆 앞머리 가닥(가운데 가르마)
	for s: float in [-1.0, 1.0]:
		_limb_loft(k, [
			Vector3(s * head_r * 0.45, y_head + head_r * 0.82, -head_r * 0.48),
			Vector3(s * head_r * 0.88, y_head + head_r * 0.12, -head_r * 0.36),
			Vector3(s * head_r * 0.96, y_neck - 0.01 * sc, -head_r * 0.18),
		], [0.024 * sc, 0.032 * sc, 0.026 * sc], 6)

	# 5. 왼손 원통형 캔버스 위켄더 더플백(가죽 보강 띠 2줄 + 곡선 손잡이)
	var dx: float = hand_l.x - 0.045 * sc
	var dy: float = hand_l.y - 0.185 * sc
	var dz: float = hand_l.z + 0.010 * sc
	_fabric(k, bag_col, 0.07)
	k.cyl(0.105 * sc, 0.450 * sc, Vector3(dx, dy, dz), "z", 10, 0.014 * sc)
	# 가죽 보강 띠 2줄 + 양 끝 원형 패널
	_leather(k, Color("#5a361e"), 0.08)
	for sz: float in [-0.115 * sc, 0.115 * sc]:
		k.cyl(0.110 * sc, 0.028 * sc, Vector3(dx, dy, dz + sz), "z", 10)
	# 손잡이 아치(왼손에 정확히 연결)
	var d_top: float = dy + 0.100 * sc
	_bar(k, Vector3(dx, d_top, dz - 0.110 * sc), Vector3(hand_l.x, hand_l.y - 0.008 * sc, dz - 0.045 * sc), 0.018 * sc, 0.016 * sc)
	_bar(k, Vector3(dx, d_top, dz + 0.110 * sc), Vector3(hand_l.x, hand_l.y - 0.008 * sc, dz + 0.045 * sc), 0.018 * sc, 0.016 * sc)
	_bar(k, Vector3(hand_l.x, hand_l.y - 0.008 * sc, dz - 0.048 * sc), Vector3(hand_l.x, hand_l.y - 0.008 * sc, dz + 0.048 * sc), 0.024 * sc, 0.022 * sc)


# =========================================================================
# 우주복 LOD 1 / 2 공통 간략형(헬멧·바이저·생명유지 배낭 실루엣 유지)
# =========================================================================
static func _simple_space_person(k: MeshKit, h: float, suit_col: Color, joint_col: Color, gold_visor: bool, bulky: bool, with_case: bool) -> void:
	var sc: float = h / 1.75
	var sh_w: float = (0.258 if bulky else 0.218) * sc
	var hip_w: float = (0.118 if bulky else 0.100) * sc
	var y_ankle: float = 0.080 * sc
	var y_hip: float = h * 0.495
	var y_chest: float = h * 0.718
	var y_sh: float = h * 0.794
	var y_neck: float = h * 0.830
	var head_r: float = (0.148 if bulky else 0.130) * sc
	var y_head: float = h - head_r * 1.04
	var stride: float = 0.72 if bulky else -0.88

	if k.lod >= 2:
		_fabric(k, suit_col, 0.04)
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var fwd: float = -s * stride
			_bar(k, Vector3(s * hip_w, y_hip, 0.0), Vector3(s * hip_w, 0.02, fwd * 0.15 * sc), (0.15 if bulky else 0.12) * sc, (0.16 if bulky else 0.13) * sc)
		k.box(Vector3(sh_w * 2.05, y_sh - y_hip + 0.06 * sc, (0.34 if bulky else 0.26) * sc), Vector3(0.0, (y_sh + y_hip) * 0.5, 0.0), 0.0)
		for idx: int in range(2):
			var s: float = -1.0 if idx == 0 else 1.0
			var af: float = 0.04 if (with_case and s > 0.0) else s * stride * 0.12 * sc
			_bar(k, Vector3(s * sh_w, y_sh - 0.03 * sc, 0.0), Vector3(s * (sh_w + 0.04 * sc), y_hip, af), (0.11 if bulky else 0.09) * sc, (0.11 if bulky else 0.09) * sc)
		k.box(Vector3(head_r * 2.0, head_r * 2.0, head_r * 2.0), Vector3(0.0, y_head, 0.0), 0.0)
		# 생명유지 배낭
		k.box(Vector3((0.36 if bulky else 0.28) * sc, (0.48 if bulky else 0.36) * sc, (0.20 if bulky else 0.14) * sc), Vector3(0.0, y_chest - 0.04 * sc, (0.26 if bulky else 0.20) * sc), 0.0)
		# 바이저
		if gold_visor:
			k.paint(Color("#c99834"), 0.14, 0.90, 0.02)
		else:
			k.glass()
		k.box(Vector3(head_r * 1.5, head_r * 1.1, head_r * 0.6), Vector3(0.0, y_head + 0.01 * sc, -head_r * 0.85), 0.0)
		return

	# LOD 1: <= 400 tris
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip, 0.0)
		var knee := Vector3(s * hip_w, h * 0.270, (fwd * 0.09 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.018 * sc if fwd > 0.0 else 0.0), fwd * 0.17 * sc)
		_fabric(k, suit_col, 0.04)
		_limb_loft(k, [hip, knee, ankle], [(0.096 if bulky else 0.078) * sc, (0.082 if bulky else 0.066) * sc, (0.072 if bulky else 0.056) * sc], 5)
		_fabric(k, joint_col, 0.06)
		k.box(Vector3((0.135 if bulky else 0.110), 0.080, (0.29 if bulky else 0.25)) * sc, Vector3(ankle.x, maxf(0.040 * sc, ankle.y - 0.040 * sc), ankle.z - 0.03 * sc), 0.0)
	_fabric(k, suit_col, 0.04)
	_oval_loft(k, [
		[y_hip - 0.04 * sc, 0.0, sh_w * 0.96, (0.195 if bulky else 0.155) * sc],
		[y_chest, 0.0, sh_w * 1.04, (0.205 if bulky else 0.160) * sc],
		[y_sh + 0.01 * sc, 0.0, sh_w * 0.94, (0.165 if bulky else 0.135) * sc],
		[y_neck, 0.0, 0.115 * sc, 0.112 * sc],
	], 6)
	# livery 1 가슴 포인트 띠 + 생명유지 배낭
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(sh_w * 1.35, 0.065 * sc, (0.06 if bulky else 0.05) * sc), Vector3(0.0, y_chest + 0.02 * sc, -(0.205 if bulky else 0.160) * sc), 0.0)
	_fabric(k, suit_col.darkened(0.05), 0.05)
	k.box(Vector3((0.36 if bulky else 0.27) * sc, (0.48 if bulky else 0.36) * sc, (0.20 if bulky else 0.14) * sc), Vector3(0.0, y_chest - 0.02 * sc, (0.26 if bulky else 0.20) * sc), 0.0)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry: bool = with_case and s > 0.0
		var af: float = 0.06 if carry else s * stride
		var sh_p := Vector3(s * sh_w, y_sh - 0.04 * sc, 0.0)
		var elb_p := Vector3(s * (sh_w + 0.04 * sc), h * 0.60, af * 0.08 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.05 * sc), y_hip + 0.03 * sc, af * 0.18 * sc)
		_fabric(k, suit_col, 0.04)
		_limb_loft(k, [sh_p, elb_p, wr_p], [(0.070 if bulky else 0.056) * sc, (0.062 if bulky else 0.048) * sc, (0.052 if bulky else 0.042) * sc], 5)
		_fabric(k, joint_col, 0.05)
		k.box(Vector3(0.078, 0.085, 0.080) * sc, wr_p + Vector3(0, -0.03 * sc, -0.01 * sc), 0.0)
	# 목 연결 링 + 헬멧 + 바이저
	k.steel()
	k.cyl(0.118 * sc, 0.065 * sc, Vector3(0.0, y_neck + 0.015 * sc, 0.0), "y", 6)
	_fabric(k, suit_col, 0.04)
	k.ball(head_r, Vector3(0.0, y_head, 0.0), 6, Vector3(1.0, 1.05, 1.04))
	if gold_visor:
		k.paint(Color("#cf9c32"), 0.12, 0.92, 0.02)
	else:
		k.glass()
	k.ball(head_r * 0.80, Vector3(0.0, y_head + 0.005 * sc, -head_r * 0.44), 6, Vector3(1.00, 0.80, 0.74))
	if with_case:
		_fabric(k, Color("#4a5564"), 0.05)
		k.box(Vector3(0.15, 0.28, 0.38) * sc, Vector3(sh_w + 0.10 * sc, y_hip - 0.18 * sc, -0.02 * sc), 0.0)


# =========================================================================
# 11. person_space_a : 월면·궤도 탐사 선외 우주복 (1.84m, 중장비 벌키 체격)
#     금빛 반사 바이저 헬멧 + 야간 헤드램프 + 금속 목 연결 링 + 가슴 제어 모듈(DCM)
#     + 주름 관절(어깨·팔꿈치·무릎) + 잠금 손목 링·절연 장갑 + 중장비 월면 부츠
#     + 대형 PLSS 생명유지 배낭(통신 안테나·산소 탱크 윤곽·livery 1 임무 띠)
# =========================================================================
static func _person_space_a(k: MeshKit) -> void:
	var h: float = 1.84
	var sc: float = h / 1.75
	var sh_w: float = 0.256
	var hip_w: float = 0.118
	var stride: float = 0.76
	var suit_col := Color("#e4e7ec")
	var trim_dark := Color("#363d48")
	var bellow_col := Color("#c6ccd5")
	var boot_col := Color("#5b6370")

	var y_ankle: float = 0.082 * sc
	var y_knee: float = h * 0.272
	var y_hip: float = h * 0.495
	var y_waist: float = h * 0.592
	var y_chest: float = h * 0.716
	var y_sh: float = h * 0.790
	var y_neck: float = h * 0.828
	var head_r: float = 0.146 * sc
	var y_head: float = h - head_r * 1.04

	if k.lod > 0:
		_simple_space_person(k, h, suit_col, trim_dark, true, true, false)
		return

	# === LOD 0 ===
	# 1. 절연 우주복 다리 + 주름 무릎 관절 + 중장비 월면 부츠(발목 잠금 링 포함)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.03 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.10 - 0.015) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.018 * sc if fwd > 0.0 else 0.0), fwd * 0.175 * sc)
		_fabric(k, suit_col, 0.05)
		_limb_loft(k, [hip, knee, ankle], [0.102 * sc, 0.090 * sc, 0.078 * sc], 8)
		# 무릎 주름 관절 링 2단
		_fabric(k, bellow_col, 0.06)
		for dy: float in [-0.025 * sc, 0.025 * sc]:
			k.cyl(0.094 * sc, 0.024 * sc, knee + Vector3(0, dy, -0.008 * sc), "y", 8)
		# 발목 금속 링 + 중장비 월면 부츠
		k.steel()
		k.cyl(0.080 * sc, 0.026 * sc, ankle + Vector3(0, 0.026 * sc, 0), "y", 8)
		_shoe(k, ankle, sc, 0.12 if fwd > 0.0 else -0.02, boot_col, Color("#242830"), "space")
	# 두꺼운 골반 압력 허리 링
	_fabric(k, suit_col, 0.05)
	_oval_ring(k, y_hip - 0.04 * sc, y_hip + 0.08 * sc, 0.0, 0.236 * sc, 0.184 * sc, 0.234 * sc, 0.184 * sc, 10)
	_fabric(k, trim_dark, 0.05)
	_oval_ring(k, y_waist - 0.024 * sc, y_waist + 0.024 * sc, 0.0, 0.244 * sc, 0.194 * sc, 0.244 * sc, 0.194 * sc, 10)

	# 2. 단단한 상체 압력 셸(HUT, 골반에서 어깨까지 빈틈없이 연결) + livery 1 임무 띠 + 가슴 제어 모듈(DCM) + 야간 상태등
	_fabric(k, suit_col, 0.04)
	_oval_loft(k, [
		[y_hip + 0.03 * sc,   0.002 * sc, 0.230 * sc, 0.180 * sc],
		[y_waist,             0.002 * sc, 0.234 * sc, 0.186 * sc],
		[y_chest,             0.000 * sc, 0.258 * sc, 0.205 * sc],
		[y_sh - 0.018 * sc,   0.002 * sc, sh_w * 1.00, 0.180 * sc],
		[y_sh + 0.018 * sc,   0.002 * sc, sh_w * 0.78, 0.150 * sc],
		[y_neck,              0.000 * sc, 0.128 * sc, 0.126 * sc],
	], 10)
	# livery 1 가슴/어깨 포인트 띠
	_coat_livery(k, 1, 1.0, 0.04)
	_oval_ring(k, y_chest + 0.045 * sc, y_chest + 0.088 * sc, 0.0, 0.260 * sc, 0.204 * sc, 0.254 * sc, 0.194 * sc, 10)
	# 가슴 디스플레이·제어 모듈(DCM) + 버튼·야간 LED
	_fabric(k, Color("#cfd5de"), 0.04)
	k.box(Vector3(0.205, 0.175, 0.088) * sc, Vector3(0.0, y_chest - 0.025 * sc, -0.210 * sc), 0.010 * sc)
	_fabric(k, trim_dark, 0.05)
	k.box(Vector3(0.160, 0.052, 0.020) * sc, Vector3(0.0, y_chest + 0.015 * sc, -0.254 * sc), 0.0)
	k.glow(Color("#4ee8ff"), 0.72, true)
	k.box(Vector3(0.048, 0.024, 0.016) * sc, Vector3(-0.045 * sc, y_chest - 0.045 * sc, -0.256 * sc), 0.0)
	k.glow(Color("#ffaa38"), 0.65, true)
	k.box(Vector3(0.026, 0.024, 0.016) * sc, Vector3(0.048 * sc, y_chest - 0.045 * sc, -0.256 * sc), 0.0)

	# 3. 금속 목 연결 링 + 대형 구형 압력 헬멧 + 금빛 반사 바이저 + 양옆 헤드램프
	k.steel()
	_oval_ring(k, y_neck - 0.016 * sc, y_neck + 0.036 * sc, 0.004 * sc, 0.146 * sc, 0.146 * sc, 0.148 * sc, 0.148 * sc, 10)
	# 흰 압력 헬멧 본체
	_fabric(k, suit_col, 0.03)
	k.ball(head_r, Vector3(0.0, y_head, 0.010 * sc), 10, Vector3(1.00, 1.04, 1.04))
	# 헬멧 정수리 햇빛 가리개 셸(약간 돌출) + livery 1 띠
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(0.042, 0.028, head_r * 1.35) * sc, Vector3(0.0, y_head + head_r * 0.96, 0.02 * sc), 0.0)
	# 금빛 금속 반사 바이저(어두운 베젤 안쪽에 금빛 돔이 겹침 없이 앞쪽으로 돌출)
	_fabric(k, trim_dark, 0.04)
	k.ball(head_r * 0.86, Vector3(0.0, y_head + 0.004 * sc, -head_r * 0.28), 10, Vector3(1.02, 0.84, 0.56))
	k.paint(Color("#cf9c32"), 0.12, 0.92, 0.02)
	k.ball(head_r * 0.78, Vector3(0.0, y_head + 0.004 * sc, -head_r * 0.44), 10, Vector3(0.98, 0.78, 0.68))
	# 헬멧 양쪽 헤드램프 포드(야간 점등)
	for s: float in [-1.0, 1.0]:
		_fabric(k, trim_dark, 0.05)
		k.box(Vector3(0.042, 0.044, 0.068) * sc, Vector3(s * (head_r + 0.014 * sc), y_head + 0.025 * sc, -0.015 * sc), 0.0)
		k.glow(Color("#e8f6ff"), 0.78, true)
		k.cyl(0.016 * sc, 0.016 * sc, Vector3(s * (head_r + 0.014 * sc), y_head + 0.025 * sc, -0.052 * sc), "z", 6)

	# 4. 벌키 우주복 양팔(상박 livery 띠 + 주름 팔꿈치 + 금속 손목 링 + 절연 장갑)
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var af: float = s * stride
		var sh_p := Vector3(s * (sh_w * 0.92), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.045 * sc), y_waist + 0.025 * sc, af * 0.08 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + 0.055 * sc), y_hip + 0.025 * sc, af * 0.19 * sc - 0.02 * sc)
		_fabric(k, suit_col, 0.04)
		k.ball(0.072 * sc, sh_p, 8)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.072 * sc, 0.064 * sc, 0.056 * sc], 8)
		# 상박 임무 띠(livery 1)
		var up_mid: Vector3 = sh_p.lerp(elb_p, 0.45)
		var up_dir: Vector3 = (elb_p - sh_p).normalized()
		_coat_livery(k, 1, 1.0, 0.04)
		_limb_loft(k, [up_mid - up_dir * (0.028 * sc), up_mid + up_dir * (0.028 * sc)], [0.074 * sc, 0.072 * sc], 8)
		# 주름 팔꿈치 관절
		_fabric(k, bellow_col, 0.05)
		k.ball(0.068 * sc, elb_p, 7)
		# 금속 손목 잠금 링 + 두꺼운 절연 장갑
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		k.steel()
		_limb_loft(k, [wr_p - arm_dir * (0.032 * sc), wr_p], [0.062 * sc, 0.062 * sc], 8)
		_fabric(k, trim_dark, 0.06)
		k.ball(0.048 * sc, wr_p + arm_dir * (0.040 * sc), 7, Vector3(0.85, 1.35, 1.05))

	# 5. 대형 PLSS 생명유지 배낭(뒤통수 위까지 솟은 사각 모듈 + 산소 탱크 2기 + livery 띠 + 통신 안테나)
	var bz: float = 0.275 * sc
	var by: float = y_chest + 0.015 * sc
	_fabric(k, suit_col, 0.04)
	k.box(Vector3(0.365, 0.515, 0.195) * sc, Vector3(0.0, by, bz), 0.018 * sc)
	# 배낭 상단 보호 턱 + livery 1 가로 띠 + 하단 냉각 그릴
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(0.372, 0.062, 0.202) * sc, Vector3(0.0, by + 0.135 * sc, bz), 0.0)
	_fabric(k, bellow_col, 0.05)
	for sx: float in [-0.095 * sc, 0.095 * sc]:
		k.cyl(0.062 * sc, 0.340 * sc, Vector3(sx, by - 0.035 * sc, bz + 0.075 * sc), "y", 8)
	_fabric(k, trim_dark, 0.06)
	k.box(Vector3(0.240, 0.085, 0.025) * sc, Vector3(0.0, by - 0.175 * sc, bz + 0.098 * sc), 0.0)
	# 왼쪽 상단 통신 안테나 + 끝단 작은 야간 표식등
	k.steel()
	k.cyl(0.008 * sc, 0.320 * sc, Vector3(-0.135 * sc, by + 0.405 * sc, bz + 0.020 * sc), "y", 6)
	k.glow(Color("#ff5238"), 0.72, true)
	k.ball(0.015 * sc, Vector3(-0.135 * sc, by + 0.570 * sc, bz + 0.020 * sc), 5)


# =========================================================================
# 12. person_space_b : 기지 활동 경량 우주복 (1.72m, 민첩한 슬림 체격)
#     유선형 파노라마 유리 바이저 헬멧 + 양볼 작업등 + 실버·차콜 분할 수트
#     + livery 1 어깨·가슴 패널 + 슬림 이중 공기팩 + 오른손 밀폐 시료 운반함
# =========================================================================
static func _person_space_b(k: MeshKit) -> void:
	var h: float = 1.72
	var sc: float = h / 1.75
	var sh_w: float = 0.214
	var hip_w: float = 0.098
	var stride: float = -0.92
	var suit_col := Color("#cfd6e0")
	var flex_col := Color("#2f3640")
	var boot_col := Color("#3a4350")
	var case_col := Color("#546270")

	var y_ankle: float = 0.074 * sc
	var y_knee: float = h * 0.276
	var y_hip: float = h * 0.502
	var y_waist: float = h * 0.598
	var y_chest: float = h * 0.726
	var y_sh: float = h * 0.802
	var y_neck: float = h * 0.836
	var head_r: float = 0.128 * sc
	var y_head: float = h - head_r * 1.06

	if k.lod > 0:
		_simple_space_person(k, h, suit_col, flex_col, false, false, true)
		return

	# === LOD 0 ===
	# 1. 분할 패널 경량 수트 다리 + 무릎 보호대 + 자석 접지 부츠
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var fwd: float = -s * stride
		var hip := Vector3(s * hip_w, y_hip + 0.02 * sc, 0.0)
		var knee := Vector3(s * hip_w, y_knee, (fwd * 0.10 - 0.02) * sc)
		var ankle := Vector3(s * hip_w, y_ankle + (0.018 * sc if fwd > 0.0 else 0.0), fwd * 0.19 * sc)
		_fabric(k, suit_col, 0.04)
		_limb_loft(k, [hip, knee, ankle], [0.084 * sc, 0.068 * sc, 0.056 * sc], 8)
		# 무릎 보호 패드
		_fabric(k, flex_col, 0.05)
		k.box(Vector3(0.088, 0.095, 0.050) * sc, knee + Vector3(0, 0, -0.055 * sc), 0.0)
		_shoe(k, ankle, sc, 0.14 if fwd > 0.0 else -0.02, boot_col, Color("#1b1f26"), "boot")
	# 차콜 유연 골반·허리 유틸리티 벨트 + 왼쪽 소형 장비 파우치
	_fabric(k, flex_col, 0.05)
	_oval_ring(k, y_hip - 0.03 * sc, y_hip + 0.08 * sc, 0.0, 0.184 * sc, 0.138 * sc, 0.184 * sc, 0.140 * sc, 10)
	_oval_ring(k, y_waist - 0.024 * sc, y_waist + 0.024 * sc, 0.0, 0.198 * sc, 0.154 * sc, 0.198 * sc, 0.154 * sc, 10)
	k.steel()
	k.box(Vector3(0.056, 0.042, 0.022) * sc, Vector3(0.0, y_waist, -0.156 * sc), 0.0)
	_fabric(k, case_col, 0.05)
	k.box(Vector3(0.052, 0.100, 0.088) * sc, Vector3(-0.208 * sc, y_waist - 0.01 * sc, 0.01 * sc), 0.0)

	# 2. 슬림 유선형 상체(골반에서 어깨까지 빈틈없이 연결) + livery 1 가슴·어깨 아머 패널 + 야간 상태 바
	_fabric(k, suit_col, 0.04)
	_oval_loft(k, [
		[y_hip + 0.03 * sc,   0.002 * sc, 0.180 * sc, 0.138 * sc],
		[y_waist,             0.002 * sc, 0.186 * sc, 0.144 * sc],
		[y_chest,             0.000 * sc, 0.212 * sc, 0.154 * sc],
		[y_sh - 0.020 * sc,   0.002 * sc, sh_w * 0.98, 0.132 * sc],
		[y_sh + 0.012 * sc,   0.002 * sc, sh_w * 0.72, 0.108 * sc],
		[y_neck,              0.000 * sc, 0.104 * sc, 0.102 * sc],
	], 10)
	# livery 1 가슴 V자 아머 + 어깨 패드
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(0.240, 0.115, 0.052) * sc, Vector3(0.0, y_chest + 0.030 * sc, -0.138 * sc), 0.010 * sc)
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(s * (sh_w * 0.88), y_sh - 0.020 * sc, 0.0), Vector3(0.0, 0.0, -s * 0.35))
		k.box(Vector3(0.110, 0.044, 0.145) * sc, Vector3.ZERO, 0.0)
		k.home()
	# 가슴 중앙 발광 상태 바
	k.glow(Color("#58f0c8"), 0.75, true)
	k.box(Vector3(0.088, 0.018, 0.014) * sc, Vector3(0.0, y_chest + 0.035 * sc, -0.166 * sc), 0.0)

	# 3. 금속 목 링 + 유선형 실버 헬멧 + 넓은 다크 유리 파노라마 바이저 + 양볼 LED
	k.steel()
	_oval_ring(k, y_neck - 0.012 * sc, y_neck + 0.026 * sc, 0.0, 0.112 * sc, 0.112 * sc, 0.116 * sc, 0.116 * sc, 10)
	_fabric(k, suit_col, 0.03)
	k.ball(head_r, Vector3(0.0, y_head, 0.010 * sc), 10, Vector3(0.96, 1.06, 1.08))
	# 넓은 곡선 유리 바이저(glass() 재질) + livery 1 턱 가드
	k.glass()
	k.ball(head_r * 0.86, Vector3(0.0, y_head + 0.010 * sc, -head_r * 0.34), 10, Vector3(0.98, 0.86, 0.82))
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(0.115, 0.044, 0.068) * sc, Vector3(0.0, y_head - head_r * 0.68, -head_r * 0.68), 0.0)
	for s: float in [-1.0, 1.0]:
		k.glow(Color("#9aeaff"), 0.72, true)
		k.cyl(0.013 * sc, 0.016 * sc, Vector3(s * head_r * 0.82, y_head - 0.015 * sc, -head_r * 0.56), "z", 6)

	# 4. 슬림 우주복 양팔 + 차콜 팔꿈치·손목 커프 + 장갑(오른손은 밀폐 시료 운반함)
	var hand_r := Vector3.ZERO
	for idx: int in range(2):
		var s: float = -1.0 if idx == 0 else 1.0
		var carry: bool = (s > 0.0)
		var af: float = 0.05 if carry else s * stride
		var sh_p := Vector3(s * (sh_w * 0.88), y_sh - 0.048 * sc, 0.004 * sc)
		var elb_p := Vector3(s * (sh_w + 0.028 * sc), y_waist + 0.03 * sc, af * 0.08 * sc + 0.02 * sc)
		var wr_p := Vector3(s * (sh_w + (0.042 if carry else 0.028) * sc), y_hip + (0.008 if carry else 0.025) * sc, af * 0.21 * sc - (0.01 * sc if carry else 0.02 * sc))
		_fabric(k, suit_col, 0.04)
		k.ball(0.052 * sc, sh_p, 7)
		_limb_loft(k, [sh_p, elb_p, wr_p], [0.054 * sc, 0.046 * sc, 0.042 * sc], 8)
		var elb_dir: Vector3 = (wr_p - sh_p).normalized()
		_fabric(k, flex_col, 0.05)
		_limb_loft(k, [elb_p - elb_dir * (0.022 * sc), elb_p + elb_dir * (0.022 * sc)], [0.053 * sc, 0.053 * sc], 8)
		var arm_dir: Vector3 = (wr_p - elb_p).normalized()
		_coat_livery(k, 1, 1.0, 0.04)
		_limb_loft(k, [wr_p - arm_dir * (0.034 * sc), wr_p], [0.047 * sc, 0.047 * sc], 8)
		_fabric(k, flex_col, 0.05)
		var h_pos: Vector3 = wr_p + arm_dir * (0.032 * sc)
		k.ball(0.038 * sc, h_pos, 7, Vector3(0.80, 1.35, 1.00))
		if carry:
			hand_r = h_pos

	# 5. 컴팩트 유선형 이중 공기팩(등) + 오른손 밀폐 시료 운반함
	var bz: float = 0.205 * sc
	var by: float = y_chest - 0.015 * sc
	_fabric(k, suit_col.darkened(0.06), 0.04)
	k.box(Vector3(0.260, 0.365, 0.125) * sc, Vector3(0.0, by, bz), 0.014 * sc)
	_fabric(k, flex_col, 0.05)
	for sx: float in [-0.072 * sc, 0.072 * sc]:
		k.cyl(0.044 * sc, 0.310 * sc, Vector3(sx, by - 0.01 * sc, bz + 0.045 * sc), "y", 8)
	k.glow(Color("#58f0c8"), 0.72, true)
	k.box(Vector3(0.110, 0.020, 0.016) * sc, Vector3(0.0, by + 0.125 * sc, bz + 0.064 * sc), 0.0)

	# 오른손 밀폐 시료 운반함(금속 프레임 + 손잡이 + 청록 상태등)
	var cx: float = hand_r.x + 0.022 * sc
	var cy: float = hand_r.y - 0.195 * sc
	var cz: float = hand_r.z - 0.010 * sc
	_fabric(k, case_col, 0.05)
	k.box(Vector3(0.155, 0.275, 0.385) * sc, Vector3(cx, cy, cz), 0.012 * sc)
	_coat_livery(k, 1, 1.0, 0.04)
	k.box(Vector3(0.164, 0.036, 0.392) * sc, Vector3(cx, cy, cz), 0.0)
	k.steel()
	var c_top: float = cy + 0.138 * sc
	_bar(k, Vector3(cx, c_top, cz - 0.065 * sc), Vector3(hand_r.x, hand_r.y - 0.008 * sc, cz - 0.048 * sc), 0.018 * sc, 0.018 * sc)
	_bar(k, Vector3(cx, c_top, cz + 0.065 * sc), Vector3(hand_r.x, hand_r.y - 0.008 * sc, cz + 0.048 * sc), 0.018 * sc, 0.018 * sc)
	_bar(k, Vector3(hand_r.x, hand_r.y - 0.008 * sc, cz - 0.052 * sc), Vector3(hand_r.x, hand_r.y - 0.008 * sc, cz + 0.052 * sc), 0.024 * sc, 0.022 * sc)
	k.glow(Color("#4ee8ff"), 0.80, true)
	k.box(Vector3(0.168, 0.024, 0.045) * sc, Vector3(cx, cy + 0.075 * sc, cz - 0.115 * sc), 0.0)
