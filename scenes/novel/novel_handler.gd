class_name NovelHandler
extends Node

## VN presentation root: Background / Actors / Dialogue / Log / Pause.
## TransitionHandler is shell-owned (ObjectCollection RefObjectName.TRANSITION_HANDLER).


@onready var background_stage: BackgroundStage = $BackgroundStage
@onready var overlay_stage: OverlayStage = $OverlayStage
@onready var actor_handler: ActorHandler = $ActorHandler
@onready var screen_text_stage: ScreenTextStage = $ScreenTextStage
@onready var dialogue_runner: DialogueRunner = $DialogueRunner
@onready var log_handler: LogHandler = $LogHandler
@onready var pause_menu_handler: PauseMenuHandler = $PauseMenuHandler
@onready var sound_handler: SoundHandler = $SoundHandler

const _CREDITS_SCENE: PackedScene = preload("res://scenes/credits/credits_handler.tscn")

var _cancelable := CancelableObject.new()
var _ref_request: RefRequestRegistration
var _director: SceneDirector
var _transition_handler: TransitionHandler
var _log_push_mover: LogPushMover
var _log_effect_generation: int = 0
var _pause_effect_generation: int = 0
var _pause_block_pushed: bool = false
var _input_service: InputService
var _credits: CreditsHandler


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
	_bind_child_object_token(get_node_or_null("OverlayStage"), token)
	_bind_child_object_token(get_node_or_null("ActorHandler"), token)
	_bind_child_object_token(get_node_or_null("ScreenTextStage"), token)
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
	_log_push_mover = LogPushMover.new(self)
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	_inject_sound_handler()
	_wire_log()
	_wire_pause()
	_request_refs()
	# Spawner binds before add_child (fans out to children). Standalone: self-root here.
	if _cancelable.object_token == null:
		_cancelable.ensure_bound(_on_cancelled)
		_pass_object_token_to_children()


func _inject_sound_handler() -> void:
	if sound_handler == null:
		push_error("NovelHandler: SoundHandler missing")
		return
	var service: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if service == null:
		push_error("NovelHandler: SoundService not registered")
		return
	service.set_handler(sound_handler)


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


func _request_refs() -> void:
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
		Enums.RefObjectName.TRANSITION_HANDLER: _on_ref_transition_handler,
	}
	_ref_request = service.request(needs, host)


func _on_ref_director(obj: Object) -> void:
	_director = obj as SceneDirector


func _on_ref_transition_handler(obj: Object) -> void:
	_transition_handler = obj as TransitionHandler


func _wire_log() -> void:
	log_handler.open_started.connect(_on_log_open_started)
	log_handler.close_started.connect(_on_log_close_started)


func _wire_pause() -> void:
	pause_menu_handler.open_started.connect(_on_pause_open_started)
	pause_menu_handler.close_started.connect(_on_pause_close_started)
	pause_menu_handler.quit_confirmed.connect(_on_pause_quit_confirmed)


func _on_pause_quit_confirmed() -> void:
	# Snap pause UI; save; fade; hand off to Orchestrator (return to title).
	UiSfxPlayer.play(&"sfx_title_back.wav")
	pause_menu_handler.force_close(false)
	if _director != null:
		_director.request_save()
	if _transition_handler != null:
		await _transition_handler.start_transition(Enums.TransitionId.FADE_TO_BLACK)
	await get_tree().create_timer(1.0).timeout
	if _director != null:
		_director.request_return_to_menu()


func _on_log_open_started() -> void:
	_log_effect_generation += 1
	var generation: int = _log_effect_generation
	_pause_vo()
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
	_stop_log_vo_replay()
	_resume_vo_unless_pause_open()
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
	_pause_vo()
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
	_resume_vo()
	var balloon: BalloonHandler = dialogue_runner.get_balloon()
	if balloon != null and is_instance_valid(balloon):
		balloon.set_presentation_frozen(false)
		balloon.set_input_blocked(false)


func _pause_vo() -> void:
	var helper: SoundCueHelper = _get_sound_helper()
	if helper == null:
		return
	helper.pause_vo()


func _resume_vo() -> void:
	var helper: SoundCueHelper = _get_sound_helper()
	if helper == null:
		return
	helper.resume_vo()


func _resume_vo_unless_pause_open() -> void:
	if _is_pause_menu_open():
		return
	_resume_vo()


func _stop_log_vo_replay() -> void:
	var helper: SoundCueHelper = _get_sound_helper()
	if helper == null:
		return
	helper.stop_log_vo()


func _get_sound_helper() -> SoundCueHelper:
	if _director == null:
		return null
	return _director.get_sound_helper()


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


## Ending / menu credits overlay. Keeps Novel alive; blocks pause for the run.
## Credits sit above the shell wipe (layer 101) so endings can stay fade-to-black.
func play_credits(meta: MetaProgress, save_coordinator: SaveCoordinator = null) -> void:
	if _credits != null and is_instance_valid(_credits) and _credits.is_playing():
		push_error("NovelHandler.play_credits: already playing")
		return
	var instance: Node = _CREDITS_SCENE.instantiate()
	var credits: CreditsHandler = instance as CreditsHandler
	if credits == null:
		push_error("NovelHandler.play_credits: scene is not CreditsHandler")
		if instance != null:
			instance.free()
		return
	_credits = credits
	credits.bind_object_token(_cancelable.object_token)
	add_child(credits)
	await credits.play(meta, save_coordinator, pause_menu_handler)
	if is_instance_valid(credits):
		credits.queue_free()
	if _credits == credits:
		_credits = null
	# Stay on black for the hop to menu — no flash of ending art.
	if _transition_handler != null:
		_transition_handler.set_covered(true)
