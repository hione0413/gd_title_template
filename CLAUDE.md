# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Godot 4.6 (GDScript) **template** for a reusable title screen + options + save/load system, intended to be cloned per game. It is not a game itself. The template ships engine-level systems (settings persistence, locale loader, slot-based saves) plus a default title/options UI; consuming games customize behavior through `env.cfg` + hooks, and customize visuals by editing template scenes directly.

## Repo layout

Each reusable template lives under `template/<name>/`, so a consuming game can drop in multiple templates side by side (e.g. `template/title/` + `template/event/`) without path collisions. This template is `template/title/`.

```
/
├── env.cfg                                  # per-game knobs (read by EnvConfig)
├── project.godot                            # autoload list, run/main_scene
├── template/
│   └── title/                               # this template (title screen + options + saves)
│       ├── autoload/
│       │   ├── env_config.gd                # autoload #1
│       │   ├── settings_manager.gd          # autoload #2
│       │   ├── locale_manager.gd            # autoload #3
│       │   ├── save_manager.gd              # autoload #4
│       │   ├── music_manager.gd             # autoload #5
│       │   └── scene_loader.gd              # autoload #6
│       ├── scenes/
│       │   ├── title/
│       │   │   ├── title_screen.tscn
│       │   │   ├── title_screen.gd
│       │   │   ├── save_select.tscn         # slot picker
│       │   │   └── save_select.gd
│       │   ├── options/
│       │   │   ├── options_screen.tscn
│       │   │   └── tabs/                    # display/audio/input/language
│       │   ├── opening.tscn                 # default run/main_scene
│       │   ├── pause_menu.tscn
│       │   ├── credits.tscn
│       │   └── loading_screen.tscn
│       ├── scripts/                         # input_icons, procedural_audio, option_controls/
│       └── translations/title_template.csv  # this template's UI strings only
└── game/                                    # game-owned files (consuming game lives here)
    ├── autoload/game_state.gd               # autoload #7 — save/load hook target
    ├── scenes/
    │   ├── main.tscn                        # placeholder game entry (Node2D root; swap to Node3D for 3D)
    │   └── ...                              # game's own scenes go here
    └── translations/game.csv                # game-owned strings
```

The split is a **convention, not enforced**. A consuming game treats `template/title/` as "modify when you must, prefer config and hooks first" and `game/` as "anything goes." This makes it possible to diff against future template versions even when the title screen has been heavily restyled. The per-template subfolder (`template/title/`, `template/event/`, ...) avoids collisions when a game adopts more than one of these templates.

## Commands

This project has no test framework, no package manager, and no build script. All commands assume the Steam-installed Godot 4.6 binary:

```
"C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
```

- **Run the project (CLI, separate OS window):**
  ```
  & "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" --path "C:\workspace_game\make\title_scene"
  ```
  Prefer CLI runs over editor F5 when verifying `DisplayServer.window_*` behavior — the editor's "Embed Game On Play" silently blocks window resize/mode changes (see *Gotchas* below).

- **Parse-check only (no GUI):**
  ```
  godot.windows.opt.tools.64.exe --headless --path "..." --check-only --quit
  ```

- **Headless smoke run (autoloads boot, then exit):**
  ```
  godot.windows.opt.tools.64.exe --headless --path "..." --quit-after 60
  ```

- **Run a specific scene as main (ad-hoc testing):**
  ```
  godot.windows.opt.tools.64.exe --path "..." "res://path/to/scene.tscn"
  ```

## Customizing the template for a new game

Three tiers of customization, from cheapest to most invasive:

### 1. `env.cfg` — pure config (no script edits)

Most behavior is config-driven. `env.cfg` sections:
- `[meta]` — `game_title`, `version` (shown on title screen)
- `[scenes]` — `main` = the game's entry scene
- `[save]` — `slot_count` (number of save slots in save_select UI)
- `[audio]` — `buses` = list of bus names ensured at startup, exposed as sliders in the audio tab
- `[locale]` — `csvs` = list of CSV paths LocaleManager loads (template + game), `display_names` = locale code → display string, `default` = startup locale
- `[input]` — `actions` = action name → list of default event dicts, `remappable` = subset shown in the input tab

The default values inside each autoload script kick in if `env.cfg` is missing the corresponding key, so games can override only what they care about.

### 2. Hooks on `SaveManager` — for game-specific save/load wiring

`SaveManager` knows nothing about game state. The game's `GameState` autoload registers callbacks at startup:

```gdscript
# game/autoload/game_state.gd
func _ready() -> void:
    SaveManager.payload_provider = serialize       # returns Dictionary
    SaveManager.payload_applier = deserialize      # takes Dictionary
    SaveManager.new_game_requested.connect(reset)  # called on Play / New Game

func serialize() -> Dictionary:
    return {"hp": player.hp, "level": current_level, "inventory": inv.serialize()}

func deserialize(payload: Dictionary) -> void:
    player.hp = int(payload.get("hp", 100))
    # ...

func reset() -> void:
    # clean slate for a new game
    pass
```

With these registered:
- `SaveManager.save_slot(slot, null, scene_path)` pulls payload via `payload_provider` — quick-save hotkeys don't need to know the game's data model.
- `SaveManager.continue_from_slot(slot)` calls `payload_applier(payload)` *before* changing scenes, so the destination scene sees `GameState` already hydrated in its `_ready()`. No `pending_load` dance needed.
- `SaveManager.start_new_game()` (called by the title's Play button) emits `new_game_requested`; `GameState` resets.

If the game doesn't register `payload_applier`, `continue_from_slot` falls back to setting `pending_load = {meta, payload}` for the destination scene to consume manually.

### 3. Direct edits to `template/title/` — for visual customization

Title screen artwork, fonts, menu layout, button styling, options screen styling — these can't be expressed in config, so the game edits `template/title/scenes/title/title_screen.tscn` (and friends) directly. Keep edits surgical so diffing against a new template version remains tractable.

## Architecture

### Seven autoloads, ordered

Declared in `project.godot` in this order — order matters because later autoloads read from earlier ones:

1. **`EnvConfig`** (`template/title/autoload/env_config.gd`) — reads `res://env.cfg`. Exposes `main_scene_path`, `game_title`, `version`, `save_slot_count`, `audio_buses`, `locale_csvs`, `locale_display_names`, `locale_default`, `input_actions`, `input_remappable`. All other autoloads read from here instead of hard-coding defaults.

2. **`SettingsManager`** (`template/title/autoload/settings_manager.gd`) — central store + apply/save pipeline for runtime-mutable settings (`display`, `audio`, `input`, `locale`). On `_ready()` it: populates per-bus audio defaults from `EnvConfig.audio_buses`, ensures audio buses exist, ensures input actions (from `EnvConfig.input_actions`, converting key-name strings via `OS.find_keycode_from_string`), seeds `data` from `_defaults`, merges `user://settings.cfg` over it, then calls `apply_all()`.

3. **`LocaleManager`** (`template/title/autoload/locale_manager.gd`) — loads every CSV listed in `EnvConfig.locale_csvs` and merges rows by locale. Game-owned strings go in `game/translations/game.csv` so `title_template.csv` stays updatable. Exposes `available_locales`. `get_display_name(locale)` reads from `EnvConfig.locale_display_names`.

4. **`SaveManager`** (`template/title/autoload/save_manager.gd`) — slot-based game-state save/load. Slots live at `user://saves/slot_N.save` as `ConfigFile`. Template owns the *container* (slot count via `slot_count()`, file format, metadata); the game owns the *payload* (via `payload_provider` / `payload_applier`).

5. **`MusicManager`** (`template/title/autoload/music_manager.gd`) — persistent BGM player on the `BGM` audio bus. Survives scene changes (title BGM must continue when the user opens Options). Two internal `AudioStreamPlayer` nodes power cross-fades. API: `play(stream, key, volume_db)`, `play_file(path, key, volume_db)`, `fade_to(stream, key, duration, volume_db)`, `fade_to_file(path, key, duration, volume_db)`, `fade_out(duration)`, `stop()`. The `key` argument is a de-dupe identifier; same-key calls are no-ops so re-entering a scene doesn't restart the music.

6. **`SceneLoader`** (`template/title/autoload/scene_loader.gd`) — async scene swap using `ResourceLoader.load_threaded_*`. Use `SceneLoader.load_scene(path)` for heavy scenes; it switches to a loading screen (`template/title/scenes/loading_screen.tscn`) and changes to the loaded scene when ready. Honors a minimum loading time so the bar is actually visible. For lightweight scenes the existing `get_tree().change_scene_to_file(...)` is still fine.

7. **`GameState`** (`game/autoload/game_state.gd`) — game-owned. Holds in-memory state that should round-trip through save files. Registers itself with `SaveManager` in `_ready()`. Each game replaces / extends this with their own state.

### The settings flow (load → apply → save)

Anything touching user-mutable settings must go through `SettingsManager`. Do not poke `DisplayServer`, `AudioServer`, `InputMap`, or `TranslationServer` directly from game code.

```
TabUI (read)  →  SettingsManager.get_value(category, key)
TabUI (write) →  SettingsManager.set_value(category, key, value)
              →  SettingsManager.apply_<category>()       # immediate, per-control
              →  SettingsManager.save_to_disk()           # user://settings.cfg via ConfigFile
```

**Live-apply, no Apply button.** Every control writes back and persists on change. Persistence sites:
- **Audio sliders**: live `set_bus_db` on `value_changed`, `save_to_disk` on `drag_ended`.
- **Input rebind**: `set_value` + `save_to_disk` immediately after a successful rebind.
- **Language dropdown**: `set_value` + `apply_locale` + `save_to_disk` via `SettingsManager.change_locale()`. Emits `settings_changed("locale")`; options screen listens and rebuilds tabs so `tr()` strings refresh in place.
- **Display dropdowns**:
  - `vsync` / `max_fps` apply live and save immediately (safe — can't lock the user out).
  - `window_mode` / `resolution` apply live but show a 10-second `ConfirmationDialog` (`OPT_CONFIRM_*` keys). On Keep → save. On Revert / timeout / close → restore the previously-confirmed snapshot. Dropdowns disabled while dialog open.

### The save/load flow

```
Title → Play         → SaveManager.start_new_game()        → emits new_game_requested → GameState.reset()
                     → change_scene_to_file(main_scene_path)
Title → Continue     → SaveManager.continue_from_slot(N)   → payload_applier(payload) → GameState hydrated
                                                           → change_scene_to_file(saved scene_path)
Title → Load         → save_select scene (mode=LOAD)       → user picks slot → continue_from_slot
Game scene → F5      → SaveManager.save_slot(slot, null)   → payload_provider() → GameState.serialize()
Game scene → F9      → save_select scene (mode=SAVE)
```

- **`payload_provider`** / **`payload_applier`** are the preferred hooks. Game's `GameState._ready` registers them with SaveManager.
- **`pending_load`** is the fallback handoff when no `payload_applier` is registered. The consuming scene reads it in `_ready` and **must clear it** to avoid stale-state re-application on next scene change.
- **Metadata** (`game_version`, `scene_path`, `saved_at_unix`) is auto-attached by `save_slot`. `scene_path` falls back to `EnvConfig.main_scene_path` if not provided.
- **`SaveSelect`** (`template/title/scenes/title/save_select.tscn`) is the reusable slot picker, used by both Load (from title) and the F9 save menu (from game scenes). Set `SaveSelect.pending_request = {"mode": ..., "scene_path": ..., "return_scene": ...}` before the scene change; the scene reads and clears it in `_ready`. Payload comes from `payload_provider` at save time, so the request dict no longer carries it.

### The options screen tab pattern

`template/title/scenes/options/options_screen.tscn` has a `TabContainer` with `tabs_visible = false`. A custom `HBoxContainer` of fixed-width toggle buttons (160×40, `ButtonGroup`-bound) sits above it; pressing one switches `tabs.current_tab`. This keeps tab widths stable across translations and matches typical game-UI conventions better than auto-sized tab headers.

Each tab is its own scene under `template/title/scenes/options/tabs/` whose script:
- Builds its UI programmatically in `_ready()` (no per-tab `.tscn` layout — minimal scenes).
- Reads current values from `SettingsManager.get_value(...)` to populate controls.
- Iterates relevant `EnvConfig` lists (`audio_buses`, `input_remappable`) instead of hard-coded constants.
- Writes back live via `set_value` + `apply_<category>` + `save_to_disk`.

A row layout helper centers the GridContainer inside an `HBoxContainer` (full-rect, `alignment = CENTER`) with right-aligned labels meeting left-aligned controls in the middle.

### Pause menu

`template/title/scenes/pause_menu.tscn` is a `CanvasLayer` with `process_mode = PROCESS_MODE_WHEN_PAUSED` so its buttons work while `get_tree().paused = true`. Game scenes instantiate it as a child on ESC; on resume it `queue_free`s itself and unpauses. The pause menu's Options button instantiates `options_screen` inline (calling `options.set_back_callback(...)`) so opening options from pause doesn't change scenes — the game stays loaded and paused.

### Opening / splash

`template/title/scenes/opening.tscn` is the default `run/main_scene`. Fades the game title in/hold/out (~2.2s) then transitions to the title screen. Any input skips immediately. To remove the splash, point `run/main_scene` in `project.godot` straight at `title_screen.tscn`. To use a custom splash, set `[scenes] opening` in `env.cfg` — the default opening detects the override and bounces to it.

### Credits screen

`template/title/scenes/credits.tscn` renders `EnvConfig.credits_path` (default: `res://game/credits.txt`) into a `RichTextLabel` with BBCode enabled. The script also accepts a tiny Markdown subset (`# heading`, `## subheading`, `- bullet`) and rewrites it to BBCode. Empty/missing path → the credits button is hidden from the title menu.

### Input icons + gamepad

`template/title/scripts/input_icons.gd` (`class_name InputIcons`) provides text-based glyphs for `InputEventKey` / mouse / `InputEventJoypadButton` / `InputEventJoypadMotion`. Used by `input_tab` so rebind buttons show `[E]`, `(A)`, `L Stick ←` instead of raw codes. Joypad motion rebinds quantize `axis_value` to ±1 so the saved event is direction-only. `SettingsManager.event_to_dict` / `_event_from_dict` serialize all four event types.

### Reusable option-row components

`template/title/scripts/option_controls/` ships small base classes (`option_row.gd`, `slider_row.gd`, `dropdown_row.gd`, `toggle_row.gd`) for tabs that want consistent right-aligned-label + control rows wired straight to `SettingsManager`. The existing four tabs build their UI directly — these classes are available for new tabs without forcing a refactor.

## Gotchas

- **"Embedded window can't be resized" / "Embedded window only supports Windowed mode" logs**: Godot 4.6's editor-level "Embed Game On Play" blocking `DisplayServer.window_*` calls. It is **not** a code bug, and it is **unrelated to the project setting `display/window/subwindows/embed_subwindows`**. Fix is editor-side: `Editor Settings → Game Embed Mode → Disabled`, then **restart the editor**. Or run via CLI to bypass.

- **Locale changes do not retroactively update already-built Labels.** Strings set via `tr(key)` in `_ready()` are captured at build time. The options screen reacts to `SettingsManager.settings_changed("locale")` by deferring a full tab rebuild (`call_deferred`) to avoid freeing the language_tab node while its `item_selected` callback is still on the call stack.

- **Translation CSVs are loaded at runtime**, not via Godot's CSV import pipeline. Files are plain text; edits take effect on next launch. No `.translation` artifact to regenerate. `LocaleManager` merges every CSV listed in `EnvConfig.locale_csvs`.

- **Audio bus routing**: `SettingsManager._ensure_audio_buses` creates whatever `EnvConfig.audio_buses` lists, sending each non-Master bus to `Master`. Game `AudioStreamPlayer` nodes must route to one of these bus names — otherwise the per-bus volume sliders have no audible effect.

- **`pending_load` must be cleared after reading.** If `payload_applier` is registered, `continue_from_slot` already clears it. If you're reading `pending_load` manually in a scene's `_ready`, set `SaveManager.pending_load = {}` after consuming.
