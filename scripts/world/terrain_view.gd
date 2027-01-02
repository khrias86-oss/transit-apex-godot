class_name TerrainView
extends Node3D

# 땅과 바다. 칸 높이를 작은 텍스처로 올리면 GPU가 지형을 세우므로, 150칸 지도도 바로 뜨고 고친 자리만 다시 올리면 된다.

const CHUNK: int = 25          # 구역 한 변(칸)
const MARGIN: int = 4          # 지도 밖으로 이어지는 해변(칸)
const LODS: Array = [[100, 0.0, 170.0], [50, 170.0, 380.0], [25, 380.0, 0.0]]  # [나눔 수, 시작 거리, 끝 거리]
const CRAG_SPAN: float = 64.0

var mat := ShaderMaterial.new()
var water: ShaderMaterial
var w: int = 28
var h: int = 28
var base := PackedFloat32Array()     # 자연 높이
var node := PackedFloat32Array()     # 선로·도시에 맞춰 다듬은 높이
var _crag: Image
var _crag_px := PackedFloat32Array()
var _tex: ImageTexture
var _img: Image
var calm := PackedFloat32Array()    # 1이면 길·역·건물이 있는 고른 땅. 바위 결을 얹지 않는다
var _use_tex: ImageTexture
var _ocean: MeshInstance3D
var _beyond: MeshInstance3D          # 달·화성: 지도 밖으로 이어지는 벌판
var _built := Vector2i.ZERO
var _built_continent_mode: bool = false
var _continent_mode: bool = false
var _continents: Array = []
var _active_continents: Dictionary = {}
var _overview_proxy_all: bool = false
var _lod_meshes: Array = []
var _proxy_nodes: Dictionary = {}     # 대륙 id → 먼 모습(땅 덩어리) MeshInstance3D
var _detail_chunks: Dictionary = {}   # 대륙 id → {Vector2i(cx, cz): Array[MeshInstance3D]}
var _pending_chunks: Array = []       # [{cid, cx, cz, pos}]
var sink: float = -1.9
var _cutting: bool = false
var _relief: bool = false
var _cut_img: Image
var _open_saved: Dictionary = {}   # 깎은 길로 낮춘 칸의 원래 [node, calm, lowered_y]
const CUT_RES: int = 16            # 한 칸을 나눈 수(픽셀 1개 = 0.25 월드 단위 = 1m)


func _init() -> void:
	mat.shader = load("res://shaders/terrain.gdshader")
	water = ShaderMaterial.new()
	water.shader = load("res://shaders/water_ocean.gdshader")
	water.set_shader_parameter("normal_map_a", _ripples(71, 0.021, 3.4))
	water.set_shader_parameter("normal_map_b", _ripples(172, 0.034, 2.6))
	water.set_shader_parameter("foam_map", _foam())
	var fn := FastNoiseLite.new()
	fn.seed = 4091
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.022
	fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	fn.fractal_octaves = 4
	_crag = fn.get_seamless_image(256, 256)
	_crag.convert(Image.FORMAT_L8)
	for b: int in _crag.get_data():
		_crag_px.append(float(b) / 255.0)
	var crag_tex: Image = _crag.duplicate()
	crag_tex.generate_mipmaps()
	mat.set_shader_parameter("crag", ImageTexture.create_from_image(crag_tex))
	for pair: Array in [["ground_albedo", "grass_albedo"], ["ground_normal", "grass_normal"], ["cliff_albedo", "cliff_albedo"], ["field_albedo", "valley_albedo"]]:
		mat.set_shader_parameter(pair[0], load("res://assets/textures/%s.png" % pair[1]))


# 잔물결 법선. 이어 붙여도 자국이 없는 잡음으로 만든다
static func _ripples(noise_seed: int, freq: float, bump: float) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 4
	n.fractal_gain = 0.46
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 16.0
	var img: Image = n.get_seamless_image(256, 256)
	img.convert(Image.FORMAT_RGBA8)
	img.bump_map_to_normal_map(bump)
	img.generate_mipmaps(true)
	return ImageTexture.create_from_image(img)


# 거품 무늬: 그물처럼 이어진 얇은 결
static func _foam() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 933
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.frequency = 0.045
	n.fractal_octaves = 3
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 22.0
	var img: Image = n.get_seamless_image(256, 256, true)
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func setup_continents(continents: Array) -> void:
	_continents = continents.duplicate(true)
	_continent_mode = not _continents.is_empty()


func setup(width: int, height: int, heights: PackedFloat32Array, use: Image) -> void:
	w = width
	h = height
	base = heights
	node = heights.duplicate()
	calm.resize(w * h)
	calm.fill(0.0)
	_open_saved.clear()
	_cut_img = null
	_img = Image.create_from_data(w, h, false, Image.FORMAT_RGF, _packed())
	_tex = ImageTexture.create_from_image(_img)
	mat.set_shader_parameter("tile_height", _tex)
	mat.set_shader_parameter("grid_size", Vector2(w, h))
	set_use(use)
	if _built != Vector2i(w, h) or _built_continent_mode != _continent_mode:
		_built = Vector2i(w, h)
		_built_continent_mode = _continent_mode
		_make_chunks()
	_bake_depth()


# 칸 쓰임(도시·밭·숲). 땅 색을 정한다.
# 땅의 성격에 맞춰 색·눈·물을 바꾼다
func set_look(look: Dictionary) -> void:
	var airless: float = look.get("airless", 0.0)
	mat.set_shader_parameter("dryness", look.get("dry", 0.25))
	mat.set_shader_parameter("ground_tint", look.get("ground", Vector3(0.98, 1.02, 0.86)))
	mat.set_shader_parameter("sand_color", look.get("sand", Color(0.70, 0.62, 0.46)))
	mat.set_shader_parameter("rock_tint", look.get("rock", Vector3(0.50, 0.46, 0.41)))
	mat.set_shader_parameter("snow_line", look.get("snow", 8.2))
	mat.set_shader_parameter("airless", airless)
	mat.set_shader_parameter("snow_cover", look.get("snow_cover", 0.0))
	mat.set_shader_parameter("sink", 0.4 if airless > 0.0 else -1.9)
	sink = 0.4 if airless > 0.0 else -1.9
	if _ocean != null:
		_ocean.visible = airless <= 0.0
		_beyond.visible = airless > 0.0


func set_relief(on: bool) -> void:
	if on == _relief:
		return
	_relief = on
	_apply_shader()


func _apply_shader() -> void:
	var plain: Shader = load("res://shaders/terrain.gdshader")
	if not _cutting and not _relief:
		mat.shader = plain
		return
	var code: String = plain.code
	if _cutting:
		code = code.replace("//CUT ", "")
	if _relief:
		# 높낮이 지도(relief): 완만한 비탈은 풀+흙이 자연스럽게 섞인 결, 급절벽(3단계 초과)은 바위 결로 강조한다
		var old_slope: String = "\tfloat slope = 1.0 - clamp(wn.y, 0.0, 1.0);\n\tfloat rock_w = clamp(max(smoothstep(0.10, 0.30, slope + (fine - 0.5) * 0.10) * smoothstep(0.5, 1.0, h), smoothstep(3.6, 5.6, h + patchy) * 0.9), 0.0, 1.0);"
		var new_slope: String = "\tfloat slope = 1.0 - clamp(wn.y, 0.0, 1.0);\n\tfloat slope_soil = smoothstep(0.022, 0.095, slope + (fine - 0.5) * 0.020) * (1.0 - smoothstep(0.115, 0.22, slope)) * (1.0 - airless) * (1.0 - smoothstep(0.35, 0.75, use.r));\n\tvec3 earth_col = vec3(0.33, 0.28, 0.17) * (0.78 + 0.38 * fine) * (0.88 + 0.22 * patchy);\n\tcol = mix(col, earth_col, slope_soil * (0.28 + 0.28 * fine) * (1.0 - 0.55 * snow_cover));\n\tfloat rock_w = clamp(max(smoothstep(0.115, 0.225, slope + (fine - 0.5) * 0.05) * smoothstep(0.22, 0.55, h), smoothstep(4.2, 5.8, h + patchy * 0.85) * 0.92), 0.0, 1.0);"
		code = code.replace(old_slope, new_slope)
	var sh := Shader.new()
	sh.code = code
	mat.shader = sh


func cut_image() -> Image:
	return _cut_img


# 터널 입구 자리의 땅을 걷어 낸다.
# cuts: 회전된 입구 정보 Dictionary(또는 호환용 4원소 배열)
# open_cuts: 짧은 터널을 깎은 길로 낮출 {Vector2i: 높이}
# clear_samples: 입구 앞·깎은 길 선로 좌우(±0.45)에서 땅 높이가 넘지 않아야 할 Vector3(wx, limit_y, wz) 목록
# can_lower: 도시·공장·역 등 낮추면 안 되는 칸을 거르는 판정 함수
# cover_samples: 굴 안 선로 위에서 열차 지붕이 드러나지 않게 유지할 최소 높이 Vector3(wx, min_y, wz) 목록
# can_raise: 도시·공장·역·물·다른 길 등 북돋우면 안 되는 칸을 거르는 판정 함수
# 땅을 걷어 내는 셰이더는 휴대폰에서 느려서, 구멍을 뚫을 터널 입구가 있을 때만 바꿔 끼운다
func set_cuts(cuts: Array, open_cuts: Dictionary = {}, clear_samples: Array = [], can_lower: Callable = Callable(), cover_samples: Array = [], can_raise: Callable = Callable()) -> void:
	var on: bool = not cuts.is_empty()
	if on != _cutting:
		_cutting = on
		_apply_shader()
	if not on:
		_cut_img = null
		if _apply_open_cuts(open_cuts, clear_samples, can_lower, cover_samples, can_raise):
			upload()
		return
	var img: Image = _build_cut_image(cuts)
	_cut_img = img
	if _apply_open_cuts(open_cuts, clear_samples, can_lower, cover_samples, can_raise):
		upload()
		img = _build_cut_image(cuts)
		_cut_img = img
	mat.set_shader_parameter("cut_map", ImageTexture.create_from_image(img))


func _build_cut_image(cuts: Array) -> Image:
	var img := Image.create(w * CUT_RES, h * CUT_RES, false, Image.FORMAT_L8)
	for c: Variant in cuts:
		if c is Dictionary:
			_stamp_rotated_cut(img, c as Dictionary)
		elif c is Array and (c as Array).size() >= 4:
			var arr: Array = c as Array
			var mid: Vector3 = arr[0]
			var d: Vector2 = arr[1]
			var wide: float = float(arr[2])
			var size: Vector2 = Vector2(arr[3], wide) if d.x != 0.0 else Vector2(wide, arr[3])
			var at := Vector2(mid.x * 0.25 + float(w) * 0.5, mid.z * 0.25 + float(h) * 0.5) * CUT_RES
			var px: Vector2 = size * 0.25 * CUT_RES
			img.fill_rect(Rect2i(Vector2i((at - px * 0.5).round()), Vector2i(px.round())), Color.WHITE)
	return img


func _is_cut_world(wx: float, wz: float) -> bool:
	if _cut_img == null:
		return false
	var u: float = wx / (float(w) * 4.0) + 0.5
	var v: float = wz / (float(h) * 4.0) + 0.5
	if u < 0.0 or u >= 1.0 or v < 0.0 or v >= 1.0:
		return false
	var ix: int = clampi(floori(u * float(w * CUT_RES)), 0, w * CUT_RES - 1)
	var iz: int = clampi(floori(v * float(h * CUT_RES)), 0, h * CUT_RES - 1)
	return _cut_img.get_pixel(ix, iz).r > 0.5


# 월드 좌표 (wx, wz)의 지형 높이에 영향을 주는 격자 점 4개의 인덱스와 보간 가중치를 구한다.
func _sample_weights(wx: float, wz: float) -> Dictionary:
	var cx: float = clampf(wx * 0.25 + float(w) * 0.5 - 0.5, 0.0, float(w - 1))
	var cz: float = clampf(wz * 0.25 + float(h) * 0.5 - 0.5, 0.0, float(h - 1))
	var x0: int = int(cx)
	var z0: int = int(cz)
	var x1: int = mini(x0 + 1, w - 1)
	var z1: int = mini(z0 + 1, h - 1)
	var tx: float = clampf((cx - float(x0) - 0.1) / 0.8, 0.0, 1.0)
	var tz: float = clampf((cz - float(z0) - 0.1) / 0.8, 0.0, 1.0)
	tx = tx * tx * (3.0 - 2.0 * tx)
	tz = tz * tz * (3.0 - 2.0 * tz)
	var weights: Dictionary = {}
	for c: Array in [[x0, z0, (1.0 - tx) * (1.0 - tz)], [x1, z0, tx * (1.0 - tz)], [x0, z1, (1.0 - tx) * tz], [x1, z1, tx * tz]]:
		var wt: float = float(c[2])
		if wt <= 0.0001:
			continue
		var cidx: int = int(c[1]) * w + int(c[0])
		weights[cidx] = float(weights.get(cidx, 0.0)) + wt
	return weights


# 짧은 터널과 옮겨진 입구 앞 구간의 지형 높이를 필요한 만큼만 내려 깎은 길·절개지로 만들고,
# 굴 안 선로 위의 낮은 땅은 열차 지붕 높이까지 북돋운다.
# 선로를 걷어 대상에서 빠진 칸은 _open_saved에 저장한 원래 높이로 복원한다.
func _apply_open_cuts(open_cuts: Dictionary, clear_samples: Array = [], can_lower: Callable = Callable(), cover_samples: Array = [], can_raise: Callable = Callable()) -> bool:
	if node.is_empty():
		return false
	var before_node: Dictionary = {}
	var before_calm: Dictionary = {}
	for idx: int in _open_saved.keys():
		var prev: Array = _open_saved[idx]
		if idx >= 0 and idx < node.size():
			before_node[idx] = node[idx]
			before_calm[idx] = calm[idx]
			if absf(node[idx] - float(prev[2])) < 0.01:
				node[idx] = float(prev[0])
				calm[idx] = float(prev[1])
	_open_saved.clear()

	var orig_saved: Dictionary = {}
	var touched: Dictionary = {}
	var open_cut_idx: Dictionary = {}

	# 1) 깎은 길 본체 칸을 먼저 낮춰 _open_saved 앞쪽 키가 실제 깎은 길 칸을 가리키게 한다
	for p: Vector2i in open_cuts:
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		if can_lower.is_valid() and not bool(can_lower.call(p)):
			continue
		var idx: int = p.y * w + p.x
		var target_y: float = float(open_cuts[p])
		open_cut_idx[idx] = true
		_record_and_lower(idx, target_y, true, before_node, before_calm, orig_saved, touched)

	# 2) 굴 밖(clear)과 굴 안(cover) 표본이 각 격자 점에 미치는 최대 가중치를 미리 모아 경계 충돌을 줄인다
	var clear_max_w: Dictionary = {}
	for v: Variant in clear_samples:
		var pt: Vector3 = v
		if _is_cut_world(pt.x, pt.z):
			continue
		var ws: Dictionary = _sample_weights(pt.x, pt.z)
		for cidx: int in ws:
			clear_max_w[cidx] = maxf(float(clear_max_w.get(cidx, 0.0)), float(ws[cidx]))
	var cover_max_w: Dictionary = {}
	for v: Variant in cover_samples:
		var pt: Vector3 = v
		if _is_cut_world(pt.x, pt.z):
			continue
		var ws: Dictionary = _sample_weights(pt.x, pt.z)
		for cidx: int in ws:
			cover_max_w[cidx] = maxf(float(cover_max_w.get(cidx, 0.0)), float(ws[cidx]))

	# 3) 굴 안 선로 위의 낮은 땅을 먼저 북돋운다(깎은 길 칸이나 굴 밖 비중이 더 큰 칸은 건드리지 않는다)
	if not cover_samples.is_empty():
		_raise_for_samples(cover_samples, can_raise, open_cut_idx, clear_max_w, cover_max_w, false, before_node, before_calm, orig_saved, touched)

	# 4) 옮겨진 입구 앞 구간과 깎은 길 둘레 이웃 높이 점을 선로가 드러나는 최소한만큼만 낮춘다
	if not clear_samples.is_empty():
		_lower_for_samples(clear_samples, can_lower, clear_max_w, cover_max_w, before_node, before_calm, orig_saved, touched)

	# 5) 4단계에서 입구 경계 칸이 내려가 굴 안 지붕이 다시 드러났다면, 굴 밖 표본에 영향 없는 안쪽 칸만 추가 북돋우기
	if not cover_samples.is_empty():
		_raise_for_samples(cover_samples, can_raise, open_cut_idx, clear_max_w, cover_max_w, true, before_node, before_calm, orig_saved, touched)

	for idx: int in touched:
		var orig: Array = orig_saved[idx]
		if absf(node[idx] - float(orig[0])) > 0.0005 or calm[idx] != float(orig[1]):
			_open_saved[idx] = [float(orig[0]), float(orig[1]), node[idx]]

	for idx: int in before_node:
		if absf(node[idx] - float(before_node[idx])) > 0.004 or calm[idx] != float(before_calm[idx]):
			return true
	return false


func _record_and_lower(idx: int, new_h: float, set_calm: bool, before_node: Dictionary, before_calm: Dictionary, orig_saved: Dictionary, touched: Dictionary) -> void:
	if not before_node.has(idx):
		before_node[idx] = node[idx]
		before_calm[idx] = calm[idx]
	if not orig_saved.has(idx):
		orig_saved[idx] = [node[idx], calm[idx]]
	if new_h < node[idx]:
		node[idx] = new_h
	if set_calm and calm[idx] < 1.0:
		calm[idx] = 1.0
	touched[idx] = true


func _record_and_raise(idx: int, new_h: float, before_node: Dictionary, before_calm: Dictionary, orig_saved: Dictionary, touched: Dictionary) -> void:
	if not before_node.has(idx):
		before_node[idx] = node[idx]
		before_calm[idx] = calm[idx]
	if not orig_saved.has(idx):
		orig_saved[idx] = [node[idx], calm[idx]]
	if new_h > node[idx]:
		node[idx] = new_h
	touched[idx] = true


# 굴 안 선로 표본점(Vector3(wx, min_y, wz)) 위의 땅이 열차 지붕보다 낮으면 허용된 칸만 북돋운다.
# strict_no_clear가 참이면 굴 밖 clear_samples에 영향을 주는 칸(clear_max_w > 0.015)은 건드리지 않는다.
func _raise_for_samples(
	cover_samples: Array,
	can_raise: Callable,
	open_cut_idx: Dictionary,
	clear_max_w: Dictionary,
	cover_max_w: Dictionary,
	strict_no_clear: bool,
	before_node: Dictionary,
	before_calm: Dictionary,
	orig_saved: Dictionary,
	touched: Dictionary
) -> void:
	for _pass: int in range(6):
		var any_changed: bool = false
		for v: Variant in cover_samples:
			var pt: Vector3 = v
			var wx: float = pt.x
			var min_y: float = pt.y
			var wz: float = pt.z
			if _is_cut_world(wx, wz):
				continue
			var cur_y: float = sample(wx, wz)
			if cur_y >= min_y:
				continue
			var raw_w: Dictionary = _sample_weights(wx, wz)
			var weights: Dictionary = {}
			var w_all: float = 0.0
			for cidx: int in raw_w:
				if open_cut_idx.has(cidx):
					continue
				var clw: float = float(clear_max_w.get(cidx, 0.0))
				if strict_no_clear:
					if clw > 0.015:
						continue
				else:
					if clw > 0.015 and float(cover_max_w.get(cidx, 0.0)) <= clw:
						continue
				var gx: int = cidx % w
				var gz: int = floori(float(cidx) / float(w))
				if can_raise.is_valid() and not bool(can_raise.call(Vector2i(gx, gz))):
					continue
				var wt: float = float(raw_w[cidx])
				weights[cidx] = wt
				w_all += wt
			if w_all <= 0.001:
				continue
			var deficit: float = min_y - cur_y
			var w_low: float = 0.0
			for cidx: int in weights:
				if node[cidx] < min_y:
					w_low += float(weights[cidx]) * (min_y - node[cidx])
			if w_low >= deficit and w_low > 0.00001:
				var ratio: float = clampf(deficit / w_low, 0.0, 1.0)
				for cidx: int in weights:
					if node[cidx] < min_y:
						var new_h: float = node[cidx] + (min_y - node[cidx]) * ratio + 0.01
						if new_h > node[cidx] + 0.0005:
							_record_and_raise(cidx, new_h, before_node, before_calm, orig_saved, touched)
							any_changed = true
			else:
				for cidx: int in weights:
					if node[cidx] < min_y:
						_record_and_raise(cidx, min_y, before_node, before_calm, orig_saved, touched)
						any_changed = true
				cur_y = sample(wx, wz)
				if cur_y < min_y:
					var lift: float = (min_y - cur_y) / maxf(w_all, 0.12) + 0.015
					var max_h: float = min_y + 4.0
					for cidx: int in weights:
						var new_h: float = minf(max_h, node[cidx] + lift)
						if new_h > node[cidx] + 0.0005:
							_record_and_raise(cidx, new_h, before_node, before_calm, orig_saved, touched)
							any_changed = true
		if not any_changed:
			break


# 선로 표본점(Vector3(wx, limit_y, wz))이 땅에 묻히지 않도록 보간 4점 중 낮출 수 있는 점만 최소한으로 내린다.
func _lower_for_samples(clear_samples: Array, can_lower: Callable, clear_max_w: Dictionary, cover_max_w: Dictionary, before_node: Dictionary, before_calm: Dictionary, orig_saved: Dictionary, touched: Dictionary) -> void:
	for _pass: int in range(3):
		var any_changed: bool = false
		for v: Variant in clear_samples:
			var pt: Vector3 = v
			var wx: float = pt.x
			var limit_y: float = pt.y
			var wz: float = pt.z
			if _is_cut_world(wx, wz):
				continue
			var cur_y: float = sample(wx, wz)
			if cur_y <= limit_y:
				continue
			var raw_w: Dictionary = _sample_weights(wx, wz)
			var weights: Dictionary = {}
			for cidx: int in raw_w:
				var gx: int = cidx % w
				var gz: int = floori(float(cidx) / float(w))
				if can_lower.is_valid() and not bool(can_lower.call(Vector2i(gx, gz))):
					continue
				weights[cidx] = float(raw_w[cidx])
			if weights.is_empty():
				continue

			# 굴 안 지붕 덮개 비중이 더 큰 경계 칸은 가능한 유지하고, 굴 밖 칸을 먼저 낮춰 여유를 확보한다
			var w_noncover: float = 0.0
			var has_cover_high: bool = false
			for cidx: int in weights:
				if float(cover_max_w.get(cidx, 0.0)) > float(clear_max_w.get(cidx, 0.0)):
					if node[cidx] > limit_y:
						has_cover_high = true
				else:
					w_noncover += float(weights[cidx])
			if has_cover_high and w_noncover > 0.001:
				var floor_nc: float = maxf(0.42, limit_y - 0.60)
				var drop_nc: float = (cur_y - limit_y) / w_noncover + 0.002
				for cidx: int in weights:
					if float(cover_max_w.get(cidx, 0.0)) <= float(clear_max_w.get(cidx, 0.0)):
						var new_h: float = maxf(floor_nc, node[cidx] - drop_nc)
						if new_h < node[cidx] - 0.0005:
							_record_and_lower(cidx, new_h, true, before_node, before_calm, orig_saved, touched)
							any_changed = true
				cur_y = sample(wx, wz)
				if cur_y <= limit_y:
					continue

			var excess: float = cur_y - limit_y
			var w_high: float = 0.0
			for cidx: int in weights:
				if node[cidx] > limit_y:
					w_high += float(weights[cidx]) * (node[cidx] - limit_y)

			if w_high >= excess and w_high > 0.00001:
				var scale: float = clampf(1.0 - excess / w_high, 0.0, 1.0)
				for cidx: int in weights:
					if node[cidx] > limit_y:
						var new_h: float = limit_y + (node[cidx] - limit_y) * scale
						# 비탈을 바위 절개지로 자연스럽게 남기기 위해 높은 이웃 칸은 요철 억제를 꼭 필요할 때만 켠다
						var need_calm: bool = new_h <= limit_y + 0.30 or limit_y > 1.30 or limit_y < 0.65
						_record_and_lower(cidx, new_h, need_calm, before_node, before_calm, orig_saved, touched)
						any_changed = true
				if sample(wx, wz) > limit_y:
					for cidx: int in weights:
						if calm[cidx] < 1.0:
							_record_and_lower(cidx, node[cidx], true, before_node, before_calm, orig_saved, touched)
							any_changed = true
			else:
				for cidx: int in weights:
					if node[cidx] > limit_y:
						_record_and_lower(cidx, limit_y, true, before_node, before_calm, orig_saved, touched)
						any_changed = true
				cur_y = sample(wx, wz)
				if cur_y > limit_y:
					for cidx: int in weights:
						if calm[cidx] < 1.0:
							_record_and_lower(cidx, node[cidx], true, before_node, before_calm, orig_saved, touched)
							any_changed = true
					cur_y = sample(wx, wz)
				if cur_y > limit_y:
					var w_all: float = 0.0
					for cidx: int in weights:
						w_all += float(weights[cidx])
					if w_all > 0.001:
						var drop: float = (cur_y - limit_y) / w_all + 0.002
						var floor_h: float = maxf(0.42, limit_y - 0.60)
						for cidx: int in weights:
							var new_h: float = maxf(floor_h, node[cidx] - drop)
							if new_h < node[cidx] - 0.0005:
								_record_and_lower(cidx, new_h, true, before_node, before_calm, orig_saved, touched)
								any_changed = true
		if not any_changed:
			break


# 입구 각도와 같은 회전 네모로 구멍을 뚫는다.
# 픽셀 네 모서리가 모두 입구 외벽·바닥·뒷벽 안에 들 때만 뚫어 검은 틈이 바깥으로 새지 않게 하고,
# 굴 지붕보다 높은 산비탈은 뚫지 않아 뒷벽 너머 구멍이 생기지 않게 한다.
func _stamp_rotated_cut(img: Image, c: Dictionary) -> void:
	var at: Vector3 = c["at"]
	var in_3d: Vector3 = (c["in_dir"] as Vector3).normalized()
	var f2 := Vector2(in_3d.x, in_3d.z)
	var f_len: float = f2.length()
	if f_len < 0.0001:
		f2 = Vector2(0.0, 1.0)
		f_len = 1.0
	else:
		f2 /= f_len
	var r2 := Vector2(-f2.y, f2.x)
	var slope_y: float = in_3d.y / f_len
	var half_inner: float = float(c["half_inner"])
	var wall_wing: float = float(c.get("wall_wing", 0.20))
	var wall_barrel: float = float(c.get("wall_barrel", 0.25))
	var z_front: float = float(c.get("z_front", -2.55))
	var z_face: float = float(c.get("z_face", -0.60))
	var z_back: float = float(c.get("z_back", 1.48))
	var roof_h: float = float(c.get("roof_h", 1.85))
	var max_hw: float = half_inner + maxf(wall_wing, wall_barrel)

	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	var base2 := Vector2(at.x, at.z)
	for sx: float in [-max_hw, max_hw]:
		for sz: float in [z_front, z_back]:
			var pt: Vector2 = base2 + r2 * sx + f2 * sz
			min_x = minf(min_x, pt.x)
			max_x = maxf(max_x, pt.x)
			min_z = minf(min_z, pt.y)
			max_z = maxf(max_z, pt.y)

	var iw: int = w * CUT_RES
	var ih: int = h * CUT_RES
	var ix0: int = clampi(floori((min_x * 0.25 + float(w) * 0.5) * float(CUT_RES)) - 1, 0, iw - 1)
	var ix1: int = clampi(ceili((max_x * 0.25 + float(w) * 0.5) * float(CUT_RES)) + 1, 0, iw - 1)
	var iz0: int = clampi(floori((min_z * 0.25 + float(h) * 0.5) * float(CUT_RES)) - 1, 0, ih - 1)
	var iz1: int = clampi(ceili((max_z * 0.25 + float(h) * 0.5) * float(CUT_RES)) + 1, 0, ih - 1)

	var hp: float = 2.0 / float(CUT_RES)
	var ext_x: float = hp * (absf(r2.x) + absf(r2.y))
	var ext_z: float = hp * (absf(f2.x) + absf(f2.y))
	for iz: int in range(iz0, iz1 + 1):
		var wz: float = ((float(iz) + 0.5) / float(CUT_RES) - float(h) * 0.5) * 4.0
		for ix: int in range(ix0, ix1 + 1):
			var wx: float = ((float(ix) + 0.5) / float(CUT_RES) - float(w) * 0.5) * 4.0
			var rel := Vector2(wx - at.x, wz - at.z)
			var lx: float = rel.dot(r2)
			var lz: float = rel.dot(f2)
			if lz - ext_z < z_front or lz + ext_z > z_back:
				continue
			var shell_hw: float = half_inner + (wall_barrel if lz - ext_z >= z_face else wall_wing)
			if absf(lx) + ext_x > shell_hw:
				continue
			var portal_y: float = at.y + lz * slope_y
			if lz > z_face + 0.15 and sample(wx, wz) > portal_y + roof_h:
				continue
			img.set_pixel(ix, iz, Color.WHITE)


func set_use(use: Image) -> void:
	_use_tex = ImageTexture.create_from_image(use)
	mat.set_shader_parameter("tile_use", _use_tex)
	ModelLib.set_town_map(_use_tex, Vector2(w, h))


# 선로와 도시에 맞춰 칸 높이를 고친다.
func _packed() -> PackedByteArray:
	var both := PackedFloat32Array()
	both.resize(node.size() * 2)
	for i: int in range(node.size()):
		both[i * 2] = node[i]
		both[i * 2 + 1] = calm[i]
	return both.to_byte_array()


func upload(bake_depth: bool = true) -> void:
	_img.set_data(w, h, false, Image.FORMAT_RGF, _packed())
	_tex.update(_img)
	if bake_depth:
		_bake_depth()


# 바다는 물 깊이를 알아야 물가 거품과 색을 낸다. 300 큰 지도는 칸당 1표본 + 깊은 바다 단축 경로로 4배 이상 빠르게 굽는다.
func _bake_depth() -> void:
	var span := Vector2(w + MARGIN * 2, h + MARGIN * 2)
	var coarse: bool = w > 180 or h > 180
	var step_world: float = 4.0 if coarse else 2.0
	var nx: int = int(span.x) + 1 if coarse else int(span.x) * 2 + 1
	var nz: int = int(span.y) + 1 if coarse else int(span.y) * 2 + 1
	var data := PackedFloat32Array()
	data.resize(nx * nz)
	var hx: float = span.x * 2.0
	var hz: float = span.y * 2.0
	var hw: float = float(w) * 0.5
	var hh: float = float(h) * 0.5
	for z: int in range(nz):
		var wz: float = -hz + float(z) * step_world
		var gz: int = floori(wz * 0.25 + hh)
		var row_off: int = z * nx
		for x: int in range(nx):
			var wx: float = -hx + float(x) * step_world
			var gx: int = floori(wx * 0.25 + hw)
			# 깊은 바다 내부(이웃까지 모두 수심 -1.2 이하)는 복잡한 해안 왜곡·잡음 계산을 건너뛴다
			if gx >= 2 and gx < w - 2 and gz >= 2 and gz < h - 2:
				var idx: int = gz * w + gx
				if node[idx] <= -1.2 and node[idx - 1] <= -1.2 and node[idx + 1] <= -1.2 and node[idx - w] <= -1.2 and node[idx + w] <= -1.2:
					data[row_off + x] = -1.4
					continue
			data[row_off + x] = sample(wx, wz)
	var img := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, data.to_byte_array())
	img.convert(Image.FORMAT_RH)
	water.set_shader_parameter("height_map", ImageTexture.create_from_image(img))
	water.set_shader_parameter("map_size", span * 4.0)


func _ensure_lod_meshes() -> void:
	if _lod_meshes.is_empty():
		_lod_meshes = LODS.map(func(l: Array) -> ArrayMesh: return _grid_mesh(l[0]))


func _make_chunks() -> void:
	for c: Node in get_children():
		c.queue_free()
	_proxy_nodes.clear()
	_detail_chunks.clear()
	_pending_chunks.clear()
	_ensure_lod_meshes()
	var span: float = float(CHUNK) * 4.0
	var nx: int = ceili(float(w + MARGIN * 2) / CHUNK)
	var nz: int = ceili(float(h + MARGIN * 2) / CHUNK)
	var start := Vector2(-float(w) * 2.0 - MARGIN * 4.0, -float(h) * 2.0 - MARGIN * 4.0)
	if _continent_mode:
		# 300 대륙 세계: 네 대륙의 가벼운 먼 모습(땅 덩어리) 판 4개만 먼저 세우고, 자세한 구역은 활성 대륙만 나누어 만든다
		for c: Dictionary in _continents:
			var cid: String = String(c["id"])
			var r: Rect2i = c["rect"]
			var pad_l: float = float(MARGIN) * 4.0 if r.position.x == 0 else 0.0
			var pad_t: float = float(MARGIN) * 4.0 if r.position.y == 0 else 0.0
			var pad_r: float = float(MARGIN) * 4.0 if r.end.x >= w else 0.0
			var pad_b: float = float(MARGIN) * 4.0 if r.end.y >= h else 0.0
			var x0: float = (float(r.position.x) - float(w) * 0.5) * 4.0 - pad_l
			var z0: float = (float(r.position.y) - float(h) * 0.5) * 4.0 - pad_t
			var sx: float = float(r.size.x) * 4.0 + pad_l + pad_r
			var sz: float = float(r.size.y) * 4.0 + pad_t + pad_b
			var pmi := MeshInstance3D.new()
			pmi.name = "Proxy_%s" % cid
			pmi.mesh = _rect_grid_mesh(sx, sz, 36)
			pmi.material_override = mat
			pmi.position = Vector3(x0 + sx * 0.5, 0.0, z0 + sz * 0.5)
			pmi.custom_aabb = AABB(Vector3(-sx * 0.5, -5.0, -sz * 0.5), Vector3(sx, 28.0, sz))
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(pmi)
			_proxy_nodes[cid] = pmi
	else:
		for cz: int in range(nz):
			for cx: int in range(nx):
				for l: int in range(LODS.size()):
					var mi := MeshInstance3D.new()
					mi.mesh = _lod_meshes[l]
					mi.material_override = mat
					mi.position = Vector3(start.x + (float(cx) + 0.5) * span, 0.0, start.y + (float(cz) + 0.5) * span)
					mi.custom_aabb = AABB(Vector3(-span * 0.5, -5.0, -span * 0.5), Vector3(span, 24.0, span))
					mi.visibility_range_begin = LODS[l][1]
					mi.visibility_range_end = LODS[l][2]
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(mi)
	_ocean = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var ocean_side: float = maxf(2600.0, maxf(float(w), float(h)) * 4.0 + 2400.0)
	plane.size = Vector2(ocean_side, ocean_side)
	plane.subdivide_width = 180
	plane.subdivide_depth = 180
	_ocean.mesh = plane
	_ocean.position = Vector3(0.0, 0.06, 0.0)
	_ocean.material_override = water
	_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ocean)
	_beyond = MeshInstance3D.new()
	_beyond.mesh = _ring_mesh(Vector2(float(nx), float(nz)) * span * 0.5, start, maxf(1500.0, ocean_side * 0.6))
	_beyond.material_override = mat
	_beyond.custom_aabb = AABB(Vector3(-ocean_side, -5, -ocean_side), Vector3(ocean_side * 2.0, 24, ocean_side * 2.0))
	_beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beyond.visible = false
	add_child(_beyond)


# 활성 대륙만 자세한 지형 구역을 만들고, 비활성 대륙은 구역을 놓아주며 먼 모습(땅 덩어리)만 보인다.
func set_active_continents(active_ids: Dictionary, overview_only: bool = false, focus_pos: Vector3 = Vector3.ZERO) -> void:
	if not _continent_mode:
		return
	_active_continents = active_ids.duplicate()
	_overview_proxy_all = overview_only
	var span: float = float(CHUNK) * 4.0
	var next_pending: Array = []
	for c: Dictionary in _continents:
		var cid: String = String(c["id"])
		var want_detail: bool = (not overview_only) and _active_continents.has(cid)
		if not want_detail:
			_unload_continent_chunks(cid)
			if _proxy_nodes.has(cid) and is_instance_valid(_proxy_nodes[cid]):
				(_proxy_nodes[cid] as MeshInstance3D).visible = true
			continue
		var r: Rect2i = c["rect"]
		var x_lo: int = r.position.x - (MARGIN if r.position.x == 0 else 0)
		var y_lo: int = r.position.y - (MARGIN if r.position.y == 0 else 0)
		var x_hi: int = r.end.x + (MARGIN if r.end.x >= w else 0)
		var y_hi: int = r.end.y + (MARGIN if r.end.y >= h else 0)
		var cx0: int = floori(float(x_lo) / float(CHUNK))
		var cy0: int = floori(float(y_lo) / float(CHUNK))
		var cx1: int = ceili(float(x_hi) / float(CHUNK))
		var cy1: int = ceili(float(y_hi) / float(CHUNK))
		var existing: Dictionary = _detail_chunks.get(cid, {})
		var missing_any: bool = false
		for cz: int in range(cy0, cy1):
			for cx: int in range(cx0, cx1):
				var key := Vector2i(cx, cz)
				if existing.has(key):
					continue
				missing_any = true
				var wx: float = (float(cx) * float(CHUNK) + float(CHUNK) * 0.5 - float(w) * 0.5) * 4.0
				var wz: float = (float(cz) * float(CHUNK) + float(CHUNK) * 0.5 - float(h) * 0.5) * 4.0
				next_pending.append({"cid": cid, "key": key, "pos": Vector3(wx, 0.0, wz)})
		if _proxy_nodes.has(cid) and is_instance_valid(_proxy_nodes[cid]):
			(_proxy_nodes[cid] as MeshInstance3D).visible = missing_any
	next_pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector3).distance_squared_to(focus_pos) < (b["pos"] as Vector3).distance_squared_to(focus_pos)
	)
	_pending_chunks = next_pending


func _unload_continent_chunks(cid: String) -> void:
	if not _detail_chunks.has(cid):
		return
	var map: Dictionary = _detail_chunks[cid]
	for key: Vector2i in map:
		for mi: MeshInstance3D in map[key]:
			if is_instance_valid(mi):
				mi.queue_free()
	_detail_chunks.erase(cid)


# 프레임 예산(budget_us) 안에서 활성 대륙의 자세한 지형 구역을 나누어 만든다.
func step_stream(budget_us: int = 2500) -> bool:
	if not _continent_mode or _pending_chunks.is_empty():
		return false
	_ensure_lod_meshes()
	var span: float = float(CHUNK) * 4.0
	var t0: int = Time.get_ticks_usec()
	var touched: Dictionary = {}
	while not _pending_chunks.is_empty():
		var item: Dictionary = _pending_chunks.pop_front()
		var cid: String = String(item["cid"])
		if _overview_proxy_all or not _active_continents.has(cid):
			continue
		var key: Vector2i = item["key"]
		var cmap: Dictionary = _detail_chunks.get_or_add(cid, {})
		if cmap.has(key):
			continue
		var list: Array[MeshInstance3D] = []
		var pos: Vector3 = item["pos"]
		for l: int in range(LODS.size()):
			var mi := MeshInstance3D.new()
			mi.mesh = _lod_meshes[l]
			mi.material_override = mat
			mi.position = pos
			mi.custom_aabb = AABB(Vector3(-span * 0.5, -5.0, -span * 0.5), Vector3(span, 24.0, span))
			mi.visibility_range_begin = LODS[l][1]
			mi.visibility_range_end = LODS[l][2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			list.append(mi)
		cmap[key] = list
		touched[cid] = true
		if Time.get_ticks_usec() - t0 >= budget_us:
			break
	# 대기열에 남은 구역이 없는 대륙은 먼 모습 판을 꺼서 겹치지 않게 한다
	for cid: String in touched:
		var still_pending: bool = false
		for item: Dictionary in _pending_chunks:
			if String(item["cid"]) == cid:
				still_pending = true
				break
		if not still_pending and _proxy_nodes.has(cid) and is_instance_valid(_proxy_nodes[cid]):
			(_proxy_nodes[cid] as MeshInstance3D).visible = false
	return not _pending_chunks.is_empty()


func detailed_chunk_count() -> int:
	var n: int = 0
	for cid: String in _detail_chunks:
		n += (_detail_chunks[cid] as Dictionary).size()
	return n


func proxy_count() -> int:
	return _proxy_nodes.size()


func is_proxy_visible(cid: String) -> bool:
	return _proxy_nodes.has(cid) and is_instance_valid(_proxy_nodes[cid]) and (_proxy_nodes[cid] as MeshInstance3D).visible


func pending_chunk_count() -> int:
	return _pending_chunks.size()


# 먼 대륙용 단순 격자 판(땅 덩어리). 직사각형 크기(sx, sz)를 n×n으로 나눈다.
static func _rect_grid_mesh(sx: float, sz: float, n: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var skirt := PackedVector2Array()
	var idx := PackedInt32Array()
	var row: int = n + 3
	for z: int in range(row):
		for x: int in range(row):
			var gx: int = clampi(x - 1, 0, n)
			var gz: int = clampi(z - 1, 0, n)
			verts.append(Vector3((float(gx) / float(n) - 0.5) * sx, 0.0, (float(gz) / float(n) - 0.5) * sz))
			skirt.append(Vector2(1.0 if gx != x - 1 or gz != z - 1 else 0.0, 0.0))
	for z: int in range(row - 1):
		for x: int in range(row - 1):
			var a: int = z * row + x
			for i: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				idx.append(i)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV2] = skirt
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# 지도 구역들의 바깥을 두르는 네 장의 판
static func _ring_mesh(half: Vector2, start: Vector2, reach: float) -> ArrayMesh:
	var lo: Vector2 = start
	var hi: Vector2 = start + half * 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Rect2 in [Rect2(-reach, -reach, reach * 2.0, reach + lo.y), Rect2(-reach, hi.y, reach * 2.0, reach - hi.y), Rect2(-reach, lo.y, reach + lo.x, hi.y - lo.y), Rect2(hi.x, lo.y, reach - hi.x, hi.y - lo.y)]:
		var n: int = 24
		for z: int in range(n):
			for x: int in range(n):
				var a := Vector2(r.position.x + r.size.x * x / n, r.position.y + r.size.y * z / n)
				var b := a + r.size / float(n)
				for p: Vector2 in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(Vector3(p.x, 0.0, p.y))
	return st.commit()


# 네모 격자와 그 둘레의 치마. 치마는 거리별 모형이 바뀌는 자리의 틈을 가린다.
static func _grid_mesh(n: int) -> ArrayMesh:
	var span: float = float(CHUNK) * 4.0
	var verts := PackedVector3Array()
	var skirt := PackedVector2Array()
	var idx := PackedInt32Array()
	var row: int = n + 3
	for z: int in range(row):
		for x: int in range(row):
			var gx: int = clampi(x - 1, 0, n)
			var gz: int = clampi(z - 1, 0, n)
			verts.append(Vector3(float(gx) / n - 0.5, 0.0, float(gz) / n - 0.5) * span)
			skirt.append(Vector2(1.0 if gx != x - 1 or gz != z - 1 else 0.0, 0.0))
	for z: int in range(row - 1):
		for x: int in range(row - 1):
			var a: int = z * row + x
			for i: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				idx.append(i)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV2] = skirt
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func crag_at(x: float, z: float) -> float:
	var fx: float = fposmod(x / CRAG_SPAN * 256.0 - 0.5, 256.0)
	var fz: float = fposmod(z / CRAG_SPAN * 256.0 - 0.5, 256.0)
	var x0: int = int(fx)
	var z0: int = int(fz)
	var x1: int = (x0 + 1) & 255
	var z1: int = (z0 + 1) & 255
	var tx: float = fx - float(x0)
	return lerpf(lerpf(_crag_px[z0 * 256 + x0], _crag_px[z0 * 256 + x1], tx), lerpf(_crag_px[z1 * 256 + x0], _crag_px[z1 * 256 + x1], tx), fz - float(z0)) * 2.0 - 1.0


func _flat(wx: float, wz: float, of: PackedFloat32Array = node) -> float:
	var cx: float = clampf(wx * 0.25 + float(w) * 0.5 - 0.5, 0.0, float(w - 1))
	var cz: float = clampf(wz * 0.25 + float(h) * 0.5 - 0.5, 0.0, float(h - 1))
	var x0: int = int(cx)
	var z0: int = int(cz)
	var x1: int = mini(x0 + 1, w - 1)
	var z1: int = mini(z0 + 1, h - 1)
	var tx: float = cx - float(x0)
	var tz: float = cz - float(z0)
	tx = clampf((tx - 0.1) / 0.8, 0.0, 1.0)
	tz = clampf((tz - 0.1) / 0.8, 0.0, 1.0)
	tx = tx * tx * (3.0 - 2.0 * tx)
	tz = tz * tz * (3.0 - 2.0 * tz)
	return lerpf(lerpf(of[z0 * w + x0], of[z0 * w + x1], tx), lerpf(of[z1 * w + x0], of[z1 * w + x1], tx), tz)


# 땅 높이. shaders/terrain.gdshader의 height()와 같은 식이다.
func sample(wx: float, wz: float) -> float:
	if node.is_empty():
		return 0.6
	var y: float = _flat(wx, wz)
	var even: float = 1.0
	if y < 0.64 or y > 1.35:
		even = 1.0 - smoothstep(0.0, 0.7, _flat(wx, wz, calm))
	if y < 0.64 and sink < 0.0:
		var off := Vector2(sin(wz * 0.71 + sin(wx * 0.37) * 1.7), sin(wx * 0.63 + sin(wz * 0.41) * 1.9)) * 1.05
		y = minf(lerpf(y, _flat(wx + off.x, wz + off.y), (1.0 - smoothstep(0.42, 0.64, y)) * even), 0.64)
	var ox: float = maxf(0.0, absf(wx) - float(w) * 2.0)
	var oz: float = maxf(0.0, absf(wz) - float(h) * 2.0)
	if y > 1.35 or ox + oz > 0.0:
		var n: float = crag_at(wx, wz)
		y += n * clampf((y - 1.35) * 0.30, 0.0, 1.5) * even
		if ox + oz > 0.0:
			y = lerpf(y, sink, smoothstep(0.0, 8.0, sqrt(ox * ox + oz * oz) + n * 1.5))
	return y
