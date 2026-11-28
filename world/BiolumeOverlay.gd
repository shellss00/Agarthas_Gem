extends Node2D
## Renders interactive Shambhala Ruin Chests and bioluminescent glow halos
## around Vril Crystals, Glow-Cap mushrooms, Glow-Iron, and Sol-Core Adamant.

var world_map: WorldMap
var pulse_t: float = 0.0

func bind_world(p_world_map: WorldMap) -> void:
	world_map = p_world_map
	queue_redraw()

func _process(delta: float) -> void:
	pulse_t += delta * 2.6
	queue_redraw()

func _draw() -> void:
	if not world_map or not world_map.world_gen:
		return
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	var half_vp := get_viewport_rect().size * 0.5 + Vector2(48, 48)
	var center := cam.get_screen_center_position()
	var min_x := clampi(int(floor((center.x - half_vp.x) / float(GameManager.TILE_SIZE))), 0, world_map.world_gen.width - 1)
	var max_x := clampi(int(ceil((center.x + half_vp.x) / float(GameManager.TILE_SIZE))), 0, world_map.world_gen.width - 1)
	var min_y := clampi(int(floor((center.y - half_vp.y) / float(GameManager.TILE_SIZE))), 0, world_map.world_gen.height - 1)
	var max_y := clampi(int(ceil((center.y + half_vp.y) / float(GameManager.TILE_SIZE))), 0, world_map.world_gen.height - 1)

	var eclipse_boost := 1.6 if GameManager.current_sun_phase == GameManager.SunPhase.ECLIPSE else 1.0
	var pulse := 0.85 + sin(pulse_t) * 0.15

	# Draw bioluminescent glow halos
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var id := world_map.get_fg_tile(Vector2i(x, y))
			var col := Color(0, 0, 0, 0)
			if id == TileDefs.Id.VRIL_CRYSTAL:
				col = Color(0.28, 1.0, 0.80, 0.16 * eclipse_boost * pulse)
			elif id == TileDefs.Id.FUNGAL_CAP:
				col = Color(0.18, 0.90, 0.96, 0.14 * eclipse_boost * pulse)
			elif id == TileDefs.Id.SOL_CORE_ORE:
				col = Color(1.0, 0.55, 0.16, 0.16 * pulse)
			if col.a > 0.0:
				draw_circle(Vector2(x * GameManager.TILE_SIZE + GameManager.TILE_SIZE / 2, y * GameManager.TILE_SIZE + GameManager.TILE_SIZE / 2), float(GameManager.TILE_SIZE) * pulse, col)

	# Draw 16-bit Shambhala / Lemurian Loot Chests
	for ct in world_map.chests.keys():
		if ct.x < min_x or ct.x > max_x or ct.y < min_y or ct.y > max_y:
			continue
		var opened: bool = world_map.chests[ct]["opened"]
		var tl := Vector2(ct.x * GameManager.TILE_SIZE + 2, ct.y * GameManager.TILE_SIZE + 6)
		var body_col := Color(0.45, 0.36, 0.28) if opened else Color(0.20, 0.62, 0.54)
		var trim_col := Color(0.65, 0.56, 0.42) if opened else Color(0.98, 0.84, 0.36)
		draw_rect(Rect2(tl, Vector2(20, 16)), body_col)
		draw_rect(Rect2(tl, Vector2(20, 5)), trim_col)
		draw_rect(Rect2(tl + Vector2(5, 4), Vector2(4, 3)), Color(0.98, 0.96, 0.72))
		if not opened:
			draw_circle(tl + Vector2(7, 5), 11.0 * pulse, Color(0.98, 0.86, 0.42, 0.16))
