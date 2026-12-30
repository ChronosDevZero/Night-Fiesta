class_name DialogueRunner
extends Node

## Gateway for playing DialogueResources through the balloon pipeline.


const _DRIVE_TIMEOUT_SEC: float = 20.0
const _AFTER_PULSE_SEC: float = 2.5
const _BALLOON_SCENE: PackedScene = preload("res://scenes/balloon/balloon_handler.tscn")

signal dialogue_finished(resource: DialogueResource)

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _log_handler: LogHandler
var _dialogue_bookmark: DialogueBookmark
var _balloon: BalloonHandler
var _busy: bool = false
var _abort_requested: bool = false


func _ready() -> void:
	_ref.setup(self, Enums.RefObjectName.DIALOGUE_RUNNER)
	_ref.register_ref()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


func get_object_token() -> CancellationToken:
	return _cancelable.object_token


func get_balloon() -> BalloonHandler:
	if _balloon != null and is_instance_valid(_balloon):
		return _balloon
	return null


func set_log_handler(p_log_handler: LogHandler) -> void:
	_log_handler = p_log_handler


func set_dialogue_bookmark(bookmark: DialogueBookmark) -> void:
	_dialogue_bookmark = bookmark


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	abort()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func play(
	resource: DialogueResource,
	cue: String,
	extra_game_states: Array = [],
) -> void:
	await _play_internal(resource, cue, extra_game_states, false, "", [], 0)


## Mid-load catch-up: instant-skip lines until [param target_line_id], replaying saved choices.
func play_catchup(
	resource: DialogueResource,
	cue: String,
	extra_game_states: Array,
	target_line_id: String,
	choice_indices: Array[int],
	choice_cursor: int,
) -> void:
	await _play_internal(
		resource,
		cue,
		extra_game_states,
		true,
		target_line_id,
		choice_indices,
		choice_cursor,
	)


func _play_internal(
	resource: DialogueResource,
	cue: String,
	extra_game_states: Array,
	catchup: bool,
	target_line_id: String,
	choice_indices: Array[int],
	choice_cursor: int,
) -> void:
	if _busy:
		push_error("DialogueRunner.play: already running; ignoring.")
		return
	if _log_handler == null:
		push_error("DialogueRunner.play: log_handler is null")
		return
	if resource == null:
		push_error("DialogueRunner.play: resource is null.")
		return
	if cue.is_empty():
		push_error("DialogueRunner.play: cue is empty.")
		return
	_busy = true
	_abort_requested = false
	var job_token: CancellationToken = _cancelable.create_linked_token()
	var ended: Array = [false]
	var balloon: BalloonHandler = _make_balloon()
	if balloon == null:
		_busy = false
		return
	# Connect before start() so an immediate END cannot race past the listener.
	var on_finished := func() -> void:
		ended[0] = true
	balloon.conversation_finished.connect(on_finished, CONNECT_ONE_SHOT)
	_bind_balloon_to_log(balloon)
	_bind_balloon_to_bookmark(balloon)
	DialogueManager.dialogue_started.emit(resource)
	if catchup:
		balloon.start_catchup(
			resource,
			cue,
			extra_game_states,
			target_line_id,
			choice_indices,
			choice_cursor,
		)
	else:
		balloon.start(resource, cue, extra_game_states)
	if DisplayServer.get_name() == "headless" and not catchup:
		await _drive_headless(balloon)
	while not ended[0]:
		if _abort_requested or job_token.is_cancellation_requested():
			break
		if not is_instance_valid(balloon):
			break
		await get_tree().process_frame
	if (
		is_instance_valid(balloon)
		and balloon.conversation_finished.is_connected(on_finished)
	):
		balloon.conversation_finished.disconnect(on_finished)
	_busy = false
	_abort_requested = false
	_balloon = null
	if not ended[0]:
		return
	dialogue_finished.emit(resource)


func _make_balloon() -> BalloonHandler:
	var balloon_node: Node = _BALLOON_SCENE.instantiate()
	var balloon: BalloonHandler = balloon_node as BalloonHandler
	if balloon == null:
		push_error("DialogueRunner.play: balloon is not BalloonHandler")
		if balloon_node != null:
			balloon_node.free()
		return null
	balloon.bind_scene_token(_cancelable.object_token)
	_balloon = balloon
	add_child(balloon)
	return balloon


## Force-end in-flight dialogue (god-mode cancel). Unblocks play() await.
func abort() -> void:
	if not _busy and _balloon == null:
		return
	_abort_requested = true
	var balloon: BalloonHandler = get_balloon()
	if balloon != null:
		if balloon.has_method(&"cancel_object_token"):
			balloon.cancel_object_token()
		elif is_instance_valid(balloon):
			balloon.queue_free()
	_balloon = null


func _bind_balloon_to_log(balloon: BalloonHandler) -> void:
	if _log_handler == null:
		return
	if not balloon.line_typed.is_connected(_log_handler.append_line):
		balloon.line_typed.connect(_log_handler.append_line)
	if not balloon.choice_committed.is_connected(_log_handler.append_choice_set):
		balloon.choice_committed.connect(_log_handler.append_choice_set)
	if not balloon.choice_voice_bound.is_connected(_log_handler.bind_voice_to_last_choice):
		balloon.choice_voice_bound.connect(_log_handler.bind_voice_to_last_choice)


func _bind_balloon_to_bookmark(balloon: BalloonHandler) -> void:
	if _dialogue_bookmark == null:
		return
	if not balloon.line_id_reached.is_connected(_on_balloon_line_id):
		balloon.line_id_reached.connect(_on_balloon_line_id)
	if not balloon.choice_committed.is_connected(_on_balloon_choice_committed):
		balloon.choice_committed.connect(_on_balloon_choice_committed)


func _on_balloon_line_id(line_id: String) -> void:
	if _dialogue_bookmark == null:
		return
	_dialogue_bookmark.set_line_id(line_id)


func _on_balloon_choice_committed(_options: PackedStringArray, chosen_index: int) -> void:
	if _dialogue_bookmark == null:
		return
	_dialogue_bookmark.append_choice_index(chosen_index)


func _drive_headless(balloon: BalloonHandler) -> void:
	var input_service: InputService = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	if input_service == null:
		push_error("DialogueRunner: InputService missing (headless)")
		get_tree().quit(1)
		return
	while is_instance_valid(balloon) and not balloon.is_node_ready():
		await get_tree().process_frame
	var ready_wait: float = 0.0
	while (
		ready_wait < 5.0
		and is_instance_valid(balloon)
		and (balloon.balloon == null or not balloon.balloon.visible)
	):
		await get_tree().process_frame
		ready_wait += get_process_delta_time()
	if not is_instance_valid(balloon) or balloon.balloon == null or not balloon.balloon.visible:
		push_error("DialogueRunner: balloon never shown (headless)")
		get_tree().quit(1)
		return
	var used_box_click: bool = false
	var elapsed: float = 0.0
	while elapsed < _DRIVE_TIMEOUT_SEC:
		if not is_instance_valid(balloon) or not balloon.visible:
			return
		if balloon.balloon_dialogue_box.is_typing() or balloon.is_waiting_for_input:
			if not used_box_click:
				used_box_click = true
				await _pulse_box_click(balloon)
			else:
				await _pulse_enter()
			await _wait_after_pulse(balloon)
		elif balloon.balloon_choices.is_open:
			await _pulse_enter()
			await _wait_after_pulse(balloon)
		elapsed += get_process_delta_time()
		await get_tree().process_frame
	push_error("DialogueRunner: headless drive timed out")
	get_tree().quit(1)


func _pulse_box_click(balloon: BalloonHandler) -> void:
	var box: BalloonDialogueBox = balloon.balloon_dialogue_box
	var click_pos: Vector2 = box.get_global_rect().get_center()
	balloon.get_viewport().warp_mouse(click_pos)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = click_pos
	down.global_position = click_pos
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = click_pos
	up.global_position = click_pos
	Input.parse_input_event(up)
	await get_tree().process_frame


func _pulse_enter() -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_ENTER
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_ENTER
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _wait_after_pulse(balloon: BalloonHandler) -> void:
	var was_typing: bool = balloon.balloon_dialogue_box.is_typing()
	var was_waiting: bool = balloon.is_waiting_for_input
	var was_choices: bool = balloon.balloon_choices.is_open
	var waited: float = 0.0
	while waited < _AFTER_PULSE_SEC:
		await get_tree().process_frame
		if not is_instance_valid(balloon):
			return
		waited += get_process_delta_time()
		if not balloon.visible:
			return
		var typing: bool = balloon.balloon_dialogue_box.is_typing()
		if was_typing and not typing:
			return
		if was_waiting and not balloon.is_waiting_for_input:
			return
		if was_choices and not balloon.balloon_choices.is_open:
			return
		if (not was_choices) and balloon.balloon_choices.is_open:
			return
