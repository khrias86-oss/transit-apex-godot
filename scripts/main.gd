class_name MainController
extends Node3D

@onready var world_builder: WorldBuilder3D = $WorldBuilder3D
@onready var vehicle_manager: VehicleManager3D = $VehicleManager3D
@onready var camera_rig: CameraRig3D = $CameraRig3D
@onready var cab_driving: CabDriving3D = $CabDriving3D
@onready var hud: HudController = $HudController

var engine: TycoonEngine
var _sim_accum: float = 0.0
var _hud_accum: float = 0.0

# Interactive Build State
var _active_tool: String = "inspect"
var _path_start := Vector2i(-1, -1)
var _pending_path_cmd: Dictionary = {}

func _ready() -> void:
	engine = TycoonEngine.new({
		"seed": 202604,
		"width": 28,
		"height": 28,
		"preset": "balanced",
		"start_era": 1,
		"ai_count": 2,
		"ai_difficulty": "balanced",
		"company_name": "Apex Global Transit"
	})

	world_builder.bind_engine(engine)
	vehicle_manager.bind(engine, world_builder)
	camera_rig.set_world(world_builder)
	hud.bind_engine(engine)

	_connect_signals()
	_focus_first_city()

func _connect_signals() -> void:
	# Camera & Tile Interaction
	camera_rig.tile_hovered.connect(_on_tile_hovered)
	camera_rig.tile_clicked.connect(_on_tile_clicked)
	camera_rig.tile_drag_start.connect(_on_tile_drag_start)
	camera_rig.tile_drag_move.connect(_on_tile_drag_move)
	camera_rig.tile_drag_end.connect(_on_tile_drag_end)

	# HUD Actions
	hud.tool_selected.connect(_on_tool_selected)
	hud.build_confirmed.connect(_on_build_confirmed)
	hud.build_cancelled.connect(_on_build_cancelled)
	hud.undo_pressed.connect(func(): hud.show_toast(engine.dispatch({"type": "UNDO"})["message"]))
	hud.speed_selected.connect(func(spd: int):
		engine.dispatch({"type": "SET_SPEED", "speed": spd})
		hud.refresh_top_hud()
	)
	hud.camera_zoom.connect(func(d: float): camera_rig.zoom_step(d))
	hud.camera_rotate.connect(func(dy: float): camera_rig.rotate_step(dy))
	hud.camera_tilt.connect(func(): camera_rig.tilt_step())
	hud.lighting_cycled.connect(func():
		var m := camera_rig.cycle_lighting_mode()
		hud.set_lighting_icon(m)
		hud.show_toast("Atmosphere: %s" % m.capitalize())
	)
	hud.pan_build_toggled.connect(func(enabled: bool): camera_rig.build_drag_enabled = enabled)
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
	cab_driving.session_telemetry.connect(func(t: Dictionary): hud.update_driving_telemetry(t))
	cab_driving.session_completed.connect(_on_cab_driving_completed)

func _focus_first_city() -> void:
	if engine.state["towns"].size() > 0:
		var t0: Dictionary = engine.state["towns"][0]
		camera_rig.focus_world_pos(world_builder.grid_to_world(float(t0["x"]), float(t0["y"])), 34.0)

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

	_hud_accum += delta
	if _hud_accum >= 0.25:
		_hud_accum = 0.0
		hud.refresh_top_hud()

# ===== Build & Tile Interaction =====
func _on_tool_selected(tid: String) -> void:
	_active_tool = tid
	_path_start = Vector2i(-1, -1)
	_pending_path_cmd = {}
	world_builder.clear_preview()
	hud.hide_confirm_bar()

func _on_tile_hovered(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("st_"):
		var kind: String = _active_tool.substr(3)
		var rad: int = 4 if (kind == "airport" or kind == "hyperloop") else 3
		var t: Dictionary = engine.state["tiles"][tile_pos.y * int(engine.state["width"]) + tile_pos.x]
		var valid: bool = (t["town_id"] == "" and t["industry_id"] == "" and t["station_id"] == "" and t["terrain"] != "mountain")
		if kind == "port": valid = valid and t["terrain"] == "coast"
		else: valid = valid and t["terrain"] != "water"
		world_builder.show_station_preview(tile_pos, rad, valid)
	elif _active_tool.begins_with("path_") and _path_start.x >= 0:
		_preview_path_to(tile_pos)

func _on_tile_clicked(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("st_"):
		var kind: String = _active_tool.substr(3)
		var res := engine.dispatch({"type": "BUILD_STATION", "kind": kind, "x": tile_pos.x, "y": tile_pos.y})
		hud.show_toast(res["message"])
		world_builder.clear_preview()
		hud.refresh_top_hud()
	elif _active_tool == "bulldoze":
		var res := engine.dispatch({"type": "BULLDOZE", "x": tile_pos.x, "y": tile_pos.y})
		hud.show_toast(res["message"])
		hud.refresh_top_hud()
	elif _active_tool.begins_with("path_"):
		if _path_start.x < 0:
			_path_start = tile_pos
			hud.show_toast("Path start set (%d, %d). Tap destination tile!" % [tile_pos.x, tile_pos.y])
		else:
			_preview_path_to(tile_pos)
	else:
		# Inspect tile info
		var t: Dictionary = engine.state["tiles"][tile_pos.y * int(engine.state["width"]) + tile_pos.x]
		if t["town_id"] != "":
			for tw in engine.state["towns"]:
				if tw["id"] == t["town_id"]:
					hud.show_toast("🏙 %s · Pop %d · Era %d" % [tw["name"], int(tw["population"]), int(tw["era_style"])])
		elif t["industry_id"] != "":
			var ind: Dictionary = engine._find_industry(t["industry_id"])
			hud.show_toast("🏭 %s (Lv.%d) · Equity %d%%" % [ind["name"], int(ind["level"]), int(ind["owner_shares"].get("player", 0))])
		elif t["station_id"] != "":
			var st: Dictionary = engine._find_station(t["station_id"])
			hud.show_toast("🚉 %s · Rating %d%%" % [st["name"], int(st["rating"])])

func _on_tile_drag_start(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_"):
		_path_start = tile_pos
		_preview_path_to(tile_pos)

func _on_tile_drag_move(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_") and _path_start.x >= 0:
		_preview_path_to(tile_pos)

func _on_tile_drag_end(tile_pos: Vector2i) -> void:
	if _active_tool.begins_with("path_") and _path_start.x >= 0:
		_preview_path_to(tile_pos)

func _preview_path_to(to_pos: Vector2i) -> void:
	var mode: String = "rail"
	var is_double: bool = false
	if _active_tool == "path_rail2":
		mode = "rail"; is_double = true
	elif _active_tool == "path_road":
		mode = "road"
	elif _active_tool == "path_hyperloop":
		mode = "hyperloop"

	var prev: Dictionary = engine.preview_path(mode, _path_start, to_pos, "player")
	world_builder.show_path_preview(prev)
	if prev["valid"]:
		var cost: int = int(prev["cost"]) + (prev["tiles"].size() * int(GameData.COSTS["rail_double"]) if is_double else 0)
		_pending_path_cmd = {"type": "BUILD_PATH", "mode": mode, "from": _path_start, "to": to_pos, "double": is_double}
		hud.show_confirm_bar("%s · %d tiles (Bridges: %d, Tunnels: %d) · Cost: $%dK" % [
			mode.to_upper(), prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size(), int(cost / 1000)
		])
	else:
		_pending_path_cmd = {}
		hud.show_confirm_bar("Blocked: %s" % prev["reason"])

func _on_build_confirmed() -> void:
	if _pending_path_cmd.is_empty():
		_on_build_cancelled()
		return
	var res := engine.dispatch(_pending_path_cmd)
	hud.show_toast(res["message"])
	_pending_path_cmd = {}
	_path_start = Vector2i(-1, -1)
	world_builder.clear_preview()
	hud.hide_confirm_bar()
	hud.refresh_top_hud()

func _on_build_cancelled() -> void:
	_pending_path_cmd = {}
	_path_start = Vector2i(-1, -1)
	world_builder.clear_preview()
	hud.hide_confirm_bar()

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
	camera_rig.driving_locked = true
	hud.set_driving_mode(true)
	cab_driving.start_session(target_v, route, curve, camera_rig.camera)

func _on_cab_driving_completed(cmd: Dictionary) -> void:
	camera_rig.driving_locked = false
	hud.set_driving_mode(false)
	var res := engine.dispatch(cmd)
	hud.show_toast(res["message"])
	hud.refresh_top_hud()
