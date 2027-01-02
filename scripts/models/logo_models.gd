class_name LogoModels
extends RefCounted

# 회사 로고 12종(모두 지어낸 기하 도형)과 색 팔레트.
# 3D 로고 판(ModelLib 제공)과 회사 창용 2D 벡터 배지를 한 곳에서 관리한다.
# 로고 판 좌표계: 중심 (0, 0, 0), 가로·세로 1.0m, 앞면 +Z(두께 0.06m, 양각 도형 +0.065m).

const CLOSE_DIST: float = 55.0  # 가까이서만 그리는 거리(세계 단위)

const SHAPES: Array = [
	"chevron_rail",
	"compass_diamond",
	"wing_bars",
	"twin_arc",
	"hex_hub",
	"anchor_cross",
	"sun_crest",
	"prism_tri",
	"bolt_ribbon",
	"wheel_spoke",
	"shield_stripe",
	"orbit_ring"
]

const COLORS: Array = [
	Color("#0ea5e9"),  # 스카이 블루
	Color("#ef4444"),  # 시그널 레드
	Color("#16a34a"),  # 에메랄드 그린
	Color("#f59e0b"),  # 앰버 골드
	Color("#8b5cf6"),  # 바이올렛
	Color("#e11d48"),  # 크림슨
	Color("#0891b2"),  # 틸 시안
	Color("#c026d3"),  # 마젠타
	Color("#ea580c"),  # 코퍼 오렌지
	Color("#2563eb"),  # 로열 블루
	Color("#059669"),  # 딥 제이드
	Color("#ca8a04")   # 브라스 옐로
]


static func names() -> Array:
	var out: Array = []
	for s: String in SHAPES:
		out.append("logo_" + s)
	return out


static func model_id(shape_id: String) -> String:
	return "logo_" + (shape_id if SHAPES.has(shape_id) else String(SHAPES[0]))


static func label_key(shape_id: String) -> String:
	var sid: String = shape_id if SHAPES.has(shape_id) else String(SHAPES[0])
	return "UI_LOGO_" + sid.to_upper()


# 회사별 기본 도형: 플레이어는 0번, 경쟁사(ai_1..ai_9 등)는 서로 겹치지 않는 고유 도형을 갖는다
static func default_shape(comp: Dictionary) -> String:
	var cid: String = String(comp.get("id", ""))
	if cid == "player" or bool(comp.get("is_human", false)):
		return String(SHAPES[0])
	if cid.begins_with("ai_"):
		var idx: int = int(cid.substr(3))
		if idx > 0:
			return String(SHAPES[1 + ((idx - 1) % (SHAPES.size() - 1))])
	var h: int = absi(hash(cid if cid != "" else String(comp.get("name", "rival"))))
	return String(SHAPES[1 + (h % (SHAPES.size() - 1))])


static func shape_of(comp: Dictionary) -> String:
	if comp.is_empty():
		return String(SHAPES[0])
	var raw: String = String(comp.get("logo", ""))
	return raw if SHAPES.has(raw) else default_shape(comp)


static func color_of(comp: Dictionary) -> Color:
	if comp.is_empty():
		return COLORS[0]
	var raw: Variant = comp.get("color", COLORS[0])
	if raw is Color:
		return raw
	if raw is String and not (raw as String).is_empty():
		return Color(raw)
	return COLORS[0]


# 회사 로고 도형과 색을 검증해 반영하고 역·차량 화면에 알린다(규칙·경제와 무관한 외형 설정)
static func set_company_brand(eng: TycoonEngine, cid: String, shape_id: String, color: Color) -> bool:
	if eng == null or not SHAPES.has(shape_id):
		return false
	var comp: Dictionary = eng.get_company(cid)
	if comp.is_empty():
		return false
	comp["logo"] = shape_id
	comp["color"] = Color(color.r, color.g, color.b, 1.0)
	eng.structures_changed.emit()
	return true


# ===== 3D 로고 판 (ModelLib 제공) =====
static func build(id: String, lod: int) -> MeshKit:
	var k := MeshKit.new(lod)
	var shape_id: String = id.substr(5) if id.begins_with("logo_") else id
	if not SHAPES.has(shape_id):
		shape_id = String(SHAPES[0])
	# 어두운 금속 테두리 + 밝은 크림 바탕 판(어떤 도색 위에서도 로고가 또렷이 읽힌다)
	k.paint(Color("#1d242e"), 0.36, 0.35, 0.04)
	k.box(Vector3(1.00, 1.00, 0.04), Vector3(0.0, 0.0, 0.01), 0.015)
	if lod >= 2:
		# 원거리 LOD 2: 단순 판 + 중앙 회사 색 표식(24삼각형, LOD 1보다 항상 가볍다)
		k.livery(1, 0.30, 0.08, 0.03, 1.0)
		k.box(Vector3(0.68, 0.68, 0.03), Vector3(0.0, 0.0, 0.035), 0.0)
		return k
	k.paint(Color("#f4f1ea"), 0.32, 0.0, 0.03)
	k.box(Vector3(0.88, 0.88, 0.025), Vector3(0.0, 0.0, 0.028), 0.008)
	# 양각 회사 색 도형(livery 1 → INSTANCE_CUSTOM.rgb 회사 색)
	k.livery(1, 0.30, 0.08, 0.03, 1.0)
	_build_motif_3d(k, shape_id)
	return k


static func _bar3d(k: MeshKit, a: Vector2, b: Vector2, width: float, z: float = 0.048, depth: float = 0.028) -> void:
	var d: Vector2 = b - a
	var length: float = d.length()
	if length < 0.001:
		return
	var mid: Vector2 = (a + b) * 0.5
	var ang: float = atan2(d.y, d.x)
	k.at(Vector3(mid.x, mid.y, z), Vector3(0.0, 0.0, ang))
	k.box(Vector3(length, width, depth), Vector3.ZERO, 0.0)
	k.home()


static func _poly_ring3d(k: MeshKit, pts: Array, width: float, closed: bool = true) -> void:
	var n: int = pts.size()
	var count: int = n if closed else n - 1
	for i: int in range(count):
		_bar3d(k, pts[i], pts[(i + 1) % n], width)


static func _build_motif_3d(k: MeshKit, shape_id: String) -> void:
	match shape_id:
		"chevron_rail":
			for dy: float in [0.10, -0.14]:
				_bar3d(k, Vector2(-0.28, dy - 0.10), Vector2(0.0, dy + 0.14), 0.10)
				_bar3d(k, Vector2(0.0, dy + 0.14), Vector2(0.28, dy - 0.10), 0.10)
		"compass_diamond":
			_poly_ring3d(k, [Vector2(0, 0.34), Vector2(0.32, 0), Vector2(0, -0.34), Vector2(-0.32, 0)], 0.085)
			k.box(Vector3(0.16, 0.16, 0.03), Vector3(0, 0, 0.048), 0.0)
		"wing_bars":
			k.box(Vector3(0.12, 0.66, 0.03), Vector3(0, 0, 0.048), 0.0)
			for i: int in range(3):
				var y: float = 0.22 - float(i) * 0.18
				var span: float = 0.68 - float(i) * 0.14
				k.box(Vector3(span, 0.085, 0.03), Vector3(0, y, 0.048), 0.0)
		"twin_arc":
			k.box(Vector3(0.68, 0.09, 0.03), Vector3(0, -0.22, 0.048), 0.0)
			for r: float in [0.30, 0.16]:
				var arc: Array = []
				for i: int in range(7):
					var a: float = PI * float(i) / 6.0
					arc.append(Vector2(cos(a) * r, -0.14 + sin(a) * r))
				_poly_ring3d(k, arc, 0.075, false)
		"hex_hub":
			var hex: Array = []
			for i: int in range(6):
				var a: float = TAU * float(i) / 6.0 + PI / 6.0
				hex.append(Vector2(cos(a) * 0.31, sin(a) * 0.31))
			_poly_ring3d(k, hex, 0.085)
			k.box(Vector3(0.17, 0.17, 0.03), Vector3(0, 0, 0.048), 0.0)
		"anchor_cross":
			k.box(Vector3(0.10, 0.56, 0.03), Vector3(0, 0.04, 0.048), 0.0)
			k.box(Vector3(0.46, 0.09, 0.03), Vector3(0, 0.18, 0.048), 0.0)
			var bow: Array = []
			for i: int in range(7):
				var a: float = PI + PI * float(i) / 6.0
				bow.append(Vector2(cos(a) * 0.28, -0.02 + sin(a) * 0.28))
			_poly_ring3d(k, bow, 0.085, false)
		"sun_crest":
			var dome: Array = []
			for i: int in range(7):
				var a: float = PI * float(i) / 6.0
				dome.append(Vector2(cos(a) * 0.26, -0.02 + sin(a) * 0.26))
			_poly_ring3d(k, dome, 0.085, false)
			k.box(Vector3(0.32, 0.14, 0.03), Vector3(0, 0.08, 0.048), 0.0)
			k.box(Vector3(0.68, 0.08, 0.03), Vector3(0, -0.10, 0.048), 0.0)
			k.box(Vector3(0.50, 0.08, 0.03), Vector3(0, -0.25, 0.048), 0.0)
		"prism_tri":
			_poly_ring3d(k, [Vector2(0, 0.34), Vector2(0.33, -0.26), Vector2(-0.33, -0.26)], 0.085)
			k.box(Vector3(0.34, 0.08, 0.03), Vector3(0, -0.04, 0.048), 0.0)
		"bolt_ribbon":
			_poly_ring3d(k, [Vector2(-0.28, 0.26), Vector2(0.24, 0.26), Vector2(-0.24, -0.26), Vector2(0.28, -0.26)], 0.10, false)
		"wheel_spoke":
			var rim: Array = []
			for i: int in range(10):
				var a: float = TAU * float(i) / 10.0
				rim.append(Vector2(cos(a) * 0.30, sin(a) * 0.30))
			_poly_ring3d(k, rim, 0.075)
			k.box(Vector3(0.58, 0.07, 0.03), Vector3(0, 0, 0.048), 0.0)
			k.box(Vector3(0.07, 0.58, 0.03), Vector3(0, 0, 0.048), 0.0)
		"shield_stripe":
			_poly_ring3d(k, [Vector2(-0.28, 0.30), Vector2(0.28, 0.30), Vector2(0.28, -0.04), Vector2(0.0, -0.34), Vector2(-0.28, -0.04)], 0.08)
			_bar3d(k, Vector2(-0.22, -0.08), Vector2(0.22, 0.22), 0.10)
		"orbit_ring":
			var ell: Array = []
			for i: int in range(10):
				var a: float = TAU * float(i) / 10.0
				var p := Vector2(cos(a) * 0.34, sin(a) * 0.15).rotated(0.52)
				ell.append(p)
			_poly_ring3d(k, ell, 0.075)
			k.at(Vector3(0, 0, 0.05), Vector3(0, 0, PI * 0.25))
			k.box(Vector3(0.22, 0.22, 0.03), Vector3.ZERO, 0.0)
			k.home()


# ===== 2D UI 벡터 로고 배지 =====
static func make_badge(shape_id: String, color: Color, px: float = 32.0) -> Control:
	var b := LogoBadge.new()
	b.shape_id = shape_id if SHAPES.has(shape_id) else String(SHAPES[0])
	b.brand_color = color
	b.custom_minimum_size = Vector2(px, px)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


class LogoBadge extends Control:
	var shape_id: String = "chevron_rail"
	var brand_color: Color = Color("#0ea5e9")

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		if s <= 2.0:
			return
		var c: Vector2 = size * 0.5
		var r: float = s * 0.48
		# 밝은 바탕 판 + 어두운 테두리(배경색과 무관하게 높은 대비 유지)
		draw_rect(Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color("#f4f1ea"), true)
		draw_rect(Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color("#1d242e"), false, maxf(1.5, s * 0.06))
		var u: float = s * 0.42
		var lw: float = maxf(2.0, s * 0.10)
		var col: Color = brand_color
		match shape_id:
			"chevron_rail":
				for dy: float in [-0.22, 0.24]:
					var pts := PackedVector2Array([
						c + Vector2(-0.62, dy + 0.22) * u,
						c + Vector2(0.0, dy - 0.30) * u,
						c + Vector2(0.62, dy + 0.22) * u
					])
					draw_polyline(pts, col, lw, true)
			"compass_diamond":
				var pts := PackedVector2Array([
					c + Vector2(0, -0.74) * u, c + Vector2(0.70, 0) * u,
					c + Vector2(0, 0.74) * u, c + Vector2(-0.70, 0) * u,
					c + Vector2(0, -0.74) * u
				])
				draw_polyline(pts, col, lw, true)
				draw_rect(Rect2(c - Vector2.ONE * (u * 0.22), Vector2.ONE * (u * 0.44)), col, true)
			"wing_bars":
				draw_line(c + Vector2(0, -0.70) * u, c + Vector2(0, 0.70) * u, col, lw * 1.1, true)
				for i: int in range(3):
					var y: float = (-0.46 + float(i) * 0.38) * u
					var hw: float = (0.72 - float(i) * 0.16) * u
					draw_line(c + Vector2(-hw, y), c + Vector2(hw, y), col, lw * 0.9, true)
			"twin_arc":
				draw_line(c + Vector2(-0.74, 0.48) * u, c + Vector2(0.74, 0.48) * u, col, lw, true)
				draw_arc(c + Vector2(0, 0.32) * u, 0.66 * u, PI, TAU, 16, col, lw * 0.85, true)
				draw_arc(c + Vector2(0, 0.32) * u, 0.36 * u, PI, TAU, 12, col, lw * 0.85, true)
			"hex_hub":
				var pts := PackedVector2Array()
				for i: int in range(7):
					var a: float = TAU * float(i) / 6.0 - PI / 6.0
					pts.append(c + Vector2(cos(a), sin(a)) * (0.68 * u))
				draw_polyline(pts, col, lw * 0.9, true)
				draw_circle(c, 0.22 * u, col)
			"anchor_cross":
				draw_line(c + Vector2(0, -0.66) * u, c + Vector2(0, 0.62) * u, col, lw, true)
				draw_line(c + Vector2(-0.48, -0.34) * u, c + Vector2(0.48, -0.34) * u, col, lw * 0.9, true)
				draw_arc(c + Vector2(0, 0.04) * u, 0.60 * u, 0.0, PI, 14, col, lw * 0.9, true)
			"sun_crest":
				draw_arc(c + Vector2(0, 0.08) * u, 0.56 * u, PI, TAU, 14, col, lw, true)
				draw_circle(c + Vector2(0, -0.10) * u, 0.22 * u, col)
				draw_line(c + Vector2(-0.72, 0.24) * u, c + Vector2(0.72, 0.24) * u, col, lw * 0.85, true)
				draw_line(c + Vector2(-0.52, 0.54) * u, c + Vector2(0.52, 0.54) * u, col, lw * 0.85, true)
			"prism_tri":
				var pts := PackedVector2Array([
					c + Vector2(0, -0.72) * u, c + Vector2(0.72, 0.56) * u,
					c + Vector2(-0.72, 0.56) * u, c + Vector2(0, -0.72) * u
				])
				draw_polyline(pts, col, lw * 0.9, true)
				draw_line(c + Vector2(-0.36, 0.10) * u, c + Vector2(0.36, 0.10) * u, col, lw * 0.85, true)
			"bolt_ribbon":
				var pts := PackedVector2Array([
					c + Vector2(-0.62, -0.56) * u, c + Vector2(0.52, -0.56) * u,
					c + Vector2(-0.52, 0.56) * u, c + Vector2(0.62, 0.56) * u
				])
				draw_polyline(pts, col, lw * 1.05, true)
			"wheel_spoke":
				draw_arc(c, 0.66 * u, 0.0, TAU, 18, col, lw * 0.85, true)
				draw_line(c + Vector2(-0.66, 0) * u, c + Vector2(0.66, 0) * u, col, lw * 0.75, true)
				draw_line(c + Vector2(0, -0.66) * u, c + Vector2(0, 0.66) * u, col, lw * 0.75, true)
			"shield_stripe":
				var pts := PackedVector2Array([
					c + Vector2(-0.60, -0.64) * u, c + Vector2(0.60, -0.64) * u,
					c + Vector2(0.60, 0.08) * u, c + Vector2(0.0, 0.74) * u,
					c + Vector2(-0.60, 0.08) * u, c + Vector2(-0.60, -0.64) * u
				])
				draw_polyline(pts, col, lw * 0.85, true)
				draw_line(c + Vector2(-0.46, 0.16) * u, c + Vector2(0.46, -0.46) * u, col, lw, true)
			"orbit_ring":
				var pts := PackedVector2Array()
				for i: int in range(17):
					var a: float = TAU * float(i) / 16.0
					pts.append(c + Vector2(cos(a) * 0.76, sin(a) * 0.34).rotated(-0.52) * u)
				draw_polyline(pts, col, lw * 0.85, true)
				var dpts := PackedVector2Array([
					c + Vector2(0, -0.32) * u, c + Vector2(0.32, 0) * u,
					c + Vector2(0, 0.32) * u, c + Vector2(-0.32, 0) * u
				])
				draw_colored_polygon(dpts, col)
