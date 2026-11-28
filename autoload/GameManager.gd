extends Node
## Global state, strata constants, signal bus, display controls, and JSON save scaffolding
## for Agartha's Gem (Godot 4.7).

signal eclipse_phase_changed(phase_name: String)
signal world_ready(seed_value: int)
signal vitals_changed(hunger: float, hydration: float, rest: float)
signal player_location_changed(tile_pos: Vector2i, stratum: String, biome: String)

# Core World Dimensions (16x16 pixel tiles)
const TILE_SIZE: int = 24

# Default fast-gen playable size (expandable up to 2400x900 Large worlds)
var world_width: int = 640
var world_height: int = 300

# Proportional Vertical Strata Fractions (North = 0.0 / Upper Crust Ceiling -> South = 1.0 / Core Abyss)
const CEILING_END_RATIO: float = 0.22   # 0%  - 22%: Upper Crust Ceiling & Polar Breaches
const SKY_END_RATIO: float = 0.36       # 22% - 36%: Hollow Sky & Central Sun Canopy
const SURFACE_END_RATIO: float = 0.48   # 36% - 48%: Inner Surface (Shambhala, Fungal Forest, Fern Basin)
const CAVERN_END_RATIO: float = 0.76    # 48% - 76%: Crystal Caverns & Sunless Sea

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

func get_ceiling_end_y() -> int:
	return int(world_height * CEILING_END_RATIO)

func get_sky_end_y() -> int:
	return int(world_height * SKY_END_RATIO)

func get_surface_end_y() -> int:
	return int(world_height * SURFACE_END_RATIO)

func get_cavern_end_y() -> int:
	return int(world_height * CAVERN_END_RATIO)

func get_stratum_name(tile_y: int) -> String:
	if tile_y < get_ceiling_end_y():
		return "North: Upper Crust Ceiling"
	elif tile_y < get_sky_end_y():
		return "Hollow Sky & Central Sun"
	elif tile_y < get_surface_end_y():
		return "Inner Surface"
	elif tile_y < get_cavern_end_y():
		return "South: Crystal Caverns"
	return "Deep South: The Core Abyss"

func get_horizontal_biome(tile_x: int) -> String:
	var frac: float = float(tile_x) / float(maxi(1, world_width))
	if frac < 0.11 or frac > 0.89:
		return "Polar Breach Outpost"
	elif frac < 0.37:
		return "Bioluminescent Fungal Forest (West)"
	elif frac > 0.63:
		return "Prehistoric Fern Basin (East)"
	return "Shambhala Terraces (Center)"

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
