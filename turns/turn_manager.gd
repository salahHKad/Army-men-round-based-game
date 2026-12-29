class_name TurnManager
extends Node
## Runs the match: whose turn it is, picks, the team AP pool, the move timer
## and the win check. UI calls the request_*() functions and listens to signals.

signal match_started(units: Array[Soldier])
signal turn_started(team_id: int)
signal team_ap_changed(team_ap: int, pool: int)
signal picks_changed(picks_left: int, picks_total: int)
signal unit_confirmed(unit: Soldier)
signal unit_finished(unit: Soldier)
signal move_time_changed(seconds_left: float)
signal request_refused(reason: String)
signal match_over(winner_team: int)

@export var rules: TurnRules
## Every Soldier under this node joins the match. Leave empty to call
## start_match() yourself (the tests do).
@export var units_root: Node

var units: Array[Soldier] = []
var current_team: int = 0
var team_ap: int = 0
var picks_total: int = 0
var picks_left: int = 0
var move_time_left: float = 0.0
var active_unit: Soldier = null
var is_match_over: bool = false

var _starting_counts: Dictionary[int, int] = {}
var _used: Array[Soldier] = []


func _ready() -> void:
	if rules == null:
		rules = TurnRules.new()
	if units_root:
		var found: Array[Soldier] = []
		for child in units_root.get_children():
			if child is Soldier:
				found.append(child)
		# Deferred, so the UI has connected to our signals first.
		start_match.call_deferred(found)


func _physics_process(delta: float) -> void:
	if active_unit == null or active_unit.is_aiming or move_time_left <= 0.0:
		return
	if rules.count_only_while_moving and not active_unit.is_walking():
		return
	move_time_left = maxf(move_time_left - delta, 0.0)
	move_time_changed.emit(move_time_left)
	if move_time_left == 0.0:
		active_unit.stop_moving()


func start_match(match_units: Array[Soldier], first_team: int = 0) -> void:
	units = match_units
	is_match_over = false
	_starting_counts.clear()
	for unit in units:
		_starting_counts[unit.team_id] = _starting_counts.get(unit.team_id, 0) + 1
		unit.died.connect(_on_unit_died)
	match_started.emit(units)
	_start_turn(first_team)


func can_confirm(unit: Soldier) -> bool:
	return (not is_match_over and active_unit == null and picks_left > 0
		and unit != null and unit.team_id == current_team
		and not unit.is_dead() and not _used.has(unit))


func request_confirm(unit: Soldier) -> bool:
	if not can_confirm(unit):
		return _refuse("That unit can't be picked now.")
	active_unit = unit
	_used.append(unit)
	picks_left -= 1
	move_time_left = rules.move_time
	picks_changed.emit(picks_left, picks_total)
	unit_confirmed.emit(unit)
	move_time_changed.emit(move_time_left)
	return true


## forward and turn are -1..1. Movement never costs AP.
func request_move(forward: float, turn: float) -> void:
	if active_unit == null:
		return
	if active_unit.is_aiming:
		# Aiming: stand still, but turning is how you point the throw.
		active_unit.set_move_input(0.0, turn)
	elif move_time_left <= 0.0:
		active_unit.set_move_input(0.0, turn)
	else:
		active_unit.set_move_input(forward, turn)


## "" if the active unit may use this action right now, otherwise why not.
## Without a target only the unit and AP are checked.
func check_action(action: SoldierAction, target: Variant = null) -> String:
	if is_match_over or active_unit == null:
		return "No unit is active."
	if action == null or not active_unit.unit_data.actions.has(action):
		return "This unit doesn't have that action."
	var reason: String = rules.check_ap(action.ap_cost, active_unit.current_ap, team_ap)
	if reason == "":
		reason = action.check_user(active_unit)
	if reason == "" and target != null:
		reason = action.check_target(active_unit, target)
	return reason


## The only way an action happens: validate, spend AP, execute.
func request_action(action: SoldierAction, target: Variant = null) -> bool:
	var reason: String = check_action(action, target)
	if reason == "" and target == null and action.get_target_type() != SoldierAction.TargetType.NONE:
		reason = "%s needs a target." % action.display_name
	if reason != "":
		return _refuse(reason)
	var user := active_unit
	user.set_ap(user.current_ap - action.ap_cost)
	team_ap -= action.ap_cost
	team_ap_changed.emit(team_ap, rules.team_ap_pool)
	action.execute(user, target)
	user.notify_action_performed(action.id)
	return true


## Living units the action can be used on.
func get_targets(action: SoldierAction) -> Array[Soldier]:
	var result: Array[Soldier] = []
	if active_unit:
		for unit in units:
			if not unit.is_dead() and action.check_target(active_unit, unit) == "":
				result.append(unit)
	return result


func find_action(unit: Soldier, action_id: StringName) -> SoldierAction:
	if unit and unit.unit_data:
		for action in unit.unit_data.actions:
			if action.id == action_id:
				return action
	return null


## Turning Aim on the first time pays for it; after that the stance can be
## toggled for free until a shot uses it up.
func request_aim(on: bool) -> bool:
	if active_unit == null:
		return _refuse("No unit is active.")
	if not on or active_unit.has_aim:
		active_unit.set_aiming(on)
		return true
	return request_action(find_action(active_unit, AimAction.ID))


func request_finish_unit() -> void:
	if active_unit == null:
		return
	_release_active_unit()
	if picks_left <= 0:
		_next_turn()


func request_end_turn() -> void:
	if is_match_over:
		return
	_release_active_unit()
	_next_turn()


func _start_turn(team: int) -> void:
	current_team = team
	_used.clear()
	var living: Array[Soldier] = _living(team)
	for unit in living:
		unit.clear_aim()
		unit.refill_ap()
	team_ap = rules.team_ap_pool
	picks_total = rules.pick_count(_starting_counts.get(team, 0), living.size())
	picks_left = picks_total
	turn_started.emit(current_team)
	team_ap_changed.emit(team_ap, rules.team_ap_pool)
	picks_changed.emit(picks_left, picks_total)


func _next_turn() -> void:
	var teams: Array = _starting_counts.keys()
	teams.sort()
	var index: int = teams.find(current_team)
	for step in range(1, teams.size() + 1):
		var team: int = teams[(index + step) % teams.size()]
		if not _living(team).is_empty():
			_start_turn(team)
			return


func _release_active_unit() -> void:
	if active_unit == null:
		return
	var unit := active_unit
	active_unit = null
	unit.stop_moving()
	unit.set_aiming(false)
	unit_finished.emit(unit)


func _living(team: int) -> Array[Soldier]:
	var result: Array[Soldier] = []
	for unit in units:
		if unit.team_id == team and not unit.is_dead():
			result.append(unit)
	return result


func _on_unit_died(unit: Soldier) -> void:
	if is_match_over:
		return
	var alive_teams: Array[int] = []
	for team: int in _starting_counts:
		if not _living(team).is_empty():
			alive_teams.append(team)
	if alive_teams.size() <= 1:
		is_match_over = true
		_release_active_unit()
		match_over.emit(alive_teams[0] if alive_teams.size() == 1 else -1)
		return
	# Never more picks than living, unused units.
	var unused: int = 0
	for other in _living(current_team):
		if not _used.has(other):
			unused += 1
	picks_left = mini(picks_left, unused)
	picks_changed.emit(picks_left, picks_total)
	if unit == active_unit:
		request_finish_unit()


func _refuse(reason: String) -> bool:
	request_refused.emit(reason)
	return false
