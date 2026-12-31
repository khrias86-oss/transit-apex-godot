class_name LineMark
extends Control

# 노선도에서 두 역을 잇는 표시. 이동 수단마다 색이 다르다.
const TONES: Dictionary = {"rail": Color("#6cc0ff"), "road": Color("#ffb45e"), "truck": Color("#e59a4a"), "sea": Color("#4fd6c6"), "air": Color("#c3a6ff"), "hyperloop": Color("#ff93b4")}

var tone := Color.WHITE
var broken: bool = false


static func of(mode: String, cut: bool = false, wide: float = 28.0) -> LineMark:
	var m := LineMark.new()
	m.tone = TONES.get(mode, Color.WHITE)
	m.broken = cut
	m.custom_minimum_size = Vector2(wide, 12)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _draw() -> void:
	var y: float = size.y * 0.5
	if broken:
		draw_line(Vector2(5, y), Vector2(size.x * 0.38, y), UiKit.BAD, 3.0)
		draw_line(Vector2(size.x * 0.62, y), Vector2(size.x - 5, y), UiKit.BAD, 3.0)
	else:
		draw_line(Vector2(5, y), Vector2(size.x - 5, y), tone, 3.0)
	for x: float in [5.0, size.x - 5.0]:
		draw_circle(Vector2(x, y), 4.6, UiKit.BAD if broken else tone)
		draw_circle(Vector2(x, y), 2.2, UiKit.INK)
