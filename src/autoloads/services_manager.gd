extends Node

const _ExternalLink := preload("res://src/common/external_link.gd")

var _services: Dictionary = {}


func _ready() -> void:
	register(BackgroundTaskService.new())
	register(DataService.new())
	register(SoundService.new())
	register(InputService.new())
	register(ObjectCollectionService.new())
	register(SettingsService.new())
	# Must keep ticking while SceneTree is paused (ExternalLink freeze).
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	_ExternalLink.poll_while_frozen(get_tree())


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_ExternalLink.on_focus_restored(get_tree())
		NOTIFICATION_APPLICATION_RESUMED:
			_ExternalLink.on_focus_restored(get_tree())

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
