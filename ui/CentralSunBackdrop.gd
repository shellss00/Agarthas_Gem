extends Control
## Draws the retro 16-bit Inner Earth sky gradient and Central Sun ("The Smoky God")
## in the Hollow Sky behind the world.

func _draw() -> void:
	var sz := get_viewport_rect().size
	# Deep Inner-Earth cavern sky bands (16-bit stepped palette)
	draw_rect(Rect2(0, 0, sz.x, sz.y * 0.30), Color(0.08, 0.10, 0.18))
	draw_rect(Rect2(0, sz.y * 0.30, sz.x, sz.y * 0.25), Color(0.12, 0.17, 0.26))
	draw_rect(Rect2(0, sz.y * 0.55, sz.x, sz.y * 0.45), Color(0.16, 0.22, 0.28))

	# Central Sun ("The Smoky God") glowing softly at upper center
	var sun_center := Vector2(sz.x * 0.5, sz.y * 0.27)
	draw_circle(sun_center, 58.0, Color(0.96, 0.78, 0.38, 0.12))
	draw_circle(sun_center, 36.0, Color(0.98, 0.84, 0.46, 0.24))
	draw_circle(sun_center, 20.0, Color(1.0, 0.92, 0.64, 0.85))
	draw_circle(sun_center, 13.0, Color(1.0, 0.98, 0.86, 0.96))
