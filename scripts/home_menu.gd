extends Control

signal play_game

var detail_layer: Control
var selected_game: Dictionary = {}
var search_results: VBoxContainer
var search_dialog: AcceptDialog

const SETTINGS_PATH := "user://syncro_settings.cfg"

const GAMES := [
	{
		"id": "farm_life",
		"title": "SYNCRO Farm Life",
		"genre": "ฟาร์มจำลอง  ·  สร้างและใช้ชีวิต",
		"description": "เริ่มต้นฟาร์มของคุณ ปลูกพืช ดูแลแปลง เก็บเกี่ยว และสะสมเหรียญเพื่อขยายพื้นที่ของตัวเอง",
		"status": "เล่นได้",
		"available": true,
		"color": Color("#477f68"),
		"cover": "res://assets/covers/farm_life.svg",
		"players": "เปิดให้เข้าเล่น"
	},
	{
		"id": "open_world",
		"title": "SYNCRO Open World",
		"genre": "สำรวจ  ·  ผจญภัย",
		"description": "ออกสำรวจพื้นที่ใหม่ ค้นพบสถานที่ และพบกับผู้เล่นคนอื่นในโลกเปิด",
		"status": "กำลังพัฒนา",
		"available": false,
		"color": Color("#52769b"),
		"cover": "res://assets/covers/open_world.svg",
		"players": "ยังไม่เปิดให้เล่น"
	},
	{
		"id": "creator_island",
		"title": "Creator Island",
		"genre": "สร้างสรรค์  ·  Sandbox",
		"description": "สร้างประสบการณ์และโลกย่อยในสไตล์ของคุณ แล้วเปิดให้คนอื่นเข้ามาเล่น",
		"status": "กำลังพัฒนา",
		"available": false,
		"color": Color("#8a6c9e"),
		"cover": "res://assets/covers/creator_island.svg",
		"players": "ยังไม่เปิดให้เล่น"
	}
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_home()

func _panel_style(color: Color, radius: int = 16, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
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
	if border_color.a > 0.0:
		style.border_width_left = 1
		style.border_width_right = 1
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.border_color = border_color
	return style

func _label(value: String, size: int, color: Color, bold: bool = false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	if bold:
		item.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return item

func _build_home() -> void:
	var light := Color("#ffffff")
	var ink := Color("#202124")
	var muted := Color("#6b7280")
	var background := ColorRect.new()
	background.color = Color("#f5f6f8")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var page_margin := MarginContainer.new()
	page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_margin.add_theme_constant_override("margin_left", 22)
	page_margin.add_theme_constant_override("margin_right", 22)
	page_margin.add_theme_constant_override("margin_top", 12)
	page_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(page_margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	page_margin.add_child(page)

	# Roblox-inspired app bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	page.add_child(top)

	var menu_button := Button.new()
	menu_button.text = "☰"
	menu_button.custom_minimum_size = Vector2(42, 42)
	menu_button.add_theme_font_size_override("font_size", 25)
	menu_button.add_theme_color_override("font_color", ink)
	menu_button.add_theme_stylebox_override("normal", _panel_style(light, 12))
	menu_button.pressed.connect(_show_settings)
	top.add_child(menu_button)

	var brand_icon := TextureRect.new()
	brand_icon.texture = load("res://assets/icons/syncro_mark.svg")
	brand_icon.custom_minimum_size = Vector2(34, 34)
	brand_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	brand_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(brand_icon)

	var brand := _label("SYNCRO", 25, ink, true)
	top.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var search_button := Button.new()
	search_button.text = "⌕"
	search_button.custom_minimum_size = Vector2(42, 42)
	search_button.add_theme_font_size_override("font_size", 30)
	search_button.add_theme_color_override("font_color", ink)
	search_button.add_theme_stylebox_override("normal", _panel_style(light, 12))
	search_button.pressed.connect(_show_search)
	top.add_child(search_button)


	# Discovery tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	page.add_child(tabs)
	var for_you := Button.new()
	for_you.text = "สำหรับคุณ"
	for_you.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for_you.custom_minimum_size.y = 44
	for_you.add_theme_font_size_override("font_size", 17)
	for_you.add_theme_color_override("font_color", ink)
	for_you.add_theme_stylebox_override("normal", _panel_style(light, 0, Color("#222222")))
	tabs.add_child(for_you)
	var ranking := Button.new()
	ranking.text = "อันดับ"
	ranking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ranking.custom_minimum_size.y = 44
	ranking.add_theme_font_size_override("font_size", 17)
	ranking.add_theme_color_override("font_color", muted)
	ranking.add_theme_stylebox_override("normal", _panel_style(light, 0))
	ranking.pressed.connect(func(): _show_notice("อันดับเกม", "ระบบจัดอันดับจะเปิดเมื่อมีข้อมูลผู้เล่นจริง"))
	tabs.add_child(ranking)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)

	var feed := VBoxContainer.new()
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.add_theme_constant_override("separation", 16)
	scroll.add_child(feed)

	# Continue playing / featured game
	var section_title := _label("เล่นต่อหรือค้นพบเกมใหม่", 23, ink, true)
	feed.add_child(section_title)
	var featured := _make_featured_card(GAMES[0])
	feed.add_child(featured)

	var recommended := _label("แนะนำสำหรับคุณ", 21, ink, true)
	feed.add_child(recommended)

	var grid := GridContainer.new()
	grid.columns = 1 if get_viewport_rect().size.x < 760 else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	feed.add_child(grid)

	for i in range(1, GAMES.size()):
		grid.add_child(_make_game_card(GAMES[i]))

	var footer := _label("SYNCRO  ·  โลกของคุณ เริ่มต้นได้ที่นี่", 11, muted)
	feed.add_child(footer)

func _make_featured_card(game: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(Color.WHITE, 18))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	card.add_child(body)

	var cover := TextureRect.new()
	cover.custom_minimum_size = Vector2(0, 205)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.texture = load(game["cover"])
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	body.add_child(cover)

	body.add_child(_label("เล่นได้แล้ว", 12, Color("#25845b"), true))
	body.add_child(_label(game["title"], 22, Color("#202124"), true))
	var desc := _label(game["description"], 14, Color("#60656f"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(desc)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	var play := Button.new()
	play.text = "เข้าเล่น"
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.custom_minimum_size.y = 46
	play.add_theme_color_override("font_color", Color.WHITE)
	play.add_theme_stylebox_override("normal", _panel_style(Color("#335eea"), 12))
	play.pressed.connect(_on_play_game.bind(game))
	actions.add_child(play)
	var details := Button.new()
	details.text = "รายละเอียด"
	details.custom_minimum_size = Vector2(112, 46)
	details.add_theme_color_override("font_color", Color("#202124"))
	details.add_theme_stylebox_override("normal", _panel_style(Color("#edf0f4"), 12))
	details.pressed.connect(_show_details.bind(game))
	actions.add_child(details)
	return card

func _make_game_card(game: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(Color.WHITE, 16))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)

	var cover := TextureRect.new()
	cover.custom_minimum_size = Vector2(0, 150)
	cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cover.texture = load(game["cover"])
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	content.add_child(cover)

	content.add_child(_label(game["genre"], 11, Color("#737985")))
	content.add_child(_label(game["title"], 18, Color("#202124"), true))
	content.add_child(_label(game["status"], 12, Color("#9a7626") if not game["available"] else Color("#25845b")))
	var details := Button.new()
	details.text = "ดูรายละเอียด"
	details.custom_minimum_size.y = 42
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_color_override("font_color", Color("#202124"))
	details.add_theme_stylebox_override("normal", _panel_style(Color("#edf0f4"), 10))
	details.pressed.connect(_show_details.bind(game))
	content.add_child(details)
	return card

func _show_details(game: Dictionary) -> void:
	selected_game = game
	if is_instance_valid(detail_layer):
		detail_layer.queue_free()
	detail_layer = Control.new()
	detail_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(detail_layer)

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_layer.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(310, 390)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style(Color.WHITE, 20))
	center.add_child(panel)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 13)
	panel.add_child(body)
	var cover := TextureRect.new()
	cover.custom_minimum_size = Vector2(0, 155)
	cover.texture = load(game["cover"])
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	body.add_child(cover)

	var title := _label(game["title"], 21, Color("#202124"), true)
	body.add_child(title)
	var description := _label(game["description"] + "\n\nสถานะ: " + game["status"] + "\n" + game["players"], 14, Color("#555d68"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(description)

	var play_button := Button.new()
	play_button.text = "เข้าเล่น"
	play_button.custom_minimum_size.y = 46
	play_button.disabled = not game["available"]
	play_button.add_theme_color_override("font_color", Color.WHITE)
	play_button.add_theme_stylebox_override("normal", _panel_style(Color("#335eea"), 10))
	play_button.add_theme_stylebox_override("disabled", _panel_style(Color("#c9ced6"), 10))
	play_button.pressed.connect(_on_play_game.bind(game))
	body.add_child(play_button)

	var close_button := Button.new()
	close_button.text = "ปิด"
	close_button.custom_minimum_size.y = 40
	close_button.add_theme_color_override("font_color", Color("#202124"))
	close_button.add_theme_stylebox_override("normal", _panel_style(Color("#edf0f4"), 10))
	close_button.pressed.connect(_close_details)
	body.add_child(close_button)

func _on_play_game(game: Dictionary) -> void:
	if game.get("available", false):
		play_game.emit()

func _close_details() -> void:
	if is_instance_valid(detail_layer):
		detail_layer.queue_free()
		detail_layer = null

func _show_search() -> void:
	if is_instance_valid(search_dialog):
		search_dialog.popup_centered()
		return
	search_dialog = AcceptDialog.new()
	search_dialog.title = "ค้นหาเกมใน SYNCRO"
	search_dialog.min_size = Vector2i(340, 420)
	add_child(search_dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	search_dialog.add_child(content)
	var input := LineEdit.new()
	input.placeholder_text = "พิมพ์ชื่อเกมหรือประเภทเกม"
	input.custom_minimum_size.y = 44
	content.add_child(input)
	search_results = VBoxContainer.new()
	search_results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(search_results)
	input.text_changed.connect(_populate_search_results.bind(search_results))
	_populate_search_results("", search_results)
	search_dialog.confirmed.connect(func(): search_dialog.queue_free(); search_dialog = null)
	search_dialog.popup_centered()

func _populate_search_results(query: String, container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()
	var normalized := query.strip_edges().to_lower()
	var matches := 0
	for game in GAMES:
		var searchable := (str(game["title"]) + " " + str(game["genre"]) + " " + str(game["description"])).to_lower()
		if normalized.is_empty() or searchable.contains(normalized):
			var result := Button.new()
			result.text = str(game["title"]) + "  ·  " + str(game["status"])
			result.custom_minimum_size.y = 46
			result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			result.pressed.connect(_open_search_result.bind(game))
			container.add_child(result)
			matches += 1
	if matches == 0:
		var empty := Label.new()
		empty.text = "ไม่พบเกมที่ตรงกับคำค้นหา"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		container.add_child(empty)

func _open_search_result(game: Dictionary) -> void:
	if is_instance_valid(search_dialog):
		search_dialog.hide()
	_show_details(game)

func _show_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	var current_cap := int(config.get_value("video", "max_fps", 60))
	var dialog := AcceptDialog.new()
	dialog.title = "การตั้งค่า SYNCRO"
	dialog.min_size = Vector2i(330, 210)
	add_child(dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	dialog.add_child(content)
	var description := _label("ขีดจำกัดเฟรมเรต", 16, Color("#202124"), true)
	content.add_child(description)
	var choice := OptionButton.new()
	choice.add_item("ประหยัดพลังงาน · 30 FPS", 30)
	choice.add_item("ลื่นไหล · 60 FPS", 60)
	choice.select(0 if current_cap <= 30 else 1)
	content.add_child(choice)
	var status := _label("การตั้งค่าจะถูกบันทึกและใช้กับเกมเมื่อเข้าเล่น", 12, Color("#6b7280"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status)
	choice.item_selected.connect(func(index: int):
		var cap := int(choice.get_item_id(index))
		var save_config := ConfigFile.new()
		save_config.load(SETTINGS_PATH)
		save_config.set_value("video", "max_fps", cap)
		var error := save_config.save(SETTINGS_PATH)
		status.text = "บันทึกแล้ว" if error == OK else "บันทึกไม่สำเร็จ: " + error_string(error)
	)
	dialog.popup_centered()

func _check_updates() -> void:
	var updater := get_node_or_null("UpdateManager")
	if updater and updater.has_method("check_for_updates"):
		updater.check_for_updates()
	else:
		_show_notice("ตรวจสอบอัปเดต", "ระบบตรวจสอบเวอร์ชันจะทำงานเมื่อเชื่อมต่อบริการอัปเดต")

func _show_notice(title_text: String, body_text: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = body_text
	add_child(dialog)
	dialog.popup_centered()
