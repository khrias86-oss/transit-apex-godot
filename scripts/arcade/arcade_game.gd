class_name ArcadeGame
extends Control

# 미니게임의 공통 뼈대. 점수와 끝내기만 맡고, 보상(경험)은 Career가 정한다. 본게임의 돈에는 손대지 않는다.
signal over(score: int)

const LIST: Array = [
	{"id": "switch", "level": 1, "icon": "track", "name": {"ko": "선로 잇기", "en": "Lay the Points"}, "text": {"ko": "조각을 돌려 기차가 도착하기 전에 두 역을 잇습니다.", "en": "Rotate the pieces and join two stations before the train arrives."}, "tiers": [3, 7, 12, 18]},
	{"id": "load", "level": 3, "icon": "plant", "name": {"ko": "짐 싣기", "en": "Loading Dock"}, "text": {"ko": "모양이 다른 짐을 화차에 빈틈없이 싣습니다.", "en": "Pack odd-shaped cargo into wagons with no gaps."}, "tiers": [60, 150, 280, 450]},
	{"id": "cross", "level": 5, "icon": "signal", "name": {"ko": "교차 관제", "en": "Diamond Control"}, "text": {"ko": "엇갈리는 네 선로에서 열차를 눌러 세우고 보냅니다. 부딪히면 끝입니다.", "en": "Four crossing lines. Tap trains to hold and release. One crash ends it."}, "tiers": [10, 25, 45, 80]}
]

var score: int = 0
var done: bool = false
var font: Font
var bold: Font


static func make(id: String) -> ArcadeGame:
	match id:
		"load": return ArcadeLoad.new()
		"cross": return ArcadeCross.new()
	return ArcadeSwitch.new()


static func find(id: String) -> Dictionary:
	for g: Dictionary in LIST:
		if g["id"] == id:
			return g
	return {}


func _ready() -> void:
	font = load("res://assets/fonts/TransitSans-Medium.otf")
	bold = load("res://assets/fonts/TransitSans-Bold.otf")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	begin()


func begin() -> void:
	pass


func finish() -> void:
	if not done:
		done = true
		over.emit(score)


func _gui_input(e: InputEvent) -> void:
	if done:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap(e.position)
	elif e is InputEventMouseMotion:
		hover(e.position)


func tap(_at: Vector2) -> void:
	pass


func hover(_at: Vector2) -> void:
	pass


func text(at: Vector2, s: String, size_px: int, col: Color, center: bool = false) -> void:
	var f: Font = bold if size_px > 15 else font
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x if center else 0.0
	draw_string(f, at - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)


# 침목과 레일 두 줄. pts는 매끈한 점열
func rails(pts: PackedVector2Array, gauge: float, bed: Color = Color("#4b4a48"), steel: Color = Color("#d3dae2")) -> void:
	if pts.size() < 2:
		return
	draw_polyline(pts, bed, gauge * 2.6, true)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var run: float = 0.0
	for i: int in range(pts.size()):
		var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x)
		left.append(pts[i] + n * gauge * 0.5)
		right.append(pts[i] - n * gauge * 0.5)
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
			if run >= gauge * 0.75:
				run = 0.0
				draw_line(pts[i] + n * gauge * 0.95, pts[i] - n * gauge * 0.95, Color("#6d5139"), gauge * 0.28)
	draw_polyline(left, steel, maxf(1.5, gauge * 0.13), true)
	draw_polyline(right, steel, maxf(1.5, gauge * 0.13), true)


# 위에서 본 기차 한 량
func car(at: Vector2, dir: Vector2, len: float, wide: float, col: Color, head: bool) -> void:
	draw_set_transform(at, dir.angle())
	draw_style_box(UiKit.box(Color(0, 0, 0, 0.28), int(wide * 0.3), 0), Rect2(-len * 0.5 + 2, -wide * 0.5 + 3, len, wide))
	draw_style_box(UiKit.box(col, int(wide * (0.42 if head else 0.2)), 0), Rect2(-len * 0.5, -wide * 0.5, len, wide))
	draw_rect(Rect2(-len * 0.4, -wide * 0.16, len * 0.72, wide * 0.32), col.lightened(0.22))
	if head:
		draw_rect(Rect2(len * 0.24, -wide * 0.34, len * 0.1, wide * 0.68), Color("#16202c"))
		draw_circle(Vector2(len * 0.45, -wide * 0.24), wide * 0.09, Color("#fff2c4"))
		draw_circle(Vector2(len * 0.45, wide * 0.24), wide * 0.09, Color("#fff2c4"))
	draw_set_transform(Vector2.ZERO)
