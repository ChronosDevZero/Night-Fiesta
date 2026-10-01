class_name BackgroundTask
extends RefCounted

signal task_finished(result: Variant)
signal task_cancelled
signal task_failed

var _thread := Thread.new()
var _token: CancellationToken
var _on_error := Callable()
var _treat_null_as_failure := true
var _state := Enums.BackgroundTaskState.RUNNING
var _result: Variant


func _init(
	token: CancellationToken = null,
	on_error: Callable = Callable(),
	treat_null_as_failure: bool = true
) -> void:
	_token = token
	_on_error = on_error
	_treat_null_as_failure = treat_null_as_failure


func start(work: Callable) -> void:
	if not _validate_work_callable(work):
		call_deferred("_complete_failed")
		return

	_state = Enums.BackgroundTaskState.RUNNING
	# Single-threaded web exports (itch.io default) cannot start Thread workers.
	# Thread.start() fails and the task never settles — save icon / scene loads hang.
	if not _can_use_thread():
		call_deferred("_worker", work)
		return
	var start_error: Error = _thread.start(_worker.bind(work))
	if start_error != OK:
		push_error(
			"BackgroundTask: Thread.start failed (%s); running on main thread"
			% error_string(start_error)
		)
		call_deferred("_worker", work)

func _can_use_thread() -> bool:
	# Desktop/mobile always have threads. Web only when export "Thread Support" is on.
	return not OS.has_feature("web") or OS.has_feature("threads")

func _validate_work_callable(work: Callable) -> bool:
	if not work.is_valid():
		push_error("BackgroundTask work callable is not valid.")
		return false
	
	if _token != null:
		var argument_count := work.get_argument_count()
		if argument_count == 0:
			push_error("Background task work must accept a CancellationToken when a token is provided.")
			return false
	
	return true

func _worker(work: Callable) -> void:
	if _token != null and _token.is_cancellation_requested():
		call_deferred("_complete_cancelled")
		return
	
	var result: Variant = null
	if _token != null:
		result = work.call(_token)
	else:
		result = work.call()
	
	if _token != null and _token.is_cancellation_requested():
		call_deferred("_complete_cancelled")
		return
	
	if _treat_null_as_failure and result == null:
		call_deferred("_complete_failed")
	else:
		call_deferred("_complete_success", result)

func _complete_success(result: Variant) -> void:
	_finalize_thread()
	_state = Enums.BackgroundTaskState.SUCCEEDED
	_result = result
	task_finished.emit(result)

func _finalize_thread() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()

func _complete_failed() -> void:
	_finalize_thread()
	_state = Enums.BackgroundTaskState.FAILED
	_result = null
	
	if _on_error.is_valid():
		_on_error.call()
	
	task_failed.emit()

func _complete_cancelled() -> void:
	_finalize_thread()
	_state = Enums.BackgroundTaskState.CANCELLED
	_result = null
	task_cancelled.emit()


func cancel() -> void:
	if _token != null:
		_token.cancel()


func is_running() -> bool:
	return _state == Enums.BackgroundTaskState.RUNNING

func get_state() -> Enums.BackgroundTaskState:
	return _state

func get_result() -> Variant:
	return _result


func get_token() -> CancellationToken:
	return _token
