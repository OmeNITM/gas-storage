extends Node3D

const LOW := 0.2
const RED := Color(1.0, 0.24, 0.16)
const AMBER := Color(1.0, 0.72, 0.2)
const GREEN := Color(0.45, 1.0, 0.6)

var _shown := 0.0
var _feed := 0.0
var _pump := 0.0
var _stroke := 0.0
var _swapping := false

@onready var _logic: StorageChamber = $Logic
@onready var _chamber: GasStore = $Logic/Chamber
@onready var _cylinder: GasStore = $Logic/Cylinder
@onready var _valve: Interactable = $Valve
@onready var _lever: Interactable = $Pump
@onready var _bottle: Interactable = $Bottle
@onready var _wheel: Node3D = $Valve/Wheel
@onready var _arm: Node3D = $Pump/Arm
@onready var _gas: ShaderMaterial = ($Tank/Gas as MeshInstance3D).material_override
@onready var _glow: OmniLight3D = $Tank/Glow
@onready var _lamp: StandardMaterial3D = ($Screen/Lamp as MeshInstance3D).material_override
@onready var _number: Label3D = $Screen/Number
@onready var _state: Label3D = $Screen/State
@onready var _bottle_number: Label3D = $Valve/Number
@onready var _hiss: AudioStreamPlayer3D = $Sounds/Hiss
@onready var _pump_sound: AudioStreamPlayer3D = $Sounds/Pump
@onready var _tick: AudioStreamPlayer3D = $Sounds/Tick
@onready var _click: AudioStreamPlayer3D = $Sounds/Click
@onready var _alarm: AudioStreamPlayer3D = $Sounds/Alarm


func _ready() -> void:
	_valve.pressed.connect(func(): _logic.feeding = not _logic.feeding)
	_lever.pressed.connect(func(): _logic.pumping = true)
	_lever.released.connect(func(): _logic.pumping = false)
	_bottle.pressed.connect(_swap_bottle)
	_logic.feeding_changed.connect(_on_feeding_changed)
	_chamber.units_changed.connect(_on_units_changed)
	_cylinder.units_changed.connect(func(u): _bottle_number.text = str(u))
	_number.text = str(_chamber.get_units())
	_bottle_number.text = str(_cylinder.get_units())
	_shown = _chamber.amount / _chamber.capacity
	for s: AudioStreamPlayer3D in [_hiss, _pump_sound]:
		var wav: AudioStreamWAV = s.stream
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		s.volume_db = -80.0
		s.play()


func _process(delta: float) -> void:
	var fraction := _chamber.amount / _chamber.capacity
	_shown = lerpf(_shown, fraction, 1.0 - exp(-6.0 * delta))
	_feed = move_toward(_feed, clampf(_logic.feed_flow / _logic.feed_rate, 0.0, 1.0), delta * 3.0)
	_pump = move_toward(_pump, clampf(_logic.pump_flow / _logic.pump_rate, 0.0, 1.0), delta * 4.0)
	_gas.set_shader_parameter("level", _shown)
	_gas.set_shader_parameter("feed", _feed)
	_gas.set_shader_parameter("pump", _pump)
	_glow.light_energy = 0.15 + _shown * 1.5

	_wheel.rotation.z = lerp_angle(_wheel.rotation.z, -2.4 if _logic.feeding else 0.0, 1.0 - exp(-7.0 * delta))
	if _logic.pumping:
		_stroke += delta * 5.2
	else:
		_stroke = lerpf(_stroke, 0.0, 1.0 - exp(-10.0 * delta))
	_arm.rotation.x = -0.55 + (1.0 - cos(_stroke)) * 0.5

	_hiss.volume_db = linear_to_db(maxf(_feed * 0.7, 0.0001))
	_pump_sound.volume_db = linear_to_db(maxf(0.8 if _logic.pumping else 0.0, 0.0001))

	var color := GREEN
	if fraction < LOW:
		color = RED if fraction == 0.0 or fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.45 else RED.darkened(0.75)
	elif fraction > 0.98:
		color = AMBER
	_lamp.emission = color
	_number.modulate = RED if fraction < LOW else GREEN
	_state.text = _state_text()
	_update_prompts()


func _state_text() -> String:
	var lines: PackedStringArray = []
	if _logic.feeding:
		lines.append("подача +%d" % _logic.feed_rate)
	if _logic.pump_flow > 0.0:
		lines.append("откачка −%d" % _logic.pump_rate)
	lines.append("расход −%d" % _logic.drain_rate if _chamber.amount > 0.0 else "газа нет")
	return "\n".join(lines)


func _update_prompts() -> void:
	if _cylinder.amount == 0.0:
		_valve.prompt = "Баллон пуст"
	else:
		_valve.prompt = "[E] Закрыть подачу" if _logic.feeding else "[E] Открыть подачу"
	if _chamber.amount == 0.0:
		_lever.prompt = "Откачивать нечего"
	elif _cylinder.amount == _cylinder.capacity:
		_lever.prompt = "Баллон полный, откачивать некуда"
	else:
		_lever.prompt = "[E] Держите, чтобы откачать"
	_bottle.prompt = "Баллон полный" if _cylinder.amount == _cylinder.capacity else "[E] Поставить полный баллон"


func _on_feeding_changed(_on: bool) -> void:
	_click.play()


func _on_units_changed(units: int) -> void:
	_number.text = str(units)
	if _logic.pumping or _logic.feeding:
		return
	_tick.play()
	if units == int(_chamber.capacity * LOW) - 1:
		_alarm.play()


func _swap_bottle() -> void:
	if _swapping or _cylinder.amount == _cylinder.capacity:
		return
	_swapping = true
	_logic.feeding = false
	_click.play()
	var body: Node3D = $Bottle/Body
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(body, "position:y", -2.2, 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): _cylinder.amount = _cylinder.capacity)
	tween.tween_property(body, "position:y", 0.0, 0.55).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _swapping = false; _click.play())
