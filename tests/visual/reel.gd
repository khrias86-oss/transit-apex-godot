extends "res://tests/visual/trailer.gd"

# 진행 보고 영상(소리 포함). 장면을 준비하는 동안은 검은 화면이고, 그 구간은 CUT 기록을 보고 tools/lab/reel.sh가 잘라 낸다.
# 실제 게임이 도는 모습 그대로다. 노선은 게임 명령으로 놓고, 자금만 넉넉히 주고 시작한다.

var _black: ColorRect
var _title: Label
var _sub: Label
var _dark_from: int = 0
var _n: int = 0


func _play() -> void:
	for _i: int in range(5):
		await process_frame
	main.use_autosave = false
	RenderingServer.render_loop_enabled = not OS.has_environment("REEL_DRY") # --fixed-fps로만 쓴다
	hud = main.hud
	print("LOG 창 %s 보이는 크기 %s 그림 %s 배율 %s" % [root.size, root.get_visible_rect().size, root.get_texture().get_size(), root.content_scale_factor])
	_overlay()
	_cap.visible = false
	_cap.add_theme_font_size_override("font_size", 24)
	_cap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cap.offset_top = -34
	_cap.offset_bottom = -34
	var top := CanvasLayer.new()
	top.layer = 30
	root.add_child(top)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_black)
	_dark_from = Engine.get_process_frames()
	var rows: VBoxContainer = VBoxContainer.new()
	rows.theme = UiKit.theme()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 58)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 24)
	for l: Label in [_title, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
		rows.add_child(l)
	top.add_child(rows)
	var want: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			want = a.trim_prefix("--only=").split(",")
	for scene: String in ["open", "first", "double", "steam", "street", "land", "desert", "arctic", "delta", "sea", "air", "ride", "tunnel", "city", "future", "biz", "cab", "moon", "mars", "end"]:
		if want.is_empty() or want.has(scene):
			print("SCENE %s %d" % [scene, Engine.get_process_frames()])
			await call("_s_" + scene)
	quit()


# ===== 도우미 =====
# 화면 단추가 있는 장면에서는 글을 비켜 놓는다. at: 가로 위치(0~1), y: 위에서부터
func _place_cap(top: float = -1.0, at: float = 0.5) -> void:
	_cap.anchor_left = at
	_cap.anchor_right = at
	_cap.anchor_top = 0.0 if top >= 0.0 else 1.0
	_cap.anchor_bottom = _cap.anchor_top
	_cap.offset_top = top if top >= 0.0 else -34.0
	_cap.offset_bottom = _cap.offset_top


func _open_curtain() -> void:
	print("CUT %d %d" % [_dark_from, Engine.get_process_frames()])
	for i: int in range(18):
		_black.color.a = 1.0 - float(i + 1) / 18.0
		await process_frame


func _shut() -> void:
	if OS.has_environment("REEL_DRY"):
		# 녹화 없이 장면마다 마지막 화면만 찍어 본다
		RenderingServer.render_loop_enabled = true
		for _i: int in range(5):
			await process_frame
		_n += 1
		root.get_texture().get_image().save_png("%s_%02d.png" % [OS.get_environment("REEL_DRY"), _n])
		RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for i: int in range(18):
		_black.color.a = float(i + 1) / 18.0
		await process_frame
	_say("")
	_title.text = ""
	_sub.text = ""
	_dark_from = Engine.get_process_frames()


func _new(cfg: Dictionary, plan: Dictionary = {}, light: String = "day", warm: int = 200, trains: int = 4) -> void:
	var eng: TycoonEngine = main.engine
	hud.title.close()
	eng.new_game({"width": 150, "height": 150, "ai_count": 0}.merged(cfg, true))
	if not plan.is_empty():
		eng.get_player()["cash"] = 900000000
	for mode: String in plan:
		var left: int = plan[mode]
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if left <= 0:
				break
			if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": trains})["ok"]:
				left -= 1
	hud.story.visible = false
	main.camera_rig.lighting_mode = light
	main.camera_rig._apply_lighting_preset(light)
	for _t: int in range(warm):
		eng.step_tick()
	eng.state["weather"] = "clear"
	eng.state["weather_until"] = 1 << 40
	eng.weather_changed.emit("clear")
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	hud.guide_at = -1
	hud.refresh()
	_ui(false)
	for _i: int in range(150):
		await process_frame


func _ui(on: bool) -> void:
	hud.visible = on
	hud.labels.visible = on


func _cam(p: Vector3, yaw: float, pitch: float, dist: float) -> void:
	var rig: CameraRig3D = main.camera_rig
	rig._target_goal = p
	rig.target_pos = p
	rig._target_dist = dist
	rig.distance = dist
	rig._target_pitch = pitch
	rig.pitch = pitch
	rig._target_yaw = yaw
	rig.yaw = yaw


# sec 동안 천천히 돌고 다가간다
func _drift(sec: float, turn: float, zoom: float, move: Vector3 = Vector3.ZERO) -> void:
	var rig: CameraRig3D = main.camera_rig
	var n: int = roundi(sec * 30.0)
	for i: int in range(n):
		rig._target_yaw += turn / float(n)
		rig._target_dist *= pow(zoom, 1.0 / float(n))
		rig._target_goal += move / float(n)
		await process_frame


func _ride(mode: String, want: Callable = Callable(), anywhere: bool = false) -> Dictionary:
	var best: Dictionary = {}
	for v: Dictionary in main.engine.state["vehicles"]:
		if v["mode"] != mode or v["state"] != "moving":
			continue
		# 역이나 항구를 벗어나 길 가운데를 달리는 것만 고른다
		var n: float = float((main.engine._find_route(v["route_id"])["path"] as Array).size())
		var part: float = float(v["path_index"]) / maxf(1.0, n)
		if not anywhere and (part < 0.25 or part > 0.6):
			continue
		if main.vehicle_manager.position_of(v["id"]) != Vector3.INF and (not want.is_valid() or want.call(v)):
			if best.is_empty() or float(v["v"]) > float(best["v"]):
				best = v
	if best.is_empty() and not anywhere:
		return _ride(mode, want, true)
	return best


# 차량 하나를 따라간다
func _follow(v: Dictionary, sec: float, yaw_off: float, pitch: float, dist: float, turn: float = 0.35) -> void:
	if v.is_empty():
		print("LOG 따라갈 차량 없음")
		return
	var fm: Node = main.vehicle_manager
	var a: Vector3 = fm.position_of(v["id"])
	for _i: int in range(6):
		await process_frame
	var b: Vector3 = fm.position_of(v["id"])
	var dir: Vector3 = (b - a).normalized() if a.distance_to(b) > 0.001 else Vector3.FORWARD
	_cam(b, atan2(-dir.x, -dir.z) + yaw_off, pitch, dist)
	for _i: int in range(40):
		main.camera_rig._target_goal = fm.position_of(v["id"])
		await process_frame
	await _open_curtain()
	for i: int in range(roundi(sec * 30.0)):
		var at: Vector3 = fm.position_of(v["id"])
		if at != Vector3.INF:
			main.camera_rig._target_goal = at
		main.camera_rig._target_yaw += turn / (sec * 30.0)
		await process_frame


func _town_at(i: int) -> Vector3:
	var t: Dictionary = main.engine.state["towns"][i]
	return main.world_builder.grid_to_world(t["x"], t["y"])


# ===== 장면 =====
func _s_open() -> void:
	await _new({"seed": 77, "start_era": 2}, {"rail": 3, "road": 3}, "day")
	main.camera_rig.lighting_mode = "sunset"
	main.camera_rig._apply_lighting_preset("sunset")
	_cam(_town_at(0), 0.4, 0.42, 120.0)
	for _i: int in range(60):
		await process_frame
	_title.text = "Trans Empire"
	_sub.text = "개발 중 플레이 영상 · 2026년 12월 30일"
	await _open_curtain()
	await _drift(6.5, 0.5, 0.6)
	await _shut()


func _s_first() -> void:
	await _new({"seed": 202604, "start_era": 1})
	_ui(true)
	var eng: TycoonEngine = main.engine
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	var a: Vector2i = pairs[0]["a"]
	var b: Vector2i = pairs[0]["b"]
	main.camera_rig.focus_pair(main.world_builder.grid_to_world(a.x, a.y), main.world_builder.grid_to_world(b.x, b.y))
	for _i: int in range(70):
		await process_frame
	_place_cap(112.0)
	_say("1950년. 두 곳을 누르면 첫 철길이 놓입니다")
	await _open_curtain()
	await _press(hud._rail_btns["lines"])
	await _wait(0.6)
	await _press(hud._panel_body.get_child(0))
	await _wait(0.8)
	await _tap_tile(a)
	await _wait(0.6)
	await _tap_tile(b)
	_say("드는 돈, 예상 수입, 본전 뽑는 날을 먼저 봅니다")
	await _wait(3.0)
	for x: Node in hud._plan.find_children("*", "Button", true, false):
		if (x as Button).theme_type_variation == "Primary":
			await _press(x)
			break
	_say("")
	await _wait(3.5)
	await _shut()
	_place_cap()


# 막힌 외길을 단추 하나로 복선으로 바꾼다
func _s_double() -> void:
	await _new({"seed": 77, "start_era": 1}, {"rail": 3}, "day", 900, 4)
	var eng: TycoonEngine = main.engine
	var r: Dictionary = {}
	for x: Dictionary in eng.state["routes"]:
		if r.is_empty() or (BuildSystem.quote_double(eng, x)["tiles"] as Array).size() > (BuildSystem.quote_double(eng, r)["tiles"] as Array).size():
			r = x
	(eng.state["routes"] as Array).erase(r)
	(eng.state["routes"] as Array).push_front(r)
	var path: Array = r["path"]
	var a: Vector2 = path[path.size() / 4]
	var b: Vector2 = path[path.size() * 3 / 4]
	_ui(true)
	hud.labels.visible = false
	hud._modal.visible = false
	main.camera_rig.focus_pair(main.world_builder.grid_to_world(int(a.x), int(a.y)), main.world_builder.grid_to_world(int(b.x), int(b.y)))
	hud.refresh()
	for _i: int in range(80):
		await process_frame
	_place_cap(-1.0, 0.30)
	_say("외길에서 열차가 서로 기다리면")
	await _open_curtain()
	await _press(hud._rail_btns["lines"])
	await _wait(2.0)
	var want: Button = null
	for x: Node in hud._panel_body.find_children("*", "Button", true, false):
		if (x as Button).text.contains("복선으로"):
			want = x
			break
	if want != null:
		await _press(want)
		await _wait(1.6)
		for x: Node in hud._modal_box.find_children("*", "Button", true, false):
			if (x as Button).theme_type_variation == "Primary":
				await _press(x)
				break
	_say("단추 하나로 복선이 깔리고, 길이 풀립니다")
	await _wait(0.8)
	hud.close_panel()
	await _drift(5.0, 0.3, 0.75)
	await _shut()
	_place_cap()


# 그 땅의 도시를 가까이서 한 바퀴 돈다
func _tour(land: String, say: String, era: int, dist: float = 40.0) -> void:
	await _new({"seed": {"arctic": 91, "delta": 64, "mars": 52}.get(land, 77), "preset": land, "start_era": era}, {"rail": 3, "road": 1}, "day", 200)
	_cam(_town_at(0), 0.7, 0.42, dist)
	for _i: int in range(110):
		await process_frame
	_say(say)
	await _open_curtain()
	await _drift(5.5, 0.55, 0.85)
	await _shut()


func _s_desert() -> void:
	await _tour("desert", "사막 도시에는 흙벽 집과 야자수 거리가 있습니다", 1)


func _s_arctic() -> void:
	await _tour("arctic", "북극 마을에는 색색 나무집이 눈을 이고 있습니다", 1)


func _s_delta() -> void:
	await _tour("delta", "삼각주에는 기와집과 논이 있습니다", 1)


func _s_future() -> void:
	await _new({"seed": 77, "start_era": 5}, {"rail": 2, "road": 3}, "day", 260)
	_cam(_town_at(0), 0.6, 0.44, 84.0)
	for _i: int in range(90):
		await process_frame
	_say("2035년에는 숲을 두른 아파트와 나무 고층 건물이 섭니다")
	await _open_curtain()
	await _drift(7.5, 0.6, 0.5)
	await _shut()


func _s_steam() -> void:
	await _new({"seed": 202604, "start_era": 1}, {"rail": 5}, "day", 160)
	_say("기차는 비탈에서 느려지고, 외길에서는 서로 기다립니다")
	await _follow(_ride("rail"), 9.0, 2.5, 0.52, 12.0, -0.7)
	await _shut()


func _s_wait() -> void:
	await _new({"seed": 77, "start_era": 1}, {"rail": 4}, "day", 700, 2)
	var best: Dictionary = {}
	for st: Dictionary in main.engine.state["stations"]:
		if st["kind"] == "rail" and (best.is_empty() or float(st["waiting"].get("passengers", 0.0)) > float(best["waiting"].get("passengers", 0.0))):
			best = st
	var node: Node3D = main.world_builder.stations_view._nodes[best["id"]]
	var d: Vector3 = node.global_transform.basis * Vector3.LEFT
	_cam(node.global_position + Vector3(0, 0.5, 0), atan2(d.x, d.z) - 0.10, 0.30, 8.2)
	for _i: int in range(330):
		await process_frame
	_say("기다리는 손님이 승강장에 서 있다가, 열차가 오면 탑니다")
	await _open_curtain()
	await _drift(8.0, -0.45, 0.80)
	await _shut()


func _s_land() -> void:
	await _new({"seed": 77, "start_era": 1}, {"rail": 4}, "day", 200)
	var eng: TycoonEngine = main.engine
	var at := Vector2i(-1, -1)
	var near: float = 1e9
	for y: int in range(150):
		for x: int in range(150):
			if main.world_builder._country_at(x, y, eng.tile_at(Vector2i(x, y))) == "windmill_a":
				for r: Dictionary in eng.state["routes"]:
					var path: Array = r.get("path", [])
					for i: int in range(0, path.size(), 4):
						var gap: float = Vector2(x, y).distance_to(Vector2(path[i][0], path[i][1]) if path[i] is Array else Vector2(path[i]))
						if gap < near:
							near = gap
							at = Vector2i(x, y)
	print("LOG 풍차 %s 철길까지 %.1f" % [at, near])
	_cam(main.world_builder.grid_to_world(at.x, at.y) + Vector3(0, 1.8, 0), 5.2, 0.22, 17.0)
	for _i: int in range(120):
		await process_frame
	_say("풍차가 도는 들판")
	await _open_curtain()
	await _drift(3.6, 0.35, 0.85)
	await _shut()
	_cam(_herd_spot() + Vector3(0, 0.4, 0), 5.4, 0.30, 9.0)
	for _i: int in range(60):
		await process_frame
	_say("풀밭에는 소와 양, 바닷가에는 갈매기가 있습니다")
	await _open_curtain()
	await _drift(3.8, 0.5, 0.75)
	await _shut()


# 가축이 가장 많이 모인 자리
func _herd_spot() -> Vector3:
	var all: Array = []
	for m: Node in main.world_builder.wildlife._pasture.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (m as MultiMeshInstance3D).multimesh
		for i: int in range(mm.instance_count):
			all.append(((m as MultiMeshInstance3D).transform * mm.get_instance_transform(i)).origin)
	var best := Vector3.ZERO
	var top: int = 0
	for p: Vector3 in all:
		var n: int = all.filter(func(q: Vector3) -> bool: return p.distance_to(q) < 2.4).size()
		if n > top:
			top = n
			best = p
	print("LOG 가축 %d마리 가운데 %d마리 모인 곳 %s" % [all.size(), top, best])
	return best


func _s_street() -> void:
	await _new({"seed": 77, "start_era": 2}, {"road": 6, "rail": 2}, "day", 260)
	_say("도시마다 다른 명물, 신호를 지키는 자동차와 버스, 화물을 나르는 트럭")
	_cam(_town_at(0), 0.7, 0.62, 30.0)
	for _i: int in range(60):
		await process_frame
	await _open_curtain()
	await _drift(8.0, 0.55, 0.62)
	await _shut()


func _s_sea() -> void:
	await _new({"seed": 23, "preset": "archipelago", "start_era": 2}, {"sea": 5}, "day", 300)
	_say("섬과 섬은 배로 잇습니다")
	await _follow(_ride("sea"), 7.0, 2.6, 0.26, 17.0, 0.5)
	await _shut()


func _s_air() -> void:
	await _new({"seed": 808, "preset": "archipelago", "start_era": 2}, {"air": 4}, "day", 260)
	_say("먼 도시는 하늘길로")
	await _follow(_ride("air"), 7.0, 2.4, 0.36, 15.0, -0.5)
	await _shut()


func _s_tunnel() -> void:
	await _new({"seed": 47, "preset": "highland", "start_era": 3}, {}, "day", 1)
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 900000000
	var towns: Array = eng.state["towns"]
	var made: int = 0
	for i: int in range(towns.size()):
		for j: int in range(i + 1, towns.size()):
			var a := Vector2i(towns[i]["x"], towns[i]["y"])
			var b := Vector2i(towns[j]["x"], towns[j]["y"])
			if made < 5 and Vector2(a).distance_to(Vector2(b)) < 60.0:
				if eng.dispatch({"type": "BUILD_LINE", "mode": ["rail", "road"][made % 2], "fast": true, "way": "direct", "from": a, "to": b, "count": 4})["ok"]:
					made += 1
	for _t: int in range(260):
		eng.step_tick()
	for _i: int in range(120):
		await process_frame
	_say("산은 터널로 뚫고, 고속철도와 고속도로를 놓습니다")
	var mm: MultiMeshInstance3D = null
	for lot: Node in main.world_builder.way_view._root.get_children():
		if lot is MultiMeshInstance3D and (lot as MultiMeshInstance3D).multimesh.mesh == ModelLib.mesh("tunnel_rail_2", 0):
			mm = lot
	if mm != null:
		var t: Transform3D = mm.multimesh.get_instance_transform(0)
		var f: Vector3 = -t.basis.z.normalized()
		_cam(mm.position + t.origin, atan2(f.x, f.z) + 0.6, 0.40, 26.0)
	for _i: int in range(60):
		await process_frame
	await _open_curtain()
	await _drift(8.0, -0.6, 1.25)
	await _shut()


func _s_city() -> void:
	await _new({"seed": 78, "start_era": 4}, {"rail": 3, "road": 4}, "day", 260)
	_cam(_town_at(0), 2.4, 0.62, 78.0)
	for _i: int in range(60):
		await process_frame
	_say("작은 마을이 대도시로 자랍니다")
	await _open_curtain()
	await _drift(3.5, 0.25, 0.92)
	# 낮에서 밤으로 흐른다
	var rig: CameraRig3D = main.camera_rig
	var h: float = 10.5
	for i: int in range(200):
		h = lerpf(10.5, 22.0, smoothstep(0.0, 1.0, float(i) / 199.0))
		rig.sky.set_time(h)
		main.world_builder.set_night_factor(rig.sky.get_night_factor())
		rig._target_yaw += 0.0022
		await process_frame
	await _drift(3.5, 0.3, 0.8)
	await _shut()


func _s_biz() -> void:
	await _new({"seed": 77, "start_era": 2}, {"rail": 3, "road": 3}, "day", 900)
	var eng: TycoonEngine = main.engine
	for p: Dictionary in (Ext.data(eng, "staff")["pool"] as Array).slice(0, 2):
		eng.dispatch({"type": "STAFF_HIRE", "person": int(p["id"])})
	eng.dispatch({"type": "LAB_START", "tech": Ext.MODULES["lab"].next_of(Ext.data(eng, "lab"), "service")})
	_ui(true)
	_cam(_town_at(0) + Vector3(10, 0, 0), 0.7, 0.7, 50.0)
	hud.refresh()
	for _i: int in range(60):
		await process_frame
	_place_cap(-1.0, 0.30)
	_say("연구소: 새 기술은 비싸고, 기다리면 싸집니다")
	await _open_curtain()
	await _press(hud._rail_btns["biz"])
	await _wait(1.0)
	hud.open_business("lab")
	await _scroll(3.0, 420)
	_say("임원 36명은 솜씨와 버릇이 다릅니다")
	hud.open_business("staff")
	await _scroll(3.0, 300)
	hud.close_panel()
	_place_cap()
	_say("번호마다 문제가 다른 끝없는 도전")
	hud.open_title("trials")
	await _wait(4.0)
	await _shut()
	hud.title.close()


func _scroll(sec: float, to: int) -> void:
	var sc: ScrollContainer = hud._panel_body.get_parent()
	await _wait(1.0)
	for i: int in range(roundi(sec * 30.0)):
		sc.scroll_vertical = int(float(to) * smoothstep(0.0, 1.0, float(i) / (sec * 30.0)))
		await process_frame


func _s_paper() -> void:
	await _new({"seed": 77, "start_era": 1}, {"rail": 3}, "day", 960, 2)
	_ui(true)
	hud.refresh()
	hud._modal.visible = false
	_cam(_town_at(0), 0.7, 0.6, 46.0)
	for _i: int in range(30):
		await process_frame
	hud.story.visible = false
	_say("석 달마다 지역 신문이 나옵니다")
	await _open_curtain()
	await _wait(1.6)
	_say("")
	hud.open_paper()
	await _wait(5.5)
	await _shut()
	hud.paper.visible = false
	_place_cap()


func _s_cab() -> void:
	await _new({"seed": 202604, "start_era": 1}, {"rail": 1}, "day", 40, 1)
	var eng: TycoonEngine = main.engine
	_ui(true)
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] == "player" and r["mode"] == "rail":
			hud.start_drive(r["id"])
			break
	for _i: int in range(50):
		await process_frame
	_place_cap(158.0)
	_say("원하면 운전석에 앉아 직접 몹니다")
	await _open_curtain()
	for i: int in range(270):
		var d: Dictionary = eng.state["driving"]
		if d.is_empty():
			break
		if i % 4 == 0:
			for v: Dictionary in eng.state["vehicles"]:
				if v["id"] == d["vehicle_id"]:
					var ratio: float = float(v["v"]) / maxf(0.001, float(d["advice"]))
					hud.drive_control.emit(1.0 if ratio < 0.93 else 0.0, 1.0 if ratio > 1.0 else 0.0)
		if i == 120:
			hud.drive_horn.emit()
		await process_frame
	await _shut()
	main._stop_driving()
	_place_cap()


func _s_moon() -> void:
	await _new({"seed": 79, "preset": "moon", "start_era": 5}, {"rail": 4}, "day", 200)
	_say("그리고 이야기의 끝에는 달이 있습니다")
	await _follow(_ride("rail"), 8.0, 2.6, 0.20, 15.0, 0.4)
	await _shut()


func _s_mars() -> void:
	await _tour("mars", "화성에는 사람이 사는 기지를 키웁니다", 5, 44.0)


func _s_end() -> void:
	await _new({"seed": 78, "start_era": 4}, {"rail": 3, "road": 3}, "night", 200)
	_cam(_town_at(0), 1.2, 0.5, 90.0)
	for _i: int in range(60):
		await process_frame
	_title.text = "Trans Empire"
	_sub.text = "khrias86-oss.github.io/transit-apex-godot"
	await _open_curtain()
	await _drift(5.0, 0.35, 0.85)
	await _shut()


# 함께 타기: 트럭, 배, 비행기, 기차에 차례로 탄다
func _s_ride() -> void:
	await _new({"seed": 31, "preset": "archipelago", "start_era": 3}, {"sea": 3, "air": 3, "rail": 3, "road": 3}, "day", 700, 4)
	for step: Array in [["road", 0, "함께 타기: 버스와 트럭"], ["sea", 0, "배"], ["air", 0, "비행기"], ["air", 2, "창가 자리로 바꿔 봅니다"], ["rail", 1, "기차 앞자리"]]:
		var v: Dictionary = _ride(step[0])
		if v.is_empty():
			continue
		main._start_ride(v["id"])
		main.hud.visible = false
		main.ride.view = step[1]
		for _i: int in range(20):
			await process_frame
		_say(step[2])
		await _open_curtain()
		await _wait(3.6)
		await _shut()
	_say("")
	main._stop_ride()
	_ui(false)
