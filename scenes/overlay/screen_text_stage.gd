class_name ScreenTextStage
extends CanvasLayer
## Full-black cinematic card with centered text (+ optional delayed subtitle).


const LAYER_ORDER: int = 80
const _SUBTITLE_GAP_PX: float = 12.0


var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _black: ColorRect
var _label: Label
var _subtitle: Label
var _generation: int = 0


func _ready() -> void:
	layer = LAYER_ORDER
	_ref.setup(self, Enums.RefObjectName.SCREEN_TEXT_STAGE)
	_ref.register_ref()
	_ensure_nodes()
	hide()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	_generation += 1
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


## Show black card + text, hold, fade out. Optional subtitle fades in/out later.
func play(
	text: String,
	font_size: int,
	color: Color,
	hold_sec: float,
	fade_in_sec: float,
	fade_out_sec: float,
	subtitle: String = "",
	subtitle_font_size: int = 36,
	subtitle_fade_in_delay: float = 0.0,
	subtitle_fade_out_delay: float = 0.0,
) -> void:
	if text.is_empty():
		push_error("ScreenTextStage.play: text is empty")
		return
	_generation += 1
	var generation: int = _generation
	_ensure_nodes()
	_label.text = text
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", color)
	var has_sub: bool = not subtitle.is_empty()
	_subtitle.visible = has_sub
	if has_sub:
		_subtitle.text = subtitle
		_subtitle.add_theme_font_size_override("font_size", subtitle_font_size)
		_subtitle.add_theme_color_override("font_color", color)
		_layout_labels(font_size, subtitle_font_size)
	else:
		_subtitle.text = ""
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.offset_top = 0.0
		_label.offset_bottom = 0.0
	_black.modulate.a = 0.0
	_label.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	show()
	await _fade_in(fade_in_sec, has_sub, subtitle_fade_in_delay)
	if generation != _generation:
		return
	if hold_sec > 0.0:
		await get_tree().create_timer(hold_sec).timeout
	if generation != _generation:
		return
	await _fade_out(fade_out_sec, has_sub, subtitle_fade_out_delay)
	if generation != _generation:
		return
	hide()
	_label.text = ""
	_subtitle.text = ""


func _layout_labels(title_size: int, sub_size: int) -> void:
	# Keep the year near center; tuck subtitle just under it.
	var block_half: float = (float(title_size) + _SUBTITLE_GAP_PX + float(sub_size)) * 0.5
	var title_center_y: float = -block_half + float(title_size) * 0.5
	var sub_center_y: float = block_half - float(sub_size) * 0.5
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_top = title_center_y
	_label.offset_bottom = title_center_y
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle.offset_top = sub_center_y
	_subtitle.offset_bottom = sub_center_y


func _fade_in(duration_sec: float, has_sub: bool, sub_delay: float) -> void:
	if duration_sec <= 0.0 and (not has_sub or sub_delay <= 0.0):
		_black.modulate.a = 1.0
		_label.modulate.a = 1.0
		if has_sub:
			_subtitle.modulate.a = 1.0
		return
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	if duration_sec <= 0.0:
		_black.modulate.a = 1.0
		_label.modulate.a = 1.0
	else:
		tween.tween_property(_black, "modulate:a", 1.0, duration_sec)
		tween.tween_property(_label, "modulate:a", 1.0, duration_sec)
	if has_sub:
		var sub_dur: float = duration_sec if duration_sec > 0.0 else 0.35
		tween.tween_property(_subtitle, "modulate:a", 1.0, sub_dur).set_delay(maxf(sub_delay, 0.0))
	await tween.finished


func _fade_out(duration_sec: float, has_sub: bool, sub_delay: float) -> void:
	if duration_sec <= 0.0 and (not has_sub or sub_delay <= 0.0):
		_black.modulate.a = 0.0
		_label.modulate.a = 0.0
		_subtitle.modulate.a = 0.0
		return
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	if duration_sec <= 0.0:
		_black.modulate.a = 0.0
		_label.modulate.a = 0.0
	else:
		tween.tween_property(_black, "modulate:a", 0.0, duration_sec)
		tween.tween_property(_label, "modulate:a", 0.0, duration_sec)
	if has_sub:
		var sub_dur: float = duration_sec if duration_sec > 0.0 else 0.35
		# Subtitle starts later so it finishes after the year.
		tween.tween_property(_subtitle, "modulate:a", 0.0, sub_dur).set_delay(maxf(sub_delay, 0.0))
	await tween.finished


func _ensure_nodes() -> void:
	if (
		_black != null
		and is_instance_valid(_black)
		and _label != null
		and is_instance_valid(_label)
		and _subtitle != null
		and is_instance_valid(_subtitle)
	):
		return
	_black = ColorRect.new()
	_black.name = "Black"
	_black.color = UiPalette.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_label = Label.new()
	_label.name = "Text"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.hide()
	add_child(_subtitle)
