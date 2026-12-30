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
	var ideas: Array = LineIdeas.top(eng)
	if not ideas.is_empty() and mine.is_empty():
		_ideas(hud, out, ideas)
	for r: Dictionary in mine:
		var fleet: Array = eng.state["vehicles"].filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"])
		var net: int = int(r["last_rev"]) - int(r["last_cost"])
		var items: Array = [UiKit.label(RouteSystem.display_name(eng, r), "Strong", true)]
		if r["status"] == "broken":
			var warn: Label = UiKit.label(_tr("UI_LINE_BROKEN"), "", true)
			warn.modulate = UiKit.BAD
			items.append(warn)
		items.append(UiKit.stat(_tr("UI_LAST_MONTH"), Msg.money(net), UiKit.GOOD if net >= 0 else UiKit.BAD))
		items.append(UiKit.stat(_tr("UI_VEHICLES"), str(fleet.size())))
		if not fleet.is_empty():
			var wait_pct: int = roundi(100.0 * float(r["last_waits"]) / float(300 * fleet.size()))
			items.append(UiKit.stat(_tr("UI_SIGNAL_WAIT"), "%d%%" % wait_pct, UiKit.BAD if wait_pct >= 25 else UiKit.TEXT))
			var plat_pct: int = roundi(100.0 * float(r.get("last_plat_waits", 0)) / float(300 * fleet.size()))
			if plat_pct >= 5:
				items.append(UiKit.stat(_tr("UI_PLATFORM_WAIT"), "%d%%" % plat_pct, UiKit.BAD if plat_pct >= 15 else UiKit.TEXT))
				items.append(UiKit.label(_tr("UI_PLATFORM_HINT"), "Dim", true))
			if wait_pct >= 25:
				items.append(UiKit.label(_tr("UI_WAIT_MANY" if (BuildSystem.quote_double(eng, r)["tiles"] as Array).is_empty() else "UI_WAIT_HINT"), "Dim", true))
		var rid: String = r["id"]
		var specs: Array = GameData.get_available_vehicles(r["mode"], int(eng.state["era"]), Lands.world(eng))
		items.append(UiKit.row([
			UiKit.button(_tr("UI_ADD_VEHICLE") if hud.get_viewport().get_visible_rect().size.x > 900.0 else _tr("UI_ADD_SHORT"), func() -> void: hud.open_garage({"mode": r["mode"], "spec_id": fleet[0]["spec_id"] if not fleet.is_empty() else specs[-1]["id"], "cars": int(fleet[0].get("cars", 0)) if not fleet.is_empty() else 0, "route_id": rid}), "", "plus", true),
			UiKit.button("", func() -> void: hud.focus_line(rid), "", "map"),
			UiKit.button("", func() -> void: hud.start_drive(rid), "", "drive"),
			UiKit.button("", func() -> void: hud.ask(_tr("UI_CLOSE_LINE"), _tr("UI_CLOSE_LINE_B") % Msg.money(_resale(eng, fleet)), {"type": "DELETE_ROUTE", "route_id": rid}), "Danger", "bulldoze")
		]))
		items.append(UiKit.button(_tr("UI_WAIT_FULL_ON") if r["wait_full"] else _tr("UI_WAIT_FULL_OFF"), _act(hud, {"type": "SET_WAIT_FULL", "route_id": rid, "on": not r["wait_full"]}), "On" if r["wait_full"] else ""))
		var twin: Dictionary = BuildSystem.quote_double(eng, r)
		if not (twin["tiles"] as Array).is_empty() and fleet.size() > 1:
			var price: String = Msg.money(int(twin["cost"]))
			var jammed: bool = int(r["last_waits"]) >= 75 * fleet.size()
			items.append(UiKit.button(_tr("UI_DOUBLE_LINE") % price, func() -> void: hud.ask(_tr("UI_DOUBLE_LINE") % price, _tr("UI_DOUBLE_LINE_B") % (twin["tiles"] as Array).size(), {"type": "DOUBLE_LINE", "route_id": rid}, "Primary"), "Primary" if jammed else "", "track"))
		if fleet.size() > 1:
			var oldest: Dictionary = fleet[0]
			items.append(UiKit.button(_tr("UI_SELL_ONE") % Msg.money(OpsSystem.resale_value(eng, oldest)), _act(hud, {"type": "SELL_VEHICLE", "vehicle_id": oldest["id"]})))
		out.add_child(UiKit.card(items))
	if not ideas.is_empty() and not mine.is_empty():
		_ideas(hud, out, ideas)


# 추천 노선: 누르면 두 곳을 고른 채 견적이 뜬다
static func _ideas(hud: HudController, out: VBoxContainer, ideas: Array) -> void:
	out.add_child(UiKit.label(_tr("UI_IDEAS"), "Head"))
	for f: Dictionary in ideas:
		var go: Button = UiKit.button(_tr("UI_IDEA_SEE"), func() -> void: hud.idea_picked.emit(f["mode"], f["from"], f["to"]), "", "line")
		var words: VBoxContainer = UiKit.col([UiKit.label("%s → %s" % [f["a"], f["b"]], "Strong", true), UiKit.label("%s  ·  %s" % [_tr("UI_EST") % Msg.money(int(f["net"])), _tr("UI_PAYBACK") % roundi(f["payback"])], "Dim", true)], 2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pic := TextureRect.new()
		pic.texture = UiKit.icon(HudController.MODE_ICONS[f["mode"]])
		pic.custom_minimum_size = Vector2(22, 22)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		out.add_child(UiKit.card([UiKit.row([pic, words, go], 10)]))


static func _resale(eng: TycoonEngine, fleet: Array) -> int:
	var n: int = 0
	for v: Dictionary in fleet:
		n += OpsSystem.resale_value(eng, v)
	return n


# ===== 건설 =====
static func _build(hud: HudController, out: VBoxContainer) -> void:
	var era: int = int(hud.engine.state["era"])
	out.add_child(UiKit.label(_tr("UI_TRACKS"), "Head"))
	var g := GridContainer.new()
	g.columns = 2
	for t: Array in [["track:rail", "UI_RAIL", "track", 1, "rail"], ["track:rail2", "UI_RAIL2", "track", 1, "rail2"], ["track:road", "UI_ROAD", "truck", 1, "road"], ["track:road_fast", "UI_ROAD_FAST", "truck", 2, "road_fast"], ["track:rail_tunnel", "UI_RAIL_TUNNEL", "track", 1, "tunnel_extra"], ["track:road_tunnel", "UI_ROAD_TUNNEL", "truck", 1, "tunnel_extra"], ["track:rail_fast", "UI_RAIL_FAST", "track", 3, "rail_fast"], ["track:hyperloop", "UI_TUBE", "tube", 5, "hyperloop"]]:
		var cost: int = int(GameData.COSTS["rail"]) + int(GameData.COSTS["rail_double"]) if t[4] == "rail2" else int(GameData.COSTS[t[4]])
		g.add_child(_tool(hud, t[0], "%s\n%s" % [_tr(t[1]), Msg.money(cost)], t[2], era >= int(t[3])))
	out.add_child(g)
	out.add_child(UiKit.label(_tr("UI_STATIONS"), "Head"))
	var s := GridContainer.new()
	s.columns = 2
	for t: Array in [["rail", "UI_ST_RAIL", "station", 1], ["road", "UI_ST_ROAD", "truck", 1], ["port", "UI_ST_PORT", "ship", 1], ["airport", "UI_ST_AIR", "plane", 2], ["hyperloop", "UI_ST_TUBE", "tube", 5]]:
		s.add_child(_tool(hud, "station:" + t[0], "%s\n%s" % [_tr(t[1]), Msg.money(int(GameData.COSTS["stations"][t[0]]))], t[2], era >= int(t[3])))
	out.add_child(s)
	out.add_child(UiKit.label(_tr("UI_OTHER"), "Head"))
	out.add_child(UiKit.row([_tool(hud, "bulldoze", _tr("UI_BULLDOZE"), "bulldoze", true), UiKit.button(_tr("UI_UNDO"), _act(hud, {"type": "UNDO"}), "", "undo", true)]))
	out.add_child(UiKit.label(_tr("UI_NEW_PLANT"), "Head"))
	for kind: String in GameData.INDUSTRIES:
		var def: Dictionary = GameData.INDUSTRIES[kind]
		if int(def["era"]) <= era and String(def.get("world", "earth")) == Lands.world(hud.engine):
			out.add_child(_tool(hud, "plant:" + kind, "%s  %s" % [Names.t(def["name"]), Msg.money(int(def["fund"]))], "plant", true))


static func _tool(hud: HudController, id: String, text: String, icon_name: String, enabled: bool) -> Button:
	var b: Button = UiKit.button(text, func() -> void: hud.start_tool(id), "", icon_name, true)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	return b


# ===== 회사 =====
static func _company(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var rep: Dictionary = me["report"]
	var rows: Array = [UiKit.stat(_tr("UI_WORTH"), Msg.money(eng.get_valuation(me))), UiKit.stat(_tr("UI_CREDIT"), me["credit_rating"])]
	if not rep.is_empty():
		rows.append(UiKit.label(_tr("UI_LAST_MONTH"), "Head"))
		rows.append(UiKit.stat(_tr("UI_REV"), Msg.money(rep["rev"]), UiKit.GOOD))
		for k: Array in [["UI_RUN", "run"], ["UI_UPKEEP", "upkeep"], ["UI_INTEREST", "interest"]]:
			rows.append(UiKit.stat(_tr(k[0]), Msg.money(-int(rep[k[1]]))))
		rows.append(UiKit.stat(_tr("UI_NET"), Msg.money(rep["net"]), UiKit.GOOD if int(rep["net"]) >= 0 else UiKit.BAD))
	out.add_child(UiKit.card(rows))
	var spare: int = FinanceSystem.loan_limit(eng, me) - int(me["loan"])
	out.add_child(UiKit.card([
		UiKit.stat(_tr("UI_LOAN"), Msg.money(int(me["loan"]))),
		UiKit.stat(_tr("UI_LOAN_ROOM"), Msg.money(maxi(0, spare))),
		UiKit.row([UiKit.button("+$100K", _act(hud, {"type": "TAKE_LOAN", "amount": 100000}), "", "", true), UiKit.button("−$100K", _act(hud, {"type": "REPAY_LOAN", "amount": 100000}), "", "", true)])
	]))
	var limit: int = FinanceSystem.bond_limit(eng, me)
	var bond: int = mini(limit, 500000)
	var bond_btn: Button = UiKit.button(_tr("UI_BOND") % Msg.money(bond), _act(hud, {"type": "ISSUE_BOND", "principal": bond}))
	bond_btn.disabled = bond < Balance.BOND_MIN
	out.add_child(UiKit.card([UiKit.stat(_tr("UI_BOND_ROOM"), Msg.money(limit)), bond_btn]))
	if not me["is_public"]:
		out.add_child(UiKit.card([UiKit.label(_tr("UI_IPO_B") % Msg.money(Balance.IPO_MIN_WORTH), "Dim", true), UiKit.button(_tr("UI_IPO"), func() -> void: hud.ask(_tr("UI_IPO"), _tr("UI_IPO_ASK"), {"type": "LAUNCH_IPO", "float_pct": 30}), "Primary")]))
	else:
		out.add_child(UiKit.card([
			UiKit.stat(_tr("UI_SHARE"), "$%.2f" % float(me["share_price"])), UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % int(me["shareholders"]["self"])),
			UiKit.row([UiKit.button(_tr("UI_BUYBACK"), _act(hud, {"type": "BUYBACK_SHARES", "percent": 5}), "", "", true), UiKit.button(_tr("UI_SELL_SHARE"), _act(hud, {"type": "SECONDARY_OFFERING", "percent": 5}), "", "", true)])]))
	out.add_child(UiKit.label(_tr("UI_RIVALS"), "Head"))
	for c: Dictionary in eng.state["companies"]:
		if c["is_human"]:
			continue
		var held: int = int(c["shareholders"].get("player", 0))
		var head: Control = UiKit.label(Names.company(c), "Strong")
		if RivalSystem.PERSONA.has(c["persona"]):
			var who: String = RivalSystem.PERSONA[c["persona"]]["who"]
			var mood: int = int(c.get("mood", 0))
			head = UiKit.row([Portrait.make(who, 54.0), UiKit.col([head, UiKit.label(Cast.t(Cast.PEOPLE[who]["name"]), "Dim"), UiKit.label(_tr("UI_MOOD_" + ("WARM" if mood > 0 else ("COLD" if mood < 0 else "PLAIN"))), "Dim")], 1)], 10)
		var items: Array = [head, UiKit.stat(_tr("UI_WORTH"), Msg.money(eng.get_valuation(c)) if c["active"] else _tr("UI_CLOSED"))]
		if c["active"] and c["is_public"]:
			var cid: String = c["id"]
			items.append(UiKit.stat(_tr("UI_MY_STAKE"), "%d%%" % held))
			items.append(UiKit.row([
				UiKit.button("+10% " + Msg.money(FinanceSystem.trade_quote(eng, c, 10)), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": 10}), "", "", true),
				UiKit.button(_tr("UI_SELL"), _act(hud, {"type": "TRADE_STOCK", "target_id": cid, "delta_pct": -10}), "", "", true)]))
			if held >= Balance.TAKEOVER_STAKE:
				items.append(UiKit.button(_tr("UI_TAKEOVER"), func() -> void: hud.ask(_tr("UI_TAKEOVER"), _tr("UI_TAKEOVER_B") % Msg.money(FinanceSystem.takeover_price(eng, me, c)), {"type": "HOSTILE_TAKEOVER", "target_id": cid}), "Danger"))
		out.add_child(UiKit.card(items))


# ===== 세계 =====
static func _world(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	out.add_child(UiKit.button(_tr("UI_MAIN_MENU"), func() -> void: hud.open_title(), "Primary", "goal"))
	out.add_child(UiKit.row([UiKit.button(_tr("UI_SAVE"), func() -> void: hud.save_requested.emit(), "", "save", true), UiKit.button(_tr("UI_LOAD"), func() -> void: hud.load_requested.emit(), "", "undo", true)]))
	out.add_child(UiKit.row([UiKit.button(_tr("UI_LIGHT"), func() -> void: hud.lighting_cycled.emit(), "", "sun", true), UiKit.button(_tr("UI_T_SETTINGS"), func() -> void: hud.open_title("settings"), "", "wrench", true)]))
	if not (eng.state["subsidies"] as Array).is_empty():
		out.add_child(UiKit.label(_tr("UI_SUBSIDY"), "Head"))
		for s: Dictionary in eng.state["subsidies"]:
			var who: String = _tr("UI_OPEN") if s["awarded_to"] == "" else (_tr("UI_MINE") if s["awarded_to"] == "player" else _tr("UI_RIVAL"))
			out.add_child(UiKit.stat("%s · %s" % [Names.cargo(s["cargo"]), who], _tr("UI_MONTHS") % int(s["months_left"])))
	out.add_child(UiKit.label(_tr("UI_NEWS"), "Head"))
	if not (Ext.data(eng, "press")["issues"] as Array).is_empty():
		out.add_child(UiKit.button(_tr("UI_PRESS_OPEN"), func() -> void: hud.open_paper(), "", "paper"))
	for n: Dictionary in eng.state["news"].slice(0, 6):
		out.add_child(UiKit.label("%s  %s" % [n["date"], Msg.text(n["code"], n["args"])], "Dim", true))
	if OS.is_debug_build():
		out.add_child(UiKit.button("DEBUG: next era", _act(hud, {"type": "ADVANCE_ERA"})))
