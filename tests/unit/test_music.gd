extends GutTest

# 노래: 목록의 파일이 모두 있고, 재즈는 차례로 넘어가며, 고른 곡이 나온다


func after_each() -> void:
	Options.write("music_mode", "jazz")


func test_every_song_exists_with_words() -> void:
	assert_gte(Songs.jazz().size(), 10)
	for s: Array in Songs.LIST:
		assert_true(ResourceLoader.exists("res://assets/audio/%s.ogg" % s[0]), s[0])
		if s[3] == "jazz":
			assert_ne(tr("UI_SONG_" + String(s[4])), "UI_SONG_" + String(s[4]))


func test_picking_and_skipping() -> void:
	var a := AudioManager.new()
	a.engine = WorldFixture.flat_world([Vector2i(3, 9), Vector2i(23, 9)], [], 3)
	add_child_autofree(a)
	a.set_process(false)
	a._music_step(0.1, false)
	var first: String = a._song
	assert_true(Songs.jazz().has(first))
	a.ask_song("next")
	a._music_step(0.1, false)
	assert_ne(a._song, first)
	assert_true(Songs.jazz().has(a._song))
	a.ask_song("jazz_railway_blues")
	a._music_step(0.1, false)
	assert_eq(a._song, "jazz_railway_blues")
	assert_eq(String(Options.read("music_mode")), "one")
	a._over()
	assert_eq(a._song, "")
	for _i: int in range(3):
		a._music_step(1.0, false)
	assert_eq(a._song, "jazz_railway_blues", "한 곡만 되풀이한다")
