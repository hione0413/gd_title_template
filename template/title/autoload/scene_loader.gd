extends Node

# Async scene loader using ResourceLoader.load_threaded_*. Use this for
# heavy scenes (large levels, lots of resources) to avoid a UI freeze
# during `change_scene_to_file`.
#
# Quick usage:
#   SceneLoader.load_scene("res://game/scenes/level_3.tscn")
#
# The loader instantiates a loading screen (env.cfg [scenes] loading or
# the built-in default), polls progress in _process, and swaps to the
# loaded scene when ready. Honors `min_loading_time` so the bar is
# actually visible — without it, fast loads flash for one frame.

signal scene_ready
signal scene_changed

const DEFAULT_LOADING_SCREEN := "res://template/title/scenes/loading_screen.tscn"
const MIN_LOADING_TIME := 0.4  # seconds

var _scene_path: String = ""
var _loading_screen_path: String = DEFAULT_LOADING_SCREEN
var _started_at: float = 0.0
var _polling: bool = false


func _ready() -> void:
	set_process(false)


# Override the loading screen scene. Pass "" to use the built-in default.
func set_loading_screen(path: String) -> void:
	_loading_screen_path = path if path != "" else DEFAULT_LOADING_SCREEN


# Begin loading `path` and switch to the loading screen.
func load_scene(path: String) -> void:
	if _polling:
		push_warning("SceneLoader: already loading %s, ignoring %s" % [_scene_path, path])
		return
	_scene_path = path
	_started_at = Time.get_ticks_msec() / 1000.0
	var err := ResourceLoader.load_threaded_request(path)
	if err != OK:
		push_error("SceneLoader: load_threaded_request failed for %s (%d)" % [path, err])
		return
	get_tree().change_scene_to_file(_loading_screen_path)
	_polling = true
	set_process(true)


# Progress 0..1 of the in-flight load (0 if none).
func get_progress() -> float:
	if _scene_path == "":
		return 0.0
	var arr: Array = []
	ResourceLoader.load_threaded_get_status(_scene_path, arr)
	if arr.is_empty():
		return 0.0
	return float(arr[0])


func get_status() -> int:
	if _scene_path == "":
		return ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	return ResourceLoader.load_threaded_get_status(_scene_path)


func _process(_dt: float) -> void:
	if not _polling:
		return
	var status := get_status()
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var elapsed := Time.get_ticks_msec() / 1000.0 - _started_at
		if elapsed < MIN_LOADING_TIME:
			return
		_finalize()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("SceneLoader: load failed for %s (status=%d)" % [_scene_path, status])
		_polling = false
		set_process(false)


func _finalize() -> void:
	var packed := ResourceLoader.load_threaded_get(_scene_path) as PackedScene
	_polling = false
	set_process(false)
	if packed == null:
		push_error("SceneLoader: load returned null for %s" % _scene_path)
		_scene_path = ""
		return
	emit_signal("scene_ready")
	var err := get_tree().change_scene_to_packed(packed)
	_scene_path = ""
	if err != OK:
		push_error("SceneLoader: change_scene_to_packed failed (%d)" % err)
		return
	emit_signal("scene_changed")
