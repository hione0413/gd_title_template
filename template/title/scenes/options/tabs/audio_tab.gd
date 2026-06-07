extends Control

const ProceduralAudioScript := preload("res://template/title/scripts/procedural_audio.gd")

# Per-bus test tone profile. Different waveform shapes per bus type so
# the preview sounds like what the bus typically carries:
#  - Master / Voice: clean sine
#  - BGM: chord (richer, music-like)
#  - SFX: pluck with quick decay (transient, effect-like)
#  - Ambient: low chord pad
const TEST_PROFILES := {
	"Master":  {"kind": "sine",  "freq": 440.0, "duration": 0.5},
	"BGM":     {"kind": "chord", "freqs": [261.63, 329.63, 392.0], "duration": 1.0},
	"SFX":     {"kind": "pluck", "freq": 880.0, "duration": 0.35},
	"Voice":   {"kind": "sine",  "freq": 660.0, "duration": 0.5},
	"Ambient": {"kind": "chord", "freqs": [110.0, 164.81], "duration": 1.5},
}
const DEFAULT_PROFILE := {"kind": "sine", "freq": 440.0, "duration": 0.3}

# Rows are built procedurally because bus count is driven by env.cfg.
# Fixed nodes wouldn't allow N sliders without scene-tree surgery.
var sliders: Dictionary = {}
var _labels: Dictionary = {}
var _value_labels: Dictionary = {}


func _ready() -> void:
	var outer := HBoxContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_top = 16
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	outer.add_child(grid)

	for bus_name in EnvConfig.audio_buses:
		_add_slider_row(grid, String(bus_name))


func _label_for_bus(bus_name: String) -> String:
	var key := "OPT_BUS_%s" % bus_name.to_upper()
	var translated := tr(key)
	return translated if translated != key else "%s Volume" % bus_name


func _add_slider_row(parent: GridContainer, bus_name: String) -> void:
	var label := Label.new()
	label.text = _label_for_bus(bus_name)
	label.custom_minimum_size = Vector2(220, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(label)

	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(320, 28)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	parent.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(50, 0)
	parent.add_child(value_label)

	var db: float = float(SettingsManager.get_value("audio", bus_name, 0.0))
	slider.value = clamp(SettingsManager.db_to_linear(db), 0.0, 1.0)
	value_label.text = "%d%%" % int(round(slider.value * 100.0))

	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = "%d%%" % int(round(v * 100.0))
		var new_db: float = SettingsManager.linear_to_db(v)
		SettingsManager.set_value("audio", bus_name, new_db)
		SettingsManager.set_bus_db(bus_name, new_db)
	)
	# Save + audible preview on release so the user hears the result at
	# the chosen volume without spamming tones during the drag itself.
	slider.drag_ended.connect(func(value_changed: bool) -> void:
		if value_changed:
			SettingsManager.save_to_disk()
			_play_test_tone(bus_name)
	)
	sliders[bus_name] = slider
	_labels[bus_name] = label
	_value_labels[bus_name] = value_label


func _play_test_tone(bus_name: String) -> void:
	var profile: Dictionary = TEST_PROFILES.get(bus_name, DEFAULT_PROFILE)
	var stream: AudioStreamWAV
	match String(profile.get("kind", "sine")):
		"chord":
			stream = ProceduralAudioScript.make_chord(profile["freqs"], float(profile["duration"]))
		"pluck":
			stream = ProceduralAudioScript.make_pluck(float(profile["freq"]), float(profile["duration"]))
		_:
			stream = ProceduralAudioScript.make_sine(float(profile["freq"]), float(profile["duration"]))
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus_name
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func retranslate() -> void:
	for bus_name in _labels:
		var lbl: Label = _labels[bus_name]
		lbl.text = _label_for_bus(String(bus_name))


func reload() -> void:
	for bus_name in sliders:
		var slider: HSlider = sliders[bus_name]
		var db: float = float(SettingsManager.get_value("audio", String(bus_name), 0.0))
		slider.value = clamp(SettingsManager.db_to_linear(db), 0.0, 1.0)
		_value_labels[bus_name].text = "%d%%" % int(round(slider.value * 100.0))


func commit() -> void:
	pass
