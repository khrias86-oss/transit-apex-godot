class_name WarmUp
extends CanvasLayer

# 앱을 처음 켤 때 한 번: 게임에 나오는 것들을 미리 한 바퀴 돌려 본다.
# 그래픽 재질은 처음 화면에 나올 때 만들어지는데, 그때마다 몇 초씩 멈춘다. 놀기 전에 가림막 뒤에서 모두 만들어 둔다.
# 시험(--warm)이 아니면 같은 판에서는 다시 하지 않는다. 웹은 재질이 적어 하지 않는다.

const MARK: String = "user://graphics_ready"

var _bar: ProgressBar
var _step: int = 0


static func stamp() -> String:
	return "%s %s %s" % [ProjectSettings.get_setting("application/config/version", ""), Engine.get_version_info()["string"], RenderingServer.get_video_adapter_name()]


static func wanted() -> bool:
	if OS.get_cmdline_user_args().has("--warm"):
		return true
	if OS.has_feature("web") or OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return false
	return not FileAccess.file_exists(MARK) or FileAccess.get_file_as_string(MARK) != stamp()


func _curtain() -> void:
	layer = 100
	var back := ColorRect.new()
	back.color = UiKit.INK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.theme = UiKit.theme()
	add_child(back)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(mid)
	var name_l: Label = UiKit.label(tr("UI_GAME_NAME"), "Title")
	name_l.add_theme_font_size_override("font_size", 30)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var why: Label = UiKit.label(tr("UI_WARM"), "Dim")
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(280, 8)
	_bar.show_percentage = false
	_bar.max_value = 9
	var col: VBoxContainer = UiKit.col([name_l, why, _bar], 16)
	mid.add_child(col)


func _next(frames: int = 8) -> void:
	_step += 1
	create_tween().tween_property(_bar, "value", float(_step), 0.4)
	for _i: int in range(frames):
		await get_tree().process_frame


func _look(main: Node, at: Vector3, far: float) -> void:
	main.camera_rig.focus_world_pos(at, far)
	main.camera_rig.target_pos = at
	main.camera_rig.distance = far


func run(main: Node) -> void:
	_curtain()
	var began: int = Time.get_ticks_msec()
	var eng: TycoonEngine = main.engine
	var keep: Array = [Career.d, Career.path, main.use_autosave, main.audio_mgr.muted]
	Career.d = Career.FRESH.duplicate(true)
	Career.path = "user://career_test.save"
	main.use_autosave = false
	main.audio_mgr.muted = true
	await _next(4)
	for plan: Array in [[{"seed": 77, "start_era": 1}, {"rail": 2, "road": 2, "sea": 1, "air": 1}], [{"seed": 78, "start_era": 4}, {"rail": 2, "road": 2, "truck": 1, "sea": 1, "air": 1}], [{"seed": 79, "start_era": 5, "preset": "moon"}, {"rail": 1, "road": 1}]]:
		eng.new_game({"width": 150, "height": 150, "ai_count": 1}.merged(plan[0]))
		eng.get_player()["cash"] = 900000000
		eng.dispatch({"type": "SET_SPEED", "speed": 4})
		await _next()
		var drive: String = ""
		for mode: String in plan[1]:
			var left: int = plan[1][mode]
			for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
				if left <= 0:
					break
				var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 2})
				if res["ok"]:
					left -= 1
					drive = res["route_id"] if mode == "rail" else drive
					for spot: Vector2i in [p["a"], p["b"]]:
						for far: float in [14.0, 40.0]:
							_look(main, main.world_builder.grid_to_world(spot.x, spot.y), far)
							for _i: int in range(5):
								await get_tree().process_frame
		await _next()
		main._start_tool("line")
		var towns: Array = eng.state["towns"]
		var ways: Dictionary = eng.preview_path("rail", Vector2i(towns[0]["x"], towns[0]["y"]), Vector2i(towns[1]["x"], towns[1]["y"]))
		main.world_builder.show_path_preview(ways)
		for sky: Array in [["night", "rain"], ["sunset", "snow"], ["day", "clear"]]:
			main.camera_rig._apply_lighting_preset(sky[0])
			(main.get_node("SkyRig") as SkyRig).set_weather(sky[1])
			for _i: int in range(5):
				await get_tree().process_frame
		main._cancel_tool()
		if drive != "":
			main._start_driving(drive)
			for _i: int in range(20):
				await get_tree().process_frame
			main._stop_driving()
	main.camera_rig._apply_lighting_preset(main.camera_rig.lighting_mode)
	main.world_builder.clear_preview()
	main.hud.close_panel()
	main.hud.story.visible = false
	main.hud._modal.visible = false
	Career.d = keep[0]
	Career.path = keep[1]
	main.use_autosave = keep[2]
	main.audio_mgr.muted = keep[3]
	var f: FileAccess = FileAccess.open(MARK, FileAccess.WRITE)
	if f != null:
		f.store_string(stamp())
		f.close()
	print("WARM %d ms" % (Time.get_ticks_msec() - began))
