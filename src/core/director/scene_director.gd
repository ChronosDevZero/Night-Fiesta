class_name SceneDirector
extends Node

signal scene_started(node: SceneNode)
signal scene_finished(node: SceneNode)
signal game_ended

const _RESOURCE_WAIT_TIMEOUT_SEC: float = 10.0

var transition_handler: TransitionHandler
var dialogue_handler: DialogueHandler
var builder: SceneBuilder

var _catalogue: SceneBuildingItemsCatalogue
var _busy: bool = false
var _playing: SceneNode
var _end_scene: bool = false
var _end_game: bool = false
var _playback_paused: bool = false


func init(
	p_transition_handler: TransitionHandler,
	p_dialogue_handler: DialogueHandler,
	p_builder: SceneBuilder,
) -> void:
	if p_transition_handler == null:
		push_error("SceneDirector.init: transition_handler is null")
		return
	if p_dialogue_handler == null:
		push_error("SceneDirector.init: dialogue_handler is null")
		return
	if p_builder == null:
		push_error("SceneDirector.init: builder is null")
		return
	transition_handler = p_transition_handler
	dialogue_handler = p_dialogue_handler
	builder = p_builder


func set_playback_paused(paused: bool) -> void:
	_playback_paused = paused

func is_playback_paused() -> bool:
	return _playback_paused


func play_node(node: SceneNode) -> void:
	if _busy:
		push_error("SceneDirector.play_node: already running; ignoring.")
		return
	if node == null:
		push_error("SceneDirector.play_node: node is null.")
		return
	_busy = true
	_playing = node
	_end_scene = false
	_end_game = false
	scene_started.emit(node)
	_catalogue = builder.build(node.scene_id)
	var lines: PackedStringArray = _read_instruction_lines(node.instruction_path)
	if lines.is_empty() and not node.instruction_path.is_empty():
		_finish_play()
		return
	var steps: Array[InstructionStep] = InstructionCompiler.compile(lines, self)
	for step: InstructionStep in steps:
		await _wait_while_paused()
		if step.should_wait:
			await step.action.call()
		else:
			step.action.call()
		await _wait_while_paused()
		if _end_game:
			_finish_play()
			game_ended.emit()
			return
		if _end_scene:
			break
	var finished_node: SceneNode = _playing
	var should_emit_finished: bool = _end_scene
	_finish_play()
	if should_emit_finished:
		scene_finished.emit(finished_node)


func _wait_while_paused() -> void:
	while _playback_paused:
		await get_tree().process_frame


func run_transition(transition_id: Enums.TransitionId) -> void:
	await transition_handler.start_transition(transition_id)


func wait_for_resource(asset_type: Enums.AssetType, resource_name: StringName) -> void:
	await _catalogue.wait_until_loaded(
		get_tree(),
		asset_type,
		resource_name,
		_RESOURCE_WAIT_TIMEOUT_SEC,
	)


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
	await dialogue_handler.play(resource, cue)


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
