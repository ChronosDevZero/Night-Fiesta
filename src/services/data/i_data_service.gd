extends IService
class_name IDataService

func load_data (
	p_owner: Variant,
	save_type: String,
	save_id: String,
	version: int
) -> void:
	push_error("IDataService.load_data must be overridden")
	return

func save() -> void:
	push_error("IDataService.save must be overridden")
	return
