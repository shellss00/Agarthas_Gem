class_name VrilCrafting
extends RefCounted
## Recipe registry for Vril Crystal Energy, Resonance Loom, tools, and scaffolds.

const RECIPES: Array[Dictionary] = [
	{
		"output": "platform_wood",
		"amount": 8,
		"requires_loom": false,
		"ingredients": {"timber": 2},
		"desc": "One-way scaffolds for climbing North",
	},
	{
		"output": "jade_brick",
		"amount": 4,
		"requires_loom": false,
		"ingredients": {"stone": 4},
		"desc": "Shambhala temple building stone",
	},
	{
		"output": "resonance_loom",
		"amount": 1,
		"requires_loom": false,
		"ingredients": {"copper_ore": 4, "jade_brick": 4},
		"desc": "Unlocks Vril Cell & Lemurian tech crafting",
	},
	{
		"output": "vril_cell",
		"amount": 1,
		"requires_loom": true,
		"ingredients": {"vril_shard": 2},
		"desc": "Refined Vril energy cell (mine during Eclipse for bonus shards)",
	},
	{
		"output": "glow_iron_pickaxe",
		"amount": 1,
		"requires_loom": false,
		"ingredients": {"glow_iron_ore": 5, "timber": 3},
		"desc": "1.65x faster cavern mining speed",
	},
	{
		"output": "vril_grapple",
		"amount": 1,
		"requires_loom": true,
		"ingredients": {"vril_cell": 2, "copper_ore": 4},
		"desc": "Press G to grapple North into ceiling stalactites",
	},
	{
		"output": "upward_bore_drill",
		"amount": 1,
		"requires_loom": true,
		"ingredients": {"vril_cell": 3, "orichalcum_ore": 4},
		"desc": "2.4x speed + safely shatters overhead loose rubble",
	},
]

static func can_craft(inv: InventorySystem, recipe: Dictionary) -> bool:
	if recipe.get("requires_loom", false) and not inv.has_item("resonance_loom"):
		return false
	var ing: Dictionary = recipe["ingredients"]
	for item_id in ing.keys():
		if inv.count_item(str(item_id)) < int(ing[item_id]):
			return false
	return true

static func craft(inv: InventorySystem, recipe: Dictionary) -> bool:
	if not can_craft(inv, recipe):
		return false
	var ing: Dictionary = recipe["ingredients"]
	for item_id in ing.keys():
		inv.consume_item(str(item_id), int(ing[item_id]))
	inv.add_item(str(recipe["output"]), int(recipe["amount"]))
	var out_name: String = str(ItemDefs.get_item(str(recipe["output"]))["name"])
	inv.toast_message.emit("Crafted %s x%d!" % [out_name, int(recipe["amount"])])
	return true
