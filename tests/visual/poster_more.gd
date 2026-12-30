extends "res://tests/visual/poster_shot.gd"

# 첫 화면 그림 둘째와 셋째: 불 켜진 도시로 들어오는 고속열차(night), 달 기지(moon). 하늘은 tools/art/sky2.py가 그린다.
# godot --path . --rendering-method forward_plus -s tests/visual/poster_more.gd -- --scene=moon --sky=하늘.png --out=그림.png [--tall]

var cam: Camera3D
var env: Environment
var tall: bool
var rng := RandomNumberGenerator.new()


func _run() -> void:
	await process_frame
	tall = OS.get_cmdline_user_args().has("--tall")
	root3 = Node3D.new()
	root.add_child(root3)
	mat = ModelLib.material().duplicate()
	rng.seed = 7
	env = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	cam = Camera3D.new()
	root3.add_child(cam)
	cam.far = 9000.0
	cam.make_current()
	if _arg("scene", "moon") == "moon":
		_moon()
	else:
		_night()
	for _i: int in range(int(_arg("frames", "8"))):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_arg("out", "/tmp/poster.png"))
	quit()


# 하늘 그림판을 카메라 뒤편 끝에 세운다
func _backdrop(shift: Vector2, grow: float = 1.05) -> void:
	var tex: Texture2D = ImageTexture.create_from_image(Image.load_from_file(_arg("sky", "")))
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var far: float = 7600.0
	var view: Vector2 = root.get_visible_rect().size
	var hgt: float = 2.0 * far * tan(deg_to_rad(cam.fov) * 0.5)
	var wid: float = hgt * view.x / view.y
	var img := Vector2(tex.get_width(), tex.get_height())
	quad.size = img * maxf(wid / img.x, hgt / img.y) * grow
	card.mesh = quad
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.disable_fog = true
	cm.albedo_texture = tex
	card.material_override = cm
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(card)
	card.position = Vector3(shift.x * wid, shift.y * hgt, -far)


func _sun(from: Vector3, tone: Color, power: float, shade: bool, reach: float = 500.0) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	root3.add_child(l)
	l.look_at_from_position(from.normalized() * 100.0, Vector3.ZERO, Vector3.UP)
	l.light_color = tone
	l.light_energy = power
	l.shadow_enabled = shade
	l.directional_shadow_max_distance = reach
	l.light_angular_distance = 0.4
	return l


func _lamp(at: Vector3, tone: Color, power: float, reach: float) -> void:
	var l := OmniLight3D.new()
	root3.add_child(l)
	l.position = at
	l.light_color = tone
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.4


func _glow_mat(tone: Color, power: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.emission_enabled = true
	m.emission = tone
	m.emission_energy_multiplier = power
	return m


# 길을 따라 단면을 밀어낸다. cut은 [옆, 위] 점들
func _sweep(path: Curve3D, cut: Array, m: Material, step: float = 1.0, close: bool = true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array = []
	var s: float = 0.0
	var len: float = path.get_baked_length()
	while s < len - step:
		var p: Vector3 = path.sample_baked(s)
		var f: Vector3 = (path.sample_baked(s + step) - p).normalized()
		var r: Vector3 = f.cross(Vector3.UP).normalized()
		var ring: Array = cut.map(func(q: Array) -> Vector3: return p + r * q[0] + Vector3.UP * q[1])
		if not prev.is_empty():
			for i: int in range(cut.size() if close else cut.size() - 1):
				var k: int = (i + 1) % cut.size()
				for v: Vector3 in [prev[i], ring[k], ring[i], prev[i], prev[k], ring[k]]:
					st.add_vertex(v)
		prev = ring
		s += step
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root3.add_child(mi)


func _puffs(n: int, at: Callable, size: Callable, tone: Callable) -> void:
	var tex: Texture2D = load("res://assets/textures/smoke_puff_rgba.png")
	for i: int in range(n):
		var t: float = float(i) / float(n - 1)
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(size.call(t)) * rng.randf_range(0.8, 1.25)
		b.mesh = q
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = tex
		m.albedo_color = tone.call(t)
		m.disable_fog = true
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3.add_child(b)
		b.position = at.call(t)


# ===== 달 =====
var _pits: Array = []
var _hill := FastNoiseLite.new()

func _moon_h(x: float, z: float) -> float:
	var near: Vector3 = track.get_closest_point(Vector3(x, 0, z))
	var gap: float = Vector2(x - near.x, z - near.z).length()
	var h: float = _hill.get_noise_2d(x, z) * 2.4 + _hill.get_noise_2d(x * 5.0, z * 5.0) * 0.35
	var d: float = Vector2(x, z).length()
	h += smoothstep(260.0, 900.0, d) * (60.0 + 230.0 * absf(_hill.get_noise_2d(x * 0.32 + 90.0, z * 0.32)) + 46.0 * _hill.get_noise_2d(x * 1.7, z * 1.7) + 15.0 * _hill.get_noise_2d(x * 6.0, z * 6.0))
	for p: Array in _pits:
		var q: float = Vector2(x - p[0], z - p[1]).length() / float(p[2])
		if q < 2.2:
			h += (-0.34 * (1.0 - q * q) if q < 1.0 else 0.0) * float(p[2]) * 0.55 + exp(-pow((q - 1.0) / 0.22, 2.0)) * float(p[2]) * 0.10
	# 기지 마당은 고른다
	var flat: float = smoothstep(70.0, 130.0, Vector2(x - 42.0, z + 150.0).length())
	h *= lerpf(0.08, 1.0, flat)
	return lerpf(-0.9, h, smoothstep(4.0, 16.0, gap))


func _moon() -> void:
	RenderingServer.global_shader_parameter_set("night_factor", 0.75)
	mat.set_shader_parameter("weathering", 0.15)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6f8fc8")
	env.ambient_light_energy = 0.20
	env.tonemap_exposure = 1.0
	env.glow_intensity = 0.7
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	cam.fov = 60.0 if tall else 42.0
	if tall:
		cam.look_at_from_position(Vector3(4.6, 2.0, 5.0), Vector3(1.6, 9.0, -30.0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(5.4, 1.9, 5.0), Vector3(4.6, 6.6, -30.0), Vector3.UP)
	_backdrop(Vector2(float(_arg("sx", "0")), float(_arg("sy", "0"))), float(_arg("grow", "1.05")))
	_sun(Vector3(-0.75, 0.34, 0.62), Color("#fff0dc"), 1.55, true, 420.0)
	_sun(Vector3(0.5, 0.6, -0.4), Color("#6f9dff"), 0.30, false)
	# 자기 부상 선로
	track.bake_interval = 0.5
	track.add_point(Vector3(1.6, 0.9, 30), Vector3.ZERO, Vector3(-0.8, 0, -14))
	track.add_point(Vector3(-1.4, 0.9, -10), Vector3(0.8, 0, 14), Vector3(-1.4, 0, -20))
	track.add_point(Vector3(-20, 0.9, -78), Vector3(9, 0, 26), Vector3(-10, 0, -28))
	track.add_point(Vector3(-20, 0.9, -190), Vector3(-10, 0, 40), Vector3(12, 0, -44))
	track.add_point(Vector3(60, 0.9, -330), Vector3(-30, 0, 40), Vector3(60, 0, -60))
	_hill.frequency = 0.011
	_hill.seed = 5
	for i: int in range(120):
		var a: float = rng.randf_range(-1.15, 1.15)
		var d: float = 8.0 + pow(rng.randf(), 1.6) * 420.0
		_pits.append([sin(a) * d, -cos(a) * d + 4.0, clampf(2.0 / pow(rng.randf(), 0.7), 1.4, 9.0 + d * 0.07)])
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 앞은 촘촘하고 뒤로 갈수록 성긴 부채꼴 땅
	var rows: int = 330
	var cols: int = 300
	for r: int in range(rows + 1):
		var d: float = 1.0 + pow(float(r) / float(rows), 3.2) * 1500.0
		for c: int in range(cols + 1):
			var a: float = lerpf(-1.25, 1.25, float(c) / float(cols))
			var x: float = 5.0 + sin(a) * d
			var z: float = 9.0 - cos(a) * d
			g.add_vertex(Vector3(x, _moon_h(x, z), z))
	for r: int in range(rows):
		for c: int in range(cols):
			var i: int = r * (cols + 1) + c
			for k: int in [i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1]:
				g.add_index(k)
	g.generate_normals()
	var gm := MeshInstance3D.new()
	gm.mesh = g.commit()
	var dust := StandardMaterial3D.new()
	dust.cull_mode = BaseMaterial3D.CULL_DISABLED
	dust.albedo_color = Color("#77736e")
	dust.roughness = 1.0
	dust.metallic_specular = 0.1
	var tn := NoiseTexture2D.new()
	tn.width = 1024
	tn.height = 1024
	tn.seamless = true
	tn.as_normal_map = true
	tn.bump_strength = 9.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	fn.fractal_octaves = 6
	fn.fractal_gain = 0.62
	tn.noise = fn
	dust.normal_enabled = true
	dust.normal_texture = tn
	dust.normal_scale = 1.1
	dust.uv1_triplanar = true
	dust.uv1_world_triplanar = true
	dust.uv1_scale = Vector3.ONE * 0.11
	gm.material_override = dust
	root3.add_child(gm)
	# 선로 몸체와 빛줄
	var pale: StandardMaterial3D = _tex_mat("concrete_arch", 0.12, Color("#d8dce4"))
	_sweep(track, [[-1.9, -0.55], [-1.9, -0.10], [-1.0, -0.10], [-1.0, -0.34], [1.0, -0.34], [1.0, -0.10], [1.9, -0.10], [1.9, -0.55], [0.9, -1.9], [-0.9, -1.9]], pale)
	for side: float in [-1.93, 1.90]:
		_sweep(track, [[side, -0.30], [side + 0.04, -0.30], [side + 0.04, -0.20], [side, -0.20]], _glow_mat(Color("#48c8ff"), 5.0))
	# 열차
	var blue := Color("#dfe6f0")
	var s: float = 47.0 if not tall else 48.0
	for id: String in ["space_loco", "space_car", "space_car", "space_tank", "space_flat", "space_tank", "space_car", "space_car"]:
		_car(id, s, "", blue)
		s += 17.2
	var nose: Vector3 = track.sample_baked(s - 146.0)
	var way: Vector3 = (track.sample_baked(s - 152.0) - nose).normalized()
	for side: float in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		root3.add_child(lamp)
		var at: Vector3 = nose + Vector3(side * 0.9, 1.3, 0)
		lamp.look_at_from_position(at, at + way + Vector3(0, -0.12, 0), Vector3.UP)
		lamp.light_color = Color("#dff1ff")
		lamp.light_energy = 9.0
		lamp.spot_range = 40.0
		lamp.spot_angle = 26.0
	# 기지: 돔과 탑
	var town: Array = [["colony_dome_c", 24, -96, 1.9], ["colony_hub", 44, -112, 1.7], ["colony_dome_a", 66, -104, 2.1], ["colony_garden", 40, -84, 1.5], ["colony_terrace_a", 12, -128, 1.8], ["colony_tower", 34, -146, 1.9], ["colony_tower", 58, -164, 2.5], ["colony_tower", 6, -176, 1.6],
		["colony_dome_b", 88, -132, 2.3], ["colony_dome_c", 84, -178, 2.6], ["colony_plaza_a", 22, -112, 1.4], ["colony_dome_a", 118, -168, 2.4], ["antenna_array_a", -44, -150, 2.0], ["colony_tower", 104, -210, 2.3], ["colony_dome_b", 34, -200, 2.6], ["colony_dome_c", 140, -230, 2.8], ["ind_moon_foundry", -78, -230, 1.0], ["reactor_a", -58, -190, 1.6]]
	for t: Array in town:
		_put(t[0], Vector3(t[1], _moon_h(t[1], t[2]) - 0.2, t[2]), rng.randf_range(-0.3, 0.3), t[3], 0)
		_lamp(Vector3(t[1], 7.0, float(t[2]) + 12.0), Color("#ffc98a") if rng.randf() < 0.7 else Color("#8fd0ff"), 3.2, 34.0)
	for i: int in range(5):
		_put("solar_field_a", Vector3(-46 + i * 1.0, _moon_h(-46, -70.0 - 17.0 * i), -70.0 - 17.0 * i), 0.5, 1.15)
	# 떠오르는 로켓
	var pad := Vector3(-34, 0, -250) if not tall else Vector3(-26, 0, -240)
	pad.y = _moon_h(pad.x, pad.z)
	_put("launch_tower_a", pad + Vector3(16, 0, -6), 0.3, 1.9)
	var up: float = 74.0 if not tall else 100.0
	_put("space_hopper", pad + Vector3(0, up, 0), 0.4, 1.9, 0, Color("#e8ecf2"))
	_puffs(70, func(t: float) -> Vector3: return pad + Vector3(rng.randf_range(-1, 1) * (1.0 + t * 9.0), up - 1.0 - (up - 2.0) * t, rng.randf_range(-1, 1) * (1.0 + t * 9.0)), func(t: float) -> float: return 5.0 + 22.0 * t * t, func(t: float) -> Color: return Color(Color("#fff0cf").lerp(Color("#9a93a0"), smoothstep(0.05, 0.5, t)), lerpf(0.75, 0.16, smoothstep(0.0, 0.7, t))))
	_puffs(12, func(t: float) -> Vector3: return pad + Vector3(0, up - 1.0 - 17.0 * t, 0), func(t: float) -> float: return lerpf(8.0, 3.0, t), func(t: float) -> Color: return Color(Color(4.0, 3.2, 2.0).lerp(Color(3.0, 1.2, 0.4), t), 0.9))
	_puffs(60, func(t: float) -> Vector3: return pad + Vector3(rng.randf_range(-1, 1) * (10.0 + 46.0 * t), rng.randf() * 10.0 * (1.2 - t) + 1.0, rng.randf_range(-1, 1) * 30.0), func(_t: float) -> float: return 20.0, func(_t: float) -> Color: return Color(0.62, 0.58, 0.60, 0.16))
	_lamp(pad + Vector3(0, up - 12.0, 10), Color("#ffb060"), 26.0, 150.0)
	# 앞쪽 사람과 탐사차
	for a: Array in ([[8.8, -8.5, 2.6], [10.3, -10.0, 2.2]] if not tall else [[5.6, -7.5, 2.7], [6.7, -9.5, 2.2]]):
		_put("astronaut_a", Vector3(a[0], _moon_h(a[0], a[1]), a[1]), a[2], 1.12)
	var rv := Vector3(14.5, 0, -17.0) if not tall else Vector3(7.6, 0, -24.0)
	rv.y = _moon_h(rv.x, rv.z)
	_put("rover_small_a", rv, 2.2, 1.3)
	for i: int in range(26):
		var a: float = rng.randf_range(-0.2, 1.0)
		var d: float = rng.randf_range(16.0, 90.0)
		var p := Vector3(5.0 + sin(a) * d, 0, 9.0 - cos(a) * d)
		if Vector2(p.x - track.get_closest_point(p).x, p.z - track.get_closest_point(p).z).length() < 9.0:
			continue
		p.y = _moon_h(p.x, p.z) - 0.1
		_put("moon_rock_a", p, rng.randf() * TAU, rng.randf_range(0.10, 0.42))


# ===== 불 켜진 도시 =====
func _night() -> void:
	RenderingServer.global_shader_parameter_set("night_factor", 1.0)
	mat.set_shader_parameter("weathering", 0.3)
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(Image.load_from_file(_arg("sky", "")))
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1c2c56")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6a86c8")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_exposure = 1.0
	env.glow_intensity = 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.ssr_enabled = true
	env.ssr_max_steps = 220
	env.ssr_fade_in = 0.05
	env.ssr_fade_out = 0.6
	env.ssr_depth_tolerance = 4.0
	env.fog_enabled = true
	env.fog_light_color = Color("#6a5570")
	env.fog_density = 0.00042
	env.fog_sky_affect = 0.0
	cam.fov = 62.0 if tall else 42.0
	if tall:
		cam.look_at_from_position(Vector3(7.5, 13.2, 6.0), Vector3(2.5, 19.5, -40.0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(8.4, 13.0, 6.0), Vector3(6.8, 15.6, -40.0), Vector3.UP)
	_backdrop(Vector2(float(_arg("sx", "0")), float(_arg("sy", "0"))), float(_arg("grow", "1.05")))
	_sun(Vector3(-0.5, 0.5, 0.7), Color("#9db4ff"), 0.55, true, 300.0)
	_sun(Vector3(0.2, 0.10, -1.0), Color("#ff9a5a"), 0.7, false)
	# 고가 선로
	track.bake_interval = 0.5
	track.add_point(Vector3(4.0, 11, 36), Vector3.ZERO, Vector3(-1.0, 0, -16))
	track.add_point(Vector3(0.0, 11, -14), Vector3(1.0, 0, 16), Vector3(-1.6, 0, -26))
	track.add_point(Vector3(-26, 11, -110), Vector3(12, 0, 34), Vector3(-14, 0, -40))
	track.add_point(Vector3(-30, 11, -250), Vector3(-14, 0, 46), Vector3(16, 0, -60))
	track.add_point(Vector3(90, 11, -420), Vector3(-50, 0, 40), Vector3(60, 0, -40))
	var deck := StandardMaterial3D.new()
	deck.albedo_color = Color("#6d7382")
	deck.roughness = 0.62
	_sweep(track, [[-3.4, 0.55], [-3.1, 0.55], [-3.1, -0.45], [7.7, -0.45], [7.7, 0.55], [8.0, 0.55], [8.0, -0.9], [4.8, -2.6], [-0.2, -2.6], [-3.4, -0.9]], deck)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#a9b0bd")
	steel.metallic = 0.9
	steel.roughness = 0.25
	for x: float in [-0.76, 0.70, 3.84, 5.30]:
		_sweep(track, [[x, -0.18], [x + 0.07, -0.18], [x + 0.07, 0.0], [x, 0.0]], steel)
	for x: float in [-3.45, 8.02]:
		_sweep(track, [[x, 0.30], [x + 0.04, 0.30], [x + 0.04, 0.38], [x, 0.38]], _glow_mat(Color("#ffd18a"), 3.0))
	var s: float = 30.0
	while s < track.get_baked_length() - 10.0:
		var p: Vector3 = track.sample_baked(s)
		var f: Vector3 = (track.sample_baked(s + 1.0) - p).normalized()
		var r: Vector3 = f.cross(Vector3.UP).normalized()
		var post := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(4.6, 14, 2.4)
		post.mesh = bx
		post.material_override = deck
		root3.add_child(post)
		post.look_at_from_position(p + r * 2.3 + Vector3(0, -9.6, 0), p + r * 2.3 + Vector3(0, -9.6, 0) + f, Vector3.UP)
		s += 32.0
	# 고속열차: 오는 열차와 멀리 가는 열차
	s = 55.0 if not tall else 56.0
	for i: int in range(8):
		_car("hsr_head" if i == 0 else "hsr_car", s, "", Color("#e6ebf3"))
		s += 25.3
	var nose: Vector3 = track.sample_baked(s - 25.3 * 8.0 - 12.6)
	var way: Vector3 = (track.sample_baked(s - 25.3 * 8.0 - 18.0) - nose).normalized()
	for side: float in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		root3.add_child(lamp)
		var at: Vector3 = nose + Vector3(side * 0.8, 1.2, 0)
		lamp.look_at_from_position(at, at + way + Vector3(0, -0.10, 0), Vector3.UP)
		lamp.light_color = Color("#eaf4ff")
		lamp.light_energy = 12.0
		lamp.spot_range = 46.0
		lamp.spot_angle = 24.0
	# 바다
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(6000, 6000)
	sea.mesh = sp
	sea.position = Vector3(0, 0, -2600)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#0b1a36")
	wm.metallic = 0.65
	wm.roughness = 0.10
	wm.normal_enabled = true
	var nt := NoiseTexture2D.new()
	nt.width = 1024
	nt.height = 1024
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 3.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	nt.noise = fn
	wm.normal_texture = nt
	wm.normal_scale = 0.16
	wm.uv1_scale = Vector3(150, 260, 1)
	sea.material_override = wm
	root3.add_child(sea)
	# 도시: 가운데가 높다
	var low: Array = ["b2000_condo_a", "b2000_condo_b", "b2020_condo_a", "b2020_condo_b", "b2000_office_a", "b2000_office_b", "b1975_tower_a", "b1975_tower_b", "b2020_eco_a", "b2000_office_c"]
	var high: Array = ["b2020_tower_a", "b2020_tower_b", "b2020_tower_c", "b2035_tower_a", "b2035_tower_b", "b2035_tower_c", "b2000_tower_2x2_a", "b2000_tower_2x2_b"]
	var land := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(1500, 5, 700)
	land.mesh = lb
	land.position = Vector3(60, 0.4, -770)
	land.material_override = _tex_mat("concrete_arch", 0.08, Color("#4c4a50"))
	root3.add_child(land)
	for row: int in range(9):
		for k: int in range(34):
			var x: float = -330.0 + 24.0 * k + rng.randf_range(-3, 3) + (12.0 if row % 2 == 0 else 0.0)
			var z: float = -432.0 - 30.0 * row
			var core: float = exp(-pow((x - 96.0) / 120.0, 2.0)) + 0.55 * exp(-pow((x + 150.0) / 60.0, 2.0))
			var pick: Array = high if rng.randf() < core * 0.9 and row > 0 else low
			if rng.randf() < 0.10:
				continue
			_put(pick[rng.randi() % pick.size()], Vector3(x, 2.8, z), float(rng.randi() % 4) * PI * 0.5, rng.randf_range(0.9, 1.15) * (1.0 + 0.45 * core if pick == high else 1.0), 1, Color.from_hsv(rng.randf(), 0.25, 0.5))
	_put("tv_tower_a", Vector3(10, 2.8, -428), 0.0, 2.1)
	_put("ferris_a", Vector3(168, 2.8, -424), 0.0, 1.9)
	_put("ferris_wheel_a", Vector3(168, 2.8, -424), 0.0, 1.9)
	for i: int in range(60):
		_put("lamp_2000", Vector3(-320 + 13.0 * i, 2.8, -421), 0.0, 1.3)
		if i % 3 == 0:
			_lamp(Vector3(-320 + 13.0 * i, 9.0, -416), Color("#ffb868"), 5.0, 26.0)
	_put("cruise_a", Vector3(82, 0.2, -330), PI * 0.5 - 0.12, 0.72, 0, Color("#1d4f8a"))
	_put("sailboat_a", Vector3(34, 0.0, -120), 0.8, 1.1)
	_put("yacht_a", Vector3(54, 0.0, -170), -1.2, 1.2)
	# 내려앉는 비행기
	var jet: MeshInstance3D = _put("plane_1975_wide", Vector3.ZERO, 0.0, 1.0, 0, Color("#c9a227"))
	var jp: Vector3 = Vector3(-26, 86, -200) if not tall else Vector3(26, 96, -190)
	jet.look_at_from_position(jp, jp + Vector3(-0.80, -0.05, 0.60), Vector3(0.12, 1, 0))
	for w: Vector3 in [Vector3(-3, -1.5, -20), Vector3(3, -1.5, -20)]:
		_lamp(jet.to_global(w), Color("#fff2d8"), 6.0, 20.0)
