class_name TileDefs
extends RefCounted
## Central tile registry and procedural 16-bit pixel-art TileSet generator for Agartha's Gem.

enum Id {
	AIR = 0,
	BEDROCK = 1,
	SHAMBHALA_GRASS = 2,
	DIRT = 3,
	STONE = 4,
	DEEP_SLATE = 5,
	OBSIDIAN = 6,
	JADE_BRICK = 7,
	FUNGAL_TURF = 8,
	FUNGAL_STEM = 9,
	FUNGAL_CAP = 10,
	FERN_SOIL = 11,
	CYCAD_WOOD = 12,
	CYCAD_LEAF = 13,
	POLAR_ICE = 14,
	CRUST_LOOSE_ROCK = 15,
	COPPER_ORE = 16,
	GLOW_IRON_ORE = 17,
	ORICHALCUM_ORE = 18,
	VRIL_CRYSTAL = 19,
	CRUST_STEEL_ORE = 20,
	CRYO_QUARTZ_ORE = 21,
	SOL_CORE_ORE = 22,
	WATER_STILL = 23,
	MAGMA_STILL = 24,
	PLATFORM_WOOD = 25,
}

const TILE_COUNT: int = 26

const HARDNESS: Dictionary = {
	Id.BEDROCK: -1.0, # Unbreakable
	Id.SHAMBHALA_GRASS: 0.35,
	Id.DIRT: 0.30,
	Id.STONE: 0.65,
	Id.DEEP_SLATE: 0.90,
	Id.OBSIDIAN: 1.40,
	Id.JADE_BRICK: 0.70,
	Id.FUNGAL_TURF: 0.35,
	Id.FUNGAL_STEM: 0.45,
	Id.FUNGAL_CAP: 0.30,
	Id.FERN_SOIL: 0.35,
	Id.CYCAD_WOOD: 0.50,
	Id.CYCAD_LEAF: 0.20,
	Id.POLAR_ICE: 0.55,
	Id.CRUST_LOOSE_ROCK: 0.45,
	Id.COPPER_ORE: 0.75,
	Id.GLOW_IRON_ORE: 0.85,
	Id.ORICHALCUM_ORE: 1.05,
	Id.VRIL_CRYSTAL: 0.95,
	Id.CRUST_STEEL_ORE: 1.15,
	Id.CRYO_QUARTZ_ORE: 1.00,
	Id.SOL_CORE_ORE: 1.50,
	Id.WATER_STILL: -1.0,
	Id.MAGMA_STILL: -1.0,
	Id.PLATFORM_WOOD: 0.25,
}

const DISPLAY_NAMES: Dictionary = {
	Id.SHAMBHALA_GRASS: "Shambhala Grass",
	Id.DIRT: "Inner Soil",
	Id.STONE: "Cavern Stone",
	Id.DEEP_SLATE: "Deep Slate",
	Id.OBSIDIAN: "Core Obsidian",
	Id.JADE_BRICK: "Shambhala Jade Brick",
	Id.FUNGAL_TURF: "Mycelium Turf",
	Id.FUNGAL_STEM: "Luminous Timber",
	Id.FUNGAL_CAP: "Glow-Cap Block",
	Id.FERN_SOIL: "Fern Soil",
	Id.CYCAD_WOOD: "Cycad Wood",
	Id.CYCAD_LEAF: "Cycad Frond",
	Id.POLAR_ICE: "Polar Ice",
	Id.CRUST_LOOSE_ROCK: "Loose Crust Rock",
	Id.COPPER_ORE: "Copper Ore",
	Id.GLOW_IRON_ORE: "Glow-Iron Ore",
	Id.ORICHALCUM_ORE: "Orichalcum Ore",
	Id.VRIL_CRYSTAL: "Vril Crystal",
	Id.CRUST_STEEL_ORE: "Crust-Steel Ore",
	Id.CRYO_QUARTZ_ORE: "Cryo-Quartz",
	Id.SOL_CORE_ORE: "Sol-Core Adamant",
	Id.PLATFORM_WOOD: "Climb Platform",
}

static func is_solid(tile_id: int) -> bool:
	return tile_id != Id.AIR and tile_id != Id.WATER_STILL and tile_id != Id.MAGMA_STILL and tile_id != Id.PLATFORM_WOOD

static func is_one_way(tile_id: int) -> bool:
	return tile_id == Id.PLATFORM_WOOD

static func is_liquid(tile_id: int) -> bool:
	return tile_id == Id.WATER_STILL or tile_id == Id.MAGMA_STILL

static func get_hardness(tile_id: int) -> float:
	return float(HARDNESS.get(tile_id, 0.5))

static func get_tile_name(tile_id: int) -> String:
	return str(DISPLAY_NAMES.get(tile_id, "Block"))

static func build_tileset(is_background: bool = false) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	if not is_background:
		ts.add_physics_layer(0)

	var img := Image.create(TILE_COUNT * 16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for id in range(1, TILE_COUNT):
		_paint_tile(img, id, is_background)

	var tex := ImageTexture.create_from_image(img)
	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(16, 16)

	for id in range(1, TILE_COUNT):
		var coords := Vector2i(id, 0)
		source.create_tile(coords)
		if not is_background:
			if is_solid(id):
				var td: TileData = source.get_tile_data(coords, 0)
				td.set_collision_polygons_count(0, 1)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
				]))
			elif is_one_way(id):
				var td: TileData = source.get_tile_data(coords, 0)
				td.set_collision_polygons_count(0, 1)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-8, -8), Vector2(8, -8), Vector2(8, -3), Vector2(-8, -3)
				]))
				td.set_collision_polygon_one_way(0, 0, true)
				td.set_collision_polygon_one_way_margin(0, 0, 3.0)

	ts.add_source(source, 0)
	return ts

static func _paint_tile(img: Image, id: int, darken: bool) -> void:
	var ox := id * 16
	var base := Color(0.45, 0.36, 0.28)
	var accent := Color(0.32, 0.25, 0.19)
	var highlight := Color(0.58, 0.48, 0.38)
	var top_cap := Color(0, 0, 0, 0)
	var is_ore := false
	var is_brick := false
	var is_wood := false

	match id:
		Id.BEDROCK:
			base = Color(0.12, 0.12, 0.15)
			accent = Color(0.06, 0.06, 0.08)
			highlight = Color(0.22, 0.22, 0.27)
		Id.SHAMBHALA_GRASS:
			base = Color(0.47, 0.35, 0.24)
			accent = Color(0.34, 0.24, 0.16)
			highlight = Color(0.57, 0.44, 0.31)
			top_cap = Color(0.45, 0.78, 0.36)
		Id.DIRT:
			base = Color(0.47, 0.35, 0.24)
			accent = Color(0.34, 0.24, 0.16)
			highlight = Color(0.57, 0.44, 0.31)
		Id.STONE:
			base = Color(0.42, 0.44, 0.49)
			accent = Color(0.29, 0.31, 0.36)
			highlight = Color(0.56, 0.58, 0.63)
		Id.DEEP_SLATE:
			base = Color(0.24, 0.27, 0.35)
			accent = Color(0.16, 0.18, 0.25)
			highlight = Color(0.35, 0.39, 0.49)
		Id.OBSIDIAN:
			base = Color(0.15, 0.11, 0.22)
			accent = Color(0.09, 0.06, 0.14)
			highlight = Color(0.32, 0.21, 0.45)
		Id.JADE_BRICK:
			base = Color(0.22, 0.56, 0.48)
			accent = Color(0.13, 0.36, 0.31)
			highlight = Color(0.45, 0.80, 0.70)
			is_brick = true
		Id.FUNGAL_TURF:
			base = Color(0.26, 0.22, 0.36)
			accent = Color(0.18, 0.14, 0.26)
			highlight = Color(0.36, 0.30, 0.48)
			top_cap = Color(0.22, 0.88, 0.86)
		Id.FUNGAL_STEM:
			base = Color(0.75, 0.76, 0.84)
			accent = Color(0.55, 0.57, 0.68)
			highlight = Color(0.90, 0.92, 0.98)
			is_wood = true
		Id.FUNGAL_CAP:
			base = Color(0.14, 0.78, 0.78)
			accent = Color(0.09, 0.55, 0.62)
			highlight = Color(0.65, 0.98, 0.96)
			is_ore = true
		Id.FERN_SOIL:
			base = Color(0.38, 0.29, 0.20)
			accent = Color(0.26, 0.19, 0.13)
			highlight = Color(0.49, 0.38, 0.27)
			top_cap = Color(0.28, 0.62, 0.26)
		Id.CYCAD_WOOD:
			base = Color(0.45, 0.30, 0.18)
			accent = Color(0.30, 0.19, 0.11)
			highlight = Color(0.58, 0.41, 0.25)
			is_wood = true
		Id.CYCAD_LEAF:
			base = Color(0.20, 0.54, 0.24)
			accent = Color(0.13, 0.38, 0.17)
			highlight = Color(0.38, 0.76, 0.36)
		Id.POLAR_ICE:
			base = Color(0.64, 0.84, 0.95)
			accent = Color(0.44, 0.68, 0.84)
			highlight = Color(0.88, 0.96, 1.0)
		Id.CRUST_LOOSE_ROCK:
			base = Color(0.52, 0.45, 0.38)
			accent = Color(0.30, 0.25, 0.21)
			highlight = Color(0.68, 0.60, 0.51)
		Id.COPPER_ORE:
			base = Color(0.42, 0.44, 0.49)
			accent = Color(0.62, 0.34, 0.16)
			highlight = Color(0.89, 0.54, 0.28)
			is_ore = true
		Id.GLOW_IRON_ORE:
			base = Color(0.32, 0.36, 0.44)
			accent = Color(0.46, 0.78, 0.82)
			highlight = Color(0.76, 0.95, 0.98)
			is_ore = true
		Id.ORICHALCUM_ORE:
			base = Color(0.24, 0.27, 0.35)
			accent = Color(0.80, 0.55, 0.16)
			highlight = Color(0.98, 0.84, 0.36)
			is_ore = true
		Id.VRIL_CRYSTAL:
			base = Color(0.20, 0.25, 0.34)
			accent = Color(0.12, 0.76, 0.58)
			highlight = Color(0.58, 1.0, 0.86)
			is_ore = true
		Id.CRUST_STEEL_ORE:
			base = Color(0.38, 0.40, 0.45)
			accent = Color(0.64, 0.70, 0.78)
			highlight = Color(0.88, 0.93, 0.98)
			is_ore = true
		Id.CRYO_QUARTZ_ORE:
			base = Color(0.52, 0.72, 0.86)
			accent = Color(0.30, 0.62, 0.95)
			highlight = Color(0.86, 0.96, 1.0)
			is_ore = true
		Id.SOL_CORE_ORE:
			base = Color(0.18, 0.12, 0.22)
			accent = Color(0.96, 0.46, 0.14)
			highlight = Color(1.0, 0.88, 0.34)
			is_ore = true
		Id.WATER_STILL:
			base = Color(0.14, 0.52, 0.82, 0.78)
			accent = Color(0.10, 0.40, 0.70, 0.78)
			highlight = Color(0.46, 0.80, 0.98, 0.82)
		Id.MAGMA_STILL:
			base = Color(0.94, 0.32, 0.08, 0.92)
			accent = Color(0.72, 0.16, 0.04, 0.92)
			highlight = Color(1.0, 0.80, 0.22, 0.95)
		Id.PLATFORM_WOOD:
			base = Color(0.58, 0.40, 0.23)
			accent = Color(0.38, 0.25, 0.14)
			highlight = Color(0.74, 0.55, 0.34)

	if darken:
		base = base.darkened(0.48)
		accent = accent.darkened(0.48)
		highlight = highlight.darkened(0.48)
		if top_cap.a > 0.0:
			top_cap = top_cap.darkened(0.48)

	if id == Id.PLATFORM_WOOD:
		for y in range(5):
			for x in range(16):
				var c := base
				if y == 0:
					c = highlight
				elif y == 4 or x % 4 == 0:
					c = accent
				img.set_pixel(ox + x, y, c)
		return

	for y in range(16):
		for x in range(16):
			var hash_v: int = ((x * 37 + y * 17 + id * 53) ^ (x * 13)) & 15
			var c := base
			if is_brick:
				var row_off := 0 if (y / 8) % 2 == 0 else 8
				if y == 0 or y == 8 or (x + row_off) % 16 == 0:
					c = accent
				elif y == 1 or y == 9:
					c = highlight
				elif hash_v == 0:
					c = accent
			elif is_wood:
				if x % 4 == 0:
					c = accent
				elif x % 4 == 2 and hash_v > 9:
					c = highlight
			elif is_ore:
				# Crisp pixel crystal/ore nuggets embedded in host rock
				var in_nugget := (
					(x >= 3 and x <= 6 and y >= 3 and y <= 6) or
					(x >= 10 and x <= 13 and y >= 5 and y <= 9) or
					(x >= 5 and x <= 9 and y >= 10 and y <= 13)
				)
				if in_nugget:
					c = highlight if ((x + y) % 3 == 0) else accent
				elif hash_v < 3:
					c = base.darkened(0.15)
			elif id == Id.CRUST_LOOSE_ROCK:
				# Cracked rubble look so players can spot falling ceiling blocks
				if (x == y) or (x + y == 15) or (y == 7 and x > 3 and x < 12):
					c = accent
				elif hash_v > 12:
					c = highlight
			elif id == Id.WATER_STILL or id == Id.MAGMA_STILL:
				if y == 0 or (y == 2 and (x % 5 == 0)):
					c = highlight
				elif (x + y * 3) % 7 == 0:
					c = accent
			else:
				if hash_v < 3:
					c = accent
				elif hash_v == 15:
					c = highlight
				if x == 0 or y == 0:
					c = c.lightened(0.06)
				elif x == 15 or y == 15:
					c = c.darkened(0.08)

			if top_cap.a > 0.0 and (y < 3 or (y == 3 and (x % 3 == 0))):
				c = top_cap.lightened(0.1) if y == 0 else top_cap

			img.set_pixel(ox + x, y, c)
