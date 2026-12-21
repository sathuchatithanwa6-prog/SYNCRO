extends Control

const RELEASES_API := "https://api.github.com/repos/sathuchatithanwa6-prog/SYNCRO/releases/latest"
const REPOSITORY_URL := "https://github.com/sathuchatithanwa6-prog/SYNCRO/releases"

var request_node: HTTPRequest
var update_button: Button
var current_version := "0.1.0"
var latest_version := ""
var release_page := REPOSITORY_URL
var apk_url := ""
var release_notes := ""
var checking := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	current_version = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	request_node = HTTPRequest.new()
	request_node.timeout = 15.0
	add_child(request_node)
	request_node.request_completed.connect(_on_request_completed)
	_build_button()
	check_for_updates()

func _build_button() -> void:
	update_button = Button.new()
	update_button.text = "ตรวจสอบอัปเดต"
	update_button.tooltip_text = "ตรวจสอบเวอร์ชันล่าสุดของ SYNCRO"
	update_button.custom_minimum_size = Vector2(150, 42)
	update_button.anchor_left = 1.0
	update_button.anchor_right = 1.0
	update_button.offset_left = -174
	update_button.offset_right = -18
	update_button.offset_top = 18
	update_button.offset_bottom = 60
	update_button.pressed.connect(_on_update_button_pressed)
	add_child(update_button)

func check_for_updates() -> void:
	if checking:
		return
	checking = true
	update_button.disabled = true
	update_button.text = "กำลังตรวจสอบ..."
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2022-11-28",
		"User-Agent: SYNCRO-Game-Updater"
	])
	var error := request_node.request(RELEASES_API, headers)
	if error != OK:
		checking = false
		update_button.disabled = false
		update_button.text = "ตรวจสอบอัปเดต"
		_show_message("ตรวจสอบอัปเดตไม่ได้", "ไม่สามารถเริ่มการเชื่อมต่อได้ กรุณาลองใหม่เมื่อมีอินเทอร์เน็ต")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	checking = false
	update_button.disabled = false
	update_button.text = "ตรวจสอบอัปเดต"
	if result != HTTPRequest.RESULT_SUCCESS:
		_show_message("เชื่อมต่อไม่สำเร็จ", "ตรวจสอบอินเทอร์เน็ตแล้วลองอีกครั้ง")
		return
	if response_code == 404:
		_show_message("ยังไม่มีรุ่นเผยแพร่", "โปรเจกต์ยังไม่มี GitHub Release ล่าสุด\nเวอร์ชันที่ติดตั้ง: " + current_version)
		return
	if response_code == 403 or response_code == 429:
		_show_message("ถูกจำกัดการตรวจสอบชั่วคราว", "GitHub จำกัดจำนวนคำขอ กรุณารอสักครู่แล้วลองใหม่")
		return
	if response_code != 200:
		_show_message("ตรวจสอบไม่สำเร็จ", "GitHub ตอบกลับรหัส " + str(response_code))
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		_show_message("ข้อมูลรุ่นไม่ถูกต้อง", "ไม่สามารถอ่านข้อมูล GitHub Release ได้")
		return

	latest_version = str(parsed.get("tag_name", "")).trim_prefix("v")
	release_page = str(parsed.get("html_url", REPOSITORY_URL))
	release_notes = str(parsed.get("body", "ไม่มีบันทึกการเปลี่ยนแปลง"))
	apk_url = ""
	var assets: Array = parsed.get("assets", [])
	for asset in assets:
		if asset is Dictionary:
			var file_name := str(asset.get("name", ""))
			if file_name.to_lower().ends_with(".apk"):
				apk_url = str(asset.get("browser_download_url", ""))
				break

	if latest_version.is_empty():
		_show_message("ข้อมูลเวอร์ชันไม่ครบ", "Release นี้ไม่มี tag เวอร์ชัน")
	elif _is_newer(latest_version, current_version):
		_show_update_available()
	else:
		_show_message("เป็นเวอร์ชันล่าสุดแล้ว", "SYNCRO " + current_version + "\nไม่พบเวอร์ชันใหม่กว่า")

func _is_newer(remote: String, local: String) -> bool:
	var remote_parts := _version_parts(remote)
	var local_parts := _version_parts(local)
	for i in range(3):
		if remote_parts[i] > local_parts[i]:
			return true
		if remote_parts[i] < local_parts[i]:
			return false
	return false

func _version_parts(value: String) -> Array[int]:
	var cleaned := value.trim_prefix("v").split("-")[0]
	var parts := cleaned.split(".")
	var output: Array[int] = [0, 0, 0]
	for i in range(min(parts.size(), 3)):
		output[i] = int(parts[i])
	return output

func _on_update_button_pressed() -> void:
	if checking:
		return
	if not latest_version.is_empty() and _is_newer(latest_version, current_version):
		_show_update_available()
	else:
		check_for_updates()

func _show_update_available() -> void:
	var message := "เวอร์ชันปัจจุบัน: " + current_version + "\nเวอร์ชันใหม่: " + latest_version
	message += "\n\n" + release_notes.left(1800)
	if apk_url.is_empty():
		message += "\n\nยังไม่พบไฟล์ APK ใน Release นี้ จะเปิดหน้ารุ่นเผยแพร่ให้"
	var dialog := ConfirmationDialog.new()
	dialog.title = "พบอัปเดต SYNCRO"
	dialog.dialog_text = message
	dialog.ok_button_text = "เปิดดาวน์โหลด"
	dialog.cancel_button_text = "ภายหลัง"
	add_child(dialog)
	dialog.confirmed.connect(_open_update_page)
	dialog.popup_centered(Vector2i(560, 440))

func _open_update_page() -> void:
	var target := apk_url if not apk_url.is_empty() else release_page
	if not target.begins_with("https://"):
		target = REPOSITORY_URL
	OS.shell_open(target)

func _show_message(title_text: String, body_text: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = body_text
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(420, 220))
