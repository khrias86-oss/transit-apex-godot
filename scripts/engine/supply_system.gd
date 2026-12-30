class_name SupplySystem
extends RefCounted

# 하루 생산을 역에 나누고, 역 평점과 도시 성장을 계산한다.

# 차량이 다니는 역만 화물을 모은다.
static func _served_stations(eng: TycoonEngine) -> Dictionary:
	var active: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		active[v["route_id"]] = true
	var served: Dictionary = {}
	for r: Dictionary in eng.state["routes"]:
		if active.has(r["id"]) and r["status"] == "ok":
			for sid: String in r["station_ids"]:
				served[sid] = true
				# 붙어 있는 다른 종류의 역도 손님과 짐을 모은다. 이어진 노선이 실어 간다
				for near: Dictionary in Hub.links(eng, eng._find_station(sid)):
					served[near["id"]] = true
	return served


static func produce_daily(eng: TycoonEngine) -> void:
	var served: Dictionary = _served_stations(eng)
	for ind: Dictionary in eng.state["industries"]:
		PlantTech.prepare(ind)
		var out: float = daily_output(ind, eng)
		PlantTech.eat(ind)
		var used: float = _share_out(eng, served, func(st: Dictionary) -> float: return 1.0 if BuildSystem.reaches(st, Vector2(ind["x"], ind["y"])) else 0.0, ind["produces"], out, ind["priority_company"])
		PlantTech.moved(eng, ind, used * float((ind["produces"] as Array).size()) if ind.has("left") else used)
		ind["quarterly_profit"] += int(used * Fare.unit_price(ind["produces"][0]) * Balance.INDUSTRY_MARGIN)
	for town: Dictionary in eng.state["towns"]:
		var pax: float = daily_passengers(town)
		var share := func(st: Dictionary) -> float: return float((st.get("cover", {}) as Dictionary).get(town["id"], 0.0))
		_share_out(eng, served, share, ["passengers"], pax, "")
		_share_out(eng, served, share, ["mail"], pax * Balance.TOWN_MAIL_RATIO, "")


static func daily_passengers(town: Dictionary) -> float:
	return maxf(3.0, float(town["population"]) / Balance.TOWN_PASSENGER_DIV)


static func daily_output(ind: Dictionary, eng: TycoonEngine = null) -> float:
	var level_mult: float = [1.0, 1.0, 1.5, 2.2][int(ind["level"])]
	var out: float = float(ind["base_rate"]) * level_mult * PlantTech.supply_mult(ind) * PlantTech.tech_mult(ind) * PlantTech.land_mult(ind) * Balance.INDUSTRY_OUTPUT
	if eng != null:
		out *= Ext.MODULES["mfg"].output_mult(eng, ind)
	if PlantTech.CROP.has(ind["kind"]) and ind.has("left"):
		out = minf(out, float(ind["left"]))
	return out


static func is_supplied(ind: Dictionary) -> bool:
	for cargo_id: String in ind["accepts"]:
		if float(ind["input_buffer"].get(cargo_id, 0.0)) >= 1.5:
			return true
	return false


# 생산량을 근처 역들이 평점에 비례해 나눠 갖는다. 역을 여러 개 지어도 총량은 늘지 않는다.
static func _share_out(eng: TycoonEngine, served: Dictionary, reach: Callable, cargos: Array, amount: float, priority: String) -> float:
	var near: Array = []
	var total_w: float = 0.0
	var best: float = 0.0
	var covered: float = 0.0
	for st: Dictionary in eng.state["stations"]:
		if not served.has(st["id"]):
			continue
		var part: float = reach.call(st)
		if part <= 0.0:
			continue
		covered += part
		var w: float = part * float(st["rating"]) * (Balance.OWNER_PRIORITY if priority != "" and priority == st["owner_id"] else 1.0)
		near.append([st, w])
		total_w += w
		best = maxf(best, float(st["rating"]) / 100.0)
	if near.is_empty() or total_w <= 0.0:
		return 0.0
	# 역들이 덮는 만큼만 나온다. 여러 역이 겹쳐도 도시 전체를 넘지 않는다
	var moved: float = amount * best * minf(1.0, covered)
	for pair: Array in near:
		var waiting: Dictionary = pair[0]["waiting"]
		pair[0]["made"] = float(pair[0].get("made", 0.0)) + moved * float(pair[1]) / total_w * float(cargos.size())
		for cargo_id: String in cargos:
			waiting[cargo_id] = minf(Balance.WAITING_CAP, float(waiting.get(cargo_id, 0.0)) + moved * float(pair[1]) / total_w)
	return moved


# 평점: 자주 오고, 빠르고, 덜 쌓일수록 높다.
static func rating_parts(eng: TycoonEngine, st: Dictionary) -> Dictionary:
	var days: float = float(int(eng.state["tick"]) - int(st.get("last_visit", -100000))) / float(TycoonEngine.TICKS_PER_DAY)
	var visit: int = 35 if days <= 4.0 else (26 if days <= 8.0 else (15 if days <= 15.0 else (5 if days <= 30.0 else 0)))
	var speed: int = clampi(int(float(st.get("last_speed", 0.0)) * 4.0), 0, 22) if days <= 60.0 else 0
	var piled: float = 0.0
	for cargo_id: String in st["waiting"]:
		piled = maxf(piled, float(st["waiting"][cargo_id]))
	var crowd: int = 18 if piled < 60.0 else (8 if piled < 140.0 else (0 if piled < 240.0 else -10))
	return {"base": 25, "visit": visit, "speed": speed, "crowd": crowd}


static func update_ratings(eng: TycoonEngine) -> void:
	for st: Dictionary in eng.state["stations"]:
		var p: Dictionary = rating_parts(eng, st)
		var target: int = clampi(int(p["base"]) + int(p["visit"]) + int(p["speed"]) + int(p["crowd"]), 5, 100)
		st["rating"] = int(st["rating"]) + clampi(target - int(st["rating"]), -Balance.RATING_STEP, Balance.RATING_STEP)


static func credit_town(eng: TycoonEngine, st: Dictionary, cargo_id: String, qty: int) -> void:
	if not GameData.accepted_by_towns(Lands.world(eng)).has(cargo_id):
		return
	var all: Array = Hub.whole(eng, st)
	for town: Dictionary in eng.state["towns"]:
		if all.any(func(s: Dictionary) -> bool: return (s.get("cover", {}) as Dictionary).has(town["id"])):
			town["served"] = int(town.get("served", 0)) + (qty if cargo_id == "passengers" or cargo_id == "mail" else qty * 2)


# 교통이 좋은 도시가 자란다.
static func grow_towns(eng: TycoonEngine) -> void:
	var grown: bool = false
	for town: Dictionary in eng.state["towns"]:
		var need: float = maxf(40.0, float(town["population"]) * Balance.TOWN_SERVICE_NEED)
		var score: float = clampf(float(town.get("served", 0)) / need, 0.0, 1.0)
		town["service_score"] = roundi(lerpf(float(town["service_score"]), score * 100.0, 0.4))
		var rate: float = Balance.TOWN_GROWTH_BASE + Balance.TOWN_GROWTH_SERVED * float(town["service_score"]) / 100.0 * Perks.mult(eng, "player", "growth")
		town["population"] = int(town["population"]) + int(float(town["population"]) * rate) + 2
		town["served"] = 0
		if town.has("lots") and TownSystem.grow(eng, town):
			grown = true
	if grown:
		for st: Dictionary in eng.state["stations"]:
			BuildSystem.refresh_station_catchment(eng, st)
		eng.structures_changed.emit()


# 지난달에 생긴 화물 중 실어 가지 못한 비율. 새 차량이나 노선을 더할 여지를 뜻한다.
static func spare_ratio(st: Dictionary) -> float:
	var made: float = float(st.get("last_made", 0.0))
	if made < 1.0:
		return 1.0
	return clampf(1.0 - float(st.get("last_taken", 0.0)) / made, 0.0, 1.0)


static func roll_month(eng: TycoonEngine) -> void:
	for st: Dictionary in eng.state["stations"]:
		st["last_made"] = st.get("made", 0.0)
		st["last_taken"] = st.get("taken", 0.0)
		st["made"] = 0.0
		st["taken"] = 0.0
