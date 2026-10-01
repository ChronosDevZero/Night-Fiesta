class_name DirectorBeatCommands
extends RefCounted
## Remaining instruction beat bodies (spawn, dialogue, menu, delay, …).
## Keeps SceneDirector.run_* / play_* names stable for InstructionCompiler.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func run_transition(transition_id: Enums.TransitionId) -> void:
	if _director._presentation.transition_handler == null:
		push_error("DirectorBeatCommands.run_transition: transition_handler is null")
		return
	await _director._presentation.transition_handler.start_transition(transition_id)


func run_flash(color: Color, peak_a: float, in_sec: float, out_sec: float) -> void:
	if _director.is_midload_active():
		return
	if _director._presentation.transition_handler == null:
		push_error("DirectorBeatCommands.run_flash: transition_handler is null")
		return
	# start_flash runs before first await so fire-and-forget still paints.
	await _director._presentation.transition_handler.flash(color, peak_a, in_sec, out_sec)


func wait_for_resource(asset_type: Enums.AssetType, resource_name: StringName) -> void:
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue == null:
		return
	var loaded_ok: bool = await catalogue.wait_until_loaded(
		_director.get_tree(),
		asset_type,
		resource_name,
		SceneDirector.RESOURCE_WAIT_TIMEOUT_SEC,
		_director._active_scene_token,
	)
	if not loaded_ok:
		return


func ensure_spawned(file_name: StringName) -> void:
	if file_name == &"":
		push_error("DirectorBeatCommands.ensure_spawned: file_name is empty")
		return
	if _director.scene_token == null:
		push_error("DirectorBeatCommands.ensure_spawned: scene_token is null")
		return
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue == null:
		push_error("DirectorBeatCommands.ensure_spawned: catalogue is null")
		return
	var item: SceneBuildingItem = catalogue.get_item(Enums.AssetType.PACKED_SCENE, file_name)
	if item == null or item.resource == null:
		push_error("DirectorBeatCommands.ensure_spawned: missing packed resource %s" % file_name)
		return
	var packed: PackedScene = item.resource as PackedScene
	if packed == null:
		push_error("DirectorBeatCommands.ensure_spawned: %s is not a PackedScene" % file_name)
		return
	_director.spawner.ensure_spawned(file_name, packed, _director.scene_token)


func run_configure_main_menu() -> void:
	if _director.spawner == null:
		push_error("DirectorBeatCommands.run_configure_main_menu: spawner is null")
		return
	var menu_node: Node = _director.spawner.get_instance(&"main_menu_handler.tscn")
	var menu: MainMenuHandler = menu_node as MainMenuHandler
	if menu == null:
		push_error(
			"DirectorBeatCommands.run_configure_main_menu: MainMenuHandler missing (spawn first)"
		)
		return
	# Under black wipe: Continue + ending badges before fade_from_black.
	menu.configure(
		_director.meta_progress,
		_director.dialogue_bookmark,
		_director.save_coordinator,
	)
	menu.ensure_covered_for_enter()
	# One frame so badge layout / Continue visibility settle under the wipe.
	await _director.get_tree().process_frame


func run_await_main_menu() -> void:
	_director.last_menu_choice = &""
	_director.pending_ending_replay = Enums.EndingId.NONE
	if _director.spawner == null:
		push_error("DirectorBeatCommands.run_await_main_menu: spawner is null")
		return
	var menu_node: Node = _director.spawner.get_instance(&"main_menu_handler.tscn")
	var menu: MainMenuHandler = menu_node as MainMenuHandler
	if menu == null:
		push_error("DirectorBeatCommands.run_await_main_menu: MainMenuHandler missing (spawn first)")
		return
	# Idempotent if [main_menu] [configure] already ran.
	menu.configure(
		_director.meta_progress,
		_director.dialogue_bookmark,
		_director.save_coordinator,
	)
	var on_continue := func() -> void:
		_director.last_menu_choice = &"continue"
	var on_new_game := func() -> void:
		_director.last_menu_choice = &"new_game"
	var on_quit := func() -> void:
		_director.last_menu_choice = &"quit"
	var on_ending_replay := func(ending_id: Enums.EndingId) -> void:
		_director.pending_ending_replay = ending_id
		_director.last_menu_choice = &"ending_replay"
	menu.continue_requested.connect(on_continue, CONNECT_ONE_SHOT)
	menu.new_game_requested.connect(on_new_game, CONNECT_ONE_SHOT)
	menu.quit_confirmed.connect(on_quit, CONNECT_ONE_SHOT)
	menu.ending_replay_requested.connect(on_ending_replay, CONNECT_ONE_SHOT)
	while _director.last_menu_choice == &"":
		if _director._play_session.is_play_cancelled():
			return
		if not is_instance_valid(menu):
			return
		await _director.get_tree().process_frame
	var generation: int = _director._play_generation
	_director.emit_menu_flow_chosen(_director.last_menu_choice)
	if _director.last_menu_choice == &"quit":
		_director.force_end_game()
		return
	while (
		generation == _director._play_generation
		and not _director._play_session.is_play_cancelled()
	):
		await _director.get_tree().process_frame


func play_dialogue(file_name: StringName, cue: String) -> void:
	if cue.is_empty():
		push_error("DirectorBeatCommands.play_dialogue: cue is empty")
		return
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue == null:
		push_error("DirectorBeatCommands.play_dialogue: catalogue is null")
		return
	var item: SceneBuildingItem = catalogue.get_item(Enums.AssetType.DIALOGUE, file_name)
	if item == null:
		push_error("DirectorBeatCommands.play_dialogue: missing %s in catalogue" % file_name)
		return
	if not item.loaded or item.resource == null:
		push_error("DirectorBeatCommands.play_dialogue: %s not loaded" % file_name)
		return
	var resource: DialogueResource = item.resource as DialogueResource
	if resource == null:
		push_error("DirectorBeatCommands.play_dialogue: %s is not a DialogueResource" % file_name)
		return
	if _director._presentation.dialogue_runner == null:
		push_error("DirectorBeatCommands.play_dialogue: dialogue_runner is null")
		return
	if _director.game_state == null:
		push_error("DirectorBeatCommands.play_dialogue: game_state is null")
		return
	if _director.dialogue_bookmark != null:
		_director.dialogue_bookmark.begin_dialogue(String(file_name), cue)
	if _director._midload_active and not _director._midload_landed:
		var target_file: String = _director.get_midload_target_dialogue_file()
		var on_target_file: bool = (
			target_file.is_empty() or target_file == String(file_name)
		)
		var target_line: String = _director.get_midload_target_line_id()
		if on_target_file and target_line.is_empty():
			if _director._midload_helper != null:
				await _director._midload_helper.finish_land()
			await _director._presentation.dialogue_runner.play(
				resource, cue, [_director.game_state, _director]
			)
			return
		var land_id: String = target_line if on_target_file else ""
		await _director._presentation.dialogue_runner.play_catchup(
			resource,
			cue,
			[_director.game_state, _director],
			land_id,
			_director.get_midload_choice_indices(),
			_director.get_midload_choice_cursor(),
		)
		return
	await _director._presentation.dialogue_runner.play(
		resource, cue, [_director.game_state, _director]
	)


func play_credits(meta: MetaProgress) -> void:
	if _director.is_gallery_replay_active():
		return
	if meta == null:
		push_error("DirectorBeatCommands.play_credits: meta is null")
		return
	if _director._presentation.dialogue_runner == null:
		push_error("DirectorBeatCommands.play_credits: dialogue_runner is null")
		return
	var novel: NovelHandler = (
		_director._presentation.dialogue_runner.get_parent() as NovelHandler
	)
	if novel == null:
		push_error("DirectorBeatCommands.play_credits: NovelHandler missing")
		return
	await novel.play_credits(meta, _director.save_coordinator)


func delay_ms(milliseconds: int) -> void:
	if milliseconds < 0:
		push_error("DirectorBeatCommands.delay_ms: milliseconds must be >= 0 (got %s)" % milliseconds)
		return
	if milliseconds == 0:
		return
	var generation: int = _director._play_generation
	var deadline_msec: int = Time.get_ticks_msec() + milliseconds
	while Time.get_ticks_msec() < deadline_msec:
		if (
			generation != _director._play_generation
			or _director._play_session.is_play_cancelled()
		):
			return
		await _director.get_tree().process_frame


func clear_log() -> void:
	if _director._presentation.log_handler == null:
		return
	_director._presentation.log_handler.clear_lines()
