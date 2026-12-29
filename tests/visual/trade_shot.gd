extends "res://tests/visual/ui_walk.gd"

# 무역 계약 카드와, 거기서 바로 뜨는 항구행 노선 견적

func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 3, "ai_count": 0})
	eng.get_player()["cash"] = 90000000
	var t: Array = eng.state["towns"]
	eng.dispatch({"type": "BUILD_LINE", "mode": "air", "from": Vector2i(t[0]["x"], t[0]["y"]), "to": Vector2i(t[3]["x"], t[3]["y"])})
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(3000):
		eng.step_tick()
	for o: Dictionary in (Ext.data(eng, "trade")["offers"] as Array).duplicate():
		eng.dispatch({"type": "TRADE_SIGN", "offer": int(o["id"])})
	eng.state["speed"] = 0
	eng.state["active_dilemma"] = {}
	for _i: int in range(30):
		await process_frame
	main.hud.title.visible = false
	main.hud.story.visible = false
	main.hud.toggle_panel("biz")
	main.hud.open_business("trade")
	for _i: int in range(60):
		await process_frame
	await _shot("card")
	RenderingServer.render_loop_enabled = false
	var o: Dictionary = Ext.data(eng, "trade")["active"][0]
	var p: Array = Ext.MODULES["trade"].nearest_source(eng, o["cargo"])
	main.hud.link_requested.emit(Vector2i(p[0]["x"], p[0]["y"]), Vector2i(p[1]["x"], p[1]["y"]))
	for _i: int in range(90):
		await process_frame
	await _shot("plan")
	quit()
