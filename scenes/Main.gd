extends Control
## Goal 1 Boot Verification Scene for Agartha's Gem.
## Confirms 640x360 Nearest-neighbor viewport, GameManager autoload, and F11 fullscreen toggle.

@onready var status_label: Label = $CenterContainer/VBoxContainer/StatusLabel

func _ready() -> void:
	_refresh_status()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_fullscreen"):
		_refresh_status()

func _refresh_status() -> void:
	var vp := get_viewport_rect().size
	status_label.text = "Viewport: %dx%d | Seed: %d | Stratum: %s\nPress F11 to toggle Fullscreen  •  Goal 1 Scaffold Ready" % [
		int(vp.x),
		int(vp.y),
		GameManager.current_seed,
		GameManager.get_stratum_name(360)
	]
