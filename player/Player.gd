class_name Player
extends CharacterBody2D
## 16-bit Inner Earth Explorer for Agartha's Gem (Goals 3, 4, 5 & 6).
## - 4-direction N/S/E/W movement, swimming in flowing water, magma heat bounce
## - Cursor mining/placing synced to 32-slot InventorySystem (+1 Vril during Eclipse!)
## - Vril Grapple beam (press G or use from hotbar) for ascending North into the ceiling
## - Interactive Shambhala Loot Chest opening (E / Right-Click)

const MOVE_SPEED: float = 128.0
const ACCEL: float = 950.0
const FRICTION: float = 1050.0
const GRAVITY: float = 680.0
const MAX_FALL_SPEED: float = 340.0
const JUMP_VELOCITY: float = -245.0
const REACH_TILES: float = 5.5
const GRAPPLE_RANGE: float = 176.0

var world_map: WorldMap
var inventory: InventorySystem
var facing: int = 1
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var walk_phase: float = 0.0
var in_water: bool = false
var magma_flash: float = 0.0

# Vril Grapple state
var grapple_active: bool = false
var grapple_anchor: Vector2 = Vector2.ZERO

# Mining & cursor state
var mining_target: Vector2i = Vector2i(-1, -1)
var mining_progress: float = 0.0
var hover_tile: Vector2i = Vector2i(-1, -1)
var hover_in_reach: bool = false
var place_as_wall: bool = false
var ui_blocks_input: bool = false

var cam: Camera2D
var last_reported_tile: Vector2i = Vector2i(-999, -999)

func _ready() -> void:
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

func bind_systems(p_world_map: WorldMap, p_inventory: InventorySystem) -> void:
	world_map = p_world_map
	inventory = p_inventory
	global_position = world_map.spawn_world_pos
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = GameManager.world_width * GameManager.TILE_SIZE
	cam.limit_bottom = GameManager.world_height * GameManager.TILE_SIZE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_8 and inventory:
			inventory.select_hotbar(kc - KEY_1)
		elif kc == KEY_B:
			place_as_wall = not place_as_wall
			if inventory:
				inventory.toast_message.emit("Wall Placement Mode: " + ("ON" if place_as_wall else "OFF"))
		elif kc == KEY_G:
			_try_fire_grapple()
	elif event is InputEventMouseButton and event.pressed and not ui_blocks_input and inventory:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			inventory.select_hotbar((inventory.selected_hotbar - 1 + InventorySystem.HOTBAR_SIZE) % InventorySystem.HOTBAR_SIZE)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			inventory.select_hotbar((inventory.selected_hotbar + 1) % InventorySystem.HOTBAR_SIZE)

func _try_fire_grapple() -> void:
	if grapple_active:
		grapple_active = false
		return
	if not inventory or not inventory.has_item("vril_grapple"):
		if inventory:
			inventory.toast_message.emit("Craft a Vril Grapple (Tab/I) to climb North into the ceiling!")
		return
	var target := get_global_mouse_position()
	var dir := (target - global_position).normalized()
	for step in range(1, int(GRAPPLE_RANGE / 8.0)):
		var probe := global_position + dir * float(step * 8)
		var pt := Vector2i(int(floor(probe.x / 16.0)), int(floor(probe.y / 16.0)))
		if TileDefs.is_solid(world_map.get_fg_tile(pt)):
			grapple_anchor = probe
			grapple_active = true
			return

func _physics_process(delta: float) -> void:
	magma_flash = maxf(0.0, magma_flash - delta)

	# Check liquid immersion (Goal 4 swimming & magma bounce)
	in_water = false
	if world_map and world_map.liquid_system:
		var feet_tile := Vector2i(int(floor(global_position.x / 16.0)), int(floor((global_position.y + 8.0) / 16.0)))
		var ltype := world_map.liquid_system.get_liquid_type(feet_tile)
		if ltype == LiquidSystem.LiquidType.WATER:
			in_water = true
		elif ltype == LiquidSystem.LiquidType.MAGMA:
			velocity.y = -210.0
			magma_flash = 0.45

	if grapple_active:
		var to_anchor := grapple_anchor - global_position
		if to_anchor.length() < 16.0 or Input.is_action_just_pressed("jump"):
			grapple_active = false
			velocity.y = JUMP_VELOCITY * 0.75
		else:
			velocity = to_anchor.normalized() * 240.0
		move_and_slide()
	else:
		var dir_x := Input.get_axis("move_west", "move_east")
		var max_spd := MOVE_SPEED * (0.72 if in_water else 1.0)
		if absf(dir_x) > 0.05:
			facing = 1 if dir_x > 0.0 else -1
			velocity.x = move_toward(velocity.x, dir_x * max_spd, ACCEL * delta)
			walk_phase += delta * 12.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
			walk_phase = 0.0

		if is_on_floor():
			coyote_timer = 0.11
		else:
			coyote_timer = maxf(0.0, coyote_timer - delta)

		if Input.is_action_just_pressed("jump"):
			jump_buffer = 0.12
		else:
			jump_buffer = maxf(0.0, jump_buffer - delta)

		if Input.is_action_just_pressed("move_south") and is_on_floor():
			position.y += 2.0

		if in_water:
			if Input.is_action_pressed("jump") or Input.is_action_pressed("move_north"):
				velocity.y = move_toward(velocity.y, -110.0, 480.0 * delta)
			else:
				velocity.y = minf(velocity.y + GRAVITY * 0.32 * delta, 95.0)
		else:
			if jump_buffer > 0.0 and coyote_timer > 0.0:
				velocity.y = JUMP_VELOCITY
				coyote_timer = 0.0
				jump_buffer = 0.0
			if not is_on_floor():
				velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

		move_and_slide()

	if world_map:
		if not ui_blocks_input:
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

	# Chest interaction (E or Right-Click near chest)
	if Input.is_action_just_pressed("place_interact") and inventory:
		var player_tile := Vector2i(int(floor(global_position.x / 16.0)), int(floor(global_position.y / 16.0)))
		if world_map.try_open_chest(player_tile, inventory) or (hover_in_reach and world_map.try_open_chest(hover_tile, inventory)):
			return

	# Mining (Left-Click; hold Shift to mine Background Walls)
	if hover_in_reach and Input.is_action_pressed("mine"):
		var mine_wall := Input.is_key_pressed(KEY_SHIFT)
		var target_id := world_map.get_bg_tile(hover_tile) if mine_wall else world_map.get_fg_tile(hover_tile)
		var hardness := 0.35 if mine_wall else TileDefs.get_hardness(target_id)
		if target_id != TileDefs.Id.AIR and hardness > 0.0:
			if mining_target != hover_tile:
				mining_target = hover_tile
				mining_progress = 0.0
			var power := inventory.get_best_mine_power() if inventory else 1.0
			mining_progress += delta * power
			if mining_progress >= hardness:
				var shatter := inventory.has_rubble_shatter_drill() if inventory else false
				var mined_id := world_map.mine_tile(hover_tile, mine_wall, shatter)
				if mined_id != TileDefs.Id.AIR and inventory:
					var drop_id := ItemDefs.tile_to_drop_item(mined_id)
					if drop_id != "":
						var qty := 1
						# Eclipse bonus for Vril Crystals!
						if drop_id == "vril_shard" and GameManager.current_sun_phase == GameManager.SunPhase.ECLIPSE:
							qty = 2
							inventory.toast_message.emit("Eclipse Surge! +2 Raw Vril Shards")
						inventory.add_item(drop_id, qty)
				mining_progress = 0.0
				mining_target = Vector2i(-1, -1)
		else:
			mining_progress = 0.0
	else:
		mining_progress = 0.0
		mining_target = Vector2i(-1, -1)

	# Placing or Grapple use (Right-Click)
	if hover_in_reach and Input.is_action_pressed("place_interact") and inventory:
		var slot := inventory.get_selected_slot()
		if slot.is_empty():
			return
		var item_id := str(slot["id"])
		var info := ItemDefs.get_item(item_id)
		if info.get("type", "") == "grapple" and Input.is_action_just_pressed("place_interact"):
			_try_fire_grapple()
			return
		if info.get("type", "") == "block":
			var tid: int = int(info["tile_id"])
			if place_as_wall and tid != TileDefs.Id.PLATFORM_WOOD:
				if world_map.get_bg_tile(hover_tile) == TileDefs.Id.AIR:
					world_map.set_bg_tile(hover_tile, tid)
					inventory.consume_from_slot(inventory.selected_hotbar, 1)
			else:
				if world_map.get_fg_tile(hover_tile) == TileDefs.Id.AIR:
					var tile_rect := Rect2(hover_tile.x * 16, hover_tile.y * 16, 16, 16)
					var player_rect := Rect2(global_position + Vector2(-6, -8), Vector2(12, 24))
					if not TileDefs.is_solid(tid) or not tile_rect.intersects(player_rect):
						world_map.set_fg_tile(hover_tile, tid)
						inventory.consume_from_slot(inventory.selected_hotbar, 1)

func _draw() -> void:
	# Vril Grapple beam
	if grapple_active:
		draw_line(Vector2.ZERO, grapple_anchor - global_position, Color(0.32, 1.0, 0.80, 0.92), 2.0)
		draw_circle(grapple_anchor - global_position, 3.0, Color(0.86, 1.0, 0.94))

	var bob := sin(walk_phase) * 1.2 if is_on_floor() else 0.0
	var tint := Color(1.0, 0.45, 0.35) if magma_flash > 0.0 else Color.WHITE
	draw_rect(Rect2(-5, -2 + bob, 10, 12), Color(0.16, 0.56, 0.50) * tint)
	draw_rect(Rect2(-4, -1 + bob, 8, 10), Color(0.24, 0.72, 0.64) * tint)
	draw_rect(Rect2(-4, -9 + bob, 8, 7), Color(0.92, 0.78, 0.64) * tint)
	draw_rect(Rect2(-5, -10 + bob, 10, 3), Color(0.84, 0.66, 0.28) * tint)
	var eye_x := 1 if facing > 0 else -3
	draw_rect(Rect2(eye_x, -7 + bob, 2, 2), Color(0.10, 0.12, 0.18))
	var pack_x := -7 if facing > 0 else 4
	draw_rect(Rect2(pack_x, 0 + bob, 3, 6), Color(0.45, 0.98, 0.85))
	var stride := sin(walk_phase) * 2.0
	draw_rect(Rect2(-4 + stride, 10, 3, 6), Color(0.32, 0.22, 0.15))
	draw_rect(Rect2(1 - stride, 10, 3, 6), Color(0.32, 0.22, 0.15))

	if world_map and hover_tile.x >= 0 and not ui_blocks_input:
		var local_tl := Vector2(hover_tile.x * 16, hover_tile.y * 16) - global_position
		var box_col := Color(0.96, 0.86, 0.42, 0.90) if hover_in_reach else Color(0.85, 0.28, 0.28, 0.45)
		draw_rect(Rect2(local_tl, Vector2(16, 16)), box_col, false, 1.0)
		if mining_progress > 0.0 and mining_target == hover_tile:
			var tid := world_map.get_fg_tile(hover_tile)
			var frac := clampf(mining_progress / maxf(0.1, TileDefs.get_hardness(tid)), 0.0, 1.0)
			draw_rect(Rect2(local_tl + Vector2(1, 13), Vector2(14 * frac, 2)), Color(0.45, 1.0, 0.85))
