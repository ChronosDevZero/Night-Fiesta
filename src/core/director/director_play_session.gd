class_name DirectorPlaySession
extends RefCounted
## play_node / hop abort / pause + generation staleness for SceneDirector.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func abort_for_hop() -> void:
	_director._play_generation += 1
	_director._end_scene = false
	_director._end_game = false
	_director.clear_playback_pause_reasons()
	if _director._midload_helper != null:
		_director._midload_helper.abort_catchup()
	_director._finish_play()
	_director.cancel_scene_token()


func play_from_bookmark(node: SceneNode, bookmark: DialogueBookmark) -> void:
	if bookmark == null or not bookmark.has_progress:
		push_error("DirectorPlaySession.play_from_bookmark: bookmark has no progress")
		await play_node(node)
		return
	if _director._midload_helper == null:
		_director._midload_helper = SceneMidLoadHelper.new(_director)
	_director._midload_helper.begin_catchup(bookmark)
	await play_node(node)
	if (
		_director._midload_active
		and not _director._midload_landed
		and _director._midload_helper != null
	):
		_director._midload_helper.abort_catchup()


func play_node(node: SceneNode) -> void:
	if _director._busy:
		push_error("DirectorPlaySession.play_node: already running; ignoring.")
		return
	if node == null:
		push_error("DirectorPlaySession.play_node: node is null.")
		return
	if _director._cancelable.object_token == null:
		_director._cancelable.ensure_bound(_director._on_object_cancelled)
	if _director.scene_token == null:
		_director.scene_token = _director._cancelable.create_linked_token()
	_director._play_generation += 1
	var generation: int = _director._play_generation
	_director._active_scene_token = _director.scene_token
	_director._busy = true
	_director._playing = node
	_director._end_scene = false
	_director._end_game = false
	_director.emit_scene_started(node)
	_director.spawner.despawn_packed_not_in(SceneConstructionPlan.plan_for(node.scene_id))
	_director._catalogue = _director.builder.build(node.scene_id, _director.scene_token)
	if is_play_stale(generation):
		return
	await _director._instruction_runner.play_scene_file(node, generation)
	if generation != _director._play_generation or not _director._busy:
		return
	var finished_node: SceneNode = _director._playing
	var should_emit_finished: bool = _director._end_scene
	_director._finish_play()
	if should_emit_finished:
		_director.emit_scene_finished(finished_node)


func wait_while_paused() -> void:
	while _director.is_playback_paused():
		if is_play_cancelled() or _director._end_game:
			return
		await _director.get_tree().process_frame


func try_finish_end_game(generation: int) -> bool:
	if not _director._end_game:
		return false
	if generation == _director._play_generation:
		_director._finish_play()
		_director.game_ended.emit()
	return true


func is_play_cancelled() -> bool:
	return (
		_director._active_scene_token != null
		and _director._active_scene_token.is_cancellation_requested()
	)


func is_play_stale(generation: int) -> bool:
	if generation != _director._play_generation or is_play_cancelled():
		if generation == _director._play_generation:
			_director._finish_play()
		return true
	return false
