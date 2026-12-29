extends GutTest

# 저장 옮기기: 묶었다 풀면 그대로이고, 남의 파일은 아무것도 바꾸지 않는다

var _path: String
var _was: Dictionary


func before_each() -> void:
	_path = Career.path
	_was = Career.d
	Career.path = "user://bundle_test.save"
	Career.d = Career.FRESH.duplicate(true)
	Career.d["xp"] = 321
	Career.save_file()


func after_each() -> void:
	for tail: String in ["", ".before"]:
		DirAccess.remove_absolute(Career.path + tail)
	Career.path = _path
	Career.d = _was


func _only_career(raw: PackedByteArray) -> PackedByteArray:
	# 시험이 개발자의 실제 저장을 덮지 않게 경력만 남긴다
	var d: Dictionary = bytes_to_var(raw.slice(4))
	d["files"] = {"career": d["files"]["career"]}
	var out: PackedByteArray = SaveBundle.MAGIC.to_ascii_buffer()
	out.append_array(var_to_bytes(d))
	return out


func test_round_trip() -> void:
	var raw: PackedByteArray = _only_career(SaveBundle.pack())
	Career.d["xp"] = 5
	Career.save_file()
	assert_true(SaveBundle.unpack(raw))
	Career.load_file()
	assert_eq(int(Career.d["xp"]), 321)


func test_foreign_files_change_nothing() -> void:
	var bad: Array = [PackedByteArray(), "hello world, not a save".to_utf8_buffer(), SaveBundle.MAGIC.to_ascii_buffer() + var_to_bytes({"files": {"../evil": PackedByteArray([1, 2, 3])}}),
		SaveBundle.MAGIC.to_ascii_buffer() + var_to_bytes({"files": {"auto": "nope".to_utf8_buffer()}}), SaveBundle.MAGIC.to_ascii_buffer() + var_to_bytes([1, 2])]
	for raw: PackedByteArray in bad:
		assert_false(SaveBundle.unpack(raw))
	Career.load_file()
	assert_eq(int(Career.d["xp"]), 321)
