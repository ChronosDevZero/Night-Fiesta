class_name IService
extends RefCounted


func get_service_type() -> Enums.ServiceType:
	push_error("IService.get_service_type() must be overridden.")
	return Enums.ServiceType.NONE
