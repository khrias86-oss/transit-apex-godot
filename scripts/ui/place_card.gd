class_name PlaceCard
extends RefCounted

# 역과 공장을 눌렀을 때 뜨는 자세한 정보


static func _t(k: String) -> String:
	return TranslationServer.translate(k)


static func _names(list: Array) -> String:
	return ", ".join(list.map(func(c: String) -> String: return Names.cargo(c))) if not list.is_empty() else "–"


# ===== 역 =====
static func station(eng: TycoonEngine, st: Dictionary) -> Array:
	var out: Array = []
	var mine: bool = st["owner_id"] == "player"
	var rp: Dictionary = SupplySystem.rating_parts(eng, st)
	var score: int = int(st["rating"])
	out.append(UiKit.meter(_t("UI_ST_RATING"), score, 100.0, _t("UI_ST_RATING_V") % score, UiKit.GOOD if score >= 60 else (UiKit.GOLD if score >= 35 else UiKit.BAD)))
	out.append(UiKit.label(_t("UI_ST_RATING_B") % [int(rp["visit"]), int(rp["speed"]), int(rp["crowd"])], "Dim", true))
	# 기다리는 손님과 짐
	var wait: Dictionary = Hub.waiting(eng, st)
	var kinds: Array = wait.keys().filter(func(c: String) -> bool: return int(wait[c]) > 0)
	kinds.sort_custom(func(a: String, b: String) -> bool: return float(wait[a]) > float(wait[b]))
	out.append(UiKit.label(_t("UI_ST_WAIT"), "Head"))
	if kinds.is_empty():
		out.append(UiKit.label(_t("UI_ST_WAIT_NONE"), "Dim", true))
	for c: String in kinds.slice(0, 5):
		out.append(UiKit.meter(Names.cargo(c), float(wait[c]), maxf(100.0, float(wait[kinds[0]])), "%d" % int(wait[c]), UiKit.SKY))
	out.append(UiKit.stat(_t("UI_ST_GIVES"), _names(st.get("supplies", []))))
	out.append(UiKit.stat(_t("UI_ST_TAKES"), _names(st.get("accepts", []))))
	# 붙어 있는 다른 역
	var near: Array = Hub.links(eng, st)
	if not near.is_empty():
		out.append(UiKit.label(_t("UI_ST_HUB"), "Head"))
		out.append(UiKit.label(_t("UI_ST_HUB_B") % ", ".join(near.map(func(s: Dictionary) -> String: return Names.station(s))), "Dim", true))
	# 오가는 노선
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return (r["station_ids"] as Array).has(st["id"]))
	out.append(UiKit.label(_t("UI_ST_LINES") % lines.size(), "Head"))
	for r: Dictionary in lines.slice(0, 8):
		var cars: int = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"]).size()
		out.append(UiKit.stat(RouteSystem.display_name(eng, r), (_t("UI_CARS_N") % cars) + ("  " + Msg.money(int(r["total_profit"])) if mine else "")))
	if lines.is_empty():
		out.append(UiKit.label(_t("UI_ST_NO_LINE"), "Dim", true))
	if st["kind"] == "rail" or st["kind"] == "hyperloop":
		out.append(UiKit.stat(_t("UI_ST_PLATS"), "%d / %d" % [Traffic.trains_at(eng, st["id"]), Traffic.platform_count(st)]))
	elif st["kind"] == "port" or st["kind"] == "airport":
		out.append(UiKit.stat(_t("UI_ST_BERTH_SEA" if st["kind"] == "port" else "UI_ST_BERTH_AIR"), "%d / %d" % [mini(Terminals.room_of("sea" if st["kind"] == "port" else "air"), (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["state"] == "loading" and int(v.get("berth", -1)) >= 0 and Terminals._stop_station(eng._find_route(v["route_id"]), int(v["path_index"])) == st["id"]).size()), Terminals.room_of("sea" if st["kind"] == "port" else "air")]))
	# 둘레의 도시와 공장
	var folk: Array = []
	for t: Dictionary in eng.state["towns"]:
		if (st.get("cover", {}) as Dictionary).has(t["id"]):
			folk.append("%s %s" % [t["name"], _t("UI_PEOPLE_N") % int(t["population"])])
	for i: Dictionary in eng.state["industries"]:
		if BuildSystem.reaches(st, Vector2(i["x"], i["y"])):
			folk.append(Names.industry(i))
	if not folk.is_empty():
		out.append(UiKit.label(_t("UI_ST_AREA"), "Head"))
		out.append(UiKit.label(", ".join(folk), "Dim", true))
	return out


# ===== 공장과 산지 =====
static func plant(eng: TycoonEngine, ind: Dictionary) -> Array:
	PlantTech.prepare(ind)
	var out: Array = []
	var day: float = SupplySystem.daily_output(ind)
	out.append(UiKit.stat(_t("UI_PL_OUT") % _names(ind["produces"]), _t("UI_PL_DAY") % ("%.1f" % day if day < 10.0 else "%d" % roundi(day)), UiKit.GOLD))
	if not (ind["accepts"] as Array).is_empty():
		var s: float = PlantTech.supply(ind)
		out.append(UiKit.meter(_t("UI_PL_SUPPLY"), s, 1.0, "%d%%  (x%.1f)" % [roundi(s * 100.0), PlantTech.supply_mult(ind)], UiKit.GOOD if s >= 0.6 else (UiKit.GOLD if s >= 0.2 else UiKit.BAD)))
		for c: String in ind["accepts"]:
			out.append(UiKit.meter("· " + Names.cargo(c), PlantTech.fed(ind, c), 1.0, _t("UI_PL_STOCK") % [int(ind["input_buffer"].get(c, 0.0)), PlantTech.need(ind)], UiKit.SKY))
		out.append(UiKit.label(_t("UI_PL_SUPPLY_B") % [Balance.STARVED_OUTPUT, Balance.SUPPLY_FULL if (ind["accepts"] as Array).size() > 1 else Balance.SUPPLIED_BOOST], "Dim", true))
	if ind.has("left"):
		var left: float = float(ind["left"]) / maxf(1.0, float(ind["total"]))
		var mined: bool = PlantTech.MINED.has(ind["kind"])
		out.append(UiKit.meter(_t("UI_PL_LEFT" if mined else "UI_PL_CROP"), left, 1.0, "%s / %s" % [_big(ind["left"]), _big(ind["total"])], UiKit.GOOD if left > 0.25 else UiKit.BAD))
		out.append(UiKit.label(_t("UI_PL_LEFT_B" if mined else "UI_PL_CROP_B"), "Dim", true))
	var lv: int = PlantTech.tech(ind)
	out.append(UiKit.meter(_t("UI_PL_TECH") % [lv, PlantTech.TOP], float(ind["pot"]) if lv < PlantTech.TOP else 1.0, float(PlantTech.next_cost(ind)) if lv < PlantTech.TOP else 1.0, "%s +%d%%" % [_t("UI_PL_TECH_OUT"), roundi((PlantTech.tech_mult(ind) - 1.0) * 100.0)], UiKit.SKY))
	out.append(UiKit.label(_t("UI_PL_TECH_B"), "Dim", true))
	out.append(UiKit.stat(_t("UI_PL_MOVED"), _t("UI_PL_MOVED_V") % [int(ind.get("last_moved", 0.0)), _big(ind["moved_all"])]))
	var same: Array = (eng.state["industries"] as Array).filter(func(o: Dictionary) -> bool: return o["kind"] == ind["kind"] and o["id"] != ind["id"])
	if not same.is_empty():
		var top: int = 0
		for o: Dictionary in same:
			top = maxi(top, PlantTech.tech(o))
		out.append(UiKit.stat(_t("UI_PL_SAME") % same.size(), _t("UI_PL_SAME_V") % top))
	var own: Array = []
	for id: String in ind["owner_shares"]:
		if int(ind["owner_shares"][id]) > 0:
			own.append("%s %d%%" % [Names.company(eng.get_company(id)), int(ind["owner_shares"][id])])
	out.append(UiKit.stat(_t("UI_PL_OWN"), ", ".join(own) if not own.is_empty() else "–"))
	return out


static func _big(v: float) -> String:
	return "%.1fK" % (v / 1000.0) if v >= 10000.0 else "%d" % int(v)
