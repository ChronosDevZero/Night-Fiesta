class_name RefRequestRegistration
extends RefCounted
## Auto-disposes waiter Callables when the host token cancels or the host Node exits the tree.


var _service: ObjectCollectionService
var _needs: Dictionary
var _cancel_registration: CancellationRegistration
var _host_node: Node
var _disposed: bool = false


func _init(service: ObjectCollectionService, needs: Dictionary) -> void:
	_service = service
	_needs = needs.duplicate()


func bind_lifetime(host_token_or_node: Variant) -> void:
	if host_token_or_node is CancellationToken:
		var token: CancellationToken = host_token_or_node as CancellationToken
		_cancel_registration = token.set_on_cancelled(_on_lifetime_ended)
		return
	if host_token_or_node is Node:
		_host_node = host_token_or_node as Node
		if not _host_node.tree_exiting.is_connected(_on_lifetime_ended):
			_host_node.tree_exiting.connect(_on_lifetime_ended)
		return
	push_error(
		"RefRequestRegistration.bind_lifetime: expected CancellationToken or Node, got %s"
		% type_string(typeof(host_token_or_node))
	)


func dispose() -> RefRequestRegistration:
	if _disposed:
		return null
	_disposed = true
	if _cancel_registration != null:
		_cancel_registration = _cancel_registration.dispose()
	if _host_node != null and is_instance_valid(_host_node):
		if _host_node.tree_exiting.is_connected(_on_lifetime_ended):
			_host_node.tree_exiting.disconnect(_on_lifetime_ended)
	_host_node = null
	if _service != null:
		_service.remove_request(self)
		_service = null
	_needs.clear()
	return null


func get_needs() -> Dictionary:
	return _needs


func _on_lifetime_ended() -> void:
	dispose()
