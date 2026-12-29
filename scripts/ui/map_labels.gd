class_name MapLabels
extends Control

# 도시·공장·역 이름표와 수입 표시를 화면 좌표에 그린다. 겹치면 덜 중요한 것을 숨긴다.

var engine: TycoonEngine
var world: WorldBuilder3D
var camera: Camera3D
var covered: Callable
var picks: Array[Vector2] = []     # 길잡이가 누르라고 가리키는 곳. 첫 번째부터 차례로
var _popups: Array = []
var _font: Font
var _bold: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/TransitSans-Medium.otf")
	_bold = load("res://assets/fonts/TransitSans-Bold.otf")


func add_popup(grid: Vector2, text: String, color: Color) -> void:
	if _popups.size() > 14:
		_popups.pop_front()
	_popups.append({"grid": grid, "text": text, "color": color, "age": 0.0})


func _process(delta: float) -> void:
	for p: Dictionary in _popups:
		p["age"] += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p["age"] < 1.8)
	queue_redraw()


func _screen(grid: Vector2, lift: float) -> Vector2:
	var w: Vector3 = world.grid_to_world(grid.x, grid.y) + Vector3(0, lift, 0)
	if camera.is_position_behind(w):
		return Vector2(-9999, -9999)
	return camera.unproject_position(w)


func _draw() -> void:
	if engine == null or camera == null or world == null:
		return
	var taken: Array[Rect2] = covered.call() if covered.is_valid() else [] as Array[Rect2]
	var dist: float = camera.global_position.y
	for t: Dictionary in engine.state["towns"]:
		var sub: String = "%s%d" % [tr("UI_POP"), int(t["population"])]
		if dist < 9.0:
			continue  # 거리 높이에서는 이름표가 건물을 가린다
		_tag(taken, _screen(Vector2(t["x"], t["y"]), 8.5), Names.t(t["name"]), sub, UiKit.TEXT, true)
	for s: Dictionary in engine.state["stations"]:
		if s["owner_id"] != "player":
			continue
		var n: int = 0
		for c: String in s["waiting"]:
			n += int(s["waiting"][c])
		_tag(taken, _screen(Vector2(s["x"], s["y"]), 3.2), Names.station(s), "%s %d" % [tr("UI_WAITING"), n], UiKit.SKY, false)
	if dist < 70.0:
		for i: Dictionary in engine.state["industries"]:
			_tag(taken, _screen(Vector2(i["x"], i["y"]), 4.2), Names.industry(i), "", UiKit.GOLD if int(i["owner_shares"].get("player", 0)) > 0 else UiKit.DIM, false)
	_draw_picks()
	for p: Dictionary in _popups:
		var a: float = float(p["age"])
		var at: Vector2 = _screen(p["grid"], 4.0) - Vector2(0, 26.0 + a * 26.0)
		var w: float = _bold.get_string_size(p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var c := Color(p["color"], clampf(2.4 - a * 1.4, 0.0, 1.0))
		draw_string_outline(_bold, at - Vector2(w * 0.5, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(UiKit.INK, c.a))
		draw_string(_bold, at - Vector2(w * 0.5, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


# 통통 튀는 금색 핀. 지금 누를 곳은 크고 밝게, 다음 곳은 흐리게
func _draw_picks() -> void:
	var beat: float = Time.get_ticks_msec() * 0.001
	for i: int in range(picks.size()):
		var hot: bool = i == 0
		var foot: Vector2 = _screen(picks[i], 0.5)
		var c := Color(UiKit.GOLD, 1.0 if hot else 0.6)
		var r: float = 17.0 if hot else 14.0
		var ring: float = fposmod(beat * 0.9, 1.0)
		if hot:
			draw_arc(foot, 10.0 + ring * 26.0, 0.0, TAU, 40, Color(c, 1.0 - ring), 3.0, true)
		var head: Vector2 = foot - Vector2(0, 40.0 + (absf(sin(beat * 3.4)) * 9.0 if hot else 0.0))
		draw_colored_polygon([foot - Vector2(0, 4), head + Vector2(-r * 0.8, r * 0.55), head + Vector2(r * 0.8, r * 0.55)], c)
		draw_circle(head, r, c)
		draw_circle(head, r - 3.5, Color(UiKit.INK, c.a))
		var n: String = str(i + 1 + (2 - picks.size()))
		var w: float = _bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(_bold, head + Vector2(-w * 0.5, 6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, c)


func _tag(taken: Array[Rect2], at: Vector2, title: String, sub: String, color: Color, big: bool) -> void:
	if at.x < -40 or at.y < -20 or at.x > size.x + 40 or at.y > size.y + 20:
		return
	var fs: int = 14 if big else 13
	var f: Font = _bold if big else _font
	var w1: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w2: float = _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x if sub != "" else 0.0
	var w: float = maxf(w1, w2) + 14.0
	var h: float = (fs + 8.0) + (15.0 if sub != "" else 0.0)
	var r := Rect2(at.x - w * 0.5, at.y - h, w, h)
	for o: Rect2 in taken:
		if o.intersects(r):
			return
	taken.append(r)
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.74), 7, 0), r)
	draw_string(f, Vector2(at.x - w1 * 0.5, r.position.y + fs + 2.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	if sub != "":
		draw_string(_font, Vector2(at.x - w2 * 0.5, r.position.y + fs + 15.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.DIM)
