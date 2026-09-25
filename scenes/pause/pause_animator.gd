class_name PauseAnimator
extends RefCounted
## Fades pause dim + panels. Mirror LogAnimator wait pattern.


const DURATION: float = 0.3
const VEIL_ALPHA: float = 0.45

var _host: Node
var _dim: CanvasItem
var _main: CanvasItem
var _confirm: CanvasItem
var _tween: Tween


func _init(host: Node, dim: CanvasItem, main: CanvasItem, confirm: CanvasItem) -> void:
	_host = host
	_dim = dim
	_main = main
	_confirm = confirm


func play_in() -> void:
	_stop()
	_dim.visible = true
	_main.visible = true
	_confirm.visible = false
	_dim.modulate.a = 0.0
	_main.modulate.a = 0.0
	_tween = TransitionTweenFactory.create(
		_host,
		_dim,
		{"modulate:a": VEIL_ALPHA},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT,
	)
	_tween.tween_property(_main, NodePath("modulate:a"), 1.0, DURATION)
	await _wait_tween()


func play_out() -> void:
	_stop()
	_dim.visible = true
	_tween = TransitionTweenFactory.create(
		_host,
		_dim,
		{"modulate:a": 0.0},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN,
	)
	if _main.visible:
		_tween.tween_property(_main, NodePath("modulate:a"), 0.0, DURATION)
	if _confirm.visible:
		_tween.tween_property(_confirm, NodePath("modulate:a"), 0.0, DURATION)
	var completed: bool = await _wait_tween()
	if completed:
		_dim.visible = false
		_main.visible = false
		_confirm.visible = false


func play_to_confirm() -> void:
	_stop()
	_confirm.visible = true
	_confirm.modulate.a = 0.0
	_tween = TransitionTweenFactory.create(
		_host,
		_main,
		{"modulate:a": 0.0},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN_OUT,
	)
	_tween.tween_property(_confirm, NodePath("modulate:a"), 1.0, DURATION)
	var completed: bool = await _wait_tween()
	if completed:
		_main.visible = false


func play_to_main() -> void:
	_stop()
	_main.visible = true
	_main.modulate.a = 0.0
	_tween = TransitionTweenFactory.create(
		_host,
		_confirm,
		{"modulate:a": 0.0},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN_OUT,
	)
	_tween.tween_property(_main, NodePath("modulate:a"), 1.0, DURATION)
	var completed: bool = await _wait_tween()
	if completed:
		_confirm.visible = false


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
