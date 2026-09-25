class_name Orchestrator
extends Node

## Top-level wiring for play systems.
## Later slice: shared event bus for cross-system news (Orchestrator does not own those signals).

## When true, boots DebugSceneNodeTree + Q/W/R god nav + Esc quit (host = this node).
@export var god_mode: bool = false

var builder: SceneBuilder
var director: SceneDirector
var scene_tree: SceneNodeTree
var game_state: GameState

var _cancelable := CancelableObject.new()


func _ready() -> void:
	call_deferred("_boot")


func _input(event: InputEvent) -> void:
	if not god_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_game_ended()


func _exit_tree() -> void:
	_unregister_god_nav()


func _boot() -> void:
	_cancelable.mint_root(_on_object_cancelled)
	game_state = GameState.new()
	builder = SceneBuilder.new()
	var stage_slot: Node = get_parent().get_node_or_null("StageSlot")
	if stage_slot == null:
		push_error("Orchestrator._boot: StageSlot missing under Shell")
		return
	director = SceneDirector.new()
	director.name = "SceneDirector"
	director.init(builder, game_state, stage_slot)
	director.game_ended.connect(_on_game_ended)
	add_child(director)
	if god_mode:
		scene_tree = SceneNodeTreeBuilder.build_debug_scene_nodes()
	else:
		scene_tree = SceneNodeTreeBuilder.build_scene_nodes()
	scene_tree.init(director)
	scene_tree.bind_root_token(_cancelable.object_token)
	if god_mode:
		var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
		if debug_tree == null:
			push_error("Orchestrator._boot: god_mode tree is not DebugSceneNodeTree")
		else:
			debug_tree.register_nav_input(self)
	scene_tree.start()


func _on_object_cancelled() -> void:
	_unregister_god_nav()
	scene_tree = null
	director = null
	builder = null
	game_state = null
	if is_inside_tree():
		queue_free()


func _unregister_god_nav() -> void:
	var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
	if debug_tree != null:
		debug_tree.unregister_nav_input()


func _on_game_ended() -> void:
	_unregister_god_nav()
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
	get_tree().quit(0)
