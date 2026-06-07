extends Node2D

# Placeholder game entry. Swap the root node type (Node2D <-> Node3D) in
# the editor if your game is 3D; the save/load wiring is dimension-agnostic.

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"
const SAVE_SELECT_SCENE := "res://template/title/scenes/title/save_select.tscn"
const PAUSE_MENU := preload("res://template/title/scenes/pause_menu.tscn")
const SaveSelectScript := preload("res://template/title/scenes/title/save_select.gd")
const QUICK_SLOT := 1
const SELF_SCENE := "res://game/scenes/main.tscn"

@onready var hint_label: Label = $CanvasLayer/Hint

var _status: String = ""
var _pause_instance: CanvasLayer = null


func _ready() -> void:
	# Cross-fade to game BGM if env.cfg defines one; otherwise stop title
	# BGM so the game starts silent. To play a different track from code:
	#   MusicManager.fade_to(stream, "game_bgm", 1.5)
	if EnvConfig.game_bgm_path != "":
		MusicManager.fade_to_file(EnvConfig.game_bgm_path, "game_bgm", 1.0)
	else:
		MusicManager.fade_out(0.5)
	# GameState was either reset (New Game) or hydrated via SaveManager's
	# payload_applier (Continue/Load) before this scene loaded.
	_refresh_hint()


func _process(_dt: float) -> void:
	if get_tree().paused:
		return
	GameState.ticks_alive += 1
	if GameState.ticks_alive % 60 == 0:
		_refresh_hint()


func _refresh_hint() -> void:
	var lines: Array[String] = [
		tr("GAME_PAUSE_HINT"),
		tr("GAME_SAVE_HINT"),
		"ticks=%d" % GameState.ticks_alive,
	]
	if _status != "":
		lines.append(_status)
	hint_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F5:
			_quick_save()
		KEY_F9:
			_open_save_menu()


func _toggle_pause() -> void:
	if _pause_instance != null:
		return  # pause menu has its own ESC handler
	_pause_instance = PAUSE_MENU.instantiate()
	_pause_instance.closed.connect(_on_pause_closed)
	add_child(_pause_instance)


func _on_pause_closed() -> void:
	_pause_instance = null


func _quick_save() -> void:
	var err := SaveManager.save_slot(QUICK_SLOT, null, SELF_SCENE)
	_status = "Quick-saved slot %d" % QUICK_SLOT if err == OK else "Save failed: %s" % err
	_refresh_hint()


func _open_save_menu() -> void:
	SaveSelectScript.pending_request = {
		"mode": SaveSelectScript.Mode.SAVE,
		"scene_path": SELF_SCENE,
		"return_scene": SELF_SCENE,
	}
	get_tree().change_scene_to_file(SAVE_SELECT_SCENE)
