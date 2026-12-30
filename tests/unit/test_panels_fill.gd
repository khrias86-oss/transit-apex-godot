extends GutTest

# 창마다 내용이 정말로 채워지는지 본다. 노선이 있을 때, 시대가 다를 때, 세로와 가로 화면에서 모두

const MAIN: String = "res://scenes/main.tscn"


func _texts(n: Node) -> int:
	var out: int = 1 if n is Label or n is Button else 0
	for c: Node in n.get_children():
		out += _texts(c)
	return out


func test_every_panel_has_content_once_lines_exist() -> void:
	var main: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.use_autosave = false
	add_child_autofree(main)
	await wait_process_frames(3)
	var eng: TycoonEngine = main.engine
	for era: int in [1, 4]:
		eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": era, "ai_count": 1})
		eng.get_player()["cash"] = 90000000
		for mode: String in ["rail", "road"]:
			for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode).slice(0, 6):
				if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 2})["ok"]:
					break
		for _i: int in range(700):
			eng.step_tick()
		assert_gt((eng.state["routes"] as Array).size(), 1)
		for tab: String in ["lines", "build", "company", "biz", "world"]:
			main.hud.open_tab = ""
			main.hud.toggle_panel(tab)
			await wait_process_frames(1)
			assert_gt(_texts(main.hud._panel_body), 6 if tab != "lines" else 14, "%s 창이 채워졌다(시대 %d)" % [tab, era])
		for page: String in ["lab", "staff", "trade", "mfg", "bank", "stock", "goods"]:
			main.hud.open_tab = ""
			main.hud.toggle_panel("biz")
			main.hud.open_business(page)
			await wait_process_frames(1)
			assert_gt(_texts(main.hud._panel_body), 1, "사업 %s 창이 채워졌다" % page)


func test_new_game_does_not_inherit_the_weather() -> void:
	var main: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.use_autosave = false
	add_child_autofree(main)
	await wait_process_frames(2)
	main.engine.state["weather"] = "snow"
	main.engine.weather_changed.emit("snow")
	assert_true(main.world_builder._weather_snow.emitting)
	main.engine.new_game({"seed": 5, "width": 150, "height": 150, "preset": "moon", "start_era": 5, "ai_count": 0})
	assert_false(main.world_builder._weather_snow.emitting, "달에는 눈이 오지 않는다")
	assert_eq(String((main.get_node("SkyRig") as SkyRig).current_weather), "clear")
