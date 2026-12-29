class_name Soak
extends Node

# 기기 시험: 사람 대신 게임을 끝까지 훑으며 장면마다 속도와 메모리를 잰다.
# 웹에서는 주소 끝에 ?soak, 그 밖에서는 실행 인자 --soak. 저장된 게임은 건드리지 않는다.

const PASS_FPS: float = 28.0       # 장면의 가운데 속도가 이보다 느리면 불합격
const PASS_STALL: float = 1500.0   # 한 번에 이보다 오래(ms) 멈추면 불합격

var main: Node
var rows: Array = []
var _ms: Array[float] = []
var _last: int = 0


static func wanted() -> bool:
	if OS.get_cmdline_user_args().has("--soak"):
		return true
	return OS.has_feature("web") and String(JavaScriptBridge.eval("location.search", true)).contains("soak")


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _last > 0:
		_ms.append(float(now - _last) / 1000.0)
	_last = now


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _begin(label: String) -> void:
	print("SOAK 시작 ", label)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.lsmStage&&lsmStage(%s)" % JSON.stringify(label), true)
	_ms.clear()


func _end(label: String, fails: Array = []) -> void:
	var s: Array = _ms.duplicate()
	s.sort()
	var n: int = maxi(1, s.size())
	if s.is_empty():
		s = [9999.0]
	var row: Dictionary = {
		"scene": label, "fps": snappedf(1000.0 / maxf(0.1, s[n / 2]), 0.1), "slow": snappedf(1000.0 / maxf(0.1, s[mini(n - 1, n * 95 / 100)]), 0.1), "stall": roundi(s[-1]),
		"tex": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576), "buf": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576),
		"tri": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000), "draw": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"obj": int(Performance.get_monitor(Performance.OBJECT_COUNT))}
	row["ok"] = float(row["fps"]) >= PASS_FPS and float(row["stall"]) <= PASS_STALL and fails.is_empty()
	if not fails.is_empty():
		row["fails"] = fails
	rows.append(row)
	print("SOAK ", JSON.stringify(row))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(window.__soak=window.__soak||[]).push(%s)" % JSON.stringify(row), true)


func _lines(eng: TycoonEngine, plan: Dictionary) -> int:
	var made: int = 0
	eng.get_player()["cash"] = 900000000
	for mode: String in plan:
		var left: int = plan[mode]
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if left <= 0:
				break
			if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 4})["ok"]:
				left -= 1
				made += 1
			await get_tree().process_frame
	return made


func _tour(sec: float) -> void:
	var rig: CameraRig3D = main.camera_rig
	var eng: TycoonEngine = main.engine
	var stops: int = maxi(1, int(sec / 5.0))
	for i: int in range(stops):
		var t: Dictionary = eng.state["towns"][i % (eng.state["towns"] as Array).size()]
		var at: Vector3 = main.world_builder.grid_to_world(t["x"], t["y"])
		rig.focus_world_pos(at, [90.0, 34.0, 16.0][i % 3])
		await _wait(5.0)


func _fresh(cfg: Dictionary) -> void:
	main._new_game(cfg)
	main.hud.story.visible = false
	get_tree().paused = false
	main.engine.dispatch({"type": "SET_SPEED", "speed": 2})


func run(m: Node) -> void:
	main = m
	await _wait(6.0)
	_begin("첫 화면")
	await _wait(8.0)
	_end("첫 화면")

	# 사람처럼 손가락만으로 첫 임무를 끝까지 해 본다
	_begin("손가락 첫 임무")
	var hand := FirstPlay.new()
	add_child(hand)
	var fails: Array = await hand.run(main)
	hand.queue_free()
	_end("손가락 첫 임무", fails)

	_begin("새 게임")
	_fresh({"seed": 77, "preset": "balanced", "start_era": 1, "ai_count": 2})
	await _wait(4.0)
	_end("새 게임")
	_begin("초반 도시")
	await _lines(main.engine, {"rail": 2, "road": 2})
	await _tour(20.0)
	_end("초반 도시")

	_begin("창 열기")
	for tab: String in ["lines", "build", "company", "biz", "world"]:
		main.hud.toggle_panel(tab)
		await _wait(1.0)
	main.hud.close_panel()
	_end("창 열기")

	_begin("후반 새 게임")
	_fresh({"seed": 78, "preset": "balanced", "start_era": 4, "ai_count": 2})
	await _wait(4.0)
	_end("후반 새 게임")
	_begin("후반 도시")
	await _lines(main.engine, {"rail": 4, "road": 4, "sea": 2, "air": 2})
	await _tour(30.0)
	_end("후반 도시")

	_begin("운전")
	for r: Dictionary in main.engine.state["routes"]:
		if r["owner_id"] == "player" and r["mode"] == "rail":
			main._start_driving(r["id"])
			break
	await _wait(8.0)
	main._stop_driving()
	_end("운전")

	_begin("달")
	_fresh({"seed": 79, "preset": "moon", "start_era": 5, "ai_count": 1})
	await _wait(3.0)
	await _lines(main.engine, {"rail": 2})
	await _tour(10.0)
	_end("달")

	_begin("다시 초반")
	_fresh({"seed": 77, "preset": "balanced", "start_era": 1, "ai_count": 2})
	await _wait(3.0)
	await _tour(15.0)
	_end("다시 초반")
	var ok: int = rows.filter(func(r: Dictionary) -> bool: return r["ok"]).size()
	print("SOAK 끝 %d/%d" % [ok, rows.size()])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__soakDone=true", true)
	elif OS.get_cmdline_user_args().has("--soak"):
		get_tree().quit()
