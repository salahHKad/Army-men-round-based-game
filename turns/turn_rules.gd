class_name TurnRules
extends Resource
## Every pick-count and AP check lives here. Swap this resource (or subclass
## it) to change the rules without touching units or UI.

@export_range(0, 200) var team_ap_pool: int = 25
@export_range(0.0, 1.0, 0.01) var pick_fraction: float = 0.25
@export_range(0.0, 120.0, 0.5) var move_time: float = 10.0
## Off: the move timer counts down from Confirm. On: only while walking.
@export var count_only_while_moving: bool = false


func pick_count(starting_units: int, available_units: int) -> int:
	if available_units <= 0:
		return 0
	return mini(1 + floori(starting_units * pick_fraction), available_units)


## Returns "" if the action is affordable, otherwise the reason it isn't.
func check_ap(cost: int, unit_ap: int, team_ap: int) -> String:
	if cost > unit_ap:
		return "Not enough unit AP."
	if cost > team_ap:
		return "Not enough team AP."
	return ""
