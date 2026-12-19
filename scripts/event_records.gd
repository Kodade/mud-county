extends RefCounted

const VERSION := 1
const MAX_BYTES := 1024
var improved := false
var _path: String
var _times: Dictionary


func _init(path := "user://weekend.json") -> void:
	_path = ProjectSettings.globalize_path(path)
	_times = _read(_path)


func best(mode: int) -> float:
	return _times.get(str(mode), 0.0)


func submit(mode: int, seconds: float) -> String:
	improved = false
	if mode < 1 or mode > 3 or not is_finite(seconds) or seconds <= 0:
		return "Invalid event time."
	# Refresh before merging so another run's records survive a stale board.
	_times = _read(_path)
	if _times.is_empty() and FileAccess.file_exists(_path):
		return "Cannot read weekend records. File kept."
	# Allow for JSON round-off on a replay of the same physics ticks.
	var previous := best(mode)
	if previous > 0 and previous - seconds <= previous * 1e-14:
		return ""

	var updated := _times.duplicate()
	updated[str(mode)] = seconds
	var temp := _path + ".tmp.%s.%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return "Cannot create weekend records."
	var content := JSON.stringify({"version": VERSION, "best": updated}, "", true, true)
	var stored := file.store_string(content)
	file.flush()
	file.close()
	var verified := _read(temp)
	if (not stored or verified.is_empty() or FileAccess.get_file_as_bytes(temp) != content.to_utf8_buffer()
			or DirAccess.rename_absolute(temp, _path) != OK):
		DirAccess.remove_absolute(temp)
		return "Cannot save weekend records."
	_times = verified
	improved = true
	return ""


func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var length := file.get_length()
	if length <= 0 or length > MAX_BYTES:
		return {}
	var bytes := file.get_buffer(length)
	if bytes.size() != length or bytes.has(0):
		return {}
	# Version 1 uses ASCII only. Reject lossy decoding and truncated text.
	var content := bytes.get_string_from_ascii()
	if content.to_utf8_buffer() != bytes:
		return {}
	var json := JSON.new()
	if json.parse(content) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if data.size() != 2 or not data.get("version") is float or data.version != VERSION:
		return {}
	if not data.get("best") is Dictionary or data.best.is_empty():
		return {}
	# One outer comma plus N-1 between times. Extra commas flag duplicate keys
	# or trailing commas that Godot's parser otherwise silently accepts.
	if content.count(",") != data.best.size():
		return {}
	# Godot accepts leading zeros and empty fractions. All scalar values
	# in v1 (version and times) must be positive JSON numbers.
	var number := RegEx.create_from_string(r":\s*(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?\s*[,}]")
	if number.search_all(content).size() != data.best.size() + 1:
		return {}
	for key in data.best:
		var seconds = data.best[key]
		if key not in ["1", "2", "3"] or not seconds is float or not is_finite(seconds) or seconds <= 0:
			return {}
	return data.best
