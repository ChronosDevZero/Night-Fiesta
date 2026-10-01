class_name BalloonLogBridge
extends RefCounted
## Queue/flush spoken lines into the log; bind interviewer/choice VO to choice rows.


var _host: BalloonHandler
var _queued_has_text: bool = false
var _queued_voice: StringName = &""
var _queued_volume_db: float = 0.0


func _init(host: BalloonHandler) -> void:
	_host = host


func clear() -> void:
	_queued_has_text = false
	_queued_voice = &""
	_queued_volume_db = 0.0


func queue_from_current_line() -> void:
	clear()
	if _host == null:
		return
	var line: DialogueLine = _host.dialogue_line
	if line == null:
		return
	if line.text.strip_edges().is_empty():
		return
	_queued_has_text = true
	var helper: SoundCueHelper = _host.get_sound_helper_for_log()
	if line.has_tag("voice"):
		_queued_voice = StringName(line.get_tag_value("voice"))
		if helper != null:
			var pending_tagged: Dictionary = helper.take_pending_log_vo()
			_queued_volume_db = float(pending_tagged.get("volume_db", 0.0))
			helper.take_pending_choice_vo()
		return
	if helper == null:
		return
	var pending: Dictionary = helper.take_pending_log_vo()
	var pending_file: StringName = pending.get("file", &"") as StringName
	var pending_db: float = float(pending.get("volume_db", 0.0))
	var choice_pending: Dictionary = helper.take_pending_choice_vo()
	var choice_file: StringName = choice_pending.get("file", &"") as StringName
	var choice_db: float = float(choice_pending.get("volume_db", 0.0))
	var speaker: String = line.character
	# Client reply after a choice: Cia/Medium VO parks on the choice row; client VO on the line.
	if (
		not speaker.is_empty()
		and speaker != "Cia"
		and speaker != "Medium"
	):
		if choice_file != &"":
			_host.emit_choice_voice_bound(choice_file, choice_db)
			_queued_voice = pending_file
			_queued_volume_db = pending_db
			return
		if pending_file == &"":
			return
		if _is_interviewer_vo_file(pending_file):
			_host.emit_choice_voice_bound(pending_file, pending_db)
			return
		_queued_voice = pending_file
		_queued_volume_db = pending_db
		return
	if pending_file == &"":
		return
	_queued_voice = pending_file
	_queued_volume_db = pending_db


func flush() -> void:
	if not _queued_has_text or _host == null:
		return
	var line: DialogueLine = _host.dialogue_line
	if line == null:
		return
	var speaker: String = line.character
	var body: String = line.text
	var voice: StringName = _queued_voice
	var volume_db: float = _queued_volume_db
	clear()
	_host.emit_line_typed(speaker, body, voice, volume_db)


func _is_interviewer_vo_file(file_name: StringName) -> bool:
	var name_str: String = String(file_name)
	if name_str.contains("_Cia_") or name_str.begins_with("Cia_"):
		return true
	if name_str.begins_with("Opening Line_Cia"):
		return true
	if name_str.begins_with("Medium(") or name_str.begins_with("Medium"):
		return true
	return false
