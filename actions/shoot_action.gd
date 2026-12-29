class_name ShootAction
extends SoldierAction


func execute(user: Soldier, target: Variant) -> void:
	var victim := target as Soldier
	if victim == null:
		print("%s: %s needs a soldier as target." % [user.get_label(), display_name])
		return
	print("%s would use %s on %s." % [user.get_label(), display_name, victim.get_label()])
	
