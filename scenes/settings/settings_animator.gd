class_name SettingsAnimator
extends RefCounted
## Slides settings root in from the left / out to the left.


const DURATION: float = 0.3
const SLIDE_PX: float = 520.0

var _host: Node
var _root: Control
var _rest_position: Vector2 = Vector2.ZERO
var _tween: Tween
var _rest_captured: bool = false


func _init(host: Node, root: Control) -> void:
	_host = host
	_root = root


func capture_rest() -> void:
	if _root == null:
		return
	_rest_position = _root.position
	_rest_captured = true


func play_in_from_left() -> void:
	_stop()
	if _root == null:
		return
	if not _rest_captured:
		capture_rest()
	_root.visible = true
	_root.modulate.a = 1.0
	_root.position = _rest_position + Vector2(-SLIDE_PX, 0.0)
	_tween = TransitionTweenFactory.create(
		_host,
		_root,
		{"position": _rest_position},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT,
	)
	await _wait_tween()


func play_out_to_left() -> void:
	_stop()
	if _root == null:
		return
	if not _rest_captured:
		capture_rest()
	_root.visible = true
	_tween = TransitionTweenFactory.create(
		_host,
		_root,
		{"position": _rest_position + Vector2(-SLIDE_PX, 0.0)},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN,
	)
	var completed: bool = await _wait_tween()
	if completed:
		_root.visible = false
		_root.position = _rest_position


func snap_visible() -> void:
	_stop()
	if _root == null:
		return
	if not _rest_captured:
		capture_rest()
	_root.visible = true
	_root.position = _rest_position
	_root.modulate.a = 1.0


func snap_hidden() -> void:
	_stop()
	if _root == null:
		return
	if not _rest_captured:
		capture_rest()
	_root.visible = false
	_root.position = _rest_position
	_root.modulate.a = 1.0


func stop() -> void:
	_stop()


func is_tweening() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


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
