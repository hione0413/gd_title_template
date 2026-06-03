extends Control

@onready var label: Label = $Center/VBox/Label
@onready var bar: ProgressBar = $Center/VBox/ProgressBar


func _ready() -> void:
	label.text = tr("LOADING")


func _process(_dt: float) -> void:
	bar.value = SceneLoader.get_progress()
