class_name OpsSystem
extends RefCounted

# 노선·차량·운행·정차 처리. 상태는 TycoonEngine이 갖고, 여기에는 규칙만 둔다.


static func cmd_create_route(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var mode: String = String(cmd["mode"])
	var st_ids: Array = cmd["station_ids"]
	if st_ids.size() < 2:
		return {"ok": false, "message": "Select at least 2 stations"}
	var st_a: Dictionary = eng._find_station(st_ids[0])
	var st_b: Dictionary = eng._find_station(st_ids[1])
	if st_a.is_empty() or st_b.is_empty():
		return {"ok": false, "message": "Stations not found"}

	var path: Array[Vector2] = SmartPathfinder.find_operational_path(
		eng.state, mode, Vector2i(st_a["x"], st_a["y"]), Vector2i(st_b["x"], st_b["y"]), comp["id"]
	)
	if path.size() < 2:
		return {"ok": false, "message": "Stations are not connected by %s yet!" % mode}

	var rid: String = "rt_%d" % eng._next_id()
	var route: Dictionary = {
		"id": rid,
		"name": "%s ↔ %s" % [st_a["name"], st_b["name"]],
		"owner_id": comp["id"],
		"mode": mode,
		"station_ids": [st_a["id"], st_b["id"]],
		"path": path,
		"total_profit": 0
	}
	eng.state["routes"].append(route)
	eng.mark_index_dirty()
	eng.notify_infra_changed(comp["id"])

	var spec_id: String = String(cmd.get("spec_id", ""))
	if spec_id != "":
		var vres: Dictionary = cmd_buy_vehicle(eng, comp, rid, spec_id)
		return {"ok": true, "message": "Route & vehicle launched!" if vres["ok"] else vres["message"], "route_id": rid}
	return {"ok": true, "message": "Route created!", "route_id": rid}


static func cmd_buy_vehicle(eng: TycoonEngine, comp: Dictionary, route_id: String, spec_id: String) -> Dictionary:
	var route: Dictionary = eng._find_route(route_id)
	if route.is_empty() or route["owner_id"] != comp["id"]:
		return {"ok": false, "message": "Route not found"}
	var spec: Dictionary = GameData.get_vehicle_spec(spec_id)
	if int(comp["cash"]) < int(spec["cost"]):
		return {"ok": false, "message": "Insufficient funds ($%dK)" % (int(spec["cost"]) / 1000)}

	var start_pt: Vector2 = route["path"][0]
	var vid: String = "veh_%d" % eng._next_id()
	eng.state["vehicles"].append({
		"id": vid,
		"spec_id": spec_id,
		"name": "%s #%d" % [spec["name"], eng.state["vehicles"].size() + 1],
		"owner_id": comp["id"],
		"mode": spec["mode"],
		"route_id": route_id,
		"x": start_pt.x, "y": start_pt.y,
		"path_index": 0, "direction": 1,
		"state": "loading", "timer": 10,
		"cargo": "", "qty": 0,
		"capacity": int(spec["cap"]),
		"speed": float(spec["speed"]),
		"run_cost": int(spec["run"]),
		"trip_start": int(eng.state["tick"]),
		"origin_ind": "",
		"total_profit": 0
	})
	comp["cash"] -= int(spec["cost"])
	comp["monthly_exp"] += int(spec["cost"])
	return {"ok": true, "message": "Deployed %s!" % spec["name"], "vehicle_id": vid}


static func cmd_sell_vehicle(eng: TycoonEngine, comp: Dictionary, vehicle_id: String) -> Dictionary:
	for i in range(eng.state["vehicles"].size()):
		var v: Dictionary = eng.state["vehicles"][i]
		if v["id"] == vehicle_id and v["owner_id"] == comp["id"]:
			var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
			var refund: int = int(float(spec["cost"]) * 0.65)
			comp["cash"] += refund
			eng.state["vehicles"].remove_at(i)
			if comp["is_human"]:
				eng.sfx_requested.emit("cash")
			return {"ok": true, "message": "Sold %s (+$%dK)" % [v["name"], refund / 1000]}
	return {"ok": false, "message": "Vehicle not found"}


static func update_vehicles(eng: TycoonEngine, dt: float) -> void:
	var w_mult: float = 0.72 if eng.state["weather"] == "storm" else (0.85 if eng.state["weather"] == "snow" else (0.92 if eng.state["weather"] == "rain" else 1.0))
	for v in eng.state["vehicles"]:
		var route: Dictionary = eng._find_route(v["route_id"])
		if route.is_empty() or route["path"].size() < 2:
			continue
		if v["state"] == "loading":
			v["timer"] = int(v["timer"]) - 1
			if int(v["timer"]) <= 0:
				process_stop(eng, v, route)
				v["state"] = "moving"
			continue

		# Realistic station acceleration & braking inertia S-curve
		var total_pts: int = maxi(1, route["path"].size() - 1)
		var near_end: float = float(mini(int(v["path_index"]), total_pts - int(v["path_index"])))
		var accel_zone: float = 2.4 if v["mode"] == "rail" else 1.6
		var inertia: float = 1.0
		if near_end < accel_zone:
			var r: float = clampf(near_end / accel_zone, 0.25, 1.0)
			inertia = 0.28 + 0.72 * (r * r * (3.0 - 2.0 * r))

		var spd: float = float(v["speed"]) * inertia * (1.0 if v["mode"] == "hyperloop" else w_mult)
		var step: float = spd * dt
		var next_idx: int = int(v["path_index"]) + int(v["direction"])
		if next_idx < 0 or next_idx >= route["path"].size():
			v["direction"] = -int(v["direction"])
			v["state"] = "loading"
			v["timer"] = 8
			continue

		var target: Vector2 = route["path"][next_idx]
		var cur := Vector2(float(v["x"]), float(v["y"]))
		var dist: float = cur.distance_to(target)
		if dist <= step:
			v["x"] = target.x
			v["y"] = target.y
			v["path_index"] = next_idx
			if next_idx == 0 or next_idx == route["path"].size() - 1:
				v["direction"] = 1 if next_idx == 0 else -1
				v["state"] = "loading"
				v["timer"] = 8
		else:
			var next_pos: Vector2 = cur.move_toward(target, step)
			v["x"] = next_pos.x
			v["y"] = next_pos.y


static func process_stop(eng: TycoonEngine, v: Dictionary, route: Dictionary) -> void:
	var st: Dictionary = {}
	for s in eng.state["stations"]:
		if s["owner_id"] == v["owner_id"] and Vector2(s["x"], s["y"]).distance_to(Vector2(v["x"], v["y"])) <= 1.2:
			st = s
			break
	if st.is_empty(): return
	var comp: Dictionary = eng.get_company(v["owner_id"])
	if comp.is_empty(): return

	# 1. Unload, Feed Supply-Chain Buffers, Apply Vertical Integration & Subsidies!
	if v["cargo"] != "" and int(v["qty"]) > 0 and st["accepts"].has(v["cargo"]):
		var cargo_id: String = v["cargo"]
		var qty: int = int(v["qty"])
		var cdef: Dictionary = GameData.CARGOS[cargo_id]
		var m_mult: float = float(eng.state["market_mult"].get(cargo_id, 1.0))
		var e_mult: float = 1.20 if eng.state["economy_phase"] == "boom" else (0.84 if eng.state["economy_phase"] == "recession" else (0.94 if eng.state["economy_phase"] == "tightening" else 1.0))
		var dist: float = maxf(4.0, float(route["path"].size()))
		var dist_f: float = pow(dist / 6.0, 1.12)
		var carbon_f: float = (1.0 - float(cdef["carbon"]) * 0.9) if (int(eng.state["era"]) >= 4 and float(cdef["carbon"]) > 0.0) else 1.0

		# Feed nearby accepting industry's input buffer + calculate vertical integration synergy
		var vi_bonus: float = 1.0
		var sp := Vector2(st["x"], st["y"])
		for ind in eng.state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(sp) <= float(st["radius"]) + 0.6:
				if ind["accepts"].has(cargo_id):
					ind["input_buffer"][cargo_id] = minf(300.0, float(ind["input_buffer"].get(cargo_id, 0.0)) + float(qty))
					var own_pct: int = int(ind["owner_shares"].get(comp["id"], 0))
					if own_pct > 0:
						vi_bonus = maxf(vi_bonus, 1.0 + 0.35 * (float(own_pct) / 100.0))

		if v.get("origin_ind", "") != "":
			var oind: Dictionary = eng._find_industry(v["origin_ind"])
			if not oind.is_empty():
				var o_pct: int = int(oind["owner_shares"].get(comp["id"], 0))
				if o_pct > 0:
					vi_bonus = maxf(vi_bonus, 1.0 + 0.35 * (float(o_pct) / 100.0))

		# Check active timed Subsidy Contracts (2x bonus!)
		var sub_mult: float = 1.0
		for sub in eng.state["subsidies"]:
			if sub["cargo"] == cargo_id and (sub["awarded_to"] == "" or sub["awarded_to"] == comp["id"]):
				sub["awarded_to"] = comp["id"]
				sub_mult = 1.85
				break

		var rev: int = int(float(qty) * float(cdef["price"]) * m_mult * e_mult * dist_f * carbon_f * vi_bonus * sub_mult)
		comp["cash"] += rev
		comp["monthly_rev"] += rev
		comp["lifetime_delivered"] += qty
		route["total_profit"] += rev
		v["total_profit"] += rev
		st["rating"] = mini(100, int(st["rating"]) + 1)

		if comp["is_human"]:
			var tag: String = "+$%.1fK" % (float(rev) / 1000.0)
			if sub_mult > 1.0:
				tag += " ★SUBSIDY"
			elif vi_bonus > 1.05:
				tag += " ⚡VI"
			eng.revenue_popup.emit(Vector2(st["x"], st["y"]), tag, Color("#fbbf24") if sub_mult > 1.0 else Color("#34d399"))
			eng.sfx_requested.emit("cash")
		v["cargo"] = ""
		v["qty"] = 0
		v["origin_ind"] = ""

	# 2. Load cargo accepted at destination
	var other_id: String = route["station_ids"][1] if route["station_ids"][0] == st["id"] else route["station_ids"][0]
	var other: Dictionary = eng._find_station(other_id)
	if other.is_empty(): return
	var best_c: String = ""
	var best_q: float = 0.0
	for cid in st["waiting"].keys():
		var q: float = float(st["waiting"][cid])
		if q > best_q and other["accepts"].has(cid):
			best_q = q
			best_c = cid
	if best_c != "" and best_q >= 1.0:
		var take: int = mini(int(v["capacity"]), int(best_q))
		v["cargo"] = best_c
		v["qty"] = take
		st["waiting"][best_c] = maxf(0.0, best_q - float(take))
		v["trip_start"] = int(eng.state["tick"])
		# Record origin industry for vertical integration bonus
		v["origin_ind"] = ""
		var sp2 := Vector2(st["x"], st["y"])
		for ind in eng.state["industries"]:
			if Vector2(ind["x"], ind["y"]).distance_to(sp2) <= float(st["radius"]) + 0.6 and ind["produces"].has(best_c):
				v["origin_ind"] = ind["id"]
				break


static func cmd_complete_driving(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	var bonus: int = clampi(int(cmd.get("bonus_revenue", 0)), 0, 250000)
	comp["cash"] += bonus
	comp["monthly_rev"] += bonus
	for st in eng.state["stations"]:
		if st["owner_id"] == comp["id"]:
			st["rating"] = mini(100, int(st["rating"]) + clampi(int(cmd.get("rating_boost", 0)), 0, 12))
	return {"ok": true, "message": String(cmd.get("summary", "Cab drive complete! +$%dK" % (bonus / 1000)))}
