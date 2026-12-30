class_name LogHistoryView
extends RefCounted
## Entry list UI for the dialogue log: spawn bubbles/choice sets, rebuild, scroll.


const MAX_ENTRIES: int = 100
const _BUBBLE_SCENE: PackedScene = preload("res://scenes/log/log_bubble.tscn")
const _CHOICE_SET_SCENE: PackedScene = preload("res://scenes/log/log_choice_set.tscn")

var _host: LogHandler
var _entries: VBoxContainer
var _scroll: ScrollContainer
var _entry_count: int = 0
var _settings_service: SettingsService


func setup(host: LogHandler, entries: VBoxContainer, scroll: ScrollContainer) -> void:
	_host = host
	_entries = entries
	_scroll = scroll


func set_settings_service(service: SettingsService) -> void:
	_settings_service = service


func get_entry_count() -> int:
	return _entry_count


func rebuild_from_history(history: LogHistory) -> void:
	clear_entry_nodes()
	if history == null:
		return
	for entry: Dictionary in history.entries:
		var kind: String = str(entry.get("kind", ""))
		if kind == LogHistory.KIND_LINE:
			spawn_line(
				str(entry.get("speaker", "")),
				str(entry.get("body", "")),
				StringName(str(entry.get("voice", ""))),
				float(entry.get("volume_db", 0.0)),
			)
		elif kind == LogHistory.KIND_CHOICE:
			var options := PackedStringArray()
			var raw_options: Variant = entry.get("options", [])
			if raw_options is Array:
				for option: Variant in raw_options as Array:
					options.append(str(option))
			spawn_choice(
				options,
				int(entry.get("chosen_index", -1)),
				StringName(str(entry.get("voice", ""))),
				float(entry.get("volume_db", 0.0)),
			)


func spawn_line(
	speaker: String,
	body: String,
	voice: StringName = &"",
	volume_db: float = 0.0,
) -> void:
	var bubble: LogBubble = _BUBBLE_SCENE.instantiate() as LogBubble
	if bubble == null:
		push_error("LogHistoryView.spawn_line: LogBubble instantiate failed")
		return
	_add_entry(bubble)
	bubble.setup(speaker, body, voice, _host, volume_db)
	_request_apply_font(bubble)
	scroll_to_bottom_if_open()


func spawn_choice(
	options: PackedStringArray,
	chosen_index: int,
	voice: StringName = &"",
	volume_db: float = 0.0,
) -> void:
	if options.is_empty():
		return
	if chosen_index < 0 or chosen_index >= options.size():
		return
	var choice_set: LogChoiceSet = _CHOICE_SET_SCENE.instantiate() as LogChoiceSet
	if choice_set == null:
		push_error("LogHistoryView.spawn_choice: LogChoiceSet instantiate failed")
		return
	_add_entry(choice_set)
	choice_set.setup(options, chosen_index, voice, _host, volume_db)
	_request_apply_font(choice_set)
	scroll_to_bottom_if_open()


func bind_voice_to_last_choice(voice: StringName, volume_db: float = 0.0) -> void:
	if _entries == null or voice == &"":
		return
	for i: int in range(_entries.get_child_count() - 1, -1, -1):
		var choice_set: LogChoiceSet = _entries.get_child(i) as LogChoiceSet
		if choice_set == null:
			continue
		choice_set.set_voice(voice, _host, volume_db)
		return


func clear_entry_nodes() -> void:
	if _entries == null:
		_entry_count = 0
		return
	for child: Node in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()
	_entry_count = 0


func apply_fonts_to_all(values: SettingsValues) -> void:
	if _entries == null or values == null:
		return
	for child: Node in _entries.get_children():
		apply_font_to_entry(child, values)


func apply_font_to_entry(entry: Node, values: SettingsValues = null) -> void:
	var committed: SettingsValues = values
	if committed == null:
		if _settings_service == null:
			return
		committed = _settings_service.get_committed()
	if entry is LogBubble:
		SettingsUiApplier.apply_log_bubble(entry as LogBubble, committed)
	elif entry is LogChoiceSet:
		SettingsUiApplier.apply_log_choice_set(entry as LogChoiceSet, committed)


func scroll_to_bottom_if_open() -> void:
	if _host != null and _host.is_open():
		scroll_to_bottom()


func scroll_to_bottom() -> void:
	if _host == null or _scroll == null:
		return
	await _host.get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _add_entry(entry: Control) -> void:
	_entries.add_child(entry)
	_entry_count += 1
	while _entry_count > MAX_ENTRIES:
		var oldest: Node = _entries.get_child(0)
		_entries.remove_child(oldest)
		oldest.queue_free()
		_entry_count -= 1


func _request_apply_font(entry: Node) -> void:
	if _host == null:
		return
	_host.call_deferred("apply_font_to_log_entry", entry)
