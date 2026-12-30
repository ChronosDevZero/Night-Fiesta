class_name GameStateSaveData
extends SaveData
## Packs / unpacks [GameState] night fields into the save slot.


const SAVE_ID: String = "game_state"
const VERSION: int = 1


func set_data() -> void:
	var gs: GameState = owner as GameState
	if gs == null:
		push_error("GameStateSaveData.set_data: owner is not GameState")
		return
	data = {
		"current_actor_id": String(gs.current_actor_id),
		"info": gs.info,
		"scene_id": String(gs.scene_id),
		"client_index": gs.client_index,
		"outcome_joined": gs.outcome_joined,
		"visit_resolved": gs.visit_resolved,
		"randy_revealed": gs.randy_revealed,
		"client_speaker": gs.client_speaker,
		"outcomes": gs.outcomes.duplicate(true),
	}


func copy_data() -> void:
	var gs: GameState = owner as GameState
	if gs == null:
		push_error("GameStateSaveData.copy_data: owner is not GameState")
		return
	if data.is_empty():
		return
	gs.current_actor_id = StringName(str(data.get("current_actor_id", "")))
	gs.info = int(data.get("info", 0))
	if gs.debug_full_info:
		gs.info = GameState.DEBUG_FULL_INFO
	gs.scene_id = StringName(str(data.get("scene_id", "")))
	gs.client_index = int(data.get("client_index", 0))
	gs.outcome_joined = bool(data.get("outcome_joined", false))
	gs.visit_resolved = bool(data.get("visit_resolved", false))
	gs.randy_revealed = bool(data.get("randy_revealed", false))
	gs.client_speaker = str(data.get("client_speaker", ""))
	var raw_outcomes: Variant = data.get("outcomes", {})
	if raw_outcomes is Dictionary:
		gs.outcomes = (raw_outcomes as Dictionary).duplicate(true)
	else:
		gs.outcomes = {}
