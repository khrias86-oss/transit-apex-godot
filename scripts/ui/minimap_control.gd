class_name MinimapControl
extends Control

signal map_jump_requested(grid_pos: Vector2)
signal continent_selected(continent_id: String, grid_pos: Vector2)

const SEA_ROUTE_COL := Color("#38bdf8")    # 바닷길: 바다 위에서도 선명한 하늘청색
const AIR_ROUTE_COL := Color("#fde68a")    # 하늘길: 따뜻한 금빛 항로
const LABEL_BG := Color(0.05, 0.09, 0.15, 0.88)

var engine: TycoonEngine
var world: WorldBuilder3D
var camera: Camera3D
var _refresh_accum: float = 0.0
var _ground: ImageTexture
var _ground_at: int = -1
var _ground_of: int = -1
var _ground_size := Vector2i.ZERO
var _ground_safe: bool = false
var _continent_rects: Dictionary = {}      # 대륙 id → 클릭 가능한 Rect2(로컬 좌표)
var _continent_centers: Dictionary = {}    # 대륙 id → 격자 좌표 중심(Vector2)
var _hover_continent: String = ""
var _last_sea_routes: int = 0
var _last_air_routes: int = 0


func _ready() -> void:
	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func bind_engine(eng: TycoonEngine) -> void:
	engine = eng
	_continent_rects.clear()
	_continent_centers.clear()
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
	if event is InputEventMouseMotion:
		var hit: String = hit_continent((event as InputEventMouseMotion).position)
		if hit != _hover_continent:
			_hover_continent = hit
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_press((event as InputEventMouseButton).position)
	elif event is InputEventScreenTouch and event.pressed:
		_handle_press((event as InputEventScreenTouch).position)


func _handle_press(local_pos: Vector2) -> void:
	var cid: String = hit_continent(local_pos)
	if cid != "":
		jump_to_continent(cid)
		return
	_emit_jump(local_pos)


func _emit_jump(local_pos: Vector2) -> void:
	var w: float = float(engine.state["width"])
	var h: float = float(engine.state["height"])
	var gx: float = clampf((local_pos.x / maxf(1.0, size.x)) * w, 0.0, w - 1.0)
	var gy: float = clampf((local_pos.y / maxf(1.0, size.y)) * h, 0.0, h - 1.0)
	map_jump_requested.emit(Vector2(gx, gy))


func hit_continent(local_pos: Vector2) -> String:
	_ensure_continent_layout()
	for cid: String in _continent_rects:
		if (_continent_rects[cid] as Rect2).has_point(local_pos):
			return cid
	return ""


func continent_label_rects() -> Dictionary:
	_ensure_continent_layout()
	return _continent_rects.duplicate()


func last_drawn_sea_routes() -> int:
	return _last_sea_routes


func last_drawn_air_routes() -> int:
	return _last_air_routes


# 대륙 이름을 눌렀을 때 해당 대륙의 도시 중심지로 이동한다.
func jump_to_continent(continent_id: String) -> bool:
	if engine == null or engine.state.is_empty():
		return false
	_ensure_continent_layout()
	if not _continent_centers.has(continent_id):
		return false
	var target_grid: Vector2 = _continent_centers[continent_id]
	continent_selected.emit(continent_id, target_grid)
	map_jump_requested.emit(target_grid)
	# 끝까지 축소한 상태에서 대륙 이름을 누르면 바로 볼 수 있는 고도로 내려앉는다
	if camera != null and world != null and camera.get_parent() is CameraRig3D:
		var rig: CameraRig3D = camera.get_parent() as CameraRig3D
		if rig.distance > 420.0 or rig._target_dist > 420.0:
			rig.focus_world_pos(world.grid_to_world(target_grid.x, target_grid.y), 240.0)
	return true


func _continent_center(c: Dictionary) -> Vector2:
	if world != null:
		return world.continent_center_grid(c)
	var r: Rect2i = c["rect"]
	var sum := Vector2.ZERO
	var cnt: int = 0
	for tw: Dictionary in engine.state["towns"]:
		var p := Vector2i(int(tw["x"]), int(tw["y"]))
		if r.has_point(p):
			sum += Vector2(p)
			cnt += 1
	return (sum / float(cnt)) if cnt > 0 else Vector2(r.position) + Vector2(r.size) * 0.5


func _continent_label_text(c: Dictionary) -> String:
	var cid: String = String(c["id"])
	if size.x >= 220.0:
		return tr(String(c["name"]))
	var short_key: String = "UI_CONT_SHORT_" + cid.to_upper()
	var short_txt: String = tr(short_key)
	return short_txt if short_txt != short_key else tr(String(c["name"]))


func _ensure_continent_layout() -> void:
	_continent_rects.clear()
	_continent_centers.clear()
	if engine == null or engine.state.is_empty() or not Continents.is_expanded(engine.state):
		return
	var gw: float = maxf(1.0, float(engine.state["width"]))
	var gh: float = maxf(1.0, float(engine.state["height"]))
	var draw_size: Vector2 = size if size.x >= 8.0 and size.y >= 8.0 else custom_minimum_size
	var font: Font = get_theme_default_font()
	var font_sz: int = 12 if draw_size.x >= 220.0 else 10
	for c: Dictionary in engine.state.get("continents", []):
		var cid: String = String(c["id"])
		var center_g: Vector2 = _continent_center(c)
		_continent_centers[cid] = center_g
		var r: Rect2i = c["rect"]
		# 각 대륙 사분면 안쪽에 깔끔히 배치해 4개 이름이 서로 겹치지 않게 한다
		var qx0: float = (float(r.position.x) / gw) * draw_size.x
		var qy0: float = (float(r.position.y) / gh) * draw_size.y
		var qw: float = (float(r.size.x) / gw) * draw_size.x
		var qh: float = (float(r.size.y) / gh) * draw_size.y
		var txt: String = _continent_label_text(c)
		var tsize: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_sz) if font != null else Vector2(44.0, 14.0)
		var pw: float = clampf(tsize.x + 10.0, 36.0, maxf(36.0, qw - 6.0))
		var ph: float = maxf(18.0, tsize.y + 4.0)
		var px: float = clampf((center_g.x / gw) * draw_size.x - pw * 0.5, qx0 + 3.0, qx0 + qw - pw - 3.0)
		var py: float = clampf((center_g.y / gh) * draw_size.y - ph * 0.5, qy0 + 3.0, qy0 + qh - ph - 3.0)
		_continent_rects[cid] = Rect2(px, py, pw, ph)


func _draw() -> void:
	if engine == null or engine.state.is_empty():
		return
	var gw: int = int(engine.state["width"])
	var gh: int = int(engine.state["height"])
	var cw: float = size.x / float(gw)
	var ch: float = size.y / float(gh)
	var tiles: Array = engine.state["tiles"]

	# 땅은 그림 한 장으로 구워 두고 선로·크기·색약 설정이 바뀔 때만 다시 만든다
	if _ground == null or _ground_at != engine.infra_version or _ground_of != int(engine.state["config"]["seed"]) or _ground_size != Vector2i(gw, gh) or _ground_safe != UiKit.safe:
		_bake(gw, gh, tiles)
	draw_texture_rect(_ground, Rect2(Vector2.ZERO, size), false)

	# 바닷길(청색 점선)과 하늘길(금색 곡선 점선)
	_draw_sea_and_air_routes(cw, ch)

	# 공장 표시(내 지분 있으면 금색, 없으면 밝은 회색)
	for ind: Dictionary in engine.state["industries"]:
		var px: float = (float(ind["x"]) + 0.5) * cw
		var py: float = (float(ind["y"]) + 0.5) * ch
		var owned: bool = int(ind["owner_shares"].get("player", 0)) > 0
		draw_rect(Rect2(px - 2.0, py - 2.0, 4.0, 4.0), UiKit.GOLD if owned else Color("#cbd5e1"))

	# 도시 표시(짙은 테두리 + 밝은 흰 점)
	for tw: Dictionary in engine.state["towns"]:
		var px: float = (float(tw["x"]) + 0.5) * cw
		var py: float = (float(tw["y"]) + 0.5) * ch
		draw_circle(Vector2(px, py), 3.4, UiKit.INK)
		draw_circle(Vector2(px, py), 2.2, UiKit.TEXT)

	# 달리는 차량(내 차량은 금색, 경쟁사는 색약 호환 경고색)
	for v: Dictionary in engine.state["vehicles"]:
		var px: float = (float(v["x"]) + 0.5) * cw
		var py: float = (float(v["y"]) + 0.5) * ch
		var vcol: Color = UiKit.GOLD if v["owner_id"] == "player" else UiKit.BAD
		draw_circle(Vector2(px, py), 2.3, vcol)

	# 현재 카메라가 보고 있는 시야 사각형과 중심점(UX-27)
	_draw_camera_view(float(gw), float(gh))

	# 300 대륙 세계: 누르면 그리로 이동하는 대륙 이름 배지
	_draw_continent_labels()

	draw_rect(Rect2(Vector2.ZERO, size), UiKit.LINE, false, 1.0)


func route_overlay_summary() -> Dictionary:
	if engine == null or engine.state.is_empty():
		return {"sea": [], "air": []}
	var draw_size: Vector2 = size if size.x >= 8.0 and size.y >= 8.0 else custom_minimum_size
	var cw: float = draw_size.x / maxf(1.0, float(engine.state["width"]))
	var ch: float = draw_size.y / maxf(1.0, float(engine.state["height"]))
	return _collect_sea_and_air_routes(cw, ch)


func _collect_sea_and_air_routes(cw: float, ch: float) -> Dictionary:
	var sea_list: Array = []
	var air_list: Array = []
	var routes: Array = engine.state.get("routes", [])
	for r: Dictionary in routes:
		var mode: String = String(r.get("mode", ""))
		var mine: bool = String(r.get("owner_id", "player")) == "player"
		if mode == "sea":
			var path: Array = r.get("path", [])
			if path.size() < 2:
				continue
			var step: int = maxi(1, path.size() / 24)
			var pts := PackedVector2Array()
			for i: int in range(0, path.size(), step):
				var p: Vector2 = Vector2(path[i])
				pts.append(Vector2((p.x + 0.5) * cw, (p.y + 0.5) * ch))
			var last_p: Vector2 = Vector2(path[-1])
			var last_pt := Vector2((last_p.x + 0.5) * cw, (last_p.y + 0.5) * ch)
			if pts.is_empty() or pts[-1].distance_squared_to(last_pt) > 0.25:
				pts.append(last_pt)
			sea_list.append({"pts": pts, "mine": mine})
		elif mode == "air":
			var pts_a: PackedVector2Array = _air_route_points(r, cw, ch)
			if pts_a.size() < 2:
				continue
			var arcs: Array = []
			for i: int in range(pts_a.size() - 1):
				arcs.append(_flight_arc(pts_a[i], pts_a[i + 1]))
			air_list.append({"arcs": arcs, "mine": mine})
	return {"sea": sea_list, "air": air_list}


func _draw_sea_and_air_routes(cw: float, ch: float) -> void:
	var collected: Dictionary = _collect_sea_and_air_routes(cw, ch)
	var sea_list: Array = collected["sea"]
	var air_list: Array = collected["air"]
	_last_sea_routes = sea_list.size()
	_last_air_routes = air_list.size()
	for s: Dictionary in sea_list:
		var pts: PackedVector2Array = s["pts"]
		var col: Color = SEA_ROUTE_COL if bool(s["mine"]) else Color(UiKit.BAD, 0.85)
		_draw_dashed_polyline(pts, Color(UiKit.INK, 0.72), 3.2, 5.0, 3.0)
		_draw_dashed_polyline(pts, col, 1.6, 5.0, 3.0)
	for a: Dictionary in air_list:
		var col_a: Color = AIR_ROUTE_COL if bool(a["mine"]) else Color(UiKit.BAD, 0.9)
		for arc: PackedVector2Array in a["arcs"]:
			_draw_dashed_polyline(arc, Color(UiKit.INK, 0.76), 3.2, 3.0, 3.0)
			_draw_dashed_polyline(arc, col_a, 1.6, 3.0, 3.0)


func _air_route_points(r: Dictionary, cw: float, ch: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for sid: String in r.get("station_ids", []):
		var st: Dictionary = engine._find_station(sid)
		if not st.is_empty():
			out.append(Vector2((float(st["x"]) + 0.5) * cw, (float(st["y"]) + 0.5) * ch))
	if out.size() >= 2:
		return out
	var path: Array = r.get("path", [])
	if path.size() >= 2:
		var a: Vector2 = Vector2(path[0])
		var b: Vector2 = Vector2(path[-1])
		out.append(Vector2((a.x + 0.5) * cw, (a.y + 0.5) * ch))
		out.append(Vector2((b.x + 0.5) * cw, (b.y + 0.5) * ch))
	return out


static func _flight_arc(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid: Vector2 = (a + b) * 0.5
	var d: Vector2 = b - a
	var lift: float = clampf(d.length() * 0.16, 3.0, 14.0)
	var perp: Vector2 = Vector2(-d.y, d.x).normalized()
	if perp.y > 0.0:
		perp = -perp
	var ctrl: Vector2 = mid + perp * lift
	var segs: int = 10
	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var q0: Vector2 = a.lerp(ctrl, u)
		var q1: Vector2 = ctrl.lerp(b, u)
		out.append(q0.lerp(q1, u))
	return out


func _draw_dashed_polyline(pts: PackedVector2Array, col: Color, width: float, dash: float, gap: float) -> void:
	if pts.size() < 2:
		return
	var period: float = dash + gap
	var carry: float = 0.0
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_len: float = a.distance_to(b)
		if seg_len < 0.01:
			continue
		var dir: Vector2 = (b - a) / seg_len
		var pos: float = 0.0
		while pos < seg_len:
			var phase: float = fmod(carry, period)
			var step_left: float = (dash - phase) if phase < dash else (period - phase)
			var take: float = minf(step_left, seg_len - pos)
			if phase < dash and take > 0.1:
				draw_line(a + dir * pos, a + dir * (pos + take), col, width, true)
			pos += take
			carry += take


func _draw_continent_labels() -> void:
	if not Continents.is_expanded(engine.state):
		_continent_rects.clear()
		_continent_centers.clear()
		return
	_ensure_continent_layout()
	var font: Font = get_theme_default_font()
	var font_sz: int = 12 if size.x >= 220.0 else 10
	var focus_cid: String = ""
	if world != null:
		var fg: Vector2i = world.world_to_grid(world.stream_focus_pos())
		focus_cid = Continents.continent_of(engine.state, fg)
	for c: Dictionary in engine.state.get("continents", []):
		var cid: String = String(c["id"])
		if not _continent_rects.has(cid):
			continue
		var rect: Rect2 = _continent_rects[cid]
		var active: bool = cid == focus_cid or cid == _hover_continent
		var bg: Color = Color(UiKit.RAISED, 0.94) if cid == _hover_continent else LABEL_BG
		var border: Color = UiKit.GOLD if active else UiKit.BORDER_STRONG
		draw_rect(rect, bg, true)
		draw_rect(rect, border, false, 1.5 if active else 1.0)
		if font != null:
			var txt: String = _continent_label_text(c)
			var baseline_y: float = rect.position.y + (rect.size.y + font.get_ascent(font_sz) - font.get_descent(font_sz)) * 0.5
			draw_string(font, Vector2(rect.position.x, baseline_y), txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_sz, UiKit.GOLD if active else UiKit.TEXT)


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
	var max_t: float = maxf(1200.0, maxf(gw, gh) * 18.0)
	var t: float = 360.0 if dir.y >= -0.02 else clampf((0.5 - orig.y) / dir.y, 1.0, max_t)
	var hit: Vector3 = orig + dir * t
	var g: Vector2i = world.world_to_grid(hit)
	var nx: float = clampf((float(g.x) + 0.5) / maxf(1.0, gw), 0.0, 1.0)
	var ny: float = clampf((float(g.y) + 0.5) / maxf(1.0, gh), 0.0, 1.0)
	return Vector2(nx * size.x, ny * size.y)


# 바이트 배열에 직접 그려 300×300 지도에서도 미니맵 굽기 시간을 크게 줄인다.
func _bake(gw: int, gh: int, tiles: Array) -> void:
	var buf := PackedByteArray()
	buf.resize(gw * gh * 3)
	var rail_mine: Color = UiKit.SKY
	var rail_rival: Color = UiKit.BAD
	var bad_col: Color = UiKit.BAD
	var c_grass := Color("#3d6e43")
	var c_water := Color("#12395b")
	var c_coast := Color("#757153")
	var c_forest := Color("#244f2c")
	var c_hill := Color("#58674b")
	var c_mtn := Color("#7c7974")
	var c_road := Color("#94a3b8")
	var total: int = gw * gh
	for i: int in range(total):
		var t: Dictionary = tiles[i]
		var col: Color = c_grass
		match String(t["terrain"]):
			"water": col = c_water
			"coast": col = c_coast
			"forest": col = c_forest
			"hill": col = c_hill
			"mountain": col = c_mtn
		if t["rail_owner"] != "":
			col = rail_mine if t["rail_owner"] == "player" else rail_rival
		elif t["road_owner"] != "":
			col = c_road
		if bool(t["damaged"]):
			col = bad_col
		var off: int = i * 3
		buf[off] = col.r8
		buf[off + 1] = col.g8
		buf[off + 2] = col.b8
	var img := Image.create_from_data(gw, gh, false, Image.FORMAT_RGB8, buf)
	_ground = ImageTexture.create_from_image(img)
	_ground_at = engine.infra_version
	_ground_of = int(engine.state["config"]["seed"])
	_ground_size = Vector2i(gw, gh)
	_ground_safe = UiKit.safe
