class_name LogHandler
extends CanvasLayer
## Dialogue history HUD: lines + choices, L / chrome toggle, soft veil.


signal open_started
signal opened
signal close_started
signal closed

const MAX_ENTRIES: int = 100
const _ACTION_TOGGLE_LOG: StringName = &"toggle_log"
const _BUBBLE_SCENE: PackedScene = preload("res://scenes/log/log_bubble.tscn")
const _CHOICE_SET_SCENE: PackedScene = preload("res://scenes/log/log_choice_set.tscn")

@onready var _veil: ColorRect = %SoftVeil
@onready var _panel: Control = %LogPanel
@onready var _scroll: ScrollContainer = %Scroll
@onready var _entries: VBoxContainer = %Entries
@onready var _chrome_toggle: Control = %ChromeToggle

var _animator: LogAnimator
var _chrome_animator: LogChromeAnimator
var _is_open: bool = false
var _wants_open: bool = false
var _entry_count: int = 0
var _input_service: InputService
var _input_registrar: InputRegistrar
var _cancelable := CancelableObject.new()
var _ref := RefObject.new()


func _ready() -> void:
	_animator = LogAnimator.new(self, _panel, _veil)
	_chrome_animator = LogChromeAnimator.new(self, _chrome_toggle)
	_set_closed_immediate()
	_chrome_animator.bind()
	_register_input()
	_ref.setup(self, Enums.RefObjectName.LOG_HANDLER)
	_ref.register_ref()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()
	if _chrome_animator != null:
		_chrome_animator.stop()
	_unregister_input()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	force_close()
	_unregister_input()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func append_line(speaker: String, body: String) -> void:
	var bubble: LogBubble = _BUBBLE_SCENE.instantiate() as LogBubble
	if bubble == null:
		push_error("LogHandler.append_line: LogBubble instantiate failed")
		return
	_add_entry(bubble)
	bubble.setup(speaker, body)
	_scroll_to_bottom_if_open()

func append_choice_set(options: PackedStringArray, chosen_index: int) -> void:
	if options.is_empty():
		push_error("LogHandler.append_choice_set: options empty")
		return
	if chosen_index < 0 or chosen_index >= options.size():
		push_error("LogHandler.append_choice_set: chosen_index out of range")
		return
	var choice_set: LogChoiceSet = _CHOICE_SET_SCENE.instantiate() as LogChoiceSet
	if choice_set == null:
		push_error("LogHandler.append_choice_set: LogChoiceSet instantiate failed")
		return
	_add_entry(choice_set)
	choice_set.setup(options, chosen_index)
	_scroll_to_bottom_if_open()

func clear_lines() -> void:
	for child: Node in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()
	_entry_count = 0

func _add_entry(entry: Control) -> void:
	_entries.add_child(entry)
	_entry_count += 1
	while _entry_count > MAX_ENTRIES:
		var oldest: Node = _entries.get_child(0)
		_entries.remove_child(oldest)
		oldest.queue_free()
		_entry_count -= 1


func open() -> void:
	_wants_open = true
	if _is_open and not _animator.is_tweening():
		return
	open_started.emit()
	_animator.stop()
	await _animator.play_in(_viewport_height())
	if not _wants_open:
		return
	_is_open = true
	_scroll_to_bottom()
	opened.emit()

func close() -> void:
	_wants_open = false
	if not _is_open and not _panel.visible:
		return
	close_started.emit()
	_animator.stop()
	await _animator.play_out(_viewport_height())
	if _wants_open:
		return
	_is_open = false
	closed.emit()

func toggle() -> void:
	if _wants_open:
		await close()
	else:
		await open()

func is_open() -> bool:
	return _is_open

func is_busy() -> bool:
	return _animator.is_tweening() or _wants_open != _is_open

func get_entry_count() -> int:
	return _entry_count


## Instant close for cancel cascade. Novel owns director unpause on token cancel.
func force_close() -> void:
	_set_closed_immediate()


func _register_input() -> void:
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	if _input_service == null:
		push_error("LogHandler: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.TOGGLE_LOG,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
	]
	var toggle_config: InputActionConfig = _input_service.make_input_config(
		_ACTION_TOGGLE_LOG,
		kinds,
		_on_toggle_log,
		0,
		true,
		false,
	)
	var configs: Array[InputActionConfig] = [toggle_config]
	var registrar_id := StringName("log_%d" % get_instance_id())
	_input_registrar = _input_service.create_registrar(registrar_id, configs, self)

func _unregister_input() -> void:
	if _input_service == null or _input_registrar == null:
		_input_service = null
		_input_registrar = null
		return
	_input_service.unregister_consumer(_input_registrar)
	_input_service = null
	_input_registrar = null

func _on_toggle_log(inputs: Dictionary) -> void:
	if not _toggle_log_fired(inputs):
		return
	toggle()

func _toggle_log_fired(inputs: Dictionary) -> bool:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.TOGGLE_LOG):
		return true
	return _chrome_clicked(inputs)

func _chrome_clicked(inputs: Dictionary) -> bool:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		return false
	if _chrome_toggle == null or not _chrome_toggle.visible:
		return false
	var mouse_pos: Vector2 = InputValue.vector2_from_dict(
		inputs,
		Enums.InputKind.MOUSE_POSITION,
	)
	return _chrome_toggle.get_global_rect().has_point(mouse_pos)


func _set_closed_immediate() -> void:
	_animator.stop()
	_is_open = false
	_wants_open = false
	_panel.visible = false
	_veil.visible = false
	_veil.modulate.a = 0.0
	_panel.position.y = -_viewport_height()

func _viewport_height() -> float:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return 720.0
	return viewport.get_visible_rect().size.y

func _scroll_to_bottom_if_open() -> void:
	if _is_open:
		_scroll_to_bottom()

func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
