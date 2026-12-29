extends "res://tests/visual/ui_walk.gd"

# 터널, 고속도로, 고속선로, 다리


func _look(p: Vector3, yaw: float, pitch: float, dist: float) -> void:
	var rig: Node = main.camera_rig
	rig._target_goal = p; rig.target_pos = p; rig._target_dist = dist; rig.distance = dist; rig._target_pitch = pitch; rig.pitch = pitch; rig._target_yaw = yaw; rig.yaw = yaw
	for _i: int in range(40):
		await process_frame


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 47, "preset": "highland", "width": 150, "height": 150, "start_era": 3, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var towns: Array = eng.state["towns"]
	var pairs: Array = []
	for i: int in range(towns.size()):
		for j: int in range(i + 1, towns.size()):
			pairs.append([Vector2(towns[i]["x"], towns[i]["y"]).distance_to(Vector2(towns[j]["x"], towns[j]["y"])), i, j])
	pairs.sort()
	var n: int = 0
	for p: Array in pairs:
		var mode: String = ["rail", "road"][n % 2]
		var cmd: Dictionary = {"type": "BUILD_LINE", "mode": mode, "fast": true, "way": "direct", "from": Vector2i(towns[p[1]]["x"], towns[p[1]]["y"]), "to": Vector2i(towns[p[2]]["x"], towns[p[2]]["y"]), "count": 4}
		var q: Dictionary = LinePlanner.quote(eng, "player", cmd)
		var ok: Dictionary = eng.dispatch(cmd)
		print("LOG %s %s 다리%d 굴%d %s" % [mode, ok["ok"], (q["bridges"] as Array).size(), (q["tunnels"] as Array).size(), q.get("spec_id", q["code"])])
		if ok["ok"]:
			n += 1
		if n >= 6:
			break
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(260):
		eng.step_tick()
	for _i: int in range(20):
		await process_frame
	var done: Dictionary = {}
	for lot: Node in main.world_builder.way_view._root.get_children():
		var mm: MultiMesh = (lot as MultiMeshInstance3D).multimesh
		for id: String in ["tunnel_rail_2", "tunnel_highway", "bridge_rail_2", "bridge_highway", "highway_sign"]:
			if not done.has(id) and mm.mesh == ModelLib.mesh(id, 0):
				done[id] = true
				var t: Transform3D = mm.get_instance_transform(0)
				var at: Vector3 = lot.position + t.origin
				var f: Vector3 = -t.basis.z.normalized()
				await _look(at, atan2(f.x, f.z) + 0.55, 0.42, 26.0)
				await _shot(id)
				RenderingServer.render_loop_enabled = false
	var far: Dictionary = towns[pairs[0][1]]
	await _look(main.world_builder.grid_to_world(far["x"], far["y"]), 0.7, 0.6, 110.0)
	await _shot("far")
	quit()
