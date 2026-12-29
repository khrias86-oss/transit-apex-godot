# E1 결정 사건 24개 → 60개 보고 (Antigravity)

## 한 일
- `scripts/engine/game_data.gd`의 `DILEMMAS` 배열에 새 결정 사건 36개를 추가해 총 60개(기존 24개 유지 + 신규 36개)로 늘렸습니다.
  - **지구 사건 30개** (`"earth": true`, 시대 1~5 각 6개):
    - 시대 1: `LASTTRAIN`, `STALLS`, `RETIRE`, `STEAMKEEP`, `ONSEN`, `HOLIDAY`
    - 시대 2: `BIRDS`, `NOISE`, `PORTQUEUE`, `DINING`, `BRIDGEPAINT`, `BICYCLE`
    - 시대 3: `SUBCABLE`, `CLEANROOM`, `COLDCHAIN`, `LOSTFOUND`, `MOBILEAPP`, `NIGHTPOST`
    - 시대 4: `SOLARROOF`, `CARBONTAG`, `BATTERYREC`, `SILENTCAR`, `HEATWAVE`, `REMOTEWORK`
    - 시대 5: `H2SAFETY`, `TUBEVIEW`, `AUTODRIVER`, `DRONEROOF`, `OLDTRACK`, `TIMEZONE`
  - **우주 사건 6개** (`"era": 5`, `"space": true`, `"earth"` 없음):
    - `LUNARWED`, `DUSTSEAL`, `EARTHVIEW`, `SOLARFLARE`, `GREENHOUSE`, `LOWGRAV`
- 모든 신규 사건은 선택지 2~3개(3지선다 9개 포함)로 구성했고, 수치 범위(`cash`: `-0.7`~`0.6`, `mods` 배율: `0.78`~`1.35`, 기간: `2`~`12`개월)와 기대값(`EventSystem.expected_units`) 차이를 모든 선택 쌍에서 `0.19` 이하로 맞췄습니다.
- `assets/i18n/engine.csv`에 신규 36개 사건의 제목(`DIL_<ID>_T`), 본문(`DIL_<ID>_B`), 선택지(`DIL_<ID>_<CHOICE>`) 한국어·영어 번역을 모두 추가했습니다. 한국어는 제목 14자·본문 60자·선택 12자 이내로 맞췄고, 실제 회사·인물·재난 이름이나 정치·종교 소재는 배제했습니다.
- `tools/ag/test.sh`를 실행해 전체 130개 테스트(단언 7,253개)가 오류·경고 없이 통과하는 것을 확인했습니다. 기존 `test_no_dilemma_choice_is_clearly_better`(기대값 차이 0.35 이내)와 `test_rivals_offer_remember_and_speak`(전체 사건 번역 키 누락 검사)도 60개 전부를 대상으로 통과했습니다.

## 못 한 일
- `tests/unit/test_events_and_goals.gd`에 E1 전용 테스트 함수를 추가하지 못했습니다. `tools/ag/settings.json`의 `deny` 규칙(`write_file(tests/unit/)`)에 의해 수정이 권한 차단되었습니다.

## 확인 못 한 일
- 신규 3지선다 사건의 3번째 선택지(`choices[2]`)까지 포함한 모든 선택 쌍의 기대값 차이(`<= 0.6`), id 중복 여부, 시대별 5개 이상 분포, `space` / `earth` 플래그 및 수치 범위의 자동 단위 테스트 실행은 테스트 파일 수정 권한 제한으로 직접 돌리지 못했습니다(수동 계산으로는 최대 기대값 차이 `0.19`, 범위 준수 확인).
- 우주 사건의 `"space": true` 필터링 동작(총괄 담당 영역)과 게임 화면에서의 3지선다 사건 UI 표시는 이번 카드 범위 밖이라 확인하지 않았습니다.

## 상대에게 묻거나 부탁할 것
- 총괄(Claude)께서 `tests/unit/test_events_and_goals.gd`에 아래 테스트를 추가해 `tools/ag/test.sh`로 검증해 주시고, `scripts/engine/event_system.gd`에 `"space": true` 필터링 처리를 붙여 주시길 부탁드립니다.

```gdscript
func test_e1_dilemma_pool_has_60_balanced_entries() -> void:
	assert_eq(GameData.DILEMMAS.size(), 60, "결정 사건은 총 60개다")
	var seen_ids: Dictionary = {}
	var by_era: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
	var new_earth: int = 0
	var new_space: int = 0
	for idx: int in range(GameData.DILEMMAS.size()):
		var d: Dictionary = GameData.DILEMMAS[idx]
		var id: String = String(d["id"])
		assert_false(seen_ids.has(id), "중복 사건 id: " + id)
		seen_ids[id] = true
		var era: int = int(d.get("era", 1))
		assert_between(era, 1, 5, "잘못된 시대: " + id)
		by_era[era] = int(by_era[era]) + 1
		var choices: Array = d["choices"]
		assert_between(choices.size(), 2, 3, "선택 수 2~3개: " + id)
		for key: String in ["DIL_%s_T" % id, "DIL_%s_B" % id]:
			assert_ne(Msg.text(key), key, "번역 없음: " + key)
		var evs: Array[float] = []
		for c: Dictionary in choices:
			var ckey: String = "DIL_%s_%s" % [id, String(c["id"]).to_upper()]
			assert_ne(Msg.text(ckey), ckey, "번역 없음: " + ckey)
			evs.append(EventSystem.expected_units(c))
		if idx >= 24:
			if bool(d.get("space", false)):
				assert_false(d.has("earth"), "우주 사건에는 earth를 쓰지 않는다: " + id)
				assert_eq(era, 5, "우주 사건은 시대 5다: " + id)
				new_space += 1
			else:
				assert_true(bool(d.get("earth", false)), "지구 새 사건은 earth=true다: " + id)
				new_earth += 1
			for i: int in range(evs.size()):
				for j: int in range(i + 1, evs.size()):
					assert_lte(absf(evs[i] - evs[j]), 0.6, "%s 선택 %d/%d 기대값 차이 %.2f" % [id, i, j, absf(evs[i] - evs[j])])
			for c: Dictionary in choices:
				assert_between(float(c["cash"]), -1.2, 1.4, "cash 범위 초과: " + id)
				for m: Array in c["mods"]:
					assert_between(float(m[1]), 0.45, 1.5, "mods 배율 범위 초과: " + id)
					assert_between(int(m[2]), 2, 14, "mods 기간 범위 초과: " + id)
	assert_eq(new_earth, 30, "지구 새 사건 30개")
	assert_eq(new_space, 6, "우주 새 사건 6개")
	for era: int in [1, 2, 3, 4, 5]:
		assert_gte(int(by_era[era]), 5, "시대 %d 사건 5개 이상" % era)
```
