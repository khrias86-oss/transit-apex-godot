extends "res://tests/visual/ui_walk.gd"

# 기존 WorldEnvironment와 SunLight를 끄고 SkyRig를 넣어
# 6시(새벽), 9시(아침), 13시(한낮), 18시(노을), 19시 반(황혼), 23시(밤), 폭풍을 촬영한다.
# 실행: tools/ag/shot.sh sky 1376x1032 1 "" mobile tests/visual/sky_shot.gd

const SHOTS: Array[Dictionary] = [
	{"id": "06_dawn", "hour": 6.0, "weather": "clear"},
	{"id": "09_morning", "hour": 9.0, "weather": "clear"},
	{"id": "13_noon", "hour": 13.0, "weather": "clear"},
	{"id": "18_sunset", "hour": 18.0, "weather": "clear"},
	{"id": "1930_twilight", "hour": 19.5, "weather": "clear"},
	{"id": "23_night", "hour": 23.0, "weather": "clear"},
	{"id": "storm", "hour": 14.0, "weather": "storm"},
]


func _walk() -> void:
	main.use_autosave = false
	for _i: int in range(60):
		await process_frame
	# 촬영 중 시뮬레이션 이벤트로 날씨가 바뀌지 않도록 속도를 멈추고 맑은 날씨로 초기화한다.
	main.engine.dispatch({"type": "SET_SPEED", "speed": 0})
	main.world_builder.set_weather("clear")
	for _i: int in range(10):
		await process_frame

	main.hud.visible = false
	main.hud.labels.visible = false

	var rig: Node = main.camera_rig
	var cam: Camera3D = rig.camera
	rig.set_process(false)

	# 기존 씬의 환경·태양·반사 프로브를 끄고 SkyRig가 전담하도록 전환한다.
	var old_env := main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if old_env:
		old_env.environment = null
		main.remove_child(old_env)
		old_env.queue_free()

	var old_sun := main.get_node_or_null("SunLight") as DirectionalLight3D
	if old_sun:
		old_sun.visible = false
		old_sun.light_energy = 0.0

	var old_probe := main.get_node_or_null("WorldReflectionProbe") as ReflectionProbe
	if old_probe:
		old_probe.visible = false

	var sky_rig := SkyRig.new()
	sky_rig.name = "SkyRig"
	main.add_child(sky_rig)
	sky_rig.night_changed.connect(main.world_builder.set_night_factor)
	main.world_builder.set_night_factor(sky_rig.get_night_factor())

	# 렌더러에 맞는 품질 단계 선택(웹=0, iPad/mobile=1, PC/forward_plus=2)
	var method: String = RenderingServer.get_current_rendering_method()
	var q_level: int = 0 if method == "gl_compatibility" else (1 if method == "mobile" else 2)
	sky_rig.set_quality(q_level)

	# 바다·섬·산·도시·넓은 하늘이 한 화면에 모두 들어오는 해안 조망 구도
	cam.fov = 52.0
	cam.global_position = Vector3(-68.0, 10.5, 42.0)
	cam.look_at(Vector3(6.0, 12.0, -8.0), Vector3.UP)
	# main._process가 매 프레임 camera_rig.target_pos를 날씨 앵커로 쓰므로 렌즈 바로 앞을 피해 전방 38m로 둔다
	var forward: Vector3 = -cam.global_transform.basis.z
	rig.target_pos = cam.global_position + forward * 38.0
	main.world_builder.set_weather_anchor(rig.target_pos)

	for s: Dictionary in SHOTS:
		var w: String = String(s["weather"])
		sky_rig.set_weather(w)
		sky_rig.set_time(float(s["hour"]))
		main.world_builder.set_weather(w)
		# 초기 시드 날씨(눈)의 잔여 입자가 맑은 장면에 남지 않도록 clear에서는 입자 레이어를 숨긴다
		if main.world_builder.weather_root:
			main.world_builder.weather_root.visible = (w != "clear")
		main.world_builder.set_night_factor(sky_rig.get_night_factor())
		RenderingServer.render_loop_enabled = true
		var settle_frames: int = 24 if w == "storm" else 12
		for _k: int in range(settle_frames):
			await process_frame
		await _shot_with_luma(String(s["id"]))

	quit()


func _shot_with_luma(id: String) -> void:
	if only != "" and not only.split(",").has(id):
		return
	await _shot(id)
	var img: Image = root.get_texture().get_image()
	# 상단(하늘), 중앙 우측(땅/섬), 하단 좌측(바다)의 평균 밝기를 기록해 밝기 역전을 수치로 점검한다.
	var sky_l: float = _avg_luma(img, Rect2i(int(img.get_width() * 0.25), int(img.get_height() * 0.08), int(img.get_width() * 0.50), int(img.get_height() * 0.22)))
	var land_l: float = _avg_luma(img, Rect2i(int(img.get_width() * 0.48), int(img.get_height() * 0.56), int(img.get_width() * 0.28), int(img.get_height() * 0.16)))
	var water_l: float = _avg_luma(img, Rect2i(int(img.get_width() * 0.08), int(img.get_height() * 0.76), int(img.get_width() * 0.34), int(img.get_height() * 0.18)))
	print("LOG %s_luma sky=%.3f land=%.3f water=%.3f" % [id, sky_l, land_l, water_l])


func _avg_luma(img: Image, rect: Rect2i) -> float:
	var sum: float = 0.0
	var count: int = 0
	var step_x: int = maxi(1, rect.size.x / 20)
	var step_y: int = maxi(1, rect.size.y / 12)
	for y: int in range(rect.position.y, rect.end.y, step_y):
		for x: int in range(rect.position.x, rect.end.x, step_x):
			var c: Color = img.get_pixel(x, y)
			sum += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			count += 1
	return sum / float(maxi(1, count))
