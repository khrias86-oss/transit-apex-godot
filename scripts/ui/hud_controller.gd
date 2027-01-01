class_name HudController
extends CanvasLayer

# 게임 화면의 뼈대: 상태·시그널·갱신·배타 정책.
# 생성·배치는 HudLayout, 계획 막대는 PlanBar, 모달은 HudModals, 임무·길잡이는 GoalHud로 분리해 800줄 이하를 지킨다(UX-38).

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
var _plan_deep: bool = false        # 노선이나 선로를 정하는 중. 정보 카드는 아니다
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
var _dock: float = 56.0             # 아래 메뉴 막대의 높이(글자 크기에 따라 달라진다)
var _keep_at: int = 0
var card_again: Callable = Callable()
var _card_scroll: TouchScroll
var _card_wait: float = 0.0
var _card_title: String = ""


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
	HudLayout.build_top(self)
	HudLayout.build_goal_and_map(self)
	HudLayout.build_rail(self)
	HudLayout.build_panel(self)
	HudLayout.build_overlays(self)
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


# ===== 배치·조작 위임 (HudLayout) =====
func _open_quick_menu() -> void:
	HudModals.open_quick_menu(self)


# 좁은 폭에서는 멈춤과 지금 빠르기만 둔다. 빠르기를 누르면 다음 빠르기로 넘어간다
func _speed_tap(k: int) -> void:
	var now: int = int(engine.state["speed"])
	if k == 0:
		speed_selected.emit(_last_speed if now == 0 else 0)
	elif HudLayout.top_budget(self) < 520.0 and now == k:
		speed_selected.emit({1: 2, 2: 4, 4: 1}[k])
	else:
		speed_selected.emit(k)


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


func _margins() -> Vector4:
	return HudLayout.margins(self)


func _plan_max_width() -> float:
	return HudLayout.plan_max_width(self)


func layout() -> void:
	HudLayout.apply(self)


func _place_toast() -> void:
	HudLayout.place_toast(self)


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
	_net.text = "%s%s%s" % [net_sign, Msg.money(net), tr("UI_PER_MO_SHORT")]
	_net.add_theme_color_override("font_color", UiKit.signed_tone(float(net)))
	_date.text = "%d.%d.%d" % [st["year"], st["month"], st["day"]]
	_mood.text = "%s · %s" % [tr("UI_ECO_" + String(st["economy_phase"]).to_upper()), tr("UI_WX_" + String(st["weather"]).to_upper())]
	var spd: int = int(st["speed"])
	if spd > 0:
		_last_speed = spd
	HudLayout.sync_top_density(self)
	(_speed_btns[0] as Button).icon = UiKit.icon("play" if spd == 0 else "pause")
	var dilemma: Dictionary = st["active_dilemma"]
	var waiting: bool = not dilemma.is_empty()
	if _modal_is_dilemma and (not waiting or _modal_dilemma_sig != var_to_str(dilemma)):
		_modal_is_dilemma = false
		_modal_dilemma_sig = ""
		_modal.visible = false
	if waiting and not _modal.visible and not title.visible and not story.visible and not paper.visible and not _drive.visible and not _plan.visible:
		show_dilemma()
	var clear_side: bool = not (_portrait and _panel.visible)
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
	GoalHud.guide_step(self, delta)


# 대화창은 시작 화면·신문·모달·열린 패널·계획 막대와 겹치지 않게 숨겼다가 닫히면 이어 보여 준다(UX-03)
func _sync_story_exclusion() -> void:
	if story == null:
		return
	var blocked: bool = (title != null and title.visible) or (paper != null and paper.visible) or (_modal != null and _modal.visible) or (_panel != null and _panel.visible) or (_plan != null and _plan.visible)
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
	# 시작 화면이 열려 있으면 토스트를 모두 보류해 상단 탭 침범을 막는다(UX-03)
	if _toast_left > 0.0 and ((title != null and title.visible) or (_toast_calm and (_modal.visible or story.visible or paper.visible))):
		_toast.visible = false
	elif _toast_left > 0.0:
		_toast_left -= delta
		_toast.modulate.a = clampf(_toast_left * 3.0, 0.0, 1.0)
		_toast.visible = _toast_left > 0.0
		if _toast.visible:
			_place_toast()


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
	_sync_story_exclusion()
	refresh()
	layout()
	refresh_panel()


func close_panel() -> void:
	open_tab = ""
	_sheet = 0.46
	_panel.visible = false
	_sync_story_exclusion()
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


func refresh_panel() -> void:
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
	await get_tree().process_frame
	_panel_scroll.scroll_vertical = _keep_at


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
	HudLayout.rebuild_map_legend(self)
	_drive.restyle()
	_goal_sig = ""
	_coach_step = -1
	refresh()
	layout()


func tips_again() -> void:
	Career.d["seen"] = {}
	Career.save_file()
	toast(tr("UI_S_TIPS_OK"))


func _again() -> void:
	if title.visible:
		title.redraw()
	else:
		refresh_panel()


func cycle_cfg(key: String, options: Array) -> void:
	new_game_cfg[key] = options[(options.find(new_game_cfg[key]) + 1) % options.size()]
	refresh_panel()


# ===== 노선 계획 막대·카드 (PlanBar 위임) =====
func show_hint(text: String) -> void:
	PlanBar.show_hint(self, text)


func show_line_quote(q: Dictionary, title: String) -> void:
	PlanBar.show_line_quote(self, q, title)


func show_track_quote(q: Dictionary, title: String) -> void:
	PlanBar.show_track_quote(self, q, title)


func _plan_set(key: String, value: Variant) -> void:
	plan_opts[key] = value
	plan_changed.emit(plan_opts)


func _open_plan() -> void:
	_plan.visible = true
	_undo_btn.visible = false
	_goal.visible = false
	_map_btn.visible = not _portrait
	_rail_box.visible = not _dockless()
	_sync_story_exclusion()
	_plan.reset_size()
	layout()
	_seat_plan.call_deferred()


func _dockless() -> bool:
	return _portrait and _plan.visible and _plan_deep


func _seat_plan() -> void:
	HudLayout.seat_plan(self)


func hide_plan() -> void:
	_plan.visible = false
	_plan_more = false
	card_again = Callable()
	_plan_deep = false
	_rail_box.visible = not title.visible and not _drive.visible
	_map_btn.visible = true
	plan_opts = {"double": false, "fast": false, "spec_id": "", "count": 0, "cars": 0, "way": "balanced", "platforms": 0, "loops": -1}
	_sync_story_exclusion()
	refresh()


func show_card(title: String, sub: String, items: Array, actions: Array, again: Callable = Callable()) -> void:
	PlanBar.show_card(self, title, sub, items, actions, again)


func _renew_card() -> void:
	_card_wait += 1.0
	if _card_wait < 4.0 or not _plan.visible or not card_again.is_valid():
		return
	_card_wait = 0.0
	if is_instance_valid(_card_scroll) and _card_scroll.is_inside_tree() and not _card_scroll.held() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		card_again.call()


func show_info(title: String, body: String, actions: Array) -> void:
	PlanBar.show_info(self, title, body, actions)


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
	_toast_calm = cat != "alert"
	_toast_left = 6.5 if who != "" else (4.5 if cat in ["alert", "goal"] else 2.6)
	if title != null and title.visible:
		_toast.visible = false
		return
	_toast.visible = true
	_toast.modulate.a = 1.0
	_place_toast()


func _close_modal() -> void:
	_modal.visible = false
	_modal_is_dilemma = false
	_modal_dilemma_sig = ""
	_sync_story_exclusion()


func _fit_modal_scroll() -> void:
	HudLayout.fit_modal_scroll(self)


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
	_open_modal(title, body, [UiKit.col([confirm_btn, cancel_btn], UiKit.SP_3)])


func choose(title: String, body: String, picks: Array) -> void:
	_open_modal(title, body, picks.map(func(p: Array) -> Button: return UiKit.button(p[0], func() -> void:
		_close_modal()
		(p[1] as Callable).call(), p[2])))


# ===== 임무·모달·차량 (GoalHud / HudModals 위임) =====
func goal_text(kind: String, target: int, arg: String = "") -> String:
	return GoalHud.goal_text(kind, target, arg)


func _draw_mission(m: Dictionary) -> void:
	GoalHud.draw_mission(self, m)


func _fit_goal() -> void:
	await get_tree().process_frame
	_goal.size = Vector2(264.0 if _goal_open else 0.0, 0.0)


func show_result(info: Dictionary, gain: Dictionary) -> void:
	HudModals.show_result(self, info, gain)


func open_title(page: String = "") -> void:
	close_panel()
	if _plan.visible:
		plan_cancelled.emit()
	title.open(not engine.state.is_empty() and (engine.state["game_over"] as Dictionary).is_empty(), page)
	_sync_story_exclusion()
	title_opened.emit()
	refresh()


func show_play_ui(on: bool) -> void:
	for c: Control in [_top, _rail_box, _goal, _map_btn, _undo_btn, _paper_btn, labels]:
		c.visible = on
	if on:
		layout.call_deferred()
	else:
		_map_card.visible = false
		_toast.visible = false
	_sync_story_exclusion()
	refresh()


func play_arcade(id: String) -> void:
	HudModals.play_arcade(self, id)


func busy() -> bool:
	return title.visible or story.visible or _modal.visible


func open_garage(pick: Dictionary) -> void:
	HudModals.open_garage(self, pick)


func show_spec(spec_id: String) -> void:
	HudModals.show_spec(self, spec_id)


func show_vehicle(v: Dictionary) -> void:
	HudModals.show_vehicle(self, v)


func ask_new_game() -> void:
	HudModals.ask_new_game(self)


func open_paper(at: int = 0) -> void:
	paper.open(engine, at)
	_paper_btn.visible = false
	_sync_story_exclusion()


func show_dilemma() -> void:
	HudModals.show_dilemma(self)


func show_game_over() -> void:
	HudModals.show_game_over(self)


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
