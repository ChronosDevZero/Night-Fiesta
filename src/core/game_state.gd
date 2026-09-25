class_name GameState
extends RefCounted
## Live night snapshot. Owned by Orchestrator; passed into dialogue as extra_game_states.


signal state_changed

const OUTCOME_JOINED: String = "joined"
const OUTCOME_LEFT: String = "left"

var current_actor_id: StringName = &""
var info: int = 0
var scene_id: StringName = &""
var client_index: int = 0
var outcome_joined: bool = false
var visit_resolved: bool = false
var randy_revealed: bool = false
var client_speaker: String = ""
## actor_id string → "joined" | "left"
var outcomes: Dictionary = {}


func reset_for_client(actor_id: StringName, index: int = -1) -> void:
	current_actor_id = actor_id
	info = 0
	outcome_joined = false
	visit_resolved = false
	randy_revealed = false
	client_speaker = ""
	if index >= 0:
		client_index = index
	state_changed.emit()


## Full wipe for god-mode hop (outcomes + visit + speaker).
func reset_all() -> void:
	current_actor_id = &""
	info = 0
	scene_id = &""
	client_index = 0
	outcome_joined = false
	visit_resolved = false
	randy_revealed = false
	client_speaker = ""
	outcomes.clear()
	state_changed.emit()


func add_info(delta: int) -> void:
	info += delta
	state_changed.emit()


func set_scene_id(next_scene_id: StringName) -> void:
	scene_id = next_scene_id
	state_changed.emit()


func set_speaker(speaker_name: String) -> void:
	client_speaker = speaker_name
	state_changed.emit()


func reveal_randy_as_harry() -> void:
	randy_revealed = true
	client_speaker = "Harry"
	state_changed.emit()


func mark_joined() -> void:
	_resolve_visit(true)


func mark_left() -> void:
	_resolve_visit(false)


func get_outcome(actor_id: StringName) -> String:
	return str(outcomes.get(String(actor_id), ""))


func _resolve_visit(joined: bool) -> void:
	visit_resolved = true
	outcome_joined = joined
	if current_actor_id != &"":
		outcomes[String(current_actor_id)] = OUTCOME_JOINED if joined else OUTCOME_LEFT
	state_changed.emit()
