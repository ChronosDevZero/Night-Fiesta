class_name GameState
extends RefCounted
## Live night snapshot. Owned by Orchestrator; passed into dialogue as extra_game_states.


signal state_changed

const OUTCOME_JOINED: String = "joined"
const OUTCOME_LEFT: String = "left"
## Left the tent but still counts as a join credit (Constance redeem).
const OUTCOME_REDEEMED: String = "redeemed"

const ESCAPE_JOIN_CREDITS: int = 2
const CLIENT_COUNT: int = 5
## God-mode playtest floor so every info gate (highest: Constance redeem ≥14) stays open.
const DEBUG_FULL_INFO: int = 99

var current_actor_id: StringName = &""
var info: int = 0
var scene_id: StringName = &""
var client_index: int = 0
var outcome_joined: bool = false
var visit_resolved: bool = false
var randy_revealed: bool = false
var client_speaker: String = ""
## actor_id string → joined | left | redeemed
var outcomes: Dictionary = {}
## When true, mutators no-op (mid-load catch-up). Presentation `do run` still runs.
var mutations_frozen: bool = false
## When true (Orchestrator god_mode), resets set info to [constant DEBUG_FULL_INFO].
var debug_full_info: bool = false


func set_mutations_frozen(frozen: bool) -> void:
	mutations_frozen = frozen


func reset_for_client(actor_id: StringName, index: int = -1) -> void:
	if mutations_frozen:
		return
	current_actor_id = actor_id
	info = _info_after_reset()
	outcome_joined = false
	visit_resolved = false
	# randy_revealed survives the night — only [method reset_all] / New Game clears it.
	client_speaker = ""
	if index >= 0:
		client_index = index
	state_changed.emit()


## Full wipe for New Game / soft night start / god hop (outcomes + visit + Houdini reveal).
func reset_all() -> void:
	if mutations_frozen:
		return
	current_actor_id = &""
	info = _info_after_reset()
	scene_id = &""
	client_index = 0
	outcome_joined = false
	visit_resolved = false
	randy_revealed = false
	client_speaker = ""
	outcomes.clear()
	state_changed.emit()


func _info_after_reset() -> int:
	if debug_full_info:
		return DEBUG_FULL_INFO
	return 0


func add_info(delta: int) -> void:
	if mutations_frozen:
		return
	info += delta
	if delta > 0:
		UiSfxPlayer.play(&"sfx_info_gain.wav")
	state_changed.emit()


func set_scene_id(next_scene_id: StringName) -> void:
	scene_id = next_scene_id
	state_changed.emit()


func set_scene_from_enum(next_scene_id: Enums.SceneId) -> void:
	if next_scene_id == Enums.SceneId.NONE:
		set_scene_id(&"")
		return
	var key: String = Enums.SceneId.find_key(next_scene_id)
	if key.is_empty():
		set_scene_id(StringName(str(int(next_scene_id))))
		return
	set_scene_id(StringName(key))


func set_speaker(speaker_name: String) -> void:
	if mutations_frozen:
		return
	client_speaker = speaker_name
	state_changed.emit()


func reveal_randy_as_harry() -> void:
	if mutations_frozen:
		return
	randy_revealed = true
	client_speaker = "Harry"
	state_changed.emit()


## Apply saved Houdini reveal to [member client_speaker] (e.g. conclude after Continue).
## Runs even while mutations are frozen — display sync from the persisted flag, not progression.
func sync_randy_speaker() -> void:
	client_speaker = "Harry" if randy_revealed else "Randy"
	state_changed.emit()


func mark_joined() -> void:
	if mutations_frozen:
		return
	_resolve_visit(OUTCOME_JOINED, true)


func mark_left() -> void:
	if mutations_frozen:
		return
	_resolve_visit(OUTCOME_LEFT, false)


## Constance redeem: leaves tent, still +1 join credit; counts as not-joined for Sacrifice.
func mark_redeemed() -> void:
	if mutations_frozen:
		return
	_resolve_visit(OUTCOME_REDEEMED, false)


func get_outcome(actor_id: StringName) -> String:
	return str(outcomes.get(String(actor_id), ""))


func joined_tent_count() -> int:
	var count: int = 0
	for key: Variant in outcomes:
		if str(outcomes[key]) == OUTCOME_JOINED:
			count += 1
	return count


func not_joined_count() -> int:
	var count: int = 0
	for key: Variant in outcomes:
		var value: String = str(outcomes[key])
		if value == OUTCOME_LEFT or value == OUTCOME_REDEEMED:
			count += 1
	return count


func join_credits() -> int:
	var count: int = 0
	for key: Variant in outcomes:
		var value: String = str(outcomes[key])
		if value == OUTCOME_JOINED or value == OUTCOME_REDEEMED:
			count += 1
	return count


func resolve_ending() -> Enums.EndingId:
	if not_joined_count() >= CLIENT_COUNT:
		return Enums.EndingId.SACRIFICE
	if joined_tent_count() >= CLIENT_COUNT:
		return Enums.EndingId.APOCALYPSE
	if join_credits() >= ESCAPE_JOIN_CREDITS:
		return Enums.EndingId.ESCAPE
	if join_credits() >= 1:
		return Enums.EndingId.SINNER
	return Enums.EndingId.SACRIFICE


func _resolve_visit(outcome: String, joined_flag: bool) -> void:
	visit_resolved = true
	outcome_joined = joined_flag
	if current_actor_id != &"":
		outcomes[String(current_actor_id)] = outcome
	state_changed.emit()
