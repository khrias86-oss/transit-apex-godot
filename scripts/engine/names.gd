class_name Names
extends RefCounted

# 화면에 보이는 이름. 상태에는 영어 원문을 키로 저장하고 여기서 번역한다.

static func t(key: String) -> String:
	return String(TranslationServer.translate(key))


static func station(st: Dictionary) -> String:
	return t("NAME_STATION_" + String(st["kind"]).to_upper()) % t(String(st.get("base", st["name"])))


static func industry(ind: Dictionary) -> String:
	return t(String(GameData.INDUSTRIES[ind["kind"]]["name"]))


static func cargo(cargo_id: String) -> String:
	return t(String(GameData.CARGOS[cargo_id]["name"]))


static func vehicle_spec(spec_id: String) -> String:
	return t(String(GameData.get_vehicle_spec(spec_id)["name"]))


static func company(comp: Dictionary) -> String:
	return t(String(comp["name"]))
