extends GutTest

# 노선 만들기에서 철도 말고 다른 이동 수단도 고를 수 있어야 한다 (G12)

var main: Node


func before_each() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.use_autosave = false
	add_child_autofree(main)


func _button(mode: String) -> Button:
	return main.hud.find_child("Mode_" + mode, true, false) as Button


func test_new_line_offers_every_mode_that_has_a_vehicle_in_this_era() -> void:
	main._start_tool("line")
	for m: String in ["rail", "road", "sea"]:
		assert_not_null(_button(m), m)
	assert_null(_button("hyperloop"), "아직 차량이 없는 이동 수단은 숨긴다")


func test_picking_road_builds_a_road_line() -> void:
	var towns: Array = main.engine.state["towns"]
	var a: Dictionary = towns[0]
	var b: Dictionary = {}
	for t: Dictionary in towns.slice(1):
		var q: Dictionary = LinePlanner.quote(main.engine, "player", {"mode": "road", "from": Vector2i(a["x"], a["y"]), "to": Vector2i(t["x"], t["y"])})
		if q["valid"] and int(q["total_cost"]) <= int(main.engine.get_player()["cash"]):
			b = t
			break
	assert_false(b.is_empty(), "살 수 있는 도로 노선이 하나는 있다")
	main._start_tool("line")
	main._pick_point(Vector2i(a["x"], a["y"]))
	_button("road").pressed.emit()
	assert_eq(main._from, Vector2i(a["x"], a["y"]), "이미 찍은 출발지는 남는다")
	main._pick_point(Vector2i(b["x"], b["y"]))
	assert_eq(String(main._quote["mode"]), "road")
	main._confirm_plan()
	var mine: Array = main.engine.state["routes"].filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	assert_eq(mine.size(), 1)
	assert_eq(String(mine[0]["mode"]), "road")
	assert_gt(main.engine.state["vehicles"].filter(func(v: Dictionary) -> bool: return v["route_id"] == mine[0]["id"]).size(), 0)


func test_mode_row_is_only_for_lines() -> void:
	main._start_tool("track:rail")
	assert_null(_button("road"))
