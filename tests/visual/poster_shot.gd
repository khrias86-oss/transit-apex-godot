extends SceneTree

# 첫 화면 그림. 게임의 실제 모형으로 한 장면을 꾸며 찍는다. 하늘은 tools/art/sky.py가 그린다.
# godot --path . --rendering-method forward_plus -s tests/visual/poster_shot.gd -- --sky=하늘.png --out=그림.png --tall

const ERA_CITY: Array = ["b1950_townhall_a", "b1950_office_b", "b1975_tower_a", "b2000_tower_2x2_a", "b2020_tower_a", "b2035_tower_a", "b1975_office_b", "b2000_office_a", "b2020_tower_b", "b2035_tower_b", "b2000_office_c", "b2020_tower_c", "b2035_tower_c", "b1975_tower_b", "b2000_tower_2x2_b", "b2000_condo_a", "b2020_condo_b", "b1975_tower_c"]

var root3: Node3D
var mat: ShaderMaterial
var track := Curve3D.new()


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return def


func _initialize() -> void:
	_run()


func _put(id: String, at: Vector3, yaw: float = 0.0, size: float = 1.0, lod: int = 0, paint: Color = Color(0, 0, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModelLib.build(id, lod).commit()
	mi.material_override = mat
	if paint.a > 0.0:
		var m: ShaderMaterial = mat.duplicate()
		var c: Color = paint.srgb_to_linear()
		m.set_shader_parameter("livery_a", Vector3(c.r, c.g, c.b))
		mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * size
	root3.add_child(mi)
	return mi


# 선로 위에 한 량을 놓는다. s는 앞에서부터 잰 거리(m)
func _car(id: String, s: float, load_id: String = "", paint: Color = Color(0, 0, 0, 0)) -> void:
	var a: Vector3 = track.sample_baked(s - 4.0)
	var b: Vector3 = track.sample_baked(s + 4.0)
	var mi: MeshInstance3D = _put(id, (a + b) * 0.5, 0.0, 1.0, 0, paint)
	mi.look_at_from_position(mi.position, mi.position + (a - b), Vector3.UP)
	if load_id != "":
		var l: MeshInstance3D = _put(load_id, Vector3.ZERO)
		l.reparent(mi, false)
		l.position = Vector3(0, 1.27, 0)


func _tex_mat(name: String, scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s_albedo.png" % name)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s_normal.png" % name)
	m.roughness = 0.95
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


func _run() -> void:
	await process_frame
	var tall: bool = OS.get_cmdline_user_args().has("--tall")
	RenderingServer.global_shader_parameter_set("night_factor", 0.30)
	root3 = Node3D.new()
	root.add_child(root3)
	mat = ModelLib.material().duplicate()
	mat.set_shader_parameter("weathering", 0.55)

	# 빛과 공기
	var sun_way := Vector3(-0.40, 0.085, 1.0).normalized()
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(Image.load_from_file(_arg("sky", "")))
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#f0b070")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.14
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.02
	env.fog_enabled = true
	env.fog_light_color = Color("#c9a08a")
	env.fog_density = 0.00034
	env.fog_sun_scatter = 0.08
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	var sun := DirectionalLight3D.new()
	root3.add_child(sun)
	sun.look_at_from_position(sun_way * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#ffb070")
	sun.light_energy = 2.6
	sun.light_specular = 0.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 420.0
	sun.light_angular_distance = 0.6
	# 카메라 쪽에서 오는 옅은 하늘빛. 기관차 얼굴이 새까매지지 않게
	var fill := DirectionalLight3D.new()
	root3.add_child(fill)
	fill.look_at_from_position(Vector3(-30, 34, -60), Vector3.ZERO, Vector3.UP)
	fill.light_color = Color("#bcd0ff")
	fill.light_energy = 0.42

	# 카메라: 선로 옆에 낮게. 기관차가 다가온다
	var cam := Camera3D.new()
	root3.add_child(cam)
	cam.far = 9000.0
	cam.fov = 62.0 if tall else 40.0
	if tall:
		cam.look_at_from_position(Vector3(-5.2, 1.5, -14.0), Vector3(-0.6, 9.4, 10.0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(-6.4, 1.35, -14.5), Vector3(-5.7, 5.9, 10.0), Vector3.UP)
	cam.make_current()

	# 하늘 그림판
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var far: float = 7600.0
	var view: Vector2 = root.get_visible_rect().size
	var hgt: float = 2.0 * far * tan(deg_to_rad(cam.fov) * 0.5)
	var img: Vector2 = Vector2(3540, 2400)
	var wid: float = hgt * view.x / view.y
	var k: float = maxf(wid / img.x, hgt / img.y) * (1.0 if not tall else 1.0)
	quad.size = img * k * 1.05
	card.mesh = quad
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.disable_fog = true
	cm.albedo_texture = pm.panorama
	cm.albedo_color = Color(1.0, 1.0, 1.0)
	card.material_override = cm
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(card)
	card.position = Vector3(float(_arg("sx", "0")) * wid, float(_arg("sy", "0")) * hgt, -far)

	# 선로: 멀리서 휘어 들어온다
	track.bake_interval = 0.5
	track.add_point(Vector3(1.8, 0, -40), Vector3.ZERO, Vector3(-0.6, 0, 20))
	track.add_point(Vector3(0.2, 0, 26), Vector3(0.6, 0, -24), Vector3(-0.6, 0, 26))
	track.add_point(Vector3(26, 0, 118), Vector3(-15, 0, -34), Vector3(20, 0, 46))
	track.add_point(Vector3(120, 0, 230), Vector3(-46, 0, -34), Vector3(60, 0, 40))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#8a8078")
	steel.metallic = 0.9
	steel.roughness = 0.22
	var wood: StandardMaterial3D = _tex_mat("bark", 1.2, Color("#6a5546"))
	var bed: StandardMaterial3D = _tex_mat("valley", 0.5, Color("#8d8178"))
	bed.albedo_texture = load("res://assets/textures/cliff_albedo.png")
	bed.normal_texture = load("res://assets/textures/cliff_normal.png")
	for offset: float in [0.0, 4.6]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rail := SurfaceTool.new()
		rail.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ties: Array = []
		var len: float = track.get_baked_length()
		var prev: Array = []
		var s: float = 0.0
		while s < len - 1.0:
			var p: Vector3 = track.sample_baked(s)
			var f: Vector3 = (track.sample_baked(s + 0.6) - p).normalized()
			var r: Vector3 = f.cross(Vector3.UP).normalized() * -1.0
			p += r * offset
			var ring: Array = []
			for q: Array in [[-3.0, -0.75], [-1.75, -0.24], [1.75, -0.24], [3.0, -0.75]]:
				ring.append(p + r * q[0] + Vector3.UP * q[1])
			var rr: Array = []
			for side: float in [-0.76, 0.70]:
				rr.append([p + r * side + Vector3.UP * -0.16, p + r * side, p + r * (side + 0.07), p + r * (side + 0.07) + Vector3.UP * -0.16])
			if not prev.is_empty():
				for i: int in range(3):
					for v: Vector3 in [prev[0][i], ring[i], ring[i + 1], prev[0][i], ring[i + 1], prev[0][i + 1]]:
						st.add_vertex(v)
				for z: int in range(2):
					for i: int in range(3):
						for v: Vector3 in [prev[1][z][i], rr[z][i], rr[z][i + 1], prev[1][z][i], rr[z][i + 1], prev[1][z][i + 1]]:
							rail.add_vertex(v)
			prev = [ring, rr]
			ties.append(Transform3D(Basis(r, Vector3.UP, f), p + Vector3.UP * -0.21))
			s += 0.62
		st.generate_normals()
		rail.generate_normals()
		var m1 := MeshInstance3D.new()
		m1.mesh = st.commit()
		bed.cull_mode = BaseMaterial3D.CULL_DISABLED
		steel.cull_mode = BaseMaterial3D.CULL_DISABLED
		m1.material_override = bed
		root3.add_child(m1)
		var m2 := MeshInstance3D.new()
		m2.mesh = rail.commit()
		m2.material_override = steel
		root3.add_child(m2)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bx := BoxMesh.new()
		bx.size = Vector3(2.5, 0.14, 0.26)
		mm.mesh = bx
		mm.instance_count = ties.size()
		for i: int in range(ties.size()):
			mm.set_instance_transform(i, ties[i])
		var tn := MultiMeshInstance3D.new()
		tn.multimesh = mm
		tn.material_override = wood
		root3.add_child(tn)

	# 기차: 증기 기관차가 끄는 급행과 옆 선로를 스치는 고속열차
	var red := Color("#8c1420")
	_car("steam_loco", 46.0, "", red)
	_car("steam_tender", 56.2, "", red)
	var at: float = 70.4
	for id: String in ["coach_1950", "coach_1950_b", "coach_1950", "coach_1950", "coach_1950_c"]:
		_car(id, at, "", red)
		at += 20.6

	# 땅: 바다 쪽(왼쪽)은 비우고 오른쪽 언덕과 풀밭
	var grass: StandardMaterial3D = _tex_mat("grass", 0.24, Color("#6f8a4a"))
	var g := PlaneMesh.new()
	g.size = Vector2(900, 900)
	g.subdivide_width = 220
	g.subdivide_depth = 220
	var sf := SurfaceTool.new()
	sf.create_from(g, 0)
	var arr: Array = sf.commit_to_arrays()
	var ns := FastNoiseLite.new()
	ns.frequency = 0.012
	ns.seed = 3
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i] + Vector3(200, 0, 380)
		var near: Vector3 = track.get_closest_point(Vector3(p.x, 0, p.z))
		var gap: float = Vector2(p.x - near.x - 2.0, p.z - near.z).length()
		var side: float = p.x - near.x
		var h: float = -0.72 + ns.get_noise_2d(p.x, p.z) * 1.1 * smoothstep(5.0, 26.0, gap)
		if side > 0.0:
			h += smoothstep(14.0, 190.0, gap) * (34.0 + 30.0 * ns.get_noise_2d(p.x * 0.5, p.z * 0.5))
		else:
			h -= smoothstep(15.0, 34.0, gap + ns.get_noise_2d(p.x * 2.0, p.z * 2.0) * 6.0) * 6.5
		pts[i] = Vector3(p.x, h, p.z)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	sf.create_from(am, 0)
	sf.generate_normals()
	var gm := MeshInstance3D.new()
	gm.mesh = sf.commit()
	gm.material_override = grass
	root3.add_child(gm)

	# 바다
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(9000, 9000)
	sea.mesh = sp
	sea.position = Vector3(0, -3.6, 3800)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#24506e")
	wm.metallic = 0.55
	wm.roughness = 0.16
	wm.normal_enabled = true
	var nt := NoiseTexture2D.new()
	nt.width = 1024
	nt.height = 1024
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	nt.noise = fn
	wm.normal_texture = nt
	wm.normal_scale = 0.55
	wm.uv1_scale = Vector3(260, 420, 1)
	sea.material_override = wm
	root3.add_child(sea)

	# 만 건너 도시: 왼쪽은 옛 도시, 오른쪽으로 갈수록 미래
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in range(150):
		var t: float = rng.randf()
		var row: float = rng.randf()
		var id: String = ERA_CITY[clampi(int(t * ERA_CITY.size() * 0.999), 0, ERA_CITY.size() - 1)]
		var pos := Vector3(lerpf(-330.0, 150.0, t) + rng.randf_range(-16, 16), -3.0, 560.0 + row * 240.0 + absf(t - 0.55) * 40.0)
		var grow: float = lerpf(1.0, 1.75, exp(-pow((t - 0.62) / 0.26, 2.0)) * rng.randf_range(0.6, 1.0))
		_put(id, pos, float(rng.randi() % 4) * PI * 0.5 + 0.12, grow, 1, Color.from_hsv(rng.randf(), 0.25, 0.5))
	var quay := MeshInstance3D.new()
	var qb := BoxMesh.new()
	qb.size = Vector3(640, 3.4, 330)
	quay.mesh = qb
	quay.position = Vector3(-90, -4.0, 700)
	quay.material_override = _tex_mat("concrete_arch", 0.1, Color("#77706c"))
	root3.add_child(quay)

	# 바다 위의 배들
	_put("ship_2000_container", Vector3(-118, -3.4, 330), 1.92, 0.62, 0, Color("#1d4f8a"))
	_put("sailboat_a", Vector3(-34, -3.5, 96), 0.7, 1.0)
	_put("sailboat_a", Vector3(-78, -3.5, 190), -0.5, 1.1)
	_put("tug_a", Vector3(-60, -3.5, 260), 1.9, 1.0)
	_put("lighthouse_a", Vector3(-150, -3.2, 470), 0.0, 1.6)
	for i: int in range(4):
		_put("gantry_small_a", Vector3(-250 + 34 * i, -2.4, 530), PI * 0.5, 2.4, 1)

	# 비행기
	var jet: MeshInstance3D = _put("plane_1975_wide", Vector3.ZERO, 0.0, 1.0, 0, Color("#c9a227"))
	var jp: Vector3 = Vector3(-24, 88, 220) if not tall else Vector3(2, 92, 200)
	jet.look_at_from_position(jp, jp + Vector3(0.72, 0.20, -0.62), Vector3(-0.25, 1, 0.1))

	# 오른쪽 언덕의 나무와 앞쪽 풀
	var trees: Array = ["alpine_fir_a", "alpine_fir_a"]
	for i: int in range(230):
		var z: float = rng.randf_range(6, 330)
		var near2: Vector3 = track.get_closest_point(Vector3(0, 0, z)) if z < 30 else track.sample_baked(clampf(40.0 + z * 1.06, 0, track.get_baked_length() - 2))
		var x: float = near2.x + 13.0 + pow(rng.randf(), 1.5) * 150.0
		var q := Vector3(x, 0, near2.z + rng.randf_range(-6, 6))
		var c2: Vector3 = track.get_closest_point(q)
		var gp: float = Vector2(q.x - c2.x - 2.0, q.z - c2.z).length()
		if gp < 14.0 or z < 96.0:
			continue
		q.y = -0.9 + smoothstep(14.0, 190.0, gp) * (34.0 + 30.0 * ns.get_noise_2d(q.x * 0.5, q.z * 0.5))
		_put(trees[rng.randi() % 2], q, rng.randf() * TAU, rng.randf_range(0.8, 1.5), 0 if z < 90.0 else 1)
	_put("signal_box_a", Vector3(13.5, -0.7, 34), -PI * 0.5, 1.0)
	for i: int in range(1, 8):
		var s2: float = 44.0 + 26.0 * float(i)
		var pp: Vector3 = track.sample_baked(s2)
		_put("lamp_1950", pp + Vector3(-4.2, -0.7, 0), 0.0, 1.0)

	# 연기: 굴뚝에서 뒤로 피어오른다
	var puff: Texture2D = load("res://assets/textures/smoke_puff_rgba.png")
	var chimney: Vector3 = track.sample_baked(41.2) + Vector3(0, 4.6, 0)
	for i: int in range(260):
		var t: float = pow(float(i) / 259.0, 1.25)
		var b := MeshInstance3D.new()
		var qd := QuadMesh.new()
		var size: float = lerpf(0.8, 9.0, pow(t, 0.8)) * rng.randf_range(0.8, 1.25)
		qd.size = Vector2(size, size)
		b.mesh = qd
		var sm := StandardMaterial3D.new()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.albedo_texture = puff
		var warm: float = rng.randf()
		var tone: Color = Color("#7c6a86").lerp(Color("#ffd9bd"), clampf(0.15 + 0.85 * warm, 0.0, 1.0))
		sm.albedo_color = Color(tone, lerpf(0.62, 0.05, t))
		b.material_override = sm
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3.add_child(b)
		b.position = chimney + Vector3(3.0 * t * t * 9.0, 15.0 * pow(t, 0.62), 62.0 * t) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)) * size * 0.42
		sm.billboard_keep_scale = true
	# 앞쪽 풀포기
	var blade: Texture2D = load("res://assets/textures/grass_tuft_rgba.png")
	var gm2 := MultiMesh.new()
	gm2.transform_format = MultiMesh.TRANSFORM_3D
	gm2.use_colors = true
	var gq := QuadMesh.new()
	gq.size = Vector2(0.9, 0.62)
	gq.center_offset = Vector3(0, 0.27, 0)
	gm2.mesh = gq
	gm2.instance_count = 16000
	for i: int in range(16000):
		var z: float = -14.0 + pow(rng.randf(), 1.7) * 90.0
		var c3: Vector3 = track.get_closest_point(Vector3(0, 0, z))
		var x: float = c3.x - 3.4 - pow(rng.randf(), 0.8) * 27.0 if rng.randf() < 0.8 else c3.x + 8.0 + rng.randf() * 20.0
		var gp: float = Vector2(x - c3.x - 2.0, z - c3.z).length()
		var y: float = -0.74 + ns.get_noise_2d(x, z) * 1.1 * smoothstep(5.0, 26.0, gp)
		if x < c3.x:
			y -= smoothstep(15.0, 34.0, gp + ns.get_noise_2d(x * 2.0, z * 2.0) * 6.0) * 6.5
		gm2.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.35)), Vector3(x, y, z)))
		gm2.set_instance_color(i, Color("#6d8a3c").lerp(Color("#c7a552"), rng.randf() * 0.7))
	var gi := MultiMeshInstance3D.new()
	gi.multimesh = gm2
	var gmat := StandardMaterial3D.new()
	gmat.albedo_texture = blade
	gmat.vertex_color_use_as_albedo = true
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gmat.alpha_scissor_threshold = 0.4
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gmat.backlight_enabled = true
	gmat.backlight = Color(0.5, 0.4, 0.2)
	gi.material_override = gmat
	root3.add_child(gi)
	# 바퀴 옆으로 새는 김
	for i: int in range(26):
		var b := MeshInstance3D.new()
		var qd := QuadMesh.new()
		var size: float = rng.randf_range(0.8, 2.6)
		qd.size = Vector2(size, size)
		b.mesh = qd
		var sm := StandardMaterial3D.new()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.albedo_texture = puff
		sm.albedo_color = Color(1.0, 0.86, 0.76, 0.16)
		b.material_override = sm
		root3.add_child(b)
		b.position = track.sample_baked(41.0 + rng.randf() * 5.0) + Vector3(-1.5 - rng.randf() * 2.2, 0.35 + rng.randf() * 0.8, 0)
	# 전조등
	var lamp := SpotLight3D.new()
	root3.add_child(lamp)
	var nose: Vector3 = track.sample_baked(39.4) + Vector3(0, 3.0, 0)
	lamp.look_at_from_position(nose, nose + Vector3(-0.35, -0.10, -1), Vector3.UP)
	lamp.light_color = Color("#ffdf9e")
	lamp.light_energy = 14.0
	lamp.spot_range = 46.0
	lamp.spot_angle = 24.0

	for _i: int in range(int(_arg("frames", "8"))):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_arg("out", "/tmp/poster.png"))
	quit()
