class_name TransitionExecutor
extends RefCounted

## Enums.TransitionId → Callable(nodes: Array, duration: float = …) -> void
var _entries: Dictionary = {}

var _host: Node
var _transition_nodes: TransitionNodes
var _tween: Tween
var _flash_tween: Tween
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
	_kill_flash_and_restore()


## Kick a color flash on the transition overlay (no input gate / no UI SFX).
## Tweens live on the host so fire-and-forget still completes.
func start_flash(color: Color, peak_a: float, in_sec: float, out_sec: float) -> void:
	var nodes: Array = _transition_nodes.get_nodes(Enums.TransitionId.FADE_TO_BLACK)
	if nodes.is_empty():
		return
	var overlay: ColorRect = nodes[0] as ColorRect
	if overlay == null:
		return
	_stop_flash_tween()
	var peak: float = clampf(peak_a, 0.0, 1.0)
	overlay.color = Color(color.r, color.g, color.b, 0.0)
	if in_sec <= 0.0 and out_sec <= 0.0:
		_restore_flash_overlay(overlay)
		return
	var tween: Tween = _host.create_tween()
	_flash_tween = tween
	if in_sec <= 0.0:
		overlay.color.a = peak
	else:
		tween.tween_property(overlay, "color:a", peak, in_sec)
	if out_sec <= 0.0:
		tween.tween_callback(func() -> void: overlay.color.a = 0.0)
	else:
		tween.tween_property(overlay, "color:a", 0.0, out_sec)
	tween.tween_callback(_restore_flash_overlay.bind(overlay))


func wait_flash() -> void:
	var tracked: Tween = _flash_tween
	if tracked == null or not is_instance_valid(tracked):
		return
	if not tracked.is_running():
		return
	await tracked.finished


func _kill_flash_and_restore() -> void:
	_stop_flash_tween()
	var nodes: Array = _transition_nodes.get_nodes(Enums.TransitionId.FADE_TO_BLACK)
	if nodes.is_empty():
		return
	_restore_flash_overlay(nodes[0] as ColorRect)


func _restore_flash_overlay(overlay: ColorRect) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	overlay.color = Color(0.0, 0.0, 0.0, 0.0)


func _stop_flash_tween() -> void:
	if _flash_tween != null and is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_tween = null


func _is_job_cancelled() -> bool:
	return _job_token != null and _job_token.is_cancellation_requested()


func _fade_to_black(nodes: Array, duration: float = 1.2) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	UiSfxPlayer.play(&"sfx_fade_to_black.wav")
	_tween = TransitionTweenFactory.create(
		_host,
		black_overlay,
		{"color:a": 1.0},
		duration
	)
	await _wait_tween()


func _fade_from_black(nodes: Array, duration: float = 1.2) -> void:
	var black_overlay: ColorRect = nodes[0] as ColorRect
	UiSfxPlayer.play(&"sfx_fade_from_black.wav")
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
