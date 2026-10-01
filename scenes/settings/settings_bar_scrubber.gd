class_name SettingsBarScrubber
extends RefCounted
## Shared ProgressBar mouse scrub for settings sound / UI / text rows.
## Keeps drag state; value mapping stays in the caller.


var drag_index: int = -1


func clear() -> void:
	drag_index = -1


static func bar_at_point(bars: Array, global_pos: Vector2) -> int:
	return MenuHitTest.index_at_point(bars, global_pos)


## 0..1 along the bar's global width, or -1.0 if the bar has no width.
static func horizontal_t(bar: Control, global_pos: Vector2) -> float:
	if bar == null:
		return -1.0
	var rect: Rect2 = bar.get_global_rect()
	if rect.size.x <= 0.0:
		return -1.0
	return clampf((global_pos.x - rect.position.x) / rect.size.x, 0.0, 1.0)


## Drive press / drag. [param on_begin_drag](hit: int), [param on_scrub](hit: int, pos: Vector2).
func update(
	inputs: Dictionary,
	active: bool,
	bars: Array,
	on_begin_drag: Callable,
	on_scrub: Callable,
) -> void:
	if not active:
		drag_index = -1
		return
	var holding: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not holding:
		drag_index = -1
		return
	var pos: Vector2 = MenuHitTest.mouse_pos(inputs)
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var hit: int = bar_at_point(bars, pos)
		if hit < 0:
			return
		drag_index = hit
		if on_begin_drag.is_valid():
			on_begin_drag.call(hit)
		if on_scrub.is_valid():
			on_scrub.call(hit, pos)
		return
	if drag_index < 0:
		return
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_MOVED):
		return
	if on_scrub.is_valid():
		on_scrub.call(drag_index, pos)
