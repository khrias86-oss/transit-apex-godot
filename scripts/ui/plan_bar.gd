class_name PlanBar
extends RefCounted

# 노선 계획 막대, 선로 견적, 지도 정보 카드 빌더. HudController에서 분리해 800줄 이하 모듈 구조를 지킨다(UX-38).


static func _tr(k: String) -> String:
	return String(TranslationServer.translate(k))


# 노선 만들기 4단계 진행 줄: 출발 → 도착 → 견적 → 짓기(UX-04)
static func step_strip(active: int) -> HBoxContainer:
	var labels_list: Array = [_tr("UI_STEP_FROM"), _tr("UI_STEP_TO"), _tr("UI_STEP_QUOTE"), _tr("UI_STEP_BUILD")]
	var parts: Array = []
	for i: int in range(labels_list.size()):
		var step_no: int = i + 1
		var done: bool = step_no < active
		var cur: bool = step_no == active
		var text: String = ("✓ " + String(labels_list[i])) if done else ("%d %s" % [step_no, labels_list[i]])
		var lbl: Label = UiKit.label(text, "Strong" if (cur or done) else "Dim")
		lbl.add_theme_color_override("font_color", UiKit.GOLD if cur else (UiKit.GOOD if done else UiKit.DIM))
		parts.append(lbl)
		if i < labels_list.size() - 1:
			parts.append(UiKit.label("→", "Dim"))
	var strip: HBoxContainer = UiKit.row(parts, UiKit.SP_1)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return strip


static func available_line_modes(hud: HudController) -> Array[String]:
	var out: Array[String] = []
	if hud.engine == null:
		return out
	for m: String in ["rail", "road", "truck", "sea", "air", "hyperloop"]:
		if m == "truck" and Lands.world(hud.engine) == "space":
			continue
		if GameData.get_available_vehicles("road" if m == "truck" else m, int(hud.engine.state["era"]), Lands.world(hud.engine)).is_empty():
			continue
		if Trials.banned(hud.engine, "player", "road" if m == "truck" else m):
			continue
		out.append(m)
	return out


static func show_hint(hud: HudController, text: String) -> void:
	hud._plan_deep = true
	UiKit.clear(hud._plan_body)
	if hud.line_mode != "":
		var step: int = 1 if (text == _tr("UI_PICK_A") or text.contains("핀 1") or text.contains("pin 1")) else 2
		hud._plan_body.add_child(UiKit.row([step_strip(step), UiKit.button(_tr("UI_CANCEL"), func() -> void: hud.plan_cancelled.emit(), "Ghost")], UiKit.SP_2))
		hud._plan_body.add_child(UiKit.label(text, "Strong", true))
		add_mode_row(hud)
	else:
		var l: Label = UiKit.label(text, "Strong", true)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hud._plan_body.add_child(UiKit.row([l, UiKit.button(_tr("UI_CANCEL"), func() -> void: hud.plan_cancelled.emit())], UiKit.SP_2))
	hud._open_plan()


# 지금 시대에 차량이 있는 이동 수단만 보여 준다.
static func add_mode_row(hud: HudController) -> void:
	if hud.line_mode == "":
		return
	var picks: Array = []
	for m: String in available_line_modes(hud):
		var b: Button = UiKit.button(_tr("UI_PICK_" + m.to_upper()), func() -> void: hud.line_mode_picked.emit(m), "TabOn" if m == hud.line_mode else "Tab", HudController.MODE_ICONS[m], true)
		b.name = "Mode_" + m
		# 세로에서는 그림 위·글 아래로 좁은 폭에 맞추고, 가로에서는 한 줄로 세로 높이를 아낀다
		if hud._portrait:
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.custom_minimum_size.y = UiKit.TOUCH_LG
		else:
			b.custom_minimum_size.y = UiKit.TOUCH
		picks.append(b)
	if picks.size() > 1:
		hud._plan_body.add_child(UiKit.row(picks, UiKit.SP_2))


# 못 짓는 까닭과 바로 고치는 단추를 한 띠에 묶는다(UX-04)
static func quote_error_strip(hud: HudController, q: Dictionary) -> PanelContainer:
	var code: String = String(q.get("code", ""))
	var why: String = Msg.text(code, q.get("args", []))
	var modes: Array[String] = available_line_modes(hud)
	var alt: String = ""
	for cand: String in ["road", "truck", "air", "sea"]:
		if cand != hud.line_mode and modes.has(cand):
			alt = cand
			break
	match code:
		"ERR_NO_SITE":
			var msg: String = "%s %s" % [why, _tr("UI_ERR_SITE_HINT")]
			if alt != "":
				return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_TRY_MODE") % _tr("UI_PICK_" + alt.to_upper()), func() -> void: hud.line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_PICK_AGAIN"), func() -> void: hud.plan_cancelled.emit(), "Primary")
		"ERR_NO_CORRIDOR", "ERR_PATH_BLOCKED", "ERR_BRIDGE_LONG", "ERR_MANUAL_BLOCKED":
			var msg: String = "%s %s" % [why, _tr("UI_ERR_ROUTE_HINT")]
			if alt != "":
				return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_TRY_MODE") % _tr("UI_PICK_" + alt.to_upper()), func() -> void: hud.line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_PICK_AGAIN"), func() -> void: hud.plan_cancelled.emit(), "Primary")
		"ERR_SAME_PLACE":
			return UiKit.alert_strip("%s %s" % [why, _tr("UI_ERR_SAME_HINT")], UiKit.BAD, _tr("UI_PICK_AGAIN"), func() -> void: hud.plan_cancelled.emit(), "Primary")
		"ERR_BANNED", "ERR_NO_VEHICLE":
			if alt != "":
				return UiKit.alert_strip(why, UiKit.BAD, _tr("UI_TRY_MODE") % _tr("UI_PICK_" + alt.to_upper()), func() -> void: hud.line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(why, UiKit.BAD, _tr("UI_CANCEL"), func() -> void: hud.plan_cancelled.emit(), "Primary")
	return UiKit.alert_strip(why, UiKit.BAD, _tr("UI_PICK_AGAIN"), func() -> void: hud.plan_cancelled.emit(), "Primary")


# 자금 부족 시 부족 금액과 그 자리에서 바로 고치는 단추를 만든다(UX-04)
static func cash_short_strip(hud: HudController, q: Dictionary, short: int) -> PanelContainer:
	var msg: String = _tr("UI_CASH_SHORT") % Msg.money(short)
	var n: int = int(q.get("count", 1))
	if n > 1:
		return UiKit.alert_strip(msg + " " + _tr("UI_SHORT_COUNT_HINT"), UiKit.BAD, _tr("UI_SHORT_COUNT_BTN"), func() -> void: hud._plan_set("count", 1), "Primary")
	if bool(q.get("double", false)):
		return UiKit.alert_strip(msg + " " + _tr("UI_SHORT_SINGLE_HINT"), UiKit.BAD, _tr("UI_SHORT_SINGLE_BTN"), func() -> void:
			hud.plan_opts["loops"] = 0
			hud._plan_set("double", false), "Primary")
	var me: Dictionary = hud.engine.get_player()
	var spare: int = FinanceSystem.loan_limit(hud.engine, me) - int(me["loan"])
	if spare >= 100000:
		return UiKit.alert_strip(msg + " " + _tr("UI_SHORT_LOAN_HINT"), UiKit.BAD, _tr("UI_BORROW"), func() -> void:
			if hud.command({"type": "TAKE_LOAN", "amount": 100000})["ok"]:
				hud.plan_changed.emit(hud.plan_opts), "Primary")
	if hud.line_mode != "road" and available_line_modes(hud).has("road"):
		return UiKit.alert_strip(msg + " " + _tr("UI_SHORT_ROAD_HINT"), UiKit.BAD, _tr("UI_SHORT_ROAD_BTN"), func() -> void: hud.line_mode_picked.emit("road"), "Primary")
	return UiKit.alert_strip(msg + " " + _tr("UI_SHORT_FUND_HINT"), UiKit.BAD, _tr("UI_C_MONEY"), func() -> void:
		hud.plan_cancelled.emit()
		hud.co_page = "money"
		hud.toggle_panel("company"), "Primary")


static func show_line_quote(hud: HudController, q: Dictionary, title: String) -> void:
	hud._plan_deep = true
	UiKit.clear(hud._plan_body)
	var close_btn: Button = UiKit.button("", func() -> void: hud.plan_cancelled.emit(), "Ghost", "close")
	hud._plan_body.add_child(UiKit.row([step_strip(3), close_btn], UiKit.SP_2))
	var head: Label = UiKit.label(title, "Subhead", true)
	if not q["valid"]:
		hud._plan_body.add_child(head)
		hud._plan_body.add_child(quote_error_strip(hud, q))
		add_mode_row(hud)
		hud._open_plan()
		return
	var net_val: int = int(q["net"])
	var net_str: String = ("+" if net_val > 0 else "") + Msg.money(net_val)
	var pay: String = _tr("UI_PAYBACK") % roundi(q["payback"]) if float(q["payback"]) > 0.0 else _tr("UI_NO_PAYBACK")
	var facts: Label = UiKit.label("%s  ·  %s" % [_tr("UI_EST") % net_str, pay + way_facts(q)], "Strong", true)
	facts.add_theme_color_override("font_color", UiKit.BAD if net_val <= 0 else (UiKit.GOLD if float(q["payback"]) > 60.0 else UiKit.GOOD))
	hud._plan_body.add_child(UiKit.col([head, facts], UiKit.SP_1))
	var cash: int = int(hud.engine.get_player()["cash"])
	var total_cost: int = int(q["total_cost"])
	var short: int = maxi(0, total_cost - cash)
	if short > 0:
		hud._plan_body.add_child(cash_short_strip(hud, q, short))
	elif net_val <= 0:
		hud._plan_body.add_child(UiKit.alert_strip(_tr("UI_QUOTE_LOSS_WARN"), UiKit.GOLD))
	add_mode_row(hud)
	# 철도 노선 견적에는 단선·교행선·복선 셋의 비용과 나르는 양을 나란히 보여 바로 고르게 한다(B10)
	if q["mode"] == "rail" and q.has("tiers"):
		hud._plan_body.add_child(_track_tier_row(hud, q))
	var spec: String = q["spec_id"]
	var n: int = int(q["count"])
	var has_more: bool = q["mode"] in ["rail", "road", "hyperloop"]
	var ok: Button = UiKit.button(_tr("UI_BUILD_FOR") % Msg.money(total_cost), func() -> void: hud.plan_confirmed.emit(), "Primary" if short == 0 else "", "", true)
	ok.custom_minimum_size.x = 128
	ok.disabled = short > 0
	var spec_name: String = Names.vehicle_spec(spec) + (" (%d%s)" % [int(q["cars"]), _tr("UI_CARS_SHORT")] if int(GameData.get_vehicle_spec(spec).get("cars_max", 1)) > 1 else "")
	var veh_btn: Button = UiKit.button(spec_name, func() -> void: hud.open_garage({"mode": q["mode"], "spec_id": spec, "cars": int(q["cars"])}), "", HudController.MODE_ICONS["truck" if hud.line_mode == "truck" else q["mode"]], true)
	var minus_btn: Button = UiKit.button("", func() -> void: hud._plan_set("count", maxi(1, n - 1)), "", "minus")
	minus_btn.disabled = n <= 1
	var plus_btn: Button = UiKit.button("", func() -> void: hud._plan_set("count", mini(8, n + 1)), "", "plus")
	plus_btn.disabled = n >= 8
	var count_lbl: Label = UiKit.label(_tr("UI_COUNT_SHORT") % n, "Strong")
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_lbl.custom_minimum_size.x = 36
	var more_btn: Button = UiKit.button(_tr("UI_MORE_CLOSE") if hud._plan_more else _tr("UI_MORE_OPEN"), func() -> void:
		hud._plan_more = not hud._plan_more
		show_line_quote(hud, q, title), "On" if hud._plan_more else "", "wrench")
	var compact_bar: bool = hud._portrait or hud._plan_max_width() < 560.0
	if compact_bar:
		hud._plan_body.add_child(UiKit.row([veh_btn, minus_btn, count_lbl, plus_btn], UiKit.SP_2))
		var act_row: Array = [more_btn, ok] if has_more else [ok]
		hud._plan_body.add_child(UiKit.row(act_row, UiKit.SP_2))
	else:
		var bar_items: Array = [veh_btn, minus_btn, count_lbl, plus_btn]
		if has_more:
			bar_items.append(more_btn)
		bar_items.append(ok)
		hud._plan_body.add_child(UiKit.row(bar_items, UiKit.SP_2))
	# 세부 설정(복선·곧게·고속·승강장·교행지)은 필요할 때만 펼쳐 지도를 넓게 지킨다(UX-04, UX-21)
	if has_more and hud._plan_more:
		var detail_rows: Array = []
		var toggles: Array = []
		if q["mode"] == "rail":
			toggles.append(UiKit.button("%s · %s" % [_tr("UI_DOUBLE"), _tr("UI_DOUBLE_HINT")], func() -> void:
				hud.plan_opts["loops"] = 0
				hud._plan_set("double", not hud.plan_opts["double"]), "On" if q["double"] else "", "", true))
		if GameData.FAST_ERA.has(q["mode"]) and int(hud.engine.state["era"]) >= int(GameData.FAST_ERA[q["mode"]]) and Lands.world(hud.engine) != "space":
			toggles.append(UiKit.button(_tr("UI_FAST_" + String(q["mode"]).to_upper()), func() -> void: hud._plan_set("fast", not hud.plan_opts["fast"]), "On" if q["fast"] else "", "", true))
		toggles.append(UiKit.button("%s · %s" % [_tr("UI_WAY_DIRECT"), _tr("UI_DIRECT_HINT")], func() -> void: hud._plan_set("way", "balanced" if hud.plan_opts["way"] == "direct" else "direct"), "On" if hud.plan_opts["way"] == "direct" else "", "", true))
		detail_rows.append(UiKit.row(toggles, UiKit.SP_2))
		if q["mode"] in ["rail", "hyperloop"]:
			var steps: Array = [stepper(_tr("UI_N_PLATFORM") % int(q["platforms"]), int(q["platforms"]) > Balance.PLATFORMS_START, int(q["platforms"]) < Balance.PLATFORMS_MAX, func(by: int) -> void: hud._plan_set("platforms", int(q["platforms"]) + by))]
			if q["mode"] == "rail" and not bool(q["double"]):
				steps.append(stepper("%s (%s)" % [_tr("UI_N_LOOP") % int(q["loops"]), _tr("UI_LOOP_HINT")], int(q["loops"]) > 0, int(q["loops"]) < 6, func(by: int) -> void: hud._plan_set("loops", int(q["loops"]) + by)))
			detail_rows.append(UiKit.col(steps, UiKit.SP_2) if hud._portrait else UiKit.row(steps, UiKit.SP_3))
		hud._plan_body.add_child(UiKit.card(detail_rows))
	hud._open_plan()


# 단선·교행선·복선 셋을 나란히 견주어 고르는 선택 띠(터치 48pt, 간격 8pt, 색 외 체크 표시 병기)
static func _track_tier_row(hud: HudController, q: Dictionary) -> HBoxContainer:
	var tiers: Dictionary = q["tiers"]
	var cur: String = String(q.get("track_tier", "double" if bool(q["double"]) else ("passing" if int(q["loops"]) > 0 else "single")))
	var defs: Array = [
		["single", "UI_TRACK_SINGLE", func() -> void:
			hud.plan_opts["double"] = false
			hud.plan_opts["fast"] = false
			hud._plan_set("loops", 0)],
		["passing", "UI_TRACK_PASSING", func() -> void:
			hud.plan_opts["double"] = false
			hud.plan_opts["fast"] = false
			hud._plan_set("loops", -1)],
		["double", "UI_TRACK_DOUBLE", func() -> void:
			hud.plan_opts["loops"] = 0
			hud._plan_set("double", true)]
	]
	var btns: Array = []
	for d: Array in defs:
		var tid: String = d[0]
		var info: Dictionary = tiers.get(tid, {})
		var avail: bool = bool(info.get("available", true))
		var picked: bool = cur == tid
		var title_s: String = ("✓ " if picked else "") + _tr(d[1])
		var sub_s: String = "%s · %.1fx" % [Msg.money(int(info.get("total_cost", 0))), float(info.get("cap_ratio", 1.0))] if avail else _tr("UI_TRACK_TOO_SHORT")
		var btn: Button = UiKit.button("%s\n%s" % [title_s, sub_s], d[2], "TabOn" if picked else "Tab", "", true)
		btn.name = "Tier_" + tid
		btn.disabled = not avail
		btn.custom_minimum_size.y = 48.0
		btns.append(btn)
	return UiKit.row(btns, UiKit.SP_2)


# 길이와 다리·터널 칸 수. 곧게 뚫을지 돌아갈지 견주게 한다
static func way_facts(q: Dictionary) -> String:
	if not q["mode"] in ["rail", "road", "hyperloop"]:
		return ""
	var out: String = "  ·  " + (_tr("UI_ONE_WAY") % maxi(1, roundi(float(q["days"]))) if q.has("days") else _tr("UI_N_TILES") % int(q.get("steps", (q["tiles"] as Array).size())))
	if not (q["bridges"] as Array).is_empty():
		out += "  ·  " + _tr("UI_N_BRIDGE") % (q["bridges"] as Array).size()
	if not (q["tunnels"] as Array).is_empty():
		out += "  ·  " + _tr("UI_N_TUNNEL") % (q["tunnels"] as Array).size()
	return out


static func show_track_quote(hud: HudController, q: Dictionary, title: String) -> void:
	hud._plan_deep = true
	UiKit.clear(hud._plan_body)
	var cost: int = int(q.get("total_cost", 0))
	var cash: int = int(hud.engine.get_player()["cash"])
	var short: int = maxi(0, cost - cash)
	hud._plan_body.add_child(UiKit.row([UiKit.label(title, "Subhead", true), UiKit.button("", func() -> void: hud.plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	if not q["valid"]:
		hud._plan_body.add_child(UiKit.alert_strip(Msg.text(q["code"], q["args"]), UiKit.BAD, _tr("UI_PICK_AGAIN"), func() -> void: hud.plan_cancelled.emit(), "Primary"))
		hud._open_plan()
		return
	var info: String = _tr("UI_TRACK_INFO") % [(q["tiles"] as Array).size(), (q["bridges"] as Array).size(), (q["tunnels"] as Array).size(), float(q["max_grade"]) * 2.0]
	hud._plan_body.add_child(UiKit.label(info, "Dim", true))
	if short > 0:
		var me: Dictionary = hud.engine.get_player()
		if FinanceSystem.loan_limit(hud.engine, me) - int(me["loan"]) >= 100000:
			hud._plan_body.add_child(UiKit.alert_strip(_tr("UI_CASH_SHORT") % Msg.money(short), UiKit.BAD, _tr("UI_BORROW"), func() -> void:
				if hud.command({"type": "TAKE_LOAN", "amount": 100000})["ok"]:
					hud.plan_changed.emit(hud.plan_opts), "Primary"))
		else:
			hud._plan_body.add_child(UiKit.alert_strip(_tr("UI_CASH_SHORT") % Msg.money(short), UiKit.BAD))
	var ok: Button = UiKit.button(_tr("UI_BUILD_FOR") % Msg.money(cost), func() -> void: hud.plan_confirmed.emit(), "Primary" if short == 0 else "", "", true)
	ok.disabled = short > 0
	hud._plan_body.add_child(UiKit.row([UiKit.button(_tr("UI_CANCEL"), func() -> void: hud.plan_cancelled.emit()), ok], UiKit.SP_2))
	hud._open_plan()


# 이름과 빼기·더하기(간격 8pt, 단추 44pt, UX-16)
static func stepper(text: String, less: bool, more: bool, act: Callable) -> HBoxContainer:
	var l: Label = UiKit.label(text, "Strong", true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var a: Button = UiKit.button("", act.bind(-1), "", "minus")
	var b: Button = UiKit.button("", act.bind(1), "", "plus")
	a.disabled = not less
	b.disabled = not more
	var box: HBoxContainer = UiKit.row([l, a, b], UiKit.SP_2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box


static func show_card(hud: HudController, title: String, sub: String, items: Array, actions: Array, again: Callable = Callable()) -> void:
	var keep_at: int = hud._card_scroll.scroll_vertical if is_instance_valid(hud._card_scroll) and hud.card_again.is_valid() and hud._card_title == title else 0
	hud._plan_deep = false
	UiKit.clear(hud._plan_body)
	hud._card_title = title
	hud.card_again = again
	hud._plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Title"), UiKit.label(sub, "Dim", true)], UiKit.SP_1), UiKit.button("", func() -> void: hud.plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	var body: VBoxContainer = UiKit.col(items, UiKit.SP_2)
	hud._card_scroll = TouchScroll.new()
	hud._card_scroll.live = func() -> bool: return hud._plan.visible and not hud._modal.visible
	hud._card_scroll.add_child(body)
	hud._plan_body.add_child(hud._card_scroll)
	var tall: float = hud.get_viewport().get_visible_rect().size.y
	var fit := func() -> void:
		if is_instance_valid(hud._card_scroll) and is_instance_valid(body):
			hud._card_scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, tall * (0.34 if hud._portrait else 0.46))
	body.minimum_size_changed.connect(fit)
	fit.call()
	if not actions.is_empty():
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", UiKit.SP_2)
		line.add_theme_constant_override("v_separation", UiKit.SP_2)
		for a: Control in actions:
			line.add_child(a)
		hud._plan_body.add_child(line)
	hud._open_plan()
	if keep_at > 0:
		hud._card_scroll.set_deferred("scroll_vertical", keep_at)


static func show_info(hud: HudController, title: String, body: String, actions: Array) -> void:
	hud.card_again = Callable()
	hud._plan_deep = false
	UiKit.clear(hud._plan_body)
	hud._plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Title"), UiKit.label(body, "Dim", true)], UiKit.SP_1), UiKit.button("", func() -> void: hud.plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	if not actions.is_empty():
		hud._plan_body.add_child(UiKit.row(actions, UiKit.SP_2))
	hud._open_plan()
