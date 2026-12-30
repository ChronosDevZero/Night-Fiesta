class_name ActorHandler
extends CanvasLayer
## Owns on-stage character sprites. Fades via ActorAnimator + ActorTransitionId.
## Transitions serialize: finish current, then run the next (queue). Same expression
## on a slot is a no-op. fade_out resolves via actor_base after expression swaps.


const LAYER_ORDER: int = -50

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _animator: ActorAnimator
var _slots: ActorStageSlots
var _runner: ActorTransitionRunner


func _ready() -> void:
	layer = LAYER_ORDER
	_animator = ActorAnimator.new(self)
	_slots = ActorStageSlots.new(self)
	_runner = ActorTransitionRunner.new(self, _slots, _animator, _cancelable)
	_ref.setup(self, Enums.RefObjectName.ACTOR_HANDLER)
	_ref.register_ref()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	if _runner != null:
		_runner.abandon_queue()
	clear()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func is_busy() -> bool:
	if _runner == null:
		return false
	return _runner.is_busy()


## Await until no transition is running or queued.
func wait_until_idle() -> void:
	if _runner == null:
		return
	await _runner.wait_until_idle()


func play_transition(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	transition_id: Enums.ActorTransitionId,
	duration: float = -1.0,
	zoom: float = 1.0,
) -> void:
	if _runner == null:
		push_error("ActorHandler.play_transition: runner not ready")
		return
	await _runner.play_transition(file_name, texture, slot, transition_id, duration, zoom)


func clear() -> void:
	if _animator != null:
		_animator.stop()
	if _runner != null:
		_runner.abandon_queue()
		_runner.reset_busy()
	if _slots != null:
		_slots.clear()


## Finish queued/running work, then clear the stage.
func drain_then_clear() -> void:
	await wait_until_idle()
	clear()


func is_on_stage(file_name: StringName) -> bool:
	if _slots == null:
		return false
	return _slots.is_on_stage(file_name)


func get_on_stage_count() -> int:
	if _slots == null:
		return 0
	return _slots.get_on_stage_count()


func get_stage_rect(file_name: StringName) -> TextureRect:
	if _slots == null:
		return null
	return _slots.get_stage_rect(file_name)
