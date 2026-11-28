class_name InventorySystem
extends Node
## Manages 8-slot Hotbar (indices 0..7) and 24-slot Backpack (indices 8..31).

signal inventory_changed()
signal hotbar_selected(slot_index: int)
signal toast_message(text: String)

const HOTBAR_SIZE: int = 8
const BACKPACK_SIZE: int = 24
const TOTAL_SLOTS: int = HOTBAR_SIZE + BACKPACK_SIZE

# Each slot is either {} (empty) or {"id": String, "count": int}
var slots: Array[Dictionary] = []
var selected_hotbar: int = 0

func _ready() -> void:
	slots.resize(TOTAL_SLOTS)
	for i in range(TOTAL_SLOTS):
		slots[i] = {}

	# Starter explorer kit
	slots[0] = {"id": "copper_pickaxe", "count": 1}
	slots[1] = {"id": "platform_wood", "count": 40}
	slots[2] = {"id": "dirt", "count": 30}
	slots[3] = {"id": "jade_brick", "count": 20}
	slots[4] = {"id": "fungal_cap", "count": 12}
	slots[5] = {"id": "stone", "count": 20}
	inventory_changed.emit()

func select_hotbar(idx: int) -> void:
	selected_hotbar = clampi(idx, 0, HOTBAR_SIZE - 1)
	hotbar_selected.emit(selected_hotbar)

func get_selected_slot() -> Dictionary:
	return slots[selected_hotbar]

func add_item(item_id: String, amount: int = 1) -> bool:
	if item_id == "" or amount <= 0:
		return false
	var info := ItemDefs.get_item(item_id)
	var stackable: bool = info.get("type", "material") not in ["tool", "grapple", "artifact"]

	if stackable:
		for i in range(TOTAL_SLOTS):
			if slots[i].get("id", "") == item_id:
				slots[i]["count"] = int(slots[i]["count"]) + amount
				inventory_changed.emit()
				return true

	for i in range(TOTAL_SLOTS):
		if slots[i].is_empty():
			slots[i] = {"id": item_id, "count": amount}
			inventory_changed.emit()
			return true
	return false

func count_item(item_id: String) -> int:
	var total := 0
	for s in slots:
		if s.get("id", "") == item_id:
			total += int(s.get("count", 0))
	return total

func consume_item(item_id: String, amount: int = 1) -> bool:
	if count_item(item_id) < amount:
		return false
	var remaining := amount
	for i in range(TOTAL_SLOTS):
		if slots[i].get("id", "") == item_id:
			var have: int = int(slots[i]["count"])
			if have <= remaining:
				remaining -= have
				slots[i] = {}
			else:
				slots[i]["count"] = have - remaining
				remaining = 0
			if remaining <= 0:
				break
	inventory_changed.emit()
	return true

func consume_from_slot(slot_idx: int, amount: int = 1) -> bool:
	if slot_idx < 0 or slot_idx >= TOTAL_SLOTS or slots[slot_idx].is_empty():
		return false
	var have: int = int(slots[slot_idx]["count"])
	if have < amount:
		return false
	if have == amount:
		slots[slot_idx] = {}
	else:
		slots[slot_idx]["count"] = have - amount
	inventory_changed.emit()
	return true

func has_item(item_id: String) -> bool:
	return count_item(item_id) > 0

func get_best_mine_power() -> float:
	var best := 1.0
	for s in slots:
		if not s.is_empty():
			var info := ItemDefs.get_item(str(s["id"]))
			if info.get("type", "") == "tool":
				best = maxf(best, float(info.get("mine_power", 1.0)))
	return best

func has_rubble_shatter_drill() -> bool:
	return has_item("upward_bore_drill")
