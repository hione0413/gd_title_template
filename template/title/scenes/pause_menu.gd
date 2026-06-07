extends CanvasLayer

# Instantiated by the game scene when ESC is pressed. Pauses the tree,
# shows a modal overlay (Resume / Save / Options / Title). The options
# screen opens *inside* this overlay, so the game stays in memory and
# pause state is preserved.

const OPTIONS_SCENE := preload("res://template/title/scenes/options/options_screen.tscn")
const SAVE_SELECT_SCENE := "res://template/title/scenes/title/save_select.tscn"
const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"
const SaveSelectScript := preload("res://template/title/scenes/title/save_select.gd")

signal closed

@onready var center: CenterContainer = $Center
@onready var options_host: Control = $OptionsHost
@onready var btn_resume: Button = $Center/Panel/Margin/VBox/Menu/Resume
@onready var btn_save: Button = $Center/Panel/Margin/VBox/Menu/Save
@onready var btn_options: Button = $Center/Panel/Margin/VBox/Menu/Options
@onready var btn_title: Button = $Center/Panel/Margin/VBox/Menu/Title

var _options_instance: Control = null


func _ready() -> void:
	btn_resume.pressed.connect(_on_resume)
	btn_save.pressed.connect(_on_save)
	btn_options.pressed.connect(_on_options)
	btn_title.pressed.connect(_on_title)
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _options_instance != null:
		_close_options()
	else:
		_on_resume()
	get_viewport().set_input_as_handled()


func _on_resume() -> void:
	closed.emit()
	get_tree().paused = false
	queue_free()


func _on_save() -> void:
	# Use save_select in SAVE mode. Resume tree before changing scenes so
	# the destination isn't stuck paused.
	get_tree().paused = false
	SaveSelectScript.pending_request = {
		"mode": SaveSelectScript.Mode.SAVE,
		"scene_path": get_tree().current_scene.scene_file_path,
		"return_scene": get_tree().current_scene.scene_file_path,
	}
	get_tree().change_scene_to_file(SAVE_SELECT_SCENE)


func _on_options() -> void:
	if _options_instance != null:
		return
	_options_instance = OPTIONS_SCENE.instantiate()
	# Make the options screen close instead of changing scenes when Back
	# is pressed (we want to return to the pause menu, not the title).
	if _options_instance.has_method("set_back_callback"):
		_options_instance.set_back_callback(_close_options)
	options_host.add_child(_options_instance)
	options_host.visible = true
	center.visible = false


func _close_options() -> void:
	if _options_instance == null:
		return
	_options_instance.queue_free()
	_options_instance = null
	options_host.visible = false
	center.visible = true


func _on_title() -> void:
	get_tree().paused = false
	MusicManager.stop()
	get_tree().change_scene_to_file(TITLE_SCENE)
