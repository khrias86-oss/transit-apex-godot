extends "res://tests/visual/ways_shot.gd"

# 움직임을 숫자로 검사한다: 순간 이동, 갑자기 돌기, 뒤로 가기, 서로 겹치기. 가장 심한 것부터 적는다.
# 실행: --out=.. [--only=고원|섬|달]

const SETS: Dictionary = {
	"high": [{"seed": 47, "preset": "highland", "start_era": 3}, {"rail": 6, "road": 6, "air": 2}],
	"isle": [{"seed": 23, "preset": "archipelago", "start_era": 2}, {"sea": 6, "air": 3, "road": 4, "rail": 3}],
	"old": [{"seed": 77, "start_era": 1}, {"rail": 7, "road": 8}],
	"moon": [{"seed": 79, "preset": "moon", "start_era": 5}, {"rail": 6, "road": 3}]
}


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	for id: String in SETS:
		if only == "" or only.split(",").has(id):
			await _audit(id)
	quit()


func _audit(id: String) -> void:
	var eng: TycoonEngine = main.engine
	eng.new_game({"width": 150, "height": 150, "ai_count": 0}.merged(SETS[id][0]))
	eng.get_player()["cash"] = 900000000
	var plan: Dictionary = SETS[id][1]
	for mode: String in plan:
		var left: int = plan[mode]
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if left <= 0:
				break
			if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"]})["ok"]:
				left -= 1
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	var fv: Node = main.vehicle_manager
	for _i: int in range(90):
		await process_frame
	fv.trace = true
	var kind: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		kind[v["id"]] = v["mode"]
	var old: Dictionary = {}
	var worst: Dictionary = {}
	var overlaps: Dictionary = {}
	var gone: Dictionary = {}
	var frames: int = 5400
	for f: int in range(frames):
		main.camera_rig.camera.global_position = Vector3(0, 60, 0)
		# 이야기 상자가 뜨면 게임이 쉰다. 쉰 채로 재면 '문제 0'이 나온다
		main.hud.story.visible = false
		main.hud._modal.visible = false
		eng.state["speed"] = 1
		await process_frame
		for vid: String in fv.poses:
			var cars: Array = fv.poses[vid]
			for ci: int in range(cars.size()):
				var key: String = "%s.%d" % [vid, ci]
				var c: Array = cars[ci]
				if old.has(key):
					var o: Array = old[key]
					var step: Vector3 = (c[0] as Vector3) - (o[0] as Vector3)
					var turn: float = rad_to_deg((c[1] as Vector3).angle_to(o[1]))
					var jerk: float = (step - (o[2] as Vector3)).length()
					if OS.has_environment("JUMP") and kind[vid] == "rail" and jerk > 1.0:
						var q: Dictionary = fv._seen[vid]
						print("JUMP %s.%d f%d %.2f %s off %.2f s %.2f 칸 %d cross %s builds %d" % [vid, ci, f, jerk, _state(vid), float(q.get("off", 0.0)), float(q["s"]), (q["list"] as Array).size(), str(q.get("cross", "-")), main.world_builder.builds])
					if OS.has_environment("KINK") and kind[vid] == "rail" and turn > 9.0:
						var r: Dictionary = fv._seen[vid]
						print("KINK %s.%d f%d %.1f도 이동 %.2f 자리 %s %s cross %s off %.2f face %s s %.2f lod" % [vid, ci, f, turn, step.length(), str(c[0]), _state(vid), str(r.get("cross", "-")), float(r.get("off", 0.0)), str(r.get("face", 0)), float(r["s"])])
					_note(worst, kind[vid] + " 한 화면 이동", step.length(), vid, ci, f)
					_note(worst, kind[vid] + " 한 화면 꺾임", turn, vid, ci, f)
					_note(worst, kind[vid] + " 갑작스러움", jerk, vid, ci, f)
					old[key] = [c[0], c[1], step]
				else:
					old[key] = [c[0], c[1], Vector3.ZERO]
		for key: String in old.keys():
			if not fv.poses.has(key.get_slice(".", 0)):
				old.erase(key)      # 화면에서 사라졌다. 몇 번 사라지는지 따로 센다
				if key.ends_with(".0"):
					gone[kind[key.get_slice(".", 0)]] = int(gone.get(kind[key.get_slice(".", 0)], 0)) + 1
		if OS.has_environment("SMOOTH") and f > 300 and f < 330:
			for vid: String in fv.poses:
				if old.has(vid + ".0") and (old[vid + ".0"][2] as Vector3).length() > 0.05:
					print("SMOOTH %s %s f%d %.3f" % [kind[vid], vid, f, (old[vid + ".0"][2] as Vector3).length()])
		if f % 30 == 0:
			var all: Array = []
			for vid: String in fv.poses:
				for ci: int in range((fv.poses[vid] as Array).size()):
					all.append([vid, ci, fv.poses[vid][ci]])
			for i: int in range(all.size()):
				for j: int in range(i):
					if all[i][0] != all[j][0] and kind[all[i][0]] == kind[all[j][0]] and kind[all[i][0]] != "air":
						var a: Array = all[i][2]
						var b: Array = all[j][2]
						var d: Vector3 = (a[0] as Vector3) - (b[0] as Vector3)
						if d.length() < (float(a[2]) + float(b[2])) * 0.5:
							# 옆으로 떨어진 거리와 앞뒤 거리로 실제로 겹치는지 본다
							var side: float = absf(d.dot((b[1] as Vector3).cross(Vector3.UP).normalized()))
							var along: float = absf(d.dot(b[1]))
							var wide: float = 2.6 if kind[all[i][0]] == "sea" else 0.52
							if absf(d.y) < 0.8 and _touch_boxes(a, b, wide * 0.5):
								var k: String = kind[all[i][0]]
								overlaps[k] = int(overlaps.get(k, 0)) + 1
								if int(overlaps[k]) <= 12:
									print("LOG %s 겹침 %s %s f%d 자리 %s 옆 %.2f 앞뒤 %.2f 상태 %s %s" % [id, all[i][0], all[j][0], f, main.world_builder.world_to_grid(a[0]), side, along, _state(all[i][0]), _state(all[j][0])])
	for k: String in worst:
		print("LOG %s %s" % [id, "%s: %s" % [k, (worst[k] as Array).slice(0, 4).map(func(w: Array) -> String: return "%.2f(%s.%d f%d %s)" % w)]])
	print("LOG %s 차량 %d대 겹침 %s / 잰 횟수 %d, 사라짐 %s" % [id, kind.size(), overlaps, frames / 30, gone])
	fv.trace = false


func _state(vid: String) -> String:
	for v: Dictionary in main.engine.state["vehicles"]:
		if v["id"] == vid:
			return "%s i%d d%d" % [v["state"], int(v["path_index"]), int(v["direction"])]
	return ""


# 차마다 가장 심한 것 하나씩만 남긴다
func _note(worst: Dictionary, k: String, x: float, vid: String, ci: int, f: int) -> void:
	var list: Array = worst.get_or_add(k, [])
	if list.size() >= 6 and x <= float(list[-1][0]):
		return
	for e: Array in list:
		if e[1] == vid:
			if x > float(e[0]):
				e[0] = x
				e[2] = ci
				e[3] = f
				e[4] = _state(vid)
				list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			return
	list.append([x, vid, ci, f, _state(vid)])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	if list.size() > 6:
		list.pop_back()


# 기울어진 두 네모가 실제로 겹치는가(굽은 뱃길에서는 옆·앞뒤 거리만으로 알 수 없다)
func _touch_boxes(a: Array, b: Array, half_w: float) -> bool:
	var d := Vector2((b[0] as Vector3).x - (a[0] as Vector3).x, (b[0] as Vector3).z - (a[0] as Vector3).z)
	var fa: Vector2 = Vector2((a[1] as Vector3).x, (a[1] as Vector3).z).normalized()
	var fb: Vector2 = Vector2((b[1] as Vector3).x, (b[1] as Vector3).z).normalized()
	var la: float = float(a[2]) * 0.45
	var lb: float = float(b[2]) * 0.45
	for ax: Vector2 in [fa, fa.orthogonal(), fb, fb.orthogonal()]:
		var r: float = la * absf(fa.dot(ax)) + half_w * absf(fa.orthogonal().dot(ax)) + lb * absf(fb.dot(ax)) + half_w * absf(fb.orthogonal().dot(ax))
		if absf(d.dot(ax)) > r:
			return false
	return true
