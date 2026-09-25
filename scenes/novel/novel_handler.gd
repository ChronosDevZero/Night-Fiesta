class_name NovelHandler
extends Node

## VN presentation root: Background / Actors / Transition / Dialogue / Log / Pause.


@onready var background_stage: BackgroundStage = $BackgroundStage
@onready var actor_handler: ActorHandler = $ActorHandler
@onready var transition_handler: TransitionHandler = $TransitionHandler
@onready var dialogue_runner: DialogueRunner = $DialogueRunner
@onready var log_handler: LogHandler = $LogHandler
@onready var pause_menu_handler: PauseMenuHandler = $PauseMenuHandler

var _cancelable := CancelableObject.new()
var _ref_request: RefRequestRegistration
var _director: SceneDirector
var _log_push_mover: LogPushMover
var _log_effect_generation: int = 0
var _pause_effect_generation: int = 0
var _pause_block_pushed: bool = false
var _input_service: InputService


func bind_scene_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)
	_pass_object_token_to_children()


func cancel_object_token() -> void:
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
		return
	_on_cancelled()


func get_object_token() -> CancellationToken:
	return _cancelable.object_token


func _pass_object_token_to_children() -> void:
	var token: CancellationToken = _cancelable.object_token
	_bind_child_object_token(get_node_or_null("BackgroundStage"), token)
	_bind_child_object_token(get_node_or_null("ActorHandler"), token)
	_bind_child_object_token(get_node_or_null("TransitionHandler"), token)
	_bind_child_object_token(get_node_or_null("DialogueRunner"), token)
	_bind_child_object_token(get_node_or_null("LogHandler"), token)
	_bind_child_object_token(get_node_or_null("PauseMenuHandler"), token)


func _bind_child_object_token(child: Node, token: CancellationToken) -> void:
	if child == null:
		return
	if not child.has_method(&"bind_object_token"):
		push_error("NovelHandler: %s missing bind_object_token" % child.name)
		return
	child.call(&"bind_object_token", token)


func _ready() -> void:
	dialogue_runner.set_log_handler(log_handler)
	transition_handler.set_covered(true)
	_log_push_mover = LogPushMover.new(self)
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	_wire_log()
	_wire_pause()
	_request_director()
	# Spawner binds before add_child (fans out to children). Standalone: self-root here.
	if _cancelable.object_token == null:
		_cancelable.ensure_bound(_on_cancelled)
		_pass_object_token_to_children()


func _exit_tree() -> void:
	if _ref_request != null:
		_ref_request = _ref_request.dispose()


func _on_cancelled() -> void:
	_pop_pause_gate()
	if _log_push_mover != null:
		_log_push_mover.stop()
	_log_effect_generation += 1
	_pause_effect_generation += 1
	if _director != null:
		_director.clear_playback_pause_reasons()
	queue_free()


func _request_director() -> void:
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		push_error("NovelHandler: ObjectCollectionService missing")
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


func _wire_log() -> void:
	log_handler.open_started.connect(_on_log_open_started)
	log_handler.close_started.connect(_on_log_close_started)


func _wire_pause() -> void:
	pause_menu_handler.open_started.connect(_on_pause_open_started)
	pause_menu_handler.close_started.connect(_on_pause_close_started)
	pause_menu_handler.quit_confirmed.connect(_on_pause_quit_confirmed)


func _on_log_open_started() -> void:
	_log_effect_generation += 1
	var generation: int = _log_effect_generation
	if _director != null:
		_director.set_paused_by_log(true)
	var balloon: BalloonHandler = dialogue_runner.get_balloon()
	if balloon != null and is_instance_valid(balloon):
		balloon.set_input_blocked(true)
		balloon.set_presentation_frozen(true)
		var hud: Control = balloon.get_hud_root()
		_log_push_mover.stop()
		await _log_push_mover.play_push_out(hud, _viewport_height())
	if generation != _log_effect_generation:
		return


func _on_log_close_started() -> void:
	_log_effect_generation += 1
	var generation: int = _log_effect_generation
	var balloon: BalloonHandler = dialogue_runner.get_balloon()
	_log_push_mover.stop()
	if balloon != null and is_instance_valid(balloon):
		var hud: Control = balloon.get_hud_root()
		await _log_push_mover.play_push_in(hud)
		if generation != _log_effect_generation:
			return
		if is_instance_valid(balloon) and not _is_pause_menu_open():
			balloon.set_presentation_frozen(false)
			balloon.set_input_blocked(false)
	else:
		_log_push_mover.reset_rest()
	if generation != _log_effect_generation:
		return
	if _director != null:
		_director.set_paused_by_log(false)


func _on_pause_open_started() -> void:
	_pause_effect_generation += 1
	if _director != null:
		_director.set_paused_by_pause_menu(true)
	var balloon: BalloonHandler = dialogue_runner.get_balloon()
	if balloon != null and is_instance_valid(balloon):
		balloon.set_input_blocked(true)
		balloon.set_presentation_frozen(true)
	_push_pause_gate()


func _on_pause_close_started() -> void:
	_pause_effect_generation += 1
	_pop_pause_gate()
	if _director != null:
		_director.set_paused_by_pause_menu(false)
	if log_handler != null and log_handler.is_open():
		return
	var balloon: BalloonHandler = dialogue_runner.get_balloon()
	if balloon != null and is_instance_valid(balloon):
		balloon.set_presentation_frozen(false)
		balloon.set_input_blocked(false)


func _on_pause_quit_confirmed() -> void:
	# Snap menu UI only — keep director/balloon/gate frozen until process exits.
	pause_menu_handler.force_close(false)
	if transition_handler != null:
		await transition_handler.start_transition(Enums.TransitionId.FADE_TO_BLACK)
	if _director != null:
		_director.force_end_game()


func _push_pause_gate() -> void:
	if _pause_block_pushed or _input_service == null:
		return
	var keep: Array[GateRegistrar] = []
	var pause_reg: InputRegistrar = pause_menu_handler.get_input_registrar()
	if pause_reg != null:
		keep.append(pause_reg)
	var god_reg: GateRegistrar = _input_service.get_registrar(&"god_mode")
	if god_reg != null:
		keep.append(god_reg)
	_input_service.block_all_except(keep)
	_pause_block_pushed = true


func _pop_pause_gate() -> void:
	if not _pause_block_pushed or _input_service == null:
		_pause_block_pushed = false
		return
	_input_service.restore_blocked()
	_pause_block_pushed = false


func _viewport_height() -> float:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return 720.0
	return viewport.get_visible_rect().size.y


func _is_pause_menu_open() -> bool:
	return pause_menu_handler != null and pause_menu_handler.is_active()
