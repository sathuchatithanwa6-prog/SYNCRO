extends Control

const PROJECTS_DIR := "user://projects"

var name_input: LineEdit
var description_input: TextEdit
var status_label: Label
var projects_list: VBoxContainer
var selected_template := "3D"

func _ready() -> void:
	_build_ui()
	_refresh_projects()

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	root.add_theme_color_override("font_color", Color("#edf2ff"))
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var brand := Label.new()
	brand.text = "SYNCRO  /  LIVE-STUDIO"
	brand.add_theme_font_size_override("font_size", 25)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	var version := Label.new()
	version.text = "MOBILE CREATOR"
	version.add_theme_color_override("font_color", Color("#8ea3c7"))
	header.add_child(version)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	root.add_child(split)

	var create_panel := PanelContainer.new()
	create_panel.custom_minimum_size.x = 340
	split.add_child(create_panel)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	create_panel.add_child(form)

	var heading := Label.new()
	heading.text = "สร้างโปรเจกต์เกม"
	heading.add_theme_font_size_override("font_size", 21)
	form.add_child(heading)

	name_input = LineEdit.new()
	name_input.placeholder_text = "ชื่อโปรเจกต์"
	name_input.text = "My First Game"
	form.add_child(name_input)

	description_input = TextEdit.new()
	description_input.custom_minimum_size.y = 76
	description_input.placeholder_text = "คำอธิบายเกม"
	description_input.text = "Created with SYNCRO Live-Studio"
	form.add_child(description_input)

	var template_title := Label.new()
	template_title.text = "เลือกเทมเพลต"
	form.add_child(template_title)
	var templates := HBoxContainer.new()
	form.add_child(templates)
	var two_d := Button.new()
	two_d.text = "2D"
	two_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two_d.pressed.connect(func(): _select_template("2D"))
	templates.add_child(two_d)
	var three_d := Button.new()
	three_d.text = "3D"
	three_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	three_d.pressed.connect(func(): _select_template("3D"))
	templates.add_child(three_d)

	var create_button := Button.new()
	create_button.text = "สร้างโปรเจกต์"
	create_button.custom_minimum_size.y = 46
	create_button.pressed.connect(_create_project)
	form.add_child(create_button)

	status_label = Label.new()
	status_label.text = "เลือกเทมเพลตแล้วสร้างโปรเจกต์"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("#9eb2d7"))
	form.add_child(status_label)

	var library_panel := PanelContainer.new()
	library_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(library_panel)
	var library := VBoxContainer.new()
	library.add_theme_constant_override("separation", 9)
	library_panel.add_child(library)
	var library_title := Label.new()
	library_title.text = "โปรเจกต์ของฉัน"
	library_title.add_theme_font_size_override("font_size", 21)
	library.add_child(library_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	library.add_child(scroll)
	projects_list = VBoxContainer.new()
	projects_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	projects_list.add_theme_constant_override("separation", 8)
	scroll.add_child(projects_list)

	var footer := Label.new()
	footer.text = "SYNCRO Live-Studio  •  โปรเจกต์ถูกบันทึกไว้ในพื้นที่จัดเก็บของแอป"
	footer.add_theme_color_override("font_color", Color("#7488aa"))
	root.add_child(footer)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101827")
	style.border_color = Color("#273954")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	create_panel.add_theme_stylebox_override("panel", style)
	library_panel.add_theme_stylebox_override("panel", style)
	add_theme_stylebox_override("panel", style)

func _select_template(kind: String) -> void:
	selected_template = kind
	status_label.text = "เลือกเทมเพลต " + kind

func _create_project() -> void:
	var project_name := name_input.text.strip_edges()
	if project_name.is_empty():
		status_label.text = "กรุณาใส่ชื่อโปรเจกต์"
		return
	var safe_name := _safe_folder_name(project_name)
	var folder := PROJECTS_DIR.path_join(safe_name)
	var absolute := ProjectSettings.globalize_path(folder)
	if DirAccess.dir_exists_absolute(absolute):
		status_label.text = "มีโปรเจกต์ชื่อนี้แล้ว"
		return
	var err := DirAccess.make_dir_recursive_absolute(absolute.path_join("scenes"))
	if err != OK:
		status_label.text = "สร้างโฟลเดอร์ไม่สำเร็จ: " + error_string(err)
		return

	var project_data := {
		"name": project_name,
		"description": description_input.text.strip_edges(),
		"template": selected_template,
		"created_at": Time.get_datetime_string_from_system()
	}
	var config := ConfigFile.new()
	config.set_value("project", "name", project_name)
	config.set_value("project", "description", description_input.text.strip_edges())
	config.set_value("project", "template", selected_template)
	config.set_value("project", "created_at", project_data.created_at)
	var save_error := config.save(folder.path_join("project.cfg"))
	if save_error != OK:
		status_label.text = "บันทึกข้อมูลไม่สำเร็จ"
		return

	var scene_text := _template_scene(selected_template, project_name)
	var file := FileAccess.open(folder.path_join("scenes/main.tscn"), FileAccess.WRITE)
	if file == null:
		status_label.text = "สร้างฉากเริ่มต้นไม่สำเร็จ"
		return
	file.store_string(scene_text)
	file.close()
	status_label.text = "สร้างโปรเจกต์สำเร็จ: " + project_name
	_refresh_projects()

func _template_scene(kind: String, project_name: String) -> String:
	if kind == "2D":
		return """[gd_scene format=3]

[node name="Main" type="Node2D"]

[node name="Background" type="ColorRect" parent="."]
offset_right = 960.0
offset_bottom = 540.0
color = Color(0.08, 0.12, 0.2, 1)

[node name="Title" type="Label" parent="."]
offset_left = 30.0
offset_top = 30.0
offset_right = 700.0
offset_bottom = 90.0
theme_override_font_sizes/font_size = 32
text = "%s"
""" % project_name.replace('"', "'")
	return """[gd_scene format=3]

[node name="Main" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.8, -0.5, 0.0)

[node name="Floor" type="MeshInstance3D" parent="."]
mesh = PlaneMesh.new()

[node name="Camera3D" type="Camera3D" parent="."]
position = Vector3(0, 4, 8)
rotation = Vector3(-0.4, 0, 0)
current = true
"""

func _refresh_projects() -> void:
	if projects_list == null:
		return
	for child in projects_list.get_children():
		child.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROJECTS_DIR))
	var dir := DirAccess.open(PROJECTS_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	var found := false
	while entry != "":
		if dir.current_is_dir() and not entry.begins_with("."):
			found = true
			var cfg := ConfigFile.new()
			var cfg_path := PROJECTS_DIR.path_join(entry).path_join("project.cfg")
			var title := entry
			var kind := "Project"
			if cfg.load(cfg_path) == OK:
				title = str(cfg.get_value("project", "name", entry))
				kind = str(cfg.get_value("project", "template", "Project"))
			var item := PanelContainer.new()
			var line := HBoxContainer.new()
			item.add_child(line)
			var info := Label.new()
			info.text = title + "\n" + kind + " template"
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(info)
			var open_button := Button.new()
			open_button.text = "รายละเอียด"
			open_button.pressed.connect(func(): _show_project(entry))
			line.add_child(open_button)
			projects_list.add_child(item)
		entry = dir.get_next()
	dir.list_dir_end()
	if not found:
		var empty := Label.new()
		empty.text = "ยังไม่มีโปรเจกต์\nสร้างโปรเจกต์แรกจากแผงด้านซ้าย"
		empty.add_theme_color_override("font_color", Color("#9eb2d7"))
		projects_list.add_child(empty)

func _show_project(folder_name: String) -> void:
	var cfg := ConfigFile.new()
	var path := PROJECTS_DIR.path_join(folder_name).path_join("project.cfg")
	if cfg.load(path) != OK:
		status_label.text = "อ่านข้อมูลโปรเจกต์ไม่ได้"
		return
	status_label.text = "โปรเจกต์: %s  |  เทมเพลต: %s\nไฟล์ฉากเริ่มต้น: scenes/main.tscn" % [
		cfg.get_value("project", "name", folder_name),
		cfg.get_value("project", "template", "Unknown")
	]

func _safe_folder_name(value: String) -> String:
	var result := value.to_lower().strip_edges().replace(" ", "_")
	var clean := ""
	for i in result.length():
		var c := result[i]
		if c.is_valid_identifier() or c == "_" or c == "-":
			clean += c
	return clean if not clean.is_empty() else "new_project"
