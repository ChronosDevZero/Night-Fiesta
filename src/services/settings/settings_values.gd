class_name SettingsValues
extends RefCounted
## Snapshot of all settings. [SettingsService] owns committed + draft copies.
## Ranges / action names / defaults: [SettingsDefaults].


## action StringName → Key keycode (int).
var keybinds: Dictionary = {}
var master_percent: int = SettingsDefaults.DEFAULT_VOLUME_PERCENT
var ost_percent: int = SettingsDefaults.DEFAULT_VOLUME_PERCENT
var vo_percent: int = SettingsDefaults.DEFAULT_VOLUME_PERCENT
var sfx_percent: int = SettingsDefaults.DEFAULT_VOLUME_PERCENT
var dialogue_scale: float = SettingsDefaults.DEFAULT_UI_SCALE
var log_scale: float = SettingsDefaults.DEFAULT_UI_SCALE
var choices_scale: float = SettingsDefaults.DEFAULT_UI_SCALE
var dialogue_font_size: int = SettingsDefaults.DEFAULT_DIALOGUE_FONT
var log_font_size: int = SettingsDefaults.DEFAULT_LOG_FONT
var choices_font_size: int = SettingsDefaults.DEFAULT_CHOICES_FONT
var text_speed: Enums.TextSpeed = Enums.TextSpeed.NORMAL


static func make_defaults() -> SettingsValues:
	var values := SettingsValues.new()
	values.keybinds = SettingsDefaults.default_keybinds()
	values.master_percent = SettingsDefaults.DEFAULT_VOLUME_PERCENT
	values.ost_percent = SettingsDefaults.DEFAULT_VOLUME_PERCENT
	values.vo_percent = SettingsDefaults.DEFAULT_VOLUME_PERCENT
	values.sfx_percent = SettingsDefaults.DEFAULT_VOLUME_PERCENT
	values.dialogue_scale = SettingsDefaults.DEFAULT_UI_SCALE
	values.log_scale = SettingsDefaults.DEFAULT_UI_SCALE
	values.choices_scale = SettingsDefaults.DEFAULT_UI_SCALE
	values.dialogue_font_size = SettingsDefaults.DEFAULT_DIALOGUE_FONT
	values.log_font_size = SettingsDefaults.DEFAULT_LOG_FONT
	values.choices_font_size = SettingsDefaults.DEFAULT_CHOICES_FONT
	values.text_speed = Enums.TextSpeed.NORMAL
	return values


static func text_speed_to_seconds_per_step(speed: Enums.TextSpeed) -> float:
	match speed:
		Enums.TextSpeed.SLOW:
			return 1.0 / 15.0
		Enums.TextSpeed.NORMAL:
			return 1.0 / 30.0
		Enums.TextSpeed.FAST:
			return 1.0 / 60.0
		Enums.TextSpeed.INSTANT:
			return 0.0
		_:
			return 1.0 / 30.0


static func text_speed_display_name(speed: Enums.TextSpeed) -> String:
	match speed:
		Enums.TextSpeed.SLOW:
			return "Slow"
		Enums.TextSpeed.NORMAL:
			return "Normal"
		Enums.TextSpeed.FAST:
			return "Fast"
		Enums.TextSpeed.INSTANT:
			return "Instant"
		_:
			return "Normal"


static func text_speed_next(speed: Enums.TextSpeed, delta: int) -> Enums.TextSpeed:
	var count: int = 4
	var index: int = int(speed) + delta
	index = posmod(index, count)
	return index as Enums.TextSpeed


func duplicate_values() -> SettingsValues:
	var copy := SettingsValues.new()
	copy.keybinds = keybinds.duplicate()
	copy.master_percent = master_percent
	copy.ost_percent = ost_percent
	copy.vo_percent = vo_percent
	copy.sfx_percent = sfx_percent
	copy.dialogue_scale = dialogue_scale
	copy.log_scale = log_scale
	copy.choices_scale = choices_scale
	copy.dialogue_font_size = dialogue_font_size
	copy.log_font_size = log_font_size
	copy.choices_font_size = choices_font_size
	copy.text_speed = text_speed
	return copy


func apply_section_defaults(section: Enums.SettingsSection) -> void:
	var defaults: SettingsValues = make_defaults()
	match section:
		Enums.SettingsSection.INPUT:
			keybinds = defaults.keybinds.duplicate()
		Enums.SettingsSection.SOUND:
			master_percent = defaults.master_percent
			ost_percent = defaults.ost_percent
			vo_percent = defaults.vo_percent
			sfx_percent = defaults.sfx_percent
		Enums.SettingsSection.UI:
			dialogue_scale = defaults.dialogue_scale
			log_scale = defaults.log_scale
			choices_scale = defaults.choices_scale
		Enums.SettingsSection.TEXT:
			dialogue_font_size = defaults.dialogue_font_size
			log_font_size = defaults.log_font_size
			choices_font_size = defaults.choices_font_size
			text_speed = defaults.text_speed
		_:
			push_error("SettingsValues.apply_section_defaults: invalid section %s" % section)


func clamp_all() -> void:
	master_percent = clampi(
		master_percent,
		SettingsDefaults.VOLUME_PERCENT_MIN,
		SettingsDefaults.VOLUME_PERCENT_MAX,
	)
	ost_percent = clampi(
		ost_percent,
		SettingsDefaults.VOLUME_PERCENT_MIN,
		SettingsDefaults.VOLUME_PERCENT_MAX,
	)
	vo_percent = clampi(
		vo_percent,
		SettingsDefaults.VOLUME_PERCENT_MIN,
		SettingsDefaults.VOLUME_PERCENT_MAX,
	)
	sfx_percent = clampi(
		sfx_percent,
		SettingsDefaults.VOLUME_PERCENT_MIN,
		SettingsDefaults.VOLUME_PERCENT_MAX,
	)
	dialogue_scale = clampf(
		dialogue_scale,
		SettingsDefaults.UI_SCALE_MIN,
		SettingsDefaults.UI_SCALE_MAX,
	)
	log_scale = clampf(log_scale, SettingsDefaults.UI_SCALE_MIN, SettingsDefaults.UI_SCALE_MAX)
	choices_scale = clampf(
		choices_scale,
		SettingsDefaults.UI_SCALE_MIN,
		SettingsDefaults.UI_SCALE_MAX,
	)
	dialogue_font_size = clampi(
		dialogue_font_size,
		SettingsDefaults.FONT_DIALOGUE_MIN,
		SettingsDefaults.FONT_DIALOGUE_MAX,
	)
	log_font_size = clampi(
		log_font_size,
		SettingsDefaults.FONT_LOG_MIN,
		SettingsDefaults.FONT_LOG_MAX,
	)
	choices_font_size = clampi(
		choices_font_size,
		SettingsDefaults.FONT_CHOICES_MIN,
		SettingsDefaults.FONT_CHOICES_MAX,
	)


func get_keycode(action: StringName) -> int:
	return int(keybinds.get(action, KEY_NONE))


func set_keycode(action: StringName, keycode: int) -> void:
	if not SettingsDefaults.REMAPPABLE_ACTIONS.has(action):
		push_error("SettingsValues.set_keycode: action '%s' is not remappable" % action)
		return
	keybinds[action] = keycode


func has_duplicate_keybinds() -> bool:
	return not find_duplicate_actions().is_empty()


## Actions that share a keycode with at least one other remappable action.
func find_duplicate_actions() -> Array[StringName]:
	var counts: Dictionary = {} # int keycode → Array[StringName]
	for action: StringName in SettingsDefaults.REMAPPABLE_ACTIONS:
		var keycode: int = get_keycode(action)
		if keycode == KEY_NONE:
			continue
		if not counts.has(keycode):
			var bucket: Array[StringName] = []
			counts[keycode] = bucket
		(counts[keycode] as Array[StringName]).append(action)
	var dupes: Array[StringName] = []
	for keycode: int in counts:
		var bucket: Array[StringName] = counts[keycode] as Array[StringName]
		if bucket.size() < 2:
			continue
		for action: StringName in bucket:
			if not dupes.has(action):
				dupes.append(action)
	return dupes


func seconds_per_step() -> float:
	return text_speed_to_seconds_per_step(text_speed)


func to_dict() -> Dictionary:
	var binds: Dictionary = {}
	for action: StringName in SettingsDefaults.REMAPPABLE_ACTIONS:
		binds[String(action)] = get_keycode(action)
	return {
		"keybinds": binds,
		"master_percent": master_percent,
		"ost_percent": ost_percent,
		"vo_percent": vo_percent,
		"sfx_percent": sfx_percent,
		"dialogue_scale": dialogue_scale,
		"log_scale": log_scale,
		"choices_scale": choices_scale,
		"dialogue_font_size": dialogue_font_size,
		"log_font_size": log_font_size,
		"choices_font_size": choices_font_size,
		"text_speed": int(text_speed),
	}


static func from_dict(data: Dictionary) -> SettingsValues:
	var values: SettingsValues = make_defaults()
	if data.is_empty():
		return values
	var binds_raw: Variant = data.get("keybinds", {})
	if binds_raw is Dictionary:
		var binds: Dictionary = binds_raw as Dictionary
		for action: StringName in SettingsDefaults.REMAPPABLE_ACTIONS:
			var key: String = String(action)
			if binds.has(key):
				values.keybinds[action] = int(binds[key])
	values.master_percent = int(data.get("master_percent", values.master_percent))
	values.ost_percent = int(data.get("ost_percent", values.ost_percent))
	values.vo_percent = int(data.get("vo_percent", values.vo_percent))
	values.sfx_percent = int(data.get("sfx_percent", values.sfx_percent))
	values.dialogue_scale = float(data.get("dialogue_scale", values.dialogue_scale))
	values.log_scale = float(data.get("log_scale", values.log_scale))
	values.choices_scale = float(data.get("choices_scale", values.choices_scale))
	values.dialogue_font_size = int(data.get("dialogue_font_size", values.dialogue_font_size))
	values.log_font_size = int(data.get("log_font_size", values.log_font_size))
	values.choices_font_size = int(data.get("choices_font_size", values.choices_font_size))
	var speed_raw: int = int(data.get("text_speed", int(Enums.TextSpeed.NORMAL)))
	if speed_raw < 0 or speed_raw > int(Enums.TextSpeed.INSTANT):
		speed_raw = int(Enums.TextSpeed.NORMAL)
	values.text_speed = speed_raw as Enums.TextSpeed
	values.clamp_all()
	return values
