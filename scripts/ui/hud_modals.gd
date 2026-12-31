class_name HudModals
extends RefCounted

# 차고·차량 상세·결과·선택 사건·빠른 메뉴·미니게임 모달 빌더. HudController에서 분리했다(UX-35, UX-38).


static func _tr(k: String) -> String:
	return String(TranslationServer.translate(k))


# 상단 [메뉴] 시트: 저장·불러오기·시간대·설정·처음 화면을 한 곳에 모은다(BLUEPRINT 1.1)
static func open_quick_menu(hud: HudController) -> void:
	if hud._plan.visible:
		hud.plan_cancelled.emit()
	var items: Array = [
		UiKit.row([
			UiKit.button(_tr("UI_SAVE"), func() -> void:
				hud._close_modal()
				hud.save_requested.emit(), "", "save", true),
			UiKit.button(_tr("UI_LOAD"), func() -> void:
				hud._close_modal()
				hud.load_requested.emit(), "", "undo", true),
		], UiKit.SP_2),
		UiKit.row([
			UiKit.button(_tr("UI_LIGHT"), func() -> void:
				hud._close_modal()
				hud.lighting_cycled.emit(), "", "sun", true),
			UiKit.button(_tr("UI_T_SETTINGS"), func() -> void:
				hud._close_modal()
				hud.open_title("settings"), "", "wrench", true),
		], UiKit.SP_2),
		UiKit.button(_tr("UI_MAIN_MENU"), func() -> void:
			hud._close_modal()
			hud.open_title(), "", "goal", true),
		UiKit.rule(),
		UiKit.button(_tr("UI_CLOSE"), hud._close_modal, "Ghost", "", true),
	]
	hud._open_modal(_tr("UI_MENU"), "", items, 340.0)


# 임무를 마쳤을 때
static func show_result(hud: HudController, info: Dictionary, gain: Dictionary) -> void:
	var m: Dictionary = Campaign.find(info["id"])
	var dot := MedalDot.new()
	dot.tone = TitleScreen.MEDALS[info["medal"]]
	dot.won = true
	var name_l: Label = UiKit.label(_tr("UI_MEDAL_" + String(info["medal"]).to_upper()), "Title")
	name_l.add_theme_color_override("font_color", dot.tone)
	var book: Array = SideStories.MISSIONS if m.has("part") else Campaign.MISSIONS
	var i: int = book.find(m)
	var buttons: Array = [UiKit.row([dot, name_l], UiKit.SP_3), UiKit.stat(_tr("UI_TOOK"), _tr("UI_MONTH_COUNT") % int(info["months"])), UiKit.stat(_tr("UI_XP"), "+%d" % int(gain["xp"]), UiKit.GOLD)]
	if int(gain["level_up"]) > 0:
		buttons.append(UiKit.stat(_tr("UI_LEVEL_UP"), "Lv.%d  %s" % [Career.level(), Career.rank()], UiKit.GOLD))
	var trial: int = Trials.number(info["id"])
	if trial > 0:
		buttons.append(UiKit.button(_tr("UI_MORE_TRIALS"), func() -> void:
			hud._close_modal()
			hud.open_title("trials"), "Primary"))
	elif i + 1 < book.size() and (not m.has("part") or int(m["part"]) < 4):
		var nx: Dictionary = book[i + 1]
		if Carry.can(hud.engine, nx):
			buttons.append(UiKit.button("%s: %s" % [_tr("UI_CARRY"), Cast.t(nx["title"])], func() -> void:
				hud._close_modal()
				hud.title.carry_requested.emit(nx["id"]), "Primary", "play"))
			buttons.append(UiKit.label(_tr("UI_CARRY_B"), "Dim", true))
		buttons.append(UiKit.button("%s: %s" % [_tr("UI_NEXT_MISSION"), Cast.t(nx["title"])], func() -> void:
			hud._close_modal()
			hud.title.picked = nx["id"]
			hud.title.chapter = int(nx["chapter"])
			hud.open_title("campaign"), "" if Carry.can(hud.engine, nx) else "Primary"))
	buttons.append(UiKit.button(_tr("UI_KEEP_PLAYING"), hud._close_modal))
	hud._open_modal(Cast.t(m["title"]), "", buttons, 380.0)


# 미니게임을 화면 가득 연다. 끝나면 기록과 경험을 보여 주고 돌아온다.
static func play_arcade(hud: HudController, id: String) -> void:
	var g: Dictionary = ArcadeGame.find(id)
	var game: ArcadeGame = ArcadeGame.make(id)
	var frame := Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud._root.add_child(frame)
	hud._root.move_child(hud._modal, -1)
	frame.add_child(game)
	var points: Label = UiKit.label("0", "Number")
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, UiKit.RAD_LG, UiKit.SP_2, UiKit.LINE))
	bar.add_child(UiKit.row([UiKit.label(Cast.t(g["name"]), "Title"), points, UiKit.button("", func() -> void: game.finish(), "Ghost", "close")]))
	frame.add_child(bar)
	var m: Vector4 = hud._margins()
	bar.position = Vector2(m.x, m.y)
	bar.size = Vector2(hud.get_viewport().get_visible_rect().size.x - m.x - m.z, 0)
	game.draw.connect(func() -> void: points.text = str(game.score))
	game.over.connect(func(score: int) -> void:
		var r: Dictionary = Career.finish_arcade(id, score, g["tiers"])
		var rows: Array = [UiKit.stat(_tr("UI_AR_SCORE"), str(score), UiKit.GOLD if r["new"] else UiKit.TEXT), UiKit.stat(_tr("UI_AR_BEST"), str(int(r["best"])))]
		if int(r["xp"]) > 0:
			rows.append(UiKit.stat(_tr("UI_XP"), "+%d" % int(r["xp"]), UiKit.GOLD))
		rows.append(UiKit.button(_tr("UI_AR_AGAIN"), func() -> void:
			hud._modal.visible = false
			frame.queue_free()
			play_arcade(hud, id), "Primary"))
		rows.append(UiKit.button(_tr("UI_CLOSE"), func() -> void:
			hud._modal.visible = false
			frame.queue_free()
			hud.title.show_page()))
		hud._open_modal(Cast.t(g["name"]), "", rows))


static func spec_rows(spec: Dictionary, cars: int) -> Array:
	var u: Dictionary = GameData.consist(spec, cars)
	var rows: Array = [
		[_tr("UI_V_SPEED"), "%d km/h" % roundi(float(spec["max_kmh"]) * float(u["speed"]) / float(spec["speed"]))],
		[_tr("UI_V_CAP"), str(int(u["cap"]))],
		[_tr("UI_V_LEN"), "%d m" % roundi(float(u["meters"]))]
	]
	if int(spec.get("kw", 0)) > 0:
		rows.append([_tr("UI_V_POWER"), "%s kW" % str(int(spec["kw"]))])
	rows.append([_tr("UI_V_CARRY"), _tr("UI_CARRY_" + String(spec.get("carries", "all")).to_upper())])
	rows.append([_tr("UI_V_RUN"), _tr("UI_PER_MONTH") % Msg.money(int(u["run"]))])
	rows.append([_tr("UI_V_COST"), Msg.money(int(u["cost"]))])
	return rows.map(func(r: Array) -> HBoxContainer: return UiKit.stat(r[0], r[1]))


static func photo_and_specs(hud: HudController, spec_id: String, cars: int, extra: Array = []) -> Control:
	var w: float = hud.get_viewport().get_visible_rect().size.x
	var side: bool = w > 640.0
	var photo: VehiclePhoto = VehiclePhoto.of_spec(spec_id, Vector2(288, 216) if side else Vector2(260, 128))
	var col: VBoxContainer = UiKit.col(spec_rows(GameData.get_vehicle_spec(spec_id), cars) + extra, UiKit.SP_1)
	return UiKit.row([photo, col], UiKit.SP_4) if side else UiKit.col([photo, col])


static func _garage_short_strip(hud: HudController, msg: String, pick: Dictionary) -> PanelContainer:
	var me: Dictionary = hud.engine.get_player()
	var spare: int = FinanceSystem.loan_limit(hud.engine, me) - int(me["loan"])
	if spare >= 100000:
		return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_BORROW"), func() -> void:
			if hud.command({"type": "TAKE_LOAN", "amount": 100000})["ok"]:
				open_garage(hud, pick), "Primary")
	return UiKit.alert_strip(msg, UiKit.BAD, _tr("UI_C_MONEY"), func() -> void:
		hud._close_modal()
		hud.co_page = "money"
		hud.open_tab = ""
		hud.toggle_panel("company"), "Primary")


# 차고: 사진과 제원을 보며 차량과 편성을 고른다. 자금 부족 시 단추를 비활성화하고 대출 바로가기를 제공한다(UX-08, UX-35)
static func open_garage(hud: HudController, pick: Dictionary) -> void:
	var specs: Array = GameData.get_available_vehicles(pick["mode"], int(hud.engine.state["era"]), Lands.world(hud.engine))
	# 버스와 트럭은 같은 도로를 쓰지만 차고에서는 섞지 않는다
	if pick["mode"] == "road":
		var pax: bool = GameData.get_vehicle_spec(pick["spec_id"])["carries"] == "pax"
		specs = specs.filter(func(x: Dictionary) -> bool: return (x["carries"] == "pax") == pax)
	var ids: Array = specs.map(func(x: Dictionary) -> String: return x["id"])
	var at: int = maxi(0, ids.find(pick["spec_id"]))
	var spec: Dictionary = specs[at]
	var cars: int = int(GameData.consist(spec, int(pick["cars"]))["cars"])
	var go: Callable = func(step: int) -> void: open_garage(hud, pick.merged({"spec_id": ids[posmod(at + step, ids.size())], "cars": 0}, true))
	var count: Label = UiKit.label("%d / %d" % [at + 1, ids.size()], "Dim")
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var items: Array = [photo_and_specs(hud, spec["id"], cars), UiKit.row([UiKit.button("‹", func() -> void: go.call(-1)), count, UiKit.button("›", func() -> void: go.call(1))], UiKit.SP_2)]
	if int(spec["cars_max"]) > int(spec["cars_min"]):
		var n: Label = UiKit.label(_tr("UI_CARS") % cars, "Strong")
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var less_btn: Button = UiKit.button("", func() -> void: open_garage(hud, pick.merged({"spec_id": spec["id"], "cars": maxi(int(spec["cars_min"]), cars - 1)}, true)), "", "minus")
		less_btn.disabled = cars <= int(spec["cars_min"])
		var more_btn: Button = UiKit.button("", func() -> void: open_garage(hud, pick.merged({"spec_id": spec["id"], "cars": mini(int(spec["cars_max"]), cars + 1)}, true)), "", "plus")
		more_btn.disabled = cars >= int(spec["cars_max"])
		items.append(UiKit.row([less_btn, n, more_btn], UiKit.SP_2))

	var cash: int = int(hud.engine.get_player()["cash"])
	var buy_cost: int = int(GameData.consist(spec, cars)["cost"])
	var is_route: bool = pick.has("route_id")
	var buy_short: int = maxi(0, buy_cost - cash) if is_route else 0
	var has_swap: bool = false
	if is_route:
		var swap: Dictionary = Renew.quote(hud.engine, pick["route_id"], spec["id"], cars)
		if int(swap["n"]) > 0:
			has_swap = true
			var swap_cost: int = int(swap["cost"])
			var swap_short: int = maxi(0, swap_cost - cash)
			if swap_short > 0:
				items.append(_garage_short_strip(hud, _tr("UI_GARAGE_SWAP_SHORT") % Msg.money(swap_short), pick))
			var says: String = _tr("UI_RENEW_ALL") % [int(swap["n"]), Msg.money(maxi(0, swap_cost))] if swap_cost >= 0 else _tr("UI_RENEW_BACK") % [int(swap["n"]), Msg.money(-swap_cost)]
			var swap_btn: Button = UiKit.button(says, func() -> void:
				hud._close_modal()
				hud.command({"type": "LINE_RENEW", "route_id": pick["route_id"], "spec_id": spec["id"], "cars": cars}), "Primary" if swap_short == 0 else "", "undo", true)
			swap_btn.disabled = swap_short > 0
			items.append(swap_btn)
			items.append(UiKit.label(_tr("UI_RENEW_NOTE"), "Dim", true))
		elif buy_short > 0:
			items.append(_garage_short_strip(hud, _tr("UI_GARAGE_BUY_SHORT") % Msg.money(buy_short), pick))
	var label_txt: String = _tr("UI_BUY_MORE") % Msg.money(buy_cost) if is_route else _tr("UI_CHOOSE")
	var buy_look: String = "" if (has_swap or buy_short > 0) else "Primary"
	var buy_btn: Button = UiKit.button(label_txt, func() -> void:
		hud._close_modal()
		if is_route:
			hud.command({"type": "BUY_VEHICLE", "route_id": pick["route_id"], "spec_id": spec["id"], "cars": cars})
		else:
			hud.plan_opts["spec_id"] = spec["id"]
			hud.plan_opts["cars"] = cars
			hud.plan_changed.emit(hud.plan_opts), buy_look, "", true)
	buy_btn.disabled = is_route and buy_short > 0
	items.append(UiKit.row([buy_btn, UiKit.button(_tr("UI_CANCEL"), hud._close_modal)], UiKit.SP_2))
	hud._open_modal(Names.vehicle_spec(spec["id"]), "", items, 620.0)


# 수집첩에서 여는 사진과 제원
static func show_spec(hud: HudController, spec_id: String) -> void:
	hud._open_modal(Names.vehicle_spec(spec_id), "", [photo_and_specs(hud, spec_id, 0), UiKit.button(_tr("UI_CLOSE"), hud._close_modal)], 620.0)


# 달리는 차량을 눌렀을 때(2줄 배치·단일 으뜸 단추·매각 확인 창 적용, UX-01)
static func show_vehicle(hud: HudController, v: Dictionary) -> void:
	hud.guide_seen["card"] = true
	var route: Dictionary = hud.engine._find_route(v["route_id"])
	var load_n: int = 0
	var what: String = "–"
	for l: Dictionary in v["loads"]:
		load_n += int(l["qty"])
		what = Names.cargo(l["cargo"])
	var years: float = float(int(hud.engine.state["tick"]) - int(v["born"])) / float(TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH * 12)
	var mine: bool = v["owner_id"] == "player"
	var extra: Array = [UiKit.stat(_tr("UI_V_LOAD"), "%s %d / %d" % [what, load_n, int(v["capacity"])], UiKit.SKY), UiKit.stat(_tr("UI_V_AGE"), _tr("UI_YEARS") % years)]
	if mine:
		var prof: int = int(v["total_profit"])
		extra.append(UiKit.stat(_tr("UI_V_PROFIT"), ("+" if prof > 0 else "") + Msg.money(prof), UiKit.signed_tone(float(prof))))
	var vtitle: String = "%s %d" % [Names.vehicle_spec(v["spec_id"]), int(v["num"])]
	# 1줄: 함께 타기(으뜸) + 직접 운전(강조 보조, UX-01)
	var main_row: Array = [UiKit.button(_tr("UI_RIDE"), func() -> void:
		hud._close_modal()
		hud.close_panel()
		hud.ride_requested.emit(v["id"]), "Primary", "play", true)]
	if mine and v["mode"] in ["rail", "hyperloop"]:
		main_row.append(UiKit.button(_tr("UI_DRIVE"), func() -> void:
			hud._close_modal()
			hud.start_drive(v["route_id"]), "On", "drive", true))
	var rescue: Array = []
	if mine and v["state"] != "loading" and v["mode"] in ["rail", "hyperloop", "road"]:
		for k: Array in [["UI_TRAIN_BACK", "TRAIN_BACK", "back"], ["UI_TRAIN_HOME", "TRAIN_HOME", "station"]]:
			rescue.append(UiKit.button(_tr(k[0]), func() -> void:
				hud._close_modal()
				hud.command({"type": k[1], "vehicle_id": v["id"]}), "", k[2], true))
	# 2줄: 매각(확인 창 경유) + 닫기 — 4개 단추가 한 줄에 몰려 잘리지 않게 분리
	var foot_row: Array = []
	if mine:
		var resale: String = Msg.money(OpsSystem.resale_value(hud.engine, v))
		var sell_label: String = _tr("UI_SELL_ONE") % resale
		foot_row.append(UiKit.button(sell_label, func() -> void:
			hud.ask(sell_label, _tr("UI_SELL_VEH_ASK") % [vtitle, resale], {"type": "SELL_VEHICLE", "vehicle_id": v["id"]}, "Danger"), "", "", true))
	foot_row.append(UiKit.button(_tr("UI_CLOSE"), hud._close_modal, "Ghost", "", not mine))
	var body_items: Array = [photo_and_specs(hud, v["spec_id"], int(v.get("cars", 0)), extra)]
	if not rescue.is_empty():
		body_items.append(UiKit.row(rescue, UiKit.SP_2))
	body_items.append(UiKit.row(main_row, UiKit.SP_2))
	body_items.append(UiKit.rule())
	body_items.append(UiKit.row(foot_row, UiKit.SP_2))
	hud._open_modal(vtitle, RouteSystem.display_name(hud.engine, route) if not route.is_empty() else "", body_items, 620.0)


static func ask_new_game(hud: HudController) -> void:
	hud._open_modal(_tr("UI_START"), _tr("UI_START_B"), [UiKit.button(_tr("UI_START"), func() -> void:
		hud._close_modal()
		hud.close_panel()
		hud.new_game_requested.emit(hud.new_game_cfg.duplicate()), "Primary"), UiKit.button(_tr("UI_CANCEL"), hud._close_modal)])


static func show_dilemma(hud: HudController) -> void:
	var d: Dictionary = hud.engine.state["active_dilemma"]
	if d.is_empty():
		return
	var buttons: Array = []
	for c: Dictionary in d["choices"]:
		var fx: Array = []
		var cash: int = EventSystem.choice_cash(d, c)
		if cash != 0:
			fx.append(("+" if cash > 0 else "") + Msg.money(cash))
		for m: Array in c["mods"]:
			fx.append(_tr("UI_MOD_" + String(m[0]).to_upper()) % [roundi((float(m[1]) - 1.0) * 100.0), int(m[2])])
		if c.has("towns"):
			fx.append(_tr("UI_MOD_TOWNS") % roundi(float(c["towns"]) * 100.0))
		buttons.append(UiKit.button("%s\n%s" % [_tr("DIL_%s_%s" % [d["id"], String(c["id"]).to_upper()]), " · ".join(fx)], func() -> void:
			if hud.command({"type": "RESOLVE_DILEMMA", "choice_id": c["id"]})["ok"]:
				hud._close_modal()))
	hud._open_modal(_tr("DIL_%s_T" % d["id"]), _tr("DIL_%s_B" % d["id"]), buttons)
	if d.has("persona"):
		var who: String = RivalSystem.PERSONA[d["persona"]]["who"]
		var person: Dictionary = Cast.PEOPLE[who]
		var face: Portrait = Portrait.make(who, 72.0)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var card: HBoxContainer = UiKit.row([face, UiKit.col([UiKit.label(Cast.t(person["name"]), "Strong"), UiKit.label(Cast.t(person["role"]), "Dim")], UiKit.SP_1)], UiKit.SP_3)
		hud._modal_box.add_child(card)
		hud._modal_box.move_child(card, 1)
	hud._modal_is_dilemma = true
	hud._modal_dilemma_sig = var_to_str(d)


static func show_game_over(hud: HudController) -> void:
	var info: Dictionary = hud.engine.state["game_over"]
	hud._open_modal(_tr("UI_OVER"), _tr("UI_OVER_B") % [int(info["year"]), int(info["delivered"])], [
		UiKit.button(_tr("UI_START"), func() -> void:
			hud._close_modal()
			hud.new_game_requested.emit(hud.new_game_cfg.duplicate()), "Primary"),
		UiKit.button(_tr("UI_LOAD"), func() -> void:
			hud._close_modal()
			hud.load_requested.emit())])
