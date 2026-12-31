class_name MedalDot
extends Control

# 메달 하나. 아직 없으면 빈 동그라미.
var tone: Color = Color.WHITE
var won: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(28, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	if not won:
		draw_arc(c, 10.0, 0, TAU, 32, Color(1, 1, 1, 0.32), 1.6, true)
		return
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 2), c + Vector2(-9, 13), c + Vector2(-3, 10), c + Vector2(3, 10), c + Vector2(9, 13), c + Vector2(7, 2)]), tone.darkened(0.45))
	draw_circle(c - Vector2(0, 1.5), 10.0, tone.darkened(0.25))
	draw_circle(c - Vector2(0, 1.5), 8.2, tone)
	draw_arc(c - Vector2(0, 1.5), 5.4, 0, TAU, 24, tone.lightened(0.45), 1.2, true)
