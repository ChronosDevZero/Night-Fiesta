class_name ActorAnimator
extends RefCounted
## Fade recipes for on-stage actor TextureRects (Enums.ActorTransitionId).


const DEFAULT_DURATION: float = 0.5

var _host: Node
var _tween: Tween


func _init(host: Node) -> void:
	_host = host


func play_fade_in(target: CanvasItem, duration: float = DEFAULT_DURATION) -> bool:
	if target == null:
		push_error("ActorAnimator.play_fade_in: target is null")
		return false
	_stop()
	target.visible = true
	var modulate: Color = target.modulate
	modulate.a = 0.0
	target.modulate = modulate
	_tween = TransitionTweenFactory.create(
		_host,
		target,
		{"modulate:a": 1.0},
		duration,
	)
	return await _wait_tween()


func play_fade_out(target: CanvasItem, duration: float = DEFAULT_DURATION) -> bool:
	if target == null:
		push_error("ActorAnimator.play_fade_out: target is null")
		return false
	_stop()
	target.visible = true
	_tween = TransitionTweenFactory.create(
		_host,
		target,
		{"modulate:a": 0.0},
		duration,
	)
	var completed: bool = await _wait_tween()
	if completed:
		target.visible = false
	return completed


func stop() -> void:
	_stop()


func is_tweening() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Returns false if the tween was killed mid-flight.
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
		await _host.get_tree().process_frame
	if finished_naturally[0] and _tween == tracked:
		_tween = null
		return true
	return false
