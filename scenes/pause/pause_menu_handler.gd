class_name PauseMenuHandler
extends CanvasLayer
## Escape pause overlay: soft-freeze via Novel, dim + options, quit confirm.


signal open_started
signal opened
signal close_started
signal closed
signal quit_confirmed

const LAYER_ORDER: int = 80
const _ACTION_PAUSE: StringName = &"pause_menu"

enum _Mode { MAIN, CONFIRM }
enum _MainOption { RESUME, SAVE_GAME, SETTINGS, QUIT_GAME }
enum _ConfirmOption { NO, YES }

@onready var _dim: ColorRect = %Dim
@onready var _main_panel: Control = %MainPanel
@onready var _confirm_panel: Control = %ConfirmPanel
@onready var _opt_resume: Label = %OptResume
@onready var _opt_save: Label = %OptSave
@onready var _opt_settings: Label = %OptSettings
@onready var _opt_quit: Label = %OptQuit
@onready var _opt_no: Label = %OptNo
@onready var _opt_yes: Label = %OptYes

var _animator: PauseAnimator
var _option_animator: PauseOptionAnimator
var _is_open: bool = false
var _wants_open: bool = false
var _mode: int = _Mode.MAIN
var _main_index: int = int(_MainOption.RESUME)
var _confirm_index: int = int(_ConfirmOption.NO)
var _input_service: InputService
var _input_registrar: InputRegistrar
var _cancelable := CancelableObject.new()
## True while main↔confirm panel swap awaits layout / tweens.
var _panel_swap_busy: bool = false
## True after Quit→Yes; ignore further menu input until process exits.
var _quitting: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_animator = PauseAnimator.new(self, _dim, _main_panel, _confirm_panel)
	_option_animator = PauseOptionAnimator.new(self)
	_set_closed_immediate()
	_register_input()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_unregister_input()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func get_input_registrar() -> InputRegistrar:
	return _input_registrar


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
		or _wants_open != _is_open
	)


func open() -> void:
	_wants_open = true
	if _is_open and not _animator.is_tweening():
		return
	_mode = _Mode.MAIN
	_main_index = int(_MainOption.RESUME)
	_confirm_index = int(_ConfirmOption.NO)
	open_started.emit()
	_animator.stop()
	# First open: Labels still have size 0 while MainPanel is hidden. Highlight scale
	# uses pivot_offset = size/2 — wrong pivot shifts Resume to the right until layout exists.
	_main_panel.visible = true
	_main_panel.modulate.a = 0.0
	await get_tree().process_frame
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
	close_started.emit()
	_animator.stop()
	await _animator.play_out()
	if _wants_open:
		return
	_is_open = false
	_mode = _Mode.MAIN
	_option_animator.stop_all()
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
	_option_animator.stop_all()
	_panel_swap_busy = false
	_set_closed_immediate()
	if was_active and release_world:
		close_started.emit()


func _on_cancelled() -> void:
	force_close()
	_unregister_input()
	if is_inside_tree():
		queue_free()


func _register_input() -> void:
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	if _input_service == null:
		push_error("PauseMenuHandler: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.ESCAPE,
		Enums.InputKind.UI_UP,
		Enums.InputKind.UI_DOWN,
		Enums.InputKind.UI_LEFT,
		Enums.InputKind.UI_RIGHT,
		Enums.InputKind.ENTER,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
	]
	var configs: Array[InputActionConfig] = [
		_input_service.make_input_config(
			_ACTION_PAUSE,
			kinds,
			_on_pause_input,
			0,
			true,
			false,
		),
	]
	var registrar_id := StringName("pause_%d" % get_instance_id())
	_input_registrar = _input_service.create_registrar(registrar_id, configs, self)


func _unregister_input() -> void:
	if _input_service == null or _input_registrar == null:
		_input_service = null
		_input_registrar = null
		return
	_input_service.unregister_consumer(_input_registrar)
	_input_service = null
	_input_registrar = null


func _on_pause_input(inputs: Dictionary) -> void:
	_update_hover_from_mouse(inputs)
	if is_busy():
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ESCAPE):
		_handle_escape()
		return
	if not _is_open:
		return
	if _mode == _Mode.MAIN:
		_handle_main_input(inputs)
	else:
		_handle_confirm_input(inputs)


func _handle_escape() -> void:
	if not _is_open:
		open()
		return
	if _mode == _Mode.CONFIRM:
		_back_to_main_from_confirm()
		return
	close()


func _handle_main_input(inputs: Dictionary) -> void:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_UP):
		_main_index = (_main_index + 3) % 4
		_refresh_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_DOWN):
		_main_index = (_main_index + 1) % 4
		_refresh_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		_activate_main(_main_index)
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var clicked: int = _main_index_at_point(_mouse_pos(inputs))
		if clicked >= 0:
			_main_index = clicked
			_refresh_highlights()
			_activate_main(clicked)


func _handle_confirm_input(inputs: Dictionary) -> void:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_LEFT):
		_confirm_index = int(_ConfirmOption.NO)
		_refresh_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_RIGHT):
		_confirm_index = int(_ConfirmOption.YES)
		_refresh_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		_activate_confirm(_confirm_index)
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var clicked: int = _confirm_index_at_point(_mouse_pos(inputs))
		if clicked >= 0:
			_confirm_index = clicked
			_refresh_highlights()
			_activate_confirm(clicked)


func _activate_main(index: int) -> void:
	match index:
		_MainOption.RESUME:
			close()
		_MainOption.SAVE_GAME, _MainOption.SETTINGS:
			pass
		_MainOption.QUIT_GAME:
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
	_mode = _Mode.CONFIRM
	_confirm_index = int(_ConfirmOption.NO)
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
	_mode = _Mode.MAIN
	_main_index = int(_MainOption.QUIT_GAME)
	_refresh_highlights()
	await _animator.play_to_main()
	_panel_swap_busy = false


func _update_hover_from_mouse(inputs: Dictionary) -> void:
	if not _is_open or is_busy():
		return
	var mouse_pos: Vector2 = _mouse_pos(inputs)
	if _mode == _Mode.MAIN:
		var hovered: int = _main_index_at_point(mouse_pos)
		if hovered >= 0 and hovered != _main_index:
			_main_index = hovered
			_refresh_highlights()
	else:
		var hovered: int = _confirm_index_at_point(mouse_pos)
		if hovered >= 0 and hovered != _confirm_index:
			_confirm_index = hovered
			_refresh_highlights()


func _refresh_highlights() -> void:
	var menu_live: bool = _wants_open or _is_open
	var main_opts: Array[Label] = [_opt_resume, _opt_save, _opt_settings, _opt_quit]
	for i: int in main_opts.size():
		var on: bool = menu_live and _mode == _Mode.MAIN and i == _main_index
		_option_animator.set_highlighted(main_opts[i], on)
	var confirm_opts: Array[Label] = [_opt_no, _opt_yes]
	for i: int in confirm_opts.size():
		var on: bool = menu_live and _mode == _Mode.CONFIRM and i == _confirm_index
		_option_animator.set_highlighted(confirm_opts[i], on)


func _main_index_at_point(global_pos: Vector2) -> int:
	var opts: Array[Label] = [_opt_resume, _opt_save, _opt_settings, _opt_quit]
	for i: int in opts.size():
		if opts[i].visible and opts[i].get_global_rect().has_point(global_pos):
			return i
	return -1


func _confirm_index_at_point(global_pos: Vector2) -> int:
	# Layout: No then Yes → indices match enum NO=0 YES=1
	if _opt_no.visible and _opt_no.get_global_rect().has_point(global_pos):
		return int(_ConfirmOption.NO)
	if _opt_yes.visible and _opt_yes.get_global_rect().has_point(global_pos):
		return int(_ConfirmOption.YES)
	return -1


func _mouse_pos(inputs: Dictionary) -> Vector2:
	return InputValue.vector2_from_dict(inputs, Enums.InputKind.MOUSE_POSITION)


func _set_closed_immediate() -> void:
	_is_open = false
	_wants_open = false
	_mode = _Mode.MAIN
	_main_index = int(_MainOption.RESUME)
	_confirm_index = int(_ConfirmOption.NO)
	_dim.visible = false
	_dim.modulate.a = 0.0
	_main_panel.visible = false
	_main_panel.modulate.a = 0.0
	_confirm_panel.visible = false
	_confirm_panel.modulate.a = 0.0
