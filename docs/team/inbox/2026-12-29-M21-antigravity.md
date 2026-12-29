# M21 외전 임무 20편의 이야기 보고 (Antigravity)

## 한 일
- `scripts/content/side_stories.gd`를 새로 만들었습니다(`class_name SideStories extends RefCounted`, `const MISSIONS: Array[Dictionary]`, 보조 상수 `const ARCS: Array[Dictionary]` 및 `static func find(id: String) -> Dictionary`).
- `campaign.gd`의 임무 형식(`id`, `era`, `map`, `seed`, `cash`, `rivals`, `gold`, `silver`, `xp`, `title`, `brief`, `goals`, `talk`, `mid`, `done`)에 `"arc"`(`{"ko", "en"}`), `"part"`(`1`~`4`), 그리고 `Campaign.config_of(m)` 호환을 위한 `"chapter"`(`1`~`5`)를 함께 넣어 `s01`~`s20` 20편을 작성했습니다.
- 5개 이야기 묶음 × 4편 구성과 각 묶음의 반전·결말:
  1. **윤 기관장의 젊은 날**(`s01`~`s04`, 시대 1 증기, `balanced`/`delta`/`highland`/`arctic`): 1950년 눈보라 속에 윤 기관장이 규정을 어기고 5분 기다린 막차에 올라탄 소년이 아버지의 첫 손그림 지도를 쥐고 있었다는 인연으로 마무리.
  2. **등대지기와 섬 우편**(`s05`~`s08`, 시대 1~2 배·비행기, `archipelago`/`delta`): 20년간 매주 실리던 발신인 없는 봉투가 우리 회사뿐 아니라 경쟁사 스카이브리지 조종사들에게도 보내던 등대지기의 해류·풍향표였다는 반전과, 레나 볼크가 사비로 새 선착장을 놓아 주는 마무리.
  3. **이네스의 터널**(`s09`~`s12`, 시대 2~3 산·고속철, `highland`/`balanced`): 스무 살 도면에 빨간 펜을 그었던 깐깐한 교수가 개통 열차에 타, 도면 뒷면에 적혀 있던 "전기 제동이 완성될 때까지 기다려라, 기관사가 다친다"는 진심을 보여 주는 반전.
  4. **크레인 회장의 비밀 장부**(`s13`~`s16`, 시대 2~4 경쟁·주식, `balanced`/`desert`/`delta`, `s15` 불황 규칙 포함): 금고에 숨겨 둔 검은 장부가 분식 회계가 아니라 크레인 회장이 사비로 30년간 살려 둔 적자 시골역 명단(아버지가 아침마다 신문을 사던 간이역 포함)이었다는 반전.
  5. **달에서 온 편지**(`s17`~`s20`, 시대 5 우주, `moon`/`mars`): 1949년 우표가 붙은 채 달 첫 역에 도착한 봉투가 아버지가 한서윤 감독을 통해 부친 마지막 우편물이며, 별 아래 첫 역에 닿을 후계자를 위해 빈 왕복 차표 한 장을 넣어 두었다는 결말.
- 모든 `goals`에는 `campaign.gd`와 `trials.gd`에서 이미 쓰는 목표 종류만 사용했고, 수치는 비슷한 시대 본편 임무의 0.6~0.9배 수준으로 맞췄습니다(달 지도 `s20`의 `all_modes`는 우주 운송 수단 4종에 맞춰 `4`로 설정).
- `seed` 20개는 `127`~`893` 사이에서 서로 겹치지 않게(`Campaign` 기존 시드와도 비중복) 배치했습니다.
- `Cast.PEOPLE` 9명 전원의 본편 말투(윤 감독·강 이사·에이드리언 로·오라 합쇼체, 이네스·마야·레나 볼크 해요체, 크레인 회장 하게체, 아버지 편지 해라체)를 맞췄으며, 모든 편에서 `talk` 2~3마디, `mid` 1마디, `done` 1~2마디, 한국어 한 마디 46~67자(30~90자 범위)와 자연스러운 영어 번역을 넣었습니다. 실제 회사·실존 인물·실제 사건·반복 문장 틀은 배제했습니다.
- `tools/ag/test.sh`를 실행해 Godot 가져오기(파싱·스크립트 오류 0)와 기존 단위 시험 133개(단언 10,510개) 전체 통과를 확인했습니다.

## 못 한 일
- 카드 지시("시험은 총괄이 쓴다")와 `tools/ag/settings.json` 제한(`write_file(tests/unit/)` 금지)에 따라 `SideStories` 전용 단위 시험 파일은 작성하지 않았습니다.
- `Campaign.find`나 `TitleScreen` 등 본편 UI·엔진 연결은 카드의 '고칠 파일' 범위 밖이라 수정하지 않았습니다.

## 확인 못 한 일
- `SideStories.MISSIONS` 20편을 실제 엔진(`TycoonEngine.new(Campaign.config_of(m))`)에서 시뮬레이션으로 끝까지 완주했을 때의 메달 기한(`gold`/`silver`) 적정성과 20개 시드의 지도 생성·자원 배치 검증은 전용 시험이 없어 실행하지 못했습니다.
- `SideStories` 스키마·길이·중복·목표 잣대 자동 검증 시험은 총괄이 시험을 추가한 뒤 확인이 필요합니다.

## 상대에게 묻거나 부탁할 것
- `"arc"` 칸은 다국어 표시(`Cast.t(m["arc"])`)를 위해 `{"ko": ..., "en": ...}` 사전 형태로 넣었습니다. 혹시 문자열 ID가 필요하시면 알려 주세요.
- `Campaign.config_of(m)`을 그대로 쓰실 수 있게 `"chapter"`(`1`~`5`)도 함께 넣었습니다. `Campaign.find`에서 `s01`~`s20` 조회를 붙이실 때 참고 부탁드립니다.
- 아래 GUT 단위 시험 초안을 `tests/unit/`에 추가해 검증해 주시면 감사하겠습니다.

```gdscript
extends GutTest


func test_side_stories_well_formed() -> void:
	assert_eq(SideStories.MISSIONS.size(), 20)
	var seen_id: Dictionary = {}
	var seen_seed: Dictionary = {}
	var by_arc: Dictionary = {}
	var eng := TycoonEngine.new({"seed": 1, "ai_count": 0})
	var goal_src: String = FileAccess.get_file_as_string("res://scripts/engine/goal_system.gd")
	for i: int in range(SideStories.MISSIONS.size()):
		var m: Dictionary = SideStories.MISSIONS[i]
		var id: String = String(m["id"])
		assert_eq(id, "s%02d" % (i + 1))
		assert_false(seen_id.has(id))
		seen_id[id] = true
		var sd: int = int(m["seed"])
		assert_between(sd, 100, 900, "seed 범위: " + id)
		assert_false(seen_seed.has(sd), "중복 seed: " + id)
		seen_seed[sd] = true
		assert_true(Lands.LIST.has(String(m["map"])), "없는 map: " + id)
		assert_between(int(m["era"]), 1, 5, "era 범위: " + id)
		assert_lt(int(m["gold"]), int(m["silver"]), "gold < silver: " + id)
		var arc_key: String = String((m["arc"] as Dictionary).get("ko", ""))
		assert_ne(arc_key, "", "arc 비어 있음: " + id)
		assert_ne(String((m["arc"] as Dictionary).get("en", "")), "", "arc en 비어 있음: " + id)
		by_arc[arc_key] = int(by_arc.get(arc_key, 0)) + 1
		assert_eq(int(m["part"]), int(by_arc[arc_key]), "part 순서: " + id)
		for key: String in ["title", "brief"]:
			assert_ne(String(m[key].get("ko", "")), "")
			assert_ne(String(m[key].get("en", "")), "")
		assert_between((m["talk"] as Array).size(), 2, 4, "talk 수: " + id)
		assert_eq((m["mid"] as Array).size(), 1, "mid 수: " + id)
		assert_between((m["done"] as Array).size(), 1, 2, "done 수: " + id)
		for part: String in ["talk", "mid", "done"]:
			for line: Array in m[part]:
				assert_true(Cast.PEOPLE.has(line[0]), "%s: 없는 인물 %s" % [id, line[0]])
				var ko: String = String(line[1].get("ko", ""))
				var en: String = String(line[1].get("en", ""))
				assert_between(ko.length(), 30, 90, "%s %s 길이 %d" % [id, part, ko.length()])
				assert_ne(en, "", "%s %s 영어 비어 있음" % [id, part])
		for g: Array in m["goals"]:
			assert_true(goal_src.contains("\"%s\"" % g[0]), "%s: 없는 목표 %s" % [id, g[0]])
			if g[0] == "cargo":
				assert_true(GameData.CARGOS.has(g[2]), "%s: 없는 화물 %s" % [id, g[2]])
			assert_typeof(GoalSystem.measure(eng, g[0], g[2] if g.size() > 2 else ""), TYPE_INT)
	assert_eq(by_arc.size(), 5, "묶음 5개")
	for k: String in by_arc:
		assert_eq(int(by_arc[k]), 4, "묶음당 4편: " + k)
```
