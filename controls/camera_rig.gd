class_name CameraRig
extends Node3D
## Bird view between picks, third person behind the confirmed unit.

@export var turn_manager: TurnManager
@export var bird_position := Vector3(0.0, 15.0, 10.0)
## Relative to the unit; +Z is behind it.
@export var follow_offset := Vector3(0.0, 2.6, 4.5)

var _target: Soldier = null

@onready var _bird: Camera3D = $BirdCamera
@onready var _follow: Camera3D = $UnitCamera


func _ready() -> void:
	_bird.position = bird_position
	_bird.look_at(Vector3.ZERO)
	_bird.current = true
	turn_manager.unit_confirmed.connect(_on_unit_confirmed)
	turn_manager.unit_finished.connect(_on_unit_finished)


func _process(_delta: float) -> void:
	if _target:
		_place_follow_camera()


func _on_unit_confirmed(unit: Soldier) -> void:
	_target = unit
	_place_follow_camera()
	_follow.current = true


func _on_unit_finished(_unit: Soldier) -> void:
	_target = null
	_bird.current = true


func _place_follow_camera() -> void:
	_follow.global_position = _target.global_position + _target.global_basis * follow_offset
	_follow.look_at(_target.global_position + Vector3.UP * 1.2)
