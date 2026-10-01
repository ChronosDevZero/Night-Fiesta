class_name ActorAnimator
extends RefCounted
## Fade recipes for on-stage actor TextureRects (Enums.ActorTransitionId).


const DEFAULT_DURATION: float = 0.5
const EXPRESSION_DURATION: float = 0.5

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


## New fades in on top while old stays at 100%. Only after new is fully opaque does old fade out.
## Guarantees something is always fully opaque during the swap.
func play_expression_crossfade(
	old_target: CanvasItem,
	new_target: CanvasItem,
	duration: float = EXPRESSION_DURATION,
) -> bool:
	if new_target == null:
		push_error("ActorAnimator.play_expression_crossfade: new_target is null")
		return false
	if old_target == null:
		return await play_fade_in(new_target, duration)
	_stop()
	var half: float = duration * 0.5
	old_target.visible = true
	new_target.visible = true
	var parent: Node = new_target.get_parent()
	if parent != null:
		parent.move_child(new_target, -1)
	# Lock old at full opacity for the whole new fade-in.
	var old_modulate: Color = old_target.modulate
	old_modulate.a = 1.0
	old_target.modulate = old_modulate
	var new_modulate: Color = new_target.modulate
	new_modulate.a = 0.0
	new_target.modulate = new_modulate
	print(
		"[ActorAnimator] expression: new fade-in start (old a=%.2f new a=%.2f)"
		% [old_target.modulate.a, new_target.modulate.a]
	)
	_tween = _host.create_tween()
	_tween.set_trans(Tween.TRANS_LINEAR)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(new_target, NodePath("modulate:a"), 1.0, half)
	if not await _wait_tween():
		print("[ActorAnimator] expression: new fade-in aborted")
		return false
	var locked_new: Color = new_target.modulate
	locked_new.a = 1.0
	new_target.modulate = locked_new
	print(
		"[ActorAnimator] expression: new at 100%%, old fade-out start (old a=%.2f new a=%.2f)"
		% [old_target.modulate.a, new_target.modulate.a]
	)
	_tween = _host.create_tween()
	_tween.set_trans(Tween.TRANS_LINEAR)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(old_target, NodePath("modulate:a"), 0.0, half)
	if not await _wait_tween():
		print("[ActorAnimator] expression: old fade-out aborted")
		return false
	var settled_old: Color = old_target.modulate
	settled_old.a = 0.0
	old_target.modulate = settled_old
	old_target.visible = false
	print(
		"[ActorAnimator] expression: done (old a=%.2f new a=%.2f) — safe to free old"
		% [old_target.modulate.a, new_target.modulate.a]
	)
	if _host.is_inside_tree():
		await _host.get_tree().process_frame
	return true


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
