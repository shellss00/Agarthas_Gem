class_name FallingRubble
extends Node2D
## Overhead loose crust rock that telegraphs for 0.45s, then drops until settling.

var world_map: Node
var tile_id: int = TileDefs.Id.CRUST_LOOSE_ROCK
var velocity_y: float = 0.0
var telegraph_timer: float = 0.45
var falling: bool = false
var origin_x: float = 0.0

func setup(p_world_map: Node, start_tile: Vector2i, p_tile_id: int) -> void:
	world_map = p_world_map
	tile_id = p_tile_id
	var ts := float(GameManager.TILE_SIZE)
	position = Vector2(start_tile.x * ts + ts * 0.5, start_tile.y * ts + ts * 0.5)
	origin_x = position.x

func _process(delta: float) -> void:
	var ts := float(GameManager.TILE_SIZE)
	if not falling:
		telegraph_timer -= delta
		position.x = origin_x + sin(telegraph_timer * 75.0) * 1.8
		queue_redraw()
		if telegraph_timer <= 0.0:
			position.x = origin_x
			falling = true
		return

	velocity_y = minf(velocity_y + 820.0 * delta, 420.0)
	position.y += velocity_y * delta

	var probe_tile := Vector2i(int(floor(position.x / ts)), int(floor((position.y + ts * 0.5) / ts)))
	if world_map.has_method("get_fg_tile"):
		var below_id: int = world_map.get_fg_tile(probe_tile)
		if TileDefs.is_solid(below_id) or TileDefs.is_one_way(below_id):
			var settle_tile := Vector2i(probe_tile.x, probe_tile.y - 1)
			if world_map.get_fg_tile(settle_tile) == TileDefs.Id.AIR:
				world_map.set_fg_tile(settle_tile, tile_id)
			queue_free()

func _draw() -> void:
	var h := float(GameManager.TILE_SIZE) * 0.5
	var col := Color(0.42, 0.36, 0.46) if not falling else Color(0.32, 0.28, 0.38)
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), col)
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), Color(0.18, 0.15, 0.24), false, 1.5)
	draw_line(Vector2(-h + 4, -h + 4), Vector2(h - 4, h - 4), Color(0.20, 0.17, 0.26), 1.5)
