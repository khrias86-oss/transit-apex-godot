extends GutTest

# 자료실: 모든 장이 그려지고, 기록은 달마다 쌓이며, 산업 사슬은 원료에서 시작해 값이 오른다


func _eng() -> TycoonEngine:
	var eng := TycoonEngine.new()
	eng.new_game({"seed": 5, "width": 150, "height": 150, "ai_count": 2})
	return eng


func test_every_page_draws() -> void:
	var hud := HudController.new()
	add_child_autofree(hud)
	var eng: TycoonEngine = _eng()
	hud.bind_engine(eng)
	for _i: int in range(620):
		eng.step_tick()
	hud.toggle_panel("world")
	hud.pick_page("world_page", "info")
	for p: Array in InfoPanel.PAGES:
		hud.pick_page("info_page", p[0])
		await wait_process_frames(2)
		assert_gt(hud._panel_body.get_child_count(), 2, p[0])
		assert_true(hud._panel_back.visible, p[0])


func test_records_grow_monthly() -> void:
	var eng: TycoonEngine = _eng()
	for _i: int in range(910):
		eng.step_tick()
	var d: Dictionary = Ext.data(eng, "annals")
	assert_eq((d["fare"]["coal"] as Array).size(), 3)
	assert_eq((d["firms"]["player"]["worth"] as Array).size(), 3)
	assert_eq(Ext.MODULES["annals"].story(eng, "player")[0]["code"], "ANN_START")


func test_chain_starts_raw_and_gains_value() -> void:
	var eng: TycoonEngine = _eng()
	var c: Array = InfoPanel.chain(eng, "coal_mine")
	assert_eq(c[0], "coal_mine")
	assert_eq(c.size() % 2, 0)
	assert_gt(Fare.unit_price(c[-1]), Fare.unit_price(c[1]))
