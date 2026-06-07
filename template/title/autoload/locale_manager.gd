extends Node

var available_locales: Array[String] = []

# Translation objects keyed by locale, accumulated across all CSVs listed
# in env.cfg `[locale] csvs`. Stored so subsequent calls (e.g. a game
# loading additional CSVs at runtime) can keep merging in.
var _translations: Dictionary = {}


func _ready() -> void:
	for path in EnvConfig.locale_csvs:
		_load_csv(path)
	for loc in _translations.keys():
		available_locales.append(String(loc))
		TranslationServer.add_translation(_translations[loc])


# Load one CSV file and merge its rows into `_translations`. CSV format:
# first row is `keys,<locale>,<locale>,...`. Subsequent rows are
# `key,value,value,...`. CSVs may declare different locale sets; the
# union is exposed via available_locales.
func _load_csv(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_warning("Locale CSV not found: %s" % path)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var header := f.get_csv_line()
	if header.size() < 2:
		return
	var locales := header.slice(1)
	for loc in locales:
		if not _translations.has(loc):
			var t := Translation.new()
			t.locale = loc
			_translations[loc] = t
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 2 or row[0] == "":
			continue
		for i in range(locales.size()):
			if row.size() > i + 1:
				_translations[locales[i]].add_message(StringName(row[0]), row[i + 1])


func get_display_name(locale: String) -> String:
	return EnvConfig.locale_display_names.get(locale, locale)
