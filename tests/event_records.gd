extends SceneTree

const Records := preload("res://scripts/event_records.gd")
var folder := OS.get_temp_dir().path_join("mud-records-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()])
var path := folder.path_join("weekend.json")
var failed := false


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _initialize() -> void:
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	var records := Records.new(path)
	var other := Records.new(path)
	_check(records.best(1) == 0 and records.best(0) == 0, "Missing times")
	for mode in [-1, 0, 4]:
		_check(records.submit(mode, 9) != "", "Invalid mode")
	for time in [0, -1, INF, -INF, NAN]:
		_check(records.submit(1, time) != "", "Invalid time")
	_check(not FileAccess.file_exists(path), "Unexpected file")
	_check(records.submit(1, 34.5) == "", "Delivery")
	_check(other.submit(2, 25.5) == "", "Hill climb")
	_check(records.submit(3, 14.25) == "", "Bog")
	_check(records.submit(1, 30.125) == "", "Improvement")
	var good := FileAccess.get_file_as_bytes(path)
	for time in [30.125, 35]:
		_check(records.submit(1, time) == "" and FileAccess.get_file_as_bytes(path) == good, "Tie or slower")
	var loaded := Records.new(path)
	_check(loaded.best(1) == 30.125 and loaded.best(2) == 25.5 and loaded.best(3) == 14.25, "Reload")
	for bad in ["", "broken", "[]", " ".repeat(1025), '{"version":0,"best":{"1":1}}',
			'{"version":2,"best":{"1":1}}', '{"version":true,"best":{"1":1}}',
			'{"version":1,"best":[]}', '{"version":1,"best":{"1":1},"extra":0}']:
		_reject(bad.to_utf8_buffer())
	for entry in ['"2":3', '"1":3, ', '"0":1', '"4":1', '"1":0', '"1":-2', '"1":true', '"1":"9"', '"1":1e310']:
		_reject(('{"version":1,"best":{"2":8,%s}}' % entry).to_utf8_buffer())
	_reject(good + PackedByteArray([0, 65]))
	_reject(good + PackedByteArray([255]))
	var blocked := Records.new(folder.path_join("missing/weekend.json"))
	_check(blocked.submit(1, 12) != "" and blocked.best(1) == 0, "Unwritten record")
	_check(DirAccess.get_files_at(folder).size() == 1, "Leftover files")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)
	if not failed:
		print("event_records: ok")
	quit(1 if failed else 0)


func _reject(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var records := Records.new(path)
	_check(records.best(1) == 0 and records.best(2) == 0, "Accepted invalid file")
	_check(records.submit(1, 2) != "" and records.best(1) == 0, "Replaced invalid records")
	_check(FileAccess.get_file_as_bytes(path) == bytes, "Lost original bytes")
