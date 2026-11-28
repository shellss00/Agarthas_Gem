class_name ItemDefs
extends RefCounted
## Registry for all tools, blocks, 6 ore tiers, Vril components, and Rare Artifacts.

const ITEMS: Dictionary = {
	# Tools
	"copper_pickaxe": {"name": "Copper Pickaxe", "type": "tool", "mine_power": 1.0, "color": Color(0.89, 0.54, 0.28)},
	"glow_iron_pickaxe": {"name": "Glow-Iron Pickaxe", "type": "tool", "mine_power": 1.65, "color": Color(0.55, 0.92, 0.96)},
	"upward_bore_drill": {"name": "Upward Bore Drill", "type": "tool", "mine_power": 2.4, "shatters_rubble": true, "color": Color(0.42, 1.0, 0.80)},
	"vril_grapple": {"name": "Vril Grapple (Mk I)", "type": "grapple", "color": Color(0.28, 0.96, 0.72)},

	# Placeable Blocks
	"platform_wood": {"name": "Climb Platform", "type": "block", "tile_id": TileDefs.Id.PLATFORM_WOOD, "color": Color(0.68, 0.48, 0.28)},
	"dirt": {"name": "Inner Soil", "type": "block", "tile_id": TileDefs.Id.DIRT, "color": Color(0.47, 0.35, 0.24)},
	"stone": {"name": "Cavern Stone", "type": "block", "tile_id": TileDefs.Id.STONE, "color": Color(0.45, 0.48, 0.54)},
	"jade_brick": {"name": "Jade Brick", "type": "block", "tile_id": TileDefs.Id.JADE_BRICK, "color": Color(0.24, 0.64, 0.54)},
	"fungal_cap": {"name": "Glow-Cap Light", "type": "block", "tile_id": TileDefs.Id.FUNGAL_CAP, "color": Color(0.22, 0.90, 0.90)},
	"obsidian": {"name": "Core Obsidian", "type": "block", "tile_id": TileDefs.Id.OBSIDIAN, "color": Color(0.28, 0.18, 0.42)},
	"polar_ice": {"name": "Polar Ice", "type": "block", "tile_id": TileDefs.Id.POLAR_ICE, "color": Color(0.66, 0.88, 0.98)},
	"timber": {"name": "Agartha Timber", "type": "block", "tile_id": TileDefs.Id.CYCAD_WOOD, "color": Color(0.54, 0.36, 0.22)},

	# 6 Ore & Vril Tiers
	"copper_ore": {"name": "Copper Ore", "type": "material", "color": Color(0.89, 0.54, 0.28)},
	"glow_iron_ore": {"name": "Glow-Iron Ore", "type": "material", "color": Color(0.56, 0.90, 0.94)},
	"orichalcum_ore": {"name": "Orichalcum Ore", "type": "material", "color": Color(0.96, 0.80, 0.30)},
	"vril_shard": {"name": "Raw Vril Shard", "type": "material", "color": Color(0.32, 0.98, 0.78), "icon": "res://assets/sprites/artifacts/vril_crystal_icon.png"},
	"vril_cell": {"name": "Vril Energy Cell", "type": "material", "color": Color(0.58, 1.0, 0.88)},
	"crust_steel_ore": {"name": "Crust-Steel Ore", "type": "material", "color": Color(0.76, 0.82, 0.90)},
	"cryo_quartz_ore": {"name": "Polar Cryo-Quartz", "type": "material", "color": Color(0.45, 0.78, 1.0)},
	"sol_core_ore": {"name": "Sol-Core Adamant", "type": "material", "color": Color(1.0, 0.62, 0.18)},
	"resonance_loom": {"name": "Resonance Loom", "type": "station", "color": Color(0.38, 0.92, 0.84)},

	# Rare Artifacts (found in Shambhala / Lemurian Ruin Chests)
	"artifact_compass": {"name": "Lemurian Resonance Compass", "type": "artifact", "color": Color(1.0, 0.86, 0.36), "icon": "res://assets/sprites/artifacts/artifact_compass.png"},
	"artifact_keycard": {"name": "Polar Breach Keycard", "type": "artifact", "color": Color(0.78, 0.90, 1.0), "icon": "res://assets/sprites/artifacts/artifact_keycard.png"},
	"artifact_cloak": {"name": "Tall White Phase-Cloak", "type": "artifact", "color": Color(0.86, 0.88, 1.0), "icon": "res://assets/sprites/artifacts/artifact_cloak.png"},
	"artifact_runestone": {"name": "Giant's Runestone", "type": "artifact", "color": Color(0.74, 0.56, 0.96), "icon": "res://assets/sprites/artifacts/artifact_runestone.png"},
	"artifact_rift_shard": {"name": "Interdimensional Rift-Shard", "type": "artifact", "color": Color(0.94, 0.38, 0.92), "icon": "res://assets/sprites/artifacts/artifact_rift_shard.png"},
}

const RARE_ARTIFACT_IDS: Array[String] = [
	"artifact_compass",
	"artifact_keycard",
	"artifact_cloak",
	"artifact_runestone",
	"artifact_rift_shard",
]

static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {"name": item_id, "type": "material", "color": Color.WHITE})

static func tile_to_drop_item(tile_id: int) -> String:
	match tile_id:
		TileDefs.Id.SHAMBHALA_GRASS, TileDefs.Id.DIRT, TileDefs.Id.FUNGAL_TURF, TileDefs.Id.FERN_SOIL:
			return "dirt"
		TileDefs.Id.STONE, TileDefs.Id.DEEP_SLATE, TileDefs.Id.CRUST_LOOSE_ROCK:
			return "stone"
		TileDefs.Id.OBSIDIAN:
			return "obsidian"
		TileDefs.Id.JADE_BRICK:
			return "jade_brick"
		TileDefs.Id.FUNGAL_STEM, TileDefs.Id.CYCAD_WOOD, TileDefs.Id.CYCAD_LEAF:
			return "timber"
		TileDefs.Id.FUNGAL_CAP:
			return "fungal_cap"
		TileDefs.Id.POLAR_ICE:
			return "polar_ice"
		TileDefs.Id.PLATFORM_WOOD:
			return "platform_wood"
		TileDefs.Id.COPPER_ORE:
			return "copper_ore"
		TileDefs.Id.GLOW_IRON_ORE:
			return "glow_iron_ore"
		TileDefs.Id.ORICHALCUM_ORE:
			return "orichalcum_ore"
		TileDefs.Id.VRIL_CRYSTAL:
			return "vril_shard"
		TileDefs.Id.CRUST_STEEL_ORE:
			return "crust_steel_ore"
		TileDefs.Id.CRYO_QUARTZ_ORE:
			return "cryo_quartz_ore"
		TileDefs.Id.SOL_CORE_ORE:
			return "sol_core_ore"
		_:
			return ""
