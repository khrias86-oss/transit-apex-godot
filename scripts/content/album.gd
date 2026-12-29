class_name Album
extends RefCounted

# 수집첩. 굴려 본 차량, 날라 본 화물, 이어 본 도시, 경영해 본 공장, 밟아 본 땅이 카드가 된다.

const SETS: Array = [
	{"id": "vehicle", "name": {"ko": "차량", "en": "Vehicles"}}, {"id": "cargo", "name": {"ko": "화물", "en": "Cargo"}},
	{"id": "town", "name": {"ko": "도시", "en": "Cities"}}, {"id": "plant", "name": {"ko": "공장", "en": "Plants"}}, {"id": "land", "name": {"ko": "땅", "en": "Lands"}}
]
const CARGO_NEED: int = 100
const LANDS: Dictionary = {
	"balanced": {"ko": "온화한 대륙", "en": "Temperate Continent"}, "archipelago": {"ko": "흩어진 섬", "en": "Archipelago"}, "highland": {"ko": "높은 산맥", "en": "Highlands"},
	"desert": {"ko": "붉은 사막", "en": "Desert"}, "arctic": {"ko": "얼음 해안", "en": "Arctic Coast"}, "delta": {"ko": "큰 강 삼각주", "en": "River Delta"},
	"moon": {"ko": "달", "en": "The Moon"}, "mars": {"ko": "화성", "en": "Mars"}
}


static func all() -> Array:
	var out: Array = []
	for v: Dictionary in GameData.VEHICLES:
		out.append({"id": "vehicle/" + String(v["id"]), "set": "vehicle", "key": v["id"], "name": v["name"], "era": v["era"]})
	for c: String in GameData.CARGOS:
		out.append({"id": "cargo/" + c, "set": "cargo", "key": c, "name": GameData.CARGOS[c]["name"], "era": GameData.CARGOS[c]["era"]})
	for t: String in GameData.GLOBAL_TOWNS:
		out.append({"id": "town/" + t, "set": "town", "key": t, "name": t, "era": 1})
	for t: String in GameData.COLONIES:
		out.append({"id": "town/" + t, "set": "town", "key": t, "name": t, "era": 5})
	for i: String in GameData.INDUSTRIES:
		out.append({"id": "plant/" + i, "set": "plant", "key": i, "name": GameData.INDUSTRIES[i]["name"], "era": GameData.INDUSTRIES[i]["era"]})
	for l: String in LANDS:
		out.append({"id": "land/" + l, "set": "land", "key": l, "name": LANDS[l], "era": 1})
	return out


static func found_in(eng: TycoonEngine) -> Array:
	var got: Dictionary = {}
	for v: Dictionary in eng.state["vehicles"]:
		if v["owner_id"] == "player":
			got["vehicle/" + String(v["spec_id"])] = true
	var by: Dictionary = eng.get_player().get("by_cargo", {})
	for c: String in by:
		if int(by[c]) >= CARGO_NEED:
			got["cargo/" + c] = true
	for t: Dictionary in GoalSystem.connected_towns(eng, "player"):
		got["town/" + String(t["name"])] = true
	for i: Dictionary in Ext.MODULES["mfg"].plants(eng):
		got["plant/" + String(i["kind"])] = true
	if int(eng.get_player()["lifetime_delivered"]) > 0:
		got["land/" + String(eng.state["config"]["preset"])] = true
	return all().filter(func(c: Dictionary) -> bool: return got.has(c["id"]))


static func title(c: Dictionary) -> String:
	return Cast.t(c["name"]) if c["name"] is Dictionary else Names.t(c["name"])
