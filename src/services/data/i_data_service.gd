class_name IDataService
extends IService


func load_data(
	_p_owner: Variant,
	_save_type: Enums.DataType,
	_save_id: String,
	_version: int,
) -> void:
	push_error("IDataService.load_data must be overridden")
	return


func save() -> void:
	push_error("IDataService.save must be overridden")
	return
