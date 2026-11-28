extends Control
## Atmospheric HD Inner Earth sky backdrop reacting dynamically to Zenith, Dusk & Total Eclipse.

var bg_tex: Texture2D
var cycle_t: float = 0.0
var is_eclipse: bool = false

func _ready() -> void:
	bg_tex = load("res://assets/sprites/title_bg.png")

func update_cycle(t: float, eclipse_active: bool) -> void:
	cycle_t = t
	is_eclipse = eclipse_active
	queue_redraw()

func _draw() -> void:
	var sz := get_viewport_rect().size
	var tint := Color(0.52, 0.58, 0.72, 0.48)
	var base_sky := Color(0.05, 0.07, 0.16)

	if cycle_t >= 0.60 and cycle_t < 0.75:
		base_sky = Color(0.12, 0.06, 0.14)
		tint = Color(0.85, 0.50, 0.36, 0.42)
	elif is_eclipse:
		base_sky = Color(0.02, 0.02, 0.07)
		tint = Color(0.32, 0.28, 0.62, 0.36)

	draw_rect(Rect2(Vector2.ZERO, sz), base_sky)
	if bg_tex:
		draw_texture_rect(bg_tex, Rect2(Vector2.ZERO, sz), false, tint)

	var sun_center := Vector2(sz.x * 0.5, sz.y * 0.24)
	if is_eclipse:
		draw_circle(sun_center, 86.0, Color(0.28, 0.94, 0.80, 0.14))
		draw_circle(sun_center, 46.0, Color(0.56, 0.34, 0.98, 0.32))
		draw_circle(sun_center, 30.0, Color(0.45, 1.0, 0.88, 0.92))
		draw_circle(sun_center, 25.0, Color(0.03, 0.03, 0.09, 1.0))
	elif cycle_t >= 0.60:
		draw_circle(sun_center, 84.0, Color(1.0, 0.52, 0.22, 0.16))
		draw_circle(sun_center, 48.0, Color(1.0, 0.68, 0.28, 0.30))
		draw_circle(sun_center, 26.0, Color(1.0, 0.82, 0.46, 0.90))
	else:
		draw_circle(sun_center, 92.0, Color(0.98, 0.82, 0.42, 0.14))
		draw_circle(sun_center, 52.0, Color(0.45, 0.98, 0.80, 0.20))
		draw_circle(sun_center, 28.0, Color(1.0, 0.94, 0.66, 0.88))
