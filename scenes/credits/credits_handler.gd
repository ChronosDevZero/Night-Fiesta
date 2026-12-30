class_name CreditsHandler
extends CanvasLayer
## Ending / menu credits scroll. Black field, gold text, catalog-driven rows.
## Column build → [CreditsColumnBuilder]; scroll/dwell → [CreditsScrollDriver].


signal finished

const LAYER_ORDER: int = 101
const _REVEAL_FADE_SEC: float = 0.55
const _ACTION_SKIP: StringName = &"credits_skip"

@onready var _black: ColorRect = %Black
@onready var _clip: Control = %Clip
@onready var _column: VBoxContainer = %ScrollColumn
@onready var _skip_label: Label = %SkipLabel

var _cancelable := CancelableObject.new()
var _input_session: OverlayInputSession
var _column_builder: CreditsColumnBuilder
var _scroll_driver: CreditsScrollDriver
var _meta: MetaProgress
var _save_coordinator: SaveCoordinator
var _pause: PauseMenuHandler
var _playing: bool = false
var _skippable: bool = false
var _skip_requested: bool = false
var _finished_emitted: bool = false
## Ignore Esc/Skip for a beat so menu confirm input cannot snap the roll to the end.
var _skip_armed: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_input_session = OverlayInputSession.new(self)
	_column_builder = CreditsColumnBuilder.new(self, _column)
	_scroll_driver = CreditsScrollDriver.new(self, _clip, _column)
	_black.color = UiPalette.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_STOP
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_skip_label.add_theme_color_override("font_color", UiPalette.GOLD_REST)
	_skip_label.mouse_filter = Control.MOUSE_FILTER_STOP
	if not _skip_label.gui_input.is_connected(_on_skip_gui_input):
		_skip_label.gui_input.connect(_on_skip_gui_input)
	_skip_label.hide()
	hide()
	_cancelable.ensure_bound(_on_cancelled)


func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func cancel_object_token() -> void:
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
		return
	_on_cancelled()


func is_playing() -> bool:
	return _playing


## Run credits over the current presentation. Does not free self.
## [param force_skippable] — menu credits always allow Esc / Skip; endings use meta.credits_seen.
func play(
	meta: MetaProgress,
	save_coordinator: SaveCoordinator = null,
	pause: PauseMenuHandler = null,
	force_skippable: bool = false,
) -> void:
	if _playing:
		push_error("CreditsHandler.play: already playing")
		return
	if meta == null:
		push_error("CreditsHandler.play: meta is null")
		return
	_playing = true
	_finished_emitted = false
	_skip_requested = false
	_skip_armed = false
	_meta = meta
	_save_coordinator = save_coordinator
	_pause = pause
	_skippable = force_skippable or meta.credits_seen
	UiSfxPlayer.play(&"sfx_credits_open.wav")
	_prepare_pause()
	_scroll_driver.set_thanks_row(_column_builder.build())
	_register_input()
	_input_session.push_gate()
	_skip_label.visible = false
	# Cover first, then show — park at start before the black fade reveals the crawl.
	var cover: ColorRect = _make_reveal_cover()
	show()
	await _scroll_driver.prepare_park()
	if not _playing or not is_inside_tree():
		_free_reveal_cover(cover)
		return
	await _fade_reveal_cover(cover)
	_skip_label.visible = _skippable
	await _scroll_driver.run_scroll(_is_scroll_active, _is_skip_requested, _arm_skip)
	if not _playing or not is_inside_tree():
		return
	await _scroll_driver.dwell(_is_scroll_active)
	if not _playing or not is_inside_tree():
		return
	_skip_label.visible = false
	await _fade_out_to_black()
	if not _playing or not is_inside_tree():
		return
	_finish_sequence()


func _is_scroll_active() -> bool:
	return _playing and is_inside_tree()


func _is_skip_requested() -> bool:
	return _skip_requested


func _arm_skip() -> void:
	_skip_armed = true


func _on_cancelled() -> void:
	if _scroll_driver != null:
		_scroll_driver.kill()
	if _input_session != null:
		_input_session.teardown()
	_playing = false
	if is_inside_tree():
		queue_free()


func _prepare_pause() -> void:
	if _pause == null:
		return
	_pause.force_close(false)
	var input_service: InputService = _input_session.get_input_service()
	var reg: InputRegistrar = _pause.get_input_registrar()
	if reg != null and input_service != null:
		input_service.set_registrar_blocked(reg, true)


func _finish_sequence() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	if _meta != null:
		_meta.mark_credits_seen()
		_meta.mark_run_completed()
	if _save_coordinator != null:
		_save_coordinator.request_save()
	_input_session.teardown()
	_playing = false
	hide()
	finished.emit()


func _register_input() -> void:
	var input_service: InputService = _input_session.get_input_service()
	if input_service == null:
		push_error("CreditsHandler: InputService missing")
		return
	var kinds: Array[int] = [Enums.InputKind.ESCAPE]
	var configs: Array[InputActionConfig] = [
		input_service.make_input_config(
			_ACTION_SKIP,
			kinds,
			_on_skip_input,
			0,
			_skippable,
			false,
		),
	]
	var registrar_id := StringName("credits_%d" % get_instance_id())
	_input_session.register(registrar_id, configs)


func _on_skip_input(inputs: Dictionary) -> void:
	# Gate dispatches every process tick — only skip on actual Esc edge.
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.ESCAPE):
		return
	_request_skip()


func _on_skip_gui_input(event: InputEvent) -> void:
	if not _skippable:
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			_request_skip()
			_skip_label.accept_event()


func _request_skip() -> void:
	if not _skippable or not _playing or not _skip_armed:
		return
	_skip_requested = true


func _make_reveal_cover() -> ColorRect:
	var cover := ColorRect.new()
	cover.name = "RevealCover"
	cover.color = UiPalette.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	move_child(cover, get_child_count() - 1)
	return cover


func _fade_reveal_cover(cover: ColorRect) -> void:
	if cover == null or not is_instance_valid(cover):
		return
	var tween: Tween = create_tween()
	tween.tween_property(cover, "modulate:a", 0.0, _REVEAL_FADE_SEC)
	await tween.finished
	_free_reveal_cover(cover)


func _free_reveal_cover(cover: ColorRect) -> void:
	if cover != null and is_instance_valid(cover):
		cover.queue_free()


func _fade_out_to_black() -> void:
	var cover: ColorRect = _make_reveal_cover()
	cover.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(cover, "modulate:a", 1.0, _REVEAL_FADE_SEC)
	await tween.finished
	# Leave cover opaque until hide — avoids a frame of crawl after fade.
