extends Control

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"

@onready var tabs: TabContainer = $Margin/VBox/Tabs
@onready var reset_btn: Button = $Margin/VBox/Buttons/Reset
@onready var back_btn: Button = $Margin/VBox/Buttons/Back

@onready var _tab_buttons: Array[Button] = [
	$Margin/VBox/TabBar/Display,
	$Margin/VBox/TabBar/Audio,
	$Margin/VBox/TabBar/Input,
	$Margin/VBox/TabBar/Language,
]

# When set (by pause menu, etc.), Back invokes this instead of changing
# scenes to the title. Lets options open as a modal layer above gameplay.
var _back_callback: Callable = Callable()


func set_back_callback(cb: Callable) -> void:
	_back_callback = cb


func _ready() -> void:
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].pressed.connect(_on_tab_button_pressed.bind(i))
	tabs.current_tab = 0
	reset_btn.pressed.connect(_on_reset)
	back_btn.pressed.connect(_on_back)
	SettingsManager.settings_changed.connect(_on_settings_changed)


func _on_tab_button_pressed(index: int) -> void:
	tabs.current_tab = index


func _on_settings_changed(category: String) -> void:
	if category != "locale":
		return
	# Defer retranslate: we're inside the signal callback emitted by
	# language_tab.item_selected. Calling back into language_tab to
	# rebuild its dropdown synchronously would mutate the OptionButton
	# whose signal is still on the call stack.
	call_deferred("_retranslate_tabs")


func _retranslate_tabs() -> void:
	for tab in tabs.get_children():
		if tab.has_method("retranslate"):
			tab.retranslate()


func _on_reset() -> void:
	SettingsManager.reset_to_defaults()
	for tab in tabs.get_children():
		if tab.has_method("reload"):
			tab.reload()


func _on_back() -> void:
	if _back_callback.is_valid():
		_back_callback.call()
		return
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
