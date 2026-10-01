class_name LogHistory
extends RefCounted
## Serializable log entries. Owned by Orchestrator; [LogHandler] mirrors UI from this.


const KIND_LINE: String = "line"
const KIND_CHOICE: String = "choice"
const MAX_ENTRIES: int = 100

## When true, appends are ignored (mid-load catch-up).
var suppress_append: bool = false
var entries: Array[Dictionary] = []


func clear() -> void:
	entries.clear()


func append_line(
	speaker: String,
	body: String,
	voice: StringName = &"",
	volume_db: float = 0.0,
) -> void:
	if suppress_append:
		return
	# Same spoken beat can be flushed twice across save/quit → continue.
	if _is_duplicate_line(speaker, body, voice):
		return
	entries.append({
		"kind": KIND_LINE,
		"speaker": speaker,
		"body": body,
		"voice": String(voice),
		"volume_db": volume_db,
	})
	_trim()


func append_choice_set(options: PackedStringArray, chosen_index: int) -> void:
	if options.is_empty():
		push_error("LogHistory.append_choice_set: options empty")
		return
	if chosen_index < 0 or chosen_index >= options.size():
		push_error("LogHistory.append_choice_set: chosen_index out of range")
		return
	if suppress_append:
		return
	if _is_duplicate_choice(options, chosen_index):
		return
	var option_list: Array = []
	for option: String in options:
		option_list.append(option)
	entries.append({
		"kind": KIND_CHOICE,
		"options": option_list,
		"chosen_index": chosen_index,
		"voice": "",
		"volume_db": 0.0,
	})
	_trim()


func _is_duplicate_line(speaker: String, body: String, voice: StringName) -> bool:
	if entries.is_empty():
		return false
	var last: Dictionary = entries[entries.size() - 1]
	if str(last.get("kind", "")) != KIND_LINE:
		return false
	return (
		str(last.get("speaker", "")) == speaker
		and str(last.get("body", "")) == body
		and str(last.get("voice", "")) == String(voice)
	)


func _is_duplicate_choice(options: PackedStringArray, chosen_index: int) -> bool:
	if entries.is_empty():
		return false
	var last: Dictionary = entries[entries.size() - 1]
	if str(last.get("kind", "")) != KIND_CHOICE:
		return false
	if int(last.get("chosen_index", -1)) != chosen_index:
		return false
	var last_options: Variant = last.get("options", [])
	if last_options is not Array:
		return false
	var prev: Array = last_options as Array
	if prev.size() != options.size():
		return false
	for i: int in options.size():
		if str(prev[i]) != options[i]:
			return false
	return true

func set_last_choice_voice(voice: StringName, volume_db: float = 0.0) -> void:
	if voice == &"":
		return
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[i]
		if str(entry.get("kind", "")) != KIND_CHOICE:
			continue
		entry["voice"] = String(voice)
		entry["volume_db"] = volume_db
		entries[i] = entry
		return


func export_entries() -> Array:
	var out: Array = []
	for entry: Dictionary in entries:
		out.append(entry.duplicate(true))
	return out


func import_entries(raw: Array) -> void:
	entries.clear()
	var was_suppressed: bool = suppress_append
	suppress_append = false
	for item: Variant in raw:
		if item is not Dictionary:
			push_error("LogHistory.import_entries: entry is not a Dictionary")
			continue
		var entry: Dictionary = item as Dictionary
		var kind: String = str(entry.get("kind", ""))
		if kind == KIND_LINE:
			append_line(
				str(entry.get("speaker", "")),
				str(entry.get("body", "")),
				StringName(str(entry.get("voice", ""))),
				float(entry.get("volume_db", 0.0)),
			)
		elif kind == KIND_CHOICE:
			var options := PackedStringArray()
			var raw_options: Variant = entry.get("options", [])
			if raw_options is Array:
				for option: Variant in raw_options as Array:
					options.append(str(option))
			append_choice_set(options, int(entry.get("chosen_index", -1)))
			var choice_voice: String = str(entry.get("voice", ""))
			if not choice_voice.is_empty():
				set_last_choice_voice(
					StringName(choice_voice),
					float(entry.get("volume_db", 0.0)),
				)
		else:
			push_error("LogHistory.import_entries: unknown kind %s" % kind)
	suppress_append = was_suppressed


func _trim() -> void:
	while entries.size() > MAX_ENTRIES:
		entries.remove_at(0)
