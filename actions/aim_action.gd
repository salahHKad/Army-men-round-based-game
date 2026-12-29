class_name AimAction
extends SoldierAction
## Boosts the next shot only.

const ID := &"aim"


func check_user(user: Soldier) -> String:
	return "Already aimed." if user.has_aim else ""


func execute(user: Soldier, _target: Variant) -> void:
	user.start_aim()
	print("%s takes aim." % user.get_label())
