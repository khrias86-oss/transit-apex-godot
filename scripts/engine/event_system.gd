class_name EventSystem
extends RefCounted

# 날씨와 폭풍 피해, 보조금, 경기, 결정 이벤트. 규칙은 모든 회사에 똑같이 적용한다.

const TICKS_PER_MONTH: int = TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH


# ===== 기간 효과 =====
static func add_modifier(eng: TycoonEngine, cid: String, kind: String, mult: float, months: int) -> void:
	eng.state["modifiers"].append({"cid": cid, "kind": kind, "mult": mult, "until": int(eng.state["tick"]) + months * TICKS_PER_MONTH})


static func modifier(eng: TycoonEngine, cid: String, kind: String) -> float:
	var m: float = Perks.mult(eng, cid, kind)
	for x: Dictionary in eng.state["modifiers"]:
		if x["cid"] == cid and x["kind"] == kind:
			m *= float(x["mult"])
	return m


# ===== 날마다: 날씨 =====
static func on_day(eng: TycoonEngine) -> void:
	var now: int = int(eng.state["tick"])
	if not (eng.state["modifiers"] as Array).is_empty():
		eng.state["modifiers"] = eng.state["modifiers"].filter(func(x: Dictionary) -> bool: return int(x["until"]) > now)
	# 달과 화성에는 비도 눈도 없다
	if now < int(eng.state["weather_until"]) or Lands.world(eng) == "space":
		return
	var roll: float = eng.rng.randf()
	var next: String = "clear"
	if int(eng.state["month"]) in [12, 1, 2] and roll < 0.30:
		next = "snow"
	elif roll < 0.18:
		next = "rain"
	elif roll < 0.25:
		next = "storm"
	eng.state["weather_until"] = now + eng.rng.randi_range(180, 420)
	if next == eng.state["weather"]:
		return
	eng.state["weather"] = next
	eng.weather_changed.emit(next)
	if next == "storm":
		apply_storm_damage(eng)


# 폭풍은 지도 위 모든 선로 가운데 무작위로 피해를 준다. 터널과 역은 안전하다.
static func apply_storm_damage(eng: TycoonEngine) -> void:
	var exposed: Array = []
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] != "" and t["station_id"] == "" and t["tunnel"] == "" and not bool(t["damaged"]):
			exposed.append(t)
	if exposed.is_empty():
		return
	var hits: int = 1 + exposed.size() / 90
	var hurt: Dictionary = {}
	for _i: int in range(hits):
		var t: Dictionary = exposed[eng.rng.randi_range(0, exposed.size() - 1)]
		if t["rail_owner"] == "player" and absf(Ext.noise(eng, ["storm", _i])) > Perks.mult(eng, "player", "storm"):
			continue
		t["damaged"] = true
		hurt[t["rail_owner"]] = int(hurt.get(t["rail_owner"], 0)) + 1
	for cid: String in hurt:
		eng.notify_infra_changed(cid)
		if cid == "player":
			eng._push_news("NEWS_STORM", [Msg.money(int(GameData.COSTS["repair"]))], "alert")


# ===== 달마다: 보조금, 결정 이벤트 =====
static func on_month(eng: TycoonEngine) -> void:
	var alive: Array = []
	for sub: Dictionary in eng.state["subsidies"]:
		sub["months_left"] = int(sub["months_left"]) - 1
		if int(sub["months_left"]) > 0:
			alive.append(sub)
	eng.state["subsidies"] = alive
	if alive.size() < 2 and eng.rng.randf() < 0.22:
		_offer_subsidy(eng)
	if (eng.state["active_dilemma"] as Dictionary).is_empty() and int(eng.state["tick"]) > 6 * TICKS_PER_MONTH and eng.rng.randf() < 0.13:
		_offer_next(eng)


# 지금 형편에 맞고 최근에 나오지 않은 일만 고른다. 경쟁사가 거는 일은 그 회사가 살아 있을 때만 나온다.
static func _offer_next(eng: TycoonEngine) -> void:
	var recent: Array = eng.state.get("recent_dilemmas", [])
	var rivals: Array = []
	var others: Array = []
	for d: Dictionary in GameData.DILEMMAS:
		if recent.has(d["id"]) or (d.has("earth") and Lands.world(eng) != "earth") or (d.has("space") and Lands.world(eng) != "space") or int(d.get("era", 1)) > int(eng.state["era"]):
			continue
		if d.has("persona"):
			if not RivalSystem.active_rival(eng, d["persona"]).is_empty():
				rivals.append(d["id"])
		else:
			others.append(d["id"])
	var pool: Array = rivals if not rivals.is_empty() and (others.is_empty() or eng.rng.randf() < 0.4) else others
	if pool.is_empty():
		return
	var id: String = pool[eng.rng.randi_range(0, pool.size() - 1)]
	recent.append(id)
	while recent.size() > 18:
		recent.pop_front()
	eng.state["recent_dilemmas"] = recent
	offer_dilemma(eng, id)


# 지금 지도에서 실제로 실을 수 있는 화물만 보조금 대상으로 고른다.
static func _offer_subsidy(eng: TycoonEngine) -> void:
	var options: Dictionary = {"passengers": true, "mail": true}
	for ind: Dictionary in eng.state["industries"]:
		for c: String in ind["produces"]:
			options[c] = true
	for sub: Dictionary in eng.state["subsidies"]:
		options.erase(sub["cargo"])
	var keys: Array = options.keys()
	keys.sort()
	var cargo_id: String = keys[eng.rng.randi_range(0, keys.size() - 1)]
	eng.state["subsidies"].append({"cargo": cargo_id, "months_left": 12, "awarded_to": ""})
	eng._push_news("NEWS_SUBSIDY", ["@" + String(GameData.CARGOS[cargo_id]["name"]), roundi((Balance.SUBSIDY_MULT - 1.0) * 100.0)], "market")


# ===== 분기마다: 경기와 시세 =====
static func on_quarter(eng: TycoonEngine) -> void:
	if eng.rng.randf() < 0.30:
		var phases: Array = ["boom", "stable", "stable", "tightening", "recession"]
		var next: String = phases[eng.rng.randi_range(0, phases.size() - 1)]
		if next != eng.state["economy_phase"]:
			eng.state["economy_phase"] = next
			eng._push_news("NEWS_ECONOMY_" + next.to_upper(), [], "market")
	var goods: Array = (eng.state["market_mult"] as Dictionary).keys()
	goods.sort()
	for cid: String in goods:
		var cur: float = float(eng.state["market_mult"][cid])
		eng.state["market_mult"][cid] = snappedf(clampf(lerpf(cur, 1.0, 0.22) + eng.rng.randf_range(-0.08, 0.08), 0.75, 1.40), 0.01)


# ===== 결정 이벤트 =====
# 1단위 = 플레이어의 최근 월 매출. 회사가 커져도 선택의 무게가 같다.
static func company_unit(comp: Dictionary) -> int:
	return clampi(int(comp["report"].get("rev", 0)), 20000, 3000000) / 1000 * 1000


static func offer_dilemma(eng: TycoonEngine, id: String) -> void:
	for d: Dictionary in GameData.DILEMMAS:
		if d["id"] != id:
			continue
		eng.state["active_dilemma"] = {"id": id, "unit": company_unit(eng.get_player()), "choices": d["choices"].duplicate(true)}
		if d.has("persona"):
			eng.state["active_dilemma"]["persona"] = d["persona"]
		eng.dilemma_triggered.emit(eng.state["active_dilemma"])
		return


static func choice_cash(dilemma: Dictionary, choice: Dictionary) -> int:
	return int(float(choice["cash"]) * float(dilemma["unit"])) / 1000 * 1000


# 선택의 기대 가치(월 매출 단위). 운영비는 매출의 35%, 여객·화물은 매출의 6:4로 어림잡는다.
static func expected_units(choice: Dictionary) -> float:
	var total: float = float(choice["cash"])
	for m: Array in choice["mods"]:
		var gain: float = float(m[1]) - 1.0
		var months: float = float(m[2])
		match String(m[0]):
			"run": total -= 0.35 * gain * months
			"speed": total += 0.70 * gain * months
			"fare_pax": total += 0.60 * gain * months
			"fare_freight": total += 0.40 * gain * months
	return total + float(choice.get("towns", 0.0)) * 14.0


static func cmd_resolve_dilemma(eng: TycoonEngine, comp: Dictionary, choice_id: String) -> Dictionary:
	var d: Dictionary = eng.state["active_dilemma"]
	if d.is_empty() or not comp["is_human"]:
		return Msg.fail("ERR_NO_DILEMMA")
	for ch: Dictionary in d["choices"]:
		if ch["id"] != choice_id:
			continue
		var cash: int = choice_cash(d, ch)
		if cash < 0 and int(comp["cash"]) < -cash:
			return Msg.fail("ERR_NEED_CASH", [Msg.money(-cash)])
		comp["cash"] += cash
		for m: Array in ch["mods"]:
			add_modifier(eng, comp["id"], m[0], float(m[1]), int(m[2]))
		if ch.has("towns"):
			for town: Dictionary in GoalSystem.connected_towns(eng, comp["id"]):
				town["population"] = int(float(town["population"]) * (1.0 + float(ch["towns"])))
		var rival: Dictionary = RivalSystem.active_rival(eng, d.get("persona", ""))
		if not rival.is_empty():
			RivalSystem.change_mood(rival, int(ch.get("mood", 0)))
		eng.state["active_dilemma"] = {}
		return Msg.ok("MSG_DILEMMA_DONE", [], {"cash": cash})
	return Msg.fail("ERR_NO_DILEMMA")
