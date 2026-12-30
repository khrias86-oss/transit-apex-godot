extends "res://tests/visual/ui_walk.gd"

# 시작 화면, 임무, 대화, 사업, 차고 화면을 차례로 찍는다


func _walk() -> void:
	for _i: int in range(60):
		await process_frame
	var hud: HudController = main.hud
	Career.d["xp"] = 2600
	Career.d["medals"] = {"m01": "gold", "m02": "silver", "m03": "bronze"}
	hud.open_title("campaign")
	await _shot("a_campaign")
	for p: String in ["trials", "free", "career", "badges", "arcade", "settings"]:
		hud.title._go(p)
		await _shot("a_" + p)
	main._new_game(Campaign.config_of(Campaign.find("m01")))
	while main.hud.story.visible:
		main.hud.story.advance()
		await process_frame
	for _i: int in range(60):
		await process_frame
	await _shot("b_guide")
	main._new_game(Campaign.config_of(Campaign.find("m02")))
	for _i: int in range(80):
		await process_frame
	await _shot("b_talk")
	while hud.story.visible:
		hud.story.advance()
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 30000000
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	print("LOG line ", eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pairs[0]["a"], "to": pairs[0]["b"], "via": [], "double": false, "spec_id": "", "count": 2}))
	for _i: int in range(1500):
		eng.step_tick()
	main._observe()
	await _shot("c_mission")
	hud.toggle_panel("biz")
	await _shot("d_biz")
	for p: String in ["trade", "mfg", "bank", "stock", "goods"]:
		hud.open_business(p)
		await _shot("d_" + p)
	hud.toggle_panel("lines")
	await _shot("e_lines")
	hud.open_garage({"mode": "rail", "spec_id": "rail_steam_1", "cars": 4, "route_id": eng.state["routes"][0]["id"]})
	await _shot("e_garage")
	hud.show_vehicle(eng.state["vehicles"][0])
	await _shot("e_vehicle")
	hud._modal.visible = false
	hud.close_panel()
	hud.title._go("album")
	hud.open_title("album")
	await _shot("a_album")
	hud.title.close()
	hud.show_result({"id": "m02", "medal": "gold", "months": 12}, {"xp": 204, "level_up": 1})
	await _shot("f_result")
	quit()
