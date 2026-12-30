extends "res://tests/visual/ui_walk.gd"

# 섞인 노선의 메뉴와 차고의 '모두 바꾸기'


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(40):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 9000000
	eng.state["era"] = 2
	var p: Dictionary = AiSystem.rank_pairs(eng, "player", "rail")[0]
	eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"], "spec_id": "rail_steam_1"})
	var rid: String = eng.state["routes"][-1]["id"]
	var specs: Array = GameData.get_available_vehicles("rail", 2)
	eng.dispatch({"type": "BUY_VEHICLE", "route_id": rid, "spec_id": specs[-1]["id"]})
	main.hud.story.visible = false
	main.hud.open_line = rid
	main.hud.toggle_panel("company")
	main.hud.toggle_panel("lines")
	for _i: int in range(40):
		await process_frame
	await _shot("0_line")
	main.hud.open_garage({"mode": "rail", "spec_id": specs[-1]["id"], "cars": 0, "route_id": rid})
	for _i: int in range(40):
		await process_frame
	await _shot("1_garage")
	quit()
