extends "res://tests/visual/ui_walk.gd"

# 손가락만으로 첫 임무를 해 보며 단계마다 화면을 찍는다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	main.use_autosave = false
	for _i: int in range(60):
		await process_frame
	while main.warming:  # --warm이면 앱을 처음 켰을 때처럼 그래픽 준비를 먼저 한다
		await process_frame
	for _i: int in range(20):
		await process_frame
	main.hud.title.open(false)
	var f := FirstPlay.new()
	main.add_child(f)
	var n: Array = [0]
	f.snap = func(id: String) -> void:
		n[0] += 1
		await _shot("%02d" % n[0])
		print("LOG %02d %s" % [n[0], id])
		RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	await f.run(main)
	quit()
