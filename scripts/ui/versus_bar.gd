class_name VersusBar
extends Control

# 둘을 견주는 가로 막대. 왼쪽은 상대 회사, 오른쪽은 우리 회사(금색), 가운데 눈금으로 우열을 바로 읽는다.

var _share: float = 0.5
var _them: Color = UiKit.SKY
var _empty: bool = false


static func make(them: float, us: float, tone: Color) -> VersusBar:
	var b := VersusBar.new()
	# 간격·크기 규격(4의 배수)에 맞춰 8pt 높이로 그린다
	b.custom_minimum_size.y = float(UiKit.SP_2)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a: float = maxf(0.0, them)
	var u: float = maxf(0.0, us)
	var sum: float = a + u
	b._empty = sum <= 0.0
	b._share = clampf(a / sum, 0.04, 0.96) if sum > 0.0 else 0.5
	# 상대 색이 우리 금색과 너무 비슷하면 하늘색 쪽으로 밀어 색약·저시력 환경에서도 양쪽을 가른다
	var base: Color = tone.lightened(0.15)
	if absf(base.r - UiKit.GOLD.r) + absf(base.g - UiKit.GOLD.g) + absf(base.b - UiKit.GOLD.b) < 0.45:
		base = UiKit.SKY
	b._them = base
	return b


func _draw() -> void:
	var h: float = size.y
	var w: float = size.x
	if w <= 2.0 or h <= 0.0:
		return
	draw_style_box(UiKit.box(Color(1.0, 1.0, 1.0, 0.10), UiKit.RAD_SM, 0), Rect2(0.0, 0.0, w, h))
	if not _empty:
		var gap: float = 2.0
		var cut: float = clampf(w * _share, gap, w - gap)
		var left_w: float = maxf(0.0, cut - gap * 0.5)
		var right_x: float = cut + gap * 0.5
		var right_w: float = maxf(0.0, w - right_x)
		if left_w > 0.0:
			draw_style_box(UiKit.box(_them, UiKit.RAD_SM, 0), Rect2(0.0, 0.0, left_w, h))
		if right_w > 0.0:
			draw_style_box(UiKit.box(UiKit.GOLD, UiKit.RAD_SM, 0), Rect2(right_x, 0.0, right_w, h))
	# 50% 기준선: 막대가 가운데를 넘었는지만 봐도 앞서는 쪽을 바로 안다
	var mid: float = floorf(w * 0.5)
	draw_rect(Rect2(mid - 0.5, 0.0, 1.0, h), Color(1.0, 1.0, 1.0, 0.45))
