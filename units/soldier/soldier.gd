class_name Soldier
extends CharacterBody3D
## Base for all foot units. Knows nothing about how it looks.

signal health_changed(current_health: int, max_health: int)
signal ap_changed(current_ap: int, max_ap: int)
signal died(soldier: Soldier)
signal aim_changed(has_aim: bool, is_aiming: bool)
signal action_performed(action_id: StringName)

@export var unit_data: UnitData
@export var team_id: int = 0
## Optional personal name; the class name is used when empty.
@export var unit_name: String = ""
@export_range(0.0, 20.0, 0.1) var move_speed: float = 4.0
@export_range(0.0, 10.0, 0.1) var turn_speed: float = 2.5

var current_health: int = 0
var current_ap: int = 0
## Aim has been paid for and not yet used.
var has_aim: bool = false
## The unit is in the aiming stance right now.
var is_aiming: bool = false
var _is_dead: bool = false
var _forward_input: float = 0.0
var _turn_input: float = 0.0


func _ready() -> void:
	if unit_data == null:
		push_error("%s has no unit_data assigned." % name)
		return
	current_health = unit_data.max_health
	current_ap = unit_data.max_ap


func _physics_process(delta: float) -> void:
	rotate_y(_turn_input * turn_speed * delta)
	var walk: Vector3 = -global_basis.z * _forward_input * move_speed
	velocity.x = walk.x
	velocity.z = walk.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity += get_gravity() * delta
	move_and_slide()


## Both values are -1..1. Who is allowed to move is decided elsewhere.
func set_move_input(forward: float, turn: float) -> void:
	_forward_input = clampf(forward, -1.0, 1.0)
	_turn_input = clampf(turn, -1.0, 1.0)


func stop_moving() -> void:
	set_move_input(0.0, 0.0)


func is_walking() -> bool:
	return not is_zero_approx(_forward_input)


func start_aim() -> void:
	has_aim = true
	is_aiming = true
	stop_moving()
	aim_changed.emit(has_aim, is_aiming)


func set_aiming(on: bool) -> void:
	var value: bool = on and has_aim
	if value == is_aiming:
		return
	is_aiming = value
	if is_aiming:
		stop_moving()
	aim_changed.emit(has_aim, is_aiming)


func clear_aim() -> void:
	if not has_aim and not is_aiming:
		return
	has_aim = false
	is_aiming = false
	aim_changed.emit(has_aim, is_aiming)


func notify_action_performed(action_id: StringName) -> void:
	action_performed.emit(action_id)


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


## Stores a new AP value, kept between 0 and the maximum.
## It doesn't decide whether an action is allowed: that is a turn rule.
func set_ap(value: int) -> void:
	var clamped: int = clampi(value, 0, get_max_ap())
	if clamped == current_ap:
		return
	current_ap = clamped
	ap_changed.emit(current_ap, get_max_ap())


func refill_ap() -> void:
	if _is_dead:
		return
	set_ap(get_max_ap())


func get_max_health() -> int:
	return unit_data.max_health if unit_data else 0


func get_max_ap() -> int:
	return unit_data.max_ap if unit_data else 0


func get_label() -> String:
	var type_name: String = unit_data.class_display_name if unit_data else String(name)
	return "%s (team %d)" % [type_name, team_id]


func get_display_name() -> String:
	if not unit_name.is_empty():
		return unit_name
	return unit_data.class_display_name if unit_data else String(name)


func _set_health(value: int) -> void:
	var clamped: int = clampi(value, 0, get_max_health())
	if clamped == current_health:
		return
	current_health = clamped
	health_changed.emit(current_health, get_max_health())
