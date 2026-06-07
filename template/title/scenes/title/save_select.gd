extends Control
class_name SaveSelect

# Mode is set via `static_mode` on the SaveManager (autoload) before
# scene_change, OR via the `mode` member if the scene is instantiated
# directly. Defaults to "load".
enum Mode { LOAD, SAVE }

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"

@export var mode: Mode = Mode.LOAD

# When in SAVE mode the caller may set these so the scene knows what
# payload + scene to record. Set via static fields on SaveManager since
# Godot scene transitions don't pass args.
var _save_payload: Dictionary = {}
var _save_scene_path: String = ""
# Set by caller (title or game) to override the back destination. Empty
# string returns to the title.
var _return_scene: String = ""

@onready var header: Label = $Margin/VBox/Header
@onready var slots_box: VBoxContainer = $Margin/VBox/Slots
@onready var back_btn: Button = $Margin/VBox/Footer/Back


# Static fields on SaveManager would be cleanest but autoloads are
# instances, so we use a module-level dict here as a tiny handoff.
static var pending_request: Dictionary = {}


func _ready() -> void:
	if not pending_request.is_empty():
		mode = pending_request.get("mode", Mode.LOAD)
		_save_payload = pending_request.get("payload", {})
		_save_scene_path = pending_request.get("scene_path", "")
		_return_scene = pending_request.get("return_scene", "")
		pending_request = {}
	header.text = tr("SAVE_TITLE_SAVE") if mode == Mode.SAVE else tr("SAVE_TITLE_LOAD")
	back_btn.text = tr("OPT_BACK")
	back_btn.pressed.connect(_on_back)
	_rebuild()


func _rebuild() -> void:
	for child in slots_box.get_children():
		child.queue_free()
	for slot in range(1, SaveManager.slot_count() + 1):
		slots_box.add_child(_build_slot_row(slot))


func _build_slot_row(slot: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var info := Label.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.text = _slot_label_text(slot)
	row.add_child(info)

	var has := SaveManager.has_save(slot)
	if mode == Mode.LOAD:
		var load_btn := Button.new()
		load_btn.text = tr("SAVE_LOAD_BTN")
		load_btn.custom_minimum_size = Vector2(120, 36)
		load_btn.disabled = not has
		load_btn.pressed.connect(_on_load.bind(slot))
		row.add_child(load_btn)
	else:
		var save_btn := Button.new()
		save_btn.text = tr("SAVE_SAVE_BTN")
		save_btn.custom_minimum_size = Vector2(120, 36)
		save_btn.pressed.connect(_on_save.bind(slot))
		row.add_child(save_btn)

	var del_btn := Button.new()
	del_btn.text = tr("SAVE_DELETE_BTN")
	del_btn.custom_minimum_size = Vector2(100, 36)
	del_btn.disabled = not has
	del_btn.pressed.connect(_on_delete.bind(slot))
	row.add_child(del_btn)

	return row


func _slot_label_text(slot: int) -> String:
	var label := tr("SAVE_SLOT_LABEL") % slot
	if not SaveManager.has_save(slot):
		return "%s — %s" % [label, tr("SAVE_EMPTY")]
	var meta := SaveManager.get_slot_meta(slot)
	var when := String(meta.get("saved_at_iso", ""))
	var ver := String(meta.get("game_version", ""))
	return "%s — %s  (v%s)" % [label, when, ver]


func _on_load(slot: int) -> void:
	if not SaveManager.has_save(slot):
		return
	if not SaveManager.continue_from_slot(slot):
		push_warning("Failed to continue from slot %d" % slot)


func _on_save(slot: int) -> void:
	SaveManager.save_slot(slot, _save_payload, _save_scene_path)
	_rebuild()


func _on_delete(slot: int) -> void:
	SaveManager.delete_slot(slot)
	_rebuild()


func _on_back() -> void:
	var dest := _return_scene if _return_scene != "" else TITLE_SCENE
	get_tree().change_scene_to_file(dest)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
