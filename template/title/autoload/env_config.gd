extends Node

const ENV_PATH := "res://env.cfg"

# Per-game knobs, populated from env.cfg at startup. Other autoloads
# (SettingsManager, LocaleManager, SaveManager) read these instead of
# hard-coding their own defaults.

var main_scene_path: String = "res://game/scenes/main.tscn"
var opening_scene_path: String = ""
var credits_path: String = ""
var game_title: String = "Game Title"
var version: String = "0.1.0"

var save_slot_count: int = 3

var audio_buses: Array[String] = ["Master", "BGM", "SFX"]
var title_bgm_path: String = ""
var game_bgm_path: String = ""

var locale_csvs: Array[String] = ["res://template/title/translations/title_template.csv"]
var locale_display_names: Dictionary = {"en": "English", "ko": "한국어", "ja": "日本語"}
var locale_default: String = "en"

# Each entry: action_name -> Array of event Dictionaries. Event dict keys
# match SettingsManager.event_to_dict / _event_from_dict.
var input_actions: Dictionary = {}
var input_remappable: Array[String] = []


func _ready() -> void:
	_load_env()
	if input_actions.is_empty():
		_seed_default_input_actions()


func _load_env() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(ENV_PATH)
	if err != OK:
		push_warning("env.cfg not found, using defaults")
		return
	main_scene_path = cfg.get_value("scenes", "main", main_scene_path)
	opening_scene_path = String(cfg.get_value("scenes", "opening", opening_scene_path))
	credits_path = String(cfg.get_value("scenes", "credits", credits_path))
	game_title = cfg.get_value("meta", "game_title", game_title)
	version = cfg.get_value("meta", "version", version)
	save_slot_count = int(cfg.get_value("save", "slot_count", save_slot_count))

	var raw_buses = cfg.get_value("audio", "buses", null)
	if raw_buses is Array:
		audio_buses.clear()
		for b in raw_buses:
			audio_buses.append(String(b))
	title_bgm_path = String(cfg.get_value("audio", "title_bgm", ""))
	game_bgm_path = String(cfg.get_value("audio", "game_bgm", ""))

	var raw_csvs = cfg.get_value("locale", "csvs", null)
	if raw_csvs is Array:
		locale_csvs.clear()
		for c in raw_csvs:
			locale_csvs.append(String(c))
	var raw_names = cfg.get_value("locale", "display_names", null)
	if raw_names is Dictionary:
		locale_display_names = raw_names
	locale_default = cfg.get_value("locale", "default", locale_default)

	var raw_actions = cfg.get_value("input", "actions", null)
	if raw_actions is Dictionary:
		input_actions = raw_actions
	var raw_remap = cfg.get_value("input", "remappable", null)
	if raw_remap is Array:
		input_remappable.clear()
		for a in raw_remap:
			input_remappable.append(String(a))
	elif not input_actions.is_empty():
		for k in input_actions.keys():
			input_remappable.append(String(k))


func _seed_default_input_actions() -> void:
	input_actions = {
		"move_left": [{"type": "key", "key": "A"}],
		"move_right": [{"type": "key", "key": "D"}],
		"move_up": [{"type": "key", "key": "W"}],
		"move_down": [{"type": "key", "key": "S"}],
		"jump": [{"type": "key", "key": "SPACE"}],
		"action": [{"type": "key", "key": "E"}],
	}
	if input_remappable.is_empty():
		input_remappable = ["move_left", "move_right", "move_up", "move_down", "jump", "action"]
