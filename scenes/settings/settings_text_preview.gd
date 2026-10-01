class_name SettingsTextPreview
extends RefCounted
## In-panel sample box for Text settings (fonts + looping typewriter).


enum Kind { NONE, DIALOGUE_FONT, LOG_FONT, CHOICES_FONT, TEXT_SPEED }

## First spoken / choice-flavored beats from intro (+ pepper opening for choice row).
const _SAMPLE_DIALOGUE: String = "Medical supplies. I'll make it worth your while."
const _SAMPLE_LOG: String = "Cia: Medical supplies. I'll make it worth your while."
const _SAMPLE_CHOICES: String = "Age, please."
const _SAMPLE: String = _SAMPLE_DIALOGUE
const _SPEED_LOOP_PAUSE_SEC: float = 0.85
const _ROTATE_SEC: float = 2.6

var _box: Control
var _caption: Label
var _sample_label: Label
var _kind: int = Kind.NONE
var _type_timer: float = 0.0
var _type_index: int = 0
var _loop_pause: float = 0.0
var _seconds_per_step: float = 1.0 / 30.0
var _typing: bool = false
var _auto_rotate: bool = false
var _rotate_timer: float = 0.0
var _rotate_index: int = 0
var _draft_fonts: Array[int] = [
	SettingsDefaults.DEFAULT_DIALOGUE_FONT,
	SettingsDefaults.DEFAULT_LOG_FONT,
	SettingsDefaults.DEFAULT_CHOICES_FONT,
]
var _draft_speed: Enums.TextSpeed = Enums.TextSpeed.NORMAL


func mount(box: Control, caption: Label, sample_label: Label) -> void:
	_box = box
	_caption = caption
	_sample_label = sample_label
	if _box != null:
		_box.visible = false
	_stop_typing()


func is_active() -> bool:
	return _box != null and _box.visible


func is_typing() -> bool:
	return _typing and _kind == Kind.TEXT_SPEED


func set_draft_snapshot(dialogue_font: int, log_font: int, choices_font: int, speed: Enums.TextSpeed) -> void:
	_draft_fonts = [dialogue_font, log_font, choices_font]
	_draft_speed = speed


func show_font(kind: int, font_size: int) -> void:
	if _box == null or _sample_label == null:
		return
	if kind == Kind.NONE or kind == Kind.TEXT_SPEED:
		hide_preview()
		return
	_auto_rotate = false
	_stop_typing()
	_kind = kind
	_sample_label.visible_characters = -1
	_sample_label.text = _sample_for_kind(kind)
	_sample_label.add_theme_font_size_override("font_size", font_size)
	_sample_label.add_theme_color_override("font_color", _color_for_kind(kind))
	if _caption != null:
		_caption.text = _caption_for_kind(kind)
	_box.visible = true


func show_text_speed(speed: Enums.TextSpeed) -> void:
	if _box == null or _sample_label == null:
		return
	_auto_rotate = false
	_kind = Kind.TEXT_SPEED
	_draft_speed = speed
	_seconds_per_step = SettingsValues.text_speed_to_seconds_per_step(speed)
	_sample_label.text = _SAMPLE
	_sample_label.add_theme_font_size_override("font_size", _draft_fonts[0])
	_sample_label.add_theme_color_override("font_color", UiPalette.CREAM)
	if _caption != null:
		_caption.text = "Text speed — %s" % SettingsValues.text_speed_display_name(speed)
	_box.visible = true
	_restart_typing()


func start_auto_rotate() -> void:
	if _box == null:
		return
	_auto_rotate = true
	_rotate_timer = 0.0
	_show_rotate_slot(_rotate_index)
	_box.visible = true


func set_font_size(font_size: int) -> void:
	if _kind == Kind.NONE or _kind == Kind.TEXT_SPEED:
		return
	_sample_label.add_theme_font_size_override("font_size", font_size)


func set_text_speed(speed: Enums.TextSpeed) -> void:
	_draft_speed = speed
	if _kind != Kind.TEXT_SPEED:
		return
	_seconds_per_step = SettingsValues.text_speed_to_seconds_per_step(speed)
	if _caption != null:
		_caption.text = "Text speed — %s" % SettingsValues.text_speed_display_name(speed)
	_restart_typing()


func replay_current() -> void:
	if not is_active():
		return
	if _auto_rotate:
		_rotate_timer = 0.0
		_show_rotate_slot(_rotate_index)
		return
	if _kind == Kind.TEXT_SPEED:
		_restart_typing()
		return
	if _kind == Kind.NONE:
		return
	_sample_label.visible_characters = -1
	_sample_label.text = _sample_for_kind(_kind)


func hide_preview() -> void:
	_auto_rotate = false
	_stop_typing()
	_kind = Kind.NONE
	if _box != null:
		_box.visible = false


func process_preview(delta: float) -> void:
	if _auto_rotate:
		_rotate_timer += delta
		if _rotate_timer >= _ROTATE_SEC:
			_rotate_timer = 0.0
			_rotate_index = (_rotate_index + 1) % 4
			_show_rotate_slot(_rotate_index)
	if not _typing or _kind != Kind.TEXT_SPEED:
		return
	if _seconds_per_step <= 0.0:
		_sample_label.visible_characters = -1
		_loop_pause += delta
		if _loop_pause >= _SPEED_LOOP_PAUSE_SEC:
			_restart_typing()
		return
	if _type_index >= _SAMPLE.length():
		_loop_pause += delta
		if _loop_pause >= _SPEED_LOOP_PAUSE_SEC:
			_restart_typing()
		return
	_type_timer += delta
	while _type_timer >= _seconds_per_step and _type_index < _SAMPLE.length():
		_type_timer -= _seconds_per_step
		_type_index += 1
		_sample_label.visible_characters = _type_index


func _show_rotate_slot(slot: int) -> void:
	match slot:
		0:
			show_font(Kind.DIALOGUE_FONT, _draft_fonts[0])
			_auto_rotate = true
		1:
			show_font(Kind.LOG_FONT, _draft_fonts[1])
			_auto_rotate = true
		2:
			show_font(Kind.CHOICES_FONT, _draft_fonts[2])
			_auto_rotate = true
		_:
			show_text_speed(_draft_speed)
			_auto_rotate = true


func _restart_typing() -> void:
	_typing = true
	_type_timer = 0.0
	_type_index = 0
	_loop_pause = 0.0
	_sample_label.visible_characters = 0


func _stop_typing() -> void:
	_typing = false
	_type_timer = 0.0
	_type_index = 0
	_loop_pause = 0.0
	if _sample_label != null:
		_sample_label.visible_characters = -1


func _sample_for_kind(kind: int) -> String:
	match kind:
		Kind.DIALOGUE_FONT:
			return _SAMPLE_DIALOGUE
		Kind.LOG_FONT:
			return _SAMPLE_LOG
		Kind.CHOICES_FONT:
			return _SAMPLE_CHOICES
		_:
			return _SAMPLE


func _caption_for_kind(kind: int) -> String:
	match kind:
		Kind.DIALOGUE_FONT:
			return "Preview — Dialogue"
		Kind.LOG_FONT:
			return "Preview — Log"
		Kind.CHOICES_FONT:
			return "Preview — Choices"
		Kind.TEXT_SPEED:
			return "Preview — Text speed"
		_:
			return "Preview"


func _color_for_kind(kind: int) -> Color:
	match kind:
		Kind.CHOICES_FONT:
			return UiPalette.GOLD
		_:
			return UiPalette.CREAM
