class_name LogHandler
extends CanvasLayer
## Dialogue history HUD: Tab / chrome toggle, soft veil.


signal open_started
signal opened
signal close_started
signal closed

const _ACTION_TOGGLE_LOG: StringName = &"toggle_log"

@onready var _veil: ColorRect = %SoftVeil
@onready var _panel: Control = %LogPanel
@onready var _scroll: ScrollContainer = %Scroll
@onready var _entries: VBoxContainer = %Entries
@onready var _chrome_toggle: Control = %ChromeToggle

var _animator: LogAnimator
var _chrome_animator: LogChromeAnimator
var _history_view: LogHistoryView
var _is_open: bool = false
var _wants_open: bool = false
var _input_session: OverlayInputSession
var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _ref_request: RefRequestRegistration
var _director: SceneDirector
var _settings_service: SettingsService
var _history: LogHistory


func _ready() -> void:
	_animator = LogAnimator.new(self, _panel, _veil)
	_chrome_animator = LogChromeAnimator.new(self, _chrome_toggle)
	_history_view = LogHistoryView.new()
	_history_view.setup(self, _entries, _scroll)
	_input_session = OverlayInputSession.new(self)
	_set_closed_immediate()
	_chrome_animator.bind()
	_register_input()
	_ref.setup(self, Enums.RefObjectName.LOG_HANDLER)
	_ref.register_ref()
	_cancelable.ensure_bound(_on_cancelled)
	_request_director()
	_bind_settings()
	if _history != null:
		rebuild_from_history()


func _exit_tree() -> void:
	_disconnect_settings()
	if _ref_request != null:
		_ref_request = _ref_request.dispose()
	_ref.unregister_ref()
	if _chrome_animator != null:
		_chrome_animator.stop()
	if _input_session != null:
		_input_session.teardown()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	force_close()
	_disconnect_settings()
	if _input_session != null:
		_input_session.teardown()
	if _ref_request != null:
		_ref_request = _ref_request.dispose()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func _request_director() -> void:
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		push_error("LogHandler: ObjectCollectionService missing")
		return
	var host: Variant = self
	if _cancelable.object_token != null:
		host = _cancelable.object_token
	var needs: Dictionary = {
		Enums.RefObjectName.DIRECTOR: _on_ref_director,
	}
	_ref_request = service.request(needs, host)


func _on_ref_director(obj: Object) -> void:
	_director = obj as SceneDirector


func set_log_history(history: LogHistory) -> void:
	_history = history
	if is_node_ready() and _history_view != null:
		rebuild_from_history()


func set_append_suppressed(suppressed: bool) -> void:
	if _history != null:
		_history.suppress_append = suppressed


func export_entries() -> Array:
	if _history == null:
		return []
	return _history.export_entries()


func import_entries(raw: Array) -> void:
	if _history == null:
		push_error("LogHandler.import_entries: history is null")
		return
	_history.import_entries(raw)
	rebuild_from_history()


## Rebuild UI bubbles from [member _history] (e.g. after load / Novel spawn).
func rebuild_from_history() -> void:
	if _history_view == null:
		return
	_history_view.rebuild_from_history(_history)


func _bind_settings() -> void:
	_settings_service = ServicesManager.get_service(Enums.ServiceType.SETTINGS) as SettingsService
	if _settings_service == null:
		push_error("LogHandler: SettingsService is not registered")
		return
	if _history_view != null:
		_history_view.set_settings_service(_settings_service)
	if not _settings_service.settings_committed.is_connected(_on_settings_committed):
		_settings_service.settings_committed.connect(_on_settings_committed)
	if _panel != null and not _panel.resized.is_connected(_on_log_panel_resized):
		_panel.resized.connect(_on_log_panel_resized)
	apply_settings(_settings_service.get_committed())


func _on_log_panel_resized() -> void:
	SettingsUiApplier.refresh_center_pivot(_panel)


func _disconnect_settings() -> void:
	if _settings_service == null:
		return
	if _settings_service.settings_committed.is_connected(_on_settings_committed):
		_settings_service.settings_committed.disconnect(_on_settings_committed)
	_settings_service = null


func _on_settings_committed() -> void:
	if _settings_service == null:
		return
	apply_settings(_settings_service.get_committed())


func apply_settings(values: SettingsValues) -> void:
	if values == null:
		return
	SettingsUiApplier.apply_log_panel(_panel, values)
	if _history_view != null:
		_history_view.apply_fonts_to_all(values)


## Deferred from LogHistoryView after spawning an entry.
func apply_font_to_log_entry(entry: Node) -> void:
	if _history_view != null:
		_history_view.apply_font_to_entry(entry)


func append_line(
	speaker: String,
	body: String,
	voice: StringName = &"",
	volume_db: float = 0.0,
) -> void:
	if _history != null:
		if _history.suppress_append:
			return
		_history.append_line(speaker, body, voice, volume_db)
	if _history_view != null:
		_history_view.spawn_line(speaker, body, voice, volume_db)


func replay_voice(voice: StringName, volume_db: float = 0.0) -> void:
	if voice == &"":
		push_error("LogHandler.replay_voice: voice is empty")
		return
	if _director == null:
		push_error("LogHandler.replay_voice: director is null")
		return
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	helper.play_log_vo(voice, volume_db)


func append_choice_set(options: PackedStringArray, chosen_index: int) -> void:
	if options.is_empty():
		push_error("LogHandler.append_choice_set: options empty")
		return
	if chosen_index < 0 or chosen_index >= options.size():
		push_error("LogHandler.append_choice_set: chosen_index out of range")
		return
	if _history != null:
		if _history.suppress_append:
			return
		_history.append_choice_set(options, chosen_index)
	if _history_view != null:
		_history_view.spawn_choice(options, chosen_index)


## Attach VO that played under a chosen option (before the next NPC line).
func bind_voice_to_last_choice(voice: StringName, volume_db: float = 0.0) -> void:
	if voice == &"":
		return
	if _history != null:
		_history.set_last_choice_voice(voice, volume_db)
	if _history_view != null:
		_history_view.bind_voice_to_last_choice(voice, volume_db)


func clear_lines() -> void:
	if _history != null:
		_history.clear()
	if _history_view != null:
		_history_view.clear_entry_nodes()


func open() -> void:
	_wants_open = true
	if _is_open and not _animator.is_tweening():
		return
	open_started.emit()
	UiSfxPlayer.play(&"sfx_log_open.wav")
	_animator.stop()
	await _animator.play_in(_viewport_height())
	if not _wants_open:
		return
	_is_open = true
	_set_chrome_active(true)
	if _history_view != null:
		_history_view.scroll_to_bottom()
	opened.emit()

func close() -> void:
	_wants_open = false
	if not _is_open and not _panel.visible:
		return
	close_started.emit()
	UiSfxPlayer.play(&"sfx_log_close.wav")
	_animator.stop()
	await _animator.play_out(_viewport_height())
	if _wants_open:
		return
	_is_open = false
	_set_chrome_active(false)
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
	if _history_view == null:
		return 0
	return _history_view.get_entry_count()


## Instant close for cancel cascade. Novel owns director unpause on token cancel.
func force_close() -> void:
	_set_closed_immediate()


func _register_input() -> void:
	if _input_session == null:
		_input_session = OverlayInputSession.new(self)
	var service: InputService = _input_session.ensure_service()
	if service == null:
		push_error("LogHandler: InputService is not registered")
		return
	var kinds: Array[int] = [
		Enums.InputKind.TOGGLE_LOG,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
	]
	var configs: Array[InputActionConfig] = [
		service.make_input_config(
			_ACTION_TOGGLE_LOG,
			kinds,
			_on_toggle_log,
			0,
			true,
			false,
		),
	]
	var registrar_id := StringName("log_%d" % get_instance_id())
	_input_session.register(registrar_id, configs)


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
	_set_chrome_active(false)


func _set_chrome_active(active: bool) -> void:
	if _chrome_animator != null:
		_chrome_animator.set_active(active)

func _viewport_height() -> float:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return 720.0
	return viewport.get_visible_rect().size.y
