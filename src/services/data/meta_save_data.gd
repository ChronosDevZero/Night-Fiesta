class_name MetaSaveData
extends SaveData
## Packs / unpacks [MetaProgress] (endings, credits_seen, run_completed).


const SAVE_ID: String = "meta"
const VERSION: int = 1


func set_data() -> void:
	var meta: MetaProgress = owner as MetaProgress
	if meta == null:
		push_error("MetaSaveData.set_data: owner is not MetaProgress")
		return
	var unlocked: Array = []
	for ending_value: int in meta.endings_unlocked:
		unlocked.append(ending_value)
	data = {
		"endings_unlocked": unlocked,
		"credits_seen": meta.credits_seen,
		"run_completed": meta.run_completed,
	}


func copy_data() -> void:
	var meta: MetaProgress = owner as MetaProgress
	if meta == null:
		push_error("MetaSaveData.copy_data: owner is not MetaProgress")
		return
	if data.is_empty():
		return
	meta.endings_unlocked.clear()
	var raw_unlocked: Variant = data.get("endings_unlocked", [])
	if raw_unlocked is Array:
		for item: Variant in raw_unlocked as Array:
			meta.endings_unlocked.append(int(item))
	meta.credits_seen = bool(data.get("credits_seen", false))
	meta.run_completed = bool(data.get("run_completed", false))
