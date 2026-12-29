class_name UnitController
extends Node
## Turns WASD into movement requests. TurnManager decides if they're allowed.

@export var turn_manager: TurnManager


func _physics_process(_delta: float) -> void:
	turn_manager.request_move(
		Input.get_axis(&"move_back", &"move_forward"),
		Input.get_axis(&"move_right", &"move_left"))
