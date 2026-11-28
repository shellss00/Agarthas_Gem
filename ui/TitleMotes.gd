extends Control

func _draw() -> void:
	var parent_ctrl := get_parent()
	if not parent_ctrl or not ("motes" in parent_ctrl):
		return
	for m in parent_ctrl.motes:
		var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(float(m["phase"])))
		var col := Color(0.36, 0.98, 0.90, a) if m["cyan"] else Color(0.98, 0.84, 0.42, a)
		draw_circle(Vector2(float(m["x"]), float(m["y"])), float(m["r"]), col)
