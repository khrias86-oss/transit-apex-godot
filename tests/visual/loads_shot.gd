extends SceneTree

# 짐 모형 모음: 화차마다 짐을 얹어 한 장에 찍는다. --size=l|m|s

func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var size: String = "l"
	var out: String = "/tmp/loads.jpg"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			size = a.trim_prefix("--size=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#7f8c80")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c9dcf0")
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -40, 0)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	world.add_child(sun)
	var mat: ShaderMaterial = ModelLib.material()
	var i: int = 0
	for c: String in [""] + LoadModels.CARGO:
		var id: String = ("space_flat" if c in ["ice", "regolith", "habitat"] else ("wagon_tank" if LoadModels.LIQUIDS.has(c) else String(FleetView.WAGON_OF.get(c, "wagon_low")))) if size == "l" else "truck_%s_%s" % ["50" if size == "s" else "00", FleetView.BODY_OF.get(c, "low")]
		if id == "mail_van":
			id = "wagon_low"
		var mi := MeshInstance3D.new()
		mi.mesh = ModelLib.build(id, 0).commit()
		mi.material_override = mat
		var gap := Vector2(7.0, 18.0 if size == "l" else 13.0)
		mi.position = Vector3(float(i % 8) * gap.x, 0, float(i / 8) * gap.y)
		world.add_child(mi)
		if c != "":
			for bed: Array in FleetView._beds(id):
				var lo := MeshInstance3D.new()
				var k: MeshKit = ModelLib.build("load_%s_%s" % [bed[0], c], 0)
				print("%s %d %d %d" % [c, k.triangles(), ModelLib.build("load_%s_%s" % [bed[0], c], 1).triangles(), ModelLib.build("load_%s_%s" % [bed[0], c], 2).triangles()])
				lo.mesh = k.commit()
				lo.material_override = mat
				lo.position = bed[1]
				mi.add_child(lo)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	var mid := Vector3(24.5, 0, 27.0 if size == "l" else 19.5)
	cam.look_at_from_position(mid + Vector3(-42, 76, 62) * (1.0 if size == "l" else 0.8), mid)
	for _f: int in range(6):
		await process_frame
	root.get_texture().get_image().save_jpg(out, 0.9)
	quit()
