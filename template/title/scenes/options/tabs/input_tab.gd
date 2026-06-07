extends Control

const InputIconsScript := preload("res://template/title/scripts/input_icons.gd")
const JOY_AXIS_DEADZONE := 0.6  # so resting analog noise doesn't bind

# Rows are built procedurally because action list is driven by env.cfg.
var _rows: Dictionary = {}
var _labels: Dictionary = {}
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
	btn.text = InputIconsScript.glyph_for_action(action_name)
	btn.pressed.connect(_on_rebind_pressed.bind(action_name, btn))
	parent.add_child(btn)
	_rows[action_name] = btn
	_labels[action_name] = label


func _on_rebind_pressed(action_name: String, btn: Button) -> void:
	_waiting_action = action_name
	_waiting_button = btn
	btn.text = tr("OPT_PRESS_KEY")


func _input(event: InputEvent) -> void:
	if _waiting_action == "":
		return
	if event is InputEventKey:
		var ek := event as InputEventKey
		if not ek.pressed or ek.echo:
			return
		if ek.keycode == KEY_ESCAPE:
			_cancel_rebind()
			return
		_apply_rebind(event)
		return
	if event is InputEventMouseButton:
		if not (event as InputEventMouseButton).pressed:
			return
		_apply_rebind(event)
		return
	if event is InputEventJoypadButton:
		if not (event as InputEventJoypadButton).pressed:
			return
		_apply_rebind(event)
		return
	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) < JOY_AXIS_DEADZONE:
			return
		# Quantize axis_value to ±1 so the saved event is direction-only.
		var quantized := jm.duplicate() as InputEventJoypadMotion
		quantized.axis_value = 1.0 if jm.axis_value > 0 else -1.0
		_apply_rebind(quantized)


func _apply_rebind(event: InputEvent) -> void:
	InputMap.action_erase_events(_waiting_action)
	InputMap.action_add_event(_waiting_action, event)
	var bindings: Dictionary = SettingsManager.get_value("input", "bindings", {}).duplicate()
	bindings[_waiting_action] = [SettingsManager.event_to_dict(event)]
	SettingsManager.set_value("input", "bindings", bindings)
	SettingsManager.save_to_disk()
	_waiting_button.text = InputIconsScript.glyph_for_action(_waiting_action)
	_waiting_action = ""
	_waiting_button = null
	get_viewport().set_input_as_handled()


func _cancel_rebind() -> void:
	_waiting_button.text = InputIconsScript.glyph_for_action(_waiting_action)
	_waiting_action = ""
	_waiting_button = null
	get_viewport().set_input_as_handled()


func retranslate() -> void:
	for action_name in _labels:
		var lbl: Label = _labels[action_name]
		lbl.text = tr("ACTION_" + String(action_name))


func reload() -> void:
	for action_name in _rows:
		var btn: Button = _rows[action_name]
		btn.text = InputIconsScript.glyph_for_action(String(action_name))


func commit() -> void:
	pass
