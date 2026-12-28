extends SceneTree

# 밸런스 시뮬레이터: 같은 지도에서 전략별로 따로 경영해 보고, 누가 가장 많이 남기는지 센다.
# 실행: godot --headless --path . -s tests/sim/balance_sim.gd -- --seeds=200 --years=6 --era=1 --out=user://balance.csv [--from=0]

const STRATEGIES: Array = ["passenger", "freight", "leverage", "wide", "express", "trucks"]


func _initialize() -> void:
	var opt: Dictionary = {"seeds": "20", "years": "6", "era": "1", "out": "", "from": "0"}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var wins: Dictionary = {}
	var sums: Dictionary = {}
	var broke: Dictionary = {}
	for s: String in STRATEGIES:
		wins[s] = 0
		sums[s] = []
		broke[s] = 0
	var rows: PackedStringArray = ["seed,strategy,worth,lines,vehicles,delivered,first_payback,bankrupt"]
	var n: int = int(opt["seeds"])
	for i: int in range(int(opt["from"]), int(opt["from"]) + n):
		var best: String = ""
		var best_worth: int = -9000000000000
		for s: String in STRATEGIES:
			var r: Dictionary = play(7000 + i, int(opt["era"]), int(opt["years"]), s)
			rows.append("%d,%s,%d,%d,%d,%d,%.1f,%s" % [7000 + i, s, r["worth"], r["lines"], r["vehicles"], r["delivered"], r["payback"], r["bankrupt"]])
			sums[s].append(r["worth"])
			if r["bankrupt"]:
				broke[s] += 1
			if int(r["worth"]) > best_worth:
				best_worth = r["worth"]
				best = s
		wins[best] += 1
	print("시대 %s, %s년, 지도 %d개" % [opt["era"], opt["years"], n])
	for s: String in STRATEGIES:
		var v: Array = sums[s]
		v.sort()
		var rate: float = 100.0 * float(wins[s]) / float(n)
		print("  %-10s 승률 %5.1f%%  순자산 중앙값 %9s  하위10%% %9s  상위10%% %9s  파산 %d%s" % [s, rate, Msg.money(v[v.size() / 2]), Msg.money(v[v.size() / 10]), Msg.money(v[v.size() * 9 / 10]), broke[s], "  ← 60%% 초과" if rate > 60.0 else ""])
	if opt["out"] != "":
		var f: FileAccess = FileAccess.open(opt["out"], FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
	quit()


func play(sd: int, era: int, years: int, strategy: String) -> Dictionary:
	var eng := TycoonEngine.new({"seed": sd, "start_era": era, "ai_count": 0})
	var me: Dictionary = eng.get_player()
	var start: int = eng.get_valuation(me)
	var spent: int = 0
	var payback: float = -1.0
	for m: int in range(years * 12):
		_think(eng, me, strategy)
		if m == 0:
			spent = int(me["monthly_exp"])
		for _t: int in range(300):
			eng.step_tick()
		if payback < 0.0 and spent > 0 and int(me["cash"]) - int(me["loan"]) >= start:
			payback = float(m + 1)
		if not (eng.state["game_over"] as Dictionary).is_empty():
			break
	return {
		"worth": eng.get_valuation(me), "lines": (eng.state["routes"] as Array).size(), "vehicles": (eng.state["vehicles"] as Array).size(),
		"delivered": int(me["lifetime_delivered"]), "payback": payback, "bankrupt": not (eng.state["game_over"] as Dictionary).is_empty()
	}


func _think(eng: TycoonEngine, me: Dictionary, strategy: String) -> void:
	AiSystem._repair(eng, me)
	AiSystem._manage_lines(eng, me)
	if not (eng.state["active_dilemma"] as Dictionary).is_empty():
		eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": eng.state["active_dilemma"]["choices"][1]["id"]})
	if strategy == "leverage":
		eng.dispatch({"type": "TAKE_LOAN", "amount": 1000000})
	var mode: String = "road" if strategy == "trucks" else "rail"
	var pairs: Array = AiSystem.rank_pairs(eng, "player", mode).filter(func(p: Dictionary) -> bool: return _fits(eng, p, strategy))
	for p: Dictionary in pairs.slice(0, 3):
		var opts: Dictionary = {"mode": mode, "from": p["a"], "to": p["b"], "double": strategy == "express"}
		if strategy == "wide":
			opts["count"] = 1
			opts["spec_id"] = "rail_steam_1"
		var q: Dictionary = LinePlanner.quote(eng, "player", opts)
		if not q["valid"] or float(q["payback"]) < 0.0 or float(q["payback"]) > 48.0 or int(q["total_cost"]) + 40000 > int(me["cash"]):
			continue
		opts["type"] = "BUILD_LINE"
		eng.dispatch(opts)
		return


func _fits(eng: TycoonEngine, p: Dictionary, strategy: String) -> bool:
	var town_a: bool = eng.tile_at(p["a"])["town_id"] != ""
	var town_b: bool = eng.tile_at(p["b"])["town_id"] != ""
	var dist: float = Vector2(p["a"]).distance_to(Vector2(p["b"]))
	match strategy:
		"passenger": return town_a and town_b
		"freight": return not (town_a and town_b)
		"express": return dist >= 11.0
		"wide": return dist <= 12.0
	return true
