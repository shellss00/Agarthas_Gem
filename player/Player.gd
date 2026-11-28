class_name Player
extends CharacterBody2D
## HD Pixel-Art Inner Earth Explorer for Agartha's Gem.
## - Real luminous explorer sprite (player_explorer.png) with facing flip & walk bob
## - Guaranteed ground-snap spawn so player NEVER falls through the world
## - 4-direction N/S/E/W movement, swimming, Vril Grapple (G), mining/placing & chests

const MOVE_SPEED: float = 195.0
const ACCEL: float = 1350.0
const FRICTION: float = 1500.0
const GRAVITY: float = 920.0
const MAX_FALL_SPEED: float = 480.0
const JUMP_VELOCITY: float = -355.0
const REACH_TILES: float = 5.5
const GRAPPLE_RANGE: float = 280.0

var world_map: WorldMap
var inventory: InventorySystem
var sprite: Sprite2D
var facing: int = 1
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var walk_phase: float = 0.0
var in_water: bool = false
var magma_flash: float = 0.0

var grapple_active: bool = false
var grapple_anchor: Vector2 = Vector2.ZERO

var mining_target: Vector2i = Vector2i(-1, -1)
var mining_progress: float = 0.0
var hover_tile: Vector2i = Vector2i(-1, -1)
var hover_in_reach: bool = false
var place_as_wall: bool = false
var ui_blocks_input: bool = false

var cam: Camera2D
var last_reported_tile: Vector2i = Vector2i(-999, -999)

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 42)
	col.shape = shape
	col.position = Vector2(0, 3)
	add_child(col)

	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/player_explorer.png")
	sprite.scale = Vector2(0.88, 0.88)
	sprite.position = Vector2(0, -2)
	add_child(sprite)

	cam = Camera2D.new()
	cam.zoom = Vector2(1.25, 1.25)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	add_child(cam)
	cam.make_current()

func bind_systems(p_world_map: WorldMap, p_inventory: InventorySystem) -> void:
	world_map = p_world_map
	inventory = p_inventory
	var ts := float(GameManager.TILE_SIZE)

	# Scan straight down from spawn_tile to guarantee standing safely on solid ground!
	var sx := world_map.world_gen.spawn_tile.x
	var sy := world_map.world_gen.spawn_tile.y
	var ground_y := sy + 2
	for probe_y in range(maxi(10, sy - 6), world_map.world_gen.height - 5):
		if TileDefs.is_solid(world_map.get_fg_tile(Vector2i(sx, probe_y))):
			ground_y = probe_y
			break
	global_position = Vector2(sx * ts + ts * 0.5, ground_y * ts - 26.0)
	velocity = Vector2.ZERO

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
		elif kc == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/TitleScreen.tscn")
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
			inventory.toast_message.emit("Craft a Vril Grapple (Tab/I) to swing North into the ceiling!")
		return
	var ts := float(GameManager.TILE_SIZE)
	var target := get_global_mouse_position()
	var dir := (target - global_position).normalized()
	for step in range(1, int(GRAPPLE_RANGE / 10.0)):
		var probe := global_position + dir * float(step * 10)
		var pt := Vector2i(int(floor(probe.x / ts)), int(floor(probe.y / ts)))
		if TileDefs.is_solid(world_map.get_fg_tile(pt)):
			grapple_anchor = probe
			grapple_active = true
			return

func _physics_process(delta: float) -> void:
	var ts := float(GameManager.TILE_SIZE)
	magma_flash = maxf(0.0, magma_flash - delta)

	in_water = false
	if world_map and world_map.liquid_system:
		var feet_tile := Vector2i(int(floor(global_position.x / ts)), int(floor((global_position.y + 14.0) / ts)))
		var ltype := world_map.liquid_system.get_liquid_type(feet_tile)
		if ltype == LiquidSystem.LiquidType.WATER:
			in_water = true
		elif ltype == LiquidSystem.LiquidType.MAGMA:
			velocity.y = -290.0
			magma_flash = 0.45

	if grapple_active:
		var to_anchor := grapple_anchor - global_position
		if to_anchor.length() < 22.0 or Input.is_action_just_pressed("jump"):
			grapple_active = false
			velocity.y = JUMP_VELOCITY * 0.75
		else:
			velocity = to_anchor.normalized() * 340.0
		move_and_slide()
	else:
		var dir_x := Input.get_axis("move_west", "move_east")
		var max_spd := MOVE_SPEED * (0.72 if in_water else 1.0)
		if absf(dir_x) > 0.05:
			facing = 1 if dir_x > 0.0 else -1
			velocity.x = move_toward(velocity.x, dir_x * max_spd, ACCEL * delta)
			walk_phase += delta * 11.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
			walk_phase = 0.0

		if is_on_floor():
			coyote_timer = 0.12
		else:
			coyote_timer = maxf(0.0, coyote_timer - delta)

		if Input.is_action_just_pressed("jump"):
			jump_buffer = 0.12
		else:
			jump_buffer = maxf(0.0, jump_buffer - delta)

		if Input.is_action_just_pressed("move_south") and is_on_floor():
			position.y += 3.0

		if in_water:
			if Input.is_action_pressed("jump") or Input.is_action_pressed("move_north"):
				velocity.y = move_toward(velocity.y, -155.0, 620.0 * delta)
			else:
				velocity.y = minf(velocity.y + GRAVITY * 0.30 * delta, 130.0)
		else:
			if jump_buffer > 0.0 and coyote_timer > 0.0:
				velocity.y = JUMP_VELOCITY
				coyote_timer = 0.0
				jump_buffer = 0.0
			if not is_on_floor():
				velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

		move_and_slide()

	sprite.flip_h = (facing < 0)
	sprite.position.y = -2.0 + (sin(walk_phase) * 2.0 if is_on_floor() and absf(velocity.x) > 8.0 else 0.0)
	sprite.rotation = sin(walk_phase) * 0.05 if is_on_floor() and absf(velocity.x) > 8.0 else 0.0
	sprite.modulate = Color(1.0, 0.45, 0.35) if magma_flash > 0.0 else Color.WHITE

	if world_map:
		if not ui_blocks_input:
			_update_cursor_actions(delta)
		var cur_tile := Vector2i(int(floor(global_position.x / ts)), int(floor(global_position.y / ts)))
		if cur_tile != last_reported_tile:
			last_reported_tile = cur_tile
			GameManager.player_location_changed.emit(
				cur_tile,
				GameManager.get_stratum_name(cur_tile.y),
				GameManager.get_horizontal_biome(cur_tile.x)
			)

	queue_redraw()

func _update_cursor_actions(delta: float) -> void:
	var ts := float(GameManager.TILE_SIZE)
	var mouse_world := get_global_mouse_position()
	hover_tile = Vector2i(int(floor(mouse_world.x / ts)), int(floor(mouse_world.y / ts)))
	var tile_center := Vector2(hover_tile.x * ts + ts * 0.5, hover_tile.y * ts + ts * 0.5)
	hover_in_reach = (global_position.distance_to(tile_center) <= REACH_TILES * ts)

	if Input.is_action_just_pressed("place_interact") and inventory:
		var player_tile := Vector2i(int(floor(global_position.x / ts)), int(floor(global_position.y / ts)))
		if world_map.try_open_chest(player_tile, inventory) or (hover_in_reach and world_map.try_open_chest(hover_tile, inventory)):
			return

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
					var tile_rect := Rect2(hover_tile.x * ts, hover_tile.y * ts, ts, ts)
					var player_rect := Rect2(global_position + Vector2(-10, -18), Vector2(20, 42))
					if not TileDefs.is_solid(tid) or not tile_rect.intersects(player_rect):
						world_map.set_fg_tile(hover_tile, tid)
						inventory.consume_from_slot(inventory.selected_hotbar, 1)

func _draw() -> void:
	var ts := float(GameManager.TILE_SIZE)
	draw_circle(Vector2(-facing * 8, -4), 22.0, Color(0.28, 0.96, 0.88, 0.12))

	if grapple_active:
		draw_line(Vector2.ZERO, grapple_anchor - global_position, Color(0.32, 1.0, 0.85, 0.92), 2.5)
		draw_circle(grapple_anchor - global_position, 4.0, Color(0.86, 1.0, 0.94))

	if world_map and hover_tile.x >= 0 and not ui_blocks_input:
		var local_tl := Vector2(hover_tile.x * ts, hover_tile.y * ts) - global_position
		var box_col := Color(0.98, 0.88, 0.44, 0.92) if hover_in_reach else Color(0.90, 0.30, 0.35, 0.45)
		draw_rect(Rect2(local_tl, Vector2(ts, ts)), box_col, false, 1.5)
		if mining_progress > 0.0 and mining_target == hover_tile:
			var tid := world_map.get_fg_tile(hover_tile)
			var frac := clampf(mining_progress / maxf(0.1, TileDefs.get_hardness(tid)), 0.0, 1.0)
			draw_rect(Rect2(local_tl + Vector2(2, ts - 4), Vector2((ts - 4) * frac, 3)), Color(0.42, 1.0, 0.88))
