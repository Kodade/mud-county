extends Control

const WeekendDisplay := preload("res://scripts/weekend_display.gd")
const RouteMap := preload("res://scripts/route_map.gd")
const WATER := preload("res://assets/icons/hud/water.svg")
const FUEL := preload("res://assets/icons/hud/fuel.svg")
const CREEK := Color("b6dbe7")
const AMBER := Color("ecba58")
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
@onready var routes := RouteMap.new($"../../Course")
var events := WeekendDisplay.new()
var pad := false
var panel := StyleBoxFlat.new()


func _ready() -> void:
	panel.bg_color = PINE
	panel.set_corner_radius_all(6)


func _text(at: Vector2, value: String, pixels: int, tint := PAPER, width := -1) -> void:
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_CENTER, width, pixels, tint)


func _draw() -> void:
	var game := get_parent().get_parent()
	if game.weekend_open:
		events.board(self, game, pad)
		return
	var racing: bool = game.weekend.mode != 0
	if game.map_open:
		routes.paint(self, game, pad)
		return

	var recovery = game.recovery
	if not racing and not recovery.attached and not recovery.delivered and recovery.target != "":
		_brackets(recovery.hook_point())

	var truck = game.truck
	var y := size.y - 24
	draw_style_box(panel, Rect2(24, y - 100, 312, 100))
	draw_rect(Rect2(24, y - 88, 4, 76), ORANGE)
	_text(Vector2(36, y - 46), str(roundi(absf(truck.speed_mps) * 2.23694)), 40, PAPER, 76)
	_text(Vector2(36, y - 20), "R MPH" if truck.speed_mps < -0.1 else "MPH", 16, GREEN, 76)
	draw_rect(Rect2(120, y - 84, 1, 68), Color("758971"))
	var drive_icon := Rect2(140, y - 80, 24, 24)
	draw_texture_rect(DRIVE, drive_icon, false, GREEN)
	if truck.range_name == "2H":
		draw_texture_rect_region(DRIVE, Rect2(140, y - 80, 24, 10), Rect2(0, 0, 48, 20), Color("758971"))
	_instruments(game, y)
	_text(Vector2(176, y - 54), truck.range_name, 36, SAND)
	_text(Vector2(140, y - 20), LABELS[truck.range_name], 18)
	var spin: int = roundi(truck.slip * 6)
	draw_texture_rect(GRIP, Rect2(280, y - 84, 24, 24), false, ORANGE if spin else GREEN)
	_text(Vector2(272, y - 40), "SLIP", 14, PAPER, 40)
	for i in 6:
		draw_rect(Rect2(264 + 10 * i, y - 29, 7, 10), ORANGE if i < spin else Color("758971"))

	if racing:
		events.timer(self, game)
	else:
		_guidance(game)
	draw_style_box(panel, Rect2(24, 112, 232, 36))
	_text(Vector2(40, 136), "D-pad Up  Weekend events" if pad else "V  Weekend events", 15, GREEN)

	if game.can_preview() and not get_tree().paused:
		draw_style_box(panel, Rect2(24, 152, 232, 36))
		_text(Vector2(40, 176), "D-pad Down  Granite Creek" if pad else "G  Granite Creek", 15, GREEN)

	if not racing and recovery.attached:
		_winch(recovery, y)
	else:
		_controls(y, racing)

	if get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.38))
		_prompt("Paused   ·   Start to resume" if pad else "Paused   ·   Esc to resume")
	else:
		_prompt(events.objective(game) if racing else _objective(recovery, game.finished))
		if game.notice != "":
			_prompt(game.notice, 84)


func _instruments(game, y: float) -> void:
	var truck = game.truck
	draw_style_box(panel, Rect2(328, y - 100, 240, 100))
	draw_rect(Rect2(340, y - 84, 1, 68), Color("758971"))
	_text(Vector2(356, y - 70), "Mud tires" if truck.mud_tires else "Stock tires", 18, SAND)
	var front := "Locked" if truck.front_locked else "Open"
	var rear := "Locked" if truck.rear_locked else "Open"
	if truck.range_name == "2H":
		front = "Needs 4WD"
	_text(Vector2(356, y - 43), ("D-right" if pad else "H") + "  Front", 15, GREEN)
	_text(Vector2(356, y - 18), ("D-left" if pad else "L") + "  Rear", 15, GREEN)
	_text(Vector2(464, y - 43), front, 15, ORANGE if truck.front_locked else PAPER)
	_text(Vector2(464, y - 18), rear, 15, ORANGE if truck.rear_locked else PAPER)

	draw_style_box(panel, Rect2(24, y - 148, 544, 44))
	var fuel_color := AMBER if truck.fuel <= 20 else GREEN
	draw_texture_rect(FUEL, Rect2(40, y - 138, 24, 24), false, fuel_color)
	_text(Vector2(72, y - 120), "Fuel %d%%" % roundi(truck.fuel), 16, fuel_color)
	_text(Vector2(208, y - 120), "Damage %d%%" % roundi(truck.damage), 16, STOP if truck.damage >= 75 else PAPER)
	draw_texture_rect(WATER, Rect2(388, y - 138, 24, 24), false, CREEK)
	_text(Vector2(420, y - 120), "Water %.1f in" % (truck.water_depth * 39.37), 16, CREEK)


func _guidance(game) -> void:
	var route := "Sand Loop" if game.sand_route else "Mud Cut"
	var cue := "Flags passed" if game.finished else routes.direction(game.truck, game.sand_route)
	draw_style_box(panel, Rect2(24, 24, 232, 80))
	_text(Vector2(40, 55), route, 18, ORANGE)
	_text(Vector2(40, 86), cue, 16)
	_text(Vector2(152, 86), "View  Map" if pad else "M  Map", 16, GREEN)


func _controls(y: float, racing: bool) -> void:
	var keys := "W / S  Drive / reverse     A / D  Steer     Space  Brake\nF  Range     R  Reset     Esc  Pause"
	if pad:
		keys = "RT / LT  Drive / reverse     LS  Steer     A  Brake\nX  Range     Y  Reset     Start  Pause"
	if racing:
		keys = keys.replace("Reset", "Retry")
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


func _prompt(message: String, top := 24) -> void:
	var width := ThemeDB.fallback_font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40
	var left := maxf(272, (size.x - width) / 2)
	draw_style_box(panel, Rect2(left, top, width, 52))
	_text(Vector2(left, top + 33), message, 20, SAND, width)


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
