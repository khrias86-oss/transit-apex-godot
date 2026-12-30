extends "res://tests/visual/ui_walk.gd"

# 지도 이름표를 고르는 대로 바뀌는지


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(40):
		await process_frame
	main.hud.story.visible = false
	var i: Dictionary = main.engine.state["industries"].filter(func(x: Dictionary) -> bool: return x["kind"] in ["steel_mill", "goods_factory"])[0]
	for v: Array in [[3, 80.0], [2, 150.0], [0, 80.0]]:
		main.hud.set_option("tag_plant", v[0])
		main.camera_rig.focus_world_pos(main.world_builder.grid_to_world(i["x"], i["y"]), v[1])
		for _i: int in range(90):
			await process_frame
			main.hud.story.visible = false
		await _shot("%d_plant" % v[0])
	main.hud.open_title("settings")
	for _i: int in range(20):
		await process_frame
	await _shot("settings")
	quit()
