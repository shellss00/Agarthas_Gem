class_name WorldMap
extends Node2D
## Manages Foreground/Background TileMapLayers, seeded WorldGen, LiquidSystem,
## bioluminescent tile glow halos, overhead falling rubble, and 6-slot Ruin Loot Chests.

var bg_layer: TileMapLayer
var fg_layer: TileMapLayer
var liquid_system: LiquidSystem
var glow_overlay: Node2D
var world_gen: WorldGen
var spawn_world_pos: Vector2 = Vector2.ZERO

# Chests keyed by Vector2i tile -> {"opened": bool, "loot": Array[Dictionary]}
var chests: Dictionary = {}

func _ready() -> void:
	bg_layer = TileMapLayer.new()
	bg_layer.name = "BackgroundLayer"
	bg_layer.tile_set = TileDefs.build_tileset(true)
	bg_layer.z_index = -2
	add_child(bg_layer)

	fg_layer = TileMapLayer.new()
	fg_layer.name = "ForegroundLayer"
	fg_layer.tile_set = TileDefs.build_tileset(false)
	fg_layer.z_index = 0
	add_child(fg_layer)

	liquid_system = LiquidSystem.new()
	liquid_system.name = "LiquidSystem"
	add_child(liquid_system)

	glow_overlay = Node2D.new()
	glow_overlay.name = "BiolumeOverlay"
	glow_overlay.z_index = 3
	glow_overlay.set_script(preload("res://world/BiolumeOverlay.gd"))
	add_child(glow_overlay)

	build_new_world(GameManager.current_seed)

func build_new_world(p_seed: int) -> void:
	bg_layer.clear()
	fg_layer.clear()
	chests.clear()

	world_gen = WorldGen.new()
	world_gen.generate(GameManager.world_width, GameManager.world_height, p_seed)
	liquid_system.initialize(world_gen.width, world_gen.height, self)

	var w := world_gen.width
	var h := world_gen.height
	for y in range(h):
		var row_offset := y * w
		for x in range(w):
			var bg_id := world_gen.bg_grid[row_offset + x]
			if bg_id != TileDefs.Id.AIR:
				bg_layer.set_cell(Vector2i(x, y), 0, Vector2i(bg_id, 0))
			var fg_id := world_gen.fg_grid[row_offset + x]
			if fg_id == TileDefs.Id.WATER_STILL:
				# Hand off water to the cellular LiquidSystem!
				world_gen.fg_grid[row_offset + x] = TileDefs.Id.AIR
				liquid_system.set_liquid(x, y, LiquidSystem.LiquidType.WATER, LiquidSystem.MAX_LEVEL)
			elif fg_id == TileDefs.Id.MAGMA_STILL:
				# Hand off magma to the cellular LiquidSystem!
				world_gen.fg_grid[row_offset + x] = TileDefs.Id.AIR
				liquid_system.set_liquid(x, y, LiquidSystem.LiquidType.MAGMA, LiquidSystem.MAX_LEVEL)
			elif fg_id != TileDefs.Id.AIR:
				fg_layer.set_cell(Vector2i(x, y), 0, Vector2i(fg_id, 0))

	# Populate Shambhala & Lemurian 6-slot Loot Chests with Ores, Vril & Rare Artifacts
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed + 777
	for idx in range(world_gen.chest_tiles.size()):
		var ct: Vector2i = world_gen.chest_tiles[idx]
		var art_id: String = ItemDefs.RARE_ARTIFACT_IDS[idx % ItemDefs.RARE_ARTIFACT_IDS.size()]
		chests[ct] = {
			"opened": false,
			"loot": [
				{"id": art_id, "count": 1},
				{"id": "vril_shard", "count": rng.randi_range(2, 4)},
				{"id": "copper_ore", "count": rng.randi_range(4, 8)},
				{"id": "orichalcum_ore", "count": rng.randi_range(1, 3)},
			],
		}

	var ts := float(GameManager.TILE_SIZE)
	spawn_world_pos = Vector2(world_gen.spawn_tile.x * ts + ts * 0.5, world_gen.spawn_tile.y * ts + ts * 0.5)
	_spawn_ambient_beings()
	if glow_overlay.has_method("bind_world"):
		glow_overlay.bind_world(self)
	GameManager.world_ready.emit(p_seed)

func in_bounds(t: Vector2i) -> bool:
	return t.x >= 0 and t.x < world_gen.width and t.y >= 0 and t.y < world_gen.height

func get_fg_tile(t: Vector2i) -> int:
	if not in_bounds(t):
		return TileDefs.Id.BEDROCK
	return world_gen.fg_grid[t.y * world_gen.width + t.x]

func get_bg_tile(t: Vector2i) -> int:
	if not in_bounds(t):
		return TileDefs.Id.AIR
	return world_gen.bg_grid[t.y * world_gen.width + t.x]

func set_fg_tile(t: Vector2i, tile_id: int) -> void:
	if not in_bounds(t):
		return
	world_gen.fg_grid[t.y * world_gen.width + t.x] = tile_id
	if tile_id == TileDefs.Id.AIR:
		fg_layer.erase_cell(t)
		_check_overhead_rubble(Vector2i(t.x, t.y - 1))
	else:
		fg_layer.set_cell(t, 0, Vector2i(tile_id, 0))
	# Wake natural cellular liquids around any broken or placed block!
	liquid_system.wake_around(t)

func set_bg_tile(t: Vector2i, tile_id: int) -> void:
	if not in_bounds(t):
		return
	world_gen.bg_grid[t.y * world_gen.width + t.x] = tile_id
	if tile_id == TileDefs.Id.AIR:
		bg_layer.erase_cell(t)
	else:
		bg_layer.set_cell(t, 0, Vector2i(tile_id, 0))

func mine_tile(t: Vector2i, mine_wall: bool = false, shatter_rubble: bool = false) -> int:
	if not in_bounds(t):
		return TileDefs.Id.AIR
	if mine_wall:
		var wall_id := get_bg_tile(t)
		if wall_id != TileDefs.Id.AIR and wall_id != TileDefs.Id.BEDROCK:
			set_bg_tile(t, TileDefs.Id.AIR)
			return wall_id
		return TileDefs.Id.AIR

	var id := get_fg_tile(t)
	if id == TileDefs.Id.AIR or TileDefs.get_hardness(id) < 0.0:
		return TileDefs.Id.AIR
	world_gen.fg_grid[t.y * world_gen.width + t.x] = TileDefs.Id.AIR
	fg_layer.erase_cell(t)
	liquid_system.wake_around(t)
	if not shatter_rubble:
		_check_overhead_rubble(Vector2i(t.x, t.y - 1))
	return id

func try_open_chest(t: Vector2i, inv: InventorySystem) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var probe := Vector2i(t.x + dx, t.y + dy)
			if chests.has(probe) and not chests[probe]["opened"]:
				chests[probe]["opened"] = true
				var names: Array[String] = []
				for entry in chests[probe]["loot"]:
					inv.add_item(str(entry["id"]), int(entry["count"]))
					names.append("%s x%d" % [ItemDefs.get_item(str(entry["id"]))["name"], int(entry["count"])])
				inv.toast_message.emit("Looted Chest: " + ", ".join(names))
				glow_overlay.queue_redraw()
				return true
	return false

func _check_overhead_rubble(above: Vector2i) -> void:
	if not in_bounds(above):
		return
	var id := get_fg_tile(above)
	if id == TileDefs.Id.CRUST_LOOSE_ROCK:
		world_gen.fg_grid[above.y * world_gen.width + above.x] = TileDefs.Id.AIR
		fg_layer.erase_cell(above)
		var rubble := FallingRubble.new()
		rubble.setup(self, above, id)
		add_child(rubble)
		_check_overhead_rubble(Vector2i(above.x, above.y - 1))

func _spawn_ambient_beings() -> void:
	for c in get_children():
		if c.name.begins_with("AmbientBeing_"):
			c.queue_free()
	var ts := float(GameManager.TILE_SIZE)
	var cx := world_gen.spawn_tile.x
	var sy := world_gen.spawn_tile.y

	var oracle := Sprite2D.new()
	oracle.name = "AmbientBeing_Oracle"
	oracle.texture = load("res://assets/sprites/beings/cosmic_oracle.png")
	oracle.position = Vector2((cx + 5) * ts, (sy - 1) * ts)
	oracle.scale = Vector2(0.75, 0.75)
	oracle.z_index = 1
	add_child(oracle)

	var fox := Sprite2D.new()
	fox.name = "AmbientBeing_Fox"
	fox.texture = load("res://assets/sprites/artifacts/cosmic_fox.png")
	fox.position = Vector2((cx - 4) * ts, (sy + 1) * ts)
	fox.scale = Vector2(0.85, 0.85)
	fox.z_index = 1
	add_child(fox)
