class_name LogSaveData
extends SaveData
## Packs / unpacks [LogHistory] entry list (lines include voice for replay).


const SAVE_ID: String = "log"
const VERSION: int = 1


func set_data() -> void:
	var history: LogHistory = owner as LogHistory
	if history == null:
		push_error("LogSaveData.set_data: owner is not LogHistory")
		return
	data = {
		"entries": history.export_entries(),
	}


func copy_data() -> void:
	var history: LogHistory = owner as LogHistory
	if history == null:
		push_error("LogSaveData.copy_data: owner is not LogHistory")
		return
	if data.is_empty():
		history.clear()
		return
	var raw_entries: Variant = data.get("entries", [])
	if raw_entries is not Array:
		push_error("LogSaveData.copy_data: entries is not an Array")
		history.clear()
		return
	history.import_entries(raw_entries as Array)
