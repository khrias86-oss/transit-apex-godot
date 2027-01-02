class_name HudLayout
extends RefCounted

# 게임 화면 HUD의 뼈대 생성(상단·목표·미니맵·엄지 레일·패널)과 반응형 배치.
# HudController에서 분리해 800줄 이하 모듈 구조를 지킨다(UX-02, UX-13, UX-14, UX-18, UX-38).


# 상단 메뉴 단추에 그리는 세 줄 기호(글꼴 의존 없이 모든 배율에서 또렷하게 그린다)
class MenuGlyph extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		for dy: float in [-5.0, 0.0, 5.0]:
			draw_rect(Rect2(cx - 8.0, cy + dy - 1.0, 16.0, 2.0), UiKit.TEXT)


static func _tr(k: String) -> String:
	return String(TranslationServer.translate(k))


# ===== 만들기 =====
static func build_top(hud: HudController) -> void:
	hud._cash = UiKit.label("", "Subhead")
	hud._net = UiKit.label("", "Dim")
	hud._money_box = BoxContainer.new()
	hud._money_box.add_theme_constant_override("separation", UiKit.SP_1)
	hud._money_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._money_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._money_box.add_child(hud._cash)
	hud._money_box.add_child(hud._net)
	var money_hit := PanelContainer.new()
	money_hit.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0), UiKit.RAD_MD, UiKit.SP_1))
	money_hit.custom_minimum_size.y = UiKit.TOUCH
	money_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	money_hit.add_child(hud._money_box)
	UiKit.on_tap(money_hit, func() -> void:
		hud.co_page = "report"
		hud.toggle_panel("company"))
	hud._date = UiKit.label("", "Strong")
	hud._date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._mood = UiKit.label("", "Dim")
	hud._mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.custom_minimum_size.x = UiKit.SP_1
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: HBoxContainer = UiKit.row([money_hit, gap, hud._date, hud._mood], UiKit.SP_2)
	for s: Array in [[0, "", "pause"], [1, "1×", ""], [2, "2×", ""], [4, "4×", ""]]:
		var b: Button = UiKit.button(s[1], func() -> void: hud._speed_tap(s[0]), "Tab", s[2])
		b.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hud._speed_btns[s[0]] = b
		box.add_child(b)
	hud._menu_btn = UiKit.button("", hud._open_quick_menu, "Tab")
	hud._menu_btn.name = "TopMenuBtn"
	hud._menu_btn.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
	hud._menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._menu_btn.add_child(MenuGlyph.new())
	box.add_child(hud._menu_btn)
	hud._top = PanelContainer.new()
	hud._top.z_index = 5
	var look: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.90), UiKit.RAD_LG, UiKit.SP_1, UiKit.LINE)
	look.content_margin_left = UiKit.SP_2
	look.content_margin_right = UiKit.SP_1
	hud._top.add_theme_stylebox_override("panel", look)
	hud._top.add_child(box)
	hud._root.add_child(hud._top)


static func build_goal_and_map(hud: HudController) -> void:
	hud._goal_text = UiKit.label("", "Strong", true)
	hud._goal_bar = ProgressBar.new()
	hud._goal_bar.show_percentage = false
	hud._goal_bar.custom_minimum_size = Vector2(0, UiKit.SP_1)
	hud._goal = PanelContainer.new()
	hud._goal.z_index = 5
	hud._goal.custom_minimum_size.y = UiKit.TOUCH
	hud._goal_head = UiKit.label(_tr("UI_GOAL"), "Head")
	hud._goal_list = UiKit.col([], UiKit.SP_2)
	hud._goal_full = UiKit.col([hud._goal_head, hud._goal_list, hud._goal_text, hud._goal_bar], UiKit.SP_2)
	hud._goal_ring = GoalRing.new()
	hud._goal_short = UiKit.label("", "Strong")
	hud._goal_short.clip_text = true
	hud._goal_short.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud._goal_short.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._goal_short.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._goal_chip = UiKit.row([hud._goal_ring, hud._goal_short], UiKit.SP_2)
	hud._goal_chip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud._goal_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._goal.add_child(UiKit.col([hud._goal_chip, hud._goal_full], 0))
	var look: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.90), UiKit.RAD_LG, UiKit.SP_2, UiKit.LINE)
	look.content_margin_left = UiKit.SP_3
	look.content_margin_right = UiKit.SP_3
	hud._goal.add_theme_stylebox_override("panel", look)
	UiKit.on_tap(hud._goal, func() -> void:
		hud._goal_open = not hud._goal_open
		hud._goal_sig = ""
		hud.refresh()
		hud.layout())
	hud._root.add_child(hud._goal)
	hud._minimap = MinimapControl.new()
	hud._minimap.map_jump_requested.connect(func(p: Vector2) -> void: hud.minimap_jump_requested.emit(p))
	hud._map_legend = UiKit.row([], UiKit.SP_2)
	hud._map_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rebuild_map_legend(hud)
	hud._map_card = PanelContainer.new()
	hud._map_card.z_index = 5
	hud._map_card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, UiKit.RAD_LG, UiKit.SP_2, UiKit.LINE))
	hud._map_card.add_child(UiKit.col([hud._minimap, hud._map_legend], UiKit.SP_1))
	hud._map_card.visible = false
	hud._root.add_child(hud._map_card)
	hud._map_btn = UiKit.button("", func() -> void: hud._map_card.visible = not hud._map_card.visible, "", "map")
	hud._map_btn.z_index = 5
	hud._root.add_child(hud._map_btn)
	hud._undo_btn = UiKit.button("", func() -> void: hud.command({"type": "UNDO"}), "", "undo")
	hud._undo_btn.z_index = 5
	hud._root.add_child(hud._undo_btn)
	hud._paper_btn = UiKit.button("", func() -> void: hud.open_paper(), "On", "paper")
	hud._paper_btn.z_index = 5
	hud._paper_btn.visible = false
	hud._root.add_child(hud._paper_btn)


# 미니맵 하단 범례(내 차량·경쟁사·선로, 색약 팔레트 반영, UX-27)
static func rebuild_map_legend(hud: HudController) -> void:
	if hud._map_legend == null:
		return
	UiKit.clear(hud._map_legend)
	for entry: Array in [[UiKit.GOLD, _tr("UI_MAP_LEGEND_YOU")], [UiKit.BAD, _tr("UI_MAP_LEGEND_AI")], [UiKit.SKY, _tr("UI_MAP_LEGEND_RAIL")]]:
		var dot := ColorRect.new()
		dot.color = entry[0]
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud._map_legend.add_child(UiKit.row([dot, UiKit.label(entry[1], "Dim")], UiKit.SP_1))


# 좁은 세로 큰 글자 영어 하단 도크에서 Company/Business가 잘리지 않도록 짧은 라벨(Firm/Biz)을 쓴다(UX-14)
static func rail_label(key: String, compact: bool) -> String:
	if compact and key in ["company", "biz"]:
		return _tr("UI_TAB_" + key.to_upper() + "_SHORT")
	return _tr("UI_TAB_" + key.to_upper())


static func build_rail(hud: HudController) -> void:
	hud._rail_line = BoxContainer.new()
	hud._rail_line.add_theme_constant_override("separation", UiKit.SP_2)
	# 사업 탭은 건설(build)·제조(plant)와 겹치지 않도록 건물 아이콘(station)을 쓴다(UX-18)
	for t: Array in [["lines", "line"], ["build", "build"], ["company", "company"], ["biz", "station"], ["world", "world"]]:
		var b: Button = UiKit.button(rail_label(t[0], false), func() -> void: hud.toggle_panel(t[0]), "Rail", t[1])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(56, UiKit.TOUCH_LG)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hud._rail_btns[t[0]] = b
		hud._rail_line.add_child(b)
	hud._rail_box = PanelContainer.new()
	hud._rail_box.z_index = 5
	hud._rail_box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.PANEL, 0.92), UiKit.RAD_LG, UiKit.SP_1, UiKit.LINE))
	hud._rail_box.add_child(hud._rail_line)
	hud._root.add_child(hud._rail_box)


static func build_panel(hud: HudController) -> void:
	hud._panel = PanelContainer.new()
	hud._panel.z_index = 10
	hud._panel_title = UiKit.label("", "Title")
	hud._panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._panel_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._panel_back = UiKit.button("", func() -> void: hud.pick_page("info_page", "") if hud.open_tab == "world" else hud.open_business(""), "Ghost", "back")
	hud._panel_body = UiKit.col([], UiKit.SP_2)
	hud._panel_scroll = TouchScroll.new()
	hud._panel_scroll.live = func() -> bool: return not hud._modal.visible and not hud.title.visible and not hud.story.visible and not hud.paper.visible
	hud._panel_scroll.add_child(hud._panel_body)
	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.28)
	bar.custom_minimum_size = Vector2(40, UiKit.SP_1)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head: HBoxContainer = UiKit.row([hud._panel_back, hud._panel_title, UiKit.button("", hud.close_panel, "Ghost", "close")], UiKit.SP_2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grip: VBoxContainer = UiKit.col([bar, head], UiKit.SP_1)
	grip.mouse_filter = Control.MOUSE_FILTER_STOP
	grip.gui_input.connect(hud._on_grip)
	hud._panel_grip = bar
	hud._panel.add_child(UiKit.col([grip, hud._panel_scroll], UiKit.SP_2))
	hud._panel.visible = false
	hud._root.add_child(hud._panel)


static func build_overlays(hud: HudController) -> void:
	hud._plan = PanelContainer.new()
	hud._plan.z_index = 12
	hud._plan_body = UiKit.col([], UiKit.SP_2)
	hud._plan.add_child(hud._plan_body)
	hud._plan.visible = false
	hud._plan.minimum_size_changed.connect(func() -> void: hud._seat_plan.call_deferred())
	hud._root.add_child(hud._plan)
	hud._toast = PanelContainer.new()
	hud._toast.z_index = 24
	hud._toast_text = UiKit.label("", "Strong", true)
	hud._toast_face = HBoxContainer.new()
	hud._toast_face.visible = false
	hud._toast.add_child(UiKit.row([hud._toast_face, hud._toast_text], UiKit.SP_3))
	hud._toast.visible = false
	hud._toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._root.add_child(hud._toast)
	hud._drive = DriveOverlay.new()
	hud._drive.z_index = 10
	hud._drive.control_changed.connect(func(t: float, b: float) -> void: hud.drive_control.emit(t, b))
	hud._drive.horn.connect(func() -> void: hud.drive_horn.emit())
	hud._drive.leave.connect(func() -> void: hud.drive_exit.emit())
	hud._drive.view_changed.connect(func() -> void: hud.ride_view.emit())
	hud._drive.next_ride.connect(func() -> void: hud.ride_next.emit())
	hud._drive.visible = false
	hud._root.add_child(hud._drive)
	hud._perf = UiKit.label("", "Dim")
	hud._perf.z_index = 6
	hud._perf.visible = false
	hud._root.add_child(hud._perf)
	hud._modal = ColorRect.new()
	hud._modal.z_index = 20
	hud._modal.color = UiKit.SURFACE_SHADE
	hud._modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud._modal.visible = false
	hud._modal_margin = MarginContainer.new()
	hud._modal_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud._modal_panel = PanelContainer.new()
	hud._modal_panel.custom_minimum_size = Vector2(320, 0)
	hud._modal_box = UiKit.col([], UiKit.SP_3)
	hud._modal_scroll = TouchScroll.new()
	hud._modal_scroll.live = func() -> bool: return hud._modal.visible
	hud._modal_scroll.add_child(hud._modal_box)
	hud._modal_box.minimum_size_changed.connect(hud._fit_modal_scroll)
	hud._modal_panel.add_child(hud._modal_scroll)
	center.add_child(hud._modal_panel)
	hud._modal_margin.add_child(center)
	hud._modal.add_child(hud._modal_margin)
	hud._root.add_child(hud._modal)
	hud._coach = PanelContainer.new()
	# 안내 말풍선은 지도(0) 위, 메뉴 레일(5) 아래에 두어 메뉴 터치를 절대 가로채지 않게 한다
	hud._coach.z_index = 4
	hud._coach.visible = false
	hud._root.add_child(hud._coach)
	hud._root.move_child(hud._coach, hud._rail_box.get_index())
	hud.paper = Newspaper.new()
	hud.paper.z_index = 18
	hud._root.add_child(hud.paper)
	hud.title = TitleScreen.new()
	hud.title.z_index = 19
	hud.title.hud = hud
	hud._root.add_child(hud.title)
	hud.story = StoryBox.new()
	hud.story.z_index = 16
	hud._root.add_child(hud.story)
	hud._root.move_child(hud._modal, -1)
	hud._root.move_child(hud._toast, -1)


# ===== 배치 계산 =====
static func rail_width(s: Vector2) -> float:
	return 88.0 if s.x >= 900.0 else 84.0


# 노치·둥근 모서리·홈 인디케이터를 100% 피한 여백(왼쪽, 위, 오른쪽, 아래, 4의 배수, UX-13)
static func margins(hud: HudController) -> Vector4:
	var scale: Vector2 = hud.get_viewport().get_screen_transform().get_scale()
	var m := Vector4(UiKit.SP_3, UiKit.SP_2, UiKit.SP_3, UiKit.SP_2)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win: Vector2i = DisplayServer.window_get_size()
		m.x = maxf(m.x, float(safe.position.x) / scale.x)
		m.y = maxf(m.y, float(safe.position.y) / scale.y)
		m.z = maxf(m.z, float(win.x - safe.end.x) / scale.x)
		m.w = maxf(m.w, float(win.y - safe.end.y) / scale.y)
	return m


static func top_budget(hud: HudController) -> float:
	if not hud.is_inside_tree():
		return 560.0
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	if s.y > s.x:
		return minf(s.x - m.x - m.z, 560.0)
	var rw: float = rail_width(s)
	if hud._panel != null and hud._panel.visible:
		var pw: float = clampf(s.x * 0.36, 296.0, 400.0)
		var panel_x: float = s.x - m.z - rw - float(UiKit.SP_2) - pw
		return maxf(280.0, panel_x - float(UiKit.SP_2) - m.x)
	return minf(600.0, s.x - m.x - m.z - rw - float(UiKit.SP_2))


static func sync_top_density(hud: HudController) -> void:
	if hud._money_box == null:
		return
	var budget: float = top_budget(hud)
	# 전체 4배속+메뉴 버튼의 자연 폭(~500pt)을 넘기 전에 compact로 전환해 아이패드 패널과 겹침을 원천 차단한다(UX-02)
	var compact: bool = budget < 520.0
	hud._money_box.vertical = compact
	hud._money_box.add_theme_constant_override("separation", 0 if compact else UiKit.SP_2)
	hud._mood.visible = budget >= 560.0
	var spd: int = int(hud.engine.state["speed"]) if hud.engine != null and not hud.engine.state.is_empty() else hud._last_speed
	for k: int in hud._speed_btns:
		hud._speed_btns[k].theme_type_variation = "TabOn" if spd == k else "Tab"
		hud._speed_btns[k].visible = k == 0 or not compact or k == hud._last_speed


static func plan_max_width(hud: HudController) -> float:
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	if s.y > s.x:
		return s.x - m.x - m.z
	var rw: float = rail_width(s)
	var left_x: float = m.x + float(UiKit.TOUCH) + float(UiKit.SP_2)
	return minf(660.0, maxf(300.0, s.x - left_x - m.z - rw - float(UiKit.SP_2)))


static func _place(c: Control, x: float, y: float, w: float = 0.0, h: float = 0.0) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


static func apply(hud: HudController) -> void:
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	hud._portrait = s.y > s.x
	var gap: float = float(UiKit.SP_2)
	var side: float = float(UiKit.TOUCH)
	if hud._modal_margin != null:
		hud._modal_margin.add_theme_constant_override("margin_left", int(m.x))
		hud._modal_margin.add_theme_constant_override("margin_top", int(m.y))
		hud._modal_margin.add_theme_constant_override("margin_right", int(m.z))
		hud._modal_margin.add_theme_constant_override("margin_bottom", int(m.w))
	hud._rail_line.vertical = not hud._portrait
	var rw: float = rail_width(s)
	var avail_h: float = s.y - m.y - m.w - 8.0
	# 낮은 가로 화면(예: 760x360)에서는 아이콘과 글자를 한 줄로 놓아 5개 단추가 안전 영역 안에 다 들게 한다
	var compact_rail: bool = not hud._portrait and avail_h < 380.0
	var narrow_dock: bool = hud._portrait and s.x < 420.0
	var rail_gap: int = UiKit.SP_2
	hud._rail_line.add_theme_constant_override("separation", rail_gap)
	var land_h: float = clampf(floorf((avail_h - float(rail_gap) * 4.0) / 5.0), float(UiKit.TOUCH), 56.0 if s.x >= 900.0 else 52.0)
	for k: String in hud._rail_btns:
		var b: Button = hud._rail_btns[k]
		b.text = rail_label(k, narrow_dock or compact_rail)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if compact_rail else HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if compact_rail else VERTICAL_ALIGNMENT_TOP
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT if compact_rail else HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(0.0 if hud._portrait else rw - 8.0, float(UiKit.TOUCH_LG) if hud._portrait else land_h)
		b.add_theme_constant_override("icon_max_width", 16 if compact_rail else 20)
		b.add_theme_constant_override("h_separation", UiKit.SP_1)
		b.size_flags_vertical = Control.SIZE_FILL if hud._portrait else Control.SIZE_EXPAND_FILL
		b.clip_text = true
	hud._panel_grip.visible = hud._portrait
	for b: Button in [hud._map_btn, hud._undo_btn, hud._paper_btn]:
		b.custom_minimum_size = Vector2(side, side)
	sync_top_density(hud)
	hud._dock = maxf(56.0, hud._rail_box.get_combined_minimum_size().y) if hud._portrait else 0.0
	var map_w: float = 176.0
	var map_h: float = 196.0 if (not hud._portrait and s.y < 440.0) else 204.0
	hud._minimap.custom_minimum_size = Vector2(map_w - 16.0, map_h - 44.0)
	var top_h: float = maxf(52.0, hud._top.get_combined_minimum_size().y)
	if hud._portrait:
		hud._top.visible = not hud._drive.visible
		_place(hud._top, m.x, m.y, top_budget(hud), 0)
		_place(hud._rail_box, m.x, s.y - m.w - hud._dock, s.x - m.x - m.z, hud._dock)
		_place(hud._goal, m.x, m.y + top_h + gap, 264.0 if hud._goal_open else 0.0, 0)
		var by: float = s.y - m.w - hud._dock - side - gap
		_place(hud._map_btn, s.x - m.z - side, by, side, side)
		_place(hud._undo_btn, s.x - m.z - side * 2.0 - gap, by, side, side)
		_place(hud._paper_btn, s.x - m.z - side * 3.0 - gap * 2.0, by, side, side)
		_place(hud._map_card, s.x - m.z - map_w, by - map_h - gap, map_w, map_h)
		var high: float = s.y * hud._sheet
		_place(hud._panel, m.x, s.y - m.w - hud._dock - gap - high + hud._dock, s.x - m.x - m.z, high - hud._dock)
		_place(hud._plan, m.x, s.y - m.w - 200.0, s.x - m.x - m.z, 0)
	else:
		var want_rh: float = 5.0 * land_h + float(rail_gap) * 4.0 + 8.0
		var rh: float = minf(s.y - m.y - m.w, maxf(hud._rail_box.get_combined_minimum_size().y, want_rh))
		_place(hud._rail_box, s.x - m.z - rw, clampf((s.y - rh) * 0.5, m.y, maxf(m.y, s.y - m.w - rh)), rw, rh)
		_place(hud._map_btn, m.x, s.y - m.w - side, side, side)
		_place(hud._undo_btn, m.x + side + gap, s.y - m.w - side, side, side)
		_place(hud._paper_btn, m.x + (side + gap) * 2.0, s.y - m.w - side, side, side)
		_place(hud._map_card, m.x, s.y - m.w - side - map_h - gap, map_w, map_h)
		var pw: float = clampf(s.x * 0.36, 296.0, 400.0)
		_place(hud._panel, s.x - m.z - rw - gap - pw, m.y, pw, s.y - m.y - m.w)
		hud._top.visible = not hud._drive.visible
		_place(hud._top, m.x, m.y, top_budget(hud), 0)
		_place(hud._goal, m.x, m.y + top_h + gap, 264.0 if hud._goal_open else 0.0, 0)
		var plan_x: float = m.x + side + gap
		_place(hud._plan, plan_x, s.y - m.w - 140.0, plan_max_width(hud), 0)
	_place(hud._perf, m.x, s.y - m.w - hud._dock - 24.0)
	hud._fit_goal.call_deferred()
	hud._seat_plan.call_deferred()
	fit_modal_scroll(hud)
	hud._drive.layout(s, m)
	place_toast(hud)
	if hud.title.visible:
		hud._top.visible = false


static func place_toast(hud: HudController) -> void:
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	var gap: float = float(UiKit.SP_2)
	var free_right: float = (hud._panel.position.x - gap) if (hud._panel.visible and not hud._portrait and not hud._modal.visible) else (s.x - m.z)
	var avail_w: float = maxf(180.0, free_right - m.x)
	var max_w: float = minf(avail_w, 420.0)
	hud._toast_text.custom_minimum_size.x = 0.0
	var f: Font = hud._toast_text.get_theme_font("font")
	var fs: int = hud._toast_text.get_theme_font_size("font_size")
	var line_w: float = 0.0
	for part: String in hud._toast_text.text.split("\n"):
		line_w = maxf(line_w, f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var face_w: float = 64.0 if hud._toast_face.visible else 0.0
	var want_w: float = minf(max_w, line_w + face_w + 36.0)
	hud._toast.custom_minimum_size.x = want_w
	hud._toast.size = Vector2(want_w, 0.0)
	hud._toast.reset_size()
	var tw: float = minf(hud._toast.size.x, max_w)
	var top: float
	if hud._modal.visible:
		top = m.y
	else:
		var under_top: float = hud._top.position.y + hud._top.size.y + gap if hud._top.visible else m.y + gap
		var under_goal: float = hud._goal.position.y + hud._goal.size.y + gap if hud._goal.visible else under_top
		top = maxf(m.y + 108.0 if hud._drive.visible else under_goal, under_top)
		for box: Control in [hud._panel, hud._plan]:
			if hud._portrait and box.visible and top + hud._toast.size.y > box.position.y - gap:
				top = maxf(under_top, box.position.y - hud._toast.size.y - gap)
	var cx: float = m.x + (avail_w - tw) * 0.5
	hud._toast.position = Vector2(clampf(cx, m.x, maxf(m.x, free_right - tw)), top)


static func seat_plan(hud: HudController) -> void:
	if not hud._plan.visible:
		return
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	hud._plan.size = Vector2(plan_max_width(hud), 0.0)
	var bottom_pad: float = (hud._dock + float(UiKit.SP_2)) if (hud._portrait and not hud._dockless()) else 0.0
	hud._plan.position.y = maxf(m.y + 56.0, s.y - m.w - hud._plan.size.y - bottom_pad)


static func fit_modal_scroll(hud: HudController) -> void:
	if hud._modal == null or not hud._modal.visible or hud._modal_scroll == null or hud._modal_box == null:
		return
	var s: Vector2 = hud.get_viewport().get_visible_rect().size
	var m: Vector4 = margins(hud)
	var max_h: float = maxf(160.0, s.y - m.y - m.w - 48.0)
	hud._modal_scroll.custom_minimum_size.y = minf(hud._modal_box.get_combined_minimum_size().y, max_h)
