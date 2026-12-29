class_name ArcadeLoad
extends ArcadeGame

# 짐 싣기: 모양이 다른 짐을 화차에 채운다. 90% 넘게 채우면 떠나고 다음 화차가 들어온다. 놓을 수 없으면 '보내기'로 넘긴다.

const SHAPES: Array = [
	[[0, 0], [1, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [2, 0]], [[0, 0], [1, 0], [2, 0], [2, 1]], [[0, 0], [0, 1], [1, 1], [2, 1]],
	[[0, 0], [1, 0], [1, 1], [2, 1]], [[0, 0], [1, 0], [2, 0], [1, 1]], [[0, 0], [1, 0]], [[0, 0]], [[0, 0], [1, 0], [2, 0], [3, 0]], [[0, 0], [1, 0], [0, 1]]
]
const PAINT: Array = ["#c7653a", "#3f8fb8", "#d0a43c", "#6a9a55", "#8b6bb0", "#b84f63", "#5c6f86", "#a98a63", "#3aa59a", "#c98f7a"]
var w: int = 9
var h: int = 4
var grid: Array = []
var piece: Array = []
var kind: int = 0
var next: int = 0
var at := Vector2i(3, 1)
var left: float = 100.0
var slide: float = 1.0        # 화차가 들어오는 정도
var leaving: float = -1.0
var trains: int = 0


func begin() -> void:
	next = randi() % SHAPES.size()
	_new_wagon()
	_draw_piece()


func _new_wagon() -> void:
	w = mini(8 + trains / 2, 12)
	grid = []
	grid.resize(w * h)
	grid.fill(-1)
	slide = 1.0
	leaving = -1.0


func _draw_piece() -> void:
	kind = next
	next = randi() % SHAPES.size()
	piece = SHAPES[kind].duplicate(true)
	at = Vector2i(clampi(at.x, 0, w - 4), clampi(at.y, 0, h - 2))


func _cell() -> float:
	return minf(92.0, minf((size.x - 60.0) / float(w), (size.y - 250.0) / float(h)))


func _origin() -> Vector2:
	return Vector2((size.x - _cell() * w) * 0.5, 96.0)


func _fits(p: Vector2i) -> bool:
	for c: Array in piece:
		var q := p + Vector2i(c[0], c[1])
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or int(grid[q.y * w + q.x]) >= 0:
			return false
	return true


func _snap(pos: Vector2) -> Vector2i:
	var mx: int = 0
	var my: int = 0
	for c: Array in piece:
		mx = maxi(mx, c[0])
		my = maxi(my, c[1])
	var p: Vector2 = (pos - _origin()) / _cell() - Vector2(mx, my) * 0.5
	return Vector2i(clampi(roundi(p.x - 0.5), 0, w - 1 - mx), clampi(roundi(p.y - 0.5), 0, h - 1 - my))


func _spin_box() -> Rect2:
	return Rect2(size.x * 0.5 - 190, size.y - 128, 180, 112)


func _send_box() -> Rect2:
	return Rect2(size.x * 0.5 + 10, size.y - 128, 180, 112)


func hover(pos: Vector2) -> void:
	at = _snap(pos)


func tap(pos: Vector2) -> void:
	if leaving >= 0.0:
		return
	if _spin_box().has_point(pos):
		_spin()
		return
	if _send_box().has_point(pos):
		_depart()
		return
	at = _snap(pos)
	if not _fits(at):
		return
	for c: Array in piece:
		grid[(at.y + int(c[1])) * w + at.x + int(c[0])] = kind
	score += piece.size()
	_draw_piece()
	if _fill() >= 0.999:
		score += 25
		_depart()


func _spin() -> void:
	var top: int = 0
	for c: Array in piece:
		top = maxi(top, c[1])
	piece = piece.map(func(c: Array) -> Array: return [top - int(c[1]), int(c[0])])
	at = Vector2i(clampi(at.x, 0, w - 1), clampi(at.y, 0, h - 1))


func _fill() -> float:
	return float(grid.filter(func(v: int) -> bool: return v >= 0).size()) / float(w * h)


func _depart() -> void:
	# 빈칸이 많은 채로 보내면 시간이 깎인다
	var f: float = _fill()
	score += roundi(f * f * 20.0)
	left += 6.0 * f - (1.0 - f) * 12.0
	trains += 1
	leaving = 0.0


func _process(delta: float) -> void:
	if done:
		return
	slide = move_toward(slide, 0.0, delta * 2.2)
	if leaving >= 0.0:
		leaving += delta * 1.6
		if leaving > 1.0:
			_new_wagon()
	left -= delta
	if left <= 0.0:
		finish()
	queue_redraw()


func _box(r: Rect2, k: int, a: float = 1.0) -> void:
	var c := Color(String(PAINT[k]))
	draw_style_box(UiKit.box(Color(c, a), 4, 0), r.grow(-1.5))
	draw_rect(Rect2(r.position + r.size * 0.16, r.size * Vector2(0.68, 0.12)), Color(c.lightened(0.3), a))
	draw_line(r.position + r.size * Vector2(0.16, 0.5), r.position + r.size * Vector2(0.84, 0.5), Color(c.darkened(0.3), a), 2.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1b2430"))
	draw_rect(Rect2(0, size.y * 0.62, size.x, size.y), Color("#313a45"))
	var s: float = _cell()
	var off := Vector2(slide * size.x - (maxf(leaving, 0.0) ** 2) * size.x * 1.2, 0)
	var o: Vector2 = _origin() + off
	rails(PackedVector2Array([Vector2(0, o.y + s * h + 34), Vector2(size.x, o.y + s * h + 34)]), 16.0)
	draw_style_box(UiKit.box(Color("#4a2f22"), 8, 0, Color("#7a5238")), Rect2(o - Vector2(14, 14), Vector2(w * s + 28, h * s + 28)))
	for x: float in [0.12, 0.22, 0.78, 0.88]:
		draw_circle(o + Vector2(w * s * x, h * s + 24), 12.0, Color("#23272c"))
		draw_circle(o + Vector2(w * s * x, h * s + 24), 5.0, Color("#8a929b"))
	for y: int in range(h):
		for x: int in range(w):
			var r := Rect2(o + Vector2(x, y) * s, Vector2.ONE * s)
			draw_rect(r.grow(-1.0), Color("#2b1d16"))
			if int(grid[y * w + x]) >= 0:
				_box(r, grid[y * w + x])
	if leaving < 0.0 and slide <= 0.01:
		var ok: bool = _fits(at)
		for c: Array in piece:
			var r := Rect2(o + Vector2(at.x + int(c[0]), at.y + int(c[1])) * s, Vector2.ONE * s)
			_box(r, kind, 0.62 if ok else 0.2)
			draw_rect(r.grow(-2.0), UiKit.GOOD if ok else UiKit.BAD, false, 2.0)
	for pair: Array in [[_spin_box(), tr("UI_AR_SPIN")], [_send_box(), tr("UI_AR_SEND")]]:
		draw_style_box(UiKit.box(UiKit.RAISED, 12, 0, UiKit.LINE), pair[0])
		text((pair[0] as Rect2).position + Vector2(90, 100), pair[1], 14, UiKit.TEXT, true)
	for c: Array in piece:
		_box(Rect2(_spin_box().position + Vector2(46 + int(c[0]) * 22, 14 + int(c[1]) * 22), Vector2.ONE * 22), kind)
	for c: Array in SHAPES[next]:
		_box(Rect2(_send_box().position + Vector2(100 + int(c[0]) * 14, 18 + int(c[1]) * 14), Vector2.ONE * 14), next, 0.8)
	text(_send_box().position + Vector2(18, 38), tr("UI_AR_NEXT"), 13, UiKit.DIM)
	draw_rect(Rect2(0, size.y - 8, size.x * clampf(left / 100.0, 0.0, 1.0), 8), UiKit.GOLD if left > 12.0 else UiKit.BAD)
