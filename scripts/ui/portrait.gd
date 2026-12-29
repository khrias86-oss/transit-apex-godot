class_name Portrait
extends Control

# 인물 초상. 그림 파일 없이 몇 가지 모양을 겹쳐 그린다. 사람마다 머리 모양·옷·배경색이 다르다.
var who: String = "yoon"

const LOOK: Dictionary = {
	"yoon": {"hair": "#2b2a33", "skin": "#e8bd98", "cloth": "#2f4d6e", "style": "bun", "extra": "cap"},
	"kang": {"hair": "#1e1c22", "skin": "#e3b58e", "cloth": "#3b4148", "style": "part", "extra": "glasses"},
	"ines": {"hair": "#8a4b2a", "skin": "#edc6a6", "cloth": "#a0602f", "style": "wavy", "extra": "goggles"},
	"maya": {"hair": "#17120f", "skin": "#8a5a3c", "cloth": "#6d4a92", "style": "afro", "extra": "earring"},
	"crane": {"hair": "#b9bcc2", "skin": "#e6c0a2", "cloth": "#5a1f22", "style": "side", "extra": "beard"},
	"volk": {"hair": "#d8c48e", "skin": "#efcbb0", "cloth": "#26304f", "style": "bun", "extra": "earring"},
	"roe": {"hair": "#3a2c22", "skin": "#c99a74", "cloth": "#20242c", "style": "side", "extra": "glasses"},
	"ora": {"hair": "#9af0e4", "skin": "#12343a", "cloth": "#0d2329", "style": "none", "extra": "orb"},
	"letter": {"hair": "#000000", "skin": "#efe2c2", "cloth": "#c9b283", "style": "none", "extra": "letter"}
}


static func make(id: String, side: float) -> Portrait:
	var p := Portrait.new()
	p.who = id
	p.custom_minimum_size = Vector2(side, side)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	return p


# 임원처럼 이야기에 나오지 않는 사람은 번호로 생김새를 정한다. 같은 사람은 늘 같은 얼굴이다
func _look() -> Dictionary:
	if LOOK.has(who):
		return LOOK[who]
	var h: int = absi(hash(who))
	return {"hair": ["#1e1c22", "#3a2c22", "#6b4226", "#b9bcc2", "#8a4b2a", "#17120f", "#c9a45c"][h % 7], "skin": ["#efcbb0", "#e8bd98", "#e3b58e", "#c99a74", "#a06c48", "#7a4d33"][(h / 7) % 6],
		"cloth": ["#2f4d6e", "#3b4148", "#5a1f22", "#26304f", "#2f5a46", "#6d4a92", "#7a5a2a"][(h / 42) % 7], "style": ["bun", "part", "wavy", "afro", "side", "part", "side"][(h / 294) % 7],
		"extra": ["", "glasses", "earring", "", "beard", "glasses"][(h / 2058) % 6], "tone": ["#6cc0ff", "#4cd7a0", "#ffb36c", "#d79bff", "#ff8076", "#f7b955"][(h / 12348) % 6]}


func _oval(c: Vector2, r: Vector2, col: Color, a0: float = 0.0, a1: float = TAU) -> void:
	var pts := PackedVector2Array()
	for i: int in range(33):
		var a: float = lerpf(a0, a1, float(i) / 32.0)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var u: float = size.x / 100.0
	var l: Dictionary = _look()
	var tone := Color(String(l["tone"]) if l.has("tone") else String(Cast.PEOPLE[who]["color"]))
	draw_style_box(UiKit.box(tone.darkened(0.62), int(12.0 * u), 0), Rect2(Vector2.ZERO, size))
	_oval(Vector2(50, 64) * u, Vector2(44, 44) * u, Color(tone, 0.16))
	var skin := Color(l["skin"])
	var hair := Color(l["hair"])
	var cloth := Color(l["cloth"])
	if l["extra"] == "letter":
		draw_colored_polygon(PackedVector2Array([Vector2(18, 30) * u, Vector2(82, 30) * u, Vector2(82, 76) * u, Vector2(18, 76) * u]), skin)
		draw_colored_polygon(PackedVector2Array([Vector2(18, 30) * u, Vector2(50, 56) * u, Vector2(82, 30) * u]), cloth)
		draw_circle(Vector2(50, 56) * u, 7.0 * u, Color("#a33a2c"))
		for i: int in range(3):
			draw_line(Vector2(28, 64 + i * 4) * u, Vector2(46 - i * 4, 64 + i * 4) * u, cloth.darkened(0.2), 1.2 * u)
		return
	if l["extra"] == "orb":
		for i: int in range(5, 0, -1):
			draw_circle(Vector2(50, 50) * u, float(i) * 6.5 * u, Color(tone, 0.10 + 0.08 * float(5 - i)))
		draw_circle(Vector2(50, 50) * u, 9.0 * u, Color.WHITE)
		draw_arc(Vector2(50, 50) * u, 34.0 * u, 0.4, 5.2, 48, tone, 1.6 * u, true)
		return
	# 뒷머리
	match String(l["style"]):
		"wavy":
			_oval(Vector2(50, 47) * u, Vector2(27, 30) * u, hair)
			_oval(Vector2(30, 66) * u, Vector2(9, 16) * u, hair)
			_oval(Vector2(70, 66) * u, Vector2(9, 16) * u, hair)
		"afro": _oval(Vector2(50, 38) * u, Vector2(31, 29) * u, hair)
		"bun": _oval(Vector2(50, 40) * u, Vector2(22, 24) * u, hair)
	# 어깨와 목
	_oval(Vector2(50, 104) * u, Vector2(38, 30) * u, cloth)
	draw_colored_polygon(PackedVector2Array([Vector2(42, 60) * u, Vector2(58, 60) * u, Vector2(60, 80) * u, Vector2(50, 88) * u, Vector2(40, 80) * u]), skin.darkened(0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(38, 77) * u, Vector2(50, 90) * u, Vector2(42, 98) * u, Vector2(30, 82) * u]), cloth.lightened(0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(62, 77) * u, Vector2(50, 90) * u, Vector2(58, 98) * u, Vector2(70, 82) * u]), cloth.lightened(0.18))
	# 얼굴
	_oval(Vector2(50, 46) * u, Vector2(17.5, 21.5) * u, skin)
	_oval(Vector2(55, 48) * u, Vector2(12, 18) * u, skin.lightened(0.06))
	for s: float in [-1.0, 1.0]:
		_oval(Vector2(50 + s * 7.0, 45) * u, Vector2(2.3, 2.7) * u, Color("#1d1a1c"))
		draw_circle(Vector2(50.8 + s * 7.0, 44.2) * u, 0.8 * u, Color.WHITE)
		draw_line(Vector2(50 + s * 4.0, 39.6) * u, Vector2(50 + s * 10.5, 39.2) * u, hair.darkened(0.1), 1.5 * u, true)
	draw_line(Vector2(50, 46) * u, Vector2(48.6, 52) * u, skin.darkened(0.18), 1.1 * u, true)
	draw_arc(Vector2(50, 54.5) * u, 5.0 * u, 0.5, PI - 0.5, 14, skin.darkened(0.42), 1.4 * u, true)
	# 앞머리
	match String(l["style"]):
		"part":
			_oval(Vector2(50, 38) * u, Vector2(19.5, 17) * u, hair, PI, TAU)
			draw_colored_polygon(PackedVector2Array([Vector2(31, 38) * u, Vector2(58, 26) * u, Vector2(40, 42) * u]), hair)
		"side":
			_oval(Vector2(50, 36) * u, Vector2(19, 14) * u, hair, PI, TAU)
			_oval(Vector2(33, 44) * u, Vector2(3.5, 8) * u, hair)
			_oval(Vector2(67, 44) * u, Vector2(3.5, 8) * u, hair)
		"wavy":
			_oval(Vector2(44, 33) * u, Vector2(16, 9) * u, hair)
			_oval(Vector2(62, 34) * u, Vector2(9, 8) * u, hair)
		"afro": _oval(Vector2(50, 30) * u, Vector2(20, 9) * u, hair)
		"bun":
			_oval(Vector2(50, 33) * u, Vector2(18.5, 10) * u, hair)
	match String(l["extra"]):
		"cap":
			_oval(Vector2(50, 27) * u, Vector2(21, 11) * u, Color("#24405e"))
			draw_rect(Rect2(Vector2(29, 26) * u, Vector2(42, 5) * u), Color("#182c42"))
			_oval(Vector2(50, 32) * u, Vector2(20, 3.4) * u, Color("#0f1c2b"))
			draw_circle(Vector2(50, 25) * u, 2.6 * u, UiKit.GOLD)
		"glasses":
			for s: float in [-1.0, 1.0]:
				draw_arc(Vector2(50 + s * 7.2, 45) * u, 5.4 * u, 0, TAU, 28, Color("#20242a"), 1.3 * u, true)
			draw_line(Vector2(48, 45) * u, Vector2(52, 45) * u, Color("#20242a"), 1.3 * u)
		"goggles":
			draw_line(Vector2(31, 32) * u, Vector2(69, 32) * u, Color("#3a2a1c"), 3.0 * u)
			for s: float in [-1.0, 1.0]:
				draw_circle(Vector2(50 + s * 8.0, 31) * u, 6.4 * u, Color("#5b4630"))
				draw_circle(Vector2(50 + s * 8.0, 31) * u, 4.6 * u, Color("#8fd0e4"))
		"earring":
			draw_circle(Vector2(32.5, 54) * u, 2.0 * u, UiKit.GOLD)
			draw_circle(Vector2(67.5, 54) * u, 2.0 * u, UiKit.GOLD)
		"beard":
			_oval(Vector2(50, 60) * u, Vector2(12, 8) * u, hair)
			_oval(Vector2(50, 54.5) * u, Vector2(8, 2.4) * u, hair)
			draw_arc(Vector2(50, 57.5) * u, 3.4 * u, 0.4, PI - 0.4, 10, skin.darkened(0.45), 1.2 * u, true)
