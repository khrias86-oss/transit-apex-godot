class_name LanePath
extends RefCounted

# 칸 목록을 달릴 수 있는 곡선으로 바꾼다. 선로·도로를 그리는 쪽과 차량이 같은 곡선을 쓴다.
#  - 모서리는 원호로 돈다. 곧은 구간이 길수록 회전 반경이 크다(최대 rmax칸).
#  - 높이는 칸 가운데 높이를 지나는 부드러운 2차 곡선이라 칸 경계에서 꺾이지 않는다.
#  - 곡선 위 거리(s)와 칸 번호(m)를 서로 바꿀 수 있다. extend로 앞뒤에 덧댄 칸이 있으면 m은 그만큼 밀린다.

const STEP: float = 0.5  # 표본 간격(화면 단위)
const FINE: int = 10     # 한 칸을 나누는 수
const EASE: int = 9      # 계단 선로를 펼 때 앞뒤로 섞는 표본 수

var pos := PackedVector3Array()
var length: float = 0.0
var index_s := PackedFloat32Array()
var mids: Dictionary = {}   # 멈추는 칸 → 승강장 가운데까지의 거리(열차 화면이 채운다)
var lead: int = 0        # 앞에 덧댄 칸 수


# cells: Vector2 목록, world: (gx, gy) → 바닥 좌표(y는 heights를 쓴다), keep: 휘면 안 되는 칸(역), solid: (칸) → 건물이 서 있어 지날 수 없는지
static func build(cells: Array, heights: PackedFloat32Array, world: Callable, rmax: float, keep: PackedByteArray = PackedByteArray(), lead_cells: int = 0, solid: Callable = Callable()) -> LanePath:
	var lp := LanePath.new()
	lp.lead = lead_cells
	var n: int = cells.size()
	if n < 2:
		return lp
	# 모서리와 그 회전 반경
	var corners: Array = []
	for i: int in range(1, n - 1):
		var din: Vector2 = cells[i] - cells[i - 1]
		var dout: Vector2 = cells[i + 1] - cells[i]
		if absf(din.dot(dout)) < 0.1:
			corners.append(i)
	var turn := PackedFloat32Array()
	for k: int in range(corners.size()):
		var c: int = corners[k]
		var room_a: float = float(c - corners[k - 1]) * 0.5 if k > 0 else float(c)
		var room_b: float = float(corners[k + 1] - c) * 0.5 if k < corners.size() - 1 else float(n - 1 - c)
		var t: float = minf(rmax, minf(room_a, room_b))
		if not keep.is_empty():
			for q: int in range(1, ceili(t) + 1):
				if (c - q >= 0 and keep[c - q] == 1) or (c + q < n and keep[c + q] == 1):
					t = minf(t, float(q) - 0.5)
		if solid.is_valid():
			var din: Vector2 = cells[c] - cells[c - 1]
			var dout: Vector2 = cells[c + 1] - cells[c]
			while t > 1.0 and _arc_hits(cells[c], din, dout, t, solid):
				t -= 0.5
		turn.append(maxf(0.45, t))
	# 잘게 나눠 좌표를 얻는다
	var flat := PackedVector2Array()
	var raw := PackedVector3Array()
	var acc := PackedFloat32Array()
	var next_corner: int = 0
	var total: float = 0.0
	var origin: Vector3 = world.call(0.0, 0.0)
	var ex: Vector3 = world.call(1.0, 0.0) - origin
	var ez: Vector3 = world.call(0.0, 1.0) - origin
	for q: int in range((n - 1) * FINE + 1):
		var m: float = float(q) / float(FINE)
		while next_corner < corners.size() and m > float(corners[next_corner]) + turn[next_corner]:
			next_corner += 1
		var g: Vector2
		if next_corner < corners.size() and m > float(corners[next_corner]) - turn[next_corner]:
			var c: int = corners[next_corner]
			var t: float = turn[next_corner]
			var din: Vector2 = cells[c] - cells[c - 1]
			var dout: Vector2 = cells[c + 1] - cells[c]
			var a: float = (m - float(c) + t) / (2.0 * t) * PI * 0.5
			var o: Vector2 = cells[c] - din * t + dout * t
			g = o - dout * t * cos(a) + din * t * sin(a)
		else:
			var i: int = mini(floori(m), n - 2)
			g = (cells[i] as Vector2).lerp(cells[i + 1], m - float(i))
		flat.append(g)
	if rmax > 1.0 and corners.size() > 1:
		var hold: PackedByteArray = keep.duplicate()
		hold.resize(n)
		for k: int in range(corners.size()):
			var c: int = corners[k]
			var din: Vector2 = cells[c] - cells[c - 1]
			var dout: Vector2 = cells[c + 1] - cells[c]
			var sign_k: float = din.x * dout.y - din.y * dout.x
			# 역 바로 옆 급커브와 같은 방향으로 꺾이는 유턴은 _ease로 펴면 안쪽으로 오그라들어 곡률이 오히려 급해진다
			var tight_keep: bool = turn[k] < 1.0 and ((c > 0 and c - 1 < keep.size() and keep[c - 1] == 1) or (c + 1 < keep.size() and keep[c + 1] == 1))
			if tight_keep:
				hold[c] = 1
			if k + 1 < corners.size() and corners[k + 1] - c <= 3:
				var c2: int = corners[k + 1]
				var din2: Vector2 = cells[c2] - cells[c2 - 1]
				var dout2: Vector2 = cells[c2 + 1] - cells[c2]
				if sign_k * (din2.x * dout2.y - din2.y * dout2.x) > 0.0:
					var lo: int = maxi(0, floori(float(c) - turn[k] + 0.5))
					var hi: int = mini(n - 1, ceili(float(c2) + turn[k + 1] - 0.5))
					for i: int in range(lo, hi + 1):
						hold[i] = 1
		var bent: PackedVector2Array = _ease(flat.duplicate(), hold, n)
		if solid.is_valid():
			# 펴다가 건물 터를 밟는 구간은 펴지 않는다
			var hit: bool = false
			for q: int in range(bent.size()):
				if q % 2 == 0 and _on_solid(bent[q], solid):
					hit = true
					for i: int in range(maxi(0, q / FINE - 1), mini(n, q / FINE + 3)):
						hold[i] = 1
			if hit:
				bent = _ease(flat, hold, n)
		flat = bent
	for q: int in range(flat.size()):
		var g: Vector2 = flat[q]
		var p: Vector3 = origin + ex * g.x + ez * g.y
		p.y = height_at(heights, float(q) / float(FINE))
		if q > 0:
			total += raw[q - 1].distance_to(p)
		raw.append(p)
		acc.append(total)
	for i: int in range(n):
		lp.index_s.append(acc[i * FINE])
	lp.length = total
	# 고른 간격으로 다시 뽑는다
	var count: int = maxi(1, ceili(total / STEP))
	var j: int = 0
	for k: int in range(count + 1):
		var s: float = minf(total, float(k) * STEP)
		while j < acc.size() - 2 and acc[j + 1] < s:
			j += 1
		var span: float = acc[j + 1] - acc[j]
		lp.pos.append(raw[j].lerp(raw[j + 1], (s - acc[j]) / span if span > 0.0001 else 0.0))
	return lp


static func _arc_hits(c: Vector2, din: Vector2, dout: Vector2, t: float, solid: Callable) -> bool:
	var o: Vector2 = c - din * t + dout * t
	for q: int in range(17):
		var a: float = float(q) / 16.0 * PI * 0.5
		if _on_solid(o - dout * t * cos(a) + din * t * sin(a), solid):
			return true
	return false


# 선로 폭의 절반(약 2m)까지 본다
static func _on_solid(p: Vector2, solid: Callable) -> bool:
	for d: Vector2 in [Vector2(0.14, 0.14), Vector2(-0.14, 0.14), Vector2(0.14, -0.14), Vector2(-0.14, -0.14)]:
		if solid.call(Vector2i((p + d).round())):
			return true
	return false


# 계단처럼 잘게 꺾이는 선로를 비스듬한 곧은 선으로 편다. 곧은 곳은 그대로이고, 역과 양 끝은 건드리지 않는다
static func _ease(line: PackedVector2Array, keep: PackedByteArray, n: int) -> PackedVector2Array:
	var count: int = line.size()
	# 표본마다 역까지의 거리(표본 수). 이 안에서만 앞뒤를 섞는다
	var room := PackedInt32Array()
	room.resize(count)
	var far: int = 0
	for q: int in range(count):
		far = 0 if q == 0 or _kept(keep, q, n) else far + 1
		room[q] = far
	far = 0
	for q: int in range(count - 1, -1, -1):
		far = 0 if q == count - 1 or _kept(keep, q, n) else far + 1
		room[q] = mini(room[q], far)
	var sum := PackedVector2Array()
	sum.resize(count + 1)
	for _pass: int in range(2):
		for q: int in range(count):
			sum[q + 1] = sum[q] + line[q]
		for q: int in range(count):
			var w: int = mini(EASE, room[q] / 2)
			if w > 0:
				line[q] = (sum[q + w + 1] - sum[q - w]) / float(w * 2 + 1)
	return line


static func _kept(keep: PackedByteArray, q: int, n: int) -> bool:
	return not keep.is_empty() and (keep[mini(n - 1, floori((float(q) + 0.5 * FINE) / float(FINE)))] == 1)


static func height_at(h: PackedFloat32Array, m: float) -> float:
	var n: int = h.size()
	var i: int = clampi(roundi(m), 0, n - 1)
	var u: float = clampf(m - float(i) + 0.5, 0.0, 1.0)
	var c: float = h[i]
	var a: float = (h[maxi(0, i - 1)] + c) * 0.5
	var b: float = (h[mini(n - 1, i + 1)] + c) * 0.5
	var v: float = 1.0 - u
	return v * v * a + 2.0 * u * v * c + u * u * b


func at(s: float) -> Vector3:
	if pos.is_empty():
		return Vector3.ZERO
	var f: float = clampf(s, 0.0, length) / STEP
	var i: int = mini(floori(f), pos.size() - 1)
	var j: int = mini(i + 1, pos.size() - 1)
	return pos[i].lerp(pos[j], f - float(i))


# 진행 방향(칸 번호가 커지는 쪽)
func ahead(s: float) -> Vector3:
	var d: Vector3 = at(s + 0.4) - at(s - 0.4)
	return d.normalized() if d.length_squared() > 0.000001 else Vector3.FORWARD


func right(s: float) -> Vector3:
	var d: Vector3 = ahead(s)
	return Vector3(-d.z, 0.0, d.x).normalized()


# 노선의 칸 번호(소수 가능) → 곡선 위 거리
func dist_at(route_index: float) -> float:
	var m: float = route_index + float(lead)
	var i: int = clampi(floori(m), 0, index_s.size() - 1)
	return lerpf(index_s[i], index_s[mini(i + 1, index_s.size() - 1)], clampf(m - float(i), 0.0, 1.0))


# 곡선 위 거리 → 노선의 칸 번호
func index_at(s: float) -> float:
	if index_s.size() < 2:
		return 0.0
	var i: int = clampi(index_s.bsearch(s, false) - 1, 0, index_s.size() - 2)
	return float(i) + clampf((s - index_s[i]) / maxf(0.001, index_s[i + 1] - index_s[i]), 0.0, 1.0) - float(lead)


# 운전 화면이 쓰는 이름
func sample_baked(s: float) -> Vector3:
	return at(s)


func get_baked_length() -> float:
	return length
