extends SceneTree

# 임무에 맞는 지도 씨앗 찾기: 목표 화물을 만드는 곳이 둘 이상이고, 사는 곳과 원료가 알맞은 거리에 있는가


func _near(eng: TycoonEngine, at: Vector2, key: String, cargo: String) -> float:
	var best: float = 999.0
	for j: Dictionary in eng.state["industries"]:
		var d: float = at.distance_to(Vector2(j["x"], j["y"]))
		if d > 1.0 and (j[key] as Array).has(cargo):
			best = minf(best, d)
	if key == "accepts" and GameData.accepted_by_towns(Lands.world(eng)).has(cargo):
		for t: Dictionary in eng.state["towns"]:
			best = minf(best, at.distance_to(Vector2(t["x"], t["y"])))
	return best


func _initialize() -> void:
	for id: String in OS.get_cmdline_user_args()[0].trim_prefix("--only=").split(","):
		var m: Dictionary = Campaign.find(id)
		var found: Array = []
		for sd: int in range(int(m["seed"]), int(m["seed"]) + 60):
			var c: Dictionary = Campaign.config_of(m).merged({"width": 150, "height": 150, "seed": sd}, true)
			var eng := TycoonEngine.new(c)
			var score: float = 0.0
			for g: Array in m["goals"]:
				if g[0] != "cargo":
					continue
				var ok: Array = []
				for i: Dictionary in eng.state["industries"]:
					if not (i["produces"] as Array).has(g[2]):
						continue
					var at := Vector2(i["x"], i["y"])
					var sell: float = _near(eng, at, "accepts", g[2])
					var feed: float = 0.0
					if not (i["accepts"] as Array).is_empty():
						feed = 999.0
						for c2: String in i["accepts"]:
							feed = minf(feed, _near(eng, at, "produces", c2))
					if sell >= 9.0 and sell <= 34.0 and feed <= 34.0:
						ok.append(sell + feed)
				ok.sort()
				score += (float(ok[0]) + float(ok[1])) if ok.size() >= 2 else 500.0
			found.append([score, sd])
		found.sort()
		print("SIM %s %s" % [id, found.slice(0, 5)])
	quit()
