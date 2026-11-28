class_name LiquidSystem
extends Node2D
## Goal 4: Terraria-style cellular liquid physics engine with volume conservation.
## - Breaking any block beneath or beside a pond/lake drains and spreads liquid naturally.
## - Water + Magma contact solidifies into Core Obsidian with a steam flash.
## - Uses an active-cell queue for smooth 60 FPS simulation.

enum LiquidType { NONE = 0, WATER = 1, MAGMA = 2 }

const MAX_LEVEL: int = 255
const MIN_LEVEL: int = 6
const TICK_INTERVAL: float = 0.05
const MAX_CELLS_PER_TICK: int = 420

var width: int = 0
var height: int = 0
var world_map: Node

var liquid_type: PackedByteArray
var liquid_level: PackedByteArray
var active_set: Dictionary = {}
var reaction_flashes: Array[Dictionary] = []
var tick_accum: float = 0.0

func initialize(w: int, h: int, p_world_map: Node) -> void:
	width = w
	height = h
	world_map = p_world_map
	liquid_type = PackedByteArray()
	liquid_level = PackedByteArray()
	liquid_type.resize(width * height)
	liquid_level.resize(width * height)
	liquid_type.fill(LiquidType.NONE)
	liquid_level.fill(0)
	active_set.clear()
	reaction_flashes.clear()
	z_index = 2

func set_liquid(x: int, y: int, ltype: int, level: int = MAX_LEVEL) -> void:
	if x < 1 or x >= width - 1 or y < 3 or y >= height - 3:
		return
	var idx := y * width + x
	if level < MIN_LEVEL or ltype == LiquidType.NONE:
		liquid_type[idx] = LiquidType.NONE
		liquid_level[idx] = 0
	else:
		liquid_type[idx] = ltype
		liquid_level[idx] = clampi(level, 0, MAX_LEVEL)
	wake_around(Vector2i(x, y))

func get_liquid_type(t: Vector2i) -> int:
	if t.x < 0 or t.x >= width or t.y < 0 or t.y >= height:
		return LiquidType.NONE
	return liquid_type[t.y * width + t.x]

func get_liquid_level(t: Vector2i) -> int:
	if t.x < 0 or t.x >= width or t.y < 0 or t.y >= height:
		return 0
	return liquid_level[t.y * width + t.x]

func wake_around(t: Vector2i) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := t.x + dx
			var ny := t.y + dy
			if nx >= 1 and nx < width - 1 and ny >= 3 and ny < height - 3:
				active_set[ny * width + nx] = true

func _is_blocked(x: int, y: int) -> bool:
	var tid: int = world_map.get_fg_tile(Vector2i(x, y))
	return TileDefs.is_solid(tid)

func _process(delta: float) -> void:
	if reaction_flashes.size() > 0:
		for i in range(reaction_flashes.size() - 1, -1, -1):
			reaction_flashes[i]["t"] -= delta
			if reaction_flashes[i]["t"] <= 0.0:
				reaction_flashes.remove_at(i)
		queue_redraw()

	tick_accum += delta
	if tick_accum < TICK_INTERVAL:
		return
	tick_accum = 0.0

	if active_set.is_empty():
		return

	var batch: Array = active_set.keys()
	var processed := 0
	var next_active: Dictionary = {}

	# Process bottom-up slightly faster for crisp waterfall draining
	for raw_idx in batch:
		active_set.erase(raw_idx)
		var idx: int = int(raw_idx)
		var lvl: int = liquid_level[idx]
		var ltype: int = liquid_type[idx]
		if ltype == LiquidType.NONE or lvl < MIN_LEVEL:
			liquid_type[idx] = LiquidType.NONE
			liquid_level[idx] = 0
			continue

		var x: int = idx % width
		var y: int = idx / width

		# If a solid block was placed over liquid, clear it
		if _is_blocked(x, y):
			liquid_type[idx] = LiquidType.NONE
			liquid_level[idx] = 0
			continue

		var moved := false

		# 1. Gravity flow downward (South)
		var by := y + 1
		if by < height - 3 and not _is_blocked(x, by):
			var bidx := by * width + x
			var btype: int = liquid_type[bidx]
			var blvl: int = liquid_level[bidx]
			if btype != LiquidType.NONE and btype != ltype:
				_trigger_obsidian_reaction(x, by, idx, bidx)
				moved = true
			elif blvl < MAX_LEVEL:
				var transfer := mini(lvl, MAX_LEVEL - blvl)
				if transfer > 0:
					liquid_type[bidx] = ltype
					liquid_level[bidx] = blvl + transfer
					lvl -= transfer
					liquid_level[idx] = lvl
					if lvl < MIN_LEVEL:
						liquid_type[idx] = LiquidType.NONE
						liquid_level[idx] = 0
					moved = true
					_mark_neighbors(next_active, x, by)

		# 2. Lateral spreading & equalization (East / West)
		if lvl >= MIN_LEVEL:
			var dirs := [-1, 1] if ((x + y) % 2 == 0) else [1, -1]
			for dx in dirs:
				var nx: int = x + dx
				if nx < 1 or nx >= width - 1 or _is_blocked(nx, y):
					continue
				var nidx := y * width + nx
				var ntype: int = liquid_type[nidx]
				var nlvl: int = liquid_level[nidx]
				if ntype != LiquidType.NONE and ntype != ltype:
					_trigger_obsidian_reaction(nx, y, idx, nidx)
					moved = true
					break
				elif nlvl + 2 < lvl:
					var flow := maxi(1, (lvl - nlvl) / 3)
					liquid_type[nidx] = ltype
					liquid_level[nidx] = nlvl + flow
					lvl -= flow
					liquid_level[idx] = lvl
					moved = true
					_mark_neighbors(next_active, nx, y)

		if moved:
			_mark_neighbors(next_active, x, y)

		processed += 1
		if processed >= MAX_CELLS_PER_TICK:
			break

	for k in next_active.keys():
		active_set[k] = true

	queue_redraw()

func _mark_neighbors(dict: Dictionary, x: int, y: int) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := x + dx
			var ny := y + dy
			if nx >= 1 and nx < width - 1 and ny >= 3 and ny < height - 3:
				dict[ny * width + nx] = true

func _trigger_obsidian_reaction(ox: int, oy: int, idx_a: int, idx_b: int) -> void:
	liquid_type[idx_a] = LiquidType.NONE
	liquid_level[idx_a] = 0
	liquid_type[idx_b] = LiquidType.NONE
	liquid_level[idx_b] = 0
	world_map.set_fg_tile(Vector2i(ox, oy), TileDefs.Id.OBSIDIAN)
	reaction_flashes.append({"pos": Vector2(ox * GameManager.TILE_SIZE + GameManager.TILE_SIZE / 2, oy * GameManager.TILE_SIZE + GameManager.TILE_SIZE / 2), "t": 0.35})

func _draw() -> void:
	# Only draw liquids inside the active camera viewport for crisp 60 FPS rendering
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	var half_vp := get_viewport_rect().size * 0.5 + Vector2(64, 64)
	var center := cam.get_screen_center_position()
	var min_x := clampi(int(floor((center.x - half_vp.x) / float(GameManager.TILE_SIZE))), 0, width - 1)
	var max_x := clampi(int(ceil((center.x + half_vp.x) / float(GameManager.TILE_SIZE))), 0, width - 1)
	var min_y := clampi(int(floor((center.y - half_vp.y) / float(GameManager.TILE_SIZE))), 0, height - 1)
	var max_y := clampi(int(ceil((center.y + half_vp.y) / float(GameManager.TILE_SIZE))), 0, height - 1)

	for y in range(min_y, max_y + 1):
		var row := y * width
		for x in range(min_x, max_x + 1):
			var idx := row + x
			var ltype := liquid_type[idx]
			if ltype == LiquidType.NONE:
				continue
			var lvl := liquid_level[idx]
			if lvl < MIN_LEVEL:
				continue
			var frac := clampf(float(lvl) / float(MAX_LEVEL), 0.15, 1.0)
			# Fill full height if liquid is falling from directly above (smooth waterfall!)
			if y > 0 and liquid_type[(y - 1) * width + x] == ltype and liquid_level[(y - 1) * width + x] >= MIN_LEVEL:
				frac = 1.0
			var h_px := maxf(2.0, round(frac * float(GameManager.TILE_SIZE)))
			var top_y := y * float(GameManager.TILE_SIZE) + (float(GameManager.TILE_SIZE) - h_px)
			if ltype == LiquidType.WATER:
				draw_rect(Rect2(x * float(GameManager.TILE_SIZE), top_y, float(GameManager.TILE_SIZE), h_px), Color(0.14, 0.56, 0.88, 0.72))
				if frac < 0.99:
					draw_rect(Rect2(x * float(GameManager.TILE_SIZE), top_y, float(GameManager.TILE_SIZE), 2.0), Color(0.56, 0.88, 1.0, 0.88))
			else:
				draw_rect(Rect2(x * float(GameManager.TILE_SIZE), top_y, float(GameManager.TILE_SIZE), h_px), Color(0.96, 0.34, 0.08, 0.90))
				draw_rect(Rect2(x * float(GameManager.TILE_SIZE), top_y, float(GameManager.TILE_SIZE), 2.0), Color(1.0, 0.84, 0.24, 0.96))

	for f in reaction_flashes:
		var a := clampf(float(f["t"]) / 0.35, 0.0, 1.0)
		draw_circle(f["pos"], 11.0 * (1.2 - a * 0.4), Color(0.88, 0.92, 1.0, a * 0.75))
