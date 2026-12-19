extends RefCounted

const SHEET := Vector2(1088, 600)
const CYPRESS := Color("21372d")
const NAMES := ["Recovery", "Equipment delivery", "Hill climb", "Mud bog"]
const GOALS := [
	"Follow either trail and winch the pickup to the landing.",
	"Take either trail. Stop upright on the landing for 1 s to unload.",
	"Stay on Mud Cut and cross the flags upright with wheels on the ground.",
	"Stay in lane. No reversing. Cross upright on wheels within 20 s."
]


func _time(seconds: float) -> String:
	var ticks := roundi(seconds * 100)
	return "%02d:%02d.%02d" % [floori(ticks / 6000.0), floori(ticks / 100.0) % 60, ticks % 100]


func board(canvas, game, pad: bool) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.55))
	canvas.draw_set_transform((canvas.size - SHEET) / 2)
	canvas.draw_style_box(canvas.panel, Rect2(Vector2.ZERO, SHEET))
	canvas._text(Vector2(32, 36), "MUD COUNTY   /   CYPRESS CROSSING", 15, canvas.GREEN)
	canvas._text(Vector2(32, 80), "Weekend events", 36, canvas.SAND)
	for i in 12:
		var at := Vector2(356 + i * 18, 72)
		canvas.draw_line(at, at + Vector2(8, -16), canvas.ORANGE, 8)
	canvas._text(Vector2(886, 76), "LOCAL BEST", 16, canvas.GREEN, 160)

	for mode in NAMES.size():
		var y := 100 + mode * 80
		var selected: bool = mode == game.choice
		var ink: Color = canvas.PINE if selected else canvas.PAPER
		var tint: Color = canvas.PINE if selected else canvas.GREEN
		canvas.draw_rect(Rect2(24, y, 1040, 76), canvas.PAPER if selected else CYPRESS)
		if selected:
			canvas.draw_rect(Rect2(24, y, 8, 76), canvas.ORANGE)
		canvas._text(Vector2(48, y + 47), "%02d" % mode, 24, tint)
		canvas._text(Vector2(104, y + 30), NAMES[mode], 22, ink)
		canvas._text(Vector2(104, y + 59), GOALS[mode], 17, tint)
		var best: float = game.records.best(mode) if mode else 0.0
		var score := _time(best) if best > 0 else ("No time" if mode else "Untimed")
		canvas._text(Vector2(886, y + 46), score, 21, ink, 160)

	var eligible: bool = game.can_start_weekend()
	var status := "Ready   ·   The clock starts on throttle or movement."
	if not eligible:
		status = "Events locked   ·   Stop at Start with a fresh recovery and no cable."
	if game.notice != "":
		status = game.notice
	var ready: bool = eligible and game.notice == ""
	canvas._text(Vector2(32, 458), status, 18, canvas.GREEN if ready else canvas.AMBER)
	var tires := "Mud" if game.event_mud else "Stock"
	canvas._text(Vector2(816, 458), "Next run   ·   %s tires" % tires, 18, canvas.SAND)
	canvas._text(Vector2(32, 498), "Timed events   /   Fastest time wins. No map, winch or checkpoints.", 16, canvas.GREEN)
	canvas.draw_rect(Rect2(32, 520, 1024, 1), canvas.GREEN)
	var keys := "A / D   Select        T   Change tires        Esc / V   Close"
	if pad:
		keys = "D-pad left / right   Select        Y   Change tires        Start / D-pad up   Close"
	canvas._text(Vector2(32, 566), keys, 17)
	var action := "Start event" if game.choice else "Recovery"
	var enabled: bool = eligible or game.choice == 0
	canvas.draw_rect(Rect2(820, 536, 236, 48), canvas.ORANGE if enabled else CYPRESS)
	canvas._text(Vector2(820, 566), ("A" if pad else "Enter") + "   " + action,
			18, canvas.PINE if enabled else canvas.GREEN, 236)
	canvas.draw_set_transform(Vector2.ZERO)


func timer(canvas, game) -> void:
	var run = game.weekend
	canvas.draw_style_box(canvas.panel, Rect2(24, 24, 232, 80))
	canvas._text(Vector2(40, 50), NAMES[run.mode], 18, canvas.SAND)
	canvas._text(Vector2(40, 83), _time(run.elapsed), 28)
	canvas._text(Vector2(180, 81), "%d%%" % floori(run.progress * 100), 17, canvas.GREEN, 60)
	canvas.draw_rect(Rect2(40, 92, 200, 6), CYPRESS)
	canvas.draw_rect(Rect2(40, 92, 200 * run.progress, 6), canvas.ORANGE)


func objective(game) -> String:
	var run = game.weekend
	if run.state == "failed":
		return "Run failed   ·   " + run.reason
	if run.state == "complete":
		var result := "Pump unloaded" if run.mode == 1 else "Run complete"
		if game.new_best:
			return result + "   ·   New local best!"
		var best: float = game.records.best(run.mode)
		return result + ("   ·   Local best " + _time(best) if best > 0 else "")
	return GOALS[run.mode]
