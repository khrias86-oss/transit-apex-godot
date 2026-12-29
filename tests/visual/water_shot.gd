extends "res://tests/visual/ui_walk.gd"

# 바다를 멀리·가까이·낮은 각도로, 낮과 노을과 밤에 찍는다. 실행 방법은 ui_walk.gd와 같다.

func _walk() -> void:
	for _i: int in range(90):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var rig: Node = main.camera_rig
	var cam: Camera3D = rig.camera
	rig.set_process(false)
	for light: String in ["day", "sunset", "night"]:
		rig._apply_lighting_preset(light)
		for shot: Array in [["far", Vector3(20, 46, 78), Vector3(0, 0, 0)], ["mid", Vector3(-62, 16, 30), Vector3(-30, 0, 0)], ["low", Vector3(-70, 3.2, 40), Vector3(-30, 1, 6)]]:
			cam.global_position = shot[1]
			cam.look_at(shot[2])
			for _k: int in range(6):
				await process_frame
			await _shot("%s_%s" % [light, shot[0]])
	quit()
