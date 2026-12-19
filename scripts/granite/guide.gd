extends Control

const PAPER := Color("f6f0da")
const GOLD := Color("efc385")
const INK := Color("101b19e8")
var pad := false
var intro := 1.0
var feedback := 0.0
@onready var driver := $"../.."


func _line(x: float, y: float, value: String, pixels := 17, tint := PAPER) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, tint)


func _draw() -> void:
	var truck = driver.truck
	var y := size.y - 32
	if get_tree().paused:
		_sheet(y)
		return
	if intro > 0:
		var alpha := smoothstep(0, 1, intro)
		draw_rect(Rect2(32, y - 88, 436, 88), Color(INK, INK.a * alpha))
		_line(52, y - 51, "Granite Creek", 26, Color(PAPER, alpha))
		_line(52, y - 20, "RT  Drive      A  Brake      RB  View      Start  Pause" if pad else
			"W  Drive      Space  Brake      C  View      Esc  Pause", 16, Color(GOLD, alpha))
	if feedback > 0 or (not driver.in_cab and intro == 0):
		var front := "Locked" if truck.front_locked else "Open"
		if truck.range_name == "2H":
			front = "Needs 4WD"
		draw_rect(Rect2(size.x - 442, y - 48, 410, 48), INK)
		_line(size.x - 424, y - 18, "%d mph     %s     Front  %s     Rear  %s" % [
			roundi(absf(truck.speed_mps) * 2.23694), truck.range_name, front,
			"Locked" if truck.rear_locked else "Open"], 16)


func _sheet(y: float) -> void:
	var done: bool = driver.finished
	var top := y - (164 if done else 352)
	draw_rect(Rect2(32, top, 416, y - top), INK)
	_line(56, top + 35, "G R A N I T E    C R E E K", 14, GOLD)
	_line(56, top + 82, "Overlook reached" if done else "Drive paused", 34)
	if not done:
		var keys := ["RT / LT", "Left stick", "A", "RB", "X", "D-left / D-right"] if pad else [
			"W / S", "A / D", "Space", "C", "F", "L / H"]
		var actions := ["Drive / reverse", "Steer", "Brake", "Cab / chase", "Range", "Rear / front locks"]
		for i in actions.size():
			_line(56, top + 120 + i * 26, keys[i], 16, GOLD)
			_line(216, top + 120 + i * 26, actions[i], 16)
		_line(56, y - 52, "Start   Resume" if pad else "Esc   Resume", 18)
	draw_rect(Rect2(56, y - 42, 368, 1), Color("54605a"))
	_line(56, y - 15, "Y   Retry" if pad else "R   Retry", 16, GOLD)
	_line(216, y - 15, "D-down   Recovery" if pad else "G   Recovery", 16, GOLD)
