extends Node3D

@onready var status_label: Label = $CanvasLayer/HUD/Status
@onready var hud: Control = $CanvasLayer/HUD
@onready var player: CharacterBody3D = $Player

var crop_visual: MeshInstance3D
var crop_stage := 0
var crop_timer := 0.0
var coins_label: Label
var in_game := false
var touch_joystick: Control

func _ready() -> void:
	_setup_inputs()
	_setup_environment()
	GameState.farm_status_changed.connect(_set_status)
	_set_status(GameState.tr_game("empty"))
	player.visible = false
	hud.visible = false
	var home := preload("res://scripts/home_menu.gd").new()
	$CanvasLayer.add_child(home)
	home.play_game.connect(_enter_game)
	var updater := preload("res://scripts/update_manager.gd").new()
	$CanvasLayer.add_child(updater)

func _process(delta: float) -> void:
	if in_game and GameState.planted and crop_stage < 3:
		crop_timer += delta
		if crop_timer >= 8.0:
			crop_timer = 0.0
			crop_stage += 1
			_update_crop_visual()
			if crop_stage == 3:
				_set_status("พืชโตเต็มที่แล้ว! กด E เพื่อเก็บเกี่ยว")
			else:
				_set_status("พืชกำลังเติบโต: " + str(crop_stage) + "/3")

func _setup_environment() -> void:
	var env_node := $WorldEnvironment
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9cce0")
	env.ambient_light_energy = 0.8
	env_node.environment = env

func _enter_game() -> void:
	in_game = true
	player.visible = true
	hud.visible = true
	for child in $CanvasLayer.get_children():
		if child is Control and child != hud:
			child.queue_free()
	_build_game_hud()

func _build_game_hud() -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(22, 18)
	top.add_theme_constant_override("separation", 12)
	hud.add_child(top)
	coins_label = Label.new()
	coins_label.add_theme_font_size_override("font_size", 20)
	top.add_child(coins_label)
	_update_coins()

	var interact := Button.new()
	interact.text = "ปลูก / เก็บเกี่ยว"
	interact.custom_minimum_size = Vector2(140, 54)
	interact.anchor_left = 1.0
	interact.anchor_right = 1.0
	interact.anchor_top = 1.0
	interact.anchor_bottom = 1.0
	interact.offset_left = -166
	interact.offset_right = -18
	interact.offset_top = -82
	interact.offset_bottom = -24
	interact.pressed.connect(_interact_farm)
	hud.add_child(interact)

	var jump := Button.new()
	jump.text = "กระโดด"
	jump.custom_minimum_size = Vector2(104, 50)
	jump.anchor_left = 1.0
	jump.anchor_right = 1.0
	jump.anchor_top = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -166
	jump.offset_right = -58
	jump.offset_top = -148
	jump.offset_bottom = -94
	jump.button_down.connect(func(): Input.action_press("jump"))
	jump.button_up.connect(func(): Input.action_release("jump"))
	hud.add_child(jump)

	var joystick := preload("res://scripts/touch_joystick.gd").new()
	joystick.name = "TouchJoystick"
	joystick.custom_minimum_size = Vector2(150,150)
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 20
	joystick.offset_right = 170
	joystick.offset_top = -174
	joystick.offset_bottom = -24
	joystick.direction_changed.connect(_on_joystick_direction)
	hud.add_child(joystick)
	touch_joystick = joystick

func _on_joystick_direction(direction: Vector2) -> void:
	_set_action("move_left", direction.x < -0.25)
	_set_action("move_right", direction.x > 0.25)
	_set_action("move_forward", direction.y < -0.25)
	_set_action("move_back", direction.y > 0.25)

func _set_action(action: String, pressed: bool) -> void:
	if pressed and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not pressed and Input.is_action_pressed(action):
		Input.action_release(action)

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
		crop_stage = 0
		crop_timer = 0.0
		_create_crop()
		_set_status("ปลูกแล้ว! รอให้พืชเติบโต")
	else:
		if crop_stage < 3:
			_set_status("พืชยังโตไม่เต็มที่")
			return
		GameState.planted = false
		crop_stage = 0
		if is_instance_valid(crop_visual):
			crop_visual.queue_free()
		GameState.coins += 10
		_update_coins()
		_set_status("เก็บเกี่ยวสำเร็จ  +10 coins")

func _create_crop() -> void:
	crop_visual = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.56
	crop_visual.mesh = mesh
	crop_visual.position = Vector3(2, 0.3, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#75b94f")
	crop_visual.material_override = material
	add_child(crop_visual)

func _update_crop_visual() -> void:
	if not is_instance_valid(crop_visual):
		return
	var sizes := [0.65, 1.0, 1.45]
	crop_visual.scale = Vector3.ONE * sizes[crop_stage-1]
	var material := StandardMaterial3D.new()
	material.albedo_color = [Color("#75b94f"),Color("#4b9e48"),Color("#e2bd50")][crop_stage-1]
	crop_visual.material_override = material

func _update_coins() -> void:
	if is_instance_valid(coins_label):
		coins_label.text = "🪙 " + str(GameState.coins)

func _set_status(message: String) -> void:
	status_label.text = message

func _show_settings() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "SYNCRO Settings"
	dialog.dialog_text = "SYNCRO Farm Life"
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
