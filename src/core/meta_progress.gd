class_name MetaProgress
extends RefCounted
## Lifetime meta outside the night wipe: ending unlocks, credits_seen, run_completed.
## Owned by Orchestrator; New Game must not clear this.


signal meta_changed

var endings_unlocked: Array[int] = []
var credits_seen: bool = false
var run_completed: bool = false


static func ending_id_for_scene(scene_id: Enums.SceneId) -> Enums.EndingId:
	match scene_id:
		Enums.SceneId.ENDING_SACRIFICE:
			return Enums.EndingId.SACRIFICE
		Enums.SceneId.ENDING_SINNER:
			return Enums.EndingId.SINNER
		Enums.SceneId.ENDING_ESCAPE:
			return Enums.EndingId.ESCAPE
		Enums.SceneId.ENDING_APOCALYPSE:
			return Enums.EndingId.APOCALYPSE
		_:
			return Enums.EndingId.NONE


static func scene_id_for_ending(ending_id: Enums.EndingId) -> Enums.SceneId:
	match ending_id:
		Enums.EndingId.SACRIFICE:
			return Enums.SceneId.ENDING_SACRIFICE
		Enums.EndingId.SINNER:
			return Enums.SceneId.ENDING_SINNER
		Enums.EndingId.ESCAPE:
			return Enums.SceneId.ENDING_ESCAPE
		Enums.EndingId.APOCALYPSE:
			return Enums.SceneId.ENDING_APOCALYPSE
		_:
			return Enums.SceneId.NONE


func has_ending(ending_id: Enums.EndingId) -> bool:
	if ending_id == Enums.EndingId.NONE:
		return false
	return endings_unlocked.has(int(ending_id))


## Returns true if this ending was newly unlocked.
func unlock_ending(ending_id: Enums.EndingId) -> bool:
	if ending_id == Enums.EndingId.NONE:
		return false
	var value: int = int(ending_id)
	if endings_unlocked.has(value):
		return false
	endings_unlocked.append(value)
	meta_changed.emit()
	return true


func mark_credits_seen() -> void:
	if credits_seen:
		return
	credits_seen = true
	meta_changed.emit()


func mark_run_completed() -> void:
	if run_completed:
		return
	run_completed = true
	meta_changed.emit()


func clear_run_completed() -> void:
	if not run_completed:
		return
	run_completed = false
	meta_changed.emit()
