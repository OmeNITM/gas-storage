extends CharacterBody3D

const SPEED := 3.6
const ACCEL := 12.0
const MOUSE := 0.0022

var _target: Interactable
var _held: Interactable

@onready var _head: Node3D = $Head
@onready var _ray: RayCast3D = $Head/Ray
@onready var _prompt: Label = $Hud/Prompt
@onready var _dot: Panel = $Hud/Dot


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE)
		_head.rotation.x = clampf(_head.rotation.x - event.relative.y * MOUSE, -1.45, 1.45)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_let_go()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := basis * Vector3(input.x, 0.0, input.y) * SPEED
	velocity.x = move_toward(velocity.x, wish.x, ACCEL * SPEED * delta)
	velocity.z = move_toward(velocity.z, wish.z, ACCEL * SPEED * delta)
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else 0.0
	move_and_slide()

	_target = _ray.get_collider() as Interactable
	_prompt.text = _target.prompt if _target else ""
	_dot.modulate.a = 1.0 if _target else 0.45

	if _held and (_held != _target or not Input.is_action_pressed("interact")):
		_let_go()
	if _target and Input.is_action_just_pressed("interact"):
		_held = _target
		_held.press()


func _let_go() -> void:
	if _held:
		_held.release()
		_held = null
