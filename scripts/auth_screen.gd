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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_show_mode("welcome")
	call_deferred("_restore_session")

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101827")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1b2738")
	style.set_corner_radius_all(22)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 480)
	panel.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	scroll.add_child(stack)
	var logo := Label.new()
	logo.text = "SYNCRO"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 32)
	logo.add_theme_color_override("font_color", Color.WHITE)
	stack.add_child(logo)
	var subtitle := Label.new()
	subtitle.text = "โลกของคุณ เริ่มต้นได้ที่นี่"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("#aebbd0"))
	stack.add_child(subtitle)
	username_input = _field("ชื่อผู้ใช้", stack)
	email_input = _field("อีเมล", stack)
	password_input = _field("รหัสผ่าน", stack)
	password_input.secret = true
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("#f2c879"))
	stack.add_child(status_label)
	var signup := _button("สมัครสมาชิก", stack)
	signup.pressed.connect(func(): _show_mode("signup"))
	var login := _button("เข้าสู่ระบบ", stack)
	login.pressed.connect(func(): _show_mode("login"))
	var submit := _button("ดำเนินการต่อ", stack, true)
	submit.pressed.connect(_submit)
	var recover := _button("ลืมรหัสผ่าน", stack)
	recover.pressed.connect(_recover_password)
	var back := _button("กลับ", stack)
	back.pressed.connect(func(): _show_mode("welcome"))
	request_node = HTTPRequest.new()
	request_node.timeout = 25
	add_child(request_node)

func _field(hint: String, parent: VBoxContainer) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.custom_minimum_size.y = 48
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
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#426cf5") if primary else Color("#304158")
	style.set_corner_radius_all(11)
	button.add_theme_stylebox_override("normal", style)
	parent.add_child(button)
	return button

func _show_mode(next_mode: String) -> void:
	mode = next_mode
	username_input.visible = mode == "signup"
	email_input.visible = mode == "signup" or mode == "login" or mode == "recover"
	password_input.visible = mode == "signup" or mode == "login"
	status_label.text = "เลือกสมัครสมาชิกหรือเข้าสู่ระบบ" if mode == "welcome" else ("กรอกชื่อผู้ใช้ อีเมล และรหัสผ่านอย่างน้อย 8 ตัว" if mode == "signup" else ("กรอกอีเมลเพื่อรับลิงก์ตั้งรหัสผ่านใหม่" if mode == "recover" else "เข้าสู่ระบบด้วยอีเมลและรหัสผ่าน"))
	for child in get_child(1).get_child(0).get_child(0).get_children():
		if child is Button:
			child.visible = (child.text == "สมัครสมาชิก" or child.text == "เข้าสู่ระบบ") if mode == "welcome" else ((child.text == "ดำเนินการต่อ" or child.text == "กลับ") or (child.text == "ลืมรหัสผ่าน" and mode == "login"))

func _restore_session() -> void:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return
	var refresh_token := str(config.get_value("auth", "refresh_token", ""))
	if refresh_token.is_empty():
		return
	status_label.text = "กำลังตรวจสอบเซสชันเดิม..."
	var payload := {"refresh_token": refresh_token}
	var ok := await _request("/auth/v1/token?grant_type=refresh_token", payload)
	if ok and _last_session.has("access_token"):
		_accept_session(_last_session)
	else:
		_clear_session()
		status_label.text = "เซสชันหมดอายุ กรุณาเข้าสู่ระบบอีกครั้ง"

var _last_session: Dictionary = {}

func _request(endpoint: String, payload: Dictionary) -> bool:
	if busy:
		return false
	busy = true
	var headers := PackedStringArray(["Content-Type: application/json", "apikey: " + SUPABASE_KEY])
	var err := request_node.request(SUPABASE_URL + endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		busy = false
		status_label.text = "เชื่อมต่อไม่ได้: " + error_string(err)
		return false
	var response = await request_node.request_completed
	busy = false
	var parsed = JSON.parse_string(response[3].get_string_from_utf8())
	if response[1] < 200 or response[1] >= 300:
		var message := "ดำเนินการไม่สำเร็จ"
		if parsed is Dictionary:
			message = str(parsed.get("msg", parsed.get("message", parsed.get("error_description", parsed.get("error", message)))))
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
	if mode == "signup":
		var username := username_input.text.strip_edges()
		if username.length() < 3 or username.length() > 24 or password.length() < 8 or not email.contains("@"):
			status_label.text = "กรอกชื่อผู้ใช้ 3–24 ตัว อีเมลที่ถูกต้อง และรหัสผ่านอย่างน้อย 8 ตัว"
			return
		var payload := {"email": email, "password": password, "data": {"username": username, "display_name": username}}
		status_label.text = "กำลังสร้างบัญชี..."
		if await _request("/auth/v1/signup", payload):
			if _last_session.has("access_token"):
				_accept_session(_last_session)
			else:
				_show_mode("login")
				status_label.text = "สมัครแล้ว กรุณาเปิดอีเมลเพื่อยืนยันบัญชี แล้วกลับมาเข้าสู่ระบบ"
	elif mode == "login":
		if not email.contains("@") or password.is_empty():
			status_label.text = "กรุณากรอกอีเมลและรหัสผ่าน"
			return
		status_label.text = "กำลังเข้าสู่ระบบ..."
		if await _request("/auth/v1/token?grant_type=password", {"email": email, "password": password}):
			if _last_session.has("access_token"):
				_accept_session(_last_session)
			else:
				status_label.text = "ไม่พบข้อมูลเซสชัน กรุณาลองใหม่"

func _recover_password() -> void:
	if mode != "login" or busy:
		return
	_show_mode("recover")
	var email := email_input.text.strip_edges()
	if not email.contains("@"):
		status_label.text = "กรอกอีเมลบัญชีของคุณก่อน แล้วกดลืมรหัสผ่านอีกครั้ง"
		return
	status_label.text = "กำลังส่งคำขอ..."
	if await _request("/auth/v1/recover", {"email": email}):
		status_label.text = "ส่งคำขอตั้งรหัสผ่านใหม่แล้ว หากอีเมลไม่เข้าให้ตรวจสอบ Spam"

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
	var config := ConfigFile.new()
	config.set_value("auth", "refresh_token", "")
	config.save(SESSION_PATH)
