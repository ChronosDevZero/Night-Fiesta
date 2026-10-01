class_name SettingsInputMapApplier
extends RefCounted
## Writes remappable keycodes from [SettingsValues] into Godot [InputMap].


static func apply_keybinds(values: SettingsValues) -> void:
	if values == null:
		push_error("SettingsInputMapApplier.apply_keybinds: values is null")
		return
	for action: StringName in SettingsDefaults.REMAPPABLE_ACTIONS:
		if not InputMap.has_action(action):
			push_error("SettingsInputMapApplier: InputMap missing action '%s'" % action)
			continue
		InputMap.action_erase_events(action)
		var keycode: int = values.get_keycode(action)
		if keycode == KEY_NONE:
			continue
		var event := InputEventKey.new()
		event.keycode = keycode as Key
		InputMap.action_add_event(action, event)


static func keycode_display_name(keycode: int) -> String:
	if keycode == KEY_NONE:
		return "—"
	return OS.get_keycode_string(keycode as Key)


static func action_display_name(action: StringName) -> String:
	match action:
		SettingsDefaults.ACTION_ENTER:
			return "Next line"
		SettingsDefaults.ACTION_TOGGLE_LOG:
			return "Toggle log"
		SettingsDefaults.ACTION_TOGGLE_SETTINGS:
			return "Toggle settings"
		SettingsDefaults.ACTION_TOGGLE_PAUSE:
			return "Pause"
		SettingsDefaults.ACTION_MENU_UP:
			return "Up"
		SettingsDefaults.ACTION_MENU_DOWN:
			return "Down"
		SettingsDefaults.ACTION_MENU_LEFT:
			return "Left"
		SettingsDefaults.ACTION_MENU_RIGHT:
			return "Right"
		_:
			return String(action)
