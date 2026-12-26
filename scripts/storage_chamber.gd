class_name StorageChamber
extends Node

signal feeding_changed(on: bool)

@export var chamber: GasStore
@export var cylinder: GasStore

# единиц в секунду
@export var feed_rate := 8.0
@export var drain_rate := 1.0
@export var pump_rate := 12.0

var feeding := false: set = set_feeding
var pumping := false

var feed_flow := 0.0
var pump_flow := 0.0


func set_feeding(on: bool) -> void:
	on = on and cylinder.amount > 0.0
	if on == feeding:
		return
	feeding = on
	feeding_changed.emit(on)


func _physics_process(delta: float) -> void:
	chamber.amount -= drain_rate * delta

	feed_flow = 0.0
	if feeding:
		feed_flow = cylinder.pour(chamber, feed_rate * delta) / delta
		if cylinder.amount == 0.0:
			feeding = false

	pump_flow = 0.0
	if pumping:
		pump_flow = chamber.pour(cylinder, pump_rate * delta) / delta
