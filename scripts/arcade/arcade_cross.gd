class_name ArcadeCross
extends ArcadeGame

# 교차 관제: 가로 둘, 세로 둘인 선로가 네 곳에서 만난다. 열차를 누르면 서고, 다시 누르면 간다. 뒤차는 앞차 뒤에 알아서 선다.

const COLS: Array = ["#d2452f", "#2f79b8", "#d9a030", "#3f9a6a"]
var trains: Array = []       # {lane, s, v, stop, cars, col}
var wait: float = 0.6
var clock: float = 0.0
var boom: Vector2 = Vector2.INF
var fade: float = 0.0


func _lane(i: int) -> Array:
	# [시작, 방향, 길이]
	var x: Array = [size.x * 0.36, size.x * 0.64]
	var y: Array = [66.0 + (size.y - 66.0) * 0.36, 66.0 + (size.y - 66.0) * 0.68]
	match i:
		0: return [Vector2(-60, y[0]), Vector2.RIGHT, size.x + 120.0]
		1: return [Vector2(size.x + 60, y[1]), Vector2.LEFT, size.x + 120.0]
		2: return [Vector2(x[0], size.y + 60), Vector2.UP, size.y + 60.0]
	return [Vector2(x[1], 0), Vector2.DOWN, size.y + 60.0]


func _unit() -> float:
	return clampf(minf(size.x, size.y) * 0.052, 24.0, 46.0)


func _tail(t: Dictionary) -> float:
	return float(t["s"]) - float(t["cars"]) * _unit() * 1.12


func tap(at: Vector2) -> void:
	var best: Dictionary = {}
	var near: float = maxf(54.0, _unit() * 1.6)
	for t: Dictionary in trains:
		var l: Array = _lane(t["lane"])
		for k: int in range(int(t["cars"])):
			var p: Vector2 = l[0] + l[1] * (float(t["s"]) - (float(k) + 0.5) * _unit() * 1.12)
			if p.distance_to(at) < near:
				near = p.distance_to(at)
				best = t
	if not best.is_empty():
		best["stop"] = not best["stop"]


func _process(delta: float) -> void:
	if done:
		return
	if boom != Vector2.INF:
		fade += delta
		if fade > 1.4:
			finish()
		queue_redraw()
		return
	clock += delta
	wait -= delta
	var u: float = _unit()
	if wait <= 0.0:
		wait = maxf(0.75, 3.0 - clock * 0.02) * randf_range(0.7, 1.3)
		var lane: int = randi() % 4
		if not trains.any(func(t: Dictionary) -> bool: return t["lane"] == lane and _tail(t) < u * 1.5):
			trains.append({"lane": lane, "s": 0.0, "v": 0.0, "stop": false, "cars": 2 + randi() % 3, "col": COLS[randi() % 4], "top": u * randf_range(2.6, 3.8) * (1.0 + minf(clock, 120.0) * 0.004)})
	for t: Dictionary in trains:
		var goal: float = 0.0 if t["stop"] else float(t["top"])
		for o: Dictionary in trains:
			if o != t and o["lane"] == t["lane"] and float(o["s"]) > float(t["s"]):
				var gap: float = _tail(o) - float(t["s"])
				if gap < u * 1.6:
					goal = minf(goal, maxf(0.0, gap - u * 0.4) * 1.5)
		t["v"] = move_toward(float(t["v"]), goal, delta * u * (9.0 if goal < float(t["v"]) else 4.0))
		t["s"] = float(t["s"]) + float(t["v"]) * delta
	for t: Dictionary in trains.duplicate():
		if _tail(t) > float(_lane(t["lane"])[2]):
			trains.erase(t)
			score += 1
	_crash()
	queue_redraw()


func _rect(t: Dictionary) -> Rect2:
	var l: Array = _lane(t["lane"])
	var a: Vector2 = l[0] + l[1] * float(t["s"])
	var b: Vector2 = l[0] + l[1] * _tail(t)
	return Rect2(a, Vector2.ZERO).expand(b).grow(_unit() * 0.27)


func _crash() -> void:
	for i: int in range(trains.size()):
		for j: int in range(i + 1, trains.size()):
			if (int(trains[i]["lane"]) < 2) == (int(trains[j]["lane"]) < 2):
				continue
			var hit: Rect2 = _rect(trains[i]).intersection(_rect(trains[j]))
			if hit.has_area():
				boom = hit.get_center()
				return


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#30432a"))
	for i: int in range(9):
		var p := Vector2(float(hash(i * 7) % 1000) / 1000.0 * size.x, 80.0 + float(hash(i * 13) % 1000) / 1000.0 * (size.y - 80.0))
		draw_circle(p, 26.0 + float(i % 3) * 12.0, Color("#384e31"))
	var u: float = _unit()
	for i: int in range(4):
		var l: Array = _lane(i)
		var pts := PackedVector2Array()
		for k: int in range(int(float(l[2]) / 10.0) + 1):
			pts.append(l[0] + l[1] * float(k) * 10.0)
		rails(pts, u * 0.42)
	for t: Dictionary in trains:
		var l: Array = _lane(t["lane"])
		for k: int in range(int(t["cars"])):
			var p: Vector2 = l[0] + l[1] * (float(t["s"]) - (float(k) + 0.5) * u * 1.12)
			car(p, l[1], u * 1.04, u * 0.54, Color(String(t["col"])) if k == 0 else Color(String(t["col"])).lerp(Color("#d8d2c2"), 0.55), k == 0)
		if t["stop"]:
			var head: Vector2 = l[0] + l[1] * float(t["s"])
			draw_circle(head + (l[1] as Vector2) * 12.0, 7.0, UiKit.BAD)
	if boom != Vector2.INF:
		for k: int in range(3):
			draw_circle(boom, u * (0.4 + fade * (1.0 + k * 0.6)), Color(1.0, 0.55 + 0.15 * k, 0.2, clampf(0.6 - fade * 0.4, 0.0, 1.0)))
		text(size * 0.5, tr("UI_AR_CRASH"), 26, UiKit.TEXT, true)
