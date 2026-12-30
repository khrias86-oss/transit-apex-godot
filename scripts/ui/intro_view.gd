class_name IntroView
extends Control

# 앱을 켜면 처음 보이는 그림. 누르면 사라진다. 웹에서는 페이지가 같은 그림을 보여 주므로 쓰지 않는다

const DIR: String = "res://assets/intro/"

const EACH: float = 4.2            # 한 장을 보여 주는 시간(초)

var _word: Label
var _say: Label
var _shots: Array[TextureRect] = []
var _t: float = 0.0
var _gone: bool = false


static func wanted() -> bool:
	return not OS.has_feature("web") and OS.get_cmdline_user_args().is_empty() and not Soak.wanted() and ResourceLoader.exists(DIR + "poster1.jpg")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	var s: Vector2 = get_viewport_rect().size
	var tall: bool = s.y > s.x
	# 1950년에서 달까지 네 장을 차례로 녹여 보여 준다
	for i: int in range(4):
		var art := TextureRect.new()
		art.texture = load(DIR + "poster%d%s.jpg" % [i + 1, "_tall" if tall else ""])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.pivot_offset = s * 0.5
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.modulate.a = 1.0 if i == 0 else 0.0
		add_child(art)
		_shots.append(art)
	var logo := TextureRect.new()
	logo.texture = load(DIR + "logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var w: float = s.x * 0.8 if tall else minf(s.x * 0.42, 620.0)
	logo.size = Vector2(w, w * 0.35)
	logo.position = Vector2((s.x - w) * 0.5 if tall else s.x * 0.04, s.y * (0.07 if tall else 0.05))
	add_child(logo)
	logo.z_index = 2
	_word = UiKit.label(tr("UI_TAP_START"), "Title")
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.position = Vector2(0, s.y * 0.9)
	_word.size.x = s.x
	_word.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(_word)
	_word.z_index = 2
	_say = UiKit.label(tr("UI_INTRO_1"), "Title", true)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.position = Vector2(s.x * 0.06, s.y * 0.8)
	_say.size.x = s.x * 0.88
	_say.add_theme_font_size_override("font_size", 26)
	_say.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(_say)
	_say.z_index = 2
	for c: Control in [logo, _word, _say]:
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
	var at: float = _t / EACH
	var now: int = int(at) % _shots.size()
	var into: float = smoothstep(0.0, 0.26, fposmod(at, 1.0)) if at >= 1.0 else 1.0
	for i: int in range(_shots.size()):
		var on: bool = i == now
		var was: bool = i == posmod(now - 1, _shots.size())
		_shots[i].modulate.a = into if on else (1.0 if was and into < 1.0 else 0.0)
		_shots[i].z_index = 1 if on else 0
		if (on or was) and not bool(Options.read("still")):
			_shots[i].scale = Vector2.ONE * (1.01 + 0.07 * (fposmod(at, 1.0) + (0.0 if on else 1.0)) * 0.5)
	_say.text = tr("UI_INTRO_%d" % (now + 1))
	if _gone:
		modulate.a -= delta * 1.6
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if modulate.a <= 0.0:
			queue_free()
