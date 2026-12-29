extends GutTest

# 수집첩의 모든 카드에 읽을거리가 있다


func test_every_card_has_its_own_story() -> void:
	var seen: Dictionary = {}
	for c: Dictionary in Album.all():
		var t: Dictionary = Lore.TEXT.get(c["id"], {})
		assert_true(t.has("ko") and t.has("en"), c["id"])
		if t.is_empty():
			continue
		assert_between(String(t["ko"]).length(), 38, 100, c["id"])
		assert_gt(String(t["en"]).length(), 30, c["id"])
		assert_false(seen.has(t["ko"]), c["id"])
		seen[t["ko"]] = true
