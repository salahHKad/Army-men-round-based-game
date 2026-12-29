@abstract
class_name SoldierAction
extends Resource
## Something a soldier can do. Subclasses must implement execute().
## Actions never spend AP themselves: TurnManager.request_action() does.

enum TargetType { NONE, SOLDIER, POINT }

## Stable key used by code and sprite mapping. display_name is only for people.
@export var id: StringName = &""
@export var display_name: String = ""
@export_range(0, 20) var ap_cost: int = 1


func get_target_type() -> TargetType:
	return TargetType.NONE


## "" if the user can use this at all, otherwise the reason.
func check_user(_user: Soldier) -> String:
	return ""


## "" if the target is valid, otherwise the reason.
func check_target(_user: Soldier, _target: Variant) -> String:
	return ""


@abstract
func execute(user: Soldier, target: Variant) -> void
