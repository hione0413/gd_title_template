extends Control

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"

const DISPLAY_TAB := preload("res://template/title/scenes/options/tabs/display_tab.tscn")
const AUDIO_TAB := preload("res://template/title/scenes/options/tabs/audio_tab.tscn")
const INPUT_TAB := preload("res://template/title/scenes/options/tabs/input_tab.tscn")
const LANGUAGE_TAB := preload("res://template/title/scenes/options/tabs/language_tab.tscn")

# Fixed-pixel tab buttons rendered above the (header-hidden) TabContainer.
# Width must comfortably hold the longest translation of any TAB_KEYS entry
# in every supported locale at the configured font size.
const TAB_BUTTON_SIZE := Vector2(160, 40)
const TAB_KEYS := ["OPT_TAB_DISPLAY", "OPT_TAB_AUDIO", "OPT_TAB_INPUT", "OPT_TAB_LANGUAGE"]

@onready var title_label: Label = $Margin/VBox/Header
@onready var tab_bar: HBoxContainer = $Margin/VBox/TabBar
@onready var tabs: TabContainer = $Margin/VBox/Tabs
@onready var reset_btn: Button = $Margin/VBox/Buttons/Reset
@onready var back_btn: Button = $Margin/VBox/Buttons/Back

var _tab_buttons: Array[Button] = []
var _tab_group: ButtonGroup
var _pending_rebuild_index: int = -1

# When set (by pause menu, etc.), Back invokes this instead of changing
# scenes to the title. Lets options open as a modal layer above gameplay.
var _back_callback: Callable = Callable()


func set_back_callback(cb: Callable) -> void:
	_back_callback = cb


func _ready() -> void:
	_retranslate()
	_build_tabs(0)
	reset_btn.pressed.connect(_on_reset)
	back_btn.pressed.connect(_on_back)
	SettingsManager.settings_changed.connect(_on_settings_changed)


func _retranslate() -> void:
	title_label.text = tr("OPT_TITLE")
	reset_btn.text = tr("OPT_RESET")
	back_btn.text = tr("OPT_BACK")


func _build_tabs(keep_index: int) -> void:
	# Use remove_child + queue_free so old tabs leave the TabContainer's
	# child count immediately; otherwise current_tab indexing collides
	# with deferred-freed nodes still in the tree.
	for child in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	for child in tab_bar.get_children():
		tab_bar.remove_child(child)
		child.queue_free()
	_tab_buttons.clear()

	tabs.add_child(DISPLAY_TAB.instantiate())
	tabs.add_child(AUDIO_TAB.instantiate())
	tabs.add_child(INPUT_TAB.instantiate())
	tabs.add_child(LANGUAGE_TAB.instantiate())

	_tab_group = ButtonGroup.new()
	for i in range(TAB_KEYS.size()):
		var btn := _make_tab_button(i, TAB_KEYS[i])
		tab_bar.add_child(btn)
		_tab_buttons.append(btn)

	var idx: int = clampi(keep_index, 0, tabs.get_tab_count() - 1)
	tabs.current_tab = idx
	_tab_buttons[idx].button_pressed = true


func _make_tab_button(index: int, name_key: String) -> Button:
	var b := Button.new()
	b.text = tr(name_key)
	b.custom_minimum_size = TAB_BUTTON_SIZE
	b.toggle_mode = true
	b.button_group = _tab_group
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_tab_button_pressed.bind(index))
	return b


func _on_tab_button_pressed(index: int) -> void:
	tabs.current_tab = index


func _on_settings_changed(category: String) -> void:
	if category != "locale":
		return
	# Defer the rebuild: we're inside the signal callback that was
	# emitted by language_tab.item_selected. Freeing the language_tab
	# synchronously would tear down the node still on the call stack.
	if _pending_rebuild_index == -1:
		_pending_rebuild_index = tabs.current_tab
		call_deferred("_do_locale_refresh")


func _do_locale_refresh() -> void:
	var idx := _pending_rebuild_index
	_pending_rebuild_index = -1
	_retranslate()
	_build_tabs(idx)


func _on_reset() -> void:
	SettingsManager.reset_to_defaults()
	_retranslate()
	_build_tabs(tabs.current_tab)


func _on_back() -> void:
	if _back_callback.is_valid():
		_back_callback.call()
		return
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
