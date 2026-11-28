extends Node2D
## Main playable scene for Agartha's Gem (Goals 1-6).
## Hosts Central Sun Eclipse Cycle, 4-direction WorldMap + Natural Liquids,
## Player, 32-slot Inventory + Vril Crafting, and Retro HUD.

@onready var world_map: WorldMap = $WorldMap
@onready var player: Player = $Player
@onready var hud_location: Label = $HUD/TopLeft/LocationLabel
@onready var hud_clock: Label = $HUD/TopRight/ClockLabel
@onready var sun_backdrop: Control = $BackdropLayer/CentralSunBackdrop

var eclipse_cycle: EclipseCycle
var inventory: InventorySystem
var inventory_ui: InventoryUI

func _ready() -> void:
	inventory = InventorySystem.new()
	inventory.name = "InventorySystem"
	add_child(inventory)

	eclipse_cycle = EclipseCycle.new()
	eclipse_cycle.name = "EclipseCycle"
	add_child(eclipse_cycle)
	eclipse_cycle.cycle_updated.connect(_on_cycle_updated)

	inventory_ui = InventoryUI.new()
	inventory_ui.name = "InventoryUI"
	$HUD.add_child(inventory_ui)
	inventory_ui.setup(inventory, player)

	GameManager.player_location_changed.connect(_on_player_location_changed)
	player.bind_systems(world_map, inventory)

func _on_player_location_changed(tile_pos: Vector2i, stratum: String, biome: String) -> void:
	hud_location.text = "AGARTHA'S GEM  |  (%d, %d)  |  %s\n%s  •  WASD/Space: Move  •  LMB: Mine  •  RMB/E: Place/Loot  •  Tab/I: Craft  •  G: Grapple  •  T: Time-Warp" % [
		tile_pos.x, tile_pos.y, stratum, biome
	]

func _on_cycle_updated(phase_name: String, t: float, is_eclipse: bool) -> void:
	hud_clock.text = "Central Sun: %s" % phase_name
	if sun_backdrop.has_method("update_cycle"):
		sun_backdrop.update_cycle(t, is_eclipse)
