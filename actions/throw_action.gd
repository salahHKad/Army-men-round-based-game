class_name ThrowAction
extends SoldierAction

@export_range(1.0, 50.0, 0.5) var throw_distance: float = 5.0


func get_target_type() -> TargetType:
	return TargetType.POINT


func check_target(_user: Soldier, target: Variant) -> String:
	return "" if target is Vector3 else "Pick a position."


## A point in front of the unit (-Z is forward in Godot).
func get_default_point(user: Soldier) -> Vector3:
	return user.global_position - user.global_basis.z * throw_distance


func execute(user: Soldier, target: Variant) -> void:
	if not target is Vector3:
		print("%s: %s needs a position as target." % [user.get_label(), display_name])
		return
	print("%s would use %s toward %s." % [user.get_label(), display_name, target])
