extends Node2D
## Main playable scene for Agartha's Gem (Goals 2 & 3).
## Hosts the Central Sun parallax backdrop, 4-direction WorldMap, Player, and Retro HUD.

@onready var world_map: WorldMap = $WorldMap
@onready var player: Player = $Player
@onready var hud_location: Label = $HUD/TopLeft/LocationLabel
@onready var hud_hotbar: Label = $HUD/BottomCenter/HotbarLabel
@onready var sun_backdrop: Control = $BackdropLayer/CentralSunBackdrop

func _ready() -> void:
	GameManager.player_location_changed.connect(_on_player_location_changed)
	player.hotbar_changed.connect(_on_hotbar_changed)
	player.bind_world(world_map)

func _on_player_location_changed(tile_pos: Vector2i, stratum: String, biome: String) -> void:
	hud_location.text = "AGARTHA'S GEM  |  Pos: (%d, %d)  |  %s\nBiome: %s  •  WASD/Space: Move  •  LMB: Mine (Shift=Wall)  •  RMB: Place  •  B: Wall Mode  •  1-6: Slot" % [
		tile_pos.x, tile_pos.y, stratum, biome
	]

func _on_hotbar_changed(slot_index: int, item_name: String) -> void:
	hud_hotbar.text = "[%d] %s   (Scroll or 1-6 to switch • F11 Fullscreen)" % [slot_index + 1, item_name]
