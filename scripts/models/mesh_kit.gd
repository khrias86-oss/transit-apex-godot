class_name MeshKit
extends RefCounted

# 코드로 정밀 모형을 만드는 도구. 단위는 미터, 앞은 -Z, 위는 +Y, 원점은 레일(또는 지면·수면) 높이의 가운데.
# 재질은 하나(shaders/model_pbr.gdshader)이고, 부분마다 다른 성질은 꼭짓점에 적는다.
#   COLOR.rgb 색, COLOR.a 도색 구분(1=그대로, 0.5=회사 색 1, 0=회사 색 2)
#   UV  = (거칠기, 금속)      UV2 = (발광 세기 0~1: 0.5 이하는 늘, 0.5 초과는 밤에만, 때 0~1)
# lod 0은 가까이(세부 전부), 1은 중간, 2는 멀리(덩어리만).

var lod: int = 0
var xf := Transform3D.IDENTITY   # 지금부터 더하는 도형에 적용할 위치·회전

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _w := PackedVector2Array()
var _i := PackedInt32Array()

var _col := Color.WHITE
var _uv := Vector2(0.5, 0.0)
var _uv2 := Vector2.ZERO


func _init(level: int = 0) -> void:
	lod = level


# ===== 재질 =====
func paint(color: Color, rough: float = 0.42, metal: float = 0.0, grime: float = 0.25) -> MeshKit:
	_col = Color(color, 1.0)
	_uv = Vector2(rough, metal)
	_uv2 = Vector2(0.0, grime)
	return self


# 회사 색으로 칠하는 면. which 1은 주색, 2는 보조색. shade로 밝기를 조절한다
func livery(which: int = 1, rough: float = 0.34, metal: float = 0.0, grime: float = 0.2, shade: float = 1.0) -> MeshKit:
	paint(Color(shade, shade, shade), rough, metal, grime)
	_col.a = 0.5 if which == 1 else 0.0
	return self


func glow(color: Color, strength: float = 0.4, night_only: bool = false) -> MeshKit:
	paint(color, 0.3, 0.0, 0.0)
	_uv2.x = clampf(strength, 0.02, 1.0) * 0.5 + (0.5 if night_only else 0.0)
	return self


func iron() -> MeshKit: return paint(Color("#26282b"), 0.62, 0.55, 0.55)
func steel() -> MeshKit: return paint(Color("#8d9298"), 0.38, 0.9, 0.35)
func bright_steel() -> MeshKit: return paint(Color("#c9ced3"), 0.2, 1.0, 0.1)
func brass() -> MeshKit: return paint(Color("#c49a45"), 0.24, 1.0, 0.12)
func copper() -> MeshKit: return paint(Color("#a8623c"), 0.3, 1.0, 0.2)
func rubber() -> MeshKit: return paint(Color("#17181a"), 0.88, 0.0, 0.5)
func wood(c: Color = Color("#7b5534")) -> MeshKit: return paint(c, 0.78, 0.0, 0.5)
func glass() -> MeshKit: return paint(Color("#101a22"), 0.06, 0.0, 0.0)
# 밤에 안에서 불이 켜지는 창
func lit_glass() -> MeshKit:
	paint(Color("#1b2a35"), 0.08, 0.0, 0.0)
	_uv2.x = 0.5 + 0.22
	return self


# ===== 위치 =====
func at(pos: Vector3, rot: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> MeshKit:
	xf = Transform3D(Basis.from_euler(rot) * Basis.from_scale(scale), pos)
	return self


func home() -> MeshKit:
	xf = Transform3D.IDENTITY
	return self


# ===== 밑바탕 =====
func _vert(p: Vector3, n: Vector3) -> int:
	_v.append(xf * p)
	_n.append((xf.basis.inverse().transposed() * n).normalized())
	_c.append(_col)
	_u.append(_uv)
	_w.append(_uv2)
	return _v.size() - 1


func tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	var i: int = _vert(a, n)
	_vert(b, n)
	_vert(c, n)
	_i.append_array([i, i + 1, i + 2])


# 바깥에서 볼 때 시계 방향으로 a b c d
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	if n == Vector3.ZERO:
		n = (d - a).cross(c - a).normalized()
	var i: int = _vert(a, n)
	_vert(b, n)
	_vert(c, n)
	_vert(d, n)
	_i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


# 여러 단면(같은 점 수)을 이어 붙인 부드러운 겉면. rings[k][j]는 k번째 단면의 j번째 점.
# closed면 단면이 고리다. crease(라디안)보다 크게 꺾이는 모서리는 각지게 남긴다.
# 닫힌 고리는 겉면이 바깥을 보도록 방향을 스스로 맞춘다(inside면 안쪽을 본다).
func loft(rings: Array, closed: bool = true, cap_a: bool = true, cap_b: bool = true, crease: float = 0.7, inside: bool = false) -> void:
	var m: int = (rings[0] as Array).size()
	if closed and (_outward(rings) < 0.0) != inside:
		# 부른 쪽이 같은 고리를 다음 조각에 또 쓸 수 있으므로 베껴서 뒤집는다(그러지 않으면 이음매가 꼬인다)
		rings = rings.map(func(r: Array) -> Array:
			var turned: Array = r.duplicate()
			turned.reverse()
			return turned)
	var segs: int = m if closed else m - 1
	var fn: Array = []
	for k: int in range(rings.size() - 1):
		var row: Array = []
		for j: int in range(segs):
			var a: Vector3 = rings[k][j]
			var b: Vector3 = rings[k][(j + 1) % m]
			var c: Vector3 = rings[k + 1][(j + 1) % m]
			var d: Vector3 = rings[k + 1][j]
			var nn: Vector3 = (c - a).cross(b - d)
			row.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.ZERO)
		fn.append(row)
	var cosc: float = cos(crease)
	for k: int in range(rings.size() - 1):
		for j: int in range(segs):
			var me: Vector3 = fn[k][j]
			if me == Vector3.ZERO:
				continue
			var ids: Array = []
			for corner: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				var rk: int = k + corner[0]
				var rj: int = j + corner[1]
				var n := Vector3.ZERO
				for dk: int in [rk - 1, rk]:
					for dj: int in [rj - 1, rj]:
						if dk < 0 or dk >= fn.size():
							continue
						var jj: int = dj
						if closed:
							jj = posmod(dj, segs)
						elif dj < 0 or dj >= segs:
							continue
						var o: Vector3 = fn[dk][jj]
						if o.dot(me) > cosc:
							n += o
				ids.append(_vert(rings[rk][rj % m], n.normalized() if n.length_squared() > 1e-9 else me))
			_i.append_array([ids[0], ids[1], ids[2], ids[0], ids[2], ids[3]])
	if closed and not inside:
		var last: int = rings.size() - 1
		if cap_a:
			_cap(rings[0], _middle(rings[0]) - _middle(rings[last]))
		if cap_b:
			_cap(rings[last], _middle(rings[last]) - _middle(rings[0]))


static func _middle(ring: Array) -> Vector3:
	var c := Vector3.ZERO
	for p: Vector3 in ring:
		c += p
	return c / float(ring.size())


# 옆면들이 대체로 바깥을 보면 양수
static func _outward(rings: Array) -> float:
	var m: int = (rings[0] as Array).size()
	var total: float = 0.0
	for k: int in range(rings.size() - 1):
		var mid: Vector3 = (_middle(rings[k]) + _middle(rings[k + 1])) * 0.5
		for j: int in range(m):
			var a: Vector3 = rings[k][j]
			var b: Vector3 = rings[k][(j + 1) % m]
			var c: Vector3 = rings[k + 1][(j + 1) % m]
			var d: Vector3 = rings[k + 1][j]
			total += (c - a).cross(b - d).dot((a + b + c + d) * 0.25 - mid)
	return total


# 고리를 막는 면. away는 바깥 방향
func _cap(ring: Array, away: Vector3) -> void:
	var c: Vector3 = _middle(ring)
	var n := Vector3.ZERO
	for j: int in range(ring.size()):
		n += (ring[j] - c).cross(ring[(j + 1) % ring.size()] - c)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var flip: bool = n.dot(away) > 0.0
	if not flip:
		n = -n
	var i0: int = _vert(c, n)
	for p: Vector3 in ring:
		_vert(p, n)
	for j: int in range(ring.size()):
		var a: int = i0 + 1 + j
		var b: int = i0 + 1 + (j + 1) % ring.size()
		_i.append_array([i0, b, a] if flip else [i0, a, b])


# ===== 도형 =====
# 모서리를 딴 상자. bevel 0이면 그냥 상자
func box(size: Vector3, center: Vector3 = Vector3.ZERO, bevel: float = 0.02) -> MeshKit:
	var h: Vector3 = size * 0.5
	var b: float = 0.0 if lod > 0 else minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.45)
	if b <= 0.0:
		_box_plain(h, center)
		return self
	var rings: Array = []
	for step: Array in [[-h.z, b], [-h.z + b, 0.0], [h.z - b, 0.0], [h.z, b]]:
		var ix: float = h.x - float(step[1])
		var iy: float = h.y - float(step[1])
		var z: float = step[0]
		var ring: Array = []
		for p: Vector2 in [Vector2(-ix + b, -iy), Vector2(-ix, -iy + b), Vector2(-ix, iy - b), Vector2(-ix + b, iy), Vector2(ix - b, iy), Vector2(ix, iy - b), Vector2(ix, -iy + b), Vector2(ix - b, -iy)]:
			ring.append(center + Vector3(p.x, p.y, z))
		rings.append(ring)
	loft(rings, true, true, true, 0.3)
	return self


func _box_plain(h: Vector3, c: Vector3) -> void:
	var p: Array = []
	for z: float in [-h.z, h.z]:
		for q: Vector2 in [Vector2(-h.x, -h.y), Vector2(-h.x, h.y), Vector2(h.x, h.y), Vector2(h.x, -h.y)]:
			p.append(c + Vector3(q.x, q.y, z))
	quad(p[3], p[2], p[1], p[0])
	quad(p[4], p[5], p[6], p[7])
	quad(p[0], p[1], p[5], p[4])
	quad(p[7], p[6], p[2], p[3])
	quad(p[1], p[2], p[6], p[5])
	quad(p[4], p[7], p[3], p[0])


func segs(n: int) -> int:
	return maxi(5, n if lod == 0 else (n * 5 / 9 if lod == 1 else n / 3))


# 축을 따라 도는 회전체. profile은 [축 방향 위치, 반지름] 목록. axis: "x" "y" "z"
func lathe(profile: Array, center: Vector3 = Vector3.ZERO, axis: String = "y", n: int = 24, crease: float = 0.6, caps: bool = true, inside: bool = false) -> MeshKit:
	var s: int = segs(n)
	var rings: Array = []
	for pr: Array in profile:
		var ring: Array = []
		for j: int in range(s):
			var a: float = TAU * float(j) / float(s)
			var q := Vector2(cos(a), sin(a)) * float(pr[1])
			match axis:
				"y": ring.append(center + Vector3(q.x, pr[0], q.y))
				"x": ring.append(center + Vector3(pr[0], q.y, q.x))
				_: ring.append(center + Vector3(q.y, q.x, pr[0]))
		rings.append(ring)
	loft(rings, true, caps and float(profile[0][1]) > 0.001, caps and float(profile[profile.size() - 1][1]) > 0.001, crease, inside)
	return self


func cyl(radius: float, length: float, center: Vector3 = Vector3.ZERO, axis: String = "y", n: int = 20, bevel: float = 0.0) -> MeshKit:
	var h: float = length * 0.5
	if bevel > 0.0 and lod == 0:
		return lathe([[-h, radius - bevel], [-h + bevel, radius], [h - bevel, radius], [h, radius - bevel]], center, axis, n, 0.9)
	return lathe([[-h, radius], [h, radius]], center, axis, n)


func cone(r0: float, r1: float, length: float, center: Vector3 = Vector3.ZERO, axis: String = "y", n: int = 20) -> MeshKit:
	return lathe([[-length * 0.5, r0], [length * 0.5, r1]], center, axis, n)


func ball(radius: float, center: Vector3 = Vector3.ZERO, n: int = 16, squash: Vector3 = Vector3.ONE) -> MeshKit:
	var keep: Transform3D = xf
	xf = xf * Transform3D(Basis.from_scale(squash), center)
	var prof: Array = []
	var k: int = maxi(3, segs(n) / 2)
	for i: int in range(k + 1):
		var a: float = -PI * 0.5 + PI * float(i) / float(k)
		prof.append([sin(a) * radius, maxf(0.0005, cos(a) * radius)])
	lathe(prof, Vector3.ZERO, "y", n, 1.5, false)
	xf = keep
	return self


# XY 단면(반시계 방향, 앞에서 볼 때)을 Z로 밀어낸 형태. 차체에 쓴다.
# ends: [[z, 가로 배율, 세로 배율, 세로 이동], ...] 를 주면 끝을 오므릴 수 있다.
func extrude(profile: Array, z0: float, z1: float, crease: float = 0.5, ends: Array = [], cap_front: bool = true, cap_back: bool = true) -> MeshKit:
	var stations: Array = ends if not ends.is_empty() else [[z0, 1.0, 1.0, 0.0], [z1, 1.0, 1.0, 0.0]]
	var rings: Array = []
	for st: Array in stations:
		var ring: Array = []
		for p: Vector2 in profile:
			ring.append(Vector3(p.x * float(st[1]), p.y * float(st[2]) + float(st[3]), st[0]))
		rings.append(ring)
	loft(rings, true, cap_front, cap_back, crease)
	return self


# 점들을 잇는 관(배관, 손잡이, 전선)
func tube(points: Array, radius: float, n: int = 8) -> MeshKit:
	var s: int = maxi(3, segs(n)) if lod < 2 else 3
	var rings: Array = []
	var up := Vector3.UP
	for i: int in range(points.size()):
		var a: Vector3 = points[maxi(0, i - 1)]
		var b: Vector3 = points[mini(points.size() - 1, i + 1)]
		var d: Vector3 = (b - a).normalized()
		if absf(d.dot(up)) > 0.95:
			up = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
		var side: Vector3 = d.cross(up).normalized()
		var top: Vector3 = side.cross(d).normalized()
		var ring: Array = []
		for j: int in range(s):
			var t: float = TAU * float(j) / float(s)
			ring.append(points[i] + (side * cos(t) + top * sin(t)) * radius)
		rings.append(ring)
	loft(rings, true, true, true, 1.2)
	return self


# 둥근 모서리 사각 단면(위쪽 반지름과 아래쪽 반지름을 따로). extrude에 넣는다. 반시계 방향
static func body_profile(width: float, y0: float, y1: float, r_top: float, r_bottom: float = 0.05, steps: int = 6) -> Array:
	var h: float = width * 0.5
	var out: Array = []
	for c: Array in [[h - r_bottom, y0 + r_bottom, r_bottom, -PI * 0.5], [h - r_top, y1 - r_top, r_top, 0.0], [-h + r_top, y1 - r_top, r_top, PI * 0.5], [-h + r_bottom, y0 + r_bottom, r_bottom, PI]]:
		var n: int = steps if float(c[2]) > 0.12 else 2
		for i: int in range(n + 1):
			var a: float = float(c[3]) + PI * 0.5 * float(i) / float(n)
			out.append(Vector2(float(c[0]) + cos(a) * float(c[2]), float(c[1]) + sin(a) * float(c[2])))
	return out


# 아치 지붕 단면: 옆은 곧고 위는 완만한 활 모양
static func arch_profile(width: float, y0: float, y_side: float, y_top: float, steps: int = 10) -> Array:
	var h: float = width * 0.5
	var out: Array = [Vector2(-h, y0), Vector2(h, y0)]
	for i: int in range(steps + 1):
		var a: float = PI * float(i) / float(steps)
		out.append(Vector2(cos(a) * h, y_side + sin(a) * (y_top - y_side)))
	return out


# ===== 부품 =====
# 옆면(x = side * x0)에 붙는 창. 테두리와 안으로 들어간 유리
func side_window(side: float, x0: float, y: float, z: float, w: float, h: float, frame: Color = Color("#b8bcc0"), lit: bool = true) -> void:
	if lod < 2:
		paint(frame, 0.35, 0.5, 0.15)
		box(Vector3(0.05, h + 0.12, w + 0.12), Vector3(side * x0, y, z), 0.02)
	if lit: lit_glass()
	else: glass()
	box(Vector3(0.05, h, w), Vector3(side * (x0 + 0.012), y, z), 0.0)


# z를 따라 늘어선 리벳 줄. 가까운 모델에만 넣는다
func rivets(side: float, x0: float, y: float, z0: float, z1: float, step: float = 0.18, r: float = 0.016) -> void:
	if lod > 0:
		return
	var z: float = z0
	while z <= z1:
		_dot(Vector3(side * x0, y, z), Vector3(side, 0, 0), r)
		z += step


# 납작한 사각뿔 하나(리벳 머리). 삼각형 4개
func _dot(p: Vector3, n: Vector3, r: float) -> void:
	var a: Vector3 = (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized() * r
	var b: Vector3 = n.cross(a).normalized() * r
	var top: Vector3 = p + n * r * 0.7
	for e: Array in [[a, b], [b, -a], [-a, -b], [-b, a]]:
		tri(top, p + e[1], p + e[0])


func triangles() -> int:
	return _i.size() / 3


func commit() -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _u
	arr[Mesh.ARRAY_TEX_UV2] = _w
	arr[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
