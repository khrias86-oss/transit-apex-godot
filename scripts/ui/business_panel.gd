class_name BusinessPanel
extends RefCounted

# 사업부 화면. 첫 장에는 사업 다섯 가지의 요약과 맡겨 두기만 보이고, 자세한 조정은 한 단계 안쪽에 있다.

const PAGES: Array = [["trade", "ship"], ["mfg", "plant"], ["bank", "company"], ["stock", "line"], ["goods", "station"]]


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func _do(hud: HudController, cmd: Dictionary) -> Callable:
	return func() -> void: hud.command(cmd)


static func fill(hud: HudController, out: VBoxContainer) -> void:
	if hud.biz_page == "":
		_front(hud, out)
		return
	out.add_child(UiKit.button("‹ " + _t("UI_BIZ_BACK"), func() -> void: hud.open_business(""), "Ghost"))
	match hud.biz_page:
		"trade": _trade(hud, out)
		"mfg": _mfg(hud, out)
		"bank": _bank(hud, out)
		"stock": _stock(hud, out)
		"goods": _goods(hud, out)


static func _front(hud: HudController, out: VBoxContainer) -> void:
	out.add_child(UiKit.label(_t("UI_BIZ_INTRO"), "Dim", true))
	var eng: TycoonEngine = hud.engine
	var facts: Dictionary = {
		"trade": _t("UI_TRADE_SUM") % [(Ext.data(eng, "trade")["active"] as Array).size(), int(Ext.data(eng, "trade")["done"])],
		"mfg": _t("UI_MFG_SUM") % Ext.MODULES["mfg"].plants(eng).size(),
		"bank": Msg.money(int(Ext.data(eng, "bank")["capital"])) if Ext.data(eng, "bank")["open"] else _t("UI_BANK_NONE"),
		"stock": Msg.money(Ext.MODULES["stock"].value(eng)),
		"goods": _t("UI_GOODS_SUM") % [Ext.MODULES["goods"].held(Ext.data(eng, "goods")), int(Ext.data(eng, "goods")["stores"]) * 20]
	}
	for p: Array in PAGES:
		var b: Button = UiKit.button("%s\n%s" % [_t("UI_BIZ_" + String(p[0]).to_upper()), facts[p[0]]], func() -> void: hud.open_business(p[0]), "", p[1], true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 58
		out.add_child(b)
	var side: int = int(eng.get_player()["report"].get("side", 0))
	out.add_child(UiKit.stat(_t("UI_SIDE_INCOME"), Msg.money(side), UiKit.GOOD if side >= 0 else UiKit.BAD))


static func _trade(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var d: Dictionary = Ext.data(eng, "trade")
	var now: int = Ext.month_no(eng)
	out.add_child(UiKit.label(_t("UI_TRADE_HELP"), "Dim", true))
	if Ext.MODULES["trade"].gates(eng).is_empty():
		out.add_child(UiKit.label(_t("ERR_TRADE_GATE"), "Strong", true))
	for o: Dictionary in d["active"]:
		var bar := ProgressBar.new()
		bar.max_value = o["qty"]
		bar.value = o["got"]
		bar.show_percentage = false
		bar.custom_minimum_size.y = 6
		out.add_child(UiKit.card([
			UiKit.label("%s · %s" % [Names.t(Ext.MODULES["trade"].PARTNERS[o["who"]]["name"]), Names.cargo(o["cargo"])], "Strong"),
			UiKit.stat("%d / %d" % [int(o["got"]), int(o["qty"])], _t("UI_MONTHS") % (int(o["until"]) - now), UiKit.BAD if int(o["until"]) - now <= 3 else UiKit.TEXT), bar,
			UiKit.stat(_t("UI_REWARD"), Msg.money(int(o["reward"])), UiKit.GOLD)]))
	out.add_child(UiKit.label(_t("UI_OFFERS"), "Head"))
	if (d["offers"] as Array).is_empty():
		out.add_child(UiKit.label(_t("UI_NO_OFFERS"), "Dim", true))
	for o: Dictionary in d["offers"]:
		out.add_child(UiKit.card([
			UiKit.label("%s · %s ×%d" % [Names.t(Ext.MODULES["trade"].PARTNERS[o["who"]]["name"]), Names.cargo(o["cargo"]), int(o["qty"])], "Strong", true),
			UiKit.stat(_t("UI_DEADLINE"), _t("UI_MONTHS") % int(o["months"])),
			UiKit.stat(_t("UI_REWARD"), "%s + $%.0f/u" % [Msg.money(int(o["reward"])), float(o["unit"])], UiKit.GOLD),
			UiKit.stat(_t("UI_TRUST"), "%d / 10" % int(d["trust"].get(o["who"], 0))),
			UiKit.button(_t("UI_SIGN"), _do(hud, {"type": "TRADE_SIGN", "offer": int(o["id"])}), "Primary")]))


static func _mfg(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var mfg: GDScript = Ext.MODULES["mfg"]
	var d: Dictionary = Ext.data(eng, "mfg")
	out.add_child(UiKit.label(_t("UI_MFG_HELP"), "Dim", true))
	var plants: Array = mfg.plants(eng)
	if plants.is_empty():
		out.add_child(UiKit.label(_t("UI_MFG_NONE"), "Strong", true))
	for ind: Dictionary in plants:
		var c: int = mfg.chain(eng, ind)
		out.add_child(UiKit.card([
			UiKit.label("%s  Lv.%d" % [Names.industry(ind), int(ind["level"])], "Strong"),
			UiKit.stat(_t("UI_CHAIN"), (_t("UI_CHAIN_N") % [c, roundi((float(mfg.profit_mult(eng, ind)) - 1.0) * 100.0)]) if c > 0 else _t("UI_CHAIN_0"), UiKit.GOOD if c > 0 else UiKit.DIM),
			UiKit.button(_t("UI_SHOW"), func() -> void: hud.minimap_jump_requested.emit(Vector2(ind["x"], ind["y"])), "", "map")]))
	if plants.is_empty():
		return
	out.add_child(UiKit.label(_t("UI_RND"), "Head"))
	out.add_child(UiKit.button(_t("UI_RND_AUTO_ON") if d["auto"] else _t("UI_RND_AUTO_OFF"), _do(hud, {"type": "RND_AUTO", "on": not d["auto"]}), "On" if d["auto"] else ""))
	for b: String in mfg.BRANCH:
		var lv: int = mfg.level(eng, b)
		var items: Array = [UiKit.stat(_t("RND_" + b.to_upper()), "%d / %d" % [lv, mfg.TOP]), UiKit.label(_t("RND_%s_B" % b.to_upper()) % roundi(float(mfg.BRANCH[b]["step"]) * 100.0), "Dim", true)]
		if (d["job"] as Dictionary).get("branch", "") == b:
			items.append(UiKit.stat(_t("UI_RND_NOW"), _t("UI_MONTHS") % int(d["job"]["left"]), UiKit.SKY))
		elif lv < mfg.TOP and (d["job"] as Dictionary).is_empty() and not d["auto"]:
			items.append(UiKit.button(_t("UI_RND_START") % Msg.money(mfg.cost_of(eng, b)), _do(hud, {"type": "RND_START", "branch": b})))
		out.add_child(UiKit.card(items))


static func _bank(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var d: Dictionary = Ext.data(eng, "bank")
	var bank: GDScript = Ext.MODULES["bank"]
	out.add_child(UiKit.label(_t("UI_BANK_HELP"), "Dim", true))
	if not d["open"]:
		out.add_child(UiKit.stat(_t("UI_BANK_NEED"), Msg.money(bank.MIN_WORTH), UiKit.GOOD if eng.get_valuation(eng.get_player()) >= bank.MIN_WORTH else UiKit.BAD))
		out.add_child(UiKit.button(_t("UI_BANK_OPEN") % Msg.money(bank.LICENCE + bank.START_CAPITAL), _do(hud, {"type": "BANK_OPEN"}), "Primary"))
		return
	var last: Dictionary = d["last"]
	out.add_child(UiKit.card([UiKit.stat(_t("UI_BANK_CAP"), Msg.money(int(d["capital"]))), UiKit.stat(_t("UI_BANK_DEP"), Msg.money(int(d["deposits"]))), UiKit.stat(_t("UI_BANK_LOANS"), Msg.money(int(d["loans"])))]))
	if not last.is_empty():
		out.add_child(UiKit.card([UiKit.stat(_t("UI_BANK_INC"), Msg.money(last["income"]), UiKit.GOOD), UiKit.stat(_t("UI_BANK_BAD"), Msg.money(-int(last["bad"])), UiKit.BAD), UiKit.stat(_t("UI_NET"), Msg.money(last["net"]), UiKit.GOOD if int(last["net"]) >= 0 else UiKit.BAD)]))
	var row: Array = []
	for s: String in ["safe", "even", "bold"]:
		row.append(UiKit.button(_t("BANK_" + s.to_upper()), _do(hud, {"type": "BANK_POLICY", "stance": s}), "On" if d["stance"] == s else "", "", true))
	out.add_child(UiKit.label(_t("UI_BANK_STANCE"), "Head"))
	out.add_child(UiKit.row(row, 6))
	out.add_child(UiKit.row([UiKit.button(_t("UI_BANK_ADD"), _do(hud, {"type": "BANK_CAPITAL", "amount": 500000}), "", "", true), UiKit.button(_t("UI_BANK_TAKE"), _do(hud, {"type": "BANK_CAPITAL", "amount": -500000}), "", "", true)]))


static func _stock(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var sm: GDScript = Ext.MODULES["stock"]
	var d: Dictionary = Ext.data(eng, "stock")
	out.add_child(UiKit.card([UiKit.stat(_t("UI_STOCK_VALUE"), Msg.money(sm.value(eng))), UiKit.stat(_t("UI_STOCK_PROFIT"), Msg.money(int(d["profit"])), UiKit.GOOD if int(d["profit"]) >= 0 else UiKit.BAD), UiKit.stat(_t("UI_STOCK_ROOM"), Msg.money(sm.room(eng, eng.get_player())))]))
	for s: String in sm.FIRMS:
		var price: float = d["price"][s]
		var hist: Array = d["log"][s]
		var past: float = hist[maxi(0, hist.size() - 13)]
		var ch: float = (price / past - 1.0) * 100.0
		var own: Dictionary = d["own"].get(s, {"qty": 0, "cost": 0.0})
		var step: int = maxi(10, roundi(50000.0 / price / 10.0) * 10)
		var line := Sparkline.new()
		line.values = hist
		line.custom_minimum_size = Vector2(0, 34)
		var items: Array = [UiKit.stat(Names.t(sm.FIRMS[s]["name"]), "$%.2f" % price), UiKit.stat(_t("SEC_" + String(sm.FIRMS[s]["sector"]).to_upper()), "%+.1f%%" % ch, UiKit.GOOD if ch >= 0.0 else UiKit.BAD), line]
		if int(own["qty"]) > 0:
			items.append(UiKit.stat(_t("UI_HOLD") % int(own["qty"]), Msg.money(int(float(own["qty"]) * price - float(own["cost"]))), UiKit.GOOD if float(own["qty"]) * price >= float(own["cost"]) else UiKit.BAD))
		items.append(UiKit.row([UiKit.button("+%d" % step, _do(hud, {"type": "STOCK_TRADE", "sym": s, "qty": step}), "", "", true), UiKit.button("-%d" % step, _do(hud, {"type": "STOCK_TRADE", "sym": s, "qty": -step}), "", "", true)]))
		out.add_child(UiKit.card(items))


static func _goods(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var desk: GDScript = Ext.MODULES["goods"]
	var d: Dictionary = Ext.data(eng, "goods")
	out.add_child(UiKit.label(_t("UI_GOODS_HELP"), "Dim", true))
	out.add_child(UiKit.stat(_t("UI_GOODS_STORE"), "%d / %d" % [desk.held(d), int(d["stores"]) * desk.STORE_SIZE]))
	out.add_child(UiKit.button(_t("UI_GOODS_MORE") % Msg.money(desk.STORE_COST * int(d["stores"])), _do(hud, {"type": "GOODS_STORE"})))
	for c: String in desk.options(eng):
		var m: float = eng.state["market_mult"].get(c, 1.0)
		var own: Dictionary = d["own"].get(c, {"lots": 0, "cost": 0.0})
		var line := Sparkline.new()
		line.values = (d["log"] as Dictionary).get(c, [m])
		line.custom_minimum_size = Vector2(0, 30)
		var items: Array = [UiKit.stat(Names.cargo(c), Msg.money(int(desk.price(eng, c)))), UiKit.stat(_t("UI_GOODS_LEVEL"), "%d%%" % roundi(m * 100.0), UiKit.GOOD if m < 0.95 else (UiKit.BAD if m > 1.05 else UiKit.TEXT)), line]
		if int(own["lots"]) > 0:
			items.append(UiKit.stat(_t("UI_HOLD") % int(own["lots"]), Msg.money(int(float(own["lots"]) * desk.price(eng, c) - float(own["cost"])))))
		items.append(UiKit.row([UiKit.button("+1", _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": 1}), "", "", true), UiKit.button("+5", _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": 5}), "", "", true), UiKit.button(_t("UI_SELL"), _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": -1000}), "", "", true)]))
		out.add_child(UiKit.card(items))
