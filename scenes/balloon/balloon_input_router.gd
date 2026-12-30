class_name BalloonInputRouter
extends RefCounted
## Balloon confirm / choice-accept registration, enable flags, and hit-test routing.


const ACTION_CONFIRM: StringName = &"dialogue_confirm"
const ACTION_CHOICE_ACCEPT: StringName = &"dialogue_choice_accept"

var _host: BalloonHandler
var _session: OverlayInputSession


func _init(host: BalloonHandler) -> void:
	_host = host
	_session = OverlayInputSession.new(host)


func register() -> void:
	if _host == null:
		return
	var service: InputService = _session.ensure_service()
	if service == null:
		push_error("BalloonInputRouter: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.ENTER,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
	]
	var configs: Array[InputActionConfig] = [
		service.make_input_config(
			ACTION_CONFIRM,
			kinds,
			_on_dialogue_confirm,
			0,
			true,
			false,
		),
		service.make_input_config(
			ACTION_CHOICE_ACCEPT,
			kinds,
			_on_dialogue_choice_accept,
			0,
			false,
			false,
		),
	]
	var registrar_id := StringName("balloon_%d" % _host.get_instance_id())
	_session.register(registrar_id, configs)


func teardown() -> void:
	_session.teardown()


func set_blocked(blocked: bool) -> void:
	var service: InputService = _session.get_input_service()
	var registrar: InputRegistrar = _session.get_registrar()
	if service == null or registrar == null:
		return
	service.set_registrar_blocked(registrar, blocked)
	if _host != null and _host.balloon_choices != null:
		_host.balloon_choices.set_chrome_muted(blocked and _host.balloon_choices.is_open)


func set_confirm_enabled(enabled: bool) -> void:
	_set_action_enabled(ACTION_CONFIRM, enabled)


func set_choice_accept_enabled(enabled: bool) -> void:
	_set_action_enabled(ACTION_CHOICE_ACCEPT, enabled)


func _set_action_enabled(action_id: StringName, enabled: bool) -> void:
	var registrar: InputRegistrar = _session.get_registrar()
	if registrar == null:
		return
	var action: InputAction = registrar.get_input_action(action_id)
	if action == null:
		return
	action.enabled = enabled


func _on_dialogue_confirm(inputs: Dictionary) -> void:
	if _host == null or _host.is_hud_animating():
		return
	if not _confirm_fired(inputs):
		return
	if _host.balloon_dialogue_box.is_typing():
		_host.balloon_dialogue_box.skip_typing()
		return
	if not _host.is_waiting_for_input:
		return
	_host.is_waiting_for_input = false
	_host.balloon_dialogue_box.hide_continue_icon()
	if _host.consume_pending_choices():
		await _host.reveal_choices_after_confirm()
		return
	UiSfxPlayer.play_dialogue_advance()
	_host.next(_host.dialogue_line.next_id)


func _confirm_fired(inputs: Dictionary) -> bool:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		return true
	return _dialogue_box_clicked(inputs)


func _dialogue_box_clicked(inputs: Dictionary) -> bool:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return false
	var box: BalloonDialogueBox = _host.balloon_dialogue_box
	if box == null or not box.is_open or not box.visible:
		return false
	var mouse_pos: Vector2 = InputValue.vector2_from_dict(
		inputs,
		Enums.InputKind.MOUSE_POSITION
	)
	return box.get_global_rect().has_point(mouse_pos)


func _on_dialogue_choice_accept(inputs: Dictionary) -> void:
	if _host == null or _host.is_hud_animating():
		return
	if not _host.balloon_choices.is_open or _host.is_accepting_choice():
		return
	var response: DialogueResponse = _choice_response_from_inputs(inputs)
	if response == null:
		return
	await _host.accept_player_choice(response)


func _choice_response_from_inputs(inputs: Dictionary) -> DialogueResponse:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		return _host.balloon_choices.get_focused_response()
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return null
	var mouse_pos: Vector2 = InputValue.vector2_from_dict(
		inputs,
		Enums.InputKind.MOUSE_POSITION
	)
	return _host.balloon_choices.get_response_at_point(mouse_pos)
