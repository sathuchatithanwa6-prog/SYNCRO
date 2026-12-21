extends Control

const MAP_DIR := "user://maps"
const MAP_EXTENSION := ".syncromap"

var map_name_input: LineEdit
var status_label: Label
var map_list: VBoxContainer
var viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var orbit_yaw := 0.0
var orbit_pitch := -0.55
var camera_distance := 16.0
var dragging := false
var last_pointer := Vector2.ZERO
var map_objects: Array[Dictionary] = []

func _ready() -> void:
	_build_editor()
	_new_map()
	_refresh_maps()

func _build_editor() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "SYNCRO  /  LIVE-STUDIO"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "3D MAP EDITOR"
	subtitle.add_theme_color_override("font_color", Color("#7fa8d8"))
	header.add_child(subtitle)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size.x = 245
	sidebar.add_theme_constant_override("separation", 8)
	body.add_child(sidebar)

	var map_heading := Label.new()
	map_heading.text = "MAP SETTINGS"
	map_heading.add_theme_font_size_override("font_size", 17)
	sidebar.add_child(map_heading)
	map_name_input = LineEdit.new()
	map_name_input.text = "My World"
	map_name_input.placeholder_text = "ชื่อแมพ"
	sidebar.add_child(map_name_input)
	var save_button := Button.new()
	save_button.text = "บันทึกแมพ"
	save_button.custom_minimum_size.y = 40
	save_button.pressed.connect(_save_map)
	sidebar.add_child(save_button)

	var divider := HSeparator.new()
	sidebar.add_child(divider)
	var tools_heading := Label.new()
	tools_heading.text = "วัตถุสำหรับวางในแมพ"
	tools_heading.add_theme_font_size_override("font_size", 16)
	sidebar.add_child(tools_heading)
	_add_tool_button(sidebar, "พื้นดิน", "ground")
	_add_tool_button(sidebar, "ต้นไม้", "tree")
	_add_tool_button(sidebar, "อาคาร", "building")
	_add_tool_button(sidebar, "แท่น / กล่อง", "block")
	_add_tool_button(sidebar, "จุดเกิดผู้เล่น", "spawn")

	var help := Label.new()
	help.text = "ลากบนพื้นที่เพื่อหมุนกล้อง\nใช้ปุ่ม + / − เพื่อซูม\nแตะวัตถุเพื่อเลือกในเวอร์ชันถัดไป"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_color_override("font_color", Color("#91a6c5"))
	sidebar.add_child(help)

	var map_heading2 := Label.new()
	map_heading2.text = "แมพที่บันทึกไว้"
	map_heading2.add_theme_font_size_override("font_size", 16)
	sidebar.add_child(map_heading2)
	var map_scroll := ScrollContainer.new()
	map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(map_scroll)
	map_list = VBoxContainer.new()
	map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_scroll.add_child(map_list)

	var editor_panel := VBoxContainer.new()
	editor_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor_panel.add_theme_constant_override("separation", 6)
	body.add_child(editor_panel)

	var toolbar := HBoxContainer.new()
	editor_panel.add_child(toolbar)
	var reset_button := Button.new()
	reset_button.text = "แมพใหม่"
	reset_button.pressed.connect(_new_map)
	toolbar.add_child(reset_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(spacer)
	var zoom_out := Button.new()
	zoom_out.text = "−"
	zoom_out.pressed.connect(func(): _zoom_camera(1.5))
	toolbar.add_child(zoom_out)
	var zoom_in := Button.new()
	zoom_in.text = "+"
	zoom_in.pressed.connect(func(): _zoom_camera(-1.5))
	toolbar.add_child(zoom_in)

	var view_container := SubViewportContainer.new()
	view_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view_container.stretch = true
	view_container.mouse_filter = Control.MOUSE_FILTER_STOP
	view_container.gui_input.connect(_on_view_input)
	editor_panel.add_child(view_container)

	viewport = SubViewport.new()
	viewport.size = Vector2i(960, 640)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view_container.add_child(viewport)

	status_label = Label.new()
	status_label.text = "พร้อมสร้างแมพ"
	status_label.add_theme_color_override("font_color", Color("#9eb2d7"))
	root.add_child(status_label)

func _add_tool_button(parent: VBoxContainer, label: String, kind: String) -> void:
	var button := Button.new()
	button.text = "+  " + label
	button.custom_minimum_size.y = 34
	button.pressed.connect(_add_object.bind(kind))
	parent.add_child(button)

func _new_map() -> void:
	if world_root != null:
		world_root.queue_free()
	map_objects.clear()
	world_root = Node3D.new()
	world_root.name = "MapWorld"
	viewport.add_child(world_root)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a8bdd5")
	env.ambient_light_energy = 0.7
	environment.environment = env
	world_root.add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	world_root.add_child(sun)

	camera = Camera3D.new()
	camera.current = true
	world_root.add_child(camera)
	_update_camera()

	_add_object("ground")
	status_label.text = "สร้างแมพใหม่แล้ว"

func _add_object(kind: String) -> void:
	if world_root == null:
		return
	var node := MeshInstance3D.new()
	var mesh: Mesh
	var position := Vector3.ZERO
	var scale := Vector3.ONE
	var color := Color("#8aa66b")
	match kind:
		"ground":
			mesh = PlaneMesh.new()
			(mesh as PlaneMesh).size = Vector2(24, 24)
			position.y = -0.15
			color = Color("#668b59")
		"tree":
			mesh = CylinderMesh.new()
			(mesh as CylinderMesh).top_radius = 0.0
			(mesh as CylinderMesh).bottom_radius = 0.8
			(mesh as CylinderMesh).height = 3.5
			position = Vector3(randf_range(-6, 6), 1.75, randf_range(-6, 6))
			color = Color("#3f9664")
		"building":
			mesh = BoxMesh.new()
			(mesh as BoxMesh).size = Vector3(3, 3, 3)
			position = Vector3(randf_range(-6, 6), 1.5, randf_range(-6, 6))
			color = Color("#b7a18a")
		"block":
			mesh = BoxMesh.new()
			(mesh as BoxMesh).size = Vector3(2, 1, 2)
			position = Vector3(randf_range(-6, 6), 0.5, randf_range(-6, 6))
			color = Color("#6e8fb8")
		"spawn":
			mesh = CylinderMesh.new()
			(mesh as CylinderMesh).top_radius = 0.7
			(mesh as CylinderMesh).bottom_radius = 0.7
			(mesh as CylinderMesh).height = 0.15
			position = Vector3(0, 0.08, 0)
			color = Color("#e6c75a")
		_:
			return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	node.mesh = mesh
	node.material_override = material
	node.position = position
	node.scale = scale
	node.name = kind.capitalize() + "_" + str(map_objects.size() + 1)
	world_root.add_child(node)
	map_objects.append({"type": kind, "position": [position.x, position.y, position.z]})
	status_label.text = "เพิ่มวัตถุ: " + kind

func _save_map() -> void:
	var map_name := map_name_input.text.strip_edges()
	if map_name.is_empty():
		status_label.text = "กรุณาตั้งชื่อแมพ"
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAP_DIR))
	var safe_name := _safe_name(map_name)
	var data := {
		"format": "syncro-map",
		"version": 1,
		"name": map_name,
		"objects": map_objects
	}
	var file := FileAccess.open(MAP_DIR.path_join(safe_name + MAP_EXTENSION), FileAccess.WRITE)
	if file == null:
		status_label.text = "บันทึกแมพไม่สำเร็จ"
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	status_label.text = "บันทึกแมพแล้ว: " + map_name
	_refresh_maps()

func _refresh_maps() -> void:
	if map_list == null:
		return
	for child in map_list.get_children():
		child.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAP_DIR))
	var dir := DirAccess.open(MAP_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(MAP_EXTENSION):
			var button := Button.new()
			button.text = entry.trim_suffix(MAP_EXTENSION)
			button.pressed.connect(_load_map.bind(entry))
			map_list.add_child(button)
		entry = dir.get_next()
	dir.list_dir_end()

func _load_map(file_name: String) -> void:
	var file := FileAccess.open(MAP_DIR.path_join(file_name), FileAccess.READ)
	if file == null:
		status_label.text = "อ่านแมพไม่สำเร็จ"
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not parsed.has("objects"):
		status_label.text = "ไฟล์แมพไม่ถูกต้อง"
		return
	_new_map()
	for child in world_root.get_children():
		if child is MeshInstance3D:
			child.queue_free()
	map_objects.clear()
	for item in parsed["objects"]:
		if item is Dictionary and item.has("type") and item.has("position"):
			_add_loaded_object(str(item["type"]), item["position"])
	map_name_input.text = str(parsed.get("name", "Loaded Map"))
	status_label.text = "เปิดแมพแล้ว: " + map_name_input.text

func _add_loaded_object(kind: String, coords: Array) -> void:
	if coords.size() < 3:
		return
	var before := map_objects.size()
	_add_object(kind)
	if map_objects.size() > before:
		var p := Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
		var node := world_root.get_child(world_root.get_child_count() - 1) as Node3D
		node.position = p
		map_objects[map_objects.size() - 1]["position"] = [p.x, p.y, p.z]

func _zoom_camera(amount: float) -> void:
	camera_distance = clampf(camera_distance + amount, 5.0, 36.0)
	_update_camera()

func _update_camera() -> void:
	if camera == null:
		return
	var direction := Vector3(
		 sin(orbit_yaw) * cos(orbit_pitch),
		 -sin(orbit_pitch),
		 cos(orbit_yaw) * cos(orbit_pitch)
	)
	camera.position = direction * camera_distance
	camera.look_at(Vector3(0, 0, 0), Vector3.UP)

func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			last_pointer = event.position
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(-1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.0)
	elif event is InputEventMouseMotion and dragging:
		var delta := event.position - last_pointer
		last_pointer = event.position
		orbit_yaw -= delta.x * 0.008
		orbit_pitch = clampf(orbit_pitch + delta.y * 0.006, -1.25, -0.12)
		_update_camera()
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		last_pointer = event.position
	elif event is InputEventScreenDrag and dragging:
		var delta := event.position - last_pointer
		last_pointer = event.position
		orbit_yaw -= delta.x * 0.008
		orbit_pitch = clampf(orbit_pitch + delta.y * 0.006, -1.25, -0.12)
		_update_camera()

func _safe_name(value: String) -> String:
	var result := value.to_lower().strip_edges().replace(" ", "_")
	var clean := ""
	for i in result.length():
		var c := result[i]
		if c.is_valid_identifier() or c == "_" or c == "-":
			clean += c
	return clean if not clean.is_empty() else "new_map"
