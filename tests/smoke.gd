extends SceneTree


func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	var course := main.get_node("Course")
	var start: Vector3 = course.point_at(0.0)
	var end: Vector3 = course.point_at(1.0)
	if not (start.distance_to(end) > 15.0):
		push_error("Unexpected course endpoints")
		quit(1)
		return
	if not root.get_camera_3d() or course.get_child_count() == 0:
		push_error("Course or active camera missing")
		quit(1)
		return
	quit(0)
