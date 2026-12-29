extends "res://tests/visual/ways_shot.gd"

# 캠페인 화면의 외전 목록


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	Career.d["medals"] = {"m01": "gold", "m02": "silver"}
	main.hud.title.picked = "s01"
	main.hud.title.chapter = 1
	main.hud.open_title("campaign")
	for _i: int in range(10):
		await process_frame
	for sc: Node in main.hud.title.find_children("*", "ScrollContainer", true, false):
		(sc as ScrollContainer).scroll_vertical = 420
	await _shot("list")
	quit()
