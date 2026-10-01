class_name IObjectCollectionService
extends IService


func register(_ref: RefObject) -> void:
	push_error("IObjectCollectionService.register must be overridden")


func unregister(_ref: RefObject) -> void:
	push_error("IObjectCollectionService.unregister must be overridden")


func request(_needs: Dictionary, _host_token_or_node: Variant) -> RefRequestRegistration:
	push_error("IObjectCollectionService.request must be overridden")
	return null


func get_object(_name: Enums.RefObjectName) -> Object:
	push_error("IObjectCollectionService.get_object must be overridden")
	return null
