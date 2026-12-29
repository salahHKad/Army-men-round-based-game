class_name HealAction
extends SoldierAction


func get_target_type() -> TargetType:
	return TargetType.SOLDIER


func check_target(user: Soldier, target: Variant) -> String:
	var patient := target as Soldier
	if patient == null or patient.is_dead():
		return "Pick a living soldier."
	if patient.team_id != user.team_id:
		return "Pick a teammate."
	return ""


func execute(user: Soldier, target: Variant) -> void:
	var patient := target as Soldier
	if patient == null:
		print("%s: %s needs a soldier as target." % [user.get_label(), display_name])
		return
	if patient.is_dead():
		print("%s can't use %s on %s: unit is dead." % [user.get_label(), display_name, patient.get_label()])
		return
	print("%s would use %s on %s." % [user.get_label(), display_name, patient.get_label()])
