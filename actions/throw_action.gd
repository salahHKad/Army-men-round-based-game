class_name ThrowAction
extends SoldierAction


func execute(user: Soldier, target: Variant) -> void:
	if not target is Vector3:
		print("%s: %s needs a position as target." % [user.get_label(), display_name])
		return
	print("%s would use %s toward %s." % [user.get_label(), display_name, target])
