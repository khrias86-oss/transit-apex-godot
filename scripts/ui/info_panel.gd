class_name InfoPanel
extends RefCounted

# 자료실: 산업, 운임, 회사, 도시, 세계관, 연혁, 사업 현황. 보기만 하는 화면이다.

const PAGES: Array = [["industry", "plant"], ["fare", "line"], ["firms", "company"], ["towns", "map"], ["history", "paper"], ["status", "goal"], ["lore", "world"], ["music", "sound"]]
const MODE_COLOR: Dictionary = {"rail": Color("#ffc53d"), "road": Color("#ff8a5c"), "sea": Color("#58b4ff"), "air": Color("#c79bff"), "hyperloop": Color("#5fe0c4")}
const HAUL: int = 40              # 운임을 견주는 거리(칸)
const LOT: int = 10               # 운임을 견주는 양


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func fill(hud: HudController, out: VBoxContainer) -> void:
	match hud.info_page:
		"industry": _industry(hud, out)
		"fare": _fare(hud, out)
		"firms": _firms(hud, out)
		"towns": _towns(hud, out)
		"history": _history(hud, out)
		"status": _status(hud, out)
		"lore": _lore(hud, out)
		"music": MusicPanel.fill(hud, out)
		_: _front(hud, out)


static func _front(hud: HudController, out: VBoxContainer) -> void:
	var tiles: Array = []
	for p: Array in PAGES:
		var b: Button = UiKit.tile(_t("UI_INFO_" + String(p[0]).to_upper()), "", p[1], func() -> void: hud.pick_page("info_page", p[0]))
		b.name = "Info_" + String(p[0])
		tiles.append(b)
	out.add_child(UiKit.grid(3, tiles))


# ===== 산업: 원료에서 도시까지 이어지는 값의 사슬 =====
static func _made_by(cargo: String, eng: TycoonEngine) -> Array:
	return GameData.INDUSTRIES.keys().filter(func(k: String) -> bool: return (GameData.INDUSTRIES[k]["produces"] as Array).has(cargo) and String(GameData.INDUSTRIES[k].get("world", "earth")) == Lands.world(eng))


static func _taken_by(cargo: String, eng: TycoonEngine) -> Array:
	return GameData.INDUSTRIES.keys().filter(func(k: String) -> bool: return (GameData.INDUSTRIES[k]["accepts"] as Array).has(cargo) and String(GameData.INDUSTRIES[k].get("world", "earth")) == Lands.world(eng))


# 원료 공장에서 시작해 가장 값진 다음 물건을 따라간다. [공장, 화물, 공장, 화물, ...]
static func chain(eng: TycoonEngine, kind: String) -> Array:
	var out: Array = [kind]
	var at: String = kind
	while out.size() < 13:
		var best: String = ""
		var made: String = GameData.INDUSTRIES[at]["produces"][0]
		out.append(made)
		for k: String in _taken_by(made, eng):
			if out.has(k) or (GameData.INDUSTRIES[k]["produces"] as Array).is_empty():
				continue
			if best == "" or _rank(eng, k) > _rank(eng, best):
				best = k
		if best == "":
			return out
		at = best
		out.append(best)
	return out


# 지금 시대에 지을 수 있는 공장이 먼저, 그다음은 값진 물건
static func _rank(eng: TycoonEngine, k: String) -> float:
	return Fare.unit_price(GameData.INDUSTRIES[k]["produces"][0]) + (10000.0 if int(GameData.INDUSTRIES[k]["era"]) <= int(eng.state["era"]) else 0.0)


static func _cash(v: float) -> String:
	return "$%.1fK" % (v / 1000.0) if v >= 1000.0 and v < 100000.0 else Msg.money(int(v))


static func _flow(items: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: Control in items:
		f.add_child(i)
	return f


static func _industry(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var count: Dictionary = {}
	for ind: Dictionary in eng.state["industries"]:
		count[ind["kind"]] = int(count.get(ind["kind"], 0)) + 1
	var raw: Array = GameData.INDUSTRIES.keys().filter(func(k: String) -> bool:
		var d: Dictionary = GameData.INDUSTRIES[k]
		return (d["accepts"] as Array).is_empty() and not (d["produces"] as Array).is_empty() and String(d.get("world", "earth")) == Lands.world(eng) and int(d["era"]) <= int(eng.state["era"]))
	if not raw.has(hud.info_pick):
		var here: Array = raw.filter(func(k: String) -> bool: return count.has(k))
		hud.info_pick = here[0] if not here.is_empty() else (raw[0] if not raw.is_empty() else "")
	if hud.info_pick == "":
		return
	out.add_child(UiKit.label(_t("UI_CHAIN_PICK"), "Dim", true))
	var picks: Array = []
	for k: String in raw:
		var b: Button = UiKit.button(Names.t(GameData.INDUSTRIES[k]["name"]), func() -> void: hud.pick_page("info_pick", k), "TabOn" if k == hud.info_pick else "Tab")
		picks.append(b)
	out.add_child(_flow(picks))
	out.add_child(UiKit.rule())
	# 사슬: 공장은 회색, 옮기는 짐은 금색. 단계를 지날수록 운임이 오른다
	var links: Array = chain(eng, hud.info_pick)
	var first: float = Fare.unit_price(links[1])
	for i: int in range(0, links.size(), 2):
		var def: Dictionary = GameData.INDUSTRIES[links[i]]
		var cargo: String = links[i + 1]
		var n: int = int(count.get(links[i], 0))
		var locked: bool = int(def["era"]) > int(eng.state["era"])
		var needs: Array = (def["accepts"] as Array).map(func(c: String) -> String: return Names.cargo(c))
		var items: Array = [UiKit.row([UiKit.pic("plant", 18.0, UiKit.DIM), UiKit.label("%d. %s" % [i / 2 + 1, Names.t(def["name"])], "Strong", true), _right(_t("UI_ERA_N") % int(def["era"]) if locked else _t("UI_ON_MAP") % n, UiKit.DIM if n == 0 else UiKit.GOOD)], 6)]
		if not needs.is_empty():
			items.append(UiKit.label(_t("UI_NEEDS") % ", ".join(needs), "Dim", true))
		items.append(UiKit.stat(_t("UI_MAKES") % Names.cargo(cargo), "%s  (x%.1f)" % [_lot_price(eng, cargo), Fare.unit_price(cargo) / first], UiKit.GOLD))
		out.add_child(UiKit.card(items))
	var last: String = links[-1]
	out.add_child(UiKit.label((_t("UI_CHAIN_TOWN") if GameData.TOWN_ACCEPTED.has(last) or GameData.SPACE_ACCEPTED.has(last) else _t("UI_CHAIN_END")) % Names.cargo(last), "Dim", true))
	# 곁가지: 같은 짐을 받는 다른 공장
	var side: Array = []
	for i: int in range(1, links.size(), 2):
		for k: String in _taken_by(links[i], eng):
			if not links.has(k):
				side.append(UiKit.stat("%s → %s" % [Names.cargo(links[i]), Names.t(GameData.INDUSTRIES[k]["name"])], ", ".join((GameData.INDUSTRIES[k]["produces"] as Array).map(func(c: String) -> String: return Names.cargo(c)))))
	if not side.is_empty():
		out.add_child(UiKit.rule())
		out.add_child(UiKit.label(_t("UI_CHAIN_SIDE"), "Head"))
		for s: Control in side:
			out.add_child(s)
	out.add_child(UiKit.label(_t("UI_CHAIN_NOTE") % [LOT, HAUL], "Dim", true))


static func _right(text: String, tone: Color) -> Label:
	var l: Label = UiKit.label(text, "Dim")
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.modulate = tone
	return l


static func _lot_price(eng: TycoonEngine, cargo: String) -> String:
	return _cash(Fare.quote(cargo, LOT, float(HAUL), Fare.par_days(float(HAUL))) * Ext.MODULES["annals"].index(eng, cargo))


# ===== 운임 =====
# 지금 살 수 있는 가장 빠른 차량으로 40칸을 옮겼을 때의 운임. 시세를 뺀 값
static func mode_fare(eng: TycoonEngine, cargo: String, mode: String) -> float:
	var best: float = 0.0
	for s: Dictionary in GameData.get_available_vehicles(mode, int(eng.state["era"]), Lands.world(eng)):
		if GameData.can_carry(s, cargo):
			best = maxf(best, Fare.quote(cargo, LOT, float(HAUL), float(HAUL) / maxf(0.1, float(s["speed"])) + 1.6))
	return best


static func _fare(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var an: GDScript = Ext.MODULES["annals"]
	var log: Dictionary = Ext.data(eng, "annals")["fare"]
	var list: Array = ["passengers", "mail"]
	for ind: Dictionary in eng.state["industries"]:
		for c: String in ind["produces"]:
			if not list.has(c):
				list.append(c)
	list = list.filter(func(c: String) -> bool: return GameData.CARGOS.has(c))
	list.sort_custom(func(a: String, b: String) -> bool: return an.index(eng, a) * Fare.unit_price(a) > an.index(eng, b) * Fare.unit_price(b))
	if not list.has(hud.info_cargo):
		hud.info_cargo = list[0]
	# 지금 운임을 흔드는 일
	out.add_child(UiKit.label(_t("UI_FARE_NOW"), "Head"))
	var eco: float = float(Balance.ECONOMY_MULT.get(eng.state["economy_phase"], 1.0))
	out.add_child(UiKit.stat(_t("UI_FARE_ECO") % _t("UI_ECO_" + String(eng.state["economy_phase"]).to_upper()), _pct(eco), _tone(eco)))
	for s: Dictionary in eng.state["subsidies"]:
		out.add_child(UiKit.stat(_t("UI_FARE_SUB") % Names.cargo(s["cargo"]), "%s, %s" % [_pct(Balance.SUBSIDY_MULT), _t("UI_MONTHS") % int(s["months_left"])], UiKit.GOOD))
	if int(eng.state["era"]) >= 4:
		out.add_child(UiKit.label(_t("UI_FARE_CARBON"), "Dim", true))
	var moved: Array = list.duplicate()
	moved.sort_custom(func(a: String, b: String) -> bool: return float(eng.state["market_mult"].get(a, 1.0)) > float(eng.state["market_mult"].get(b, 1.0)))
	for c: String in ([moved[0], moved[-1]] if moved.size() > 1 else moved):
		var m: float = float(eng.state["market_mult"].get(c, 1.0))
		if absf(m - 1.0) >= 0.02:
			out.add_child(UiKit.stat(_t("UI_FARE_HOT" if m > 1.0 else "UI_FARE_COLD") % Names.cargo(c), _pct(m), _tone(m)))
	out.add_child(UiKit.rule())
	# 고른 화물의 수송 수단별 운임 그래프
	var pick: String = hud.info_cargo
	var now: float = an.index(eng, pick)
	var past: Array = (log.get(pick, []) as Array) + [now]
	out.add_child(UiKit.label(_t("UI_FARE_OF") % Names.cargo(pick), "Head"))
	out.add_child(UiKit.label(_t("UI_FARE_RULE") % [LOT, HAUL], "Dim", true))
	var graph := TrendChart.new()
	var months: int = past.size() - 1
	graph.ends = [_t("UI_AGO") % months if months > 0 else "", _t("UI_THIS_MONTH")]
	graph.custom_minimum_size = Vector2(0, 160)
	var keys: Array = []
	for mode: String in MODE_COLOR:
		var base: float = mode_fare(eng, pick, mode)
		if base <= 0.0:
			continue
		graph.lines.append([mode, MODE_COLOR[mode], past.map(func(x: float) -> float: return x * base)])
		var dot := ColorRect.new()
		dot.color = MODE_COLOR[mode]
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keys.append(UiKit.row([dot, UiKit.label("%s %s" % [_t("UI_MODE_" + mode.to_upper()), _cash(base * now)], "Strong")], 5))
	for r: HBoxContainer in keys:
		r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_child(graph)
	out.add_child(_flow(keys))
	out.add_child(UiKit.rule())
	# 표: 화물마다 지금 운임과 지난해와 견준 오르내림
	out.add_child(UiKit.label(_t("UI_FARE_ALL"), "Head"))
	for c: String in list:
		var hist: Array = log.get(c, [])
		var i: float = an.index(eng, c)
		var old: float = float(hist[maxi(0, hist.size() - 12)]) if not hist.is_empty() else i
		var cells: Array = []
		for mode: String in MODE_COLOR:
			var base: float = mode_fare(eng, c, mode)
			if base > 0.0:
				var l: Label = UiKit.label(_cash(base * i), "Strong")
				l.modulate = MODE_COLOR[mode]
				cells.append(l)
		for l: Label in cells:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var go: Button = UiKit.button(Names.cargo(c), func() -> void: hud.pick_page("info_cargo", c), "TabOn" if c == pick else "Tab")
		var chg: float = (i / maxf(0.01, old) - 1.0) * 100.0
		var tag: Label = UiKit.label("%+.0f%%" % chg if absf(chg) >= 0.5 else "0%", "Strong")
		tag.modulate = UiKit.GOOD if chg > 0.5 else (UiKit.BAD if chg < -0.5 else UiKit.DIM)
		go.custom_minimum_size = Vector2(86, 38)
		tag.custom_minimum_size.x = 44
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		out.add_child(UiKit.row([go] + cells + [tag], 4))


static func _pct(m: float) -> String:
	return "%+.0f%%" % ((m - 1.0) * 100.0) if absf(m - 1.0) >= 0.005 else "0%"


static func _tone(m: float) -> Color:
	return UiKit.GOOD if m > 1.005 else (UiKit.BAD if m < 0.995 else UiKit.TEXT)


# ===== 회사 =====
static func _firm_tabs(hud: HudController, all: bool) -> Control:
	var picks: Array = []
	if all:
		picks.append(UiKit.button(_t("UI_ALL"), func() -> void: hud.pick_page("info_firm", ""), "TabOn" if hud.info_firm == "" else "Tab"))
	for c: Dictionary in hud.engine.state["companies"]:
		picks.append(UiKit.button(Names.company(c), func() -> void: hud.pick_page("info_firm", c["id"]), "TabOn" if hud.info_firm == c["id"] else "Tab"))
	return _flow(picks)


static func _firms(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	if hud.info_firm == "":
		hud.info_firm = "player"
	out.add_child(_firm_tabs(hud, false))
	var c: Dictionary = eng.get_company(hud.info_firm)
	if c.is_empty():
		return
	var id: String = c["id"]
	var f: Dictionary = Ext.data(eng, "annals")["firms"].get(id, {})
	if RivalSystem.PERSONA.has(c.get("persona", "")):
		var who: String = RivalSystem.PERSONA[c["persona"]]["who"]
		out.add_child(UiKit.row([Portrait.make(who, 54.0), UiKit.col([UiKit.label(Cast.t(Cast.PEOPLE[who]["name"]), "Strong"), UiKit.label(Cast.t(Cast.PEOPLE[who]["role"]), "Dim", true)], 1)], 10))
	if not bool(c.get("active", true)) and not c["is_human"]:
		out.add_child(UiKit.label(_t("UI_CLOSED"), "Dim"))
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == id)
	var rep: Dictionary = c["report"]
	out.add_child(UiKit.stat(_t("UI_WORTH"), Msg.money(eng.get_valuation(c)), UiKit.GOLD))
	if (f.get("worth", []) as Array).size() >= 2:
		var g := TrendChart.new()
		g.custom_minimum_size = Vector2(0, 130)
		g.lines = [["worth", UiKit.GOLD, f["worth"]]]
		g.ends = [_t("UI_AGO") % ((f["worth"] as Array).size() - 1), _t("UI_THIS_MONTH")]
		out.add_child(g)
	if not rep.is_empty():
		out.add_child(UiKit.stat(_t("UI_REV"), Msg.money(int(rep["rev"]))))
		out.add_child(UiKit.stat(_t("UI_NET"), Msg.money(int(rep["net"])), UiKit.GOOD if int(rep["net"]) >= 0 else UiKit.BAD))
	out.add_child(UiKit.stat(_t("UI_CREDIT"), String(c["credit_rating"])))
	out.add_child(UiKit.stat(_t("UI_LOAN"), Msg.money(FinanceSystem.debt(c))))
	out.add_child(UiKit.rule())
	for mode: String in MODE_COLOR:
		var n: int = lines.filter(func(r: Dictionary) -> bool: return r["mode"] == mode).size()
		var cars: int = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == id and v["mode"] == mode).size()
		if n > 0:
			out.add_child(UiKit.stat(_t("UI_MODE_" + mode.to_upper()), _t("UI_LINES_CARS") % [n, cars]))
	out.add_child(UiKit.stat(_t("UI_FIRM_TOWNS"), "%d / %d" % [GoalSystem.connected_towns(eng, id).size(), (eng.state["towns"] as Array).size()]))
	out.add_child(UiKit.stat(_t("UI_FIRM_STATIONS"), "%d" % (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == id).size()))
	out.add_child(UiKit.stat(_t("UI_FIRM_MOVED"), "%d" % int(c["lifetime_delivered"])))
	_firm_books(eng, c, out)
	if id != "player":
		_firm_versus(eng, c, out)
	_firm_lines(eng, id, lines, out)
	_firm_plants(eng, id, out)
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_SHARES"), "Head"))
	for h: String in c["shareholders"]:
		if int(c["shareholders"][h]) > 0:
			var owner: Dictionary = eng.get_company(h) if h.begins_with("player") or h.begins_with("ai") else {}
			out.add_child(UiKit.stat(Names.company(owner) if not owner.is_empty() else _t("UI_HOLDER_SELF" if h == "self" else "UI_HOLDER_PUBLIC"), "%d%%" % int(c["shareholders"][h])))
	out.add_child(UiKit.button(_t("UI_INFO_HISTORY"), func() -> void: hud.pick_page("info_page", "history"), "", "paper"))


# 지난달 살림: 들어온 돈과 나간 돈
static func _firm_books(eng: TycoonEngine, c: Dictionary, out: VBoxContainer) -> void:
	var rep: Dictionary = c["report"]
	if rep.is_empty():
		return
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_FIRM_BOOKS"), "Head"))
	var rows: Array = [["UI_REV", float(rep["rev"]), UiKit.GOOD], ["UI_FIRM_SIDE", float(rep.get("side", 0)), UiKit.GOOD], ["UI_FIRM_RUN", float(rep["run"]), UiKit.BAD], ["UI_FIRM_UPKEEP", float(rep["upkeep"]), UiKit.BAD], ["UI_FIRM_INTEREST", float(rep["interest"]), UiKit.BAD], ["UI_FIRM_BUILD", float(rep["build"]), UiKit.GOLD]]
	var top: float = 1.0
	for r: Array in rows:
		top = maxf(top, absf(r[1]))
	for r: Array in rows:
		if absf(r[1]) >= 1.0:
			out.add_child(UiKit.meter(_t(r[0]), r[1], top, Msg.money(int(r[1])), r[2]))
	out.add_child(UiKit.stat(_t("UI_FIRM_CASH"), Msg.money(int(c["cash"]))))
	out.add_child(UiKit.stat(_t("UI_FIRM_FLEET_COST"), Msg.money(FinanceSystem.monthly_upkeep(eng, c["id"]))))


# 우리 회사와 견주기
static func _firm_versus(eng: TycoonEngine, c: Dictionary, out: VBoxContainer) -> void:
	var me: Dictionary = eng.get_player()
	var count := func(list: String, who: String) -> int: return (eng.state[list] as Array).filter(func(x: Dictionary) -> bool: return x["owner_id"] == who).size()
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_FIRM_VS"), "Head"))
	var rows: Array = [["UI_WORTH", eng.get_valuation(c), eng.get_valuation(me), true], ["UI_REV", int(c["report"].get("rev", 0)), int(me["report"].get("rev", 0)), true],
		["UI_FIRM_LINES", count.call("routes", c["id"]), count.call("routes", "player"), false], ["UI_FIRM_CARS", count.call("vehicles", c["id"]), count.call("vehicles", "player"), false],
		["UI_FIRM_TOWNS", GoalSystem.connected_towns(eng, c["id"]).size(), GoalSystem.connected_towns(eng, "player").size(), false], ["UI_FIRM_MOVED", int(c["lifetime_delivered"]), int(me["lifetime_delivered"]), false]]
	var them: Color = c.get("color", UiKit.SKY)
	for r: Array in rows:
		var say := func(v: int) -> String: return Msg.money(v) if r[3] else "%d" % v
		out.add_child(UiKit.stat(_t(r[0]), _t("UI_FIRM_VS_V") % [say.call(int(r[1])), say.call(int(r[2]))], UiKit.GOOD if int(r[2]) >= int(r[1]) else UiKit.BAD))
		out.add_child(VersusBar.make(float(r[1]), float(r[2]), them))


# 노선마다 어디를 잇고, 무엇으로 몇 대를 돌리며, 얼마를 벌었나
static func _firm_lines(eng: TycoonEngine, id: String, lines: Array, out: VBoxContainer) -> void:
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_FIRM_BEST"), "Head"))
	if lines.is_empty():
		out.add_child(UiKit.label(_t("UI_ST_NO_LINE"), "Dim", true))
	var list: Array = lines.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["total_profit"]) > int(b["total_profit"]))
	for r: Dictionary in list.slice(0, 10):
		var cars: Array = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["route_id"] == r["id"])
		var full: int = 0
		var room: int = 0
		for v: Dictionary in cars:
			full += OpsSystem.load_total(v)
			room += int(v["capacity"])
		var spec: String = Names.vehicle_spec(cars[0]["spec_id"]) if not cars.is_empty() else "–"
		out.add_child(UiKit.card([UiKit.stat(RouteSystem.display_name(eng, r), Msg.money(int(r["total_profit"])), UiKit.GOOD if int(r["total_profit"]) >= 0 else UiKit.BAD),
			UiKit.label(_t("UI_FIRM_LINE_B") % [_t("UI_MODE_" + String(r["mode"]).to_upper()), spec, cars.size(), roundi(100.0 * float(full) / float(maxi(1, room)))], "Dim", true)]))
	if list.size() > 10:
		out.add_child(UiKit.label(_t("UI_FIRM_MORE") % (list.size() - 10), "Dim"))


static func _firm_plants(eng: TycoonEngine, id: String, out: VBoxContainer) -> void:
	var own: Array = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return int(i["owner_shares"].get(id, 0)) > 0)
	if own.is_empty():
		return
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_FIRM_PLANTS"), "Head"))
	for i: Dictionary in own:
		out.add_child(UiKit.stat("%s  Lv.%d" % [Names.industry(i), int(i["level"])], _t("UI_FIRM_PLANT_V") % [int(i["owner_shares"][id]), PlantTech.tech(i)]))


# ===== 연혁 =====
static func _history(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	out.add_child(_firm_tabs(hud, true))
	var log: Array = Ext.MODULES["annals"].story(eng, hud.info_firm)
	log.reverse()
	var year: String = ""
	for e: Dictionary in log.slice(0, 80):
		var y: String = String(e["date"]).get_slice(".", 0)
		if y != year:
			year = y
			out.add_child(UiKit.label(y, "Head"))
		var day: Label = UiKit.label(_t("UI_MONTH_N") % int(String(e["date"]).get_slice(".", 1)), "Dim")
		day.custom_minimum_size.x = 40
		day.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words: String = _event(e)
		if hud.info_firm == "":
			var c: Dictionary = eng.get_company(e["who"])
			words = "%s: %s" % [Names.company(c) if not c.is_empty() else "", words]
		var l: Label = UiKit.label(words, "", true)
		if e["who"] == "player":
			l.modulate = Color("#ffe3a3")
		out.add_child(UiKit.row([day, l], 6))


static func _event(e: Dictionary) -> String:
	if String(e["code"]).begins_with("ANN_MISSION_"):
		var m: Dictionary = Campaign.find(e["args"][0])
		return _t(e["code"]) % (Cast.t(m["title"]) if not m.is_empty() else "")
	return Msg.text(e["code"], e["args"])


# ===== 도시 =====
static func _towns(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var log: Dictionary = Ext.data(eng, "annals")["towns"]
	var mine: Array = GoalSystem.connected_towns(eng, "player").map(func(t: Dictionary) -> String: return t["id"])
	var list: Array = (eng.state["towns"] as Array).duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))
	var sum: int = 0
	for t: Dictionary in list:
		sum += int(t["population"])
	out.add_child(UiKit.stat(_t("UI_TOWN_SUM") % list.size(), _t("UI_PEOPLE") % String.num_int64(sum)))
	out.add_child(UiKit.stat(_t("UI_TOWN_MINE"), "%d / %d" % [mine.size(), list.size()]))
	for t: Dictionary in list:
		var hist: Array = log.get(t["id"], [])
		var head: Label = UiKit.label(Names.t(t["name"]), "Strong", true)
		var items: Array = [UiKit.row([head, _right(_t("UI_LINKED") if mine.has(t["id"]) else _t("UI_NOT_LINKED"), UiKit.GOOD if mine.has(t["id"]) else UiKit.DIM)])]
		var old: int = int(hist[maxi(0, hist.size() - 12)]) if not hist.is_empty() else int(t["population"])
		var grown: int = int(t["population"]) - old
		items.append(UiKit.stat(_t("UI_PEOPLE") % String.num_int64(int(t["population"])), "%+d" % grown if grown != 0 else "", UiKit.GOOD))
		if hist.size() >= 2:
			var line := Sparkline.new()
			line.values = hist
			line.custom_minimum_size = Vector2(0, 26)
			items.append(line)
		items.append(UiKit.meter(_t("UI_TOWN_SERVICE"), float(t["service_score"]), 100.0, "%d%%" % int(t["service_score"]), UiKit.SKY))
		var rivals: Array = (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool: return not c["is_human"] and c["active"] and GoalSystem.connected_towns(eng, c["id"]).any(func(x: Dictionary) -> bool: return x["id"] == t["id"]))
		if not rivals.is_empty():
			items.append(UiKit.label(_t("UI_TOWN_RIVALS") % ", ".join(rivals.map(func(c: Dictionary) -> String: return Names.company(c))), "Dim", true))
		out.add_child(UiKit.card(items))
	var takes: Array = (GameData.TOWN_ACCEPTED if Lands.world(eng) == "earth" else GameData.SPACE_ACCEPTED).filter(func(c: String) -> bool: return int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]))
	out.add_child(UiKit.label(_t("UI_TOWN_TAKES") % ", ".join(takes.map(func(c: String) -> String: return Names.cargo(c))), "Dim", true))


# ===== 사업 현황 =====
static func _status(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var f: Dictionary = Ext.data(eng, "annals")["firms"].get("player", {})
	if (f.get("rev", []) as Array).size() >= 2:
		out.add_child(UiKit.label(_t("UI_REV_TREND"), "Head"))
		var g := TrendChart.new()
		g.custom_minimum_size = Vector2(0, 140)
		g.lines = [["rev", UiKit.GOOD, f["rev"]]]
		g.ends = [_t("UI_AGO") % ((f["rev"] as Array).size() - 1), _t("UI_THIS_MONTH")]
		out.add_child(g)
	_bars(out, _t("UI_BY_MODE"), me.get("by_mode", {}), func(k: String) -> String: return _t("UI_MODE_" + k.to_upper()), UiKit.GOLD)
	_bars(out, _t("UI_BY_CARGO"), me.get("by_cargo", {}), func(k: String) -> String: return Names.cargo(k), UiKit.SKY)
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["total_profit"]) > int(b["total_profit"]))
	if not lines.is_empty():
		out.add_child(UiKit.rule())
		out.add_child(UiKit.label(_t("UI_BEST_LINES"), "Head"))
		for r: Dictionary in lines.slice(0, 5):
			out.add_child(UiKit.stat(RouteSystem.display_name(eng, r), Msg.money(int(r["total_profit"])), UiKit.GOOD if int(r["total_profit"]) >= 0 else UiKit.BAD))
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_SIDE_BIZ"), "Head"))
	for p: Array in BusinessPanel.PAGES:
		var v: int = int(Ext.MODULES[p[0]].worth(eng))
		out.add_child(UiKit.stat(_t("UI_BIZ_" + String(p[0]).to_upper()), Msg.money(v) if v != 0 else _t("UI_NOT_YET"), UiKit.TEXT if v != 0 else UiKit.DIM))


static func _bars(out: VBoxContainer, title: String, d: Dictionary, name: Callable, tone: Color) -> void:
	if d.is_empty():
		return
	var keys: Array = d.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(d[a]) > int(d[b]))
	out.add_child(UiKit.label(title, "Head"))
	for k: String in keys.slice(0, 8):
		out.add_child(UiKit.meter(name.call(k), float(d[k]), maxf(1.0, float(d[keys[0]])), String.num_int64(int(d[k])), tone))


# ===== 세계관 =====
static func _lore(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var text: Dictionary = (load("res://scripts/content/lore.gd") as GDScript).get_script_constant_map()["TEXT"]
	out.add_child(UiKit.label(_t("UI_LORE_INTRO"), "", true))
	var land: String = "land/" + String(eng.state["config"].get("preset", "balanced"))
	if text.has(land):
		out.add_child(UiKit.rule())
		out.add_child(UiKit.label(_t("UI_LORE_LAND"), "Head"))
		out.add_child(UiKit.label(Cast.t(text[land]), "", true))
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_LORE_ERAS"), "Head"))
	for ch: Dictionary in Campaign.CHAPTERS:
		out.add_child(UiKit.card([UiKit.label("%s (%s)" % [Cast.t(ch["title"]), ch["years"]], "Strong", true), UiKit.label(_t("UI_LORE_ERA_%d" % int(ch["id"])), "", true)]))
	out.add_child(UiKit.rule())
	out.add_child(UiKit.label(_t("UI_LORE_PEOPLE"), "Head"))
	for who: String in Cast.PEOPLE:
		var p: Dictionary = Cast.PEOPLE[who]
		out.add_child(UiKit.row([Portrait.make(who, 50.0), UiKit.col([UiKit.label("%s, %s" % [Cast.t(p["name"]), Cast.t(p["role"])], "Strong", true), UiKit.label(_t("UI_WHO_" + who.to_upper()), "Dim", true)], 1)], 10))
