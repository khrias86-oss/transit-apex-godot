class_name HudController
extends CanvasLayer

# Mobile-First Ergonomic Precision HUD & Smart A->WP->B Corridor Planner
# - Apple HIG >=46px thumb-zone controls for iPhone 17 Pro + seamless Mac mouse/keyboard support
# - Precision Corridor Planner: choose Origin [A], Destination [B] via map tap OR 1-tap Hub Quick-Picker,
#   insert intermediate Waypoints [WP1..N], and switch between Auto / Direct / Flat / Manual tile-by-tile!
# - Multi-Stop Route Builder (2+ stops in custom order) & Dual-Thumb Unobstructed 3D Cab HUD!

signal tool_selected(tool_id: String)
signal build_confirmed()
signal build_cancelled()
signal undo_pressed()
signal speed_selected(spd: int)
signal camera_zoom(delta_dist: float)
signal camera_rotate(delta_yaw: float)
signal camera_tilt()
signal lighting_cycled()
signal pan_build_toggled(is_build_drag: bool)
signal drive_vehicle_requested(vehicle_id: String)
signal driving_throttle_changed(val: float)
signal driving_brake_changed(val: float)
signal driving_horn_pressed()
signal driving_exit_pressed()
signal new_game_requested(cfg: Dictionary)
signal minimap_jump_requested(grid_pos: Vector2)
signal save_requested()
signal load_requested()
signal mute_toggled(is_muted: bool)

# Precision A -> WP -> B Corridor Planner Signals
signal planner_slot_selected(slot: String) # "A" | "WP" | "B"
signal planner_strategy_changed(strategy: String) # "balanced" | "direct" | "flat" | "manual"
signal planner_pop_waypoint()
signal planner_swap_ab()
signal planner_pick_anchor_requested(slot: String, tile_pos: Vector2i, label_name: String)

var engine: TycoonEngine
var active_tool: String = "inspect"
var active_tab: String = ""
var is_build_drag: bool = false
var is_muted: bool = false
var _minimap_expanded: bool = true

# Top HUD & Minimap Nodes
var root_ui: Control
var lbl_cash: Label
var lbl_val: Label
var lbl_date: Label
var lbl_meta: Label
var speed_btns: Dictionary = {}
var btn_light: Button

var minimap_panel: PanelContainer
var minimap: MinimapControl
var btn_minimap_toggle: Button

var tool_chip: PanelContainer
var tool_chip_lbl: Label

var inspector_panel: PanelContainer
var inspector_title: Label
var inspector_body: Label
var inspector_actions: HBoxContainer

var toast_panel: PanelContainer
var toast_label: Label
var _toast_timer: float = 0.0

# Mobile Precision Corridor Planner (A -> WP -> B + Strategy + Hub Quick-Picker)
var planner_panel: PanelContainer
var btn_slot_a: Button
var btn_slot_wp: Button
var btn_slot_b: Button
var btn_pop_wp: Button
var btn_drag_toggle: Button
var strategy_btns: Dictionary = {}
var planner_stats_lbl: Label
var btn_planner_ok: Button
var _planner_active_slot: String = "A"
var _planner_strategy: String = "balanced"

# Quick Hub Picker Overlay (Stations / Cities / Industries -> 1-tap A / WP / B selection!)
var hub_picker_panel: PanelContainer
var hub_picker_title: Label
var hub_picker_list: VBoxContainer
var _hub_picker_slot: String = "A"

# Sliding Bottom Drawer & Dock
var drawer_panel: PanelContainer
var drawer_title: Label
var drawer_scroll: ScrollContainer
var drawer_content: VBoxContainer
var dock_btns: Dictionary = {}

# Dual-Thumb Unobstructed 3D Cab HUD
var drive_overlay: Control
var drv_title: Label
var drv_speed: Label
var drv_meta: Label
var drv_throttle_slider: HSlider
var drv_throttle_val: Label
var drv_brake_slider: HSlider
var drv_brake_val: Label

# Dilemma Modal
var dilemma_modal: PanelContainer
var dilemma_title: Label
var dilemma_body: Label
var dilemma_choices: VBoxContainer

# Multi-Stop Route Wizard State
var _rw_mode: String = "rail"
var _rw_stop_ids: Array[String] = []
var _rw_spec_idx: int = 0

# New Game Config State
var _ng_preset: String = "balanced"
var _ng_era: int = 1
var _ng_ai_count: int = 2
var _ng_ai_diff: String = "balanced"

func _ready() -> void:
	_build_ui()

func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	engine.dilemma_triggered.connect(_show_dilemma)
	engine.news_posted.connect(func(item: Dictionary): show_toast(Msg.text(item["code"], item["args"])))
	if minimap:
		minimap.bind_engine(eng)
	refresh_top_hud()

# ===== Styling Helpers =====
func _glass_box(bg: Color = Color(0.05, 0.08, 0.14, 0.86), border: Color = Color(0.32, 0.52, 0.74, 0.45), radius: int = 13) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

func _btn(text: String, accent: Color = Color(0.10, 0.16, 0.27, 0.94), min_h: int = 44, font_sz: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color("#f8fafc"))
	b.add_theme_stylebox_override("normal", _glass_box(accent, Color(0.55, 0.78, 0.98, 0.36), 10))
	b.add_theme_stylebox_override("hover", _glass_box(accent.lightened(0.14), Color(0.45, 0.85, 1.0, 0.72), 10))
	b.add_theme_stylebox_override("pressed", _glass_box(accent.darkened(0.10), Color(0.22, 0.76, 0.98, 0.90), 10))
	return b

func _build_ui() -> void:
	root_ui = Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ui)

	# 1. Streamlined Dynamic-Island Safe Top Status Bar
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14; top_bar.offset_right = -14; top_bar.offset_top = 10; top_bar.offset_bottom = 60
	top_bar.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.07, 0.13, 0.86), Color(0.25, 0.54, 0.84, 0.48), 14))
	root_ui.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_h)

	lbl_cash = Label.new()
	lbl_cash.add_theme_font_size_override("font_size", 18)
	lbl_cash.add_theme_color_override("font_color", Color("#34d399"))
	top_h.add_child(lbl_cash)

	lbl_val = Label.new()
	lbl_val.add_theme_font_size_override("font_size", 13)
	lbl_val.add_theme_color_override("font_color", Color("#93c5fd"))
	top_h.add_child(lbl_val)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(sp)

	lbl_date = Label.new()
	lbl_date.add_theme_font_size_override("font_size", 14)
	lbl_date.add_theme_color_override("font_color", Color("#f8fafc"))
	top_h.add_child(lbl_date)

	lbl_meta = Label.new()
	lbl_meta.add_theme_font_size_override("font_size", 13)
	lbl_meta.add_theme_color_override("font_color", Color("#fde68a"))
	top_h.add_child(lbl_meta)

	for pair in [[0, "⏸"], [1, "1x"], [2, "2x"], [4, "4x"]]:
		var spd: int = pair[0]
		var sb_btn := _btn(pair[1], Color(0.09, 0.15, 0.25, 0.92), 34, 13)
		sb_btn.custom_minimum_size = Vector2(42, 34)
		sb_btn.pressed.connect(func(): speed_selected.emit(spd))
		top_h.add_child(sb_btn)
		speed_btns[spd] = sb_btn

	# 2. Collapsible Tactical Minimap (Top-Left — 1-tap toggle to maximize mobile screen space!)
	minimap_panel = PanelContainer.new()
	minimap_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	minimap_panel.offset_left = 14; minimap_panel.offset_right = 160
	minimap_panel.offset_top = 68; minimap_panel.offset_bottom = 214
	minimap_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.07, 0.13, 0.84), Color(0.28, 0.56, 0.84, 0.50), 12))
	root_ui.add_child(minimap_panel)

	minimap = MinimapControl.new()
	minimap.map_jump_requested.connect(func(gp: Vector2): minimap_jump_requested.emit(gp))
	minimap_panel.add_child(minimap)

	btn_minimap_toggle = _btn("🗺", Color(0.06, 0.11, 0.20, 0.90), 34, 14)
	btn_minimap_toggle.set_anchors_preset(Control.PRESET_TOP_LEFT)
	btn_minimap_toggle.offset_left = 14; btn_minimap_toggle.offset_right = 52
	btn_minimap_toggle.offset_top = 68; btn_minimap_toggle.offset_bottom = 102
	btn_minimap_toggle.tooltip_text = "Toggle Minimap"
	btn_minimap_toggle.pressed.connect(_toggle_minimap)
	root_ui.add_child(btn_minimap_toggle)

	# 3. Active Tool Pill (Top-Center when placing stations / bulldozing)
	tool_chip = PanelContainer.new()
	tool_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tool_chip.offset_left = -185; tool_chip.offset_right = 185
	tool_chip.offset_top = 68; tool_chip.offset_bottom = 110
	tool_chip.visible = false
	tool_chip.add_theme_stylebox_override("panel", _glass_box(Color(0.05, 0.17, 0.24, 0.94), Color("#34d399"), 12))
	root_ui.add_child(tool_chip)

	var tch := HBoxContainer.new(); tch.add_theme_constant_override("separation", 8)
	tool_chip.add_child(tch)
	tool_chip_lbl = Label.new()
	tool_chip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_chip_lbl.add_theme_font_size_override("font_size", 13)
	tool_chip_lbl.add_theme_color_override("font_color", Color("#a7f3d0"))
	tch.add_child(tool_chip_lbl)
	var b_tclose := _btn("✕", Color(0.32, 0.12, 0.15, 0.92), 28, 13)
	b_tclose.custom_minimum_size = Vector2(32, 28)
	b_tclose.pressed.connect(func(): _select_tool("inspect", "Inspect / Pan", false))
	tch.add_child(b_tclose)

	# 4. Crisp Toast Notification Banner (positioned below top bar without covering landmarks)
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -240; toast_panel.offset_right = 240
	toast_panel.offset_top = 68; toast_panel.offset_bottom = 108
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.05, 0.13, 0.24, 0.92), Color("#38bdf8"), 12))
	root_ui.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 14)
	toast_panel.add_child(toast_label)

	# 5. Mobile Context Inspector Card (Bottom-Left Thumb Zone with 1-Tap "Build From Here (A)" Actions!)
	inspector_panel = PanelContainer.new()
	inspector_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	inspector_panel.offset_left = 14; inspector_panel.offset_right = 410
	inspector_panel.offset_top = -238; inspector_panel.offset_bottom = -80
	inspector_panel.visible = false
	inspector_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.08, 0.15, 0.94), Color("#38bdf8"), 14))
	root_ui.add_child(inspector_panel)

	var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", 6)
	inspector_panel.add_child(iv)
	var ih := HBoxContainer.new()
	iv.add_child(ih)
	inspector_title = Label.new()
	inspector_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_title.add_theme_font_size_override("font_size", 15)
	inspector_title.add_theme_color_override("font_color", Color("#38bdf8"))
	ih.add_child(inspector_title)
	var b_iclose := _btn("✕", Color(0.18, 0.22, 0.30, 0.9), 28, 13)
	b_iclose.custom_minimum_size = Vector2(32, 28)
	b_iclose.pressed.connect(func(): inspector_panel.visible = false)
	ih.add_child(b_iclose)
	inspector_body = Label.new()
	inspector_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector_body.add_theme_font_size_override("font_size", 13)
	iv.add_child(inspector_body)
	inspector_actions = HBoxContainer.new()
	inspector_actions.add_theme_constant_override("separation", 6)
	iv.add_child(inspector_actions)

	# 6. Lower-Right Thumb-Arc Camera & Atmosphere Controls (46px touch targets!)
	var cam_box := VBoxContainer.new()
	cam_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cam_box.offset_left = -64; cam_box.offset_right = -14
	cam_box.offset_top = -388; cam_box.offset_bottom = -82
	cam_box.add_theme_constant_override("separation", 6)
	root_ui.add_child(cam_box)

	var b_zin := _btn("+", Color(0.06, 0.11, 0.20, 0.88), 44, 18)
	b_zin.pressed.connect(func(): camera_zoom.emit(-7.0))
	cam_box.add_child(b_zin)

	var b_zout := _btn("−", Color(0.06, 0.11, 0.20, 0.88), 44, 18)
	b_zout.pressed.connect(func(): camera_zoom.emit(7.0))
	cam_box.add_child(b_zout)

	var b_rot := _btn("⟳", Color(0.06, 0.11, 0.20, 0.88), 44, 17)
	b_rot.pressed.connect(func(): camera_rotate.emit(PI * 0.25))
	cam_box.add_child(b_rot)

	var b_tilt := _btn("⤢", Color(0.06, 0.11, 0.20, 0.88), 44, 16)
	b_tilt.pressed.connect(func(): camera_tilt.emit())
	cam_box.add_child(b_tilt)

	btn_light = _btn("☀", Color(0.14, 0.18, 0.28, 0.90), 44, 16)
	btn_light.pressed.connect(func(): lighting_cycled.emit())
	cam_box.add_child(btn_light)

	var b_undo := _btn("↩", Color(0.28, 0.12, 0.16, 0.90), 44, 17)
	b_undo.pressed.connect(func(): undo_pressed.emit())
	cam_box.add_child(b_undo)

	# 7. Mobile Precision Corridor Planner Card (Bottom-Center Thumb Zone: A -> WP -> B + 4 Strategies!)
	_build_corridor_planner_ui()
	_build_hub_picker_ui()

	# 8. Sliding Bottom Management Drawer (Thumb-friendly generous padding)
	drawer_panel = PanelContainer.new()
	drawer_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	drawer_panel.offset_left = 14; drawer_panel.offset_right = -78
	drawer_panel.offset_top = -428; drawer_panel.offset_bottom = -80
	drawer_panel.visible = false
	drawer_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.07, 0.13, 0.94), Color(0.28, 0.50, 0.76, 0.55), 16))
	root_ui.add_child(drawer_panel)

	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 8)
	drawer_panel.add_child(dv)

	var dh := HBoxContainer.new()
	dv.add_child(dh)
	drawer_title = Label.new()
	drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_title.add_theme_font_size_override("font_size", 16)
	drawer_title.add_theme_color_override("font_color", Color("#38bdf8"))
	dh.add_child(drawer_title)
	var b_close := _btn("✕", Color(0.18, 0.22, 0.30, 0.92), 34, 14)
	b_close.custom_minimum_size = Vector2(40, 34)
	b_close.pressed.connect(close_drawer)
	dh.add_child(b_close)

	drawer_scroll = ScrollContainer.new()
	drawer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(drawer_scroll)

	drawer_content = VBoxContainer.new()
	drawer_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_content.add_theme_constant_override("separation", 8)
	drawer_scroll.add_child(drawer_content)

	# 9. Bottom 5-Tab Thumb Navigation Dock (Apple HIG 50px height!)
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 14; dock.offset_right = -14
	dock.offset_top = -72; dock.offset_bottom = -10
	dock.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.07, 0.13, 0.92), Color(0.25, 0.50, 0.78, 0.48), 16))
	root_ui.add_child(dock)

	var dock_h := HBoxContainer.new(); dock_h.add_theme_constant_override("separation", 8)
	dock.add_child(dock_h)

	for tab in [["build", "🏗 Build"], ["fleet", "🚆 Routes & Cab"], ["industry", "🏭 Plants"], ["corp", "📈 Corp & IPO"], ["world", "🌍 World"]]:
		var tid: String = tab[0]
		var tb := _btn(tab[1], Color(0.08, 0.14, 0.24, 0.94), 46, 14)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func(): toggle_tab(tid))
		dock_h.add_child(tb)
		dock_btns[tid] = tb

	_build_driving_overlay()
	_build_dilemma_modal()

func _build_corridor_planner_ui() -> void:
	planner_panel = PanelContainer.new()
	planner_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	planner_panel.offset_left = -315; planner_panel.offset_right = 275
	planner_panel.offset_top = -238; planner_panel.offset_bottom = -80
	planner_panel.visible = false
	planner_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.09, 0.16, 0.95), Color("#34d399"), 15))
	root_ui.add_child(planner_panel)

	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 6)
	planner_panel.add_child(pv)

	# Row 1: Origin [A] -> Waypoints [+WP] -> Destination [B] + 1-Tap Hub Picker + Swap
	var r_ab := HBoxContainer.new(); r_ab.add_theme_constant_override("separation", 6)
	pv.add_child(r_ab)

	btn_slot_a = _btn("🟢 From A: Tap Map", Color(0.06, 0.24, 0.18, 0.95), 38, 13)
	btn_slot_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_slot_a.pressed.connect(func():
		_planner_active_slot = "A"
		planner_slot_selected.emit("A")
		_open_hub_picker("A")
	)
	r_ab.add_child(btn_slot_a)

	btn_slot_wp = _btn("🟠 +WP (0)", Color(0.24, 0.16, 0.05, 0.92), 38, 13)
	btn_slot_wp.custom_minimum_size = Vector2(92, 38)
	btn_slot_wp.pressed.connect(func():
		_planner_active_slot = "WP"
		planner_slot_selected.emit("WP")
		_refresh_planner_styles()
		show_toast("🟠 Tap map tile (or Pick Hub) to insert Waypoint!")
	)
	r_ab.add_child(btn_slot_wp)

	btn_pop_wp = _btn("↶", Color(0.22, 0.14, 0.14, 0.92), 38, 15)
	btn_pop_wp.custom_minimum_size = Vector2(36, 38)
	btn_pop_wp.tooltip_text = "Remove last waypoint"
	btn_pop_wp.pressed.connect(func(): planner_pop_waypoint.emit())
	r_ab.add_child(btn_pop_wp)

	var b_swap := _btn("⇄", Color(0.11, 0.18, 0.30, 0.92), 38, 15)
	b_swap.custom_minimum_size = Vector2(36, 38)
	b_swap.tooltip_text = "Swap Origin A and Destination B"
	b_swap.pressed.connect(func(): planner_swap_ab.emit())
	r_ab.add_child(b_swap)

	btn_slot_b = _btn("🔵 To B: Tap Map", Color(0.06, 0.18, 0.28, 0.95), 38, 13)
	btn_slot_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_slot_b.pressed.connect(func():
		_planner_active_slot = "B"
		planner_slot_selected.emit("B")
		_open_hub_picker("B")
	)
	r_ab.add_child(btn_slot_b)

	# Row 2: Routing Strategy Selector (Auto / Direct / Flat / Manual Tile-by-Tile) + Free-Drag Toggle
	var r_st := HBoxContainer.new(); r_st.add_theme_constant_override("separation", 5)
	pv.add_child(r_st)
	for pair in [["balanced", "⚡ Auto"], ["direct", "📏 Direct"], ["flat", "⛰ Flat"], ["manual", "🎯 Manual"]]:
		var sid: String = pair[0]
		var sb := _btn(pair[1], Color(0.09, 0.15, 0.24, 0.92), 34, 12)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func():
			_planner_strategy = sid
			planner_strategy_changed.emit(sid)
			_refresh_planner_styles()
		)
		r_st.add_child(sb)
		strategy_btns[sid] = sb

	btn_drag_toggle = _btn("✋ Pan", Color(0.10, 0.17, 0.28, 0.92), 34, 12)
	btn_drag_toggle.custom_minimum_size = Vector2(78, 34)
	btn_drag_toggle.tooltip_text = "Switch 1-finger drag between Camera Pan and Freehand Track Drag"
	btn_drag_toggle.pressed.connect(_on_toggle_drag_mode)
	r_st.add_child(btn_drag_toggle)

	# Row 3: Live Engineering Cost Breakdown + Huge Confirm / Cancel Thumb Buttons
	var r_act := HBoxContainer.new(); r_act.add_theme_constant_override("separation", 8)
	pv.add_child(r_act)

	planner_stats_lbl = Label.new()
	planner_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	planner_stats_lbl.add_theme_font_size_override("font_size", 13)
	planner_stats_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	planner_stats_lbl.text = "Tap map or pick A & B stations to preview route"
	r_act.add_child(planner_stats_lbl)

	btn_planner_ok = _btn("✅ Build", Color("#059669"), 40, 14)
	btn_planner_ok.custom_minimum_size = Vector2(118, 40)
	btn_planner_ok.pressed.connect(func(): build_confirmed.emit())
	r_act.add_child(btn_planner_ok)

	var b_no := _btn("✕ Cancel", Color("#991b1b"), 40, 14)
	b_no.custom_minimum_size = Vector2(94, 40)
	b_no.pressed.connect(func(): build_cancelled.emit())
	r_act.add_child(b_no)

	_refresh_planner_styles()

func _build_hub_picker_ui() -> void:
	hub_picker_panel = PanelContainer.new()
	hub_picker_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hub_picker_panel.offset_left = -250; hub_picker_panel.offset_right = 210
	hub_picker_panel.offset_top = -515; hub_picker_panel.offset_bottom = -246
	hub_picker_panel.visible = false
	hub_picker_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.04, 0.08, 0.16, 0.96), Color("#38bdf8"), 14))
	root_ui.add_child(hub_picker_panel)

	var hv := VBoxContainer.new(); hv.add_theme_constant_override("separation", 6)
	hub_picker_panel.add_child(hv)

	var hh := HBoxContainer.new()
	hv.add_child(hh)
	hub_picker_title = Label.new()
	hub_picker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_picker_title.add_theme_font_size_override("font_size", 14)
	hub_picker_title.add_theme_color_override("font_color", Color("#38bdf8"))
	hh.add_child(hub_picker_title)
	var b_hclose := _btn("Map Tap Only ✕", Color(0.18, 0.24, 0.34, 0.92), 28, 12)
	b_hclose.pressed.connect(func(): hub_picker_panel.visible = false)
	hh.add_child(b_hclose)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(sc)
	hub_picker_list = VBoxContainer.new()
	hub_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_picker_list.add_theme_constant_override("separation", 5)
	sc.add_child(hub_picker_list)

func _open_hub_picker(slot: String) -> void:
	if engine == null or engine.state.is_empty():
		return
	_hub_picker_slot = slot
	hub_picker_title.text = "📍 Quick-Pick %s (Or Tap Any Map Tile Directly)" % ("Origin [A]" if slot == "A" else ("Destination [B]" if slot == "B" else "Waypoint [WP]"))
	for c in hub_picker_list.get_children():
		c.queue_free()

	# 1. Player Owned Stations first (instant snap to exact station tile!)
	for st in engine.state["stations"]:
		if st["owner_id"] != "player": continue
		var pos := Vector2i(int(st["x"]), int(st["y"]))
		var nm: String = String(st["name"])
		var b := _btn("🚉 %s (%d,%d)" % [nm, pos.x, pos.y], Color(0.08, 0.20, 0.30, 0.94), 36, 13)
		b.pressed.connect(func():
			hub_picker_panel.visible = false
			planner_pick_anchor_requested.emit(_hub_picker_slot, pos, nm)
		)
		hub_picker_list.add_child(b)

	# 2. Global Cities (snaps cleanly to best free adjacent tile!)
	for tw in engine.state["towns"]:
		var adj: Vector2i = engine._find_free_adj(Vector2i(int(tw["x"]), int(tw["y"])))
		if adj.x < 0: continue
		var nm: String = String(tw["name"])
		var b := _btn("🏙 %s (%d,%d)" % [nm, adj.x, adj.y], Color(0.09, 0.15, 0.25, 0.92), 36, 13)
		b.pressed.connect(func():
			hub_picker_panel.visible = false
			planner_pick_anchor_requested.emit(_hub_picker_slot, adj, nm)
		)
		hub_picker_list.add_child(b)

	# 3. Industries & Factories (snaps cleanly to adjacent loading siding!)
	for ind in engine.state["industries"]:
		var adj: Vector2i = engine._find_free_adj(Vector2i(int(ind["x"]), int(ind["y"])))
		if adj.x < 0: continue
		var nm: String = String(ind["name"])
		var b := _btn("🏭 %s (%d,%d)" % [nm, adj.x, adj.y], Color(0.12, 0.16, 0.22, 0.92), 36, 13)
		b.pressed.connect(func():
			hub_picker_panel.visible = false
			planner_pick_anchor_requested.emit(_hub_picker_slot, adj, nm)
		)
		hub_picker_list.add_child(b)

	hub_picker_panel.visible = true
	_refresh_planner_styles()

func _refresh_planner_styles() -> void:
	if btn_slot_a:
		btn_slot_a.add_theme_stylebox_override("normal", _glass_box(
			Color("#059669") if _planner_active_slot == "A" else Color(0.06, 0.22, 0.17, 0.94),
			Color("#6ee7b7") if _planner_active_slot == "A" else Color(0.35, 0.72, 0.56, 0.45), 10
		))
	if btn_slot_wp:
		btn_slot_wp.add_theme_stylebox_override("normal", _glass_box(
			Color("#d97706") if _planner_active_slot == "WP" else Color(0.22, 0.15, 0.06, 0.94),
			Color("#fde68a") if _planner_active_slot == "WP" else Color(0.82, 0.60, 0.28, 0.45), 10
		))
	if btn_slot_b:
		btn_slot_b.add_theme_stylebox_override("normal", _glass_box(
			Color("#0284c7") if _planner_active_slot == "B" else Color(0.06, 0.16, 0.26, 0.94),
			Color("#7dd3fc") if _planner_active_slot == "B" else Color(0.35, 0.65, 0.90, 0.45), 10
		))
	for sid in strategy_btns.keys():
		var sb: Button = strategy_btns[sid]
		var on: bool = (sid == _planner_strategy)
		sb.add_theme_stylebox_override("normal", _glass_box(
			Color("#0284c7") if on else Color(0.09, 0.14, 0.22, 0.92),
			Color("#7dd3fc") if on else Color(0.45, 0.65, 0.85, 0.32), 9
		))

func _toggle_minimap() -> void:
	_minimap_expanded = not _minimap_expanded
	minimap_panel.visible = _minimap_expanded

func _build_driving_overlay() -> void:
	# Dual-Thumb Unobstructed Landscape Cab HUD:
	# - Sleek top telemetry bar
	# - Bottom-LEFT Throttle Pod & Bottom-RIGHT Air-Brake + Horn Pod
	# - ENTIRE center bottom 55% is 100% OPEN so 3D Speedometer, ETCS MFD & BAR Gauge shine!
	drive_overlay = Control.new()
	drive_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	drive_overlay.visible = false
	drive_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drive_overlay)

	var top_p := PanelContainer.new()
	top_p.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_p.offset_left = 16; top_p.offset_right = -16; top_p.offset_top = 12; top_p.offset_bottom = 78
	top_p.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.06, 0.12, 0.78), Color("#38bdf8"), 14))
	drive_overlay.add_child(top_p)

	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 14)
	top_p.add_child(th)

	var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tv)
	drv_title = Label.new()
	drv_title.add_theme_font_size_override("font_size", 15)
	drv_title.add_theme_color_override("font_color", Color("#38bdf8"))
	tv.add_child(drv_title)
	drv_meta = Label.new(); drv_meta.add_theme_font_size_override("font_size", 13)
	tv.add_child(drv_meta)

	drv_speed = Label.new()
	drv_speed.add_theme_font_size_override("font_size", 26)
	drv_speed.add_theme_color_override("font_color", Color("#34d399"))
	th.add_child(drv_speed)

	var b_exit := _btn("🏁 Finish", Color("#059669"), 42, 14)
	b_exit.custom_minimum_size = Vector2(106, 42)
	b_exit.pressed.connect(func(): driving_exit_pressed.emit())
	th.add_child(b_exit)

	# Bottom-LEFT Thumb Throttle Pod (leaves center 3D instruments 100% clear!)
	var left_pod := PanelContainer.new()
	left_pod.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_pod.offset_left = 16; left_pod.offset_right = 266
	left_pod.offset_top = -94; left_pod.offset_bottom = -14
	left_pod.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.07, 0.14, 0.76), Color("#0ea5e9"), 14))
	drive_overlay.add_child(left_pod)

	var lv := VBoxContainer.new(); lv.add_theme_constant_override("separation", 4)
	left_pod.add_child(lv)
	var l_hdr := HBoxContainer.new()
	lv.add_child(l_hdr)
	var l_thr := Label.new(); l_thr.text = "⚡ THROTTLE"; l_thr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_thr.add_theme_font_size_override("font_size", 13); l_thr.add_theme_color_override("font_color", Color("#7dd3fc"))
	l_hdr.add_child(l_thr)
	drv_throttle_val = Label.new(); drv_throttle_val.text = "50%"
	drv_throttle_val.add_theme_font_size_override("font_size", 13); drv_throttle_val.add_theme_color_override("font_color", Color("#34d399"))
	l_hdr.add_child(drv_throttle_val)
	drv_throttle_slider = HSlider.new()
	drv_throttle_slider.custom_minimum_size = Vector2(0, 32)
	drv_throttle_slider.min_value = 0.0; drv_throttle_slider.max_value = 1.0; drv_throttle_slider.step = 0.02; drv_throttle_slider.value = 0.50
	drv_throttle_slider.value_changed.connect(func(v: float):
		drv_throttle_val.text = "%d%%" % int(round(v * 100.0))
		driving_throttle_changed.emit(v)
	)
	lv.add_child(drv_throttle_slider)

	# Bottom-RIGHT Thumb Brake + Horn Pod (leaves center 3D instruments & all 4 LEDs 100% clear!)
	var right_pod := PanelContainer.new()
	right_pod.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_pod.offset_left = -276; right_pod.offset_right = -16
	right_pod.offset_top = -94; right_pod.offset_bottom = -14
	right_pod.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.07, 0.14, 0.76), Color("#ef4444"), 14))
	drive_overlay.add_child(right_pod)

	var rh := HBoxContainer.new(); rh.add_theme_constant_override("separation", 10)
	right_pod.add_child(rh)

	var rv := VBoxContainer.new(); rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rv.add_theme_constant_override("separation", 4)
	rh.add_child(rv)
	var r_hdr := HBoxContainer.new()
	rv.add_child(r_hdr)
	var l_brk := Label.new(); l_brk.text = "🛑 BRAKE"; l_brk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_brk.add_theme_font_size_override("font_size", 13); l_brk.add_theme_color_override("font_color", Color("#fca5a5"))
	r_hdr.add_child(l_brk)
	drv_brake_val = Label.new(); drv_brake_val.text = "0%"
	drv_brake_val.add_theme_font_size_override("font_size", 13); drv_brake_val.add_theme_color_override("font_color", Color("#fca5a5"))
	r_hdr.add_child(drv_brake_val)
	drv_brake_slider = HSlider.new()
	drv_brake_slider.custom_minimum_size = Vector2(0, 32)
	drv_brake_slider.min_value = 0.0; drv_brake_slider.max_value = 1.0; drv_brake_slider.step = 0.02; drv_brake_slider.value = 0.0
	drv_brake_slider.value_changed.connect(func(v: float):
		drv_brake_val.text = "%d%%" % int(round(v * 100.0))
		driving_brake_changed.emit(v)
	)
	rv.add_child(drv_brake_slider)

	var b_horn := _btn("📣\nHORN", Color("#d97706"), 54, 12)
	b_horn.custom_minimum_size = Vector2(72, 54)
	b_horn.pressed.connect(func(): driving_horn_pressed.emit())
	rh.add_child(b_horn)

func _build_dilemma_modal() -> void:
	dilemma_modal = PanelContainer.new()
	dilemma_modal.set_anchors_preset(Control.PRESET_CENTER)
	dilemma_modal.offset_left = -230; dilemma_modal.offset_right = 230
	dilemma_modal.offset_top = -150; dilemma_modal.offset_bottom = 150
	dilemma_modal.visible = false
	dilemma_modal.add_theme_stylebox_override("panel", _glass_box(Color(0.05, 0.09, 0.16, 0.96), Color("#f59e0b"), 16))
	add_child(dilemma_modal)

	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 10)
	dilemma_modal.add_child(dv)
	dilemma_title = Label.new()
	dilemma_title.add_theme_font_size_override("font_size", 18)
	dilemma_title.add_theme_color_override("font_color", Color("#fbbf24"))
	dv.add_child(dilemma_title)
	dilemma_body = Label.new(); dilemma_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(dilemma_body)
	dilemma_choices = VBoxContainer.new(); dilemma_choices.add_theme_constant_override("separation", 8)
	dv.add_child(dilemma_choices)

# ===== Public HUD & Precision Planner Updates =====
func show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_panel.visible = true
	_toast_timer = 3.2

func show_inspector(title: String, body: String, actions: Array[Dictionary] = []) -> void:
	inspector_title.text = title
	inspector_body.text = body
	for c in inspector_actions.get_children():
		c.queue_free()
	for act in actions:
		var cb: Callable = act["cb"]
		var b := _btn(String(act["label"]), Color(act.get("color", "#0284c7")), 38, 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(cb)
		inspector_actions.add_child(b)
	inspector_panel.visible = true

func hide_inspector() -> void:
	inspector_panel.visible = false

func show_corridor_planner(start_txt: String, end_txt: String, wp_count: int, strategy: String, stats_txt: String, can_build: bool, active_slot: String = "B") -> void:
	_planner_strategy = strategy
	_planner_active_slot = active_slot
	btn_slot_a.text = "🟢 A: %s" % start_txt
	btn_slot_b.text = "🔵 B: %s" % end_txt
	btn_slot_wp.text = "🟠 +WP (%d)" % wp_count
	btn_pop_wp.disabled = (wp_count <= 0)
	planner_stats_lbl.text = stats_txt
	btn_planner_ok.disabled = not can_build
	planner_panel.visible = true
	tool_chip.visible = false
	_refresh_planner_styles()

func hide_corridor_planner() -> void:
	planner_panel.visible = false
	hub_picker_panel.visible = false

func show_confirm_bar(text: String) -> void:
	# Backwards-compatible wrapper updating planner stats line
	planner_stats_lbl.text = text
	planner_panel.visible = true

func hide_confirm_bar() -> void:
	hide_corridor_planner()

func set_lighting_icon(mode: String) -> void:
	btn_light.text = "☀" if mode == "day" else ("🌇" if mode == "sunset" else "🌙")

func set_driving_mode(active: bool) -> void:
	root_ui.visible = not active
	drive_overlay.visible = active

func update_driving_telemetry(t: Dictionary) -> void:
	drv_title.text = "🚆 CAB SIM · %s" % t.get("vehicle_name", "Express")
	drv_speed.text = "%d km/h" % int(t.get("kmh", 0))
	var over: bool = int(t.get("kmh", 0)) > int(t.get("limit_kmh", 120)) + 8
	drv_speed.add_theme_color_override("font_color", Color("#f87171") if over else Color("#34d399"))
	drv_meta.text = "Limit: %d km/h · Grade: %.1f%% · Route: %d%%%s" % [
		int(t.get("limit_kmh", 120)),
		float(t.get("grade_pct", 0.0)),
		int(float(t.get("progress", 0.0)) * 100.0),
		" · 📣 HORN!" if bool(t.get("horn", false)) else ""
	]
	if drv_throttle_val:
		drv_throttle_val.text = "%d%%" % int(round(float(t.get("throttle", 0.0)) * 100.0))
	if drv_brake_val:
		drv_brake_val.text = "%d%%" % int(round(float(t.get("brake", 0.0)) * 100.0))

func _on_toggle_drag_mode() -> void:
	is_build_drag = not is_build_drag
	if btn_drag_toggle:
		btn_drag_toggle.text = "✏ Drag" if is_build_drag else "✋ Pan"
	pan_build_toggled.emit(is_build_drag)
	show_toast("✏ Freehand Drag-Build ON" if is_build_drag else "✋ Smooth 1-Finger Pan ON (Tap for A/WP/B)")

func open_route_builder_from_station(station_id: String, mode: String) -> void:
	_rw_mode = mode
	_rw_stop_ids = [station_id]
	active_tab = "fleet"
	drawer_panel.visible = true
	inspector_panel.visible = false
	rebuild_drawer()

func refresh_top_hud() -> void:
	if engine == null or engine.state.is_empty():
		return
	var p: Dictionary = engine.get_player()
	var val: int = engine.get_valuation(p)
	lbl_cash.text = _fmt_money(int(p["cash"]))
	lbl_val.text = "Val %s · %s" % [_fmt_money(val), String(p["credit_rating"])]
	lbl_date.text = "Era %d · %d.%02d.%02d" % [int(engine.state["era"]), int(engine.state["year"]), int(engine.state["month"]), int(engine.state["day"])]
	var w_icon: String = {"clear": "☀", "rain": "🌧", "storm": "⛈", "snow": "❄"}.get(String(engine.state["weather"]), "☀")
	lbl_meta.text = "%s · %s %s" % [String(engine.state["economy_phase"]).capitalize(), w_icon, String(engine.state["weather"]).capitalize()]

	var cur_spd: int = int(engine.state["speed"])
	for spd in speed_btns.keys():
		var b: Button = speed_btns[spd]
		b.add_theme_stylebox_override("normal", _glass_box(Color("#0284c7") if spd == cur_spd else Color(0.09, 0.15, 0.25, 0.9), Color(0.55, 0.85, 1.0, 0.5), 8))

func _fmt_money(n: int) -> String:
	if abs(n) >= 1000000:
		return "$%.2fM" % (float(n) / 1000000.0)
	return "$%dK" % int(round(float(n) / 1000.0))

func toggle_tab(tab_id: String) -> void:
	if active_tab == tab_id and drawer_panel.visible:
		close_drawer()
		return
	active_tab = tab_id
	drawer_panel.visible = true
	inspector_panel.visible = false
	hub_picker_panel.visible = false
	rebuild_drawer()

func close_drawer() -> void:
	drawer_panel.visible = false
	active_tab = ""

func _clear_drawer() -> void:
	for c in drawer_content.get_children():
		c.queue_free()

func rebuild_drawer() -> void:
	if not drawer_panel.visible or engine == null:
		return
	_clear_drawer()
	match active_tab:
		"build": _render_build_tab()
		"fleet": _render_fleet_tab()
		"industry": _render_industry_tab()
		"corp": _render_corp_tab()
		"world": _render_world_tab()

func _select_tool(tid: String, label: String, auto_drag: bool = false) -> void:
	active_tool = tid
	is_build_drag = auto_drag
	if btn_drag_toggle:
		btn_drag_toggle.text = "✏ Drag" if is_build_drag else "✋ Pan"
	pan_build_toggled.emit(is_build_drag)
	tool_selected.emit(tid)
	close_drawer()
	if tid == "inspect":
		tool_chip.visible = false
		hide_corridor_planner()
	elif tid.begins_with("path_"):
		tool_chip.visible = false
	else:
		hide_corridor_planner()
		tool_chip_lbl.text = "🛠 %s · Tap map tile" % label
		tool_chip.visible = true
	show_toast("Tool: %s" % label)

# ===== TAB 1: BUILD (Stations + Precision A->WP->B Corridor Tools) =====
func _render_build_tab() -> void:
	drawer_title.text = "🏗 Stations & Precision Corridor Builder"
	var era: int = int(engine.state["era"])

	var l1 := Label.new(); l1.text = "1. Stations & Hubs (Tap tile on map — 1-finger drag pans freely!)"
	l1.add_theme_color_override("font_color", Color("#93c5fd"))
	drawer_content.add_child(l1)

	var st_grid := GridContainer.new(); st_grid.columns = 2
	st_grid.add_theme_constant_override("h_separation", 8); st_grid.add_theme_constant_override("v_separation", 8)
	drawer_content.add_child(st_grid)

	for item in [
		["st_rail", "🚉 Rail Station ($45K)", 1],
		["st_road", "🚚 Truck Depot ($24K)", 1],
		["st_port", "⚓ Harbor Port ($75K)", 1],
		["st_airport", "✈ Int'l Airport ($195K)", 2],
		["st_hyperloop", "⚡ HyperHub ($280K)", 5]
	]:
		var b := _btn(item[1], Color("#0369a1") if active_tool == item[0] else Color(0.09, 0.15, 0.26, 0.95), 46, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = era < int(item[2])
		b.pressed.connect(func(): _select_tool(item[0], item[1], false))
		st_grid.add_child(b)

	var l2 := Label.new(); l2.text = "2. Precision A → WP → B Corridors (Pick Start/End, Add Waypoints, Auto/Direct/Flat/Manual!)"
	l2.add_theme_color_override("font_color", Color("#34d399"))
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drawer_content.add_child(l2)

	var p_grid := GridContainer.new(); p_grid.columns = 2
	p_grid.add_theme_constant_override("h_separation", 8); p_grid.add_theme_constant_override("v_separation", 8)
	drawer_content.add_child(p_grid)

	for item in [
		["path_rail", "🛤 Precision Rail ($6.5K/t)", 1],
		["path_rail2", "🛤🛤 Double High-Speed ($15.5K/t)", 1],
		["path_road", "🛣 Highway Road ($3.2K/t)", 1],
		["path_hyperloop", "🌀 Hyperloop Tube ($22K/t)", 5],
		["bulldoze", "💥 Bulldoze Owned", 1],
		["inspect", "🔍 Inspect / Pan", 1]
	]:
		var b := _btn(item[1], Color("#059669") if active_tool == item[0] else Color(0.09, 0.15, 0.26, 0.95), 46, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = era < int(item[2])
		# Mobile-first: keep camera panning unlocked (auto_drag = false) so tapping sets A/WP/B effortlessly!
		b.pressed.connect(func(): _select_tool(item[0], item[1], false))
		p_grid.add_child(b)

# ===== TAB 2: MULTI-STOP ROUTE BUILDER, FLEET & 1ST-PERSON 3D CAB =====
func _render_fleet_tab() -> void:
	drawer_title.text = "🚆 Multi-Stop Line Planner, Fleet & 3D Cab Sim"
	var era: int = int(engine.state["era"])
	var my_stations: Array = engine.state["stations"].filter(func(s): return s["owner_id"] == "player")
	var mode_stations: Array = my_stations.filter(func(s):
		if _rw_mode == "rail": return s["kind"] == "rail"
		if _rw_mode == "road": return s["kind"] == "road"
		if _rw_mode == "sea": return s["kind"] == "port"
		if _rw_mode == "air": return s["kind"] == "airport"
		return s["kind"] == "hyperloop"
	)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _glass_box(Color(0.07, 0.12, 0.20, 0.92), Color("#38bdf8"), 12))
	drawer_content.add_child(card)
	var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 7)
	card.add_child(cv)

	var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 6)
	cv.add_child(mh)
	for m in ["rail", "road", "sea", "air", "hyperloop"]:
		var m_str: String = m
		var mb := _btn(m_str.to_upper(), Color("#0284c7") if _rw_mode == m_str else Color(0.11, 0.16, 0.24, 0.9), 36, 12)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(func():
			_rw_mode = m_str
			_rw_stop_ids.clear()
			_rw_spec_idx = 0
			rebuild_drawer()
		)
		mh.add_child(mb)

	if mode_stations.size() < 2:
		var hint := Label.new()
		hint.text = "Build at least 2 %s stations (and connect with A→WP→B track/road) to dispatch a multi-stop line!" % _rw_mode.to_upper()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", Color("#cbd5e1"))
		cv.add_child(hint)
	else:
		# Prune invalid stops & seed defaults if empty
		var valid_ids: Dictionary = {}
		for ms in mode_stations: valid_ids[ms["id"]] = ms["name"]
		var kept: Array[String] = []
		for sid in _rw_stop_ids:
			if valid_ids.has(sid): kept.append(sid)
		_rw_stop_ids = kept
		if _rw_stop_ids.is_empty():
			_rw_stop_ids.append(mode_stations[0]["id"])
			_rw_stop_ids.append(mode_stations[1]["id"])

		# Ordered Stop-Chain Display (1 -> 2 -> 3...)
		var slbl := Label.new()
		slbl.text = "Line Stop Order (%d stops — Tap any station below to append stop):" % _rw_stop_ids.size()
		slbl.add_theme_color_override("font_color", Color("#93c5fd"))
		slbl.add_theme_font_size_override("font_size", 13)
		cv.add_child(slbl)

		var chain_h := HFlowContainer.new()
		chain_h.add_theme_constant_override("h_separation", 6)
		chain_h.add_theme_constant_override("v_separation", 6)
		cv.add_child(chain_h)
		for idx in range(_rw_stop_ids.size()):
			var sid: String = _rw_stop_ids[idx]
			var sname: String = String(valid_ids.get(sid, sid))
			var rm_idx: int = idx
			var chip := _btn("%d. %s ✕" % [idx + 1, sname], Color("#0369a1"), 32, 12)
			chip.pressed.connect(func():
				if rm_idx < _rw_stop_ids.size():
					_rw_stop_ids.remove_at(rm_idx)
					rebuild_drawer()
			)
			chain_h.add_child(chip)

		# 1-Tap Station Add Pills
		var add_h := HFlowContainer.new()
		add_h.add_theme_constant_override("h_separation", 6)
		add_h.add_theme_constant_override("v_separation", 6)
		cv.add_child(add_h)
		for ms in mode_stations:
			var msid: String = ms["id"]
			var msnm: String = ms["name"]
			var b_add := _btn("+ %s" % msnm, Color(0.10, 0.18, 0.28, 0.94), 34, 12)
			b_add.pressed.connect(func():
				if _rw_stop_ids.is_empty() or _rw_stop_ids[_rw_stop_ids.size() - 1] != msid:
					_rw_stop_ids.append(msid)
					rebuild_drawer()
			)
			add_h.add_child(b_add)

		var specs: Array[Dictionary] = GameData.get_available_vehicles(_rw_mode, era)
		if specs.is_empty():
			var nl := Label.new(); nl.text = "No vehicles unlocked yet for %s in Era %d" % [_rw_mode, era]
			cv.add_child(nl)
		else:
			_rw_spec_idx = clampi(_rw_spec_idx, 0, specs.size() - 1)
			var sp: Dictionary = specs[_rw_spec_idx]
			var b_spec := _btn("🚆 Vehicle: %s (%d km/h · Cap %d · %s) ▸" % [sp["name"], int(sp["max_kmh"]), int(sp["cap"]), _fmt_money(int(sp["cost"]))], Color(0.14, 0.20, 0.34, 0.94), 40, 13)
			b_spec.pressed.connect(func():
				_rw_spec_idx = (_rw_spec_idx + 1) % specs.size()
				rebuild_drawer()
			)
			cv.add_child(b_spec)

			var b_go := _btn("🚀 Dispatch %d-Stop Route & Deploy Vehicle" % _rw_stop_ids.size(), Color("#059669"), 44, 14)
			b_go.disabled = _rw_stop_ids.size() < 2
			b_go.pressed.connect(func():
				var res: Dictionary = engine.dispatch({"type": "CREATE_ROUTE", "mode": _rw_mode, "station_ids": _rw_stop_ids.duplicate(), "spec_id": sp["id"]})
				show_toast(res["message"])
				rebuild_drawer()
			)
			cv.add_child(b_go)

	var my_veh: Array = engine.state["vehicles"].filter(func(v): return v["owner_id"] == "player")
	var fl_title := Label.new(); fl_title.text = "Active Fleet (%d units)" % my_veh.size()
	fl_title.add_theme_color_override("font_color", Color("#93c5fd"))
	drawer_content.add_child(fl_title)

	for v in my_veh:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 6)
		drawer_content.add_child(row)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c_str: String = "%d/%d" % [OpsSystem.load_total(v), int(v["capacity"])]
		info.text = "%s · %s · Profit %s" % [Names.vehicle_spec(v["spec_id"]), c_str, _fmt_money(int(v["total_profit"]))]
		row.add_child(info)
		var vid: String = v["id"]
		var b_drv := _btn("🎮 Drive 3D Cab", Color("#0284c7"), 38, 13)
		b_drv.pressed.connect(func():
			close_drawer()
			drive_vehicle_requested.emit(vid)
		)
		row.add_child(b_drv)
		var b_sell := _btn("💰 Sell", Color("#991b1b"), 38, 13)
		b_sell.pressed.connect(func():
			show_toast(engine.dispatch({"type": "SELL_VEHICLE", "vehicle_id": vid})["message"])
			rebuild_drawer()
		)
		row.add_child(b_sell)

# ===== TAB 3: DIRECT FACTORY INVESTMENT, RETROFIT & NEW PLANT FUNDING =====
func _render_industry_tab() -> void:
	drawer_title.text = "🏭 Factory Equity, Vertical Integration & New Plants"
	var era: int = int(engine.state["era"])

	var fl := Label.new(); fl.text = "Fund New Wholly-Owned Plant (100% Equity +35% VI Bonus)"
	fl.add_theme_color_override("font_color", Color("#34d399"))
	drawer_content.add_child(fl)
	var fg := GridContainer.new(); fg.columns = 2
	fg.add_theme_constant_override("h_separation", 6); fg.add_theme_constant_override("v_separation", 6)
	drawer_content.add_child(fg)
	for kind in GameData.INDUSTRIES.keys():
		var def: Dictionary = GameData.INDUSTRIES[kind]
		if int(def["era"]) <= era:
			var k_str: String = kind
			var bf := _btn("+ %s (%s)" % [def["name"], _fmt_money(int(def["fund"]))], Color(0.08, 0.17, 0.22, 0.94), 38, 13)
			bf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bf.pressed.connect(func():
				show_toast(engine.dispatch({"type": "FUND_INDUSTRY", "kind": k_str})["message"])
				rebuild_drawer()
			)
			fg.add_child(bf)

	var el := Label.new(); el.text = "Existing Global Facilities"
	el.add_theme_color_override("font_color", Color("#93c5fd"))
	drawer_content.add_child(el)

	for ind in engine.state["industries"]:
		var def: Dictionary = GameData.INDUSTRIES[ind["kind"]]
		var own: int = int(ind["owner_shares"].get("player", 0))
		var boosted: bool = false
		for req in ind["accepts"]:
			if float(ind["input_buffer"].get(req, 0.0)) >= 1.5:
				boosted = true
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _glass_box(Color(0.07, 0.11, 0.18, 0.9), Color("#f59e0b") if own >= 50 else Color(0.28, 0.40, 0.56, 0.45), 11))
		drawer_content.add_child(card)
		var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var lbl := Label.new()
		lbl.text = "%s · Lv.%d · Equity %d%% · Val %s%s" % [ind["name"], int(ind["level"]), own, _fmt_money(int(ind["valuation"])), " · ⚡2.4x SUPPLIED" if boosted else ""]
		cv.add_child(lbl)

		var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 6)
		cv.add_child(bh)
		var iid: String = ind["id"]

		if own < 100:
			var step_cost: int = int(float(ind["valuation"]) * 0.25)
			var b_inv := _btn("Buy +25%% (%s)" % _fmt_money(step_cost), Color("#0284c7"), 38, 13)
			b_inv.pressed.connect(func():
				var r := engine.dispatch({"type": "INVEST_INDUSTRY", "industry_id": iid, "step": 25})
				show_toast(r["message"])
				rebuild_drawer()
			)
			bh.add_child(b_inv)

		if own >= 50 and int(ind["level"]) < 3:
			var up_cost: int = int(float(ind["valuation"]) * 0.55)
			var b_up := _btn("Expand Lv.%d (%s)" % [int(ind["level"]) + 1, _fmt_money(up_cost)], Color("#059669"), 38, 13)
			b_up.pressed.connect(func():
				var r := engine.dispatch({"type": "UPGRADE_INDUSTRY", "industry_id": iid})
				show_toast(r["message"])
				rebuild_drawer()
			)
			bh.add_child(b_up)

		for target_k in def["retrofits"]:
			var tdef: Dictionary = GameData.INDUSTRIES[target_k]
			if own >= 50 and int(tdef["era"]) <= era:
				var tk: String = target_k
				var b_ret := _btn("Modernize → %s" % tdef["name"], Color("#7c3aed"), 38, 13)
				b_ret.pressed.connect(func():
					var r := engine.dispatch({"type": "RETROFIT_INDUSTRY", "industry_id": iid, "target_kind": tk})
					show_toast(r["message"])
					rebuild_drawer()
				)
				bh.add_child(b_ret)

# ===== TAB 4: CORPORATE FINANCE, BONDS, IPO, DIVIDENDS & HOSTILE M&A =====
func _render_corp_tab() -> void:
	drawer_title.text = "📈 Corporate Finance, Bonds, IPO & Hostile M&A"
	var p: Dictionary = engine.get_player()
	var val: int = engine.get_valuation(p)

	var sum := Label.new()
	sum.text = "%s · Cash %s · Debt %s · Bonds %d/3 · Rating %s · Public: %s" % [
		p["name"], _fmt_money(int(p["cash"])), _fmt_money(int(p["loan"])), p["bonds"].size(),
		p["credit_rating"], ("YES ($%.2f/sh · Self %d%%)" % [float(p["share_price"]), int(p["shareholders"].get("self", 0))]) if p["is_public"] else "Private"
	]
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drawer_content.add_child(sum)

	var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 6)
	drawer_content.add_child(fh)

	var b_bor := _btn("🏦 Loan +$100K", Color("#0284c7"), 40, 13)
	b_bor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_bor.pressed.connect(func():
		show_toast(engine.dispatch({"type": "TAKE_LOAN", "amount": 100000})["message"])
		rebuild_drawer()
	)
	fh.add_child(b_bor)

	var b_rep := _btn("💳 Repay -$100K", Color("#475569"), 40, 13)
	b_rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_rep.pressed.connect(func():
		show_toast(engine.dispatch({"type": "REPAY_LOAN", "amount": 100000})["message"])
		rebuild_drawer()
	)
	fh.add_child(b_rep)

	var b_bond := _btn("📜 5-Yr Bond (+$500K)", Color("#0369a1"), 40, 13)
	b_bond.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_bond.pressed.connect(func():
		show_toast(engine.dispatch({"type": "ISSUE_BOND", "principal": 500000})["message"])
		rebuild_drawer()
	)
	fh.add_child(b_bond)

	if not p["is_public"]:
		var b_ipo := _btn("🚀 Launch Global IPO (35%% Float · Need $1.0M Val, Now %s)" % _fmt_money(val), Color("#7c3aed"), 44, 14)
		b_ipo.pressed.connect(func():
			show_toast(engine.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})["message"])
			rebuild_drawer()
		)
		drawer_content.add_child(b_ipo)
	else:
		var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 6)
		drawer_content.add_child(eh)
		var b_bb := _btn("💎 Buyback +10%%", Color("#059669"), 40, 13)
		b_bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_bb.pressed.connect(func():
			show_toast(engine.dispatch({"type": "BUYBACK_SHARES", "percent": 10})["message"])
			rebuild_drawer()
		)
		eh.add_child(b_bb)
		var b_sec := _btn("📤 Secondary +10%%", Color("#7c3aed"), 40, 13)
		b_sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_sec.pressed.connect(func():
			show_toast(engine.dispatch({"type": "SECONDARY_OFFERING", "percent": 10})["message"])
			rebuild_drawer()
		)
		eh.add_child(b_sec)
		var cur_div: int = int(round(float(p["dividend_rate"]) * 100.0))
		var b_div := _btn("💵 Dividend: %d%%" % cur_div, Color("#0f766e"), 40, 13)
		b_div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_div.pressed.connect(func():
			var next_d: float = 0.0 if cur_div >= 30 else float(cur_div + 10) / 100.0
			show_toast(engine.dispatch({"type": "SET_DIVIDEND", "rate": next_d})["message"])
			rebuild_drawer()
		)
		eh.add_child(b_div)

	var rl := Label.new(); rl.text = "Global Competitors & Stock Market"
	rl.add_theme_color_override("font_color", Color("#fbbf24"))
	drawer_content.add_child(rl)

	for comp in engine.state["companies"]:
		if comp["is_human"]: continue
		var cid: String = comp["id"]
		var held: int = int(comp["shareholders"].get("player", 0))
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8)
		drawer_content.add_child(row)
		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st_txt: String = "ACQUIRED" if not comp["active"] else (("PUBLIC $%.2f · You own %d%%" % [float(comp["share_price"]), held]) if comp["is_public"] else "Private · Val %s" % _fmt_money(engine.get_valuation(comp)))
		l.text = "%s (%s) — %s" % [comp["name"], String(comp["difficulty"]).capitalize(), st_txt]
		row.add_child(l)
		if comp["active"] and comp["is_public"]:
			var b_buy := _btn("Buy +10%%", Color("#0284c7"), 38, 13)
			b_buy.pressed.connect(func():
				show_toast(engine.dispatch({"type": "TRADE_STOCK", "target_id": cid, "delta_pct": 10})["message"])
				rebuild_drawer()
			)
			row.add_child(b_buy)
			if held >= 50:
				var b_ma := _btn("⚔ Hostile M&A", Color("#dc2626"), 38, 13)
				b_ma.pressed.connect(func():
					show_toast(engine.dispatch({"type": "HOSTILE_TAKEOVER", "target_id": cid})["message"])
					rebuild_drawer()
				)
				row.add_child(b_ma)

# ===== TAB 5: WORLD, SUBSIDIES, SAVE/LOAD, AUDIO & NEW MAP =====
func _render_world_tab() -> void:
	drawer_title.text = "🌍 Global Operations, Subsidies & Save/Load"

	var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 6)
	drawer_content.add_child(sh)
	var b_save := _btn("💾 Save", Color("#0284c7"), 40, 13)
	b_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_save.pressed.connect(func(): save_requested.emit())
	sh.add_child(b_save)
	var b_load := _btn("📂 Load", Color("#475569"), 40, 13)
	b_load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_load.pressed.connect(func(): load_requested.emit(); close_drawer())
	sh.add_child(b_load)
	var b_snd := _btn("🔇 Muted" if is_muted else "🔊 Audio ON", Color("#0f766e"), 40, 13)
	b_snd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_snd.pressed.connect(func():
		is_muted = not is_muted
		mute_toggled.emit(is_muted)
		rebuild_drawer()
	)
	sh.add_child(b_snd)
	var b_era := _btn("⏭ Next Era", Color("#7c3aed"), 40, 13)
	b_era.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_era.disabled = int(engine.state["era"]) >= 5
	b_era.pressed.connect(func():
		show_toast(engine.dispatch({"type": "ADVANCE_ERA"})["message"])
		rebuild_drawer()
	)
	sh.add_child(b_era)

	if not engine.state["subsidies"].is_empty():
		var sl := Label.new(); sl.text = "★ Active Global Subsidy Contracts (1.85x Bonus)"
		sl.add_theme_color_override("font_color", Color("#fbbf24"))
		drawer_content.add_child(sl)
		for sub in engine.state["subsidies"]:
			var st_lbl := Label.new()
			var cname: String = GameData.CARGOS[sub["cargo"]]["name"]
			var status: String = "OPEN" if sub["awarded_to"] == "" else ("YOURS" if sub["awarded_to"] == "player" else "AI CLAIMED")
			st_lbl.text = "• %s (1.85x) · %d mo left · [%s]" % [cname, int(sub["months_left"]), status]
			drawer_content.add_child(st_lbl)

	var nl := Label.new(); nl.text = "Generate New Global Basin"
	nl.add_theme_color_override("font_color", Color("#34d399"))
	drawer_content.add_child(nl)

	var nh := HBoxContainer.new(); nh.add_theme_constant_override("separation", 6)
	drawer_content.add_child(nh)
	var bp := _btn("Terrain: %s" % _ng_preset.capitalize(), Color(0.11, 0.17, 0.28, 0.92), 40, 13)
	bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp.pressed.connect(func():
		var arr := ["balanced", "highland", "archipelago"]
		_ng_preset = arr[(arr.find(_ng_preset) + 1) % arr.size()]
		rebuild_drawer()
	)
	nh.add_child(bp)

	var be := _btn("Start Era: %d" % _ng_era, Color(0.11, 0.17, 0.28, 0.92), 40, 13)
	be.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	be.pressed.connect(func():
		_ng_era = (_ng_era % 5) + 1
		rebuild_drawer()
	)
	nh.add_child(be)

	var bd := _btn("AI: %d · %s" % [_ng_ai_count, _ng_ai_diff.capitalize()], Color(0.11, 0.17, 0.28, 0.92), 40, 13)
	bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bd.pressed.connect(func():
		var diffs := ["passive", "balanced", "aggressive", "cutthroat"]
		_ng_ai_diff = diffs[(diffs.find(_ng_ai_diff) + 1) % diffs.size()]
		rebuild_drawer()
	)
	nh.add_child(bd)

	var b_new := _btn("🌐 Start New Global Map", Color("#059669"), 44, 14)
	b_new.pressed.connect(func():
		close_drawer()
		new_game_requested.emit({"seed": randi() % 900000 + 100000, "preset": _ng_preset, "start_era": _ng_era, "ai_count": _ng_ai_count, "ai_difficulty": _ng_ai_diff})
	)
	drawer_content.add_child(b_new)

	var gl := Label.new(); gl.text = "Global Wire Feed"
	gl.add_theme_color_override("font_color", Color("#93c5fd"))
	drawer_content.add_child(gl)
	for item in engine.state["news"].slice(0, 6):
		var l := Label.new()
		l.text = "[%s] %s" % [item["date"], Msg.text(item["code"], item["args"])]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 13)
		drawer_content.add_child(l)

func _show_dilemma(d: Dictionary) -> void:
	dilemma_title.text = "⚡ %s" % d["title"]
	dilemma_body.text = d["body"]
	for c in dilemma_choices.get_children():
		c.queue_free()
	for ch in d["choices"]:
		var cid: String = ch["id"]
		var b := _btn(ch["label"], Color("#0284c7"), 44, 14)
		b.pressed.connect(func():
			var r := engine.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": cid})
			dilemma_modal.visible = false
			show_toast(r["message"])
		)
		dilemma_choices.add_child(b)
	dilemma_modal.visible = true

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false
