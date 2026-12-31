class_name PlaceCard
extends RefCounted

# 역과 공장을 눌렀을 때 뜨는 정보 카드.
# 모든 카드는 [1단 한 줄 답 → 2단 바로 할 일 안내 → 3단 자세한 숫자] 차례를 지킨다.


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func _l(ko: String, en: String) -> String:
	return ko if TranslationServer.get_locale().begins_with("ko") else en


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
		verdict = _l("끊긴 노선이 %d개 있습니다", "%d broken line(s) stop here") % broken_lines
		detail = _l("선로를 수리할 때까지 이 역의 열차가 서 있습니다.", "Trains are stopped until broken tracks are repaired.")
		tone = UiKit.BAD
		icon_name = "alert"
		action_hint = _l("지도에서 끊긴 선로를 누르거나 노선 창에서 위치를 찾으세요.", "Tap the broken track on the map or locate it in Lines.")
	elif lines.is_empty():
		verdict = _l("아직 오가는 노선이 없습니다", "No lines stop here yet")
		detail = _l("차량이 들러야 손님과 화물이 모입니다.", "Passengers and cargo gather once a line serves this station.")
		tone = UiKit.GOLD
		icon_name = "line"
		if mine:
			action_hint = _l("아래 '여기서 노선'을 눌러 다른 도시나 공장과 이으세요.", "Tap 'Line from here' below to connect a city or plant.")
	elif plat_full:
		verdict = _l("승강장이 붐벼 열차가 기다립니다", "Platforms are full; trains wait")
		detail = _l("승강장 %d / %d 사용 중 · 대기 %d%%", "%d / %d platforms in use · %d%% wait") % [used_plats, max_plats, max_plat_pct]
		tone = UiKit.BAD
		icon_name = "alert"
		if mine and max_plats < Balance.PLATFORMS_MAX:
			action_hint = _l("아래 '승강장 추가'로 열차가 동시에 서는 자리를 늘리세요.", "Use 'Add platform' below so more trains can load at once.")
		else:
			action_hint = _l("승강장이 최대입니다. 노선을 나누거나 열차 수를 줄여 보세요.", "Platforms are maxed. Split lines or run fewer trains.")
	elif top_wait >= 140 or score < 35:
		verdict = _l("대기 %d · 차량이 모자랍니다", "%d waiting · Capacity short") % total_wait
		detail = _l("역 평가 %d점(주의) · %s 짐이 가장 많이 쌓였습니다.", "Rating %d/100 (low) · %s is piling up.") % [score, Names.cargo(kinds[0]) if not kinds.is_empty() else "–"]
		tone = UiKit.BAD
		icon_name = "alert"
		if mine:
			action_hint = _l("아래 노선에 차량을 더 넣거나 새 노선을 추가하세요.", "Add vehicles to the lines below or open a new line.")
	elif score < 60:
		verdict = _l("역 평가 %d점 · 보통", "Rating %d/100 · Fair") % score
		detail = _station_weakest(rp)
		tone = UiKit.GOLD
		icon_name = "goal"
	else:
		verdict = _l("역 평가 %d점 · 잘 돌아갑니다", "Rating %d/100 · Running well") % score
		detail = _l("노선 %d개 운행 · 대기 %d", "%d lines active · %d waiting") % [lines.size(), total_wait]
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
				badge_txt = _l("끊김 · ", "Broken · ")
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
		return _l("기다리는 짐이 쌓여 점수가 깎였습니다. 차량을 늘리세요.", "Crowding lowers the rating. Add more capacity.")
	if int(rp["visit"]) <= 15:
		return _l("차량이 드물게 들릅니다. 배차를 늘리면 평가가 오릅니다.", "Vehicles visit rarely. Run more vehicles for a higher rating.")
	return _l("더 빠른 차량으로 바꾸면 평가와 운임이 함께 오릅니다.", "Faster vehicles improve both rating and fares.")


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
		verdict = _l("매장량이 %d%% 남았습니다", "Only %d%% reserves left") % roundi(left_ratio * 100.0)
		detail = _l("생산: %s · 하루 %s", "Makes %s · %s/day") % [_names(ind["produces"]), day_str]
		tone = UiKit.BAD
		icon_name = "alert"
		hint = _l("지분을 확보해 기술에 투자하면 캘 수 있는 양이 늘어납니다.", "Buy a stake and invest in tech to uncover more reserves.")
	elif not accepts.is_empty() and s < 0.2:
		var missing: Array = accepts.filter(func(c: String) -> bool: return PlantTech.fed(ind, c) < 0.25)
		var miss_names: String = _names(missing if not missing.is_empty() else accepts)
		verdict = _l("원료 부족 · 생산이 줄었습니다", "Low supply · Output reduced")
		detail = _l("%s 공급이 끊겨 하루 %s만 만듭니다 (x%.1f).", "Missing %s · only %s/day (x%.1f).") % [miss_names, day_str, PlantTech.supply_mult(ind)]
		tone = UiKit.BAD
		icon_name = "alert"
		hint = _l("아래 '여기서 노선'으로 %s을(를) 실어 오면 생산이 크게 늡니다.", "Use 'Line from here' below to deliver %s and boost output.") % miss_names
	elif not linked:
		verdict = _l("연결된 역이 없습니다 · 하루 %s", "No station linked · %s/day") % day_str
		detail = _l("%s을(를) 생산합니다. 역을 이으면 화물이 쌓입니다.", "Produces %s. Link a station to start shipping.") % _names(ind["produces"])
		tone = UiKit.GOLD
		icon_name = "line"
		hint = _l("아래 '여기서 노선'을 눌러 도시나 다음 공장과 이으세요.", "Tap 'Line from here' below to connect a city or next plant.")
	elif not accepts.is_empty() and s < 0.6:
		verdict = _l("원료 보통 %d%% · 하루 %s", "Supply %d%% · %s/day") % [roundi(s * 100.0), day_str]
		detail = _l("%s 공급을 채우면 최대 x%.1f까지 늘어납니다.", "Fill %s supply to reach up to x%.1f output.") % [_names(accepts), Balance.SUPPLY_FULL if accepts.size() > 1 else Balance.SUPPLIED_BOOST]
		tone = UiKit.GOLD
		icon_name = "plant"
	else:
		verdict = _l("생산 원활 · 하루 %s", "Producing well · %s/day") % day_str
		detail = _l("%s · 기술 %d/%d단계", "%s · Tech %d/%d") % [_names(ind["produces"]), lv, PlantTech.TOP]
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
