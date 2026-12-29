extends SceneTree

# 모형 하나 또는 편성을 스튜디오 조명에서 찍는다.
# godot --path . -s tests/visual/model_studio.gd -- --models=steam_loco,steam_tender --out=경로 [--lod=0] [--views=side,front,close] [--night]

func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return def


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var night: bool = OS.get_cmdline_user_args().has("--night")
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3d6ea8") if not night else Color("#070b16")
	sm.sky_horizon_color = Color("#c7d6e2") if not night else Color("#141c2c")
	sm.ground_horizon_color = Color("#9aa08f") if not night else Color("#0c1018")
	sm.ground_bottom_color = Color("#5d6354") if not night else Color("#06080c")
	sky.sky_material = sm
	var e: Environment = env.environment
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	e.glow_enabled = true
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -50, 0)
	sun.light_energy = 1.35 if not night else 0.12
	sun.light_color = Color("#fff1dc") if not night else Color("#8aa6d8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	world.add_child(sun)
	RenderingServer.global_shader_parameter_set("night_factor", 1.0 if night else 0.0)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(400, 400)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#54584e"); fm.roughness = 0.95
	floor_mi.material_override = fm
	floor_mi.position.y = -0.18
	world.add_child(floor_mi)
	var mat: ShaderMaterial = ModelLib.material()
	var total: float = 0.0
	var top: float = 0.0
	var names: PackedStringArray = _arg("models", "steam_loco,steam_tender").split(",")
	var lod: int = int(_arg("lod", "0"))
	var gap: float = float(_arg("gap", "0.06"))
	var z: float = 0.0
	for nm: String in names:
		var t0: int = Time.get_ticks_msec()
		var kit: MeshKit = ModelLib.build(nm, lod)
		var mesh: ArrayMesh = kit.commit()
		var box: AABB = mesh.get_aabb()
		print("LOG %s lod%d tris=%d size=%.2fx%.2fx%.2f build=%dms" % [nm, lod, kit.triangles(), box.size.x, box.size.y, box.size.z, Time.get_ticks_msec() - t0])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position.z = z - box.position.z
		z += box.size.z + gap
		world.add_child(mi)
		top = maxf(top, box.end.y)
		total = maxf(total, box.size.x)
	var mid := Vector3(0, top * 0.45, z * 0.5)
	if _arg("rails", "1") == "1":
		for s: float in [-0.7535, 0.7535]:
			var r := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(0.07, 0.16, z + 30.0)
			r.mesh = bm
			var rm := StandardMaterial3D.new(); rm.metallic = 0.9; rm.roughness = 0.35; rm.albedo_color = Color("#8c8781")
			r.material_override = rm
			r.position = Vector3(s, -0.08, z * 0.5)
			world.add_child(r)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.near = 0.2
	cam.far = 800.0
	world.add_child(cam)
	cam.current = true
	var reach: float = maxf(z, maxf(top * 1.6, total))
	var views: Dictionary = {
		"side": [Vector3(-reach * 1.75, top * 0.9, z * 0.5), mid],
		"front": [Vector3(-reach * 0.75, top * 1.25, -reach * 0.95), mid + Vector3(0, 0, -z * 0.06)],
		"back": [Vector3(reach * 0.75, top * 1.7, z + reach * 0.85), mid],
		"top": [Vector3(-reach * 0.6, reach * 1.35, z * 0.5 - 0.01), mid],
		"close": [Vector3(-6.4, 2.5, 0.6), Vector3(0, 1.7, 5.4)],
		"far": [Vector3(-60, 45, -60), mid]
	}
	if OS.get_cmdline_user_args().has("--gallery"):
		await _gallery(world, cam)
		quit()
		return
	for vn: String in _arg("views", "side,front,close").split(","):
		cam.global_position = views[vn][0]
		cam.look_at(views[vn][1])
		RenderingServer.render_loop_enabled = true
		for _i: int in range(6):
			await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [_arg("out", "user://model"), vn])
		RenderingServer.render_loop_enabled = false  # --fixed-fps와 함께 쓴다
	quit()


# 모형을 하나씩 비스듬히 앞에서 찍어 한 장에 모은다: --gallery --cols=3
func _gallery(world: Node3D, cam: Camera3D) -> void:
	var models: Array = world.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh)
	var cols: int = int(_arg("cols", "3"))
	var size: Vector2i = root.size
	var cell := Vector2i(size.x / cols, size.y / cols)
	var sheet := Image.create(cell.x * cols, cell.y * ceili(float(models.size()) / float(cols)), false, Image.FORMAT_RGB8)
	for i: int in range(models.size()):
		for m: MeshInstance3D in models:
			m.visible = m == models[i]
		var box: AABB = models[i].mesh.get_aabb()
		var c: Vector3 = models[i].position + box.get_center()
		var r: float = box.size.length() * 0.5
		cam.fov = 24.0
		var dir := Vector3(-0.80, 0.42, -0.62).normalized()
		cam.global_position = c + dir * r / tan(deg_to_rad(12.0)) * float(_arg("zoom", "0.92"))
		cam.look_at(c)
		RenderingServer.render_loop_enabled = true
		for _k: int in range(5):
			await process_frame
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols, i / cols) * cell)
		RenderingServer.render_loop_enabled = false
	sheet.save_png("%s_gallery.png" % _arg("out", "user://model"))
