class_name Lens
extends CanvasLayer

# 렌즈의 테: 화면 가장자리를 아주 조금 어둡게 해 눈길을 가운데로 모은다. 작은 그림 한 장이라 느려지지 않는다


func _ready() -> void:
	layer = -1
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.07, 0.0), Color(0.02, 0.03, 0.07, 0.0), Color(0.02, 0.03, 0.07, 0.34)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 1.0)
	t.width = 128
	t.height = 128
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
