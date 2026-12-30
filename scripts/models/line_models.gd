class_name LineModels
extends RefCounted

# 전차선 기둥과 2000년대 이후 길가 소품. 앞은 -Z(기둥은 선로가 -Z로 뻗는다). 미터.

const POLE := Color("#8f9a98")
const SEP: float = 2.24           # 복선에서 선로 가운데까지의 거리(TrackView.DOUBLE_SEP x 4)


static func names() -> Array:
	return ["catenary_mast", "catenary_portal", "sculpture_a", "delivery_bot_a", "scooter_a", "solar_lamp_a", "crossing_post", "crossing_arm", "crossing_deck"]


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	match id:
		"catenary_mast": _mast(k)
		"catenary_portal": _portal(k)
		"sculpture_a": _sculpture(k)
		"delivery_bot_a": _bot(k)
		"scooter_a": _scooter(k)
		"solar_lamp_a": _solar_lamp(k)
		"crossing_post": _crossing_post(k)
		"crossing_arm": _crossing_arm(k)
		"crossing_deck": _crossing_deck(k)
	return k


# H형 강 기둥과 콘크리트 기초
static func _post(k: MeshKit, x: float, high: float) -> void:
	k.paint(Color("#9b978d"), 0.92, 0.0, 0.5).box(Vector3(0.75, 0.6, 0.75), Vector3(x, 0.05, 0), 0.04 if k.lod == 0 else 0.0)
	k.paint(POLE, 0.5, 0.55, 0.4)
	if k.lod == 2:
		k.box(Vector3(0.24, high, 0.24), Vector3(x, high * 0.5, 0), 0.0)
		return
	k.box(Vector3(0.05, high, 0.24), Vector3(x, high * 0.5, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.24, high, 0.03), Vector3(x, high * 0.5, s * 0.12), 0.0)


# 애자: 주름진 갈색 사기
static func _insulator(k: MeshKit, a: Vector3, b: Vector3) -> void:
	if k.lod == 2:
		return
	k.paint(Color("#6b3d26"), 0.25, 0.0, 0.1)
	if k.lod == 1:
		k.tube([a, b], 0.07, 5)
		return
	k.tube([a, b], 0.035, 6)
	for i: int in range(5):
		k.ball(0.085, a.lerp(b, (float(i) + 0.5) / 5.0), 8, Vector3(1.0, 0.55, 1.0))


# 팔: 비스듬한 관 둘과 끌개. post 기둥 자리, x 전선 자리
static func _arm(k: MeshKit, post: float, x: float) -> void:
	var s: float = signf(x - post)
	var n: int = 6 if k.lod == 0 else 4
	var foot := Vector3(post + s * 0.14, 5.75, 0)
	var head := Vector3(post + s * 0.14, 7.05, 0)
	var top := Vector3(x, 7.15, 0)
	_insulator(k, foot, foot + Vector3(s * 0.45, 0.20, 0))
	_insulator(k, head, head + Vector3(s * 0.45, 0.02, 0))
	k.paint(POLE, 0.4, 0.7, 0.2)
	k.tube([foot + Vector3(s * 0.45, 0.20, 0), top], 0.035, n)
	k.tube([head + Vector3(s * 0.45, 0.02, 0), top], 0.028, n)
	if k.lod < 2:
		k.tube([foot.lerp(top, 0.45) + Vector3(0, 0.05, 0), Vector3(x - s * 0.7, 6.25, 0), Vector3(x, 6.03, 0)], 0.022, n)
		k.iron().box(Vector3(0.06, 0.12, 0.10), Vector3(x, 6.05, 0), 0.0)


static func _mast(k: MeshKit) -> void:
	_post(k, 2.9, 7.9)
	_arm(k, 2.9, 0.0)
	if k.lod == 0:
		k.paint(Color("#e9e6da"), 0.6).box(Vector3(0.02, 0.32, 0.22), Vector3(2.75, 2.1, 0), 0.0)
		k.paint(Color("#d9a21c"), 0.6).box(Vector3(0.02, 0.24, 0.20), Vector3(2.75, 2.5, 0), 0.0)


# 문형 기둥: 복선을 가로지르는 트러스 보에 팔 둘
static func _portal(k: MeshKit) -> void:
	var w: float = SEP + 2.9
	for s: float in [-1.0, 1.0]:
		_post(k, s * w, 8.3)
	k.paint(POLE, 0.5, 0.55, 0.4)
	if k.lod == 2:
		k.box(Vector3(w * 2.0, 0.55, 0.3), Vector3(0, 8.1, 0), 0.0)
	else:
		for y: float in [7.85, 8.35]:
			for z: float in [-0.17, 0.17]:
				k.box(Vector3(w * 2.0, 0.07, 0.07), Vector3(0, y, z), 0.0)
		var n: int = 10
		for i: int in range(n):
			var x0: float = lerpf(-w, w, float(i) / float(n))
			var x1: float = lerpf(-w, w, float(i + 1) / float(n))
			for z: float in [-0.17, 0.17]:
				k.tube([Vector3(x0, 7.85 if i % 2 == 0 else 8.35, z), Vector3(x1, 8.35 if i % 2 == 0 else 7.85, z)], 0.022, 4)
	for s: float in [-1.0, 1.0]:
		var x: float = s * SEP
		_insulator(k, Vector3(x, 7.82, 0), Vector3(x, 7.35, 0))
		k.paint(POLE, 0.4, 0.7, 0.2)
		if k.lod < 2:
			k.tube([Vector3(x, 7.35, 0), Vector3(x, 6.12, 0)], 0.022, 4)
			k.tube([Vector3(s * (w - 0.2), 6.35, 0), Vector3(x + s * 0.7, 6.3, 0), Vector3(x, 6.03, 0)], 0.025, 5)
			k.iron().box(Vector3(0.06, 0.12, 0.10), Vector3(x, 6.05, 0), 0.0)


# 돌받침 위에 놓인 꼬인 강철 고리
static func _sculpture(k: MeshKit) -> void:
	k.paint(Color("#a9a69e"), 0.85, 0.0, 0.3).box(Vector3(1.5, 0.5, 1.5), Vector3(0, 0.25, 0), 0.03 if k.lod == 0 else 0.0)
	k.paint(Color("#b8502f"), 0.32, 0.6, 0.12)
	var pts: Array = []
	var n: int = [28, 14, 8][k.lod]
	for i: int in range(n + 1):
		var a: float = float(i) / float(n) * TAU
		pts.append(Vector3(cos(a) * 0.72, 1.55 + sin(a) * 0.92, sin(a * 2.0) * 0.38))
	k.tube(pts, 0.13, [10, 7, 4][k.lod])
	if k.lod == 0:
		k.bright_steel().ball(0.24, Vector3(0, 1.55, 0), 14)
		k.steel().tube([Vector3(0, 0.5, 0), Vector3(0, 1.40, 0)], 0.025, 6)
		k.brass().box(Vector3(0.4, 0.16, 0.02), Vector3(0, 0.28, -0.76), 0.0)


# 바퀴 여섯 개로 다니는 배달 상자
static func _bot(k: MeshKit) -> void:
	k.paint(Color("#eef1f2"), 0.3, 0.0, 0.1)
	k.box(Vector3(0.56, 0.34, 0.72), Vector3(0, 0.44, 0), 0.07 if k.lod == 0 else 0.0)
	if k.lod == 2:
		return
	k.paint(Color("#22282e"), 0.4).box(Vector3(0.50, 0.05, 0.66), Vector3(0, 0.63, 0), 0.02 if k.lod == 0 else 0.0)
	k.glow(Color("#7fd8ff"), 0.6).box(Vector3(0.34, 0.07, 0.02), Vector3(0, 0.46, -0.365), 0.0)
	for z: float in [-0.25, 0.0, 0.25]:
		for s: float in [-1.0, 1.0]:
			k.rubber().cyl(0.11, 0.07, Vector3(s * 0.27, 0.11, z), "x", 14 if k.lod == 0 else 8)
			if k.lod == 0:
				k.steel().cyl(0.05, 0.075, Vector3(s * 0.27, 0.11, z), "x", 8)
	if k.lod == 0:
		k.steel().tube([Vector3(0.18, 0.6, 0.28), Vector3(0.18, 1.35, 0.28)], 0.008, 4)
		k.paint(Color("#ff7a2a"), 0.7).box(Vector3(0.005, 0.12, 0.18), Vector3(0.18, 1.29, 0.37), 0.0)
		k.glow(Color("#ff5a4a"), 0.5).box(Vector3(0.36, 0.03, 0.02), Vector3(0, 0.5, 0.365), 0.0)


# 나란히 세워 둔 전동 킥보드 셋
static func _scooter(k: MeshKit) -> void:
	for i: int in range(3 if k.lod < 2 else 1):
		k.at(Vector3(-0.5 + 0.5 * float(i), 0, 0), Vector3(0, 0, 0.10))
		var col: Color = [Color("#35b67a"), Color("#e8e8e4"), Color("#35b67a")][i]
		k.paint(Color("#26292c"), 0.6).box(Vector3(0.15, 0.05, 0.62), Vector3(0, 0.14, 0.05), 0.015 if k.lod == 0 else 0.0)
		k.paint(col, 0.35).tube([Vector3(0, 0.14, -0.28), Vector3(0, 0.30, -0.44), Vector3(0, 1.10, -0.32)], 0.027, 6 if k.lod == 0 else 4)
		k.iron().tube([Vector3(-0.24, 1.12, -0.32), Vector3(0.24, 1.12, -0.32)], 0.017, 5 if k.lod == 0 else 4)
		for z: float in [-0.46, 0.44]:
			k.rubber().cyl(0.115, 0.05, Vector3(0, 0.115, z), "x", 16 if k.lod == 0 else 8)
			if k.lod == 0:
				k.steel().cyl(0.055, 0.055, Vector3(0, 0.115, z), "x", 8)
		if k.lod == 0:
			k.rubber().cyl(0.022, 0.10, Vector3(-0.20, 1.12, -0.32), "x", 8)
			k.cyl(0.022, 0.10, Vector3(0.20, 1.12, -0.32), "x", 8)
			k.glow(Color("#fff4d0"), 0.5, true).ball(0.028, Vector3(0, 1.0, -0.37), 8)
			k.steel().tube([Vector3(0.05, 0.12, 0.15), Vector3(0.18, 0.0, 0.18)], 0.010, 4)
	k.home()


# 태양 전지판을 인 가로등
static func _solar_lamp(k: MeshKit) -> void:
	var n: int = [14, 8, 5][k.lod]
	k.paint(Color("#3a4147"), 0.45, 0.5, 0.2)
	k.cone(0.10, 0.06, 5.4, Vector3(0, 2.7, 0), "y", n)
	k.tube([Vector3(0, 5.1, 0), Vector3(0, 5.35, -0.5), Vector3(0, 5.38, -1.3)], 0.045, 6 if k.lod == 0 else 4)
	k.tube([Vector3(0, 5.3, 0), Vector3(0, 5.74, 0.05)], 0.04, 5)
	k.box(Vector3(0.26, 0.07, 0.62), Vector3(0, 5.36, -1.45), 0.02 if k.lod == 0 else 0.0)
	k.glow(Color("#f3f8ff"), 1.0, true).box(Vector3(0.20, 0.02, 0.52), Vector3(0, 5.315, -1.45), 0.0)
	k.at(Vector3(0, 5.75, 0.05), Vector3(0.45, 0, 0))
	k.paint(Color("#c5cbd0"), 0.3, 0.9, 0.1).box(Vector3(1.3, 0.05, 0.8), Vector3.ZERO, 0.0)
	k.paint(Color("#13264a"), 0.12, 0.2, 0.0).box(Vector3(1.22, 0.03, 0.72), Vector3(0, 0.03, 0), 0.0)
	if k.lod == 0:
		k.paint(Color("#8ea2b8"), 0.3, 0.6)
		for i: int in range(5):
			k.box(Vector3(0.012, 0.012, 0.72), Vector3(-0.4 + 0.2 * float(i), 0.045, 0), 0.0)
	k.home()
	if k.lod == 0:
		k.paint(Color("#4a5259"), 0.5, 0.4).cyl(0.17, 0.12, Vector3(0, 0.06, 0), "y", 14)


# 건널목 기둥: X자 표지, 경보등 둘, 차단기 상자. 차가 오는 쪽(-Z)을 본다. 차단봉은 +X로 뻗는다
static func _crossing_post(k: MeshKit) -> void:
	var n: int = [12, 8, 5][k.lod]
	k.paint(Color("#9b978d"), 0.92, 0.0, 0.5).box(Vector3(0.8, 0.24, 0.8), Vector3(0, 0.10, 0), 0.02 if k.lod == 0 else 0.0)
	k.paint(Color("#d9dcda"), 0.5, 0.3, 0.3).cyl(0.055, 3.1, Vector3(0, 1.65, 0), "y", n)
	k.paint(Color("#c8332b"), 0.5, 0.1, 0.3).box(Vector3(0.36, 0.72, 0.30), Vector3(0.0, 0.92, 0.22), 0.03 if k.lod == 0 else 0.0)
	if k.lod == 2:
		return
	for s: float in [-1.0, 1.0]:
		k.at(Vector3(0, 2.85, -0.08), Vector3(0, 0, s * PI * 0.25))
		k.paint(Color("#f2f1ea"), 0.6).box(Vector3(1.25, 0.17, 0.03), Vector3.ZERO, 0.0)
		k.paint(Color("#c8332b"), 0.6)
		for x: float in [-0.42, 0.42]:
			k.box(Vector3(0.24, 0.172, 0.034), Vector3(x, 0, 0), 0.0)
	k.home()
	k.iron().box(Vector3(0.86, 0.09, 0.08), Vector3(0, 2.2, -0.03), 0.0)
	for s: float in [-1.0, 1.0]:
		k.paint(Color("#15171a"), 0.7).cyl(0.17, 0.05, Vector3(s * 0.32, 2.2, -0.09), "z", 16 if k.lod == 0 else 8)
		k.paint(Color("#4a1512"), 0.25).cyl(0.105, 0.04, Vector3(s * 0.32, 2.2, -0.13), "z", 14 if k.lod == 0 else 8)


# 차단봉: 돌리는 축이 원점. 빨강과 흰색
static func _crossing_arm(k: MeshKit) -> void:
	var long: float = 4.0
	var n: int = [8, 6, 4][k.lod]
	for i: int in range(n):
		k.paint(Color("#c8332b") if i % 2 == 0 else Color("#f2f1ea"), 0.55, 0.0, 0.2)
		var x: float = 0.2 + (float(i) + 0.5) * long / float(n)
		k.box(Vector3(long / float(n), 0.11 - 0.005 * float(i), 0.05), Vector3(x, 0, 0), 0.0)
	k.iron().box(Vector3(0.55, 0.26, 0.10), Vector3(-0.28, 0, 0), 0.02 if k.lod == 0 else 0.0)
	if k.lod == 0:
		k.steel().cyl(0.07, 0.16, Vector3.ZERO, "z", 10)


# 선로 사이와 양옆을 메운 고무 판. 길은 X로 뻗고 선로는 Z로 뻗는다. 윗면이 원점
static func _crossing_deck(k: MeshKit) -> void:
	var w: float = 7.4
	k.paint(Color("#34363a"), 0.9, 0.0, 0.5)
	if k.lod == 2:
		k.box(Vector3(2.9, 0.14, w), Vector3(0, -0.09, 0), 0.0)
		return
	k.box(Vector3(1.24, 0.14, w), Vector3(0, -0.09, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.62, 0.14, w), Vector3(s * 1.12, -0.09, 0), 0.0)
		# 아스팔트로 내려가는 비탈
		k.paint(Color("#46484b"), 0.95, 0.0, 0.5)
		var a := Vector3(s * 1.43, -0.02, -w * 0.5)
		var b := Vector3(s * 1.43, -0.02, w * 0.5)
		var c := Vector3(s * 3.4, -0.30, w * 0.5)
		var d := Vector3(s * 3.4, -0.30, -w * 0.5)
		if s > 0.0:
			k.quad(a, b, c, d)
		else:
			k.quad(d, c, b, a)
		k.paint(Color("#34363a"), 0.9, 0.0, 0.5)
	if k.lod == 0:
		k.paint(Color("#e8e6dc"), 0.8, 0.0, 0.4)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.30, 0.02, 3.2), Vector3(s * 5.4, -0.268, s * -1.8), 0.0)
