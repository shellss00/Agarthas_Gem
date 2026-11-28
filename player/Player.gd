class_name Player
extends CharacterBody2D
## 16-bit Inner Earth Explorer for Agartha's Gem.
## Supports East/West walking, North climbing via platforms, South digging/drop-through,
## cursor-targeted foreground & background mining/placing, and starter hotbar.

signal hotbar_changed(slot_index: int, item_name: String)

const MOVE_SPEED: float = 128.0
const ACCEL: float = 950.0
const FRICTION: float = 1050.0
const GRAVITY: float = 680.0
const MAX_FALL_SPEED: float = 340.0
const JUMP_VELOCITY: float = -245.0
const REACH_TILES: float = 5.5

var world_map: WorldMap
var facing: int = 1
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var walk_phase: float = 0.0

# Mining state
var mining_target: Vector2i = Vector2i(-1, -1)
var mining_progress: float = 0.0
var hover_tile: Vector2i = Vector2i(-1, -1)
var hover_in_reach: bool = false
var place_as_wall: bool = false

# Starter Goal 3 Hotbar (expanded into full 24-slot backpack in Goal 6)
var selected_slot: int = 0
var hotbar: Array[Dictionary] = [
	{"name": "Copper Pickaxe", "mode": "mine", "tile_id": TileDefs.Id.AIR},
	{"name": "Climb Platform (N)", "mode": "place", "tile_id": TileDefs.Id.PLATFORM_WOOD},
	{"name": "Inner Soil", "mode": "place", "tile_id": TileDefs.Id.DIRT},
	{"name": "Jade Brick", "mode": "place", "tile_id": TileDefs.Id.JADE_BRICK},
	{"name": "Glow-Cap Light", "mode": "place", "tile_id": TileDefs.Id.FUNGAL_CAP},
	{"name": "Cavern Stone", "mode": "place", "tile_id": TileDefs.Id.STONE},
]

var cam: Camera2D
var last_reported_tile: Vector2i = Vector2i(-999, -999)

func _ready() -> void:
	# Compact 12x24 pixel collision capsule for smooth 2-tile-tall tunnels
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 24)
	col.shape = shape
	col.position = Vector2(0, 4)
	add_child(col)

	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	add_child(cam)
	cam.make_current()

func bind_world(p_world_map: WorldMap) -> void:
	world_map = p_world_map
	global_position = world_map.spawn_world_pos
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = GameManager.world_width * GameManager.TILE_SIZE
	cam.limit_bottom = GameManager.world_height * GameManager.TILE_SIZE
	_emit_hotbar()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_6:
			selected_slot = kc - KEY_1
			_emit_hotbar()
		elif kc == KEY_B:
			place_as_wall = not place_as_wall
			_emit_hotbar()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			selected_slot = (selected_slot - 1 + hotbar.size()) % hotbar.size()
			_emit_hotbar()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			selected_slot = (selected_slot + 1) % hotbar.size()
			_emit_hotbar()

func _emit_hotbar() -> void:
	var item := hotbar[selected_slot]
	var suffix := " [BG Wall]" if (place_as_wall and item["mode"] == "place") else ""
	hotbar_changed.emit(selected_slot, str(item["name"]) + suffix)

func _physics_process(delta: float) -> void:
	# 1. East/West horizontal movement
	var dir_x := Input.get_axis("move_west", "move_east")
	if absf(dir_x) > 0.05:
		facing = 1 if dir_x > 0.0 else -1
		velocity.x = move_toward(velocity.x, dir_x * MOVE_SPEED, ACCEL * delta)
		walk_phase += delta * 12.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		walk_phase = 0.0

	# 2. Coyote time & Jump buffer (North ascent)
	if is_on_floor():
		coyote_timer = 0.11
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.12
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)

	# Drop through one-way platforms by pressing South (S / Down)
	if Input.is_action_just_pressed("move_south") and is_on_floor():
		position.y += 2.0

	if jump_buffer > 0.0 and coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		coyote_timer = 0.0
		jump_buffer = 0.0

	# Gravity
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

	move_and_slide()

	# 3. Cursor targeting, mining & placing
	if world_map:
		_update_cursor_actions(delta)
		var cur_tile := Vector2i(int(floor(global_position.x / 16.0)), int(floor(global_position.y / 16.0)))
		if cur_tile != last_reported_tile:
			last_reported_tile = cur_tile
			GameManager.player_location_changed.emit(
				cur_tile,
				GameManager.get_stratum_name(cur_tile.y),
				GameManager.get_horizontal_biome(cur_tile.x)
			)

	queue_redraw()

func _update_cursor_actions(delta: float) -> void:
	var mouse_world := get_global_mouse_position()
	hover_tile = Vector2i(int(floor(mouse_world.x / 16.0)), int(floor(mouse_world.y / 16.0)))
	var tile_center := Vector2(hover_tile.x * 16 + 8, hover_tile.y * 16 + 8)
	hover_in_reach = (global_position.distance_to(tile_center) <= REACH_TILES * 16.0)

	# Mining (Left-Click; hold Shift to mine Background Walls)
	if hover_in_reach and Input.is_action_pressed("mine"):
		var mine_wall := Input.is_key_pressed(KEY_SHIFT)
		var target_id := world_map.get_bg_tile(hover_tile) if mine_wall else world_map.get_fg_tile(hover_tile)
		var hardness := 0.35 if mine_wall else TileDefs.get_hardness(target_id)
		if target_id != TileDefs.Id.AIR and hardness > 0.0:
			if mining_target != hover_tile:
				mining_target = hover_tile
				mining_progress = 0.0
			mining_progress += delta
			if mining_progress >= hardness:
				world_map.mine_tile(hover_tile, mine_wall)
				mining_progress = 0.0
				mining_target = Vector2i(-1, -1)
		else:
			mining_progress = 0.0
	else:
		mining_progress = 0.0
		mining_target = Vector2i(-1, -1)

	# Placing (Right-Click / E)
	if hover_in_reach and Input.is_action_pressed("place_interact"):
		var item := hotbar[selected_slot]
		if item["mode"] == "place":
			var tid: int = int(item["tile_id"])
			if place_as_wall and tid != TileDefs.Id.PLATFORM_WOOD:
				if world_map.get_bg_tile(hover_tile) == TileDefs.Id.AIR:
					world_map.set_bg_tile(hover_tile, tid)
			else:
				if world_map.get_fg_tile(hover_tile) == TileDefs.Id.AIR:
					# Prevent trapping player inside solid tiles
					var tile_rect := Rect2(hover_tile.x * 16, hover_tile.y * 16, 16, 16)
					var player_rect := Rect2(global_position + Vector2(-6, -8), Vector2(12, 24))
					if not TileDefs.is_solid(tid) or not tile_rect.intersects(player_rect):
						world_map.set_fg_tile(hover_tile, tid)

func _draw() -> void:
	# Crisp 16-bit procedural explorer sprite
	var bob := sin(walk_phase) * 1.2 if is_on_floor() else 0.0
	# Cloak & body
	draw_rect(Rect2(-5, -2 + bob, 10, 12), Color(0.16, 0.56, 0.50))
	draw_rect(Rect2(-4, -1 + bob, 8, 10), Color(0.24, 0.72, 0.64))
	# Explorer head & hood
	draw_rect(Rect2(-4, -9 + bob, 8, 7), Color(0.92, 0.78, 0.64))
	draw_rect(Rect2(-5, -10 + bob, 10, 3), Color(0.84, 0.66, 0.28))
	# Eye facing direction
	var eye_x := 1 if facing > 0 else -3
	draw_rect(Rect2(eye_x, -7 + bob, 2, 2), Color(0.10, 0.12, 0.18))
	# Glowing Vril pack on back
	var pack_x := -7 if facing > 0 else 4
	draw_rect(Rect2(pack_x, 0 + bob, 3, 6), Color(0.45, 0.98, 0.85))
	# Boots
	var stride := sin(walk_phase) * 2.0
	draw_rect(Rect2(-4 + stride, 10, 3, 6), Color(0.32, 0.22, 0.15))
	draw_rect(Rect2(1 - stride, 10, 3, 6), Color(0.32, 0.22, 0.15))

	# Tile cursor highlight in world space (converted to local)
	if world_map and hover_tile.x >= 0:
		var local_tl := Vector2(hover_tile.x * 16, hover_tile.y * 16) - global_position
		var box_col := Color(0.96, 0.86, 0.42, 0.90) if hover_in_reach else Color(0.85, 0.28, 0.28, 0.45)
		draw_rect(Rect2(local_tl, Vector2(16, 16)), box_col, false, 1.0)
		if mining_progress > 0.0 and mining_target == hover_tile:
			var tid := world_map.get_fg_tile(hover_tile)
			var frac := clampf(mining_progress / maxf(0.1, TileDefs.get_hardness(tid)), 0.0, 1.0)
			draw_rect(Rect2(local_tl + Vector2(1, 13), Vector2(14 * frac, 2)), Color(0.45, 1.0, 0.85))
