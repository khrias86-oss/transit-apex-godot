extends "res://tests/visual/ui_walk.gd"

# 첫 화면의 모든 갈래. 업적·카드를 조금 모은 상태로 찍는다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(40):
		await process_frame
	var all: Array = Album.all()
	for i: int in range(0, all.size(), 3):
		Career.d["cards"][all[i]["id"]] = {"year": 1950 + i % 80}
	var bs: Array = Badges.all()
	for i: int in range(0, bs.size(), 4):
		Career.d["badges"][bs[i]["id"]] = true
	Career.d["xp"] = 5200
	for m: Array in [["m01", "gold"], ["m02", "silver"], ["m03", "bronze"]]:
		Career.d["medals"][m[0]] = m[1]
	main.hud.story.visible = false
	for p: String in ["campaign", "trials", "free", "career", "badges", "album", "arcade", "settings"]:
		main.hud.open_title(p)
		for _i: int in range(12):
			await process_frame
			main.hud.story.visible = false
		await _shot(p)
	quit()
