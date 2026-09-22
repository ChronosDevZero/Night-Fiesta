class_name Orchestrator
extends Node

## Top-level wiring for play systems.
## Later slice: shared event bus for cross-system news (Orchestrator does not own those signals).
## Stage spawn: plan PACKED_SCENE waits auto-instance under this node (idempotent by file name).

## When true, boots DebugSceneNodeTree + Q/W/R god nav (host = this node).
@export var god_mode: bool = false

var transition_handler: TransitionHandler
var dialogue_handler: DialogueHandler
var builder: SceneBuilder
var director: SceneDirector
var scene_tree: SceneNodeTree
var game_state: GameState
## Cancel only on game close. Never on god hop.
var root_token: CancellationToken

## file_name (with extension) → live instance under this Orchestrator.
var _stage_instances: Dictionary[StringName, Node] = {}


func _ready() -> void:
	call_deferred("_boot")


func _exit_tree() -> void:
	_unregister_god_nav()


func _boot() -> void:
	root_token = CancellationToken.new()
	game_state = GameState.new()
	builder = SceneBuilder.new()
	director = SceneDirector.new()
	director.name = "SceneDirector"
	director.init(null, null, builder, game_state)
	director.set_stage_owner(self)
	director.game_ended.connect(_on_game_ended)
	add_child(director)
	if god_mode:
		scene_tree = SceneNodeTreeBuilder.build_debug_scene_nodes()
	else:
		scene_tree = SceneNodeTreeBuilder.build_scene_nodes()
	scene_tree.init(director)
	scene_tree.bind_root_token(root_token)
	if god_mode:
		var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
		if debug_tree == null:
			push_error("Orchestrator._boot: god_mode tree is not DebugSceneNodeTree")
		else:
			debug_tree.register_nav_input(self)
	scene_tree.start()


func ensure_spawned(file_name: StringName, packed: PackedScene) -> Node:
	if file_name == &"":
		push_error("Orchestrator.ensure_spawned: file_name is empty")
		return null
	if _stage_instances.has(file_name):
		var existing: Node = _stage_instances[file_name]
		if is_instance_valid(existing) and existing.is_inside_tree():
			return existing
		_stage_instances.erase(file_name)
	if packed == null:
		push_error("Orchestrator.ensure_spawned: packed is null for %s" % file_name)
		return null
	var instance: Node = packed.instantiate()
	if instance == null:
		push_error("Orchestrator.ensure_spawned: instantiate failed for %s" % file_name)
		return null
	instance.name = String(file_name).get_basename()
	add_child(instance)
	_stage_instances[file_name] = instance
	if instance.has_method(&"bind_orchestrator"):
		instance.call(&"bind_orchestrator", self)
	return instance


func despawn_packed_not_in(plan: Dictionary) -> void:
	var keep: Dictionary[StringName, bool] = {}
	if plan.has(Enums.AssetType.PACKED_SCENE):
		var rows: Array = plan[Enums.AssetType.PACKED_SCENE] as Array
		for item: Variant in rows:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			keep[row.file_name] = true
	var drop_names: Array[StringName] = []
	for file_name: StringName in _stage_instances.keys():
		if not keep.has(file_name):
			drop_names.append(file_name)
	for file_name: StringName in drop_names:
		var instance: Node = _stage_instances[file_name]
		_stage_instances.erase(file_name)
		if is_instance_valid(instance):
			instance.queue_free()


func despawn_all_packed() -> void:
	despawn_packed_not_in({})


func _unregister_god_nav() -> void:
	var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
	if debug_tree != null:
		debug_tree.unregister_nav_input()


func _on_game_ended() -> void:
	_unregister_god_nav()
	if root_token != null:
		root_token.cancel()
	get_tree().quit(0)
