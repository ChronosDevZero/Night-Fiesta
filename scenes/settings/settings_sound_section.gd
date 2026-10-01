class_name SettingsSoundSection
extends RefCounted
## Sound tab: volume rows, mute toggles, scrub, restore, live bus preview.


const BODY_NONE: int = -1
const ROW_COUNT: int = 4
const VOLUME_STEP: int = 5
const _ICON_SIZE: float = 28.0

const _ROW_NAMES: Array[String] = ["Master", "OST", "Voice", "SFX"]
const _SPEAKER_TEX: Texture2D = preload("res://assets/ui/speaker_icon.png")
const _SPEAKER_MUTE_TEX: Texture2D = preload("res://assets/ui/speaker_mute_icon.png")

var body_index: int = BODY_NONE

var _animator: MenuOptionAnimator
var _get_draft: Callable
var _request_highlights: Callable
var _host: Control

var _sound_rows: VBoxContainer
var _opt_restore: Label

var _name_labels: Array[Label] = []
var _mute_buttons: Array[TextureRect] = []
var _bars: Array[ProgressBar] = []
var _percent_labels: Array[Label] = []
## Last non-zero volume per row (unmute restore target).
var _pre_mute_percent: Array[int] = []
var _scrub := SettingsBarScrubber.new()


func setup(
	animator: MenuOptionAnimator,
	get_draft: Callable,
	request_highlights: Callable,
	sound_rows: VBoxContainer,
	opt_restore: Label,
	host: Control,
) -> void:
	_animator = animator
	_get_draft = get_draft
	_request_highlights = request_highlights
	_sound_rows = sound_rows
	_opt_restore = opt_restore
	_host = host


func reset_body() -> void:
	body_index = BODY_NONE


func clear_scrub() -> void:
	_scrub.clear()


func restore_index() -> int:
	return ROW_COUNT


func is_on_restore() -> bool:
	return body_index == restore_index()


func is_on_volume_row() -> bool:
	return body_index != BODY_NONE and body_index < ROW_COUNT


static func style_progress_bar(bar: ProgressBar) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(UiPalette.BLACK.r, UiPalette.BLACK.g, UiPalette.BLACK.b, 0.85)
	background.border_color = UiPalette.GOLD_REST
	background.set_border_width_all(2)
	background.set_corner_radius_all(2)
	background.content_margin_left = 2.0
	background.content_margin_top = 2.0
	background.content_margin_right = 2.0
	background.content_margin_bottom = 2.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiPalette.GOLD
	fill.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)


func build_rows() -> void:
	for child: Node in _sound_rows.get_children():
		child.queue_free()
	_name_labels.clear()
	_mute_buttons.clear()
	_bars.clear()
	_percent_labels.clear()
	_pre_mute_percent.clear()
	for i: int in _ROW_NAMES.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		var mute_btn := TextureRect.new()
		mute_btn.texture = _SPEAKER_TEX
		mute_btn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mute_btn.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mute_btn.custom_minimum_size = Vector2(_ICON_SIZE, _ICON_SIZE)
		mute_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mute_btn.modulate = UiPalette.GOLD_REST
		var name_label := Label.new()
		name_label.text = _ROW_NAMES[i]
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.custom_minimum_size = Vector2(100, 0)
		name_label.add_theme_color_override("font_color", UiPalette.GOLD_REST)
		name_label.add_theme_font_size_override("font_size", 22)
		var bar := ProgressBar.new()
		bar.min_value = float(SettingsDefaults.VOLUME_PERCENT_MIN)
		bar.max_value = float(SettingsDefaults.VOLUME_PERCENT_MAX)
		bar.step = 1.0
		bar.value = float(SettingsDefaults.DEFAULT_VOLUME_PERCENT)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(280, 22)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.focus_mode = Control.FOCUS_NONE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		style_progress_bar(bar)
		var percent_label := Label.new()
		percent_label.text = "100%"
		percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		percent_label.custom_minimum_size = Vector2(64, 0)
		percent_label.add_theme_color_override("font_color", UiPalette.CREAM)
		percent_label.add_theme_font_size_override("font_size", 22)
		row.add_child(mute_btn)
		row.add_child(name_label)
		row.add_child(bar)
		row.add_child(percent_label)
		_sound_rows.add_child(row)
		_mute_buttons.append(mute_btn)
		_name_labels.append(name_label)
		_bars.append(bar)
		_percent_labels.append(percent_label)
		_pre_mute_percent.append(SettingsDefaults.DEFAULT_VOLUME_PERCENT)


func refresh_labels() -> void:
	var draft: SettingsValues = _draft_or_null()
	for i: int in ROW_COUNT:
		var percent: int = (
			_get_percent(draft, i) if draft != null else SettingsDefaults.DEFAULT_VOLUME_PERCENT
		)
		if percent > 0:
			_pre_mute_percent[i] = percent
		_bars[i].value = float(percent)
		_percent_labels[i].text = "%d%%" % percent
		_refresh_mute_icon(i, percent)


func apply_audio_preview() -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	SettingsAudioBusApplier.apply_volumes(draft)


func restore_defaults(settings_service: SettingsService) -> void:
	if settings_service == null:
		return
	settings_service.restore_section_defaults(Enums.SettingsSection.SOUND)
	for i: int in ROW_COUNT:
		_pre_mute_percent[i] = SettingsDefaults.DEFAULT_VOLUME_PERCENT
	refresh_labels()
	apply_audio_preview()
	_emit_highlights()


func adjust_horizontal(delta_sign: int) -> void:
	if not is_on_volume_row():
		return
	UiSfxPlayer.play(&"sfx_settings_apply.wav")
	_adjust_volume(body_index, delta_sign * VOLUME_STEP)


func toggle_mute(index: int) -> void:
	if index < 0 or index >= ROW_COUNT:
		return
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	var current: int = _get_percent(draft, index)
	if current <= 0:
		var restore: int = _pre_mute_percent[index]
		if restore <= 0:
			restore = SettingsDefaults.DEFAULT_VOLUME_PERCENT
		_play_click(false)
		_set_percent(draft, index, restore)
	else:
		_pre_mute_percent[index] = current
		_play_click(true)
		_set_percent(draft, index, 0)
	refresh_labels()
	apply_audio_preview()
	_emit_highlights()


## Gate-routed click: mute icon under cursor. Returns true if handled.
func try_toggle_mute_at(global_pos: Vector2) -> bool:
	var hit: int = _mute_index_at(global_pos)
	if hit < 0:
		return false
	body_index = hit
	toggle_mute(hit)
	return true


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
			_emit_highlights()
		return
	if body_index == BODY_NONE:
		if delta > 0:
			body_index = 0
			_emit_highlights()
		elif delta < 0:
			to_back.call()
			_emit_highlights()
		return
	var next: int = body_index + delta
	if next < 0:
		body_index = BODY_NONE
		_emit_highlights()
		return
	if next > restore_i:
		body_index = BODY_NONE
		to_back.call()
		_emit_highlights()
		return
	body_index = next
	_emit_highlights()


func try_hover_body(global_pos: Vector2) -> bool:
	for i: int in _mute_buttons.size():
		if _mute_buttons[i].get_global_rect().has_point(global_pos):
			body_index = i
			return true
	for i: int in _name_labels.size():
		var row: Control = _name_labels[i].get_parent() as Control
		if row != null and row.get_global_rect().has_point(global_pos):
			body_index = i
			return true
	if _opt_restore.visible and _opt_restore.get_global_rect().has_point(global_pos):
		body_index = restore_index()
		return true
	return false


func apply_highlights(active: bool, section_is_sound: bool) -> void:
	if _animator == null:
		return
	for i: int in _name_labels.size():
		var on_row: bool = active and section_is_sound and body_index == i
		_animator.set_highlighted(_name_labels[i], on_row)
		_animator.set_highlighted(_percent_labels[i], on_row)
		if i < _mute_buttons.size():
			_mute_buttons[i].modulate = UiPalette.GOLD if on_row else UiPalette.GOLD_REST
	_animator.set_highlighted(
		_opt_restore,
		active and section_is_sound and body_index == restore_index(),
	)


## [param on_focus_tab] called when scrub begins (e.g. set chrome focus to Sound tab).
func update_scrub(inputs: Dictionary, active: bool, on_focus_tab: Callable) -> void:
	# Don't start a bar scrub when the press is on a mute icon.
	if (
		active
		and InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED)
		and _mute_index_at(MenuHitTest.mouse_pos(inputs)) >= 0
	):
		_scrub.clear()
		return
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


func _mute_index_at(global_pos: Vector2) -> int:
	for i: int in _mute_buttons.size():
		if _mute_buttons[i].get_global_rect().has_point(global_pos):
			return i
	return -1


func _refresh_mute_icon(index: int, percent: int) -> void:
	if index < 0 or index >= _mute_buttons.size():
		return
	_mute_buttons[index].texture = _SPEAKER_MUTE_TEX if percent <= 0 else _SPEAKER_TEX


func _adjust_volume(index: int, delta: int) -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null:
		return
	_set_percent(draft, index, _get_percent(draft, index) + delta)
	refresh_labels()
	apply_audio_preview()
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
	var percent: int = int(round(t * float(SettingsDefaults.VOLUME_PERCENT_MAX)))
	_set_percent(draft, index, percent)
	refresh_labels()
	apply_audio_preview()
	_emit_highlights()


func _get_percent(draft: SettingsValues, index: int) -> int:
	match index:
		0:
			return draft.master_percent
		1:
			return draft.ost_percent
		2:
			return draft.vo_percent
		3:
			return draft.sfx_percent
		_:
			return SettingsDefaults.DEFAULT_VOLUME_PERCENT


func _set_percent(draft: SettingsValues, index: int, percent: int) -> void:
	var clamped: int = clampi(
		percent,
		SettingsDefaults.VOLUME_PERCENT_MIN,
		SettingsDefaults.VOLUME_PERCENT_MAX,
	)
	match index:
		0:
			draft.master_percent = clamped
		1:
			draft.ost_percent = clamped
		2:
			draft.vo_percent = clamped
		3:
			draft.sfx_percent = clamped
		_:
			push_error("SettingsSoundSection._set_percent: invalid index %d" % index)


func _play_click(muting: bool) -> void:
	if muting:
		UiSfxPlayer.play(&"sfx_bus_mute_click.wav")
	else:
		UiSfxPlayer.play(&"sfx_bus_unmute_click.wav")


func _draft_or_null() -> SettingsValues:
	if not _get_draft.is_valid():
		return null
	return _get_draft.call() as SettingsValues


func _emit_highlights() -> void:
	if _request_highlights.is_valid():
		_request_highlights.call()
