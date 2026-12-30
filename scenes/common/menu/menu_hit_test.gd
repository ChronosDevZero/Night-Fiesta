class_name MenuHitTest
extends RefCounted
## Shared mouse / control hit helpers for menu overlays.


static func mouse_pos(inputs: Dictionary) -> Vector2:
	return InputValue.vector2_from_dict(inputs, Enums.InputKind.MOUSE_POSITION)


## First visible control in [param controls] whose global rect contains [param global_pos], else -1.
static func index_at_point(controls: Array, global_pos: Vector2) -> int:
	for i: int in controls.size():
		var control: Control = controls[i] as Control
		if control == null:
			continue
		if control.visible and control.get_global_rect().has_point(global_pos):
			return i
	return -1
