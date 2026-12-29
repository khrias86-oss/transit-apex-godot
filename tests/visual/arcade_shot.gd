extends "res://tests/visual/ui_walk.gd"

# 미니게임 세 가지 화면


func _walk() -> void:
	for _i: int in range(40):
		await process_frame
	Career.d["xp"] = 2600
	main.hud.open_title("arcade")
	await _shot("menu")
	for id: String in ["switch", "load", "cross"]:
		main.hud.play_arcade(id)
		for _i: int in range(20):
			await process_frame
		var g: ArcadeGame = main.hud._root.get_child(main.hud._root.get_child_count() - 2).get_child(0)
		if id == "load":
			for k: int in range(6):
				for x: int in range(9):
					if g._fits(Vector2i(x, k % 3)):
						g.at = Vector2i(x, k % 3)
						for c: Array in g.piece:
							g.grid[(g.at.y + int(c[1])) * g.w + g.at.x + int(c[0])] = g.kind
						g._draw_piece()
						break
		for _i: int in range(330 if id == "cross" else 40):
			await process_frame
		await _shot(id)
		g.get_parent().queue_free()
		main.hud._modal.visible = false
		await process_frame
	quit()
