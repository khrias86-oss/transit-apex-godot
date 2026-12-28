class_name AiSystem
extends RefCounted

# AI 경쟁사 판단. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func run_ai_competitors(eng: TycoonEngine) -> void:
	for comp in eng.state["companies"]:
		if comp["is_human"] or not comp["active"]: continue
		var interval: int = 80 if comp["difficulty"] == "cutthroat" else (115 if comp["difficulty"] == "aggressive" else (175 if comp["difficulty"] == "balanced" else 270))
		if int(eng.state["tick"]) % interval != 0: continue
		if not comp["is_public"] and FinanceSystem.get_valuation(eng, comp) >= 1250000:
			eng.dispatch({"type": "LAUNCH_IPO", "company_id": comp["id"], "float_pct": 35})
			continue

		# Persona-driven factory investment
		if comp["persona"] == "apex_financier" and int(comp["cash"]) >= 320000 and eng.rng.randf() < 0.35 and eng.state["industries"].size() > 0:
			var pick_ind: Dictionary = eng.state["industries"][eng.rng.randi_range(0, eng.state["industries"].size() - 1)]
			eng.dispatch({"type": "INVEST_INDUSTRY", "company_id": comp["id"], "industry_id": pick_ind["id"], "step": 25})
			continue

		var my_routes: int = eng.state["routes"].filter(func(r): return r["owner_id"] == comp["id"]).size()
		# Era 2+ Aero Logistics AI launches intercontinental jet routes!
		if comp["persona"] == "aero_logistics" and int(eng.state["era"]) >= 2 and my_routes < 4 and int(comp["cash"]) >= 780000 and eng.state["towns"].size() >= 2:
			var t_a: Dictionary = eng.state["towns"][eng.rng.randi_range(0, eng.state["towns"].size() - 1)]
			var t_b: Dictionary = eng.state["towns"][eng.rng.randi_range(0, eng.state["towns"].size() - 1)]
			if t_a["id"] != t_b["id"]:
				var a1: Vector2i = eng._find_free_adj(Vector2i(t_a["x"], t_a["y"]))
				var a2: Vector2i = eng._find_free_adj(Vector2i(t_b["x"], t_b["y"]))
				if a1.x >= 0 and a2.x >= 0:
					var ra1: Dictionary = eng.dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "airport", "x": a1.x, "y": a1.y})
					var ra2: Dictionary = eng.dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "airport", "x": a2.x, "y": a2.y})
					if ra1["ok"] and ra2["ok"]:
						var air_specs := GameData.get_available_vehicles("air", int(eng.state["era"]))
						if air_specs.size() > 0:
							eng.dispatch({"type": "CREATE_ROUTE", "company_id": comp["id"], "mode": "air", "station_ids": [ra1["station_id"], ra2["station_id"]], "spec_id": air_specs[0]["id"]})
							continue

		if my_routes < 5 and int(comp["cash"]) >= 240000 and eng.state["towns"].size() >= 2:
			var t_a: Dictionary = eng.state["towns"][eng.rng.randi_range(0, eng.state["towns"].size() - 1)]
			var t_b: Dictionary = eng.state["towns"][eng.rng.randi_range(0, eng.state["towns"].size() - 1)]
			if t_a["id"] == t_b["id"]: continue
			var s_a: Vector2i = eng._find_free_adj(Vector2i(t_a["x"], t_a["y"]))
			var s_b: Vector2i = eng._find_free_adj(Vector2i(t_b["x"], t_b["y"]))
			if s_a.x >= 0 and s_b.x >= 0:
				var prev: Dictionary = eng.preview_path("rail", s_a, s_b, comp["id"])
				if prev["valid"] and int(comp["cash"]) >= int(prev["cost"]) + 180000:
					var r1: Dictionary = eng.dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_a.x, "y": s_a.y})
					var r2: Dictionary = eng.dispatch({"type": "BUILD_STATION", "company_id": comp["id"], "kind": "rail", "x": s_b.x, "y": s_b.y})
					if r1["ok"] and r2["ok"]:
						eng.dispatch({"type": "BUILD_PATH", "company_id": comp["id"], "mode": "rail", "from": s_a, "to": s_b})
						var specs := GameData.get_available_vehicles("rail", int(eng.state["era"]))
						if specs.size() > 0:
							eng.dispatch({"type": "CREATE_ROUTE", "company_id": comp["id"], "mode": "rail", "station_ids": [r1["station_id"], r2["station_id"]], "spec_id": specs[specs.size() - 1]["id"]})
