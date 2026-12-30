class_name SettingsTextSection
extends RefCounted
## Text tab: font rows, speed, scrub, restore, in-panel sample preview.


const BODY_NONE: int = -1
const FONT_ROW_COUNT: int = 3
const SPEED_INDEX: int = 3
const ROW_COUNT: int = 4
const FONT_STEP: int = 1

const _FONT_NAMES: Array[String] = ["Dialogue font", "Log font", "Choices font"]

var body_index: int = BODY_NONE

var _animator: MenuOptionAnimator
var _get_draft: Callable
var _request_highlights: Callable
var _set_panel_preview_mode: Callable
var _should_keep_panel_soft: Callable

var _text_rows: VBoxContainer
var _opt_restore: Label
var _preview: SettingsTextPreview

var _name_labels: Array[Label] = []
var _font_bars: Array[ProgressBar] = []
var _value_labels: Array[Label] = []
var _scrub := SettingsBarScrubber.new()


func setup(
	animator: MenuOptionAnimator,
	get_draft: Callable,
	request_highlights: Callable,
	set_panel_preview_mode: Callable,
	should_keep_panel_soft: Callable,
	text_rows: VBoxContainer,
	opt_restore: Label,
	preview_box: Control,
	preview_caption: Label,
	preview_sample: Label,
	preview_replay: Button,
) -> void:
	_animator = animator
	_get_draft = get_draft
	_request_highlights = request_highlights
	_set_panel_preview_mode = set_panel_preview_mode
	_should_keep_panel_soft = should_keep_panel_soft
	_text_rows = text_rows
	_opt_restore = opt_restore
	_preview = SettingsTextPreview.new()
	_preview.mount(preview_box, preview_caption, preview_sample)
	if preview_replay != null and not preview_replay.pressed.is_connected(_on_preview_replay_pressed):
		preview_replay.pressed.connect(_on_preview_replay_pressed)


func reset_body() -> void:
	body_index = BODY_NONE


func clear_scrub() -> void:
	_scrub.clear()


func restore_index() -> int:
	return ROW_COUNT


func is_on_restore() -> bool:
	return body_index == restore_index()


func is_on_font_row() -> bool:
	return body_index != BODY_NONE and body_index < FONT_ROW_COUNT


func is_on_speed() -> bool:
	return body_index == SPEED_INDEX


## Fonts + speed (not restore) — used so UI hide can keep panel soft.
func is_body_previewing() -> bool:
	return body_index >= 0 and body_index < ROW_COUNT


func process_preview(delta: float) -> void:
	if _preview != null and _preview.is_active():
		_preview.process_preview(delta)


func build_rows() -> void:
	for child: Node in _text_rows.get_children():
		child.queue_free()
	_name_labels.clear()
	_font_bars.clear()
	_value_labels.clear()
	var font_mins: Array[int] = [
		SettingsDefaults.FONT_DIALOGUE_MIN,
		SettingsDefaults.FONT_LOG_MIN,
		SettingsDefaults.FONT_CHOICES_MIN,
	]
	var font_maxs: Array[int] = [
		SettingsDefaults.FONT_DIALOGUE_MAX,
		SettingsDefaults.FONT_LOG_MAX,
		SettingsDefaults.FONT_CHOICES_MAX,
	]
	for i: int in _FONT_NAMES.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		var name_label := Label.new()
		name_label.text = _FONT_NAMES[i]
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.custom_minimum_size = Vector2(160, 0)
		name_label.add_theme_color_override("font_color", UiPalette.GOLD_REST)
		name_label.add_theme_font_size_override("font_size", 22)
		var bar := ProgressBar.new()
		bar.min_value = float(font_mins[i])
		bar.max_value = float(font_maxs[i])
		bar.step = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(220, 22)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.focus_mode = Control.FOCUS_NONE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SettingsSoundSection.style_progress_bar(bar)
		var value_label := Label.new()
		value_label.text = "24"
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		value_label.custom_minimum_size = Vector2(72, 0)
		value_label.add_theme_color_override("font_color", UiPalette.CREAM)
		value_label.add_theme_font_size_override("font_size", 22)
		row.add_child(name_label)
		row.add_child(bar)
		row.add_child(value_label)
		_text_rows.add_child(row)
		_name_labels.append(name_label)
		_font_bars.append(bar)
		_value_labels.append(value_label)
	var speed_row := HBoxContainer.new()
	speed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_row.add_theme_constant_override("separation", 16)
	var speed_name := Label.new()
	speed_name.text = "Text speed"
	speed_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_name.custom_minimum_size = Vector2(160, 0)
	speed_name.add_theme_color_override("font_color", UiPalette.GOLD_REST)
	speed_name.add_theme_font_size_override("font_size", 22)
	var speed_value := Label.new()
	speed_value.text = "Normal"
	speed_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	speed_value.custom_minimum_size = Vector2(160, 0)
	speed_value.add_theme_color_override("font_color", UiPalette.CREAM)
	speed_value.add_theme_font_size_override("font_size", 22)
	speed_row.add_child(speed_name)
	speed_row.add_child(speed_value)
	_text_rows.add_child(speed_row)
	_name_labels.append(speed_name)
	_value_labels.append(speed_value)


func refresh_labels() -> void:
	var draft: SettingsValues = _draft_or_null()
	for i: int in FONT_ROW_COUNT:
		var font_size: int = _get_font(draft, i) if draft != null else _default_font(i)
		_font_bars[i].value = float(font_size)
		_value_labels[i].text = str(font_size)
	var speed: Enums.TextSpeed = draft.text_speed if draft != null else Enums.TextSpeed.NORMAL
	_value_labels[SPEED_INDEX].text = SettingsValues.text_speed_display_name(speed)


func restore_defaults(settings_service: SettingsService) -> void:
	if settings_service == null:
		return
	settings_service.restore_section_defaults(Enums.SettingsSection.TEXT)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func activate_body() -> void:
	if body_index == BODY_NONE:
		return
	if is_on_restore():
		return # caller restores via restore_defaults
	if is_on_speed():
		nudge_speed(1)


func adjust_horizontal(delta_sign: int) -> void:
	if is_on_font_row():
		UiSfxPlayer.play(&"sfx_settings_apply.wav")
		_adjust_font(body_index, delta_sign * FONT_STEP)
		return
	if is_on_speed():
		UiSfxPlayer.play(&"sfx_settings_apply.wav")
		nudge_speed(delta_sign)


func nudge_speed(delta: int) -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	draft.text_speed = SettingsValues.text_speed_next(draft.text_speed, delta)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func nav_vertical(
	delta: int,
	focus_is_back: bool,
	to_back: Callable,
	to_tab: Callable,
) -> void:
	var restore_i: int = restore_index()
	if focus_is_back:
		if delta < 0:
			to_tab.call()
			body_index = restore_i
			sync_preview(true)
			_emit_highlights()
		return
	if body_index == BODY_NONE:
		if delta > 0:
			body_index = 0
			sync_preview(true)
			_emit_highlights()
		elif delta < 0:
			to_back.call()
			_emit_highlights()
		return
	var next: int = body_index + delta
	if next < 0:
		body_index = BODY_NONE
		hide_preview()
		_emit_highlights()
		return
	if next > restore_i:
		body_index = BODY_NONE
		hide_preview()
		to_back.call()
		_emit_highlights()
		return
	body_index = next
	sync_preview(true)
	_emit_highlights()


func try_hover_body(global_pos: Vector2) -> bool:
	for i: int in _name_labels.size():
		var row: Control = _name_labels[i].get_parent() as Control
		if row != null and row.get_global_rect().has_point(global_pos):
			body_index = i
			sync_preview(true)
			return true
	if _opt_restore.visible and _opt_restore.get_global_rect().has_point(global_pos):
		body_index = restore_index()
		sync_preview(true)
		return true
	return false


func apply_highlights(active: bool, section_is_text: bool) -> void:
	if _animator == null:
		return
	for i: int in _name_labels.size():
		var on_row: bool = active and section_is_text and body_index == i
		_animator.set_highlighted(_name_labels[i], on_row)
		_animator.set_highlighted(_value_labels[i], on_row)
	_animator.set_highlighted(
		_opt_restore,
		active and section_is_text and body_index == restore_index(),
	)


func update_scrub(inputs: Dictionary, active: bool, on_focus_tab: Callable) -> void:
	_scrub.update(
		inputs,
		active,
		_font_bars,
		func(hit: int) -> void:
			if on_focus_tab.is_valid():
				on_focus_tab.call()
			body_index = hit,
		_apply_scrub_at,
	)


func sync_preview(section_is_text: bool) -> void:
	if _preview == null:
		return
	if not section_is_text:
		_preview.hide_preview()
		return
	var draft: SettingsValues = _draft_or_null()
	var dialogue_font: int = (
		draft.dialogue_font_size if draft != null else SettingsDefaults.DEFAULT_DIALOGUE_FONT
	)
	var log_font: int = draft.log_font_size if draft != null else SettingsDefaults.DEFAULT_LOG_FONT
	var choices_font: int = (
		draft.choices_font_size if draft != null else SettingsDefaults.DEFAULT_CHOICES_FONT
	)
	var speed: Enums.TextSpeed = draft.text_speed if draft != null else Enums.TextSpeed.NORMAL
	_preview.set_draft_snapshot(dialogue_font, log_font, choices_font, speed)
	# Tabs chrome, or Restore row: keep bubble visible and rotate samples.
	if body_index < 0 or body_index >= FONT_ROW_COUNT:
		if body_index == SPEED_INDEX:
			_preview.show_text_speed(speed)
			return
		_preview.start_auto_rotate()
		return
	var kind: int = SettingsTextPreview.Kind.DIALOGUE_FONT
	match body_index:
		0:
			kind = SettingsTextPreview.Kind.DIALOGUE_FONT
		1:
			kind = SettingsTextPreview.Kind.LOG_FONT
		2:
			kind = SettingsTextPreview.Kind.CHOICES_FONT
	var font_size: int = _get_font(draft, body_index) if draft != null else _default_font(body_index)
	_preview.show_font(kind, font_size)


func hide_preview() -> void:
	_scrub.clear()
	if _preview != null:
		_preview.hide_preview()
	_clear_panel_soft_unless_kept()


func clear_closed() -> void:
	reset_body()
	_scrub.clear()
	if _preview != null:
		_preview.hide_preview()


func _adjust_font(index: int, delta: int) -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	_set_font(draft, index, _get_font(draft, index) + delta)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func _apply_scrub_at(index: int, global_pos: Vector2) -> void:
	if index < 0 or index >= _font_bars.size():
		return
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	var bar: ProgressBar = _font_bars[index]
	var t: float = SettingsBarScrubber.horizontal_t(bar, global_pos)
	if t < 0.0:
		return
	var font_size: int = int(round(lerpf(bar.min_value, bar.max_value, t)))
	_set_font(draft, index, font_size)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func _default_font(index: int) -> int:
	match index:
		0:
			return SettingsDefaults.DEFAULT_DIALOGUE_FONT
		1:
			return SettingsDefaults.DEFAULT_LOG_FONT
		2:
			return SettingsDefaults.DEFAULT_CHOICES_FONT
		_:
			return SettingsDefaults.DEFAULT_DIALOGUE_FONT


func _get_font(draft: SettingsValues, index: int) -> int:
	match index:
		0:
			return draft.dialogue_font_size
		1:
			return draft.log_font_size
		2:
			return draft.choices_font_size
		_:
			return SettingsDefaults.DEFAULT_DIALOGUE_FONT


func _set_font(draft: SettingsValues, index: int, font_size: int) -> void:
	match index:
		0:
			draft.dialogue_font_size = clampi(
				font_size,
				SettingsDefaults.FONT_DIALOGUE_MIN,
				SettingsDefaults.FONT_DIALOGUE_MAX,
			)
		1:
			draft.log_font_size = clampi(
				font_size,
				SettingsDefaults.FONT_LOG_MIN,
				SettingsDefaults.FONT_LOG_MAX,
			)
		2:
			draft.choices_font_size = clampi(
				font_size,
				SettingsDefaults.FONT_CHOICES_MIN,
				SettingsDefaults.FONT_CHOICES_MAX,
			)
		_:
			push_error("SettingsTextSection._set_font: invalid index %d" % index)


func _on_preview_replay_pressed() -> void:
	if _preview == null or not _preview.is_active():
		return
	_preview.replay_current()


func _clear_panel_soft_unless_kept() -> void:
	if _should_keep_panel_soft.is_valid() and bool(_should_keep_panel_soft.call()):
		return
	if _set_panel_preview_mode.is_valid():
		_set_panel_preview_mode.call(false)


func _draft_or_null() -> SettingsValues:
	if not _get_draft.is_valid():
		return null
	return _get_draft.call() as SettingsValues


func _emit_highlights() -> void:
	if _request_highlights.is_valid():
		_request_highlights.call()
