class_name InputIcons
extends RefCounted

# Lightweight text-based glyph mapper for input events. Returns a short
# label suitable for rendering inside a button (e.g. "[E]", "(A)",
# "L Stick ←"). Uses no texture assets — games that want real icon
# images can replace `glyph_for_event` with their own lookup.
#
# Pad button text matches the Xbox layout because it's the most common
# baseline; per-controller-vendor remapping (PS, Switch) is out of scope.

const JOY_BUTTON_NAMES := {
	JOY_BUTTON_A: "(A)",
	JOY_BUTTON_B: "(B)",
	JOY_BUTTON_X: "(X)",
	JOY_BUTTON_Y: "(Y)",
	JOY_BUTTON_LEFT_SHOULDER: "(LB)",
	JOY_BUTTON_RIGHT_SHOULDER: "(RB)",
	JOY_BUTTON_BACK: "(Back)",
	JOY_BUTTON_START: "(Start)",
	JOY_BUTTON_LEFT_STICK: "(LS)",
	JOY_BUTTON_RIGHT_STICK: "(RS)",
	JOY_BUTTON_DPAD_UP: "(D↑)",
	JOY_BUTTON_DPAD_DOWN: "(D↓)",
	JOY_BUTTON_DPAD_LEFT: "(D←)",
	JOY_BUTTON_DPAD_RIGHT: "(D→)",
	JOY_BUTTON_GUIDE: "(Guide)",
}


static func glyph_for_event(ev: InputEvent) -> String:
	if ev == null:
		return "—"
	if ev is InputEventKey:
		var ek := ev as InputEventKey
		var code := ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
		return "[%s]" % OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		return "Mouse %d" % mb.button_index
	if ev is InputEventJoypadButton:
		var jb := ev as InputEventJoypadButton
		return JOY_BUTTON_NAMES.get(jb.button_index, "(Btn %d)" % jb.button_index)
	if ev is InputEventJoypadMotion:
		return glyph_for_joy_motion(ev as InputEventJoypadMotion)
	return ev.as_text()


static func glyph_for_joy_motion(ev: InputEventJoypadMotion) -> String:
	var dir := ""
	if ev.axis_value < 0:
		dir = "−"
	else:
		dir = "+"
	match ev.axis:
		JOY_AXIS_LEFT_X:  return "L Stick %s" % ("←" if ev.axis_value < 0 else "→")
		JOY_AXIS_LEFT_Y:  return "L Stick %s" % ("↑" if ev.axis_value < 0 else "↓")
		JOY_AXIS_RIGHT_X: return "R Stick %s" % ("←" if ev.axis_value < 0 else "→")
		JOY_AXIS_RIGHT_Y: return "R Stick %s" % ("↑" if ev.axis_value < 0 else "↓")
		JOY_AXIS_TRIGGER_LEFT:  return "(LT)"
		JOY_AXIS_TRIGGER_RIGHT: return "(RT)"
	return "Axis %d %s" % [ev.axis, dir]


# Best-effort glyph for the first event bound to `action_name`.
static func glyph_for_action(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "—"
	var events := InputMap.action_get_events(action_name)
	if events.is_empty():
		return "—"
	return glyph_for_event(events[0])
