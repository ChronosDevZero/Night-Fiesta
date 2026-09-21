class_name BalloonDialogueBox
extends MarginContainer
## Nameplate, typewriter, continue icon, and slide/fade for BalloonHandler.


const _NAME_LINE_BOX_WIDTH_RATIO: float = 0.12
const DURATION: float = 0.35

@onready var _character_label: RichTextLabel = %CharacterLabel
@onready var _name_indent: Control = %NameIndent
@onready var _name_underline: ColorRect = %NameUnderline
@onready var _dialogue_label: DialogueLabel = %DialogueLabel
@onready var _continue_icon: Polygon2D = %ContinueIcon

var is_open: bool = false

var _tween: Tween
var _rest_offset_top: float = 0.0
var _rest_offset_bottom: float = 0.0


func _ready() -> void:
	_rest_offset_top = offset_top
	_rest_offset_bottom = offset_bottom
	resized.connect(_update_name_underline_width)

func _update_name_underline_width() -> void:
	var line_width: float = maxf(size.x * _NAME_LINE_BOX_WIDTH_RATIO, 1.0)
	_name_underline.custom_minimum_size = Vector2(line_width, 2.0)


func hide_immediate() -> void:
	_stop_animation()
	is_open = false
	hide()
	_set_visuals(_rest_offset_top, _rest_offset_bottom, 1.0)
	_continue_icon.hide()

func is_animating() -> bool:
	return _tween != null and _tween.is_valid()

func _stop_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func _set_visuals(p_offset_top: float, p_offset_bottom: float, alpha: float) -> void:
	offset_top = p_offset_top
	offset_bottom = p_offset_bottom
	modulate.a = alpha


func set_speaker(character: String) -> void:
	_character_label.text = character
	_name_indent.visible = not character.is_empty()


func prepare_line(line: DialogueLine) -> void:
	_continue_icon.hide()
	_dialogue_label.hide()
	_dialogue_label.dialogue_line = line


func present_text() -> void:
	_dialogue_label.show()
	if _dialogue_label.dialogue_line.text.is_empty():
		return
	_dialogue_label.type_out()
	await _dialogue_label.finished_typing


func show_continue_icon() -> void:
	_continue_icon.show()

func hide_continue_icon() -> void:
	_continue_icon.hide()


func is_typing() -> bool:
	return _dialogue_label.is_typing

func skip_typing() -> void:
	_dialogue_label.skip_typing()


func release_gui_focus() -> void:
	focus_mode = Control.FOCUS_NONE


func play_in() -> void:
	_stop_animation()
	is_open = true
	var slide_px: float = absf(_rest_offset_top)
	show()
	_set_visuals(_rest_offset_top + slide_px, _rest_offset_bottom + slide_px, 0.0)
	_tween = TransitionTweenFactory.create(
		self,
		self,
		{
			"offset_top": _rest_offset_top,
			"offset_bottom": _rest_offset_bottom,
			"modulate:a": 1.0,
		},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT
	)
	await _tween.finished


func play_out() -> void:
	_stop_animation()
	var slide_px: float = absf(_rest_offset_top)
	_tween = TransitionTweenFactory.create(
		self,
		self,
		{
			"offset_top": _rest_offset_top + slide_px,
			"offset_bottom": _rest_offset_bottom + slide_px,
			"modulate:a": 0.0,
		},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN
	)
	await _tween.finished
	hide_immediate()
