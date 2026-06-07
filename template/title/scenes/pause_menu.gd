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

@onready var header: Label = $Center/Panel/Margin/VBox/Header
@onready var menu_box: VBoxContainer = $Center/Panel/Margin/VBox/Menu
@onready var center: CenterContainer = $Center
@onready var options_host: Control = $OptionsHost

var _options_instance: Control = null


func _ready() -> void:
	header.text = tr("PAUSE_HEADING")
	_build_menu()
	get_tree().paused = true


func _build_menu() -> void:
	for child in menu_box.get_children():
		child.queue_free()
	_add_button("PAUSE_RESUME", _on_resume)
	_add_button("PAUSE_SAVE", _on_save)
	_add_button("PAUSE_OPTIONS", _on_options)
	_add_button("PAUSE_TITLE", _on_title)


func _add_button(key: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = tr(key)
	b.custom_minimum_size = Vector2(280, 40)
	b.pressed.connect(callback)
	menu_box.add_child(b)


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
