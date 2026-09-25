class_name ActorHandler
extends CanvasLayer
## Owns on-stage character sprites. Fades via ActorAnimator + ActorTransitionId.


const LAYER_ORDER: int = -50

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _animator: ActorAnimator
var _stage: Dictionary[StringName, TextureRect] = {}
var _busy: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_animator = ActorAnimator.new(self)
	_ref.setup(self, Enums.RefObjectName.ACTOR_HANDLER)
	_ref.register_ref()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	clear()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func play_transition(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	transition_id: Enums.ActorTransitionId,
	duration: float = -1.0,
	zoom: float = 1.0,
) -> void:
	if _busy:
		push_error("ActorHandler.play_transition: already running; ignoring.")
		return
	if file_name == &"":
		push_error("ActorHandler.play_transition: file_name is empty")
		return
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error("ActorHandler.play_transition: transition_id is NONE")
		return
	var use_duration: float = duration
	if use_duration < 0.0:
		use_duration = ActorAnimator.DEFAULT_DURATION
	_busy = true
	var job_token: CancellationToken = _cancelable.create_linked_token()
	match transition_id:
		Enums.ActorTransitionId.FADE_IN:
			await _fade_in(file_name, texture, slot, use_duration, zoom, job_token)
		Enums.ActorTransitionId.FADE_OUT:
			await _fade_out(file_name, use_duration, job_token)
		_:
			push_error("ActorHandler.play_transition: unsupported id %s" % transition_id)
	_busy = false


func clear() -> void:
	if _animator != null:
		_animator.stop()
	_busy = false
	var rects: Array[TextureRect] = []
	for file_name: StringName in _stage.keys():
		rects.append(_stage[file_name])
	_stage.clear()
	for rect: TextureRect in rects:
		if is_instance_valid(rect):
			rect.queue_free()


func is_on_stage(file_name: StringName) -> bool:
	if not _stage.has(file_name):
		return false
	return is_instance_valid(_stage[file_name])


func get_on_stage_count() -> int:
	return _stage.size()


func get_stage_rect(file_name: StringName) -> TextureRect:
	if not is_on_stage(file_name):
		return null
	return _stage[file_name]


func _fade_in(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	duration: float,
	zoom: float,
	job_token: CancellationToken,
) -> void:
	if texture == null:
		push_error("ActorHandler._fade_in: texture is null for %s" % file_name)
		return
	if slot == Enums.ActorSlot.NONE:
		push_error("ActorHandler._fade_in: slot is NONE for %s" % file_name)
		return
	if zoom <= 0.0:
		push_error("ActorHandler._fade_in: zoom must be > 0 (got %s)" % zoom)
		return
	if job_token != null and job_token.is_cancellation_requested():
		return
	var rect: TextureRect = _ensure_rect(file_name)
	rect.texture = texture
	_layout_rect(rect, slot, zoom)
	await _animator.play_fade_in(rect, duration)


func _fade_out(file_name: StringName, duration: float, job_token: CancellationToken) -> void:
	if job_token != null and job_token.is_cancellation_requested():
		return
	if not _stage.has(file_name):
		push_error("ActorHandler._fade_out: %s is not on stage" % file_name)
		return
	var rect: TextureRect = _stage[file_name]
	if not is_instance_valid(rect):
		_stage.erase(file_name)
		push_error("ActorHandler._fade_out: %s rect invalid" % file_name)
		return
	var completed: bool = await _animator.play_fade_out(rect, duration)
	if job_token != null and job_token.is_cancellation_requested():
		return
	if completed and _stage.has(file_name) and _stage[file_name] == rect:
		_stage.erase(file_name)
		rect.queue_free()


func _ensure_rect(file_name: StringName) -> TextureRect:
	if _stage.has(file_name):
		var existing: TextureRect = _stage[file_name]
		if is_instance_valid(existing):
			return existing
		_stage.erase(file_name)
	var rect := TextureRect.new()
	rect.name = String(file_name).get_basename()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Layout helper already picked an aspect-correct size; scale texture to fill it.
	# STRETCH_KEEP would draw native pixels at the top-left and leave empty space below (hover look).
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(rect)
	_stage[file_name] = rect
	return rect


func _layout_rect(rect: TextureRect, slot: Enums.ActorSlot, zoom: float) -> void:
	var texture: Texture2D = rect.texture
	if texture == null:
		return
	var viewport_size: Vector2 = ActorLayoutHelper.DEFAULT_VIEWPORT
	var viewport: Viewport = get_viewport()
	if viewport != null:
		var visible_size: Vector2 = viewport.get_visible_rect().size
		if visible_size.x > 0.0 and visible_size.y > 0.0:
			viewport_size = visible_size
	var laid_out: Rect2 = ActorLayoutHelper.layout_rect(
		viewport_size,
		slot,
		texture.get_size(),
		zoom,
	)
	if laid_out.size.x <= 0.0 or laid_out.size.y <= 0.0:
		push_error("ActorHandler._layout_rect: layout failed for %s" % rect.name)
		return
	rect.position = laid_out.position
	rect.size = laid_out.size
