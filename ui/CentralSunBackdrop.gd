extends Control
## Draws the 16-bit Inner Earth sky & Central Sun ("The Smoky God"),
## shifting dynamically between Radiant Zenith, Amber Dusk, and Total Eclipse.

var cycle_t: float = 0.0
var is_eclipse: bool = false

func update_cycle(t: float, eclipse_active: bool) -> void:
	cycle_t = t
	is_eclipse = eclipse_active
	queue_redraw()

func _draw() -> void:
	var sz := get_viewport_rect().size
	var top_col := Color(0.08, 0.10, 0.18)
	var mid_col := Color(0.12, 0.18, 0.28)
	var bot_col := Color(0.17, 0.24, 0.30)

	if cycle_t >= 0.60 and cycle_t < 0.75:
		# Amber Dusk
		top_col = Color(0.14, 0.08, 0.16)
		mid_col = Color(0.32, 0.16, 0.18)
		bot_col = Color(0.42, 0.24, 0.18)
	elif is_eclipse:
		# Total Eclipse
		top_col = Color(0.03, 0.03, 0.08)
		mid_col = Color(0.06, 0.05, 0.15)
		bot_col = Color(0.08, 0.09, 0.20)

	draw_rect(Rect2(0, 0, sz.x, sz.y * 0.32), top_col)
	draw_rect(Rect2(0, sz.y * 0.32, sz.x, sz.y * 0.26), mid_col)
	draw_rect(Rect2(0, sz.y * 0.58, sz.x, sz.y * 0.42), bot_col)

	var sun_center := Vector2(sz.x * 0.5, sz.y * 0.27)
	if is_eclipse:
		# Eclipsed Smoky God with glowing emerald-violet corona
		draw_circle(sun_center, 54.0, Color(0.28, 0.94, 0.76, 0.14))
		draw_circle(sun_center, 30.0, Color(0.54, 0.34, 0.96, 0.34))
		draw_circle(sun_center, 21.0, Color(0.45, 1.0, 0.85, 0.90))
		draw_circle(sun_center, 18.0, Color(0.04, 0.04, 0.10, 1.0))
	elif cycle_t >= 0.60:
		draw_circle(sun_center, 56.0, Color(0.98, 0.52, 0.22, 0.16))
		draw_circle(sun_center, 34.0, Color(1.0, 0.66, 0.28, 0.32))
		draw_circle(sun_center, 19.0, Color(1.0, 0.80, 0.44, 0.92))
	else:
		draw_circle(sun_center, 58.0, Color(0.96, 0.78, 0.38, 0.12))
		draw_circle(sun_center, 36.0, Color(0.98, 0.84, 0.46, 0.24))
		draw_circle(sun_center, 20.0, Color(1.0, 0.92, 0.64, 0.88))
		draw_circle(sun_center, 13.0, Color(1.0, 0.98, 0.86, 0.96))
