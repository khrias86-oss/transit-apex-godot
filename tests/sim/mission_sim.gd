extends SceneTree

# 임무 시뮬레이터: 목표를 보고 움직이는 자동 경영자가 캠페인을 실제로 끝낼 수 있는지, 몇 달 걸리는지 잰다.
# 사람보다 단순하게 두지만 목표에 맞는 길을 고른다. 여기서 못 끝내면 목표나 지도가 잘못된 것으로 본다.
# 실행: godot --headless --path . -s tests/sim/mission_sim.gd -- --only=m01,m02 [--limit=1.6]

var _tried: Dictionary = {}


func _initialize() -> void:
	var only: PackedStringArray = []
	var limit: float = 1.6
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--limit="):
			limit = float(a.trim_prefix("--limit="))
		elif a.begins_with("--chain="):
			_chain(a.trim_prefix("--chain=").split(","))
			quit()
			return
	for id: String in only:
		if Trials.number(id) > 0:
			_play(Campaign.find(id), limit)
	for m: Dictionary in Campaign.MISSIONS + SideStories.MISSIONS:
		if only.is_empty() or only.has(m["id"]):
			_play(m, limit)
	quit()


func _play(m: Dictionary, limit: float) -> void:
	var t0: int = Time.get_ticks_msec()
	_tried.clear()
	var eng := TycoonEngine.new(Campaign.config_of(m).merged({"width": 150, "height": 150}))
	var me: Dictionary = eng.get_player()
	var side: int = 0
	var core: int = 0
	var low: int = int(me["cash"])
	var log: Dictionary = {}
	for month: int in range(int(float(m["silver"]) * limit)):
		_think(eng, me, m)
		for _t: int in range(300):
			eng.step_tick()
		low = mini(low, int(me["cash"]))
		side += int(me["report"].get("side", 0))
		core += int(me["report"].get("net", 0))
		for i: int in range((m["goals"] as Array).size()):
			if (eng.state["mission"]["done"] as Array).has(i) and not log.has(i):
				log[i] = month + 1
		if eng.state["mission"]["medal"] != "" or not (eng.state["game_over"] as Dictionary).is_empty():
			break
	var parts: Array = []
	for i: int in range((m["goals"] as Array).size()):
		var g: Dictionary = MissionSystem.goal_state(eng, m, i)
		parts.append("%s%s %d/%d%s" % [g["kind"], ":" + g["arg"] if g["arg"] != "" else "", int(g["now"]), int(g["target"]), "@%d" % log[i] if log.has(i) else ""])
	var modes: Dictionary = {}
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == "player":
			modes[r["mode"]] = int(modes.get(r["mode"], 0)) + 1
	print("SIM %s %-7s %2d개월 (금 %d 은 %d) | %s | 노선 %s 순자산 %s 월 %s 최저현금 %s 부업비 %d%% %s %.0fs" % [m["id"], eng.state["mission"]["medal"], Ext.month_no(eng), int(m["gold"]), int(m["silver"]), ", ".join(parts), modes, Msg.money(eng.get_valuation(me)), Msg.money(int(me["report"].get("net", 0))), Msg.money(low), roundi(100.0 * float(side) / maxf(1.0, float(core))), "파산" if not (eng.state["game_over"] as Dictionary).is_empty() else "", (Time.get_ticks_msec() - t0) / 1000.0])


# 한 회사로 여러 편을 이어서 한다. 높인 과제를 끝낼 수 있는지 본다
func _chain(ids: PackedStringArray) -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find(ids[0])).merged({"width": 150, "height": 150}))
	for i: int in range(ids.size()):
		var how: String = "처음"
		if i > 0:
			var next: Dictionary = Campaign.find(ids[i])
			if Carry.can(eng, next):
				eng.dispatch({"type": "NEXT_MISSION", "mission": ids[i]})
				how = "이어서"
			else:
				eng = TycoonEngine.new(Campaign.config_of(next).merged({"width": 150, "height": 150}))
				how = "새 판"
		_tried.clear()
		var m: Dictionary = MissionSystem.current(eng)
		var t0: int = Time.get_ticks_msec()
		for _month: int in range(int(float(m["silver"]) * 1.6)):
			_think(eng, eng.get_player(), m)
			for _t: int in range(300):
				eng.step_tick()
			if eng.state["mission"]["medal"] != "" or not (eng.state["game_over"] as Dictionary).is_empty():
				break
		var parts: Array = range((m["goals"] as Array).size()).map(func(k: int) -> String:
			var g: Dictionary = MissionSystem.goal_state(eng, m, k)
			return "%s%s %d/%d" % [g["kind"], ":" + g["arg"] if g["arg"] != "" else "", int(g["now"]), int(g["target"])])
		print("SIM 잇기 %02d %s %s %s %d개월 (금 %d 은 %d) | %s | 순자산 %s %.0fs" % [i, ids[i], how, eng.state["mission"]["medal"], MissionSystem.months(eng), int(m["gold"]), int(m["silver"]), ", ".join(parts), Msg.money(eng.get_valuation(eng.get_player())), (Time.get_ticks_msec() - t0) / 1000.0])
		if eng.state["mission"]["medal"] == "":
			eng.state["mission"]["medal"] = "bronze"


func _left(eng: TycoonEngine, m: Dictionary) -> Array:
	var out: Array = []
	for i: int in range((m["goals"] as Array).size()):
		var g: Dictionary = MissionSystem.goal_state(eng, m, i)
		if not g["done"]:
			out.append(g)
	return out


func _think(eng: TycoonEngine, me: Dictionary, m: Dictionary) -> void:
	AiSystem._repair(eng, me)
	AiSystem._manage_lines(eng, me)
	if not (eng.state["active_dilemma"] as Dictionary).is_empty():
		eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": eng.state["active_dilemma"]["choices"][1]["id"]})
	# 처음 2년은 한도의 70%까지 빌려 키운다. 벌이가 안정되면 더 빌리지 않는다
	var room: int = int(float(FinanceSystem.loan_limit(eng, me)) * 0.7) - int(me["loan"])
	if Ext.month_no(eng) <= 24 and room > 50000 and int(me["cash"]) < 500000:
		eng.dispatch({"type": "TAKE_LOAN", "amount": room})
	for g: Dictionary in _left(eng, m):
		_aim(eng, me, g)
	for _k: int in range(3):
		if not _best_any(eng, me):
			break


func _aim(eng: TycoonEngine, me: Dictionary, g: Dictionary) -> void:
	match String(g["kind"]):
		"cargo": _cargo(eng, me, g["arg"], 0)
		"mode":
			if g["arg"] == "road":
				_city_bus(eng, me)
			_best_line(eng, me, g["arg"], {})
		"fleet":
			_city_bus(eng, me)
			_best_line(eng, me, "road", {})
		"double":
			for r: Dictionary in eng.state["routes"]:
				if r["owner_id"] == "player" and r["mode"] == "rail" and int(me["cash"]) > 400000:
					var ends: Array = (r["station_ids"] as Array).map(func(sid: String) -> Vector2i: return Vector2i(eng._find_station(sid)["x"], eng._find_station(sid)["y"]))
					if not _tried.has("dbl" + String(r["id"])):
						_tried["dbl" + String(r["id"])] = true
						eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": ends, "double": true})
						break
		"airports", "all_modes":
			for md: String in ["air", "sea", "road", "hyperloop"]:
				_best_line(eng, me, md, {})
		"trains", "hsr", "electric": _more_trains(eng, me, g["kind"])
		"towns", "city": _new_town(eng, me)
		"public": eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 30})
		"side": eng.dispatch({"type": "GOODS_TRADE", "cargo": Ext.MODULES["goods"].options(eng)[0], "lots": 1})
		"trade_done": _trade(eng, me)
		"tunnels": _tunnel(eng, me)
		"rnd":
			_buy_plant(eng, me)
			eng.dispatch({"type": "RND_AUTO", "on": true})
		"chain": _buy_plant(eng, me)
		"takeover":
			for c: Dictionary in eng.state["companies"]:
				if c["is_human"] or not c["active"]:
					continue
				if c["is_public"] and int(c["shareholders"].get("player", 0)) < Balance.TAKEOVER_STAKE:
					eng.dispatch({"type": "TRADE_STOCK", "target_id": c["id"], "delta_pct": 10})
				eng.dispatch({"type": "HOSTILE_TAKEOVER", "target_id": c["id"]})


func _open(eng: TycoonEngine, me: Dictionary, opts: Dictionary, slack: float = 60.0) -> bool:
	var key: String = "%s%s%s%d" % [opts["mode"], opts["from"], opts["to"], Ext.month_no(eng) / 6]
	if _tried.has(key):
		return false
	var q: Dictionary = LinePlanner.quote(eng, "player", opts)
	if not q["valid"] or float(q["payback"]) < 0.0 or float(q["payback"]) > slack:
		_tried[key] = true
		return false
	if int(q["total_cost"]) + 60000 > int(me["cash"]):
		return false
	var o: Dictionary = opts.duplicate()
	o.merge({"type": "BUILD_LINE", "spec_id": q["spec_id"], "count": q["count"]}, true)
	_tried[key] = true
	return eng.dispatch(o)["ok"]


func _best_line(eng: TycoonEngine, me: Dictionary, mode: String, extra: Dictionary) -> bool:
	if int(me["cash"]) < 150000:
		return false
	var mine: int = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player").size()
	if mine >= 24 and extra.is_empty() and mode == "rail":
		return false
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode).slice(0, 6):
		if _open(eng, me, {"mode": mode, "from": p["a"], "to": p["b"]}.merged(extra)):
			return true
	return false


# 모든 이동 수단을 통틀어 본전을 가장 빨리 뽑는 노선
func _best_any(eng: TycoonEngine, me: Dictionary) -> bool:
	var best: Dictionary = {}
	var pay: float = 40.0
	for mode: String in ["rail", "road", "sea", "air", "hyperloop"]:
		if GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng)).is_empty():
			continue
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode).slice(0, 4):
			var o: Dictionary = {"mode": mode, "from": p["a"], "to": p["b"]}
			if _tried.has("%s%s%s%d" % [mode, p["a"], p["b"], Ext.month_no(eng) / 6]):
				continue
			var q: Dictionary = LinePlanner.quote(eng, "player", o)
			if q["valid"] and float(q["payback"]) > 0.0 and float(q["payback"]) < pay and int(q["total_cost"]) + 60000 <= int(me["cash"]):
				pay = float(q["payback"])
				best = o
	return not best.is_empty() and _open(eng, me, best)


# 큰 도시 안을 가로지르는 버스 노선
func _city_bus(eng: TycoonEngine, me: Dictionary) -> void:
	var towns: Array = (eng.state["towns"] as Array).duplicate()
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))
	for t: Dictionary in towns.slice(0, 6):
		var c := Vector2i(t["x"], t["y"])
		for d: Vector2i in [Vector2i(2, 0), Vector2i(0, 2)]:
			if _open(eng, me, {"mode": "road", "from": c - d, "to": c + d}, 60.0):
				return


# 화물 하나를 나르려면: 만드는 곳을 찾고, 원료가 필요하면 그것부터 잇고, 받아 주는 곳까지 잇는다
func _cargo(eng: TycoonEngine, me: Dictionary, cargo: String, depth: int) -> void:
	if depth > 2:
		return
	var makers: Array = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return (i["produces"] as Array).has(cargo))
	var pairs: Array = []
	for i: Dictionary in makers:
		for j: Dictionary in eng.state["industries"]:
			if (j["accepts"] as Array).has(cargo):
				pairs.append([Vector2i(i["x"], i["y"]), Vector2i(j["x"], j["y"]), i])
		for t: Dictionary in eng.state["towns"]:
			if GameData.accepted_by_towns(Lands.world(eng)).has(cargo):
				pairs.append([Vector2i(i["x"], i["y"]), Vector2i(t["x"], t["y"]), i])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0]).distance_to(Vector2(a[1])) < Vector2(b[0]).distance_to(Vector2(b[1])))
	for p: Array in pairs.slice(0, 5):
		if Vector2(p[0]).distance_to(Vector2(p[1])) > 60.0:
			continue
		for need: String in p[2]["accepts"]:
			if not SupplySystem.is_supplied(p[2]):
				_feed(eng, me, p[2], need, depth + 1)
		if _open(eng, me, {"mode": "rail", "from": p[0], "to": p[1]}, 400.0) or _open(eng, me, {"mode": "road", "from": p[0], "to": p[1]}, 400.0):
			return


func _feed(eng: TycoonEngine, me: Dictionary, ind: Dictionary, cargo: String, depth: int) -> void:
	var makers: Array = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return (i["produces"] as Array).has(cargo))
	var at := Vector2(ind["x"], ind["y"])
	makers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a["x"], a["y"]).distance_to(at) < Vector2(b["x"], b["y"]).distance_to(at))
	if makers.is_empty():
		return
	var src: Dictionary = makers[0]
	if not (src["accepts"] as Array).is_empty() and depth < 3:
		for c: String in src["accepts"]:
			_feed(eng, me, src, c, depth + 1)
	if not _open(eng, me, {"mode": "rail", "from": Vector2i(src["x"], src["y"]), "to": Vector2i(at)}, 400.0):
		_open(eng, me, {"mode": "road", "from": Vector2i(src["x"], src["y"]), "to": Vector2i(at)}, 400.0)


func _more_trains(eng: TycoonEngine, me: Dictionary, kind: String) -> void:
	var specs: Array = GameData.get_available_vehicles("rail", int(eng.state["era"]), Lands.world(eng))
	var want: String = "rail_hsr_3" if kind == "hsr" else ("rail_electric_2" if kind == "electric" else "")
	_best_line(eng, me, "rail", {"spec_id": want} if want != "" else {})
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player" and r["mode"] == "rail" and int(r["last_rev"]) > int(r["last_cost"]) * 2)
	for r: Dictionary in lines:
		var fleet: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"])
		if not fleet.is_empty() and fleet.size() < 4 and int(me["cash"]) > 700000:
			eng.dispatch({"type": "BUY_VEHICLE", "route_id": r["id"], "spec_id": want if want != "" else fleet[0]["spec_id"]})
			return


func _new_town(eng: TycoonEngine, me: Dictionary) -> void:
	var on: Array = GoalSystem.connected_towns(eng, "player")
	var best: Array = []
	for t: Dictionary in eng.state["towns"]:
		if on.has(t):
			continue
		for o: Dictionary in eng.state["towns"]:
			if o != t:
				best.append([Vector2(t["x"], t["y"]).distance_to(Vector2(o["x"], o["y"])), Vector2i(o["x"], o["y"]), Vector2i(t["x"], t["y"])])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for p: Array in best.slice(0, 5):
		for md: String in ["rail", "sea", "air"]:
			if _open(eng, me, {"mode": md, "from": p[1], "to": p[2]}, 200.0):
				return


func _tunnel(eng: TycoonEngine, me: Dictionary) -> void:
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail").slice(0, 14):
		var o: Dictionary = {"mode": "rail", "from": p["a"], "to": p["b"], "way": "direct"}
		var q: Dictionary = LinePlanner.quote(eng, "player", o)
		if q["valid"] and (q["tunnels"] as Array).size() >= 2 and _open(eng, me, o, 200.0):
			return


func _trade(eng: TycoonEngine, me: Dictionary) -> void:
	var tr: GDScript = Ext.MODULES["trade"]
	var d: Dictionary = Ext.data(eng, "trade")
	if tr.gates(eng).is_empty():
		_best_line(eng, me, "sea", {})
		return
	for o: Dictionary in (d["offers"] as Array).duplicate():
		eng.dispatch({"type": "TRADE_SIGN", "offer": int(o["id"])})
	var gate: Dictionary = tr.gates(eng)[0]
	for o: Dictionary in d["active"]:
		var makers: Array = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return (i["produces"] as Array).has(o["cargo"]))
		makers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a["x"], a["y"]).distance_to(Vector2(gate["x"], gate["y"])) < Vector2(b["x"], b["y"]).distance_to(Vector2(gate["x"], gate["y"])))
		for i: Dictionary in makers.slice(0, 2):
			for need: String in i["accepts"]:
				if not SupplySystem.is_supplied(i):
					_feed(eng, me, i, need, 1)
			for md: String in ["rail", "road", "sea"]:
				if _open(eng, me, {"mode": md, "from": Vector2i(i["x"], i["y"]), "to": Vector2i(gate["x"], gate["y"])}, 400.0):
					break


func _buy_plant(eng: TycoonEngine, _me: Dictionary) -> void:
	for ind: Dictionary in eng.state["industries"]:
		if ind.get("fed_by", "") == "player" or not (ind["accepts"] as Array).is_empty():
			if int(ind["owner_shares"].get("player", 0)) < 50:
				eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind["id"], "step": 25})
				eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": ind["id"], "step": 25})
				return
