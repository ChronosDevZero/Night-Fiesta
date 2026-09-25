class_name SceneDirector
extends Node

signal scene_started(node: SceneNode)
signal scene_finished(node: SceneNode)
signal game_ended

const _RESOURCE_WAIT_TIMEOUT_SEC: float = 10.0

var transition_handler: TransitionHandler
var dialogue_runner: DialogueRunner
var background_stage: BackgroundStage
var actor_handler: ActorHandler
var log_handler: LogHandler
var builder: SceneBuilder
var game_state: GameState
var spawner: SceneSpawner
## Mint only if null; reuse on normal advance; cancel+null on hop.
var scene_token: CancellationToken

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _ref_request: RefRequestRegistration
var _catalogue: SceneBuildingItemsCatalogue
var _busy: bool = false
var _playing: SceneNode
var _end_scene: bool = false
var _end_game: bool = false
var _paused_by_log: bool = false
var _paused_by_pause_menu: bool = false
## Captured at play start — hop must not revive a cancelled coroutine.
var _active_scene_token: CancellationToken
var _play_generation: int = 0


func init(p_builder: SceneBuilder, p_game_state: GameState, stage_slot: Node) -> void:
	if p_builder == null:
		push_error("SceneDirector.init: builder is null")
		return
	if p_game_state == null:
		push_error("SceneDirector.init: game_state is null")
		return
	if stage_slot == null:
		push_error("SceneDirector.init: stage_slot is null")
		return
	builder = p_builder
	game_state = p_game_state
	spawner = SceneSpawner.new(stage_slot)


func _ready() -> void:
	_ref.setup(self, Enums.RefObjectName.DIRECTOR)
	_ref.register_ref()
	_request_presentation()


func _exit_tree() -> void:
	if _ref_request != null:
		_ref_request = _ref_request.dispose()
	_ref.unregister_ref()


## Optional. Null → Director is its own lifetime root.
func bind_lifetime_token(tree_token: CancellationToken = null) -> void:
	if _cancelable.object_token != null:
		return
	_cancelable.bind(tree_token, _on_object_cancelled)


func get_object_token() -> CancellationToken:
	return _cancelable.object_token


func _on_object_cancelled() -> void:
	_play_generation += 1
	clear_playback_pause_reasons()
	_finish_play()
	cancel_scene_token()
	if _ref_request != null:
		_ref_request = _ref_request.dispose()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func cancel_scene_token() -> void:
	if scene_token == null:
		return
	scene_token.cancel()
	scene_token = null
	_active_scene_token = null


func set_paused_by_log(paused: bool) -> void:
	_paused_by_log = paused


func set_paused_by_pause_menu(paused: bool) -> void:
	_paused_by_pause_menu = paused


func clear_playback_pause_reasons() -> void:
	_paused_by_log = false
	_paused_by_pause_menu = false


func is_playback_paused() -> bool:
	return _paused_by_log or _paused_by_pause_menu


func is_busy() -> bool:
	return _busy


## God hop: invalidate in-flight play_node so a new play can start immediately.
func abort_play_for_hop() -> void:
	_play_generation += 1
	_end_scene = false
	_end_game = false
	clear_playback_pause_reasons()
	_finish_play()
	cancel_scene_token()


func play_node(node: SceneNode) -> void:
	if _busy:
		push_error("SceneDirector.play_node: already running; ignoring.")
		return
	if node == null:
		push_error("SceneDirector.play_node: node is null.")
		return
	if _cancelable.object_token == null:
		_cancelable.ensure_bound(_on_object_cancelled)
	if scene_token == null:
		scene_token = _cancelable.create_linked_token()
	_play_generation += 1
	var generation: int = _play_generation
	_active_scene_token = scene_token
	_busy = true
	_playing = node
	_end_scene = false
	_end_game = false
	scene_started.emit(node)
	var plan: Dictionary = SceneConstructionPlan.plan_for(node.scene_id)
	spawner.despawn_packed_not_in(plan)
	_catalogue = builder.build(node.scene_id, scene_token)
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
		if _try_finish_end_game(generation):
			return
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await _wait_while_paused()
		if _is_play_stale(generation):
			return
		if _try_finish_end_game(generation):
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
	while is_playback_paused():
		if _is_play_cancelled() or _end_game:
			return
		await get_tree().process_frame


func _try_finish_end_game(generation: int) -> bool:
	if not _end_game:
		return false
	if generation == _play_generation:
		_finish_play()
		game_ended.emit()
	return true


func _is_play_cancelled() -> bool:
	return _active_scene_token != null and _active_scene_token.is_cancellation_requested()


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
		_active_scene_token,
	)
	if not loaded_ok:
		return


func ensure_spawned(file_name: StringName) -> void:
	if file_name == &"":
		push_error("SceneDirector.ensure_spawned: file_name is empty")
		return
	if scene_token == null:
		push_error("SceneDirector.ensure_spawned: scene_token is null")
		return
	if _catalogue == null:
		push_error("SceneDirector.ensure_spawned: catalogue is null")
		return
	var item: SceneBuildingItem = _catalogue.get_item(Enums.AssetType.PACKED_SCENE, file_name)
	if item == null or item.resource == null:
		push_error("SceneDirector.ensure_spawned: missing packed resource %s" % file_name)
		return
	var packed: PackedScene = item.resource as PackedScene
	if packed == null:
		push_error("SceneDirector.ensure_spawned: %s is not a PackedScene" % file_name)
		return
	spawner.ensure_spawned(file_name, packed, scene_token)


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
	if dialogue_runner == null:
		push_error("SceneDirector.play_dialogue: dialogue_runner is null")
		return
	if game_state == null:
		push_error("SceneDirector.play_dialogue: game_state is null")
		return
	await dialogue_runner.play(resource, cue, [game_state, self])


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
	if background_stage == null:
		push_error("SceneDirector.set_background: background_stage is null")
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
	background_stage.set_background(texture)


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
		return
	log_handler.clear_lines()


func request_end_scene() -> void:
	_end_scene = true


func request_end_game() -> void:
	_end_game = true


## Immediate quit path (pause menu). Stales in-flight play and emits [signal game_ended].
func force_end_game() -> void:
	_end_game = true
	clear_playback_pause_reasons()
	_play_generation += 1
	_finish_play()
	game_ended.emit()


func _finish_play() -> void:
	_playing = null
	_busy = false


func _request_presentation() -> void:
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		push_error("SceneDirector: ObjectCollectionService missing")
		return
	var needs: Dictionary = {
		Enums.RefObjectName.BACKGROUND_STAGE: _on_ref_background_stage,
		Enums.RefObjectName.ACTOR_HANDLER: _on_ref_actor_handler,
		Enums.RefObjectName.TRANSITION_HANDLER: _on_ref_transition_handler,
		Enums.RefObjectName.DIALOGUE_RUNNER: _on_ref_dialogue_runner,
		Enums.RefObjectName.LOG_HANDLER: _on_ref_log_handler,
	}
	_ref_request = service.request(needs, self)


func _on_ref_background_stage(obj: Object) -> void:
	background_stage = obj as BackgroundStage


func _on_ref_actor_handler(obj: Object) -> void:
	actor_handler = obj as ActorHandler


func _on_ref_transition_handler(obj: Object) -> void:
	transition_handler = obj as TransitionHandler


func _on_ref_dialogue_runner(obj: Object) -> void:
	dialogue_runner = obj as DialogueRunner


func _on_ref_log_handler(obj: Object) -> void:
	log_handler = obj as LogHandler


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
