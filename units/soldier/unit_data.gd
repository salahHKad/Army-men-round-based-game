class_name UnitData
extends Resource
## Static stats for one unit class. Shared by every soldier of that class,
## so nothing that changes during a match belongs here.

@export var class_display_name: String = ""
@export_range(1, 1000) var max_health: int = 100
@export_range(0, 100) var max_ap: int = 10
@export var actions: Array[SoldierAction] = []
