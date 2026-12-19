extends Control

const PAPER := Color("fff7e6")
const GOLD := Color("ffbf62")
const INK := Color("091715")
const SILVER := Color("c5d2cb")

var opacity := 1.0
var pad := false
var intro := 1.0
var feedback := 0.0
@onready var driver := $"../.."

var title := SystemFont.new()
var body := SystemFont.new()
var digits := SystemFont.new()
var shade := GradientTexture2D.new()
var keycap := StyleBoxFlat.new()
var button := StyleBoxFlat.new()
var ridge := PackedVector2Array([
	Vector2(0, 20), Vector2(9, 14), Vector2(13, 15), Vector2(25, 2),
	Vector2(31, 10), Vector2(34, 9), Vector2(45, 20), Vector2(57, 20)])
var spur := PackedVector2Array([
	Vector2(18, 20), Vector2(24, 13), Vector2(27, 14), Vector2(25, 2)])
var slope := PackedVector2Array([
	Vector2(32, 20), Vector2(42, 12), Vector2(47, 15), Vector2(51, 14), Vector2(57, 20)])


func _ready() -> void:
	title.font_names = ["Georgia", "Cambria", "Liberation Serif", "DejaVu Serif"]
	body.font_names = ["Avenir Next", "Segoe UI", "Liberation Sans", "DejaVu Sans"]
	digits.font_names = ["Menlo", "Consolas", "DejaVu Sans Mono"]
	title.font_weight = 700
	body.font_weight = 600
	digits.font_weight = 700

	# Feather the corner into the scene, keeping contrast over bright rock.
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0, 0.46, 0.78, 1])
	shade.gradient.colors = PackedColorArray([
		Color(INK, 0.97), Color(INK, 0.9), Color(INK, 0.38), Color(INK, 0)])
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.23, 0.25)
	shade.fill_to = Vector2(0.98, 0.25)
	for style in [keycap, button]:
		style.bg_color = PAPER
		style.border_color = Color("a59e8d")
		style.border_width_bottom = 3
		style.set_corner_radius_all(12 if style == button else 5)


func _text(x: float, y: float, value: String, pixels: int, tint := PAPER, font: Font = body) -> void:
	var pos := Vector2(x, y)
	draw_string(font, pos + Vector2(0, 2), value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Color(Color.BLACK, opacity))
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Color(tint, opacity))


func _heading(region: String, location: String) -> void:
	draw_set_transform(Vector2(36, 28))
	var amber := Color(GOLD, opacity)
	draw_circle(Vector2(42, 5), 4, amber, true, -1, true)
	draw_polyline(ridge, amber, 2, true)
	draw_polyline(spur, amber, 1.4, true)
	draw_polyline(slope, amber, 1.4, true)
	draw_set_transform(Vector2.ZERO)
	_text(106, 46, region, 14, GOLD, digits)
	_text(34, 91, location, 40, PAPER, title)


func _prompt(x: float, y: float, key: String, action: String, tint := PAPER) -> float:
	var width := maxf(26, body.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14)
	draw_style_box(button if pad else keycap, Rect2(x, y - 18, width, 26))
	draw_string(body, Vector2(x, y - 1), key, HORIZONTAL_ALIGNMENT_CENTER, width, 14, Color(INK, opacity))
	x += width + 8
	_text(x, y, action, 16, tint)
	return x + body.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20


func _fade(alpha: float) -> void:
	if opacity == alpha:
		return
	opacity = alpha
	var style := button if pad else keycap
	style.bg_color.a = alpha
	style.border_color.a = alpha


func _draw() -> void:
	if get_tree().paused:
		_sheet()
		return
	if intro > 0:
		# Fade the lettering, key faces and their shadows together.
		_fade(smoothstep(0, 1, intro))
		draw_texture_rect(shade, Rect2(0, 0, 680, 320), false, Color(Color.WHITE, opacity))
		_heading("SIERRA NEVADA", "Granite Creek")
		_text(36, 122, "Cross the creek and climb to the overlook.", 18)
		var x := _prompt(36, 164, "RT" if pad else "W", "Drive")
		x = _prompt(x, 164, "A" if pad else "Space", "Brake")
		x = _prompt(x, 164, "RB" if pad else "C", "View")
		_prompt(x, 164, "Start" if pad else "Esc", "Pause")
		_fade(1.0)
	if feedback > 0 or not driver.in_cab:
		_instruments(driver.truck)


func _instruments(truck) -> void:
	var y := size.y - 40
	draw_set_transform(Vector2(0, size.y), 0, Vector2(1, -1))
	draw_texture_rect(shade, Rect2(0, 0, 580, 180), false)
	draw_set_transform(Vector2.ZERO)
	var mph := roundi(absf(truck.speed_mps) * 2.23694)
	_text(32, y, str(mph).lpad(2), 38, PAPER, digits)
	_text(86, y, "MPH", 14)
	draw_line(Vector2(132, y - 30), Vector2(132, y + 2), SILVER)
	_text(148, y - 3, truck.range_name, 30, GOLD, digits)
	draw_line(Vector2(230, y - 28), Vector2(230, y - 2), SILVER, 2)
	_axle(y - 28, "Front", truck.front_locked, truck.range_name != "2H")
	_axle(y - 2, "Rear", truck.rear_locked, true)


func _axle(y: float, axle: String, locked: bool, driven: bool) -> void:
	var tint := GOLD if locked else PAPER
	draw_line(Vector2(216, y), Vector2(244, y), tint, 2)
	draw_rect(Rect2(213, y - 7, 6, 14), tint, driven)
	draw_rect(Rect2(241, y - 7, 6, 14), tint, driven)
	draw_circle(Vector2(230, y), 5, tint, true, -1, true)
	if not locked:
		draw_circle(Vector2(230, y), 3, INK, true, -1, true)
	var state := "Locked" if locked else "Open"
	_text(260, y + 5, axle, 15, SILVER)
	_text(312, y + 5, state if driven else "Needs 4WD", 15, tint)


func _sheet() -> void:
	var done: bool = driver.finished
	draw_texture_rect(shade, Rect2(0, 0, 850, 320 if done else 560), false)
	_heading("GRANITE CREEK", "Overlook reached" if done else "Drive paused")
	var y := 144
	var x := 36.0
	if not done:
		_prompt(36, 134, "RT" if pad else "W", "Drive")
		_prompt(36, 172, "LT" if pad else "S", "Reverse")
		_prompt(36, 210, "Left stick" if pad else "A / D", "Steer")
		_prompt(36, 248, "A" if pad else "Space", "Brake")
		_prompt(248, 134, "RB" if pad else "C", "Cab / chase")
		_prompt(248, 172, "X" if pad else "F", "Range   2H / 4H / 4L")
		_prompt(248, 210, "D-pad left" if pad else "L", "Rear lock")
		_prompt(248, 248, "D-pad right" if pad else "H", "Front lock")
		y = 312
		x = _prompt(x, y, "Start" if pad else "Esc", "Resume", GOLD)
	draw_line(Vector2(36, y - 37), Vector2(476, y - 37), Color(GOLD, 0.65))
	x = _prompt(x, y, "Y" if pad else "R", "Retry", GOLD if done else PAPER)
	_prompt(x, y, "D-pad down" if pad else "G", "Recovery")
