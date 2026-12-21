extends Control

signal direction_changed(direction: Vector2)

var active := false
var pointer_id := -1
var direction := Vector2.ZERO
var knob_position := Vector2.ZERO
const RADIUS := 54.0

func _ready() -> void:
	custom_minimum_size = Vector2(150,150)
	mouse_filter = Control.MOUSE_FILTER_STOP
	knob_position = size * 0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not active:
			active = true
			pointer_id = event.index
			_update_direction(event.position)
		elif not event.pressed and event.index == pointer_id:
			_reset()
	elif event is InputEventScreenDrag and active and event.index == pointer_id:
		_update_direction(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			active = true
			_update_direction(event.position)
		else:
			_reset()
	elif event is InputEventMouseMotion and active:
		_update_direction(event.position)

func _update_direction(point: Vector2) -> void:
	var center := size * 0.5
	var offset := point-center
	if offset.length() > RADIUS:
		offset = offset.normalized()*RADIUS
	knob_position = center+offset
	direction = Vector2(offset.x/RADIUS,offset.y/RADIUS)
	direction_changed.emit(direction)
	queue_redraw()

func _reset() -> void:
	active = false
	pointer_id = -1
	direction = Vector2.ZERO
	knob_position = size*0.5
	direction_changed.emit(direction)
	queue_redraw()

func _draw() -> void:
	var center := size*0.5
	draw_circle(center,RADIUS+10,Color(0.04,0.07,0.11,0.42))
	draw_circle(center,RADIUS,Color(0.3,0.42,0.58,0.35))
	draw_circle(knob_position,23,Color(0.72,0.84,1.0,0.85))
