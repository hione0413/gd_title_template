extends Node

# Persistent BGM player. Lives outside the scene tree so music keeps
# playing across scene changes (title -> options, etc.). Game-side code
# calls play()/stop() to control what's heard at each screen.
#
# Routed to the "BGM" audio bus so the BGM volume slider in the options
# audio tab affects this automatically.

const TARGET_BUS := "BGM"
const SILENCE_DB := -80.0

# Two players + crossfade. While idle only `_a` is active. fade_to() promotes
# the inactive player as the new "current" so volume changes from the audio
# tab still target whatever is audibly playing.
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _current: AudioStreamPlayer
var _current_key: String = ""
var _target_volume_db: float = -10.0
var _fade_tween: Tween


func _ready() -> void:
	_a = _make_player()
	_b = _make_player()
	_current = _a


func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = TARGET_BUS
	add_child(p)
	return p


# Play `stream` on the BGM bus. `key` is an opaque identifier — if it
# matches the currently-playing track, the call is a no-op so re-entering
# a scene doesn't restart the music.
func play(stream: AudioStream, key: String = "", volume_db: float = -10.0) -> void:
	if key != "" and key == _current_key and _current.playing:
		return
	_kill_fade()
	_current_key = key
	_target_volume_db = volume_db
	_current.stream = stream
	_current.volume_db = volume_db
	_current.play()
	# Silence the other player to avoid stale overlap.
	_other(_current).stop()


# Cross-fade from whatever is currently playing to `stream`. The new track
# starts at SILENCE_DB and ramps to `volume_db` over `duration` seconds;
# the old track ramps down in the same window. Same-key calls are no-ops.
func fade_to(stream: AudioStream, key: String = "", duration: float = 1.5, volume_db: float = -10.0) -> void:
	if key != "" and key == _current_key and _current.playing:
		return
	if duration <= 0.0 or not _current.playing:
		play(stream, key, volume_db)
		return
	_kill_fade()
	var outgoing := _current
	var incoming := _other(_current)
	incoming.stream = stream
	incoming.volume_db = SILENCE_DB
	incoming.play()
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(outgoing, "volume_db", SILENCE_DB, duration)
	_fade_tween.tween_property(incoming, "volume_db", volume_db, duration)
	_fade_tween.chain().tween_callback(outgoing.stop)
	_current = incoming
	_current_key = key
	_target_volume_db = volume_db


# Load a file from disk and play it. Looping is auto-enabled where the
# stream type supports it (Ogg/MP3 expose `loop`; WAV uses `loop_mode`).
# Returns true on success, false if load failed.
func play_file(path: String, key: String = "", volume_db: float = -10.0) -> bool:
	if path == "":
		return false
	var stream := _load_file(path)
	if stream == null:
		return false
	play(stream, key if key != "" else path, volume_db)
	return true


func fade_to_file(path: String, key: String = "", duration: float = 1.5, volume_db: float = -10.0) -> bool:
	if path == "":
		return false
	var stream := _load_file(path)
	if stream == null:
		return false
	fade_to(stream, key if key != "" else path, duration, volume_db)
	return true


func stop() -> void:
	_kill_fade()
	_a.stop()
	_b.stop()
	_a.stream = null
	_b.stream = null
	_current_key = ""


func fade_out(duration: float = 1.5) -> void:
	if not _current.playing or duration <= 0.0:
		stop()
		return
	_kill_fade()
	var outgoing := _current
	_fade_tween = create_tween()
	_fade_tween.tween_property(outgoing, "volume_db", SILENCE_DB, duration)
	_fade_tween.tween_callback(stop)


func is_playing() -> bool:
	return _current.playing


func current_key() -> String:
	return _current_key


# --- helpers -------------------------------------------------------------

func _other(p: AudioStreamPlayer) -> AudioStreamPlayer:
	return _b if p == _a else _a


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _load_file(path: String) -> AudioStream:
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("MusicManager: failed to load %s" % path)
		return null
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = wav.data.size() / 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else wav.data.size()
	return stream
