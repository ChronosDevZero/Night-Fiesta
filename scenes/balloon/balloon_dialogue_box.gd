class_name BalloonDialogueBox
extends Control
## Nameplate, typewriter, continue icon, and slide/fade for BalloonHandler.
## Frame is a TextureRect (full-rect Scale). Box height tracks art aspect.
## Name / dialogue padding lives on Content, NameIndent, BodyIndent in the scene.


const DURATION: float = 0.35
## Source art: dialogue_box.png is 1774x339.
const _ART_ASPECT: float = 339.0 / 1774.0

@onready var _character_label: RichTextLabel = %CharacterLabel
@onready var _name_line: TextureRect = %NameLine
@onready var _dialogue_label: DialogueLabel = %DialogueLabel
@onready var _continue_icon: Polygon2D = %ContinueIcon

var is_open: bool = false

var _tween: Tween
var _rest_offset_top: float = 0.0
var _rest_offset_bottom: float = 0.0


func _ready() -> void:
	_rest_offset_top = offset_top
	_rest_offset_bottom = offset_bottom
	resized.connect(_fit_height_to_width)
	resized.connect(_refresh_settings_pivot)
	call_deferred("_fit_height_to_width")


func apply_settings(values: SettingsValues) -> void:
	SettingsUiApplier.apply_dialogue_box(self, _dialogue_label, values)


func _refresh_settings_pivot() -> void:
	SettingsUiApplier.refresh_dialogue_pivot(self)


func _fit_height_to_width() -> void:
	if size.x <= 1.0:
		return
	var target_h: float = size.x * _ART_ASPECT
	if absf(offset_top + target_h) < 0.5 and offset_bottom == 0.0:
		return
	offset_top = -target_h
	offset_bottom = 0.0
	_rest_offset_top = offset_top
	_rest_offset_bottom = offset_bottom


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
	var has_name: bool = not character.is_empty()
	_character_label.text = character
	# Keep the name band in layout so nameless lines don't jump up.
	_character_label.modulate = Color(UiPalette.GOLD, 1.0 if has_name else 0.0)
	_name_line.modulate.a = 1.0 if has_name else 0.0


func prepare_line(line: DialogueLine) -> void:
	_continue_icon.hide()
	_dialogue_label.hide()
	_dialogue_label.dialogue_line = line


func clear_text() -> void:
	_continue_icon.hide()
	_dialogue_label.hide()
	_dialogue_label.dialogue_line = null
	_character_label.text = ""
	_character_label.modulate = Color(UiPalette.GOLD, 0.0)
	_name_line.modulate.a = 0.0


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
	UiSfxPlayer.play(&"sfx_balloon_in.wav")
	_fit_height_to_width()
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
	UiSfxPlayer.play(&"sfx_balloon_out.wav")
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
