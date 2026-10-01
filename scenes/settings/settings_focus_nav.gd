class_name SettingsFocusNav
extends RefCounted
## Tab / Back / body focus routing for [SettingsHandler].


enum Focus { TAB_INPUT, TAB_SOUND, TAB_UI, TAB_TEXT, BACK }

var focus: int = int(Focus.TAB_INPUT)
var section: Enums.SettingsSection = Enums.SettingsSection.INPUT

var _input: SettingsInputSection
var _sound: SettingsSoundSection
var _ui: SettingsUiSection
var _text: SettingsTextSection
var _tabs: Array[Label] = []
var _opt_back: Label
var _settings_service: SettingsService
var _can_leave_tab: Callable
var _can_commit: Callable
var _on_back: Callable
var _refresh_body: Callable
var _refresh_highlights: Callable
## Last hover target key — hover SFX only when it changes.
var _hover_sfx_key: StringName = &""


func setup(
	input_section: SettingsInputSection,
	sound_body: SettingsSoundSection,
	ui_body: SettingsUiSection,
	text_body: SettingsTextSection,
	tabs: Array[Label],
	opt_back: Label,
	settings_service: SettingsService,
	can_leave_tab: Callable,
	can_commit: Callable,
	on_back: Callable,
	refresh_body: Callable,
	refresh_highlights: Callable,
) -> void:
	_input = input_section
	_sound = sound_body
	_ui = ui_body
	_text = text_body
	_tabs = tabs
	_opt_back = opt_back
	_settings_service = settings_service
	_can_leave_tab = can_leave_tab
	_can_commit = can_commit
	_on_back = on_back
	_refresh_body = refresh_body
	_refresh_highlights = refresh_highlights


func reset_to_input_tab() -> void:
	focus = int(Focus.TAB_INPUT)
	section = Enums.SettingsSection.INPUT
	reset_all_bodies()
	_hover_sfx_key = &"tab_input"


func reset_all_bodies() -> void:
	_input.reset_body()
	_sound.reset_body()
	_ui.reset_body()
	_text.reset_body()


func hide_previews() -> void:
	_ui.hide_preview()
	_text.hide_preview()


func all_bodies_idle() -> bool:
	return (
		_input.body_index == SettingsInputSection.BODY_NONE
		and _sound.body_index == SettingsSoundSection.BODY_NONE
		and _ui.body_index == SettingsUiSection.BODY_NONE
		and _text.body_index == SettingsTextSection.BODY_NONE
	)


func nav_horizontal(delta: int) -> void:
	if section == Enums.SettingsSection.SOUND and _sound.is_on_volume_row():
		_sound.adjust_horizontal(delta)
		return
	if section == Enums.SettingsSection.UI and _ui.is_on_scale_row():
		_ui.adjust_horizontal(delta)
		return
	if section == Enums.SettingsSection.TEXT and _text.body_index != SettingsTextSection.BODY_NONE:
		_text.adjust_horizontal(delta)
		return
	if section == Enums.SettingsSection.INPUT and _input.body_index != SettingsInputSection.BODY_NONE:
		_input.reset_body()
	if section == Enums.SettingsSection.SOUND and _sound.body_index != SettingsSoundSection.BODY_NONE:
		_sound.reset_body()
	if section == Enums.SettingsSection.UI and _ui.body_index != SettingsUiSection.BODY_NONE:
		_ui.reset_body()
		_ui.hide_preview()
	if section == Enums.SettingsSection.TEXT and _text.body_index != SettingsTextSection.BODY_NONE:
		_text.reset_body()
		_text.hide_preview()
	var next_tab: int = (focus + delta) % 4
	if next_tab < 0:
		next_tab += 4
	if focus == int(Focus.BACK):
		focus = int(Focus.TAB_INPUT) if delta > 0 else int(Focus.TAB_TEXT)
		try_set_focus(focus)
		return
	try_set_focus(next_tab)


func nav_vertical(delta: int) -> void:
	match section:
		Enums.SettingsSection.INPUT:
			_input.nav_vertical(
				delta,
				focus == int(Focus.BACK),
				func () -> void: focus = int(Focus.BACK),
				func () -> void: focus = int(Focus.TAB_INPUT),
			)
		Enums.SettingsSection.SOUND:
			_sound.nav_vertical(
				delta,
				focus == int(Focus.BACK),
				func () -> void: focus = int(Focus.BACK),
				func () -> void: focus = int(Focus.TAB_SOUND),
			)
		Enums.SettingsSection.UI:
			_ui.nav_vertical(
				delta,
				focus == int(Focus.BACK),
				func () -> void: focus = int(Focus.BACK),
				func () -> void: focus = int(Focus.TAB_UI),
			)
		Enums.SettingsSection.TEXT:
			_text.nav_vertical(
				delta,
				focus == int(Focus.BACK),
				func () -> void: focus = int(Focus.BACK),
				func () -> void: focus = int(Focus.TAB_TEXT),
			)
		_:
			var next: int = (focus + delta) % 5
			if next < 0:
				next += 5
			try_set_focus(next)
			return
	_sync_hover_sfx()


func try_set_focus(next: int) -> bool:
	var next_section: Enums.SettingsSection = _section_for_focus(next)
	var tab_changed: bool = (
		next_section != section and next_section != Enums.SettingsSection.NONE
	)
	if tab_changed:
		if _can_leave_tab.is_valid() and not bool(_can_leave_tab.call()):
			return false
	focus = next
	reset_all_bodies()
	hide_previews()
	if next_section != Enums.SettingsSection.NONE:
		section = next_section
		if _refresh_body.is_valid():
			_refresh_body.call()
	_sync_hover_sfx()
	_emit_highlights()
	return true


func activate() -> void:
	if focus == int(Focus.BACK) and all_bodies_idle():
		if _can_commit.is_valid() and not bool(_can_commit.call()):
			return
		if _on_back.is_valid():
			_on_back.call()
		return
	if section == Enums.SettingsSection.INPUT and _input.body_index != SettingsInputSection.BODY_NONE:
		if _input.is_on_restore():
			_play_click_sfx()
			_input.restore_defaults(_settings_service)
			return
		_play_click_sfx()
		_input.activate_body()
		return
	if section == Enums.SettingsSection.SOUND and _sound.is_on_restore():
		_play_click_sfx()
		_sound.restore_defaults(_settings_service)
		return
	if section == Enums.SettingsSection.SOUND and _sound.is_on_volume_row():
		# Mute / unmute owns its SFX.
		_sound.toggle_mute(_sound.body_index)
		return
	if section == Enums.SettingsSection.UI and _ui.is_on_restore():
		_play_click_sfx()
		_ui.restore_defaults(_settings_service)
		return
	if section == Enums.SettingsSection.TEXT and _text.body_index != SettingsTextSection.BODY_NONE:
		if _text.is_on_restore():
			_play_click_sfx()
			_text.restore_defaults(_settings_service)
			return
		_play_click_sfx()
		_text.activate_body()


func update_hover_from_mouse(inputs: Dictionary, is_open: bool, is_busy: bool) -> void:
	if not is_open or is_busy or _input.is_rebind_open():
		return
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_MOVED):
		return
	handle_hover(MenuHitTest.mouse_pos(inputs))


func handle_hover(global_pos: Vector2) -> void:
	var tab: int = _tab_at_point(global_pos)
	if tab >= 0:
		var left_body: bool = not all_bodies_idle()
		if left_body:
			reset_all_bodies()
			hide_previews()
		if tab != focus:
			try_set_focus(tab)
		elif left_body:
			_sync_hover_sfx()
			_emit_highlights()
		return
	if _opt_back.visible and _opt_back.get_global_rect().has_point(global_pos):
		focus = int(Focus.BACK)
		reset_all_bodies()
		hide_previews()
		_sync_hover_sfx()
		_emit_highlights()
		return
	match section:
		Enums.SettingsSection.INPUT:
			if _input.try_hover_body(global_pos):
				focus = int(Focus.TAB_INPUT)
				_sync_hover_sfx()
				_emit_highlights()
		Enums.SettingsSection.SOUND:
			if _sound.try_hover_body(global_pos):
				focus = int(Focus.TAB_SOUND)
				_sync_hover_sfx()
				_emit_highlights()
		Enums.SettingsSection.UI:
			if _ui.try_hover_body(global_pos):
				focus = int(Focus.TAB_UI)
				_sync_hover_sfx()
				_emit_highlights()
		Enums.SettingsSection.TEXT:
			if _text.try_hover_body(global_pos):
				focus = int(Focus.TAB_TEXT)
				_sync_hover_sfx()
				_emit_highlights()


func handle_click(global_pos: Vector2) -> void:
	handle_hover(global_pos)
	activate()


func apply_chrome_highlights(animator: MenuOptionAnimator, is_open: bool) -> void:
	if animator == null:
		return
	var on_chrome: bool = is_open and not _input.is_rebind_open() and all_bodies_idle()
	for i: int in _tabs.size():
		animator.set_highlighted(_tabs[i], on_chrome and focus == i)
	animator.set_highlighted(_opt_back, on_chrome and focus == int(Focus.BACK))


func _section_for_focus(focus_value: int) -> Enums.SettingsSection:
	match focus_value:
		Focus.TAB_INPUT:
			return Enums.SettingsSection.INPUT
		Focus.TAB_SOUND:
			return Enums.SettingsSection.SOUND
		Focus.TAB_UI:
			return Enums.SettingsSection.UI
		Focus.TAB_TEXT:
			return Enums.SettingsSection.TEXT
		_:
			return Enums.SettingsSection.NONE


func _tab_at_point(global_pos: Vector2) -> int:
	for i: int in _tabs.size():
		if _tabs[i].visible and _tabs[i].get_global_rect().has_point(global_pos):
			return i
	return -1


func _emit_highlights() -> void:
	if _refresh_highlights.is_valid():
		_refresh_highlights.call()


func _sync_hover_sfx() -> void:
	var key: StringName = _hover_key_now()
	if key == _hover_sfx_key:
		return
	_hover_sfx_key = key
	if _is_top_tab_key(key):
		UiSfxPlayer.play(&"sfx_settings_tab_switch.wav")
	else:
		UiSfxPlayer.play(&"sfx_settings_option_hovered.wav")


func _play_click_sfx() -> void:
	UiSfxPlayer.play(&"sfx_settings_apply.wav")


func _is_top_tab_key(key: StringName) -> bool:
	return (
		key == &"tab_input"
		or key == &"tab_sound"
		or key == &"tab_ui"
		or key == &"tab_text"
	)


func _hover_key_now() -> StringName:
	if focus == int(Focus.BACK) and all_bodies_idle():
		return &"back"
	match section:
		Enums.SettingsSection.INPUT:
			if _input.body_index != SettingsInputSection.BODY_NONE:
				return StringName("input_%d" % _input.body_index)
			return &"tab_input"
		Enums.SettingsSection.SOUND:
			if _sound.body_index != SettingsSoundSection.BODY_NONE:
				return StringName("sound_%d" % _sound.body_index)
			return &"tab_sound"
		Enums.SettingsSection.UI:
			if _ui.body_index != SettingsUiSection.BODY_NONE:
				return StringName("ui_%d" % _ui.body_index)
			return &"tab_ui"
		Enums.SettingsSection.TEXT:
			if _text.body_index != SettingsTextSection.BODY_NONE:
				return StringName("text_%d" % _text.body_index)
			return &"tab_text"
		_:
			return StringName("focus_%d" % focus)