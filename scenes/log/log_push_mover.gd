class_name LogPushMover
extends RefCounted
## Moves the balloon HUD one viewport height on Y. Owned by NovelOrchestrator wiring.
## Caches rest Y on first push-out; reset_rest() if the balloon is freed mid-open.


const DURATION: float = 0.35

var _host: Node
var _tween: Tween
var _rest_y: float = 0.0
var _has_rest: bool = false


func _init(host: Node) -> void:
	_host = host


func play_push_out(target: Control, viewport_height: float) -> void:
	if not _is_valid_target(target):
		return
	_stop()
	if not _has_rest:
		_rest_y = target.position.y
		_has_rest = true
	_tween = TransitionTweenFactory.create(
		_host,
		target,
		{"position:y": _rest_y + viewport_height},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT,
	)
	await _wait_tween()
	if not _is_valid_target(target):
		reset_rest()

func play_push_in(target: Control) -> void:
	if not _is_valid_target(target):
		reset_rest()
		return
	_stop()
	var dest_y: float = _rest_y if _has_rest else 0.0
	_tween = TransitionTweenFactory.create(
		_host,
		target,
		{"position:y": dest_y},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN,
	)
	await _wait_tween()
	if not _is_valid_target(target):
		reset_rest()

func reset_rest() -> void:
	_has_rest = false
	_rest_y = 0.0

func stop() -> void:
	_stop()

func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func _is_valid_target(target: Control) -> bool:
	return target != null and is_instance_valid(target) and target.is_inside_tree()

func _wait_tween() -> void:
	var tracked: Tween = _tween
	if tracked == null:
		return
	var finished_naturally: Array[bool] = [false]
	tracked.finished.connect(
		func() -> void: finished_naturally[0] = true,
		CONNECT_ONE_SHOT,
	)
	while tracked.is_valid() and not finished_naturally[0]:
		await _host.get_tree().process_frame
	if _tween == tracked:
		_tween = null
