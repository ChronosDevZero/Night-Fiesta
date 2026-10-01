class_name Orchestrator
extends Node

## Top-level wiring for play systems: boot menu, Continue / New Game, pause→menu, app quit.


## When true, boots DebugSceneNodeTree + Q/W/R god nav (host = this node).
@export var god_mode: bool = false

const _SAVE_INDICATOR_SCENE: PackedScene = preload(
	"res://scenes/save/save_indicator_handler.tscn"
)

var builder: SceneBuilder
var director: SceneDirector
var scene_tree: SceneNodeTree
var game_state: GameState
var meta_progress: MetaProgress
var dialogue_bookmark: DialogueBookmark
var log_history: LogHistory
var save_coordinator: SaveCoordinator

var _cancelable := CancelableObject.new()
var _quit_started: bool = false
var _flow_busy: bool = false
var _save_indicator: SaveIndicatorHandler


func _ready() -> void:
	call_deferred("_boot")


func _exit_tree() -> void:
	_unregister_god_nav()
	_disconnect_close_request()


func _boot() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.set_auto_accept_quit(false)
		var root_window: Window = tree.root
		if (
			root_window != null
			and not root_window.close_requested.is_connected(_on_window_close_requested)
		):
			root_window.close_requested.connect(_on_window_close_requested)
	_cancelable.mint_root(_on_object_cancelled)
	game_state = GameState.new()
	game_state.debug_full_info = god_mode
	meta_progress = MetaProgress.new()
	dialogue_bookmark = DialogueBookmark.new()
	log_history = LogHistory.new()
	save_coordinator = SaveCoordinator.new()
	if not save_coordinator.became_idle.is_connected(_on_save_became_idle):
		save_coordinator.became_idle.connect(_on_save_became_idle)
	_bind_save_owners()
	if god_mode:
		game_state.debug_full_info = true
		game_state.info = GameState.DEBUG_FULL_INFO
	_spawn_save_indicator()
	builder = SceneBuilder.new()
	var stage_slot: Node = get_parent().get_node_or_null("StageSlot")
	if stage_slot == null:
		push_error("Orchestrator._boot: StageSlot missing under Shell")
		return
	director = SceneDirector.new()
	director.name = "SceneDirector"
	director.init(builder, game_state, stage_slot)
	director.set_dialogue_bookmark(dialogue_bookmark)
	director.set_log_history(log_history)
	director.set_save_coordinator(save_coordinator)
	director.set_meta_progress(meta_progress)
	director.game_ended.connect(_on_game_ended)
	director.scene_started.connect(_on_scene_started)
	director.menu_flow_chosen.connect(_on_menu_flow_chosen)
	director.return_to_menu_requested.connect(_on_return_to_menu_requested)
	add_child(director)
	if god_mode:
		scene_tree = SceneNodeTreeBuilder.build_debug_scene_nodes(game_state)
	else:
		scene_tree = SceneNodeTreeBuilder.build_scene_nodes(game_state)
	scene_tree.init(director)
	scene_tree.bind_root_token(_cancelable.object_token)
	if god_mode:
		var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
		if debug_tree == null:
			push_error("Orchestrator._boot: god_mode tree is not DebugSceneNodeTree")
		else:
			debug_tree.register_nav_input(self)
	scene_tree.start()


func _on_save_became_idle(play_sfx: bool = false) -> void:
	if play_sfx:
		UiSfxPlayer.play(&"sfx_save_write.wav")


func _bind_save_owners() -> void:
	var data: DataService = ServicesManager.get_service(Enums.ServiceType.DATA) as DataService
	if data == null:
		push_error("Orchestrator._bind_save_owners: DataService missing")
		return
	data.load_data(
		game_state,
		Enums.DataType.GAME_STATE,
		GameStateSaveData.SAVE_ID,
		GameStateSaveData.VERSION,
	)
	data.load_data(
		meta_progress,
		Enums.DataType.META,
		MetaSaveData.SAVE_ID,
		MetaSaveData.VERSION,
	)
	data.load_data(
		dialogue_bookmark,
		Enums.DataType.BOOKMARK,
		BookmarkSaveData.SAVE_ID,
		BookmarkSaveData.VERSION,
	)
	data.load_data(
		log_history,
		Enums.DataType.LOG,
		LogSaveData.SAVE_ID,
		LogSaveData.VERSION,
	)
	var settings: SettingsService = (
		ServicesManager.get_service(Enums.ServiceType.SETTINGS) as SettingsService
	)
	if settings == null:
		push_error("Orchestrator._bind_save_owners: SettingsService missing")
		return
	settings.set_save_coordinator(save_coordinator)
	data.load_data(
		settings,
		Enums.DataType.SETTINGS,
		SettingsSaveData.SAVE_ID,
		SettingsSaveData.VERSION,
	)


func _spawn_save_indicator() -> void:
	var shell: Node = get_parent()
	if shell == null:
		push_error("Orchestrator._spawn_save_indicator: Shell missing")
		return
	_save_indicator = _SAVE_INDICATOR_SCENE.instantiate() as SaveIndicatorHandler
	if _save_indicator == null:
		push_error("Orchestrator._spawn_save_indicator: failed to instantiate indicator")
		return
	_save_indicator.name = "SaveIndicatorHandler"
	shell.add_child(_save_indicator)
	_save_indicator.bind_save_coordinator(save_coordinator)


func _on_scene_started(node: SceneNode) -> void:
	if node == null:
		return
	if game_state != null:
		game_state.set_scene_from_enum(node.scene_id)
	var gallery_replay: bool = (
		director != null and director.is_gallery_replay_active()
	)
	if node.scene_id == Enums.SceneId.MAIN_MENU and director != null:
		director.end_gallery_replay()
		gallery_replay = false
	# Menu must not wipe mid-run bookmark (Continue relies on it).
	# Gallery replay must not stamp the ending as the Continue bookmark.
	if (
		dialogue_bookmark != null
		and node.scene_id != Enums.SceneId.MAIN_MENU
		and not gallery_replay
	):
		dialogue_bookmark.begin_scene(node.scene_id)
	if meta_progress != null:
		var ending_id: Enums.EndingId = MetaProgress.ending_id_for_scene(node.scene_id)
		if ending_id != Enums.EndingId.NONE:
			meta_progress.unlock_ending(ending_id)
	if director != null and director.is_midload_active():
		return
	if gallery_replay:
		return
	if save_coordinator != null:
		save_coordinator.request_save()


func _on_menu_flow_chosen(choice: StringName) -> void:
	if _flow_busy:
		return
	match choice:
		&"continue":
			_continue_from_menu()
		&"new_game":
			_new_game_from_menu()
		&"ending_replay":
			_ending_replay_from_menu()
		&"quit":
			pass  # Director force_end_game → _on_game_ended
		_:
			push_error("Orchestrator: unknown menu choice %s" % choice)


func _on_return_to_menu_requested() -> void:
	_return_to_menu()


func _continue_from_menu() -> void:
	if dialogue_bookmark != null and dialogue_bookmark.has_progress:
		_flow_busy = true
		if director != null:
			director.end_gallery_replay()
		_hop_teardown(false)
		scene_tree.start_from_bookmark(dialogue_bookmark)
		_flow_busy = false
		return
	# Completed run (or Continue with soft start): first night scene, keep meta.
	_start_fresh_night(false)


func _new_game_from_menu() -> void:
	_start_fresh_night(true)


func _ending_replay_from_menu() -> void:
	if director == null or scene_tree == null:
		push_error("Orchestrator._ending_replay_from_menu: director/tree missing")
		return
	var ending_id: Enums.EndingId = director.pending_ending_replay
	var scene_id: Enums.SceneId = MetaProgress.scene_id_for_ending(ending_id)
	if scene_id == Enums.SceneId.NONE:
		push_error("Orchestrator._ending_replay_from_menu: bad ending %s" % ending_id)
		director.end_gallery_replay()
		return
	var ending_node: SceneNode = scene_tree.find_node_by_scene_id(scene_id)
	if ending_node == null:
		push_error("Orchestrator._ending_replay_from_menu: node missing for %s" % scene_id)
		director.end_gallery_replay()
		return
	_flow_busy = true
	director.begin_gallery_replay()
	_hop_teardown(false)
	scene_tree.play_at(ending_node)
	_flow_busy = false


func _start_fresh_night(is_new_game: bool) -> void:
	_flow_busy = true
	if director != null:
		director.end_gallery_replay()
	_hop_teardown(true)
	if dialogue_bookmark != null:
		dialogue_bookmark.clear()
	if log_history != null:
		log_history.clear()
	if is_new_game and meta_progress != null:
		meta_progress.clear_run_completed()
	if save_coordinator != null:
		save_coordinator.request_save()
	var intro: SceneNode = scene_tree.get_first_night_node()
	if intro == null:
		push_error("Orchestrator: INTRO node missing")
		_flow_busy = false
		return
	scene_tree.play_at(intro)
	_flow_busy = false


func _return_to_menu() -> void:
	if _flow_busy:
		return
	_flow_busy = true
	if director != null:
		director.end_gallery_replay()
	_hop_teardown(false)
	var menu: SceneNode = scene_tree.get_menu_node()
	if menu == null:
		push_error("Orchestrator: MAIN_MENU node missing")
		_flow_busy = false
		return
	scene_tree.play_at(menu)
	_flow_busy = false


## Mirror god-hop teardown. Keep Orchestrator root alive.
func _hop_teardown(reset_night_state: bool) -> void:
	if director == null:
		return
	director.abort_play_for_hop()
	if director.spawner != null:
		director.spawner.despawn_all()
	if director.builder != null:
		director.builder.wipe_catalogue()
	if reset_night_state and game_state != null:
		game_state.reset_all()
	_clear_input_block_layers()


func _clear_input_block_layers() -> void:
	var input: InputService = (
		ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	)
	if input != null:
		input.clear_block_layers()


func _on_object_cancelled() -> void:
	_unregister_god_nav()
	scene_tree = null
	director = null
	builder = null
	game_state = null
	meta_progress = null
	dialogue_bookmark = null
	log_history = null
	save_coordinator = null
	if is_inside_tree():
		queue_free()


func _unregister_god_nav() -> void:
	var debug_tree: DebugSceneNodeTree = scene_tree as DebugSceneNodeTree
	if debug_tree != null:
		debug_tree.unregister_nav_input()


## Menu Quit / explicit force_end_game only — endings return via tree → menu.
func _on_game_ended() -> void:
	_quit_app()


func _on_window_close_requested() -> void:
	_quit_app()


func _disconnect_close_request() -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	if tree.root.close_requested.is_connected(_on_window_close_requested):
		tree.root.close_requested.disconnect(_on_window_close_requested)


## Flush save, then quit. Menu Quit + window close only.
func _quit_app() -> void:
	if _quit_started:
		return
	_quit_started = true
	_disconnect_close_request()
	_unregister_god_nav()
	if save_coordinator != null:
		save_coordinator.request_save()
		await save_coordinator.await_idle(get_tree())
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
	get_tree().quit(0)
