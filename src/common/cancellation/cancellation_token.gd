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
	var child := CancellationToken.new()
	if parent == null:
		push_error("CancellationToken.create_linked: parent is null")
		return child
	parent._register_child(child)
	if parent.is_cancellation_requested():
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
