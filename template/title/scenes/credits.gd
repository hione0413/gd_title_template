extends Control

# Loads `EnvConfig.credits_path` (default: res://game/credits.txt) into a
# RichTextLabel with BBCode enabled. The file format is plain text with
# optional Godot BBCode tags ([b], [i], [color=...], [center], etc.).
# A lightweight Markdown-ish converter handles `# heading` and
# `## subheading` to bold + larger font so most contributors can write
# credits without learning BBCode.

const TITLE_SCENE := "res://template/title/scenes/title/title_screen.tscn"

@onready var header: Label = $Margin/VBox/Header
@onready var body: RichTextLabel = $Margin/VBox/Scroll/Body
@onready var back_btn: Button = $Margin/VBox/Footer/Back


func _ready() -> void:
	header.text = tr("CREDITS_TITLE")
	back_btn.text = tr("OPT_BACK")
	back_btn.pressed.connect(_on_back)
	body.bbcode_enabled = true
	body.text = _load_body()


func _load_body() -> String:
	var path := EnvConfig.credits_path
	if path == "" or not FileAccess.file_exists(path):
		return tr("CREDITS_EMPTY")
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return tr("CREDITS_EMPTY")
	return _md_to_bbcode(f.get_as_text())


# Convert a tiny subset of Markdown to Godot BBCode so authors can write
# `# Title` / `## Section` / `- item` without learning BBCode. Lines that
# already contain BBCode tags pass through untouched.
func _md_to_bbcode(text: String) -> String:
	var out: PackedStringArray = []
	for raw in text.split("\n"):
		var line: String = raw
		if line.begins_with("## "):
			line = "[b]%s[/b]" % line.substr(3)
		elif line.begins_with("# "):
			line = "[font_size=28][b]%s[/b][/font_size]" % line.substr(2)
		elif line.begins_with("- "):
			line = "  • %s" % line.substr(2)
		out.append(line)
	return "\n".join(out)


func _on_back() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()
