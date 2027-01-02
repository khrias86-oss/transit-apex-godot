class_name Panels
extends RefCounted

# 옆 패널 다섯 개(노선·건설·회사·사업·세계)의 내용. HudController가 열고 닫는다.
# 모든 창은 [1단 한 줄 답 → 2단 할 수 있는 일 → 3단 자세한 숫자] 차례와 화면당 단일 으뜸 단추 규칙을 따른다.

const MODES: Array = [["rail", "train"], ["road", "truck"], ["sea", "ship"], ["air", "plane"], ["hyperloop", "tube"]]


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


static func _signed(v: int) -> String:
	return ("+" if v > 0 else "") + Msg.money(v)


static func _neg_or_zero(v: int) -> String:
	return ("-" + Msg.money(v)) if v > 0 else Msg.money(0)


static func fill(hud: HudController, tab: String, out: VBoxContainer) -> void:
	match tab:
		"lines": _lines(hud, out)
		"build": _build(hud, out)
		"company": _company(hud, out)
		"biz": BusinessPanel.fill(hud, out)
		"world": _world(hud, out)


static func _act(hud: HudController, cmd: Dictionary) -> Callable:
	return func() -> void: hud.command(cmd)


# ===== 노선 =====
# 문제가 있는 노선(끊김 → 대기 → 적자 → 혼성)과 붐비는 역을 맨 위에 올려 먼저 보이게 한다(UX-07, U4).
static func _lines(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var mine: Array = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	if mine.is_empty():
		# 빈 상태 카드가 0번 자식이 되도록 묶고, 카드 전체 탭과 안쪽 으뜸 단추 모두 새 노선 도구를 열게 한다(기존 시각 시험 호환)
		var cta: Button = UiKit.button(_tr("UI_NEW_LINE"), func() -> void: hud.start_tool("line"), "Primary", "plus", true)
		var head_row: HBoxContainer = UiKit.row([UiKit.pic("line", 20.0, UiKit.GOLD), UiKit.label(_tr("UI_LINES_EMPTY_HEAD"), "Subhead", true)], UiKit.SP_2)
		head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_card.add_theme_stylebox_override("panel", UiKit.accent_box(UiKit.RAISED, UiKit.GOLD, UiKit.RAD_LG, UiKit.SP_3))
		empty_card.add_child(UiKit.col([head_row, UiKit.label(_tr("UI_NO_LINES"), "Dim", true), cta], UiKit.SP_2))
		UiKit.on_tap(empty_card, func() -> void: hud.start_tool("line"))
		out.add_child(empty_card)
		var ideas_empty: Array = LineIdeas.top(eng)
		if not ideas_empty.is_empty():
			_ideas(hud, out, ideas_empty)
		return

	# 노선마다 상태 점수를 매겨 문제 있는 노선을 먼저 정렬한다
	var infos: Array = []
	var broken_n: int = 0
	var jam_n: int = 0
	var loss_n: int = 0
	var mixed_n: int = 0
	var sum_net: int = 0
	for r: Dictionary in mine:
		var info: Dictionary = _line_health(eng, r)
		infos.append(info)
		sum_net += int(info["net"])
		if info["cut"]: broken_n += 1
		elif int(info["plat_pct"]) >= 15 or int(info["wait_pct"]) >= 25: jam_n += 1
		elif info["losing"]: loss_n += 1
		elif info["mixed"]: mixed_n += 1
	infos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["sev"]) != int(b["sev"]):
			return int(a["sev"]) > int(b["sev"])
		var wa: int = int(a["plat_pct"]) + int(a["wait_pct"])
		var wb: int = int(b["plat_pct"]) + int(b["wait_pct"])
		if wa != wb:
			return wa > wb
		if int(a["sev"]) > 0:
			return int(a["net"]) < int(b["net"])
		return int(a["net"]) > int(b["net"]))

	var bad_stations: Array = _troubled_stations(eng)
	var problem_n: int = broken_n + jam_n + loss_n + mixed_n

	# 1단: 한 줄 답
	if problem_n > 0 or not bad_stations.is_empty():
		var parts: Array = []
		if broken_n > 0: parts.append(_tr("UI_LINES_STAT_BROKEN") % broken_n)
		if jam_n > 0: parts.append(_tr("UI_LINES_STAT_JAM") % jam_n)
		if loss_n > 0: parts.append(_tr("UI_LINES_STAT_LOSS") % loss_n)
		if mixed_n > 0: parts.append(_tr("UI_LINES_STAT_MIXED") % mixed_n)
		if not bad_stations.is_empty(): parts.append(_tr("UI_LINES_STAT_CROWD") % bad_stations.size())
		var urgent: bool = broken_n > 0 or jam_n > 0 or loss_n > 0 or bad_stations.any(func(x: Dictionary) -> bool: return int(x["sev"]) >= 3)
		var verdict: String = _tr("UI_LINES_SUM_ATTN") % mine.size()
		out.add_child(UiKit.summary_card(verdict, " · ".join(parts), UiKit.BAD if urgent else UiKit.GOLD, "alert"))
	else:
		var verdict_ok: String = _tr("UI_LINES_SUM_OK") % mine.size()
		var detail_ok: String = _tr("UI_LINES_SUM_NET") % _signed(sum_net)
		out.add_child(UiKit.summary_card(verdict_ok, detail_ok, UiKit.GOOD, "check"))

	# 2단: 할 수 있는 일 — 펼친 노선 안에 으뜸 해결 단추가 있으면 새 노선 단추는 보조로 양보해 단일 으뜸 원칙을 지킨다(UX-07)
	var open_has_primary: bool = false
	for info: Dictionary in infos:
		if info["route"]["id"] == hud.open_line:
			var r_open: Dictionary = info["route"]
			var fl_open: Array = info["fleet"]
			var twin_open: Dictionary = BuildSystem.quote_double(eng, r_open)
			var jammed_open: bool = not (twin_open["tiles"] as Array).is_empty() and fl_open.size() > 1 and int(r_open["last_waits"]) >= 75 * fl_open.size()
			open_has_primary = info["mixed"] or jammed_open
			break
	out.add_child(UiKit.button(_tr("UI_NEW_LINE"), func() -> void: hud.start_tool("line"), "" if open_has_primary else "Primary", "plus", true))

	# 문제가 있는 역을 노선 목록 바로 위에 먼저 보여 주고 바로 고치거나 이동한다(U4)
	if not bad_stations.is_empty():
		out.add_child(UiKit.section_head(_tr("UI_LINES_STATIONS_ATTN") % bad_stations.size()))
		for entry: Dictionary in bad_stations.slice(0, 3):
			var st: Dictionary = entry["st"]
			var why: String = "%s\n%s" % [Names.station(st), String(entry["why"])]
			var can_add_plat: bool = (st["kind"] == "rail" or st["kind"] == "hyperloop") and Traffic.platform_count(st) < Balance.PLATFORMS_MAX and bool(entry["plat_issue"])
			if can_add_plat:
				var sid: String = st["id"]
				out.add_child(UiKit.alert_strip(why, UiKit.BAD if int(entry["sev"]) >= 3 else UiKit.GOLD, _tr("UI_ADD_PLATFORM") % Msg.money(int(GameData.COSTS["platform"])), _act(hud, {"type": "ADD_PLATFORM", "station_id": sid})))
			else:
				var pos := Vector2(st["x"], st["y"])
				out.add_child(UiKit.alert_strip(why, UiKit.BAD if int(entry["sev"]) >= 3 else UiKit.GOLD, _tr("UI_A_FIND"), func() -> void:
					hud.minimap_jump_requested.emit(pos)
					hud.close_panel()))

	# 3단: 노선 목록(문제 노선 우선)
	var list: VBoxContainer = UiKit.col([], UiKit.SP_1)
	for info: Dictionary in infos:
		if list.get_child_count() > 0:
			list.add_child(UiKit.rule())
		list.add_child(_line_row(hud, info))
	out.add_child(list)
	var ideas: Array = LineIdeas.top(eng)
	if not ideas.is_empty():
		_ideas(hud, out, ideas)


static func _line_health(eng: TycoonEngine, r: Dictionary) -> Dictionary:
	var rid: String = r["id"]
	var fleet: Array = eng.state["vehicles"].filter(func(v: Dictionary) -> bool: return v["route_id"] == rid)
	var net: int = int(r["last_rev"]) - int(r["last_cost"])
	var cut: bool = r["status"] == "broken"
	var wait_pct: int = roundi(100.0 * float(r["last_waits"]) / float(300 * maxi(1, fleet.size())))
	var plat_pct: int = roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * maxi(1, fleet.size())))
	var losing: bool = net < 0 and (int(r["last_rev"]) > 0 or int(r["last_cost"]) > 0)
	var mixed: bool = Renew.mixed(fleet)
	var sev: int = 4 if cut else (3 if (plat_pct >= 15 or wait_pct >= 25) else (2 if losing else (1 if mixed else 0)))
	return {"route": r, "fleet": fleet, "net": net, "cut": cut, "wait_pct": wait_pct, "plat_pct": plat_pct, "losing": losing, "mixed": mixed, "sev": sev}


# 승강장 정체·과다 대기·저평가 상태인 내 역을 심각도 순으로 뽑는다
static func _troubled_stations(eng: TycoonEngine) -> Array:
	var plat_busy: Dictionary = {}
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] != "player":
			continue
		var cars_n: int = maxi(1, (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"]).size())
		var p_pct: int = roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * cars_n))
		if p_pct >= 15:
			for sid: String in r["station_ids"]:
				plat_busy[sid] = maxi(int(plat_busy.get(sid, 0)), p_pct)
	var out: Array = []
	for st: Dictionary in eng.state["stations"]:
		if st["owner_id"] != "player":
			continue
		var sid: String = st["id"]
		var wait: Dictionary = Hub.waiting(eng, st)
		var top_w: int = 0
		var sum_w: int = 0
		for c: String in wait:
			var q: int = int(wait[c])
			sum_w += q
			top_w = maxi(top_w, q)
		var p_pct: int = int(plat_busy.get(sid, 0))
		var score: int = int(st["rating"])
		if p_pct >= 15:
			out.append({"st": st, "sev": 3, "plat_issue": true, "why": _tr("UI_ST_PLAT_WAIT_PCT") % p_pct})
		elif top_w >= 160 or score < 35:
			out.append({"st": st, "sev": 3 if top_w >= 240 or score < 35 else 2, "plat_issue": false, "why": _tr("UI_ST_WAIT_RATING") % [sum_w, score]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["sev"]) > int(b["sev"]))
	return out


# 노선 한 줄. 누르면 그 자리에서 펼쳐져 원인과 바로 고치기가 나온다
static func _line_row(hud: HudController, info: Dictionary) -> Control:
	var eng: TycoonEngine = hud.engine
	var r: Dictionary = info["route"]
	var rid: String = r["id"]
	var fleet: Array = info["fleet"]
	var net: int = int(info["net"])
	var cut: bool = info["cut"]
	var wait_pct: int = int(info["wait_pct"])
	var plat_pct: int = int(info["plat_pct"])
	var losing: bool = info["losing"]
	var mixed: bool = info["mixed"]
	var look: String = r["mode"]
	if look == "road" and not fleet.is_empty() and GameData.get_vehicle_spec(fleet[0]["spec_id"])["carries"] != "pax":
		look = "truck"
	var ends: PackedStringArray = RouteSystem.display_name(eng, r).split(" – ")
	var names := HFlowContainer.new()
	names.add_theme_constant_override("h_separation", UiKit.SP_1)
	names.add_theme_constant_override("v_separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(UiKit.label(ends[0], "Strong"))
	names.add_child(LineMark.of(look, cut))
	if ends.size() > 1:
		names.add_child(UiKit.label(ends[1], "Strong"))
	var tinfo: Dictionary = Trade.route_summary(eng, r) if (r["mode"] == "sea" or r["mode"] == "air") else {}
	var note_txt: String = _tr("UI_LINE_BROKEN") if cut else _tr("UI_LINE_NOTE") % [fleet.size(), wait_pct]
	if not cut and r["mode"] == "sea" and not tinfo.is_empty():
		note_txt += " · " + (_tr("UI_PORT_LV_SHORT") % int(tinfo["min_port_level"]))
	elif not cut and r["mode"] == "air" and int(tinfo.get("hub_bonus_pct", 0)) > 0:
		note_txt += " · " + (_tr("UI_AIR_HUB_SHORT") % int(tinfo["hub_bonus_pct"]))
	var note: Label = UiKit.label(note_txt, "Dim", true)
	if cut or wait_pct >= 25 or plat_pct >= 15 or bool(tinfo.get("typhoon", false)) or String(tinfo.get("congested_port", "")) != "":
		note.add_theme_color_override("font_color", UiKit.BAD)
	var word_rows: Array = [names, note]
	# 색만으로 상태를 알리지 않고 아이콘+문구 배지를 붙여 문제를 바로 구별하게 한다
	var status_badge: Control = UiKit.badge(_tr("UI_BADGE_BROKEN"), UiKit.BAD, "alert") if cut else (
		UiKit.badge(_tr("UI_BADGE_PLAT_PCT") % plat_pct, UiKit.BAD, "alert") if plat_pct >= 15 else (
		UiKit.badge(_tr("UI_BADGE_SIG_PCT") % wait_pct, UiKit.BAD, "alert") if wait_pct >= 25 else (
		UiKit.badge(_tr("UI_BADGE_TYPHOON"), UiKit.BAD, "alert") if bool(tinfo.get("typhoon", false)) else (
		UiKit.badge(_tr("UI_BADGE_PORT_QUEUE"), UiKit.GOLD, "alert") if String(tinfo.get("congested_port", "")) != "" else (
		UiKit.badge(_tr("UI_BADGE_LOSS"), UiKit.BAD, "alert") if losing else (
		UiKit.badge(_tr("UI_BADGE_MIXED"), UiKit.GOLD, "wrench") if mixed else null))))))
	if status_badge != null:
		var badge_wrap := HBoxContainer.new()
		badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_wrap.add_child(status_badge)
		word_rows.append(badge_wrap)
	var words: VBoxContainer = UiKit.col(word_rows, UiKit.SP_1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var money: Label = UiKit.label(_signed(net), "Strong")
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money.add_theme_color_override("font_color", UiKit.signed_tone(float(net)))
	var mode_ic: TextureRect = UiKit.pic(HudController.MODE_ICONS[look], 20.0, LineMark.TONES[look])
	mode_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head: HBoxContainer = UiKit.row([mode_ic, words, money], UiKit.SP_2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wrap := PanelContainer.new()
	var open_now: bool = hud.open_line == rid
	var bg: Color = UiKit.RAISED if open_now else Color(1.0, 1.0, 1.0, 0.0)
	var border: Color = UiKit.BAD if int(info["sev"]) >= 3 and open_now else (UiKit.LINE if open_now else Color.TRANSPARENT)
	wrap.add_theme_stylebox_override("panel", UiKit.box(bg, UiKit.RAD_MD, UiKit.SP_2, border))
	var items: Array = [head]
	if open_now:
		items.append_array(_line_tools(hud, r, fleet, cut, wait_pct, plat_pct))
	wrap.add_child(UiKit.col(items, UiKit.SP_2))
	UiKit.on_tap(wrap, func() -> void:
		hud.open_line = "" if hud.open_line == rid else rid
		hud.refresh_panel.call_deferred())
	return wrap


static func _line_tools(hud: HudController, r: Dictionary, fleet: Array, cut: bool, wait_pct: int, plat_pct: int) -> Array:
	var eng: TycoonEngine = hud.engine
	var rid: String = r["id"]
	var items: Array = []
	var twin: Dictionary = BuildSystem.quote_double(eng, r)
	var jammed_double: bool = not (twin["tiles"] as Array).is_empty() and fleet.size() > 1 and int(r["last_waits"]) >= 75 * fleet.size()
	var is_mixed: bool = Renew.mixed(fleet)

	# 문제 진단 띠 + 그 자리에서 바로 고치기(UX-07)
	if cut:
		items.append(UiKit.alert_strip(_tr("UI_LINE_BROKEN"), UiKit.BAD, _tr("UI_A_FIND"), func() -> void: hud.focus_line(rid)))
	if plat_pct >= 5:
		var st_fix: Dictionary = _pick_expandable_station(eng, r)
		var plat_tone: Color = UiKit.BAD if plat_pct >= 15 else UiKit.GOLD
		if not st_fix.is_empty():
			var sid: String = st_fix["id"]
			var st_pos := Vector2(st_fix["x"], st_fix["y"])
			items.append(UiKit.alert_strip("%s %d%% · %s" % [_tr("UI_PLATFORM_WAIT"), plat_pct, Names.station(st_fix)], plat_tone, _tr("UI_ADD_PLATFORM") % Msg.money(int(GameData.COSTS["platform"])), _act(hud, {"type": "ADD_PLATFORM", "station_id": sid})))
			items.append(UiKit.button(_tr("UI_LOCATE_PLACE") % Names.station(st_fix), func() -> void:
				hud.minimap_jump_requested.emit(st_pos)
				hud.close_panel(), "", "map", true))
		else:
			items.append(UiKit.alert_strip("%s %d%% · %s" % [_tr("UI_PLATFORM_WAIT"), plat_pct, _tr("UI_PLATFORM_HINT")], plat_tone))
	if wait_pct >= 25:
		items.append(UiKit.alert_strip(_tr("UI_WAIT_MANY" if (twin["tiles"] as Array).is_empty() else "UI_WAIT_HINT"), UiKit.BAD))
	# 해운·항공 무역 정보: 태풍·항구 줄서기 경보, 항구 수심·크레인 증설(1→3단계), 허브 공항 환승 안내(B5)
	if r["mode"] == "sea" or r["mode"] == "air":
		var tinfo: Dictionary = Trade.route_summary(eng, r)
		if bool(tinfo["typhoon"]):
			items.append(UiKit.alert_strip(_tr("UI_TYPHOON_LINE_WARN"), UiKit.BAD))
		if bool(tinfo["fuel_surge"]):
			items.append(UiKit.alert_strip(_tr("UI_FUEL_LINE_WARN") % roundi(Trade.fuel_index(eng) * 100.0), UiKit.GOLD))
		if String(tinfo["congested_port"]) != "":
			var cst: Dictionary = eng._find_station(String(tinfo["congested_port"]))
			items.append(UiKit.alert_strip(_tr("UI_PORT_QUEUE_WARN") % Names.station(cst), UiKit.GOLD))
		if String(tinfo["upgradable_port"]) != "":
			var pst: Dictionary = eng._find_station(String(tinfo["upgradable_port"]))
			var plv: int = Trade.port_level(pst)
			var ucost: int = Trade.port_upgrade_cost(pst)
			var psid: String = String(pst["id"])
			items.append(UiKit.button(_tr("UI_PORT_UPGRADE_BTN") % [Names.station(pst), plv, plv + 1, Msg.money(ucost)], func() -> void:
				var res: Dictionary = Trade.cmd_upgrade_port(eng, eng.get_player(), psid)
				hud.toast(Msg.text(res["code"], res["args"]), "market" if res["ok"] else "alert")
				hud.refresh_panel(), "", "ship", true))
		if int(tinfo["hub_bonus_pct"]) > 0:
			items.append(UiKit.alert_strip(_tr("UI_AIR_HUB_INFO") % int(tinfo["hub_bonus_pct"]), UiKit.GOOD))

	var specs: Array = GameData.get_available_vehicles(r["mode"], int(eng.state["era"]), Lands.world(eng))
	if is_mixed:
		# 가장 새로운 차로 맞추기를 권한다. 단일 으뜸 단추 원칙을 지켜 jammed_double과 겹치지 않게 조정
		var newest: Dictionary = fleet[0]
		for v: Dictionary in fleet:
			if int(v["born"]) > int(newest["born"]):
				newest = v
		items.append(UiKit.alert_strip(_tr("UI_MIXED"), UiKit.GOLD, _tr("UI_MIXED_FIX"), func() -> void: hud.open_garage({"mode": r["mode"], "spec_id": newest["spec_id"], "cars": int(newest["cars"]), "route_id": rid}), "Primary"))

	# 기본 행동 2열 배치: 4열일 때 '추가·교체' 글자가 잘리던 문제 해소
	var acts: Array = [
		UiKit.tile(_tr("UI_ADD_OR_SWAP"), "", "plus", func() -> void: hud.open_garage({"mode": r["mode"], "spec_id": fleet[0]["spec_id"] if not fleet.is_empty() else specs[-1]["id"], "cars": int(fleet[0].get("cars", 0)) if not fleet.is_empty() else 0, "route_id": rid})),
		UiKit.tile(_tr("UI_A_FIND"), "", "map", func() -> void: hud.focus_line(rid))]
	if r["mode"] in ["rail", "hyperloop"]:
		acts.append(UiKit.tile(_tr("UI_A_DRIVE"), "", "drive", func() -> void: hud.start_drive(rid)))
	acts.append(UiKit.tile(_tr("UI_A_CLOSE"), "", "bulldoze", func() -> void: hud.ask(_tr("UI_CLOSE_LINE"), _tr("UI_CLOSE_LINE_B") % Msg.money(_resale(eng, fleet)), {"type": "DELETE_ROUTE", "route_id": rid})))
	items.append(UiKit.grid(2 if acts.size() == 4 else acts.size(), acts))

	if not (twin["tiles"] as Array).is_empty() and fleet.size() > 1:
		var price: String = Msg.money(int(twin["cost"]))
		var double_look: String = "Primary" if (jammed_double and not is_mixed) else ""
		items.append(UiKit.button(_tr("UI_DOUBLE_LINE") % price, func() -> void: hud.ask(_tr("UI_DOUBLE_LINE") % price, _tr("UI_DOUBLE_LINE_B") % (twin["tiles"] as Array).size(), {"type": "DOUBLE_LINE", "route_id": rid}, "Primary"), double_look, "track", true))
	var loop: Dictionary = BuildSystem.quote_loop(eng, r)
	if not (loop["tiles"] as Array).is_empty() and fleet.size() > 1:
		items.append(UiKit.button(_tr("UI_ADD_LOOP") % Msg.money(int(loop["cost"])), func() -> void: hud.ask(_tr("UI_ADD_LOOP") % Msg.money(int(loop["cost"])), _tr("UI_ADD_LOOP_B"), {"type": "ADD_LOOP", "route_id": rid}, "Primary"), "", "track", true))
	if fleet.any(func(v: Dictionary) -> bool: return v["state"] in ["waiting", "moving"]) and r["mode"] in ["rail", "hyperloop", "road"]:
		items.append(UiKit.button(_tr("UI_LINE_HOME"), func() -> void: hud.ask(_tr("UI_LINE_HOME"), _tr("UI_LINE_HOME_B"), {"type": "LINE_HOME", "route_id": rid}, "Primary"), "", "station", true))
	items.append(UiKit.switch(_tr("UI_WAIT_FULL"), r["wait_full"], _act(hud, {"type": "SET_WAIT_FULL", "route_id": rid, "on": not r["wait_full"]})))
	if fleet.size() > 1:
		var oldest: Dictionary = fleet[0]
		var resale_str: String = Msg.money(OpsSystem.resale_value(eng, oldest))
		var sell_txt: String = _tr("UI_SELL_ONE") % resale_str
		items.append(UiKit.button(sell_txt, func() -> void: hud.ask(sell_txt, _tr("UI_SELL_OLDEST_ASK") % resale_str, {"type": "SELL_VEHICLE", "vehicle_id": oldest["id"]}, "Danger"), "", "", true))
	return items


# 이 노선의 역 가운데 승강장을 늘릴 수 있는 내 역을 고른다(가장 붐비는 역 우선)
static func _pick_expandable_station(eng: TycoonEngine, r: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_load: int = -1
	for sid: String in r["station_ids"]:
		var st: Dictionary = eng._find_station(sid)
		if st.is_empty() or st["owner_id"] != "player":
			continue
		if not (st["kind"] == "rail" or st["kind"] == "hyperloop"):
			continue
		if Traffic.platform_count(st) >= Balance.PLATFORMS_MAX:
			continue
		var busy: int = Traffic.trains_at(eng, sid)
		if busy > best_load:
			best_load = busy
			best = st
	return best


# 추천 노선: 누르면 두 곳을 고른 채 견적이 뜬다
static func _ideas(hud: HudController, out: VBoxContainer, ideas: Array) -> void:
	out.add_child(UiKit.rule())
	out.add_child(UiKit.section_head(_tr("UI_IDEAS")))
	var list: VBoxContainer = UiKit.col([], UiKit.SP_1)
	for f: Dictionary in ideas:
		var names := HFlowContainer.new()
		names.add_theme_constant_override("h_separation", UiKit.SP_1)
		names.add_theme_constant_override("v_separation", 0)
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.add_child(UiKit.label(f["a"], "Strong"))
		names.add_child(LineMark.of(f["mode"]))
		names.add_child(UiKit.label(f["b"], "Strong"))
		var net_str: String = _signed(int(f["net"]))
		var words: VBoxContainer = UiKit.col([names, UiKit.label("%s · %s" % [_tr("UI_EST") % net_str, _tr("UI_PAYBACK") % roundi(f["payback"])], "Dim", true)], UiKit.SP_1)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic: TextureRect = UiKit.pic(HudController.MODE_ICONS[f["mode"]], 20.0, LineMark.TONES[f["mode"]])
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var arrow: TextureRect = UiKit.pic("next", 16.0, UiKit.DIM)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var line: HBoxContainer = UiKit.row([ic, words, arrow], UiKit.SP_2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var wrap := PanelContainer.new()
		wrap.custom_minimum_size.y = UiKit.TOUCH
		wrap.add_theme_stylebox_override("panel", UiKit.box(Color(1.0, 1.0, 1.0, 0.0), UiKit.RAD_MD, UiKit.SP_2))
		wrap.add_child(line)
		UiKit.on_tap(wrap, func() -> void: hud.idea_picked.emit(f["mode"], f["from"], f["to"]))
		if list.get_child_count() > 0:
			list.add_child(UiKit.rule())
		list.add_child(wrap)
	out.add_child(list)


static func _resale(eng: TycoonEngine, fleet: Array) -> int:
	var n: int = 0
	for v: Dictionary in fleet:
		n += OpsSystem.resale_value(eng, v)
	return n


# ===== 건설 =====
# 갈래마다 한 줄 안내 → 그림 단추 차례로 놓는다. 아직 못 쓰는 것은 언제 열리는지 적는다
static func _build(hud: HudController, out: VBoxContainer) -> void:
	var era: int = int(hud.engine.state["era"])
	var cash: int = int(hud.engine.get_player()["cash"])
	out.add_child(UiKit.tabs([["way", _tr("UI_TRACKS")], ["stop", _tr("UI_B_STOPS")], ["plant", _tr("UI_B_PLANTS")], ["fix", _tr("UI_OTHER")]], hud.build_page, func(p: String) -> void: hud.pick_page("build_page", p)))
	var items: Array = []
	match hud.build_page:
		"way":
			out.add_child(UiKit.summary_card(_tr("UI_BUILD_WAY_HEAD") % era, _tr("UI_PER_TILE") + " " + _tr("UI_CASH_HAVE") % Msg.money(cash), UiKit.SKY, "track"))
			for t: Array in [["track:rail", "UI_RAIL", "track", 1, "rail"], ["track:rail2", "UI_RAIL2", "track", 1, "rail2"], ["track:rail_tunnel", "UI_RAIL_TUNNEL", "track", 1, "tunnel_extra"], ["track:road", "UI_ROAD", "truck", 1, "road"], ["track:road_fast", "UI_ROAD_FAST", "truck", 2, "road_fast"], ["track:road_tunnel", "UI_ROAD_TUNNEL", "truck", 1, "tunnel_extra"], ["track:rail_fast", "UI_RAIL_FAST", "track", 3, "rail_fast"], ["track:hyperloop", "UI_TUBE", "tube", 5, "hyperloop"]]:
				var cost: int = int(GameData.COSTS["rail"]) + int(GameData.COSTS["rail_double"]) if t[4] == "rail2" else int(GameData.COSTS[t[4]])
				items.append(_tool(hud, t[0], _tr(t[1]), Msg.money(cost), t[2], int(t[3])))
			out.add_child(UiKit.grid(2, items))
		"stop":
			out.add_child(UiKit.summary_card(_tr("UI_STATIONS"), _tr("UI_BUILD_STOP_HINT"), UiKit.SKY, "station"))
			for t: Array in [["rail", "UI_ST_RAIL", "station", 1], ["road", "UI_ST_ROAD", "truck", 1], ["port", "UI_ST_PORT", "ship", 1], ["airport", "UI_ST_AIR", "plane", 2], ["hyperloop", "UI_ST_TUBE", "tube", 5]]:
				items.append(_tool(hud, "station:" + t[0], _tr(t[1]), Msg.money(int(GameData.COSTS["stations"][t[0]])), t[2], int(t[3])))
			out.add_child(UiKit.grid(2, items))
		"plant":
			out.add_child(UiKit.summary_card(_tr("UI_NEW_PLANT"), _tr("UI_BUILD_PLANT_HINT"), UiKit.SKY, "plant"))
			for kind: String in GameData.INDUSTRIES:
				var def: Dictionary = GameData.INDUSTRIES[kind]
				if int(def["era"]) <= era and String(def.get("world", "earth")) == Lands.world(hud.engine):
					items.append(_tool(hud, "plant:" + kind, Names.t(def["name"]), Msg.money(int(def["fund"])), "plant", 1))
			out.add_child(UiKit.grid(2, items))
		"fix":
			var undo_n: int = (hud.engine.state["undo_stack"] as Array).size()
			out.add_child(UiKit.summary_card(_tr("UI_OTHER"), _tr("UI_BUILD_FIX_UNDO") % undo_n, UiKit.SKY, "bulldoze"))
			var undo_btn: Button = UiKit.tile(_tr("UI_UNDO"), _tr("UI_UNDO_LEFT") % undo_n if undo_n > 0 else _tr("UI_NONE"), "undo", _act(hud, {"type": "UNDO"}))
			undo_btn.disabled = undo_n == 0
			items = [_tool(hud, "bulldoze", _tr("UI_BULLDOZE"), _tr("UI_BULLDOZE_NOTE"), "bulldoze", 1), undo_btn]
			out.add_child(UiKit.grid(2, items))


static func _tool(hud: HudController, id: String, text: String, note: String, icon_name: String, era: int) -> Button:
	var open_now: bool = int(hud.engine.state["era"]) >= era
	var b: Button = UiKit.tile(text, note if open_now else _tr("UI_FROM_YEAR") % int(TitleScreen.ERAS[era]), icon_name, func() -> void: hud.start_tool(id))
	b.disabled = not open_now
	return b


# ===== 회사 =====
static func _company(hud: HudController, out: VBoxContainer) -> void:
	out.add_child(UiKit.tabs([["report", _tr("UI_C_REPORT")], ["money", _tr("UI_C_MONEY")], ["rivals", _tr("UI_RIVALS")], ["brand", _tr("UI_C_BRAND")]], hud.co_page, func(p: String) -> void: hud.pick_page("co_page", p)))
	match hud.co_page:
		"report": _report(hud, out)
		"money": _money(hud, out)
		"rivals": _rivals(hud, out)
		"brand": _brand(hud, out)


# 회사 로고 도형(12종)과 색을 고르는 화면(터치 44pt 이상, 간격 8pt, 색 외 체크 표시 병기)
static func _brand(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var cur_shape: String = LogoModels.shape_of(me)
	var cur_col: Color = LogoModels.color_of(me)
	var preview_row: HBoxContainer = UiKit.row([
		LogoModels.make_badge(cur_shape, cur_col, 56.0),
		UiKit.col([
			UiKit.label(Names.company(me), "Subhead", true),
			UiKit.label(_tr(LogoModels.label_key(cur_shape)), "Strong", true),
			UiKit.label(_tr("UI_BRAND_HINT"), "Dim", true)
		], UiKit.SP_1)
	], UiKit.SP_3)
	out.add_child(UiKit.card([preview_row]))
	out.add_child(UiKit.section_head(_tr("UI_BRAND_SHAPES")))
	var shape_btns: Array = []
	for sid: String in LogoModels.SHAPES:
		var picked: bool = sid == cur_shape
		var b := Button.new()
		b.name = "Logo_" + sid
		b.theme_type_variation = "TabOn" if picked else "Tab"
		b.custom_minimum_size = Vector2(44.0, 64.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = _tr(LogoModels.label_key(sid))
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 2)
		inner.add_child(LogoModels.make_badge(sid, cur_col, 32.0))
		var cap: Label = UiKit.label(("✓ " if picked else "") + _tr(LogoModels.label_key(sid)), "Dim")
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.clip_text = true
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(cap)
		b.add_child(inner)
		var chosen_s: String = sid
		b.pressed.connect(func() -> void:
			if LogoModels.set_company_brand(eng, "player", chosen_s, cur_col):
				hud.refresh_panel())
		shape_btns.append(b)
	out.add_child(UiKit.grid(3 if hud._portrait else 4, shape_btns))
	out.add_child(UiKit.section_head(_tr("UI_BRAND_COLORS")))
	var col_btns: Array = []
	for i: int in range(LogoModels.COLORS.size()):
		var c: Color = LogoModels.COLORS[i]
		var same: bool = c.is_equal_approx(cur_col)
		var b := Button.new()
		b.name = "BrandColor_%d" % i
		b.theme_type_variation = "TabOn" if same else "Tab"
		b.custom_minimum_size = Vector2(44.0, 44.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = "✓" if same else ""
		var sw := ColorRect.new()
		sw.color = c
		sw.custom_minimum_size = Vector2(24.0, 24.0)
		sw.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		sw.offset_left = -12.0; sw.offset_right = 12.0; sw.offset_top = -12.0; sw.offset_bottom = 12.0
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
		if same:
			var chk: Label = UiKit.label("✓", "Strong")
			chk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			chk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			chk.add_theme_color_override("font_color", Color.WHITE)
			chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(chk)
			b.text = ""
		var chosen_c: Color = c
		b.pressed.connect(func() -> void:
			if LogoModels.set_company_brand(eng, "player", cur_shape, chosen_c):
				hud.refresh_panel())
		col_btns.append(b)
	out.add_child(UiKit.grid(4, col_btns))


# 회사 실적: 돈이 왜 늘고 줄었는지(건설비·부속사업·임원급여·적자노선 포함) 한눈에 답한다(UX-05, UX-31)
static func _report(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var rep: Dictionary = me["report"]
	var worth_val: int = eng.get_valuation(me)
	var cash_val: int = int(me["cash"])
	var staff_pay: int = _monthly_staff_pay(eng)

	if rep.is_empty():
		# 첫 달 결산 전: 빈 화면에서도 다음 할 일을 바로 제시한다(UX-31, UX-39: 유지비 0원은 -$0 대신 $0)
		out.add_child(UiKit.summary_card(_tr("UI_CO_FIRST_MONTH"), _tr("UI_CO_VAL_CASH") % [Msg.money(worth_val), Msg.money(cash_val)], UiKit.SKY, "company"))
		var has_line: bool = (eng.state["routes"] as Array).any(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
		if has_line:
			out.add_child(UiKit.empty(_tr("UI_NO_REPORT"), _tr("UI_CO_SPEEDUP_HINT"), _tr("UI_CO_SPEEDUP_BTN"), func() -> void: hud.speed_selected.emit(4)))
		else:
			out.add_child(UiKit.empty(_tr("UI_NO_REPORT"), _tr("UI_CO_FIRST_LINE_HINT"), _tr("UI_NEW_LINE"), func() -> void: hud.start_tool("line")))
		var upkeep_est: int = FinanceSystem.monthly_upkeep(eng, "player")
		out.add_child(UiKit.card([
			UiKit.stat(_tr("UI_WORTH"), Msg.money(worth_val), UiKit.GOLD),
			UiKit.stat(_tr("UI_FIRM_CASH"), Msg.money(cash_val), UiKit.BAD if cash_val < 0 else UiKit.TEXT),
			UiKit.stat(_tr("UI_CREDIT"), String(me["credit_rating"])),
			UiKit.stat(_tr("UI_FIRM_FLEET_COST"), _neg_or_zero(upkeep_est), UiKit.DIM)
		]))
		return

	var rev: int = int(rep["rev"])
	var side: int = int(rep.get("side", 0))
	var run: int = int(rep["run"])
	var upkeep: int = int(rep["upkeep"])
	var interest: int = int(rep["interest"])
	var build: int = int(rep.get("build", 0))
	var net: int = int(rep["net"])
	var cash_delta: int = net + side - build
	var losing_lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player" and int(r["last_rev"]) - int(r["last_cost"]) < 0)
	losing_lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (int(a["last_rev"]) - int(a["last_cost"])) < (int(b["last_rev"]) - int(b["last_cost"])))

	# 1단: 한 줄 답 — 영업 순이익과 실제 현금 증감의 가장 큰 까닭을 바로 말한다
	var verdict: String
	var detail: String
	var tone: Color
	var icon_name: String
	if net < 0:
		verdict = _tr("UI_CO_LOSS_HEAD") % _signed(net)
		detail = _tr("UI_CO_TOP_DRAIN") % _top_drain_label(run, upkeep, interest, build, side)
		if not losing_lines.is_empty():
			detail += _tr("UI_CO_LOSING_MORE") % losing_lines.size()
		tone = UiKit.BAD
		icon_name = "alert"
	elif cash_delta < 0:
		verdict = _tr("UI_CO_INVEST_HEAD") % [_signed(net), _signed(cash_delta)]
		detail = _tr("UI_CO_INVEST_DETAIL") % _top_drain_label(run, upkeep, interest, build, side)
		tone = UiKit.GOLD
		icon_name = "company"
	else:
		verdict = _tr("UI_CO_PROFIT_HEAD") % _signed(net)
		detail = _tr("UI_CO_PROFIT_DETAIL") % [_signed(cash_delta), String(me["credit_rating"])]
		tone = UiKit.GOOD
		icon_name = "check"
	out.add_child(UiKit.summary_card(verdict, detail, tone, icon_name))

	# 2단: 할 수 있는 일 — 자금·상세 정보 바로가기 + 적자 노선 TOP 3 바로가기(UX-05, UX-17)
	var quick: Array = []
	if cash_val < 50000 or net < 0:
		quick.append(UiKit.button(_tr("UI_C_MONEY"), func() -> void: hud.pick_page("co_page", "money"), "Primary" if cash_val < 0 else "", "company", true))
	quick.append(UiKit.button(_tr("UI_INFO_FIRMS"), func() -> void: _open_firm_info(hud, "player"), "", "paper", true))
	out.add_child(UiKit.row(quick, UiKit.SP_2))

	if not losing_lines.is_empty():
		out.add_child(UiKit.section_head(_tr("UI_CO_LOSING_SEC")))
		for r: Dictionary in losing_lines.slice(0, 3):
			var rid: String = r["id"]
			var r_net: int = int(r["last_rev"]) - int(r["last_cost"])
			var tail: Label = UiKit.label(_signed(r_net), "Strong")
			tail.add_theme_color_override("font_color", UiKit.BAD)
			out.add_child(UiKit.row_button(RouteSystem.display_name(eng, r), _tr("UI_CO_TAP_LINE"), func() -> void:
				hud.open_line = rid
				hud.open_tab = ""
				hud.toggle_panel("lines"), UiKit.pic("alert", 18.0, UiKit.BAD), tail))

	# 3단: 자세한 숫자 — 회사 가치 추이 + 전체 수지(InfoPanel과 부호·색 통일, UX-05)
	var worth: Label = UiKit.label(Msg.money(worth_val), "Number")
	var credit: VBoxContainer = UiKit.col([UiKit.label(_tr("UI_CREDIT"), "Dim"), UiKit.label(me["credit_rating"], "Number")], 0)
	credit.size_flags_horizontal = Control.SIZE_SHRINK_END
	var overview_rows: Array = [UiKit.row([UiKit.col([UiKit.label(_tr("UI_WORTH"), "Dim"), worth], 0), credit])]
	if (me["worth_history"] as Array).size() >= 2:
		var line := Sparkline.new()
		line.values = me["worth_history"]
		line.custom_minimum_size = Vector2(0, 44)
		overview_rows.append(line)
	out.add_child(UiKit.card(overview_rows))

	out.add_child(UiKit.section_head(_tr("UI_LAST_MONTH")))
	var ledger: Array = build_ledger_rows(rep, staff_pay)
	ledger.append(UiKit.rule())
	ledger.append(UiKit.stat(_tr("UI_NET"), _signed(net), UiKit.signed_tone(float(net))))
	ledger.append(UiKit.stat(_tr("UI_CO_CASH_DELTA"), _signed(cash_delta), UiKit.signed_tone(float(cash_delta))))
	ledger.append(UiKit.stat(_tr("UI_FIRM_CASH"), Msg.money(cash_val), UiKit.BAD if cash_val < 0 else UiKit.TEXT))
	out.add_child(UiKit.card(ledger))


# Panels._report와 InfoPanel._firm_books가 같은 부호·색 규칙을 쓰도록 공용 수지 막대를 만든다(UX-05)
static func build_ledger_rows(rep: Dictionary, staff_pay: int = 0) -> Array:
	var rev: int = int(rep.get("rev", 0))
	var side: int = int(rep.get("side", 0))
	var run: int = int(rep.get("run", 0))
	var upkeep: int = int(rep.get("upkeep", 0))
	var interest: int = int(rep.get("interest", 0))
	var build: int = int(rep.get("build", 0))
	var entries: Array = [
		[_tr("UI_REV"), rev, UiKit.GOOD, true],
		[_tr("UI_FIRM_SIDE"), side, UiKit.GOOD if side >= 0 else UiKit.BAD, false],
		[_tr("UI_FIRM_RUN"), -run, UiKit.BAD, false],
		[_tr("UI_FIRM_UPKEEP"), -upkeep, UiKit.BAD, false],
		[_tr("UI_FIRM_INTEREST"), -interest, UiKit.BAD, false],
		[_tr("UI_FIRM_BUILD"), -build, UiKit.GOLD, false]
	]
	var top: float = 1.0
	for e: Array in entries:
		top = maxf(top, absf(float(e[1])))
	var rows: Array = []
	for e: Array in entries:
		var val: int = int(e[1])
		if val == 0 and not bool(e[3]):
			continue
		rows.append(UiKit.meter(e[0], absf(float(val)), top, _signed(val), e[2]))
	if staff_pay > 0:
		rows.append(UiKit.stat(_tr("UI_CO_STAFF_PAY"), "-" + Msg.money(staff_pay), UiKit.DIM))
	return rows


static func _monthly_staff_pay(eng: TycoonEngine) -> int:
	var seats: Dictionary = Ext.data(eng, "staff").get("seats", {})
	var total: int = 0
	for seat: String in seats:
		total += int(Ext.MODULES["staff"].pay_of(eng, seats[seat]))
	return total


static func _top_drain_label(run: int, upkeep: int, interest: int, build: int, side: int) -> String:
	var items: Array = [
		[_tr("UI_FIRM_BUILD"), build],
		[_tr("UI_FIRM_RUN"), run],
		[_tr("UI_FIRM_UPKEEP"), upkeep],
		[_tr("UI_FIRM_INTEREST"), interest],
		[_tr("UI_FIRM_SIDE"), maxi(0, -side)]
	]
	items.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	return "%s -%s" % [items[0][0], Msg.money(int(items[0][1]))]


# 자금: 대출·채권 월 이자 부담을 단추 바로 아래에 밝혀 예측 가능하게 한다(UX-30, UX-22)
static func _money(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var cash: int = int(me["cash"])
	var loan: int = int(me["loan"])
	var spare: int = maxi(0, FinanceSystem.loan_limit(eng, me) - loan)
	var total_debt: int = FinanceSystem.debt(me)
	var apr: float = float(Balance.RATING_APR[me["credit_rating"]])
	var perk_int: float = Perks.mult(eng, "player", "interest")
	var cur_interest: int = int(float(loan) * apr / 12.0 * perk_int)
	for b: Dictionary in me["bonds"]:
		cur_interest += int(float(b["principal"]) * float(b["rate"]) / 12.0)
	var loan_step_mo: int = int(100000.0 * apr / 12.0 * perk_int)
	var bond_limit: int = FinanceSystem.bond_limit(eng, me)
	var bond: int = mini(bond_limit, 500000)
	var bond_rate: float = apr + Balance.BOND_SPREAD
	var bond_mo: int = int(float(maxi(bond, Balance.BOND_MIN)) * bond_rate / 12.0)
	var worth: int = eng.get_valuation(me)

	# 1단: 한 줄 답
	if cash < 0 or String(me["credit_rating"]) == "B":
		out.add_child(UiKit.summary_card(_tr("UI_FIN_WARN_HEAD") % String(me["credit_rating"]), _tr("UI_FIN_DEBT_INT") % [Msg.money(total_debt), _neg_or_zero(cur_interest)], UiKit.BAD, "alert"))
	elif total_debt == 0:
		out.add_child(UiKit.summary_card(_tr("UI_FIN_FREE_HEAD") % String(me["credit_rating"]), _tr("UI_FIN_FREE_DETAIL") % [Msg.money(spare), apr * 100.0], UiKit.GOOD, "check"))
	else:
		out.add_child(UiKit.summary_card(_tr("UI_FIN_DEBT_HEAD") % [Msg.money(total_debt), _neg_or_zero(cur_interest)], _tr("UI_FIN_DEBT_DETAIL") % [String(me["credit_rating"]), apr * 100.0], UiKit.SKY, "company"))

	# 2단: 대출·채권·주식 상장 (할 수 있는 일 + 월 이자 안내)
	var borrow_btn: Button = UiKit.button(_tr("UI_BORROW"), _act(hud, {"type": "TAKE_LOAN", "amount": 100000}), "", "", true)
	borrow_btn.disabled = spare <= 0
	var repay_btn: Button = UiKit.button(_tr("UI_REPAY"), _act(hud, {"type": "REPAY_LOAN", "amount": 100000}), "", "", true)
	repay_btn.disabled = loan <= 0 or cash <= 0
	out.add_child(UiKit.card([
		UiKit.meter(_tr("UI_LOAN"), float(loan), float(maxi(1, loan + spare)), Msg.money(loan), UiKit.SKY),
		UiKit.stat(_tr("UI_LOAN_ROOM"), Msg.money(spare)),
		UiKit.row([borrow_btn, repay_btn], UiKit.SP_2),
		UiKit.label(_tr("UI_FIN_LOAN_HINT") % [Msg.money(loan_step_mo), apr * 100.0], "Dim", true)
	]))

	var bond_count: int = (me["bonds"] as Array).size()
	var bond_btn: Button = UiKit.button(_tr("UI_BOND") % Msg.money(bond), _act(hud, {"type": "ISSUE_BOND", "principal": bond}), "", "", true)
	bond_btn.disabled = bond < Balance.BOND_MIN or bond_count >= Balance.BOND_MAX_COUNT
	out.add_child(UiKit.card([
		UiKit.stat(_tr("UI_BOND_ROOM"), "%s (%d / %d)" % [Msg.money(bond_limit), bond_count, Balance.BOND_MAX_COUNT]),
		bond_btn,
		UiKit.label(_tr("UI_FIN_BOND_HINT") % [Msg.money(bond_mo), bond_rate * 100.0, Balance.BOND_MONTHS], "Dim", true)
	]))

	if not me["is_public"]:
		var ipo_ready: bool = worth >= Balance.IPO_MIN_WORTH
		var ipo_btn: Button = UiKit.button(_tr("UI_IPO"), func() -> void: hud.ask(_tr("UI_IPO"), _tr("UI_IPO_ASK"), {"type": "LAUNCH_IPO", "float_pct": 30}, "Primary"), "Primary" if ipo_ready else "", "", true)
		ipo_btn.disabled = not ipo_ready
		var ipo_rows: Array = [
			UiKit.meter(_tr("UI_IPO"), float(mini(worth, Balance.IPO_MIN_WORTH)), float(Balance.IPO_MIN_WORTH), "%s / %s" % [Msg.money(worth), Msg.money(Balance.IPO_MIN_WORTH)], UiKit.GOOD if ipo_ready else UiKit.GOLD),
			UiKit.label(_tr("UI_IPO_B") % Msg.money(Balance.IPO_MIN_WORTH), "Dim", true),
			ipo_btn
		]
		out.add_child(UiKit.card(ipo_rows))
	else:
		var buyback_btn: Button = UiKit.button(_tr("UI_BUYBACK"), _act(hud, {"type": "BUYBACK_SHARES", "percent": 5}), "", "", true)
		buyback_btn.disabled = int(me["shareholders"].get("public", 0)) <= 0
		var sell_btn: Button = UiKit.button(_tr("UI_SELL_SHARE"), _act(hud, {"type": "SECONDARY_OFFERING", "percent": 5}), "", "", true)
		sell_btn.disabled = int(me["shareholders"].get("self", 0)) - 5 < Balance.FOUNDER_MIN_STAKE
		out.add_child(UiKit.card([
			UiKit.stat(_tr("UI_SHARE"), "$%.2f" % float(me["share_price"])),
			UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % int(me["shareholders"]["self"])),
			UiKit.row([buyback_btn, sell_btn], UiKit.SP_2)
		]))


static func _rivals(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var my_val: int = eng.get_valuation(me)
	var top: float = 1.0
	var firms: Array = eng.state["companies"].filter(func(c: Dictionary) -> bool: return c["active"] or c["is_human"])
	firms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return eng.get_valuation(a) > eng.get_valuation(b))
	for c: Dictionary in firms:
		top = maxf(top, float(eng.get_valuation(c)))

	# 1단: 한 줄 답 — 업계 순위와 1위/2위와의 격차
	if firms.size() < 2:
		out.add_child(UiKit.summary_card(_tr("UI_RIVAL_SOLO"), _tr("UI_NO_RIVALS"), UiKit.SKY, "company"))
	else:
		var my_rank: int = 1
		for i: int in range(firms.size()):
			if firms[i]["is_human"]:
				my_rank = i + 1
				break
		if my_rank == 1:
			var runner: Dictionary = firms[1]
			var lead: int = my_val - eng.get_valuation(runner)
			out.add_child(UiKit.summary_card(_tr("UI_RIVAL_FIRST") % Msg.money(my_val), _tr("UI_RIVAL_LEAD") % [Names.company(runner), Msg.money(lead)], UiKit.GOOD, "check"))
		else:
			var leader: Dictionary = firms[0]
			var gap_v: int = eng.get_valuation(leader) - my_val
			out.add_child(UiKit.summary_card(_tr("UI_RIVAL_RANK") % [my_rank, firms.size()], _tr("UI_RIVAL_BEHIND") % [Names.company(leader), Msg.money(gap_v)], UiKit.GOLD, "company"))

	# 2단: 전체 순위 비교
	var rank_rows: Array = []
	for c: Dictionary in firms:
		rank_rows.append(UiKit.meter(Names.company(c), float(eng.get_valuation(c)), top, Msg.money(eng.get_valuation(c)), UiKit.GOLD if c["is_human"] else UiKit.SKY))
	out.add_child(UiKit.card(rank_rows))

	# 3단: 경쟁사별 상세와 주식 거래·인수
	for c: Dictionary in eng.state["companies"]:
		if c["is_human"]:
			continue
		var cid: String = c["id"]
		var held: int = int(c["shareholders"].get("player", 0))
		var r_val: int = eng.get_valuation(c)
		var card_rows: Array = []
		var r_badge: Control = LogoModels.make_badge(LogoModels.shape_of(c), LogoModels.color_of(c), 28.0)
		var head: Control = UiKit.row([r_badge, UiKit.label(Names.company(c), "Strong", true)], UiKit.SP_2)
		if RivalSystem.PERSONA.has(c["persona"]):
			var who: String = RivalSystem.PERSONA[c["persona"]]["who"]
			var mood: int = int(c.get("mood", 0))
			var face: Portrait = Portrait.make(who, 48.0)
			face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			head = UiKit.row([face, UiKit.col([head, UiKit.label("%s · %s" % [Cast.t(Cast.PEOPLE[who]["name"]), _tr("UI_MOOD_" + ("WARM" if mood > 0 else ("COLD" if mood < 0 else "PLAIN")))], "Dim", true)], UiKit.SP_1)], UiKit.SP_2)
		card_rows.append(head)
		if not c["active"]:
			card_rows.append(UiKit.badge(_tr("UI_CLOSED"), UiKit.DIM))
		else:
			card_rows.append(UiKit.stat(_tr("UI_WORTH"), _tr("UI_FIRM_VS_V") % [Msg.money(r_val), Msg.money(my_val)], UiKit.GOOD if my_val >= r_val else UiKit.BAD))
			card_rows.append(VersusBar.make(float(r_val), float(my_val), c.get("color", UiKit.SKY)))
			if c["is_public"]:
				var buy_price: int = FinanceSystem.trade_quote(eng, c, 10)
				var buy_btn: Button = UiKit.button("+10% " + Msg.money(buy_price), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": 10}), "", "", true)
				buy_btn.disabled = int(me["cash"]) < buy_price or (int(c["shareholders"].get("public", 0)) + int(c["shareholders"].get("self", 0))) < 10
				var sell_btn: Button = UiKit.button(_tr("UI_SELL"), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": -10}), "", "", true)
				sell_btn.disabled = held <= 0
				card_rows.append(UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % held))
				card_rows.append(UiKit.row([buy_btn, sell_btn], UiKit.SP_2))
				if held >= Balance.TAKEOVER_STAKE:
					card_rows.append(UiKit.button(_tr("UI_TAKEOVER"), func() -> void: hud.ask(_tr("UI_TAKEOVER"), _tr("UI_TAKEOVER_B") % Msg.money(FinanceSystem.takeover_price(eng, me, c)), {"type": "HOSTILE_TAKEOVER", "target_id": cid}), "Danger", "", true))
			card_rows.append(UiKit.button(_tr("UI_RIVAL_COMPARE"), func() -> void: _open_firm_info(hud, cid), "Ghost", "paper", true))
		out.add_child(UiKit.card(card_rows))


static func _open_firm_info(hud: HudController, firm_id: String) -> void:
	hud.open_tab = ""
	hud.toggle_panel("world")
	hud.world_page = "info"
	hud.info_page = "firms"
	hud.info_firm = firm_id
	hud.refresh_panel()


# ===== 세계 =====
# 시스템 조작은 상단 [메뉴]로 승격하고(UX-17), 세계 창은 경기·보조금·신문·소식 중심으로 정리한다
static func _world(hud: HudController, out: VBoxContainer) -> void:
	if hud.world_page != "info" or hud.info_page == "":
		out.add_child(UiKit.tabs([["news", _tr("UI_W_NEWS")], ["info", _tr("UI_W_INFO")]], hud.world_page, func(p: String) -> void: hud.pick_page("world_page", p)))
	if hud.world_page == "info":
		InfoPanel.fill(hud, out)
		return
	var eng: TycoonEngine = hud.engine
	var phase: String = String(eng.state["economy_phase"])
	var eco_mult: float = float(Balance.ECONOMY_MULT.get(phase, 1.0))
	var subs: Array = eng.state["subsidies"]
	var open_subs: int = subs.filter(func(s: Dictionary) -> bool: return s["awarded_to"] == "").size()

	# 1단: 한 줄 답 — 경기·날씨·운임 영향과 보조금 기회
	var eco_pct: String = "%+.0f%%" % ((eco_mult - 1.0) * 100.0) if absf(eco_mult - 1.0) >= 0.005 else "0%"
	var eco_tone: Color = UiKit.GOOD if eco_mult > 1.005 else (UiKit.BAD if eco_mult < 0.995 else UiKit.SKY)
	var verdict: String = "%s (%s) · %s" % [_tr("UI_ECO_" + phase.to_upper()), eco_pct, _tr("UI_WX_" + String(eng.state["weather"]).to_upper())]
	var sub_note: String = _tr("UI_WORLD_SUB_OPEN") % open_subs if open_subs > 0 else _tr("UI_WORLD_SUB_ACTIVE") % subs.size()
	out.add_child(UiKit.summary_card(verdict, sub_note, eco_tone, "world"))

	# 2단: 할 수 있는 일 — 신문 보기, 자료실 바로가기
	var has_paper: bool = not (Ext.data(eng, "press")["issues"] as Array).is_empty()
	var unread_paper: bool = Newspaper.unread(eng)
	var top_acts: Array = []
	if has_paper:
		top_acts.append(UiKit.button(_tr("UI_PRESS_OPEN"), func() -> void: hud.open_paper(), "Primary" if unread_paper else "", "paper", true))
	top_acts.append(UiKit.button(_tr("UI_W_INFO"), func() -> void: hud.pick_page("world_page", "info"), "", "goal", true))
	out.add_child(UiKit.row(top_acts, UiKit.SP_2))

	if not subs.is_empty():
		out.add_child(UiKit.section_head(_tr("UI_SUBSIDY")))
		var sub_rows: Array = []
		for s: Dictionary in subs:
			var who: String = _tr("UI_OPEN") if s["awarded_to"] == "" else (_tr("UI_MINE") if s["awarded_to"] == "player" else _tr("UI_RIVAL"))
			var st_tone: Color = UiKit.GOLD if s["awarded_to"] == "" else (UiKit.GOOD if s["awarded_to"] == "player" else UiKit.DIM)
			sub_rows.append(UiKit.stat("%s · %s" % [Names.cargo(s["cargo"]), who], _tr("UI_MONTHS") % int(s["months_left"]), st_tone))
		out.add_child(UiKit.card(sub_rows))

	# 세계 무역 시세 표(상위 5줄)·해운/항공 위험·5년 장기 계약(B5)
	_world_trade_section(hud, out)

	# 3단: 최근 소식
	out.add_child(UiKit.section_head(_tr("UI_NEWS")))
	var news_list: Array = eng.state["news"]
	if news_list.is_empty():
		out.add_child(UiKit.label(_tr("UI_WORLD_NEWS_EMPTY"), "Dim", true))
	else:
		var news_rows: Array = []
		for n: Dictionary in news_list.slice(0, 8):
			var day: Label = UiKit.label(n["date"], "Dim")
			day.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			day.custom_minimum_size.x = 64
			news_rows.append(UiKit.row([day, UiKit.label(Msg.text(n["code"], n["args"]), "", true)], UiKit.SP_2))
		out.add_child(UiKit.card(news_rows))

	# 보조 시스템 링크: 상단 [메뉴] 외에도 세계 창 하단에서 바로 접근 가능하게 유지
	out.add_child(UiKit.rule())
	out.add_child(UiKit.row([
		UiKit.button(_tr("UI_T_SETTINGS"), func() -> void: hud.open_title("settings"), "Ghost", "wrench", true),
		UiKit.button(_tr("UI_MAIN_MENU"), func() -> void: hud.open_title(), "Ghost", "goal", true)
	], UiKit.SP_2))
	# 개발용 단추는 명시 플래그(--debug-ui)가 있을 때만 노출한다(UX-17)
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--debug-ui"):
		out.add_child(UiKit.button("DEBUG: next era", _act(hud, {"type": "ADVANCE_ERA"})))


# 세계 창 무역 시세 상위 5줄·해운/항공 위험·5년 장기 계약 섹션(B5)
static func _world_trade_section(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var opps: Array = Trade.top_opportunities(eng, 5)
	if not opps.is_empty():
		out.add_child(UiKit.section_head(_tr("UI_TRADE_MARKET")))
		var rows: Array = []
		for o: Dictionary in opps:
			var left: String = "%s → %s · %s" % [_tr(String(o["from_name"])), _tr(String(o["to_name"])), Names.cargo(String(o["cargo"]))]
			var right: String = "+%d%% · %s/100t" % [int(o["spread_pct"]), Msg.money(int(o["margin_100"]))]
			rows.append(UiKit.stat(left, right, UiKit.GOOD if int(o["spread_pct"]) >= 60 else UiKit.GOLD))
		out.add_child(UiKit.card(rows))
		var ty: Dictionary = Trade.typhoon_info(eng)
		var fi: float = Trade.fuel_index(eng)
		if bool(ty.get("active", false)):
			out.add_child(UiKit.alert_strip(_tr("UI_WORLD_TYPHOON"), UiKit.BAD))
		if fi >= Trade.FUEL_SURGE_THRESH:
			out.add_child(UiKit.alert_strip(_tr("UI_WORLD_FUEL") % roundi(fi * 100.0), UiKit.GOLD))
	if not LinePlanner.is_big(eng):
		return
	var active: Array = Trade.active_contracts(eng)
	var offers: Array = Trade.offer_contracts(eng)
	if active.is_empty() and offers.is_empty():
		return
	out.add_child(UiKit.section_head(_tr("UI_LONG_CONTRACTS") % [active.size(), Trade.CONTRACT_MAX_ACTIVE, Trade.reputation(eng)]))
	for c: Dictionary in active:
		var cid: int = int(c["id"])
		var title: String = "%s · %s" % [Names.t(String(c["issuer_name"])), Names.cargo(String(c["cargo"]))]
		var prog: String = _tr("UI_CONTRACT_PROG") % [int(c["year_delivered"]), int(c["annual_tons"]), int(c["years_done"]) + 1, int(c["years_total"]), Msg.money(int(c["annual_bonus"]))]
		out.add_child(UiKit.card([
			UiKit.stat(title, prog, UiKit.GOOD if int(c["year_delivered"]) >= int(c["annual_tons"]) else UiKit.SKY),
			UiKit.button(_tr("UI_CONTRACT_DROP") % Msg.money(int(c["annual_penalty"])), func() -> void:
				var res: Dictionary = Trade.cmd_cancel_contract(eng, eng.get_player(), cid)
				hud.toast(Msg.text(res["code"], res["args"]), "info" if res["ok"] else "alert")
				hud.refresh_panel(), "", "", true)
		]))
	if active.size() < Trade.CONTRACT_MAX_ACTIVE:
		for o: Dictionary in offers.slice(0, 2):
			var oid: int = int(o["id"])
			var title: String = "%s · %s" % [Names.t(String(o["issuer_name"])), Names.cargo(String(o["cargo"]))]
			var detail: String = _tr("UI_CONTRACT_OFFER") % [int(o["annual_tons"]), int(o["years_total"]), Msg.money(int(o["annual_bonus"])), Msg.money(int(o["annual_penalty"]))]
			out.add_child(UiKit.card([
				UiKit.label(title, "Strong", true),
				UiKit.label(detail, "Dim", true),
				UiKit.button(_tr("UI_CONTRACT_SIGN"), func() -> void:
					var res: Dictionary = Trade.cmd_sign_contract(eng, eng.get_player(), oid)
					hud.toast(Msg.text(res["code"], res["args"]), "market" if res["ok"] else "alert")
					hud.refresh_panel(), "", "check", true)
			]))
