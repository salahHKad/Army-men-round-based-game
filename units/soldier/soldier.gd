class_name Soldier
extends CharacterBody3D
## Base for all foot units. Knows nothing about how it looks.

signal health_changed(current_health: int, max_health: int)
signal died(soldier: Soldier)

@export var unit_data: UnitData
@export var team_id: int = 0

var current_health: int = 0
var _is_dead: bool = false


func _ready() -> void:
	if unit_data == null:
		push_error("%s has no unit_data assigned." % name)
		return
	current_health = unit_data.max_health


func take_damage(amount: int) -> void:
	if _is_dead or amount <= 0:
		return
	if amount >= current_health:
		die()
	else:
		_set_health(current_health - amount)


func heal(amount: int) -> void:
	if _is_dead or amount <= 0:
		return
	_set_health(current_health + amount)


func die() -> void:
	if _is_dead:
		return
	# Set the flag before emitting, so a listener can't heal or re-kill us.
	_is_dead = true
	_set_health(0)
	died.emit(self)


func is_dead() -> bool:
	return _is_dead


func get_max_health() -> int:
	return unit_data.max_health if unit_data else 0


func get_label() -> String:
	var type_name: String = unit_data.class_display_name if unit_data else String(name)
	return "%s (team %d)" % [type_name, team_id]


func _set_health(value: int) -> void:
	var clamped: int = clampi(value, 0, get_max_health())
	if clamped == current_health:
		return
	current_health = clamped
	health_changed.emit(current_health, get_max_health())
