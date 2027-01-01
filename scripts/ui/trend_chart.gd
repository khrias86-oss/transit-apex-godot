class_name TrendChart
extends Control

# 여러 줄을 한 눈금에 그리는 꺾은선. 세로 눈금 값과 처음·끝 달을 적는다.
# lines: [[이름, 색, 값들], ...]. money면 돈으로, 아니면 그대로 적는다
var lines: Array = []
var money: bool = true
var ends: Array = ["", ""]


func _get_minimum_size() -> Vector2:
	return Vector2(0, 152)


func _draw() -> void:
	var lo: float = INF
	var hi: float = -INF
	for l: Array in lines:
		for v: Variant in l[2]:
			lo = minf(lo, float(v))
			hi = maxf(hi, float(v))
	if lo == INF:
		return
	if hi - lo < maxf(1.0, absf(hi) * 0.04):
		hi += maxf(1.0, absf(hi) * 0.05)
		lo -= maxf(1.0, absf(hi) * 0.05)
	var font: Font = get_theme_default_font()
	var fs: int = UiKit.SIZE_BODY
	# 14pt 축 라벨이 겹치거나 잘리지 않도록 왼쪽·위·아래 여백을 4의 배수로 확보한다(UX-10, UX-19, UX-32)
	var left: float = 64.0
	var box := Rect2(left, 12.0, maxf(16.0, size.x - left - 8.0), maxf(16.0, size.y - 36.0))
	for i: int in range(3):
		var y: float = box.position.y + box.size.y * float(i) / 2.0
		draw_line(Vector2(left, y), Vector2(box.end.x, y), Color(UiKit.DIM, 0.22), 1.0)
		var v: float = lerpf(hi, lo, float(i) / 2.0)
		draw_string(font, Vector2(0.0, y + 4.0), InfoPanel._cash(v) if money else String.num_int64(int(v)), HORIZONTAL_ALIGNMENT_RIGHT, left - 8.0, fs, UiKit.DIM)
	draw_string(font, Vector2(left, size.y - 4.0), ends[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.DIM)
	draw_string(font, Vector2(left, size.y - 4.0), ends[1], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x, fs, UiKit.DIM)
	for l: Array in lines:
		var vals: Array = l[2]
		var pts := PackedVector2Array()
		for i: int in range(vals.size()):
			pts.append(Vector2(box.position.x + box.size.x * (float(i) / float(maxi(1, vals.size() - 1))), box.position.y + box.size.y * (1.0 - (float(vals[i]) - lo) / (hi - lo))))
		if pts.size() >= 2:
			draw_polyline(pts, l[1], 2.0, true)
		if pts.size() > 0:
			draw_circle(pts[-1], 3.2, l[1])
