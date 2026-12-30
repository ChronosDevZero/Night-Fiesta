class_name SettingsSaveData
extends SaveData
## Packs / unpacks [SettingsService] committed values into the save slot.


const SAVE_ID: String = "settings"
const VERSION: int = 1


func set_data() -> void:
	var service: SettingsService = owner as SettingsService
	if service == null:
		push_error("SettingsSaveData.set_data: owner is not SettingsService")
		return
	data = service.export_committed_dict()


func copy_data() -> void:
	var service: SettingsService = owner as SettingsService
	if service == null:
		push_error("SettingsSaveData.copy_data: owner is not SettingsService")
		return
	if data.is_empty():
		return
	service.apply_from_save_dict(data)
