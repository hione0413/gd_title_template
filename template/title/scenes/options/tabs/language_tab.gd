extends Control

@onready var locale_btn: OptionButton = $Outer/Grid/Locale

var locales: Array[String] = []


func _ready() -> void:
	locales = LocaleManager.available_locales.duplicate()
	if locales.is_empty():
		locales = ["en"]
	_populate()
	locale_btn.item_selected.connect(_on_locale_selected)


func _populate() -> void:
	locale_btn.clear()
	for loc in locales:
		locale_btn.add_item(LocaleManager.get_display_name(loc))
	var cur: String = SettingsManager.get_value("locale", "current", "en")
	var idx := locales.find(cur)
	locale_btn.select(max(0, idx))


func _on_locale_selected(idx: int) -> void:
	if idx < 0 or idx >= locales.size():
		return
	SettingsManager.change_locale(locales[idx])


func retranslate() -> void:
	_populate()


func reload() -> void:
	_populate()


func commit() -> void:
	pass
