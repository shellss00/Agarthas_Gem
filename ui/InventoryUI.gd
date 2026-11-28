class_name InventoryUI
extends Control
## Crisp 1280x720 HD HUD for Agartha's Gem with real Artifact sprite icons,
## 8-slot Hotbar, and toggleable (Tab / I) 24-slot Backpack + Vril Crafting panel.

var inventory: InventorySystem
var player: Player
var panel_open: bool = false

var hotbar_container: HBoxContainer
var modal_panel: PanelContainer
var backpack_grid: GridContainer
var craft_list: VBoxContainer
var toast_label: Label
var toast_timer: float = 0.0
var icon_cache: Dictionary = {}

func setup(p_inventory: InventorySystem, p_player: Player) -> void:
	inventory = p_inventory
	player = p_player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	_build_ui()
	inventory.inventory_changed.connect(_refresh)
	inventory.hotbar_selected.connect(func(_i): _refresh())
	inventory.toast_message.connect(_show_toast)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory_toggle"):
		panel_open = not panel_open
		modal_panel.visible = panel_open
		if player:
			player.ui_blocks_input = panel_open
		_refresh()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.text = ""

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_timer = 4.0

func _build_ui() -> void:
	toast_label = Label.new()
	toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	toast_label.offset_top = -94
	toast_label.offset_bottom = -68
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(0.58, 1.0, 0.88))
	add_child(toast_label)

	var hb_center := CenterContainer.new()
	hb_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hb_center.offset_top = -64
	hb_center.offset_bottom = -10
	hb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hb_center)

	hotbar_container = HBoxContainer.new()
	hotbar_container.add_theme_constant_override("separation", 6)
	hb_center.add_child(hotbar_container)

	modal_panel = PanelContainer.new()
	modal_panel.visible = false
	modal_panel.position = Vector2(140, 110)
	modal_panel.custom_minimum_size = Vector2(1000, 480)
	add_child(modal_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	modal_panel.add_child(hbox)

	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(450, 0)
	hbox.add_child(left_v)

	var bp_title := Label.new()
	bp_title.text = "BACKPACK (24 Slots)  •  Tab / I to close"
	bp_title.add_theme_font_size_override("font_size", 15)
	bp_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.46))
	left_v.add_child(bp_title)

	backpack_grid = GridContainer.new()
	backpack_grid.columns = 6
	backpack_grid.add_theme_constant_override("h_separation", 6)
	backpack_grid.add_theme_constant_override("v_separation", 6)
	left_v.add_child(backpack_grid)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(right_v)

	var cr_title := Label.new()
	cr_title.text = "VRIL & AGARTHA CRAFTING"
	cr_title.add_theme_font_size_override("font_size", 15)
	cr_title.add_theme_color_override("font_color", Color(0.45, 0.98, 0.88))
	right_v.add_child(cr_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(scroll)

	craft_list = VBoxContainer.new()
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", 6)
	scroll.add_child(craft_list)

func _get_icon(path: String) -> Texture2D:
	if not icon_cache.has(path):
		icon_cache[path] = load(path)
	return icon_cache[path]

func _make_slot_button(idx: int, is_hotbar: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(68, 48)
	btn.add_theme_font_size_override("font_size", 11)
	var s := inventory.slots[idx]
	if s.is_empty():
		btn.text = str(idx + 1) if is_hotbar else "·"
	else:
		var info := ItemDefs.get_item(str(s["id"]))
		var short_name := str(info["name"]).substr(0, 7)
		btn.text = "%s
%d" % [short_name, int(s["count"])]
		btn.tooltip_text = "%s (x%d)" % [str(info["name"]), int(s["count"])]
		if info.has("icon"):
			btn.icon = _get_icon(str(info["icon"]))
			btn.expand_icon = true
		else:
			btn.modulate = info.get("color", Color.WHITE)
	if is_hotbar and idx == inventory.selected_hotbar:
		btn.text = "[" + btn.text + "]"
	btn.pressed.connect(func():
		if is_hotbar:
			inventory.select_hotbar(idx)
		elif not inventory.slots[idx].is_empty():
			var tmp := inventory.slots[inventory.selected_hotbar]
			inventory.slots[inventory.selected_hotbar] = inventory.slots[idx]
			inventory.slots[idx] = tmp
			inventory.inventory_changed.emit()
	)
	return btn

func _refresh() -> void:
	for c in hotbar_container.get_children():
		c.queue_free()
	for i in range(InventorySystem.HOTBAR_SIZE):
		hotbar_container.add_child(_make_slot_button(i, true))

	if not panel_open:
		return

	for c in backpack_grid.get_children():
		c.queue_free()
	for i in range(InventorySystem.HOTBAR_SIZE, InventorySystem.TOTAL_SLOTS):
		backpack_grid.add_child(_make_slot_button(i, false))

	for c in craft_list.get_children():
		c.queue_free()
	for recipe in VrilCrafting.RECIPES:
		var out_info := ItemDefs.get_item(str(recipe["output"]))
		var can := VrilCrafting.can_craft(inventory, recipe)
		var ing_parts: Array[String] = []
		for k in recipe["ingredients"].keys():
			ing_parts.append("%s x%d" % [ItemDefs.get_item(str(k))["name"], int(recipe["ingredients"][k])])
		var loom_tag := " [Needs Loom]" if recipe.get("requires_loom", false) else ""
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_size_override("font_size", 12)
		btn.disabled = not can
		btn.text = "%s x%d  (%s)%s" % [str(out_info["name"]), int(recipe["amount"]), ", ".join(ing_parts), loom_tag]
		btn.tooltip_text = str(recipe["desc"])
		btn.pressed.connect(func(): VrilCrafting.craft(inventory, recipe))
		craft_list.add_child(btn)
