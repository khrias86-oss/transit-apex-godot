class_name Cast
extends RefCounted

# 이야기에 나오는 사람들. 모두 지어낸 인물이다.
const PEOPLE: Dictionary = {
	"yoon": {"name": {"ko": "한서윤", "en": "Han Seo-yun"}, "role": {"ko": "선로 감독", "en": "Track superintendent"}, "color": "#6cc0ff"},
	"kang": {"name": {"ko": "강도현", "en": "Kang Do-hyun"}, "role": {"ko": "재무 이사", "en": "Finance director"}, "color": "#4cd7a0"},
	"ines": {"name": {"ko": "이네스 모로", "en": "Ines Moreau"}, "role": {"ko": "수석 기술자", "en": "Chief engineer"}, "color": "#ffb36c"},
	"maya": {"name": {"ko": "마야 오코예", "en": "Maya Okoye"}, "role": {"ko": "도시 계획가", "en": "City planner"}, "color": "#d79bff"},
	"crane": {"name": {"ko": "빅터 크레인", "en": "Victor Crane"}, "role": {"ko": "콘티넨털 철도 회장", "en": "Chairman, Continental Rail"}, "color": "#ff8076"},
	"volk": {"name": {"ko": "레나 볼크", "en": "Lena Volk"}, "role": {"ko": "스카이브리지 대표", "en": "CEO, SkyBridge Global"}, "color": "#b79bff"},
	"roe": {"name": {"ko": "에이드리언 로", "en": "Adrian Roe"}, "role": {"ko": "메리디안 캐피털 회장", "en": "Chairman, Meridian Capital"}, "color": "#f7b955"},
	"ora": {"name": {"ko": "오라", "en": "ORA"}, "role": {"ko": "관제 인공지능", "en": "Dispatch AI"}, "color": "#9af0e4"},
	"letter": {"name": {"ko": "아버지의 편지", "en": "Father's letter"}, "role": {"ko": "1949년", "en": "1949"}, "color": "#ffc53d"}
}


static func t(d: Variant) -> String:
	if d is Dictionary:
		var lang: String = TranslationServer.get_locale().substr(0, 2)
		return String((d as Dictionary).get(lang, (d as Dictionary).get("en", "")))
	return String(d)
