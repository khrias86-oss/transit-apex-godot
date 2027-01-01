class_name Options
extends RefCounted

# 사람이 고른 화면·소리·조작 설정. 경력 기록에 함께 남아 다음에 켜도 그대로다.
# 게임 규칙에는 손대지 않는다.

const FRESH: Dictionary = {"lang": "", "quality": -1, "size": 0, "safe": false, "saver": false, "buzz": true, "still": false, "day_flow": 2, "mute": false,
	# 지도 이름표. 공장: 0 숨김, 1 이름만, 2 이름과 생산물, 3 필요한 것까지. 도시와 역: 0 숨김, 1 이름만, 2 인구·대기까지
	"music_mode": "jazz", "music_song": "jazz_dawn_platform", "tag_plant": 2, "tag_town": 2, "tag_station": 2}
const SIZES: Array = [1.0, 1.15, 1.3]


static func read(key: String) -> Variant:
	return (Career.d.get("options", {}) as Dictionary).get(key, FRESH[key])


static func write(key: String, value: Variant) -> void:
	(Career.d.get_or_add("options", {}) as Dictionary)[key] = value
	Career.save_file()


# 저장된 값이 깨졌거나 옛 판의 것이어도 쓸 수 있는 값으로 돌려준다
static func quality() -> int:
	var q: int = int(read("quality"))
	return q if q >= 0 and q <= 2 else Quality.default_level()


static func size() -> float:
	return SIZES[clampi(int(read("size")), 0, SIZES.size() - 1)]


static func apply_global() -> void:
	UiKit.set_safe(bool(read("safe")))
	Engine.max_fps = 30 if bool(read("saver")) else 0
	AudioServer.set_bus_mute(0, bool(read("mute")))
	var lang: String = String(read("lang"))
	if lang in ["ko", "en"]:
		TranslationServer.set_locale(lang)
