class_name EclipseCycle
extends Node
## Goal 5: 20-minute Central Sun ("The Smoky God") & Total Eclipse cycle.
## - 0:00 - 12:00 Radiant Zenith (warm golden Inner Earth light)
## - 12:00 - 15:00 Amber Dusk (rich copper glow, rising bioluminescence)
## - 15:00 - 20:00 Total Eclipse (deep indigo sky, +1 bonus Vril Shard drops!)
## Press T anytime to fast-forward time 60x for quick testing!

signal cycle_updated(phase_name: String, normalized_time: float, is_eclipse: bool)

const ZENITH_END: float = 0.60   # 12 min / 20 min
const DUSK_END: float = 0.75     # 15 min / 20 min

var elapsed_sec: float = 0.0
var time_warp: bool = false
var canvas_modulate: CanvasModulate

func _ready() -> void:
	canvas_modulate = CanvasModulate.new()
	canvas_modulate.name = "EclipseModulate"
	canvas_modulate.color = Color(1.0, 0.98, 0.92)
	get_parent().call_deferred("add_child", canvas_modulate)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		time_warp = not time_warp

func _process(delta: float) -> void:
	var mult := 60.0 if time_warp else 1.0
	elapsed_sec = fmod(elapsed_sec + delta * mult, GameManager.CYCLE_DURATION_SEC)
	var t := elapsed_sec / GameManager.CYCLE_DURATION_SEC

	var target_col := Color(1.0, 0.98, 0.92)
	var phase := GameManager.SunPhase.ZENITH
	var phase_label := "Radiant Zenith"

	if t < ZENITH_END:
		phase = GameManager.SunPhase.ZENITH
		phase_label = "Radiant Zenith"
		target_col = Color(1.0, 0.98, 0.92)
	elif t < DUSK_END:
		phase = GameManager.SunPhase.DUSK
		phase_label = "Amber Dusk"
		var local := (t - ZENITH_END) / (DUSK_END - ZENITH_END)
		target_col = Color(1.0, 0.98, 0.92).lerp(Color(0.92, 0.62, 0.42), local)
	else:
		phase = GameManager.SunPhase.ECLIPSE
		phase_label = "TOTAL ECLIPSE (+Vril!)"
		var local := (t - DUSK_END) / (1.0 - DUSK_END)
		var depth := sin(local * PI)
		target_col = Color(0.55, 0.46, 0.70).lerp(Color(0.28, 0.28, 0.52), depth)

	if canvas_modulate:
		canvas_modulate.color = canvas_modulate.color.lerp(target_col, clampf(delta * 4.0, 0.0, 1.0))

	GameManager.set_sun_phase(phase)
	cycle_updated.emit(phase_label + (" [60x]" if time_warp else ""), t, phase == GameManager.SunPhase.ECLIPSE)
