class_name NovelOrchestrator
extends Node

## VN presentation root: Background / Actors / Transition / Dialogue / Log + log wiring.


@onready var background_handler: BackgroundHandler = $BackgroundHandler
@onready var actor_handler: ActorHandler = $ActorHandler
@onready var transition_handler: TransitionHandler = $TransitionHandler
@onready var dialogue_handler: DialogueHandler = $DialogueHandler
@onready var log_handler: LogHandler = $LogHandler

var orchestrator: Orchestrator
## Linked from scene tree token on wire. New instance after god hop.
var token: CancellationToken

var _log_push_mover: LogPushMover
var _log_effect_generation: int = 0
var _wired: bool = false
var _cancel_registration: CancellationRegistration


func bind_orchestrator(p_orchestrator: Orchestrator) -> void:
	orchestrator = p_orchestrator
	if is_node_ready():
		_wire()


func _ready() -> void:
	dialogue_handler.set_log_handler(log_handler)
	if orchestrator != null:
		_wire()


func _exit_tree() -> void:
	_dispose_cancel_registration()
	_clear_orchestrator_handlers()


func _clear_orchestrator_handlers() -> void:
	if orchestrator == null:
		return
	if orchestrator.transition_handler == transition_handler:
		orchestrator.transition_handler = null
	if orchestrator.dialogue_handler == dialogue_handler:
		orchestrator.dialogue_handler = null
	var director: SceneDirector = orchestrator.director
	if director == null:
		return
	if director.background_handler == background_handler:
		director.background_handler = null
	if director.actor_handler == actor_handler:
		director.actor_handler = null
	if director.transition_handler == transition_handler:
		director.transition_handler = null
	if director.dialogue_handler == dialogue_handler:
		director.dialogue_handler = null
	if director.log_handler == log_handler:
		director.log_handler = null


func _wire() -> void:
	if _wired:
		return
	if orchestrator == null:
		push_error("NovelOrchestrator._wire: orchestrator is null")
		return
	_wired = true
	orchestrator.transition_handler = transition_handler
	orchestrator.dialogue_handler = dialogue_handler
	var director: SceneDirector = orchestrator.director
	if director != null:
		director.background_handler = background_handler
		director.actor_handler = actor_handler
		director.transition_handler = transition_handler
		director.dialogue_handler = dialogue_handler
		director.log_handler = log_handler
	transition_handler.set_covered(true)
	_log_push_mover = LogPushMover.new(self)
	_wire_log()
	_bind_tree_token()


func _bind_tree_token() -> void:
	_dispose_cancel_registration()
	if orchestrator == null or orchestrator.scene_tree == null:
		push_error("NovelOrchestrator._bind_tree_token: scene_tree missing")
		return
	var tree_token: CancellationToken = orchestrator.scene_tree.token
	if tree_token == null:
		push_error("NovelOrchestrator._bind_tree_token: tree token is null")
		return
	token = CancellationToken.create_linked(tree_token)
	_cancel_registration = token.set_on_cancelled(_on_token_cancelled)


func _on_token_cancelled() -> void:
	if dialogue_handler != null:
		dialogue_handler.abort()
	if log_handler != null:
		log_handler.force_close()
	if actor_handler != null:
		actor_handler.clear()
	if transition_handler != null:
		transition_handler.stop()
	if _log_push_mover != null:
		_log_push_mover.stop()
	_log_effect_generation += 1
	var director: SceneDirector = _director()
	if director != null:
		director.set_playback_paused(false)
	var balloon: BalloonHandler = _find_balloon()
	if balloon != null and is_instance_valid(balloon):
		balloon.set_presentation_frozen(false)
		balloon.set_input_blocked(false)


func _dispose_cancel_registration() -> void:
	if _cancel_registration != null:
		_cancel_registration = _cancel_registration.dispose()


func _wire_log() -> void:
	log_handler.open_started.connect(_on_log_open_started)
	log_handler.close_started.connect(_on_log_close_started)


func _on_log_open_started() -> void:
	_log_effect_generation += 1
	var generation: int = _log_effect_generation
	var director: SceneDirector = _director()
	if director != null:
		director.set_playback_paused(true)
	var balloon: BalloonHandler = _find_balloon()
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
	var balloon: BalloonHandler = _find_balloon()
	_log_push_mover.stop()
	if balloon != null and is_instance_valid(balloon):
		var hud: Control = balloon.get_hud_root()
		await _log_push_mover.play_push_in(hud)
		if generation != _log_effect_generation:
			return
		if is_instance_valid(balloon):
			balloon.set_presentation_frozen(false)
			balloon.set_input_blocked(false)
	else:
		_log_push_mover.reset_rest()
	if generation != _log_effect_generation:
		return
	var director: SceneDirector = _director()
	if director != null:
		director.set_playback_paused(false)


func _director() -> SceneDirector:
	if orchestrator == null:
		return null
	return orchestrator.director


func _find_balloon() -> BalloonHandler:
	return get_tree().get_first_node_in_group(&"balloon_handler") as BalloonHandler


func _viewport_height() -> float:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return 720.0
	return viewport.get_visible_rect().size.y
