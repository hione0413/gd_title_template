extends Control

const OPTIONS_SCENE := "res://template/title/scenes/options/options_screen.tscn"
const SAVE_SELECT_SCENE := "res://template/title/scenes/title/save_select.tscn"
const CREDITS_SCENE := "res://template/title/scenes/credits.tscn"
const SaveSelectScript := preload("res://template/title/scenes/title/save_select.gd")
const ProceduralAudioScript := preload("res://template/title/scripts/procedural_audio.gd")

const BGM_FREQS := [196.0, 246.94, 293.66]
const BGM_DURATION := 4.0

@onready var title_label: Label = $Margin/VBox/Title
@onready var version_label: Label = $Version
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer

@onready var btn_continue: Button = $Margin/VBox/Menu/Continue
@onready var btn_new_game: Button = $Margin/VBox/Menu/NewGame
@onready var btn_play: Button = $Margin/VBox/Menu/Play
@onready var btn_load: Button = $Margin/VBox/Menu/Load
@onready var btn_options: Button = $Margin/VBox/Menu/Options
@onready var btn_credits: Button = $Margin/VBox/Menu/Credits
@onready var btn_quit: Button = $Margin/VBox/Menu/Quit

var _click_stream: AudioStreamWAV


func _ready() -> void:
	title_label.text = EnvConfig.game_title
	version_label.text = "v" + EnvConfig.version
	_setup_audio()
	_wire_buttons()
	_refresh_menu_visibility()


func _setup_audio() -> void:
	if not MusicManager.play_file(EnvConfig.title_bgm_path, "title_bgm"):
		var stream := ProceduralAudioScript.make_chord(BGM_FREQS, BGM_DURATION, true)
		MusicManager.play(stream, "title_bgm")
	_click_stream = ProceduralAudioScript.make_click()


func _play_click() -> void:
	sfx_player.stream = _click_stream
	sfx_player.play()


func _wire_buttons() -> void:
	btn_continue.pressed.connect(_wrap(_on_continue))
	btn_new_game.pressed.connect(_wrap(_on_play))
	btn_play.pressed.connect(_wrap(_on_play))
	btn_load.pressed.connect(_wrap(_on_load))
	btn_options.pressed.connect(_wrap(_on_options))
	btn_credits.pressed.connect(_wrap(_on_credits))
	btn_quit.pressed.connect(_wrap(_on_quit))


func _wrap(callback: Callable) -> Callable:
	return func() -> void:
		_play_click()
		callback.call()


# Hide Continue when no save exists. Swap NewGame ↔ Play depending on
# whether the save slot ever had a game in it. Hide Credits when no
# credits file is configured. All buttons stay in the scene tree so
# layout/styling is editable in the Godot 2D editor.
func _refresh_menu_visibility() -> void:
	var has_saves := SaveManager.has_any_save()
	btn_continue.visible = has_saves
	btn_new_game.visible = has_saves
	btn_play.visible = not has_saves
	btn_credits.visible = EnvConfig.credits_path != ""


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
