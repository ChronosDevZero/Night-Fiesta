extends Node

var _services: Dictionary = {}


func _ready() -> void:
	register(BackgroundTaskService.new())
	register(DataService.new())
	register(SoundService.new())
	register(InputService.new())
	register(ObjectCollectionService.new())

func register(service: IService) -> void:
	var service_type := service.get_service_type()
	if service_type == Enums.ServiceType.NONE:
		push_error("Cannot register service with type NONE.")
		return
	
	if _services.has(service_type):
		push_error("Service already registered for type: %s" % service_type)
		return
	
	_services[service_type] = service


func get_service(service_type: Enums.ServiceType) -> IService:
	if service_type == Enums.ServiceType.NONE:
		push_error("Cannot get a service with type NONE.")
		return null
	
	if not _services.has(service_type):
		push_error("Service not registered for type: %s" % service_type)
		return null
	
	return _services[service_type]
