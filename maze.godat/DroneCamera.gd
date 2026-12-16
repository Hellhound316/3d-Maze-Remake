extends Camera3D

const MOVE_SPEED := 1.7
const TURN_SPEED := 1.4
const LOOK_SENSITIVITY := 0.0025
const SAFE_DISTANCE := 0.56

@onready var maze: MazeGenerator = get_node("../MazeGenerator")

var autopilot := true
var turning := false
var turn_target := 0.0
var rng := RandomNumberGenerator.new()
var mouse_look := false

func _ready() -> void:
	position = Vector3(1.5, 0.78, 1.5)
	rotation.y = PI * 0.5
	rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if autopilot:
		_fly_drone(delta)
	else:
		_manual_flight(delta)

func _fly_drone(delta: float) -> void:
	if turning:
		rotation.y = rotate_toward(rotation.y, turn_target, TURN_SPEED * delta)
		if absf(angle_difference(rotation.y, turn_target)) < 0.025:
			rotation.y = turn_target
			turning = false
		return

	var forward := _forward_vector()
	if maze.is_wall_world(position + forward * SAFE_DISTANCE):
		_start_wall_turn()
		return
	_try_move(forward * MOVE_SPEED * delta)

func _start_wall_turn() -> void:
	var heading := snappedf(rotation.y, PI * 0.5)
	var left := heading - PI * 0.5
	var right := heading + PI * 0.5
	var options: Array[float] = []
	if _direction_is_open(left):
		options.append(left)
	if _direction_is_open(right):
		options.append(right)
	if options.is_empty():
		options.append(heading + PI)
	turn_target = options[rng.randi_range(0, options.size() - 1)]
	turning = true

func _direction_is_open(yaw: float) -> bool:
	var direction := Vector3(sin(yaw), 0.0, -cos(yaw))
	var cell := Vector2i(floori(position.x), floori(position.z))
	var next_cell := cell + Vector2i(roundi(direction.x), roundi(direction.z))
	return not maze.is_wall_cell(next_cell.x, next_cell.y)

func _forward_vector() -> Vector3:
	return Vector3(sin(rotation.y), 0.0, -cos(rotation.y))

func _try_move(movement: Vector3) -> void:
	var next_position := position + movement
	if not maze.is_wall_world(next_position + Vector3(movement.x * 0.2, 0.0, 0.0)):
		position.x = next_position.x
	if not maze.is_wall_world(next_position + Vector3(0.0, 0.0, movement.z * 0.2)):
		position.z = next_position.z

func _manual_flight(delta: float) -> void:
	var direction := Vector3.ZERO
	var forward := _forward_vector()
	var right := Vector3(forward.z, 0.0, -forward.x)
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction += forward
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction -= forward
	if Input.is_key_pressed(KEY_D):
		direction += right
	if Input.is_key_pressed(KEY_A):
		direction -= right
	if direction.length_squared() > 0.0:
		_try_move(direction.normalized() * MOVE_SPEED * delta)
	if Input.is_key_pressed(KEY_LEFT):
		rotation.y += TURN_SPEED * delta
	if Input.is_key_pressed(KEY_RIGHT):
		rotation.y -= TURN_SPEED * delta

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			autopilot = not autopilot
			turning = false
		elif event.keycode == KEY_R:
			_reset_camera()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_look = event.pressed
	if event is InputEventMouseMotion and mouse_look:
		rotation.y -= event.relative.x * LOOK_SENSITIVITY
		rotation.x = clampf(rotation.x - event.relative.y * LOOK_SENSITIVITY, -0.42, 0.42)
		autopilot = false
		turning = false

func _reset_camera() -> void:
	position = Vector3(1.5, 0.78, 1.5)
	rotation = Vector3.ZERO
	rotation.y = PI * 0.5
	autopilot = true
	turning = false

