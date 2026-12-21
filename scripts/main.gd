extends Node3D

@onready var status_label: Label = $CanvasLayer/HUD/Status
@onready var hud: Control = $CanvasLayer/HUD
@onready var player: CharacterBody3D = $Player

var crop_visual: MeshInstance3D
var in_game := false

func _ready() -> void:
	_setup_inputs()
	GameState.farm_status_changed.connect(_set_status)
	_set_status(GameState.tr_game("empty"))
	player.visible = false
	hud.visible = false
	var home := preload("res://scripts/home_menu.gd").new()
	$CanvasLayer.add_child(home)
	home.play_game.connect(_enter_game)

func _enter_game() -> void:
	in_game = true
	player.visible = true
	hud.visible = true
	for child in $CanvasLayer.get_children():
		if child is Control and child != hud:
			child.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not in_game:
		return
	if event.is_action_pressed("interact"):
		_interact_farm()
	elif event.is_action_pressed("settings"):
		_show_settings()

func _interact_farm() -> void:
	if not GameState.planted:
		GameState.planted = true
		_create_crop()
		_set_status(GameState.tr_game("grown"))
	else:
		GameState.planted = false
		if is_instance_valid(crop_visual):
			crop_visual.queue_free()
		GameState.coins += 10
		_set_status(GameState.tr_game("empty") + "  |  +10 coins")

func _create_crop() -> void:
	crop_visual = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.45
	mesh.height = 0.9
	crop_visual.mesh = mesh
	crop_visual.position = Vector3(2, 0.55, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.72, 0.3)
	crop_visual.material_override = material
	add_child(crop_visual)

func _set_status(message: String) -> void:
	status_label.text = message

func _show_settings() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "SYNCRO Settings"
	dialog.dialog_text = "Language: Thai / English / Japanese\nLanguage selection is available in the starter build."
	add_child(dialog)
	dialog.popup_centered()

func _setup_inputs() -> void:
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("jump", KEY_SPACE)
	_add_key("interact", KEY_E)
	_add_key("settings", KEY_ESCAPE)

func _add_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
