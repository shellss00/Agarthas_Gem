class_name FallingRubble
extends Node2D
## Overhead loose crust rock that telegraphs with tremor/dust for 0.45s,
## then falls downward until settling on solid ground.

var world_map: Node
var tile_id: int = TileDefs.Id.CRUST_LOOSE_ROCK
var velocity_y: float = 0.0
var telegraph_timer: float = 0.45
var falling: bool = false
var origin_x: float = 0.0

func setup(p_world_map: Node, start_tile: Vector2i, p_tile_id: int) -> void:
	world_map = p_world_map
	tile_id = p_tile_id
	position = Vector2(start_tile.x * 16 + 8, start_tile.y * 16 + 8)
	origin_x = position.x

func _process(delta: float) -> void:
	if not falling:
		telegraph_timer -= delta
		position.x = origin_x + sin(telegraph_timer * 75.0) * 1.4
		queue_redraw()
		if telegraph_timer <= 0.0:
			position.x = origin_x
			falling = true
		return

	velocity_y = minf(velocity_y + 720.0 * delta, 360.0)
	position.y += velocity_y * delta

	var probe_tile := Vector2i(int(floor(position.x / 16.0)), int(floor((position.y + 8.0) / 16.0)))
	if world_map.has_method("get_fg_tile"):
		var below_id: int = world_map.get_fg_tile(probe_tile)
		if TileDefs.is_solid(below_id) or TileDefs.is_one_way(below_id):
			var settle_tile := Vector2i(probe_tile.x, probe_tile.y - 1)
			if world_map.get_fg_tile(settle_tile) == TileDefs.Id.AIR:
				world_map.set_fg_tile(settle_tile, tile_id)
			queue_free()

func _draw() -> void:
	var col := Color(0.56, 0.48, 0.40) if not falling else Color(0.48, 0.41, 0.34)
	draw_rect(Rect2(-8, -8, 16, 16), col)
	draw_rect(Rect2(-8, -8, 16, 16), Color(0.24, 0.20, 0.17), false, 1.0)
	draw_line(Vector2(-5, -5), Vector2(4, 4), Color(0.26, 0.22, 0.18), 1.0)
