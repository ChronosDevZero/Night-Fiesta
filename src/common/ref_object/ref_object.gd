class_name RefObject
extends RefCounted
## Compose on registrars. Pairs with CancelableObject on Handler roots.


var ref_object_name: Enums.RefObjectName = Enums.RefObjectName.NONE

var _host: Object
var _registered: bool = false


func setup(host: Object, name: Enums.RefObjectName) -> void:
	_host = host
	ref_object_name = name


func get_host() -> Object:
	return _host


func register_ref() -> void:
	if _registered:
		return
	if _host == null:
		push_error("RefObject.register_ref: host is null")
		return
	if ref_object_name == Enums.RefObjectName.NONE:
		push_error("RefObject.register_ref: name is NONE")
		return
	var service: IObjectCollectionService = _service()
	if service == null:
		return
	service.register(self)
	_registered = true


func unregister_ref() -> void:
	if not _registered:
		return
	var service: IObjectCollectionService = _service()
	if service != null:
		service.unregister(self)
	_registered = false


func _service() -> IObjectCollectionService:
	return ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
