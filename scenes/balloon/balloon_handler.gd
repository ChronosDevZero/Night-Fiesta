class_name BalloonHandler
extends CanvasLayer
## Main gateway for Night Fiesta balloon UI elements (Dialogue Manager HUD).


@export var dialogue_resource: DialogueResource
@export var start_from_cue: String = ""

@onready var balloon: Control = %Balloon
@onready var balloon_dialogue_box: BalloonDialogueBox = %DialogueBox
@onready var balloon_choices: BalloonChoices = %ChoicesHost

enum _LineContinueKind {
	CHOICES,
	TIMED,
	WAIT_FOR_INPUT,
}

signal line_typed(speaker: String, body: String, voice: StringName, volume_db: float)
signal choice_committed(options: PackedStringArray, chosen_index: int)
## VO from a choice `do run` that played before an NPC reply — bind to last log choice row.
signal choice_voice_bound(voice: StringName, volume_db: float)
## Current Dialogue Manager line id (for save bookmark). Empty if none.
signal line_id_reached(line_id: String)
## Fired once when the conversation reaches END (before close animation).
signal conversation_finished


var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var _cancelable := CancelableObject.new()
var _animator: BalloonAnimator
var _is_closing: bool = false
var _presentation_frozen: bool = false
var _accepting_choice: bool = false
var _pending_choices: bool = false
var _ref_request: RefRequestRegistration
var _director: SceneDirector
var _settings_service: SettingsService
var _catchup: BalloonCatchupController
var _log_bridge: BalloonLogBridge
var _input_router: BalloonInputRouter

var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			_apply_dialogue_line()
		else:
			dialogue_line = value
			_begin_close()
	get:
		return dialogue_line


func bind_scene_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func cancel_object_token() -> void:
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
		return
	_on_cancelled()


func _on_cancelled() -> void:
	# Do not flush: save/quit leaves the bookmark on this line. Committing it here
	# would duplicate when the player continues and advances again.
	if _log_bridge != null:
		_log_bridge.clear()
	_stop_dialogue_vo()
	_dispose_director_request()
	_disconnect_settings()
	if _input_router != null:
		_input_router.teardown()
	if is_inside_tree():
		queue_free()


func _ready() -> void:
	_animator = BalloonAnimator.new(balloon_dialogue_box, balloon_choices)
	_catchup = BalloonCatchupController.new(self)
	_log_bridge = BalloonLogBridge.new(self)
	_input_router = BalloonInputRouter.new(self)
	_canvas_items_init()
	_input_router.register()
	_cancelable.ensure_bound(_on_cancelled)
	_ensure_director()
	_bind_settings()


func _canvas_items_init() -> void:
	balloon_dialogue_box.hide_immediate()
	balloon_choices.hide_immediate()
	balloon.hide()


func _exit_tree() -> void:
	_disconnect_settings()
	_dispose_director_request()
	if _input_router != null:
		_input_router.teardown()


func _bind_settings() -> void:
	_settings_service = ServicesManager.get_service(Enums.ServiceType.SETTINGS) as SettingsService
	if _settings_service == null:
		push_error("BalloonHandler: SettingsService is not registered")
		return
	if not _settings_service.settings_committed.is_connected(_on_settings_committed):
		_settings_service.settings_committed.connect(_on_settings_committed)
	apply_settings(_settings_service.get_committed())


func _disconnect_settings() -> void:
	if _settings_service == null:
		return
	if _settings_service.settings_committed.is_connected(_on_settings_committed):
		_settings_service.settings_committed.disconnect(_on_settings_committed)
	_settings_service = null


func _on_settings_committed() -> void:
	if _settings_service == null:
		return
	apply_settings(_settings_service.get_committed())


func apply_settings(values: SettingsValues) -> void:
	if values == null:
		return
	if balloon_dialogue_box != null:
		balloon_dialogue_box.apply_settings(values)
	if balloon_choices != null:
		balloon_choices.apply_settings(values)


func start(
	with_dialogue_resource: DialogueResource = null,
	cue: String = "",
	extra_game_states: Array = []
) -> void:
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if dialogue_resource == null:
		push_error("BalloonHandler.start: dialogue is null")
		return
	_ensure_director()
	# Dialogue Manager game states: balloon + extras (GameState, Director for `do run`, etc.).
	temporary_game_states = [self] + extra_game_states
	_bind_director_from_game_states()
	is_waiting_for_input = false
	_is_closing = false
	var catchup_on: bool = _catchup != null and _catchup.is_active()
	_set_input_blocked(catchup_on)
	_set_confirm_enabled(not catchup_on)
	_set_choice_accept_enabled(false)
	_accepting_choice = false
	_pending_choices = false
	if not cue.is_empty():
		start_from_cue = cue
	show()
	balloon.show()
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_cue, temporary_game_states)


## Mid-load: auto-advance under black until [param target_line_id], then hand control back.
func start_catchup(
	with_dialogue_resource: DialogueResource,
	cue: String,
	extra_game_states: Array,
	target_line_id: String,
	choice_indices: Array[int],
	choice_cursor: int,
) -> void:
	if _catchup == null:
		_catchup = BalloonCatchupController.new(self)
	_catchup.begin(target_line_id, choice_indices, choice_cursor)
	await start(with_dialogue_resource, cue, extra_game_states)


func _bind_director_from_game_states() -> void:
	if _director != null and is_instance_valid(_director):
		return
	for state: Variant in temporary_game_states:
		var as_dir: SceneDirector = state as SceneDirector
		if as_dir != null:
			_director = as_dir
			return


func set_input_blocked(blocked: bool) -> void:
	_set_input_blocked(blocked)

func set_presentation_frozen(frozen: bool) -> void:
	_presentation_frozen = frozen
	var mode: Node.ProcessMode = (
		Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	)
	balloon_dialogue_box.process_mode = mode
	balloon_choices.process_mode = mode

func get_hud_root() -> Control:
	return balloon


## Instruction gap: hide dialogue box without advancing the line.
func play_box_out() -> void:
	if _animator == null:
		return
	balloon_dialogue_box.clear_text()
	await _animator.play_dialogue_box_out()


## Instruction gap: show dialogue box again.
func play_box_in() -> void:
	if _animator == null:
		return
	await _animator.play_dialogue_box_in()


func _set_input_blocked(blocked: bool) -> void:
	if _input_router != null:
		_input_router.set_blocked(blocked)

func _set_confirm_enabled(enabled: bool) -> void:
	if _input_router != null:
		_input_router.set_confirm_enabled(enabled)

func _set_choice_accept_enabled(enabled: bool) -> void:
	if _input_router != null:
		_input_router.set_choice_accept_enabled(enabled)

func _apply_dialogue_line() -> void:
	is_waiting_for_input = false
	_pending_choices = false
	_set_confirm_enabled(false)
	_set_choice_accept_enabled(false)
	_emit_line_id_reached()
	if _catchup != null and await _catchup.handle_line_applied():
		return
	_sync_dialogue_vo_for_line()
	if _log_bridge != null:
		_log_bridge.queue_from_current_line()
	balloon_dialogue_box.set_speaker(dialogue_line.character)
	balloon_dialogue_box.prepare_line(dialogue_line)

	if balloon_choices.is_open:
		await _animator.play_choices_out()
	else:
		balloon_choices.hide_immediate()
	balloon_choices.set_responses(dialogue_line.responses)

	var has_text: bool = not dialogue_line.text.strip_edges().is_empty()
	var choice_only: bool = dialogue_line.responses.size() > 0 and not has_text
	if not balloon_dialogue_box.is_open and not choice_only:
		await _animator.play_dialogue_box_in()

	if not choice_only:
		_set_confirm_enabled(true)
	await balloon_dialogue_box.present_text()
	await _continue_after_typing()


func get_scene_director() -> SceneDirector:
	return _director


func get_sound_helper_for_log() -> SoundCueHelper:
	return _get_sound_helper()


func stop_dialogue_vo_for_catchup() -> void:
	_stop_dialogue_vo()


func emit_catchup_choice_committed(response: DialogueResponse) -> void:
	_emit_choice_committed(response)


func emit_line_typed(
	speaker: String,
	body: String,
	voice: StringName,
	volume_db: float,
) -> void:
	line_typed.emit(speaker, body, voice, volume_db)


func emit_choice_voice_bound(voice: StringName, volume_db: float) -> void:
	choice_voice_bound.emit(voice, volume_db)


func _sync_dialogue_vo_for_line() -> void:
	# Instruction VO (`do run("[sound] [play] [voice] …")`) already started during
	# get_next_dialogue_line mutations. Do not stop here or we kill that play.
	# Cut previous VO in next() before fetching the following line.
	if _catchup != null and _catchup.is_active():
		return
	if dialogue_line == null or not dialogue_line.has_tag("voice"):
		return
	_stop_dialogue_vo()
	var voice_name: String = dialogue_line.get_tag_value("voice")
	if voice_name.is_empty():
		push_error("BalloonHandler: #voice tag is empty")
		return
	var helper: SoundCueHelper = _get_sound_helper()
	if helper == null:
		return
	helper.play_dialogue_vo(StringName(voice_name))

func _stop_dialogue_vo() -> void:
	var helper: SoundCueHelper = _get_sound_helper()
	if helper == null:
		return
	helper.stop_dialogue_vo()


func _get_sound_helper() -> SoundCueHelper:
	_ensure_director()
	if _director == null:
		return null
	return _director.get_sound_helper()


func _ensure_director() -> void:
	if _director != null and is_instance_valid(_director):
		return
	if _ref_request != null:
		return
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		push_error("BalloonHandler: ObjectCollectionService missing")
		return
	var host: Variant = self
	if _cancelable.object_token != null:
		host = _cancelable.object_token
	var needs: Dictionary = {
		Enums.RefObjectName.DIRECTOR: _on_ref_director,
	}
	_ref_request = service.request(needs, host)


func _on_ref_director(obj: Object) -> void:
	_director = obj as SceneDirector


func _dispose_director_request() -> void:
	if _ref_request != null:
		_ref_request = _ref_request.dispose()
	_director = null


func _emit_line_id_reached() -> void:
	if dialogue_line == null:
		return
	line_id_reached.emit(str(dialogue_line.id))


func _continue_after_typing() -> void:
	match _line_continue_kind(dialogue_line):
		_LineContinueKind.CHOICES:
			await _continue_choices()
		_LineContinueKind.TIMED:
			await _continue_timed()
		_LineContinueKind.WAIT_FOR_INPUT:
			_continue_wait_for_input()


func _line_continue_kind(line: DialogueLine) -> _LineContinueKind:
	if line.responses.size() > 0:
		return _LineContinueKind.CHOICES
	if line.time != "":
		return _LineContinueKind.TIMED
	return _LineContinueKind.WAIT_FOR_INPUT


func _continue_choices() -> void:
	if dialogue_line.text.strip_edges().is_empty():
		await _reveal_choices()
		return
	_pending_choices = true
	_continue_wait_for_input()

func _reveal_choices() -> void:
	_set_confirm_enabled(false)
	_set_choice_accept_enabled(false)
	balloon_dialogue_box.release_gui_focus()
	balloon_dialogue_box.clear_text()
	if balloon_dialogue_box.is_open:
		await _animator.play_dialogue_box_out()
	await _animator.play_choices_in()
	balloon_choices.focus_first()
	_set_choice_accept_enabled(true)

func _continue_timed() -> void:
	var wait_sec: float = (
		dialogue_line.text.length() * 0.02
		if dialogue_line.time == "auto"
		else dialogue_line.time.to_float()
	)
	var elapsed: float = 0.0
	while elapsed < wait_sec:
		await get_tree().process_frame
		if not _presentation_frozen:
			elapsed += get_process_delta_time()
	next(dialogue_line.next_id)

func _continue_wait_for_input() -> void:
	is_waiting_for_input = true
	balloon_dialogue_box.show_continue_icon()


func next(next_id: String) -> void:
	# Log the line we're leaving, then cut VO before mutations of the next line.
	if _log_bridge != null:
		_log_bridge.flush()
	_stop_dialogue_vo()
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)


func _begin_close() -> void:
	if _is_closing:
		return
	_is_closing = true
	if _log_bridge != null:
		_log_bridge.flush()
	_stop_dialogue_vo()
	conversation_finished.emit()
	_pending_choices = false
	_set_choice_accept_enabled(false)
	_set_confirm_enabled(false)
	_set_input_blocked(true)
	_close_sequence()

func _close_sequence() -> void:
	is_waiting_for_input = false
	balloon_dialogue_box.hide_continue_icon()
	if balloon_choices.is_open:
		await _animator.play_choices_out()
	if balloon_dialogue_box.is_open:
		await _animator.play_dialogue_box_out()
	balloon.hide()
	queue_free()


func is_hud_animating() -> bool:
	return balloon_dialogue_box.is_animating() or balloon_choices.is_animating()


func is_accepting_choice() -> bool:
	return _accepting_choice


## Returns true if pending choices were consumed (caller should reveal choices).
func consume_pending_choices() -> bool:
	if not _pending_choices:
		return false
	_pending_choices = false
	if _log_bridge != null:
		_log_bridge.flush()
	return true


func reveal_choices_after_confirm() -> void:
	await _reveal_choices()


func accept_player_choice(response: DialogueResponse) -> void:
	await _accept_choice(response)


func _accept_choice(response: DialogueResponse) -> void:
	if response == null or _accepting_choice:
		return
	_accepting_choice = true
	_set_choice_accept_enabled(false)
	_set_confirm_enabled(false)
	if _catchup == null or not _catchup.is_active():
		UiSfxPlayer.play(&"sfx_choice_select.wav")
	_emit_choice_committed(response)
	if _director != null:
		_director.request_save()
	if balloon_choices.is_open:
		await _animator.play_choices_out()
	_accepting_choice = false
	next(response.next_id)


func _emit_choice_committed(response: DialogueResponse) -> void:
	if dialogue_line == null:
		return
	var options := PackedStringArray()
	var chosen_index: int = -1
	for i: int in dialogue_line.responses.size():
		var row: DialogueResponse = dialogue_line.responses[i] as DialogueResponse
		if row == null:
			continue
		options.append(row.text)
		if row == response:
			chosen_index = options.size() - 1
	if options.is_empty() or chosen_index < 0:
		push_error("BalloonHandler: choice_committed missing options or index")
		return
	choice_committed.emit(options, chosen_index)


func _on_responses_menu_response_selected(_response: DialogueResponse) -> void:
	push_error("BalloonHandler: addon response_selected fired; accept should be InputService-only")
