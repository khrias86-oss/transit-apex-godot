class_name PathCurve
extends RefCounted

# 칸 경로를 부드러운 곡선으로 바꾼다. 선로와 차량이 같은 곡선을 써야 열차가 선로를 벗어나지 않는다.
# 꺾이는 칸은 모서리를 둥글게 깎는다. 칸 번호와 곡선 거리의 대응은 index_s에 들어 있다.

var curve := Curve3D.new()
var index_s := PackedFloat32Array()
var length: float = 0.0


static func build(pts: Array[Vector3]) -> PathCurve:
	var pc := PathCurve.new()
	var n: int = pts.size()
	if n < 2:
		return pc
	var at: Array = []  # 칸마다 [곡선 점 번호, 구간 안 위치]
	at.append([0, 0.0])
	pc.curve.add_point(pts[0], Vector3.ZERO, (pts[1] - pts[0]) * 0.2)
	for i: int in range(1, n - 1):
		var din: Vector3 = pts[i] - pts[i - 1]
		var dout: Vector3 = pts[i + 1] - pts[i]
		if Vector2(din.x, din.z).normalized().dot(Vector2(dout.x, dout.z).normalized()) > 0.99:
			var tang: Vector3 = (pts[i + 1] - pts[i - 1]) * 0.12
			pc.curve.add_point(pts[i], -tang, tang)
			at.append([pc.curve.point_count - 1, 0.0])
			continue
		var a: Vector3 = pts[i] - din * 0.5
		var b: Vector3 = pts[i] + dout * 0.5
		var last: int = pc.curve.point_count - 1
		if pc.curve.get_point_position(last).distance_squared_to(a) < 0.0001:
			pc.curve.set_point_out(last, (pts[i] - a) * 0.56)
		else:
			pc.curve.add_point(a, (a - pts[i]) * 0.2, (pts[i] - a) * 0.56)
		at.append([pc.curve.point_count - 1, 0.5])
		pc.curve.add_point(b, (pts[i] - b) * 0.56, (b - pts[i]) * 0.2)
	var end: Vector3 = pts[n - 1]
	pc.curve.add_point(end, (pts[n - 2] - end) * 0.2, Vector3.ZERO)
	at.append([pc.curve.point_count - 1, 0.0])
	# 곡선 점까지의 거리를 재서 칸 번호에 맞춘다
	const STEPS: int = 8
	var marks: Array = [0.0]
	var acc: float = 0.0
	var prev: Vector3 = pts[0]
	for k: int in range(pc.curve.point_count - 1):
		for s: int in range(1, STEPS + 1):
			var p: Vector3 = pc.curve.sample(k, float(s) / STEPS)
			acc += prev.distance_to(p)
			prev = p
			marks.append(acc)
	pc.length = pc.curve.get_baked_length()
	var fit: float = pc.length / maxf(0.001, acc)
	for e: Array in at:
		pc.index_s.append(float(marks[int(e[0]) * STEPS + roundi(float(e[1]) * STEPS)]) * fit)
	return pc


# 칸 번호(소수 포함) → 곡선 위 거리
func dist_at(f_idx: float) -> float:
	var i: int = clampi(floori(f_idx), 0, index_s.size() - 1)
	return lerpf(index_s[i], index_s[mini(i + 1, index_s.size() - 1)], clampf(f_idx - float(i), 0.0, 1.0))


# 곡선 위 거리 → 칸 번호(소수 포함)
func index_at(dist: float) -> float:
	var i: int = clampi(index_s.bsearch(dist, false) - 1, 0, index_s.size() - 2)
	return float(i) + clampf((dist - index_s[i]) / maxf(0.001, index_s[i + 1] - index_s[i]), 0.0, 1.0)
