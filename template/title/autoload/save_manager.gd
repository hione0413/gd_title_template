extends Node

signal save_completed(slot: int)
signal load_completed(slot: int)
signal slot_deleted(slot: int)
# Emitted when the title's New Game / Play button is pressed. The game's
# GameState (or any other long-lived state holder) should listen to this
# and clear itself; the template does not know what "reset" means for a
# given game.
signal new_game_requested

const SAVE_DIR := "user://saves"
const SAVE_FORMAT_VERSION := 1

# Game-side hooks. The game's GameState autoload sets these in its _ready
# so save_slot can pull a payload from a single source of truth, and
# continue_from_slot can hand the payload off before the destination
# scene loads. Both are optional; if unset, the legacy explicit
# payload argument + pending_load fallback still work.
var payload_provider: Callable = Callable()
var payload_applier: Callable = Callable()

# Fallback handoff slot for scenes that don't use payload_applier: set by
# continue_from_slot just before change_scene_to_file, read & cleared by
# the destination scene in _ready. Shape: { "meta": {...}, "payload": {...} }.
var pending_load: Dictionary = {}


func _ready() -> void:
	_ensure_dir()


# Signal the game that a fresh play is starting. Clears any stale
# pending_load and emits new_game_requested so GameState can reset.
func start_new_game() -> void:
	pending_load = {}
	emit_signal("new_game_requested")


func slot_count() -> int:
	return EnvConfig.save_slot_count


func slot_path(slot: int) -> String:
	return "%s/slot_%d.save" % [SAVE_DIR, slot]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func has_any_save() -> bool:
	for i in range(1, slot_count() + 1):
		if has_save(i):
			return true
	return false


# Save into a slot. If `payload` is null and a payload_provider is
# registered, the provider is called to gather game state. This lets
# callers (pause menus, quick-save hotkeys) save without knowing the
# game's serialization details.
func save_slot(slot: int, payload = null, scene_path: String = "") -> Error:
	if slot < 1 or slot > slot_count():
		push_error("Invalid save slot: %d" % slot)
		return ERR_INVALID_PARAMETER
	var actual_payload: Dictionary = {}
	if payload is Dictionary:
		actual_payload = payload
	elif payload_provider.is_valid():
		var p = payload_provider.call()
		if p is Dictionary:
			actual_payload = p
		else:
			push_warning("payload_provider returned non-Dictionary; using empty payload")
	_ensure_dir()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "format_version", SAVE_FORMAT_VERSION)
	cfg.set_value("meta", "slot", slot)
	cfg.set_value("meta", "game_title", EnvConfig.game_title)
	cfg.set_value("meta", "game_version", EnvConfig.version)
	cfg.set_value("meta", "scene_path", scene_path if scene_path != "" else EnvConfig.main_scene_path)
	cfg.set_value("meta", "saved_at_unix", Time.get_unix_time_from_system())
	cfg.set_value("meta", "saved_at_iso", Time.get_datetime_string_from_system(false, true))
	cfg.set_value("data", "payload", actual_payload)
	var err := cfg.save(slot_path(slot))
	if err != OK:
		push_error("Save failed slot %d: %s" % [slot, err])
		return err
	emit_signal("save_completed", slot)
	return OK


func load_slot(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var cfg := ConfigFile.new()
	var err := cfg.load(slot_path(slot))
	if err != OK:
		push_error("Load failed slot %d: %s" % [slot, err])
		return {}
	var result := {
		"meta": _meta_from_cfg(cfg, slot),
		"payload": cfg.get_value("data", "payload", {}),
	}
	emit_signal("load_completed", slot)
	return result


func delete_slot(slot: int) -> void:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		emit_signal("slot_deleted", slot)


func get_slot_meta(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(slot_path(slot)) != OK:
		return {}
	return _meta_from_cfg(cfg, slot)


func list_slots() -> Array:
	var out: Array = []
	for i in range(1, slot_count() + 1):
		if has_save(i):
			out.append(get_slot_meta(i))
		else:
			out.append({"slot": i, "empty": true})
	return out


func latest_slot() -> int:
	var best_slot := -1
	var best_t := 0
	for i in range(1, slot_count() + 1):
		if not has_save(i):
			continue
		var m := get_slot_meta(i)
		var t := int(m.get("saved_at_unix", 0))
		if t >= best_t:
			best_t = t
			best_slot = i
	return best_slot


# Hand the saved payload to the game and switch to the saved scene. If a
# payload_applier is registered (preferred — the game's GameState absorbs
# the state before the new scene's _ready runs), it is called directly.
# Otherwise the payload is stashed in pending_load for the destination
# scene to consume manually.
func continue_from_slot(slot: int) -> bool:
	var data := load_slot(slot)
	if data.is_empty():
		return false
	var payload: Dictionary = data.get("payload", {})
	if payload_applier.is_valid():
		payload_applier.call(payload)
		pending_load = {}
	else:
		pending_load = data
	var scene_path := String(data.get("meta", {}).get("scene_path", ""))
	if scene_path == "":
		scene_path = EnvConfig.main_scene_path
	get_tree().change_scene_to_file(scene_path)
	return true


# --- helpers -------------------------------------------------------------

func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _meta_from_cfg(cfg: ConfigFile, slot: int) -> Dictionary:
	return {
		"slot": slot,
		"format_version": cfg.get_value("meta", "format_version", 0),
		"game_title": cfg.get_value("meta", "game_title", ""),
		"game_version": cfg.get_value("meta", "game_version", ""),
		"scene_path": cfg.get_value("meta", "scene_path", ""),
		"saved_at_unix": cfg.get_value("meta", "saved_at_unix", 0),
		"saved_at_iso": cfg.get_value("meta", "saved_at_iso", ""),
	}
