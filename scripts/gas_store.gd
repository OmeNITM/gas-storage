class_name GasStore
extends Node

signal units_changed(units: int)

@export var capacity := 100.0
@export var amount := 0.0: set = set_amount


func set_amount(value: float) -> void:
	var old := get_units()
	amount = clampf(value, 0.0, capacity)
	if get_units() != old:
		units_changed.emit(get_units())


func get_units() -> int:
	return ceili(snappedf(amount, 0.001)) # без snapped 45.0000001 станет 46


func pour(to: GasStore, value: float) -> float:
	value = minf(value, minf(amount, to.capacity - to.amount))
	amount -= value
	to.amount += value
	return value
