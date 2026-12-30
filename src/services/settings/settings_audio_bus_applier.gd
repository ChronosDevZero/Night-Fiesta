class_name SettingsAudioBusApplier
extends RefCounted
## Maps volume percent (0–100) onto Godot audio buses.


const BUS_MASTER: StringName = &"Master"
const BUS_OST: StringName = &"OST"
const BUS_VO: StringName = &"VO"
const BUS_SFX: StringName = &"SFX"
const SILENT_DB: float = -80.0


static func apply_volumes(values: SettingsValues) -> void:
	if values == null:
		push_error("SettingsAudioBusApplier.apply_volumes: values is null")
		return
	_apply_bus(BUS_MASTER, values.master_percent)
	_apply_bus(BUS_OST, values.ost_percent)
	_apply_bus(BUS_VO, values.vo_percent)
	_apply_bus(BUS_SFX, values.sfx_percent)


static func percent_to_db(percent: int) -> float:
	if percent <= 0:
		return SILENT_DB
	return linear_to_db(float(percent) / 100.0)


static func _apply_bus(bus_name: StringName, percent: int) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_error("SettingsAudioBusApplier: missing bus '%s'" % bus_name)
		return
	var clamped: int = clampi(percent, SettingsDefaults.VOLUME_PERCENT_MIN, SettingsDefaults.VOLUME_PERCENT_MAX)
	var muted: bool = clamped <= 0
	AudioServer.set_bus_mute(index, muted)
	AudioServer.set_bus_volume_db(index, percent_to_db(clamped))
