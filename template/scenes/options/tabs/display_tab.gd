extends Control

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

const WINDOW_MODES := [
	{"key": "OPT_WINDOW_WINDOWED", "value": DisplayServer.WINDOW_MODE_WINDOWED},
	{"key": "OPT_WINDOW_FULLSCREEN", "value": DisplayServer.WINDOW_MODE_FULLSCREEN},
	{"key": "OPT_WINDOW_BORDERLESS", "value": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN},
]

const VSYNC_MODES := [
	{"key": "OPT_VSYNC_DISABLED", "value": DisplayServer.VSYNC_DISABLED},
	{"key": "OPT_VSYNC_ENABLED", "value": DisplayServer.VSYNC_ENABLED},
	{"key": "OPT_VSYNC_ADAPTIVE", "value": DisplayServer.VSYNC_ADAPTIVE},
]

const FPS_OPTIONS := [0, 30, 60, 120, 144, 240]

const REVERT_SECONDS := 10

var window_mode_btn: OptionButton
var resolution_btn: OptionButton
var vsync_btn: OptionButton
var fps_btn: OptionButton

# Last *confirmed* display state. Used to revert if confirm dialog
# times out or user clicks 되돌리기.
var _confirmed_window_mode: int
var _confirmed_resolution: Vector2i

var _confirm_dialog: ConfirmationDialog
var _confirm_timer: Timer
var _seconds_left: int = 0


func _ready() -> void:
	var grid := _make_centered_grid(2)
	window_mode_btn = _add_row(grid, "OPT_WINDOW_MODE", _build_window_mode_options())
	resolution_btn = _add_row(grid, "OPT_RESOLUTION", _build_resolution_options())
	vsync_btn = _add_row(grid, "OPT_VSYNC", _build_vsync_options())
	fps_btn = _add_row(grid, "OPT_MAX_FPS", _build_fps_options())

	_load_current()
	_snapshot_confirmed()

	window_mode_btn.item_selected.connect(_on_window_mode_selected)
	resolution_btn.item_selected.connect(_on_resolution_selected)
	vsync_btn.item_selected.connect(_on_vsync_selected)
	fps_btn.item_selected.connect(_on_fps_selected)

	_build_confirm_dialog()


func _make_centered_grid(cols: int) -> GridContainer:
	var outer := HBoxContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_top = 16
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	outer.add_child(grid)
	return grid


func _add_row(parent: GridContainer, label_key: String, items: Array) -> OptionButton:
	var label := Label.new()
	label.text = tr(label_key)
	label.custom_minimum_size = Vector2(220, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(label)
	var btn := OptionButton.new()
	btn.custom_minimum_size = Vector2(280, 32)
	for i in range(items.size()):
		btn.add_item(items[i])
	parent.add_child(btn)
	return btn


func _build_window_mode_options() -> Array[String]:
	var out: Array[String] = []
	for m in WINDOW_MODES:
		out.append(tr(m.key))
	return out


func _build_resolution_options() -> Array[String]:
	var out: Array[String] = []
	for r in RESOLUTIONS:
		out.append("%d x %d" % [r.x, r.y])
	return out


func _build_vsync_options() -> Array[String]:
	var out: Array[String] = []
	for v in VSYNC_MODES:
		out.append(tr(v.key))
	return out


func _build_fps_options() -> Array[String]:
	var out: Array[String] = []
	for f in FPS_OPTIONS:
		out.append(tr("OPT_FPS_UNLIMITED") if f == 0 else str(f))
	return out


func _load_current() -> void:
	var cur_mode: int = int(SettingsManager.get_value("display", "window_mode", DisplayServer.WINDOW_MODE_WINDOWED))
	for i in range(WINDOW_MODES.size()):
		if WINDOW_MODES[i].value == cur_mode:
			window_mode_btn.select(i)
			break

	var cur_res: Vector2i = SettingsManager.get_value("display", "resolution", Vector2i(1280, 720))
	var res_idx := RESOLUTIONS.find(cur_res)
	resolution_btn.select(max(0, res_idx))

	var cur_vsync: int = int(SettingsManager.get_value("display", "vsync", DisplayServer.VSYNC_ENABLED))
	for i in range(VSYNC_MODES.size()):
		if VSYNC_MODES[i].value == cur_vsync:
			vsync_btn.select(i)
			break

	var cur_fps: int = int(SettingsManager.get_value("display", "max_fps", 0))
	var fps_idx := FPS_OPTIONS.find(cur_fps)
	fps_btn.select(max(0, fps_idx))


# --- live apply handlers -------------------------------------------------

func _on_vsync_selected(idx: int) -> void:
	SettingsManager.set_value("display", "vsync", VSYNC_MODES[idx].value)
	SettingsManager.apply_display()
	SettingsManager.save_to_disk()


func _on_fps_selected(idx: int) -> void:
	SettingsManager.set_value("display", "max_fps", FPS_OPTIONS[idx])
	SettingsManager.apply_display()
	SettingsManager.save_to_disk()


func _on_window_mode_selected(idx: int) -> void:
	SettingsManager.set_value("display", "window_mode", WINDOW_MODES[idx].value)
	SettingsManager.apply_display()
	_open_confirm_dialog()


func _on_resolution_selected(idx: int) -> void:
	SettingsManager.set_value("display", "resolution", RESOLUTIONS[idx])
	SettingsManager.apply_display()
	_open_confirm_dialog()


# --- confirm dialog ------------------------------------------------------

func _build_confirm_dialog() -> void:
	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.dialog_hide_on_ok = false
	_confirm_dialog.exclusive = true
	_confirm_dialog.confirmed.connect(_on_confirm_keep)
	_confirm_dialog.canceled.connect(_on_confirm_revert)
	_confirm_dialog.close_requested.connect(_on_confirm_revert)
	add_child(_confirm_dialog)

	_confirm_timer = Timer.new()
	_confirm_timer.wait_time = 1.0
	_confirm_timer.one_shot = false
	_confirm_timer.timeout.connect(_on_confirm_tick)
	add_child(_confirm_timer)


func _open_confirm_dialog() -> void:
	_set_dropdowns_disabled(true)
	_seconds_left = REVERT_SECONDS
	_refresh_dialog_text()
	_confirm_dialog.title = tr("OPT_CONFIRM_TITLE")
	_confirm_dialog.ok_button_text = tr("OPT_CONFIRM_KEEP")
	_confirm_dialog.cancel_button_text = tr("OPT_CONFIRM_REVERT")
	_confirm_dialog.popup_centered()
	_confirm_timer.start()


func _on_confirm_tick() -> void:
	_seconds_left -= 1
	if _seconds_left <= 0:
		_on_confirm_revert()
		return
	_refresh_dialog_text()


func _refresh_dialog_text() -> void:
	_confirm_dialog.dialog_text = tr("OPT_CONFIRM_TEXT") % _seconds_left


func _on_confirm_keep() -> void:
	_confirm_timer.stop()
	_confirm_dialog.hide()
	_set_dropdowns_disabled(false)
	_snapshot_confirmed()
	SettingsManager.save_to_disk()


func _on_confirm_revert() -> void:
	_confirm_timer.stop()
	_confirm_dialog.hide()
	SettingsManager.set_value("display", "window_mode", _confirmed_window_mode)
	SettingsManager.set_value("display", "resolution", _confirmed_resolution)
	SettingsManager.apply_display()
	_sync_dropdowns_to_settings()
	_set_dropdowns_disabled(false)


func _snapshot_confirmed() -> void:
	_confirmed_window_mode = int(SettingsManager.get_value("display", "window_mode", DisplayServer.WINDOW_MODE_WINDOWED))
	_confirmed_resolution = SettingsManager.get_value("display", "resolution", Vector2i(1280, 720))


func _sync_dropdowns_to_settings() -> void:
	for i in range(WINDOW_MODES.size()):
		if WINDOW_MODES[i].value == _confirmed_window_mode:
			window_mode_btn.select(i)
			break
	var res_idx := RESOLUTIONS.find(_confirmed_resolution)
	resolution_btn.select(max(0, res_idx))


func _set_dropdowns_disabled(disabled: bool) -> void:
	window_mode_btn.disabled = disabled
	resolution_btn.disabled = disabled
	vsync_btn.disabled = disabled
	fps_btn.disabled = disabled


func commit() -> void:
	# Legacy no-op: live-apply handles persistence now.
	pass
