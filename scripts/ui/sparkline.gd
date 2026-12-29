class_name Sparkline
extends Control

# 작은 꺾은선. 값의 흐름만 보여 준다.
var values: Array = []


func _draw() -> void:
	if values.size() < 2:
		return
	var lo: float = values.min()
	var hi: float = values.max()
	var span: float = maxf(0.0001, hi - lo)
	var pts := PackedVector2Array()
	for i: int in range(values.size()):
		pts.append(Vector2(float(i) / float(values.size() - 1) * size.x, size.y - 3.0 - (float(values[i]) - lo) / span * (size.y - 6.0)))
	var c: Color = UiKit.GOOD if float(values[-1]) >= float(values[0]) else UiKit.BAD
	var area: PackedVector2Array = pts.duplicate()
	area.append(Vector2(size.x, size.y))
	area.append(Vector2(0, size.y))
	draw_colored_polygon(area, Color(c, 0.12))
	draw_polyline(pts, c, 1.6, true)
	draw_circle(pts[-1], 2.6, c)
