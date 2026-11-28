class_name WorldGen
extends RefCounted
## Seeded FastNoiseLite 4-direction Inner Earth generator for Agartha's Gem.
## Generates:
## - North: Upper Crust Ceiling, stalactites, loose rubble & Polar Breaches
## - Mid-Air: Hollow Sky & floating Vril Spire islands
## - East/West Inner Surface: Shambhala Terraces (center), Fungal Forest (West),
##   Prehistoric Fern Basin (East), and Polar Breach Outposts (far edges)
## - South: Crystal Caverns, Sunless Sea water basins, and The Core Abyss.

var width: int
var height: int
var seed_val: int

var fg_grid: PackedByteArray
var bg_grid: PackedByteArray
var spawn_tile: Vector2i
var chest_tiles: Array[Vector2i] = []

func generate(w: int, h: int, p_seed: int) -> void:
	width = w
	height = h
	seed_val = p_seed
	fg_grid = PackedByteArray()
	bg_grid = PackedByteArray()
	fg_grid.resize(width * height)
	bg_grid.resize(width * height)
	fg_grid.fill(TileDefs.Id.AIR)
	chest_tiles.clear()
	bg_grid.fill(TileDefs.Id.AIR)

	var surface_noise := FastNoiseLite.new()
	surface_noise.seed = seed_val
	surface_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	surface_noise.frequency = 0.012

	var ceiling_noise := FastNoiseLite.new()
	ceiling_noise.seed = seed_val + 101
	ceiling_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ceiling_noise.frequency = 0.022

	var cave_noise := FastNoiseLite.new()
	cave_noise.seed = seed_val + 202
	cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cave_noise.frequency = 0.045

	var ore_noise := FastNoiseLite.new()
	ore_noise.seed = seed_val + 303
	ore_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ore_noise.frequency = 0.11

	var sky_island_noise := FastNoiseLite.new()
	sky_island_noise.seed = seed_val + 404
	sky_island_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	sky_island_noise.frequency = 0.035

	var ceiling_base_y: int = int(height * 0.17)
	var surface_base_y: int = int(height * 0.42)
	var cavern_start_y: int = int(height * 0.50)
	var core_start_y: int = int(height * 0.78)
	var center_x: int = width / 2

	var surface_heights := PackedInt32Array()
	surface_heights.resize(width)

	# Pass 1: Terrain strata (North Crust Ceiling + Inner Surface + South Caverns + Core Abyss)
	for x in range(width):
		var biome_frac: float = float(x) / float(width)
		var is_polar_edge: bool = (biome_frac < 0.11 or biome_frac > 0.89)
		var is_fungal: bool = (biome_frac >= 0.11 and biome_frac < 0.37)
		var is_fern: bool = (biome_frac > 0.63 and biome_frac <= 0.89)

		# Flatten a welcoming Shambhala landing terrace right around spawn
		var dist_center := absf(float(x - center_x))
		var spawn_flatten := clampf((dist_center - 10.0) / 16.0, 0.0, 1.0)
		var surf_y: int = surface_base_y + int(surface_noise.get_noise_1d(float(x)) * 14.0 * spawn_flatten)
		surface_heights[x] = surf_y

		# Hanging Upper Crust Ceiling depth (stalactite undulations)
		var ceil_y: int = ceiling_base_y + int(ceiling_noise.get_noise_1d(float(x)) * 18.0)

		for y in range(height):
			var idx := y * width + x

			# Outer bedrock cap (North) & floor (South)
			if y < 3 or y >= height - 3:
				fg_grid[idx] = TileDefs.Id.BEDROCK
				bg_grid[idx] = TileDefs.Id.BEDROCK
				continue

			# --- BAND 1: UPPER CRUST CEILING (NORTH) ---
			if y <= ceil_y:
				var ceil_cave := cave_noise.get_noise_2d(float(x), float(y))
				var is_polar_breach := is_polar_edge or (absf(biome_frac - 0.25) < 0.04) or (absf(biome_frac - 0.75) < 0.04)
				bg_grid[idx] = TileDefs.Id.POLAR_ICE if is_polar_breach else TileDefs.Id.DEEP_SLATE

				if ceil_cave > 0.30 and y > 7 and y < ceil_y - 2:
					fg_grid[idx] = TileDefs.Id.AIR
				else:
					if is_polar_breach:
						fg_grid[idx] = TileDefs.Id.CRYO_QUARTZ_ORE if ore_noise.get_noise_2d(float(x) * 1.4, float(y) * 1.4) > 0.56 else TileDefs.Id.POLAR_ICE
					elif y >= ceil_y - 2 and ore_noise.get_noise_2d(float(x) * 2.0, float(y) * 2.0) > 0.15:
						# Loose crust rock along ceiling underside -> falls when mined under!
						fg_grid[idx] = TileDefs.Id.CRUST_LOOSE_ROCK
					elif ore_noise.get_noise_2d(float(x) * 1.3, float(y) * 1.3) > 0.58:
						fg_grid[idx] = TileDefs.Id.CRUST_STEEL_ORE
					else:
						fg_grid[idx] = TileDefs.Id.STONE
				continue

			# --- BAND 2: HOLLOW SKY & FLOATING VRIL SPIRES ---
			if y < surf_y:
				if y > ceil_y + 10 and y < surf_y - 12:
					var island_v := sky_island_noise.get_noise_2d(float(x) * 1.2, float(y) * 2.4)
					if island_v > 0.54:
						fg_grid[idx] = TileDefs.Id.VRIL_CRYSTAL if ore_noise.get_noise_2d(float(x), float(y)) > 0.45 else TileDefs.Id.JADE_BRICK
						bg_grid[idx] = TileDefs.Id.STONE
				continue

			# --- BAND 3-5: INNER SURFACE -> CRYSTAL CAVERNS -> CORE ABYSS (SOUTH) ---
			var depth := y - surf_y
			var cave_v := cave_noise.get_noise_2d(float(x), float(y))
			var ore_v := ore_noise.get_noise_2d(float(x), float(y))

			# Background wall by depth
			if y >= core_start_y:
				bg_grid[idx] = TileDefs.Id.OBSIDIAN
			elif y >= cavern_start_y:
				bg_grid[idx] = TileDefs.Id.DEEP_SLATE
			elif depth > 5:
				bg_grid[idx] = TileDefs.Id.STONE
			else:
				bg_grid[idx] = TileDefs.Id.DIRT

			# Carve winding caves below surface (keep immediate spawn ground solid)
			var cave_thresh := 0.28 if y < cavern_start_y else 0.18
			if depth > 4 and cave_v > cave_thresh:
				# Subterranean Sunless Sea water pockets in Crystal Caverns & magma in Core Abyss
				if y >= core_start_y + 18 and y > height - 26:
					fg_grid[idx] = TileDefs.Id.MAGMA_STILL
				elif y >= cavern_start_y + 18 and y < core_start_y - 10 and cave_v > 0.44:
					fg_grid[idx] = TileDefs.Id.WATER_STILL
				else:
					fg_grid[idx] = TileDefs.Id.AIR
				continue

			# Solid terrain + biome ores
			if y >= core_start_y:
				fg_grid[idx] = TileDefs.Id.SOL_CORE_ORE if ore_v > 0.60 else TileDefs.Id.OBSIDIAN
			elif y >= cavern_start_y:
				if ore_v > 0.62:
					fg_grid[idx] = TileDefs.Id.VRIL_CRYSTAL
				elif ore_v < -0.58:
					fg_grid[idx] = TileDefs.Id.ORICHALCUM_ORE
				else:
					fg_grid[idx] = TileDefs.Id.DEEP_SLATE
			elif depth == 0:
				if is_polar_edge:
					fg_grid[idx] = TileDefs.Id.POLAR_ICE
				elif is_fungal:
					fg_grid[idx] = TileDefs.Id.FUNGAL_TURF
				elif is_fern:
					fg_grid[idx] = TileDefs.Id.FERN_SOIL
				else:
					fg_grid[idx] = TileDefs.Id.SHAMBHALA_GRASS
			elif depth < 6:
				fg_grid[idx] = TileDefs.Id.POLAR_ICE if is_polar_edge else TileDefs.Id.DIRT
			else:
				if is_fungal and ore_v > 0.56:
					fg_grid[idx] = TileDefs.Id.GLOW_IRON_ORE
				elif ore_v > 0.58:
					fg_grid[idx] = TileDefs.Id.COPPER_ORE
				else:
					fg_grid[idx] = TileDefs.Id.STONE

	# Pass 2: Surface vegetation, Shambhala shrines & giant bioluminescent mushrooms
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 999
	var x_cursor := 12
	while x_cursor < width - 12:
		if abs(x_cursor - center_x) < 6:
			x_cursor += 6
			continue
		var sy: int = surface_heights[x_cursor]
		var frac: float = float(x_cursor) / float(width)
		if frac >= 0.12 and frac < 0.36:
			_place_giant_mushroom(x_cursor, sy - 1, rng.randi_range(5, 9))
			x_cursor += rng.randi_range(6, 11)
		elif frac > 0.64 and frac <= 0.88:
			_place_cycad_tree(x_cursor, sy - 1, rng.randi_range(5, 8))
			x_cursor += rng.randi_range(6, 10)
		elif frac >= 0.38 and frac <= 0.62 and rng.randf() < 0.35:
			_place_shambhala_arch(x_cursor, sy - 1)
			x_cursor += rng.randi_range(16, 24)
		else:
			x_cursor += rng.randi_range(8, 14)

	# Pass 3: Starter water pond just east of Shambhala spawn (great for testing Goal 4 liquid draining!)
	_carve_surface_pond(center_x + 14, surface_heights[center_x + 14], 7, 4)

	chest_tiles.append(Vector2i(center_x - 8, surface_heights[center_x - 8] - 1))
	spawn_tile = Vector2i(center_x, surface_heights[center_x] - 2)

func _set_fg(x: int, y: int, id: int) -> void:
	if x >= 1 and x < width - 1 and y >= 3 and y < height - 3:
		fg_grid[y * width + x] = id

func _set_bg(x: int, y: int, id: int) -> void:
	if x >= 1 and x < width - 1 and y >= 3 and y < height - 3:
		bg_grid[y * width + x] = id

func _place_giant_mushroom(x: int, base_y: int, h: int) -> void:
	for dy in range(h):
		_set_bg(x, base_y - dy, TileDefs.Id.FUNGAL_STEM)
	var cap_y := base_y - h
	for dx in range(-2, 3):
		_set_fg(x + dx, cap_y, TileDefs.Id.FUNGAL_CAP)
	for dx in range(-1, 2):
		_set_fg(x + dx, cap_y - 1, TileDefs.Id.FUNGAL_CAP)

func _place_cycad_tree(x: int, base_y: int, h: int) -> void:
	for dy in range(h):
		_set_bg(x, base_y - dy, TileDefs.Id.CYCAD_WOOD)
	var top_y := base_y - h
	for dx in range(-2, 3):
		_set_fg(x + dx, top_y, TileDefs.Id.CYCAD_LEAF)
	_set_fg(x - 1, top_y - 1, TileDefs.Id.CYCAD_LEAF)
	_set_fg(x, top_y - 1, TileDefs.Id.CYCAD_LEAF)
	_set_fg(x + 1, top_y - 1, TileDefs.Id.CYCAD_LEAF)

func _place_shambhala_arch(x: int, base_y: int) -> void:
	for dy in range(4):
		_set_bg(x - 2, base_y - dy, TileDefs.Id.JADE_BRICK)
		_set_bg(x + 2, base_y - dy, TileDefs.Id.JADE_BRICK)
	for dx in range(-2, 3):
		_set_fg(x + dx, base_y - 4, TileDefs.Id.JADE_BRICK)
	_set_fg(x, base_y - 5, TileDefs.Id.VRIL_CRYSTAL)
	chest_tiles.append(Vector2i(x, base_y))

func _carve_surface_pond(cx: int, sy: int, half_w: int, depth: int) -> void:
	for dx in range(-half_w, half_w + 1):
		var local_d: int = depth - int(abs(dx) * 0.45)
		for dy in range(local_d):
			_set_fg(cx + dx, sy + dy, TileDefs.Id.WATER_STILL)
