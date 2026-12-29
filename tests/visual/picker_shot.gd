extends "res://tests/visual/ui_walk.gd"

# 노선 만들기의 이동 수단 줄과 트럭 차고 화면


func _walk() -> void:
	for _i: int in range(40):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 5000000
	main._start_tool("line")
	main._set_line_mode("truck")
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "road"):
		var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "road", "from": p["a"], "to": p["b"], "only": "freight"})
		if q["valid"] and int(q["net"]) > 0:
			main._pick_point(p["a"])
			main._pick_point(p["b"])
			break
	for _i: int in range(20):
		await process_frame
	await _shot("plan")
	main.hud.open_garage({"mode": "road", "spec_id": "road_dump_1", "cars": 1})
	for _i: int in range(10):
		await process_frame
	await _shot("garage")
	quit()
