extends Node
## Global state, strata constants, signal bus, display controls, and JSON save scaffolding
## for Agartha's Gem (Godot 4.7).

signal eclipse_phase_changed(phase_name: String)
signal world_ready(seed_value: int)
signal vitals_changed(hunger: float, hydration: float, rest: float)

# Core World Dimensions (16x16 pixel tiles)
const TILE_SIZE: int = 16
const WORLD_WIDTH: int = 2400
const WORLD_HEIGHT: int = 900

# Vertical Strata Y-Bands (North = 0 / Upper Crust Ceiling -> South = WORLD_HEIGHT / Core Abyss)
const CEILING_END_Y: int = 198      # 0%  - 22%: Upper Crust Ceiling & Polar Breaches
const SKY_END_Y: int = 324          # 22% - 36%: Hollow Sky & Central Sun Canopy
const SURFACE_END_Y: int = 432      # 36% - 48%: Inner Surface (Shambhala, Fungal Forest, Fern Basin)
const CAVERN_END_Y: int = 684       # 48% - 76%: Crystal Caverns & Sunless Sea
const CORE_END_Y: int = 900         # 76% - 100%: The Core Abyss

# Central Sun & Eclipse Cycle (20 minutes total)
enum SunPhase { ZENITH, DUSK, ECLIPSE }
const CYCLE_DURATION_SEC: float = 1200.0

const SAVE_ROOT: String = "user://saves"
const SETTINGS_PATH: String = "user://settings.json"

var current_seed: int = 133742
var current_world_name: String = "Shambhala_01"
var current_sun_phase: SunPhase = SunPhase.ZENITH

var settings: Dictionary = {
	"fullscreen": true,
	"master_volume": 0.85,
	"pixel_perfect_camera": true,
}

func _ready() -> void:
	_ensure_save_dirs()
	load_settings()
	_apply_display_settings()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()

func toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_full := (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	settings["fullscreen"] = not is_full
	_apply_display_settings()
	save_settings()

func _apply_display_settings() -> void:
	if settings.get("fullscreen", true):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _ensure_save_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_ROOT + "/worlds")
	DirAccess.make_dir_recursive_absolute(SAVE_ROOT + "/characters")

func save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(settings, "	"))
		file.close()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for key in parsed.keys():
			settings[key] = parsed[key]

func get_stratum_name(tile_y: int) -> String:
	if tile_y < CEILING_END_Y:
		return "Upper Crust Ceiling (North)"
	elif tile_y < SKY_END_Y:
		return "Hollow Sky & Central Sun"
	elif tile_y < SURFACE_END_Y:
		return "Inner Surface — Shambhala"
	elif tile_y < CAVERN_END_Y:
		return "Crystal Caverns & Sunless Sea"
	return "The Core Abyss (South)"

func set_sun_phase(new_phase: SunPhase) -> void:
	if current_sun_phase == new_phase:
		return
	current_sun_phase = new_phase
	var label := "Zenith"
	match new_phase:
		SunPhase.DUSK:
			label = "Amber Dusk"
		SunPhase.ECLIPSE:
			label = "Total Eclipse"
	eclipse_phase_changed.emit(label)
