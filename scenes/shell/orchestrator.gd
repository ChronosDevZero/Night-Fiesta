class_name Orchestrator
extends Node

## Top-level wiring for play systems.
## Later slice: shared event bus for cross-system news (Orchestrator does not own those signals).

@export var transition_handler: TransitionHandler
@export var dialogue_handler: DialogueHandler

var builder: SceneBuilder
var director: SceneDirector
var scene_tree: SceneNodeTree


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	if transition_handler == null:
		transition_handler = get_node_or_null("TransitionHandler") as TransitionHandler
	if dialogue_handler == null:
		dialogue_handler = get_node_or_null("DialogueHandler") as DialogueHandler
	if transition_handler == null:
		push_error("Orchestrator: TransitionHandler missing")
		return
	if dialogue_handler == null:
		push_error("Orchestrator: DialogueHandler missing")
		return
	builder = SceneBuilder.new()
	director = SceneDirector.new()
	director.name = "SceneDirector"
	director.init(transition_handler, dialogue_handler, builder)
	director.game_ended.connect(_on_game_ended)
	add_child(director)
	scene_tree = SceneNodeTreeBuilder.build_example()
	scene_tree.init(director)
	transition_handler.set_covered(true)
	scene_tree.start()


func _on_game_ended() -> void:
	get_tree().quit(0)
