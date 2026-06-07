extends Control

# Splash screen shown before the title. Fades the game title in and out,
# then transitions to the title screen. Any input skips immediately.
#
# Wire-up: set as `run/main_scene` in project.godot. To disable, point
# `run/main_scene` directly at `title_screen.tscn` (or use env.cfg
# `[scenes] opening` to override).

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"
const FADE_IN := 0.6
const HOLD := 1.0
const FADE_OUT := 0.6

@onready var title_label: Label = $Center/VBox/Title
@onready var subtitle_label: Label = $Center/VBox/Subtitle
@onready var skip_hint: Label = $SkipHint

var _done: bool = false


func _ready() -> void:
	title_label.text = EnvConfig.game_title
	skip_hint.text = tr("OPENING_SKIP_HINT")
	# Honor env.cfg override — if the game specified a different opening
	# scene, jump straight to it instead of running our default sequence.
	if EnvConfig.opening_scene_path != "" and EnvConfig.opening_scene_path != "res://template/title/scenes/opening.tscn":
		get_tree().change_scene_to_file(EnvConfig.opening_scene_path)
		return
	_run_sequence()


func _run_sequence() -> void:
	var tween := create_tween().set_parallel(false)
	tween.tween_property(title_label, "modulate:a", 1.0, FADE_IN)
	tween.parallel().tween_property(subtitle_label, "modulate:a", 1.0, FADE_IN)
	tween.tween_interval(HOLD)
	tween.tween_property(title_label, "modulate:a", 0.0, FADE_OUT)
	tween.parallel().tween_property(subtitle_label, "modulate:a", 0.0, FADE_OUT)
	tween.tween_callback(_finish)


func _finish() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_pressed():
			_finish()
