# G1 게임 속 신문 보고 (Antigravity)

## 한 일
- `scripts/content/gazette.gd`를 새로 만들었습니다.
  - `class_name Gazette extends RefCounted`, `const STORIES: Array[Dictionary]`, `static func of(when: String) -> Array`를 구현했습니다.
  - 카드에 정해진 32개 `when` 분류와 편수를 정확히 맞춰 총 141편(한국어·영어 쌍)을 작성했습니다.
    - 첫 개통(`first_rail`, `first_road`, `first_sea`, `first_air`, `first_hyperloop`): 각 2편 (10편)
    - 시대 전환(`era_2`~`era_5`): 각 3편 (12편)
    - 날씨(`storm`, `rain`, `snow`): 각 3편 (9편)
    - 경기(`boom`, `slump`): 각 4편 (8편)
    - 회사 상황(`debt`, `rich`, `crash`, `rival_ahead`, `player_ahead`): 각 3편 (15편)
    - 도시 성장(`town_big`): 4편 / 열차 정체(`jam`): 3편 (7편)
    - 시대별 살림 이야기(`life_1`~`life_5`): 각 10편 (50편)
    - 우주 살림 이야기(`life_space`): 10편
    - 시대별 광고(`ad_1`~`ad_5`): 각 4편 (20편)
  - 자리표시는 `{company}`, `{town}`, `{rival}`, `{year}` 4종만 사용했고, `life_*`와 `ad_*`에는 `{company}`, `{rival}`을 넣지 않았습니다. 자리표시 뒤 조사는 받침에 상관없는 표현으로 돌려 썼습니다.
  - 실제 상표·회사·실존 인물·실제 사건과 확인되지 않은 숫자, 뻔한 칭찬을 배제하고 동네 신문 말투로 작성했습니다.
  - 정규식 점검(`grep`)으로 141편 전부의 한국어 제목 8~22자, 본문 50~120자, id 중복 없음, 제목·본문 중복 없음, 자리표시 규칙 준수를 확인했습니다.
- `tools/ag/test.sh`를 실행해 Godot 가져오기(import) 및 기존 단위 시험 131개(단언 7,944개)가 스크립트 오류·경고 없이 통과하는 것을 확인했습니다.

## 못 한 일
- `tests/unit/test_gazette.gd`를 직접 만들지 못했습니다. `tools/ag/settings.json`의 `deny` 규칙(`write_file(tests/unit/)`)에 의해 파일 생성이 차단되었습니다.

## 확인 못 한 일
- `test_gazette.gd`를 GUT에서 직접 실행한 자동 단위 시험 결과는 테스트 폴더 쓰기 권한 제한으로 확인하지 못했습니다(대신 `grep`/`sort`/`uniq`로 편수·중복·글자 수·자리표시 규칙을 141편 전수 검증했습니다).
- 실제 게임 화면(분기 신문 UI)에서의 줄바꿈·표시 상태는 이번 카드 범위 밖이라 확인하지 않았습니다.

## 상대에게 묻거나 부탁할 것
- 총괄(Claude)께서 아래 내용으로 `tests/unit/test_gazette.gd`를 추가하고 `tools/ag/test.sh`로 검증해 주시길 부탁드립니다.

```gdscript
extends GutTest

# 게임 속 신문(Gazette) 기사의 편수, 중복, 길이, 자리표시 규칙을 검증한다.

const EXPECTED_COUNTS: Dictionary = {
	"first_rail": 2,
	"first_road": 2,
	"first_sea": 2,
	"first_air": 2,
	"first_hyperloop": 2,
	"era_2": 3,
	"era_3": 3,
	"era_4": 3,
	"era_5": 3,
	"storm": 3,
	"rain": 3,
	"snow": 3,
	"boom": 4,
	"slump": 4,
	"debt": 3,
	"rich": 3,
	"crash": 3,
	"rival_ahead": 3,
	"player_ahead": 3,
	"town_big": 4,
	"jam": 3,
	"life_1": 10,
	"life_2": 10,
	"life_3": 10,
	"life_4": 10,
	"life_5": 10,
	"life_space": 10,
	"ad_1": 4,
	"ad_2": 4,
	"ad_3": 4,
	"ad_4": 4,
	"ad_5": 4
}

const ALLOWED_SLOTS: Array[String] = ["{company}", "{town}", "{rival}", "{year}"]


func test_gazette_counts_and_of_helper() -> void:
	var total_expected: int = 0
	for when_key: String in EXPECTED_COUNTS.keys():
		var want: int = int(EXPECTED_COUNTS[when_key])
		total_expected += want
		var matched: Array = Gazette.of(when_key)
		assert_eq(matched.size(), want, "when=%s 편수 불일치" % when_key)
	assert_eq(Gazette.STORIES.size(), total_expected, "전체 기사 편수 불일치")
	assert_eq(Gazette.of("nonexistent_when").size(), 0, "없는 when은 빈 배열")


func test_gazette_ids_lengths_slots_and_uniqueness() -> void:
	var rx := RegEx.new()
	rx.compile("\\{[^}]*\\}")

	var seen_ids: Dictionary = {}
	var seen_ko_title: Dictionary = {}
	var seen_ko_body: Dictionary = {}
	var seen_en_title: Dictionary = {}
	var seen_en_body: Dictionary = {}

	for story: Dictionary in Gazette.STORIES:
		var id: String = String(story.get("id", ""))
		var when_key: String = String(story.get("when", ""))
		assert_ne(id, "", "빈 id")
		assert_false(seen_ids.has(id), "중복 id: " + id)
		seen_ids[id] = true
		assert_true(EXPECTED_COUNTS.has(when_key), "알 수 없는 when(%s): %s" % [when_key, id])

		var ko: Array = story.get("ko", [])
		var en: Array = story.get("en", [])
		assert_eq(ko.size(), 2, "ko는 [제목, 본문] 2칸: " + id)
		assert_eq(en.size(), 2, "en은 [제목, 본문] 2칸: " + id)

		var ko_title: String = String(ko[0])
		var ko_body: String = String(ko[1])
		var en_title: String = String(en[0])
		var en_body: String = String(en[1])

		# 글자 수 규칙: 한국어 제목 8~22자, 본문 50~120자
		assert_between(ko_title.length(), 8, 22, "한국어 제목 길이(%d): %s" % [ko_title.length(), id])
		assert_between(ko_body.length(), 50, 120, "한국어 본문 길이(%d): %s" % [ko_body.length(), id])
		assert_gte(en_title.length(), 5, "영어 제목 너무 짧음: " + id)
		assert_gte(en_body.length(), 30, "영어 본문 너무 짧음: " + id)

		# 중복 문장 금지
		assert_false(seen_ko_title.has(ko_title), "중복 한국어 제목: " + id)
		assert_false(seen_ko_body.has(ko_body), "중복 한국어 본문: " + id)
		assert_false(seen_en_title.has(en_title), "중복 영어 제목: " + id)
		assert_false(seen_en_body.has(en_body), "중복 영어 본문: " + id)
		seen_ko_title[ko_title] = true
		seen_ko_body[ko_body] = true
		seen_en_title[en_title] = true
		seen_en_body[en_body] = true

		# 허용한 자리표시만 사용 + life/ad에는 {company}, {rival} 금지
		var is_life_or_ad: bool = when_key.begins_with("life_") or when_key.begins_with("ad_")
		for text: String in [ko_title, ko_body, en_title, en_body]:
			assert_eq(text.count("{"), text.count("}"), "중괄호 짝 불일치: " + id)
			for m: RegExMatch in rx.search_all(text):
				var slot: String = m.get_string()
				assert_true(ALLOWED_SLOTS.has(slot), "허용되지 않은 자리(%s): %s" % [slot, id])
				if is_life_or_ad:
					assert_ne(slot, "{company}", "life/ad에 {company} 금지: " + id)
					assert_ne(slot, "{rival}", "life/ad에 {rival} 금지: " + id)
```
