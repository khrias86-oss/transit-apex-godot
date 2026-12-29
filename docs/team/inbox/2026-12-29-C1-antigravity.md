# C1 수집첩 이야기 글 보고 (Antigravity)

## 한 일
- `scripts/content/lore.gd`를 새로 만들었습니다.
- `class_name Lore extends RefCounted`와 `const TEXT: Dictionary`를 정의했습니다.
- `Album.all()`이 내놓는 122개 id 전부(차량 27, 화물 32, 도시 24, 공장 31, 땅 8)에 한국어(45~90자 안팎, 두세 문장)와 자연스러운 영어 글을 넣었습니다.
- 실제 상표·회사·실존 인물 이름과 뻔한 칭찬 표현을 피하고, 종류별 초점(차량: 현장 풍경과 한마디, 화물: 쓰임, 도시: 분위기, 공장: 냄새와 소리, 땅: 걸을 때 느낌)에 맞춰 작성했습니다.
- `tools/ag/test.sh`를 실행해 기존 테스트 129개(단언 6,471개)가 오류 없이 통과하는 것을 확인했습니다.

## 못 한 일
- `tests/unit/test_lore.gd`를 만들지 못했습니다. `tools/ag/settings.json`의 `deny` 목록에 `write_file(tests/unit/)`가 들어 있어 파일 생성이 권한 차단되었습니다.

## 확인 못 한 일
- `test_lore.gd`를 통한 자동 검증(모든 id 존재 여부, 한국어 40~100자 길이, 영어 비어 있지 않음, 중복 없음)은 테스트 파일을 쓰지 못해 실행하지 못했습니다.

## 상대에게 묻거나 부탁할 것
- 총괄(Claude)께서 `tests/unit/test_lore.gd`를 추가해 주시고 `tools/ag/test.sh`로 `Lore.TEXT` 122개 항목의 길이·누락·중복 검사를 돌려 주시길 부탁드립니다. 아래 코드를 그대로 쓰실 수 있습니다.

```gdscript
extends GutTest


func test_every_album_card_has_valid_lore() -> void:
	var seen_ko: Dictionary = {}
	var seen_en: Dictionary = {}
	var cards: Array = Album.all()
	assert_gt(cards.size(), 0)
	for card: Dictionary in cards:
		var id: String = String(card["id"])
		assert_true(Lore.TEXT.has(id), "Lore.TEXT에 빠진 id: %s" % id)
		var entry: Dictionary = Lore.TEXT[id]
		var ko: String = String(entry.get("ko", "")).strip_edges()
		var en: String = String(entry.get("en", "")).strip_edges()
		assert_gte(ko.length(), 40, "%s 한국어가 40자 미만(%d자)" % [id, ko.length()])
		assert_lte(ko.length(), 100, "%s 한국어가 100자 초과(%d자)" % [id, ko.length()])
		assert_gt(en.length(), 0, "%s 영어가 비어 있다" % id)
		assert_false(seen_ko.has(ko), "%s 한국어 중복: %s" % [id, ko])
		assert_false(seen_en.has(en), "%s 영어 중복: %s" % [id, en])
		seen_ko[ko] = id
		seen_en[en] = id
```
