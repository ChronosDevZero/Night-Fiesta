class_name DialogueVoTracker
extends RefCounted
## Pending dialogue VO files for log replay / choice-row binding.
## Dict shape: `{ "file": StringName, "volume_db": float }`.


var _pending_log_vo: StringName = &""
var _pending_log_vo_db: float = 0.0
## Prior VO in the same mutation batch (e.g. Cia choice before client reply).
var _pending_choice_vo: StringName = &""
var _pending_choice_vo_db: float = 0.0


## Instruction [sound] VO play — stash prior pending as choice VO when batching.
func note_play_vo(file_name: StringName, volume_db: float) -> void:
	if _pending_log_vo != &"":
		_pending_choice_vo = _pending_log_vo
		_pending_choice_vo_db = _pending_log_vo_db
	_pending_log_vo = file_name
	_pending_log_vo_db = volume_db


## Dialogue-line VO — replaces pending log VO without choice stash.
func note_dialogue_vo(file_name: StringName, volume_db: float) -> void:
	_pending_log_vo = file_name
	_pending_log_vo_db = volume_db


func take_pending_log_vo() -> Dictionary:
	var pending: Dictionary = {
		"file": _pending_log_vo,
		"volume_db": _pending_log_vo_db,
	}
	_pending_log_vo = &""
	_pending_log_vo_db = 0.0
	return pending


func take_pending_choice_vo() -> Dictionary:
	var file: StringName = _pending_choice_vo
	var volume_db: float = _pending_choice_vo_db
	_pending_choice_vo = &""
	_pending_choice_vo_db = 0.0
	return {
		"file": file,
		"volume_db": volume_db,
	}


func clear() -> void:
	_pending_log_vo = &""
	_pending_log_vo_db = 0.0
	_pending_choice_vo = &""
	_pending_choice_vo_db = 0.0
