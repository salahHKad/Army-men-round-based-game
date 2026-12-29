extends Node3D
## Tests for unit AP, turn rules and actions (steps 1-3).

const RIFLEMAN := preload("res://units/rifleman/rifleman.tscn")
const MEDIC := preload("res://units/medic/medic.tscn")
const GRENADIER := preload("res://units/grenadier/grenadier.tscn")

var _failures: int = 0


func _ready() -> void:
	_test_pick_counts()
	_test_picking()
	_test_ap_and_actions()
	_test_aim()
	_test_move_timer()
	_test_win()
	print("\nDone. Failures: %d" % _failures)


func _test_pick_counts() -> void:
	print("\n--- Pick counts ---")
	for pair: Array in [[4, 2], [8, 3], [12, 4]]:
		var scenes: Array[PackedScene] = []
		scenes.resize(pair[0])
		scenes.fill(RIFLEMAN)
		var m := _match(scenes)
		_check("%d units give %d picks" % pair, m.picks_total == pair[1])
		_dispose(m)
	var rules := TurnRules.new()
	_check("capped by available units", rules.pick_count(12, 1) == 1)
	_check("no units, no picks", rules.pick_count(12, 0) == 0)


func _test_picking() -> void:
	print("\n--- Picking and turns ---")
	var m := _match([RIFLEMAN, MEDIC, GRENADIER, RIFLEMAN])
	var mine: Soldier = m.units[0]
	var other: Soldier = m.units[1]
	_check("can't pick an enemy", not m.request_confirm(m.units[4]))
	_check("confirm uses a pick", m.request_confirm(mine) and m.picks_left == 1)
	_check("only one active unit", not m.request_confirm(other))
	m.request_finish_unit()
	_check("can't pick the same unit twice", not m.request_confirm(mine))
	m.request_confirm(other)
	m.request_finish_unit()
	_check("last pick ends the turn", m.current_team == 1 and m.picks_left == 2)
	m.request_end_turn()
	_check("End Turn passes back", m.current_team == 0)
	_check("used units are free again", m.can_confirm(mine))
	_dispose(m)


func _test_ap_and_actions() -> void:
	print("\n--- AP and actions ---")
	var m := _match([MEDIC, GRENADIER, RIFLEMAN, RIFLEMAN])
	var medic: Soldier = m.units[0]
	var grenadier: Soldier = m.units[1]
	var enemy: Soldier = m.units[4]
	m.request_confirm(medic)
	var shoot := m.find_action(medic, &"shoot")
	var heal := m.find_action(medic, &"heal")
	_check("shoot spends from both", m.request_action(shoot, enemy)
		and medic.current_ap == 13 and m.team_ap == 23)
	_check("bad target costs nothing", not m.request_action(heal, enemy)
		and medic.current_ap == 13 and m.team_ap == 23)
	_check("missing target costs nothing", not m.request_action(shoot) and m.team_ap == 23)
	medic.set_ap(1)
	_check("refused without unit AP", not m.request_action(shoot, enemy) and m.team_ap == 23)
	medic.set_ap(15)
	m.team_ap = 1
	_check("refused without team AP", not m.request_action(shoot, enemy) and medic.current_ap == 15)
	m.team_ap = 0
	m.request_move(1.0, 0.0)
	_check("movement works with empty pool", medic.is_walking())
	m.request_finish_unit()
	m.team_ap = 25
	m.request_confirm(grenadier)
	var throw_action := m.find_action(grenadier, &"throw") as ThrowAction
	_check("throw costs 3", m.request_action(throw_action, throw_action.get_default_point(grenadier))
		and grenadier.current_ap == 7 and m.team_ap == 22)
	_check("can't use another unit's action", not m.request_action(shoot, enemy))
	m.request_end_turn()
	m.request_end_turn()
	_check("AP and pool refill", medic.current_ap == 15 and grenadier.current_ap == 10 and m.team_ap == 25)
	_dispose(m)


func _test_aim() -> void:
	print("\n--- Aim ---")
	var m := _match([RIFLEMAN, RIFLEMAN, RIFLEMAN, RIFLEMAN])
	var unit: Soldier = m.units[0]
	m.request_confirm(unit)
	_check("aim costs 5", m.request_aim(true) and unit.current_ap == 5 and m.team_ap == 20)
	m.request_aim(false)
	m.request_aim(true)
	_check("toggling again is free", unit.current_ap == 5 and unit.is_aiming)
	m.request_action(m.find_action(unit, &"shoot"), m.units[4])
	_check("shot uses up the aim", not unit.has_aim and not unit.is_aiming)
	_dispose(m)


func _test_move_timer() -> void:
	print("\n--- Move timer ---")
	var m := _match([RIFLEMAN, RIFLEMAN, RIFLEMAN, RIFLEMAN])
	m.request_confirm(m.units[0])
	m._physics_process(4.0)
	_check("timer counts down", is_equal_approx(m.move_time_left, 6.0))
	m.request_aim(true)
	m._physics_process(4.0)
	_check("paused while aiming", is_equal_approx(m.move_time_left, 6.0))
	m.request_aim(false)
	m._physics_process(20.0)
	m.request_move(1.0, 0.0)
	_check("no walking after time is up", m.move_time_left == 0.0 and not m.units[0].is_walking())
	_dispose(m)


func _test_win() -> void:
	print("\n--- Win check ---")
	var m := _match([RIFLEMAN, RIFLEMAN])
	var winner: Array[int] = []
	m.match_over.connect(func(team: int) -> void: winner.append(team))
	m.units[2].die()
	_check("match goes on with one enemy left", not m.is_match_over)
	m.units[3].die()
	_check("team with no units loses", m.is_match_over and winner == [0])
	_check("nothing can be picked afterwards", not m.can_confirm(m.units[0]))
	_dispose(m)


## Builds a match with the same line-up on both teams (team 0 first).
func _match(line_up: Array) -> TurnManager:
	var manager := TurnManager.new()
	manager.rules = TurnRules.new()
	add_child(manager)
	var spawned: Array[Soldier] = []
	for team in 2:
		for i in line_up.size():
			var soldier: Soldier = line_up[i].instantiate()
			soldier.team_id = team
			soldier.position = Vector3(i * 2, 0, team * 6)
			manager.add_child(soldier)
			spawned.append(soldier)
	manager.start_match(spawned)
	return manager


func _dispose(manager: TurnManager) -> void:
	remove_child(manager)
	manager.queue_free()


func _check(what: String, passed: bool) -> void:
	if not passed:
		_failures += 1
	print("  %s: %s" % ["PASS" if passed else "FAIL", what])
