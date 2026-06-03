extends Control

var _rows: Dictionary = {}
var _waiting_action: String = ""
var _waiting_button: Button = null


func _ready() -> void:
	var outer := HBoxContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_top = 16
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	outer.add_child(grid)

	for action_name in EnvConfig.input_remappable:
		if not InputMap.has_action(String(action_name)):
			continue
		_add_row(grid, String(action_name))


func _add_row(parent: GridContainer, action_name: String) -> void:
	var label := Label.new()
	label.text = tr("ACTION_" + action_name)
	label.custom_minimum_size = Vector2(220, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(label)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(280, 32)
	btn.text = _action_display(action_name)
	btn.pressed.connect(_on_rebind_pressed.bind(action_name, btn))
	parent.add_child(btn)
	_rows[action_name] = btn


func _action_display(action_name: String) -> String:
	var events := InputMap.action_get_events(action_name)
	if events.is_empty():
		return "—"
	var ev: InputEvent = events[0]
	if ev is InputEventKey:
		return OS.get_keycode_string((ev as InputEventKey).physical_keycode if (ev as InputEventKey).physical_keycode != 0 else (ev as InputEventKey).keycode)
	if ev is InputEventMouseButton:
		return "Mouse %d" % (ev as InputEventMouseButton).button_index
	if ev is InputEventJoypadButton:
		return "Joy Btn %d" % (ev as InputEventJoypadButton).button_index
	return ev.as_text()


func _on_rebind_pressed(action_name: String, btn: Button) -> void:
	_waiting_action = action_name
	_waiting_button = btn
	btn.text = tr("OPT_PRESS_KEY")


func _input(event: InputEvent) -> void:
	if _waiting_action == "":
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if not event.is_pressed():
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		_waiting_button.text = _action_display(_waiting_action)
		_waiting_action = ""
		_waiting_button = null
		get_viewport().set_input_as_handled()
		return
	InputMap.action_erase_events(_waiting_action)
	InputMap.action_add_event(_waiting_action, event)
	var dict := {
		_waiting_action: [SettingsManager.event_to_dict(event)]
	}
	var bindings: Dictionary = SettingsManager.get_value("input", "bindings", {})
	bindings = bindings.duplicate()
	bindings[_waiting_action] = dict[_waiting_action]
	SettingsManager.set_value("input", "bindings", bindings)
	SettingsManager.save_to_disk()
	_waiting_button.text = _action_display(_waiting_action)
	_waiting_action = ""
	_waiting_button = null
	get_viewport().set_input_as_handled()


func commit() -> void:
	pass
