class_name MainController
extends Node3D

# 입력과 화면, 시뮬레이션을 잇는다. 게임 규칙은 여기에 두지 않는다.

const TICK_RATE: float = 10.0        # 1배속에서 초당 틱
const MAX_TICKS_PER_FRAME: int = 12  # 이보다 밀리면 남은 시간을 버린다(느린 기기에서 멈춘 듯 보이지 않게)

@onready var world_builder: WorldBuilder3D = $WorldBuilder3D
@onready var vehicle_manager: FleetView = $VehicleManager3D
@onready var camera_rig: CameraRig3D = $CameraRig3D
@onready var cab_driving: CabDriving3D = $CabDriving3D
@onready var hud: HudController = $HudController
@onready var audio_mgr: AudioManager = $AudioManager

const MAP_SIDE: int = 150
const VEHICLE_TAP_RADIUS: float = float(UiKit.TOUCH)  # 달리는 차량을 누를 때 손가락 크기(44pt) 반지름

var engine: TycoonEngine
var _accum: float = 0.0
var _hud_accum: float = 0.0
var _slow_time: float = 0.0
var warming: bool = false    # 그래픽을 미리 준비하는 동안. 인물이 말을 걸지 않는다
var use_autosave: bool = true  # 시험은 꺼서 사용자의 저장 파일을 읽지도 쓰지도 않는다
var _save_in: float = 0.0  # 명령 뒤 잠시 뒤에 자동 저장. 브라우저는 종료를 알려 주지 않을 때가 있다

# 지금 고른 도구: "" | line | track:rail | track:rail2 | track:road | track:hyperloop | station:종류 | bulldoze | plant:종류
var tool: String = ""
var _mode: String = "rail"
var _from := Vector2i(-1, -1)
var _to := Vector2i(-1, -1)
var _via: Array[Vector2i] = []
var _drag_via: int = -1
var _quote: Dictionary = {}
var _speed_before_drive: int = 1
var _guide_from := Vector3.ZERO
var _last_tap_pos := Vector2.INF
var cloud := Cloud.new()


# 웹에서 켜지는 데 걸린 시간을 나눠 적는다(?check 화면에 나온다)
func _boot_mark(what: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.lsmStage&&lsmStage(%s)" % JSON.stringify(what), true)


func _ready() -> void:
	_boot_mark("시작")
	if FileAccess.file_exists("/hd.pck"):
		ProjectSettings.load_resource_pack("/hd.pck")
	Quality.apply_scale(get_window())
	get_window().size_changed.connect(func() -> void: Quality.apply_scale(get_window()))
	var soak: bool = Soak.wanted()
	use_autosave = use_autosave and not soak and not OS.get_cmdline_user_args().has("--fresh")
	var warm_first: bool = WarmUp.wanted() and (use_autosave or OS.get_cmdline_user_args().has("--warm"))
	engine = TycoonEngine.new({"seed": 202604, "start_era": 1, "ai_count": 2, "width": MAP_SIDE, "height": MAP_SIDE})
	# 이어 할 판이 있으면 땅을 그리기 전에 읽는다. 나중에 읽으면 세상을 두 번 만든다
	var had_save: bool = false
	if use_autosave and not warm_first and FileAccess.file_exists(TycoonEngine.AUTOSAVE_PATH):
		had_save = bool(engine.load_from_file(TycoonEngine.AUTOSAVE_PATH)["ok"])
	_boot_mark("세계")
	world_builder.bind_engine(engine)
	vehicle_manager.bind(engine, world_builder)
	world_builder.streets.fleet = vehicle_manager
	camera_rig.sky = $SkyRig
	add_child(Lens.new())
	camera_rig.set_world(world_builder)
	audio_mgr.bind(engine, world_builder, camera_rig, vehicle_manager)
	hud.labels.world = world_builder
	hud.labels.camera = camera_rig.camera
	hud.bind_engine(engine)
	_connect_signals()
	if not use_autosave:
		Career.path = "user://career_test.save"
		Career.d = Career.FRESH.duplicate(true)
	else:
		Career.load_file()
		audio_mgr.set_levels(Career.d.get("audio", {}))
	Options.apply_global()
	Quality.apply_scale(get_window())
	hud.quality = Options.quality()
	Quality.apply(self, hud.quality)
	if bool(Options.read("mute")):
		hud.is_muted = true
		audio_mgr.muted = true
	hud.option_changed.connect(_option)
	hud.saves_out.connect(func() -> void:
		_autosave()
		SaveBundle.web_save())
	hud.saves_in.connect(func() -> void: SaveBundle.web_load(_saves_loaded))
	hud.restyle()
	if warm_first:
		var warm := WarmUp.new()
		add_child(warm)
		warming = true
		await warm.run(self)
		warming = false
		get_tree().paused = false
		engine.new_game({"seed": 202604, "start_era": 1, "ai_count": 2, "width": MAP_SIDE, "height": MAP_SIDE, "company_name": tr("UI_COMPANY_NAME")})
		warm.queue_free()
	if warm_first and use_autosave and FileAccess.file_exists(TycoonEngine.AUTOSAVE_PATH):
		had_save = bool(engine.load_from_file(TycoonEngine.AUTOSAVE_PATH)["ok"])
	_focus_start()
	add_child(cloud)
	hud.cloud = cloud
	if use_autosave:
		cloud.setup(self)
		cloud.changed.connect(hud.title.account_changed)
	if use_autosave or soak:
		hud.title.open(had_save)
		if IntroView.wanted():
			hud._root.add_child(IntroView.new())
		cloud.check()
	if soak:
		var lab := Soak.new()
		add_child(lab)
		lab.run(self)


func _connect_signals() -> void:
	engine.world_rebuilt.connect(_fit_sky)
	engine.sfx_requested.connect(func(s: String) -> void: audio_mgr.play(s))
	engine.weather_changed.connect(func(w: String) -> void: ($SkyRig as SkyRig).set_weather(w))
	engine.weather_changed.connect(func(w: String) -> void: cab_driving.set_rain_mode(w == "rain" or w == "storm"))
	engine.goal_completed.connect(func(_g: Dictionary) -> void: _buzz(40))
	engine.month_passed.connect(_autosave)
	engine.month_passed.connect(_observe)
	engine.month_passed.connect(_advise)
	engine.mission_step.connect(func(info: Dictionary) -> void: _talk(info["talk"]))
	engine.mission_done.connect(_mission_done)
	hud.title.play_requested.connect(_new_game)
	hud.title.carry_requested.connect(_carry_on)
	hud.title.resumed.connect(func() -> void: hud.refresh())
	camera_rig.tile_clicked.connect(_on_tile)
	camera_rig.drag_claim = _claim_drag
	camera_rig.drag_moved.connect(_on_drag_moved)
	camera_rig.drag_ended.connect(func() -> void: _drag_via = -1)
	camera_rig.ui_blocks = hud.blocks
	camera_rig.pinch_ok = hud.pinch_ok
	hud.map_moving = camera_rig.moving

	hud.tool_started.connect(_start_tool)
	hud.line_mode_picked.connect(_set_line_mode)
	hud.plan_confirmed.connect(_confirm_plan)
	hud.plan_cancelled.connect(_cancel_tool)
	hud.plan_changed.connect(func(_o: Dictionary) -> void: _refresh_plan())
	hud.speed_selected.connect(func(s: int) -> void:
		audio_mgr.play("ui_click")
		engine.dispatch({"type": "SET_SPEED", "speed": s})
		hud.refresh())
	hud.lighting_cycled.connect(func() -> void: hud.toast(tr("UI_LIGHT_" + camera_rig.cycle_lighting_mode().to_upper())))
	hud.minimap_jump_requested.connect(func(p: Vector2) -> void: camera_rig.focus_world_pos(world_builder.grid_to_world(p.x, p.y), camera_rig.distance))
	hud.goal_asked.connect(_show_way)
	hud.idea_picked.connect(func(mode: String, from: Vector2i, to: Vector2i) -> void:
		hud.close_panel()
		_start_tool("line")
		_set_line_mode(mode)
		_pick_point(from)
		_pick_point(to))
	hud.link_requested.connect(func(from: Vector2i, to: Vector2i) -> void:
		hud.close_panel()
		_start_tool("line")
		if not Trials.banned(engine, "player", "road"):
			_set_line_mode("road" if Lands.world(engine) == "space" else "truck")
		_pick_point(from)
		_pick_point(to)
		camera_rig.focus_pair(world_builder.grid_to_world(from.x, from.y), world_builder.grid_to_world(to.x, to.y)))
	hud.save_requested.connect(func() -> void: hud.toast(engine.save_to_file()["message"]))
	hud.load_requested.connect(func() -> void:
		var res: Dictionary = engine.load_from_file()
		hud.toast(res["message"], "info" if res["ok"] else "alert")
		hud.close_panel()
		hud.refresh())
	hud.mute_toggled.connect(func(m: bool) -> void: audio_mgr.muted = m)
	hud.levels_changed.connect(audio_mgr.set_levels)
	hud.song_asked.connect(func(what: String) -> void:
		audio_mgr.ask_song(what)
		hud._again())
	audio_mgr.song_changed.connect(func(id: String) -> void:
		hud.song_now = id
		if hud.info_page == "music" and hud.open_tab == "world":
			hud.refresh_panel())
	hud.command_done.connect(func(res: Dictionary) -> void:
		audio_mgr.play("ui_click" if res["ok"] else "error")
		_buzz(12 if res["ok"] else 30)
		if res["ok"]:
			_save_in = 1.0 if use_autosave else 0.0)
	hud.new_game_requested.connect(func(_cfg: Dictionary) -> void: hud.open_title("free"))
	hud.line_focus_requested.connect(func(rid: String) -> void:
		var path: Array = engine._find_route(rid)["path"]
		var mid: Vector2 = path[path.size() / 2]
		camera_rig.focus_world_pos(world_builder.grid_to_world(mid.x, mid.y), 40.0))
	hud.drive_requested.connect(_start_driving)
	hud.ride_requested.connect(_start_ride)
	hud.ride_next.connect(_next_ride)
	hud.ride_view.connect(func() -> void:
		ride.next_view()
		hud.set_ride_view(RideAlong.VIEWS[ride.view]))
	hud.drive_control.connect(func(t: float, b: float) -> void:
		if not (engine.state["driving"] as Dictionary).is_empty():
			engine.dispatch({"type": "DRIVE_CONTROL", "throttle": t, "brake": b}))
	hud.drive_horn.connect(func() -> void: cab_driving.trigger_horn())
	hud.drive_exit.connect(func() -> void:
		if ride != null and ride.active():
			_stop_ride()
		else:
			_stop_driving())
	cab_driving.horn_blasted.connect(_blow_horn)


func _option(key: String) -> void:
	Options.apply_global()
	if key == "size":
		Quality.apply_scale(get_window())
	elif key == "quality":
		Quality.apply(self, hud.quality)


func save_now() -> void:
	_autosave()


# 경력·설정을 다시 읽었을 때 화면·소리·배율까지 한 번에 맞춘다
func _apply_loaded_options() -> void:
	audio_mgr.set_levels(Career.d.get("audio", {}))
	Options.apply_global()
	Quality.apply_scale(get_window())
	hud.quality = Options.quality()
	Quality.apply(self, hud.quality)
	hud.is_muted = bool(Options.read("mute"))
	audio_mgr.muted = hud.is_muted


# 아이디로 받아 온 저장을 펼친다
func reload_saves() -> void:
	_apply_loaded_options()
	if FileAccess.file_exists(TycoonEngine.AUTOSAVE_PATH):
		engine.load_from_file(TycoonEngine.AUTOSAVE_PATH)
	_focus_start()
	hud.restyle()
	hud.open_title()


func _saves_loaded(ok: bool) -> void:
	if ok:
		Career.load_file()
		_apply_loaded_options()
		ok = not FileAccess.file_exists(TycoonEngine.AUTOSAVE_PATH) or bool(engine.load_from_file(TycoonEngine.AUTOSAVE_PATH)["ok"])
		_focus_start()
		hud.restyle()
		hud.open_title("settings")
	hud.toast(tr("UI_S_IMPORT_OK" if ok else "UI_S_IMPORT_BAD"), "info" if ok else "alert")


func _blow_horn() -> void:
	var id: String = (engine.state["driving"] as Dictionary).get("vehicle_id", "")
	for v: Dictionary in engine.state["vehicles"]:
		if v["id"] == id:
			audio_mgr.play(AudioManager.horn_of(v), -3.0)


func _fit_sky() -> void:
	# 새 판은 앞 판의 날씨를 물려받지 않는다
	var now: String = String(engine.state.get("weather", "clear"))
	($SkyRig as SkyRig).set_weather(now)
	world_builder.set_weather(now)
	cab_driving.set_rain_mode(now == "rain" or now == "storm")
	($SkyRig as SkyRig).set_world(Lands.of(engine)["look"].get("sky", ""))
	camera_rig._apply_lighting_preset(camera_rig.lighting_mode)


func _new_game(cfg: Dictionary) -> void:
	_cancel_tool()
	hud.title.close()
	engine.new_game(cfg.merged({"width": MAP_SIDE, "height": MAP_SIDE, "company_name": tr("UI_COMPANY_NAME")}))
	Career.d["games"] = int(Career.d["games"]) + 1
	_focus_start()
	hud.refresh()
	var m: Dictionary = MissionSystem.current(engine)
	hud.start_guide(m.get("id", "") == "m01")
	_guide_from = camera_rig.target_pos
	_advice_month = 0
	if not m.is_empty():
		_talk(m["talk"])
	_save_in = 1.0 if use_autosave else 0.0


# 지금 회사로 다음 이야기를 잇는다
func _carry_on(id: String) -> void:
	_cancel_tool()
	hud.title.close()
	if not hud.command({"type": "NEXT_MISSION", "mission": id})["ok"]:
		return
	hud._goal_sig = ""
	hud._goal_open = true
	hud.refresh()
	_talk(MissionSystem.current(engine)["talk"])
	_save_in = 1.0 if use_autosave else 0.0


func _talk(lines: Array) -> void:
	if not lines.is_empty() and not warming:
		hud.story.play(lines)


func _mission_done(info: Dictionary) -> void:
	var gain: Dictionary = Career.finish_mission(info["id"], info["medal"])
	_observe()
	hud.story.finished.connect(func() -> void: hud.show_result(info, gain), CONNECT_ONE_SHOT)
	hud.story.play(info["talk"])


# 달마다 업적과 수집 카드를 살핀다
func _observe() -> void:
	var got: Dictionary = Career.observe(engine)
	if not (got["badges"] as Array).is_empty():
		hud.toast(tr("UI_NEW_BADGE") % Cast.t(got["badges"][0]["name"]), "goal")
		audio_mgr.play("fanfare")
	elif not (got["cards"] as Array).is_empty():
		hud.toast(tr("UI_NEW_CARD") % Album.title(got["cards"][0]), "info")


# 배울 때가 된 일을 회사 사람이 한 번 알려 준다. 길잡이, 운전, 계획 중에는 끼어들지 않는다
var _advice_month: int = 0


func _advise() -> void:
	if warming or hud.guide_at >= 0 or hud.story.visible or hud.paper.visible or hud.title.visible or tool != "" or camera_rig.driving_locked or Soak.wanted():
		return
	var seen: Dictionary = Career.d["seen"]
	_advice_month = mini(_advice_month, Ext.month_no(engine))
	var a: Dictionary = Advice.pick(engine, seen, _advice_month)
	if a.is_empty():
		return
	seen["tip_" + String(a["id"])] = true
	Career.save_file()
	_advice_month = Ext.month_no(engine)
	hud.story.play([[a["who"], a["text"]]])
	if a.has("open"):
		hud.story.finished.connect(func() -> void:
			if hud.open_tab != "biz":
				hud.toggle_panel("biz")
			hud.open_business(a["open"]), CONNECT_ONE_SHOT)


func _buzz(ms: int) -> void:
	if OS.has_feature("mobile") and bool(Options.read("buzz")):
		Input.vibrate_handheld(ms)


func _autosave() -> void:
	if (engine.state["game_over"] as Dictionary).is_empty():
		if use_autosave:
			Career.save_file()
			engine.save_to_file(TycoonEngine.AUTOSAVE_PATH)
			if not cloud._busy:
				cloud.nudge()


func _notification(what: int) -> void:
	# 앱이 뒤로 가거나 닫힐 때 진행을 잃지 않게 저장한다
	if engine != null and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_autosave()
		cloud.nudge(true)
	elif engine != null and what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		cloud.returned()


# 첫 화면은 추천 노선의 두 도시가 함께 보이게 잡는다
func _focus_start() -> void:
	var pairs: Array = AiSystem.rank_pairs(engine, "player", "rail")
	if not (engine.state["routes"] as Array).is_empty() or pairs.is_empty():
		camera_rig.focus_world_pos(world_builder.grid_to_world(MAP_SIDE / 2, MAP_SIDE / 2), 58.0)
		return
	camera_rig.focus_pair(world_builder.grid_to_world(pairs[0]["a"].x, pairs[0]["a"].y), world_builder.grid_to_world(pairs[0]["b"].x, pairs[0]["b"].y))


func _process(delta: float) -> void:
	var speed: int = int(engine.state["speed"])
	if not hud.busy():
		Career.d["seconds"] = float(Career.d["seconds"]) + minf(delta, 1.0)
	if hud.story.visible:
		speed = 0  # 대화를 읽는 동안은 시간이 멈춘다
	if speed > 0:
		_accum += minf(delta, 0.25) * TICK_RATE * float(speed)
		var steps: int = int(_accum)
		_accum -= float(steps)
		for _i: int in range(mini(steps, MAX_TICKS_PER_FRAME)):
			engine.step_tick()
	camera_rig.advance_day(delta, float(speed) if not hud.title.visible else 1.0)
	world_builder.set_weather_anchor(camera_rig.target_pos)
	# 40프레임 아래로 3초 이어지면 3D 해상도만 한 단계 낮춘다. 글자와 버튼은 그대로 선명하다.
	_slow_time = _slow_time + delta if Engine.get_frames_per_second() < (24.0 if Engine.max_fps == 30 else 40.0) and Engine.get_process_frames() > 300 and not OS.has_feature("movie") else 0.0
	if _slow_time > 3.0 and get_viewport().scaling_3d_scale > 0.55:
		_slow_time = 0.0
		get_viewport().scaling_3d_scale = maxf(0.55, get_viewport().scaling_3d_scale * 0.85)
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0:
			_autosave()
	if hud.guide_at == 0 and not hud.busy() and camera_rig._target_goal.distance_to(_guide_from) > 12.0 and _hud_accum > 0.2:
		hud.guide_seen["camera"] = true
	_hud_accum += delta
	if _hud_accum >= 0.25:
		_hud_accum = 0.0
		hud.refresh()
	if ride != null and ride.active():
		_update_ride()
	elif not (engine.state["driving"] as Dictionary).is_empty():
		_update_driving()
	elif camera_rig.driving_locked and hud.is_driving():
		_stop_driving()  # 몰던 차가 팔리거나 길이 끊겼다


# ===== 도구 =====
func _start_tool(id: String) -> void:
	_cancel_tool()
	tool = id
	world_builder.show_grid(true)
	audio_mgr.play("ui_click")
	if id == "line":
		_mode = "rail"
		for m: String in ["rail", "road", "sea", "air"]:
			if Trials.banned(engine, "player", _mode):
				_mode = m
		hud.line_mode = _mode
		hud.show_hint(tr("UI_PICK_A"))
		_point_first_pair()
	elif id.begins_with("track:"):
		_mode = "rail" if id.ends_with("rail2") else id.trim_prefix("track:").get_slice("_", 0)
		hud.show_hint(tr("UI_PICK_TRACK_A"))
	elif id == "bulldoze":
		hud.show_hint(tr("UI_PICK_BULLDOZE"))
	else:
		hud.show_hint(tr("UI_PICK_SITE"))


# 길잡이를 따라 첫 노선을 놓을 때: 벌이가 좋은 짝 가운데 가장 가까운 두 도시를 보여 주고 핀을 꽂는다
func _point_first_pair() -> void:
	if hud.guide_at < 0 or GoalSystem.measure(engine, "lines") > 0:
		return
	var spots: Dictionary = {}
	for t: Dictionary in engine.state["towns"]:
		spots[Vector2i(t["x"], t["y"])] = true
	var good: Array = AiSystem.rank_pairs(engine, "player", "rail").filter(func(p: Dictionary) -> bool: return spots.has(p["a"]) and spots.has(p["b"])).slice(0, 8)
	if good.is_empty():
		return
	good.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return Vector2(p["a"] - p["b"]).length() < Vector2(q["a"] - q["b"]).length())
	var a: Vector2i = good[0]["a"]
	var b: Vector2i = good[0]["b"]
	hud.labels.picks = [Vector2(a), Vector2(b)]
	camera_rig.focus_pair(world_builder.grid_to_world(a.x, a.y), world_builder.grid_to_world(b.x, b.y))


# 목표 줄을 누르면: 이어야 할 두 곳에 핀을 꽂고 노선 도구를 켠다. 창에서 할 일은 그 창을 연다
func _show_way(kind: String, arg: String) -> void:
	var tab: String = {"trade_done": "biz", "side": "biz", "chain": "biz", "rnd": "biz", "public": "company", "takeover": "company", "lead": "company", "double": "lines", "electric": "lines"}.get(kind, "")
	if tab != "":
		if hud.open_tab != tab:
			hud.toggle_panel(tab)
		if kind == "trade_done":
			hud.open_business("trade")
		return
	var way: Dictionary = GoalHint.of(engine, kind, arg)
	if way.is_empty():
		return
	hud.close_panel()
	_start_tool("line")
	_set_line_mode(way["mode"])
	var a: Vector2i = way["from"]
	var b: Vector2i = way["to"]
	hud.labels.picks = [Vector2(a), Vector2(b)]
	if String(way["from_name"]) != "":
		hud.show_hint(tr("UI_WAY_HINT") % [Names.cargo(way["cargo"]), way["from_name"], way["to_name"]])
	camera_rig.focus_pair(world_builder.grid_to_world(a.x, a.y), world_builder.grid_to_world(b.x, b.y))


func _cancel_tool() -> void:
	hud.labels.picks = []
	tool = ""
	_from = Vector2i(-1, -1)
	_to = Vector2i(-1, -1)
	_via.clear()
	_quote = {}
	hud.line_mode = ""
	world_builder.clear_preview()
	hud.hide_plan()


# 노선을 고르는 도중에 철도·도로·바다·하늘을 바꾼다. 이미 찍은 지점은 그대로 둔다.
func _set_line_mode(mode: String) -> void:
	if tool != "line" or mode == hud.line_mode:
		return
	_mode = "road" if mode == "truck" else mode  # 트럭은 도로를 쓰되 화물 차량만 고른다
	hud.line_mode = mode
	hud.plan_opts.merge({"fast": false, "spec_id": "", "cars": 0, "count": 0, "platforms": 0, "loops": -1}, true)
	_via.clear()
	audio_mgr.play("ui_click")
	if _to.x >= 0:
		_refresh_plan()
	elif _from.x >= 0:
		hud.show_hint(tr("UI_PICK_B") % _place_name(_from))
	else:
		hud.show_hint(tr("UI_PICK_A"))


func _input(event: InputEvent) -> void:
	# 달리는 차량을 화면 거리(44pt)로 고르기 위해 마지막 손가락·클릭 자리를 기억한다
	if event is InputEventScreenTouch:
		_last_tap_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_last_tap_pos = event.position


func _on_tile(tile: Vector2i) -> void:
	hud.close_panel()
	if tool == "line" or tool.begins_with("track:"):
		_pick_point(tile)
	elif tool.begins_with("station:"):
		if hud.command({"type": "BUILD_STATION", "kind": tool.trim_prefix("station:"), "x": tile.x, "y": tile.y})["ok"]:
			_cancel_tool()
	elif tool.begins_with("plant:"):
		if hud.command({"type": "FUND_INDUSTRY", "kind": tool.trim_prefix("plant:"), "x": tile.x, "y": tile.y})["ok"]:
			_cancel_tool()
	elif tool == "bulldoze":
		_bulldoze(tile)
	else:
		_inspect(tile)
	_last_tap_pos = Vector2.INF


func _bulldoze(tile: Vector2i) -> void:
	var used: int = BuildSystem.routes_using(engine, tile).size()
	var cmd: Dictionary = {"type": "BULLDOZE", "x": tile.x, "y": tile.y}
	if used > 0 and engine.tile_at(tile)["station_id"] == "":
		hud.ask(tr("UI_BULLDOZE"), tr("UI_BULLDOZE_B") % used, cmd)
	else:
		hud.command(cmd)


# 첫 번째·두 번째 지점, 그 뒤에는 경유지. 경유지 핀을 다시 누르면 지운다.
func _pick_point(tile: Vector2i) -> void:
	audio_mgr.play("ui_click")
	_buzz(10)
	if _from.x < 0:
		_from = tile
		if not hud.labels.picks.is_empty():
			# 두 번째 핀을 먼저 눌러도 괜찮다. 남은 쪽을 가리킨다
			hud.labels.picks.remove_at(0 if hud.labels.picks[0].distance_to(Vector2(tile)) <= hud.labels.picks[-1].distance_to(Vector2(tile)) else 1)
		world_builder.show_path_preview({"valid": true, "tiles": [tile]}, [tile])
		hud.show_hint(tr("UI_PICK_B") % _place_name(tile))
		return
	if _to.x < 0:
		_to = tile
		hud.labels.picks = []
		_show_both.call_deferred()
	else:
		for i: int in range(_via.size()):
			if Vector2(_via[i]).distance_to(Vector2(tile)) <= 1.0:
				_via.remove_at(i)
				_refresh_plan()
				return
		_insert_via(tile)
	_refresh_plan()


# 견적 창이 커지면서 고른 곳을 가리면, 두 곳이 모두 보이게 물러난다
func _show_both() -> void:
	for _i: int in range(4):
		await get_tree().process_frame
	if _to.x < 0 or not hud._plan.visible:
		return
	var ends: Array = [world_builder.grid_to_world(_from.x, _from.y), world_builder.grid_to_world(_to.x, _to.y)]
	var view: Vector2 = get_viewport().get_visible_rect().size
	for p: Vector3 in ends:
		var at: Vector2 = camera_rig.camera.unproject_position(p)
		if hud.blocks(at) or not Rect2(Vector2.ZERO, view).grow(-20.0).has_point(at):
			camera_rig.focus_pair(ends[0], ends[1], hud._plan.position.y / view.y)
			return


# 새 경유지는 가장 덜 돌아가는 구간 사이에 넣는다.
func _insert_via(tile: Vector2i) -> int:
	var pts: Array = [_from] + _via + [_to]
	var best: int = 0
	var best_extra: float = INF
	for i: int in range(pts.size() - 1):
		var a := Vector2(pts[i])
		var b := Vector2(pts[i + 1])
		var extra: float = a.distance_to(Vector2(tile)) + Vector2(tile).distance_to(b) - a.distance_to(b)
		if extra < best_extra:
			best_extra = extra
			best = i
	_via.insert(best, tile)
	return best


# 미리보기 선 위에서 시작한 끌기는 경로를 고치는 동작이고, 나머지 끌기는 지도 이동이다.
func _claim_drag(tile: Vector2i) -> bool:
	if _to.x < 0 or _quote.is_empty():
		return false
	for i: int in range(_via.size()):
		if Vector2(_via[i]).distance_to(Vector2(tile)) <= 1.0:
			_drag_via = i
			return true
	for p: Vector2i in _quote["tiles"]:
		if Vector2(p).distance_to(Vector2(tile)) <= 0.8 and p != _from and p != _to and _via.size() < 10:
			_drag_via = _insert_via(tile)
			return true
	return false


func _on_drag_moved(tile: Vector2i) -> void:
	if _drag_via >= 0 and _drag_via < _via.size() and _via[_drag_via] != tile:
		_via[_drag_via] = tile
		_refresh_plan()


func _refresh_plan() -> void:
	if _from.x < 0 or _to.x < 0:
		return
	var pins: Array = [_from] + _via + [_to]
	if tool == "line":
		_quote = LinePlanner.quote(engine, "player", {"mode": _mode, "from": _from, "to": _to, "via": _via, "double": hud.plan_opts["double"], "fast": hud.plan_opts["fast"], "spec_id": hud.plan_opts["spec_id"], "count": hud.plan_opts["count"], "cars": hud.plan_opts["cars"], "way": hud.plan_opts["way"], "platforms": hud.plan_opts["platforms"], "loops": hud.plan_opts["loops"], "only": {"truck": "freight", "road": "pax"}.get(hud.line_mode, "")})
		hud.show_line_quote(_quote, "%s → %s" % [_place_name(_from), _place_name(_to)])
	else:
		_quote = BuildSystem.quote_path(engine, "player", _mode, pins, "direct" if tool.ends_with("_tunnel") else "balanced", tool.ends_with("rail2"), tool.ends_with("_fast"))
		hud.show_track_quote(_quote, tr("UI_TRACK_PLAN"))
	world_builder.show_path_preview(_quote, pins)


func _place_name(tile: Vector2i) -> String:
	var t: Dictionary = LinePlanner.resolve_target(engine, "player", RouteSystem.STATION_KIND[_mode], tile)
	return t["name"] if t["name"] != "" else tr("UI_HERE")


func _confirm_plan() -> void:
	if _quote.is_empty() or not _quote["valid"]:
		return
	var cmd: Dictionary
	if tool == "line":
		cmd = {"type": "BUILD_LINE", "mode": _mode, "from": _from, "to": _to, "via": _via.duplicate(), "double": _quote["double"], "fast": _quote["fast"], "spec_id": _quote["spec_id"], "count": _quote["count"], "cars": _quote["cars"], "way": hud.plan_opts["way"], "platforms": _quote["platforms"], "loops": _quote["loops"]}
	else:
		cmd = {"type": "BUILD_PATH", "mode": _mode, "waypoints": [_from] + _via + [_to], "double": tool.ends_with("rail2"), "fast": tool.ends_with("_fast"), "strategy": "direct" if tool.ends_with("_tunnel") else "balanced"}
	var ends: Array = [world_builder.grid_to_world(_from.x, _from.y), world_builder.grid_to_world(_to.x, _to.y)]
	if hud.command(cmd)["ok"]:
		_cancel_tool()
		camera_rig.focus_pair(ends[0], ends[1])


# ===== 살펴보기 =====
func _inspect(tile: Vector2i) -> void:
	var t: Dictionary = engine.tile_at(tile)
	var car: Dictionary = _vehicle_at(tile)
	if not car.is_empty():
		hud.show_vehicle(car)
		return
	if bool(t["damaged"]) and t["rail_owner"] == "player":
		hud.show_info(tr("UI_DAMAGED"), tr("UI_DAMAGED_B"), [UiKit.button(tr("UI_REPAIR") % Msg.money(int(GameData.COSTS["repair"])), func() -> void:
			hud.command({"type": "REPAIR_TRACK", "x": tile.x, "y": tile.y})
			_cancel_tool(), "Primary", "wrench")])
		return
	if t["station_id"] != "":
		_show_station(t["station_id"])
		return
	var hit: Dictionary = LinePlanner.resolve_target(engine, "player", "rail", tile)
	var from_here: Button = UiKit.button(tr("UI_LINE_FROM"), func() -> void:
		_start_tool("line")
		_pick_point(hit["pos"]), "Primary", "line")
	match String(hit["kind"]):
		"town":
			for town: Dictionary in engine.state["towns"]:
				if town["id"] == hit["id"]:
					hud.show_info(hit["name"], tr("UI_TOWN_B") % [int(town["population"]), roundi(SupplySystem.daily_passengers(town)), int(town["service_score"])], [from_here])
		"industry":
			_show_plant(hit["id"])
		"station":
			_show_station(hit["id"])
		_:
			hud.hide_plan()


# 누른 곳 가까이에서 달리는 차량. 화면에서 손가락 크기(44pt) 반지름 안이면 집는다
func _vehicle_at(tile: Vector2i) -> Dictionary:
	var on_station: bool = engine.tile_at(tile)["station_id"] != ""
	var best: Dictionary = {}
	var cam: Camera3D = camera_rig.camera if camera_rig != null else null
	if cam != null and _last_tap_pos.is_finite():
		var near_px: float = VEHICLE_TAP_RADIUS
		for v: Dictionary in engine.state["vehicles"]:
			if on_station and v["state"] == "loading":
				continue
			var d_px: float = INF
			if vehicle_manager != null:
				var vis_pos: Vector3 = vehicle_manager.position_of(v["id"])
				if vis_pos != Vector3.INF and not cam.is_position_behind(vis_pos):
					d_px = minf(d_px, cam.unproject_position(vis_pos).distance_to(_last_tap_pos))
			if world_builder != null:
				var grid_pos: Vector3 = world_builder.grid_to_world(float(v["x"]), float(v["y"]))
				if not cam.is_position_behind(grid_pos):
					d_px = minf(d_px, cam.unproject_position(grid_pos).distance_to(_last_tap_pos))
			if d_px <= near_px:
				near_px = d_px
				best = v
		if not best.is_empty():
			return best
	var near: float = 1.3
	for v: Dictionary in engine.state["vehicles"]:
		if on_station and v["state"] == "loading":
			continue
		var d: float = Vector2(float(v["x"]), float(v["y"])).distance_to(Vector2(tile))
		if d < near:
			near = d
			best = v
	return best


# 역: 대기, 평가, 노선, 이어진 터미널까지. 남의 역도 볼 수 있다
func _show_station(id: String) -> void:
	var st: Dictionary = engine._find_station(id)
	if st.is_empty():
		hud.hide_plan()
		return
	var actions: Array = []
	if st["owner_id"] == "player":
		actions.append(_from_here(Vector2i(st["x"], st["y"])))
		if (st["kind"] == "rail" or st["kind"] == "hyperloop") and Traffic.platform_count(st) < Balance.PLATFORMS_MAX:
			actions.append(UiKit.button(tr("UI_ADD_PLATFORM") % Msg.money(int(GameData.COSTS["platform"])), func() -> void:
				hud.command({"type": "ADD_PLATFORM", "station_id": id})
				_show_station(id)))
	hud.show_card(Names.station(st), "%s · %s" % [tr("UI_KIND_" + String(st["kind"]).to_upper()), Names.company(engine.get_company(st["owner_id"]))], PlaceCard.station(engine, st), actions, _show_station.bind(id))


func _from_here(at: Vector2i) -> Button:
	return UiKit.button(tr("UI_LINE_FROM"), func() -> void:
		_start_tool("line")
		_pick_point(at), "Primary", "line")


func _show_plant(id: String) -> void:
	var ind: Dictionary = engine._find_industry(id)
	if ind.is_empty():
		hud.hide_plan()
		return
	var mine: int = int(ind["owner_shares"].get("player", 0))
	var buttons: Array = [_from_here(Vector2i(ind["x"], ind["y"]))]
	var again: Callable = _show_plant.bind(id)
	if mine > 0 and PlantTech.tech(ind) < PlantTech.TOP:
		buttons.append(UiKit.button(tr("UI_PL_INVEST") % Msg.money(PlantTech.short_of(PlantTech.prepare(ind))), func() -> void:
			hud.command({"type": "INVEST_TECH", "industry_id": id})
			again.call(), "", "wrench"))
	if mine < 100:
		buttons.append(UiKit.button(tr("UI_PL_STAKE") % Msg.money(int(float(ind["valuation"]) * 0.25)), func() -> void:
			hud.command({"type": "INVEST_INDUSTRY", "industry_id": id, "step": 25})
			again.call()))
	if mine >= 50 and int(ind["level"]) < 3:
		buttons.append(UiKit.button(tr("UI_UPGRADE") % Msg.money(IndustrySystem.upgrade_cost(ind)), func() -> void:
			hud.command({"type": "UPGRADE_INDUSTRY", "industry_id": id})
			again.call()))
	hud.show_card("%s  Lv.%d" % [Names.industry(ind), int(ind["level"])], tr("UI_PL_SUB") % [mine], PlaceCard.plant(engine, ind), buttons, again)


# ===== 함께 타기 =====
var ride: RideAlong

func _start_ride(vehicle_id: String) -> void:
	if ride == null:
		ride = RideAlong.new()
		add_child(ride)
	ride.fleet = vehicle_manager
	ride.world = world_builder
	ride.camera = camera_rig.camera
	if not ride.active():
		_speed_before_drive = int(engine.state["speed"])
		if int(engine.state["speed"]) != 1:
			engine.dispatch({"type": "SET_SPEED", "speed": 1})
	_cancel_tool()
	hud.hide_plan()
	camera_rig.driving_locked = true
	ride.start(vehicle_id)
	hud.set_driving(true, true)
	hud.set_ride_view(RideAlong.VIEWS[ride.view])


func _stop_ride() -> void:
	var p: Array = vehicle_manager.pose_of(ride.vehicle_id)
	ride.stop()
	camera_rig.driving_locked = false
	engine.dispatch({"type": "SET_SPEED", "speed": _speed_before_drive})
	hud.set_driving(false)
	if not p.is_empty():
		camera_rig.focus_world_pos(p[0], 40.0)


# 다른 종류의 탈것으로 갈아탄다. 기차 → 버스와 트럭 → 배 → 비행기 순서로, 있는 것만
func _next_ride() -> void:
	var list: Array = (engine.state["vehicles"] as Array).filter(func(v: Dictionary) -> bool: return v["state"] != "stranded")
	if list.is_empty():
		return
	var kind_of := func(v: Dictionary) -> String: return "truck" if v["mode"] == "road" and FleetView.TRUCKS.has(v["spec_id"]) else String(v["mode"])
	var order: Array = ["rail", "road", "truck", "sea", "air", "hyperloop"]
	var now: Array = list.filter(func(v: Dictionary) -> bool: return v["id"] == ride.vehicle_id)
	var at: int = order.find(kind_of.call(now[0])) if not now.is_empty() else -1
	for k: int in range(1, order.size() + 1):
		var want: String = order[(at + k) % order.size()]
		var some: Array = list.filter(func(v: Dictionary) -> bool: return kind_of.call(v) == want and v["id"] != ride.vehicle_id)
		if not some.is_empty():
			var own: Array = some.filter(func(v: Dictionary) -> bool: return v["owner_id"] == "player" and v["state"] == "moving")
			_start_ride((own if not own.is_empty() else some).pick_random()["id"])
			return


func _update_ride() -> void:
	for v: Dictionary in engine.state["vehicles"]:
		if v["id"] != ride.vehicle_id:
			continue
		var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
		var route: Dictionary = engine._find_route(v["route_id"])
		var what: String = tr("UI_DRV_LOADING") if v["state"] == "loading" else Names.vehicle_spec(v["spec_id"])
		var carry: Array = (v["loads"] as Array).map(func(l: Dictionary) -> String: return "%s %d" % [Names.cargo(l["cargo"]), int(l["qty"])])
		hud.update_drive({"kmh": float(v["v"]) * float(spec["max_kmh"]) / maxf(0.01, float(v["speed"])) if v["state"] != "loading" else 0.0, "over": false, "advice": what, "advice_color": UiKit.SKY if v["state"] == "loading" else UiKit.TEXT,
			"info": "%s\n%s" % [RouteSystem.display_name(engine, route), ", ".join(carry) if not carry.is_empty() else tr("UI_RIDE_EMPTY")]})
		return
	_stop_ride()


# ===== 운전 =====
func _start_driving(route_id: String) -> void:
	for v: Dictionary in engine.state["vehicles"]:
		if v["route_id"] == route_id and v["mode"] in ["rail", "hyperloop"]:
			var res: Dictionary = engine.dispatch({"type": "START_DRIVING", "vehicle_id": v["id"]})
			hud.toast(res["message"], "info" if res["ok"] else "alert")
			if not res["ok"]:
				return
			_speed_before_drive = maxi(1, int(engine.state["speed"]))
			engine.dispatch({"type": "SET_SPEED", "speed": 1})
			camera_rig.driving_locked = true
			vehicle_manager.hidden_vehicle = v["id"]
			hud.set_driving(true)
			cab_driving.start_session(v, engine._find_route(route_id), vehicle_manager.get_route_curve(route_id), camera_rig.camera)
			return
	hud.toast(tr("UI_NO_TRAIN"), "alert")


func _stop_driving() -> void:
	var res: Dictionary = engine.dispatch({"type": "STOP_DRIVING"})
	cab_driving.finish_and_exit()
	vehicle_manager.hidden_vehicle = ""
	camera_rig.driving_locked = false
	engine.dispatch({"type": "SET_SPEED", "speed": _speed_before_drive})
	hud.set_driving(false)
	if res["ok"]:
		hud.toast(res["message"], "goal")


func _update_driving() -> void:
	var d: Dictionary = engine.state["driving"]
	for v: Dictionary in engine.state["vehicles"]:
		if v["id"] != d["vehicle_id"]:
			continue
		var spec: Dictionary = GameData.get_vehicle_spec(v["spec_id"])
		var to_kmh: float = float(spec["max_kmh"]) / float(v["speed"])
		var over: bool = float(v["v"]) > float(d["limit"]) * Balance.DRIVE_OVER_MARGIN
		var text: String = tr("UI_DRV_GO")
		var col: Color = UiKit.GOOD
		if v["state"] == "loading":
			text = tr("UI_DRV_LOADING"); col = UiKit.SKY
		elif v["state"] == "waiting":
			text = tr("UI_DRV_SIGNAL"); col = UiKit.BAD
		elif float(v["v"]) > float(d["advice"]) * 1.02:
			text = tr("UI_DRV_BRAKE"); col = UiKit.GOLD
		hud.update_drive({"kmh": float(v["v"]) * to_kmh, "over": over, "advice": text, "advice_color": col,
			"info": tr("UI_DRV_INFO") % [roundi(DriveSystem.comfort(d) * 100.0), OpsSystem.load_total(v), int(v["capacity"]), Msg.money(int(d["bonus"]))]})
		cab_driving.feed(vehicle_manager.curve_position(v["id"]), int(v["direction"]), float(v["v"]) * to_kmh, float(d["throttle"]), float(d["brake"]), over, vehicle_manager.side_offset(v["id"]))
		return
	_stop_driving()
