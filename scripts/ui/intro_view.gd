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


func _margins() -> Vector4:
	var scale: Vector2 = get_viewport().get_screen_transform().get_scale() if get_viewport() != null else Vector2.ONE
	var m := Vector4(UiKit.SP_4, UiKit.SP_4, UiKit.SP_4, UiKit.SP_4)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var win: Vector2i = DisplayServer.window_get_size()
		m.x = maxf(m.x, float(safe.position.x) / maxf(0.01, scale.x))
		m.y = maxf(m.y, float(safe.position.y) / maxf(0.01, scale.y))
		m.z = maxf(m.z, float(win.x - safe.end.x) / maxf(0.01, scale.x))
		m.w = maxf(m.w, float(win.y - safe.end.y) / maxf(0.01, scale.y))
	return m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	var s: Vector2 = get_viewport_rect().size
	var m: Vector4 = _margins()
	var avail_w: float = maxf(200.0, s.x - m.x - m.z)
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
	var w: float = minf(avail_w * 0.8, avail_w) if tall else minf(avail_w * 0.42, 620.0)
	logo.size = Vector2(w, w * 0.35)
	logo.position = Vector2(m.x + (avail_w - w) * 0.5 if tall else m.x + avail_w * 0.04, maxf(m.y + float(UiKit.SP_2), s.y * (0.07 if tall else 0.05)))
	add_child(logo)
	logo.z_index = 2
	# 안전 영역(노치·홈 인디케이터) 안에 배치하고 5단계 글자 규격(Display 22B / Title 18B)을 따른다(UX-13, UX-19)
	_word = UiKit.label(tr("UI_TAP_START"), "Title")
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var word_y: float = minf(s.y * 0.9, s.y - m.w - 36.0)
	_word.position = Vector2(m.x, word_y)
	_word.size.x = avail_w
	_word.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(_word)
	_word.z_index = 2
	_say = UiKit.label(tr("UI_INTRO_1"), "Display", true)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.position = Vector2(m.x + float(UiKit.SP_2), minf(s.y * 0.8, word_y - 64.0))
	_say.size.x = maxf(160.0, avail_w - float(UiKit.SP_4))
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
	var still: bool = bool(Options.read("still"))
	# 흔들림 줄이기(still) 설정이면 문구 깜빡임과 배경 확대·흐름을 멈춘다(UX-20)
	_word.modulate.a = 1.0 if still else (0.72 + 0.28 * cos(_t * 3.6))
	var at: float = _t / EACH
	var now: int = int(at) % _shots.size()
	var into: float = 1.0 if still else (smoothstep(0.0, 0.26, fposmod(at, 1.0)) if at >= 1.0 else 1.0)
	for i: int in range(_shots.size()):
		var on: bool = i == now
		var was: bool = i == posmod(now - 1, _shots.size())
		_shots[i].modulate.a = into if on else (1.0 if was and into < 1.0 else 0.0)
		_shots[i].z_index = 1 if on else 0
		if still:
			_shots[i].scale = Vector2.ONE
		elif on or was:
			_shots[i].scale = Vector2.ONE * (1.01 + 0.07 * (fposmod(at, 1.0) + (0.0 if on else 1.0)) * 0.5)
	_say.text = tr("UI_INTRO_%d" % (now + 1))
	if _gone:
		modulate.a = 0.0 if still else (modulate.a - delta * 1.6)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if modulate.a <= 0.0:
			queue_free()
