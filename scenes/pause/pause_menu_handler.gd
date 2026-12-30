class_name PauseMenuHandler
extends CanvasLayer
## Escape pause overlay: soft-freeze via Novel, dim + options, save-and-quit confirm, settings.
## S / settings chrome: pause + open settings instantly; again closes + unpauses.


signal open_started
signal opened
signal close_started
signal closed
signal quit_confirmed

const LAYER_ORDER: int = 80
const _ACTION_PAUSE: StringName = &"pause_menu"

enum _MainOption { RESUME, SETTINGS, SAVE_AND_QUIT }
enum _ConfirmOption { NO, YES }

@onready var _dim: ColorRect = %Dim
@onready var _main_panel: Control = %MainPanel
@onready var _confirm_panel: Control = %ConfirmPanel
@onready var _opt_resume: Label = %OptResume
@onready var _opt_settings: Label = %OptSettings
@onready var _opt_quit: Label = %OptQuit
@onready var _opt_no: Label = %OptNo
@onready var _opt_yes: Label = %OptYes
@onready var _settings: SettingsHandler = %SettingsHandler
@onready var _chrome_settings: Control = %ChromeSettings

var _animator: PauseAnimator
var _highlight: MenuHighlightController
var _chrome_animator: LogChromeAnimator
var _input_session: OverlayInputSession
var _settings_bridge: PauseSettingsBridge
var _main_nav := MenuListNav.new()
var _confirm_nav := MenuListNav.new()
var _is_open: bool = false
var _wants_open: bool = false
var _menu_mode := MenuModeController.new()
var _cancelable := CancelableObject.new()
## True while main↔confirm / settings handoff awaits layout / tweens.
var _panel_swap_busy: bool = false
## True after Quit→Yes; ignore further menu input until process exits.
var _quitting: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_animator = PauseAnimator.new(self, _dim, _main_panel, _confirm_panel)
	_highlight = MenuHighlightController.new(MenuOptionAnimator.for_pause(self))
	_chrome_animator = LogChromeAnimator.new(self, _chrome_settings)
	_input_session = OverlayInputSession.new(self)
	_settings_bridge = PauseSettingsBridge.new()
	_settings_bridge.setup(
		self,
		_menu_mode,
		_settings,
		_animator,
		_highlight,
		_chrome_animator,
		_dim,
		_main_panel,
		_confirm_panel,
		is_busy,
		func (busy: bool) -> void: _panel_swap_busy = busy,
		func () -> bool: return _wants_open,
		func (v: bool) -> void: _wants_open = v,
		func () -> bool: return _is_open,
		func (v: bool) -> void: _is_open = v,
		func () -> void: open_started.emit(),
		func () -> void: opened.emit(),
		func () -> void: close_started.emit(),
		func () -> void: closed.emit(),
		_refresh_highlights,
		func () -> void: _main_nav.reset(int(_MainOption.SETTINGS)),
	)
	_set_closed_immediate()
	_chrome_animator.bind()
	_register_input()
	_cancelable.ensure_bound(_on_cancelled)
	_bind_settings_token()


func _exit_tree() -> void:
	if _chrome_animator != null:
		_chrome_animator.stop()
	if _input_session != null:
		_input_session.teardown()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)
	_bind_settings_token()


func get_input_registrar() -> InputRegistrar:
	return null if _input_session == null else _input_session.get_registrar()


func is_open() -> bool:
	return _is_open


## True from open request through fully closed (includes open/close tweens).
func is_active() -> bool:
	return _wants_open or _is_open or _dim.visible


func is_busy() -> bool:
	return (
		_quitting
		or _panel_swap_busy
		or _animator.is_tweening()
		or (_settings != null and _settings.is_busy())
		or _wants_open != _is_open
	)


func open() -> void:
	_wants_open = true
	if _is_open and not _animator.is_tweening():
		return
	_menu_mode.set_main()
	_main_nav.reset(int(_MainOption.RESUME))
	_confirm_nav.reset(int(_ConfirmOption.NO))
	if _settings != null:
		_settings.force_close()
	_settings_bridge.set_chrome_active(false)
	open_started.emit()
	UiSfxPlayer.play(&"sfx_pause_open.wav")
	_animator.stop()
	# First open: Labels still have size 0 while MainPanel is hidden. Highlight scale
	# uses pivot_offset = size/2 — wrong pivot shifts Resume to the right until layout exists.
	_main_panel.visible = true
	_main_panel.modulate.a = 0.0
	await get_tree().process_frame
	_animator.capture_main_rest()
	_refresh_highlights()
	await _animator.play_in()
	if not _wants_open:
		return
	_is_open = true
	opened.emit()


func close() -> void:
	_wants_open = false
	if not _is_open and not _dim.visible:
		return
	if _menu_mode.is_settings() and _settings != null:
		_settings.force_close()
		_menu_mode.set_main()
	_settings_bridge.set_chrome_active(false)
	close_started.emit()
	UiSfxPlayer.play(&"sfx_pause_close.wav")
	_animator.stop()
	await _animator.play_out()
	if _wants_open:
		return
	_is_open = false
	_menu_mode.set_main()
	_highlight.stop_all()
	closed.emit()


func toggle() -> void:
	if is_busy():
		return
	if _wants_open:
		await close()
	else:
		await open()


## Instant close. [param release_world] false = snap UI only (quit path keeps world frozen).
func force_close(release_world: bool = true) -> void:
	var was_active: bool = _wants_open or _is_open or _dim.visible
	_animator.stop()
	_highlight.stop_all()
	_panel_swap_busy = false
	if _settings != null:
		_settings.force_close()
	_set_closed_immediate()
	if was_active and release_world:
		close_started.emit()


func _on_cancelled() -> void:
	force_close()
	if _input_session != null:
		_input_session.teardown()
	if is_inside_tree():
		queue_free()


func _bind_settings_token() -> void:
	SettingsHost.wire(_settings, _on_settings_back_requested, _cancelable.object_token)


func _register_input() -> void:
	var input_service: InputService = _input_session.ensure_service()
	if input_service == null:
		push_error("PauseMenuHandler: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.ESCAPE,
		Enums.InputKind.TOGGLE_SETTINGS,
		Enums.InputKind.UI_UP,
		Enums.InputKind.UI_DOWN,
		Enums.InputKind.UI_LEFT,
		Enums.InputKind.UI_RIGHT,
		Enums.InputKind.ENTER,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
		Enums.InputKind.MOUSE_MOVED,
	]
	var configs: Array[InputActionConfig] = [
		input_service.make_input_config(_ACTION_PAUSE, kinds, _on_pause_input, 0, true, false),
	]
	_input_session.register(StringName("pause_%d" % get_instance_id()), configs)


func _on_pause_input(inputs: Dictionary) -> void:
	_update_hover_from_mouse(inputs)
	if _settings_toggle_fired(inputs):
		_handle_settings_toggle()
		return
	if is_busy():
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ESCAPE):
		if _menu_mode.is_settings() and _settings != null and _settings.is_rebind_modal_open():
			if _settings.is_rebind_listening() or _settings.has_rebind_capture_guard():
				return
			_settings.cancel_rebind_modal()
			return
		_handle_escape()
		return
	if not _is_open:
		return
	match _menu_mode.mode:
		MenuModeController.Mode.MAIN:
			_main_nav.handle_vertical(
				inputs,
				_main_option_labels(),
				_refresh_highlights,
				_activate_main,
			)
		MenuModeController.Mode.CONFIRM:
			_confirm_nav.handle_horizontal_binary(
				inputs,
				_confirm_option_labels(),
				_refresh_highlights,
				_activate_confirm,
			)
		MenuModeController.Mode.SETTINGS:
			if _settings != null:
				_settings.handle_input(inputs)


func _settings_toggle_fired(inputs: Dictionary) -> bool:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.TOGGLE_SETTINGS):
		return true
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return false
	if _chrome_settings == null or not _chrome_settings.visible:
		return false
	return _chrome_settings.get_global_rect().has_point(MenuHitTest.mouse_pos(inputs))


func _handle_settings_toggle() -> void:
	if is_busy():
		return
	if _menu_mode.is_settings() and _settings != null and _settings.is_rebind_modal_open():
		if _settings.is_rebind_listening() or _settings.has_rebind_capture_guard():
			return
	if _is_open and _menu_mode.is_settings():
		_settings_bridge.exit_unpause()
		return
	_settings_bridge.enter_direct()


func _handle_escape() -> void:
	if not _is_open:
		open()
		return
	if _menu_mode.is_confirm():
		_back_to_main_from_confirm()
		return
	if _menu_mode.is_settings():
		_settings_bridge.back_to_main()
		return
	close()


func _activate_main(index: int) -> void:
	match index:
		_MainOption.RESUME:
			close()
		_MainOption.SETTINGS:
			_settings_bridge.go_from_main()
		_MainOption.SAVE_AND_QUIT:
			_go_to_confirm()


func _activate_confirm(index: int) -> void:
	match index:
		_ConfirmOption.NO:
			_back_to_main_from_confirm()
		_ConfirmOption.YES:
			_quitting = true
			quit_confirmed.emit()


func _go_to_confirm() -> void:
	if is_busy():
		return
	_panel_swap_busy = true
	_menu_mode.set_confirm()
	_confirm_nav.reset(int(_ConfirmOption.NO))
	_confirm_panel.visible = true
	_confirm_panel.modulate.a = 0.0
	await get_tree().process_frame
	_refresh_highlights()
	await _animator.play_to_confirm()
	_panel_swap_busy = false


func _back_to_main_from_confirm() -> void:
	if is_busy():
		return
	_panel_swap_busy = true
	_menu_mode.set_main()
	_main_nav.reset(int(_MainOption.SAVE_AND_QUIT))
	_refresh_highlights()
	await _animator.play_to_main()
	_panel_swap_busy = false


func _on_settings_back_requested() -> void:
	_settings_bridge.back_to_main()


func _update_hover_from_mouse(inputs: Dictionary) -> void:
	if not _is_open or is_busy():
		return
	if _menu_mode.is_main():
		_main_nav.update_hover_vertical(inputs, _main_option_labels(), _refresh_highlights)
	elif _menu_mode.is_confirm():
		_confirm_nav.update_hover_vertical(inputs, _confirm_option_labels(), _refresh_highlights)


func _refresh_highlights() -> void:
	var menu_live: bool = _wants_open or _is_open
	_highlight.apply_list(_main_option_labels(), _main_nav.index, menu_live and _menu_mode.is_main())
	_highlight.apply_list(
		_confirm_option_labels(),
		_confirm_nav.index,
		menu_live and _menu_mode.is_confirm(),
	)


func _main_option_labels() -> Array[Label]:
	return [_opt_resume, _opt_settings, _opt_quit]


func _confirm_option_labels() -> Array[Label]:
	return [_opt_no, _opt_yes]


func _set_closed_immediate() -> void:
	_is_open = false
	_wants_open = false
	_menu_mode.set_main()
	_main_nav.reset(int(_MainOption.RESUME))
	_confirm_nav.reset(int(_ConfirmOption.NO))
	_dim.visible = false
	_dim.modulate.a = 0.0
	_main_panel.visible = false
	_main_panel.modulate.a = 0.0
	_confirm_panel.visible = false
	_confirm_panel.modulate.a = 0.0
	if _settings != null:
		_settings.force_close()
	if _settings_bridge != null:
		_settings_bridge.set_chrome_active(false)
