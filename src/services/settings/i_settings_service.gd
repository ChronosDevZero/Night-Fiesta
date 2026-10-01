class_name ISettingsService
extends IService
## Contract for process-lifetime settings. See [SettingsService].


func begin_draft() -> void:
	push_error("ISettingsService.begin_draft must be overridden")


func discard_draft() -> void:
	push_error("ISettingsService.discard_draft must be overridden")


func commit_draft() -> void:
	push_error("ISettingsService.commit_draft must be overridden")


func has_draft() -> bool:
	push_error("ISettingsService.has_draft must be overridden")
	return false


func get_committed() -> SettingsValues:
	push_error("ISettingsService.get_committed must be overridden")
	return null


func get_draft() -> SettingsValues:
	push_error("ISettingsService.get_draft must be overridden")
	return null


func restore_section_defaults(_section: Enums.SettingsSection) -> void:
	push_error("ISettingsService.restore_section_defaults must be overridden")
