extends SceneTree

# 임무 지도에 목표에 필요한 산업이 있는지, 서로 얼마나 떨어져 있는지 본다


func _initialize() -> void:
	var ids: PackedStringArray = OS.get_cmdline_user_args()[0].trim_prefix("--only=").split(",")
	for id: String in ids:
		var m: Dictionary = Campaign.find(id)
		var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 150, "height": 150}))
		for g: Array in m["goals"]:
			if g[0] != "cargo":
				continue
			var line: Array = []
			for i: Dictionary in eng.state["industries"]:
				if not (i["produces"] as Array).has(g[2]):
					continue
				var best: float = 999.0
				for j: Dictionary in eng.state["industries"]:
					if (j["accepts"] as Array).has(g[2]):
						best = minf(best, Vector2(i["x"], i["y"]).distance_to(Vector2(j["x"], j["y"])))
				if GameData.accepted_by_towns(Lands.world(eng)).has(g[2]):
					for t: Dictionary in eng.state["towns"]:
						best = minf(best, Vector2(i["x"], i["y"]).distance_to(Vector2(t["x"], t["y"])))
				line.append(roundi(best))
			print("SIM %s %s 만드는 곳 → 가장 가까운 사는 곳: %s" % [id, g[2], line])
	quit()
