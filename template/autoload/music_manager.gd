extends Node

# Persistent BGM player. Lives outside the scene tree so music keeps
# playing across scene changes (title -> options, etc.). Game-side code
# calls play()/stop() to control what's heard at each screen.
#
# Routed to the "BGM" audio bus so the BGM volume slider in the options
# audio tab affects this automatically.

const TARGET_BUS := "BGM"

var _player: AudioStreamPlayer
var _current_key: String = ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = TARGET_BUS
	add_child(_player)


# Play `stream` on the BGM bus. `key` is an opaque identifier — if it
# matches the currently-playing track, the call is a no-op so re-entering
# a scene doesn't restart the music.
func play(stream: AudioStream, key: String = "", volume_db: float = -10.0) -> void:
	if key != "" and key == _current_key and _player.playing:
		return
	_current_key = key
	_player.stream = stream
	_player.volume_db = volume_db
	_player.play()


# Load a file from disk and play it. Looping is auto-enabled where the
# stream type supports it (Ogg/MP3 expose `loop`; WAV uses `loop_mode`).
# Returns true on success, false if load failed.
func play_file(path: String, key: String = "", volume_db: float = -10.0) -> bool:
	if path == "":
		return false
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("MusicManager: failed to load %s" % path)
		return false
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = wav.data.size() / 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else wav.data.size()
	play(stream, key if key != "" else path, volume_db)
	return true


func stop() -> void:
	_player.stop()
	_player.stream = null
	_current_key = ""


func is_playing() -> bool:
	return _player.playing


func current_key() -> String:
	return _current_key
