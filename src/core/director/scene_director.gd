class_name SceneDirector
extends Node

signal scene_started(node: SceneNode)
signal scene_finished(node: SceneNode)
signal game_ended
## Main menu picked Continue / New Game / Quit (Orchestrator handles hops).
signal menu_flow_chosen(choice: StringName)
## Pause Quit — return to title without quitting the app.
signal return_to_menu_requested

const RESOURCE_WAIT_TIMEOUT_SEC: float = 10.0

var builder: SceneBuilder
var game_state: GameState
var spawner: SceneSpawner
var dialogue_bookmark: DialogueBookmark
var log_history: LogHistory
var save_coordinator: SaveCoordinator
var meta_progress: MetaProgress
## Last main-menu flow pick: continue | new_game | quit (empty if none yet).
var last_menu_choice: StringName = &""
## Mint only if null; reuse on normal advance; cancel+null on hop.
var scene_token: CancellationToken

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _presentation := DirectorPresentationBridge.new()
var _catalogue: SceneBuildingItemsCatalogue
var _sound_helper: SoundCueHelper
var _sound_cmds: DirectorSoundCommands
var _actor_cmds: DirectorActorCommands
var _beat_cmds: DirectorBeatCommands
var _overlay_cmds: DirectorOverlayCommands
var _balloon_cmds: DirectorBalloonCommands
var _play_session: DirectorPlaySession
var _busy: bool = false
var _playing: SceneNode
var _end_scene: bool = false
var _end_game: bool = false
var _paused_by_log: bool = false
var _paused_by_pause_menu: bool = false
## Captured at play start — hop must not revive a cancelled coroutine.
var _active_scene_token: CancellationToken
var _play_generation: int = 0
var _midload_helper: SceneMidLoadHelper
var _instruction_runner: DirectorInstructionRunner
var _midload_active: bool = false
var _midload_landed: bool = false
var _midload_target_line_id: String = ""
var _midload_target_dialogue_file: String = ""
var _midload_choice_indices: Array[int] = []
var _midload_choice_cursor: int = 0
## Gallery ending replay: no bookmark writes, no saves, skip credits.
var _gallery_replay_active: bool = false
var pending_ending_replay: Enums.EndingId = Enums.EndingId.NONE


func init(p_builder: SceneBuilder, p_game_state: GameState, stage_slot: Node) -> void:
	if p_builder == null or p_game_state == null or stage_slot == null:
		push_error("SceneDirector.init: builder, game_state, and stage_slot are required")
		return
	builder = p_builder
	game_state = p_game_state
	spawner = SceneSpawner.new(stage_slot)
	_sound_helper = SoundCueHelper.new(self)
	_midload_helper = SceneMidLoadHelper.new(self)
	_instruction_runner = DirectorInstructionRunner.new(self)
	_sound_cmds = DirectorSoundCommands.new(self)
	_actor_cmds = DirectorActorCommands.new(self)
	_beat_cmds = DirectorBeatCommands.new(self)
	_overlay_cmds = DirectorOverlayCommands.new(self)
	_balloon_cmds = DirectorBalloonCommands.new(self)
	_play_session = DirectorPlaySession.new(self)


func set_dialogue_bookmark(bookmark: DialogueBookmark) -> void:
	dialogue_bookmark = bookmark
	_presentation.set_bookmark(bookmark)


func set_log_history(history: LogHistory) -> void:
	log_history = history
	_presentation.set_log_history(history)


func set_save_coordinator(coordinator: SaveCoordinator) -> void:
	save_coordinator = coordinator


func set_meta_progress(meta: MetaProgress) -> void:
	meta_progress = meta


func is_midload_active() -> bool:
	return _midload_active and not _midload_landed


func is_gallery_replay_active() -> bool:
	return _gallery_replay_active


func begin_gallery_replay() -> void:
	_gallery_replay_active = true
	if dialogue_bookmark != null:
		dialogue_bookmark.suppress_writes = true


func end_gallery_replay() -> void:
	_gallery_replay_active = false
	pending_ending_replay = Enums.EndingId.NONE
	if dialogue_bookmark != null:
		dialogue_bookmark.suppress_writes = false


func request_save() -> void:
	if is_midload_active() or is_gallery_replay_active():
		return
	if save_coordinator == null:
		push_error("SceneDirector.request_save: save_coordinator is null")
		return
	save_coordinator.request_save()


func get_sound_helper() -> SoundCueHelper:
	if _sound_helper == null:
		push_error("SceneDirector.get_sound_helper: helper not constructed (call init)")
		return null
	return _sound_helper


func get_building_catalogue() -> SceneBuildingItemsCatalogue:
	return _catalogue


func _ready() -> void:
	_ref.setup(self, Enums.RefObjectName.DIRECTOR)
	_ref.register_ref()
	_presentation.request(self)


func _exit_tree() -> void:
	_presentation.dispose()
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
	_presentation.dispose()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func cancel_scene_token() -> void:
	# Novel (and SoundHandler under it) die with scene_token; clear helper tracking so
	# remounted pools don't inherit stale same-OST no-ops.
	if _sound_helper != null:
		_sound_helper.clear_active_tracking()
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


func abort_play_for_hop() -> void:
	_play_session.abort_for_hop()


func play_node_from_bookmark(node: SceneNode, bookmark: DialogueBookmark) -> void:
	await _play_session.play_from_bookmark(node, bookmark)


func play_node(node: SceneNode) -> void:
	await _play_session.play_node(node)


# --- Instruction façades (InstructionCompiler binds these names) ---

func run_transition(transition_id: Enums.TransitionId) -> void:
	await _beat_cmds.run_transition(transition_id)

func run_flash(color: Color, peak_a: float, in_sec: float, out_sec: float) -> void:
	await _beat_cmds.run_flash(color, peak_a, in_sec, out_sec)

func wait_for_resource(asset_type: Enums.AssetType, resource_name: StringName) -> void:
	await _beat_cmds.wait_for_resource(asset_type, resource_name)

func ensure_spawned(file_name: StringName) -> void:
	_beat_cmds.ensure_spawned(file_name)

func run_await_main_menu() -> void:
	await _beat_cmds.run_await_main_menu()


func run_configure_main_menu() -> void:
	await _beat_cmds.run_configure_main_menu()

func request_return_to_menu() -> void:
	return_to_menu_requested.emit()

func play_dialogue(file_name: StringName, cue: String) -> void:
	await _beat_cmds.play_dialogue(file_name, cue)

func notify_midload_choices_consumed(next_cursor: int) -> void:
	_midload_choice_cursor = next_cursor


func get_midload_target_line_id() -> String:
	return _midload_target_line_id


func get_midload_target_dialogue_file() -> String:
	return _midload_target_dialogue_file


func get_midload_choice_indices() -> Array[int]:
	return _midload_choice_indices


func get_midload_choice_cursor() -> int:
	return _midload_choice_cursor


func set_midload_catchup_targets(
	line_id: String,
	dialogue_file: String,
	choice_indices: Array[int],
) -> void:
	_midload_target_line_id = line_id
	_midload_target_dialogue_file = dialogue_file
	_midload_choice_indices = choice_indices.duplicate()
	_midload_choice_cursor = 0


func clear_midload_catchup_targets() -> void:
	_midload_target_line_id = ""
	_midload_target_dialogue_file = ""
	_midload_choice_indices.clear()
	_midload_choice_cursor = 0


func emit_scene_started(node: SceneNode) -> void:
	scene_started.emit(node)


func emit_scene_finished(node: SceneNode) -> void:
	scene_finished.emit(node)


func emit_menu_flow_chosen(choice: StringName) -> void:
	menu_flow_chosen.emit(choice)


func notify_midload_landed() -> void:
	if _midload_helper != null:
		await _midload_helper.finish_land()

func play_credits(meta: MetaProgress) -> void:
	await _beat_cmds.play_credits(meta)

func play_credits_from_meta() -> void:
	await play_credits(meta_progress)

func run(line: String) -> void:
	await _instruction_runner.run(line)

func run_many(lines: Array) -> void:
	await _instruction_runner.run_many(lines)

func set_background(file_name: StringName) -> void:
	_actor_cmds.set_background(file_name)

func fade_in_background(file_name: StringName, duration_sec: float = 0.8) -> void:
	await _actor_cmds.fade_in_background(file_name, duration_sec)

func clear_actors() -> void:
	await _actor_cmds.clear_actors()

func run_actor_transition(
	file_name: StringName,
	transition_id: Enums.ActorTransitionId,
	slot: Enums.ActorSlot = Enums.ActorSlot.NONE,
	zoom: float = 1.0,
) -> void:
	await _actor_cmds.run_transition(file_name, transition_id, slot, zoom)

func delay_ms(milliseconds: int) -> void:
	await _beat_cmds.delay_ms(milliseconds)

func run_sound_play(
	kind: Enums.SoundKind,
	file_name: StringName,
	fade_in_sec: float = -1.0,
	from_position: float = 0.0,
	volume_linear: float = 1.0,
	loop: bool = false,
) -> void:
	_sound_cmds.play(kind, file_name, fade_in_sec, from_position, volume_linear, loop)

func run_sound_volume(file_name: StringName, factor: float, fade_sec: float = 0.0) -> void:
	_sound_cmds.set_volume(file_name, factor, fade_sec)

func run_sound_stop(file_name: StringName, fade_out_sec: float = -1.0) -> void:
	_sound_cmds.stop(file_name, fade_out_sec)

func run_sound_stop_kind(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	_sound_cmds.stop_kind(kind, fade_out_sec)

func run_sound_stop_loops(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	_sound_cmds.stop_loops(kind, fade_out_sec)

func run_sound_stop_all() -> void:
	_sound_cmds.stop_all()

func run_overlay_show(
	id: StringName,
	file_name: StringName,
	z: int,
	x: float,
	y: float,
	scale: float = 1.0,
	rot_deg: float = 0.0,
) -> void:
	_overlay_cmds.show_item(id, file_name, z, x, y, scale, rot_deg)

func run_overlay_hide(id: StringName) -> void:
	_overlay_cmds.hide_item(id)

func run_overlay_fade_in(id: StringName, duration_sec: float) -> void:
	await _overlay_cmds.fade_in(id, duration_sec)

func run_overlay_fade_out(id: StringName, duration_sec: float) -> void:
	await _overlay_cmds.fade_out(id, duration_sec)

func run_overlay_clear() -> void:
	_overlay_cmds.clear()

func run_overlay_black_show() -> void:
	_overlay_cmds.show_black()

func run_overlay_black_hide() -> void:
	_overlay_cmds.hide_black()

func run_screen_text(
	text: String,
	font_size: int,
	color: Color,
	hold_sec: float,
	fade_in_sec: float,
	fade_out_sec: float,
	subtitle: String = "",
	subtitle_font_size: int = 36,
	subtitle_fade_in_delay: float = 0.0,
	subtitle_fade_out_delay: float = 0.0,
) -> void:
	await _overlay_cmds.play_screen_text(
		text,
		font_size,
		color,
		hold_sec,
		fade_in_sec,
		fade_out_sec,
		subtitle,
		subtitle_font_size,
		subtitle_fade_in_delay,
		subtitle_fade_out_delay,
	)

func run_balloon_hide() -> void:
	await _balloon_cmds.hide_box()

func run_balloon_show() -> void:
	await _balloon_cmds.show_box()

func clear_log() -> void:
	_beat_cmds.clear_log()

func request_end_scene() -> void:
	_end_scene = true

func request_end_game() -> void:
	_end_game = true

func force_end_game() -> void:
	_end_game = true
	clear_playback_pause_reasons()
	_play_generation += 1
	_finish_play()
	game_ended.emit()

func _finish_play() -> void:
	_playing = null
	_busy = false
