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
signal ride_requested(vehicle_id: String)
signal ride_view
signal ride_next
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
signal song_asked(what: String)            # next, prev, mode 또는 곡 이름
signal option_changed(key: String)
signal saves_out
signal saves_in
signal levels_changed(levels: Dictionary)
signal line_focus_requested(route_id: String)
signal command_done(res: Dictionary)
signal title_opened

var cloud: Cloud

var engine: TycoonEngine
var labels: MapLabels
var is_muted: bool = false
var perf_on: bool = false
var quality: int = 1
var open_tab: String = ""
var new_game_cfg: Dictionary = {"preset": "balanced", "start_era": 1, "ai_count": 2, "ai_difficulty": "balanced"}
var plan_opts: Dictionary = {"double": false, "fast": false, "spec_id": "", "count": 0, "cars": 0, "way": "balanced", "platforms": 0, "loops": -1}
var biz_page: String = ""
var song_now: String = ""
var info_page: String = ""           # 자료실에서 보고 있는 장
var world_page: String = "news"
var info_pick: String = ""
var info_cargo: String = ""
var info_firm: String = ""
var title: TitleScreen
var story: StoryBox
var guide_at: int = -1              # -1이면 길잡이 꺼짐
var guide_seen: Dictionary = {}
var _coach: PanelContainer
var _coach_step: int = -1
var _pulse: float = 0.0
var line_mode: String = ""  # 노선을 만드는 중일 때만 채워진다

var _root: Control
var _cash: Label
var _net: Label
var _money_box: BoxContainer
var _top: PanelContainer
var _date: Label
var _mood: Label
var _speed_btns: Dictionary = {}
var _menu_btn: Button
var _last_speed: int = 1            # 멈췄다 풀 때 돌아갈 빠르기
var _rail_box: PanelContainer      # 아래(세로)나 오른쪽(가로)의 메뉴 막대
var _rail_line: BoxContainer
var _rail_btns: Dictionary = {}
var _goal: PanelContainer
var _goal_open: bool = false        # 접으면 한 줄, 누르면 자세히
var _goal_chip: HBoxContainer
var _goal_ring: GoalRing
var _goal_short: Label
var _goal_full: VBoxContainer
var _goal_text: Label
var _goal_head: Label
var _goal_list: VBoxContainer
var _goal_sig: String = ""
var _goal_bar: ProgressBar
var _minimap: MinimapControl
var _map_card: PanelContainer
var _map_legend: HBoxContainer
var _map_btn: Button
var _undo_btn: Button
var _paper_btn: Button
var paper: Newspaper
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: VBoxContainer
var _panel_scroll: TouchScroll
var _panel_back: Button
var _panel_grip: Control
var _sheet: float = 0.46            # 세로 화면에서 창이 차지하는 높이(화면 비율)
var _grip_from: float = -1.0
var _grip_base: float = 0.0
var map_moving: Callable            # 지도를 움직이는 중인지. 그동안 화면 요소를 흐린다
var build_page: String = "way"
var co_page: String = "report"
var open_line: String = ""          # 펼쳐 놓은 노선
var _haze: float = 1.0
var _plan: PanelContainer
var _plan_body: VBoxContainer
var _plan_more: bool = false        # 노선 견적의 세부 설정(복선·곧게·승강장·교행지) 펼침 여부
var _toast: PanelContainer
var _toast_text: Label
var _toast_left: float = 0.0
var _toast_calm: bool = false
var _toast_face: HBoxContainer
var _modal: ColorRect
var _modal_margin: MarginContainer
var _modal_panel: PanelContainer
var _modal_scroll: TouchScroll
var _modal_box: VBoxContainer
var _drive: DriveOverlay
var _perf: Label
var _portrait: bool = false
var _modal_is_dilemma: bool = false
var _modal_dilemma_sig: String = ""
var _story_deferred: bool = false


# 상단 메뉴 단추에 그리는 세 줄 기호(글꼴 의존 없이 모든 배율에서 또렷하게 그린다)
class _MenuGlyph extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		for dy: float in [-5.0, 0.0, 5.0]:
			draw_rect(Rect2(cx - 8.0, cy + dy - 1.0, 16.0, 2.0), UiKit.TEXT)


static func _t(ko: String, en: String) -> String:
	return ko if TranslationServer.get_locale().begins_with("ko") else en


func _ready() -> void:
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	labels = MapLabels.new()
	labels.z_index = 0
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(labels)
	_build_top()
	_build_goal_and_map()
	_build_rail()
	_build_panel()
	_plan = PanelContainer.new()
	_plan.z_index = 12
	_plan_body = UiKit.col([], UiKit.SP_2)
	_plan.add_child(_plan_body)
	_plan.visible = false
	_plan.minimum_size_changed.connect(func() -> void: _seat_plan.call_deferred())
	_root.add_child(_plan)
	_toast = PanelContainer.new()
	_toast.z_index = 24
	_toast_text = UiKit.label("", "Strong", true)
	_toast_face = HBoxContainer.new()
	_toast_face.visible = false
	_toast.add_child(UiKit.row([_toast_face, _toast_text], UiKit.SP_3))
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast)
	_drive = DriveOverlay.new()
	_drive.z_index = 10
	_drive.control_changed.connect(func(t: float, b: float) -> void: drive_control.emit(t, b))
	_drive.horn.connect(func() -> void: drive_horn.emit())
	_drive.leave.connect(func() -> void: drive_exit.emit())
	_drive.view_changed.connect(func() -> void: ride_view.emit())
	_drive.next_ride.connect(func() -> void: ride_next.emit())
	_drive.visible = false
	_root.add_child(_drive)
	_perf = UiKit.label("", "Dim")
	_perf.z_index = 6
	_perf.visible = false
	_root.add_child(_perf)
	_modal = ColorRect.new()
	_modal.z_index = 20
	_modal.color = UiKit.SURFACE_SHADE
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.visible = false
	_modal_margin = MarginContainer.new()
	_modal_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_panel = PanelContainer.new()
	_modal_panel.custom_minimum_size = Vector2(320, 0)
	_modal_box = UiKit.col([], UiKit.SP_3)
	_modal_scroll = TouchScroll.new()
	_modal_scroll.live = func() -> bool: return _modal.visible
	_modal_scroll.add_child(_modal_box)
	_modal_box.minimum_size_changed.connect(_fit_modal_scroll)
	_modal_panel.add_child(_modal_scroll)
	center.add_child(_modal_panel)
	_modal_margin.add_child(center)
	_modal.add_child(_modal_margin)
	_root.add_child(_modal)
	_coach = PanelContainer.new()
	_coach.z_index = 14
	_coach.visible = false
	_root.add_child(_coach)
	paper = Newspaper.new()
	paper.z_index = 18
	_root.add_child(paper)
	title = TitleScreen.new()
	title.z_index = 19
	title.hud = self
	_root.add_child(title)
	story = StoryBox.new()
	story.z_index = 16
	_root.add_child(story)
	_root.move_child(_modal, -1)
	_root.move_child(_toast, -1)
	get_viewport().size_changed.connect(layout)
	layout()


func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	labels.engine = eng
	labels.covered = covered
	_minimap.world = labels.world
	_minimap.camera = labels.camera
	_minimap.bind_engine(eng)
	eng.news_posted.connect(func(n: Dictionary) -> void: toast(Msg.text(n["code"], n["args"]), n["cat"]))
	eng.month_passed.connect(func() -> void:
		if not _panel_scroll.held():   # 달이 바뀌었다고 누르고 있는 단추를 없애지 않는다
			refresh_panel())
	eng.game_ended.connect(func(_i: Dictionary) -> void: show_game_over())
	eng.revenue_popup.connect(labels.add_popup)
	eng.world_rebuilt.connect(_on_world_rebuilt)
	refresh()


func _on_world_rebuilt() -> void:
	# 새 판 시작이나 저장 불러오기 뒤에는 이전 판의 길잡이·선택 사건 창을 정리한다
	if _modal_is_dilemma:
		_modal_is_dilemma = false
		_modal_dilemma_sig = ""
		_modal.visible = false
	_goal_sig = ""
	start_guide(false)


# ===== 만들기 =====
func _build_top() -> void:
	_cash = UiKit.label("", "Subhead")
	_net = UiKit.label("", "Dim")
	_money_box = BoxContainer.new()
	_money_box.add_theme_constant_override("separation", UiKit.SP_1)
	_money_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_money_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_money_box.add_child(_cash)
	_money_box.add_child(_net)
	var money_hit := PanelContainer.new()
	money_hit.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0), UiKit.RAD_MD, UiKit.SP_1))
	money_hit.custom_minimum_size.y = UiKit.TOUCH
	money_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	money_hit.add_child(_money_box)
	UiKit.on_tap(money_hit, func() -> void:
		co_page = "report"
		toggle_panel("company"))
	_date = UiKit.label("", "Strong")
	_date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mood = UiKit.label("", "Dim")
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.custom_minimum_size.x = UiKit.SP_1
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: HBoxContainer = UiKit.row([money_hit, gap, _date, _mood], UiKit.SP_2)
	for s: Array in [[0, "", "pause"], [1, "1×", ""], [2, "2×", ""], [4, "4×", ""]]:
		var b: Button = UiKit.button(s[1], func() -> void: _speed_tap(s[0]), "Tab", s[2])
		b.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_speed_btns[s[0]] = b
		box.add_child(b)
	_menu_btn = UiKit.button("", _open_quick_menu, "Tab")
	_menu_btn.name = "TopMenuBtn"
	_menu_btn.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
	_menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_btn.add_child(_MenuGlyph.new())
	box.add_child(_menu_btn)
	_top = PanelContainer.new()
	_top.z_index = 5
	var look: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.90), UiKit.RAD_LG, UiKit.SP_1, UiKit.LINE)
	look.content_margin_left = UiKit.SP_2
	look.content_margin_right = UiKit.SP_1
	_top.add_theme_stylebox_override("panel", look)
	_top.add_child(box)
	_root.add_child(_top)


# 상단 [메뉴] 시트: 저장·불러오기·시간대·설정·처음 화면을 한 곳에 모은다(BLUEPRINT 1.1)
func _open_quick_menu() -> void:
	if _plan.visible:
		plan_cancelled.emit()
	var items: Array = [
		UiKit.row([
			UiKit.button(tr("UI_SAVE"), func() -> void:
				_close_modal()
				save_requested.emit(), "", "save", true),
			UiKit.button(tr("UI_LOAD"), func() -> void:
				_close_modal()
				load_requested.emit(), "", "undo", true),
		], UiKit.SP_2),
		UiKit.row([
			UiKit.button(tr("UI_LIGHT"), func() -> void:
				_close_modal()
				lighting_cycled.emit(), "", "sun", true),
			UiKit.button(tr("UI_T_SETTINGS"), func() -> void:
				_close_modal()
				open_title("settings"), "", "wrench", true),
		], UiKit.SP_2),
		UiKit.button(tr("UI_MAIN_MENU"), func() -> void:
			_close_modal()
			open_title(), "", "goal", true),
		UiKit.rule(),
		UiKit.button(tr("UI_CLOSE"), _close_modal, "Ghost", "", true),
	]
	_open_modal(_t("메뉴", "Menu"), "", items, 340.0)


# 상단 정보줄이 쓸 수 있는 최대 폭(가로에서 옆 패널·레일과 절대 겹치지 않게 계산한다, UX-02)
func _rail_width(s: Vector2) -> float:
	return 88.0 if s.x >= 900.0 else 84.0


func _top_budget() -> float:
	if not is_inside_tree():
		return 560.0
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	if s.y > s.x:
		return minf(s.x - m.x - m.z, 560.0)
	var rw: float = _rail_width(s)
	if _panel != null and _panel.visible:
		var pw: float = clampf(s.x * 0.36, 296.0, 400.0)
		var panel_x: float = s.x - m.z - rw - float(UiKit.SP_2) - pw
		return maxf(280.0, panel_x - float(UiKit.SP_2) - m.x)
	return minf(600.0, s.x - m.x - m.z - rw - float(UiKit.SP_2))


# 좁은 폭에서는 멈춤과 지금 빠르기만 둔다. 빠르기를 누르면 다음 빠르기로 넘어간다
func _speed_tap(k: int) -> void:
	var now: int = int(engine.state["speed"])
	if k == 0:
		speed_selected.emit(_last_speed if now == 0 else 0)
	elif _narrow() and now == k:
		speed_selected.emit({1: 2, 2: 4, 4: 1}[k])
	else:
		speed_selected.emit(k)


func _narrow() -> bool:
	return _top_budget() < 460.0


func _sync_top_density() -> void:
	if _money_box == null:
		return
	var budget: float = _top_budget()
	var compact: bool = budget < 460.0
	_money_box.vertical = compact
	_money_box.add_theme_constant_override("separation", 0 if compact else UiKit.SP_2)
	_mood.visible = budget >= 540.0
	var spd: int = int(engine.state["speed"]) if engine != null and not engine.state.is_empty() else _last_speed
	for k: int in _speed_btns:
		_speed_btns[k].theme_type_variation = "TabOn" if spd == k else "Tab"
		_speed_btns[k].visible = k == 0 or not compact or k == _last_speed


func _build_goal_and_map() -> void:
	_goal_text = UiKit.label("", "Strong", true)
	_goal_bar = ProgressBar.new()
	_goal_bar.show_percentage = false
	_goal_bar.custom_minimum_size = Vector2(0, UiKit.SP_1)
	_goal = PanelContainer.new()
	_goal.z_index = 5
	_goal.custom_minimum_size.y = UiKit.TOUCH
	_goal_head = UiKit.label(tr("UI_GOAL"), "Head")
	_goal_list = UiKit.col([], UiKit.SP_2)
	_goal_full = UiKit.col([_goal_head, _goal_list, _goal_text, _goal_bar], UiKit.SP_2)
	_goal_ring = GoalRing.new()
	_goal_short = UiKit.label("", "Strong")
	_goal_short.clip_text = true
	_goal_short.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_goal_short.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_short.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_goal_chip = UiKit.row([_goal_ring, _goal_short], UiKit.SP_2)
	_goal_chip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_goal_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.add_child(UiKit.col([_goal_chip, _goal_full], 0))
	var look: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.90), UiKit.RAD_LG, UiKit.SP_2, UiKit.LINE)
	look.content_margin_left = UiKit.SP_3
	look.content_margin_right = UiKit.SP_3
	_goal.add_theme_stylebox_override("panel", look)
	UiKit.on_tap(_goal, func() -> void:
		_goal_open = not _goal_open
		_goal_sig = ""
		refresh()
		layout())
	_root.add_child(_goal)
	_minimap = MinimapControl.new()
	_minimap.map_jump_requested.connect(func(p: Vector2) -> void: minimap_jump_requested.emit(p))
	_map_legend = UiKit.row([], UiKit.SP_2)
	_map_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild_map_legend()
	_map_card = PanelContainer.new()
	_map_card.z_index = 5
	_map_card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PANEL, UiKit.RAD_LG, UiKit.SP_2, UiKit.LINE))
	_map_card.add_child(UiKit.col([_minimap, _map_legend], UiKit.SP_1))
	_map_card.visible = false
	_root.add_child(_map_card)
	_map_btn = UiKit.button("", func() -> void: _map_card.visible = not _map_card.visible, "", "map")
	_map_btn.z_index = 5
	_root.add_child(_map_btn)
	_undo_btn = UiKit.button("", func() -> void: command({"type": "UNDO"}), "", "undo")
	_undo_btn.z_index = 5
	_root.add_child(_undo_btn)
	_paper_btn = UiKit.button("", func() -> void: open_paper(), "On", "paper")
	_paper_btn.z_index = 5
	_paper_btn.visible = false
	_root.add_child(_paper_btn)


# 미니맵 하단 범례(내 차량·경쟁사·선로, 색약 팔레트 반영, UX-27)
func _rebuild_map_legend() -> void:
	if _map_legend == null:
		return
	UiKit.clear(_map_legend)
	for entry: Array in [[UiKit.GOLD, _t("내 차", "You")], [UiKit.BAD, _t("경쟁", "AI")], [UiKit.SKY, _t("선로", "Rail")]]:
		var dot := ColorRect.new()
		dot.color = entry[0]
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl: Label = UiKit.label(entry[1], "Dim")
		_map_legend.add_child(UiKit.row([dot, lbl], UiKit.SP_1))


func _build_rail() -> void:
	_rail_line = BoxContainer.new()
	_rail_line.add_theme_constant_override("separation", UiKit.SP_2)
	for t: Array in [["lines", "line"], ["build", "build"], ["company", "company"], ["biz", "plant"], ["world", "world"]]:
		var b: Button = UiKit.button(tr("UI_TAB_" + String(t[0]).to_upper()), func() -> void: toggle_panel(t[0]), "Rail", t[1])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(56, UiKit.TOUCH_LG)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rail_btns[t[0]] = b
		_rail_line.add_child(b)
	_rail_box = PanelContainer.new()
	_rail_box.z_index = 5
	_rail_box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.PANEL, 0.92), UiKit.RAD_LG, UiKit.SP_1, UiKit.LINE))
	_rail_box.add_child(_rail_line)
	_root.add_child(_rail_box)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.z_index = 10
	_panel_title = UiKit.label("", "Title")
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel_back = UiKit.button("", func() -> void: pick_page("info_page", "") if open_tab == "world" else open_business(""), "Ghost", "back")
	_panel_body = UiKit.col([], UiKit.SP_2)
	_panel_scroll = TouchScroll.new()
	_panel_scroll.live = func() -> bool: return not _modal.visible and not title.visible and not story.visible and not paper.visible
	_panel_scroll.add_child(_panel_body)
	# 세로 화면: 손잡이를 위로 끌면 창이 커지고 아래로 끌면 닫힌다
	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.28)
	bar.custom_minimum_size = Vector2(40, UiKit.SP_1)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head: HBoxContainer = UiKit.row([_panel_back, _panel_title, UiKit.button("", close_panel, "Ghost", "close")], UiKit.SP_2)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grip: VBoxContainer = UiKit.col([bar, head], UiKit.SP_1)
	grip.mouse_filter = Control.MOUSE_FILTER_STOP
	grip.gui_input.connect(_on_grip)
	_panel_grip = bar
	_panel.add_child(UiKit.col([grip, _panel_scroll], UiKit.SP_2))
	_panel.visible = false
	_root.add_child(_panel)


func _on_grip(e: InputEvent) -> void:
	if not _portrait:
		return
	var high: float = get_viewport().get_visible_rect().size.y
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_grip_from = e.global_position.y
			_grip_base = _sheet
		elif _grip_from >= 0.0:
			_grip_from = -1.0
			if _sheet < 0.30:
				_sheet = 0.46
				close_panel()
				return
			_sheet = 0.86 if _sheet > 0.62 else 0.46
			layout()
	elif e is InputEventMouseMotion and _grip_from >= 0.0:
		_sheet = clampf(_grip_base + (_grip_from - e.global_position.y) / high, 0.14, 0.88)
		layout()


# ===== 배치 =====
# 노치·둥근 모서리·홈 인디케이터를 100% 피한 여백(왼쪽, 위, 오른쪽, 아래, 4의 배수, UX-13)
func _margins() -> Vector4:
	var scale: Vector2 = get_viewport().get_screen_transform().get_scale()
	var m := Vector4(UiKit.SP_3, UiKit.SP_2, UiKit.SP_3, UiKit.SP_2)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win: Vector2i = DisplayServer.window_get_size()
		m.x = maxf(m.x, float(safe.position.x) / scale.x)
		m.y = maxf(m.y, float(safe.position.y) / scale.y)
		m.z = maxf(m.z, float(win.x - safe.end.x) / scale.x)
		m.w = maxf(m.w, float(win.y - safe.end.y) / scale.y)
	return m


func _place(c: Control, x: float, y: float, w: float = 0.0, h: float = 0.0) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


var _dock: float = 56.0             # 아래 메뉴 막대의 높이(글자 크기에 따라 달라진다)


func _plan_max_width() -> float:
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	if s.y > s.x:
		return s.x - m.x - m.z
	var rw: float = _rail_width(s)
	var left_x: float = m.x + float(UiKit.TOUCH) + float(UiKit.SP_2)
	return minf(660.0, maxf(300.0, s.x - left_x - m.z - rw - float(UiKit.SP_2)))


func layout() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	_portrait = s.y > s.x
	var gap: float = float(UiKit.SP_2)
	var side: float = float(UiKit.TOUCH)
	# 모달 안전 영역 여백 갱신(UX-13)
	if _modal_margin != null:
		_modal_margin.add_theme_constant_override("margin_left", int(m.x))
		_modal_margin.add_theme_constant_override("margin_top", int(m.y))
		_modal_margin.add_theme_constant_override("margin_right", int(m.z))
		_modal_margin.add_theme_constant_override("margin_bottom", int(m.w))
	_rail_line.vertical = not _portrait
	var rw: float = _rail_width(s)
	# 가로 화면(큰 글자 340pt 높이 포함)에서도 5개 레일 단추가 모두 44pt 이상·8pt 간격으로 화면 안에 들어가게 맞춘다(UX-16)
	var avail_h: float = s.y - m.y - m.w - 8.0
	var compact_rail: bool = not _portrait and avail_h < 336.0
	var rail_gap: int = UiKit.SP_2
	_rail_line.add_theme_constant_override("separation", rail_gap)
	var land_h: float = clampf(floorf((avail_h - float(rail_gap) * 4.0) / 5.0), float(UiKit.TOUCH), 56.0 if s.x >= 900.0 else 52.0)
	for k: String in _rail_btns:
		var b: Button = _rail_btns[k]
		b.custom_minimum_size = Vector2(0.0 if _portrait else rw - 8.0, float(UiKit.TOUCH_LG) if _portrait else land_h)
		b.add_theme_constant_override("icon_max_width", 16 if compact_rail else 20)
		b.size_flags_vertical = Control.SIZE_FILL if _portrait else Control.SIZE_EXPAND_FILL
		b.clip_text = true
	_panel_grip.visible = _portrait
	for b: Button in [_map_btn, _undo_btn, _paper_btn]:
		b.custom_minimum_size = Vector2(side, side)
	_sync_top_density()
	_dock = maxf(56.0, _rail_box.get_combined_minimum_size().y) if _portrait else 0.0
	var map_w: float = 176.0
	var map_h: float = 196.0 if (not _portrait and s.y < 440.0) else 204.0
	_minimap.custom_minimum_size = Vector2(map_w - 16.0, map_h - 44.0)
	var top_h: float = maxf(52.0, _top.get_combined_minimum_size().y)
	if _portrait:
		_top.visible = not _drive.visible
		_place(_top, m.x, m.y, _top_budget(), 0)
		_place(_rail_box, m.x, s.y - m.w - _dock, s.x - m.x - m.z, _dock)
		_place(_goal, m.x, m.y + top_h + gap, 264.0 if _goal_open else 0.0, 0)
		var by: float = s.y - m.w - _dock - side - gap
		_place(_map_btn, s.x - m.z - side, by, side, side)
		_place(_undo_btn, s.x - m.z - side * 2.0 - gap, by, side, side)
		_place(_paper_btn, s.x - m.z - side * 3.0 - gap * 2.0, by, side, side)
		_place(_map_card, s.x - m.z - map_w, by - map_h - gap, map_w, map_h)
		var high: float = s.y * _sheet
		_place(_panel, m.x, s.y - m.w - _dock - gap - high + _dock, s.x - m.x - m.z, high - _dock)
		_place(_plan, m.x, s.y - m.w - 200.0, s.x - m.x - m.z, 0)
	else:
		var want_rh: float = 5.0 * land_h + float(rail_gap) * 4.0 + 8.0
		var rh: float = minf(s.y - m.y - m.w, maxf(_rail_box.get_combined_minimum_size().y, want_rh))
		_place(_rail_box, s.x - m.z - rw, clampf((s.y - rh) * 0.5, m.y, maxf(m.y, s.y - m.w - rh)), rw, rh)
		_place(_map_btn, m.x, s.y - m.w - side, side, side)
		_place(_undo_btn, m.x + side + gap, s.y - m.w - side, side, side)
		_place(_paper_btn, m.x + (side + gap) * 2.0, s.y - m.w - side, side, side)
		_place(_map_card, m.x, s.y - m.w - side - map_h - gap, map_w, map_h)
		var pw: float = clampf(s.x * 0.36, 296.0, 400.0)
		_place(_panel, s.x - m.z - rw - gap - pw, m.y, pw, s.y - m.y - m.w)
		_top.visible = not _drive.visible
		var top_w: float = _top_budget()
		_place(_top, m.x, m.y, top_w, 0)
		_place(_goal, m.x, m.y + top_h + gap, 264.0 if _goal_open else 0.0, 0)
		var plan_x: float = m.x + side + gap
		_place(_plan, plan_x, s.y - m.w - 140.0, _plan_max_width(), 0)
	_place(_perf, m.x, s.y - m.w - _dock - 24.0)
	_fit_goal.call_deferred()
	_seat_plan.call_deferred()
	_fit_modal_scroll()
	_drive.layout(s, m)
	_place_toast()
	if title.visible:
		_top.visible = false


func _place_toast() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	var gap: float = float(UiKit.SP_2)
	var free_right: float = (_panel.position.x - gap) if (_panel.visible and not _portrait and not _modal.visible) else (s.x - m.z)
	var avail_w: float = maxf(180.0, free_right - m.x)
	var max_w: float = minf(avail_w, 420.0)
	# 텍스트 길이에 맞춰 자연 폭을 잡되 가용 폭을 넘지 않게 제한한다(UX-03)
	_toast_text.custom_minimum_size.x = 0.0
	var f: Font = _toast_text.get_theme_font("font")
	var fs: int = _toast_text.get_theme_font_size("font_size")
	var line_w: float = 0.0
	for part: String in _toast_text.text.split("\n"):
		line_w = maxf(line_w, f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var face_w: float = 64.0 if _toast_face.visible else 0.0
	var want_w: float = minf(max_w, line_w + face_w + 36.0)
	_toast.custom_minimum_size.x = want_w
	_toast.size = Vector2(want_w, 0.0)
	_toast.reset_size()
	var tw: float = minf(_toast.size.x, max_w)
	var top: float
	if _modal.visible:
		# 모달이 열린 동안 긴급 알림은 맨 위 안전 여백 한 줄로만 띄워 본문을 가리지 않는다
		top = m.y
	else:
		var under_top: float = _top.position.y + _top.size.y + gap if _top.visible else m.y + gap
		var under_goal: float = _goal.position.y + _goal.size.y + gap if _goal.visible else under_top
		top = maxf(m.y + 108.0 if _drive.visible else under_goal, under_top)
		# 세로 화면에서 창·견적이 떠 있으면 그 위로 올려 제목을 가리지 않는다
		for box: Control in [_panel, _plan]:
			if _portrait and box.visible and top + _toast.size.y > box.position.y - gap:
				top = maxf(under_top, box.position.y - _toast.size.y - gap)
	var cx: float = m.x + (avail_w - tw) * 0.5
	_toast.position = Vector2(clampf(cx, m.x, maxf(m.x, free_right - tw)), top)


# 지금 화면을 덮고 있는 요소들의 자리. 이름표가 그 밑에 깔리지 않게 쓴다.
func covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_top, _goal, _coach, _rail_box, _panel, _plan, _toast, _map_card, _map_btn, _undo_btn, _paper_btn]:
		if c.visible:
			out.append(c.get_global_rect())
	return out


# 지도 조작을 막아야 하는 영역인지(패널 위를 누를 때)
func blocks(at: Vector2) -> bool:
	for c: Control in [_panel, _plan, _rail_box, _top, _goal, _map_card, _map_btn, _undo_btn, _paper_btn, _modal, _drive, title, story, paper]:
		if c.visible and c.get_global_rect().has_point(at):
			return true
	return false


# 두 손가락을 지도가 받아도 되는지. 창 두 손가락이 모두 열린 창 안이면 창의 것이다
func pinch_ok(a: Vector2, b: Vector2) -> bool:
	if busy() or paper.visible or _drive.visible:
		return false
	return not (_panel.visible and _panel.get_global_rect().has_point(a) and _panel.get_global_rect().has_point(b))


# ===== 갱신 =====
func refresh() -> void:
	_renew_card()
	if engine == null:
		return
	var st: Dictionary = engine.state
	var me: Dictionary = engine.get_player()
	var cash: int = int(me["cash"])
	_cash.text = Msg.money(cash)
	_cash.add_theme_color_override("font_color", UiKit.BAD if cash < 0 else UiKit.TEXT)
	var net: int = int(me["report"].get("net", 0))
	var net_sign: String = "+" if net > 0 else ""
	_net.text = "%s%s%s" % [net_sign, Msg.money(net), _t("/월", "/mo")]
	_net.add_theme_color_override("font_color", UiKit.signed_tone(float(net)))
	_date.text = "%d.%d.%d" % [st["year"], st["month"], st["day"]]
	_mood.text = "%s · %s" % [tr("UI_ECO_" + String(st["economy_phase"]).to_upper()), tr("UI_WX_" + String(st["weather"]).to_upper())]
	var spd: int = int(st["speed"])
	if spd > 0:
		_last_speed = spd
	_sync_top_density()
	(_speed_btns[0] as Button).icon = UiKit.icon("play" if spd == 0 else "pause")
	# 선택 사건은 운전이나 노선 계획 중에는 끼어들지 않고 끝난 뒤에 묻는다
	var dilemma: Dictionary = st["active_dilemma"]
	var waiting: bool = not dilemma.is_empty()
	if _modal_is_dilemma and (not waiting or _modal_dilemma_sig != var_to_str(dilemma)):
		_modal_is_dilemma = false
		_modal_dilemma_sig = ""
		_modal.visible = false
	if waiting and not _modal.visible and not title.visible and not story.visible and not paper.visible and not _drive.visible and not _plan.visible:
		show_dilemma()
	var clear_side: bool = not (_portrait and _panel.visible)   # 세로 화면에서는 창 뒤로 작은 단추가 비친다
	_paper_btn.visible = clear_side and not _drive.visible and not title.visible and not _plan.visible and Newspaper.unread(engine)
	_map_btn.visible = clear_side and not _drive.visible and not title.visible and not (_portrait and _plan.visible)
	_undo_btn.visible = clear_side and not _drive.visible and not title.visible and not (st["undo_stack"] as Array).is_empty() and not _plan.visible
	var mission: Dictionary = MissionSystem.current(engine)
	var on_mission: bool = not mission.is_empty() and engine.state["mission"]["medal"] == ""
	if on_mission:
		_draw_mission(mission)
	var g: Dictionary = GoalSystem.current(engine)
	_goal_full.visible = _goal_open
	_goal_chip.visible = not _goal_open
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
		_goal_ring.show_part(float(now) / maxf(1.0, float(g["target"])))
		_chip(tr("GOAL_" + String(g["id"]).to_upper()))
	if perf_on:
		_perf.text = "%d fps · draw %d · %.0f MB" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0]


# 접힌 목표 한 줄. 글 길이에 맞춰 폭이 정해지되 화면의 3분의 2를 넘지 않는다
func _chip(text: String) -> void:
	if _goal_short.text == text or _goal_open:
		return
	_goal_short.text = text
	var f: Font = _goal_short.get_theme_font("font")
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _goal_short.get_theme_font_size("font_size")).x + 3.0
	_goal_short.custom_minimum_size.x = minf(w, get_viewport().get_visible_rect().size.x * 0.66)
	_fit_goal.call_deferred()


# ===== 길잡이 =====
func start_guide(on: bool) -> void:
	guide_at = 0 if on else -1
	guide_seen = {}
	_coach_step = -1
	_coach.visible = false
	for k: String in _rail_btns:
		_rail_btns[k].modulate = Color.WHITE
	if engine != null:
		refresh()


func _guide_step(delta: float) -> void:
	if guide_at < 0 or engine == null:
		return
	if guide_at < Guide.STEPS.size() and Guide.met(Guide.STEPS[guide_at]["done"], engine, guide_seen):
		guide_at += 1
		engine.sfx_requested.emit("cash")
	if guide_at >= Guide.STEPS.size():
		start_guide(false)
		toast(tr("UI_GUIDE_DONE"), "goal")
		return
	var step: Dictionary = Guide.STEPS[guide_at]
	_coach.visible = not busy() and not _drive.visible and not ((_portrait or get_viewport().get_visible_rect().size.y < 480.0) and (_panel.visible or _plan.visible))
	if _coach_step != guide_at:
		_coach_step = guide_at
		UiKit.clear(_coach)
		var who: Dictionary = Cast.PEOPLE[step["who"]]
		var name_l: Label = UiKit.label("%s  %d/%d" % [Cast.t(who["name"]), guide_at + 1, Guide.STEPS.size()], "Strong")
		name_l.add_theme_color_override("font_color", Color(String(who["color"])))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var skip_btn: Button = UiKit.button(_t("건너뛰기", "Skip"), func() -> void: start_guide(false), "Ghost")
		var body: Label = UiKit.label(Cast.t(step["text"]), "", true)
		var face: Portrait = Portrait.make(step["who"], 48 if _portrait else 56)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_coach.add_child(UiKit.row([face, UiKit.col([UiKit.row([name_l, skip_btn], UiKit.SP_2), body], UiKit.SP_1)], UiKit.SP_3))
		# 안내 위에서 끌거나 눌러도 지도가 받는다. 건너뛰기 단추만 예외
		for c: Node in [_coach] + _coach.find_children("*", "Control", true, false):
			if not c is Button:
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	if _portrait:
		# 세로 화면에서는 아래 단추 바로 위에 둔다. 가운데 지도를 가리지 않고 엄지에서도 가깝다
		_coach.size = Vector2(s.x - m.x - m.z, 0)
		_coach.position = Vector2(m.x, s.y - m.w - _dock - float(UiKit.SP_2) - _coach.size.y)
	else:
		_coach.size = Vector2(minf(340.0, s.x - m.x - m.z), 0)
		_coach.position = Vector2(m.x, (_goal.position.y + _goal.size.y + float(UiKit.SP_2)) if _goal.visible else m.y + 60.0)
	_map_btn.visible = not (_portrait and (_coach.visible or _plan.visible or _panel.visible)) and not _drive.visible and not title.visible
	var still: bool = bool(Options.read("still"))
	_pulse += delta * 4.0
	for k: String in _rail_btns:
		var hot: bool = step.get("point", "") == k and open_tab != k and _coach.visible
		if hot:
			_rail_btns[k].modulate = Color(1.35, 1.22, 0.85) if still else Color.WHITE.lerp(Color(1.7, 1.45, 0.8), 0.5 + 0.5 * sin(_pulse))
		else:
			_rail_btns[k].modulate = Color.WHITE


# 대화창은 모달·신문·시작 화면과 겹치지 않게 숨겼다가 닫히면 이어 보여 준다(UX-03)
func _sync_story_exclusion() -> void:
	if story == null:
		return
	var blocked: bool = (title != null and title.visible) or (paper != null and paper.visible) or (_modal != null and _modal.visible)
	if blocked:
		if story.visible:
			story.visible = false
			_story_deferred = true
	elif _story_deferred:
		_story_deferred = false
		if not story._lines.is_empty() and story._at < story._lines.size():
			story.visible = true


func _process(delta: float) -> void:
	_sync_story_exclusion()
	_guide_step(delta)
	# 지도를 움직이는 동안에는 화면 요소를 흐려 지도가 다 보이게 한다(흔들림 줄이기 시 고정, UX-20)
	var still: bool = bool(Options.read("still"))
	var away: bool = (not still) and map_moving.is_valid() and map_moving.call() and guide_at < 0
	_haze = 1.0 if still else move_toward(_haze, 0.16 if away else 1.0, delta * (5.0 if away else 3.0))
	for c: Control in [_top, _goal, _rail_box, _map_btn, _undo_btn, _paper_btn, _plan]:
		c.modulate.a = _haze
	if _toast_left > 0.0 and _toast_calm and (_modal.visible or story.visible or paper.visible):
		_toast.visible = false  # 급하지 않은 알림은 읽던 것을 다 읽은 뒤에 보여 준다
	elif _toast_left > 0.0:
		_toast_left -= delta
		_toast.modulate.a = clampf(_toast_left * 3.0, 0.0, 1.0)
		_toast.visible = _toast_left > 0.0
		if _toast.visible:
			_place_toast()      # 알림이 떠 있는 동안 창이 열리면 그 위로 비켜난다


# ===== 패널 =====
func toggle_panel(tab: String) -> void:
	if open_tab == tab:
		close_panel()
		return
	if _plan.visible:
		plan_cancelled.emit()
	open_tab = tab
	to_top()
	guide_seen[tab] = true
	biz_page = ""
	info_page = ""
	_panel.visible = true
	_map_card.visible = false
	refresh()
	layout()
	refresh_panel()


func close_panel() -> void:
	open_tab = ""
	_sheet = 0.46
	_panel.visible = false
	refresh()
	layout()
	_style_rail()


func open_business(page: String) -> void:
	biz_page = page
	refresh_panel()
	to_top()


func to_top() -> void:
	_keep_at = 0
	_panel_scroll.scroll_vertical = 0


var _keep_at: int = 0


func refresh_panel() -> void:
	# 손가락을 떼는 순간 단추가 눌리는데, 그때 목록은 아직 손가락이 닿아 있다고 안다. 여기서 막으면 갈래를 눌러도 바뀌지 않는다
	if open_tab == "":
		return
	_panel_title.text = tr("UI_TAB_" + open_tab.to_upper()) if open_tab != "biz" or biz_page == "" else tr("UI_BIZ_" + biz_page.to_upper())
	if open_tab == "world" and world_page == "info" and info_page != "":
		_panel_title.text = tr("UI_INFO_" + info_page.to_upper())
	_panel_back.visible = (open_tab == "biz" and biz_page != "") or (open_tab == "world" and world_page == "info" and info_page != "")
	_keep_at = _panel_scroll.scroll_vertical
	UiKit.clear(_panel_body)
	Panels.fill(self, open_tab, _panel_body)
	_style_rail()
	# 다시 그려도 보던 자리를 지킨다
	await get_tree().process_frame
	_panel_scroll.scroll_vertical = _keep_at


# 창 안의 갈래를 바꾼다
func pick_page(key: String, page: String) -> void:
	set(key, page)
	refresh_panel()
	to_top()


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
	quality = Options.quality()
	is_muted = bool(Options.read("mute"))
	for k: String in _rail_btns:
		_rail_btns[k].text = tr("UI_TAB_" + k.to_upper())
	_rebuild_map_legend()
	_goal_sig = ""
	_coach_step = -1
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
var _plan_deep: bool = false        # 노선이나 선로를 정하는 중. 정보 카드는 아니다


# 노선 만들기 4단계 진행 줄: 어디서 → 어디로 → 견적 확인 → 짓기(U3)
func _step_strip(active: int) -> HBoxContainer:
	var labels_list: Array = [_t("출발", "From"), _t("도착", "To"), _t("견적", "Quote"), _t("짓기", "Build")]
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
			var sep: Label = UiKit.label("→", "Dim")
			parts.append(sep)
	var strip: HBoxContainer = UiKit.row(parts, UiKit.SP_1)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return strip


func _available_line_modes() -> Array[String]:
	var out: Array[String] = []
	if engine == null:
		return out
	for m: String in ["rail", "road", "truck", "sea", "air", "hyperloop"]:
		if m == "truck" and Lands.world(engine) == "space":
			continue
		if GameData.get_available_vehicles("road" if m == "truck" else m, int(engine.state["era"]), Lands.world(engine)).is_empty():
			continue
		if Trials.banned(engine, "player", "road" if m == "truck" else m):
			continue
		out.append(m)
	return out


func show_hint(text: String) -> void:
	_plan_deep = true
	UiKit.clear(_plan_body)
	if line_mode != "":
		var step: int = 1 if (text == tr("UI_PICK_A") or text.contains("핀 1") or text.contains("pin 1")) else 2
		_plan_body.add_child(UiKit.row([_step_strip(step), UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit(), "Ghost")], UiKit.SP_2))
		var l: Label = UiKit.label(text, "Strong", true)
		_plan_body.add_child(l)
		_add_mode_row()
	else:
		var l: Label = UiKit.label(text, "Strong", true)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_plan_body.add_child(UiKit.row([l, UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit())], UiKit.SP_2))
	_open_plan()


# 지금 시대에 차량이 있는 이동 수단만 보여 준다.
func _add_mode_row() -> void:
	if line_mode == "":
		return
	var picks: Array = []
	for m: String in _available_line_modes():
		var b: Button = UiKit.button(tr("UI_PICK_" + m.to_upper()), func() -> void: line_mode_picked.emit(m), "TabOn" if m == line_mode else "Tab", MODE_ICONS[m], true)
		b.name = "Mode_" + m
		# 세로에서는 그림 위·글 아래로 좁은 폭에 맞추고, 가로에서는 한 줄로 세로 높이를 아낀다
		if _portrait:
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.custom_minimum_size.y = UiKit.TOUCH_LG
		else:
			b.custom_minimum_size.y = UiKit.TOUCH
		picks.append(b)
	if picks.size() > 1:
		_plan_body.add_child(UiKit.row(picks, UiKit.SP_2))


# 못 짓는 까닭과 바로 고치는 단추를 한 띠에 묶는다(UX-04)
func _quote_error_strip(q: Dictionary) -> PanelContainer:
	var code: String = String(q.get("code", ""))
	var why: String = Msg.text(code, q.get("args", []))
	var modes: Array[String] = _available_line_modes()
	var alt: String = ""
	for cand: String in ["road", "truck", "air", "sea"]:
		if cand != line_mode and modes.has(cand):
			alt = cand
			break
	match code:
		"ERR_NO_SITE":
			var msg: String = "%s %s" % [why, _t("가까운 빈 땅을 고르거나 다른 수단으로 바꿔 보세요.", "Tap nearby open land or switch mode.")]
			if alt != "":
				return UiKit.alert_strip(msg, UiKit.BAD, _t("%s로 바꾸기", "Try %s") % tr("UI_PICK_" + alt.to_upper()), func() -> void: line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(msg, UiKit.BAD, _t("다시 고르기", "Pick again"), func() -> void: plan_cancelled.emit(), "Primary")
		"ERR_NO_CORRIDOR", "ERR_PATH_BLOCKED", "ERR_BRIDGE_LONG", "ERR_MANUAL_BLOCKED":
			var msg: String = "%s %s" % [why, _t("중간 땅을 눌러 돌아가거나 다른 수단을 써 보세요.", "Tap land in between to route around, or switch mode.")]
			if alt != "":
				return UiKit.alert_strip(msg, UiKit.BAD, _t("%s로 바꾸기", "Try %s") % tr("UI_PICK_" + alt.to_upper()), func() -> void: line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(msg, UiKit.BAD, _t("다시 고르기", "Pick again"), func() -> void: plan_cancelled.emit(), "Primary")
		"ERR_SAME_PLACE":
			return UiKit.alert_strip("%s %s" % [why, _t("도착지를 다른 도시나 공장으로 고르세요.", "Pick a different destination.")], UiKit.BAD, _t("다시 고르기", "Pick again"), func() -> void: plan_cancelled.emit(), "Primary")
		"ERR_BANNED", "ERR_NO_VEHICLE":
			if alt != "":
				return UiKit.alert_strip(why, UiKit.BAD, _t("%s로 바꾸기", "Try %s") % tr("UI_PICK_" + alt.to_upper()), func() -> void: line_mode_picked.emit(alt), "Primary")
			return UiKit.alert_strip(why, UiKit.BAD, tr("UI_CANCEL"), func() -> void: plan_cancelled.emit(), "Primary")
	return UiKit.alert_strip(why, UiKit.BAD, _t("다시 고르기", "Pick again"), func() -> void: plan_cancelled.emit(), "Primary")


# 자금 부족 시 부족 금액과 그 자리에서 바로 고치는 단추를 만든다(UX-04)
func _cash_short_strip(q: Dictionary, short: int) -> PanelContainer:
	var msg: String = _t("자금이 %s 모자랍니다.", "Short by %s.") % Msg.money(short)
	var n: int = int(q.get("count", 1))
	if n > 1:
		return UiKit.alert_strip(msg + " " + _t("차량 수를 줄이면 바로 지을 수 있습니다.", "Lower vehicle count to afford it."), UiKit.BAD, _t("1대로 줄이기", "Use 1"), func() -> void: _plan_set("count", 1), "Primary")
	if bool(q.get("double", false)):
		return UiKit.alert_strip(msg + " " + _t("단선으로 낮추면 건설비가 크게 줄어듭니다.", "Single track cuts build cost."), UiKit.BAD, _t("단선으로", "Single track"), func() -> void: _plan_set("double", false), "Primary")
	var me: Dictionary = engine.get_player()
	var spare: int = FinanceSystem.loan_limit(engine, me) - int(me["loan"])
	if spare >= 100000:
		return UiKit.alert_strip(msg + " " + _t("대출로 자금을 보태 바로 지을 수 있습니다.", "Borrow cash to build now."), UiKit.BAD, tr("UI_BORROW"), func() -> void:
			if command({"type": "TAKE_LOAN", "amount": 100000})["ok"]:
				plan_changed.emit(plan_opts), "Primary")
	if line_mode != "road" and _available_line_modes().has("road"):
		return UiKit.alert_strip(msg + " " + _t("도로 노선이 철도보다 훨씬 적게 듭니다.", "Road lines cost much less."), UiKit.BAD, _t("버스로 바꾸기", "Try bus"), func() -> void: line_mode_picked.emit("road"), "Primary")
	return UiKit.alert_strip(msg + " " + _t("자금 창에서 대출이나 채권을 확인하세요.", "Check Funding for loans or bonds."), UiKit.BAD, tr("UI_C_MONEY"), func() -> void:
		plan_cancelled.emit()
		co_page = "money"
		toggle_panel("company"), "Primary")


func show_line_quote(q: Dictionary, title: String) -> void:
	_plan_deep = true
	UiKit.clear(_plan_body)
	var close_btn: Button = UiKit.button("", func() -> void: plan_cancelled.emit(), "Ghost", "close")
	_plan_body.add_child(UiKit.row([_step_strip(3), close_btn], UiKit.SP_2))
	var head: Label = UiKit.label(title, "Subhead", true)
	if not q["valid"]:
		_plan_body.add_child(head)
		_plan_body.add_child(_quote_error_strip(q))
		_add_mode_row()
		_open_plan()
		return
	var net_val: int = int(q["net"])
	var net_str: String = ("+" if net_val > 0 else "") + Msg.money(net_val)
	var pay: String = tr("UI_PAYBACK") % roundi(q["payback"]) if float(q["payback"]) > 0.0 else tr("UI_NO_PAYBACK")
	var facts: Label = UiKit.label("%s  ·  %s" % [tr("UI_EST") % net_str, pay + _way_facts(q)], "Strong", true)
	facts.add_theme_color_override("font_color", UiKit.BAD if net_val <= 0 else (UiKit.GOLD if float(q["payback"]) > 60.0 else UiKit.GOOD))
	_plan_body.add_child(UiKit.col([head, facts], UiKit.SP_1))
	var cash: int = int(engine.get_player()["cash"])
	var total_cost: int = int(q["total_cost"])
	var short: int = maxi(0, total_cost - cash)
	if short > 0:
		_plan_body.add_child(_cash_short_strip(q, short))
	elif net_val <= 0:
		_plan_body.add_child(UiKit.alert_strip(_t("적자가 예상됩니다. 차량 수를 줄이거나 다른 수단을 비교해 보세요.", "Projected loss. Try fewer vehicles or another mode."), UiKit.GOLD))
	_add_mode_row()
	var spec: String = q["spec_id"]
	var n: int = int(q["count"])
	var has_more: bool = q["mode"] in ["rail", "road", "hyperloop"]
	var ok: Button = UiKit.button(tr("UI_BUILD_FOR") % Msg.money(total_cost), func() -> void: plan_confirmed.emit(), "Primary" if short == 0 else "", "", true)
	ok.custom_minimum_size.x = 128
	ok.disabled = short > 0
	var spec_name: String = Names.vehicle_spec(spec) + (" (%d%s)" % [int(q["cars"]), tr("UI_CARS_SHORT")] if int(GameData.get_vehicle_spec(spec).get("cars_max", 1)) > 1 else "")
	var veh_btn: Button = UiKit.button(spec_name, func() -> void: open_garage({"mode": q["mode"], "spec_id": spec, "cars": int(q["cars"])}), "", MODE_ICONS["truck" if line_mode == "truck" else q["mode"]], true)
	var minus_btn: Button = UiKit.button("", func() -> void: _plan_set("count", maxi(1, n - 1)), "", "minus")
	minus_btn.disabled = n <= 1
	var plus_btn: Button = UiKit.button("", func() -> void: _plan_set("count", mini(8, n + 1)), "", "plus")
	plus_btn.disabled = n >= 8
	var count_lbl: Label = UiKit.label(_t("%d대", "×%d") % n, "Strong")
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_lbl.custom_minimum_size.x = 36
	var more_btn: Button = UiKit.button(_t("세부 닫기", "Less") if _plan_more else _t("세부", "More"), func() -> void:
		_plan_more = not _plan_more
		show_line_quote(q, title), "On" if _plan_more else "", "wrench")
	var compact_bar: bool = _portrait or _plan_max_width() < 560.0
	if compact_bar:
		_plan_body.add_child(UiKit.row([veh_btn, minus_btn, count_lbl, plus_btn], UiKit.SP_2))
		var act_row: Array = [more_btn, ok] if has_more else [ok]
		_plan_body.add_child(UiKit.row(act_row, UiKit.SP_2))
	else:
		var bar_items: Array = [veh_btn, minus_btn, count_lbl, plus_btn]
		if has_more:
			bar_items.append(more_btn)
		bar_items.append(ok)
		_plan_body.add_child(UiKit.row(bar_items, UiKit.SP_2))
	# 세부 설정(복선·곧게·고속·승강장·교행지)은 필요할 때만 펼쳐 지도를 넓게 지킨다(UX-04, UX-21)
	if has_more and _plan_more:
		var detail_rows: Array = []
		var toggles: Array = []
		if q["mode"] == "rail":
			toggles.append(UiKit.button("%s · %s" % [tr("UI_DOUBLE"), _t("기다림 줄임", "No wait")], func() -> void: _plan_set("double", not plan_opts["double"]), "On" if q["double"] else "", "", true))
		if GameData.FAST_ERA.has(q["mode"]) and int(engine.state["era"]) >= int(GameData.FAST_ERA[q["mode"]]) and Lands.world(engine) != "space":
			toggles.append(UiKit.button(tr("UI_FAST_" + String(q["mode"]).to_upper()), func() -> void: _plan_set("fast", not plan_opts["fast"]), "On" if q["fast"] else "", "", true))
		toggles.append(UiKit.button("%s · %s" % [tr("UI_WAY_DIRECT"), _t("최단 경로", "Direct")], func() -> void: _plan_set("way", "balanced" if plan_opts["way"] == "direct" else "direct"), "On" if plan_opts["way"] == "direct" else "", "", true))
		detail_rows.append(UiKit.row(toggles, UiKit.SP_2))
		if q["mode"] in ["rail", "hyperloop"]:
			var steps: Array = [_stepper(tr("UI_N_PLATFORM") % int(q["platforms"]), int(q["platforms"]) > Balance.PLATFORMS_START, int(q["platforms"]) < Balance.PLATFORMS_MAX, func(by: int) -> void: _plan_set("platforms", int(q["platforms"]) + by))]
			if q["mode"] == "rail" and not bool(q["double"]):
				steps.append(_stepper("%s (%s)" % [tr("UI_N_LOOP") % int(q["loops"]), _t("비켜가기", "Pass")], int(q["loops"]) > 0, int(q["loops"]) < 6, func(by: int) -> void: _plan_set("loops", int(q["loops"]) + by)))
			detail_rows.append(UiKit.col(steps, UiKit.SP_2) if _portrait else UiKit.row(steps, UiKit.SP_3))
		_plan_body.add_child(UiKit.card(detail_rows))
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
	_plan_deep = true
	UiKit.clear(_plan_body)
	var cost: int = int(q.get("total_cost", 0))
	var cash: int = int(engine.get_player()["cash"])
	var short: int = maxi(0, cost - cash)
	_plan_body.add_child(UiKit.row([UiKit.label(title, "Subhead", true), UiKit.button("", func() -> void: plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	if not q["valid"]:
		_plan_body.add_child(UiKit.alert_strip(Msg.text(q["code"], q["args"]), UiKit.BAD, _t("다시 고르기", "Pick again"), func() -> void: plan_cancelled.emit(), "Primary"))
		_open_plan()
		return
	var info: String = tr("UI_TRACK_INFO") % [(q["tiles"] as Array).size(), (q["bridges"] as Array).size(), (q["tunnels"] as Array).size(), float(q["max_grade"]) * 2.0]
	_plan_body.add_child(UiKit.label(info, "Dim", true))
	if short > 0:
		var me: Dictionary = engine.get_player()
		if FinanceSystem.loan_limit(engine, me) - int(me["loan"]) >= 100000:
			_plan_body.add_child(UiKit.alert_strip(_t("자금이 %s 모자랍니다.", "Short by %s.") % Msg.money(short), UiKit.BAD, tr("UI_BORROW"), func() -> void:
				if command({"type": "TAKE_LOAN", "amount": 100000})["ok"]:
					plan_changed.emit(plan_opts), "Primary"))
		else:
			_plan_body.add_child(UiKit.alert_strip(_t("자금이 %s 모자랍니다.", "Short by %s.") % Msg.money(short), UiKit.BAD))
	var ok: Button = UiKit.button(tr("UI_BUILD_FOR") % Msg.money(cost), func() -> void: plan_confirmed.emit(), "Primary" if short == 0 else "", "", true)
	ok.disabled = short > 0
	_plan_body.add_child(UiKit.row([UiKit.button(tr("UI_CANCEL"), func() -> void: plan_cancelled.emit()), ok], UiKit.SP_2))
	_open_plan()


# 이름과 빼기·더하기(간격 8pt, 단추 44pt, UX-16)
func _stepper(text: String, less: bool, more: bool, act: Callable) -> HBoxContainer:
	var l: Label = UiKit.label(text, "Strong", true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var a: Button = UiKit.button("", act.bind(-1), "", "minus")
	var b: Button = UiKit.button("", act.bind(1), "", "plus")
	a.disabled = not less
	b.disabled = not more
	var box: HBoxContainer = UiKit.row([l, a, b], UiKit.SP_2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box


func _plan_set(key: String, value: Variant) -> void:
	plan_opts[key] = value
	plan_changed.emit(plan_opts)


func _open_plan() -> void:
	_plan.visible = true
	_undo_btn.visible = false
	_goal.visible = false
	_map_btn.visible = not _portrait
	_rail_box.visible = not _dockless()
	_plan.reset_size()
	layout()
	_seat_plan.call_deferred()


# 세로 화면에서 노선을 정하는 동안에는 메뉴 막대를 치우고 그 자리에 계획 창을 놓아 지도를 넓힌다
func _dockless() -> bool:
	return _portrait and _plan.visible and _plan_deep


# 계획 창을 아래에 앉힌다. 줄바꿈 글자의 높이는 폭이 정해진 다음에야 맞으므로, 내용의 높이가 바뀔 때마다 다시 앉힌다.
func _seat_plan() -> void:
	if not _plan.visible:
		return
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	_plan.size = Vector2(_plan_max_width(), 0.0)
	var bottom_pad: float = (_dock + float(UiKit.SP_2)) if (_portrait and not _dockless()) else 0.0
	_plan.position.y = maxf(m.y + 56.0, s.y - m.w - _plan.size.y - bottom_pad)


func hide_plan() -> void:
	_plan.visible = false
	_plan_more = false
	card_again = Callable()
	_plan_deep = false
	_rail_box.visible = not title.visible and not _drive.visible
	_map_btn.visible = true
	plan_opts = {"double": false, "fast": false, "spec_id": "", "count": 0, "cars": 0, "way": "balanced", "platforms": 0, "loops": -1}
	refresh()


# 지도에서 고른 것의 정보와 바로 할 수 있는 일
# 자세한 정보 카드. 길면 카드 안에서 위아래로 끌어 본다. again은 1초마다 새 값으로 다시 그릴 때 부른다
var card_again: Callable = Callable()
var _card_scroll: TouchScroll
var _card_wait: float = 0.0

func show_card(title: String, sub: String, items: Array, actions: Array, again: Callable = Callable()) -> void:
	var keep_at: int = _card_scroll.scroll_vertical if is_instance_valid(_card_scroll) and card_again.is_valid() and _card_title == title else 0
	_plan_deep = false
	UiKit.clear(_plan_body)
	_card_title = title
	card_again = again
	_plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Title"), UiKit.label(sub, "Dim", true)], UiKit.SP_1), UiKit.button("", func() -> void: plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	var body: VBoxContainer = UiKit.col(items, UiKit.SP_2)
	_card_scroll = TouchScroll.new()
	_card_scroll.live = func() -> bool: return _plan.visible and not _modal.visible
	_card_scroll.add_child(body)
	_plan_body.add_child(_card_scroll)
	var tall: float = get_viewport().get_visible_rect().size.y
	var fit := func() -> void:
		if is_instance_valid(_card_scroll) and is_instance_valid(body):
			_card_scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, tall * (0.34 if _portrait else 0.46))
	body.minimum_size_changed.connect(fit)
	fit.call()
	if not actions.is_empty():
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", UiKit.SP_2)
		line.add_theme_constant_override("v_separation", UiKit.SP_2)
		for a: Control in actions:
			line.add_child(a)
		_plan_body.add_child(line)
	_open_plan()
	if keep_at > 0:
		_card_scroll.set_deferred("scroll_vertical", keep_at)

var _card_title: String = ""


# 카드가 떠 있는 동안 값을 새로 쓴다. 손이 닿아 있으면 기다린다
func _renew_card() -> void:
	_card_wait += 1.0
	if _card_wait < 4.0 or not _plan.visible or not card_again.is_valid():
		return
	_card_wait = 0.0
	if is_instance_valid(_card_scroll) and _card_scroll.is_inside_tree() and not _card_scroll.held() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		card_again.call()


func show_info(title: String, body: String, actions: Array) -> void:
	card_again = Callable()
	_plan_deep = false
	UiKit.clear(_plan_body)
	_plan_body.add_child(UiKit.row([UiKit.col([UiKit.label(title, "Title"), UiKit.label(body, "Dim", true)], UiKit.SP_1), UiKit.button("", func() -> void: plan_cancelled.emit(), "Ghost", "close")], UiKit.SP_2))
	if not actions.is_empty():
		_plan_body.add_child(UiKit.row(actions, UiKit.SP_2))
	_open_plan()


# ===== 알림과 창 =====
func toast(text: String, cat: String = "info") -> void:
	var who: String = cat.trim_prefix("rival:") if cat.begins_with("rival:") else ""
	UiKit.clear(_toast_face)
	_toast_face.visible = who != ""
	if who != "":
		var face: Portrait = Portrait.make(who, 52.0)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_toast_face.add_child(face)
		text = "%s\n%s" % [Cast.t(Cast.PEOPLE[who]["name"]), text]
	_toast_text.text = UiKit.keep(text)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if who != "" else HORIZONTAL_ALIGNMENT_CENTER
	_toast_text.add_theme_color_override("font_color", UiKit.BAD if cat == "alert" else (UiKit.GOLD if cat == "goal" else UiKit.TEXT))
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_calm = cat != "alert"
	_toast_left = 6.5 if who != "" else (4.5 if cat in ["alert", "goal"] else 2.6)
	_place_toast()


func _close_modal() -> void:
	_modal.visible = false
	_modal_is_dilemma = false
	_modal_dilemma_sig = ""
	_sync_story_exclusion()


func _fit_modal_scroll() -> void:
	if _modal == null or not _modal.visible or _modal_scroll == null or _modal_box == null:
		return
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	var max_h: float = maxf(160.0, s.y - m.y - m.w - 48.0)
	_modal_scroll.custom_minimum_size.y = minf(_modal_box.get_combined_minimum_size().y, max_h)


func _open_modal(head: String, body: String, buttons: Array, width: float = 340.0) -> void:
	_modal_is_dilemma = false
	_modal_dilemma_sig = ""
	UiKit.clear(_modal_box)
	var s: Vector2 = get_viewport().get_visible_rect().size
	var m: Vector4 = _margins()
	_modal_panel.custom_minimum_size.x = minf(width, maxf(260.0, s.x - m.x - m.z - 24.0))
	_modal_panel.size = Vector2.ZERO
	_modal_box.add_child(UiKit.label(head, "Title", true))
	if body != "":
		_modal_box.add_child(UiKit.label(body, "", true))
	for b: Control in buttons:
		_modal_box.add_child(b)
	_modal.visible = true
	_modal_scroll.scroll_vertical = 0
	_sync_story_exclusion()
	_fit_modal_scroll.call_deferred()


func ask(title: String, body: String, cmd: Dictionary, look: String = "Danger") -> void:
	var confirm_btn: Button = UiKit.button(title, func() -> void:
		_close_modal()
		command(cmd), look, "", true)
	var cancel_btn: Button = UiKit.button(tr("UI_CANCEL"), _close_modal, "", "", true)
	# 되돌릴 수 없는 위험 행동은 취소와 12pt 이상 떨어뜨린다(BLUEPRINT 3.1)
	_open_modal(title, body, [UiKit.col([confirm_btn, cancel_btn], UiKit.SP_3)])


# 고를 것마다 [글, 할 일, 모양]
func choose(title: String, body: String, picks: Array) -> void:
	_open_modal(title, body, picks.map(func(p: Array) -> Button: return UiKit.button(p[0], func() -> void:
		_close_modal()
		(p[1] as Callable).call(), p[2])))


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
	var todo: Array = states.filter(func(g: Dictionary) -> bool: return not g["done"])
	if not todo.is_empty():
		_goal_ring.show_part(float(todo[0]["now"]) / maxf(1.0, float(todo[0]["target"])))
		_chip("%s  %d/%d" % [goal_text(todo[0]["kind"], int(todo[0]["target"]), todo[0]["arg"]), states.size() - todo.size() + 1, states.size()])
	UiKit.clear(_goal_list)
	if small:
		states = states.filter(func(g: Dictionary) -> bool: return not g["done"]).slice(0, 1)
	for g: Dictionary in states:
		var l: Label = UiKit.label(("✓  " if g["done"] else "") + goal_text(g["kind"], int(g["target"]), g["arg"]), "Strong", true)
		l.add_theme_color_override("font_color", UiKit.GOOD if g["done"] else UiKit.TEXT)
		if g["done"]:
			_goal_list.add_child(l)
		else:
			# 누르면 어디에서 어디로 이으면 되는지 보여 준다(44pt 터치 대상 보장, UX-16)
			l.free()
			var ask: Button = UiKit.button(goal_text(g["kind"], int(g["target"]), g["arg"]) + "  ›", func() -> void:
				_goal_open = false
				_goal_sig = ""
				refresh()
				layout()
				goal_asked.emit(g["kind"], g["arg"]), "Ghost")
			ask.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ask.custom_minimum_size.y = UiKit.TOUCH
			ask.add_theme_color_override("font_color", UiKit.TEXT)
			_goal_list.add_child(ask)
		if not g["done"]:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = UiKit.SP_1
			bar.max_value = float(g["target"])
			bar.value = float(g["now"])
			_goal_list.add_child(bar)
	var left: int = int(m["gold"]) - months if medal == "gold" else (int(m["silver"]) - months if medal == "silver" else 0)
	var t: Label = UiKit.label(tr("UI_MEDAL_" + medal.to_upper()) + ("  ·  " + tr("UI_MONTHS") % left if left > 0 else ""), "Dim")
	t.add_theme_color_override("font_color", TitleScreen.MEDALS[medal])
	if small:
		t.free()
	else:
		_goal_list.add_child(t)
	_fit_goal.call_deferred()


# 줄바꿈 글자의 높이는 폭이 정해진 다음에야 맞다
func _fit_goal() -> void:
	await get_tree().process_frame
	_goal.size = Vector2(264.0 if _goal_open else 0.0, 0.0)


# 임무를 마쳤을 때
func show_result(info: Dictionary, gain: Dictionary) -> void:
	var m: Dictionary = Campaign.find(info["id"])
	var dot := MedalDot.new()
	dot.tone = TitleScreen.MEDALS[info["medal"]]
	dot.won = true
	var name_l: Label = UiKit.label(tr("UI_MEDAL_" + String(info["medal"]).to_upper()), "Title")
	name_l.add_theme_color_override("font_color", dot.tone)
	var book: Array = SideStories.MISSIONS if m.has("part") else Campaign.MISSIONS
	var i: int = book.find(m)
	var buttons: Array = [UiKit.row([dot, name_l], UiKit.SP_3), UiKit.stat(tr("UI_TOOK"), tr("UI_MONTH_COUNT") % int(info["months"])), UiKit.stat(tr("UI_XP"), "+%d" % int(gain["xp"]), UiKit.GOLD)]
	if int(gain["level_up"]) > 0:
		buttons.append(UiKit.stat(tr("UI_LEVEL_UP"), "Lv.%d  %s" % [Career.level(), Career.rank()], UiKit.GOLD))
	var trial: int = Trials.number(info["id"])
	if trial > 0:
		buttons.append(UiKit.button(tr("UI_MORE_TRIALS"), func() -> void:
			_close_modal()
			open_title("trials"), "Primary"))
	elif i + 1 < book.size() and (not m.has("part") or int(m["part"]) < 4):
		var nx: Dictionary = book[i + 1]
		if Carry.can(engine, nx):
			buttons.append(UiKit.button("%s: %s" % [tr("UI_CARRY"), Cast.t(nx["title"])], func() -> void:
				_close_modal()
				title.carry_requested.emit(nx["id"]), "Primary", "play"))
			buttons.append(UiKit.label(tr("UI_CARRY_B"), "Dim", true))
		buttons.append(UiKit.button("%s: %s" % [tr("UI_NEXT_MISSION"), Cast.t(nx["title"])], func() -> void:
			_close_modal()
			title.picked = nx["id"]
			title.chapter = int(nx["chapter"])
			open_title("campaign"), "" if Carry.can(engine, nx) else "Primary"))
	buttons.append(UiKit.button(tr("UI_KEEP_PLAYING"), _close_modal))
	_open_modal(Cast.t(m["title"]), "", buttons, 380.0)


func open_title(page: String = "") -> void:
	close_panel()
	if _plan.visible:
		plan_cancelled.emit()
	title.open(not engine.state.is_empty() and (engine.state["game_over"] as Dictionary).is_empty(), page)
	_sync_story_exclusion()
	title_opened.emit()
	refresh()


# 시작 화면이 떠 있는 동안 조작 단추를 감춘다
func show_play_ui(on: bool) -> void:
	for c: Control in [_top, _rail_box, _goal, _map_btn, _undo_btn, _paper_btn, labels]:
		c.visible = on
	if on:
		layout.call_deferred()   # 숨은 동안에는 크기가 새로 재어지지 않는다
	else:
		_map_card.visible = false
		_toast.visible = false
	_sync_story_exclusion()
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
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var items: Array = [_photo_and_specs(spec["id"], cars), UiKit.row([UiKit.button("‹", func() -> void: go.call(-1)), count, UiKit.button("›", func() -> void: go.call(1))], UiKit.SP_2)]
	if int(spec["cars_max"]) > int(spec["cars_min"]):
		var n: Label = UiKit.label(tr("UI_CARS") % cars, "Strong")
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var less_btn: Button = UiKit.button("", func() -> void: open_garage(pick.merged({"spec_id": spec["id"], "cars": maxi(int(spec["cars_min"]), cars - 1)}, true)), "", "minus")
		less_btn.disabled = cars <= int(spec["cars_min"])
		var more_btn: Button = UiKit.button("", func() -> void: open_garage(pick.merged({"spec_id": spec["id"], "cars": mini(int(spec["cars_max"]), cars + 1)}, true)), "", "plus")
		more_btn.disabled = cars >= int(spec["cars_max"])
		items.append(UiKit.row([less_btn, n, more_btn], UiKit.SP_2))
	# 이미 다니는 노선이면 교체와 추가의 으뜸 위계를 분리해 한 화면에 으뜸 단추 1개만 둔다(UX-08)
	var cash: int = int(engine.get_player()["cash"])
	var buy_cost: int = int(GameData.consist(spec, cars)["cost"])
	var has_swap: bool = false
	if pick.has("route_id"):
		var swap: Dictionary = Renew.quote(engine, pick["route_id"], spec["id"], cars)
		if int(swap["n"]) > 0:
			has_swap = true
			var swap_cost: int = int(swap["cost"])
			if swap_cost > cash:
				items.append(UiKit.alert_strip(_t("교체 자금이 %s 모자랍니다.", "Short by %s to swap all.") % Msg.money(swap_cost - cash), UiKit.BAD))
			var says: String = tr("UI_RENEW_ALL") % [int(swap["n"]), Msg.money(maxi(0, swap_cost))] if swap_cost >= 0 else tr("UI_RENEW_BACK") % [int(swap["n"]), Msg.money(-swap_cost)]
			items.append(UiKit.button(says, func() -> void:
				_close_modal()
				command({"type": "LINE_RENEW", "route_id": pick["route_id"], "spec_id": spec["id"], "cars": cars}), "Primary", "undo", true))
			items.append(UiKit.label(tr("UI_RENEW_NOTE"), "Dim", true))
		elif buy_cost > cash:
			items.append(UiKit.alert_strip(_t("구입 자금이 %s 모자랍니다.", "Short by %s to buy.") % Msg.money(buy_cost - cash), UiKit.BAD))
	var label_txt: String = tr("UI_BUY_MORE") % Msg.money(buy_cost) if pick.has("route_id") else tr("UI_CHOOSE")
	var buy_look: String = "" if has_swap else "Primary"
	items.append(UiKit.row([UiKit.button(label_txt, func() -> void:
		_close_modal()
		if pick.has("route_id"):
			command({"type": "BUY_VEHICLE", "route_id": pick["route_id"], "spec_id": spec["id"], "cars": cars})
		else:
			plan_opts["spec_id"] = spec["id"]
			plan_opts["cars"] = cars
			plan_changed.emit(plan_opts), buy_look, "", true), UiKit.button(tr("UI_CANCEL"), _close_modal)], UiKit.SP_2))
	_open_modal(Names.vehicle_spec(spec["id"]), "", items, 620.0)


# 수집첩에서 여는 사진과 제원
func show_spec(spec_id: String) -> void:
	_open_modal(Names.vehicle_spec(spec_id), "", [_photo_and_specs(spec_id, 0), UiKit.button(tr("UI_CLOSE"), _close_modal)], 620.0)


# 달리는 차량을 눌렀을 때(2줄 배치·단일 으뜸 단추·매각 확인 창 적용, UX-01)
func show_vehicle(v: Dictionary) -> void:
	guide_seen["card"] = true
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
		var prof: int = int(v["total_profit"])
		extra.append(UiKit.stat(tr("UI_V_PROFIT"), ("+" if prof > 0 else "") + Msg.money(prof), UiKit.signed_tone(float(prof))))
	var vtitle: String = "%s %d" % [Names.vehicle_spec(v["spec_id"]), int(v["num"])]
	# 1줄: 함께 타기(으뜸) + 직접 운전(강조 보조, UX-01)
	var main_row: Array = [UiKit.button(tr("UI_RIDE"), func() -> void:
		_close_modal()
		close_panel()
		ride_requested.emit(v["id"]), "Primary", "play", true)]
	if mine and v["mode"] in ["rail", "hyperloop"]:
		main_row.append(UiKit.button(tr("UI_DRIVE"), func() -> void:
			_close_modal()
			start_drive(v["route_id"]), "On", "drive", true))
	var rescue: Array = []
	if mine and v["state"] != "loading" and v["mode"] in ["rail", "hyperloop", "road"]:
		for k: Array in [["UI_TRAIN_BACK", "TRAIN_BACK", "back"], ["UI_TRAIN_HOME", "TRAIN_HOME", "station"]]:
			rescue.append(UiKit.button(tr(k[0]), func() -> void:
				_close_modal()
				command({"type": k[1], "vehicle_id": v["id"]}), "", k[2], true))
	# 2줄: 매각(확인 창 경유) + 닫기 — 4개 단추가 한 줄에 몰려 잘리지 않게 분리
	var foot_row: Array = []
	if mine:
		var resale: String = Msg.money(OpsSystem.resale_value(engine, v))
		var sell_label: String = tr("UI_SELL_ONE") % resale
		foot_row.append(UiKit.button(sell_label, func() -> void:
			ask(sell_label, _t("%s 차량을 팔아 %s를 돌려받습니다. 되돌릴 수 없습니다.", "Sell %s for %s. This cannot be undone.") % [vtitle, resale], {"type": "SELL_VEHICLE", "vehicle_id": v["id"]}, "Danger"), "", "", true))
	foot_row.append(UiKit.button(tr("UI_CLOSE"), _close_modal, "Ghost", "", not mine))
	var body_items: Array = [_photo_and_specs(v["spec_id"], int(v.get("cars", 0)), extra)]
	if not rescue.is_empty():
		body_items.append(UiKit.row(rescue, UiKit.SP_2))
	body_items.append(UiKit.row(main_row, UiKit.SP_2))
	body_items.append(UiKit.rule())
	body_items.append(UiKit.row(foot_row, UiKit.SP_2))
	_open_modal(vtitle, RouteSystem.display_name(engine, route) if not route.is_empty() else "", body_items, 620.0)


func ask_new_game() -> void:
	_open_modal(tr("UI_START"), tr("UI_START_B"), [UiKit.button(tr("UI_START"), func() -> void:
		_close_modal()
		close_panel()
		new_game_requested.emit(new_game_cfg.duplicate()), "Primary"), UiKit.button(tr("UI_CANCEL"), _close_modal)])


func open_paper(at: int = 0) -> void:
	paper.open(engine, at)
	_paper_btn.visible = false
	_sync_story_exclusion()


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
				_close_modal()))
	_open_modal(tr("DIL_%s_T" % d["id"]), tr("DIL_%s_B" % d["id"]), buttons)
	if d.has("persona"):
		var who: String = RivalSystem.PERSONA[d["persona"]]["who"]
		var person: Dictionary = Cast.PEOPLE[who]
		var face: Portrait = Portrait.make(who, 72.0)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var card: HBoxContainer = UiKit.row([face, UiKit.col([UiKit.label(Cast.t(person["name"]), "Strong"), UiKit.label(Cast.t(person["role"]), "Dim")], UiKit.SP_1)], UiKit.SP_3)
		_modal_box.add_child(card)
		_modal_box.move_child(card, 1)
	_modal_is_dilemma = true
	_modal_dilemma_sig = var_to_str(d)


func show_game_over() -> void:
	var info: Dictionary = engine.state["game_over"]
	_open_modal(tr("UI_OVER"), tr("UI_OVER_B") % [int(info["year"]), int(info["delivered"])], [
		UiKit.button(tr("UI_START"), func() -> void:
			_close_modal()
			new_game_requested.emit(new_game_cfg.duplicate()), "Primary"),
		UiKit.button(tr("UI_LOAD"), func() -> void:
			_close_modal()
			load_requested.emit())])


func is_driving() -> bool:
	return _drive.visible


func set_driving(on: bool, riding: bool = false) -> void:
	_drive.visible = on
	_drive.set_riding(on and riding)
	for c: Control in [_top, _rail_box, _goal, _map_btn, _undo_btn, _paper_btn, labels]:
		c.visible = not on
	if on:
		close_panel()
		_map_card.visible = false
		_plan.visible = false
		_drive.reset()
	refresh()


func set_ride_view(id: String) -> void:
	_drive.set_view_name(tr("UI_VIEW_" + id))
	layout()


func update_drive(info: Dictionary) -> void:
	_drive.update(info)
