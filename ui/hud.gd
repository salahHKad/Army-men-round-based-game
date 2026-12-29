class_name Hud
extends CanvasLayer
## Shows the match and passes button presses on as requests. No game rules:
## what is allowed always comes from TurnManager.

@export var turn_manager: TurnManager
@export var selector: UnitSelector

var _selected: Soldier = null

var _turn_label: Label
var _message_label: Label
var _select_panel: PanelContainer
var _portrait: TextureRect
var _select_info: Label
var _confirm_button: Button
var _bird_end_button: Button
var _unit_panel: PanelContainer
var _unit_info: Label
var _timer_label: Label
var _action_row: HBoxContainer
var _aim_toggle: CheckButton
var _target_row: HFlowContainer


func _ready() -> void:
	_build()
	turn_manager.match_started.connect(_on_match_started)
	turn_manager.turn_started.connect(_on_turn_started)
	turn_manager.unit_confirmed.connect(_on_unit_confirmed)
	turn_manager.unit_finished.connect(_on_unit_finished)
	turn_manager.team_ap_changed.connect(func(_ap: int, _pool: int) -> void: _refresh())
	turn_manager.picks_changed.connect(func(_left: int, _total: int) -> void: _refresh())
	turn_manager.move_time_changed.connect(_on_move_time_changed)
	turn_manager.request_refused.connect(func(reason: String) -> void: _message_label.text = reason)
	turn_manager.match_over.connect(_on_match_over)
	selector.unit_selected.connect(_on_unit_selected)


func _on_match_started(units: Array[Soldier]) -> void:
	for unit in units:
		unit.health_changed.connect(func(_hp: int, _max: int) -> void: _refresh())
		unit.ap_changed.connect(func(_ap: int, _max: int) -> void: _refresh())
		unit.aim_changed.connect(func(_has: bool, _is: bool) -> void: _refresh())


func _on_turn_started(_team: int) -> void:
	_selected = null
	_message_label.text = ""
	_refresh()


func _on_unit_selected(unit: Soldier) -> void:
	_selected = unit
	_message_label.text = ""
	_refresh()


func _on_unit_confirmed(unit: Soldier) -> void:
	_selected = null
	_message_label.text = ""
	_clear(_target_row)
	_clear(_action_row)
	for action in unit.unit_data.actions:
		if action is AimAction:
			continue  # Aim has its own toggle.
		var button := _button("%s (%d)" % [action.display_name, action.ap_cost], _on_action_pressed.bind(action))
		button.set_meta(&"action", action)
		_action_row.add_child(button)
	var aim: SoldierAction = turn_manager.find_action(unit, AimAction.ID)
	_aim_toggle.visible = aim != null
	if aim:
		_aim_toggle.text = "%s (%d)" % [aim.display_name, aim.ap_cost]
	_refresh()


func _on_unit_finished(_unit: Soldier) -> void:
	_clear(_target_row)
	_refresh.call_deferred()


func _on_match_over(winner: int) -> void:
	_selected = null
	_refresh()
	_message_label.text = "Draw!" if winner < 0 else "Team %d wins!" % (winner + 1)


func _on_move_time_changed(seconds_left: float) -> void:
	_timer_label.text = "Move time: %.1f s" % seconds_left


func _on_action_pressed(action: SoldierAction) -> void:
	_message_label.text = ""
	_clear(_target_row)
	var unit := turn_manager.active_unit
	match action.get_target_type():
		SoldierAction.TargetType.NONE:
			turn_manager.request_action(action)
		SoldierAction.TargetType.POINT:
			var point: Vector3 = (action as ThrowAction).get_default_point(unit)
			if turn_manager.request_action(action, point):
				_message_label.text = "%s used." % action.display_name
		SoldierAction.TargetType.SOLDIER:
			var targets := turn_manager.get_targets(action)
			if targets.is_empty():
				_message_label.text = "No valid targets."
			for target in targets:
				var text := "%s (%d HP)" % [target.get_display_name(), target.current_health]
				_target_row.add_child(_button(text, _on_target_pressed.bind(action, target)))


func _on_target_pressed(action: SoldierAction, target: Soldier) -> void:
	_clear(_target_row)
	if turn_manager.request_action(action, target):
		_message_label.text = "%s used on %s." % [action.display_name, target.get_display_name()]


func _on_aim_toggled(on: bool) -> void:
	_message_label.text = ""
	turn_manager.request_aim(on)
	_refresh()  # Puts the toggle back if the request was refused.


func _refresh() -> void:
	var manager := turn_manager
	var unit := manager.active_unit
	_turn_label.text = "Team %d    Team AP: %d    Picks left: %d/%d" % [
		manager.current_team + 1, manager.team_ap, manager.picks_left, manager.picks_total]

	_select_panel.visible = unit == null and _selected != null
	if _select_panel.visible:
		var visual := _selected.get_node_or_null(^"Visual") as SoldierVisual
		_portrait.texture = visual.get_portrait() if visual else null
		_select_info.text = "%s\n%s\nHealth: %d/%d\nAP: %d/%d" % [
			_selected.get_display_name(), _selected.unit_data.class_display_name,
			_selected.current_health, _selected.get_max_health(),
			_selected.current_ap, _selected.get_max_ap()]
		_confirm_button.disabled = not manager.can_confirm(_selected)
	_bird_end_button.visible = unit == null and not manager.is_match_over

	_unit_panel.visible = unit != null
	if unit == null:
		return
	_unit_info.text = "%s    Health: %d/%d    Unit AP: %d/%d    Team AP: %d" % [
		unit.get_display_name(), unit.current_health, unit.get_max_health(),
		unit.current_ap, unit.get_max_ap(), manager.team_ap]
	for button: Button in _action_row.get_children():
		if button.is_queued_for_deletion():
			continue
		var reason: String = manager.check_action(button.get_meta(&"action"))
		button.disabled = reason != ""
		button.tooltip_text = reason
	_aim_toggle.set_pressed_no_signal(unit.is_aiming)
	var aim: SoldierAction = manager.find_action(unit, AimAction.ID)
	_aim_toggle.disabled = aim != null and not unit.has_aim and manager.check_action(aim) != ""


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Let clicks reach the map.
	add_child(root)

	var top := VBoxContainer.new()
	top.position = Vector2(16, 12)
	root.add_child(top)
	_turn_label = _label(top, 22)
	_message_label = _label(top, 18)
	_bird_end_button = _button("End Turn", turn_manager.request_end_turn)
	_bird_end_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(_bird_end_button)

	_select_panel = _panel(root, Control.PRESET_CENTER_RIGHT)
	var card := VBoxContainer.new()
	_select_panel.add_child(card)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(160, 180)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.add_child(_portrait)
	_select_info = _label(card, 18)
	_confirm_button = _button("Confirm", func() -> void: turn_manager.request_confirm(_selected))
	card.add_child(_confirm_button)

	_unit_panel = _panel(root, Control.PRESET_CENTER_BOTTOM)
	var box := VBoxContainer.new()
	_unit_panel.add_child(box)
	_unit_info = _label(box, 18)
	_timer_label = _label(box, 18)
	_action_row = HBoxContainer.new()
	box.add_child(_action_row)
	_target_row = HFlowContainer.new()
	box.add_child(_target_row)
	var bottom := HBoxContainer.new()
	box.add_child(bottom)
	_aim_toggle = CheckButton.new()
	_aim_toggle.focus_mode = Control.FOCUS_NONE
	_aim_toggle.toggled.connect(_on_aim_toggled)
	bottom.add_child(_aim_toggle)
	bottom.add_child(_button("Finish Unit", turn_manager.request_finish_unit))
	bottom.add_child(_button("End Turn", turn_manager.request_end_turn))
	_select_panel.hide()
	_unit_panel.hide()


func _panel(parent: Control, preset: Control.LayoutPreset) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 16)
	# Grow inwards as the content gets bigger.
	if preset == Control.PRESET_CENTER_RIGHT:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	else:
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return panel


func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label


func _button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_pressed)
	return button


func _clear(container: Control) -> void:
	for child in container.get_children():
		child.hide()
		child.queue_free()
