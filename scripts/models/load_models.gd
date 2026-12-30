class_name LoadModels
extends RefCounted

# 짐. 화차와 트럭은 빈 채로 만들고, 실은 짐은 이 모형을 짐칸 바닥에 따로 얹는다. 그래서 내리면 짐칸이 빈다.
# 이름: load_<l|m|s>_<화물>. l은 화차(12m), m은 큰 트럭(7m), s는 작은 트럭과 배의 갑판(4.1m). 원점은 짐칸 바닥 가운데, 앞이 -Z.

const SIZES: Dictionary = {"l": [12.0, 2.5], "m": [7.0, 2.16], "s": [4.0, 2.16]}
const CARGO: Array = ["coal", "iron", "stone", "lithium", "grain", "timber", "steel", "goods", "food", "livestock", "cement", "paper", "glass", "plastics", "machinery", "silicon",
	"semiconductors", "pharma", "ecommerce", "batteries", "evs", "containers", "crude_oil", "fuel", "hydrogen", "oxygen", "helium3", "mail", "ice", "regolith", "habitat"]
const HEAPS: Dictionary = {"coal": "#141519", "iron": "#7a3520", "stone": "#77736a", "lithium": "#a9b0ae", "grain": "#b98a2e", "regolith": "#5f5d59"}
const LIQUIDS: Dictionary = {"crude_oil": "#1b1410", "fuel": "#e07b1f", "hydrogen": "#28b9d6", "oxygen": "#9fd4ff", "helium3": "#e8c34a"}


static func names() -> Array:
	var out: Array = []
	for size: String in SIZES:
		for c: String in CARGO:
			out.append("load_%s_%s" % [size, c])
	return out


static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var p: PackedStringArray = id.split("_", true, 2)
	var l: float = SIZES[p[1]][0]
	var w: float = SIZES[p[1]][1]
	var c: String = p[2]
	if HEAPS.has(c):
		_heap(k, l, w, Color(HEAPS[c]), p[1] == "l", c == "grain" or c == "regolith")
	elif LIQUIDS.has(c):
		_level(k, l, Color(LIQUIDS[c]))
	else:
		match c:
			"timber": _timber(k, l, w)
			"steel": _steel(k, l)
			"goods": _crates(k, l, w)
			"food": _food(k, l, w)
			"livestock": _cattle(k, l)
			"cement": _sacks(k, l, w, Color("#928f86"), Color("#3f4a52"), 5)
			"mail": _sacks(k, l, w, Color("#a98f62"), Color("#7a3b2c"), 4)
			"paper": _rolls(k, l, w)
			"glass": _glass(k, l)
			"plastics": _bags(k, l, w)
			"machinery": _machines(k, l)
			"silicon": _cases(k, l, w, Color("#c9d2da"), Color("#3d6fa8"), 0.8)
			"semiconductors": _cases(k, l, w, Color("#23272e"), Color("#d8a93a"), 0.55)
			"pharma": _cases(k, l, w, Color("#f1f4f5"), Color("#1d9a8a"), 0.7)
			"batteries": _cases(k, l, w, Color("#2f8f57"), Color("#f0c52e"), 0.45)
			"ecommerce": _parcels(k, l, w)
			"evs": _cars(k, l, p[1] == "l")
			"containers": _boxes(k, l)
			"ice": _ice(k, l, w)
			"habitat": _habitat(k, l)
	return k


static func _rng(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


# 길이 방향으로 n칸을 나눈 가운데 자리
static func _slots(l: float, pitch: float) -> Array:
	var n: int = maxi(1, int(l / pitch))
	return range(n).map(func(i: int) -> float: return (float(i) - float(n - 1) * 0.5) * l / float(n))


static func _heap(k: MeshKit, l: float, w: float, color: Color, high: bool, fine: bool) -> void:
	var y: float = 1.70 if high else 0.95
	var size := Vector2(w + 0.26 if high else w + 0.1, l + 0.2 if high else l - 0.05)
	if k.lod == 2:
		k.paint(color, 0.9)
		k.extrude([Vector2(-size.x * 0.5, 0.0), Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, y), Vector2(0.0, y + 0.45), Vector2(-size.x * 0.5, y)], -size.y * 0.5, size.y * 0.5, 0.2)
		return
	# 두세 번에 나눠 쏟아 봉우리가 이어진다
	var n: int = 3 if l > 10.0 else (2 if l > 5.0 else 1)
	for i: int in range(n):
		RailModels.coal_heap(k, Vector3(0, y, (float(i) - float(n - 1) * 0.5) * size.y / float(n)), Vector2(size.x, size.y / float(n)), 0.62 if high else 0.52, color, 0.07 if fine else 0.22, 5 + i)
	k.paint(color.darkened(0.2), 0.95)
	k.box(Vector3(size.x - 0.04, y, size.y - 0.04), Vector3(0, y * 0.5, 0), 0.0)


# 탱크차: 짐이 차면 옆의 유량계 창이 그 짐의 색으로 찬다
static func _level(k: MeshKit, l: float, color: Color) -> void:
	k.paint(color, 0.25, 0.1, 0.1)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.36, l * 0.72), Vector3(s * 1.2, 1.12, 0), 0.02)
		if k.lod < 2:
			for z: float in [-l * 0.27, l * 0.27]:
				var keep: Transform3D = k.xf
				k.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(s * 1.23, 1.12, z))
				k.box(Vector3(0.05, 0.5, 0.5), Vector3.ZERO, 0.01)
				k.xf = keep


static func _timber(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(9)
	var parts: int = 2 if l > 10.0 else 1
	var len: float = l / float(parts) - 0.1
	var r: float = 0.2 if k.lod < 2 else 0.4
	var cols: int = int((w - 0.2) / (r * 2.0))
	for p: int in range(parts):
		var z: float = (float(p) - float(parts - 1) * 0.5) * (len + 0.15)
		for row: int in range(5 if k.lod < 2 else 2):
			for i: int in range(cols - row % 2):
				var x: float = (float(i) - float(cols - row % 2 - 1) * 0.5) * r * 2.0
				var rr: float = r * rng.randf_range(0.84, 1.0)
				var at := Vector3(x, 0.12 + r + float(row) * r * 1.74, z + rng.randf_range(-0.12, 0.12))
				k.wood(Color("#5a3d26") * rng.randf_range(0.85, 1.25))
				k.cyl(rr, len, at, "z", 11 if k.lod == 0 else 6)
				if k.lod < 2:
					k.wood(Color("#d2a874") * rng.randf_range(0.92, 1.05))
					for e: float in [-1.0, 1.0]:
						k.cyl(rr * 0.9, 0.02, at + Vector3(0, 0, e * (len * 0.5 + 0.006)), "z", 11 if k.lod == 0 else 6)


# 강판 두루마리와 형강 묶음
static func _steel(k: MeshKit, l: float) -> void:
	var slots: Array = _slots(l, 1.9)
	for i: int in range(slots.size()):
		var z: float = slots[i]
		if l > 10.0 and i >= slots.size() - 2:
			continue
		k.wood(Color("#8a6a45"))
		for d: float in [-0.5, 0.5]:
			k.box(Vector3(1.7, 0.16, 0.16), Vector3(0, 0.09, z + d), 0.02)
		k.paint(Color("#a4aab0"), 0.24, 0.95, 0.15)
		k.lathe([[-0.8, 0.28], [-0.8, 0.74], [0.8, 0.74], [0.8, 0.28], [-0.8, 0.28]], Vector3(0, 0.9, z), "x", k.segs(28), 0.6, false)
		if k.lod == 0:
			k.paint(Color("#2a2c2f"), 0.6, 0.3)
			for x: float in [-0.4, 0.4]:
				k.lathe([[-0.03, 0.742], [-0.03, 0.752], [0.03, 0.752], [0.03, 0.742]], Vector3(x, 0.9, z), "x", 28, 0.6, false)
	if l > 10.0:
		var z: float = l * 0.5 - l / float(slots.size())
		k.paint(Color("#8b4a35"), 0.6, 0.5, 0.4)
		for row: int in range(4):
			for i: int in range(4):
				var at := Vector3(-0.9 + 0.6 * float(i), 0.14 + 0.3 * float(row), z)
				k.box(Vector3(0.05, 0.26, 3.4), at, 0.0)
				for d: float in [-0.12, 0.12]:
					k.box(Vector3(0.42, 0.035, 3.4), at + Vector3(0, d, 0), 0.0)


static func _crates(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(4)
	var tones: Array = [Color("#b98a52"), Color("#a5773f"), Color("#c79a63"), Color("#3f6f8c"), Color("#9b3e2f"), Color("#4d7a50")]
	for z: float in _slots(l, 1.35):
		for s: float in [-1.0, 1.0]:
			var y: float = 0.02
			for lv: int in range(2 if k.lod == 2 else rng.randi_range(2, 3)):
				var h: float = rng.randf_range(0.5, 0.78)
				var c: Color = tones[rng.randi() % tones.size()]
				var size := Vector3(w * 0.46, h, rng.randf_range(1.05, 1.25))
				var at := Vector3(s * w * 0.245, y + h * 0.5, z)
				k.paint(c, 0.8, 0.0, 0.35)
				k.box(size, at, 0.02 if k.lod == 0 else 0.0)
				if k.lod == 0:
					# 나무 상자의 테두리
					k.paint(c.darkened(0.28), 0.8, 0.0, 0.35)
					for d: float in [-1.0, 1.0]:
						k.box(Vector3(size.x + 0.03, 0.09, size.z + 0.03), at + Vector3(0, d * (h * 0.5 - 0.05), 0), 0.0)
						k.box(Vector3(size.x + 0.03, h, 0.09), at + Vector3(0, 0, d * (size.z * 0.5 - 0.05)), 0.0)
				y += h + 0.02


static func _food(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(6)
	var fruit: Array = [Color("#c5281f"), Color("#e8861a"), Color("#5f9e2e"), Color("#e6c62d"), Color("#7b2f6b"), Color("#e9e2cf")]
	for z: float in _slots(l, 0.98 if k.lod < 2 else 1.9):
		for i: int in range(3):
			var x: float = (float(i) - 1.0) * w * 0.325
			var levels: int = rng.randi_range(3, 4)
			k.wood(Color("#c69a5f") * rng.randf_range(0.9, 1.08))
			k.box(Vector3(w * 0.31, 0.34 * float(levels), 0.9 if k.lod < 2 else 1.8), Vector3(x, 0.17 * float(levels), z), 0.0)
			if k.lod == 0:
				k.wood(Color("#8d6838"))
				for q: int in range(1, levels):
					k.box(Vector3(w * 0.314, 0.04, 0.91), Vector3(x, 0.34 * float(q), z), 0.0)
			var c: Color = fruit[rng.randi() % fruit.size()]
			k.paint(c, 0.4, 0.0, 0.05)
			var top: float = 0.34 * float(levels)
			if k.lod > 0:
				k.box(Vector3(w * 0.28, 0.1, 0.8 if k.lod < 2 else 1.7), Vector3(x, top + 0.03, z), 0.0)
				continue
			for a: int in range(3):
				for b: int in range(4):
					k.paint(c * rng.randf_range(0.85, 1.12), 0.4, 0.0, 0.05)
					k.ball(0.125, Vector3(x + (float(a) - 1.0) * 0.22, top + rng.randf_range(0.0, 0.05), z + (float(b) - 1.5) * 0.21), 5)


static func _cattle(k: MeshKit, l: float) -> void:
	var rng: RandomNumberGenerator = _rng(8)
	var hides: Array = [Color("#ece7dd"), Color("#7a4a2a"), Color("#2b2522"), Color("#a56a3c")]
	k.paint(Color("#c9ab62"), 0.95)
	k.box(Vector3(2.0, 0.05, l - 0.3), Vector3(0, 0.03, 0), 0.0)
	for z: float in _slots(l, 2.0):
		for s: float in [-1.0, 1.0]:
			var c: Color = hides[rng.randi() % hides.size()]
			var d: float = -1.0 if rng.randf() < 0.7 else 1.0
			var at := Vector3(s * 0.52, 0.0, z + rng.randf_range(-0.12, 0.12))
			k.paint(c, 0.85, 0.0, 0.2)
			k.ball(0.5, at + Vector3(0, 1.02, 0), 10 if k.lod == 0 else 6, Vector3(0.66, 0.68, 1.5))
			k.ball(0.24, at + Vector3(0, 1.3, d * 0.86), 8 if k.lod == 0 else 5, Vector3(0.7, 0.85, 1.35))
			if k.lod == 2:
				continue
			for lx: float in [-0.2, 0.2]:
				for lz: float in [-0.5, 0.5]:
					k.box(Vector3(0.12, 0.85, 0.13), at + Vector3(lx, 0.42, lz), 0.0)
			if k.lod == 0:
				k.paint(c.darkened(0.35), 0.85)
				for lx: float in [-1.0, 1.0]:
					k.ball(0.09, at + Vector3(lx * 0.23, 1.4, d * 0.72), 5, Vector3(1.6, 0.5, 0.8))
				k.paint(Color("#d9cdb2"), 0.5)
				for lx: float in [-1.0, 1.0]:
					k.tube([at + Vector3(lx * 0.1, 1.45, d * 0.76), at + Vector3(lx * 0.24, 1.6, d * 0.8)], 0.024, 5)
				if c == hides[0]:
					k.paint(Color("#211e1c"), 0.85)
					k.ball(0.3, at + Vector3(0.14, 1.17, -0.2), 7, Vector3(0.72, 0.72, 1.1))
					k.ball(0.26, at + Vector3(-0.15, 1.1, 0.42), 7, Vector3(0.72, 0.75, 1.0))


static func _sacks(k: MeshKit, l: float, w: float, cloth: Color, ink: Color, rows: int) -> void:
	var rng: RandomNumberGenerator = _rng(2)
	for z: float in _slots(l, 1.3):
		for s: float in [-1.0, 1.0]:
			var x: float = s * w * 0.245
			k.wood(Color("#a27f52"))
			k.box(Vector3(w * 0.45, 0.13, 1.12), Vector3(x, 0.08, z), 0.0)
			if k.lod == 2:
				k.paint(cloth, 0.95)
				k.box(Vector3(w * 0.42, 0.22 * float(rows), 1.05), Vector3(x, 0.15 + 0.11 * float(rows), z), 0.0)
				continue
			for r: int in range(rows):
				for i: int in range(2):
					var at := Vector3(x + rng.randf_range(-0.03, 0.03), 0.26 + 0.21 * float(r), z + (float(i) - 0.5) * 0.54)
					k.paint(cloth * rng.randf_range(0.92, 1.06), 0.95, 0.0, 0.25)
					k.box(Vector3(w * 0.42, 0.22, 0.53), at, 0.09)
					if k.lod == 0:
						k.paint(ink, 0.9)
						k.box(Vector3(w * 0.424, 0.05, 0.2), at, 0.0)


static func _rolls(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(3)
	for z: float in _slots(l, 1.08):
		for s: float in [-1.0, 1.0]:
			var h: float = 1.5 + 0.12 * float(rng.randi() % 3)
			var at := Vector3(s * w * 0.245, h * 0.5 + 0.02, z)
			k.paint(Color("#f0ede4") * rng.randf_range(0.95, 1.0), 0.75, 0.0, 0.08)
			k.cyl(0.5, h, at, "y", k.segs(22), 0.02)
			k.paint(Color("#a98a5e"), 0.8)
			k.cyl(0.09, 0.02, at + Vector3(0, h * 0.5 + 0.005, 0), "y", 10)
			if k.lod < 2:
				k.cyl(0.505, 0.12, at + Vector3(0, h * 0.28, 0), "y", k.segs(22))


static func _glass(k: MeshKit, l: float) -> void:
	for z: float in _slots(l, 3.4):
		k.wood(Color("#9a7647"))
		k.box(Vector3(2.0, 0.12, 2.9), Vector3(0, 0.08, z), 0.0)
		for d: float in [-1.35, 0.0, 1.35]:
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.9, 0.12, z + d), Vector3(s * 0.06, 1.95, z + d)], 0.05, 5)
		for s: float in [-1.0, 1.0]:
			for i: int in range(5 if k.lod == 0 else 1):
				var keep: Transform3D = k.xf
				k.xf = Transform3D(Basis(Vector3.BACK, s * 0.43), Vector3(s * (0.55 + 0.055 * float(i)), 1.0, z))
				k.paint(Color("#8fc9bd").lerp(Color("#d4efe9"), 0.2 * float(i)), 0.04, 0.25, 0.0)
				k.box(Vector3(0.025 if k.lod == 0 else 0.2, 1.72, 2.6), Vector3.ZERO, 0.0)
				k.xf = keep


static func _bags(k: MeshKit, l: float, w: float) -> void:
	var tones: Array = [Color("#f2f4f5"), Color("#3f8fc4"), Color("#f2f4f5"), Color("#e2574c"), Color("#6cb757")]
	var n: int = 0
	for z: float in _slots(l, 1.12):
		for s: float in [-1.0, 1.0]:
			var x: float = s * w * 0.245
			k.paint(Color("#c3c7c4"), 0.8, 0.0, 0.15)
			k.box(Vector3(w * 0.44, 1.15, 0.98), Vector3(x, 0.6, z), 0.12 if k.lod < 2 else 0.0)
			k.paint(tones[n % tones.size()], 0.5, 0.0, 0.05)
			n += 1
			if k.lod == 2:
				k.box(Vector3(0.7, 0.1, 0.7), Vector3(x, 1.2, z), 0.0)
				continue
			k.ball(0.45, Vector3(x, 1.12, z), 9 if k.lod == 0 else 6, Vector3(1.0, 0.45, 0.95))
			if k.lod == 0:
				k.paint(Color("#2f6fa0"), 0.8)
				for a: float in [-1.0, 1.0]:
					for b: float in [-1.0, 1.0]:
						k.box(Vector3(0.05, 0.3, 0.02), Vector3(x + a * 0.4, 1.28, z + b * 0.38), 0.0)


static func _machines(k: MeshKit, l: float) -> void:
	var tones: Array = [Color("#3f6b52"), Color("#c98a24"), Color("#35608a")]
	var slots: Array = _slots(l, 3.5)
	for i: int in range(slots.size()):
		var z: float = slots[i]
		k.wood(Color("#b08a5a"))
		k.box(Vector3(1.9, 0.16, 3.1), Vector3(0, 0.1, z), 0.0)
		k.paint(tones[i % 3], 0.4, 0.25, 0.25)
		k.box(Vector3(1.4, 1.0, 1.7), Vector3(0, 0.7, z + 0.55), 0.06)
		k.cyl(0.6, 1.1, Vector3(0, 0.95, z - 0.8), "z", k.segs(22), 0.04)
		if k.lod == 2:
			continue
		k.steel()
		k.cyl(0.14, 0.5, Vector3(0, 0.95, z - 1.5), "z", 12)
		for s: float in [-1.0, 1.0]:
			k.cyl(0.5, 0.14, Vector3(s * 0.8, 0.9, z + 0.6), "x", k.segs(22), 0.02)
			k.cyl(0.12, 0.24, Vector3(s * 0.82, 0.9, z + 0.6), "x", 10)
		k.tube([Vector3(0.3, 1.2, z + 1.1), Vector3(0.3, 1.75, z + 1.1), Vector3(0.3, 1.75, z - 0.3), Vector3(0.3, 1.5, z - 0.5)], 0.07, 8)
		k.paint(Color("#d9dde0"), 0.3, 0.1)
		k.box(Vector3(0.5, 0.36, 0.05), Vector3(-0.3, 0.95, z + 1.42), 0.01)


# 같은 크기의 반듯한 상자: 실리콘, 반도체, 의약, 배터리
static func _cases(k: MeshKit, l: float, w: float, body: Color, mark: Color, h: float) -> void:
	var rows: int = maxi(1, roundi(1.5 / h))
	for z: float in _slots(l, 1.25):
		for s: float in [-1.0, 1.0]:
			var x: float = s * w * 0.245
			for r: int in range(rows):
				var at := Vector3(x, 0.04 + h * (float(r) + 0.5), z)
				k.paint(body, 0.32, 0.25, 0.08)
				k.box(Vector3(w * 0.45, h - 0.05, 1.12), at, 0.03 if k.lod == 0 else 0.0)
				if k.lod < 2:
					k.paint(mark, 0.4, 0.1, 0.05)
					k.box(Vector3(w * 0.456, h * 0.2, 1.13), at + Vector3(0, h * 0.12, 0), 0.0)
			k.paint(mark, 0.4, 0.1, 0.05)
			var top: float = 0.04 + h * float(rows)
			k.box(Vector3(0.6, 0.02, 0.16), Vector3(x, top, z), 0.0)
			k.box(Vector3(0.16, 0.022, 0.6), Vector3(x, top, z), 0.0)


static func _parcels(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(12)
	for z: float in _slots(l, 0.8):
		for i: int in range(3):
			var x: float = (float(i) - 1.0) * w * 0.32
			var y: float = 0.02
			while y < 1.5:
				var h: float = rng.randf_range(0.28, 0.5) if k.lod < 2 else 0.8
				var c: Color = Color("#a87d49") * rng.randf_range(0.86, 1.1)
				if rng.randf() < 0.2:
					c = [Color("#eef0f1"), Color("#3f79b5"), Color("#e8b62c")][rng.randi() % 3]
				var size := Vector3(w * rng.randf_range(0.26, 0.31), h, rng.randf_range(0.6, 0.76))
				k.paint(c, 0.8, 0.0, 0.1)
				k.box(size, Vector3(x, y + h * 0.5, z), 0.0)
				if k.lod == 0:
					k.paint(Color("#e4cf9d"), 0.35)
					k.box(Vector3(0.07, h + 0.008, size.z + 0.008), Vector3(x, y + h * 0.5, z), 0.0)
				y += h + 0.01


static func _cars(k: MeshKit, l: float, wagon: bool) -> void:
	var tones: Array = [Color("#a8352b"), Color("#2c6e8f"), Color("#e4e6e6"), Color("#3d7a4e"), Color("#c98f2b"), Color("#474c55")]
	var n: int = 3 if l > 10.0 else (2 if l > 5.0 else 1)
	for lv: int in range(2):
		for i: int in range(n):
			var z: float = 0.0 if n == 1 else (float(i) - float(n - 1) * 0.5) * (4.5 if n == 3 else 3.45)
			RailCars.small_car(k, Vector3(0, 0.03 + float(lv) * (1.76 if wagon else 1.88), z), tones[(i + lv * 3) % 6])


static func _boxes(k: MeshKit, l: float) -> void:
	if k.lod == 2:
		for z: float in ([-3.2, 3.2] if l > 10.0 else [0.0]):
			k.paint(Color("#a63a2b") if z < 0.0 else (Color("#2d5f8a") if z > 0.0 else (Color("#2f7a63") if l > 5.0 else Color("#b8672a"))), 0.5, 0.2, 0.4)
			k.box(Vector3(2.4, 2.6, minf(6.06, l)), Vector3(0, 1.32, z), 0.0)
		return
	if l > 10.0:
		RailCars.container(k, Vector3(0, 0.02, -3.2), 6.06, Color("#a63a2b"))
		RailCars.container(k, Vector3(0, 0.02, 3.2), 6.06, Color("#2d5f8a"))
	else:
		RailCars.container(k, Vector3(0, 0.02, 0), minf(6.06, l), Color("#2f7a63") if l > 5.0 else Color("#b8672a"))


static func _ice(k: MeshKit, l: float, w: float) -> void:
	var rng: RandomNumberGenerator = _rng(7)
	for z: float in _slots(l, 1.2 if k.lod < 2 else 2.4):
		for s: float in [-1.0, 1.0]:
			for r: int in range(2):
				k.paint(Color("#a9cfe0").lerp(Color("#6fa9c9"), rng.randf()), 0.08, 0.1, 0.0)
				k.box(Vector3(w * 0.44, 0.7, 1.08 if k.lod < 2 else 2.2), Vector3(s * w * 0.24 + rng.randf_range(-0.04, 0.04), 0.38 + 0.72 * float(r), z), 0.05 if k.lod == 0 else 0.0)


static func _habitat(k: MeshKit, l: float) -> void:
	var len: float = minf(9.0, l)
	k.paint(Color("#e9ebec"), 0.42, 0.2, 0.15)
	k.cyl(1.4, len, Vector3(0, 1.5, 0), "z", k.segs(24), 0.2)
	k.livery(1, 0.42, 0.1, 0.2)
	for z: float in [-len * 0.28, len * 0.28]:
		k.cyl(1.43, 0.4, Vector3(0, 1.5, z), "z", k.segs(24))
	k.paint(Color("#e07b1f"), 0.5, 0.2, 0.3)
	for z: float in [-len * 0.36, 0.0, len * 0.36]:
		k.box(Vector3(2.3, 0.45, 0.35), Vector3(0, 0.22, z), 0.0)
	k.lit_glass()
	for s: float in [-1.0, 1.0]:
		k.cyl(0.34, 0.12, Vector3(s * 1.38, 1.75, 0), "x", 12)
