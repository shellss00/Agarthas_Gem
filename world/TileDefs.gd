class_name TileDefs
extends RefCounted
## Central tile registry and high-detail 24x24 luminous cosmic-Agartha TileSet builder.
## Attaches TileSetAtlasSource to TileSet BEFORE creating tiles & collision polygons
## so Godot 4.7 registers physics layer 0 collisions cleanly.

const TILE_PX: int = 24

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
	Id.BEDROCK: -1.0,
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

static func is_solid(tile_id: int) -> bool:
	return tile_id != Id.AIR and tile_id != Id.WATER_STILL and tile_id != Id.MAGMA_STILL and tile_id != Id.PLATFORM_WOOD

static func is_one_way(tile_id: int) -> bool:
	return tile_id == Id.PLATFORM_WOOD

static func get_hardness(tile_id: int) -> float:
	return float(HARDNESS.get(tile_id, 0.5))

static func build_tileset(is_background: bool = false) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_PX, TILE_PX)
	if not is_background:
		ts.add_physics_layer(0)
		ts.set_physics_layer_collision_layer(0, 1)
		ts.set_physics_layer_collision_mask(0, 1)

	var img := Image.create(TILE_COUNT * TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for id in range(1, TILE_COUNT):
		_paint_tile_24(img, id, is_background)

	var tex := ImageTexture.create_from_image(img)
	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE_PX, TILE_PX)

	# CRITICAL: Attach source to TileSet BEFORE creating tiles & physics polygons!
	ts.add_source(source, 0)

	var half := float(TILE_PX) * 0.5
	for id in range(1, TILE_COUNT):
		var coords := Vector2i(id, 0)
		source.create_tile(coords)
		if not is_background:
			if is_solid(id):
				var td: TileData = source.get_tile_data(coords, 0)
				td.set_collision_polygons_count(0, 1)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)
				]))
			elif is_one_way(id):
				var td: TileData = source.get_tile_data(coords, 0)
				td.set_collision_polygons_count(0, 1)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half), Vector2(half, -half + 6.0), Vector2(-half, -half + 6.0)
				]))
				td.set_collision_polygon_one_way(0, 0, true)
				td.set_collision_polygon_one_way_margin(0, 0, 4.0)

	return ts

static func _paint_tile_24(img: Image, id: int, darken: bool) -> void:
	var ox := id * TILE_PX
	var base := Color(0.26, 0.23, 0.34)
	var deep := Color(0.16, 0.14, 0.24)
	var light := Color(0.38, 0.34, 0.48)
	var top_cap := Color(0, 0, 0, 0)
	var gem_a := Color(0, 0, 0, 0)
	var gem_b := Color(0, 0, 0, 0)
	var is_brick := false
	var is_wood := false

	match id:
		Id.BEDROCK:
			base = Color(0.08, 0.08, 0.14); deep = Color(0.04, 0.04, 0.08); light = Color(0.16, 0.15, 0.24)
		Id.SHAMBHALA_GRASS:
			base = Color(0.28, 0.24, 0.30); deep = Color(0.17, 0.14, 0.20); light = Color(0.40, 0.34, 0.40)
			top_cap = Color(0.24, 0.78, 0.56); gem_b = Color(0.98, 0.86, 0.44)
		Id.DIRT:
			base = Color(0.28, 0.24, 0.30); deep = Color(0.17, 0.14, 0.20); light = Color(0.40, 0.34, 0.40)
		Id.STONE:
			base = Color(0.22, 0.25, 0.38); deep = Color(0.13, 0.15, 0.26); light = Color(0.34, 0.38, 0.54)
		Id.DEEP_SLATE:
			base = Color(0.14, 0.16, 0.28); deep = Color(0.08, 0.09, 0.18); light = Color(0.24, 0.28, 0.44)
		Id.OBSIDIAN:
			base = Color(0.14, 0.09, 0.24); deep = Color(0.07, 0.04, 0.14); light = Color(0.34, 0.20, 0.52)
		Id.JADE_BRICK:
			base = Color(0.16, 0.50, 0.48); deep = Color(0.08, 0.28, 0.30); light = Color(0.88, 0.78, 0.42)
			is_brick = true
		Id.FUNGAL_TURF:
			base = Color(0.18, 0.14, 0.30); deep = Color(0.10, 0.07, 0.20); light = Color(0.30, 0.22, 0.46)
			top_cap = Color(0.22, 0.90, 0.96); gem_b = Color(0.84, 0.42, 1.0)
		Id.FUNGAL_STEM:
			base = Color(0.56, 0.58, 0.78); deep = Color(0.36, 0.38, 0.58); light = Color(0.82, 0.86, 0.98)
			is_wood = true
		Id.FUNGAL_CAP:
			base = Color(0.18, 0.70, 0.88); deep = Color(0.46, 0.22, 0.78); light = Color(0.72, 0.98, 1.0)
			gem_a = Color(0.88, 0.42, 1.0); gem_b = Color(0.76, 1.0, 1.0)
		Id.FERN_SOIL:
			base = Color(0.24, 0.22, 0.24); deep = Color(0.14, 0.12, 0.16); light = Color(0.34, 0.30, 0.32)
			top_cap = Color(0.26, 0.68, 0.36)
		Id.CYCAD_WOOD:
			base = Color(0.38, 0.24, 0.20); deep = Color(0.22, 0.13, 0.12); light = Color(0.56, 0.38, 0.28)
			is_wood = true
		Id.CYCAD_LEAF:
			base = Color(0.16, 0.56, 0.34); deep = Color(0.09, 0.34, 0.22); light = Color(0.38, 0.82, 0.50)
		Id.POLAR_ICE:
			base = Color(0.46, 0.76, 0.94); deep = Color(0.26, 0.52, 0.78); light = Color(0.86, 0.96, 1.0)
		Id.CRUST_LOOSE_ROCK:
			base = Color(0.34, 0.30, 0.38); deep = Color(0.16, 0.14, 0.22); light = Color(0.54, 0.48, 0.58)
		Id.COPPER_ORE:
			base = Color(0.22, 0.25, 0.38); deep = Color(0.13, 0.15, 0.26); light = Color(0.34, 0.38, 0.54)
			gem_a = Color(0.82, 0.44, 0.18); gem_b = Color(1.0, 0.74, 0.42)
		Id.GLOW_IRON_ORE:
			base = Color(0.18, 0.22, 0.36); deep = Color(0.10, 0.13, 0.24); light = Color(0.30, 0.35, 0.50)
			gem_a = Color(0.36, 0.82, 0.92); gem_b = Color(0.84, 0.98, 1.0)
		Id.ORICHALCUM_ORE:
			base = Color(0.14, 0.16, 0.28); deep = Color(0.08, 0.09, 0.18); light = Color(0.24, 0.28, 0.44)
			gem_a = Color(0.90, 0.62, 0.16); gem_b = Color(1.0, 0.90, 0.48)
		Id.VRIL_CRYSTAL:
			base = Color(0.14, 0.16, 0.30); deep = Color(0.08, 0.09, 0.20); light = Color(0.24, 0.28, 0.46)
			gem_a = Color(0.16, 0.86, 0.74); gem_b = Color(0.76, 1.0, 0.96)
		Id.CRUST_STEEL_ORE:
			base = Color(0.24, 0.26, 0.36); deep = Color(0.14, 0.16, 0.24); light = Color(0.38, 0.40, 0.52)
			gem_a = Color(0.68, 0.74, 0.88); gem_b = Color(0.94, 0.96, 1.0)
		Id.CRYO_QUARTZ_ORE:
			base = Color(0.36, 0.62, 0.86); deep = Color(0.20, 0.42, 0.68); light = Color(0.74, 0.92, 1.0)
			gem_a = Color(0.36, 0.66, 1.0); gem_b = Color(0.90, 0.98, 1.0)
		Id.SOL_CORE_ORE:
			base = Color(0.14, 0.09, 0.24); deep = Color(0.07, 0.04, 0.14); light = Color(0.30, 0.18, 0.46)
			gem_a = Color(1.0, 0.44, 0.14); gem_b = Color(1.0, 0.92, 0.44)
		Id.PLATFORM_WOOD:
			base = Color(0.42, 0.30, 0.24); deep = Color(0.22, 0.14, 0.14); light = Color(0.92, 0.78, 0.42)

	if darken:
		base = base.darkened(0.52)
		deep = deep.darkened(0.52)
		light = light.darkened(0.52)
		if top_cap.a > 0.0: top_cap = top_cap.darkened(0.52)
		if gem_a.a > 0.0: gem_a = gem_a.darkened(0.52)
		if gem_b.a > 0.0: gem_b = gem_b.darkened(0.52)

	if id == Id.PLATFORM_WOOD:
		for y in range(7):
			for x in range(TILE_PX):
				var c := base
				if y == 0 or y == 1:
					c = light if (x % 6 < 4) else base
				elif y == 6 or x % 6 == 0:
					c = deep
				img.set_pixel(ox + x, y, c)
		return

	for y in range(TILE_PX):
		for x in range(TILE_PX):
			var h1: int = ((x * 37 + y * 17 + id * 53) ^ (x * 13 + y * 7)) & 31
			var c := base
			if y < 6:
				c = c.lerp(light, 0.18)
			elif y > 17:
				c = c.lerp(deep, 0.25)

			if is_brick:
				var row_off := 0 if (y / 12) % 2 == 0 else 12
				if y == 0 or y == 12 or (x + row_off) % 24 == 0:
					c = deep
				elif y == 1 or y == 13 or (x + row_off) % 24 == 1:
					c = light
				elif h1 < 4:
					c = deep.lerp(base, 0.5)
			elif is_wood:
				if x % 6 == 0:
					c = deep
				elif x % 6 == 2 and h1 > 18:
					c = light
			elif id == Id.CRUST_LOOSE_ROCK:
				if abs(x - y) <= 1 or abs(x + y - 23) <= 1:
					c = deep
				elif h1 > 25:
					c = light
			else:
				if h1 < 5:
					c = deep
				elif h1 > 27:
					c = light

			if gem_a.a > 0.0:
				var in_gem := (
					(abs(x - 6) + abs(y - 7) <= 4) or
					(abs(x - 17) + abs(y - 10) <= 4) or
					(abs(x - 11) + abs(y - 18) <= 3)
				)
				if in_gem:
					var is_hl := (x < 6 and y < 7) or (x < 17 and y < 10) or ((x + y) % 4 == 0)
					c = gem_b if is_hl else gem_a

			if top_cap.a > 0.0:
				var grass_h := 4 + ((x * 7) % 3)
				if y < grass_h:
					c = top_cap.lightened(0.22) if y <= 1 else top_cap
					if y == 1 and gem_b.a > 0.0 and (x == 5 or x == 16):
						c = gem_b

			if x == 0 or y == 0:
				c = c.lightened(0.08)
			elif x == TILE_PX - 1 or y == TILE_PX - 1:
				c = c.darkened(0.14)

			img.set_pixel(ox + x, y, c)
