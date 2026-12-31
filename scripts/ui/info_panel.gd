class_name InfoPanel
extends RefCounted

# 자료실: 산업, 운임, 회사, 도시, 연혁, 사업 현황, 세계관, 음악.
# 모든 장은 [1단 한 줄 답 → 2단 고르기/할 일 → 3단 자세한 숫자] 차례를 따르고,
# 상단 고정 헤더의 [< 뒤로]·[× 닫기]를 그대로 쓴다.

# 자료실 8장의 아이콘을 기능별로 구분하고 산업 사슬은 연결 기호(line)로 제조와 구분한다(UX-18)
const PAGES: Array = [["industry", "line"], ["fare", "track"], ["firms", "company"], ["towns", "map"], ["history", "paper"], ["status", "goal"], ["lore", "world"], ["music", "sound"]]
const MODE_COLOR: Dictionary = {"rail": Color("#ffc53d"), "road": Color("#ff8a5c"), "sea": Color("#58b4ff"), "air": Color("#c79bff"), "hyperloop": Color("#5fe0c4")}
const HAUL: int = 40              # 운임을 견주는 거리(칸)
const LOT: int = 10               # 운임을 견주는 양


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func _signed(v: int) -> String:
	return ("+" if v > 0 else "") + Msg.money(v)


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
	out.add_child(UiKit.summary_card(_t("UI_W_INFO"), _t("UI_INFO_FRONT_DESC"), UiKit.SKY, "goal"))
	var tiles: Array = []
	for p: Array in PAGES:
		var b: Button = UiKit.tile(_t("UI_INFO_" + String(p[0]).to_upper()), "", p[1], func() -> void: hud.pick_page("info_page", p[0]))
		b.name = "Info_" + String(p[0])
		tiles.append(b)
	# 2열 배치로 영문 긴 제목(Industry chains, Business status 등)이 잘리지 않게 한다
	out.add_child(UiKit.grid(2, tiles))


# ===== 산업: 원료에서 도시까지 이어지는 값의 사슬 (UX-25 번호 장식 제거 + 잠금 고대비) =====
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
	f.add_theme_constant_override("h_separation", UiKit.SP_2)
	f.add_theme_constant_override("v_separation", UiKit.SP_2)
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
		out.add_child(UiKit.empty(_t("UI_INFO_CHAIN_NONE")))
		return

	var links: Array = chain(eng, hud.info_pick)
	var first: float = Fare.unit_price(links[1])
	var last_cargo: String = links[-1]
	var max_mult: float = Fare.unit_price(last_cargo) / maxf(0.01, first)
	var on_map_steps: int = 0
	for i: int in range(0, links.size(), 2):
		if int(count.get(links[i], 0)) > 0:
			on_map_steps += 1
	var total_steps: int = links.size() / 2

	# 1단: 한 줄 답 — 고른 사슬의 최종 가치 배수와 지도 현황
	var verdict: String = "%s → %s (x%.1f)" % [Names.cargo(links[1]), Names.cargo(last_cargo), max_mult]
	var detail: String = _t("UI_INFO_CHAIN_MAP") % [on_map_steps, total_steps]
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.GOLD, "line"))

	# 2단: 원료 고르기
	out.add_child(UiKit.label(_t("UI_CHAIN_PICK"), "Dim", true))
	var picks: Array = []
	for k: String in raw:
		picks.append(UiKit.button(Names.t(GameData.INDUSTRIES[k]["name"]), func() -> void: hud.pick_page("info_pick", k), "TabOn" if k == hud.info_pick else "Tab"))
	out.add_child(_flow(picks))
	out.add_child(UiKit.rule())

	# 3단: 사슬 단계 카드 — 번호 장식("1. 탄광") 대신 단계 배지(원료/가공/최종)를 쓰고 잠긴 시대는 locked_card로 대비를 지킨다(UX-25)
	for i: int in range(0, links.size(), 2):
		var def: Dictionary = GameData.INDUSTRIES[links[i]]
		var cargo: String = links[i + 1]
		var n: int = int(count.get(links[i], 0))
		var locked: bool = int(def["era"]) > int(eng.state["era"])
		var stage_lbl: String = _t("UI_STAGE_RAW") if i == 0 else (_t("UI_STAGE_FINAL") if i + 2 >= links.size() else _t("UI_STAGE_PROC"))
		var stage_tone: Color = UiKit.DIM_LOCKED if locked else (UiKit.GOLD if i + 2 >= links.size() else UiKit.SKY)
		var needs: Array = (def["accepts"] as Array).map(func(c: String) -> String: return Names.cargo(c))
		var map_txt: String = _t("UI_ERA_N") % int(def["era"]) if locked else _t("UI_ON_MAP") % n
		var items: Array = [
			UiKit.row([UiKit.badge(stage_lbl, stage_tone), UiKit.label(Names.t(def["name"]), "Strong", true), _right(map_txt, UiKit.DIM_LOCKED if locked or n == 0 else UiKit.GOOD)], UiKit.SP_2)
		]
		if not needs.is_empty():
			items.append(UiKit.label(_t("UI_NEEDS") % ", ".join(needs), "DimLocked" if locked else "Dim", true))
		items.append(UiKit.stat(_t("UI_MAKES") % Names.cargo(cargo), "%s  (x%.1f)" % [_lot_price(eng, cargo), Fare.unit_price(cargo) / maxf(0.01, first)], UiKit.DIM_LOCKED if locked else UiKit.GOLD))
		out.add_child(UiKit.locked_card(items) if locked else UiKit.card(items))

	out.add_child(UiKit.label((_t("UI_CHAIN_TOWN") if GameData.TOWN_ACCEPTED.has(last_cargo) or GameData.SPACE_ACCEPTED.has(last_cargo) else _t("UI_CHAIN_END")) % Names.cargo(last_cargo), "Dim", true))
	var side: Array = []
	for i: int in range(1, links.size(), 2):
		for k: String in _taken_by(links[i], eng):
			if not links.has(k):
				side.append(UiKit.stat("%s → %s" % [Names.cargo(links[i]), Names.t(GameData.INDUSTRIES[k]["name"])], ", ".join((GameData.INDUSTRIES[k]["produces"] as Array).map(func(c: String) -> String: return Names.cargo(c)))))
	if not side.is_empty():
		out.add_child(UiKit.rule())
		out.add_child(UiKit.section_head(_t("UI_CHAIN_SIDE")))
		out.add_child(UiKit.card(side))
	out.add_child(UiKit.label(_t("UI_CHAIN_NOTE") % [LOT, HAUL], "Dim", true))


static func _right(text: String, tone: Color) -> Label:
	var l: Label = UiKit.label(text, "Strong")
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_color_override("font_color", tone)
	return l


static func _lot_price(eng: TycoonEngine, cargo: String) -> String:
	return _cash(Fare.quote(cargo, LOT, float(HAUL), Fare.par_days(float(HAUL))) * Ext.MODULES["annals"].index(eng, cargo))


# ===== 운임 (UX-10, UX-16, UX-28: 열 제목 + 44pt 행 + 우측 정렬 숫자) =====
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

	var eco: float = float(Balance.ECONOMY_MULT.get(eng.state["economy_phase"], 1.0))
	var moved: Array = list.duplicate()
	moved.sort_custom(func(a: String, b: String) -> bool: return float(eng.state["market_mult"].get(a, 1.0)) > float(eng.state["market_mult"].get(b, 1.0)))
	var hot_cargo: String = moved[0] if not moved.is_empty() else ""
	var hot_mult: float = float(eng.state["market_mult"].get(hot_cargo, 1.0)) if hot_cargo != "" else 1.0

	# 1단: 한 줄 답 — 경기와 지금 가장 값진 짐
	var verdict: String = "%s (%s)" % [_t("UI_FARE_ECO") % _t("UI_ECO_" + String(eng.state["economy_phase"]).to_upper()), _pct(eco)]
	var detail: String = _t("UI_INFO_FARE_DETAIL") % [Names.cargo(hot_cargo), _pct(hot_mult), (eng.state["subsidies"] as Array).size()] if hot_cargo != "" else _t("UI_FARE_NOW")
	out.add_child(UiKit.summary_card(verdict, detail, _tone(eco), "track"))

	# 지금 운임을 흔드는 일
	var now_rows: Array = [UiKit.stat(_t("UI_FARE_ECO") % _t("UI_ECO_" + String(eng.state["economy_phase"]).to_upper()), _pct(eco), _tone(eco))]
	for s: Dictionary in eng.state["subsidies"]:
		now_rows.append(UiKit.stat(_t("UI_FARE_SUB") % Names.cargo(s["cargo"]), "%s · %s" % [_pct(Balance.SUBSIDY_MULT), _t("UI_MONTHS") % int(s["months_left"])], UiKit.GOOD))
	for c: String in ([moved[0], moved[-1]] if moved.size() > 1 else moved):
		var m: float = float(eng.state["market_mult"].get(c, 1.0))
		if absf(m - 1.0) >= 0.02:
			now_rows.append(UiKit.stat(_t("UI_FARE_HOT" if m > 1.0 else "UI_FARE_COLD") % Names.cargo(c), _pct(m), _tone(m)))
	if int(eng.state["era"]) >= 4:
		now_rows.append(UiKit.label(_t("UI_FARE_CARBON"), "Dim", true))
	out.add_child(UiKit.card(now_rows))

	# 2단: 고른 화물의 수송 수단별 운임 추이
	var pick: String = hud.info_cargo
	var now: float = an.index(eng, pick)
	var past: Array = (log.get(pick, []) as Array) + [now]
	out.add_child(UiKit.section_head(_t("UI_FARE_OF") % Names.cargo(pick)))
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
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keys.append(UiKit.row([dot, UiKit.label("%s %s" % [_t("UI_MODE_" + mode.to_upper()), _cash(base * now)], "Strong")], UiKit.SP_1))
	for r: HBoxContainer in keys:
		r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_child(graph)
	out.add_child(_flow(keys))
	out.add_child(UiKit.rule())

	# 3단: 전체 화물 표 — 영어 긴 화물명이나 많은 수단에서도 잘리지 않게 2줄 카드형/확장 열 폭을 자동 선택한다(UX-10, UX-16, UX-28)
	out.add_child(UiKit.section_head(_t("UI_FARE_ALL")))
	var active_modes: Array = []
	for mode: String in MODE_COLOR:
		for c: String in list:
			if mode_fare(eng, c, mode) > 0.0:
				active_modes.append(mode)
				break
	var is_ko: bool = TranslationServer.get_locale().begins_with("ko")
	var panel_w: float = hud._panel.size.x if (hud._panel != null and hud._panel.size.x > 0.0) else (hud.get_viewport().get_visible_rect().size.x if hud.is_inside_tree() and hud.get_viewport() != null else 380.0)
	var stacked_rows: bool = (not is_ko and panel_w < 420.0) or (active_modes.size() >= 4 and panel_w < 380.0)
	var cargo_w: float = 120.0 if not is_ko else 88.0
	if stacked_rows:
		var mode_headers: Array = []
		for mode: String in active_modes:
			var mh: Label = UiKit.label(_t("UI_MODE_" + mode.to_upper()), "Strong")
			mh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			mh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mh.add_theme_color_override("font_color", MODE_COLOR[mode])
			mode_headers.append(mh)
		# 카드 안쪽 좌우 여백(SP_3)과 정확히 맞춰 열 제목과 숫자의 우측 끝선을 1px까지 정렬한다(UX-10)
		var hdr_margin := MarginContainer.new()
		hdr_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_margin.add_theme_constant_override("margin_left", UiKit.SP_3)
		hdr_margin.add_theme_constant_override("margin_right", UiKit.SP_3)
		hdr_margin.add_child(UiKit.row(mode_headers, UiKit.SP_2))
		out.add_child(hdr_margin)
	else:
		var header_cells: Array = []
		var cargo_h: Label = UiKit.label(_t("UI_COL_CARGO"), "Dim")
		cargo_h.custom_minimum_size.x = cargo_w
		header_cells.append(cargo_h)
		for mode: String in active_modes:
			var mh: Label = UiKit.label(_t("UI_MODE_" + mode.to_upper()), "Strong")
			mh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			mh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mh.add_theme_color_override("font_color", MODE_COLOR[mode])
			header_cells.append(mh)
		var chg_h: Label = UiKit.label(_t("UI_COL_1Y"), "Dim")
		chg_h.custom_minimum_size.x = 48
		chg_h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		header_cells.append(chg_h)
		out.add_child(UiKit.row(header_cells, UiKit.SP_1))
	out.add_child(UiKit.rule())

	for c: String in list:
		var hist: Array = log.get(c, [])
		var i: float = an.index(eng, c)
		var old: float = float(hist[maxi(0, hist.size() - 12)]) if not hist.is_empty() else i
		var cells: Array = []
		for mode: String in active_modes:
			var base: float = mode_fare(eng, c, mode)
			var l: Label = UiKit.label(_cash(base * i) if base > 0.0 else "–", "Strong" if base > 0.0 else "Dim")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if base > 0.0:
				l.add_theme_color_override("font_color", MODE_COLOR[mode])
			cells.append(l)
		# 화물 선택 단추 높이를 44pt(UiKit.TOUCH)로 맞춰 터치 기준을 지킨다(UX-10, UX-16)
		var go: Button = UiKit.button(Names.cargo(c), func() -> void: hud.pick_page("info_cargo", c), "TabOn" if c == pick else "Tab", "", stacked_rows)
		go.clip_text = true
		go.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		go.alignment = HORIZONTAL_ALIGNMENT_LEFT if stacked_rows else HORIZONTAL_ALIGNMENT_CENTER
		go.custom_minimum_size = Vector2(0.0 if stacked_rows else cargo_w, float(UiKit.TOUCH))
		var chg: float = (i / maxf(0.01, old) - 1.0) * 100.0
		var tag: Label = UiKit.label("%+.0f%%" % chg if absf(chg) >= 0.5 else "0%", "Strong")
		tag.add_theme_color_override("font_color", UiKit.GOOD if chg > 0.5 else (UiKit.BAD if chg < -0.5 else UiKit.DIM))
		tag.custom_minimum_size.x = 48
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if stacked_rows:
			out.add_child(UiKit.card([UiKit.row([go, tag], UiKit.SP_2), UiKit.row(cells, UiKit.SP_2)]))
		else:
			out.add_child(UiKit.row([go] + cells + [tag], UiKit.SP_1))


static func _pct(m: float) -> String:
	return "%+.0f%%" % ((m - 1.0) * 100.0) if absf(m - 1.0) >= 0.005 else "0%"


static func _tone(m: float) -> Color:
	return UiKit.GOOD if m > 1.005 else (UiKit.BAD if m < 0.995 else UiKit.TEXT)


# ===== 회사 (UX-05 부호·색 통일, UX-22 3단 구조, UX-31 빈 노선 안내) =====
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
	var c: Dictionary = eng.get_company(hud.info_firm)
	if c.is_empty():
		return
	var id: String = c["id"]
	var f: Dictionary = Ext.data(eng, "annals")["firms"].get(id, {})
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == id)
	var cars_total: int = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == id).size()
	var rep: Dictionary = c["report"]
	var val: int = eng.get_valuation(c)
	var active: bool = bool(c.get("active", true)) or c["is_human"]

	# 1단: 한 줄 답
	var net_val: int = int(rep.get("net", 0))
	var verdict: String = "%s · %s" % [Names.company(c), _t("UI_CLOSED") if not active else Msg.money(val)]
	var detail: String = _t("UI_INFO_FIRM_DETAIL") % [_signed(net_val), String(c["credit_rating"]), lines.size(), cars_total]
	var sum_tone: Color = UiKit.BAD if (not active or net_val < 0) else (UiKit.GOOD if net_val > 0 else UiKit.SKY)
	out.add_child(UiKit.summary_card(verdict, detail, sum_tone, "company"))

	# 2단: 회사 선택 탭 + 연혁 바로가기
	out.add_child(_firm_tabs(hud, false))
	out.add_child(UiKit.button(_t("UI_INFO_HISTORY"), func() -> void: hud.pick_page("info_page", "history"), "", "paper", true))

	# 3단: 자세한 숫자
	if RivalSystem.PERSONA.has(c.get("persona", "")):
		var who: String = RivalSystem.PERSONA[c["persona"]]["who"]
		var face: Portrait = Portrait.make(who, 56.0)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		out.add_child(UiKit.card([UiKit.row([face, UiKit.col([UiKit.label(Cast.t(Cast.PEOPLE[who]["name"]), "Strong"), UiKit.label(Cast.t(Cast.PEOPLE[who]["role"]), "Dim", true)], UiKit.SP_1)], UiKit.SP_2)]))

	var head_rows: Array = [UiKit.stat(_t("UI_WORTH"), Msg.money(val), UiKit.GOLD)]
	if (f.get("worth", []) as Array).size() >= 2:
		var g := TrendChart.new()
		g.custom_minimum_size = Vector2(0, 132)
		g.lines = [["worth", UiKit.GOLD, f["worth"]]]
		g.ends = [_t("UI_AGO") % ((f["worth"] as Array).size() - 1), _t("UI_THIS_MONTH")]
		head_rows.append(g)
	if not rep.is_empty():
		head_rows.append(UiKit.stat(_t("UI_REV"), "+" + Msg.money(int(rep["rev"])), UiKit.GOOD))
		head_rows.append(UiKit.stat(_t("UI_NET"), _signed(net_val), UiKit.signed_tone(float(net_val))))
	head_rows.append(UiKit.stat(_t("UI_CREDIT"), String(c["credit_rating"])))
	head_rows.append(UiKit.stat(_t("UI_LOAN"), Msg.money(FinanceSystem.debt(c))))
	out.add_child(UiKit.card(head_rows))

	var net_rows: Array = []
	for mode: String in MODE_COLOR:
		var n: int = lines.filter(func(r: Dictionary) -> bool: return r["mode"] == mode).size()
		var cars: int = (eng.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["owner_id"] == id and v["mode"] == mode).size()
		if n > 0:
			net_rows.append(UiKit.stat(_t("UI_MODE_" + mode.to_upper()), _t("UI_LINES_CARS") % [n, cars]))
	net_rows.append(UiKit.stat(_t("UI_FIRM_TOWNS"), "%d / %d" % [GoalSystem.connected_towns(eng, id).size(), (eng.state["towns"] as Array).size()]))
	net_rows.append(UiKit.stat(_t("UI_FIRM_STATIONS"), "%d" % (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == id).size()))
	net_rows.append(UiKit.stat(_t("UI_FIRM_MOVED"), String.num_int64(int(c["lifetime_delivered"]))))
	out.add_child(UiKit.card(net_rows))

	_firm_books(eng, c, out)
	if id != "player":
		_firm_versus(eng, c, out)
	_firm_lines(hud, eng, id, lines, out)
	_firm_plants(eng, id, out)
	out.add_child(UiKit.section_head(_t("UI_SHARES")))
	var share_rows: Array = []
	for h: String in c["shareholders"]:
		if int(c["shareholders"][h]) > 0:
			var owner: Dictionary = eng.get_company(h) if h.begins_with("player") or h.begins_with("ai") else {}
			share_rows.append(UiKit.stat(Names.company(owner) if not owner.is_empty() else _t("UI_HOLDER_SELF" if h == "self" else "UI_HOLDER_PUBLIC"), "%d%%" % int(c["shareholders"][h])))
	if not share_rows.is_empty():
		out.add_child(UiKit.card(share_rows))


# 지난달 살림: Panels._report와 동일한 부호(+/-)·색 규격을 써 혼선을 없앤다(UX-05)
static func _firm_books(eng: TycoonEngine, c: Dictionary, out: VBoxContainer) -> void:
	var rep: Dictionary = c["report"]
	if rep.is_empty():
		return
	out.add_child(UiKit.section_head(_t("UI_FIRM_BOOKS")))
	var staff_pay: int = Panels._monthly_staff_pay(eng) if c["id"] == "player" else 0
	var rows: Array = Panels.build_ledger_rows(rep, staff_pay)
	rows.append(UiKit.rule())
	var upkeep_est: int = FinanceSystem.monthly_upkeep(eng, c["id"])
	rows.append(UiKit.stat(_t("UI_FIRM_CASH"), Msg.money(int(c["cash"])), UiKit.BAD if int(c["cash"]) < 0 else UiKit.TEXT))
	rows.append(UiKit.stat(_t("UI_FIRM_FLEET_COST"), ("-" + Msg.money(upkeep_est)) if upkeep_est > 0 else Msg.money(0), UiKit.DIM))
	out.add_child(UiKit.card(rows))


# 우리 회사와 견주기
static func _firm_versus(eng: TycoonEngine, c: Dictionary, out: VBoxContainer) -> void:
	var me: Dictionary = eng.get_player()
	var count := func(list: String, who: String) -> int: return (eng.state[list] as Array).filter(func(x: Dictionary) -> bool: return x["owner_id"] == who).size()
	out.add_child(UiKit.section_head(_t("UI_FIRM_VS")))
	var rows: Array = [["UI_WORTH", eng.get_valuation(c), eng.get_valuation(me), true], ["UI_REV", int(c["report"].get("rev", 0)), int(me["report"].get("rev", 0)), true],
		["UI_FIRM_LINES", count.call("routes", c["id"]), count.call("routes", "player"), false], ["UI_FIRM_CARS", count.call("vehicles", c["id"]), count.call("vehicles", "player"), false],
		["UI_FIRM_TOWNS", GoalSystem.connected_towns(eng, c["id"]).size(), GoalSystem.connected_towns(eng, "player").size(), false], ["UI_FIRM_MOVED", int(c["lifetime_delivered"]), int(me["lifetime_delivered"]), false]]
	var them: Color = c.get("color", UiKit.SKY)
	var card_rows: Array = []
	for r: Array in rows:
		var say := func(v: int) -> String: return Msg.money(v) if r[3] else "%d" % v
		card_rows.append(UiKit.stat(_t(r[0]), _t("UI_FIRM_VS_V") % [say.call(int(r[1])), say.call(int(r[2]))], UiKit.GOOD if int(r[2]) >= int(r[1]) else UiKit.BAD))
		card_rows.append(VersusBar.make(float(r[1]), float(r[2]), them))
	out.add_child(UiKit.card(card_rows))


# 노선마다 어디를 잇고, 무엇으로 몇 대를 돌리며, 얼마를 벌었나(적자·끊김 표시 포함)
static func _firm_lines(hud: HudController, eng: TycoonEngine, id: String, lines: Array, out: VBoxContainer) -> void:
	out.add_child(UiKit.section_head(_t("UI_FIRM_BEST")))
	if lines.is_empty():
		if id == "player":
			out.add_child(UiKit.empty(_t("UI_ST_NO_LINE"), _t("UI_NO_LINES"), _t("UI_NEW_LINE"), func() -> void: hud.start_tool("line")))
		else:
			out.add_child(UiKit.label(_t("UI_ST_NO_LINE"), "Dim", true))
		return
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
		var prof: int = int(r["total_profit"])
		var rows: Array = [
			UiKit.stat(RouteSystem.display_name(eng, r), _signed(prof), UiKit.signed_tone(float(prof))),
			UiKit.label(_t("UI_FIRM_LINE_B") % [_t("UI_MODE_" + String(r["mode"]).to_upper()), spec, cars.size(), roundi(100.0 * float(full) / float(maxi(1, room)))], "Dim", true)
		]
		if r["status"] == "broken":
			rows.append(UiKit.badge(_t("UI_BADGE_TRACK_BROKEN"), UiKit.BAD, "alert"))
		out.add_child(UiKit.card(rows))
	if list.size() > 10:
		out.add_child(UiKit.label(_t("UI_FIRM_MORE") % (list.size() - 10), "Dim"))


static func _firm_plants(eng: TycoonEngine, id: String, out: VBoxContainer) -> void:
	var own: Array = (eng.state["industries"] as Array).filter(func(i: Dictionary) -> bool: return int(i["owner_shares"].get(id, 0)) > 0)
	if own.is_empty():
		return
	out.add_child(UiKit.section_head(_t("UI_FIRM_PLANTS")))
	var rows: Array = []
	for i: Dictionary in own:
		rows.append(UiKit.stat("%s  Lv.%d" % [Names.industry(i), int(i["level"])], _t("UI_FIRM_PLANT_V") % [int(i["owner_shares"][id]), PlantTech.tech(i)]))
	out.add_child(UiKit.card(rows))


# ===== 연혁 =====
static func _history(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var log: Array = Ext.MODULES["annals"].story(eng, hud.info_firm)
	log.reverse()
	var latest: String = "%s · %s" % [String(log[0]["date"]), _event(log[0])] if not log.is_empty() else _t("UI_INFO_HIST_NONE_SHORT")
	out.add_child(UiKit.summary_card(_t("UI_INFO_HIST_COUNT") % log.size(), latest, UiKit.SKY, "paper"))
	out.add_child(_firm_tabs(hud, true))
	if log.is_empty():
		out.add_child(UiKit.empty(_t("UI_INFO_HIST_EMPTY")))
		return
	var year: String = ""
	for e: Dictionary in log.slice(0, 80):
		var y: String = String(e["date"]).get_slice(".", 0)
		if y != year:
			year = y
			out.add_child(UiKit.section_head(y))
		var day: Label = UiKit.label(_t("UI_MONTH_N") % int(String(e["date"]).get_slice(".", 1)), "Dim")
		day.custom_minimum_size.x = 44
		day.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words: String = _event(e)
		if hud.info_firm == "":
			var c: Dictionary = eng.get_company(e["who"])
			words = "%s: %s" % [Names.company(c) if not c.is_empty() else "", words]
		var l: Label = UiKit.label(words, "", true)
		if e["who"] == "player":
			l.add_theme_color_override("font_color", Color("#ffe3a3"))
		out.add_child(UiKit.row([day, l], UiKit.SP_2))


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
	var next_unlinked: Dictionary = {}
	for t: Dictionary in list:
		sum += int(t["population"])
		if next_unlinked.is_empty() and not mine.has(t["id"]):
			next_unlinked = t

	# 1단: 한 줄 답 — 연결률과 아직 잇지 않은 가장 큰 도시
	var verdict: String = _t("UI_INFO_TOWNS_LINKED") % [mine.size(), list.size()]
	var detail: String = _t("UI_INFO_TOWNS_UNLINKED") % [_t("UI_PEOPLE") % String.num_int64(sum), Names.t(next_unlinked["name"])] if not next_unlinked.is_empty() else _t("UI_INFO_TOWNS_ALL_LINKED") % (_t("UI_PEOPLE") % String.num_int64(sum))
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.GOOD if next_unlinked.is_empty() else UiKit.SKY, "map"))

	# 2단: 가장 큰 미연결 도시로 바로 이동
	if not next_unlinked.is_empty():
		var target_pos := Vector2(next_unlinked["x"], next_unlinked["y"])
		out.add_child(UiKit.button(_t("UI_INFO_TOWNS_FIND") % Names.t(next_unlinked["name"]), func() -> void:
			hud.minimap_jump_requested.emit(target_pos)
			hud.close_panel(), "", "map", true))

	# 3단: 도시 카드 목록
	for t: Dictionary in list:
		var hist: Array = log.get(t["id"], [])
		var linked: bool = mine.has(t["id"])
		var head: Label = UiKit.label(Names.t(t["name"]), "Strong", true)
		var st_badge: PanelContainer = UiKit.badge(_t("UI_LINKED") if linked else _t("UI_NOT_LINKED"), UiKit.GOOD if linked else UiKit.DIM, "check" if linked else "")
		var items: Array = [UiKit.row([head, st_badge], UiKit.SP_2)]
		var old: int = int(hist[maxi(0, hist.size() - 12)]) if not hist.is_empty() else int(t["population"])
		var grown: int = int(t["population"]) - old
		items.append(UiKit.stat(_t("UI_PEOPLE") % String.num_int64(int(t["population"])), "%+d" % grown if grown != 0 else "", UiKit.signed_tone(float(grown))))
		if hist.size() >= 2:
			var line := Sparkline.new()
			line.values = hist
			line.custom_minimum_size = Vector2(0, 28)
			items.append(line)
		items.append(UiKit.meter(_t("UI_TOWN_SERVICE"), float(t["service_score"]), 100.0, "%d%%" % int(t["service_score"]), UiKit.SKY))
		var rivals: Array = (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool: return not c["is_human"] and c["active"] and GoalSystem.connected_towns(eng, c["id"]).any(func(x: Dictionary) -> bool: return x["id"] == t["id"]))
		if not rivals.is_empty():
			items.append(UiKit.label(_t("UI_TOWN_RIVALS") % ", ".join(rivals.map(func(c: Dictionary) -> String: return Names.company(c))), "Dim", true))
		var pos := Vector2(t["x"], t["y"])
		items.append(UiKit.button(_t("UI_SHOW"), func() -> void:
			hud.minimap_jump_requested.emit(pos)
			hud.close_panel(), "Ghost", "map", true))
		out.add_child(UiKit.card(items))
	var takes: Array = (GameData.TOWN_ACCEPTED if Lands.world(eng) == "earth" else GameData.SPACE_ACCEPTED).filter(func(c: String) -> bool: return int(GameData.CARGOS[c]["era"]) <= int(eng.state["era"]))
	out.add_child(UiKit.label(_t("UI_TOWN_TAKES") % ", ".join(takes.map(func(c: String) -> String: return Names.cargo(c))), "Dim", true))


# ===== 사업 현황 =====
static func _status(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var me: Dictionary = eng.get_player()
	var f: Dictionary = Ext.data(eng, "annals")["firms"].get("player", {})
	var lines: Array = (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player")
	var losing: Array = lines.filter(func(r: Dictionary) -> bool: return int(r["last_rev"]) - int(r["last_cost"]) < 0)
	var side_total: int = 0
	for p: Array in BusinessPanel.PAGES:
		side_total += int(Ext.MODULES[p[0]].worth(eng))

	# 1단: 한 줄 답
	var delivered: int = int(me["lifetime_delivered"])
	var verdict: String = _t("UI_INFO_STATUS_SUM") % [lines.size(), String.num_int64(delivered)]
	var detail: String = _t("UI_INFO_STATUS_LOSS") % [losing.size(), Msg.money(side_total)] if not losing.is_empty() else _t("UI_INFO_STATUS_SIDE") % Msg.money(side_total)
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.BAD if not losing.is_empty() else (UiKit.GOOD if not lines.is_empty() else UiKit.SKY), "goal"))

	# 2단: 빈 상태 안내 또는 적자 노선 바로가기
	if lines.is_empty():
		out.add_child(UiKit.empty(_t("UI_ST_NO_LINE"), _t("UI_NO_LINES"), _t("UI_NEW_LINE"), func() -> void: hud.start_tool("line")))
	elif not losing.is_empty():
		out.add_child(UiKit.alert_strip(_t("UI_INFO_STATUS_ALERT") % losing.size(), UiKit.BAD, _t("UI_TAB_LINES"), func() -> void:
			hud.open_line = losing[0]["id"]
			hud.open_tab = ""
			hud.toggle_panel("lines")))

	# 3단: 매출 추이·수단별·화물별·최고 노선·부속 사업
	if (f.get("rev", []) as Array).size() >= 2:
		out.add_child(UiKit.section_head(_t("UI_REV_TREND")))
		var g := TrendChart.new()
		g.custom_minimum_size = Vector2(0, 140)
		g.lines = [["rev", UiKit.GOOD, f["rev"]]]
		g.ends = [_t("UI_AGO") % ((f["rev"] as Array).size() - 1), _t("UI_THIS_MONTH")]
		out.add_child(g)
	_bars(out, _t("UI_BY_MODE"), me.get("by_mode", {}), func(k: String) -> String: return _t("UI_MODE_" + k.to_upper()), UiKit.GOLD)
	_bars(out, _t("UI_BY_CARGO"), me.get("by_cargo", {}), func(k: String) -> String: return Names.cargo(k), UiKit.SKY)
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["total_profit"]) > int(b["total_profit"]))
	if not lines.is_empty():
		out.add_child(UiKit.section_head(_t("UI_BEST_LINES")))
		var best_rows: Array = []
		for r: Dictionary in lines.slice(0, 5):
			var prof: int = int(r["total_profit"])
			best_rows.append(UiKit.stat(RouteSystem.display_name(eng, r), _signed(prof), UiKit.signed_tone(float(prof))))
		out.add_child(UiKit.card(best_rows))
	out.add_child(UiKit.section_head(_t("UI_SIDE_BIZ")))
	var biz_rows: Array = []
	for p: Array in BusinessPanel.PAGES:
		var v: int = int(Ext.MODULES[p[0]].worth(eng))
		biz_rows.append(UiKit.stat(_t("UI_BIZ_" + String(p[0]).to_upper()), Msg.money(v) if v != 0 else _t("UI_NOT_YET"), UiKit.TEXT if v != 0 else UiKit.DIM))
	out.add_child(UiKit.card(biz_rows))


static func _bars(out: VBoxContainer, title: String, d: Dictionary, name: Callable, tone: Color) -> void:
	if d.is_empty():
		return
	var keys: Array = d.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(d[a]) > int(d[b]))
	out.add_child(UiKit.section_head(title))
	var rows: Array = []
	for k: String in keys.slice(0, 8):
		rows.append(UiKit.meter(name.call(k), float(d[k]), maxf(1.0, float(d[keys[0]])), String.num_int64(int(d[k])), tone))
	out.add_child(UiKit.card(rows))


# ===== 세계관 =====
static func _lore(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var text: Dictionary = (load("res://scripts/content/lore.gd") as GDScript).get_script_constant_map()["TEXT"]
	var era_idx: int = clampi(int(eng.state["era"]) - 1, 0, Campaign.CHAPTERS.size() - 1)
	var cur_ch: Dictionary = Campaign.CHAPTERS[era_idx]
	out.add_child(UiKit.summary_card("%s (%s)" % [Cast.t(cur_ch["title"]), cur_ch["years"]], _t("UI_INFO_LORE_NOW") % [int(eng.state["year"]), int(eng.state["era"])], UiKit.GOLD, "world"))
	out.add_child(UiKit.label(_t("UI_LORE_INTRO"), "", true))
	var land: String = "land/" + String(eng.state["config"].get("preset", "balanced"))
	if text.has(land):
		out.add_child(UiKit.section_head(_t("UI_LORE_LAND")))
		out.add_child(UiKit.card([UiKit.label(Cast.t(text[land]), "", true)]))
	out.add_child(UiKit.section_head(_t("UI_LORE_ERAS")))
	for ch: Dictionary in Campaign.CHAPTERS:
		out.add_child(UiKit.card([UiKit.label("%s (%s)" % [Cast.t(ch["title"]), ch["years"]], "Strong", true), UiKit.label(_t("UI_LORE_ERA_%d" % int(ch["id"])), "", true)]))
	out.add_child(UiKit.section_head(_t("UI_LORE_PEOPLE")))
	for who: String in Cast.PEOPLE:
		var p: Dictionary = Cast.PEOPLE[who]
		var face: Portrait = Portrait.make(who, 52.0)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		out.add_child(UiKit.card([UiKit.row([face, UiKit.col([UiKit.label("%s, %s" % [Cast.t(p["name"]), Cast.t(p["role"])], "Strong", true), UiKit.label(_t("UI_WHO_" + who.to_upper()), "Dim", true)], UiKit.SP_1)], UiKit.SP_2)]))
