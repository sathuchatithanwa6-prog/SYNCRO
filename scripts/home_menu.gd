extends Control

signal play_game

var detail_layer: Control
var selected_game: Dictionary = {}

const GAMES := [
	{
		"id": "farm_life",
		"title": "SYNCRO Farm Life",
		"genre": "FARMING  ·  SIMULATION",
		"description": "เริ่มต้นฟาร์มของคุณ ปลูกพืช เก็บเกี่ยว สะสมเหรียญ และสร้างพื้นที่ในแบบของตัวเอง",
		"status": "PLAYABLE",
		"available": true,
		"color": Color("#477f68"),
		"players": "โลกทดลองสำหรับผู้เล่น"
	},
	{
		"id": "open_world",
		"title": "SYNCRO Open World",
		"genre": "EXPLORATION  ·  ADVENTURE",
		"description": "ออกสำรวจพื้นที่ใหม่ ค้นพบสถานที่ และพบกับผู้เล่นคนอื่นในโลกเปิด",
		"status": "COMING SOON",
		"available": false,
		"color": Color("#52769b"),
		"players": "กำลังพัฒนา"
	},
	{
		"id": "creator_island",
		"title": "Creator Island",
		"genre": "CREATION  ·  SANDBOX",
		"description": "สร้างประสบการณ์และโลกย่อยในสไตล์ของคุณ แล้วเปิดให้คนอื่นเข้ามาเล่น",
		"status": "COMING SOON",
		"available": false,
		"color": Color("#8a6c9e"),
		"players": "กำลังพัฒนา"
	}
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_home()

func _panel_style(color: Color, radius: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _build_home() -> void:
	var background := ColorRect.new()
	background.color = Color("#11151d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 18)
	page.add_theme_constant_override("margin_left", 28)
	page.add_theme_constant_override("margin_right", 28)
	page.add_theme_constant_override("margin_top", 20)
	page.add_theme_constant_override("margin_bottom", 20)
	add_child(page)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	page.add_child(top)

	var brand := Label.new()
	brand.text = "SYNCRO"
	brand.add_theme_font_size_override("font_size", 30)
	brand.add_theme_color_override("font_color", Color("#ffffff"))
	top.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var home_tag := Label.new()
	home_tag.text = "DISCOVER"
	home_tag.add_theme_color_override("font_color", Color("#9ba9bb"))
	home_tag.add_theme_font_size_override("font_size", 14)
	top.add_child(home_tag)

	var intro := VBoxContainer.new()
	intro.add_theme_constant_override("separation", 4)
	page.add_child(intro)

	var heading := Label.new()
	heading.text = "ค้นพบเกมที่ใช่สำหรับคุณ"
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color.WHITE)
	intro.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "เลือกประสบการณ์ที่อยากเล่น หรือเปิดอ่านรายละเอียดก่อนเข้าเกม"
	subtitle.add_theme_color_override("font_color", Color("#aab4c3"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_child(subtitle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)

	for game in GAMES:
		grid.add_child(_make_game_card(game))

	var footer := Label.new()
	footer.text = "SYNCRO  •  YOUR WORLD, YOUR EXPERIENCE"
	footer.add_theme_color_override("font_color", Color("#667386"))
	footer.add_theme_font_size_override("font_size", 11)
	page.add_child(footer)

func _make_game_card(game: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(245, 250)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(Color("#202938")))

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	card.add_child(content)

	var cover := PanelContainer.new()
	cover.custom_minimum_size = Vector2(0, 112)
	cover.add_theme_stylebox_override("panel", _panel_style(game["color"], 12))
	content.add_child(cover)

	var cover_label := Label.new()
	cover_label.text = "SYNCRO"
	cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover_label.add_theme_font_size_override("font_size", 23)
	cover_label.add_theme_color_override("font_color", Color.WHITE)
	cover.add_child(cover_label)

	var genre := Label.new()
	genre.text = game["genre"]
	genre.add_theme_font_size_override("font_size", 10)
	genre.add_theme_color_override("font_color", Color("#9eafc3"))
	content.add_child(genre)

	var title := Label.new()
	title.text = game["title"]
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color.WHITE)
	content.add_child(title)

	var status := Label.new()
	status.text = game["status"]
	status.add_theme_font_size_override("font_size", 10)
	status.add_theme_color_override("font_color", Color("#8fd7b0") if game["available"] else Color("#e5c17b"))
	content.add_child(status)

	var read_button := Button.new()
	read_button.text = "อ่านรายละเอียด"
	read_button.custom_minimum_size = Vector2(0, 40)
	read_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	read_button.add_theme_color_override("font_color", Color.WHITE)
	read_button.add_theme_stylebox_override("normal", _panel_style(Color("#34445a"), 10))
	read_button.add_theme_stylebox_override("hover", _panel_style(Color("#435a75"), 10))
	read_button.pressed.connect(_show_details.bind(game))
	content.add_child(read_button)

	return card

func _show_details(game: Dictionary) -> void:
	selected_game = game
	if is_instance_valid(detail_layer):
		detail_layer.queue_free()

	detail_layer = Control.new()
	detail_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(detail_layer)

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_layer.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 350)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#202938"), 20))
	center.add_child(panel)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)

	var cover := PanelContainer.new()
	cover.custom_minimum_size = Vector2(0, 100)
	cover.add_theme_stylebox_override("panel", _panel_style(game["color"], 12))
	body.add_child(cover)

	var cover_title := Label.new()
	cover_title.text = game["title"]
	cover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cover_title.add_theme_font_size_override("font_size", 21)
	cover_title.add_theme_color_override("font_color", Color.WHITE)
	cover.add_child(cover_title)

	var description := Label.new()
	description.text = game["description"] + "\n\nสถานะ: " + game["status"] + "\n" + game["players"]
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Color("#d3dce8"))
	body.add_child(description)

	var play_button := Button.new()
	play_button.text = "เข้าเล่น"
	play_button.custom_minimum_size = Vector2(0, 44)
	play_button.disabled = not game["available"]
	play_button.add_theme_stylebox_override("normal", _panel_style(Color("#347c60"), 10))
	play_button.add_theme_stylebox_override("disabled", _panel_style(Color("#414b59"), 10))
	play_button.pressed.connect(_on_play_pressed)
	body.add_child(play_button)

	var close_button := Button.new()
	close_button.text = "กลับไปหน้าเกม"
	close_button.custom_minimum_size = Vector2(0, 40)
	close_button.add_theme_stylebox_override("normal", _panel_style(Color("#34445a"), 10))
	close_button.pressed.connect(_close_details)
	body.add_child(close_button)

func _on_play_pressed() -> void:
	if selected_game.get("available", false):
		play_game.emit()

func _close_details() -> void:
	if is_instance_valid(detail_layer):
		detail_layer.queue_free()
		detail_layer = null
