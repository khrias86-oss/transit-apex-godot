extends GutTest

# N2: 이어 가는 임무의 경쟁사 보충·초기 힘·난이도 상향·번호/이름 비중복·소식·터널 목표 검증

const TEST_SAVE: String = "user://test_n2_rivals.save"


func after_each() -> void:
	for p: String in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _living_rivals(eng: TycoonEngine) -> Array:
	return (eng.state["companies"] as Array).filter(func(c: Dictionary) -> bool:
		return not c["is_human"] and bool(c["active"]) and String(c.get("acquired_by", "")) == "")


func _routes_of(eng: TycoonEngine, cid: String) -> Array:
	return (eng.state["routes"] as Array).filter(func(r: Dictionary) -> bool:
		return r["owner_id"] == cid)


func _stations_of(eng: TycoonEngine, cid: String) -> Array:
	return (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool:
		return s["owner_id"] == cid)


func _player_track_tiles(eng: TycoonEngine) -> Array:
	var out: Array = []
	for t: Dictionary in eng.state["tiles"]:
		if t["rail_owner"] == "player" or t["road_owner"] == "player":
			out.append(Vector2i(int(t["x"]), int(t["y"])))
	return out


func _flat_empty_m01(era: int = 1, cash: int = 2000000) -> TycoonEngine:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m01")).merged({"width": 28, "height": 28, "start_era": era}, true))
	for t: Dictionary in eng.state["tiles"]:
		t.merge({
			"terrain": "grass", "elevation": 1, "town_id": "", "industry_id": "",
			"station_id": "", "rail_owner": "", "rail_level": 0, "road_owner": "",
			"bridge": "", "tunnel": "", "lot": "", "lot_town": ""
		}, true)
	eng.state["towns"] = []
	eng.state["industries"] = []
	eng.state["stations"] = []
	eng.state["routes"] = []
	eng.state["vehicles"] = []
	eng.get_player()["cash"] = cash
	eng.state["mission"]["medal"] = "gold"
	eng.mark_index_dirty()
	return eng


func test_carry_from_zero_rivals_to_m03_m06_m11_and_player_untouched() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}, true))
	assert_eq(_living_rivals(eng).size(), 0, "m01은 경쟁사 0으로 시작한다")

	# 플레이어 노선 1개를 미리 깔아 두고 이어 가기 후에도 그대로인지 확인한다
	var pair: Dictionary = AiSystem.rank_pairs(eng, "player", "rail")[0]
	assert_true(eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": pair["a"], "to": pair["b"]})["ok"])
	var p_routes_before: Array = _routes_of(eng, "player").map(func(r: Dictionary) -> String: return String(r["id"]))
	var p_stations_before: Array = _stations_of(eng, "player").map(func(s: Dictionary) -> String: return String(s["id"]))
	var p_tracks_before: Array = _player_track_tiles(eng)

	# m01 -> m03 (1장, rivals: 1)
	eng.state["mission"]["medal"] = "gold"
	var cash_before_m03: int = int(eng.get_player()["cash"])
	var m03: Dictionary = Campaign.find("m03")
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m03"})["ok"])
	assert_eq(int(eng.get_player()["cash"]), cash_before_m03 + int(float(m03["cash"]) * 0.3), "플레이어 돈은 보너스 외에 건드리지 않는다")
	assert_eq(_routes_of(eng, "player").map(func(r: Dictionary) -> String: return String(r["id"])), p_routes_before)
	assert_eq(_stations_of(eng, "player").map(func(s: Dictionary) -> String: return String(s["id"])), p_stations_before)
	assert_eq(_player_track_tiles(eng), p_tracks_before)

	var rivals_m03: Array = _living_rivals(eng)
	assert_eq(rivals_m03.size(), 1, "m03으로 이어 가면 경쟁사 1곳이 들어온다")
	assert_eq(String(rivals_m03[0]["difficulty"]), "passive")
	assert_gte(_routes_of(eng, String(rivals_m03[0]["id"])).size(), 2, "새 경쟁사는 바로 노선을 연다")
	var enter_news: Array = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return String(n["code"]) == "NEWS_RIVAL_ENTERED")
	assert_eq(enter_news.size(), 1, "새 경쟁사 진입 소식이 1줄 뜬다")

	# 소식 문구가 한국어·영어 모두 번역되는지 확인한다
	var prev_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	var ko_txt: String = Msg.text(String(enter_news[0]["code"]), enter_news[0]["args"])
	assert_ne(ko_txt, "NEWS_RIVAL_ENTERED")
	assert_true(ko_txt.contains("경쟁사"), "한국어 소식 문구 확인: %s" % ko_txt)
	TranslationServer.set_locale("en")
	var en_txt: String = Msg.text(String(enter_news[0]["code"]), enter_news[0]["args"])
	assert_ne(en_txt, "NEWS_RIVAL_ENTERED")
	assert_true(en_txt.to_lower().contains("rival"), "영어 소식 문구 확인: %s" % en_txt)
	TranslationServer.set_locale(prev_locale)

	# m03 -> m06 (2장, rivals: 2)
	eng.state["mission"]["medal"] = "gold"
	var cash_before_m06: int = int(eng.get_player()["cash"])
	var m06: Dictionary = Campaign.find("m06")
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m06"})["ok"])
	assert_eq(int(eng.get_player()["cash"]), cash_before_m06 + int(float(m06["cash"]) * 0.3))
	assert_eq(_routes_of(eng, "player").map(func(r: Dictionary) -> String: return String(r["id"])), p_routes_before)
	assert_eq(_player_track_tiles(eng), p_tracks_before)

	var rivals_m06: Array = _living_rivals(eng)
	assert_eq(rivals_m06.size(), 2, "m06으로 이어 가면 경쟁사 2곳이 된다")
	for r: Dictionary in rivals_m06:
		assert_eq(String(r["difficulty"]), "balanced", "2장에서는 기존·신규 모두 balanced")
	assert_gte(_routes_of(eng, String(rivals_m06[1]["id"])).size(), 2, "m06 신규 경쟁사도 바로 노선을 연다")

	# m06 -> m11 (3장, rivals: 3)
	eng.state["mission"]["medal"] = "gold"
	var cash_before_m11: int = int(eng.get_player()["cash"])
	var m11: Dictionary = Campaign.find("m11")
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m11"})["ok"])
	assert_eq(int(eng.get_player()["cash"]), cash_before_m11 + int(float(m11["cash"]) * 0.3))
	assert_eq(_routes_of(eng, "player").map(func(r: Dictionary) -> String: return String(r["id"])), p_routes_before)
	assert_eq(_player_track_tiles(eng), p_tracks_before)

	var rivals_m11: Array = _living_rivals(eng)
	assert_eq(rivals_m11.size(), 3, "m11으로 이어 가면 경쟁사 3곳이 된다")
	for r: Dictionary in rivals_m11:
		assert_eq(String(r["difficulty"]), "aggressive", "3장에서는 모두 aggressive")
	assert_gte(_routes_of(eng, String(rivals_m11[2]["id"])).size(), 2, "m11 신규 경쟁사도 바로 노선을 연다")


func test_rivals_zero_and_more_than_needed_stay_unchanged() -> void:
	# rivals가 0인 편으로 이어 가면 경쟁사가 생기지 않는다
	var eng := _flat_empty_m01()
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m02"})["ok"])
	assert_eq(_living_rivals(eng).size(), 0)
	var enter_news: Array = (eng.state["news"] as Array).filter(func(n: Dictionary) -> bool: return String(n["code"]) == "NEWS_RIVAL_ENTERED")
	assert_eq(enter_news.size(), 0)

	# 이미 2곳이 있을 때 rivals=1인 편으로 이어 가도 줄어들거나 늘지 않는다
	var eng2 := TycoonEngine.new(Campaign.config_of(Campaign.find("m06")).merged({"width": 28, "height": 28}, true))
	assert_eq(_living_rivals(eng2).size(), 2)
	eng2.state["mission"]["medal"] = "gold"
	assert_true(eng2.dispatch({"type": "NEXT_MISSION", "mission": "m03"})["ok"])
	assert_eq(_living_rivals(eng2).size(), 2)


func test_difficulty_table_and_monotonic_increase() -> void:
	assert_eq(Campaign.config_of(Campaign.find("m01"))["ai_difficulty"], "passive")
	assert_eq(Campaign.config_of(Campaign.find("m05"))["ai_difficulty"], "balanced")
	assert_eq(Campaign.config_of(Campaign.find("m09"))["ai_difficulty"], "aggressive")
	assert_eq(Campaign.config_of(Campaign.find("m13"))["ai_difficulty"], "aggressive")
	assert_eq(Campaign.config_of(Campaign.find("m17"))["ai_difficulty"], "cutthroat")

	# 2장(balanced) -> 1장(passive) 이어 가기: 난이도가 낮아지지 않는다
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m06")).merged({"width": 28, "height": 28}, true))
	for c: Dictionary in _living_rivals(eng):
		assert_eq(String(c["difficulty"]), "balanced")
	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m03"})["ok"])
	for c: Dictionary in _living_rivals(eng):
		assert_eq(String(c["difficulty"]), "balanced", "앞 장으로 이어 가도 난이도가 낮아지지 않는다")

	# 2장(balanced) -> 3장(aggressive) -> 4장(aggressive) -> 5장(cutthroat)
	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m11"})["ok"])
	for c: Dictionary in _living_rivals(eng):
		assert_eq(String(c["difficulty"]), "aggressive")

	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m13"})["ok"])
	for c: Dictionary in _living_rivals(eng):
		assert_eq(String(c["difficulty"]), "aggressive")

	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m17"})["ok"])
	for c: Dictionary in _living_rivals(eng):
		assert_eq(String(c["difficulty"]), "cutthroat")

	assert_eq(Campaign.max_difficulty("cutthroat", "passive"), "cutthroat")
	assert_eq(Campaign.max_difficulty("aggressive", "balanced"), "aggressive")


func test_chapter_worth_ratios_and_no_space_enters_with_cash_only() -> void:
	var cases: Array = [
		["m06", 0.60], # 2장
		["m11", 0.70], # 3장
		["m13", 0.80], # 4장
		["m20", 0.90]  # 5장
	]
	for item: Array in cases:
		var mid: String = String(item[0])
		var ratio: float = float(item[1])
		var mission: Dictionary = Campaign.find(mid)
		# 시대 전환으로 새 공장이 생기지 않도록 해당 시대에 맞춘 빈 지도에서 '지을 곳이 없는 경우'를 검증한다
		var eng := _flat_empty_m01(int(mission["era"]), 5000000)
		assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": mid})["ok"], mid)
		var player_worth: int = eng.get_valuation(eng.get_player())
		var expected_worth: int = int(float(player_worth) * ratio)
		var rivals: Array = _living_rivals(eng)
		assert_gt(rivals.size(), 0, mid)
		for r: Dictionary in rivals:
			assert_eq(_routes_of(eng, String(r["id"])).size(), 0, "%s: 지을 곳이 없으면 노선 없이 돈만 갖고 들어온다" % mid)
			assert_eq(eng.get_valuation(r), expected_worth, "%s: 초기 기업 가치가 플레이어의 %.0f%%와 맞는다" % [mid, ratio * 100.0])


func test_no_id_or_name_collision_with_retired_companies() -> void:
	var eng := _flat_empty_m01(1, 4000000)
	# 1차: m06으로 2곳 진입 (ai_1, ai_2)
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m06"})["ok"])
	assert_eq(_living_rivals(eng).size(), 2)
	# 하나는 파산, 하나는 인수로 퇴장시킨다
	eng.state["companies"][1]["active"] = false
	eng.state["companies"][2]["active"] = false
	eng.state["companies"][2]["acquired_by"] = "player"

	# 2차: m11로 3곳 진입 (ai_3, ai_4, ai_5)
	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m11"})["ok"])
	assert_eq(_living_rivals(eng).size(), 3)

	# 모두 퇴장시키고 3차, 4차 진입까지 반복해 프리셋 초과 상황도 검증한다
	for mid: String in ["m12", "m14", "m16"]:
		for c: Dictionary in _living_rivals(eng):
			c["active"] = false
		eng.state["mission"]["medal"] = "gold"
		assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": mid})["ok"])
		assert_eq(_living_rivals(eng).size(), 3)

	var seen_ids: Dictionary = {}
	var seen_names: Dictionary = {}
	for c: Dictionary in eng.state["companies"]:
		var cid: String = String(c["id"])
		var cname: String = String(c["name"])
		assert_false(seen_ids.has(cid), "회사 ID 중복: %s" % cid)
		assert_false(seen_names.has(cname), "회사 이름 중복: %s" % cname)
		seen_ids[cid] = true
		seen_names[cname] = true


func test_save_and_load_preserves_carried_rivals() -> void:
	var eng := TycoonEngine.new(Campaign.config_of(Campaign.find("m01")).merged({"width": 150, "height": 150}, true))
	eng.state["mission"]["medal"] = "gold"
	assert_true(eng.dispatch({"type": "NEXT_MISSION", "mission": "m06"})["ok"])
	var before_hash: String = eng.state_hash()
	var before_rivals: Array = _living_rivals(eng).map(func(c: Dictionary) -> Array:
		return [c["id"], c["name"], c["difficulty"], c["cash"], _routes_of(eng, String(c["id"])).size()])

	assert_true(eng.save_to_file(TEST_SAVE)["ok"])
	var loaded := TycoonEngine.new()
	assert_true(loaded.load_from_file(TEST_SAVE)["ok"])
	var after_rivals: Array = _living_rivals(loaded).map(func(c: Dictionary) -> Array:
		return [c["id"], c["name"], c["difficulty"], c["cash"], _routes_of(loaded, String(c["id"])).size()])

	assert_eq(after_rivals, before_rivals, "저장했다 불러와도 경쟁사 상태가 같다")
	assert_eq(loaded.state_hash(), before_hash, "전체 상태 해시도 일치한다")


func test_tunnel_goals_lowered_capped_and_replaced_on_flat_map() -> void:
	assert_eq(Campaign.find("m05")["goals"][0], ["tunnels", 3], "m05 터널 목표 6 -> 3")
	assert_eq(Trials.GOALS["tunnels"], [3, 4, 5, 6, 6], "trials.gd 터널 목표 하향")

	# 1) 산이 전혀 없는 지도(뚫을 칸 0)에서 m05로 이어 가면 bridges 과제로 바뀐다
	var flat := _flat_empty_m01()
	assert_eq(Carry.diggable_tunnels(flat), 0)
	assert_true(flat.dispatch({"type": "NEXT_MISSION", "mission": "m05"})["ok"])
	var flat_goals: Array = MissionSystem.current(flat)["goals"]
	assert_false(flat_goals.any(func(g: Array) -> bool: return g[0] == "tunnels"), "산 없는 지도에는 터널 과제가 없어야 한다")
	assert_true(flat_goals.any(func(g: Array) -> bool: return g[0] == "bridges" and int(g[1]) == 3), "다리 과제로 대체된다")

	# 2) 높이 2 이상 칸이 여럿 있어도 물·도시·선로가 차지한 칸을 빼고 남은 곳이 2칸(<3)이면 bridges로 바뀐다
	var almost_flat := _flat_empty_m01()
	almost_flat.tile_at(Vector2i(2, 2))["elevation"] = 2
	almost_flat.tile_at(Vector2i(3, 2))["elevation"] = 2
	# 아래 셋은 뚫을 수 없는 칸으로 제외되어야 한다
	almost_flat.tile_at(Vector2i(4, 2)).merge({"elevation": 2, "terrain": "water"}, true)
	almost_flat.tile_at(Vector2i(5, 2)).merge({"elevation": 2, "town_id": "town_1"}, true)
	almost_flat.tile_at(Vector2i(6, 2)).merge({"elevation": 2, "rail_owner": "player"}, true)
	assert_eq(Carry.diggable_tunnels(almost_flat), 2)
	var almost_goals: Array = Carry.raised(almost_flat, Campaign.find("m05"))
	assert_true(almost_goals.any(func(g: Array) -> bool: return g[0] == "bridges"))
	assert_false(almost_goals.any(func(g: Array) -> bool: return g[0] == "tunnels"))

	# 3) 뚫을 수 있는 칸이 5칸일 때: 40% = 2칸 상한 적용 (이미 판 것 0 -> 목표 2)
	var hilly := _flat_empty_m01()
	for x: int in range(2, 7):
		hilly.tile_at(Vector2i(x, 2))["elevation"] = 2
	assert_eq(Carry.diggable_tunnels(hilly), 5)
	var hilly_goals: Array = Carry.raised(hilly, Campaign.find("m05"))
	assert_true(hilly_goals.any(func(g: Array) -> bool: return g[0] == "tunnels" and int(g[1]) == 2), "5칸의 40%인 2를 넘지 않는다")

	# 4) 이미 판 터널이 10칸 있고 더 팔 곳이 5칸이면 10 + floor(5 * 0.4) = 12를 넘지 않는다
	for x: int in range(2, 12):
		hilly.tile_at(Vector2i(x, 5)).merge({"elevation": 2, "rail_owner": "player", "tunnel": "rail"}, true)
	assert_eq(GoalSystem.measure(hilly, "tunnels"), 10)
	assert_eq(Carry.diggable_tunnels(hilly), 5)
	var capped_goals: Array = Carry.raised(hilly, Campaign.find("m05"))
	assert_true(capped_goals.any(func(g: Array) -> bool: return g[0] == "tunnels" and int(g[1]) == 12), "이미 판 10 + 40%(2) = 12 상한")
