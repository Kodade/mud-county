extends Control

const PINE := Color("0e211b")
const SAND := Color("ffe7b5")
const PAPER := Color("f6f0da")
const GREEN := Color("b7c89c")
const ORANGE := Color("fa8739")
const WINCH := preload("res://assets/icons/hud/winch.svg")
const STOP := Color("ff8376")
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
	var recovery = game.get("recovery")
	if recovery and not recovery.attached and not recovery.delivered and recovery.target != "":
		_brackets(recovery.hook_point())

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

	if recovery and recovery.attached:
		_winch(recovery, y)
	else:
		_controls(y)

	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.38))
		_prompt("Paused   ·   Start to resume" if pad else "Paused   ·   Esc to resume")
	elif recovery:
		_prompt(_objective(recovery, game.finished))
	elif game.finished:
		_prompt("Trail complete   ·   Y to retry" if pad else "Trail complete   ·   R to retry")


func _controls(y: float) -> void:
	var keys := "W / S  Drive / reverse     A / D  Steer     Space  Brake\nF  Range     R  Reset     Esc  Pause"
	if pad:
		keys = "RT / LT  Drive / reverse     LS  Steer     A  Brake\nX  Range     Y  Reset     Start  Pause"
	draw_style_box(panel, Rect2(size.x - 456, y - 72, 432, 72))
	draw_multiline_string(ThemeDB.fallback_font, Vector2(size.x - 440, y - 44),
			keys, HORIZONTAL_ALIGNMENT_RIGHT, 400, 16, -1, PAPER)


func _objective(job, finished: bool) -> String:
	if job.delivered:
		return "Pickup delivered   ·   %s to retry" % ("Y" if pad else "R")
	if job.attached:
		if job.status == "Overload":
			return "Overload   ·   Hold %s to pay out" % ("LB" if pad else "Z")
		if job.target == "Anchor":
			return "Reel in to pull yourself free   ·   Detach to approach the pickup"
		return "Brake + reel (%s), then reverse (%s) to pull the pickup into the marked zone" % [
			"A + RB" if pad else "Space + Q", "LT" if pad else "S"]
	if job.target != "":
		return "%s  Hook %s   ·   %s" % ["B" if pad else "E", job.target.to_lower(),
			"Pull yourself free" if job.target == "Anchor" else "Recover it to the marked zone"]
	if finished:
		return "Face the stranded pickup and move within winch range"
	return "Cross the flags to reach the stranded pickup"


func _prompt(message: String) -> void:
	var width := ThemeDB.fallback_font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40
	var left := (size.x - width) / 2
	draw_style_box(panel, Rect2(left, 24, width, 52))
	_text(Vector2(left, 57), message, 20, SAND, width)


func _brackets(point: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.is_position_behind(point):
		return
	var center := camera.unproject_position(point)
	for direction in [-1, 1]:
		var outer := center + Vector2(direction * 22, 0)
		var inner := center + Vector2(direction * 12, 0)
		var dy := Vector2(0, 16)
		var points := PackedVector2Array([inner - dy, outer - dy, outer + dy, inner + dy])
		draw_polyline(points, PINE, 7, true)
		draw_polyline(points, ORANGE, 3, true)


func _winch(job, y: float) -> void:
	var x := size.x - 424
	var tint := GREEN
	if job.status == "Overload":
		tint = STOP
	elif job.status == "Pulling":
		tint = ORANGE
	draw_style_box(panel, Rect2(x, y - 124, 400, 124))
	draw_rect(Rect2(x, y - 112, 4, 100), tint)
	draw_texture_rect(WINCH, Rect2(x + 16, y - 108, 24, 24), false, tint)
	_text(Vector2(x + 48, y - 89), job.target, 18)
	_text(Vector2(x + 146, y - 89), job.status.to_upper(), 18, tint, 128)
	_text(Vector2(x + 278, y - 89), "%.1f ft" % (job.cable_length * 3.28084), 16, PAPER, 106)
	for i in 16:
		var bar := Rect2(x + 18 + i * 23, y - 72, 19, 16)
		draw_rect(bar, Color("758971"), false, 1)
		if job.status == "Slack":
			draw_rect(bar.grow_individual(-4, -7, -4, -7), tint)
		elif i < ceili(job.tension * 16):
			draw_rect(bar, tint)
			if job.status == "Overload":
				draw_line(bar.position + Vector2(4, 16), bar.position + Vector2(15, 0), PINE, 4)
	var keys := "RB  Reel in     LB  Pay out     B  Detach" if pad else "Q  Reel in     Z  Pay out     E  Detach"
	_text(Vector2(x, y - 21), keys, 16, PAPER, 400)
