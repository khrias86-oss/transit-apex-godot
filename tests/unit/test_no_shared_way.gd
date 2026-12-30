extends GutTest

# 철길과 찻길은 건널목에서 만날 뿐, 같은 칸을 나란히 달리지 않는다

func _shared(eng: TycoonEngine) -> int:
	var bad: int = 0
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "" or t["road_owner"] == "" or t["station_id"] != "" or t["town_id"] != "":
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var p := Vector2i(int(t["x"]) + d.x, int(t["y"]) + d.y)
			if p.x < 150 and p.y < 150:
				var q: Dictionary = eng.tile_at(p)
				if q["rail_owner"] != "" and q["road_owner"] != "" and q["station_id"] == "":
					bad += 1
	return bad


func test_rail_and_road_do_not_overlap() -> void:
	var total: int = 0
	for plan: Array in [[31, "delta", ["rail", "truck"]], [501, "balanced", ["road", "rail"]], [9, "mars", ["rail", "road"]]]:
		var eng := TycoonEngine.new()
		eng.new_game({"seed": plan[0], "preset": plan[1], "width": 150, "height": 150, "start_era": 4, "ai_count": 0})
		eng.get_player()["cash"] = 900000000
		for mode: String in plan[2]:
			var left: int = 5
			for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
				if left <= 0:
					break
				if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 1})["ok"]:
					left -= 1
		var n: int = _shared(eng)
		gut.p("%s 겹친 칸 %d" % [plan[1], n])
		total += n
	assert_lte(total, 2, "두 줄 도로를 가로지를 때를 빼면 겹치지 않는다")
