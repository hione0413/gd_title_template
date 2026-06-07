extends "res://template/title/scripts/option_controls/option_row.gd"

# Dropdown row backed by a list of {value, label} entries. The setting
# value stored in SettingsManager is whatever is in `options[i].value` —
# typed however the caller passes it (int, String, Vector2i, etc.).

var options: Array = []  # Array of Dictionary { "value": ..., "label": String }
var on_change: Callable = Callable()

var _button: OptionButton


func _build_control() -> void:
	_button = OptionButton.new()
	_button.custom_minimum_size = Vector2(CONTROL_WIDTH, 32)
	for opt in options:
		_button.add_item(String(opt.get("label", "")))
	add_child(_button)
	_button.item_selected.connect(_on_item_selected)


func _load_value() -> void:
	var cur = SettingsManager.get_value(category, key)
	for i in range(options.size()):
		if options[i].get("value") == cur:
			_button.select(i)
			return
	_button.select(0)


func _on_item_selected(idx: int) -> void:
	if idx < 0 or idx >= options.size():
		return
	SettingsManager.set_value(category, key, options[idx].get("value"))
	if on_change.is_valid():
		on_change.call(options[idx].get("value"))


func commit() -> void:
	if _button.selected >= 0 and _button.selected < options.size():
		SettingsManager.set_value(category, key, options[_button.selected].get("value"))


func select_value(v) -> void:
	for i in range(options.size()):
		if options[i].get("value") == v:
			_button.select(i)
			return


func set_disabled(disabled: bool) -> void:
	_button.disabled = disabled
