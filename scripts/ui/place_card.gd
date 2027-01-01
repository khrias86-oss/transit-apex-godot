class_name PlaceCard
extends RefCounted

# 역과 공장을 눌렀을 때 뜨는 정보 카드.
# 모든 카드는 [1단 한 줄 답 → 2단 바로 할 일 안내 → 3단 자세한 숫자] 차례를 지킨다.


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func _signed(v: int) -> String:
	return ("+" if v > 0 else "") + Msg.money(v)


static func _names(list: Array) -> String:
	return ", ".join(list.map(func(c: String) -> String: return Names.cargo(c))) if not list.is_empty() else "–"


# ===== 역 =====
static func station(eng: TycoonEngine, st: Dictionary) -> Array:
	var out: Array = []
	var mine: bool = st["owner_id"] == "player"
	var rp: Dictionary = SupplySystem.rating_parts(eng, st)
	var score: int = int(st["rating"])
	var wait: Dictionary = Hub.waiting(eng, st)
	var kinds: Array = wait.keys().filter(func(c: String) -> bool: return int(wait[c]) > 0)
	kinds.sort_custom(func(a: String, b: String) -> bool: return float(wait[a]) > float(wait[b]))
	var total_wait: int = 0
	var top_wait: int = 0
	for c: String in kinds:
		var q: int = int(wait[c])
		total_wait += q
		top_wait = maxi(top_wait, q)
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return (r["station_ids"] as Array).has(st["id"]))
	var broken_lines: int = 0
	var max_plat_pct: int = 0
	for r: Dictionary in lines:
		if r["status"] == "broken":
			broken_lines += 1
		var cars_n: int = maxi(1, (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"]).size())
		max_plat_pct = maxi(max_plat_pct, roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * cars_n)))
	var is_rail: bool = st["kind"] == "rail" or st["kind"] == "hyperloop"
	var is_term: bool = st["kind"] == "port" or st["kind"] == "airport"
	var used_plats: int = Traffic.trains_at(eng, st["id"]) if is_rail else 0
	var max_plats: int = Traffic.platform_count(st) if is_rail else 0
	var plat_full: bool = is_rail and (max_plat_pct >= 15 or (used_plats >= max_plats and max_plats > 0 and lines.size() > 1))

	# 1단: 한 줄 답 — 역의 가장 급한 문제부터 진단해 맨 위에 놓는다
	var verdict: String
	var detail: String
	var tone: Color
	var icon_name: String
	var action_hint: String = ""
	if broken_lines > 0:
		verdict = _t("UI_ST_BROKEN_HEAD") % broken_lines
		detail = _t("UI_ST_BROKEN_DETAIL")
		tone = UiKit.BAD
		icon_name = "alert"
		action_hint = _t("UI_ST_BROKEN_HINT")
	elif lines.is_empty():
		verdict = _t("UI_ST_NOLINE_HEAD")
		detail = _t("UI_ST_NOLINE_DETAIL")
		tone = UiKit.GOLD
		icon_name = "line"
		if mine:
			action_hint = _t("UI_ST_NOLINE_HINT")
	elif plat_full:
		verdict = _t("UI_ST_PLAT_FULL_HEAD")
		detail = _t("UI_ST_PLAT_FULL_DETAIL") % [used_plats, max_plats, max_plat_pct]
		tone = UiKit.BAD
		icon_name = "alert"
		if mine and max_plats < Balance.PLATFORMS_MAX:
			action_hint = _t("UI_ST_PLAT_ADD_HINT")
		else:
			action_hint = _t("UI_ST_PLAT_MAX_HINT")
	elif top_wait >= 140 or score < 35:
		verdict = _t("UI_ST_CROWD_HEAD") % total_wait
		detail = _t("UI_ST_CROWD_DETAIL") % [score, Names.cargo(kinds[0]) if not kinds.is_empty() else "–"]
		tone = UiKit.BAD
		icon_name = "alert"
		if mine:
			action_hint = _t("UI_ST_CROWD_HINT")
	elif score < 60:
		verdict = _t("UI_ST_FAIR_HEAD") % score
		detail = _station_weakest(rp)
		tone = UiKit.GOLD
		icon_name = "goal"
	else:
		verdict = _t("UI_ST_GOOD_HEAD") % score
		detail = _t("UI_ST_GOOD_DETAIL") % [lines.size(), total_wait]
		tone = UiKit.GOOD
		icon_name = "check"
	out.append(UiKit.summary_card(verdict, detail, tone, icon_name))

	# 2단: 문제 해결 안내(하단 고정 행동 단추와 바로 이어진다)
	if action_hint != "":
		out.append(UiKit.alert_strip(action_hint, tone))

	# 3단: 자세한 숫자 — 오가는 노선(문제 노선 우선) → 대기량 → 평가·시설 → 취급·배후지
	var sorted_lines: Array = lines.duplicate()
	sorted_lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = _route_severity(eng, a)
		var sb: int = _route_severity(eng, b)
		if sa != sb:
			return sa > sb
		return int(a["last_rev"]) - int(a["last_cost"]) < int(b["last_rev"]) - int(b["last_cost"]))
	out.append(UiKit.section_head(_t("UI_ST_LINES") % lines.size()))
	if sorted_lines.is_empty():
		out.append(UiKit.label(_t("UI_ST_NO_LINE"), "Dim", true))
	else:
		var line_rows: Array = []
		for r: Dictionary in sorted_lines.slice(0, 8):
			var cars: int = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"]).size()
			var r_net: int = int(r["last_rev"]) - int(r["last_cost"])
			var badge_txt: String = ""
			var val_tone: Color = UiKit.TEXT
			if r["status"] == "broken":
				badge_txt = _t("UI_ST_LINE_BROKEN_PFX")
				val_tone = UiKit.BAD
			elif mine and (int(r["last_rev"]) > 0 or int(r["last_cost"]) > 0):
				val_tone = UiKit.signed_tone(float(r_net))
			var val_str: String = badge_txt + (_t("UI_CARS_N") % cars) + ("  " + _signed(r_net) if mine else "")
			line_rows.append(UiKit.stat(RouteSystem.display_name(eng, r), val_str, val_tone))
		out.append(UiKit.card(line_rows))

	# 기다리는 손님과 짐
	out.append(UiKit.section_head(_t("UI_ST_WAIT")))
	if kinds.is_empty():
		out.append(UiKit.label(_t("UI_ST_WAIT_NONE"), "Dim", true))
	else:
		var wait_rows: Array = []
		for c: String in kinds.slice(0, 5):
			var qty: int = int(wait[c])
			wait_rows.append(UiKit.meter(Names.cargo(c), float(qty), maxf(100.0, float(wait[kinds[0]])), "%d" % qty, UiKit.BAD if qty >= 140 else UiKit.SKY))
		out.append(UiKit.card(wait_rows))

	# 역 평가와 승강장/선석
	var facility_rows: Array = [
		UiKit.meter(_t("UI_ST_RATING"), score, 100.0, _t("UI_ST_RATING_V") % score, UiKit.GOOD if score >= 60 else (UiKit.GOLD if score >= 35 else UiKit.BAD)),
		UiKit.label(_t("UI_ST_RATING_B") % [int(rp["visit"]), int(rp["speed"]), int(rp["crowd"])], "Dim", true)
	]
	if is_rail:
		facility_rows.append(UiKit.stat(_t("UI_ST_PLATS"), "%d / %d" % [used_plats, max_plats], UiKit.BAD if plat_full else UiKit.TEXT))
	elif is_term:
		var room: int = Terminals.room_of("sea" if st["kind"] == "port" else "air")
		var busy: int = mini(room, (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["state"] == "loading" and int(v.get("berth", -1)) >= 0 and Terminals._stop_station(eng._find_route(v["route_id"]), int(v["path_index"])) == st["id"]).size())
		facility_rows.append(UiKit.stat(_t("UI_ST_BERTH_SEA" if st["kind"] == "port" else "UI_ST_BERTH_AIR"), "%d / %d" % [busy, room], UiKit.BAD if busy >= room else UiKit.TEXT))
	facility_rows.append(UiKit.stat(_t("UI_ST_GIVES"), _names(st.get("supplies", []))))
	facility_rows.append(UiKit.stat(_t("UI_ST_TAKES"), _names(st.get("accepts", []))))
	out.append(UiKit.card(facility_rows))

	# 붙어 있는 다른 역
	var near: Array = Hub.links(eng, st)
	if not near.is_empty():
		out.append(UiKit.section_head(_t("UI_ST_HUB")))
		out.append(UiKit.label(_t("UI_ST_HUB_B") % ", ".join(near.map(func(s: Dictionary) -> String: return Names.station(s))), "Dim", true))

	# 둘레의 도시와 공장
	var folk: Array = []
	for t: Dictionary in eng.state["towns"]:
		if (st.get("cover", {}) as Dictionary).has(t["id"]):
			folk.append("%s %s" % [Names.t(t["name"]), _t("UI_PEOPLE_N") % int(t["population"])])
	for i: Dictionary in eng.state["industries"]:
		if BuildSystem.reaches(st, Vector2(i["x"], i["y"])):
			folk.append(Names.industry(i))
	if not folk.is_empty():
		out.append(UiKit.section_head(_t("UI_ST_AREA")))
		out.append(UiKit.label(", ".join(folk), "Dim", true))
	return out


static func _station_weakest(rp: Dictionary) -> String:
	if int(rp["crowd"]) <= 0:
		return _t("UI_ST_WEAK_CROWD")
	if int(rp["visit"]) <= 15:
		return _t("UI_ST_WEAK_VISIT")
	return _t("UI_ST_WEAK_SPEED")


static func _route_severity(eng: TycoonEngine, r: Dictionary) -> int:
	if r["status"] == "broken":
		return 4
	var cars_n: int = maxi(1, (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"]).size())
	var wait_pct: int = roundi(100.0 * float(r["last_waits"]) / float(300 * cars_n))
	var plat_pct: int = roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * cars_n))
	if plat_pct >= 15 or wait_pct >= 25:
		return 3
	if int(r["last_rev"]) - int(r["last_cost"]) < 0 and (int(r["last_rev"]) > 0 or int(r["last_cost"]) > 0):
		return 2
	return 0


# ===== 공장과 산지 =====
static func plant(eng: TycoonEngine, ind: Dictionary) -> Array:
	PlantTech.prepare(ind)
	var out: Array = []
	var day: float = SupplySystem.daily_output(ind, eng)
	var day_str: String = "%.1f" % day if day < 10.0 else "%d" % roundi(day)
	var accepts: Array = ind["accepts"]
	var s: float = PlantTech.supply(ind) if not accepts.is_empty() else 1.0
	var linked: bool = (eng.state["stations"] as Array).any(func(st: Dictionary) -> bool: return BuildSystem.reaches(st, Vector2(ind["x"], ind["y"])))
	var has_left: bool = ind.has("left")
	var mined: bool = PlantTech.MINED.has(ind["kind"])
	var left_ratio: float = float(ind["left"]) / maxf(1.0, float(ind["total"])) if has_left else 1.0
	var lv: int = PlantTech.tech(ind)

	# 1단: 한 줄 답 — 원료 부족·고갈·미연결 같은 문제를 먼저 짚어 준다
	var verdict: String
	var detail: String
	var tone: Color
	var icon_name: String
	var hint: String = ""
	if has_left and mined and left_ratio <= 0.25:
		verdict = _t("UI_PL_LOW_RES_HEAD") % roundi(left_ratio * 100.0)
		detail = _t("UI_PL_LOW_RES_DETAIL") % [_names(ind["produces"]), day_str]
		tone = UiKit.BAD
		icon_name = "alert"
		hint = _t("UI_PL_LOW_RES_HINT")
	elif not accepts.is_empty() and s < 0.2:
		var missing: Array = accepts.filter(func(c: String) -> bool: return PlantTech.fed(ind, c) < 0.25)
		var miss_names: String = _names(missing if not missing.is_empty() else accepts)
		verdict = _t("UI_PL_STARVED_HEAD")
		detail = _t("UI_PL_STARVED_DETAIL") % [miss_names, day_str, PlantTech.supply_mult(ind)]
		tone = UiKit.BAD
		icon_name = "alert"
		hint = _t("UI_PL_STARVED_HINT") % miss_names
	elif not linked:
		verdict = _t("UI_PL_UNLINKED_HEAD") % day_str
		detail = _t("UI_PL_UNLINKED_DETAIL") % _names(ind["produces"])
		tone = UiKit.GOLD
		icon_name = "line"
		hint = _t("UI_PL_UNLINKED_HINT")
	elif not accepts.is_empty() and s < 0.6:
		verdict = _t("UI_PL_FAIR_HEAD") % [roundi(s * 100.0), day_str]
		detail = _t("UI_PL_FAIR_DETAIL") % [_names(accepts), Balance.SUPPLY_FULL if accepts.size() > 1 else Balance.SUPPLIED_BOOST]
		tone = UiKit.GOLD
		icon_name = "plant"
	else:
		verdict = _t("UI_PL_GOOD_HEAD") % day_str
		detail = _t("UI_PL_GOOD_DETAIL") % [_names(ind["produces"]), lv, PlantTech.TOP]
		tone = UiKit.GOOD
		icon_name = "check"
	out.append(UiKit.summary_card(verdict, detail, tone, icon_name))

	# 2단: 문제 해결 안내
	if hint != "":
		out.append(UiKit.alert_strip(hint, tone))

	# 3단: 자세한 숫자
	var prod_rows: Array = [
		UiKit.stat(_t("UI_PL_OUT") % _names(ind["produces"]), _t("UI_PL_DAY") % day_str, UiKit.GOLD)
	]
	if not accepts.is_empty():
		prod_rows.append(UiKit.meter(_t("UI_PL_SUPPLY"), s, 1.0, "%d%%  (x%.1f)" % [roundi(s * 100.0), PlantTech.supply_mult(ind)], UiKit.GOOD if s >= 0.6 else (UiKit.GOLD if s >= 0.2 else UiKit.BAD)))
		for c: String in accepts:
			var fed: float = PlantTech.fed(ind, c)
			prod_rows.append(UiKit.meter("· " + Names.cargo(c), fed, 1.0, _t("UI_PL_STOCK") % [int(ind["input_buffer"].get(c, 0.0)), PlantTech.need(ind)], UiKit.BAD if fed < 0.2 else UiKit.SKY))
		prod_rows.append(UiKit.label(_t("UI_PL_SUPPLY_B") % [Balance.STARVED_OUTPUT, Balance.SUPPLY_FULL if accepts.size() > 1 else Balance.SUPPLIED_BOOST], "Dim", true))
	if has_left:
		prod_rows.append(UiKit.meter(_t("UI_PL_LEFT" if mined else "UI_PL_CROP"), left_ratio, 1.0, "%s / %s" % [_big(ind["left"]), _big(ind["total"])], UiKit.GOOD if left_ratio > 0.25 else UiKit.BAD))
		prod_rows.append(UiKit.label(_t("UI_PL_LEFT_B" if mined else "UI_PL_CROP_B"), "Dim", true))
	out.append(UiKit.card(prod_rows))

	var meta_rows: Array = [
		UiKit.meter(_t("UI_PL_TECH") % [lv, PlantTech.TOP], float(ind["pot"]) if lv < PlantTech.TOP else 1.0, float(PlantTech.next_cost(ind)) if lv < PlantTech.TOP else 1.0, "%s +%d%%" % [_t("UI_PL_TECH_OUT"), roundi((PlantTech.tech_mult(ind) - 1.0) * 100.0)], UiKit.SKY),
		UiKit.label(_t("UI_PL_TECH_B"), "Dim", true),
		UiKit.stat(_t("UI_PL_MOVED"), _t("UI_PL_MOVED_V") % [int(ind.get("last_moved", 0.0)), _big(ind["moved_all"])])
	]
	var same: Array = (eng.state["industries"] as Array).filter(func(o: Dictionary) -> bool: return o["kind"] == ind["kind"] and o["id"] != ind["id"])
	if not same.is_empty():
		var top: int = 0
		for o: Dictionary in same:
			top = maxi(top, PlantTech.tech(o))
		meta_rows.append(UiKit.stat(_t("UI_PL_SAME") % same.size(), _t("UI_PL_SAME_V") % top))
	var own: Array = []
	for id: String in ind["owner_shares"]:
		if int(ind["owner_shares"][id]) > 0:
			own.append("%s %d%%" % [Names.company(eng.get_company(id)), int(ind["owner_shares"][id])])
	meta_rows.append(UiKit.stat(_t("UI_PL_OWN"), ", ".join(own) if not own.is_empty() else "–"))
	out.append(UiKit.card(meta_rows))
	return out


static func _big(v: float) -> String:
	return "%.1fK" % (v / 1000.0) if v >= 10000.0 else "%d" % int(v)
