class_name BalloonChoiceItem
extends Control
## Choice row: choice_box.png frame + label. Accept goes through InputService.
## Width grows with text up to a cap; past that, text wraps and height grows.


## Source art: choice_box.png is 593x70.
const _ART_ASPECT: float = 70.0 / 593.0
const _WIDTH_MIN: float = 480.0
const _WIDTH_MAX: float = 900.0
## Matches Label offsets (55 left + 55 right) in the balloon scene.
const _PAD_X: float = 110.0
## Matches Label offsets (10 top + 10 bottom) in the balloon scene.
const _PAD_Y: float = 20.0

@onready var _label: Label = $Label

## Addon writes this for failed responses; we only dim the row.
var disabled: bool = false:
	set(value):
		disabled = value
		modulate.a = 0.45 if disabled else 1.0


## When present, the addon sets this instead of [member text].
var response: Variant = null:
	set(value):
		response = value
		if value is DialogueResponse:
			_set_label_text((value as DialogueResponse).text)


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(_on_focus_changed.bind(true))
	focus_exited.connect(_on_focus_changed.bind(false))
	resized.connect(_fit_height_to_width)
	_ensure_label_wrap()
	fit_to_text()
	_on_focus_changed(has_focus())


func _ensure_label_wrap() -> void:
	if _label == null:
		_label = get_node_or_null("Label") as Label
	if _label == null:
		return
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _fit_height_to_width() -> void:
	var width: float = clampf(maxf(size.x, custom_minimum_size.x), _WIDTH_MIN, _WIDTH_MAX)
	var target_h: float = _height_for_width(width)
	if absf(custom_minimum_size.y - target_h) < 0.5:
		return
	custom_minimum_size.y = target_h


func fit_to_text() -> void:
	_ensure_label_wrap()
	var width: float = _WIDTH_MIN
	if _label != null and not _label.text.is_empty():
		var font: Font = _label.get_theme_font("font")
		var font_size: int = _label.get_theme_font_size("font_size")
		if font != null:
			var text_w: float = font.get_string_size(
				_label.text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size
			).x
			width = clampf(text_w + _PAD_X, _WIDTH_MIN, _WIDTH_MAX)
	var height: float = _height_for_width(width)
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size


func _height_for_width(width: float) -> float:
	var aspect_h: float = width * _ART_ASPECT
	if _label == null or _label.text.is_empty():
		return aspect_h
	var font: Font = _label.get_theme_font("font")
	var font_size: int = _label.get_theme_font_size("font_size")
	if font == null:
		return aspect_h
	var wrap_w: float = maxf(width - _PAD_X, 1.0)
	var text_h: float = font.get_multiline_string_size(
		_label.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		wrap_w,
		font_size
	).y
	return maxf(aspect_h, text_h + _PAD_Y)


func _set_label_text(value: String) -> void:
	if _label == null:
		_label = get_node_or_null("Label") as Label
	if _label != null:
		_label.text = value
	fit_to_text()


func _on_focus_changed(focused: bool) -> void:
	var tint: Color = UiPalette.HOVER_MODULATE if focused and not disabled else Color.WHITE
	tint.a = 0.45 if disabled else 1.0
	modulate = tint
	if _label != null:
		_label.add_theme_color_override(
			"font_color",
			UiPalette.RED if focused and not disabled else UiPalette.GOLD
		)
