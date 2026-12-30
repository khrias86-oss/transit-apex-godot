extends GutTest

# 이어 하기: 두 기기가 같은 아이디로 저장을 주고받는다. 서버는 server/cloud_save.sql과 같은 규칙을 흉내 낸다.

class Server extends RefCounted:
	var rev: int = 0
	var data: String = ""
	var note: Dictionary = {}
	var up: bool = true
	var puts: int = 0

	func talk(what: String, b: Dictionary) -> Dictionary:
		if not up:
			return {"ok": false, "why": "offline"}
		match what:
			"te_signup", "te_login": return {"ok": b["p_pw"] == "right-word", "why": "wrong", "id": b["p_id"], "token": "t", "rev": rev}
			"te_peek": return {"ok": true, "rev": rev, "note": note, "device": "A", "saved_at": 0.0}
			"te_get": return {"ok": true, "rev": rev, "data": data}
			"te_put":
				if int(b["p_base"]) != rev:
					return {"ok": false, "why": "newer", "rev": rev}
				rev += 1
				puts += 1
				data = b["p_data"]
				note = b["p_note"]
				return {"ok": true, "rev": rev}
		return {"ok": true}


class Title extends RefCounted:
	var visible: bool = true


class Hud extends RefCounted:
	var title := Title.new()
	var picks: Array = []
	var said: String = ""
	func toast(t: String, _c: String = "") -> void: said = t
	func choose(_t: String, _b: String, p: Array) -> void: picks = p


class Desk extends Node:
	var engine: TycoonEngine
	var hud := Hud.new()
	func save_now() -> void:
		Career.save_file()
		engine.save_to_file(TycoonEngine.AUTOSAVE_PATH)
	func reload_saves() -> void:
		engine.load_from_file(TycoonEngine.AUTOSAVE_PATH)


var server: Server
var old_career: String
var old_d: Dictionary
var kept: Dictionary = {}


func before_each() -> void:
	server = Server.new()
	old_career = Career.path
	old_d = Career.d
	for p: String in [TycoonEngine.AUTOSAVE_PATH, TycoonEngine.SAVE_PATH]:
		kept[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
	Career.path = "user://cloud_test.save"
	Career.d = Career.FRESH.duplicate(true)


func after_each() -> void:
	Career.path = old_career
	Career.d = old_d
	for p: String in kept:
		if (kept[p] as PackedByteArray).is_empty():
			DirAccess.remove_absolute(p)
		else:
			var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(kept[p])


func _desk(name: String, cash: int) -> Cloud:
	var d := Desk.new()
	d.engine = TycoonEngine.new({"seed": 5, "width": 32, "height": 32, "ai_count": 0})
	d.engine.get_player()["cash"] = cash
	add_child_autofree(d)
	var c := Cloud.new()
	c.path = "user://cloud_%s.save" % name
	DirAccess.remove_absolute(c.path)
	c.send = server.talk
	d.add_child(c)
	c.setup(d)
	return c


func _cash(c: Cloud) -> int:
	return int(c.main.engine.get_player()["cash"])


func test_two_devices_share_one_company() -> void:
	var a: Cloud = _desk("a", 111)
	assert_eq(await a.enter(true, "jude", "right-word"), "")
	assert_eq(server.rev, 1, "가입하면 지금 게임이 올라간다")
	var b: Cloud = _desk("b", 5)
	assert_eq(await b.enter(false, "jude", "right-word"), "")
	assert_eq(_cash(b), 111, "새 기기는 묻지 않고 이어받는다")
	b.main.engine.get_player()["cash"] = 222
	assert_true(await b.push())
	await a.check()
	assert_eq(_cash(a), 222, "그대로 두었던 기기도 따라온다")
	var n: int = server.puts
	await a.check()
	assert_eq(server.puts, n, "달라진 것이 없으면 올리지 않는다")


func test_a_split_is_asked_not_overwritten() -> void:
	var a: Cloud = _desk("a", 111)
	await a.enter(true, "jude", "right-word")
	var b: Cloud = _desk("b", 5)
	await b.enter(false, "jude", "right-word")
	Career.d["games"] = 1
	b.main.engine.get_player()["cash"] = 222
	await b.push()
	a.main.engine.get_player()["cash"] = 333
	assert_false(await a.push())
	assert_eq(a.status, "ask")
	assert_eq(a.main.hud.picks.size(), 2)
	assert_eq(server.rev, 2, "묻기 전에는 서버를 건드리지 않는다")
	await (a.main.hud.picks[1][1] as Callable).call()
	assert_eq(server.rev, 3)
	await b.check()
	assert_eq(_cash(b), 333)


func test_wrong_word_offline_and_own_settings() -> void:
	var a: Cloud = _desk("a", 111)
	assert_eq(await a.enter(false, "jude", "bad"), "wrong")
	assert_false(a.signed_in())
	Career.d["options"] = {"quality": 2}
	await a.enter(true, "jude", "right-word")
	Career.d["options"] = {"quality": 0}
	var b: Cloud = _desk("b", 5)
	await b.enter(false, "jude", "right-word")
	assert_eq(int(Career.d["options"]["quality"]), 0, "화면 설정은 이 기기 것을 지킨다")
	server.up = false
	b.main.engine.get_player()["cash"] = 9
	assert_false(await b.push())
	assert_eq(b.status, "offline")
	server.up = true
	await b.check()
	assert_eq(server.rev, 2, "연결이 돌아오면 밀린 것을 올린다")
	assert_false(JSON.stringify(b.acct).contains("right-word"), "비밀번호는 기기에 남기지 않는다")
