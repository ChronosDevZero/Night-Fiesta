class_name SettingsUiSection
extends RefCounted
## UI tab: scale rows, scrub, restore, live scale preview.


const BODY_NONE: int = -1
const ROW_COUNT: int = 3
const SCALE_STEP: float = 0.05

const _ROW_NAMES: Array[String] = ["Dialogue box", "Log", "Choices"]

var body_index: int = BODY_NONE

var _animator: MenuOptionAnimator
var _get_draft: Callable
var _request_highlights: Callable
var _set_panel_preview_mode: Callable
var _should_keep_panel_soft: Callable

var _ui_rows: VBoxContainer
var _opt_restore: Label
var _preview: SettingsUiPreview

var _name_labels: Array[Label] = []
var _bars: Array[ProgressBar] = []
var _percent_labels: Array[Label] = []
var _scrub := SettingsBarScrubber.new()


func setup(
	animator: MenuOptionAnimator,
	get_draft: Callable,
	request_highlights: Callable,
	set_panel_preview_mode: Callable,
	should_keep_panel_soft: Callable,
	ui_rows: VBoxContainer,
	opt_restore: Label,
	preview_parent: Control,
) -> void:
	_animator = animator
	_get_draft = get_draft
	_request_highlights = request_highlights
	_set_panel_preview_mode = set_panel_preview_mode
	_should_keep_panel_soft = should_keep_panel_soft
	_ui_rows = ui_rows
	_opt_restore = opt_restore
	_preview = SettingsUiPreview.new()
	_preview.mount(preview_parent)


func reset_body() -> void:
	body_index = BODY_NONE


func clear_scrub() -> void:
	_scrub.clear()


func restore_index() -> int:
	return ROW_COUNT


func is_on_restore() -> bool:
	return body_index == restore_index()


func is_on_scale_row() -> bool:
	return body_index != BODY_NONE and body_index < ROW_COUNT


func build_rows() -> void:
	for child: Node in _ui_rows.get_children():
		child.queue_free()
	_name_labels.clear()
	_bars.clear()
	_percent_labels.clear()
	for i: int in _ROW_NAMES.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		var name_label := Label.new()
		name_label.text = _ROW_NAMES[i]
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.custom_minimum_size = Vector2(140, 0)
		name_label.add_theme_color_override("font_color", UiPalette.GOLD_REST)
		name_label.add_theme_font_size_override("font_size", 22)
		var bar := ProgressBar.new()
		bar.min_value = float(roundi(SettingsDefaults.UI_SCALE_MIN * 100.0))
		bar.max_value = float(roundi(SettingsDefaults.UI_SCALE_MAX * 100.0))
		bar.step = 1.0
		bar.value = float(roundi(SettingsDefaults.DEFAULT_UI_SCALE * 100.0))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(240, 22)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.focus_mode = Control.FOCUS_NONE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SettingsSoundSection.style_progress_bar(bar)
		var percent_label := Label.new()
		percent_label.text = "100%"
		percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		percent_label.custom_minimum_size = Vector2(64, 0)
		percent_label.add_theme_color_override("font_color", UiPalette.CREAM)
		percent_label.add_theme_font_size_override("font_size", 22)
		row.add_child(name_label)
		row.add_child(bar)
		row.add_child(percent_label)
		_ui_rows.add_child(row)
		_name_labels.append(name_label)
		_bars.append(bar)
		_percent_labels.append(percent_label)


func refresh_labels() -> void:
	var draft: SettingsValues = _draft_or_null()
	for i: int in ROW_COUNT:
		var ui_scale: float = (
			_get_scale(draft, i) if draft != null else SettingsDefaults.DEFAULT_UI_SCALE
		)
		var percent: int = roundi(ui_scale * 100.0)
		_bars[i].value = float(percent)
		_percent_labels[i].text = "%d%%" % percent


func restore_defaults(settings_service: SettingsService) -> void:
	if settings_service == null:
		return
	settings_service.restore_section_defaults(Enums.SettingsSection.UI)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func adjust_horizontal(delta_sign: int) -> void:
	if not is_on_scale_row():
		return
	UiSfxPlayer.play(&"sfx_settings_apply.wav")
	_adjust_scale(body_index, float(delta_sign) * SCALE_STEP)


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
		hide_preview()
		return true
	return false


func apply_highlights(active: bool, section_is_ui: bool) -> void:
	if _animator == null:
		return
	for i: int in _name_labels.size():
		var on_row: bool = active and section_is_ui and body_index == i
		_animator.set_highlighted(_name_labels[i], on_row)
		_animator.set_highlighted(_percent_labels[i], on_row)
	_animator.set_highlighted(
		_opt_restore,
		active and section_is_ui and body_index == restore_index(),
	)


func update_scrub(inputs: Dictionary, active: bool, on_focus_tab: Callable) -> void:
	_scrub.update(
		inputs,
		active,
		_bars,
		func(hit: int) -> void:
			if on_focus_tab.is_valid():
				on_focus_tab.call()
			body_index = hit,
		_apply_scrub_at,
	)


func sync_preview(section_is_ui: bool) -> void:
	if _preview == null:
		return
	if not section_is_ui or not is_on_scale_row():
		_preview.hide_preview()
		_clear_panel_soft_unless_kept()
		return
	var draft: SettingsValues = _draft_or_null()
	var ui_scale: float = (
		_get_scale(draft, body_index) if draft != null else SettingsDefaults.DEFAULT_UI_SCALE
	)
	var kind: int = SettingsUiPreview.Kind.NONE
	match body_index:
		0:
			kind = SettingsUiPreview.Kind.DIALOGUE
		1:
			kind = SettingsUiPreview.Kind.LOG
		2:
			kind = SettingsUiPreview.Kind.CHOICES
	_preview.show_kind(kind, ui_scale)
	_set_panel_mode(true)


func hide_preview() -> void:
	_scrub.clear()
	if _preview != null:
		_preview.hide_preview()
	_clear_panel_soft_unless_kept()


## Close/force path: scrub + preview off; panel modulate left to caller.
func clear_closed() -> void:
	reset_body()
	_scrub.clear()
	if _preview != null:
		_preview.hide_preview()


func _adjust_scale(index: int, delta: float) -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	_set_scale(draft, index, _get_scale(draft, index) + delta)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func _apply_scrub_at(index: int, global_pos: Vector2) -> void:
	if index < 0 or index >= _bars.size():
		return
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	var t: float = SettingsBarScrubber.horizontal_t(_bars[index], global_pos)
	if t < 0.0:
		return
	var min_p: float = float(roundi(SettingsDefaults.UI_SCALE_MIN * 100.0))
	var max_p: float = float(roundi(SettingsDefaults.UI_SCALE_MAX * 100.0))
	var percent: int = int(round(lerpf(min_p, max_p, t)))
	_set_scale(draft, index, float(percent) / 100.0)
	refresh_labels()
	sync_preview(true)
	_emit_highlights()


func _get_scale(draft: SettingsValues, index: int) -> float:
	match index:
		0:
			return draft.dialogue_scale
		1:
			return draft.log_scale
		2:
			return draft.choices_scale
		_:
			return SettingsDefaults.DEFAULT_UI_SCALE


func _set_scale(draft: SettingsValues, index: int, ui_scale: float) -> void:
	var clamped: float = clampf(ui_scale, SettingsDefaults.UI_SCALE_MIN, SettingsDefaults.UI_SCALE_MAX)
	match index:
		0:
			draft.dialogue_scale = clamped
		1:
			draft.log_scale = clamped
		2:
			draft.choices_scale = clamped
		_:
			push_error("SettingsUiSection._set_scale: invalid index %d" % index)


func _clear_panel_soft_unless_kept() -> void:
	if _should_keep_panel_soft.is_valid() and bool(_should_keep_panel_soft.call()):
		return
	_set_panel_mode(false)


func _set_panel_mode(active: bool) -> void:
	if _set_panel_preview_mode.is_valid():
		_set_panel_preview_mode.call(active)


func _draft_or_null() -> SettingsValues:
	if not _get_draft.is_valid():
		return null
	return _get_draft.call() as SettingsValues


func _emit_highlights() -> void:
	if _request_highlights.is_valid():
		_request_highlights.call()
