class_name TransitionExecutor
extends RefCounted

## Enums.TransitionId → Callable(nodes: Array, duration: float = …) -> void
var _entries: Dictionary = {}

var _host: Node
var _transition_nodes: TransitionNodes
var _tween: Tween
var _stopped: bool = false
var _job_token: CancellationToken


func _init(p_host: Node, p_transition_nodes: TransitionNodes) -> void:
	_host = p_host
	_transition_nodes = p_transition_nodes
	_entries[Enums.TransitionId.FADE_TO_BLACK] = _fade_to_black
	_entries[Enums.TransitionId.FADE_FROM_BLACK] = _fade_from_black


func play(
	id: Enums.TransitionId,
	duration: float = -1.0,
	job_token: CancellationToken = null,
) -> bool:
	if not _entries.has(id):
		push_error("TransitionExecutor.play: no entry for TransitionId %s." % id)
		return false
	var nodes: Array = _transition_nodes.get_nodes(id)
	if nodes.is_empty():
		return false

	_stopped = false
	_job_token = job_token
	var action: Callable = _entries[id] as Callable
	if duration < 0.0:
		await action.call(nodes)
	else:
		await action.call(nodes, duration)
	_job_token = null
	return not _stopped and not _is_job_cancelled()


func stop() -> void:
	_stopped = true
	_stop_tween()


func _is_job_cancelled() -> bool:
	return _job_token != null and _job_token.is_cancellation_requested()


func _fade_to_black(nodes: Array, duration: float = 0.5) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	_tween = TransitionTweenFactory.create(
		_host,
		black_overlay,
		{"color:a": 1.0},
		duration
	)
	await _wait_tween()


func _fade_from_black(nodes: Array, duration: float = 0.5) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	_tween = TransitionTweenFactory.create(
		_host,
		black_overlay,
		{"color:a": 0.0},
		duration
	)
	await _wait_tween()


func _stop_tween() -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
	_tween = null


## Returns false if killed, stopped, or job cancelled.
func _wait_tween() -> bool:
	var tracked: Tween = _tween
	if tracked == null:
		return false
	var finished_naturally: Array[bool] = [false]
	tracked.finished.connect(
		func() -> void: finished_naturally[0] = true,
		CONNECT_ONE_SHOT,
	)
	while tracked.is_valid() and not finished_naturally[0]:
		if _stopped or _is_job_cancelled():
			_stop_tween()
			return false
		await _host.get_tree().process_frame
	if finished_naturally[0] and _tween == tracked:
		_tween = null
		return true
	return false
