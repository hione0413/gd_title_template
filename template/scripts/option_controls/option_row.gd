class_name OptionRow
extends HBoxContainer

# Base class for an "option row": right-aligned label + an inline control.
# Subclasses pick the control type (slider / dropdown / toggle) and supply
# read/write hooks to SettingsManager.
#
# This is a centered, fixed-width row meant to live inside a vertical
# stack. Tabs that want a 2-column grid can keep using GridContainer +
# raw Label/Control; OptionRow targets the "one control per row" case
# which is what most options screens need.

const LABEL_WIDTH := 240.0
const CONTROL_WIDTH := 320.0

var category: String = ""
var key: String = ""
var label_text: String = ""

var _label: Label


func _init() -> void:
	add_theme_constant_override("separation", 24)


func _ready() -> void:
	_build_label()
	_build_control()
	_load_value()


func _build_label() -> void:
	_label = Label.new()
	_label.text = label_text
	_label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_label)


# Override: instantiate and add the row's control widget.
func _build_control() -> void:
	pass


# Override: pull the current setting value and reflect it in the control.
func _load_value() -> void:
	pass


# Override: push the control's current state back to SettingsManager and
# (typically) trigger the appropriate apply + save_to_disk.
func commit() -> void:
	pass
