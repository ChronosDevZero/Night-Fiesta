class_name BookmarkSaveData
extends SaveData
## Packs / unpacks [DialogueBookmark].


const SAVE_ID: String = "bookmark"
const VERSION: int = 1


func set_data() -> void:
	var bookmark: DialogueBookmark = owner as DialogueBookmark
	if bookmark == null:
		push_error("BookmarkSaveData.set_data: owner is not DialogueBookmark")
		return
	var indices: Array = []
	for choice_index: int in bookmark.choice_indices:
		indices.append(choice_index)
	data = {
		"has_progress": bookmark.has_progress,
		"scene_id": bookmark.scene_id,
		"dialogue_file": bookmark.dialogue_file,
		"cue": bookmark.cue,
		"line_id": bookmark.line_id,
		"choice_indices": indices,
	}


func copy_data() -> void:
	var bookmark: DialogueBookmark = owner as DialogueBookmark
	if bookmark == null:
		push_error("BookmarkSaveData.copy_data: owner is not DialogueBookmark")
		return
	if data.is_empty():
		bookmark.clear()
		return
	bookmark.has_progress = bool(data.get("has_progress", false))
	bookmark.scene_id = int(data.get("scene_id", int(Enums.SceneId.NONE)))
	bookmark.dialogue_file = str(data.get("dialogue_file", ""))
	bookmark.cue = str(data.get("cue", ""))
	bookmark.line_id = str(data.get("line_id", ""))
	bookmark.choice_indices.clear()
	var raw_indices: Variant = data.get("choice_indices", [])
	if raw_indices is Array:
		for item: Variant in raw_indices as Array:
			bookmark.choice_indices.append(int(item))
	if not bookmark.has_progress:
		bookmark.clear()
