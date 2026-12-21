extends CharacterBody3D

@export var speed := 6.0
@export var jump_velocity := 4.5
@export var camera_sensitivity := 0.008
@export var touch_sensitivity := 0.006
@export var zoom_step := 0.8
@export var min_camera_distance := 2.5
@export var max_camera_distance := 10.0

var gravity := 9.8
var camera_distance := 6.0
var camera_yaw := 0.0
var camera_pitch := -0.12
var rotating_with_mouse := false
var touch_positions: Dictionary = {}
var previous_pinch_distance := 0.0
var touch_look_enabled := true

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

func _ready() -> void:
	_update_camera()
	if OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (Basis(Vector3.UP, camera_yaw) * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length_squared() > 0.001:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	move_and_slide()

# Use _input rather than _unhandled_input: mobile HUD controls can otherwise
# consume touch events before the camera receives them.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			rotating_with_mouse = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if rotating_with_mouse else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change_zoom(-zoom_step)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change_zoom(zoom_step)
	elif event is InputEventMouseMotion and rotating_with_mouse:
		_orbit(event.relative, camera_sensitivity)
	elif event is InputEventScreenTouch:
		var width := get_viewport().get_visible_rect().size.x
		if event.pressed:
			# The left 40% is reserved for the movement joystick.
			if event.position.x < width * 0.40:
				return
			touch_positions[event.index] = event.position
			if touch_positions.size() >= 2:
				previous_pinch_distance = _get_pinch_distance()
		else:
			touch_positions.erase(event.index)
			previous_pinch_distance = _get_pinch_distance() if touch_positions.size() >= 2 else 0.0
	elif event is InputEventScreenDrag:
		if not touch_positions.has(event.index):
			return
		if touch_positions.size() >= 2:
			var old_distance := previous_pinch_distance
			touch_positions[event.index] = event.position
			var new_distance := _get_pinch_distance()
			if old_distance > 0.0:
				_change_zoom((old_distance - new_distance) * 0.025)
			previous_pinch_distance = new_distance
		else:
			touch_positions[event.index] = event.position
			_orbit(event.relative, touch_sensitivity)

func _orbit(relative_motion: Vector2, sensitivity: float) -> void:
	camera_yaw = wrapf(camera_yaw - relative_motion.x * sensitivity, -PI, PI)
	camera_pitch = clamp(camera_pitch - relative_motion.y * sensitivity, -0.85, 0.35)
	_update_camera()

func _change_zoom(amount: float) -> void:
	camera_distance = clamp(camera_distance + amount, min_camera_distance, max_camera_distance)
	_update_camera()

func _update_camera() -> void:
	if not is_node_ready():
		return
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, camera_distance)
	camera.rotation = Vector3.ZERO

func _get_pinch_distance() -> float:
	if touch_positions.size() < 2:
		return 0.0
	var points: Array = touch_positions.values()
	return points[0].distance_to(points[1])
