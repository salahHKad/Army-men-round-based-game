class_name SoldierVisual
extends Node3D
## Looks only. Listens to the soldier's signals; the soldier never calls us.

## Empty means "whatever the Sprite3D starts with".
@export var idle_texture: Texture2D
## Action id -> texture shown after that action. Missing ids keep idle.
@export var action_textures: Dictionary[StringName, Texture2D] = {}
@export_range(0.1, 10.0, 0.1) var return_delay: float = 1.0
## World height of the idle pose. 0 keeps the Sprite3D's own pixel_size.
@export_range(0.0, 10.0, 0.05) var idle_height: float = 1.6
@export var team_colors: Array[Color] = [Color(0.45, 1.0, 0.45), Color(1.0, 0.75, 0.35)]

var _padding: Dictionary[Texture2D, float] = {}
var _timer := Timer.new()

@onready var _sprite: Sprite3D = $Sprite3D


func _ready() -> void:
	if idle_texture == null:
		idle_texture = _sprite.texture
	_timer.one_shot = true
	_timer.timeout.connect(_show.bind(idle_texture))
	add_child(_timer)
	if idle_height > 0.0 and idle_texture:
		var opaque: float = idle_texture.get_height() - _bottom_padding(idle_texture)
		_sprite.pixel_size = idle_height / maxf(opaque, 1.0)
	_show(idle_texture)

	var soldier := get_parent() as Soldier
	if soldier == null:
		return
	soldier.action_performed.connect(_on_action_performed)
	soldier.died.connect(func(_unit: Soldier) -> void: hide())
	_add_name_tag(soldier)


func get_portrait() -> Texture2D:
	return idle_texture


func _on_action_performed(action_id: StringName) -> void:
	if not action_textures.has(action_id):
		return
	_show(action_textures[action_id])
	_timer.start(return_delay)


## Swaps the texture and keeps the lowest visible pixel on the ground (y = 0).
func _show(texture: Texture2D) -> void:
	if texture == null:
		return
	_sprite.texture = texture
	var half: float = texture.get_height() * 0.5
	_sprite.position.y = (half - _bottom_padding(texture)) * _sprite.pixel_size


## Transparent rows under the feet, so differently cropped PNGs still line up.
func _bottom_padding(texture: Texture2D) -> float:
	if not _padding.has(texture):
		var padding: float = 0.0
		var image: Image = texture.get_image()
		if image:
			if image.is_compressed():
				image.decompress()
			var used: Rect2i = image.get_used_rect()
			if used.size.y > 0:
				padding = image.get_height() - used.end.y
		_padding[texture] = padding
	return _padding[texture]


func _add_name_tag(soldier: Soldier) -> void:
	var tag := Label3D.new()
	tag.text = soldier.get_display_name()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true  # Readable from bird view too.
	tag.pixel_size = 0.0007
	tag.no_depth_test = true
	tag.font_size = 48
	tag.outline_size = 12
	tag.position.y = maxf(idle_height, 1.6) + 0.3
	if not team_colors.is_empty():
		tag.modulate = team_colors[soldier.team_id % team_colors.size()]
	add_child(tag)
