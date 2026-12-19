extends Control

const PINE := Color("0e211b")
const SAND := Color("ffe7b5")
const PAPER := Color("f6f0da")
const GREEN := Color("b7c89c")
const ORANGE := Color("fa8739")
const DRIVE := preload("res://assets/icons/hud/drive.svg")
const GRIP := preload("res://assets/icons/hud/grip.svg")
const LABELS := {"2H": "2WD high", "4H": "4WD high", "4L": "4WD low"}
var pad := false
var panel := StyleBoxFlat.new()


func _ready() -> void:
	panel.bg_color = PINE
	panel.set_corner_radius_all(6)


func _text(at: Vector2, value: String, pixels: int, tint := PAPER, width := -1) -> void:
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_CENTER, width, pixels, tint)


func _draw() -> void:
	var game := get_parent().get_parent()
	var truck = game.truck
	var y := size.y - 24
	draw_style_box(panel, Rect2(24, y - 100, 312, 100))
	draw_rect(Rect2(24, y - 88, 4, 76), ORANGE)
	_text(Vector2(36, y - 46), str(roundi(absf(truck.speed_mps) * 2.23694)), 40, PAPER, 76)
	_text(Vector2(36, y - 20), "R MPH" if truck.speed_mps < -0.1 else "MPH", 16, GREEN, 76)
	draw_rect(Rect2(120, y - 84, 1, 68), Color("758971"))
	draw_texture_rect(DRIVE, Rect2(140, y - 80, 24, 24), false, GREEN)
	_text(Vector2(176, y - 54), truck.range_name, 36, SAND)
	_text(Vector2(140, y - 20), LABELS[truck.range_name], 18)
	var spin: int = roundi(truck.slip * 6)
	draw_texture_rect(GRIP, Rect2(280, y - 84, 24, 24), false, ORANGE if spin else GREEN)
	_text(Vector2(272, y - 40), "SLIP", 14, PAPER, 40)
	for i in 6:
		draw_rect(Rect2(264 + 10 * i, y - 29, 7, 10), ORANGE if i < spin else Color("758971"))

	var keys := "W / S  Drive / reverse     A / D  Steer     Space  Brake\nF  Range     R  Reset     Esc  Pause"
	if pad:
		keys = "RT / LT  Drive / reverse     LS  Steer     A  Brake\nX  Range     Y  Reset     Start  Pause"
	draw_style_box(panel, Rect2(size.x - 456, y - 72, 432, 72))
	draw_multiline_string(ThemeDB.fallback_font, Vector2(size.x - 440, y - 44),
			keys, HORIZONTAL_ALIGNMENT_RIGHT, 400, 16, -1, PAPER)
	if get_tree().paused or game.finished:
		var message := "Trail complete   ·   Y to retry" if pad else "Trail complete   ·   R to retry"
		if get_tree().paused:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.38))
			message = "Paused   ·   Start to resume" if pad else "Paused   ·   Esc to resume"
		draw_style_box(panel, Rect2(size.x / 2 - 176, 32, 352, 60))
		_text(Vector2(size.x / 2 - 176, 70), message, 22, SAND, 352)
