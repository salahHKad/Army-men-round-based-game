class_name ShootAction
extends SoldierAction


func get_target_type() -> TargetType:
	return TargetType.SOLDIER


func check_target(user: Soldier, target: Variant) -> String:
	var victim := target as Soldier
	if victim == null or victim.is_dead():
		return "Pick a living soldier."
	if victim.team_id == user.team_id:
		return "Pick an enemy."
	return ""


func execute(user: Soldier, target: Variant) -> void:
	var victim := target as Soldier
	if victim == null:
		print("%s: %s needs a soldier as target." % [user.get_label(), display_name])
		return
	var aimed: String = " (aimed)" if user.has_aim else ""
	print("%s would use %s on %s%s." % [user.get_label(), display_name, victim.get_label(), aimed])
	user.clear_aim()
