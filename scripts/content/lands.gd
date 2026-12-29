class_name Lands
extends RefCounted

# 땅의 성격. 새 지도는 여기에 한 줄 더하면 된다.
# water·hill·mtn: 높이가 이 값을 넘거나 밑돌면 그 지형이 된다. rivers: 강 줄기 수. forest: 숲이 되는 문턱(낮을수록 많다)
# look: 땅 색과 하늘. world: earth 또는 space(화물·산업·차량이 달라진다). rule: 그 땅에서만 걸리는 규칙
const LIST: Dictionary = {
	"balanced": {"water": -0.22, "hill": 0.28, "mtn": 0.50, "rivers": 6, "forest": 0.14, "world": "earth", "look": {}, "rule": {}},
	"archipelago": {"water": -0.05, "hill": 0.28, "mtn": 0.50, "rivers": 2, "forest": 0.12, "world": "earth", "look": {"dry": 0.1}, "rule": {}},
	"highland": {"water": -0.34, "hill": 0.14, "mtn": 0.36, "rivers": 6, "forest": 0.08, "world": "earth", "look": {"dry": 0.15, "snow": 6.2}, "rule": {}},
	"desert": {"water": -0.40, "hill": 0.30, "mtn": 0.46, "rivers": 1, "forest": 0.52, "world": "earth",
		"look": {"trees": 0.12, "dry": 1.0, "ground": Vector3(1.75, 1.18, 0.66), "sand": Color("#d2a064"), "rock": Vector3(0.95, 0.58, 0.40), "snow": 99.0, "crops": false}, "rule": {"wear": 1.15}},
	"arctic": {"water": -0.16, "hill": 0.22, "mtn": 0.42, "rivers": 4, "forest": 0.10, "world": "earth",
		"look": {"dry": 0.0, "trees": 0.7, "snow_cover": 1.0, "ground": Vector3(1.0, 1.0, 0.9), "sand": Color("#aab4b8"), "rock": Vector3(0.9, 0.95, 1.02), "snow": 1.1, "crops": false}, "rule": {"build": 1.12, "winter": true}},
	"delta": {"water": -0.20, "hill": 0.46, "mtn": 0.66, "rivers": 14, "forest": 0.16, "world": "earth", "look": {"dry": 0.0, "ground": Vector3(0.92, 1.08, 0.82)}, "rule": {}},
	"moon": {"water": -9.0, "hill": 0.24, "mtn": 0.46, "rivers": 0, "forest": 9.0, "world": "space",
		"look": {"airless": 1.0, "trees": 0.0, "dry": 0.0, "ground": Vector3(1.0, 0.98, 1.08), "sand": Color("#8a8a88"), "rock": Vector3(0.62, 0.62, 0.64), "snow": 99.0, "crops": false, "sky": "moon"}, "rule": {"craters": 90, "gravity": 0.17}},
	"mars": {"water": -9.0, "hill": 0.22, "mtn": 0.44, "rivers": 0, "forest": 9.0, "world": "space",
		"look": {"airless": 0.8, "trees": 0.0, "dry": 1.0, "ground": Vector3(1.55, 0.78, 0.50), "sand": Color("#b0673f"), "rock": Vector3(1.25, 0.66, 0.44), "snow": 99.0, "crops": false, "sky": "mars"}, "rule": {"craters": 40, "gravity": 0.38, "dust": true}}
}


static func of(eng: TycoonEngine) -> Dictionary:
	return LIST.get(eng.state["config"]["preset"], LIST["balanced"])


static func world(eng: TycoonEngine) -> String:
	return of(eng)["world"]


static func rule(eng: TycoonEngine, key: String, fallback: Variant) -> Variant:
	return (of(eng)["rule"] as Dictionary).get(key, fallback)
