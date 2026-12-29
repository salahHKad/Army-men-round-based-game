extends Node3D

const RIFLEMAN := preload("res://units/rifleman/rifleman.tscn")
const MEDIC := preload("res://units/medic/medic.tscn")
const GRENADIER := preload("res://units/grenadier/grenadier.tscn")

var _died_count: int = 0
var _failures: int = 0


func _ready() -> void:
	var rifleman := _spawn(RIFLEMAN, 0, Vector3(-2, 0, 0))
	var medic := _spawn(MEDIC, 0, Vector3(0, 0, 0))
	var grenadier := _spawn(GRENADIER, 1, Vector3(2, 0, 0))

	print("\n--- Actions ---")
	for soldier: Soldier in [rifleman, medic, grenadier]:
		for action: SoldierAction in soldier.unit_data.actions:
			var target: Variant = grenadier
			if action is HealAction:
				target = rifleman
			elif action is ThrowAction:
				target = rifleman.position
			print("[AP %d] " % action.ap_cost, action.display_name)
			action.execute(soldier, target)

	print("\n--- Health ---")
	var max_hp: int = rifleman.get_max_health()
	rifleman.take_damage(40)
	_check("damage", rifleman.current_health == max_hp - 40)
	rifleman.heal(15)
	_check("heal", rifleman.current_health == max_hp - 25)
	rifleman.heal(999)
	_check("heal stops at max", rifleman.current_health == max_hp)
	rifleman.take_damage(999)
	_check("damage stops at 0", rifleman.current_health == 0 and rifleman.is_dead())
	rifleman.take_damage(10)
	rifleman.die()
	_check("died fired once", _died_count == 1)
	rifleman.heal(50)
	_check("dead unit not healed", rifleman.current_health == 0)
	medic.unit_data.actions[1].execute(medic, rifleman)
	_check("other units unaffected", medic.current_health == medic.get_max_health())

	print("\n--- AP ---")
	_check("rifleman starts with 10", rifleman.current_ap == 10)
	_check("medic starts with 15", medic.current_ap == 15)
	_check("grenadier starts with 10", grenadier.current_ap == 10)
	medic.set_ap(3)
	_check("set AP", medic.current_ap == 3)
	_check("other units keep their AP", grenadier.current_ap == 10)
	medic.refill_ap()
	_check("refill", medic.current_ap == 15)
	medic.set_ap(-5)
	_check("AP stops at 0", medic.current_ap == 0)
	medic.set_ap(999)
	_check("AP stops at max", medic.current_ap == 15)
	rifleman.set_ap(0)
	rifleman.refill_ap()
	_check("dead unit not refilled", rifleman.current_ap == 0)

	print("\nDone. Failures: %d" % _failures)


func _spawn(scene: PackedScene, team: int, at: Vector3) -> Soldier:
	var soldier: Soldier = scene.instantiate()
	soldier.team_id = team
	soldier.position = at
	soldier.health_changed.connect(
		func(hp: int, max_hp: int) -> void: print("%s health: %d/%d" % [soldier.get_label(), hp, max_hp]))
	soldier.ap_changed.connect(
		func(ap: int, max_ap: int) -> void: print("%s AP: %d/%d" % [soldier.get_label(), ap, max_ap]))
	soldier.died.connect(_on_died)
	add_child(soldier)
	print("Spawned %s with %d HP" % [soldier.get_label(), soldier.current_health])
	return soldier


func _on_died(soldier: Soldier) -> void:
	_died_count += 1
	print("%s died." % soldier.get_label())


func _check(what: String, passed: bool) -> void:
	if not passed:
		_failures += 1
	print("  %s: %s" % ["PASS" if passed else "FAIL", what])
