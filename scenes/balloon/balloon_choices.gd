class_name BalloonChoices
extends Control
## Choice list + slide/fade for BalloonHandler. DialogueResponsesMenu stays the addon view.


const SLIDE_PX: float = 420.0
const DURATION: float = 0.3
const _DISABLED_NEXT_ACTION: StringName = &"__nf_choice_accept_disabled__"

@onready var menu: DialogueResponsesMenu = $ResponsesMenu

var is_open: bool = false

var _tween: Tween


func _ready() -> void:
	menu.next_action = _DISABLED_NEXT_ACTION
	menu.hide_failed_responses = true


func hide_immediate() -> void:
	_stop_animation()
	is_open = false
	menu.hide()
	menu.position = _rest_position()
	menu.modulate.a = 1.0

func is_animating() -> bool:
	return _tween != null and _tween.is_valid()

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
	_strip_addon_accept()


func play_in() -> void:
	_stop_animation()
	is_open = true
	menu.show()
	menu.modulate.a = 0.0
	await get_tree().process_frame
	_strip_addon_accept()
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
	focus_first()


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


## View-only: strip addon accept paths. Items are Labels (not BaseButton) so nothing activates.
func _strip_addon_accept() -> void:
	menu.next_action = _DISABLED_NEXT_ACTION
	for item: Variant in menu.get_menu_items():
		var control: Control = item as Control
		if control == null:
			continue
		_disconnect_signal(control.gui_input)

func _disconnect_signal(sig: Signal) -> void:
	var connections: Array = sig.get_connections()
	for connection: Dictionary in connections:
		var callable: Callable = connection["callable"]
		if sig.is_connected(callable):
			sig.disconnect(callable)


func focus_first() -> void:
	var items: Array = menu.get_menu_items()
	if items.is_empty():
		return
	var first: Control = items[0] as Control
	if first == null:
		return
	first.focus_mode = Control.FOCUS_ALL
	first.grab_focus()


func get_focused_response() -> DialogueResponse:
	for item: Variant in menu.get_menu_items():
		var control: Control = item as Control
		if control == null or not control.has_focus():
			continue
		return _response_from_item(control)
	# Enter with no GUI focus still picks the first spawned option.
	return get_first_response()


func get_first_response() -> DialogueResponse:
	var items: Array = menu.get_menu_items()
	if items.is_empty():
		return null
	return _response_from_item(items[0] as Control)

func get_response_at_point(global_pos: Vector2) -> DialogueResponse:
	for item: Variant in menu.get_menu_items():
		var control: Control = item as Control
		if control == null:
			continue
		if not control.get_global_rect().has_point(global_pos):
			continue
		return _response_from_item(control)
	return null

func _response_from_item(item: Control) -> DialogueResponse:
	if "Disallowed" in item.name:
		return null
	if not item.has_meta("response"):
		return null
	var response: DialogueResponse = item.get_meta("response") as DialogueResponse
	if response == null or not response.is_allowed:
		return null
	return response


func set_chrome_muted(muted: bool) -> void:
	if muted:
		menu.modulate.a = 0.55
	elif is_open:
		menu.modulate.a = 1.0
