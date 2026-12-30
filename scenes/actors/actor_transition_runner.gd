class_name ActorTransitionRunner
extends RefCounted
## Serializes play_transition jobs: finish current, then drain the queue.


var _host: CanvasLayer
var _slots: ActorStageSlots
var _animator: ActorAnimator
var _cancelable: CancelableObject
var _busy: bool = false
## Queued play_transition jobs. Each entry is a Dictionary with request fields + completed flag.
var _queue: Array[Dictionary] = []


func _init(
	host: CanvasLayer,
	slots: ActorStageSlots,
	animator: ActorAnimator,
	cancelable: CancelableObject,
) -> void:
	_host = host
	_slots = slots
	_animator = animator
	_cancelable = cancelable


func is_busy() -> bool:
	return _busy or not _queue.is_empty()


func wait_until_idle() -> void:
	while is_busy():
		if not _host.is_inside_tree():
			return
		await _host.get_tree().process_frame


func abandon_queue() -> void:
	for request: Dictionary in _queue:
		request["completed"] = true
	_queue.clear()


func reset_busy() -> void:
	_busy = false


func play_transition(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	transition_id: Enums.ActorTransitionId,
	duration: float = -1.0,
	zoom: float = 1.0,
) -> void:
	if file_name == &"":
		push_error("ActorTransitionRunner.play_transition: file_name is empty")
		return
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error("ActorTransitionRunner.play_transition: transition_id is NONE")
		return
	var use_duration: float = duration
	if use_duration < 0.0:
		if transition_id == Enums.ActorTransitionId.EXPRESSION:
			use_duration = ActorAnimator.EXPRESSION_DURATION
		else:
			use_duration = ActorAnimator.DEFAULT_DURATION
	var request: Dictionary = {
		"file_name": file_name,
		"texture": texture,
		"slot": slot,
		"transition_id": transition_id,
		"duration": use_duration,
		"zoom": zoom,
		"completed": false,
	}
	if _busy:
		_queue.append(request)
		while not bool(request["completed"]):
			if not _host.is_inside_tree():
				return
			await _host.get_tree().process_frame
		return
	_busy = true
	await _run_request(request)
	request["completed"] = true
	while not _queue.is_empty():
		var next: Dictionary = _queue.pop_front()
		await _run_request(next)
		next["completed"] = true
	_busy = false


func _run_request(request: Dictionary) -> void:
	var job_token: CancellationToken = _cancelable.create_linked_token()
	var file_name: StringName = request["file_name"] as StringName
	var texture: Texture2D = request["texture"] as Texture2D
	var slot: Enums.ActorSlot = request["slot"] as Enums.ActorSlot
	var transition_id: Enums.ActorTransitionId = request["transition_id"] as Enums.ActorTransitionId
	var use_duration: float = float(request["duration"])
	var zoom: float = float(request["zoom"])
	match transition_id:
		Enums.ActorTransitionId.FADE_IN:
			await _fade_in(file_name, texture, slot, use_duration, zoom, job_token)
		Enums.ActorTransitionId.FADE_OUT:
			await _fade_out(file_name, use_duration, job_token)
		Enums.ActorTransitionId.EXPRESSION:
			await _expression(file_name, texture, slot, use_duration, zoom, job_token)
		_:
			push_error("ActorTransitionRunner._run_request: unsupported id %s" % transition_id)


func _fade_in(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	duration: float,
	zoom: float,
	job_token: CancellationToken,
) -> void:
	if texture == null:
		push_error("ActorTransitionRunner._fade_in: texture is null for %s" % file_name)
		return
	if slot == Enums.ActorSlot.NONE:
		push_error("ActorTransitionRunner._fade_in: slot is NONE for %s" % file_name)
		return
	if zoom <= 0.0:
		push_error("ActorTransitionRunner._fade_in: zoom must be > 0 (got %s)" % zoom)
		return
	if job_token != null and job_token.is_cancellation_requested():
		return
	var rect: TextureRect = _slots.ensure_rect(file_name)
	rect.texture = texture
	_slots.set_rect_meta(rect, slot, zoom, file_name)
	_slots.layout_rect(rect, slot, zoom)
	await _animator.play_fade_in(rect, duration)


func _fade_out(file_name: StringName, duration: float, job_token: CancellationToken) -> void:
	if job_token != null and job_token.is_cancellation_requested():
		return
	var stage_key: StringName = _slots.resolve_stage_key(file_name)
	if stage_key == &"":
		push_error("ActorTransitionRunner._fade_out: %s is not on stage" % file_name)
		return
	var rect: TextureRect = _slots.get_rect(stage_key)
	if not is_instance_valid(rect):
		_slots.erase(stage_key)
		push_error("ActorTransitionRunner._fade_out: %s rect invalid" % file_name)
		return
	var completed: bool = await _animator.play_fade_out(rect, duration)
	if job_token != null and job_token.is_cancellation_requested():
		return
	if completed and _slots.has_key(stage_key) and _slots.get_rect(stage_key) == rect:
		_slots.erase(stage_key)
		rect.queue_free()


func _expression(
	file_name: StringName,
	texture: Texture2D,
	slot: Enums.ActorSlot,
	duration: float,
	zoom: float,
	job_token: CancellationToken,
) -> void:
	if texture == null:
		push_error("ActorTransitionRunner._expression: texture is null for %s" % file_name)
		return
	if slot == Enums.ActorSlot.NONE:
		push_error("ActorTransitionRunner._expression: slot is NONE for %s" % file_name)
		return
	if job_token != null and job_token.is_cancellation_requested():
		return
	var old_file: StringName = _slots.find_file_on_slot(slot)
	if old_file == &"":
		await _fade_in(
			file_name,
			texture,
			slot,
			duration,
			zoom if zoom > 0.0 else 1.0,
			job_token,
		)
		return
	# Same expression already showing — no flicker.
	if old_file == file_name:
		return
	var old_rect: TextureRect = _slots.get_rect(old_file)
	if not is_instance_valid(old_rect):
		_slots.erase(old_file)
		await _fade_in(
			file_name,
			texture,
			slot,
			duration,
			zoom if zoom > 0.0 else 1.0,
			job_token,
		)
		return
	var old_zoom: float = float(old_rect.get_meta(ActorStageSlots.META_ZOOM, 1.0))
	var use_zoom: float = zoom if zoom > 0.0 else old_zoom
	if use_zoom <= 0.0:
		push_error("ActorTransitionRunner._expression: zoom must be > 0 (got %s)" % use_zoom)
		return
	var base_file: StringName = old_rect.get_meta(ActorStageSlots.META_BASE, old_file) as StringName
	var new_rect: TextureRect = _slots.make_rect(file_name)
	new_rect.texture = texture
	_slots.set_rect_meta(new_rect, slot, use_zoom, base_file)
	_host.add_child(new_rect)
	_slots.put(file_name, new_rect)
	_slots.layout_rect(new_rect, slot, use_zoom)
	print(
		"[ActorTransitionRunner] expression swap %s -> %s (slot=%s zoom=%.2f)"
		% [old_file, file_name, slot, use_zoom]
	)
	var completed: bool = await _animator.play_expression_crossfade(old_rect, new_rect, duration)
	if job_token != null and job_token.is_cancellation_requested():
		return
	if not completed:
		print("[ActorTransitionRunner] expression swap incomplete; keeping both until clear")
		return
	# Animator already faded old to 0 and hid it; free only after that settle.
	if _slots.has_key(old_file) and _slots.get_rect(old_file) == old_rect:
		_slots.erase(old_file)
	if is_instance_valid(old_rect):
		old_rect.hide()
		old_rect.queue_free()
		print("[ActorTransitionRunner] expression: freed old %s" % old_file)
