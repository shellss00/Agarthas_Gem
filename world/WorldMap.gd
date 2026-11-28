class_name WorldMap
extends Node2D
## Manages Foreground and Background TileMapLayers, seeded WorldGen,
## tile breaking/placing, and overhead loose-rock ceiling physics.

var bg_layer: TileMapLayer
var fg_layer: TileMapLayer
var world_gen: WorldGen
var spawn_world_pos: Vector2 = Vector2.ZERO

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

	build_new_world(GameManager.current_seed)

func build_new_world(p_seed: int) -> void:
	bg_layer.clear()
	fg_layer.clear()

	world_gen = WorldGen.new()
	world_gen.generate(GameManager.world_width, GameManager.world_height, p_seed)

	var w := world_gen.width
	var h := world_gen.height
	for y in range(h):
		var row_offset := y * w
		for x in range(w):
			var bg_id := world_gen.bg_grid[row_offset + x]
			if bg_id != TileDefs.Id.AIR:
				bg_layer.set_cell(Vector2i(x, y), 0, Vector2i(bg_id, 0))
			var fg_id := world_gen.fg_grid[row_offset + x]
			if fg_id != TileDefs.Id.AIR:
				fg_layer.set_cell(Vector2i(x, y), 0, Vector2i(fg_id, 0))

	spawn_world_pos = Vector2(world_gen.spawn_tile.x * 16 + 8, world_gen.spawn_tile.y * 16 + 8)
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

func set_bg_tile(t: Vector2i, tile_id: int) -> void:
	if not in_bounds(t):
		return
	world_gen.bg_grid[t.y * world_gen.width + t.x] = tile_id
	if tile_id == TileDefs.Id.AIR:
		bg_layer.erase_cell(t)
	else:
		bg_layer.set_cell(t, 0, Vector2i(tile_id, 0))

func mine_tile(t: Vector2i, mine_wall: bool = false) -> int:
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
	set_fg_tile(t, TileDefs.Id.AIR)
	return id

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
		# Cascade check upward in case a column of loose ceiling rock was undercut
		_check_overhead_rubble(Vector2i(above.x, above.y - 1))
