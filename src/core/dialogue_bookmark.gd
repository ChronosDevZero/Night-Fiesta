class_name DialogueBookmark
extends RefCounted
## Mid-run resume locator: scene + dialogue file/cue + line id + choice path.
## Cleared when a run completes or New Game starts (meta stays).


var scene_id: int = int(Enums.SceneId.NONE)
var dialogue_file: String = ""
var cue: String = ""
var line_id: String = ""
var choice_indices: Array[int] = []
## False → no mid-run resume (Continue soft-starts first night scene).
var has_progress: bool = false
## When true, begin_*/set_*/append no-op (mid-load must not rewrite the loaded bookmark).
var suppress_writes: bool = false


func clear() -> void:
	scene_id = int(Enums.SceneId.NONE)
	dialogue_file = ""
	cue = ""
	line_id = ""
	choice_indices.clear()
	has_progress = false


func begin_scene(next_scene_id: Enums.SceneId) -> void:
	if suppress_writes:
		return
	scene_id = int(next_scene_id)
	dialogue_file = ""
	cue = ""
	line_id = ""
	choice_indices.clear()
	has_progress = next_scene_id != Enums.SceneId.NONE


func begin_dialogue(file_name: String, start_cue: String) -> void:
	if suppress_writes:
		return
	dialogue_file = file_name
	cue = start_cue
	line_id = ""
	if not file_name.is_empty():
		has_progress = true


func set_line_id(next_line_id: String) -> void:
	if suppress_writes:
		return
	line_id = next_line_id
	if not next_line_id.is_empty():
		has_progress = true


func append_choice_index(chosen_index: int) -> void:
	if suppress_writes:
		return
	if chosen_index < 0:
		push_error("DialogueBookmark.append_choice_index: index < 0")
		return
	choice_indices.append(chosen_index)
	has_progress = true


func get_scene_id() -> Enums.SceneId:
	return scene_id as Enums.SceneId
