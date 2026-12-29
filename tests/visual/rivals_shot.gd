extends "res://tests/visual/ui_walk.gd"

# 경쟁사: 말 걸기, 결정 창, 경쟁사 목록


func _walk() -> void:
	for _i: int in range(40):
		await process_frame
	main.hud._modal.visible = false
	var eng: TycoonEngine = main.engine
	for c: Dictionary in eng.state["companies"]:
		if not c["is_human"]:
			RivalSystem.say(eng, c, "PLAIN")
			await _shot("say_" + String(c["persona"]))
	EventSystem.offer_dilemma(eng, "YARD")
	main.hud.show_dilemma()
	await _shot("dilemma")
	eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": "share"})
	main.hud._modal.visible = false
	main.hud.toggle_panel("company")
	await process_frame
	for sc: Node in main.hud.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 99999
	await _shot("list")
	quit()
