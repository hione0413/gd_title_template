extends "res://template/title/scripts/option_controls/option_row.gd"

# Horizontal slider with a percentage value label and an optional
# release-time callback (used by the audio tab to play a test tone).

var min_value: float = 0.0
var max_value: float = 1.0
var step: float = 0.01
var on_release: Callable = Callable()

var _slider: HSlider
var _value_label: Label


func _build_control() -> void:
	_slider = HSlider.new()
	_slider.custom_minimum_size = Vector2(CONTROL_WIDTH, 28)
	_slider.min_value = min_value
	_slider.max_value = max_value
	_slider.step = step
	add_child(_slider)

	_value_label = Label.new()
	_value_label.custom_minimum_size = Vector2(56, 0)
	add_child(_value_label)

	_slider.value_changed.connect(_on_value_changed)
	_slider.drag_ended.connect(_on_drag_ended)


func _load_value() -> void:
	var v := float(SettingsManager.get_value(category, key, 0.0))
	_slider.value = clamp(v, min_value, max_value)
	_refresh_label(_slider.value)


func _on_value_changed(v: float) -> void:
	_refresh_label(v)
	SettingsManager.set_value(category, key, v)


func _on_drag_ended(changed: bool) -> void:
	if not changed:
		return
	SettingsManager.save_to_disk()
	if on_release.is_valid():
		on_release.call(_slider.value)


func _refresh_label(v: float) -> void:
	_value_label.text = "%d%%" % int(round((v - min_value) / (max_value - min_value) * 100.0))


func commit() -> void:
	SettingsManager.set_value(category, key, _slider.value)
