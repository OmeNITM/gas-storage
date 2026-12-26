class_name Interactable
extends StaticBody3D

signal pressed
signal released

@export var prompt := ""


func press() -> void:
	pressed.emit()


func release() -> void:
	released.emit()
