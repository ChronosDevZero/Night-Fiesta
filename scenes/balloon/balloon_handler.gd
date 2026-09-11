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

var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var _animator: BalloonAnimator
var _is_closing: bool = false
var _input_service: InputService
var _input_registrar: InputRegistrar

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


func _ready() -> void:
	_animator = BalloonAnimator.new(balloon_dialogue_box, balloon_choices)
	_canvas_items_init()
	_register_input()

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
	if not cue.is_empty():
		start_from_cue = cue
	show()
	balloon.show()
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_cue, temporary_game_states)

func _set_input_blocked(blocked: bool) -> void:
	if _input_service == null or _input_registrar == null:
		return
	_input_service.set_registrar_blocked(_input_registrar, blocked)

func _set_confirm_enabled(enabled: bool) -> void:
	if _input_registrar == null:
		return
	var action: InputAction = _input_registrar.get_input_action(_ACTION_DIALOGUE_CONFIRM)
	if action == null:
		return
	action.enabled = enabled

func _apply_dialogue_line() -> void:
	is_waiting_for_input = false
	balloon_dialogue_box.set_speaker(dialogue_line.character)
	balloon_dialogue_box.prepare_line(dialogue_line)
	
	if balloon_choices.is_open:
		await _animator.play_choices_out()
	else:
		balloon_choices.hide_immediate()
	_set_confirm_enabled(true)
	balloon_choices.set_responses(dialogue_line.responses)
	
	if not balloon_dialogue_box.is_open:
		await _animator.play_dialogue_box_in()
	
	await balloon_dialogue_box.present_text()
	await _continue_after_typing()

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
	_set_confirm_enabled(false)
	balloon_dialogue_box.release_gui_focus()
	await _animator.play_choices_in()

func _continue_timed() -> void:
	var wait_sec: float = (
		dialogue_line.text.length() * 0.02
		if dialogue_line.time == "auto"
		else dialogue_line.time.to_float()
	)
	await get_tree().create_timer(wait_sec).timeout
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
	if owner == null:
		queue_free()
	else:
		hide()


func _on_dialogue_confirm(inputs: Dictionary) -> void:
	if not _dialogue_confirm_fired(inputs):
		return
	if balloon_dialogue_box.is_typing():
		balloon_dialogue_box.skip_typing()
		return
	if not is_waiting_for_input:
		return
	is_waiting_for_input = false
	balloon_dialogue_box.hide_continue_icon()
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


func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	if balloon_choices.is_open:
		await _animator.play_choices_out()
	next(response.next_id)
