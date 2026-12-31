class_name MinimapControl
extends Control

signal map_jump_requested(grid_pos: Vector2)

var engine: TycoonEngine
var world: WorldBuilder3D
var camera: Camera3D
var _refresh_accum: float = 0.0
var _ground: ImageTexture
var _ground_at: int = -1
var _ground_of: int = -1
var _ground_safe: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	queue_redraw()


func _process(delta: float) -> void:
	if engine == null or not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.18:
		_refresh_accum = 0.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if engine == null or engine.state.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_emit_jump(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_emit_jump(event.position)


func _emit_jump(local_pos: Vector2) -> void:
	var w: float = float(engine.state["width"])
	var h: float = float(engine.state["height"])
	var gx: float = clampf((local_pos.x / maxf(1.0, size.x)) * w, 0.0, w - 1.0)
	var gy: float = clampf((local_pos.y / maxf(1.0, size.y)) * h, 0.0, h - 1.0)
	map_jump_requested.emit(Vector2(gx, gy))


func _draw() -> void:
	if engine == null or engine.state.is_empty():
		return
	var gw: int = int(engine.state["width"])
	var gh: int = int(engine.state["height"])
	var cw: float = size.x / float(gw)
	var ch: float = size.y / float(gh)
	var tiles: Array = engine.state["tiles"]

	# 땅은 그림 한 장으로 구워 두고 선로·색약 설정이 바뀔 때만 다시 만든다
	if _ground == null or _ground_at != engine.infra_version or _ground_of != int(engine.state["config"]["seed"]) or _ground_safe != UiKit.safe:
		_bake(gw, gh, tiles)
	draw_texture_rect(_ground, Rect2(Vector2.ZERO, size), false)

	# 공장 표시(내 지분 있으면 금색, 없으면 밝은 회색)
	for ind: Dictionary in engine.state["industries"]:
		var px: float = (float(ind["x"]) + 0.5) * cw
		var py: float = (float(ind["y"]) + 0.5) * ch
		var owned: bool = int(ind["owner_shares"].get("player", 0)) > 0
		draw_rect(Rect2(px - 2.2, py - 2.2, 4.4, 4.4), UiKit.GOLD if owned else Color("#cbd5e1"))

	# 도시 표시(짙은 테두리 + 밝은 흰 점)
	for tw: Dictionary in engine.state["towns"]:
		var px: float = (float(tw["x"]) + 0.5) * cw
		var py: float = (float(tw["y"]) + 0.5) * ch
		draw_circle(Vector2(px, py), 3.8, UiKit.INK)
		draw_circle(Vector2(px, py), 2.6, UiKit.TEXT)

	# 달리는 차량(내 차량은 금색, 경쟁사는 색약 호환 경고색)
	for v: Dictionary in engine.state["vehicles"]:
		var px: float = (float(v["x"]) + 0.5) * cw
		var py: float = (float(v["y"]) + 0.5) * ch
		var vcol: Color = UiKit.GOLD if v["owner_id"] == "player" else UiKit.BAD
		draw_circle(Vector2(px, py), 2.5, vcol)

	# 현재 카메라가 보고 있는 시야 사각형과 중심점(UX-27)
	_draw_camera_view(float(gw), float(gh))
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.LINE, false, 1.0)


func _draw_camera_view(gw: float, gh: float) -> void:
	if camera == null or world == null or not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 4.0 or vp.y < 4.0:
		return
	var corners: PackedVector2Array = PackedVector2Array([
		_screen_to_mini(Vector2(0.0, 0.0), gw, gh),
		_screen_to_mini(Vector2(vp.x, 0.0), gw, gh),
		_screen_to_mini(Vector2(vp.x, vp.y), gw, gh),
		_screen_to_mini(Vector2(0.0, vp.y), gw, gh),
	])
	var center: Vector2 = _screen_to_mini(vp * 0.5, gw, gh)
	var bounds := Rect2(corners[0], Vector2.ZERO)
	for p: Vector2 in corners:
		bounds = bounds.expand(p)
	# 가까이 확대했을 때도 현재 위치를 바로 찾도록 최소 10×10pt 사각형을 보장한다
	if bounds.size.x < 10.0 or bounds.size.y < 10.0:
		var box := Rect2(center - Vector2(5.0, 5.0), Vector2(10.0, 10.0)).intersection(Rect2(Vector2.ZERO, size))
		draw_rect(box, Color(UiKit.TEXT, 0.14), true)
		draw_rect(box, Color(UiKit.INK, 0.72), false, 3.0)
		draw_rect(box, UiKit.TEXT, false, 1.5)
	else:
		var loop := PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]])
		draw_colored_polygon(corners, Color(UiKit.TEXT, 0.12))
		draw_polyline(loop, Color(UiKit.INK, 0.72), 3.0, true)
		draw_polyline(loop, UiKit.TEXT, 1.5, true)
	draw_circle(center, 3.2, UiKit.INK)
	draw_circle(center, 2.0, UiKit.GOLD)


func _screen_to_mini(screen_pos: Vector2, gw: float, gh: float) -> Vector2:
	var orig: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var t: float = 360.0 if dir.y >= -0.02 else clampf((0.5 - orig.y) / dir.y, 1.0, 1200.0)
	var hit: Vector3 = orig + dir * t
	var g: Vector2i = world.world_to_grid(hit)
	var nx: float = clampf((float(g.x) + 0.5) / maxf(1.0, gw), 0.0, 1.0)
	var ny: float = clampf((float(g.y) + 0.5) / maxf(1.0, gh), 0.0, 1.0)
	return Vector2(nx * size.x, ny * size.y)


func _bake(gw: int, gh: int, tiles: Array) -> void:
	var img := Image.create(gw, gh, false, Image.FORMAT_RGB8)
	var rail_mine: Color = UiKit.SKY
	var rail_rival: Color = UiKit.BAD
	for y: int in range(gh):
		for x: int in range(gw):
			var t: Dictionary = tiles[y * gw + x]
			var col := Color("#3d6e43")
			match String(t["terrain"]):
				"water": col = Color("#12395b")
				"coast": col = Color("#757153")
				"forest": col = Color("#244f2c")
				"hill": col = Color("#58674b")
				"mountain": col = Color("#7c7974")
			if t["rail_owner"] != "":
				col = rail_mine if t["rail_owner"] == "player" else rail_rival
			elif t["road_owner"] != "":
				col = Color("#94a3b8")
			if bool(t["damaged"]):
				col = UiKit.BAD
			img.set_pixel(x, y, col)
	_ground = ImageTexture.create_from_image(img)
	_ground_at = engine.infra_version
	_ground_of = int(engine.state["config"]["seed"])
	_ground_safe = UiKit.safe
