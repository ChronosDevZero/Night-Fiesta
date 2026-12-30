class_name SettingsService
extends ISettingsService
## Process-lifetime settings. Registered on [ServicesManager]; no scene handler.
## Draft while the settings UI is open; [method commit_draft] is the only signal emit.
## Persist via DataService ([SettingsSaveData]) — not a separate settings file.


signal settings_committed

var _committed: SettingsValues = SettingsValues.make_defaults()
var _draft: SettingsValues = null
var _save_coordinator: SaveCoordinator


func _init() -> void:
	_committed = SettingsValues.make_defaults()
	_committed.clamp_all()
	_apply_committed()


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.SETTINGS


## Wire the shared save coordinator (Orchestrator owns one instance).
func set_save_coordinator(coordinator: SaveCoordinator) -> void:
	_save_coordinator = coordinator


func export_committed_dict() -> Dictionary:
	return _committed.to_dict()


## Apply a save blob and re-push InputMap / buses. Used by [SettingsSaveData.copy_data].
func apply_from_save_dict(dict: Dictionary) -> void:
	if dict.is_empty():
		return
	_committed = SettingsValues.from_dict(dict)
	_committed.clamp_all()
	_apply_committed()


func begin_draft() -> void:
	_draft = _committed.duplicate_values()


func discard_draft() -> void:
	_draft = null
	SettingsAudioBusApplier.apply_volumes(_committed)


func commit_draft() -> void:
	if _draft == null:
		push_error("SettingsService.commit_draft: no draft open")
		return
	_draft.clamp_all()
	_committed = _draft.duplicate_values()
	_draft = null
	_apply_committed()
	_request_persist()
	settings_committed.emit()


func has_draft() -> bool:
	return _draft != null


func get_committed() -> SettingsValues:
	return _committed.duplicate_values()


## Mutable draft for the open settings session. Null when no draft.
func get_draft() -> SettingsValues:
	return _draft


func restore_section_defaults(section: Enums.SettingsSection) -> void:
	if _draft == null:
		push_error("SettingsService.restore_section_defaults: no draft open")
		return
	if section == Enums.SettingsSection.NONE:
		push_error("SettingsService.restore_section_defaults: section is NONE")
		return
	_draft.apply_section_defaults(section)
	_draft.clamp_all()


func _apply_committed() -> void:
	SettingsInputMapApplier.apply_keybinds(_committed)
	SettingsAudioBusApplier.apply_volumes(_committed)


func _request_persist() -> void:
	if _save_coordinator != null:
		_save_coordinator.request_save(true)
		return
	var data: DataService = ServicesManager.get_service(Enums.ServiceType.DATA) as DataService
	if data == null:
		push_error("SettingsService._request_persist: DataService missing")
		return
	data.save()
