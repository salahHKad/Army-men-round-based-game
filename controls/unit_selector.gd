class_name UnitSelector
extends Node3D
## In bird view, reports which of the current team's soldiers was clicked.

signal unit_selected(unit: Soldier)

@export var turn_manager: TurnManager


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if turn_manager.active_unit != null or turn_manager.is_match_over:
		return
	unit_selected.emit(pick(click.position))


## The current team's soldier under this screen position, or null.
func pick(screen_position: Vector2) -> Soldier:
	var camera := get_viewport().get_camera_3d()
	var from: Vector3 = camera.project_ray_origin(screen_position)
	var to: Vector3 = from + camera.project_ray_normal(screen_position) * 200.0
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to))
	var unit := hit.get("collider") as Soldier
	if unit and unit.team_id == turn_manager.current_team:
		return unit
	return null
