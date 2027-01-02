class_name GoalHud
extends RefCounted

# 임무 목표판과 길잡이 코치 말풍선 빌더. HudController에서 분리해 800줄 이하 모듈 구조를 지킨다(UX-38).


static func _tr(k: String) -> String:
	return String(TranslationServer.translate(k))


# 목표 한 줄을 사람 말로
static func goal_text(kind: String, target: int, arg: String = "") -> String:
	var key: String = "MG_" + kind.to_upper()
	var n: String = Msg.money(target) if kind in ["net_month", "worth", "stock_profit", "goods_profit", "bank_deposits"] else String.num_int64(target)
	match kind:
		"cargo": return _tr(key) % [Names.cargo(arg), n]
		"mode": return _tr(key) % [_tr("UI_MODE_" + arg.to_upper()), n]
		"public", "takeover", "side": return _tr(key)
	return _tr(key) % n


# 새 경쟁 목표 등의 도움말 문구(없으면 빈 문자열)
static func goal_hint(kind: String) -> String:
	return GoalHint.help(kind)


# 임무판: 목표마다 한 줄, 걸린 시간에 따른 메달
static func draw_mission(hud: HudController, m: Dictionary) -> void:
	var medal: String = MissionSystem.medal_now(hud.engine, m)
	var months: int = Ext.month_no(hud.engine)
	var states: Array = []
	var small: bool = hud._portrait and hud.guide_at >= 0   # 배우는 동안 좁은 화면에서는 지금 할 목표 하나만
	var sig: String = "%s%d%s%s" % [m["id"], months, TranslationServer.get_locale(), small]
	for i: int in range((m["goals"] as Array).size()):
		var g: Dictionary = MissionSystem.goal_state(hud.engine, m, i)
		states.append(g)
		sig += "/%d" % int(g["now"])
	if sig == hud._goal_sig:
		return
	hud._goal_sig = sig
	hud._goal_head.text = Cast.t(m["title"])
	var todo: Array = states.filter(func(g: Dictionary) -> bool: return not g["done"])
	if not todo.is_empty():
		hud._goal_ring.show_part(float(todo[0]["now"]) / maxf(1.0, float(todo[0]["target"])))
		hud._chip("%s  %d/%d" % [goal_text(todo[0]["kind"], int(todo[0]["target"]), todo[0]["arg"]), states.size() - todo.size() + 1, states.size()])
	UiKit.clear(hud._goal_list)
	if small:
		states = states.filter(func(g: Dictionary) -> bool: return not g["done"]).slice(0, 1)
	for g: Dictionary in states:
		var l: Label = UiKit.label(("✓  " if g["done"] else "") + goal_text(g["kind"], int(g["target"]), g["arg"]), "Strong", true)
		l.add_theme_color_override("font_color", UiKit.GOOD if g["done"] else UiKit.TEXT)
		if g["done"]:
			hud._goal_list.add_child(l)
		else:
			# 누르면 어디에서 어디로 이으면 되는지 보여 준다(44pt 터치 대상 보장, UX-16)
			l.free()
			var tip: String = goal_hint(g["kind"])
			var ask: Button = UiKit.button(goal_text(g["kind"], int(g["target"]), g["arg"]) + "  ›", func() -> void:
				hud._goal_open = false
				hud._goal_sig = ""
				hud.refresh()
				hud.layout()
				hud.goal_asked.emit(g["kind"], g["arg"])
				if tip != "":
					hud.toast(tip, "info"), "Ghost")
			ask.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ask.custom_minimum_size.y = UiKit.TOUCH
			ask.add_theme_color_override("font_color", UiKit.TEXT)
			if tip != "":
				ask.tooltip_text = tip
			hud._goal_list.add_child(ask)
		if not g["done"]:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = UiKit.SP_1
			bar.max_value = float(g["target"])
			bar.value = float(g["now"])
			hud._goal_list.add_child(bar)
	var left: int = int(m["gold"]) - months if medal == "gold" else (int(m["silver"]) - months if medal == "silver" else 0)
	var t: Label = UiKit.label(_tr("UI_MEDAL_" + medal.to_upper()) + ("  ·  " + _tr("UI_MONTHS") % left if left > 0 else ""), "Dim")
	t.add_theme_color_override("font_color", TitleScreen.MEDALS[medal])
	if small:
		t.free()
	else:
		hud._goal_list.add_child(t)
	hud._fit_goal.call_deferred()


static func guide_step(hud: HudController, delta: float) -> void:
	if hud.guide_at < 0 or hud.engine == null:
		return
	if hud.guide_at < Guide.STEPS.size() and Guide.met(Guide.STEPS[hud.guide_at]["done"], hud.engine, hud.guide_seen):
		hud.guide_at += 1
		hud.engine.sfx_requested.emit("cash")
	if hud.guide_at >= Guide.STEPS.size():
		hud.start_guide(false)
		hud.toast(_tr("UI_GUIDE_DONE"), "goal")
		return
	var step: Dictionary = Guide.STEPS[hud.guide_at]
	hud._coach.visible = not hud.busy() and not hud._drive.visible and not ((hud._portrait or hud.get_viewport().get_visible_rect().size.y < 480.0) and (hud._panel.visible or hud._plan.visible))
	if hud._coach_step != hud.guide_at:
		hud._coach_step = hud.guide_at
		UiKit.clear(hud._coach)
		var who: Dictionary = Cast.PEOPLE[step["who"]]
		var name_l: Label = UiKit.label("%s  %d/%d" % [Cast.t(who["name"]), hud.guide_at + 1, Guide.STEPS.size()], "Strong")
		name_l.add_theme_color_override("font_color", Color(String(who["color"])))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var skip_btn: Button = UiKit.button(_tr("UI_STORY_SKIP"), func() -> void: hud.start_guide(false), "Ghost")
		var body: Label = UiKit.label(Cast.t(step["text"]), "", true)
		var face: Portrait = Portrait.make(step["who"], 48 if hud._portrait else 56)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hud._coach.add_child(UiKit.row([face, UiKit.col([UiKit.row([name_l, skip_btn], UiKit.SP_2), body], UiKit.SP_1)], UiKit.SP_3))
		# 안내 위에서 끌거나 눌러도 지도가 받는다. 건너뛰기 단추만 예외
		for c: Node in [hud._coach] + hud._coach.find_children("*", "Control", true, false):
			if not c is Button:
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = hud._margins()
	if hud._portrait:
		# 세로 화면에서는 아래 단추 바로 위에 둔다. 첫 프레임에도 최소 높이를 써서 메뉴 막대를 덮지 않는다
		var coach_w: float = maxf(180.0, s.x - m.x - m.z)
		hud._coach.custom_minimum_size.x = coach_w
		hud._coach.size = Vector2(coach_w, 0.0)
		hud._coach.reset_size()
		var coach_h: float = maxf(hud._coach.size.y, hud._coach.get_combined_minimum_size().y)
		var rail_top: float = hud._rail_box.position.y if hud._rail_box.visible else (s.y - m.w - hud._dock)
		hud._coach.position = Vector2(m.x, maxf(m.y, rail_top - float(UiKit.SP_2) - coach_h))
	else:
		var right_limit: float = (hud._rail_box.position.x - float(UiKit.SP_2)) if hud._rail_box.visible else (s.x - m.z)
		var coach_w: float = minf(340.0, maxf(180.0, right_limit - m.x))
		hud._coach.custom_minimum_size.x = coach_w
		hud._coach.size = Vector2(coach_w, 0.0)
		hud._coach.reset_size()
		hud._coach.position = Vector2(m.x, (hud._goal.position.y + hud._goal.size.y + float(UiKit.SP_2)) if hud._goal.visible else m.y + 60.0)
	hud._map_btn.visible = not (hud._portrait and (hud._coach.visible or hud._plan.visible or hud._panel.visible)) and not hud._drive.visible and not hud.title.visible
	var still: bool = bool(Options.read("still"))
	hud._pulse += delta * 4.0
	for k: String in hud._rail_btns:
		var hot: bool = step.get("point", "") == k and hud.open_tab != k and hud._coach.visible
		if hot:
			hud._rail_btns[k].modulate = Color(1.35, 1.22, 0.85) if still else Color.WHITE.lerp(Color(1.7, 1.45, 0.8), 0.5 + 0.5 * sin(hud._pulse))
		else:
			hud._rail_btns[k].modulate = Color.WHITE
