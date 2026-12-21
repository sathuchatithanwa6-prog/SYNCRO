extends Node3D

const PORT := 24560
const MAX_PLAYERS := 16

var status_label: Label
@onready var hud: Control = $CanvasLayer/HUD
@onready var player: CharacterBody3D = $Player

var crop_visual: MeshInstance3D
var crop_stage := 0
var crop_timer := 0.0
var coins_label: Label
var touch_joystick: Control
var network_label: Label
var remote_players: Dictionary = {}
var last_network_send := 0.0
var multiplayer_dialog: AcceptDialog
var performance_sample_time := 0.0
var low_performance_mode := false
var configured_frame_cap := 60

func _ready() -> void:
	# Require a real Supabase account before entering the game world.
	var auth_layer := CanvasLayer.new()
	auth_layer.name = "AuthenticationLayer"
	auth_layer.layer = 100
	add_child(auth_layer)
	var auth_screen := preload("res://scripts/auth_screen.gd").new()
	auth_screen.name = "AuthScreen"
	auth_layer.add_child(auth_screen)
	hud.visible = false
	var auth_result = await auth_screen.authenticated
	GameState.set_meta("auth_user", auth_result.get("user", {}))
	GameState.set_meta("auth_access_token", str(auth_result.get("access_token", "")))
	GameState.set_meta("auth_refresh_token", str(auth_result.get("refresh_token", "")))
	auth_layer.queue_free()
	_configure_device_performance()
	_setup_inputs()
	_setup_environment()
	GameState.farm_status_changed.connect(_set_status)
	player.visible = true
	hud.visible = true
	_build_game_hud()
	_set_status("ยินดีต้อนรับสู่ SYNCRO Farm Life")
	await _show_loading_screen()
	_build_network_controls()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	get_viewport().size_changed.connect(_layout_hud)

func _process(delta: float) -> void:
	performance_sample_time += delta
	if performance_sample_time >= 2.5:
		performance_sample_time = 0.0
		_adjust_frame_limit()
	if GameState.planted and crop_stage < 3:
		crop_timer += delta
		if crop_timer >= 8.0:
			crop_timer = 0.0
			crop_stage += 1
			_update_crop_visual()
			_set_status("พืชพร้อมเก็บเกี่ยวแล้ว" if crop_stage == 3 else "พืชกำลังเติบโต: " + str(crop_stage) + "/3")
	last_network_send += delta
	if multiplayer.has_multiplayer_peer() and last_network_send >= 0.08:
		last_network_send = 0.0
		if multiplayer.is_server():
			_relay_position.rpc(1, player.global_position, player.camera_yaw)
		else:
			_submit_position.rpc_id(1, player.global_position, player.camera_yaw)


func _configure_device_performance() -> void:
	# Respect the user's saved video preference; otherwise use a conservative device default.
	var config := ConfigFile.new()
	config.load("user://syncro_settings.cfg")
	var default_cap := 30 if OS.get_processor_count() <= 4 else 60
	configured_frame_cap = clampi(int(config.get_value("video", "max_fps", default_cap)), 30, 60)
	Engine.max_fps = configured_frame_cap
	Engine.physics_ticks_per_second = 60
	if OS.has_feature("mobile"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _adjust_frame_limit() -> void:
	if not OS.has_feature("mobile") or configured_frame_cap <= 30:
		return
	var current_fps := Engine.get_frames_per_second()
	if current_fps < 28 and not low_performance_mode:
		low_performance_mode = true
		Engine.max_fps = 30
	elif current_fps >= 52 and low_performance_mode:
		low_performance_mode = false
		Engine.max_fps = 60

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

func _show_loading_screen() -> void:
	hud.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var background := ColorRect.new()
	background.color = Color("#101722")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 16)
	center.add_child(stack)
	var title := Label.new()
	title.text = "SYNCRO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.WHITE)
	stack.add_child(title)
	var message := Label.new()
	message.text = "กำลังเตรียมโลกของคุณ..."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Color("#c5d1df"))
	stack.add_child(message)
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(240, 12)
	progress.show_percentage = false
	stack.add_child(progress)
	var tween := create_tween()
	tween.tween_property(progress, "value", 100.0, 0.9)
	await tween.finished
	layer.queue_free()
	hud.visible = true

func _build_game_hud() -> void:
	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.anchor_right = 1.0
	top.offset_left = 18
	top.offset_top = 16
	top.offset_right = -18
	top.offset_bottom = 58
	top.add_theme_constant_override("separation", 10)
	hud.add_child(top)

	var title := Label.new()
	title.text = "SYNCRO"
	title.add_theme_font_size_override("font_size", 22)
	top.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	network_label = Label.new()
	network_label.text = "ออฟไลน์"
	network_label.add_theme_font_size_override("font_size", 14)
	top.add_child(network_label)

	var coins := Label.new()
	coins.name = "Coins"
	coins.add_theme_font_size_override("font_size", 18)
	top.add_child(coins)
	coins_label = coins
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
	joystick.custom_minimum_size = Vector2(150, 150)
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

	var status := Label.new()
	status.name = "Status"
	status.anchor_left = 0.5
	status.anchor_right = 0.5
	status.offset_left = -190
	status.offset_right = 190
	status.offset_top = 70
	status.offset_bottom = 104
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	hud.add_child(status)
	status_label = status

func _build_network_controls() -> void:
	var row := HBoxContainer.new()
	row.name = "NetworkControls"
	row.anchor_left = 0.0
	row.anchor_top = 0.0
	row.offset_left = 18
	row.offset_top = 68
	row.offset_right = 270
	row.offset_bottom = 112
	row.add_theme_constant_override("separation", 8)
	hud.add_child(row)

	var host := Button.new()
	host.text = "สร้างห้อง"
	host.custom_minimum_size = Vector2(112, 42)
	host.pressed.connect(_host_game)
	row.add_child(host)

	var join := Button.new()
	join.text = "เข้าร่วมห้อง"
	join.custom_minimum_size = Vector2(112, 42)
	join.pressed.connect(_show_join_dialog)
	row.add_child(join)

	var cloud_row := HBoxContainer.new()
	cloud_row.name = "CloudAndFriendsControls"
	cloud_row.offset_left = 18
	cloud_row.offset_top = 118
	cloud_row.offset_right = 330
	cloud_row.offset_bottom = 162
	cloud_row.add_theme_constant_override("separation", 8)
	hud.add_child(cloud_row)

	var friends := Button.new()
	friends.text = "เพื่อน"
	friends.custom_minimum_size = Vector2(86, 42)
	friends.pressed.connect(_open_social_dialog)
	cloud_row.add_child(friends)

	var cloud_save := Button.new()
	cloud_save.text = "Cloud Save"
	cloud_save.custom_minimum_size = Vector2(112, 42)
	cloud_save.pressed.connect(_save_cloud_world)
	cloud_row.add_child(cloud_save)

	var cloud_load := Button.new()
	cloud_load.text = "โหลดโลก"
	cloud_load.custom_minimum_size = Vector2(92, 42)
	cloud_load.pressed.connect(_load_cloud_world)
	cloud_row.add_child(cloud_load)


func _open_social_dialog() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "SYNCRO · ระบบเพื่อน"
	dialog.min_size = Vector2i(360, 460)
	add_child(dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	dialog.add_child(content)
	var hint := Label.new()
	hint.text = "ค้นหาด้วยชื่อผู้ใช้ที่ตรงกัน"
	content.add_child(hint)
	var username := LineEdit.new()
	username.placeholder_text = "ชื่อผู้ใช้"
	username.custom_minimum_size.y = 44
	content.add_child(username)
	var search := Button.new()
	search.text = "ค้นหาผู้เล่น"
	search.custom_minimum_size.y = 42
	content.add_child(search)
	var result_label := Label.new()
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(result_label)
	var request_button := Button.new()
	request_button.text = "ส่งคำขอเป็นเพื่อน"
	request_button.disabled = true
	content.add_child(request_button)
	var divider := HSeparator.new()
	content.add_child(divider)
	var incoming_title := Label.new()
	incoming_title.text = "คำขอที่ได้รับ"
	content.add_child(incoming_title)
	var requests_box := VBoxContainer.new()
	content.add_child(requests_box)
	var selected_id := [""]
	search.pressed.connect(func():
		var query := username.text.strip_edges()
		if query.is_empty():
			result_label.text = "กรอกชื่อผู้ใช้ก่อน"
			return
		result_label.text = "กำลังค้นหา..."
		request_button.disabled = true
		var response: Dictionary = await SyncroBackend.search_profile(query)
		if not response.ok:
			result_label.text = "ค้นหาไม่สำเร็จ: " + str(response.error)
			return
		var rows: Array = response.data if response.data is Array else []
		if rows.is_empty():
			result_label.text = "ไม่พบชื่อผู้ใช้นี้"
			return
		var profile: Dictionary = rows[0]
		var own_id := str(GameState.get_meta("auth_user", {}).get("id", ""))
		if str(profile.get("id", "")) == own_id:
			result_label.text = "นี่คือบัญชีของคุณ"
			return
		selected_id[0] = str(profile.get("id", ""))
		result_label.text = str(profile.get("display_name", profile.get("username", "ผู้เล่น"))) + "  @" + str(profile.get("username", ""))
		request_button.disabled = false
	)
	request_button.pressed.connect(func():
		if selected_id[0].is_empty():
			return
		request_button.disabled = true
		var response: Dictionary = await SyncroBackend.send_friend_request(selected_id[0])
		result_label.text = "ส่งคำขอแล้ว" if response.ok else "ส่งไม่สำเร็จ: " + str(response.error)
	)
	var incoming: Dictionary = await SyncroBackend.incoming_requests()
	if incoming.ok:
		var own_id := str(GameState.get_meta("auth_user", {}).get("id", ""))
		var count := 0
		for item in incoming.data:
			if str(item.get("receiver_id", "")) != own_id:
				continue
			count += 1
			var actions := HBoxContainer.new()
			var label := Label.new()
			label.text = "คำขอจาก " + str(item.get("sender_id", "")).substr(0, 8)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			actions.add_child(label)
			var accept := Button.new()
			accept.text = "ยอมรับ"
			accept.pressed.connect(_respond_to_friend.bind(str(item.get("id", "")), true, dialog))
			actions.add_child(accept)
			var decline := Button.new()
			decline.text = "ปฏิเสธ"
			decline.pressed.connect(_respond_to_friend.bind(str(item.get("id", "")), false, dialog))
			actions.add_child(decline)
			requests_box.add_child(actions)
		if count == 0:
			var empty := Label.new()
			empty.text = "ยังไม่มีคำขอเป็นเพื่อน"
			requests_box.add_child(empty)
	else:
		var error_label := Label.new()
		error_label.text = "โหลดคำขอไม่ได้: " + str(incoming.error)
		requests_box.add_child(error_label)
	dialog.popup_centered()

func _respond_to_friend(request_id: String, accepted: bool, dialog: AcceptDialog) -> void:
	var result: Dictionary = await SyncroBackend.respond_friend_request(request_id, accepted)
	_set_status("อัปเดตคำขอเพื่อนแล้ว" if result.ok else "อัปเดตไม่สำเร็จ: " + str(result.error))
	if result.ok and is_instance_valid(dialog):
		dialog.queue_free()
		_open_social_dialog()

func _current_world_data() -> Dictionary:
	return {
		"version": 1,
		"coins": GameState.coins,
		"planted": GameState.planted,
		"crop_stage": crop_stage,
		"crop_timer": crop_timer,
		"player_position": [player.position.x, player.position.y, player.position.z],
		"saved_at": Time.get_datetime_string_from_system(true)
	}

func _save_cloud_world() -> void:
	_set_status("กำลังบันทึกโลกขึ้น Cloud...")
	var result: Dictionary = await SyncroBackend.save_world(_current_world_data())
	_set_status("บันทึกโลกบน Cloud สำเร็จ" if result.ok else "บันทึกไม่สำเร็จ: " + str(result.error))

func _load_cloud_world() -> void:
	_set_status("กำลังโหลดข้อมูลโลก...")
	var result: Dictionary = await SyncroBackend.load_world()
	if not result.ok:
		_set_status("โหลดโลกไม่สำเร็จ: " + str(result.error))
		return
	var rows: Array = result.data if result.data is Array else []
	if rows.is_empty() or not rows[0].get("world_data", {}) is Dictionary:
		_set_status("ยังไม่มีข้อมูล Cloud Save")
		return
	var data: Dictionary = rows[0].get("world_data", {})
	GameState.coins = maxi(0, int(data.get("coins", 100)))
	GameState.planted = bool(data.get("planted", false))
	crop_stage = clampi(int(data.get("crop_stage", 0)), 0, 3)
	crop_timer = maxf(0.0, float(data.get("crop_timer", 0.0)))
	var position_data: Array = data.get("player_position", [0.0, 1.2, 4.0])
	if position_data.size() == 3:
		player.position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	if is_instance_valid(crop_visual):
		crop_visual.queue_free()
	if GameState.planted:
		_create_crop()
		if crop_stage > 0:
			_update_crop_visual()
	_update_coins()
	_set_status("โหลดโลกจาก Cloud สำเร็จ")

func _layout_hud() -> void:
	if is_instance_valid(touch_joystick):
		touch_joystick.offset_top = -174
		touch_joystick.offset_bottom = -24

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
	crop_visual.scale = Vector3.ONE * sizes[crop_stage - 1]
	var material := StandardMaterial3D.new()
	material.albedo_color = [Color("#75b94f"), Color("#4b9e48"), Color("#e2bd50")][crop_stage - 1]
	crop_visual.material_override = material

func _update_coins() -> void:
	if is_instance_valid(coins_label):
		coins_label.text = "Coins: " + str(GameState.coins)

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _show_settings() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "ตั้งค่า SYNCRO"
	dialog.dialog_text = "ต้องการออกจากระบบบัญชีนี้หรือไม่?"
	dialog.ok_button_text = "ออกจากระบบ"
	dialog.cancel_button_text = "ยกเลิก"
	dialog.confirmed.connect(_logout)
	add_child(dialog)
	dialog.popup_centered()

func _logout() -> void:
	preload("res://scripts/auth_screen.gd").clear_saved_session()
	get_tree().reload_current_scene()

func _host_game() -> void:
	if multiplayer.has_multiplayer_peer():
		_set_status("คุณอยู่ในห้องแล้ว")
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_PLAYERS)
	if error != OK:
		_set_status("สร้างห้องไม่สำเร็จ: " + error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	network_label.text = "ห้องของคุณ · พอร์ต " + str(PORT)
	_set_status("สร้างห้องแล้ว แชร์ IP และพอร์ต " + str(PORT) + " ให้เพื่อน")

func _show_join_dialog() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "เข้าร่วมห้อง SYNCRO"
	dialog.dialog_text = "ใส่ IP หรือโดเมนของเครื่องที่เปิดห้อง (พอร์ต " + str(PORT) + ")"
	var input := LineEdit.new()
	input.placeholder_text = "เช่น 203.0.113.10"
	input.custom_minimum_size.x = 280
	dialog.add_child(input)
	dialog.confirmed.connect(_join_game.bind(input))
	add_child(dialog)
	dialog.popup_centered()

func _join_game(input: LineEdit) -> void:
	var address := input.text.strip_edges()
	if address.is_empty():
		_set_status("กรุณาใส่ IP หรือโดเมน")
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)
	if error != OK:
		_set_status("เชื่อมต่อไม่สำเร็จ: " + error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	network_label.text = "กำลังเชื่อมต่อ..."
	_set_status("กำลังเชื่อมต่อห้อง " + address)

func _on_connected_to_server() -> void:
	network_label.text = "ออนไลน์"
	_set_status("เชื่อมต่อห้องสำเร็จ")

func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = null
	network_label.text = "ออฟไลน์"
	_set_status("เชื่อมต่อไม่สำเร็จ ตรวจสอบ IP และพอร์ต")

func _on_server_disconnected() -> void:
	_clear_remote_players()
	network_label.text = "ออฟไลน์"
	_set_status("การเชื่อมต่อกับห้องสิ้นสุดลง")

func _on_peer_connected(peer_id: int) -> void:
	_spawn_remote_player(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if remote_players.has(peer_id):
		remote_players[peer_id].queue_free()
		remote_players.erase(peer_id)

func _spawn_remote_player(peer_id: int) -> void:
	if remote_players.has(peer_id):
		return
	var avatar_scene: PackedScene = preload("res://scenes/avatar_visual.tscn")
	var avatar: Node3D = avatar_scene.instantiate()
	avatar.name = "RemotePlayer_" + str(peer_id)
	add_child(avatar)
	remote_players[peer_id] = avatar

@rpc("any_peer", "call_remote", "unreliable")
func _submit_position(position: Vector3, yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	_relay_position.rpc(sender, position, yaw)

@rpc("authority", "call_remote", "unreliable")
func _relay_position(peer_id: int, position: Vector3, yaw: float) -> void:
	if not remote_players.has(peer_id):
		_spawn_remote_player(peer_id)
	var avatar: Node3D = remote_players[peer_id]
	avatar.position = position
	avatar.rotation.y = yaw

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


func _clear_remote_players() -> void:
	for peer_id in remote_players.keys():
		var avatar: Node3D = remote_players[peer_id]
		if is_instance_valid(avatar):
			avatar.queue_free()
	remote_players.clear()
