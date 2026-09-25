class_name BalloonHandler
extends CanvasLayer
## Main gateway for Night Fiesta balloon UI elements (Dialogue Manager HUD).


@export var dialogue_resource: DialogueResource
@export var start_from_cue: String = ""

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var balloon: Control = %Balloon
@onready var balloon_dialogue_box: BalloonDialogueBox = %DialogueBox
@onready var balloon_choices: BalloonChoices = %ChoicesHost

enum _LineContinueKind {
	VOICE,
	CHOICES,
	TIMED,
	WAIT_FOR_INPUT,
}

const _ACTION_DIALOGUE_CONFIRM: StringName = &"dialogue_confirm"
const _ACTION_DIALOGUE_CHOICE_ACCEPT: StringName = &"dialogue_choice_accept"

signal line_typed(speaker: String, body: String)
signal choice_committed(options: PackedStringArray, chosen_index: int)
## Fired once when the conversation reaches END (before close animation).
signal conversation_finished


var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var _cancelable := CancelableObject.new()
var _animator: BalloonAnimator
var _is_closing: bool = false
var _presentation_frozen: bool = false
var _input_service: InputService
var _input_registrar: InputRegistrar
var _accepting_choice: bool = false
var _pending_choices: bool = false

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
	_unregister_input()
	if is_inside_tree():
		queue_free()


func _ready() -> void:
	_animator = BalloonAnimator.new(balloon_dialogue_box, balloon_choices)
	_canvas_items_init()
	_register_input()
	_cancelable.ensure_bound(_on_cancelled)

func _canvas_items_init() -> void:
	balloon_dialogue_box.hide_immediate()
	balloon_choices.hide_immediate()
	balloon.hide()

func _register_input() -> void:
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	if _input_service == null:
		push_error("BalloonHandler: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.ENTER,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
	]
	var configs: Array[InputActionConfig] = [
		_input_service.make_input_config(
			_ACTION_DIALOGUE_CONFIRM,
			kinds,
			_on_dialogue_confirm,
			0,
			true,
			false,
		),
		_input_service.make_input_config(
			_ACTION_DIALOGUE_CHOICE_ACCEPT,
			kinds,
			_on_dialogue_choice_accept,
			0,
			false,
			false,
		),
	]
	var registrar_id := StringName("balloon_%d" % get_instance_id())
	_input_registrar = _input_service.create_registrar(registrar_id, configs, self)


func _exit_tree() -> void:
	_unregister_input()

func _unregister_input() -> void:
	if _input_service == null or _input_registrar == null:
		_input_service = null
		_input_registrar = null
		return
	_input_service.unregister_consumer(_input_registrar)
	_input_service = null
	_input_registrar = null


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
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false
	_is_closing = false
	_set_input_blocked(false)
	_set_confirm_enabled(true)
	_set_choice_accept_enabled(false)
	_accepting_choice = false
	_pending_choices = false
	if not cue.is_empty():
		start_from_cue = cue
	show()
	balloon.show()
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_cue, temporary_game_states)

func set_input_blocked(blocked: bool) -> void:
	_set_input_blocked(blocked)

func set_presentation_frozen(frozen: bool) -> void:
	_presentation_frozen = frozen
	var mode: Node.ProcessMode = (
		Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	)
	balloon_dialogue_box.process_mode = mode
	balloon_choices.process_mode = mode
	audio_stream_player.process_mode = mode

func get_hud_root() -> Control:
	return balloon

func _set_input_blocked(blocked: bool) -> void:
	if _input_service == null or _input_registrar == null:
		return
	_input_service.set_registrar_blocked(_input_registrar, blocked)
	balloon_choices.set_chrome_muted(blocked and balloon_choices.is_open)

func _set_confirm_enabled(enabled: bool) -> void:
	_set_action_enabled(_ACTION_DIALOGUE_CONFIRM, enabled)

func _set_choice_accept_enabled(enabled: bool) -> void:
	_set_action_enabled(_ACTION_DIALOGUE_CHOICE_ACCEPT, enabled)

func _set_action_enabled(action_id: StringName, enabled: bool) -> void:
	if _input_registrar == null:
		return
	var action: InputAction = _input_registrar.get_input_action(action_id)
	if action == null:
		return
	action.enabled = enabled

func _apply_dialogue_line() -> void:
	is_waiting_for_input = false
	_pending_choices = false
	_set_confirm_enabled(false)
	_set_choice_accept_enabled(false)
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
	if has_text:
		_emit_line_typed()
	await _continue_after_typing()

func _emit_line_typed() -> void:
	if dialogue_line == null:
		return
	line_typed.emit(dialogue_line.character, dialogue_line.text)

func _continue_after_typing() -> void:
	match _line_continue_kind(dialogue_line):
		_LineContinueKind.VOICE:
			await _continue_voice()
		_LineContinueKind.CHOICES:
			await _continue_choices()
		_LineContinueKind.TIMED:
			await _continue_timed()
		_LineContinueKind.WAIT_FOR_INPUT:
			_continue_wait_for_input()

func _line_continue_kind(line: DialogueLine) -> _LineContinueKind:
	if line.has_tag("voice"):
		return _LineContinueKind.VOICE
	if line.responses.size() > 0:
		return _LineContinueKind.CHOICES
	if line.time != "":
		return _LineContinueKind.TIMED
	return _LineContinueKind.WAIT_FOR_INPUT

func _continue_voice() -> void:
	audio_stream_player.stream = load(dialogue_line.get_tag_value("voice"))
	audio_stream_player.play()
	await audio_stream_player.finished
	next(dialogue_line.next_id)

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
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)


func _begin_close() -> void:
	if _is_closing:
		return
	_is_closing = true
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


func _on_dialogue_confirm(inputs: Dictionary) -> void:
	if _is_hud_animating():
		return
	if not _dialogue_confirm_fired(inputs):
		return
	if balloon_dialogue_box.is_typing():
		balloon_dialogue_box.skip_typing()
		return
	if not is_waiting_for_input:
		return
	is_waiting_for_input = false
	balloon_dialogue_box.hide_continue_icon()
	if _pending_choices:
		_pending_choices = false
		await _reveal_choices()
		return
	next(dialogue_line.next_id)

func _dialogue_confirm_fired(inputs: Dictionary) -> bool:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		return true
	return _dialogue_box_clicked(inputs)

func _dialogue_box_clicked(inputs: Dictionary) -> bool:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return false
	if not balloon_dialogue_box.is_open or not balloon_dialogue_box.visible:
		return false
	var mouse_pos: Vector2 = InputValue.vector2_from_dict(
		inputs,
		Enums.InputKind.MOUSE_POSITION
	)
	return balloon_dialogue_box.get_global_rect().has_point(mouse_pos)


func _on_dialogue_choice_accept(inputs: Dictionary) -> void:
	if _is_hud_animating():
		return
	if not balloon_choices.is_open or _accepting_choice:
		return
	var response: DialogueResponse = _choice_response_from_inputs(inputs)
	if response == null:
		return
	_accept_choice(response)

func _choice_response_from_inputs(inputs: Dictionary) -> DialogueResponse:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		return balloon_choices.get_focused_response()
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return null
	var mouse_pos: Vector2 = InputValue.vector2_from_dict(
		inputs,
		Enums.InputKind.MOUSE_POSITION
	)
	return balloon_choices.get_response_at_point(mouse_pos)

func _accept_choice(response: DialogueResponse) -> void:
	if response == null or _accepting_choice:
		return
	_accepting_choice = true
	_set_choice_accept_enabled(false)
	_set_confirm_enabled(false)
	_emit_choice_committed(response)
	if balloon_choices.is_open:
		await _animator.play_choices_out()
	_accepting_choice = false
	next(response.next_id)

func _is_hud_animating() -> bool:
	return balloon_dialogue_box.is_animating() or balloon_choices.is_animating()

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
