# TRANSIT APEX — Code Bundle 3/3: Mobile-First Precision UX HUD, 1st-Person 3D Leather Cab Sub-Game, Procedural Audio & Main Controller

> Auto-generated verbatim from repository `khrias86-oss/transit-apex-godot` (`main`) for external AI code auditing.

## Included Files

- `scripts/ui/hud_controller.gd` (1351 lines)
- `scripts/ui/minimap_control.gd` (89 lines)
- `scripts/subgame/driving_subgame_base.gd` (41 lines)
- `scripts/subgame/cab_driving_3d.gd` (490 lines)
- `scripts/audio/audio_manager.gd` (132 lines)
- `scripts/main.gd` (638 lines)

---


## FILE: `scripts/ui/hud_controller.gd`

```gdscript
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
	engine.news_posted.connect(func(item: Dictionary): show_toast("📰 %s" % item["title"]))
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
		var c_str: String = "%d %s" % [int(v["qty"]), v["cargo"]] if v["cargo"] != "" else "Empty"
		info.text = "%s · %s · Profit %s" % [v["name"], c_str, _fmt_money(int(v["total_profit"]))]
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
		l.text = "[%s] %s — %s" % [item["date"], item["title"], item["body"]]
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

```


## FILE: `scripts/ui/minimap_control.gd`

```gdscript
class_name MinimapControl
extends Control

signal map_jump_requested(grid_pos: Vector2)

var engine: TycoonEngine
var _refresh_accum: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(140, 140)
	mouse_filter = Control.MOUSE_FILTER_STOP

func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	queue_redraw()

func _process(delta: float) -> void:
	if engine == null or not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.22:
		_refresh_accum = 0.0
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if engine == null or engine.state.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_emit_jump(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_emit_jump(event.position)

func _emit_jump(local_pos: Vector2) -> void:
	var w: float = float(engine.state["width"])
	var h: float = float(engine.state["height"])
	var gx: float = clampf((local_pos.x / maxf(1.0, size.x)) * w, 0.0, w - 1.0)
	var gy: float = clampf((local_pos.y / maxf(1.0, size.y)) * h, 0.0, h - 1.0)
	map_jump_requested.emit(Vector2(gx, gy))

func _draw() -> void:
	if engine == null or engine.state.is_empty():
		return
	var gw: int = int(engine.state["width"])
	var gh: int = int(engine.state["height"])
	var cw: float = size.x / float(gw)
	var ch: float = size.y / float(gh)
	var tiles: Array = engine.state["tiles"]

	# 1. Terrain & Infrastructure Base
	for y in range(gh):
		for x in range(gw):
			var t: Dictionary = tiles[y * gw + x]
			var col := Color("#3d6e43")
			match String(t["terrain"]):
				"water": col = Color("#12395b")
				"coast": col = Color("#757153")
				"forest": col = Color("#244f2c")
				"hill": col = Color("#58674b")
				"mountain": col = Color("#7c7974")

			if t["rail_owner"] != "":
				col = Color("#38bdf8") if t["rail_owner"] == "player" else Color("#f87171")
			elif t["road_owner"] != "":
				col = Color("#94a3b8")
			if bool(t["damaged"]):
				col = Color("#ef4444")

			draw_rect(Rect2(float(x) * cw, float(y) * ch, cw + 0.6, ch + 0.6), col)

	# 2. Industries (Amber Markers)
	for ind in engine.state["industries"]:
		var px: float = (float(ind["x"]) + 0.5) * cw
		var py: float = (float(ind["y"]) + 0.5) * ch
		var owned: bool = int(ind["owner_shares"].get("player", 0)) > 0
		draw_rect(Rect2(px - 2.2, py - 2.2, 4.4, 4.4), Color("#fbbf24") if owned else Color("#cbd5e1"))

	# 3. Global Cities (Bright Ringed Dots)
	for tw in engine.state["towns"]:
		var px: float = (float(tw["x"]) + 0.5) * cw
		var py: float = (float(tw["y"]) + 0.5) * ch
		draw_circle(Vector2(px, py), 3.8, Color("#0f172a"))
		draw_circle(Vector2(px, py), 2.8, Color("#f8fafc"))

	# 4. Live Moving Vehicles (Glowing Cyan/Gold Dots)
	for v in engine.state["vehicles"]:
		var px: float = (float(v["x"]) + 0.5) * cw
		var py: float = (float(v["y"]) + 0.5) * ch
		var vcol: Color = Color("#fde047") if v["owner_id"] == "player" else Color("#fb7185")
		draw_circle(Vector2(px, py), 2.5, vcol)

```


## FILE: `scripts/subgame/driving_subgame_base.gd`

```gdscript
class_name DrivingSubGameBase
extends Node

# ==============================================================================
# TRANSIT APEX — Extensible Direct-Driving Sub-Game Plugin Architecture
# ==============================================================================
# Any future specialized simulator (Realistic Train Cab Sim, Highway Truck Sim,
# Container Ship Bridge Sim, Jet Cockpit Flight Sim, Hyperloop Telemetry Pod)
# simply extends DrivingSubGameBase and implements start_session / stop_session!

signal session_started(vehicle_data: Dictionary)
signal session_telemetry(telemetry: Dictionary)
signal session_completed(result: Dictionary)

var is_active: bool = false
var active_vehicle: Dictionary = {}
var active_route: Dictionary = {}

func get_plugin_id() -> String:
	return "base_driving_plugin"

func supports_mode(_mode: String) -> bool:
	return true

func start_session(_vehicle: Dictionary, _route: Dictionary, _curve: Curve3D, _camera: Camera3D) -> void:
	is_active = true
	active_vehicle = _vehicle
	active_route = _route
	session_started.emit(_vehicle)

func set_throttle(_val: float) -> void:
	pass

func set_brake(_val: float) -> void:
	pass

func trigger_horn() -> void:
	pass

func finish_and_exit() -> void:
	is_active = false

```


## FILE: `scripts/subgame/cab_driving_3d.gd`

```gdscript
class_name CabDriving3D
extends DrivingSubGameBase

# Next-Gen Photorealistic 1st-Person 3D Locomotive Cab Simulator
# - Stitched Perforated Luxury Leather Cowl & Side Consoles (veh_interior_leather_*)
# - Brushed Anodized Titanium Deck (cab_metal_*) + Anisotropic Machined Chrome Controllers
# - 100% ROUND Circular Alpha-Cutout Backlit Glass Gauges (Speedometer 0..320 km/h & BAR)
# - Real-Time Optical Side-View Wing Mirrors & Overhead Rear-View Mirror (SSR + ReflectionProbe!)
# - Reflective Anti-Glare Windshield Glass Pane + Articulated Dual Wipers
# - Working Dynamic Cockpit Lights: Dual Forward Volumetric SpotLight3D High-Beam Headlights,
#   Ambient Instrument Console OmniLight3D Spill, & Live Reactive ATP/Traction/Brake/Horn LEDs!

signal horn_blasted()

var _curve: Curve3D
var _camera: Camera3D
var _cab_root: Node3D
var _throttle_lever: Node3D
var _brake_lever: Node3D
var _speed_needle: Node3D
var _press_needle: Node3D
var _wiper_l: Node3D
var _wiper_r: Node3D
var _cab_spot_l: SpotLight3D
var _cab_spot_r: SpotLight3D
var _cab_console_glow: OmniLight3D
var _led_traction_mat: StandardMaterial3D
var _led_brake_mat: StandardMaterial3D
var _led_warn_mat: StandardMaterial3D

var _distance_m: float = 0.0
var _total_len: float = 10.0
var _speed_mps: float = 0.0
var _max_kmh: float = 140.0
var _throttle: float = 0.45
var _brake: float = 0.0
var _direction: float = 1.0
var _horn_timer: float = 0.0
var _rain_wipers: bool = false

var _elapsed: float = 0.0
var _safe_ticks: int = 0
var _total_ticks: int = 0
var _distance_driven: float = 0.0

func get_plugin_id() -> String:
	return "transit_apex_3d_cab_v4_nextgen_pbr"

func set_rain_mode(active: bool) -> void:
	_rain_wipers = active

func start_session(vehicle: Dictionary, route: Dictionary, curve: Curve3D, camera: Camera3D) -> void:
	super.start_session(vehicle, route, curve, camera)
	_curve = curve
	_camera = camera
	_total_len = maxf(6.0, curve.get_baked_length())
	_distance_m = minf(2.4, _total_len * 0.12)
	_direction = 1.0
	_speed_mps = 2.6
	_throttle = 0.50
	_brake = 0.0
	_elapsed = 0.0
	_safe_ticks = 0
	_total_ticks = 0
	_distance_driven = 0.0

	var spec: Dictionary = GameData.get_vehicle_spec(vehicle["spec_id"])
	_max_kmh = float(spec.get("max_kmh", 140))

	_build_3d_cockpit_interior()

func _build_3d_cockpit_interior() -> void:
	_destroy_cockpit()
	if _camera == null:
		return

	_cab_root = Node3D.new()
	_cab_root.name = "Physical3DCabInterior"
	_camera.add_child(_cab_root)

	# 1. Load Studio Baked Cockpit Metal, Perforated Leather & Circular Glass Instrument Maps!
	var tex_metal_alb: Texture2D = load("res://assets/textures/cab_metal_albedo.png")
	var tex_metal_nrm: Texture2D = load("res://assets/textures/cab_metal_normal.png")
	var tex_metal_rgh: Texture2D = load("res://assets/textures/cab_metal_roughness.png")
	var tex_leather_alb: Texture2D = load("res://assets/textures/veh_interior_leather_albedo.png")
	var tex_leather_nrm: Texture2D = load("res://assets/textures/veh_interior_leather_normal.png")
	var tex_leather_rgh: Texture2D = load("res://assets/textures/veh_interior_leather_roughness.png")
	var tex_speedo: Texture2D = load("res://assets/textures/cab_speedo_dial.png")
	var tex_press: Texture2D = load("res://assets/textures/cab_pressure_dial.png")
	var tex_mfd: Texture2D = load("res://assets/textures/cab_mfd_screen.png")

	var mat_console := StandardMaterial3D.new()
	mat_console.albedo_texture = tex_metal_alb
	mat_console.albedo_color = Color("#748190")
	mat_console.normal_enabled = true; mat_console.normal_texture = tex_metal_nrm; mat_console.normal_scale = 1.45
	mat_console.roughness_texture = tex_metal_rgh; mat_console.roughness = 0.36; mat_console.metallic = 0.78
	mat_console.anisotropy_enabled = true; mat_console.anisotropy = 0.55
	mat_console.clearcoat_enabled = true; mat_console.clearcoat = 0.45; mat_console.clearcoat_roughness = 0.14
	mat_console.uv1_triplanar = true; mat_console.uv1_scale = Vector3(2.8, 2.8, 2.8)

	# Perforated Stitched Luxury Leather Cowl & Bolster Trim!
	var mat_leather := StandardMaterial3D.new()
	mat_leather.albedo_texture = tex_leather_alb
	mat_leather.normal_enabled = true; mat_leather.normal_texture = tex_leather_nrm; mat_leather.normal_scale = 1.65
	mat_leather.roughness_texture = tex_leather_rgh; mat_leather.roughness = 0.62; mat_leather.metallic = 0.08
	mat_leather.clearcoat_enabled = true; mat_leather.clearcoat = 0.25; mat_leather.clearcoat_roughness = 0.32
	mat_leather.uv1_triplanar = true; mat_leather.uv1_scale = Vector3(3.2, 3.2, 3.2)

	var mat_rubber := StandardMaterial3D.new()
	mat_rubber.albedo_color = Color("#141922"); mat_rubber.roughness = 0.84; mat_rubber.metallic = 0.10

	# Anisotropic Machined Chrome & Optical Side-View Mirror Surface!
	var mat_chrome := StandardMaterial3D.new()
	mat_chrome.albedo_color = Color("#e2ebf5"); mat_chrome.roughness = 0.10; mat_chrome.metallic = 0.96
	mat_chrome.anisotropy_enabled = true; mat_chrome.anisotropy = 0.78
	mat_chrome.clearcoat_enabled = true; mat_chrome.clearcoat = 0.88; mat_chrome.clearcoat_roughness = 0.04

	var mat_mirror := StandardMaterial3D.new()
	mat_mirror.albedo_color = Color("#f2f8ff"); mat_mirror.roughness = 0.012; mat_mirror.metallic = 1.0
	mat_mirror.clearcoat_enabled = true; mat_mirror.clearcoat = 1.0; mat_mirror.clearcoat_roughness = 0.01

	# Ultra-Subtle Glossy Clearcoat Windshield & Gauge Cover Glass!
	var mat_windshield := StandardMaterial3D.new()
	mat_windshield.albedo_color = Color(0.76, 0.90, 1.0, 0.055)
	mat_windshield.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_windshield.roughness = 0.02; mat_windshield.metallic = 0.65
	mat_windshield.clearcoat_enabled = true; mat_windshield.clearcoat = 1.0; mat_windshield.clearcoat_roughness = 0.015

	var mat_cyan_alloy := StandardMaterial3D.new()
	mat_cyan_alloy.albedo_color = Color("#0284c7"); mat_cyan_alloy.roughness = 0.20; mat_cyan_alloy.metallic = 0.74
	mat_cyan_alloy.clearcoat_enabled = true; mat_cyan_alloy.clearcoat = 0.90; mat_cyan_alloy.clearcoat_roughness = 0.06

	var mat_red_alloy := StandardMaterial3D.new()
	mat_red_alloy.albedo_color = Color("#dc2626"); mat_red_alloy.roughness = 0.22; mat_red_alloy.metallic = 0.64
	mat_red_alloy.clearcoat_enabled = true; mat_red_alloy.clearcoat = 0.90; mat_red_alloy.clearcoat_roughness = 0.06

	# 100% ROUND Circular Alpha-Cutout Glass Instrument Dials (ZERO Square Corners!)
	var mat_speedo := StandardMaterial3D.new()
	mat_speedo.albedo_texture = tex_speedo
	mat_speedo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_speedo.alpha_scissor_threshold = 0.35
	mat_speedo.emission_enabled = true; mat_speedo.emission_texture = tex_speedo
	mat_speedo.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_speedo.emission = Color("#ffffff"); mat_speedo.emission_energy_multiplier = 1.18
	mat_speedo.roughness = 0.06; mat_speedo.clearcoat_enabled = true; mat_speedo.clearcoat = 1.0; mat_speedo.clearcoat_roughness = 0.02

	var mat_press := StandardMaterial3D.new()
	mat_press.albedo_texture = tex_press
	mat_press.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_press.alpha_scissor_threshold = 0.35
	mat_press.emission_enabled = true; mat_press.emission_texture = tex_press
	mat_press.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_press.emission = Color("#ffffff"); mat_press.emission_energy_multiplier = 1.14
	mat_press.roughness = 0.06; mat_press.clearcoat_enabled = true; mat_press.clearcoat = 1.0; mat_press.clearcoat_roughness = 0.02

	var mat_mfd := StandardMaterial3D.new()
	mat_mfd.albedo_texture = tex_mfd
	mat_mfd.emission_enabled = true; mat_mfd.emission_texture = tex_mfd
	mat_mfd.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_mfd.emission = Color("#ffffff"); mat_mfd.emission_energy_multiplier = 1.24
	mat_mfd.roughness = 0.42; mat_mfd.clearcoat_enabled = true; mat_mfd.clearcoat = 0.14; mat_mfd.clearcoat_roughness = 0.22

	var mat_needle_o := StandardMaterial3D.new()
	mat_needle_o.albedo_color = Color("#fb923c"); mat_needle_o.emission_enabled = true
	mat_needle_o.emission = Color("#f97316"); mat_needle_o.emission_energy_multiplier = 2.8

	var mat_needle_g := StandardMaterial3D.new()
	mat_needle_g.albedo_color = Color("#34d399"); mat_needle_g.emission_enabled = true
	mat_needle_g.emission = Color("#10b981"); mat_needle_g.emission_energy_multiplier = 2.6

	var mat_led_atp := StandardMaterial3D.new()
	mat_led_atp.albedo_color = Color("#22c55e"); mat_led_atp.emission_enabled = true
	mat_led_atp.emission = Color("#22c55e"); mat_led_atp.emission_energy_multiplier = 2.4

	_led_traction_mat = StandardMaterial3D.new()
	_led_traction_mat.albedo_color = Color("#38bdf8"); _led_traction_mat.emission_enabled = true
	_led_traction_mat.emission = Color("#0ea5e9"); _led_traction_mat.emission_energy_multiplier = 2.2

	_led_brake_mat = StandardMaterial3D.new()
	_led_brake_mat.albedo_color = Color("#475569"); _led_brake_mat.emission_enabled = true
	_led_brake_mat.emission = Color("#ef4444"); _led_brake_mat.emission_energy_multiplier = 0.25

	_led_warn_mat = StandardMaterial3D.new()
	_led_warn_mat.albedo_color = Color("#fbbf24"); _led_warn_mat.emission_enabled = true
	_led_warn_mat.emission = Color("#f59e0b"); _led_warn_mat.emission_energy_multiplier = 0.50

	# 2. Sculpted Multi-Tier Brushed Titanium Desk & Stitched Perforated Leather Glare-Shield Brow
	_box(_cab_root, Vector3(1.96, 0.24, 0.50), Vector3(0.0, -0.455, -0.84), mat_console)
	# Sleek beveled stitched-leather glare-shield brow (ZERO dial occlusion!)
	var cowl_main := _box(_cab_root, Vector3(1.06, 0.026, 0.16), Vector3(0.0, -0.140, -0.94), mat_leather)
	cowl_main.rotation.x = -0.06
	_box(_cab_root, Vector3(0.98, 0.015, 0.06), Vector3(0.0, -0.125, -0.95), mat_leather)
	_box(_cab_root, Vector3(1.06, 0.006, 0.011), Vector3(0.0, -0.145, -0.858), mat_chrome) # Brushed chrome lip trim
	for vx in [-0.30, -0.10, 0.10, 0.30]:
		_box(_cab_root, Vector3(0.14, 0.008, 0.032), Vector3(vx, -0.122, -0.96), mat_rubber)
	# Padded Stitched Leather Left & Right Engineer Armrest Bolsters
	_box(_cab_root, Vector3(0.24, 0.06, 0.34), Vector3(-0.78, -0.34, -0.74), mat_leather)
	_box(_cab_root, Vector3(0.24, 0.06, 0.34), Vector3(0.78, -0.34, -0.74), mat_leather)

	# Recessed Angled Instrument Panel Backplate (100% unobstructed between leather brow & dual thumb pods!)
	var panel := Node3D.new()
	panel.position = Vector3(0.0, -0.256, -0.86)
	panel.rotation.x = -0.30
	_cab_root.add_child(panel)
	_box(panel, Vector3(0.96, 0.210, 0.036), Vector3(0.0, 0.0, -0.020), mat_console)
	_box(panel, Vector3(0.026, 0.214, 0.068), Vector3(-0.48, 0.0, 0.004), mat_leather)
	_box(panel, Vector3(0.026, 0.214, 0.068), Vector3(0.48, 0.0, 0.004), mat_leather)

	# 3. Precision High-Res ETCS Digital MFD Display (Center)
	_box(panel, Vector3(0.352, 0.170, 0.016), Vector3(0.01, 0.006, 0.003), mat_rubber)
	_box(panel, Vector3(0.360, 0.178, 0.008), Vector3(0.01, 0.006, -0.001), mat_chrome)
	_quad(panel, 0.334, 0.156, Vector3(0.01, 0.006, 0.013), mat_mfd)

	# 4. Left 100% ROUND Analog Speedometer (0..320 km/h) in Machined Anisotropic Chrome Ring!
	var sp_bezel := _cyl(panel, 0.084, 0.090, 0.024, Vector3(-0.275, 0.004, 0.005), mat_chrome, 40)
	sp_bezel.rotation.x = PI * 0.5
	var sp_rim := _cyl(panel, 0.078, 0.078, 0.026, Vector3(-0.275, 0.004, 0.006), mat_rubber, 36)
	sp_rim.rotation.x = PI * 0.5
	_quad(panel, 0.152, 0.152, Vector3(-0.275, 0.004, 0.020), mat_speedo)
	_speed_needle = Node3D.new()
	_speed_needle.position = Vector3(-0.275, 0.004, 0.024)
	panel.add_child(_speed_needle)
	_box(_speed_needle, Vector3(0.006, 0.055, 0.004), Vector3(0.0, 0.022, 0.0), mat_needle_o)
	var cap_s := _cyl(_speed_needle, 0.011, 0.011, 0.009, Vector3.ZERO, mat_chrome, 16)
	cap_s.rotation.x = PI * 0.5

	# 5. Right 100% ROUND Brake Pipe / Traction Gauge (BAR · kN) in Machined Chrome Ring!
	var pr_bezel := _cyl(panel, 0.068, 0.073, 0.024, Vector3(0.272, 0.018, 0.005), mat_chrome, 36)
	pr_bezel.rotation.x = PI * 0.5
	var pr_rim := _cyl(panel, 0.062, 0.062, 0.026, Vector3(0.272, 0.018, 0.006), mat_rubber, 32)
	pr_rim.rotation.x = PI * 0.5
	_quad(panel, 0.122, 0.122, Vector3(0.272, 0.018, 0.020), mat_press)
	_press_needle = Node3D.new()
	_press_needle.position = Vector3(0.272, 0.018, 0.024)
	panel.add_child(_press_needle)
	_box(_press_needle, Vector3(0.005, 0.043, 0.004), Vector3(0.0, 0.016, 0.0), mat_needle_g)
	var cap_p := _cyl(_press_needle, 0.009, 0.009, 0.009, Vector3.ZERO, mat_chrome, 14)
	cap_p.rotation.x = PI * 0.5

	# 6. Live Working Reactive Cockpit Annunciator LEDs (ATP, TRACTION, AIR BRAKE, HORN/WARN!)
	var led_mats: Array[StandardMaterial3D] = [mat_led_atp, _led_traction_mat, _led_brake_mat, _led_warn_mat]
	for li in range(4):
		var lx: float = 0.214 + float(li) * 0.036
		_box(panel, Vector3(0.026, 0.016, 0.006), Vector3(lx, -0.072, 0.006), mat_chrome) # Chrome bezel
		_box(panel, Vector3(0.022, 0.012, 0.009), Vector3(lx, -0.072, 0.009), led_mats[li])

	# Toggle Switch Bank + Radio Handset + Red Emergency Stop Mushroom!
	for si in range(4):
		var sx: float = -0.425 + float(si) * 0.024
		var sw := _cyl(panel, 0.004, 0.005, 0.022, Vector3(sx, -0.062, 0.012), mat_chrome, 10)
		sw.rotation.x = 0.72
	# Coiled Cab Radio Handset on left bolster
	_box(_cab_root, Vector3(0.048, 0.032, 0.145), Vector3(-0.68, -0.32, -0.70), mat_rubber)
	_box(_cab_root, Vector3(0.036, 0.008, 0.040), Vector3(-0.68, -0.30, -0.66), mat_led_atp)
	# Red Emergency Mushroom Stop Switch on right deck
	_cyl(_cab_root, 0.028, 0.030, 0.015, Vector3(0.41, -0.335, -0.71), mat_chrome, 18)
	_cyl(_cab_root, 0.022, 0.019, 0.017, Vector3(0.41, -0.320, -0.71), mat_red_alloy, 18)

	# 7. Structural A-Pillars + Chrome Grab Handles + Overhead Rear-View Mirror & Exterior Optical Wing Mirrors!
	var lp := _box(_cab_root, Vector3(0.050, 1.12, 0.060), Vector3(-0.78, 0.16, -0.88), mat_console)
	lp.rotation.z = -0.09
	var rp := _box(_cab_root, Vector3(0.050, 1.12, 0.060), Vector3(0.78, 0.16, -0.88), mat_console)
	rp.rotation.z = 0.09
	_box(_cab_root, Vector3(1.68, 0.062, 0.13), Vector3(0.0, 0.56, -0.86), mat_console)
	# Overhead Interior Rear-View Mirror (True Optical Mirror Glass clearly visible below top bar!)
	_box(_cab_root, Vector3(0.016, 0.06, 0.016), Vector3(0.0, 0.51, -0.86), mat_chrome)
	var rvm := _box(_cab_root, Vector3(0.22, 0.058, 0.022), Vector3(0.0, 0.47, -0.84), mat_rubber)
	rvm.rotation.x = 0.12
	var rvm_glass := _quad(_cab_root, 0.20, 0.046, Vector3(0.0, 0.468, -0.827), mat_mirror)
	rvm_glass.rotation.x = 0.12

	# REAL Exterior Optical Side-View Wing Mirrors mounted visibly outside both A-Pillars!
	for side_s in [-1.0, 1.0]:
		var mx: float = side_s * 0.72
		_box(_cab_root, Vector3(0.09, 0.016, 0.018), Vector3(side_s * 0.75, 0.05, -0.92), mat_chrome)
		var m_shell := _box(_cab_root, Vector3(0.075, 0.165, 0.032), Vector3(mx, 0.05, -0.94), mat_console)
		m_shell.rotation.y = side_s * -0.22
		var m_face := _quad(m_shell, 0.064, 0.150, Vector3(0.0, 0.0, 0.018), mat_mirror)
		m_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Subtle Reflective Anti-Glare Panoramic Windshield Glass Pane!
	var ws := _quad(_cab_root, 1.62, 0.78, Vector3(0.0, 0.22, -0.96), mat_windshield)
	ws.rotation.x = -0.14

	# Chrome Vertical Engineer Grab Handles on both A-Pillars
	var gl := _cyl(_cab_root, 0.010, 0.010, 0.28, Vector3(-0.72, 0.06, -0.84), mat_chrome, 12)
	gl.rotation.z = -0.09
	var gr := _cyl(_cab_root, 0.010, 0.010, 0.28, Vector3(0.72, 0.06, -0.84), mat_chrome, 12)
	gr.rotation.z = 0.09

	# 8. Precision Machined Slotted Lever Quadrant Housings (Left Throttle / Right Air-Brake)
	for qx in [-0.56, 0.56]:
		_box(_cab_root, Vector3(0.095, 0.044, 0.21), Vector3(qx, -0.325, -0.78), mat_console)
		_box(_cab_root, Vector3(0.024, 0.048, 0.170), Vector3(qx, -0.322, -0.78), mat_rubber)
		_box(_cab_root, Vector3(0.100, 0.008, 0.214), Vector3(qx, -0.303, -0.78), mat_chrome)

	_throttle_lever = Node3D.new(); _throttle_lever.position = Vector3(-0.56, -0.315, -0.78); _cab_root.add_child(_throttle_lever)
	_cyl(_throttle_lever, 0.010, 0.015, 0.160, Vector3(0.0, 0.080, 0.0), mat_chrome, 16)
	var t_core := _cyl(_throttle_lever, 0.021, 0.021, 0.122, Vector3(0.0, 0.165, 0.0), mat_cyan_alloy, 20)
	t_core.rotation.z = PI * 0.5
	for tx in [-0.061, 0.061]:
		var tc := _cyl(_throttle_lever, 0.023, 0.023, 0.015, Vector3(tx, 0.165, 0.0), mat_chrome, 18)
		tc.rotation.z = PI * 0.5

	_brake_lever = Node3D.new(); _brake_lever.position = Vector3(0.56, -0.315, -0.78); _cab_root.add_child(_brake_lever)
	_cyl(_brake_lever, 0.010, 0.015, 0.160, Vector3(0.0, 0.080, 0.0), mat_chrome, 16)
	var b_core := _cyl(_brake_lever, 0.021, 0.021, 0.122, Vector3(0.0, 0.165, 0.0), mat_red_alloy, 20)
	b_core.rotation.z = PI * 0.5
	for bx in [-0.061, 0.061]:
		var bc := _cyl(_brake_lever, 0.023, 0.023, 0.015, Vector3(bx, 0.165, 0.0), mat_chrome, 18)
		bc.rotation.z = PI * 0.5

	# Articulated Dual Windshield Wipers
	_wiper_l = Node3D.new(); _wiper_l.position = Vector3(-0.34, -0.145, -1.00); _cab_root.add_child(_wiper_l)
	_box(_wiper_l, Vector3(0.009, 0.25, 0.009), Vector3(0.0, 0.115, 0.0), mat_rubber)
	_wiper_l.rotation.z = 1.44
	_wiper_r = Node3D.new(); _wiper_r.position = Vector3(0.34, -0.145, -1.00); _cab_root.add_child(_wiper_r)
	_box(_wiper_r, Vector3(0.009, 0.25, 0.009), Vector3(0.0, 0.115, 0.0), mat_rubber)
	_wiper_r.rotation.z = 1.44

	# 9. REAL WORKING DYNAMIC CAB LIGHTING (Forward Dual High-Beam SpotLights + Off-Axis Console Ambient Glow!)
	_cab_console_glow = OmniLight3D.new()
	_cab_console_glow.position = Vector3(-0.32, 0.14, -0.52)
	_cab_console_glow.light_color = Color("#9bd8ff")
	_cab_console_glow.light_energy = 0.34
	_cab_console_glow.omni_range = 1.85
	_cab_root.add_child(_cab_console_glow)

	for lx in [-0.36, 0.36]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(lx, -0.42, -1.25)
		sp.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
		sp.light_color = Color("#eef8ff")
		sp.light_energy = 2.4
		sp.light_volumetric_fog_energy = 2.2
		sp.spot_range = 34.0
		sp.spot_angle = 26.0
		sp.shadow_enabled = false
		_cab_root.add_child(sp)
		if lx < 0.0: _cab_spot_l = sp
		else: _cab_spot_r = sp

func _quad(parent: Node3D, w: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(w, h)
	mi.mesh = qm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

func _destroy_cockpit() -> void:
	if is_instance_valid(_cab_root):
		_cab_root.queue_free()
	_cab_root = null
	_cab_spot_l = null
	_cab_spot_r = null
	_cab_console_glow = null
	_led_traction_mat = null
	_led_brake_mat = null
	_led_warn_mat = null

func set_throttle(val: float) -> void:
	_throttle = clampf(val, 0.0, 1.0)
	if _throttle > 0.05: _brake = 0.0

func set_brake(val: float) -> void:
	_brake = clampf(val, 0.0, 1.0)
	if _brake > 0.05: _throttle = 0.0

func trigger_horn() -> void:
	if _horn_timer <= 0.05:
		horn_blasted.emit()
	_horn_timer = 0.65

func _process(delta: float) -> void:
	if not is_active or _curve == null or _camera == null:
		return

	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		_throttle = clampf(_throttle + delta * 0.85, 0.0, 1.0); _brake = 0.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		_brake = clampf(_brake + delta * 1.2, 0.0, 1.0); _throttle = maxf(0.0, _throttle - delta * 1.4)
	if Input.is_key_pressed(KEY_SPACE):
		trigger_horn()

	_elapsed += delta
	_horn_timer = maxf(0.0, _horn_timer - delta)

	var p_now: Vector3 = _curve.sample_baked(_distance_m)
	var p_next: Vector3 = _curve.sample_baked(clampf(_distance_m + 0.9 * _direction, 0.0, _total_len))
	var delta_p: Vector3 = p_next - p_now
	var grade: float = clampf(delta_p.y / maxf(0.25, delta_p.length()), -0.35, 0.35)

	var max_world_mps: float = clampf(_max_kmh / 18.0, 4.2, 16.5)
	var accel: float = (_throttle * 4.8) - (_brake * 8.0) - (grade * 5.0) - (_speed_mps * 0.16)
	_speed_mps = clampf(_speed_mps + accel * delta, 0.0, max_world_mps)

	var step_d: float = _speed_mps * delta
	_distance_m += step_d * _direction
	_distance_driven += step_d

	if _distance_m >= _total_len - 0.35:
		_distance_m = _total_len - 0.35; _direction = -1.0; _speed_mps *= 0.25
	elif _distance_m <= 0.35:
		_distance_m = 0.35; _direction = 1.0; _speed_mps *= 0.25

	var cam_pos: Vector3 = _curve.sample_baked(_distance_m) + Vector3(0.0, 1.44, 0.0)
	var look_ahead: Vector3 = _curve.sample_baked(clampf(_distance_m + 5.2 * _direction, 0.0, _total_len)) + Vector3(0.0, 0.88, 0.0)
	cam_pos.y += sin(_elapsed * 26.0) * 0.005 * clampf(_speed_mps / 6.0, 0.0, 1.0)
	_camera.global_position = cam_pos
	if cam_pos.distance_squared_to(look_ahead) > 0.01:
		_camera.look_at(look_ahead, Vector3.UP)

	var kmh: float = (_speed_mps / max_world_mps) * _max_kmh
	var speed_limit: float = _max_kmh * (0.74 if absf(grade) > 0.06 else 0.92)
	var is_over: bool = kmh > speed_limit + 8.0

	if is_instance_valid(_throttle_lever):
		_throttle_lever.rotation.x = lerpf(0.38, -0.58, _throttle)
	if is_instance_valid(_brake_lever):
		_brake_lever.rotation.x = lerpf(0.38, -0.55, _brake)
	if is_instance_valid(_speed_needle):
		_speed_needle.rotation.z = lerpf(2.35, -2.35, clampf(kmh / 320.0, 0.0, 1.0))
	if is_instance_valid(_press_needle):
		var bar_val: float = clampf(0.55 + _throttle * 0.35 - _brake * 0.45, 0.05, 0.95)
		_press_needle.rotation.z = lerpf(2.35, -2.35, bar_val)
	if _rain_wipers and is_instance_valid(_wiper_l) and is_instance_valid(_wiper_r):
		var sweep: float = 0.45 + 0.80 * sin(_elapsed * 4.2)
		_wiper_l.rotation.z = sweep; _wiper_r.rotation.z = sweep

	# Live Functional Cockpit LED & Ambient Lighting Feedback!
	if _led_traction_mat:
		_led_traction_mat.emission_energy_multiplier = 0.35 + _throttle * 3.0
	if _led_brake_mat:
		_led_brake_mat.albedo_color = Color("#ef4444") if _brake > 0.05 else Color("#334155")
		_led_brake_mat.emission_energy_multiplier = 3.2 if _brake > 0.05 else 0.15
	if _led_warn_mat:
		var pulse: float = 1.0 if sin(_elapsed * 14.0) > 0.0 else 0.2
		if is_over:
			_led_warn_mat.emission = Color("#ef4444")
			_led_warn_mat.emission_energy_multiplier = 3.4 * pulse
		elif _horn_timer > 0.0:
			_led_warn_mat.emission = Color("#fbbf24")
			_led_warn_mat.emission_energy_multiplier = 3.2
		else:
			_led_warn_mat.emission = Color("#f59e0b")
			_led_warn_mat.emission_energy_multiplier = 0.45

	_total_ticks += 1
	if not is_over and kmh > 10.0:
		_safe_ticks += 1

	session_telemetry.emit({
		"kmh": int(round(kmh)),
		"limit_kmh": int(round(speed_limit)),
		"grade_pct": snappedf(grade * 100.0, 0.1),
		"throttle": _throttle,
		"brake": _brake,
		"progress": clampf(_distance_m / _total_len, 0.0, 1.0),
		"horn": _horn_timer > 0.0,
		"vehicle_name": active_vehicle.get("name", "Express Unit")
	})

func finish_and_exit() -> void:
	if not is_active:
		return
	is_active = false
	_destroy_cockpit()
	var safety_ratio: float = float(_safe_ticks) / float(maxi(1, _total_ticks))
	var bonus: int = int(clampf(_distance_driven * 450.0 * (0.65 + safety_ratio * 0.75), 8000.0, 145000.0))
	var boost: int = clampi(int(round(safety_ratio * 8.0)), 1, 8)
	session_completed.emit({
		"type": "COMPLETE_DRIVING_SESSION",
		"company_id": "player",
		"bonus_revenue": bonus,
		"rating_boost": boost,
		"summary": "Cab Drive Complete! Safety %d%% · Bonus +$%.1fK · Station Rating +%d" % [int(safety_ratio * 100.0), float(bonus) / 1000.0, boost]
	})

```


## FILE: `scripts/audio/audio_manager.gd`

```gdscript
class_name AudioManager
extends Node

# Zero-Dependency Procedural DSP Sound Synthesizer (Mac Metal & iPhone iOS Native)
# Pre-bakes crisp 16-bit PCM WAV buffers at startup so every build action, freight
# payout, IPO fanfare, and locomotive air-horn plays with zero latency!

const SAMPLE_RATE: int = 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var muted: bool = false

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_bake_all_sfx()

func _bake_all_sfx() -> void:
	_streams["ui_click"] = _synth_tones([[740.0, 0.045, 0.35, "sine"]])
	_streams["build_rail"] = _synth_rail_clack()
	_streams["build_station"] = _synth_tones([
		[330.0, 0.08, 0.45, "tri"],
		[494.0, 0.09, 0.48, "tri"],
		[659.0, 0.14, 0.42, "sine"]
	])
	_streams["cash"] = _synth_tones([
		[987.77, 0.07, 0.42, "sine"],
		[1318.51, 0.16, 0.48, "sine"]
	])
	_streams["fanfare"] = _synth_tones([
		[523.25, 0.11, 0.45, "tri"],
		[659.25, 0.11, 0.45, "tri"],
		[783.99, 0.11, 0.48, "tri"],
		[1046.50, 0.28, 0.52, "sine"]
	])
	_streams["horn"] = _synth_train_horn()
	_streams["error"] = _synth_tones([
		[210.0, 0.10, 0.42, "saw"],
		[165.0, 0.14, 0.38, "saw"]
	])

func play(sfx_name: String, vol_db: float = -7.0, pitch: float = 1.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sfx_name]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
	_players[0].stream = _streams[sfx_name]
	_players[0].volume_db = vol_db
	_players[0].pitch_scale = pitch
	_players[0].play()

func _make_wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

func _synth_tones(notes: Array) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	for n in notes:
		var freq: float = float(n[0])
		var dur: float = float(n[1])
		var amp: float = float(n[2])
		var wave: String = String(n[3])
		var count: int = int(dur * float(SAMPLE_RATE))
		for i in range(count):
			var t: float = float(i) / float(SAMPLE_RATE)
			var u: float = float(i) / float(maxi(1, count))
			var env: float = minf(1.0, u * 18.0) * pow(maxf(0.0, 1.0 - u), 1.45)
			var ph: float = fmod(t * freq, 1.0)
			var s: float = 0.0
			if wave == "tri":
				s = 1.0 - 4.0 * absf(ph - 0.5)
			elif wave == "saw":
				s = 2.0 * ph - 1.0
			else:
				s = sin(TAU * freq * t)
			var sample_i: int = clampi(int(s * env * amp * 30000.0), -32767, 32767)
			pcm.append(sample_i & 0xFF)
			pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)

func _synth_rail_clack() -> AudioStreamWAV:
	var dur: float = 0.14
	var count: int = int(dur * float(SAMPLE_RATE))
	var pcm := PackedByteArray()
	var seed_v: int = 1337
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_v = (seed_v * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_v % 2000) / 1000.0) - 1.0
		var env1: float = exp(-t * 42.0)
		var env2: float = exp(-maxf(0.0, t - 0.055) * 48.0) if t >= 0.055 else 0.0
		var ring: float = sin(TAU * 420.0 * t) * 0.45 + sin(TAU * 890.0 * t) * 0.30 + noise * 0.25
		var s: float = ring * (env1 * 0.52 + env2 * 0.38)
		var sample_i: int = clampi(int(s * 28000.0), -32767, 32767)
		pcm.append(sample_i & 0xFF)
		pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)

func _synth_train_horn() -> AudioStreamWAV:
	# Authentic North-American / European Leslie 3-chime locomotive air-horn (D#4 + F#4 + B4)
	var dur: float = 0.65
	var count: int = int(dur * float(SAMPLE_RATE))
	var pcm := PackedByteArray()
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(maxi(1, count))
		var env: float = minf(1.0, u * 10.0) * minf(1.0, (1.0 - u) * 5.0)
		var f1: float = 311.13
		var f2: float = 369.99
		var f3: float = 493.88
		var s: float = (
			sin(TAU * f1 * t) * 0.42 + sin(TAU * f1 * 2.0 * t) * 0.14 +
			sin(TAU * f2 * t) * 0.34 + sin(TAU * f2 * 2.0 * t) * 0.11 +
			sin(TAU * f3 * t) * 0.28 + sin(TAU * f3 * 2.0 * t) * 0.08
		) * 0.52 * env
		var sample_i: int = clampi(int(s * 30000.0), -32767, 32767)
		pcm.append(sample_i & 0xFF)
		pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)

```


## FILE: `scripts/main.gd`

```gdscript
class_name MainController
extends Node3D

@onready var world_builder: WorldBuilder3D = $WorldBuilder3D
@onready var vehicle_manager: VehicleManager3D = $VehicleManager3D
@onready var camera_rig: CameraRig3D = $CameraRig3D
@onready var cab_driving: CabDriving3D = $CabDriving3D
@onready var hud: HudController = $HudController
@onready var audio_mgr: AudioManager = $AudioManager

var engine: TycoonEngine
var _sim_accum: float = 0.0
var _hud_accum: float = 0.0

# Mobile-First Precision A -> WP -> B Corridor Planner State
var _active_tool: String = "inspect"
var _path_start := Vector2i(-1, -1)
var _path_start_label: String = "Tap Map"
var _path_end := Vector2i(-1, -1)
var _path_end_label: String = "Tap Map"
var _path_waypoints: Array[Vector2i] = []
var _path_active_slot: String = "A" # "A" | "WP" | "B"
var _path_strategy: String = "balanced" # "balanced" | "direct" | "flat" | "manual"
var _pending_path_cmd: Dictionary = {}

# Optional CLI Showcase Mode (--demo-showcase) for recording AAA gameplay trailers
var _demo_mode: bool = false
var _demo_t: float = 0.0
var _demo_stage: int = 0
var _demo_st_a := Vector2i(-1, -1)
var _demo_st_b := Vector2i(-1, -1)
var _demo_wp := Vector2i(-1, -1)
var _demo_st_a_name: String = "Origin"
var _demo_st_b_name: String = "Dest"
var _demo_st_a_id: String = ""
var _demo_st_b_id: String = ""
var _demo_veh_id: String = ""

func _ready() -> void:
	_demo_mode = OS.get_cmdline_user_args().has("--demo-showcase")
	var start_cfg: Dictionary = {
		"seed": 202604,
		"width": 28,
		"height": 28,
		"preset": "highland" if _demo_mode else "balanced",
		"start_era": 3 if _demo_mode else 1,
		"ai_count": 2,
		"ai_difficulty": "balanced",
		"company_name": "Apex Global Transit"
	}
	engine = TycoonEngine.new(start_cfg)

	world_builder.bind_engine(engine)
	vehicle_manager.bind(engine, world_builder)
	camera_rig.set_world(world_builder)
	hud.bind_engine(engine)

	_connect_signals()
	_focus_first_city()

	if _demo_mode:
		engine.dispatch({"type": "SET_SPEED", "speed": 2})
		camera_rig._target_pitch = 0.42
		camera_rig.pitch = 0.42
		camera_rig._target_dist = 32.0
		camera_rig.distance = 32.0

func _connect_signals() -> void:
	engine.sfx_requested.connect(func(sfx: String): audio_mgr.play(sfx))
	engine.weather_changed.connect(func(w: String):
		cab_driving.set_rain_mode(w == "rain" or w == "storm")
		hud.show_toast("🌦 Weather shifted to %s" % w.capitalize())
	)

	# Camera & Tile Interaction
	camera_rig.tile_hovered.connect(_on_tile_hovered)
	camera_rig.tile_clicked.connect(_on_tile_clicked)
	camera_rig.tile_drag_start.connect(_on_tile_drag_start)
	camera_rig.tile_drag_move.connect(_on_tile_drag_move)
	camera_rig.tile_drag_end.connect(_on_tile_drag_end)

	# HUD & Precision Corridor Planner Signals
	hud.tool_selected.connect(_on_tool_selected)
	hud.build_confirmed.connect(_on_build_confirmed)
	hud.build_cancelled.connect(_on_build_cancelled)
	hud.planner_slot_selected.connect(_on_planner_slot_selected)
	hud.planner_strategy_changed.connect(_on_planner_strategy_changed)
	hud.planner_pop_waypoint.connect(_on_planner_pop_waypoint)
	hud.planner_swap_ab.connect(_on_planner_swap_ab)
	hud.planner_pick_anchor_requested.connect(_on_planner_pick_anchor)

	hud.undo_pressed.connect(func():
		audio_mgr.play("ui_click")
		hud.show_toast(engine.dispatch({"type": "UNDO"})["message"])
	)
	hud.speed_selected.connect(func(spd: int):
		audio_mgr.play("ui_click")
		engine.dispatch({"type": "SET_SPEED", "speed": spd})
		hud.refresh_top_hud()
	)
	hud.camera_zoom.connect(func(d: float): camera_rig.zoom_step(d))
	hud.camera_rotate.connect(func(dy: float): camera_rig.rotate_step(dy))
	hud.camera_tilt.connect(func(): camera_rig.tilt_step())
	hud.lighting_cycled.connect(func():
		audio_mgr.play("ui_click")
		var m := camera_rig.cycle_lighting_mode()
		hud.set_lighting_icon(m)
		hud.show_toast("Atmosphere: %s" % m.capitalize())
	)
	hud.pan_build_toggled.connect(func(enabled: bool): camera_rig.build_drag_enabled = enabled)
	hud.minimap_jump_requested.connect(func(gp: Vector2):
		audio_mgr.play("ui_click")
		camera_rig.focus_world_pos(world_builder.grid_to_world(gp.x, gp.y), camera_rig.distance)
	)
	hud.save_requested.connect(func():
		var res := engine.save_to_file()
		audio_mgr.play("ui_click")
		hud.show_toast(res["message"])
	)
	hud.load_requested.connect(func():
		var res := engine.load_from_file()
		audio_mgr.play("fanfare" if res["ok"] else "error")
		hud.show_toast(res["message"])
		hud.refresh_top_hud()
	)
	hud.mute_toggled.connect(func(m: bool): audio_mgr.muted = m)
	hud.new_game_requested.connect(func(cfg: Dictionary):
		engine.new_game(cfg)
		_focus_first_city()
		hud.refresh_top_hud()
		hud.show_toast("Generated new Global Basin!")
	)

	# 1st-Person 3D Cab Driving Sub-Game Wiring
	hud.drive_vehicle_requested.connect(_start_cab_driving)
	hud.driving_throttle_changed.connect(func(v: float): cab_driving.set_throttle(v))
	hud.driving_brake_changed.connect(func(v: float): cab_driving.set_brake(v))
	hud.driving_horn_pressed.connect(func(): cab_driving.trigger_horn())
	hud.driving_exit_pressed.connect(func(): cab_driving.finish_and_exit())
	cab_driving.horn_blasted.connect(func(): audio_mgr.play("horn", -3.0))
	cab_driving.session_telemetry.connect(func(t: Dictionary): hud.update_driving_telemetry(t))
	cab_driving.session_completed.connect(_on_cab_driving_completed)

func _focus_first_city() -> void:
	if engine.state["towns"].is_empty():
		return
	var center := Vector2(float(engine.state["width"]) * 0.5, float(engine.state["height"]) * 0.5)
	var best_town: Dictionary = engine.state["towns"][0]
	var best_d: float = INF
	for tw in engine.state["towns"]:
		var d: float = Vector2(float(tw["x"]), float(tw["y"])).distance_to(center)
		if d < best_d:
			best_d = d
			best_town = tw
	camera_rig.focus_world_pos(world_builder.grid_to_world(float(best_town["x"]), float(best_town["y"])), 30.0)

func _process(delta: float) -> void:
	if engine == null or engine.state.is_empty():
		return
	var spd: int = int(engine.state["speed"])
	if spd > 0:
		var tick_rate: float = 10.0 * float(spd)
		_sim_accum += delta * tick_rate
		var steps: int = mini(6, int(floor(_sim_accum)))
		for _i in range(steps):
			engine.step_tick()
			_sim_accum -= 1.0

	world_builder.set_weather_anchor(camera_rig.target_pos)

	_hud_accum += delta
	if _hud_accum >= 0.25:
		_hud_accum = 0.0
		hud.refresh_top_hud()

	if _demo_mode:
		_step_demo_showcase(delta)

func _step_demo_showcase(delta: float) -> void:
	_demo_t += delta

	# Stage 0 (0.0s - 2.2s): Sunlit Alpine Dolomite Cliffs, Deep Alpine Spruce Pines & Global Metropolis
	if _demo_stage == 0:
		camera_rig._target_yaw += delta * 0.34
		if _demo_t >= 2.2:
			_demo_stage = 1
			var towns: Array = engine.state["towns"]
			if towns.size() >= 2:
				var ta: Dictionary = towns[0]
				var tb: Dictionary = towns[1]
				var best_span: float = 0.0
				for i in range(towns.size()):
					for j in range(i + 1, towns.size()):
						var d: float = Vector2(towns[i]["x"], towns[i]["y"]).distance_to(Vector2(towns[j]["x"], towns[j]["y"]))
						if d > best_span and d < 18.0:
							best_span = d
							ta = towns[i]
							tb = towns[j]
				_demo_st_a = engine._find_free_adj(Vector2i(ta["x"], ta["y"]))
				_demo_st_b = engine._find_free_adj(Vector2i(tb["x"], tb["y"]))
				_demo_st_a_name = String(ta["name"])
				_demo_st_b_name = String(tb["name"])
				if _demo_st_a.x >= 0 and _demo_st_b.x >= 0:
					# Showcase Mobile-First Precision A -> WP 1 -> B Corridor Planner LIVE!
					_active_tool = "path_rail2"
					_path_start = _demo_st_a
					_path_start_label = _demo_st_a_name
					_path_end = _demo_st_b
					_path_end_label = _demo_st_b_name
					_path_strategy = "balanced"
					_path_waypoints.clear()
					# Pick a valid midpoint waypoint on the auto corridor to demonstrate A -> WP 1 -> B!
					var base_prev: Dictionary = engine.preview_path("rail", _demo_st_a, _demo_st_b, "player", "balanced")
					var btiles: Array = base_prev.get("tiles", [])
					if btiles.size() >= 6:
						_demo_wp = btiles[btiles.size() / 2]
						_path_waypoints.append(_demo_wp)
					var mid_w: Vector3 = (world_builder.grid_to_world(_demo_st_a.x, _demo_st_a.y) + world_builder.grid_to_world(_demo_st_b.x, _demo_st_b.y)) * 0.5
					camera_rig.focus_world_pos(mid_w, 34.0)
					_refresh_path_preview()

	# Stage 1 (2.2s - 4.1s): Switch strategy live (Auto -> Direct) & Confirm Build -> Vaulted Stations, Sleepers, Bridges & Trains!
	elif _demo_stage == 1:
		camera_rig._target_yaw += delta * 0.22
		if _demo_t >= 4.1:
			_demo_stage = 2
			_active_tool = "inspect"
			world_builder.clear_preview()
			hud.hide_corridor_planner()
			var r1: Dictionary = engine.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": _demo_st_a.x, "y": _demo_st_a.y})
			var r2: Dictionary = engine.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": _demo_st_b.x, "y": _demo_st_b.y})
			if r1["ok"] and r2["ok"]:
				_demo_st_a_id = r1["station_id"]
				_demo_st_b_id = r2["station_id"]
				var wp_chain: Array = _get_full_anchor_chain()
				var rb: Dictionary = engine.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": wp_chain, "double": true, "strategy": _path_strategy})
				hud.show_toast("🛤 " + rb["message"])
				var rr: Dictionary = engine.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [_demo_st_a_id, _demo_st_b_id], "spec_id": "rail_hsr_3"})
				if rr["ok"]:
					engine.dispatch({"type": "BUY_VEHICLE", "route_id": rr["route_id"], "spec_id": "rail_steam_1"})
					if engine.state["vehicles"].size() > 0:
						_demo_veh_id = engine.state["vehicles"][0]["id"]
				hud.refresh_top_hud()

	# Stage 2 (4.1s - 7.3s): Dramatic Hero Close-Up of Mirror-Clearcoat Shinkansen, Interior Seats & Steam Express in Golden Sunset!
	elif _demo_stage == 2:
		camera_rig._target_yaw += delta * 0.30
		camera_rig._target_pitch = 0.34
		if _demo_t >= 5.4 and camera_rig.lighting_mode == "day":
			var m: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m)
			hud.show_toast("🌇 Golden Sunset · Clearcoat Reflections & Working Headlights")
		if engine.state["vehicles"].size() > 0:
			var v0: Dictionary = engine.state["vehicles"][0]
			camera_rig.focus_world_pos(world_builder.grid_to_world(float(v0["x"]), float(v0["y"])), 13.0)
		if _demo_t >= 7.3:
			_demo_stage = 3
			var m2: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m2)
			hud.show_toast("🌙 Moonlit Night · Volumetric Beams & Architectural Skyline")

	# Stage 3 (7.3s - 10.0s): Crisp Moonlit Night Skyline, Volumetric Headlight Beams & Warm Bridge Lamps
	elif _demo_stage == 3:
		camera_rig._target_yaw += delta * 0.34
		camera_rig._target_pitch = 0.38
		if engine.state["vehicles"].size() > 0:
			var v0: Dictionary = engine.state["vehicles"][0]
			camera_rig.focus_world_pos(world_builder.grid_to_world(float(v0["x"]), float(v0["y"])), 15.5)
		if _demo_t >= 10.0:
			_demo_stage = 4
			var m3: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m3)
			if _demo_veh_id != "":
				_start_cab_driving(_demo_veh_id)
				cab_driving.set_throttle(0.62)

	# Stage 4 (10.0s - 14.5s): Unobstructed Dual-Thumb 1st-Person PBR 3D Locomotive Cab Run!
	elif _demo_stage == 4:
		if _demo_t >= 11.6 and _demo_t < 12.0:
			cab_driving.trigger_horn()
		if _demo_t >= 13.5:
			cab_driving.set_throttle(0.0)
			cab_driving.set_brake(0.68)
		if _demo_t >= 14.5:
			_demo_stage = 5
			cab_driving.finish_and_exit()

# ===== Mobile-First Precision A -> WP -> B Corridor Planner & Context Actions =====
func _on_tool_selected(tid: String) -> void:
	_active_tool = tid
	_reset_path_planner()
	world_builder.clear_preview()
	hud.hide_inspector()
	if tid.begins_with("path_"):
		_refresh_path_preview()
	else:
		hud.hide_corridor_planner()

func _reset_path_planner() -> void:
	_path_start = Vector2i(-1, -1)
	_path_start_label = "Tap Map"
	_path_end = Vector2i(-1, -1)
	_path_end_label = "Tap Map"
	_path_waypoints.clear()
	_path_active_slot = "A"
	_pending_path_cmd = {}

func _start_corridor_from(anchor: Vector2i, label_name: String, tool_id: String = "path_rail") -> void:
	_active_tool = tool_id
	_reset_path_planner()
	_path_start = anchor
	_path_start_label = label_name
	_path_active_slot = "B"
	hud.active_tool = tool_id
	hud.hide_inspector()
	_refresh_path_preview()
	audio_mgr.play("ui_click")
	hud.show_toast("🟢 Origin A locked at %s — tap destination B or pick from Hub list!" % label_name)

func _on_planner_slot_selected(slot: String) -> void:
	_path_active_slot = slot
	_refresh_path_preview()

func _on_planner_strategy_changed(strategy: String) -> void:
	_path_strategy = strategy
	audio_mgr.play("ui_click")
	_refresh_path_preview()

func _on_planner_pop_waypoint() -> void:
	if not _path_waypoints.is_empty():
		_path_waypoints.pop_back()
		audio_mgr.play("ui_click")
		_refresh_path_preview()

func _on_planner_swap_ab() -> void:
	var tmp_p := _path_start
	var tmp_l := _path_start_label
	_path_start = _path_end
	_path_start_label = _path_end_label
	_path_end = tmp_p
	_path_end_label = tmp_l
	_path_waypoints.reverse()
	audio_mgr.play("ui_click")
	_refresh_path_preview()

func _on_planner_pick_anchor(slot: String, tile_pos: Vector2i, label_name: String) -> void:
	audio_mgr.play("ui_click")
	if slot == "A":
		_path_start = tile_pos
		_path_start_label = label_name
		_path_active_slot = "B" if _path_end.x < 0 else "WP"
	elif slot == "B":
		_path_end = tile_pos
		_path_end_label = label_name
		_path_active_slot = "WP"
	else:
		_path_waypoints.append(tile_pos)
	camera_rig.focus_world_pos(world_builder.grid_to_world(float(tile_pos.x), float(tile_pos.y)), minf(camera_rig.distance, 34.0))
	_refresh_path_preview()

func _tile_short_label(pos: Vector2i) -> String:
	if pos.x < 0:
		return "Tap Map"
	var w: int = int(engine.state["width"])
	var t: Dictionary = engine.state["tiles"][pos.y * w + pos.x]
	if t["station_id"] != "":
		var st: Dictionary = engine._find_station(t["station_id"])
		if not st.is_empty():
			return String(st["name"])
	for tw in engine.state["towns"]:
		if Vector2(tw["x"], tw["y"]).distance_to(Vector2(pos)) <= 1.6:
			return String(tw["name"])
	for ind in engine.state["industries"]:
		if Vector2(ind["x"], ind["y"]).distance_to(Vector2(pos)) <= 1.6:
			return String(ind["name"])
	return "(%d,%d)" % [pos.x, pos.y]

func _get_full_anchor_chain() -> Array:
	var pts: Array = []
	if _path_start.x >= 0:
		pts.append(_path_start)
	for wp in _path_waypoints:
		pts.append(wp)
	if _path_end.x >= 0:
		pts.append(_path_end)
	return pts

func _on_tile_hovered(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("st_"):
		var kind: String = _active_tool.substr(3)
		var rad: int = 4 if (kind == "airport" or kind == "hyperloop") else 3
		var t: Dictionary = engine.state["tiles"][tile_pos.y * int(engine.state["width"]) + tile_pos.x]
		var valid: bool = (t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == "" and t["terrain"] != "mountain")
		if kind == "port": valid = valid and t["terrain"] == "coast"
		else: valid = valid and t["terrain"] != "water"
		world_builder.show_station_preview(tile_pos, rad, valid)

func _on_tile_clicked(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("st_"):
		var kind: String = _active_tool.substr(3)
		var res := engine.dispatch({"type": "BUILD_STATION", "kind": kind, "x": tile_pos.x, "y": tile_pos.y})
		if not res["ok"]: audio_mgr.play("error")
		hud.show_toast(res["message"])
		world_builder.clear_preview()
		hud.refresh_top_hud()
	elif _active_tool == "bulldoze":
		var res := engine.dispatch({"type": "BULLDOZE", "x": tile_pos.x, "y": tile_pos.y})
		audio_mgr.play("ui_click" if res["ok"] else "error")
		hud.show_toast(res["message"])
		hud.refresh_top_hud()
	elif _active_tool.begins_with("path_"):
		audio_mgr.play("ui_click")
		# Snap clicks on Towns/Industries neatly to nearest valid adjacent tile for zero-frustration mobile play!
		var snap_pos: Vector2i = tile_pos
		var t: Dictionary = engine.state["tiles"][tile_pos.y * int(engine.state["width"]) + tile_pos.x]
		if t["town_id"] != "" or t["industry_id"] != "":
			var adj: Vector2i = engine._find_free_adj(tile_pos)
			if adj.x >= 0:
				snap_pos = adj
		var lbl: String = _tile_short_label(snap_pos)
		if _path_active_slot == "A" or _path_start.x < 0:
			_path_start = snap_pos
			_path_start_label = lbl
			_path_active_slot = "B" if _path_end.x < 0 else "WP"
		elif _path_active_slot == "B" or _path_end.x < 0:
			_path_end = snap_pos
			_path_end_label = lbl
			_path_active_slot = "WP"
		else:
			_path_waypoints.append(snap_pos)
		_refresh_path_preview()
	else:
		_inspect_tile(tile_pos)

func _inspect_tile(tile_pos: Vector2i) -> void:
	var t: Dictionary = engine.state["tiles"][tile_pos.y * int(engine.state["width"]) + tile_pos.x]
	if bool(t["damaged"]):
		var repair_cb := func():
			var r := engine.dispatch({"type": "REPAIR_TRACK", "x": tile_pos.x, "y": tile_pos.y})
			hud.show_toast(r["message"])
			hud.hide_inspector()
		hud.show_inspector(
			"⚠ Storm-Damaged Track (%d, %d)" % [tile_pos.x, tile_pos.y],
			"Trains slow down severely over storm-damaged rails. Dispatch an emergency maintenance crew.",
			[{"label": "🔧 Repair Track ($12K)", "color": "#dc2626", "cb": repair_cb}]
		)
	elif t["town_id"] != "":
		for tw in engine.state["towns"]:
			if tw["id"] == t["town_id"]:
				var tname: String = String(tw["name"])
				var adj: Vector2i = engine._find_free_adj(tile_pos)
				var actions: Array[Dictionary] = []
				var st_cb := func():
					hud._select_tool("st_rail", "🚉 Rail Station ($45K)", false)
				actions.append({"label": "🚉 Place Station", "color": "#0284c7", "cb": st_cb})
				if adj.x >= 0:
					var rail_cb := func():
						_start_corridor_from(adj, tname, "path_rail")
					actions.append({"label": "🛤 Track From Here (A)", "color": "#059669", "cb": rail_cb})
				hud.show_inspector(
					"🏙 %s" % tname,
					"Population: %d · Era %d Architecture\nSupplies: Passengers & Mail · Accepts Consumer & High-Tech Goods" % [int(tw["population"]), int(tw["era_style"])],
					actions
				)
				break
	elif t["industry_id"] != "":
		var ind: Dictionary = engine._find_industry(t["industry_id"])
		var own: int = int(ind["owner_shares"].get("player", 0))
		var iid: String = ind["id"]
		var iname: String = String(ind["name"])
		var adj: Vector2i = engine._find_free_adj(tile_pos)
		var actions: Array[Dictionary] = []
		if adj.x >= 0:
			var rail_cb := func():
				_start_corridor_from(adj, iname, "path_rail")
			actions.append({"label": "🛤 Track From Here", "color": "#059669", "cb": rail_cb})
		if own < 100:
			var buy_cb := func():
				var r := engine.dispatch({"type": "INVEST_INDUSTRY", "industry_id": iid, "step": 25})
				hud.show_toast(r["message"])
				_inspect_tile(tile_pos)
			actions.append({"label": "Buy +25%% ($%dK)" % int(float(ind["valuation"]) * 0.25 / 1000.0), "color": "#0284c7", "cb": buy_cb})
		if own >= 50 and int(ind["level"]) < 3:
			var up_cb := func():
				var r := engine.dispatch({"type": "UPGRADE_INDUSTRY", "industry_id": iid})
				hud.show_toast(r["message"])
				_inspect_tile(tile_pos)
			actions.append({"label": "Expand Lv.%d" % (int(ind["level"]) + 1), "color": "#7c3aed", "cb": up_cb})
		hud.show_inspector(
			"🏭 %s (Lv.%d)" % [iname, int(ind["level"])],
			"Your Equity: %d%% · Valuation: $%dK\nProduces: %s · Accepts: %s" % [
				own, int(ind["valuation"]) / 1000, ", ".join(ind["produces"]), ", ".join(ind["accepts"]) if not ind["accepts"].is_empty() else "Raw Extractor"
			],
			actions
		)
	elif t["station_id"] != "":
		var st: Dictionary = engine._find_station(t["station_id"])
		var wait_parts: Array[String] = []
		for cid in st["waiting"].keys():
			var q: int = int(st["waiting"][cid])
			if q > 0:
				wait_parts.append("%s: %d" % [GameData.CARGOS[cid]["name"], q])
		var w_txt: String = ", ".join(wait_parts) if not wait_parts.is_empty() else "No cargo waiting yet"
		var actions: Array[Dictionary] = []
		if String(st["owner_id"]) == "player":
			var st_pos := Vector2i(int(st["x"]), int(st["y"]))
			var st_name: String = String(st["name"])
			var st_kind: String = String(st["kind"])
			var sid: String = String(st["id"])
			if st_kind == "rail" or st_kind == "road" or st_kind == "hyperloop":
				var ptool: String = "path_rail" if st_kind == "rail" else ("path_road" if st_kind == "road" else "path_hyperloop")
				var trk_cb := func():
					_start_corridor_from(st_pos, st_name, ptool)
				actions.append({"label": "🛤 Lay Track From Here (A)", "color": "#059669", "cb": trk_cb})
			var rmode: String = "sea" if st_kind == "port" else ("air" if st_kind == "airport" else st_kind)
			var line_cb := func():
				hud.open_route_builder_from_station(sid, rmode)
			actions.append({"label": "🚆 New Line From Here", "color": "#0284c7", "cb": line_cb})
		hud.show_inspector(
			"🚉 %s" % st["name"],
			"Service Rating: %d%% · Catchment: %d tiles\nWaiting: %s" % [int(st["rating"]), int(st["radius"]), w_txt],
			actions
		)
	else:
		hud.hide_inspector()

func _on_tile_drag_start(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_"):
		_path_start = tile_pos
		_path_start_label = _tile_short_label(tile_pos)
		_path_waypoints.clear()
		_path_end = tile_pos
		_path_end_label = _path_start_label
		_refresh_path_preview()

func _on_tile_drag_move(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_") and _path_start.x >= 0:
		_path_end = tile_pos
		_path_end_label = _tile_short_label(tile_pos)
		_refresh_path_preview()

func _on_tile_drag_end(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_") and _path_start.x >= 0:
		_path_end = tile_pos
		_path_end_label = _tile_short_label(tile_pos)
		_path_active_slot = "WP"
		_refresh_path_preview()

func _refresh_path_preview() -> void:
	var mode: String = "rail"
	var is_double: bool = false
	if _active_tool == "path_rail2":
		mode = "rail"; is_double = true
	elif _active_tool == "path_road":
		mode = "road"
	elif _active_tool == "path_hyperloop":
		mode = "hyperloop"

	var anchors: Array = _get_full_anchor_chain()
	if anchors.is_empty():
		world_builder.clear_preview()
		_pending_path_cmd = {}
		hud.show_corridor_planner(_path_start_label, _path_end_label, 0, _path_strategy, "Tap map or tap [A] / [B] to quick-pick a Station, City, or Plant", false, "A")
		return

	if anchors.size() == 1:
		world_builder.show_path_preview({"valid": true, "tiles": [anchors[0]], "bridges": []}, anchors)
		_pending_path_cmd = {}
		hud.show_corridor_planner(_path_start_label, _path_end_label, 0, _path_strategy, "Origin [A] set · Tap destination [B] on map or tap [B] to quick-pick", false, "B")
		return

	var prev: Dictionary = engine.preview_path_chain(mode, anchors, "player", _path_strategy)
	world_builder.show_path_preview(prev, anchors)
	if prev["valid"]:
		var cost: int = int(prev["cost"]) + (prev["tiles"].size() * int(GameData.COSTS["rail_double"]) if is_double else 0)
		_pending_path_cmd = {
			"type": "BUILD_PATH",
			"mode": mode,
			"waypoints": anchors,
			"double": is_double,
			"strategy": _path_strategy
		}
		var strat_lbl: String = {"balanced": "AUTO", "direct": "DIRECT", "flat": "FLAT", "manual": "MANUAL"}.get(_path_strategy, "AUTO")
		var stats: String = "%s · %d tiles · Bridges %d · Tunnels %d · Grade %d · $%dK" % [
			strat_lbl, prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size(), int(prev.get("max_grade", 0)), int(cost / 1000)
		]
		hud.show_corridor_planner(_path_start_label, _path_end_label, _path_waypoints.size(), _path_strategy, stats, true, _path_active_slot)
	else:
		_pending_path_cmd = {}
		hud.show_corridor_planner(_path_start_label, _path_end_label, _path_waypoints.size(), _path_strategy, "⚠ %s" % prev["reason"], false, _path_active_slot)

func _on_build_confirmed() -> void:
	if _pending_path_cmd.is_empty():
		_on_build_cancelled()
		return
	var res := engine.dispatch(_pending_path_cmd)
	if not res["ok"]: audio_mgr.play("error")
	hud.show_toast(res["message"])
	_reset_path_planner()
	world_builder.clear_preview()
	hud.hide_corridor_planner()
	_active_tool = "inspect"
	hud.active_tool = "inspect"
	hud.refresh_top_hud()

func _on_build_cancelled() -> void:
	_reset_path_planner()
	world_builder.clear_preview()
	hud.hide_corridor_planner()
	_active_tool = "inspect"
	hud.active_tool = "inspect"

# ===== 1st-Person 3D Cab Driving Sub-Game =====
func _start_cab_driving(vehicle_id: String) -> void:
	var target_v: Dictionary = {}
	for v in engine.state["vehicles"]:
		if v["id"] == vehicle_id:
			target_v = v
			break
	if target_v.is_empty():
		return
	var route: Dictionary = engine._find_route(target_v["route_id"])
	if route.is_empty():
		return
	var curve: Curve3D = vehicle_manager.get_route_curve(route["id"])
	vehicle_manager.set_hidden_route_vehicles(route["id"])
	camera_rig.driving_locked = true
	hud.set_driving_mode(true)
	cab_driving.start_session(target_v, route, curve, camera_rig.camera)

func _on_cab_driving_completed(cmd: Dictionary) -> void:
	vehicle_manager.set_hidden_route_vehicles("")
	camera_rig.driving_locked = false
	hud.set_driving_mode(false)
	var res := engine.dispatch(cmd)
	audio_mgr.play("fanfare")
	hud.show_toast(res["message"])
	hud.refresh_top_hud()

```
