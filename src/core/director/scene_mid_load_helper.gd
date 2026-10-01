class_name SceneMidLoadHelper
extends RefCounted
## Replays a SceneNode to a [DialogueBookmark] under black cover.
## Freezes [GameState], mutes log, skips delays / cold-open mix / one-shot SFX,
## snaps bg+actors, auto-advances dialogue. Looping SFX beds still start;
## matching stop / stop_loops instructions still run (missing id is a no-op).


var _director: SceneDirector
var _gate_pushed: bool = false
## Last instruction VO skipped during catch-up — replayed on land.
var _stashed_vo_file: StringName = &""
var _stashed_vo_fade_sec: float = 0.0
var _stashed_vo_db: float = 0.0


func _init(p_director: SceneDirector) -> void:
	_director = p_director


## Entry used by [SceneDirector.play_node_from_bookmark].
func begin_catchup(bookmark: DialogueBookmark) -> void:
	if _director == null:
		push_error("SceneMidLoadHelper.begin_catchup: director is null")
		return
	if bookmark == null or not bookmark.has_progress:
		push_error("SceneMidLoadHelper.begin_catchup: bookmark has no progress")
		return
	if _director.game_state != null:
		_director.game_state.set_mutations_frozen(true)
	bookmark.suppress_writes = true
	if _director.log_history != null:
		_director.log_history.suppress_append = true
	_director._midload_active = true
	_director._midload_landed = false
	_clear_stashed_vo()
	_director.set_midload_catchup_targets(
		bookmark.line_id,
		bookmark.dialogue_file,
		bookmark.choice_indices,
	)
	_push_gate()
	if _director._presentation.transition_handler != null:
		_director._presentation.transition_handler.set_covered(true)


func finish_land() -> void:
	if _director == null:
		return
	if _director._midload_landed:
		return
	_director._midload_landed = true
	_director._midload_active = false
	_director.clear_midload_catchup_targets()
	if _director.game_state != null:
		_director.game_state.set_mutations_frozen(false)
	if _director.dialogue_bookmark != null:
		_director.dialogue_bookmark.suppress_writes = false
	if _director.log_history != null:
		_director.log_history.suppress_append = false
	_pop_gate()
	if _director._presentation.transition_handler != null:
		await _director._presentation.transition_handler.start_transition(
			Enums.TransitionId.FADE_FROM_BLACK
		)
	_play_stashed_vo()


func abort_catchup() -> void:
	if _director == null:
		return
	_director._midload_active = false
	_director._midload_landed = false
	_director.clear_midload_catchup_targets()
	_clear_stashed_vo()
	if _director.game_state != null:
		_director.game_state.set_mutations_frozen(false)
	if _director.dialogue_bookmark != null:
		_director.dialogue_bookmark.suppress_writes = false
	if _director.log_history != null:
		_director.log_history.suppress_append = false
	_pop_gate()


## Catch-up skipped this line — drop any VO stashed for it.
func clear_stashed_vo() -> void:
	_clear_stashed_vo()


## Record VO that would have played on the eventual land line.
func stash_vo(file_name: StringName, fade_in_sec: float, volume_db: float) -> void:
	if file_name == &"":
		return
	_stashed_vo_file = file_name
	_stashed_vo_fade_sec = fade_in_sec
	_stashed_vo_db = volume_db


func should_skip_step(step: InstructionStep) -> bool:
	if _director == null or not _director._midload_active or _director._midload_landed:
		return false
	if step == null or not step.action.is_valid():
		return false
	var method_name: String = str(step.action.get_method())
	match method_name:
		"run_transition":
			return true
		"run_flash":
			return true
		"delay_ms":
			return true
		"clear_log":
			return true
		"run_sound_stop_all", "run_sound_volume":
			return true
		"run_sound_play":
			return _sound_play_should_skip(step.action)
		"run_sound_stop_kind":
			return _sound_stop_kind_is_non_ost(step.action)
		"run_sound_stop", "run_sound_stop_loops":
			# Beds start during catch-up — honor stops so they do not leak past
			# their cut (SoundHandler.stop already returns if id is missing).
			return false
		"run_overlay_show", "run_overlay_hide", "run_overlay_clear":
			return true
		"run_overlay_fade_in", "run_overlay_fade_out":
			return true
		"run_overlay_black_show", "run_overlay_black_hide":
			return true
		"run_screen_text":
			return true
		"run_balloon_hide", "run_balloon_show":
			return true
		_:
			return false


## OST builds bed. VO reaches play() so land can stash. Looping SFX beds start;
## one-shot SFX skipped.
func _sound_play_should_skip(action: Callable) -> bool:
	var args: Array = action.get_bound_arguments()
	if args.is_empty():
		return true
	var kind: Variant = args[0]
	if kind is int:
		var sound_kind: int = int(kind)
		if sound_kind == int(Enums.SoundKind.OST):
			return false
		if sound_kind == int(Enums.SoundKind.VO):
			return false
		# [kind, file, fade, from, volume, loop] — keep looping SFX beds under dialogue.
		if sound_kind == int(Enums.SoundKind.SFX) and args.size() >= 6 and bool(args[5]):
			return false
	return true


func _sound_stop_kind_is_non_ost(action: Callable) -> bool:
	var args: Array = action.get_bound_arguments()
	if args.is_empty():
		return true
	var kind: Variant = args[0]
	if kind is int:
		return int(kind) != int(Enums.SoundKind.OST)
	return true


func _play_stashed_vo() -> void:
	if _stashed_vo_file == &"":
		return
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		_clear_stashed_vo()
		return
	helper.play_vo(_stashed_vo_file, _stashed_vo_fade_sec, _stashed_vo_db)
	_clear_stashed_vo()


func _clear_stashed_vo() -> void:
	_stashed_vo_file = &""
	_stashed_vo_fade_sec = 0.0
	_stashed_vo_db = 0.0


func _push_gate() -> void:
	if _gate_pushed:
		return
	var input: InputService = (
		ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	)
	if input == null:
		return
	var keep: Array[GateRegistrar] = []
	var god_reg: GateRegistrar = input.get_registrar(&"god_mode")
	if god_reg != null:
		keep.append(god_reg)
	input.block_all_except(keep)
	_gate_pushed = true


func _pop_gate() -> void:
	if not _gate_pushed:
		return
	var input: InputService = (
		ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	)
	if input != null:
		input.restore_blocked()
	_gate_pushed = false
