class_name BalloonChoices
extends Control
## Choice list + slide/fade for BalloonHandler. DialogueResponsesMenu stays the addon widget.


const SLIDE_PX: float = 420.0
const DURATION: float = 0.3

@onready var menu: DialogueResponsesMenu = $ResponsesMenu

var is_open: bool = false

var _tween: Tween


func _ready() -> void:
	menu.next_action = InputSnapshot.ACTION_ENTER


func hide_immediate() -> void:
	_stop_animation()
	is_open = false
	menu.hide()
	menu.position = _rest_position()
	menu.modulate.a = 1.0

func _stop_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func _rest_position() -> Vector2:
	return Vector2(
		(size.x - menu.size.x) * 0.5,
		(size.y - menu.size.y) * 0.5
	)


func set_responses(responses: Array) -> void:
	menu.responses = responses


func play_in() -> void:
	_stop_animation()
	is_open = true
	menu.show()
	menu.modulate.a = 0.0
	await get_tree().process_frame
	var rest: Vector2 = _rest_position()
	menu.position = _offscreen_position(rest)
	_tween = TransitionTweenFactory.create(
		self,
		menu,
		{
			"position": rest,
			"modulate:a": 1.0,
		},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT
	)
	await _tween.finished

func _offscreen_position(rest: Vector2) -> Vector2:
	return Vector2(rest.x - SLIDE_PX, rest.y)


func play_out() -> void:
	_stop_animation()
	var rest: Vector2 = _rest_position()
	_tween = TransitionTweenFactory.create(
		self,
		menu,
		{
			"position": _offscreen_position(rest),
			"modulate:a": 0.0,
		},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN
	)
	await _tween.finished
	hide_immediate()
