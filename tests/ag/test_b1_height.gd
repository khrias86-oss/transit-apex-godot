extends GutTest

# B1 높낮이 있는 땅: 0~12단계 지형(relief), 언덕 도시·축대·비탈길·평지 역 자리,
# 1단계 비탈 제한·터널·다리·우회, 3D 높이·접지 검증.


func _relief_world(preset: String = "balanced", seed_val: int = 77, w: int = 150, h: int = 150, era: int = 2) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": seed_val, "preset": preset, "width": w, "height": h, "start_era": era, "ai_count": 0})
	eng.state["config"]["relief"] = true
	eng.rng.seed = seed_val
	WorldGen.generate_world(eng)
	eng.get_player()["cash"] = 90000000
	return eng


func _flat_relief(w: int = 40, h: int = 40, base_elev: int = 2) -> TycoonEngine:
	var eng := TycoonEngine.new({"seed": 11, "preset": "balanced", "width": w, "height": h, "start_era": 3, "ai_count": 0})
	eng.state["config"]["relief"] = true
	eng.state["towns"].clear()
	eng.state["industries"].clear()
	eng.state["stations"].clear()
	eng.state["routes"].clear()
	eng.state["vehicles"].clear()
	for t: Dictionary in eng.state["tiles"]:
		t.merge({
			"terrain": "grass", "elevation": base_elev,
			"rail_owner": "", "rail_level": 0, "road_owner": "",
			"bridge": "", "tunnel": "", "damaged": false,
			"town_id": "", "industry_id": "", "station_id": "",
			"lot": "", "lot_town": ""
		}, true)
	eng.mark_index_dirty()
	eng.get_player()["cash"] = 90000000
	return eng


# 1. 기본 config(relief 없음)는 옛 0~4 높이를 그대로 유지한다
func test_01_default_config_keeps_legacy_elevation() -> void:
	var eng := TycoonEngine.new({"seed": 77, "preset": "highland", "width": 150, "height": 150, "ai_count": 0})
	assert_false(WorldGen.is_relief(eng.state), "relief가 없는 기본 config는 비활성")
	var max_e: int = -1
	var min_e: int = 99
	for t: Dictionary in eng.state["tiles"]:
		var e: int = int(t["elevation"])
		max_e = maxi(max_e, e)
		min_e = mini(min_e, e)
	assert_eq(min_e, 0, "옛 지도의 물 높이는 0")
	assert_lte(max_e, 4, "relief 없는 지도는 옛 0~4 높이를 유지해야 한다")


# 2. relief=true 지도는 0~12단계, 완만한 굴곡, 산줄기, 3단계 초과 절벽을 갖고 결정적이다
func test_02_relief_terrain_undulation_ridges_cliffs_and_determinism() -> void:
	for preset: String in ["balanced", "highland"]:
		var seed_v: int = 77 if preset == "balanced" else 47
		var eng: TycoonEngine = _relief_world(preset, seed_v)
		assert_true(WorldGen.is_relief(eng.state), "%s relief 활성화" % preset)
		var w: int = int(eng.state["width"])
		var h: int = int(eng.state["height"])
		var tiles: Array = eng.state["tiles"]
		var min_e: int = 99
		var max_e: int = -1
		var low_bins: Dictionary = {}
		var mtn_tiles: int = 0
		var cliff_edges: int = 0
		for y: int in range(h):
			for x: int in range(w):
				var t: Dictionary = tiles[y * w + x]
				var e: int = int(t["elevation"])
				min_e = mini(min_e, e)
				max_e = maxi(max_e, e)
				if e >= 1 and e <= 4:
					low_bins[e] = int(low_bins.get(e, 0)) + 1
				if e >= WorldGen.RELIEF_MTN_MIN:
					mtn_tiles += 1
				if x + 1 < w and absi(e - int(tiles[y * w + x + 1]["elevation"])) > 3:
					cliff_edges += 1
				if y + 1 < h and absi(e - int(tiles[(y + 1) * w + x]["elevation"])) > 3:
					cliff_edges += 1
		assert_eq(min_e, 0, "%s: 최소 높이 0(물)" % preset)
		assert_gte(max_e, 10, "%s: 최대 높이 10~12 이상" % preset)
		assert_lte(max_e, 12, "%s: 최대 높이 12 이하" % preset)
		assert_gte(low_bins.size(), 3, "%s: 평지·구릉에 1~4단계 굴곡이 고루 분포해야 한다" % preset)
		assert_gt(mtn_tiles, 50, "%s: 산줄기(9단계 이상)가 있어야 한다" % preset)
		assert_gt(cliff_edges, 20, "%s: 이웃과 3단계 초과 차이 나는 절벽이 있어야 한다" % preset)

	# 결정성: 같은 시드면 같은 높이 배열과 도시 배치
	var a: TycoonEngine = _relief_world("highland", 47)
	var b: TycoonEngine = _relief_world("highland", 47)
	assert_eq(a.state["towns"].size(), b.state["towns"].size(), "같은 시드 도시 수 일치")
	for i: int in range(0, a.state["tiles"].size(), 17):
		assert_eq(int(a.state["tiles"][i]["elevation"]), int(b.state["tiles"][i]["elevation"]), "같은 시드 높이 일치")


# 3. 도시는 칸마다 1단계까지 언덕을 따라 짓고, 도시마다 평지 역 자리가 둘 이상 있다
func test_03_relief_towns_hillside_and_two_flat_station_sites() -> void:
	for preset: String in ["balanced", "highland"]:
		var seed_v: int = 77 if preset == "balanced" else 47
		var eng: TycoonEngine = _relief_world(preset, seed_v)
		var w: int = int(eng.state["width"])
		var h: int = int(eng.state["height"])
		var towns: Array = eng.state["towns"]
		assert_gte(towns.size(), 6, "%s: 도시 6개 이상" % preset)
		var sloped_towns: int = 0
		for town: Dictionary in towns:
			var tid: String = town["id"]
			var members: Dictionary = {}
			var min_te: int = 99
			var max_te: int = -1
			for idx: int in town.get("lots", []) + town.get("roads", []):
				var p := Vector2i(int(idx) % w, int(idx) / w)
				members[p] = int(eng.tile_at(p)["elevation"])
				min_te = mini(min_te, int(members[p]))
				max_te = maxi(max_te, int(members[p]))
			if max_te > min_te:
				sloped_towns += 1
			for p: Vector2i in members:
				for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var q: Vector2i = p + d
					if members.has(q):
						assert_lte(absi(int(members[p]) - int(members[q])), 1, "%s %s: 이웃 도시 칸 단차는 1단계 이하" % [preset, tid])

			# 도시마다 겹치지 않는 평지 역 자리(길이 RELIEF_STATION_LEN) 2곳 이상
			var found_sites: Array = _find_flat_station_sites(eng, town, WorldGen.RELIEF_STATION_LEN)
			assert_gte(found_sites.size(), 2, "%s %s: 평지 역 자리 2곳 이상 필요(현재 %d)" % [preset, tid, found_sites.size()])
		assert_gt(sloped_towns, 0, "%s: 언덕을 따라 지은 도시가 하나 이상 있어야 한다" % preset)


func _find_flat_station_sites(eng: TycoonEngine, town: Dictionary, length: int) -> Array:
	var center := Vector2i(town["x"], town["y"])
	var span: int = ceili(TownSystem.radius_of(town)) + 4
	var used: Dictionary = {}
	var sites: Array = []
	for dy: int in range(-span, span + 1):
		for dx: int in range(-span, span + 1):
			var p: Vector2i = center + Vector2i(dx, dy)
			for axis: String in ["h", "v"]:
				var cells: Array = BuildSystem.footprint(eng, "rail", p, length, axis)
				var overlap: bool = false
				for c: Vector2i in cells:
					if used.has(c):
						overlap = true
						break
				if overlap:
					continue
				if BuildSystem.strip_error(eng, "player", "rail", cells) == "":
					sites.append(cells)
					for c: Vector2i in cells:
						used[c] = true
					if sites.size() >= 2:
						return sites
	return sites


# 4. 역·공항·항구 자리는 평평해야 한다
func test_04_stations_airports_ports_must_be_flat() -> void:
	var eng: TycoonEngine = _flat_relief(40, 40, 2)
	# 비탈 위 기차역 거부
	eng.tile_at(Vector2i(11, 20))["elevation"] = 3
	var sloped_rail: Array = BuildSystem.strip(Vector2i(10, 20), 4, "h")
	assert_ne(BuildSystem.strip_error(eng, "player", "rail", sloped_rail), "", "비탈 위 기차역은 거부되어야 한다")
	# 평지 기차역 허용
	var flat_rail: Array = BuildSystem.strip(Vector2i(10, 15), 4, "h")
	assert_eq(BuildSystem.strip_error(eng, "player", "rail", flat_rail), "", "평지 기차역은 허용되어야 한다")

	# 1칸이라도 높이 다른 공항 자리 거부
	eng.tile_at(Vector2i(22, 22))["elevation"] = 3
	var sloped_air: Array = BuildSystem.footprint(eng, "airport", Vector2i(20, 20), 1, "h")
	# 작은 지도(40x40)라도 4이웃 평지 검사가 작동하도록 150x150 또는 1칸 인접 언덕으로 검증
	var big: TycoonEngine = _flat_relief(80, 80, 2)
	big.tile_at(Vector2i(31, 30))["elevation"] = 3
	var big_air_bad: Array = BuildSystem.footprint(big, "airport", Vector2i(30, 30), 1, "h")
	assert_ne(BuildSystem.strip_error(big, "player", "airport", big_air_bad), "", "비탈이 섞인 공항 자리는 거부되어야 한다")
	var big_air_ok: Array = BuildSystem.footprint(big, "airport", Vector2i(50, 50), 1, "h")
	assert_eq(BuildSystem.strip_error(big, "player", "airport", big_air_ok), "", "평지 공항 자리는 허용되어야 한다")

	# 절벽 해안(높이 3) 항구 거부 vs 평탄 해안(높이 1) 항구 허용
	for y: int in range(10, 20):
		eng.tile_at(Vector2i(4, y)).merge({"terrain": "water", "elevation": 0}, true)
	eng.tile_at(Vector2i(5, 12)).merge({"terrain": "coast", "elevation": 3}, true)
	assert_ne(BuildSystem.station_error(eng, "player", "port", Vector2i(5, 12)), "", "높은 해안 절벽 위 항구는 거부되어야 한다")
	eng.tile_at(Vector2i(5, 15)).merge({"terrain": "coast", "elevation": 1}, true)
	eng.tile_at(Vector2i(6, 15)).merge({"terrain": "grass", "elevation": 1}, true)
	assert_eq(BuildSystem.station_error(eng, "player", "port", Vector2i(5, 15)), "", "낮고 평평한 해안 항구는 허용되어야 한다")
	assert_true(sloped_air.size() >= 1)


# 5. 길은 한 칸 1단계까지 오르고, 더 가파르면 터널·다리 또는 돌아가기
func test_05_pathfinder_slope_limit_tunnel_bridge_and_detour() -> void:
	# (a) 1단계씩 완만히 오르는 언덕: 지상 선로 성공, 터널·다리 0
	var eng: TycoonEngine = _flat_relief(40, 40, 2)
	eng.tile_at(Vector2i(10, 20))["elevation"] = 3
	eng.tile_at(Vector2i(11, 20))["elevation"] = 4
	eng.tile_at(Vector2i(12, 20))["elevation"] = 3
	var q_gentle: Dictionary = BuildSystem.quote_path(eng, "player", "rail", [Vector2i(8, 20), Vector2i(14, 20)], "manual", false)
	assert_true(bool(q_gentle["valid"]), "1단계씩 오르는 비탈은 지상 선로가 가능하다")
	assert_eq((q_gentle["tunnels"] as Array).size(), 0, "1단계 비탈은 터널 없이 오른다")
	assert_eq((q_gentle["bridges"] as Array).size(), 0, "1단계 비탈은 다리 없이 오른다")
	assert_lte(int(q_gentle["max_grade"]), 1, "지상 비탈 최대 단차 1단계")

	# (b) 4단계 절벽 산줄기(우회 차단): 터널로 관통
	var eng_t: TycoonEngine = _flat_relief(40, 40, 2)
	for x: int in range(10, 14):
		eng_t.tile_at(Vector2i(x, 20)).merge({"terrain": "hill", "elevation": 6}, true)
	for x: int in range(4, 22):
		eng_t.tile_at(Vector2i(x, 19))["town_id"] = "wall"
		eng_t.tile_at(Vector2i(x, 21))["town_id"] = "wall"
	var q_tun: Dictionary = BuildSystem.quote_path(eng_t, "player", "rail", [Vector2i(6, 20), Vector2i(18, 20)], "balanced", false)
	assert_true(bool(q_tun["valid"]), "절벽 산줄기는 터널로 지나갈 수 있어야 한다")
	assert_gte((q_tun["tunnels"] as Array).size(), 4, "4단계 높은 구간 4칸이 터널로 잡혀야 한다")
	var built_t: Dictionary = eng_t.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(6, 20), Vector2i(18, 20)], "strategy": "balanced"})
	assert_true(bool(built_t["ok"]), "절벽 터널 건설 성공")
	assert_eq(String(eng_t.tile_at(Vector2i(11, 20))["tunnel"]), "rail", "절벽 구간 타일에 tunnel=rail 기록")

	# (c) 4단계 협곡(우회 차단): 다리로 횡단
	var eng_b: TycoonEngine = _flat_relief(40, 40, 6)
	for x: int in range(10, 13):
		eng_b.tile_at(Vector2i(x, 20)).merge({"terrain": "grass", "elevation": 2}, true)
	for x: int in range(4, 22):
		eng_b.tile_at(Vector2i(x, 19))["town_id"] = "wall"
		eng_b.tile_at(Vector2i(x, 21))["town_id"] = "wall"
	var q_br: Dictionary = BuildSystem.quote_path(eng_b, "player", "rail", [Vector2i(6, 20), Vector2i(18, 20)], "balanced", false)
	assert_true(bool(q_br["valid"]), "가파른 협곡은 다리로 건널 수 있어야 한다")
	assert_gte((q_br["bridges"] as Array).size(), 3, "4단계 낮은 협곡 3칸이 다리로 잡혀야 한다")
	var built_b: Dictionary = eng_b.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(6, 20), Vector2i(18, 20)], "strategy": "balanced"})
	assert_true(bool(built_b["ok"]), "협곡 다리 건설 성공")
	assert_eq(String(eng_b.tile_at(Vector2i(11, 20))["bridge"]), "rail", "협곡 타일에 bridge=rail 기록")

	# (d) 우회 가능한 절벽 둔덕: flat 전략은 돌아간다
	var eng_d: TycoonEngine = _flat_relief(40, 40, 2)
	for x: int in range(11, 14):
		eng_d.tile_at(Vector2i(x, 20)).merge({"terrain": "hill", "elevation": 6}, true)
	var q_detour: Dictionary = BuildSystem.quote_path(eng_d, "player", "rail", [Vector2i(7, 20), Vector2i(17, 20)], "flat", false)
	assert_true(bool(q_detour["valid"]), "우회 경로 유효")
	assert_eq((q_detour["tunnels"] as Array).size(), 0, "flat 전략은 절벽을 돌아가야 한다")

	# (e) 거리보다 높이 차가 큰 수동(manual) 직선은 불가능(1단계/칸 초과)
	var eng_s: TycoonEngine = _flat_relief(40, 40, 2)
	eng_s.tile_at(Vector2i(12, 20)).merge({"terrain": "hill", "elevation": 6}, true)
	var q_steep: Dictionary = BuildSystem.quote_path(eng_s, "player", "rail", [Vector2i(10, 20), Vector2i(12, 20)], "manual", false)
	assert_false(bool(q_steep["valid"]), "2칸 거리에 4단계 차이는 1단계/칸 규칙으로 거부되어야 한다")


# 6. 3D 높이(단계당 ~0.45), 축대 생성, 협곡 다리 바닥 유지, 지형·이름표 일치
func test_06_3d_relief_scale_retaining_walls_and_gorge_bridge() -> void:
	var eng: TycoonEngine = _flat_relief(40, 40, 2)
	# 언덕 도시(높이 2 -> 3 -> 4)와 협곡 다리(6 -> 2 -> 6)
	for y: int in range(10, 15):
		for x: int in range(10, 15):
			var e: int = 2 + clampi(x - 10, 0, 2)
			eng.tile_at(Vector2i(x, y))["elevation"] = e
	var town: Dictionary = {
		"id": "town_1", "name": "Zurich", "x": 11, "y": 12, "population": 3000,
		"service_score": 0, "served": 0, "era_style": 2,
		"lots": [], "roads": [], "radius": 2.0
	}
	eng.state["towns"].append(town)
	for x: int in range(10, 14):
		var rp := Vector2i(x, 12)
		eng.tile_at(rp).merge({"road_owner": TownSystem.PUBLIC, "lot": "road", "lot_town": "town_1"}, true)
		town["roads"].append(rp.y * 40 + rp.x)
		var bp := Vector2i(x, 11)
		eng.tile_at(bp).merge({"town_id": "town_1", "lot": "house", "lot_town": "town_1"}, true)
		town["lots"].append(bp.y * 40 + bp.x)

	# 협곡 구간(y=26, x=12..14는 elev 2, 양쪽 x=8..11, 15..18은 elev 6)
	for x: int in range(8, 19):
		eng.tile_at(Vector2i(x, 26)).merge({"terrain": "hill" if (x < 12 or x > 14) else "grass", "elevation": 6 if (x < 12 or x > 14) else 2}, true)
		eng.tile_at(Vector2i(x, 25))["town_id"] = "wall"
		eng.tile_at(Vector2i(x, 27))["town_id"] = "wall"
	var br_res: Dictionary = eng.dispatch({"type": "BUILD_PATH", "mode": "rail", "waypoints": [Vector2i(9, 26), Vector2i(17, 26)], "strategy": "balanced"})
	assert_true(bool(br_res["ok"]), "협곡 철도 건설 성공")

	var wb := WorldBuilder3D.new()
	add_child_autofree(wb)
	wb.bind_engine(eng)

	# 단계당 높이 0.45 검증 (elev 2 vs elev 6 -> 차이 약 1.80)
	var h2: float = wb.terrain.base[10 * 40 + 10]
	var h6: float = wb.terrain.base[26 * 40 + 9]
	assert_almost_eq(h6 - h2, 4.0 * WorldBuilder3D.RELIEF_STEP_Y, 0.15, "4단계 높이 차이는 약 1.80이어야 한다")

	# 언덕 도시 건물이 1로 뭉개지지 않고 계단식으로 높아진다
	var y_left: float = wb.sample_height(wb.tile_center(10, 11).x, wb.tile_center(10, 11).z)
	var y_right: float = wb.sample_height(wb.tile_center(12, 11).x, wb.tile_center(12, 11).z)
	assert_gt(y_right - y_left, 0.65, "언덕 도시 건물 터가 1로 평탄화되지 않고 언덕 높이를 유지해야 한다")

	# 축대 메쉬 생성 확인(언덕 도시 아래 축대가 있어야 한다)
	var town_node: Node3D = wb.cities._nodes.get("town_1")
	assert_not_null(town_node, "도시 3D 노드 존재")
	var found_plinth: bool = false
	for ch: Node in town_node.get_children():
		if ch.name == "RetainingWalls" and ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			found_plinth = (ch as MeshInstance3D).mesh.get_surface_count() > 0
	assert_true(found_plinth, "언덕 도시 건물 밑에 축대(RetainingWalls)가 만들어져야 한다")

	# 협곡 다리 아래 지형은 다리 높이로 끌어올려지지 않고 골짜기 바닥을 유지한다
	var gorge_idx: int = 26 * 40 + 13
	var bridge_y: float = wb.way_y(Vector2(13, 26))
	assert_gt(bridge_y - wb.terrain.node[gorge_idx], 0.8, "협곡 다리 아래 골짜기 땅이 다리 높이로 올라오면 안 된다")

	# 이름표 좌표(grid_to_world)가 지형 높이에 정확히 붙는다
	var label_p: Vector3 = wb.grid_to_world(12.0, 11.0)
	assert_almost_eq(label_p.y, wb.sample_height(label_p.x, label_p.z), 0.001, "이름표 기준 높이가 지형과 일치")
