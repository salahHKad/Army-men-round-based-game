@abstract
class_name SoldierAction
extends Resource
## Something a soldier can do. Subclasses must implement execute().

@export var display_name: String = ""
@export_range(0, 20) var ap_cost: int = 1


@abstract
func execute(user: Soldier, target: Variant) -> void
