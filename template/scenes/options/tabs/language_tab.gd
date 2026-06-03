extends Control

var locale_btn: OptionButton
var locales: Array[String] = []


func _ready() -> void:
	var outer := HBoxContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_top = 16
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	outer.add_child(grid)

	var label := Label.new()
	label.text = tr("OPT_TAB_LANGUAGE")
	label.custom_minimum_size = Vector2(220, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(label)

	locale_btn = OptionButton.new()
	locale_btn.custom_minimum_size = Vector2(280, 32)
	locales = LocaleManager.available_locales.duplicate()
	if locales.is_empty():
		locales = ["en"]
	for loc in locales:
		locale_btn.add_item(LocaleManager.get_display_name(loc))
	var cur: String = SettingsManager.get_value("locale", "current", "en")
	var idx := locales.find(cur)
	locale_btn.select(max(0, idx))
	locale_btn.item_selected.connect(_on_locale_selected)
	grid.add_child(locale_btn)


func _on_locale_selected(idx: int) -> void:
	if idx < 0 or idx >= locales.size():
		return
	SettingsManager.change_locale(locales[idx])


func commit() -> void:
	pass
