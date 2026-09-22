class_name SceneDirector
extends Node

signal scene_started(node: SceneNode)
signal scene_finished(node: SceneNode)
signal game_ended

const _RESOURCE_WAIT_TIMEOUT_SEC: float = 10.0

var transition_handler: TransitionHandler
var dialogue_handler: DialogueHandler
var background_handler: BackgroundHandler
var actor_handler: ActorHandler
var log_handler: LogHandler
var builder: SceneBuilder
var game_state: GameState
## Linked from tree.token. Reused on normal advance; reminted after god hop.
var play_token: CancellationToken

var _catalogue: SceneBuildingItemsCatalogue
var _stage_owner: Node
var _busy: bool = false
var _playing: SceneNode
var _end_scene: bool = false
var _end_game: bool = false
var _playback_paused: bool = false
## Captured at play start — remint must not revive a cancelled coroutine.
var _active_play_token: CancellationToken
var _play_generation: int = 0


func init(
	p_transition_handler: TransitionHandler,
	p_dialogue_handler: DialogueHandler,
	p_builder: SceneBuilder,
	p_game_state: GameState,
) -> void:
	if p_builder == null:
		push_error("SceneDirector.init: builder is null")
		return
	if p_game_state == null:
		push_error("SceneDirector.init: game_state is null")
		return
	# Handlers may be null at Orchestrator boot; NovelOrchestrator binds them when spawned.
	transition_handler = p_transition_handler
	dialogue_handler = p_dialogue_handler
	builder = p_builder
	game_state = p_game_state


func bind_play_token(tree_token: CancellationToken) -> void:
	if tree_token == null:
		push_error("SceneDirector.bind_play_token: tree_token is null")
		return
	play_token = CancellationToken.create_linked(tree_token)
	builder.bind_play_token(play_token)


func remint_play_token(tree_token: CancellationToken) -> void:
	# Prior play_token is already cancelled via tree cascade.
	bind_play_token(tree_token)


func set_stage_owner(p_stage_owner: Node) -> void:
	_stage_owner = p_stage_owner


func get_stage_owner() -> Node:
	return _stage_owner


func set_playback_paused(paused: bool) -> void:
	_playback_paused = paused

func is_playback_paused() -> bool:
	return _playback_paused


func is_busy() -> bool:
	return _busy


## God hop: invalidate in-flight play_node so a new play can start immediately.
func abort_play_for_hop() -> void:
	_play_generation += 1
	_end_scene = false
	_end_game = false
	_playback_paused = false
	_finish_play()


func play_node(node: SceneNode) -> void:
	if _busy:
		push_error("SceneDirector.play_node: already running; ignoring.")
		return
	if node == null:
		push_error("SceneDirector.play_node: node is null.")
		return
	if play_token == null:
		push_error("SceneDirector.play_node: play_token is null")
		return
	_play_generation += 1
	var generation: int = _play_generation
	_active_play_token = play_token
	_busy = true
	_playing = node
	_end_scene = false
	_end_game = false
	scene_started.emit(node)
	var plan: Dictionary = SceneConstructionPlan.plan_for(node.scene_id)
	if _stage_owner != null:
		_stage_owner.call(&"despawn_packed_not_in", plan)
	_catalogue = builder.build(node.scene_id)
	if _is_play_stale(generation):
		return
	var lines: PackedStringArray = _read_instruction_lines(node.instruction_path)
	if lines.is_empty() and not node.instruction_path.is_empty():
		if generation == _play_generation:
			_finish_play()
		return
	var steps: Array[InstructionStep] = InstructionCompiler.compile(lines, self)
	for step: InstructionStep in steps:
		await _wait_while_paused()
		if _is_play_stale(generation):
			return
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await _wait_while_paused()
		if _is_play_stale(generation):
			return
		if _end_game:
			if generation == _play_generation:
				_finish_play()
				game_ended.emit()
			return
		if _end_scene:
			break
	if generation != _play_generation:
		return
	var finished_node: SceneNode = _playing
	var should_emit_finished: bool = _end_scene
	_finish_play()
	if should_emit_finished:
		scene_finished.emit(finished_node)


func _wait_while_paused() -> void:
	while _playback_paused:
		if _is_play_cancelled():
			return
		await get_tree().process_frame


func _is_play_cancelled() -> bool:
	return _active_play_token != null and _active_play_token.is_cancellation_requested()


func _is_play_stale(generation: int) -> bool:
	if generation != _play_generation or _is_play_cancelled():
		if generation == _play_generation:
			_finish_play()
		return true
	return false


func run_transition(transition_id: Enums.TransitionId) -> void:
	if transition_handler == null:
		push_error("SceneDirector.run_transition: transition_handler is null")
		return
	await transition_handler.start_transition(transition_id)


func wait_for_resource(asset_type: Enums.AssetType, resource_name: StringName) -> void:
	var loaded_ok: bool = await _catalogue.wait_until_loaded(
		get_tree(),
		asset_type,
		resource_name,
		_RESOURCE_WAIT_TIMEOUT_SEC,
		_active_play_token,
	)
	if not loaded_ok:
		return
	if asset_type != Enums.AssetType.PACKED_SCENE:
		return
	_auto_spawn_packed(resource_name)


func _auto_spawn_packed(resource_name: StringName) -> void:
	if _stage_owner == null:
		push_error("SceneDirector._auto_spawn_packed: stage owner is null")
		return
	var item: SceneBuildingItem = _catalogue.get_item(Enums.AssetType.PACKED_SCENE, resource_name)
	if item == null or item.resource == null:
		push_error("SceneDirector._auto_spawn_packed: missing packed resource %s" % resource_name)
		return
	var packed: PackedScene = item.resource as PackedScene
	if packed == null:
		push_error("SceneDirector._auto_spawn_packed: %s is not a PackedScene" % resource_name)
		return
	_stage_owner.call(&"ensure_spawned", resource_name, packed)


func play_dialogue(file_name: StringName, cue: String) -> void:
	if cue.is_empty():
		push_error("SceneDirector.play_dialogue: cue is empty")
		return
	var item: SceneBuildingItem = _catalogue.get_item(Enums.AssetType.DIALOGUE, file_name)
	if item == null:
		push_error("SceneDirector.play_dialogue: missing %s in catalogue" % file_name)
		return
	if not item.loaded or item.resource == null:
		push_error("SceneDirector.play_dialogue: %s not loaded" % file_name)
		return
	var resource: DialogueResource = item.resource as DialogueResource
	if resource == null:
		push_error("SceneDirector.play_dialogue: %s is not a DialogueResource" % file_name)
		return
	if dialogue_handler == null:
		push_error("SceneDirector.play_dialogue: dialogue_handler is null")
		return
	if game_state == null:
		push_error("SceneDirector.play_dialogue: game_state is null")
		return
	await dialogue_handler.play(resource, cue, [game_state, self])


## Run one instruction line from dialogue (same bracket syntax as scene files).
func run(line: String) -> void:
	await _run_compiled(PackedStringArray([line]))


## Run several instruction lines in order (honours each line's [wait] and playback pause).
func run_many(lines: Array) -> void:
	var packed := PackedStringArray()
	for item: Variant in lines:
		packed.append(str(item))
	await _run_compiled(packed)


func _run_compiled(lines: PackedStringArray) -> void:
	var generation: int = _play_generation
	var steps: Array[InstructionStep] = InstructionCompiler.compile(lines, self)
	for step: InstructionStep in steps:
		await _wait_while_paused()
		if generation != _play_generation or _is_play_cancelled():
			return
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await _wait_while_paused()
		if generation != _play_generation or _is_play_cancelled():
			return



func set_background(file_name: StringName) -> void:
	if file_name == &"":
		push_error("SceneDirector.set_background: file_name is empty")
		return
	if background_handler == null:
		push_error("SceneDirector.set_background: background_handler is null")
		return
	var item: SceneBuildingItem = _catalogue.get_item(Enums.AssetType.BACKGROUND, file_name)
	if item == null:
		push_error("SceneDirector.set_background: missing %s in catalogue" % file_name)
		return
	if not item.loaded or item.resource == null:
		push_error("SceneDirector.set_background: %s not loaded" % file_name)
		return
	var texture: Texture2D = item.resource as Texture2D
	if texture == null:
		push_error("SceneDirector.set_background: %s is not a Texture2D" % file_name)
		return
	background_handler.set_background(texture)


func run_actor_transition(
	file_name: StringName,
	transition_id: Enums.ActorTransitionId,
	slot: Enums.ActorSlot = Enums.ActorSlot.NONE,
	zoom: float = 1.0,
) -> void:
	if file_name == &"":
		push_error("SceneDirector.run_actor_transition: file_name is empty")
		return
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error("SceneDirector.run_actor_transition: transition_id is NONE")
		return
	if actor_handler == null:
		push_error("SceneDirector.run_actor_transition: actor_handler is null")
		return
	var texture: Texture2D = null
	if transition_id == Enums.ActorTransitionId.FADE_IN:
		texture = _resolve_actor_texture(file_name)
		if texture == null:
			return
		if slot == Enums.ActorSlot.NONE:
			push_error("SceneDirector.run_actor_transition: fade_in requires a slot")
			return
		if zoom <= 0.0:
			push_error("SceneDirector.run_actor_transition: zoom must be > 0 (got %s)" % zoom)
			return
	await actor_handler.play_transition(file_name, texture, slot, transition_id, -1.0, zoom)


func clear_actors() -> void:
	if actor_handler == null:
		push_error("SceneDirector.clear_actors: actor_handler is null")
		return
	actor_handler.clear()


func _resolve_actor_texture(file_name: StringName) -> Texture2D:
	if _catalogue == null:
		push_error("SceneDirector._resolve_actor_texture: catalogue is null")
		return null
	var item: SceneBuildingItem = _catalogue.get_item(Enums.AssetType.ACTOR_SPRITE, file_name)
	if item == null:
		push_error("SceneDirector._resolve_actor_texture: missing %s in catalogue" % file_name)
		return null
	if not item.loaded or item.resource == null:
		push_error("SceneDirector._resolve_actor_texture: %s not loaded" % file_name)
		return null
	var texture: Texture2D = item.resource as Texture2D
	if texture == null:
		push_error("SceneDirector._resolve_actor_texture: %s is not a Texture2D" % file_name)
		return null
	return texture


func delay_ms(milliseconds: int) -> void:
	if milliseconds < 0:
		push_error("SceneDirector.delay_ms: milliseconds must be >= 0 (got %s)" % milliseconds)
		return
	if milliseconds == 0:
		return
	var generation: int = _play_generation
	var deadline_msec: int = Time.get_ticks_msec() + milliseconds
	while Time.get_ticks_msec() < deadline_msec:
		if generation != _play_generation or _is_play_cancelled():
			return
		await get_tree().process_frame


func clear_log() -> void:
	if log_handler == null:
		push_error("SceneDirector.clear_log: log_handler is null")
		return
	log_handler.clear_lines()


func request_end_scene() -> void:
	_end_scene = true


func request_end_game() -> void:
	_end_game = true


func _finish_play() -> void:
	_playing = null
	_busy = false


func _read_instruction_lines(path: String) -> PackedStringArray:
	if path.is_empty():
		return PackedStringArray()
	if not FileAccess.file_exists(path):
		push_error("SceneDirector: instruction file missing: %s" % path)
		return PackedStringArray()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(
			"SceneDirector: failed to open %s (%s)"
			% [path, FileAccess.get_open_error()]
		)
		return PackedStringArray()
	var text: String = file.get_as_text()
	file.close()
	return text.split("\n", false)
