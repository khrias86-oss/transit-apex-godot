class_name Songs
extends RefCounted

# 게임의 노래. 재즈는 tools/audio/make_jazz.py가 CC0 악기 녹음으로 지은 곡이고, 나머지는 make_audio.py가 만든 곡이다.
# [파일, 한국어 이름, 영어 이름, 갈래, 어떤 곡인지(말 열쇠)]
const LIST: Array = [
	["jazz_dawn_platform", "새벽 승강장", "Dawn Platform", "jazz", "SAX_BALLAD"],
	["jazz_last_express", "마지막 급행", "Last Express", "jazz", "FAST_SWING"],
	["jazz_rainy_hall", "비 오는 대합실", "Rainy Waiting Hall", "jazz", "TRUMPET_BALLAD"],
	["jazz_harbor_bossa", "항구의 보사노바", "Harbor Bossa", "jazz", "BOSSA_VIBES"],
	["jazz_railway_blues", "철길 블루스", "Railway Blues", "jazz", "BLUES"],
	["jazz_window_seat", "창가 자리", "Window Seat", "jazz", "WALTZ_VIBES"],
	["jazz_night_freight", "심야 화물", "Night Freight", "jazz", "COOL"],
	["jazz_cup_of_coffee", "커피 한 잔", "A Cup of Coffee", "jazz", "LOFI"],
	["jazz_cloud_lounge", "구름 위 라운지", "Cloud Lounge", "jazz", "BOSSA_SAX"],
	["jazz_moonlit_track", "달빛 선로", "Moonlit Track", "jazz", "WALTZ_PIANO"],
	["music_title", "첫 화면", "Opening", "era", "ERA"],
	["music_era1", "증기의 시대", "Age of Steam", "era", "ERA"],
	["music_era2", "기름과 상자", "Oil and Boxes", "era", "ERA"],
	["music_era3", "빛과 칩", "Light and Chips", "era", "ERA"],
	["music_era4", "새로운 힘", "New Power", "era", "ERA"],
	["music_space", "고요한 바다", "Sea of Tranquility", "era", "ERA"]
]


static func title(id: String) -> String:
	for s: Array in LIST:
		if s[0] == id:
			return s[1] if TranslationServer.get_locale().begins_with("ko") else s[2]
	return ""


static func jazz() -> Array:
	return LIST.filter(func(s: Array) -> bool: return s[3] == "jazz").map(func(s: Array) -> String: return s[0])
