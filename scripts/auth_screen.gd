extends Control

signal authenticated(session: Dictionary)

const SUPABASE_URL := "https://ornbzyefxrhjlczgdked.supabase.co"
const SUPABASE_KEY := "sb_publishable_QVkBBZmsIiuSa8BqAXr1Kw_YAe7kDeQ"
const SESSION_PATH := "user://syncro_auth.cfg"

var mode := "welcome"
var status_label: Label
var username_input: LineEdit
var email_input: LineEdit
var password_input: LineEdit
var request_node: HTTPRequest
var busy := false
var _last_http_status := 0
var _last_session: Dictionary = {}
var stack: VBoxContainer
var signup_button: Button
var login_button: Button
var submit_button: Button
var back_button: Button
var saved_session_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_show_mode("welcome")
	_update_saved_session_button()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101827")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18
	center.offset_right = -18
	center.offset_top = 18
	center.offset_bottom = -18
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#1b2738")
	panel_style.set_corner_radius_all(22)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 24
	panel_style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	scroll.add_child(stack)

	var logo := Label.new()
	logo.text = "SYNCRO"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 34)
	logo.add_theme_color_override("font_color", Color.WHITE)
	stack.add_child(logo)

	var subtitle := Label.new()
	subtitle.text = "สร้างโลกของคุณ แล้วออกไปผจญภัย"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", Color("#aebbd0"))
	stack.add_child(subtitle)

	username_input = _field("ชื่อผู้ใช้", stack)
	email_input = _field("อีเมล", stack)
	password_input = _field("รหัสผ่าน", stack)
	password_input.secret = true

	status_label = Label.new()
	status_label.custom_minimum_size.y = 42
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("#f2c879"))
	stack.add_child(status_label)

	signup_button = _button("สมัครสมาชิก", stack)
	signup_button.pressed.connect(func(): _show_mode("signup"))
	login_button = _button("เข้าสู่ระบบ", stack)
	login_button.pressed.connect(func(): _show_mode("login"))
	saved_session_button = _button("ใช้บัญชีที่เคยเข้าสู่ระบบ", stack)
	saved_session_button.pressed.connect(_restore_session)
	submit_button = _button("ดำเนินการต่อ", stack, true)
	submit_button.pressed.connect(_submit)
	back_button = _button("กลับ", stack)
	back_button.pressed.connect(func(): _show_mode("welcome"))

	request_node = HTTPRequest.new()
	request_node.timeout = 25
	add_child(request_node)

func _field(hint: String, parent: VBoxContainer) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.custom_minimum_size.y = 48
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 15)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#26364b")
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	field.add_theme_stylebox_override("normal", style)
	field.add_theme_color_override("font_color", Color.WHITE)
	field.add_theme_color_override("font_placeholder_color", Color("#a4b2c5"))
	parent.add_child(field)
	return field

func _button(caption: String, parent: VBoxContainer, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#426cf5") if primary else Color("#304158")
	style.set_corner_radius_all(11)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color("#527bff") if primary else Color("#3b506b")
	button.add_theme_stylebox_override("hover", hover)
	parent.add_child(button)
	return button

func _show_mode(next_mode: String) -> void:
	mode = next_mode
	username_input.visible = mode == "signup"
	email_input.visible = mode == "signup" or mode == "login"
	password_input.visible = mode == "signup" or mode == "login"
	signup_button.visible = mode == "welcome"
	login_button.visible = mode == "welcome"
	saved_session_button.visible = mode == "welcome" and _has_saved_session()
	submit_button.visible = mode == "signup" or mode == "login"
	back_button.visible = mode != "welcome"
	match mode:
		"welcome":
			status_label.text = "เลือกสมัครสมาชิกหรือเข้าสู่ระบบ"
		"signup":
			status_label.text = "ตั้งชื่อผู้ใช้ กรอกอีเมล และตั้งรหัสผ่านอย่างน้อย 8 ตัว"
		"login":
			status_label.text = "เข้าสู่ระบบด้วยอีเมลและรหัสผ่าน"

func _has_saved_session() -> bool:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return false
	return not str(config.get_value("auth", "refresh_token", "")).is_empty()

func _update_saved_session_button() -> void:
	if is_instance_valid(saved_session_button):
		saved_session_button.visible = mode == "welcome" and _has_saved_session()

func _restore_session() -> void:
	if busy:
		return
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		status_label.text = "ไม่พบบัญชีที่บันทึกไว้ กรุณาเข้าสู่ระบบ"
		return
	var refresh_token := str(config.get_value("auth", "refresh_token", ""))
	if refresh_token.is_empty():
		status_label.text = "ไม่พบบัญชีที่บันทึกไว้ กรุณาเข้าสู่ระบบ"
		return
	status_label.text = "กำลังตรวจสอบบัญชีเดิม..."
	if await _request("/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token}):
		if _last_session.has("access_token"):
			_accept_session(_last_session)
		else:
			status_label.text = "เซิร์ฟเวอร์ไม่ส่งข้อมูลเซสชันกลับมา"
	elif _last_http_status == 400 or _last_http_status == 401:
		_clear_session()
		_update_saved_session_button()
		status_label.text = "เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่"
	else:
		status_label.text = "เชื่อมต่อไม่ได้ ตรวจสอบอินเทอร์เน็ตแล้วลองอีกครั้ง"

func _request(endpoint: String, payload: Dictionary) -> bool:
	if busy:
		return false
	busy = true
	_last_session = {}
	_last_http_status = 0
	var headers := PackedStringArray(["Content-Type: application/json", "apikey: " + SUPABASE_KEY])
	var err := request_node.request(SUPABASE_URL + endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		busy = false
		status_label.text = "เชื่อมต่อไม่ได้: " + error_string(err)
		return false
	var response = await request_node.request_completed
	busy = false
	_last_http_status = int(response[1])
	var response_body: String = response[3].get_string_from_utf8()
	var parsed = JSON.parse_string(response_body)
	if int(response[0]) != HTTPRequest.RESULT_SUCCESS:
		status_label.text = "เชื่อมต่อเซิร์ฟเวอร์ไม่สำเร็จ (" + str(response[0]) + ") กรุณาตรวจสอบอินเทอร์เน็ต"
		return false
	if response[1] < 200 or response[1] >= 300:
		var message := "เซิร์ฟเวอร์ปฏิเสธคำขอ"
		var error_code := ""
		if parsed is Dictionary:
			message = str(parsed.get("msg", parsed.get("message", parsed.get("error_description", parsed.get("error", message)))))
			error_code = str(parsed.get("error_code", parsed.get("code", "")))
		if not error_code.is_empty() and error_code != message:
			message += " [" + error_code + "]"
		message += " (HTTP " + str(_last_http_status) + ")"
		status_label.text = message
		return false
	if parsed is Dictionary:
		_last_session = parsed
		return true
	status_label.text = "เซิร์ฟเวอร์ตอบกลับข้อมูลไม่ถูกต้อง"
	return false

func _submit() -> void:
	if busy:
		return
	var email := email_input.text.strip_edges()
	var password := password_input.text
	if not email.contains("@") or password.length() < 8:
		status_label.text = "กรุณากรอกอีเมลและรหัสผ่านอย่างน้อย 8 ตัว"
		return
	if mode == "signup":
		var username := username_input.text.strip_edges()
		var username_regex := RegEx.new()
		username_regex.compile("^[A-Za-z0-9_]{3,24}$")
		if username_regex.search(username) == null:
			status_label.text = "ชื่อผู้ใช้ต้องมี 3–24 ตัว ใช้ a-z, 0-9 หรือ _ เท่านั้น"
			return
		status_label.text = "กำลังสร้างบัญชี..."
		var payload := {"email": email, "password": password, "data": {"username": username, "display_name": username}}
		if await _request("/auth/v1/signup", payload):
			if _last_session.has("access_token"):
				_accept_session(_last_session)
			else:
				email_input.text = email
				_show_mode("login")
				status_label.text = "สมัครแล้ว เปิดอีเมลเพื่อยืนยันบัญชี จากนั้นกลับมาเข้าสู่ระบบ"
	elif mode == "login":
		status_label.text = "กำลังเข้าสู่ระบบ..."
		if await _request("/auth/v1/token?grant_type=password", {"email": email, "password": password}):
			if _last_session.has("access_token"):
				_accept_session(_last_session)
			else:
				status_label.text = "ไม่พบข้อมูลเซสชัน กรุณาลองใหม่"

func _accept_session(session: Dictionary) -> void:
	var refresh_token := str(session.get("refresh_token", ""))
	if not refresh_token.is_empty():
		var config := ConfigFile.new()
		config.set_value("auth", "refresh_token", refresh_token)
		var save_error := config.save(SESSION_PATH)
		if save_error != OK:
			status_label.text = "เข้าสู่ระบบแล้ว แต่บันทึกเซสชันไม่ได้: " + error_string(save_error)
			return
	authenticated.emit(session)
	queue_free()

func _clear_session() -> void:
	clear_saved_session()

static func clear_saved_session() -> void:
	var config := ConfigFile.new()
	config.set_value("auth", "refresh_token", "")
	config.save(SESSION_PATH)
