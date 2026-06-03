extends Node

signal settings_changed(category: String)
signal settings_applied

const SAVE_PATH := "user://settings.cfg"

var data: Dictionary = {}

var _defaults: Dictionary = {
	"display": {
		"window_mode": DisplayServer.WINDOW_MODE_WINDOWED,
		"resolution": Vector2i(1280, 720),
		"vsync": DisplayServer.VSYNC_ENABLED,
		"max_fps": 0,
	},
	"audio": {},
	"input": {
		"bindings": {},
	},
	"locale": {
		"current": "en",
	},
}


func _ready() -> void:
	# Per-bus audio defaults are populated from EnvConfig.audio_buses, which
	# may have been overridden by env.cfg. Locale default also comes from
	# EnvConfig so the first launch uses the game's chosen language.
	for bus_name in EnvConfig.audio_buses:
		_defaults["audio"][bus_name] = 0.0
	_defaults["locale"]["current"] = EnvConfig.locale_default

	_ensure_audio_buses()
	_ensure_input_actions()
	data = _deep_copy(_defaults)
	load_from_disk()
	apply_all()


func _ensure_input_actions() -> void:
	for action_name in EnvConfig.input_actions.keys():
		var name_str := String(action_name)
		if InputMap.has_action(name_str):
			continue
		InputMap.add_action(name_str)
		var events: Array = EnvConfig.input_actions[action_name]
		for ev_dict in events:
			var ev := _event_from_env_dict(ev_dict)
			if ev != null:
				InputMap.action_add_event(name_str, ev)


func get_value(category: String, key: String, fallback = null):
	if not data.has(category):
		return fallback
	return data[category].get(key, fallback)


func set_value(category: String, key: String, value) -> void:
	if not data.has(category):
		data[category] = {}
	data[category][key] = value
	emit_signal("settings_changed", category)


func reset_to_defaults() -> void:
	data = _deep_copy(_defaults)
	apply_all()
	save_to_disk()


# --- apply ---------------------------------------------------------------

func apply_all() -> void:
	apply_display()
	apply_audio()
	apply_input()
	apply_locale()
	emit_signal("settings_applied")


func apply_display() -> void:
	var d: Dictionary = data["display"]
	DisplayServer.window_set_mode(int(d.window_mode))
	if int(d.window_mode) == DisplayServer.WINDOW_MODE_WINDOWED:
		var res: Vector2i = d.resolution
		DisplayServer.window_set_size(res)
		var screen := DisplayServer.window_get_current_screen()
		var screen_size := DisplayServer.screen_get_size(screen)
		@warning_ignore("integer_division")
		var pos := (screen_size - res) / 2
		DisplayServer.window_set_position(pos)
	DisplayServer.window_set_vsync_mode(int(d.vsync))
	Engine.max_fps = int(d.max_fps)


func apply_audio() -> void:
	var a: Dictionary = data["audio"]
	for bus_name in EnvConfig.audio_buses:
		set_bus_db(bus_name, float(a.get(bus_name, 0.0)))


func apply_input() -> void:
	var bindings: Dictionary = data["input"].get("bindings", {})
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			continue
		var events: Array = bindings[action_name]
		InputMap.action_erase_events(action_name)
		for ev_dict in events:
			var ev := _event_from_dict(ev_dict)
			if ev != null:
				InputMap.action_add_event(action_name, ev)


func apply_locale() -> void:
	var loc: String = data["locale"].get("current", EnvConfig.locale_default)
	TranslationServer.set_locale(loc)


# Apply a locale switch atomically: update TranslationServer FIRST so any
# listener reacting to `settings_changed("locale")` sees the new locale
# when it calls `tr()`. Without this ordering, tabs that rebuild on the
# signal would render with the previous locale (off-by-one selection bug).
func change_locale(new_loc: String) -> void:
	if not data.has("locale"):
		data["locale"] = {}
	data["locale"]["current"] = new_loc
	TranslationServer.set_locale(new_loc)
	emit_signal("settings_changed", "locale")
	save_to_disk()


# --- persistence ---------------------------------------------------------

func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	for category in data.keys():
		for key in data[category].keys():
			cfg.set_value(category, key, _serialize_value(data[category][key]))
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_error("Failed to save settings: %s" % err)


func load_from_disk() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err != OK:
		return
	for category in cfg.get_sections():
		if not data.has(category):
			data[category] = {}
		for key in cfg.get_section_keys(category):
			data[category][key] = _deserialize_value(category, key, cfg.get_value(category, key))


# --- helpers -------------------------------------------------------------

func _ensure_audio_buses() -> void:
	for bus_name in EnvConfig.audio_buses:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			if bus_name != "Master":
				AudioServer.set_bus_send(idx, "Master")


func set_bus_db(bus_name: String, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, db)
	AudioServer.set_bus_mute(idx, db <= -40.0)


func linear_to_db(linear: float) -> float:
	if linear <= 0.0001:
		return -80.0
	return 20.0 * (log(linear) / log(10.0))


func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)


func _serialize_value(v):
	if v is Vector2i:
		return {"_t": "Vector2i", "x": v.x, "y": v.y}
	return v


func _deserialize_value(_category: String, _key: String, v):
	if v is Dictionary and v.get("_t", "") == "Vector2i":
		return Vector2i(int(v.x), int(v.y))
	return v


# Event dict produced by env.cfg ("key" + "key": "A" style).
func _event_from_env_dict(d: Dictionary) -> InputEvent:
	match String(d.get("type", "")):
		"key":
			var ev := InputEventKey.new()
			var key_str := String(d.get("key", ""))
			var code := OS.find_keycode_from_string(key_str) if key_str != "" else 0
			ev.physical_keycode = code
			return ev
		"mouse":
			var ev := InputEventMouseButton.new()
			ev.button_index = int(d.get("button_index", 0))
			return ev
		"joy_button":
			var ev := InputEventJoypadButton.new()
			ev.button_index = int(d.get("button_index", 0))
			return ev
	return null


# Event dict produced by event_to_dict (user rebinds, persisted form).
func _event_from_dict(d: Dictionary) -> InputEvent:
	match d.get("type", ""):
		"key":
			var ev := InputEventKey.new()
			ev.physical_keycode = int(d.get("physical_keycode", 0))
			ev.keycode = int(d.get("keycode", 0))
			return ev
		"mouse":
			var ev := InputEventMouseButton.new()
			ev.button_index = int(d.get("button_index", 0))
			return ev
		"joy_button":
			var ev := InputEventJoypadButton.new()
			ev.button_index = int(d.get("button_index", 0))
			return ev
		"joy_motion":
			var ev := InputEventJoypadMotion.new()
			ev.axis = int(d.get("axis", 0))
			ev.axis_value = float(d.get("axis_value", 1.0))
			return ev
	return null


func event_to_dict(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		return {"type": "key", "physical_keycode": ev.physical_keycode, "keycode": ev.keycode}
	if ev is InputEventMouseButton:
		return {"type": "mouse", "button_index": ev.button_index}
	if ev is InputEventJoypadButton:
		return {"type": "joy_button", "button_index": ev.button_index}
	if ev is InputEventJoypadMotion:
		return {"type": "joy_motion", "axis": ev.axis, "axis_value": ev.axis_value}
	return {}


func _deep_copy(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in d.keys():
		var v = d[k]
		if v is Dictionary:
			out[k] = _deep_copy(v)
		else:
			out[k] = v
	return out
