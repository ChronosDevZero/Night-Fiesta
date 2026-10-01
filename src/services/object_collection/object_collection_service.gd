class_name ObjectCollectionService
extends IObjectCollectionService
## Cross-scene live refs by RefObjectName. Callables get the host Object, or null on unregister.


## RefObjectName → host Object
var _objects: Dictionary = {}
## RefObjectName → Array of waiter Callables
var _waiters: Dictionary = {}


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.OBJECT_COLLECTION


func register(ref: RefObject) -> void:
	if ref == null:
		push_error("ObjectCollectionService.register: ref is null")
		return
	var name: Enums.RefObjectName = ref.ref_object_name
	if name == Enums.RefObjectName.NONE:
		push_error("ObjectCollectionService.register: name is NONE")
		return
	var host: Object = ref.get_host()
	if host == null:
		push_error("ObjectCollectionService.register: host is null for %s" % name)
		return
	if _objects.has(name):
		var existing: Object = _objects[name]
		if existing == host:
			return
		# Hop / replace: allow takeover so deferred old unregister cannot block the new host.
		if existing != null and is_instance_valid(existing):
			push_warning(
				"ObjectCollectionService.register: replacing live %s" % name
			)
	_objects[name] = host
	_notify_waiters(name, host)


func unregister(ref: RefObject) -> void:
	if ref == null:
		return
	var name: Enums.RefObjectName = ref.ref_object_name
	if not _objects.has(name):
		return
	if _objects[name] != ref.get_host():
		return
	_objects.erase(name)
	_notify_waiters(name, null)


func request(needs: Dictionary, host_token_or_node: Variant) -> RefRequestRegistration:
	if needs.is_empty():
		push_error("ObjectCollectionService.request: needs is empty")
		return null
	var registration := RefRequestRegistration.new(self, needs)
	for key: Variant in needs.keys():
		var name: Enums.RefObjectName = key as Enums.RefObjectName
		var callback: Variant = needs[key]
		if not callback is Callable:
			push_error("ObjectCollectionService.request: value for %s is not Callable" % name)
			continue
		var typed_callback: Callable = callback as Callable
		_add_waiter(name, typed_callback)
		if _objects.has(name):
			_call_waiter(typed_callback, _objects[name])
	registration.bind_lifetime(host_token_or_node)
	return registration


func get_object(name: Enums.RefObjectName) -> Object:
	if name == Enums.RefObjectName.NONE:
		return null
	return _objects.get(name, null) as Object


func remove_request(registration: RefRequestRegistration) -> void:
	if registration == null:
		return
	var needs: Dictionary = registration.get_needs()
	for key: Variant in needs.keys():
		var name: Enums.RefObjectName = key as Enums.RefObjectName
		var callback: Variant = needs[key]
		if callback is Callable:
			_remove_waiter(name, callback as Callable)


func _add_waiter(name: Enums.RefObjectName, callback: Callable) -> void:
	if not _waiters.has(name):
		_waiters[name] = []
	var list: Array = _waiters[name] as Array
	list.append(callback)


func _remove_waiter(name: Enums.RefObjectName, callback: Callable) -> void:
	if not _waiters.has(name):
		return
	var list: Array = _waiters[name] as Array
	var index: int = list.find(callback)
	if index >= 0:
		list.remove_at(index)
	if list.is_empty():
		_waiters.erase(name)


func _notify_waiters(name: Enums.RefObjectName, host: Object) -> void:
	if not _waiters.has(name):
		return
	var list: Array = (_waiters[name] as Array).duplicate()
	for callback: Variant in list:
		if callback is Callable:
			_call_waiter(callback as Callable, host)


func _call_waiter(callback: Callable, host: Object) -> void:
	if not callback.is_valid():
		return
	callback.call(host)
