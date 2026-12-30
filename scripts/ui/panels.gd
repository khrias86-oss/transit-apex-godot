class_name Panels
extends RefCounted

# 옆 패널 네 개(노선·건설·회사·세계)의 내용. HudController가 열고 닫는다.

const MODES: Array = [["rail", "train"], ["road", "truck"], ["sea", "ship"], ["air", "plane"], ["hyperloop", "tube"]]


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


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
static func _lines(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	out.add_child(UiKit.button(_tr("UI_NEW_LINE"), func() -> void: hud.start_tool("line"), "Primary", "plus", true))
	var mine: Array = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	if mine.is_empty():
		out.add_child(UiKit.label(_tr("UI_NO_LINES"), "Dim", true))
	var list: VBoxContainer = UiKit.col([], 0)
	for r: Dictionary in mine:
		if list.get_child_count() > 0:
			list.add_child(UiKit.rule())
		list.add_child(_line_row(hud, r))
	if not mine.is_empty():
		out.add_child(list)
	var ideas: Array = LineIdeas.top(eng)
	if not ideas.is_empty():
		_ideas(hud, out, ideas)


# 노선 한 줄. 누르면 그 자리에서 펼쳐져 할 수 있는 일이 나온다
static func _line_row(hud: HudController, r: Dictionary) -> Control:
	var eng: TycoonEngine = hud.engine
	var rid: String = r["id"]
	var fleet: Array = eng.state["vehicles"].filter(func(v: Dictionary) -> bool: return v["route_id"] == rid)
	var net: int = int(r["last_rev"]) - int(r["last_cost"])
	var cut: bool = r["status"] == "broken"
	var wait_pct: int = roundi(100.0 * float(r["last_waits"]) / float(300 * maxi(1, fleet.size())))
	var plat_pct: int = roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * maxi(1, fleet.size())))
	var look: String = r["mode"]
	if look == "road" and not fleet.is_empty() and GameData.get_vehicle_spec(fleet[0]["spec_id"])["carries"] != "pax":
		look = "truck"
	var ends: PackedStringArray = RouteSystem.display_name(eng, r).split(" – ")
	var names := HFlowContainer.new()
	names.add_theme_constant_override("h_separation", 5)
	names.add_theme_constant_override("v_separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(UiKit.label(ends[0], "Strong"))
	names.add_child(LineMark.of(look, cut))
	if ends.size() > 1:
		names.add_child(UiKit.label(ends[1], "Strong"))
	var note: Label = UiKit.label(_tr("UI_LINE_BROKEN") if cut else _tr("UI_LINE_NOTE") % [fleet.size(), wait_pct], "Dim", true)
	if cut or wait_pct >= 25:
		note.modulate = UiKit.BAD
	var words: VBoxContainer = UiKit.col([names, note], 1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var money: Label = UiKit.label(Msg.money(net), "Strong")
	money.modulate = UiKit.GOOD if net >= 0 else UiKit.BAD
	var head: HBoxContainer = UiKit.row([UiKit.pic(HudController.MODE_ICONS[look], 20, LineMark.TONES[look]), words, money], 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wrap := PanelContainer.new()
	var open_now: bool = hud.open_line == rid
	wrap.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.05 if open_now else 0.0), 8, 8))
	var items: Array = [head]
	if open_now:
		items.append_array(_line_tools(hud, r, fleet, wait_pct, plat_pct))
	wrap.add_child(UiKit.col(items, 8))
	UiKit.on_tap(wrap, func() -> void:
		hud.open_line = "" if hud.open_line == rid else rid
		hud.refresh_panel.call_deferred())
	return wrap


static func _line_tools(hud: HudController, r: Dictionary, fleet: Array, wait_pct: int, plat_pct: int) -> Array:
	var eng: TycoonEngine = hud.engine
	var rid: String = r["id"]
	var items: Array = []
	if plat_pct >= 5:
		items.append(UiKit.stat(_tr("UI_PLATFORM_WAIT"), "%d%%" % plat_pct, UiKit.BAD if plat_pct >= 15 else UiKit.TEXT))
		items.append(UiKit.label(_tr("UI_PLATFORM_HINT"), "Dim", true))
	var twin: Dictionary = BuildSystem.quote_double(eng, r)
	if wait_pct >= 25:
		items.append(UiKit.label(_tr("UI_WAIT_MANY" if (twin["tiles"] as Array).is_empty() else "UI_WAIT_HINT"), "Dim", true))
	var specs: Array = GameData.get_available_vehicles(r["mode"], int(eng.state["era"]), Lands.world(eng))
	if Renew.mixed(fleet):
		# 가장 새로운 차로 맞추기를 권한다
		var newest: Dictionary = fleet[0]
		for v: Dictionary in fleet:
			if int(v["born"]) > int(newest["born"]):
				newest = v
		items.append(UiKit.label(_tr("UI_MIXED"), "Dim", true))
		items.append(UiKit.button(_tr("UI_MIXED_FIX"), func() -> void: hud.open_garage({"mode": r["mode"], "spec_id": newest["spec_id"], "cars": int(newest["cars"]), "route_id": rid}), "Primary"))
	var acts: Array = [
		UiKit.tile(_tr("UI_ADD_OR_SWAP"), "", "plus", func() -> void: hud.open_garage({"mode": r["mode"], "spec_id": fleet[0]["spec_id"] if not fleet.is_empty() else specs[-1]["id"], "cars": int(fleet[0].get("cars", 0)) if not fleet.is_empty() else 0, "route_id": rid})),
		UiKit.tile(_tr("UI_A_FIND"), "", "map", func() -> void: hud.focus_line(rid))]
	if r["mode"] in ["rail", "hyperloop"]:
		acts.append(UiKit.tile(_tr("UI_A_DRIVE"), "", "drive", func() -> void: hud.start_drive(rid)))
	acts.append(UiKit.tile(_tr("UI_A_CLOSE"), "", "bulldoze", func() -> void: hud.ask(_tr("UI_CLOSE_LINE"), _tr("UI_CLOSE_LINE_B") % Msg.money(_resale(eng, fleet)), {"type": "DELETE_ROUTE", "route_id": rid})))
	items.append(UiKit.grid(acts.size(), acts))
	if not (twin["tiles"] as Array).is_empty() and fleet.size() > 1:
		var price: String = Msg.money(int(twin["cost"]))
		var jammed: bool = int(r["last_waits"]) >= 75 * fleet.size()
		items.append(UiKit.button(_tr("UI_DOUBLE_LINE") % price, func() -> void: hud.ask(_tr("UI_DOUBLE_LINE") % price, _tr("UI_DOUBLE_LINE_B") % (twin["tiles"] as Array).size(), {"type": "DOUBLE_LINE", "route_id": rid}, "Primary"), "Primary" if jammed else "", "track"))
	var loop: Dictionary = BuildSystem.quote_loop(eng, r)
	if not (loop["tiles"] as Array).is_empty() and fleet.size() > 1:
		items.append(UiKit.button(_tr("UI_ADD_LOOP") % Msg.money(int(loop["cost"])), func() -> void: hud.ask(_tr("UI_ADD_LOOP") % Msg.money(int(loop["cost"])), _tr("UI_ADD_LOOP_B"), {"type": "ADD_LOOP", "route_id": rid}, "Primary"), "", "track"))
	if fleet.any(func(v: Dictionary) -> bool: return v["state"] in ["waiting", "moving"]) and r["mode"] in ["rail", "hyperloop", "road"]:
		items.append(UiKit.button(_tr("UI_LINE_HOME"), func() -> void: hud.ask(_tr("UI_LINE_HOME"), _tr("UI_LINE_HOME_B"), {"type": "LINE_HOME", "route_id": rid}, "Primary"), "", "station"))
	items.append(UiKit.switch(_tr("UI_WAIT_FULL"), r["wait_full"], _act(hud, {"type": "SET_WAIT_FULL", "route_id": rid, "on": not r["wait_full"]})))
	if fleet.size() > 1:
		var oldest: Dictionary = fleet[0]
		items.append(UiKit.button(_tr("UI_SELL_ONE") % Msg.money(OpsSystem.resale_value(eng, oldest)), _act(hud, {"type": "SELL_VEHICLE", "vehicle_id": oldest["id"]})))
	return items


# 추천 노선: 누르면 두 곳을 고른 채 견적이 뜬다
static func _ideas(hud: HudController, out: VBoxContainer, ideas: Array) -> void:
	out.add_child(UiKit.label(_tr("UI_IDEAS"), "Head"))
	var list: VBoxContainer = UiKit.col([], 0)
	for f: Dictionary in ideas:
		var names := HFlowContainer.new()
		names.add_theme_constant_override("h_separation", 5)
		names.add_theme_constant_override("v_separation", 0)
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.add_child(UiKit.label(f["a"], "Strong"))
		names.add_child(LineMark.of(f["mode"]))
		names.add_child(UiKit.label(f["b"], "Strong"))
		var words: VBoxContainer = UiKit.col([names, UiKit.label("%s, %s" % [_tr("UI_EST") % Msg.money(int(f["net"])), _tr("UI_PAYBACK") % roundi(f["payback"])], "Dim", true)], 1)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line: HBoxContainer = UiKit.row([UiKit.pic(HudController.MODE_ICONS[f["mode"]], 20, LineMark.TONES[f["mode"]]), words, UiKit.pic("next", 16, UiKit.DIM)], 10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var wrap := PanelContainer.new()
		wrap.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.0), 8, 8))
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
# 갈래마다 한 화면에 들어오는 그림 단추로 놓는다. 아직 못 쓰는 것은 언제 열리는지 적는다
static func _build(hud: HudController, out: VBoxContainer) -> void:
	var era: int = int(hud.engine.state["era"])
	out.add_child(UiKit.tabs([["way", _tr("UI_TRACKS")], ["stop", _tr("UI_B_STOPS")], ["plant", _tr("UI_B_PLANTS")], ["fix", _tr("UI_OTHER")]], hud.build_page, func(p: String) -> void: hud.pick_page("build_page", p)))
	var items: Array = []
	match hud.build_page:
		"way":
			for t: Array in [["track:rail", "UI_RAIL", "track", 1, "rail"], ["track:rail2", "UI_RAIL2", "track", 1, "rail2"], ["track:rail_tunnel", "UI_RAIL_TUNNEL", "track", 1, "tunnel_extra"], ["track:road", "UI_ROAD", "truck", 1, "road"], ["track:road_fast", "UI_ROAD_FAST", "truck", 2, "road_fast"], ["track:road_tunnel", "UI_ROAD_TUNNEL", "truck", 1, "tunnel_extra"], ["track:rail_fast", "UI_RAIL_FAST", "track", 3, "rail_fast"], ["track:hyperloop", "UI_TUBE", "tube", 5, "hyperloop"]]:
				var cost: int = int(GameData.COSTS["rail"]) + int(GameData.COSTS["rail_double"]) if t[4] == "rail2" else int(GameData.COSTS[t[4]])
				items.append(_tool(hud, t[0], _tr(t[1]), Msg.money(cost), t[2], int(t[3])))
			out.add_child(UiKit.grid(3, items))
			out.add_child(UiKit.label(_tr("UI_PER_TILE"), "Dim", true))
		"stop":
			for t: Array in [["rail", "UI_ST_RAIL", "station", 1], ["road", "UI_ST_ROAD", "truck", 1], ["port", "UI_ST_PORT", "ship", 1], ["airport", "UI_ST_AIR", "plane", 2], ["hyperloop", "UI_ST_TUBE", "tube", 5]]:
				items.append(_tool(hud, "station:" + t[0], _tr(t[1]), Msg.money(int(GameData.COSTS["stations"][t[0]])), t[2], int(t[3])))
			out.add_child(UiKit.grid(3, items))
		"plant":
			for kind: String in GameData.INDUSTRIES:
				var def: Dictionary = GameData.INDUSTRIES[kind]
				if int(def["era"]) <= era and String(def.get("world", "earth")) == Lands.world(hud.engine):
					items.append(_tool(hud, "plant:" + kind, Names.t(def["name"]), Msg.money(int(def["fund"])), "plant", 1))
			out.add_child(UiKit.grid(2, items))
		"fix":
			items = [_tool(hud, "bulldoze", _tr("UI_BULLDOZE"), "", "bulldoze", 1), UiKit.tile(_tr("UI_UNDO"), "", "undo", _act(hud, {"type": "UNDO"}))]
			out.add_child(UiKit.grid(2, items))


static func _tool(hud: HudController, id: String, text: String, note: String, icon_name: String, era: int) -> Button:
	var open_now: bool = int(hud.engine.state["era"]) >= era
	var b: Button = UiKit.tile(text, note if open_now else _tr("UI_FROM_YEAR") % int(TitleScreen.ERAS[era]), icon_name, func() -> void: hud.start_tool(id))
	b.disabled = not open_now
	return b


# ===== 회사 =====
static func _company(hud: HudController, out: VBoxContainer) -> void:
	out.add_child(UiKit.tabs([["report", _tr("UI_C_REPORT")], ["money", _tr("UI_C_MONEY")], ["rivals", _tr("UI_RIVALS")]], hud.co_page, func(p: String) -> void: hud.pick_page("co_page", p)))
	match hud.co_page:
		"report": _report(hud, out)
		"money": _money(hud, out)
		"rivals": _rivals(hud, out)


static func _report(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var rep: Dictionary = me["report"]
	var worth: Label = UiKit.label(Msg.money(eng.get_valuation(me)), "Number")
	var credit: VBoxContainer = UiKit.col([UiKit.label(_tr("UI_CREDIT"), "Dim"), UiKit.label(me["credit_rating"], "Number")], 0)
	credit.size_flags_horizontal = Control.SIZE_SHRINK_END
	out.add_child(UiKit.row([UiKit.col([UiKit.label(_tr("UI_WORTH"), "Dim"), worth], 0), credit]))
	if (me["worth_history"] as Array).size() >= 2:
		var line := Sparkline.new()
		line.values = me["worth_history"]
		line.custom_minimum_size = Vector2(0, 44)
		out.add_child(line)
	if rep.is_empty():
		out.add_child(UiKit.label(_tr("UI_NO_REPORT"), "Dim", true))
		return
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_tr("UI_LAST_MONTH"), "Head"))
	var top: float = maxf(1.0, float(rep["rev"]))
	for k: String in ["run", "upkeep", "interest"]:
		top = maxf(top, float(rep[k]))
	out.add_child(UiKit.meter(_tr("UI_REV"), float(rep["rev"]), top, Msg.money(rep["rev"]), UiKit.GOOD))
	for k: Array in [["UI_RUN", "run"], ["UI_UPKEEP", "upkeep"], ["UI_INTEREST", "interest"]]:
		out.add_child(UiKit.meter(_tr(k[0]), float(rep[k[1]]), top, Msg.money(-int(rep[k[1]])), UiKit.DIM))
	out.add_child(UiKit.rule())
	out.add_child(UiKit.stat(_tr("UI_NET"), Msg.money(rep["net"]), UiKit.GOOD if int(rep["net"]) >= 0 else UiKit.BAD))


static func _money(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var spare: int = FinanceSystem.loan_limit(eng, me) - int(me["loan"])
	out.add_child(UiKit.meter(_tr("UI_LOAN"), float(me["loan"]), float(maxi(1, int(me["loan"]) + maxi(0, spare))), Msg.money(int(me["loan"])), UiKit.SKY))
	out.add_child(UiKit.stat(_tr("UI_LOAN_ROOM"), Msg.money(maxi(0, spare))))
	out.add_child(UiKit.row([UiKit.button(_tr("UI_BORROW"), _act(hud, {"type": "TAKE_LOAN", "amount": 100000}), "", "", true), UiKit.button(_tr("UI_REPAY"), _act(hud, {"type": "REPAY_LOAN", "amount": 100000}), "", "", true)]))
	out.add_child(UiKit.rule())
	var limit: int = FinanceSystem.bond_limit(eng, me)
	var bond: int = mini(limit, 500000)
	var bond_btn: Button = UiKit.button(_tr("UI_BOND") % Msg.money(bond), _act(hud, {"type": "ISSUE_BOND", "principal": bond}))
	bond_btn.disabled = bond < Balance.BOND_MIN
	out.add_child(UiKit.stat(_tr("UI_BOND_ROOM"), Msg.money(limit)))
	out.add_child(bond_btn)
	out.add_child(UiKit.rule())
	if not me["is_public"]:
		out.add_child(UiKit.label(_tr("UI_IPO_B") % Msg.money(Balance.IPO_MIN_WORTH), "Dim", true))
		out.add_child(UiKit.button(_tr("UI_IPO"), func() -> void: hud.ask(_tr("UI_IPO"), _tr("UI_IPO_ASK"), {"type": "LAUNCH_IPO", "float_pct": 30}), "Primary" if eng.get_valuation(me) >= Balance.IPO_MIN_WORTH else ""))
	else:
		out.add_child(UiKit.stat(_tr("UI_SHARE"), "$%.2f" % float(me["share_price"])))
		out.add_child(UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % int(me["shareholders"]["self"])))
		out.add_child(UiKit.row([UiKit.button(_tr("UI_BUYBACK"), _act(hud, {"type": "BUYBACK_SHARES", "percent": 5}), "", "", true), UiKit.button(_tr("UI_SELL_SHARE"), _act(hud, {"type": "SECONDARY_OFFERING", "percent": 5}), "", "", true)]))


static func _rivals(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var top: float = 1.0
	var firms: Array = eng.state["companies"].filter(func(c: Dictionary) -> bool: return c["active"] or c["is_human"])
	firms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return eng.get_valuation(a) > eng.get_valuation(b))
	for c: Dictionary in firms:
		top = maxf(top, float(eng.get_valuation(c)))
	# 누가 앞서는지 한눈에
	for c: Dictionary in firms:
		out.add_child(UiKit.meter(Names.company(c), float(eng.get_valuation(c)), top, Msg.money(eng.get_valuation(c)), UiKit.GOLD if c["is_human"] else UiKit.DIM))
	if firms.size() < 2:
		out.add_child(UiKit.label(_tr("UI_NO_RIVALS"), "Dim", true))
	for c: Dictionary in eng.state["companies"]:
		if c["is_human"]:
			continue
		out.add_child(UiKit.rule())
		var held: int = int(c["shareholders"].get("player", 0))
		var head: Control = UiKit.label(Names.company(c), "Strong")
		if RivalSystem.PERSONA.has(c["persona"]):
			var who: String = RivalSystem.PERSONA[c["persona"]]["who"]
			var mood: int = int(c.get("mood", 0))
			head = UiKit.row([Portrait.make(who, 46.0), UiKit.col([head, UiKit.label("%s, %s" % [Cast.t(Cast.PEOPLE[who]["name"]), _tr("UI_MOOD_" + ("WARM" if mood > 0 else ("COLD" if mood < 0 else "PLAIN")))], "Dim", true)], 1)], 10)
		out.add_child(head)
		if not c["active"]:
			out.add_child(UiKit.label(_tr("UI_CLOSED"), "Dim"))
		elif c["is_public"]:
			var cid: String = c["id"]
			out.add_child(UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % held))
			out.add_child(UiKit.row([
				UiKit.button("+10% " + Msg.money(FinanceSystem.trade_quote(eng, c, 10)), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": 10}), "", "", true),
				UiKit.button(_tr("UI_SELL"), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": -10}), "", "", true)]))
			if held >= Balance.TAKEOVER_STAKE:
				out.add_child(UiKit.button(_tr("UI_TAKEOVER"), func() -> void: hud.ask(_tr("UI_TAKEOVER"), _tr("UI_TAKEOVER_B") % Msg.money(FinanceSystem.takeover_price(eng, me, c)), {"type": "HOSTILE_TAKEOVER", "target_id": cid}), "Danger"))


# ===== 세계 =====
static func _world(hud: HudController, out: VBoxContainer) -> void:
	if hud.world_page != "info" or hud.info_page == "":
		out.add_child(UiKit.tabs([["news", _tr("UI_W_NEWS")], ["info", _tr("UI_W_INFO")]], hud.world_page, func(p: String) -> void: hud.pick_page("world_page", p)))
	if hud.world_page == "info":
		InfoPanel.fill(hud, out)
		return
	var eng: TycoonEngine = hud.engine
	var acts: Array = [UiKit.tile(_tr("UI_SAVE"), "", "save", func() -> void: hud.save_requested.emit()), UiKit.tile(_tr("UI_LOAD"), "", "undo", func() -> void: hud.load_requested.emit()),
		UiKit.tile(_tr("UI_LIGHT"), "", "sun", func() -> void: hud.lighting_cycled.emit()), UiKit.tile(_tr("UI_T_SETTINGS"), "", "wrench", func() -> void: hud.open_title("settings"))]
	out.add_child(UiKit.grid(4, acts))
	out.add_child(UiKit.button(_tr("UI_MAIN_MENU"), func() -> void: hud.open_title(), "", "goal"))
	if not (eng.state["subsidies"] as Array).is_empty():
		out.add_child(UiKit.rule())
		out.add_child(UiKit.label(_tr("UI_SUBSIDY"), "Head"))
		for s: Dictionary in eng.state["subsidies"]:
			var who: String = _tr("UI_OPEN") if s["awarded_to"] == "" else (_tr("UI_MINE") if s["awarded_to"] == "player" else _tr("UI_RIVAL"))
			out.add_child(UiKit.stat("%s, %s" % [Names.cargo(s["cargo"]), who], _tr("UI_MONTHS") % int(s["months_left"])))
	out.add_child(UiKit.rule())
	var title: Label = UiKit.label(_tr("UI_NEWS"), "Head")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: Array = [title]
	if not (Ext.data(eng, "press")["issues"] as Array).is_empty():
		head.append(UiKit.button(_tr("UI_PRESS_OPEN"), func() -> void: hud.open_paper(), "Tab", "paper"))
	out.add_child(UiKit.row(head))
	for n: Dictionary in eng.state["news"].slice(0, 8):
		var day: Label = UiKit.label(n["date"], "Dim")
		day.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		day.custom_minimum_size.x = 56
		out.add_child(UiKit.row([day, UiKit.label(Msg.text(n["code"], n["args"]), "", true)], 8))
	if OS.is_debug_build():
		out.add_child(UiKit.button("DEBUG: next era", _act(hud, {"type": "ADVANCE_ERA"})))
