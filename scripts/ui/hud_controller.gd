class_name HudController
extends CanvasLayer

# 게임 화면의 뼈대: 상단 정보, 엄지 메뉴, 옆 패널, 노선 계획 막대, 알림과 확인 창.
# iPhone 가로(874×402pt)를 기준으로 배치하고, 세로 화면에서는 메뉴가 아래로 내려간다.

const MODE_ICONS: Dictionary = {"rail": "train", "road": "bus", "truck": "truck", "sea": "ship", "air": "plane", "hyperloop": "tube"}

signal line_mode_picked(mode: String)
signal tool_started(tool_id: String)
signal plan_confirmed
signal plan_cancelled
signal plan_changed(opts: Dictionary)
signal speed_selected(spd: int)
signal lighting_cycled
signal drive_requested(route_id: String)
signal drive_control(throttle: float, brake: float)
signal drive_horn
signal drive_exit
signal new_game_requested(cfg: Dictionary)
signal goal_asked(kind: String, arg: String)  # 목표 줄을 눌렀다
signal idea_picked(mode: String, from: Vector2i, to: Vector2i)  # 추천 노선을 눌렀다
signal link_requested(from: Vector2i, to: Vector2i)  # 두 곳을 잇는 화물 노선의 견적을 바로 띄운다
signal minimap_jump_requested(grid_pos: Vector2)
signal save_requested
signal load_requested
signal mute_toggled(is_muted: bool)
signal option_changed(key: String)
signal saves_out
signal saves_in
signal levels_changed(levels: Dictionary)
signal line_focus_requested(route_id: String)
signal command_done(res: Dictionary)
signal title_opened

var engine: TycoonEngine
var labels: MapLabels
var is_muted: bool = false
var perf_on: bool = false
var quality: int = 1
var open_tab: String = ""
var new_game_cfg: Dictionary = {"preset": "balanced", "start_era": 1, "ai_count": 2, "ai_difficulty": "balanced"}
var plan_opts: Dictionary = {"double": false, "fast": false, "spec_id": "", "count": 0, "cars": 0, "way": "balanced"}
var biz_page: String = ""
var title: TitleScreen
var story: StoryBox
var guide_at: int = -1              # -1이면 길잡이 꺼짐
var guide_seen: Dictionary = {}
var _coach: PanelContainer
var _coach_step: int = -1
var _pulse: float = 0.0
var line_mode: String = ""  # 노선을 만드는 중일 때만 채워진다

var _root: Control
var _status: PanelContainer
var _cash: Label
var _net: Label
var _top: PanelContainer
var _date: Label
var _mood: Label
var _speed_btns: Dictionary = {}
var _rail_box: BoxContainer
var _rail_btns: Dictionary = {}
var _goal: PanelContainer
var _goal_text: Label
var _goal_head: Label
var _goal_list: VBoxContainer
var _goal_sig: String = ""
var _goal_bar: ProgressBar
var _minimap: MinimapControl
var _map_card: PanelContainer
var _map_btn: Button
var _undo_btn: Button
var _paper_btn: Button
var paper: Newspaper
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: VBoxContainer
var _plan: PanelContainer
var _plan_body: VBoxContainer
var _toast: PanelContainer
var _toast_text: Label
var _toast_left: float = 0.0
var _toast_calm: bool = false
var _toast_face: HBoxContainer
var _modal: ColorRect
var _modal_box: VBoxContainer
var _drive: DriveOverlay
var _perf: Label
var _portrait: bool = false
var _modal_is_dilemma: bool = false


func _ready() -> void:
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	labels = MapLabels.new()
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(labels)
	_build_top()
	_build_goal_and_map()
	_build_rail()
	_build_panel()
	_plan = PanelContainer.new()
	_plan_body = UiKit.col([], 8)
	_plan.add_child(_plan_body)
	_plan.visible = false
	_plan.minimum_size_changed.connect(func() -> void: _seat_plan.call_deferred())
	_root.add_child(_plan)
	_toast = PanelContainer.new()
	_toast.z_index = 20   # 시작 화면 위에도 보이게
	_toast_text = UiKit.label("", "Strong")
	_toast_face = HBoxContainer.new()
	_toast_face.visible = false
	_toast.add_child(UiKit.row([_toast_face, _toast_text], 10))
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast)
	_drive = DriveOverlay.new()
	_drive.control_changed.connect(func(t: float, b: float) -> void: drive_control.emit(t, b))
	_drive.horn.connect(func() -> void: drive_horn.emit())
	_drive.leave.connect(func() -> void: drive_exit.emit())
	_drive.visible = false
	_root.add_child(_drive)
	_perf = UiKit.label("", "Dim")
	_perf.visible = false
	_root.add_child(_perf)
	_modal = ColorRect.new()
	_modal.color = Color(0, 0, 0, 0.55)
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(330, 0)
	_modal_box = UiKit.col([], 10)
	box.add_child(_modal_box)
	center.add_child(box)
	_modal.add_child(center)
	_root.add_child(_modal)
	_coach = PanelContainer.new()
	_coach.visible = false
	_root.add_child(_coach)
	paper = Newspaper.new()
	_root.add_child(paper)
	title = TitleScreen.new()
	title.hud = self
	_root.add_child(title)
	story = StoryBox.new()
	_root.add_child(story)
	_root.move_child(_modal, -1)
	get_viewport().size_changed.connect(layout)
	layout()


func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	labels.engine = eng
	labels.covered = covered
	_minimap.bind_engine(eng)
	eng.news_posted.connect(func(n: Dictionary) -> void: toast(Msg.text(n["code"], n["args"]), n["cat"]))
	eng.month_passed.connect(refresh_panel)
	eng.game_ended.connect(func(_i: Dictionary) -> void: show_game_over())
	eng.revenue_popup.connect(labels.add_popup)
	refresh()


# ===== 만들기 =====
func _build_top() -> void:
	_cash = UiKit.label("", "Number")
	_net = UiKit.label("", "Dim")
	_status = PanelContainer.new()
	_status.add_child(UiKit.col([_cash, _net], 0))
	_status.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			toggle_panel("company"))
	_root.add_child(_status)
	_date = UiKit.label("", "Strong")
	_mood = UiKit.label("", "Dim")
	var box: HBoxContainer = UiKit.row([Control.new(), UiKit.col([_date, _mood], 0)], 6)
	for s: Array in [[0, "", "pause"], [1, "1×", ""], [2, "2×", ""], [4, "4×", ""]]:
		var b: Button = UiKit.button(s[1], func() -> void: speed_selected.emit(s[0]), "Ghost", s[2])
		_speed_btns[s[0]] = b
		box.add_child(b)
	_top = PanelContainer.new()
	_top.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 14, 5, UiKit.LINE))
	box.get_child(1).custom_minimum_size.x = 104
	_top.add_child(box)
	_root.add_child(_top)


func _build_goal_and_map() -> void:
	_goal_text = UiKit.label("", "Strong", true)
	_goal_bar = ProgressBar.new()
	_goal_bar.show_percentage = false
	_goal_bar.custom_minimum_size = Vector2(0, 6)
	_goal = PanelContainer.new()
	_goal_head = UiKit.label(tr("UI_GOAL"), "Head")
	_goal_list = UiKit.col([], 4)
	_goal.add_child(UiKit.col([_goal_head, _goal_list, _goal_text, _goal_bar], 4))
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_goal)
	_minimap = MinimapControl.new()
	_minimap.map_jump_requested.connect(func(p: Vector2) -> void: minimap_jump_requested.emit(p))
	_map_card = PanelContainer.new()
	_map_card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 10, 5, UiKit.LINE))
	_map_card.add_child(_minimap)
	_map_card.visible = false
	_root.add_child(_map_card)
	_map_btn = UiKit.button("", func() -> void: _map_card.visible = not _map_card.visible, "", "map")
	_root.add_child(_map_btn)
	_undo_btn = UiKit.button("", func() -> void: command({"type": "UNDO"}), "", "undo")
	_root.add_child(_undo_btn)
	_paper_btn = UiKit.button("", func() -> void: open_paper(), "On", "paper")
	_paper_btn.visible = false
	_root.add_child(_paper_btn)


func _build_rail() -> void:
	_rail_box = BoxContainer.new()
	_rail_box.add_theme_constant_override("separation", 7)
	for t: Array in [["lines", "line"], ["build", "build"], ["company", "company"], ["biz", "plant"], ["world", "world"]]:
		var b: Button = UiKit.button(tr("UI_TAB_" + String(t[0]).to_upper()), func() -> void: toggle_panel(t[0]), "Rail", t[1])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(62, 60)
		b.add_theme_font_size_override("font_size", UiKit.SIZE_SMALL)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rail_btns[t[0]] = b
		_rail_box.add_child(b)
	_root.add_child(_rail_box)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel_title = UiKit.label("", "Title")
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_body = UiKit.col([], 8)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_body)
	_panel.add_child(UiKit.col([UiKit.row([_panel_title, UiKit.button("", close_panel, "Ghost", "close")]), scroll]))
	_panel.visible = false
	_root.add_child(_panel)


# ===== 배치 =====
# 노치·둥근 모서리를 피한 여백(왼쪽, 위, 오른쪽, 아래)
func _margins() -> Vector4:
	var scale: Vector2 = get_viewport().get_screen_transform().get_scale()
	var m := Vector4(10, 8, 10, 8)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win: Vector2i = DisplayServer.window_get_size()
		m.x = maxf(m.x, float(safe.position.x) / scale.x)
		m.y = maxf(m.y, float(safe.position.y) / scale.y)
		m.z = maxf(m.z, float(win.x - safe.end.x) / scale.x)
		m.w = maxf(m.w, float(win.y - safe.end.y) / scale.y * 0.6)
	return m


func _place(c: Control, x: float, y: float, w: float = 0.0, h: float = 0.0) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


func layout() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	_portrait = s.y > s.x
	_place(_status, m.x, m.y, 118, 0)
	_rail_box.vertical = not _portrait
	var low: bool = not _portrait and s.y - m.y - m.w < 5.0 * 66.0 + 4.0 * 7.0
	_rail_box.add_theme_constant_override("separation", 4 if low or s.x < 380.0 else 7)
	for k: String in _rail_btns:
		(_rail_btns[k] as Button).custom_minimum_size.y = floorf((s.y - m.y - m.w - 16.0) / 5.0) if low else 60.0
		(_rail_btns[k] as Button).add_theme_constant_override("icon_max_width", 18 if low else 0)
		# 세로 화면에서는 다섯 단추가 폭을 똑같이 나눠 갖는다. 글자를 키워도 끝 단추가 잘리지 않는다
		(_rail_btns[k] as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(_rail_btns[k] as Button).clip_text = _portrait
		(_rail_btns[k] as Button).custom_minimum_size.x = 0.0 if _portrait else 62.0
		(_rail_btns[k] as Button).add_theme_font_size_override("font_size", 12 if _portrait and s.x < 400.0 else UiKit.SIZE_SMALL)
	var rail: Vector2 = Vector2(maxf(62.0, _rail_box.get_combined_minimum_size().x), maxf(0.0 if low else 328.0, _rail_box.get_combined_minimum_size().y))
	var tw: float = maxf(298.0, _top.get_combined_minimum_size().x)
	if _portrait:
		_top.visible = not _drive.visible
		_place(_top, s.x - m.z - 298, m.y, 298, 0) if s.x > 440 else _place(_top, m.x, m.y + 68, s.x - m.x - m.z, 0)
		_place(_rail_box, m.x, s.y - m.w - 60, s.x - m.x - m.z, 60)
		var top_y: float = m.y + (62.0 if s.x > 440 else 132.0)
		_place(_goal, m.x, top_y, 190, 0)
		_place(_undo_btn, s.x - m.z - 44, s.y - m.w - 116, 44, 44)
		_place(_map_btn, m.x, s.y - m.w - 116, 44, 44)
		_place(_paper_btn, m.x + 52, s.y - m.w - 116, 44, 44)
		_place(_map_card, m.x, s.y - m.w - 262, 138, 138)
		_place(_panel, m.x, s.y * 0.40, s.x - m.x - m.z, s.y * 0.60 - m.w - 70)
		_place(_plan, m.x, s.y - m.w - 250, s.x - m.x - m.z, 0)
	else:
		_place(_rail_box, s.x - m.z - rail.x, minf((s.y - rail.y) * 0.5 + 6, s.y - m.w - rail.y), rail.x, rail.y)
		_place(_goal, m.x, m.y + 72, 236 if s.x > 1000.0 else 190, 0)
		_place(_map_btn, m.x, s.y - m.w - 44, 44, 44)
		_place(_undo_btn, m.x + 52, s.y - m.w - 44, 44, 44)
		_place(_paper_btn, m.x + 104, s.y - m.w - 44, 44, 44)
		_place(_map_card, m.x, s.y - m.w - 190, 138, 138)
		var pw: float = clampf(s.x * 0.355, 290, 380)
		_place(_panel, s.x - m.z - rail.x - 10 - pw, m.y, pw, s.y - m.y - m.w)
		# 패널이 열리면 날짜와 배속이 가려지지 않게 왼쪽으로 비킨다
		var room: float = _panel.position.x - tw - 8.0
		_top.visible = not _drive.visible and (not _panel.visible or room >= m.x + 124.0)  # 작은 화면에서는 자리가 없으면 잠시 숨긴다
		_place(_top, minf((s.x - tw) * 0.5, room) if _panel.visible else (s.x - tw) * 0.5, m.y, tw, 0)
		_place(_plan, m.x + 104, s.y - m.w - 118, minf(560, s.x - m.x - m.z - 104 - rail.x - 12), 0)
	_place(_perf, m.x, s.y - m.w - 66)
	_fit_goal.call_deferred()
	_drive.layout(s, m)
	_place_toast()
	if title.visible:
		_top.visible = false


func _place_toast() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	_toast.reset_size()
	var free: float = _panel.position.x if _panel.visible and not _portrait else s.x
	var under: float = _goal.position.y + _goal.size.y + 8.0 if _goal.visible else 0.0
	var top: float = maxf(m.y + 196.0, under) if _portrait else m.y + (142.0 if _panel.visible else (112.0 if _drive.visible else 62.0))
	# 세로 화면에서 창이 떠 있으면 창 제목을 가리지 않게 그 위로 올린다
	for box: Control in [_panel, _plan]:
		if _portrait and box.visible:
			top = maxf(m.y + 152.0, box.position.y - _toast.size.y - 8.0)
	_toast.position = Vector2((free - _toast.size.x) * 0.5, top)


# 지금 화면을 덮고 있는 요소들의 자리. 이름표가 그 밑에 깔리지 않게 쓴다.
func covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_status, _top, _goal, _coach, _rail_box, _panel, _plan, _toast, _map_card, _map_btn, _undo_btn, _paper_btn]:
		if c.visible:
			out.append(c.get_global_rect())
	return out


# 지도 조작을 막아야 하는 영역인지(패널 위를 누를 때)
func blocks(at: Vector2) -> bool:
	for c: Control in [_panel, _plan, _rail_box, _top, _status, _map_card, _map_btn, _undo_btn, _paper_btn, _modal, _drive, title, story, paper]:
		if c.visible and c.get_global_rect().has_point(at):
			return true
	return false


# ===== 갱신 =====
func refresh() -> void:
	if engine == null:
		return
	var st: Dictionary = engine.state
	var me: Dictionary = engine.get_player()
	_cash.text = Msg.money(int(me["cash"]))
	_cash.modulate = UiKit.BAD if int(me["cash"]) < 0 else UiKit.TEXT
	var net: int = int(me["report"].get("net", 0))
	_net.text = tr("UI_PER_MONTH") % (("+" if net >= 0 else "") + Msg.money(net))
	_date.text = "%d. %d. %d" % [st["year"], st["month"], st["day"]]
	_mood.text = "%s · %s" % [tr("UI_ECO_" + String(st["economy_phase"]).to_upper()), tr("UI_WX_" + String(st["weather"]).to_upper())]
	for k: int in _speed_btns:
		_speed_btns[k].theme_type_variation = "On" if int(st["speed"]) == k else "Ghost"
	# 선택 사건은 운전이나 노선 계획 중에는 끼어들지 않고 끝난 뒤에 묻는다
	var waiting: bool = not (st["active_dilemma"] as Dictionary).is_empty()
	if waiting and not _modal.visible and not title.visible and not story.visible and not paper.visible and not _drive.visible and not _plan.visible:
		show_dilemma()
	elif not waiting and _modal_is_dilemma:
		_modal_is_dilemma = false
		_modal.visible = false
	_paper_btn.visible = not _drive.visible and not title.visible and not _plan.visible and Newspaper.unread(engine)
	_undo_btn.visible = not _drive.visible and not title.visible and not (st["undo_stack"] as Array).is_empty() and not _plan.visible
	var mission: Dictionary = MissionSystem.current(engine)
	var on_mission: bool = not mission.is_empty() and engine.state["mission"]["medal"] == ""
	if on_mission:
		_draw_mission(mission)
	var g: Dictionary = GoalSystem.current(engine)
	_goal_text.visible = not on_mission
	_goal_bar.visible = not on_mission
	_goal_list.visible = on_mission
	if not on_mission:
		_goal_head.text = tr("UI_GOAL")
		_goal_sig = ""
	_goal.visible = (on_mission or not g.is_empty()) and not title.visible and not _drive.visible and not _plan.visible and not (_portrait and _panel.visible)
	if not on_mission and not g.is_empty():
		var now: int = GoalSystem.progress(engine, g)
		var money: bool = g["kind"] in ["net_month", "worth"]
		_goal_text.text = UiKit.keep(tr("GOAL_" + String(g["id"]).to_upper()))
		_goal_head.text = "%s  %s / %s" % [tr("UI_GOAL"), Msg.money(now) if money else str(now), Msg.money(int(g["target"])) if money else str(int(g["target"]))]
		_goal_bar.max_value = float(g["target"])
		_goal_bar.value = float(now)
	if perf_on:
		_perf.text = "%d fps · draw %d · %.0f MB" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0]


# ===== 길잡이 =====
func start_guide(on: bool) -> void:
	guide_at = 0 if on else -1
	guide_seen = {}
	_coach_step = -1
	_coach.visible = false


func _guide_step(delta: float) -> void:
	if guide_at < 0 or engine == null:
		return
	if guide_at < Guide.STEPS.size() and Guide.met(Guide.STEPS[guide_at]["done"], engine, guide_seen):
		guide_at += 1
		engine.sfx_requested.emit("cash")
	if guide_at >= Guide.STEPS.size():
		guide_at = -1
		_coach.visible = false
		toast(tr("UI_GUIDE_DONE"), "goal")
		return
	var step: Dictionary = Guide.STEPS[guide_at]
	_coach.visible = not busy() and not _drive.visible and not ((_portrait or get_viewport().get_visible_rect().size.y < 480.0) and (_panel.visible or _plan.visible))
	if _coach_step != guide_at:
		_coach_step = guide_at
		UiKit.clear(_coach)
		var who: Dictionary = Cast.PEOPLE[step["who"]]
		var name_l: Label = UiKit.label("%s  %d/%d" % [Cast.t(who["name"]), guide_at + 1, Guide.STEPS.size()], "Strong")
		name_l.modulate = Color(String(who["color"]))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body: Label = UiKit.label(Cast.t(step["text"]), "", true)
		_coach.add_child(UiKit.row([Portrait.make(step["who"], 44 if _portrait else 54), UiKit.col([UiKit.row([name_l, UiKit.button("", func() -> void: start_guide(false), "Ghost", "close")]), body], 0)], 10))
		# 안내 위에서 끌거나 눌러도 지도가 받는다. 닫기 단추만 예외
		for c: Node in [_coach] + _coach.find_children("*", "Control", true, false):
			if not c is Button:
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	if _portrait:
		# 세로 화면에서는 아래 단추 바로 위에 둔다. 가운데 지도를 가리지 않고 엄지에서도 가깝다
		_coach.size = Vector2(s.x - m.x - m.z, 0)
		_coach.position = Vector2(m.x, s.y - m.w - 70.0 - _coach.size.y)
	else:
		_coach.size = Vector2(minf(330.0, s.x - m.x - m.z), 0)
		_coach.position = Vector2(m.x, (_goal.position.y + _goal.size.y + 8.0) if _goal.visible else m.y + 72.0)
	_map_btn.visible = not (_portrait and (_coach.visible or _plan.visible)) and not _drive.visible and not title.visible
	_pulse += delta * 4.0
	for k: String in _rail_btns:
		var hot: bool = step.get("point", "") == k and open_tab != k and _coach.visible
		_rail_btns[k].modulate = Color.WHITE.lerp(Color(1.7, 1.45, 0.8), 0.5 + 0.5 * sin(_pulse)) if hot else Color.WHITE


func _process(delta: float) -> void:
	_guide_step(delta)
	if _toast_left > 0.0 and _toast_calm and (_modal.visible or story.visible or paper.visible):
		_toast.visible = false  # 급하지 않은 알림은 읽던 것을 다 읽은 뒤에 보여 준다
	elif _toast_left > 0.0:
		_toast_left -= delta
		_toast.modulate.a = clampf(_toast_left * 3.0, 0.0, 1.0)
		_toast.visible = _toast_left > 0.0


# ===== 패널 =====
func toggle_panel(tab: String) -> void:
	if open_tab == tab:
		close_panel()
		return
	if _plan.visible:
		plan_cancelled.emit()
	open_tab = tab
	guide_seen[tab] = true
	biz_page = ""
	_panel.visible = true
	layout()
	refresh_panel()


func close_panel() -> void:
	open_tab = ""
	_panel.visible = false
	layout()
	_style_rail()


func open_business(page: String) -> void:
	biz_page = page
	refresh_panel()
	(_panel_body.get_parent() as ScrollContainer).scroll_vertical = 0


func refresh_panel() -> void:
	if open_tab == "":
		return
	_panel_title.text = tr("UI_TAB_" + open_tab.to_upper())
	UiKit.clear(_panel_body)
	Panels.fill(self, open_tab, _panel_body)
	_style_rail()


func _style_rail() -> void:
	for k: String in _rail_btns:
		_rail_btns[k].theme_type_variation = "RailOn" if k == open_tab else "Rail"


func command(cmd: Dictionary) -> Dictionary:
	var res: Dictionary = engine.dispatch(cmd)
	toast(res["message"], "info" if res["ok"] else "alert")
	command_done.emit(res)
	refresh()
	refresh_panel()
	return res


func start_tool(id: String) -> void:
	close_panel()
	guide_seen["tool"] = true
	tool_started.emit(id)


func start_drive(route_id: String) -> void:
	close_panel()
	drive_requested.emit(route_id)


func focus_line(route_id: String) -> void:
	line_focus_requested.emit(route_id)


func toggle_mute() -> void:
	is_muted = not is_muted
	Options.write("mute", is_muted)
	mute_toggled.emit(is_muted)
	_again()


func toggle_perf() -> void:
	perf_on = not perf_on
	_perf.visible = perf_on
	_again()


func step_level(key: String, by: float) -> void:
	var l: Dictionary = Career.d.get_or_add("audio", {"music": 0.7, "world": 0.9, "sfx": 0.9})
	l[key] = clampf(snappedf(float(l.get(key, 0.8)) + by, 0.1), 0.0, 1.0)
	Career.save_file()
	levels_changed.emit(l)
	_again()


func set_option(key: String, value: Variant) -> void:
	Options.write(key, value)
	if key == "quality":
		quality = int(value)
	option_changed.emit(key)
	restyle()
	_again()


# 언어나 색이 바뀌면 이미 만들어 둔 단추와 글도 새로 쓴다
func restyle() -> void:
	for k: String in _rail_btns:
		_rail_btns[k].text = tr("UI_TAB_" + k.to_upper())
	_goal_sig = ""
	refresh()
	layout()


func tips_again() -> void:
	Career.d["seen"] = {}
	Career.save_file()
	toast(tr("UI_S_TIPS_OK"))


# 설정은 시작 화면과 게임 안 두 곳에서 연다. 열린 쪽을 보던 자리 그대로 다시 그린다
func _again() -> void:
	if title.visible:
		title.redraw()
	else:
		refresh_panel()


func cycle_cfg(key: String, options: Array) -> void:
	new_game_cfg[key] = options[(options.find(new_game_cfg[key]) + 1) % options.size()]
	refresh_panel()


# ===== 노선 계획 막대 =====
func show_hint(text: String) -> void:
	UiKit.clear(_plan_body)
	var l: Label = UiKit.label(text, "Strong", true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plan_body.add_child(UiKit.row([l, UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit())]))
	_add_mode_row()
	_open_plan()


# 지금 시대에 차량이 있는 이동 수단만 보여 준다.
func _add_mode_row() -> void:
	if line_mode == "":
		return
	var picks: Array = []
	for m: String in ["rail", "road", "truck", "sea", "air", "hyperloop"]:
		if GameData.get_available_vehicles("road" if m == "truck" else m, int(engine.state["era"]), Lands.world(engine)).is_empty():
			continue
		if Trials.banned(engine, "player", "road" if m == "truck" else m):
			continue
		var b: Button = UiKit.button(tr("UI_PICK_" + m.to_upper()), func() -> void: line_mode_picked.emit(m), "On" if m == line_mode else "", MODE_ICONS[m], true)
		b.name = "Mode_" + m
		# 좁은 화면에서도 이름이 잘리지 않게 그림 아래에 글자를 둔다
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size.y = 56
		b.add_theme_font_size_override("font_size", UiKit.SIZE_SMALL)
		picks.append(b)
	if picks.size() > 1:
		_plan_body.add_child(UiKit.row(picks, 6))


func show_line_quote(q: Dictionary, title: String) -> void:
	UiKit.clear(_plan_body)
	var head: Label = UiKit.label(title, "Strong", true)
	if not q["valid"]:
		var why: Label = UiKit.label(Msg.text(q["code"], q["args"]), "", true)
		why.modulate = UiKit.BAD
		_plan_body.add_child(UiKit.row([UiKit.col([head, why], 2), UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit())]))
		_add_mode_row()
		_open_plan()
		return
	var pay: String = tr("UI_PAYBACK") % roundi(q["payback"]) if float(q["payback"]) > 0.0 else tr("UI_NO_PAYBACK")
	var facts: Label = UiKit.label("%s  ·  %s" % [tr("UI_EST") % Msg.money(int(q["net"])), pay + _way_facts(q)], "Dim")
	facts.modulate = UiKit.BAD if int(q["net"]) <= 0 else (UiKit.GOLD if float(q["payback"]) > 60.0 else UiKit.GOOD)
	var spec: String = q["spec_id"]
	var n: int = q["count"]
	var row1: HBoxContainer = UiKit.row([UiKit.col([head, facts], 2), UiKit.button("", func() -> void: plan_cancelled.emit(), "", "close")])
	var ok: Button = UiKit.button(tr("UI_BUILD_FOR") % Msg.money(int(q["total_cost"])), func() -> void: plan_confirmed.emit(), "Primary", "", true)
	ok.custom_minimum_size.x = 118
	ok.disabled = int(engine.get_player()["cash"]) < int(q["total_cost"])
	var tools: Array = []
	if q["mode"] == "rail":
		tools.append(UiKit.button(tr("UI_DOUBLE"), func() -> void: _plan_set("double", not plan_opts["double"]), "On" if q["double"] else ""))
	if GameData.FAST_ERA.has(q["mode"]) and int(engine.state["era"]) >= int(GameData.FAST_ERA[q["mode"]]) and Lands.world(engine) != "space":
		tools.append(UiKit.button(tr("UI_FAST_" + String(q["mode"]).to_upper()), func() -> void: _plan_set("fast", not plan_opts["fast"]), "On" if q["fast"] else ""))
	if q["mode"] in ["rail", "road", "hyperloop"]:
		tools.append(UiKit.button(tr("UI_WAY_DIRECT"), func() -> void: _plan_set("way", "balanced" if plan_opts["way"] == "direct" else "direct"), "On" if plan_opts["way"] == "direct" else ""))
	var spec_name: String = Names.vehicle_spec(spec) + (" · %d" % int(q["cars"]) + tr("UI_CARS_SHORT") if int(GameData.get_vehicle_spec(spec).get("cars_max", 1)) > 1 else "")
	tools.append(UiKit.button("%s ×%d" % [spec_name, n], func() -> void: open_garage({"mode": q["mode"], "spec_id": spec, "cars": int(q["cars"])}), "", MODE_ICONS["truck" if line_mode == "truck" else q["mode"]], true))
	tools.append(UiKit.button("", func() -> void: _plan_set("count", maxi(1, n - 1)), "", "minus"))
	tools.append(UiKit.button("", func() -> void: _plan_set("count", mini(8, n + 1)), "", "plus"))
	_plan_body.add_child(row1)
	_add_mode_row()
	if _portrait:
		# 좁은 화면: 차량 이름이 보이게 두 줄로 나눈다
		var cut: int = tools.size() - 3
		_plan_body.add_child(UiKit.row(tools.slice(cut), 6))
		_plan_body.add_child(UiKit.row(tools.slice(0, cut) + [ok], 6))
	else:
		tools.append(ok)
		_plan_body.add_child(UiKit.row(tools, 6))
	_open_plan()


# 길이와 다리·터널 칸 수. 곧게 뚫을지 돌아갈지 견주게 한다
func _way_facts(q: Dictionary) -> String:
	if not q["mode"] in ["rail", "road", "hyperloop"]:
		return ""
	var out: String = "  ·  " + (tr("UI_ONE_WAY") % maxi(1, roundi(float(q["days"]))) if q.has("days") else tr("UI_N_TILES") % int(q.get("steps", (q["tiles"] as Array).size())))
	if not (q["bridges"] as Array).is_empty():
		out += "  ·  " + tr("UI_N_BRIDGE") % (q["bridges"] as Array).size()
	if not (q["tunnels"] as Array).is_empty():
		out += "  ·  " + tr("UI_N_TUNNEL") % (q["tunnels"] as Array).size()
	return out


func show_track_quote(q: Dictionary, title: String) -> void:
	UiKit.clear(_plan_body)
	var info: String = Msg.text(q["code"], q["args"]) if not q["valid"] else tr("UI_TRACK_INFO") % [(q["tiles"] as Array).size(), (q["bridges"] as Array).size(), (q["tunnels"] as Array).size(), float(q["max_grade"]) * 2.0]
	var ok: Button = UiKit.button(tr("UI_BUILD_FOR") % Msg.money(int(q.get("total_cost", 0))), func() -> void: plan_confirmed.emit(), "Primary")
	ok.disabled = not q["valid"] or int(engine.get_player()["cash"]) < int(q.get("total_cost", 0))
	_plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Strong", true), UiKit.label(info, "Dim", true)], 2), UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit()), ok]))
	_open_plan()


func _plan_set(key: String, value: Variant) -> void:
	plan_opts[key] = value
	plan_changed.emit(plan_opts)


func _open_plan() -> void:
	_plan.visible = true
	_undo_btn.visible = false
	_goal.visible = false
	_map_btn.visible = not _portrait
	_plan.reset_size()
	layout()
	_seat_plan.call_deferred()


# 계획 창을 아래에 앉힌다. 줄바꿈 글자의 높이는 폭이 정해진 다음에야 맞으므로, 내용의 높이가 바뀔 때마다 다시 앉힌다.
# 한 번만 맞추면 때에 따라 키가 큰 채로 남아 지도의 도시를 가린다
func _seat_plan() -> void:
	if not _plan.visible:
		return
	_plan.size.y = 0.0
	_plan.position.y = get_viewport().get_visible_rect().size.y - _margins().w - _plan.size.y - (70.0 if _portrait else 0.0)


func hide_plan() -> void:
	_plan.visible = false
	_map_btn.visible = true
	plan_opts = {"double": false, "fast": false, "spec_id": "", "count": 0, "cars": 0, "way": "balanced"}
	refresh()


# 지도에서 고른 것의 정보와 바로 할 수 있는 일
func show_info(title: String, body: String, actions: Array) -> void:
	UiKit.clear(_plan_body)
	_plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Title"), UiKit.label(body, "Dim", true)], 2), UiKit.button("", func() -> void: plan_cancelled.emit(), "Ghost", "close")]))
	if not actions.is_empty():
		_plan_body.add_child(UiKit.row(actions))
	_open_plan()


# ===== 알림과 창 =====
func toast(text: String, cat: String = "info") -> void:
	var who: String = cat.trim_prefix("rival:") if cat.begins_with("rival:") else ""
	UiKit.clear(_toast_face)
	_toast_face.visible = who != ""
	if who != "":
		_toast_face.add_child(Portrait.make(who, 52.0))
		text = "%s\n%s" % [Cast.t(Cast.PEOPLE[who]["name"]), text]
	_toast_text.text = UiKit.keep(text)
	_toast_text.modulate = UiKit.BAD if cat == "alert" else (UiKit.GOLD if cat == "goal" else UiKit.TEXT)
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_calm = cat == "info" and not _modal.visible
	_toast_left = 6.5 if who != "" else (4.5 if cat in ["alert", "goal"] else 2.6)
	_place_toast()


func _open_modal(head: String, body: String, buttons: Array, width: float = 330.0) -> void:
	_modal_is_dilemma = false
	UiKit.clear(_modal_box)
	var box: PanelContainer = _modal_box.get_parent()
	box.custom_minimum_size.x = minf(width, get_viewport().get_visible_rect().size.x - 24.0)
	box.size = Vector2.ZERO
	_modal_box.add_child(UiKit.label(head, "Title", true))
	if body != "":
		_modal_box.add_child(UiKit.label(body, "", true))
	for b: Control in buttons:
		_modal_box.add_child(b)
	_modal.visible = true


func ask(title: String, body: String, cmd: Dictionary, look: String = "Danger") -> void:
	_open_modal(title, body, [UiKit.button(title, func() -> void:
		_modal.visible = false
		command(cmd), look), UiKit.button(tr("UI_CANCEL"), func() -> void: _modal.visible = false)])


# 목표 한 줄을 사람 말로
func goal_text(kind: String, target: int, arg: String = "") -> String:
	var key: String = "MG_" + kind.to_upper()
	var n: String = Msg.money(target) if kind in ["net_month", "worth", "stock_profit", "goods_profit", "bank_deposits"] else String.num_int64(target)
	match kind:
		"cargo": return tr(key) % [Names.cargo(arg), n]
		"mode": return tr(key) % [tr("UI_MODE_" + arg.to_upper()), n]
		"public", "takeover", "side": return tr(key)
	return tr(key) % n


# 임무판: 목표마다 한 줄, 걸린 시간에 따른 메달
func _draw_mission(m: Dictionary) -> void:
	var medal: String = MissionSystem.medal_now(engine, m)
	var months: int = Ext.month_no(engine)
	var states: Array = []
	var small: bool = _portrait and guide_at >= 0   # 배우는 동안 좁은 화면에서는 지금 할 목표 하나만
	var sig: String = "%s%d%s%s" % [m["id"], months, TranslationServer.get_locale(), small]
	for i: int in range((m["goals"] as Array).size()):
		var g: Dictionary = MissionSystem.goal_state(engine, m, i)
		states.append(g)
		sig += "/%d" % int(g["now"])
	if sig == _goal_sig:
		return
	_goal_sig = sig
	_goal_head.text = Cast.t(m["title"])
	UiKit.clear(_goal_list)
	if small:
		states = states.filter(func(g: Dictionary) -> bool: return not g["done"]).slice(0, 1)
	for g: Dictionary in states:
		var l: Label = UiKit.label(("✓  " if g["done"] else "") + goal_text(g["kind"], int(g["target"]), g["arg"]), "Strong", true)
		l.modulate = UiKit.GOOD if g["done"] else UiKit.TEXT
		if g["done"]:
			_goal_list.add_child(l)
		else:
			# 누르면 어디에서 어디로 이으면 되는지 보여 준다
			l.free()
			var ask: Button = UiKit.button(goal_text(g["kind"], int(g["target"]), g["arg"]) + "  ›", func() -> void: goal_asked.emit(g["kind"], g["arg"]), "Ghost")
			ask.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ask.custom_minimum_size.y = 36
			ask.add_theme_color_override("font_color", UiKit.TEXT)
			_goal_list.add_child(ask)
		if not g["done"]:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 5
			bar.max_value = float(g["target"])
			bar.value = float(g["now"])
			_goal_list.add_child(bar)
	var left: int = int(m["gold"]) - months if medal == "gold" else (int(m["silver"]) - months if medal == "silver" else 0)
	var t: Label = UiKit.label(tr("UI_MEDAL_" + medal.to_upper()) + ("  ·  " + tr("UI_MONTHS") % left if left > 0 else ""), "Dim")
	t.modulate = TitleScreen.MEDALS[medal]
	if small:
		t.free()
	else:
		_goal_list.add_child(t)
	_fit_goal.call_deferred()


# 줄바꿈 글자의 높이는 폭이 정해진 다음에야 맞다
func _fit_goal() -> void:
	await get_tree().process_frame
	_goal.size = Vector2(_goal.size.x, 0.0)


# 임무를 마쳤을 때
func show_result(info: Dictionary, gain: Dictionary) -> void:
	var m: Dictionary = Campaign.find(info["id"])
	var dot := MedalDot.new()
	dot.tone = TitleScreen.MEDALS[info["medal"]]
	dot.won = true
	var name_l: Label = UiKit.label(tr("UI_MEDAL_" + String(info["medal"]).to_upper()), "Title")
	name_l.modulate = dot.tone
	var book: Array = SideStories.MISSIONS if m.has("part") else Campaign.MISSIONS
	var i: int = book.find(m)
	var buttons: Array = [UiKit.row([dot, name_l], 10), UiKit.stat(tr("UI_TOOK"), tr("UI_MONTH_COUNT") % int(info["months"])), UiKit.stat(tr("UI_XP"), "+%d" % int(gain["xp"]), UiKit.GOLD)]
	if int(gain["level_up"]) > 0:
		buttons.append(UiKit.stat(tr("UI_LEVEL_UP"), "Lv.%d  %s" % [Career.level(), Career.rank()], UiKit.GOLD))
	var trial: int = Trials.number(info["id"])
	if trial > 0:
		buttons.append(UiKit.button(tr("UI_MORE_TRIALS"), func() -> void:
			_modal.visible = false
			open_title("trials"), "Primary"))
	elif i + 1 < book.size() and (not m.has("part") or int(m["part"]) < 4):
		var nx: Dictionary = book[i + 1]
		buttons.append(UiKit.button("%s: %s" % [tr("UI_NEXT_MISSION"), Cast.t(nx["title"])], func() -> void:
			_modal.visible = false
			title.picked = nx["id"]
			title.chapter = int(nx["chapter"])
			open_title("campaign"), "Primary"))
	buttons.append(UiKit.button(tr("UI_KEEP_PLAYING"), func() -> void: _modal.visible = false))
	_open_modal(Cast.t(m["title"]), "", buttons, 380.0)


func open_title(page: String = "") -> void:
	close_panel()
	if _plan.visible:
		plan_cancelled.emit()
	title.open(not engine.state.is_empty() and (engine.state["game_over"] as Dictionary).is_empty(), page)
	title_opened.emit()
	refresh()


# 시작 화면이 떠 있는 동안 조작 단추를 감춘다
func show_play_ui(on: bool) -> void:
	for c: Control in [_status, _top, _rail_box, _goal, _map_btn, _undo_btn, _paper_btn, labels]:
		c.visible = on
	if on:
		layout.call_deferred()   # 숨은 동안에는 크기가 새로 재어지지 않는다
	else:
		_map_card.visible = false
		_toast.visible = false
	refresh()


# 미니게임을 화면 가득 연다. 끝나면 기록과 경험을 보여 주고 돌아온다.
func play_arcade(id: String) -> void:
	var g: Dictionary = ArcadeGame.find(id)
	var game: ArcadeGame = ArcadeGame.make(id)
	var frame := Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(frame)
	_root.move_child(_modal, -1)
	frame.add_child(game)
	var points: Label = UiKit.label("0", "Number")
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, 14, 6, UiKit.LINE))
	bar.add_child(UiKit.row([UiKit.label(Cast.t(g["name"]), "Title"), points, UiKit.button("", func() -> void: game.finish(), "Ghost", "close")]))
	frame.add_child(bar)
	var m: Vector4 = _margins()
	bar.position = Vector2(m.x, m.y)
	bar.size = Vector2(get_viewport().get_visible_rect().size.x - m.x - m.z, 0)
	game.draw.connect(func() -> void: points.text = str(game.score))
	game.over.connect(func(score: int) -> void:
		var r: Dictionary = Career.finish_arcade(id, score, g["tiers"])
		var rows: Array = [UiKit.stat(tr("UI_AR_SCORE"), str(score), UiKit.GOLD if r["new"] else UiKit.TEXT), UiKit.stat(tr("UI_AR_BEST"), str(int(r["best"])))]
		if int(r["xp"]) > 0:
			rows.append(UiKit.stat(tr("UI_XP"), "+%d" % int(r["xp"]), UiKit.GOLD))
		rows.append(UiKit.button(tr("UI_AR_AGAIN"), func() -> void:
			_modal.visible = false
			frame.queue_free()
			play_arcade(id), "Primary"))
		rows.append(UiKit.button(tr("UI_CLOSE"), func() -> void:
			_modal.visible = false
			frame.queue_free()
			title.show_page()))
		_open_modal(Cast.t(g["name"]), "", rows))


func busy() -> bool:
	return title.visible or story.visible or _modal.visible


# ===== 차량 =====
func _spec_rows(spec: Dictionary, cars: int) -> Array:
	var u: Dictionary = GameData.consist(spec, cars)
	var rows: Array = [
		[tr("UI_V_SPEED"), "%d km/h" % roundi(float(spec["max_kmh"]) * float(u["speed"]) / float(spec["speed"]))],
		[tr("UI_V_CAP"), str(int(u["cap"]))],
		[tr("UI_V_LEN"), "%d m" % roundi(float(u["meters"]))]
	]
	if int(spec.get("kw", 0)) > 0:
		rows.append([tr("UI_V_POWER"), "%s kW" % str(int(spec["kw"]))])
	rows.append([tr("UI_V_CARRY"), tr("UI_CARRY_" + String(spec.get("carries", "all")).to_upper())])
	rows.append([tr("UI_V_RUN"), tr("UI_PER_MONTH") % Msg.money(int(u["run"]))])
	rows.append([tr("UI_V_COST"), Msg.money(int(u["cost"]))])
	return rows.map(func(r: Array) -> HBoxContainer: return UiKit.stat(r[0], r[1]))


func _photo_and_specs(spec_id: String, cars: int, extra: Array = []) -> Control:
	var w: float = get_viewport().get_visible_rect().size.x
	var side: bool = w > 640.0
	var photo: VehiclePhoto = VehiclePhoto.of_spec(spec_id, Vector2(290, 214) if side else Vector2(260, 128))
	var col: VBoxContainer = UiKit.col(_spec_rows(GameData.get_vehicle_spec(spec_id), cars) + extra, 3)
	return UiKit.row([photo, col], 16) if side else UiKit.col([photo, col])


# 차고: 사진과 제원을 보며 차량과 편성을 고른다. pick = {mode, spec_id, cars, (선택) route_id}
func open_garage(pick: Dictionary) -> void:
	var specs: Array = GameData.get_available_vehicles(pick["mode"], int(engine.state["era"]), Lands.world(engine))
	# 버스와 트럭은 같은 도로를 쓰지만 차고에서는 섞지 않는다
	if pick["mode"] == "road":
		var pax: bool = GameData.get_vehicle_spec(pick["spec_id"])["carries"] == "pax"
		specs = specs.filter(func(x: Dictionary) -> bool: return (x["carries"] == "pax") == pax)
	var ids: Array = specs.map(func(x: Dictionary) -> String: return x["id"])
	var at: int = maxi(0, ids.find(pick["spec_id"]))
	var spec: Dictionary = specs[at]
	var cars: int = int(GameData.consist(spec, int(pick["cars"]))["cars"])
	var go: Callable = func(step: int) -> void: open_garage(pick.merged({"spec_id": ids[posmod(at + step, ids.size())], "cars": 0}, true))
	var count: Label = UiKit.label("%d / %d" % [at + 1, ids.size()], "Dim")
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var items: Array = [_photo_and_specs(spec["id"], cars), UiKit.row([UiKit.button("‹", func() -> void: go.call(-1)), count, UiKit.button("›", func() -> void: go.call(1))])]
	if int(spec["cars_max"]) > int(spec["cars_min"]):
		var n: Label = UiKit.label(tr("UI_CARS") % cars, "Strong")
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		items.append(UiKit.row([UiKit.button("", func() -> void: open_garage(pick.merged({"spec_id": spec["id"], "cars": maxi(int(spec["cars_min"]), cars - 1)}, true)), "", "minus"), n, UiKit.button("", func() -> void: open_garage(pick.merged({"spec_id": spec["id"], "cars": mini(int(spec["cars_max"]), cars + 1)}, true)), "", "plus")]))
	var label: String = tr("UI_BUY_FOR") % Msg.money(int(GameData.consist(spec, cars)["cost"])) if pick.has("route_id") else tr("UI_CHOOSE")
	items.append(UiKit.row([UiKit.button(label, func() -> void:
		_modal.visible = false
		if pick.has("route_id"):
			command({"type": "BUY_VEHICLE", "route_id": pick["route_id"], "spec_id": spec["id"], "cars": cars})
		else:
			plan_opts["spec_id"] = spec["id"]
			plan_opts["cars"] = cars
			plan_changed.emit(plan_opts), "Primary", "", true), UiKit.button(tr("UI_CANCEL"), func() -> void: _modal.visible = false)]))
	_open_modal(Names.vehicle_spec(spec["id"]), "", items, 620.0)


# 수집첩에서 여는 사진과 제원
func show_spec(spec_id: String) -> void:
	_open_modal(Names.vehicle_spec(spec_id), "", [_photo_and_specs(spec_id, 0), UiKit.button(tr("UI_CLOSE"), func() -> void: _modal.visible = false)], 620.0)


# 달리는 차량을 눌렀을 때
func show_vehicle(v: Dictionary) -> void:
	guide_seen["card"] = true
	var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
	var route: Dictionary = engine._find_route(v["route_id"])
	var load_n: int = 0
	var what: String = "–"
	for l: Dictionary in v["loads"]:
		load_n += int(l["qty"])
		what = Names.cargo(l["cargo"])
	var years: float = float(int(engine.state["tick"]) - int(v["born"])) / float(TycoonEngine.TICKS_PER_DAY * TycoonEngine.DAYS_PER_MONTH * 12)
	var mine: bool = v["owner_id"] == "player"
	var extra: Array = [UiKit.stat(tr("UI_V_LOAD"), "%s %d / %d" % [what, load_n, int(v["capacity"])], UiKit.SKY), UiKit.stat(tr("UI_V_AGE"), tr("UI_YEARS") % years)]
	if mine:
		extra.append(UiKit.stat(tr("UI_V_PROFIT"), Msg.money(int(v["total_profit"])), UiKit.GOOD if int(v["total_profit"]) >= 0 else UiKit.BAD))
	var buttons: Array = []
	if mine:
		if v["mode"] in ["rail", "hyperloop"]:
			buttons.append(UiKit.button(tr("UI_DRIVE"), func() -> void:
				_modal.visible = false
				start_drive(v["route_id"]), "Primary", "drive", true))
		buttons.append(UiKit.button(tr("UI_SELL_ONE") % Msg.money(OpsSystem.resale_value(engine, v)), func() -> void:
			_modal.visible = false
			command({"type": "SELL_VEHICLE", "vehicle_id": v["id"]}), "", "", true))
	buttons.append(UiKit.button(tr("UI_CLOSE"), func() -> void: _modal.visible = false))
	_open_modal("%s %d" % [Names.vehicle_spec(v["spec_id"]), int(v["num"])], RouteSystem.display_name(engine, route) if not route.is_empty() else "", [_photo_and_specs(v["spec_id"], int(v.get("cars", 0)), extra), UiKit.row(buttons)], 620.0)


func ask_new_game() -> void:
	_open_modal(tr("UI_START"), tr("UI_START_B"), [UiKit.button(tr("UI_START"), func() -> void:
		_modal.visible = false
		close_panel()
		new_game_requested.emit(new_game_cfg.duplicate()), "Primary"), UiKit.button(tr("UI_CANCEL"), func() -> void: _modal.visible = false)])


func open_paper(at: int = 0) -> void:
	paper.open(engine, at)
	_paper_btn.visible = false


func show_dilemma() -> void:
	var d: Dictionary = engine.state["active_dilemma"]
	if d.is_empty():
		return
	var buttons: Array = []
	for c: Dictionary in d["choices"]:
		var fx: Array = []
		var cash: int = EventSystem.choice_cash(d, c)
		if cash != 0:
			fx.append(("+" if cash > 0 else "") + Msg.money(cash))
		for m: Array in c["mods"]:
			fx.append(tr("UI_MOD_" + String(m[0]).to_upper()) % [roundi((float(m[1]) - 1.0) * 100.0), int(m[2])])
		if c.has("towns"):
			fx.append(tr("UI_MOD_TOWNS") % roundi(float(c["towns"]) * 100.0))
		buttons.append(UiKit.button("%s\n%s" % [tr("DIL_%s_%s" % [d["id"], String(c["id"]).to_upper()]), " · ".join(fx)], func() -> void:
			if command({"type": "RESOLVE_DILEMMA", "choice_id": c["id"]})["ok"]:
				_modal.visible = false))
	_open_modal(tr("DIL_%s_T" % d["id"]), tr("DIL_%s_B" % d["id"]), buttons)
	if d.has("persona"):
		var who: String = RivalSystem.PERSONA[d["persona"]]["who"]
		var person: Dictionary = Cast.PEOPLE[who]
		var card: HBoxContainer = UiKit.row([Portrait.make(who, 72.0), UiKit.col([UiKit.label(Cast.t(person["name"]), "Strong"), UiKit.label(Cast.t(person["role"]), "Dim")], 2)], 12)
		_modal_box.add_child(card)
		_modal_box.move_child(card, 1)
	_modal_is_dilemma = true


func show_game_over() -> void:
	var info: Dictionary = engine.state["game_over"]
	_open_modal(tr("UI_OVER"), tr("UI_OVER_B") % [int(info["year"]), int(info["delivered"])], [
		UiKit.button(tr("UI_START"), func() -> void:
			_modal.visible = false
			new_game_requested.emit(new_game_cfg.duplicate()), "Primary"),
		UiKit.button(tr("UI_LOAD"), func() -> void:
			_modal.visible = false
			load_requested.emit())])


func is_driving() -> bool:
	return _drive.visible


func set_driving(on: bool) -> void:
	_drive.visible = on
	for c: Control in [_status, _top, _rail_box, _goal, _map_btn, _undo_btn, _paper_btn, labels]:
		c.visible = not on
	if on:
		close_panel()
		_map_card.visible = false
		_plan.visible = false
		_drive.reset()
	refresh()


func update_drive(info: Dictionary) -> void:
	_drive.update(info)
