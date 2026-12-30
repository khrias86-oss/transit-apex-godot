class_name VersusBar
extends Control

# 둘을 견주는 가는 막대. 왼쪽이 상대, 오른쪽이 우리

var _share: float = 0.5
var _them: Color = UiKit.SKY


static func make(them: float, us: float, tone: Color) -> VersusBar:
	var b := VersusBar.new()
	b.custom_minimum_size.y = 6
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sum: float = maxf(0.0, them) + maxf(0.0, us)
	b._share = clampf(maxf(0.0, them) / sum, 0.02, 0.98) if sum > 0.0 else 0.5
	b._them = tone.lightened(0.15)
	return b


func _draw() -> void:
	var cut: float = size.x * _share
	draw_rect(Rect2(0, 0, cut - 1.0, size.y), _them)
	draw_rect(Rect2(cut + 1.0, 0, size.x - cut - 1.0, size.y), UiKit.GOLD)
