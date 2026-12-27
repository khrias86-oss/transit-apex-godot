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

# Interactive Build State
var _active_tool: String = "inspect"
var _path_start := Vector2i(-1, -1)
var _pending_path_cmd: Dictionary = {}

# Optional CLI Showcase Mode (--demo-showcase) for recording AAA gameplay trailers
var _demo_mode: bool = false
var _demo_t: float = 0.0
var _demo_stage: int = 0
var _demo_st_a := Vector2i(-1, -1)
var _demo_st_b := Vector2i(-1, -1)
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
	# Audio synthesis hooks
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

	# HUD Actions
	hud.tool_selected.connect(_on_tool_selected)
	hud.build_confirmed.connect(_on_build_confirmed)
	hud.build_cancelled.connect(_on_build_cancelled)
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

	# Stage 0 (0.0s - 2.3s): Sunlit Alpine Dolomite Cliffs & Global Metropolis Panorama
	if _demo_stage == 0:
		camera_rig._target_yaw += delta * 0.34
		if _demo_t >= 2.3:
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
				if _demo_st_a.x >= 0 and _demo_st_b.x >= 0:
					var mid_w: Vector3 = (world_builder.grid_to_world(_demo_st_a.x, _demo_st_a.y) + world_builder.grid_to_world(_demo_st_b.x, _demo_st_b.y)) * 0.5
					camera_rig.focus_world_pos(mid_w, 34.0)
					var prev: Dictionary = engine.preview_path("rail", _demo_st_a, _demo_st_b, "player")
					world_builder.show_path_preview(prev)
					hud.show_confirm_bar("SMART RAIL · %d tiles (Bridges: %d, Tunnels: %d) · Cost: $%dK" % [
						prev["tiles"].size(), prev["bridges"].size(), prev["tunnels"].size(), int(int(prev["cost"]) / 1000)
					])

	# Stage 1 (2.3s - 3.9s): Confirm Build -> Curved Twin Steel Rails, Catenaries, Bridges, Shinkansen & Steam Loco!
	elif _demo_stage == 1:
		camera_rig._target_yaw += delta * 0.22
		if _demo_t >= 3.9:
			_demo_stage = 2
			world_builder.clear_preview()
			hud.hide_confirm_bar()
			var r1: Dictionary = engine.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": _demo_st_a.x, "y": _demo_st_a.y})
			var r2: Dictionary = engine.dispatch({"type": "BUILD_STATION", "kind": "rail", "x": _demo_st_b.x, "y": _demo_st_b.y})
			if r1["ok"] and r2["ok"]:
				_demo_st_a_id = r1["station_id"]
				_demo_st_b_id = r2["station_id"]
				var rb: Dictionary = engine.dispatch({"type": "BUILD_PATH", "mode": "rail", "from": _demo_st_a, "to": _demo_st_b, "double": true})
				hud.show_toast("🛤 " + rb["message"])
				var rr: Dictionary = engine.dispatch({"type": "CREATE_ROUTE", "mode": "rail", "station_ids": [_demo_st_a_id, _demo_st_b_id], "spec_id": "rail_hsr_3"})
				if rr["ok"]:
					engine.dispatch({"type": "BUY_VEHICLE", "route_id": rr["route_id"], "spec_id": "rail_steam_1"})
					if engine.state["vehicles"].size() > 0:
						_demo_veh_id = engine.state["vehicles"][0]["id"]
				hud.refresh_top_hud()

	# Stage 2 (3.9s - 7.1s): Dramatic Close-Up Follow of Shinkansen & Steam Express in Golden Sunset!
	elif _demo_stage == 2:
		camera_rig._target_yaw += delta * 0.34
		camera_rig._target_pitch = 0.36
		camera_rig._target_dist = 18.0
		if _demo_t >= 5.2 and camera_rig.lighting_mode == "day":
			var m: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m)
			hud.show_toast("🌇 Golden Sunset · Articulated Curve3D Express")
		if engine.state["vehicles"].size() > 0:
			var v0: Dictionary = engine.state["vehicles"][0]
			camera_rig.focus_world_pos(world_builder.grid_to_world(float(v0["x"]), float(v0["y"])), 17.5)
		if _demo_t >= 7.1:
			_demo_stage = 3
			var m2: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m2)
			hud.show_toast("🌙 Neon Night · Illuminated Global Skyline")

	# Stage 3 (7.1s - 9.8s): Crisp Illuminated Neon Night Skyline + Train Headlights
	elif _demo_stage == 3:
		camera_rig._target_yaw += delta * 0.38
		camera_rig._target_dist = 20.0
		if engine.state["vehicles"].size() > 0:
			var v0: Dictionary = engine.state["vehicles"][0]
			camera_rig.focus_world_pos(world_builder.grid_to_world(float(v0["x"]), float(v0["y"])), 19.5)
		if _demo_t >= 9.8:
			_demo_stage = 4
			var m3: String = camera_rig.cycle_lighting_mode()
			hud.set_lighting_icon(m3)
			if _demo_veh_id != "":
				_start_cab_driving(_demo_veh_id)
				cab_driving.set_throttle(0.62)

	# Stage 4 (9.8s - 14.4s): Real 1st-Person 3D Cab Driving Down Tree-Cleared Twin Steel Rails!
	elif _demo_stage == 4:
		if _demo_t >= 11.4 and _demo_t < 11.8:
			cab_driving.trigger_horn()
		if _demo_t >= 13.4:
			cab_driving.set_throttle(0.0)
			cab_driving.set_brake(0.68)
		if _demo_t >= 14.4:
			_demo_stage = 5
			cab_driving.finish_and_exit()

# ===== Build & Context Inspector Tile Interaction =====
func _on_tool_selected(tid: String) -> void:
	_active_tool = tid
	_path_start = Vector2i(-1, -1)
	_pending_path_cmd = {}
	world_builder.clear_preview()
	hud.hide_confirm_bar()
	hud.hide_inspector()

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
		if _path_start.x < 0:
			_path_start = tile_pos
			audio_mgr.play("ui_click")
			hud.show_toast("Path start set (%d, %d). Tap destination tile!" % [tile_pos.x, tile_pos.y])
		else:
			_preview_path_to(tile_pos)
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
				hud.show_inspector(
					"🏙 %s" % tw["name"],
					"Population: %d · Architectural Style: Era %d\nSupplies: Passengers & Mail · Accepts Consumer & High-Tech Goods" % [int(tw["population"]), int(tw["era_style"])]
				)
				break
	elif t["industry_id"] != "":
		var ind: Dictionary = engine._find_industry(t["industry_id"])
		var own: int = int(ind["owner_shares"].get("player", 0))
		var iid: String = ind["id"]
		var actions: Array[Dictionary] = []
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
			actions.append({"label": "Expand Lv.%d" % (int(ind["level"]) + 1), "color": "#059669", "cb": up_cb})
		hud.show_inspector(
			"🏭 %s (Lv.%d)" % [ind["name"], int(ind["level"])],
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
		hud.show_inspector(
			"🚉 %s" % st["name"],
			"Service Rating: %d%% · Catchment: %d tiles\nWaiting: %s" % [int(st["rating"]), int(st["radius"]), w_txt]
		)
	else:
		hud.hide_inspector()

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
	if not res["ok"]: audio_mgr.play("error")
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
	audio_mgr.play("fanfare")
	hud.show_toast(res["message"])
	hud.refresh_top_hud()
