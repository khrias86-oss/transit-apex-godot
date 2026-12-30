class_name IntroView
extends Control

# 앱을 켜면 처음 보이는 그림. 누르면 사라진다. 웹에서는 페이지가 같은 그림을 보여 주므로 쓰지 않는다

const DIR: String = "res://assets/intro/"

var _word: Label
var _t: float = 0.0
var _gone: bool = false


static func wanted() -> bool:
	return not OS.has_feature("web") and OS.get_cmdline_user_args().is_empty() and not Soak.wanted() and ResourceLoader.exists(DIR + "poster.jpg")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	var s: Vector2 = get_viewport_rect().size
	var tall: bool = s.y > s.x
	var art := TextureRect.new()
	art.texture = load(DIR + ("poster_tall.jpg" if tall else "poster.jpg"))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	var logo := TextureRect.new()
	logo.texture = load(DIR + "logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var w: float = s.x * 0.8 if tall else minf(s.x * 0.42, 620.0)
	logo.size = Vector2(w, w * 0.35)
	logo.position = Vector2((s.x - w) * 0.5 if tall else s.x * 0.04, s.y * (0.07 if tall else 0.05))
	add_child(logo)
	_word = UiKit.label(tr("UI_TAP_START"), "Title")
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.position = Vector2(0, s.y * 0.9)
	_word.size.x = s.x
	_word.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(_word)
	for c: Control in [art, logo, _word]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
		_gone = true


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed():
		_gone = true


func _process(delta: float) -> void:
	_t += delta
	_word.modulate.a = 0.72 + 0.28 * cos(_t * 3.6)
	if _gone:
		modulate.a -= delta * 1.6
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if modulate.a <= 0.0:
			queue_free()
