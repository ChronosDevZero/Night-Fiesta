class_name CancellationToken
extends RefCounted

var _mutex := Mutex.new()
var _cancelled := false
var _next_key := 0
var _on_cancelled: Dictionary = {}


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
	_mutex.unlock()
	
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
