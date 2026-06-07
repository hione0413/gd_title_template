extends Control

const OPTIONS_SCENE := "res://template/title/scenes/options/options_screen.tscn"
const SAVE_SELECT_SCENE := "res://template/title/scenes/title/save_select.tscn"
const CREDITS_SCENE := "res://template/title/scenes/credits.tscn"
const SaveSelectScript := preload("res://template/title/scenes/title/save_select.gd")
const ProceduralAudioScript := preload("res://template/title/scripts/procedural_audio.gd")

# Placeholder BGM: three-voice chord loop generated at startup. Replace
# the assignment in _setup_audio() with a real loaded stream when the
# game ships its own music.
const BGM_FREQS := [196.0, 246.94, 293.66]  # G3 / B3 / D4 — G major triad
const BGM_DURATION := 4.0

@onready var title_label: Label = $Margin/VBox/Title
@onready var version_label: Label = $Version
@onready var menu_box: VBoxContainer = $Margin/VBox/Menu
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer

var _click_stream: AudioStreamWAV


func _ready() -> void:
	title_label.text = EnvConfig.game_title
	version_label.text = "v" + EnvConfig.version
	_setup_audio()
	_build_menu()


# BGM is routed through MusicManager (autoload) so it survives scene
# changes — options screen doesn't stop the music. SFX click stays scene-
# local because it's only triggered by title buttons.
#
# Music source priority:
#   1. env.cfg [audio] title_bgm (set this to use your own music file)
#   2. Procedural placeholder chord loop (built-in fallback)
func _setup_audio() -> void:
	if not MusicManager.play_file(EnvConfig.title_bgm_path, "title_bgm"):
		var stream := ProceduralAudioScript.make_chord(BGM_FREQS, BGM_DURATION, true)
		MusicManager.play(stream, "title_bgm")
	_click_stream = ProceduralAudioScript.make_click()


func _play_click() -> void:
	sfx_player.stream = _click_stream
	sfx_player.play()


func _build_menu() -> void:
	for child in menu_box.get_children():
		child.queue_free()

	var has_saves := SaveManager.has_any_save()
	if has_saves:
		_add_button("TITLE_CONTINUE", _on_continue)

	var play_key := "TITLE_NEW_GAME" if has_saves else "TITLE_PLAY"
	_add_button(play_key, _on_play)
	_add_button("TITLE_LOAD", _on_load)
	_add_button("TITLE_OPTIONS", _on_options)
	if EnvConfig.credits_path != "":
		_add_button("TITLE_CREDITS", _on_credits)
	_add_button("TITLE_QUIT", _on_quit)


func _add_button(key: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = tr(key)
	b.custom_minimum_size = Vector2(280, 48)
	b.pressed.connect(func() -> void:
		_play_click()
		callback.call()
	)
	menu_box.add_child(b)


func _on_play() -> void:
	SaveManager.start_new_game()
	get_tree().change_scene_to_file(EnvConfig.main_scene_path)


func _on_continue() -> void:
	var slot := SaveManager.latest_slot()
	if slot < 1:
		return
	SaveManager.continue_from_slot(slot)


func _on_load() -> void:
	SaveSelectScript.pending_request = {
		"mode": SaveSelectScript.Mode.LOAD,
		"return_scene": "res://template/title/scenes/title/title_screen.tscn",
	}
	get_tree().change_scene_to_file(SAVE_SELECT_SCENE)


func _on_options() -> void:
	get_tree().change_scene_to_file(OPTIONS_SCENE)


func _on_credits() -> void:
	get_tree().change_scene_to_file(CREDITS_SCENE)


func _on_quit() -> void:
	get_tree().quit()
