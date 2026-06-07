extends "res://template/title/scripts/option_controls/option_row.gd"

# Boolean toggle (CheckButton). The setting is stored as bool.

var on_change: Callable = Callable()

var _check: CheckButton


func _build_control() -> void:
	_check = CheckButton.new()
	_check.custom_minimum_size = Vector2(CONTROL_WIDTH, 32)
	add_child(_check)
	_check.toggled.connect(_on_toggled)


func _load_value() -> void:
	_check.button_pressed = bool(SettingsManager.get_value(category, key, false))


func _on_toggled(pressed: bool) -> void:
	SettingsManager.set_value(category, key, pressed)
	SettingsManager.save_to_disk()
	if on_change.is_valid():
		on_change.call(pressed)


func commit() -> void:
	SettingsManager.set_value(category, key, _check.button_pressed)
