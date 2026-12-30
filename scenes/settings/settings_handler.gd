class_name SettingsHandler
extends Control
## Settings overlay chrome under a [SettingsHost] (pause / main menu).
## Input is routed by the host registrar — see [method SettingsHost.wire].


signal back_requested

@onready var _root_panel: Control = %RootPanel
@onready var _tab_input: Label = %TabInput
@onready var _tab_sound: Label = %TabSound
@onready var _tab_ui: Label = %TabUi
@onready var _tab_text: Label = %TabText
@onready var _input_section_root: Control = %InputSection
@onready var _sound_section: Control = %SoundSection
@onready var _ui_section: Control = %UiSection
@onready var _text_section: Control = %TextSection
@onready var _opt_back: Label = %OptBack

var _animator: SettingsAnimator
var _option_animator: MenuOptionAnimator
var _kit := SettingsSectionKit.new()
var _focus_nav: SettingsFocusNav
var _cancelable := CancelableObject.new()
var _settings_service: SettingsService
var _is_open: bool = false


func _ready() -> void:
	_animator = SettingsAnimator.new(self, _root_panel)
	_option_animator = MenuOptionAnimator.for_pause(self)
	_settings_service = ServicesManager.get_service(Enums.ServiceType.SETTINGS) as SettingsService
	if _settings_service == null:
		push_error("SettingsHandler: SettingsService is not registered")
	_kit.build(
		self,
		_option_animator,
		_draft_or_null,
		_refresh_highlights,
		_set_settings_panel_preview_mode,
		_ui_should_keep_panel_soft,
		_text_should_keep_panel_soft,
	)
	var tabs: Array[Label] = [_tab_input, _tab_sound, _tab_ui, _tab_text]
	_focus_nav = SettingsFocusNav.new()
	_focus_nav.setup(
		_kit.input,
		_kit.sound,
		_kit.ui,
		_kit.text,
		tabs,
		_opt_back,
		_settings_service,
		can_leave_current_tab,
		can_commit,
		func () -> void: back_requested.emit(),
		_refresh_body,
		_refresh_highlights,
	)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kit.build_rows()
	_set_closed_immediate()


func _process(delta: float) -> void:
	if _kit.text != null:
		_kit.text.process_preview(delta)


func _input(event: InputEvent) -> void:
	if _kit.input != null and _kit.input.handle_raw_key(event):
		get_viewport().set_input_as_handled()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	if _cancelable.object_token != null:
		return
	_cancelable.bind(parent_token, force_close)


func is_open() -> bool:
	return _is_open


func is_busy() -> bool:
	return _animator != null and _animator.is_tweening()


func is_rebind_modal_open() -> bool:
	return _kit.input != null and _kit.input.is_rebind_open()


func is_rebind_listening() -> bool:
	return _kit.input != null and _kit.input.is_rebind_listening()


## True the tick a key was captured — menu Escape/Enter must not also fire.
func has_rebind_capture_guard() -> bool:
	return _kit.input != null and _kit.input.has_capture_guard()


func cancel_rebind_modal() -> void:
	if _kit.input != null:
		_kit.input.cancel_rebind()


func can_commit() -> bool:
	if _settings_service == null or not _settings_service.has_draft():
		return true
	var draft: SettingsValues = _settings_service.get_draft()
	return draft == null or not draft.has_duplicate_keybinds()


func can_leave_current_tab() -> bool:
	return _focus_nav.section != Enums.SettingsSection.INPUT or can_commit()


func open() -> void:
	await _begin_open()
	await _animator.play_in_from_left()


func open_instant() -> void:
	await _begin_open()
	_animator.snap_visible()


func close(commit: bool) -> void:
	if not _prepare_close(commit, "close"):
		return
	await _animator.play_out_to_left()
	_is_open = false
	_set_closed_immediate()


func close_instant(commit: bool) -> void:
	if not _prepare_close(commit, "close_instant"):
		return
	_animator.snap_hidden()
	_is_open = false
	_set_closed_immediate()


func force_close() -> void:
	if _kit.input.is_rebind_open():
		_kit.input.cancel_rebind()
	_focus_nav.hide_previews()
	_animator.stop()
	_option_animator.stop_all()
	_discard_draft()
	_is_open = false
	_set_closed_immediate()


func handle_input(inputs: Dictionary) -> void:
	if not _is_open or is_busy():
		return
	if _kit.input.is_rebind_open():
		if _kit.input.has_capture_guard():
			_kit.input.consume_capture_guard()
			return
		_kit.input.handle_rebind_modal_input(inputs)
		return
	_focus_nav.update_hover_from_mouse(inputs, _is_open, is_busy())
	_update_scrubs(inputs)
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_LEFT):
		_focus_nav.nav_horizontal(-1)
	elif InputValue.bool_from_dict(inputs, Enums.InputKind.UI_RIGHT):
		_focus_nav.nav_horizontal(1)
	elif InputValue.bool_from_dict(inputs, Enums.InputKind.UI_UP):
		_focus_nav.nav_vertical(-1)
	elif InputValue.bool_from_dict(inputs, Enums.InputKind.UI_DOWN):
		_focus_nav.nav_vertical(1)
	elif InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		_focus_nav.activate()
	elif InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var click_pos: Vector2 = MenuHitTest.mouse_pos(inputs)
		if (
			_focus_nav.section == Enums.SettingsSection.SOUND
			and _kit.sound.try_toggle_mute_at(click_pos)
		):
			_focus_nav.focus = int(SettingsFocusNav.Focus.TAB_SOUND)
			_refresh_highlights()
			return
		_focus_nav.handle_click(click_pos)


func _update_scrubs(inputs: Dictionary) -> void:
	var ok: bool = not _kit.input.is_rebind_open()
	var section: Enums.SettingsSection = _focus_nav.section
	_kit.sound.update_scrub(
		inputs,
		section == Enums.SettingsSection.SOUND and ok,
		func () -> void: _focus_nav.focus = int(SettingsFocusNav.Focus.TAB_SOUND),
	)
	_kit.ui.update_scrub(
		inputs,
		section == Enums.SettingsSection.UI and ok,
		func () -> void: _focus_nav.focus = int(SettingsFocusNav.Focus.TAB_UI),
	)
	_kit.text.update_scrub(
		inputs,
		section == Enums.SettingsSection.TEXT and ok,
		func () -> void: _focus_nav.focus = int(SettingsFocusNav.Focus.TAB_TEXT),
	)


func _begin_open() -> void:
	if _settings_service != null:
		_settings_service.begin_draft()
	_focus_nav.reset_to_input_tab()
	visible = true
	_root_panel.visible = true
	UiSfxPlayer.play(&"sfx_settings_open.wav")
	await get_tree().process_frame
	_animator.capture_rest()
	_is_open = true
	_refresh_body()
	_refresh_highlights()


func _prepare_close(commit: bool, label: String) -> bool:
	if _kit.input.is_rebind_open():
		_kit.input.cancel_rebind()
	_focus_nav.hide_previews()
	if commit:
		if not can_commit():
			push_error("SettingsHandler.%s: cannot commit with duplicate keybinds" % label)
			return false
		if _settings_service != null and _settings_service.has_draft():
			_settings_service.commit_draft()
			UiSfxPlayer.play(&"sfx_settings_apply.wav")
	else:
		_discard_draft()
	UiSfxPlayer.play(&"sfx_settings_close.wav")
	return true


func _discard_draft() -> void:
	if _settings_service != null and _settings_service.has_draft():
		_settings_service.discard_draft()


func _refresh_body() -> void:
	var section: Enums.SettingsSection = _focus_nav.section
	_input_section_root.visible = section == Enums.SettingsSection.INPUT
	_sound_section.visible = section == Enums.SettingsSection.SOUND
	_ui_section.visible = section == Enums.SettingsSection.UI
	_text_section.visible = section == Enums.SettingsSection.TEXT
	if section != Enums.SettingsSection.UI:
		_kit.ui.hide_preview()
	if section != Enums.SettingsSection.TEXT:
		_kit.text.hide_preview()
	match section:
		Enums.SettingsSection.INPUT:
			_kit.input.refresh_labels()
			_kit.input.refresh_dupe_warning()
		Enums.SettingsSection.SOUND:
			_kit.sound.refresh_labels()
			_kit.sound.apply_audio_preview()
		Enums.SettingsSection.UI:
			_kit.ui.refresh_labels()
			_kit.ui.sync_preview(true)
		Enums.SettingsSection.TEXT:
			_kit.text.refresh_labels()
			_kit.text.sync_preview(true)


func _ui_should_keep_panel_soft() -> bool:
	return _focus_nav.section == Enums.SettingsSection.TEXT and _kit.text.is_body_previewing()


func _text_should_keep_panel_soft() -> bool:
	return _focus_nav.section == Enums.SettingsSection.UI and _kit.ui.is_on_scale_row()


func _set_settings_panel_preview_mode(active: bool) -> void:
	if _root_panel != null:
		_root_panel.modulate = Color(1.0, 1.0, 1.0, 0.42) if active else Color.WHITE


func _draft_or_null() -> SettingsValues:
	return null if _settings_service == null else _settings_service.get_draft()


func _refresh_highlights() -> void:
	var section: Enums.SettingsSection = _focus_nav.section
	var active: bool = _is_open and not _kit.input.is_rebind_open()
	_focus_nav.apply_chrome_highlights(_option_animator, _is_open)
	_kit.input.apply_highlights(_is_open, section == Enums.SettingsSection.INPUT)
	_kit.sound.apply_highlights(active, section == Enums.SettingsSection.SOUND)
	_kit.ui.apply_highlights(active, section == Enums.SettingsSection.UI)
	_kit.text.apply_highlights(active, section == Enums.SettingsSection.TEXT)


func _set_closed_immediate() -> void:
	_is_open = false
	_focus_nav.reset_to_input_tab()
	_kit.clear_closed()
	visible = false
	if _root_panel != null:
		_root_panel.modulate = Color.WHITE
	if _animator != null:
		_animator.snap_hidden()
	elif _root_panel != null:
		_root_panel.visible = false
	if _option_animator != null:
		_option_animator.stop_all()
