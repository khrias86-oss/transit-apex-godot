extends SceneTree

# 임무 지도에서 이동 수단별로 가장 좋은 노선의 견적과 실제 성적을 견줘 본다


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			for id: String in a.trim_prefix("--only=").split(","):
				_probe(Campaign.find(id))
	quit()


func _probe(m: Dictionary) -> void:
	var which: Array = ["rail", "road", "truck", "sea", "air", "hyperloop"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--modes="):
			which = Array(a.trim_prefix("--modes=").split(","))
	for pick: String in which:
		var mode: String = "road" if pick == "truck" else pick
		var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 150, "height": 150, "ai_count": 0}, true))
		var me: Dictionary = eng.get_player()
		me["cash"] = 90000000
		if GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng)).is_empty():
			continue
		var pairs: Array = AiSystem.rank_pairs(eng, "player", mode)
		if pick == "truck":
			pairs = pairs.filter(func(p: Dictionary) -> bool: return eng.tile_at(p["a"])["town_id"] == "" or eng.tile_at(p["b"])["town_id"] == "")
		if pick == "road":
			for t: Dictionary in eng.state["towns"].slice(0, 2):
				pairs.push_front({"a": Vector2i(t["x"], t["y"]) + Vector2i(-2, 0), "b": Vector2i(t["x"], t["y"]) + Vector2i(2, 0)})
		var built: Array = []
		var fails: Dictionary = {}
		for p: Dictionary in pairs.slice(0, 24):
			var o: Dictionary = {"mode": mode, "from": p["a"], "to": p["b"]}
			var q: Dictionary = LinePlanner.quote(eng, "player", o)
			if not q["valid"]:
				fails[q["code"]] = int(fails.get(q["code"], 0)) + 1
				continue
			if built.size() < 4:
				o["type"] = "BUILD_LINE"
				var res: Dictionary = eng.dispatch(o)
				if res["ok"]:
					built.append([res["route_id"], q, Vector2(p["a"]).distance_to(Vector2(p["b"]))])
		var sums: Dictionary = {}
		for month: int in range(14):
			for _t: int in range(300):
				eng.step_tick()
			for b: Array in built:
				var r: Dictionary = eng._find_route(b[0])
				if month >= 4:
					sums[b[0]] = int(sums.get(b[0], 0)) + int(r["last_rev"]) - int(r["last_cost"])
		print("SIM %s %s 후보 %d 실패 %s" % [m["id"], pick, pairs.size(), fails])
		for b: Array in built:
			var r: Dictionary = eng._find_route(b[0])
			var q: Dictionary = b[1]
			print("SIM   거리 %.0f %s×%d 비용 %s | 견적 월 %s 회수 %.0f | 실제 월 %s | 화물 %s 대기 %d %d" % [b[2], q["spec_id"], int(q["count"]), Msg.money(int(q["total_cost"])), Msg.money(int(q["net"])), float(q["payback"]), "%s 회수 %.0f" % [Msg.money(int(sums[b[0]]) / 10), float(q["total_cost"]) * 10.0 / maxf(1.0, float(sums[b[0]]))], str((q.get("flows", []) as Array).map(func(f: Dictionary) -> String: return "%s:%.1f" % [f["cargo"], float(f.get("daily", f.get("per_day", 0.0)))])).left(80), int(r["last_waits"]), int(r.get("last_plat_waits", 0))])
