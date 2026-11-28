extends Control
## Atmospheric HD Pixel-Art Start Screen for Agartha's Gem.

@onready var seed_input: LineEdit = $CenterPanel/Card/VBox/SeedRow/SeedInput
@onready var mote_layer: Control = $MoteLayer

var motes: Array[Dictionary] = []

func _ready() -> void:
	seed_input.text = str(GameManager.current_seed)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(42):
		motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"vy": rng.randf_range(-18.0, -6.0),
			"r": rng.randf_range(1.5, 3.8),
			"phase": rng.randf_range(0.0, TAU),
			"cyan": rng.randf() < 0.65,
		})

func _process(delta: float) -> void:
	for m in motes:
		m["y"] = float(m["y"]) + float(m["vy"]) * delta
		m["phase"] = float(m["phase"]) + delta * 2.2
		if float(m["y"]) < -10.0:
			m["y"] = 730.0
	mote_layer.queue_redraw()

func _on_play_pressed() -> void:
	var txt := seed_input.text.strip_edges()
	if txt.is_valid_int():
		GameManager.current_seed = int(txt)
	elif txt != "":
		GameManager.current_seed = abs(txt.hash()) % 999999
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_random_seed_pressed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	GameManager.current_seed = rng.randi_range(10000, 999999)
	seed_input.text = str(GameManager.current_seed)

func _on_fullscreen_pressed() -> void:
	GameManager.toggle_fullscreen()

func _on_quit_pressed() -> void:
	get_tree().quit()
