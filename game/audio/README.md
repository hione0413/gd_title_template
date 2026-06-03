# game/audio/

Drop your audio files here.

## Background music

Supported formats: `.ogg` (recommended for BGM), `.mp3`, `.wav`.

### Wiring

Open `env.cfg` at the project root and set:

```ini
[audio]
title_bgm="res://game/audio/title.ogg"
game_bgm="res://game/audio/level1.ogg"
```

That's it. The title screen loads `title_bgm` automatically, the game scene loads `game_bgm`. Looping is auto-enabled regardless of import settings. Volume is routed through the BGM audio bus (controlled by the BGM slider in the options screen).

If a path is empty (`""`), the screen falls back to:
- **Title**: a built-in procedural chord loop (placeholder music)
- **Game**: silence

### Format notes

- **`.ogg`** — best for long BGM. Compressed, small file size, good quality, native loop support. Recommended.
- **`.mp3`** — works but slightly worse loop seams than ogg. Patent-encumbered (irrelevant for runtime; mentioned for awareness).
- **`.wav`** — uncompressed, large. Use only for short clips (SFX). For BGM the file size hurts.

To convert / edit audio, [Audacity](https://www.audacityteam.org/) (free) handles all three formats and lets you export to ogg with quality settings.

## Sound effects

For SFX, load them in your game scripts and play through an `AudioStreamPlayer` with `bus = "SFX"`. The template doesn't auto-wire SFX (too game-specific) — you control when each sound plays.

Example:
```gdscript
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer  # bus = "SFX"
var click_sfx := preload("res://game/audio/click.wav")

func _on_button_pressed() -> void:
	sfx_player.stream = click_sfx
	sfx_player.play()
```
