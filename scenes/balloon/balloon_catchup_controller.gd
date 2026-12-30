class_name BalloonCatchupController
extends RefCounted
## Mid-load auto-advance under black until the bookmark line, then hand control back.
## Unanswered choice prompts (quit before pick) land in place — never auto-pick.


var _host: BalloonHandler
var _active: bool = false
var _target_line_id: String = ""
var _choice_indices: Array[int] = []
var _choice_cursor: int = 0


func _init(host: BalloonHandler) -> void:
	_host = host


func is_active() -> bool:
	return _active


func begin(
	target_line_id: String,
	choice_indices: Array[int],
	choice_cursor: int,
) -> void:
	_active = true
	_target_line_id = target_line_id
	_choice_indices = choice_indices.duplicate()
	_choice_cursor = choice_cursor


## Called from balloon line apply. Returns true if the line was fast-forwarded (no present).
func handle_line_applied() -> bool:
	if not _active or _host == null:
		return false
	if _is_target_line():
		await _exit_to_player()
		return false
	# Quit/save on an unanswered choice: no index to replay — land here and show the prompt.
	var line: DialogueLine = _host.dialogue_line
	if (
		line != null
		and line.responses.size() > 0
		and _choice_cursor >= _choice_indices.size()
	):
		await _exit_to_player()
		return false
	_fast_forward_line()
	return true


func _is_target_line() -> bool:
	var line: DialogueLine = _host.dialogue_line
	if line == null or _target_line_id.is_empty():
		return false
	return str(line.id) == _target_line_id


func _exit_to_player() -> void:
	_active = false
	_target_line_id = ""
	_choice_indices.clear()
	_host.set_input_blocked(false)
	var director: SceneDirector = _host.get_scene_director()
	if director != null:
		await director.notify_midload_landed()


func _fast_forward_line() -> void:
	_host.stop_dialogue_vo_for_catchup()
	var director: SceneDirector = _host.get_scene_director()
	if director != null and director._midload_helper != null:
		director._midload_helper.clear_stashed_vo()
	var line: DialogueLine = _host.dialogue_line
	_host.balloon_choices.hide_immediate()
	_host.balloon_choices.set_responses(line.responses)
	if line.responses.size() > 0:
		_apply_choice()
	else:
		_host.next(line.next_id)


func _apply_choice() -> void:
	var line: DialogueLine = _host.dialogue_line
	if line == null or line.responses.is_empty():
		push_error("BalloonCatchupController._apply_choice: no responses")
		return
	if _choice_cursor >= _choice_indices.size():
		# Belongs in handle_line_applied; keep as guard so catch-up cannot stall under black.
		push_error(
			"BalloonCatchupController._apply_choice: no saved index at cursor %s"
			% _choice_cursor
		)
		return
	var chosen: int = _choice_indices[_choice_cursor]
	_choice_cursor += 1
	var director: SceneDirector = _host.get_scene_director()
	if director != null:
		director.notify_midload_choices_consumed(_choice_cursor)
	if chosen < 0 or chosen >= line.responses.size():
		push_error(
			"BalloonCatchupController._apply_choice: index %s out of range (%s)"
			% [chosen, line.responses.size()]
		)
		return
	var response: DialogueResponse = line.responses[chosen] as DialogueResponse
	if response == null:
		push_error("BalloonCatchupController._apply_choice: response is null")
		return
	_host.emit_catchup_choice_committed(response)
	_host.next(response.next_id)
