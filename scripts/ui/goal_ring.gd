class_name GoalRing
extends Control

# 목표가 얼마나 찼는지 보여 주는 작은 고리. 신호등처럼 다 차면 가운데가 켜진다.
var part: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(16, 16)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_part(p: float) -> void:
	p = clampf(p, 0.0, 1.0)
	if not is_equal_approx(p, part):
		part = p
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	draw_arc(c, 6.0, 0.0, TAU, 32, Color(1, 1, 1, 0.22), 2.6, true)
	if part > 0.0:
		draw_arc(c, 6.0, -PI * 0.5, -PI * 0.5 + TAU * part, 32, UiKit.GOLD, 2.6, true)
	if part >= 1.0:
		draw_circle(c, 3.0, UiKit.GOLD)
