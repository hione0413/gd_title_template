extends Node

# Game-owned autoload. Holds whatever in-memory state should round-trip
# through save files. SaveManager pulls/pushes via the hooks registered
# below — gameplay code does not need to know about ConfigFile/IO.
#
# To add a saved field:
#   1. Add it as a `var` here.
#   2. Include it in serialize() / read it back in deserialize().
# Everything else (slot UI, file format, scene_path handoff) keeps working.

# Demo state used by the placeholder game scenes. Replace freely.
var ticks_alive: int = 0


func _ready() -> void:
	SaveManager.payload_provider = serialize
	SaveManager.payload_applier = deserialize
	SaveManager.new_game_requested.connect(reset)


func serialize() -> Dictionary:
	return {
		"ticks_alive": ticks_alive,
	}


func deserialize(payload: Dictionary) -> void:
	ticks_alive = int(payload.get("ticks_alive", 0))


# Convenience: reset to a clean state when starting a new game.
func reset() -> void:
	ticks_alive = 0
