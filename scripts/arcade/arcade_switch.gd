class_name ArcadeSwitch
extends ArcadeGame

# 선로 잇기: 조각을 돌려 왼쪽 역에서 오른쪽 역까지 길을 잇는다. 기차가 달려오는 동안 이어야 한다.
# 이웃 방향 비트: 1 오른쪽, 2 아래, 4 왼쪽, 8 위

const DIRS: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
var w: int = 6
var h: int = 4
var cells: Array = []          # 비트
var turning: Array = []        # 돌아가는 중인 각도
var row_a: int = 0
var row_b: int = 0
var left: float = 30.0
var span: float = 30.0
var level: int = 0
var way: Array = []            # 이어졌을 때 지나는 칸
var ride: float = -1.0


func begin() -> void:
	_deal()


func _deal() -> void:
	level += 1
	w = mini(6 + level / 3, 10)
	h = mini(4 + level / 5, 6)
	span = maxf(11.0, 32.0 - float(level) * 1.1 + float(w * h - 24) * 0.35)
	left = span
	way = []
	ride = -1.0
	row_a = randi() % h
	cells.resize(w * h)
	turning.resize(w * h)
	turning.fill(0.0)
	# 답이 있는 길을 먼저 긋는다
	var need: Dictionary = {}
	var at := Vector2i(0, row_a)
	var from: int = 2
	while true:
		var opts: Array = [0]
		for k: int in [1, 3]:
			var q: Vector2i = at + DIRS[k]
			if q.y >= 0 and q.y < h and from != k and randf() < 0.85:
				opts.append(k)
				opts.append(k)
		var go: int = opts[randi() % opts.size()]
		need[at] = (1 << from) | (1 << go)
		at += DIRS[go]
		from = (go + 2) % 4
		if at.x >= w:
			row_b = at.y
			break
	for y: int in range(h):
		for x: int in range(w):
			var bits: int = need.get(Vector2i(x, y), [5, 3, 3, 5, 15][randi() % 5])
			for _i: int in range(randi() % 4):
				bits = _turn(bits)
			cells[y * w + x] = bits
	_trace()


static func _turn(b: int) -> int:
	return ((b << 1) | (b >> 3)) & 15


func _trace() -> void:
	var at := Vector2i(0, row_a)
	var from: int = 2
	var path: Array = []
	for _i: int in range(w * h * 2):
		if at.x < 0 or at.y < 0 or at.x >= w or at.y >= h:
			break
		var bits: int = cells[at.y * w + at.x]
		if (bits >> from) & 1 == 0:
			break
		var go: int = (from + 2) % 4
		if bits != 15:
			for k: int in range(4):
				if k != from and (bits >> k) & 1:
					go = k
		path.append([at, from, go])
		at += DIRS[go]
		from = (go + 2) % 4
		if at.x == w and at.y == row_b:
			way = path
			ride = 0.0
			score += 1
			return


func _cell() -> float:
	return minf((size.x - 150.0) / float(w), (size.y - 130.0) / float(h))


func _origin() -> Vector2:
	var c: float = _cell()
	return Vector2((size.x - c * w) * 0.5, 76.0 + (size.y - 100.0 - c * h) * 0.5)


func tap(at: Vector2) -> void:
	if ride >= 0.0:
		return
	var p: Vector2 = (at - _origin()) / _cell()
	if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
		return
	var i: int = int(p.y) * w + int(p.x)
	cells[i] = _turn(cells[i])
	turning[i] = -PI * 0.5
	_trace()


func _process(delta: float) -> void:
	if done:
		return
	for i: int in range(turning.size()):
		turning[i] = lerpf(turning[i], 0.0, clampf(delta * 16.0, 0.0, 1.0))
	if ride >= 0.0:
		ride += delta * (5.5 + float(way.size()) * 0.25)
		if ride > float(way.size()) + 1.6:
			_deal()
	else:
		left -= delta
		if left <= 0.0:
			finish()
	queue_redraw()


func _arc(c: Vector2, s: float, a: int, b: int, spin: float) -> PackedVector2Array:
	var pa: Vector2 = Vector2(DIRS[a]) * s * 0.5
	var pb: Vector2 = Vector2(DIRS[b]) * s * 0.5
	var out := PackedVector2Array()
	for i: int in range(17):
		var u: float = float(i) / 16.0
		out.append(c + pa.bezier_interpolate(pa * 0.45, pb * 0.45, pb, u).rotated(spin))
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#24341f"))
	var s: float = _cell()
	var o: Vector2 = _origin()
	for y: int in range(h):
		for x: int in range(w):
			var c: Vector2 = o + Vector2(x + 0.5, y + 0.5) * s
			draw_style_box(UiKit.box(Color("#3a4f30") if (x + y) % 2 == 0 else Color("#364a2d"), 6, 0), Rect2(c - Vector2.ONE * s * 0.48, Vector2.ONE * s * 0.96))
			var bits: int = cells[y * w + x]
			var spin: float = turning[y * w + x]
			if bits == 15:
				rails(_arc(c, s, 1, 3, spin), s * 0.17)
				rails(_arc(c, s, 0, 2, spin), s * 0.17)
			else:
				var ends: Array = [0, 1, 2, 3].filter(func(k: int) -> bool: return (bits >> k) & 1 == 1)
				rails(_arc(c, s, ends[0], ends[1], spin), s * 0.17)
	for side: Array in [[Vector2(o.x, o.y + (row_a + 0.5) * s), -1.0], [Vector2(o.x + w * s, o.y + (row_b + 0.5) * s), 1.0]]:
		var a: Vector2 = side[0]
		rails(PackedVector2Array([a, a + Vector2(side[1] * 70.0, 0)]), s * 0.17)
		draw_style_box(UiKit.box(Color("#b9874a"), 5, 0), Rect2(a + Vector2(side[1] * 40.0 - 24.0, -s * 0.52), Vector2(48, s * 0.26)))
	# 기차
	var col := Color("#d2452f")
	for k: int in range(3):
		var u: float = (ride if ride >= 0.0 else lerpf(-0.9, -0.05, 1.0 - left / span)) - float(k) * 0.52
		var p: Vector2 = o + Vector2(u * s, (row_a + 0.5) * s)
		var d := Vector2.RIGHT
		if ride >= 0.0 and u >= 0.0 and not way.is_empty():
			var i: int = mini(int(u), way.size() - 1)
			if u >= float(way.size()):
				p = o + Vector2(w * s + (u - float(way.size())) * s, (row_b + 0.5) * s)
			else:
				var arc: PackedVector2Array = _arc(o + (Vector2(way[i][0]) + Vector2(0.5, 0.5)) * s, s, way[i][1], way[i][2], 0.0)
				var f: float = (u - float(i)) * 16.0
				var j: int = clampi(int(f), 0, 15)
				p = arc[j].lerp(arc[j + 1], f - float(j))
				d = (arc[j + 1] - arc[j]).normalized()
		car(p, d, s * 0.46, s * 0.27, col if k == 0 else Color("#e8d9b5"), k == 0)
	draw_rect(Rect2(0, size.y - 8, size.x * clampf(left / span, 0.0, 1.0), 8), UiKit.GOLD if left > 6.0 else UiKit.BAD)
