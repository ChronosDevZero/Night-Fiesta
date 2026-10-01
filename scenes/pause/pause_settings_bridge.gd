class_name PauseSettingsBridge
extends RefCounted
## Pause ↔ settings panel handoffs (slide, instant S-toggle, chrome).


var _host: Node
var _menu_mode: MenuModeController
var _settings: SettingsHandler
var _animator: PauseAnimator
var _highlight: MenuHighlightController
var _chrome_animator: LogChromeAnimator
var _dim: ColorRect
var _main_panel: Control
var _confirm_panel: Control
var _is_busy: Callable
var _set_panel_swap_busy: Callable
var _get_wants_open: Callable
var _set_wants_open: Callable
var _get_is_open: Callable
var _set_is_open: Callable
var _emit_open_started: Callable
var _emit_opened: Callable
var _emit_close_started: Callable
var _emit_closed: Callable
var _refresh_highlights: Callable
var _on_returned_to_main: Callable


func setup(
	host: Node,
	menu_mode: MenuModeController,
	settings: SettingsHandler,
	animator: PauseAnimator,
	highlight: MenuHighlightController,
	chrome_animator: LogChromeAnimator,
	dim: ColorRect,
	main_panel: Control,
	confirm_panel: Control,
	is_busy: Callable,
	set_panel_swap_busy: Callable,
	get_wants_open: Callable,
	set_wants_open: Callable,
	get_is_open: Callable,
	set_is_open: Callable,
	emit_open_started: Callable,
	emit_opened: Callable,
	emit_close_started: Callable,
	emit_closed: Callable,
	refresh_highlights: Callable,
	on_returned_to_main: Callable,
) -> void:
	_host = host
	_menu_mode = menu_mode
	_settings = settings
	_animator = animator
	_highlight = highlight
	_chrome_animator = chrome_animator
	_dim = dim
	_main_panel = main_panel
	_confirm_panel = confirm_panel
	_is_busy = is_busy
	_set_panel_swap_busy = set_panel_swap_busy
	_get_wants_open = get_wants_open
	_set_wants_open = set_wants_open
	_get_is_open = get_is_open
	_set_is_open = set_is_open
	_emit_open_started = emit_open_started
	_emit_opened = emit_opened
	_emit_close_started = emit_close_started
	_emit_closed = emit_closed
	_refresh_highlights = refresh_highlights
	_on_returned_to_main = on_returned_to_main


func set_chrome_active(active: bool) -> void:
	if _chrome_animator != null:
		_chrome_animator.set_active(active)


## Instant open settings (S / chrome), optionally emitting open if pause was closed.
func enter_direct() -> void:
	if _busy() or _settings == null:
		return
	_set_busy(true)
	var was_closed: bool = not (bool(_get_wants_open.call()) or bool(_get_is_open.call()))
	_set_wants_open.call(true)
	_menu_mode.set_settings()
	_highlight.stop_all()
	if was_closed and _emit_open_started.is_valid():
		_emit_open_started.call()
	_animator.stop()
	_dim.visible = true
	_dim.modulate.a = PauseAnimator.VEIL_ALPHA
	_main_panel.visible = false
	_confirm_panel.visible = false
	if not _settings.is_open():
		await _settings.open_instant()
	_set_is_open.call(true)
	set_chrome_active(true)
	if was_closed and _emit_opened.is_valid():
		_emit_opened.call()
	_set_busy(false)


## Instant close settings + unpause (S while in settings).
func exit_unpause() -> void:
	if _busy() or _settings == null:
		return
	if not _settings.can_commit():
		return
	_set_busy(true)
	_settings.close_instant(true)
	set_chrome_active(false)
	_menu_mode.set_main()
	_set_wants_open.call(false)
	if _emit_close_started.is_valid():
		_emit_close_started.call()
	_animator.stop()
	_highlight.stop_all()
	_set_is_open.call(false)
	_dim.visible = false
	_dim.modulate.a = 0.0
	_main_panel.visible = false
	_main_panel.modulate.a = 0.0
	_confirm_panel.visible = false
	_confirm_panel.modulate.a = 0.0
	if _emit_closed.is_valid():
		_emit_closed.call()
	_set_busy(false)


## Main → settings with slide-out.
func go_from_main() -> void:
	if _busy() or _settings == null:
		return
	_set_busy(true)
	_menu_mode.set_settings()
	_highlight.stop_all()
	await _host.get_tree().process_frame
	_animator.capture_main_rest()
	await _animator.play_main_slide_out_right()
	await _settings.open()
	set_chrome_active(true)
	_set_busy(false)


## Settings → main with slide-in.
func back_to_main() -> void:
	if _busy() or _settings == null:
		return
	if not _settings.can_commit():
		return
	_set_busy(true)
	await _settings.close(true)
	set_chrome_active(false)
	_menu_mode.set_main()
	if _on_returned_to_main.is_valid():
		_on_returned_to_main.call()
	_main_panel.visible = true
	_main_panel.modulate.a = 1.0
	await _host.get_tree().process_frame
	_animator.capture_main_rest()
	if _refresh_highlights.is_valid():
		_refresh_highlights.call()
	await _animator.play_main_slide_in_from_right()
	_set_busy(false)


func _busy() -> bool:
	return _is_busy.is_valid() and bool(_is_busy.call())


func _set_busy(value: bool) -> void:
	if _set_panel_swap_busy.is_valid():
		_set_panel_swap_busy.call(value)
