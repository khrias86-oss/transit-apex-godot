extends SceneTree

# 플레이 영상. 실제 게임 화면을 손가락 입력으로 조작하며 찍는다.
# godot --path . --fixed-fps 30 --write-movie out.avi --resolution 1280x720 -s tests/visual/trailer.gd -- --fresh --ui-scale=1.6

var main: Node
var hud: HudController
var _cap: Label
var _dot: Panel
var _speed: int = 1


func _initialize() -> void:
	TranslationServer.set_locale("ko")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_play()


func _wait(sec: float) -> void:
	for _i: int in range(roundi(sec * 30.0)):
		await process_frame


func _overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	root.add_child(layer)
	_cap = Label.new()
	_cap.theme = UiKit.theme()
	_cap.add_theme_font_size_override("font_size", 19)
	_cap.add_theme_color_override("font_outline_color", Color(0.03, 0.07, 0.12, 0.95))
	_cap.add_theme_constant_override("outline_size", 9)
	_cap.add_theme_stylebox_override("normal", UiKit.box(Color(0.03, 0.07, 0.12, 0.72), 10, 8, Color(0, 0, 0, 0)))
	_cap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cap.offset_top = 112
	_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_cap)
	_dot = Panel.new()
	_dot.size = Vector2(38, 38)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 표시가 손가락 입력을 가로채지 않게
	_dot.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.45), 19, 0, Color(1, 1, 1, 0.9)))
	_dot.visible = false
	layer.add_child(_dot)


func _say(text: String) -> void:
	_cap.text = text
	_cap.visible = text != ""
	_cap.reset_size()
	_cap.offset_left = 0
	_cap.offset_right = 0


func _tap(at: Vector2) -> void:
	_dot.position = at - _dot.size * 0.5
	_dot.visible = true
	await _wait(0.25)
	for down: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.position = root.get_screen_transform() * at
		t.pressed = down
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await process_frame
	await _wait(0.2)
	_dot.visible = false


func _press(b: Control) -> void:
	await _tap(b.get_global_rect().get_center())


func _find(node: Node, text: String) -> Button:
	for c: Node in node.get_children():
		if c is Button and (c as Button).text.contains(text):
			return c
		var deep: Button = _find(c, text)
		if deep != null:
			return deep
	return null


func _tap_tile(p: Vector2i) -> void:
	await _tap(main.camera_rig.camera.unproject_position(main.world_builder.grid_to_world(p.x, p.y)))


# 회사를 몇 년 굴려 둔다. 플레이어와 같은 명령만 쓰고 돈도 똑같이 든다.
func _grow(years: int) -> void:
	var eng: TycoonEngine = main.engine
	for _m: int in range(years * 12):
		for _t: int in range(300):
			eng.step_tick()
		var d: Dictionary = eng.state["active_dilemma"]
		if not d.is_empty():
			eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": d["choices"][0]["id"]})
		for y: int in range(eng.state["height"]):
			for x: int in range(eng.state["width"]):
				var t: Dictionary = eng.tile_at(Vector2i(x, y))
				if bool(t["damaged"]) and t["rail_owner"] == "player":
					eng.dispatch({"type": "REPAIR_TRACK", "x": x, "y": y})
		var cash: int = int(eng.get_player()["cash"])
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail").slice(0, 6):
			var opt: Dictionary = {"mode": "rail", "from": p["a"], "to": p["b"], "double": true}
			var q: Dictionary = LinePlanner.quote(eng, "player", opt)
			if q["valid"] and int(q["net"]) > 0 and int(q["total_cost"]) < int(cash * 0.8) and float(q["payback"]) < 40.0:
				opt["type"] = "BUILD_LINE"
				eng.dispatch(opt)
				break


func _play() -> void:
	await _wait(0.2)
	_overlay()
	hud = main.hud
	var eng: TycoonEngine = main.engine
	var rig: CameraRig3D = main.camera_rig
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "rail")
	_say("TRANSIT APEX · 1950년, 자본금 72만 달러")
	rig._target_yaw += 0.28
	await _wait(1.0)
	rig._target_yaw -= 0.28
	await _wait(2.4)
	_say("두 곳을 누르면 노선이 됩니다")
	await _press(hud._rail_btns["lines"])
	await _wait(0.5)
	await _press(hud._panel_body.get_child(0))
	await _wait(0.4)
	await _tap_tile(pairs[0]["a"])
	await _wait(0.4)
	await _tap_tile(pairs[0]["b"])
	_say("비용, 예상 수익, 회수 기간을 먼저 봅니다")
	await _wait(1.8)
	await _press(_find(hud._plan_body, "복선"))
	await _wait(1.2)
	await _press(_find(hud._plan_body, "건설"))
	_say("")
	await _wait(1.0)
	eng.dispatch({"type": "SET_SPEED", "speed": 4})
	_say("승객과 화물을 빨리, 멀리 나를수록 많이 법니다")
	await _wait(6.0)
	hud.focus_line(eng.state["routes"][0]["id"])
	rig._target_dist = 24.0
	await _wait(4.0)

	print("LOG part2")
	eng.new_game({"seed": 5150, "start_era": 3, "ai_count": 2})
	_grow(5)
	eng.dispatch({"type": "SET_SPEED", "speed": 2})
	hud.refresh()
	hud._toast_left = 0.01
	var best: Dictionary = eng.state["routes"].filter(func(r: Dictionary) -> bool: return r["owner_id"] == "player" and r["mode"] == "rail")[0]
	rig.focus_world_pos(Vector3.ZERO, 74.0)
	_say("%d년 · 여러 노선이 얽힌 철도망" % eng.state["year"])
	await _wait(4.5)
	hud.focus_line(best["id"])
	rig._target_dist = 22.0
	_say("복선에서는 열차가 비켜 갑니다")
	await _wait(5.0)
	_say("회사: 손익, 대출, 채권, 상장, 경쟁사 인수")
	await _press(hud._rail_btns["company"])
	await _wait(3.2)
	await _press(hud._rail_btns["company"])
	_say("밤")
	rig.cycle_lighting_mode()
	await _wait(2.0)
	rig.cycle_lighting_mode()
	rig._target_yaw += 0.5
	await _wait(4.0)
	rig.cycle_lighting_mode()
	_say("")
	hud.start_drive(best["id"])
	_cap.offset_top = 128
	_say("열차를 직접 몹니다. 잘 몰면 수당이 붙습니다")
	for i: int in range(330):
		var d: Dictionary = eng.state["driving"]
		if d.is_empty():
			break
		if i % 5 == 0:
			for v: Dictionary in eng.state["vehicles"]:
				if v["id"] == d["vehicle_id"]:
					var ratio: float = float(v["v"]) / maxf(0.001, float(d["advice"]))
					hud.drive_control.emit(1.0 if ratio < 0.93 else 0.0, 1.0 if ratio > 1.0 else 0.0)
		if i == 120:
			_say("")
			hud.drive_horn.emit()
		await process_frame
	main._stop_driving()
	rig.focus_world_pos(Vector3.ZERO, 60.0)
	_cap.offset_top = 150
	_say("TRANSIT APEX")
	await _wait(2.5)
	quit()
