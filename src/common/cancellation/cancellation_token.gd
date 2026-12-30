class_name CancellationToken
extends RefCounted

var _mutex := Mutex.new()
var _cancelled := false
var _next_key := 0
var _on_cancelled: Dictionary = {}
## Strong refs: parent keeps children alive for the chain lifetime.
var _children: Array[CancellationToken] = []


## Child cancels when parent cancels (or when already cancelled). Child cancel does not affect parent.
static func create_linked(parent: CancellationToken) -> CancellationToken:
	var parents: Array = []
	parents.append(parent)
	return create_linked_many(parents)


## Child cancels when **any** parent cancels (or when already cancelled). Child cancel does not affect parents.
static func create_linked_many(parents: Array) -> CancellationToken:
	var child := CancellationToken.new()
	if parents.is_empty():
		push_error("CancellationToken.create_linked_many: parents is empty")
		return child

	var any_cancelled := false
	for i: int in range(parents.size()):
		var parent: Variant = parents[i]
		if parent == null:
			push_error("CancellationToken.create_linked_many: parent at %d is null" % i)
			continue
		if not parent is CancellationToken:
			push_error(
				"CancellationToken.create_linked_many: parent at %d is not CancellationToken" % i
			)
			continue
		var typed_parent: CancellationToken = parent as CancellationToken
		typed_parent._register_child(child)
		if typed_parent.is_cancellation_requested():
			any_cancelled = true

	if any_cancelled:
		child.cancel()
	return child


func is_cancellation_requested() -> bool:
	_mutex.lock()
	var requested := _cancelled
	_mutex.unlock()
	return requested


func cancel() -> void:
	_mutex.lock()
	if _cancelled:
		_mutex.unlock()
		return

	_cancelled = true
	var callbacks := _on_cancelled.values()
	var children: Array[CancellationToken] = _children.duplicate()
	_mutex.unlock()

	for child in children:
		if child != null:
			child.cancel()

	call_deferred("_run_on_cancelled", callbacks)


func _run_on_cancelled(callbacks: Array) -> void:
	for callback in callbacks:
		if callback is Callable and callback.is_valid():
			callback.call()


func set_on_cancelled(callback: Callable) -> CancellationRegistration:
	_mutex.lock()
	var key := _next_key
	_next_key += 1
	_on_cancelled[key] = callback
	var already_cancelled := _cancelled
	_mutex.unlock()

	if already_cancelled:
		call_deferred("_run_callback_by_key", key)

	return CancellationRegistration.new(self, key)


func _run_callback_by_key(key: int) -> void:
	_mutex.lock()
	var callback: Variant = _on_cancelled.get(key)
	_mutex.unlock()

	if callback is Callable and callback.is_valid():
		callback.call()


func unregister(key: int) -> void:
	_mutex.lock()
	_on_cancelled.erase(key)
	_mutex.unlock()


func _register_child(child: CancellationToken) -> void:
	_mutex.lock()
	_children.append(child)
	_mutex.unlock()
