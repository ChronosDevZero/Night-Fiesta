class_name Orchestrator
extends Node

## Top-level wiring for play systems.
## Later slice: shared event bus for cross-system news (Orchestrator does not own those signals).

@export var transition_handler: TransitionHandler
@export var dialogue_handler: DialogueHandler
@export var log_handler: LogHandler

var builder: SceneBuilder
var director: SceneDirector
var scene_tree: SceneNodeTree
var _log_push_mover: LogPushMover
var _log_effect_generation: int = 0


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	if transition_handler == null:
		transition_handler = get_node_or_null("TransitionHandler") as TransitionHandler
	if dialogue_handler == null:
		dialogue_handler = get_node_or_null("DialogueHandler") as DialogueHandler
	if log_handler == null:
		log_handler = get_node_or_null("../LogHandler") as LogHandler
	if transition_handler == null:
		push_error("Orchestrator: TransitionHandler missing")
		return
	if dialogue_handler == null:
		push_error("Orchestrator: DialogueHandler missing")
		return
	if log_handler == null:
		push_error("Orchestrator: LogHandler missing")
		return
	builder = SceneBuilder.new()
	director = SceneDirector.new()
	director.name = "SceneDirector"
	director.init(transition_handler, dialogue_handler, builder)
	director.game_ended.connect(_on_game_ended)
	add_child(director)
	_log_push_mover = LogPushMover.new(self)
	_wire_log()
	scene_tree = SceneNodeTreeBuilder.build_example()
	scene_tree.init(director)
	transition_handler.set_covered(true)
	scene_tree.start()


func _wire_log() -> void:
	log_handler.open_started.connect(_on_log_open_started)
	log_handler.close_started.connect(_on_log_close_started)
	director.scene_started.connect(_on_scene_started_clear_log)

func _on_scene_started_clear_log(_node: SceneNode) -> void:
	log_handler.clear_lines()

func _on_log_open_started() -> void:
	_log_effect_generation += 1
	var generation: int = _log_effect_generation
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
	director.set_playback_paused(false)

func _find_balloon() -> BalloonHandler:
	return get_tree().get_first_node_in_group(&"balloon_handler") as BalloonHandler

func _viewport_height() -> float:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return 720.0
	return viewport.get_visible_rect().size.y


func _on_game_ended() -> void:
	get_tree().quit(0)
